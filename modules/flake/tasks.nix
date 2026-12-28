{ config, lib, ... }:
let
  # Where deploy looks for key material. A removable mount, so it takes an
  # environment override (MEGADOTS_USB) rather than an edit; $USER is expanded
  # when the task runs - whoever is at the keyboard, whose desktop mounted it.
  usbDefault = "/run/media/$USER/SURVIVOR/keys";

  # Every den host, whatever its system, by name.
  roster = lib.foldl' (acc: hs: acc // hs) { } (lib.attrValues config.den.hosts);

  # Derived, not hardcoded, the same way flake/checks.nix derives its per-host
  # checks: a newly added host is never silently missing from the list a task
  # will accept.
  hosts = lib.attrNames config.flake.nixosConfigurations;
  hostList = lib.concatStringsSep " " hosts;

  # Every task operates on '.', exactly as the recipes did. That keeps the
  # division apps/nh.nix documents: these are the in-the-checkout, either-host
  # path, and the n* aliases are the this-machine, from-anywhere path. Baking
  # inputs.self instead would make every task act on the last committed tree,
  # which is wrong for a build-and-test loop.
  requireFlake = ''
    if [ ! -e flake.nix ]; then
      echo "no flake.nix in $PWD - these tasks run from the checkout" >&2
      exit 1
    fi
  '';

  # The check the justfile never had: it passed a typo straight through to
  # nixos-rebuild, which failed deep inside nix with nothing useful to read.
  # A loop rather than a case: the host list is baked in at eval time, so a
  # 'case " endgame flatmate " in' has a constant subject and shellcheck rejects
  # it (SC2194). Worth noting that it caught this at build time - the justfile
  # would have shipped it.
  requireHost = ''
    host="''${1:-}"
    matched=""
    for h in ${hostList}; do
      if [ "$h" = "$host" ]; then
        matched=1
        break
      fi
    done
    if [ -z "$matched" ]; then
      echo "no such host: ''${host:-<none>}" >&2
      echo "valid hosts: ${hostList}" >&2
      exit 1
    fi
    shift
  '';

  # The account a task reaches HOST through: its one user in the roster. One,
  # not the first of several - which account to SSH in as is not something to
  # guess, so a host with more than one refuses until this says which. Runs
  # after requireHost, so $host is always one of these.
  requireUser = ''
    case "$host" in
    ${lib.concatMapStrings (
      h:
      let
        users = lib.attrNames roster.${h}.users;
      in
      if lib.length users == 1 then
        "  ${h}) user=${lib.escapeShellArg (lib.head users)} ;;\n"
      else
        "  ${h}) echo \"${h} has ${toString (lib.length users)} users in the roster; these tasks reach a host as its only user\" >&2; exit 1 ;;\n"
    ) hosts}
    esac
  '';

  # uid:gid for a user's seeded home, read from the host's own config rather
  # than assumed. Numbers, because deploy runs against an installer that has
  # no account for them - which is also why the uid must be pinned: one
  # allocated at activation does not exist yet when the files land.
  ownerOf =
    h: u:
    let
      c = config.flake.nixosConfigurations.${h}.config;
      account = c.users.users.${u};
      gid = c.users.groups.${account.group}.gid;
    in
    if account.uid == null || gid == null then
      throw "flake/tasks.nix: deploy seeds ${u}'s home on ${h}, which needs a pinned uid and gid (users.users.${u}.uid, users.groups.${account.group}.gid)."
    else
      "${toString account.uid}:${toString gid}";

  # Sets $owner for the USB's users/$name/ on $host. A tree for someone the
  # host does not have is refused, rather than copied in as a stray home.
  requireOwner = ''
    case "$host:$name" in
    ${
      lib.concatMapStrings (
        h:
        lib.concatMapStrings (u: "  ${h}:${u}) owner=${ownerOf h u} ;;\n") (lib.attrNames roster.${h}.users)
      ) hosts
    }  *) echo "the USB has users/$name, but $host has no such user in the roster" >&2; exit 1 ;;
    esac
  '';

  # Sets $persist to $host's persistRoot (den/schema.nix), where deploy lands
  # everything it seeds.
  requirePersistRoot = ''
    case "$host" in
    ${lib.concatMapStrings (
      h: "  ${h}) persist=${lib.escapeShellArg roster.${h}.persistRoot} ;;\n"
    ) hosts}
    esac
  '';

  # Every path a host keeps in its persist store on purpose, as it sits there:
  # what impermanence bind mounts (system entries and each Home Manager user's),
  # plus the few files aspects read straight off the store rather than through
  # a mount - the sops key (system/sops.nix), the SSH host keys
  # (system/openssh.nix) and GNOME's saved monitors.xml (desktop/gnome.nix). A
  # new aspect of that second kind has to be added here, or persist-orphans
  # lists its file.
  keptOn =
    h:
    let
      c = config.flake.nixosConfigurations.${h}.config;
      root = roster.${h}.persistRoot;
      none = {
        directories = [ ];
        files = [ ];
      };
      entries = p: map (d: d.dirPath) p.directories ++ map (f: f.filePath) p.files;
      hms = lib.attrValues c.home-manager.users;
      mounted =
        entries (c.environment.persistence.${root} or none)
        ++ lib.concatMap (hm: entries (hm.home.persistence.${root} or none)) hms;
      monitors = lib.optionals c.services.desktopManager.gnome.enable (
        map (hm: "/home/${hm.home.username}/.config/monitors.xml") hms
      );
      direct =
        lib.optional (c.sops.age.keyFile != null) c.sops.age.keyFile
        ++ lib.concatMap (k: [
          k.path
          "${k.path}.pub"
        ]) c.services.openssh.hostKeys;
    in
    lib.unique (map (p: root + p) (mounted ++ monitors) ++ direct);

  # The directories between the store's root and a kept path, the root
  # included: the only ones persist-orphans descends into.
  between =
    root: kept:
    lib.unique (
      lib.concatMap (
        p:
        let
          parts = lib.splitString "/" (lib.removePrefix "${root}/" p);
        in
        map (n: lib.concatStringsSep "/" ([ root ] ++ lib.take n parts)) (
          lib.range 0 (lib.length parts - 1)
        )
      ) (lib.filter (lib.hasPrefix "${root}/") kept)
    );

  # Sets $persist, $kept and $between for $host, all baked in at eval time.
  requireKept = ''
    case "$host" in
    ${lib.concatMapStrings (
      h:
      let
        root = roster.${h}.persistRoot;
        kept = keptOn h;
      in
      "  ${h}) persist=${lib.escapeShellArg root}; kept=(${lib.escapeShellArgs kept}); between=(${lib.escapeShellArgs (between root kept)}) ;;\n"
    ) hosts}
    esac
  '';
in
{
  # The repo's own tasks, as flake apps. Replaces a justfile.
  #
  # Six of its fourteen recipes are gone rather than ported: fmt, check, update,
  # gc, default and secrets-edit only wrapped 'nix fmt', 'nix flake check',
  # 'nix flake update', nix-collect-garbage, 'just --list' and sops. The n*
  # aliases in apps/nh.nix already do the first four from any directory, which
  # a justfile could never do, and 'nix flake show' lists these.
  #
  # writeShellApplication and not a plain script, so shellcheck runs over every
  # one of them at build time. The deploy recipe was 25 lines of unchecked bash
  # that formats disks.
  perSystem =
    { pkgs, ... }:
    let
      task =
        {
          name,
          description,
          runtimeInputs ? [ ],
          text,
        }:
        pkgs.writeShellApplication {
          inherit name runtimeInputs;
          meta.description = description;
          text = requireFlake + text;
        };

      # Install HOST from scratch over SSH with nixos-anywhere. FORMATS ITS DISKS.
      # The USB mirrors the destination, so there is no manifest and no mapping:
      #
      #   <usb>/hosts/<host>/age.txt     -> <persistRoot>/var/lib/sops-nix/key.txt
      #   <usb>/users/<user>/**          -> <persistRoot>/home/<user>/**
      #
      # Everything lands under the host's persistRoot (/persist unless set) and
      # not /home, because / (and so /home) goes back to a blank snapshot every
      # boot; impermanence bind mounts it
      # into the live home. Whatever a user needs, put it on the USB at the path
      # it should have in their home - .ssh/id_ed25519,
      # .config/sops/age/keys.txt - and it arrives there. Adding a key is a copy
      # on the USB and nothing in this repo.
      #
      # This replaced a 'seed' attribute, a host-scope consumer aspect that derived
      # tmpfiles ownership and a chown unit, a machine-readable option, a recipe
      # to read it and four invariants to police it - all of which existed
      # because --extra-files copies as root. --chown does that job during the
      # install instead of on every boot, which is where it belonged.
      deploy = task {
        name = "deploy";
        description = "Install HOST from scratch over SSH. FORMATS ITS DISKS.";
        # nixos-anywhere from this flake's own nixpkgs rather than
        # github:nix-community/nixos-anywhere at HEAD. Deploying is the one
        # thing that formats disks, so it should be the least improvised step I
        # have. This is why flake/deploy.nix used to exist.
        runtimeInputs = [
          pkgs.nixos-anywhere
          pkgs.coreutils
        ];
        text = ''
          ${requireHost}
          usb="''${MEGADOTS_USB:-${usbDefault}}"
          if [ ! -d "$usb" ]; then
            echo "no key material at $usb - is the USB mounted?" >&2
            echo "override with MEGADOTS_USB=/path/to/keys" >&2
            exit 1
          fi

          ${requirePersistRoot}
          staging=$(mktemp -d)
          trap 'rm -rf "$staging"' EXIT
          install -Dm600 "$usb/hosts/$host/age.txt" \
            "$staging$persist/var/lib/sops-nix/key.txt"

          # -a keeps the modes off the USB, so a 0600 private key stays 0600 and
          # sshd/sops do not refuse it. Check them there, not here. Ownership is
          # the host's: requireOwner reads each user's uid:gid from its config.
          chown_args=()
          for u in "$usb"/users/*/; do
            [ -d "$u" ] || continue
            name=$(basename "$u")
            ${requireOwner}
            install -d "$staging$persist/home/$name"
            cp -a "$u." "$staging$persist/home/$name/"
            chown_args+=(--chown "$persist/home/$name" "$owner")
          done

          nixos-anywhere \
            --disko-mode disko \
            --extra-files "$staging" \
            "''${chown_args[@]}" \
            --flake ".#$host" \
            --target-host "nixos@$host" \
            "$@"
        '';
      };

      build = task {
        name = "build";
        description = "Build HOST's closure locally, no activation.";
        text = ''
          ${requireHost}
          # nyx's cache, for the CachyOS kernel (the justfile kept it in a
          # 'cachyos-cache' variable). IFD is on because stylix reads its
          # base16 scheme out of a derivation at eval time.
          nixos-rebuild build --flake ".#$host" \
            --option allow-import-from-derivation true \
            --option extra-substituters 'https://nyx-cache.chaotic.cx/' \
            --option extra-trusted-public-keys 'nyx-cache.chaotic.cx:dJxTrgMC3V3cFfyIiBQDQorG6k1LsqurH/srpMSq7qk=' \
            "$@"
        '';
      };

      rebuild = task {
        name = "rebuild";
        description = "Switch HOST to a locally-built closure over SSH.";
        text = ''
          ${requireHost}
          ${requireUser}
          nixos-rebuild switch --flake ".#$host" \
            --target-host "$user@$host" --sudo --ask-sudo-password "$@"
        '';
      };

      # Not called "diff": that is diffutils' command, and these land on $PATH
      # inside nix develop, where shadowing it would be a nasty surprise. Every
      # other task name is clear - checked against PATH, not assumed.
      diff-host = task {
        name = "diff-host";
        description = "Build HOST locally and show what would change versus the running system.";
        # The Nix equivalent of just's 'diff HOST: (build HOST)' dependency.
        runtimeInputs = [
          build
          pkgs.nvd
        ];
        text = ''
          ${requireHost}
          build "$host"
          nvd diff /run/current-system result
        '';
      };

      # Read from the config that actually opens it at boot instead of
      # rebuilding it from the disk id, so it survives repartitioning. The old
      # version appended "-part2" and would have pointed at the ESP if the
      # partition order changed.
      luks-device = task {
        name = "luks-device";
        description = "Print the LUKS device path for HOST.";
        text = ''
          ${requireHost}
          nix eval --raw ".#nixosConfigurations.$host.config.boot.initrd.luks.devices.crypted.device"
        '';
      };

      enroll-fido2 = task {
        name = "enroll-fido2";
        description = "Add the inserted FIDO2 token as a LUKS keyslot on HOST.";
        runtimeInputs = [
          luks-device
          pkgs.openssh
        ];
        text = ''
          ${requireHost}
          ${requireUser}
          dev="$(luks-device "$host")"
          ssh -t "$user@$host" \
            sudo systemd-cryptenroll --fido2-device=auto --fido2-with-client-pin=yes "$dev"
        '';
      };

      unenroll-fido2 = task {
        name = "unenroll-fido2";
        description = "Remove all FIDO2 keyslots from HOST, leaving the passphrase.";
        runtimeInputs = [
          luks-device
          pkgs.openssh
        ];
        text = ''
          ${requireHost}
          ${requireUser}
          dev="$(luks-device "$host")"
          if [ "$host" = "$(hostname)" ]; then
            sudo cryptsetup open --test-passphrase "$dev" \
              && sudo systemd-cryptenroll --wipe-slot=fido2 "$dev"
          else
            ssh -t "$user@$host" \
              "sudo cryptsetup open --test-passphrase '$dev' && sudo systemd-cryptenroll --wipe-slot=fido2 '$dev'"
          fi
        '';
      };

      # Left interactive on purpose. This is exactly the moment to look at the
      # per-recipient diff sops prints before it re-encrypts anything.
      #
      # Over the roster, not a glob, like every other task: a host whose file is
      # missing is an error before anything is rekeyed, not a host quietly
      # skipped, and a stray directory under modules/hosts is never touched.
      secrets-updatekeys = task {
        name = "secrets-updatekeys";
        description = "Re-sync sops recipients on every host's secrets file against .sops.yaml.";
        runtimeInputs = [ pkgs.sops ];
        text = ''
          missing=""
          for h in ${hostList}; do
            if [ ! -f "modules/hosts/$h/secrets.yaml" ]; then
              missing="$missing $h"
            fi
          done
          if [ -n "$missing" ]; then
            echo "no modules/hosts/<host>/secrets.yaml for:$missing" >&2
            echo "create it with sops before rekeying" >&2
            exit 1
          fi
          for h in ${hostList}; do
            sops updatekeys "modules/hosts/$h/secrets.yaml"
          done
        '';
      };

      # What the persist store still holds that nothing declares any more: the
      # state an aspect left behind when it was removed, or a path it stopped
      # persisting. The rollback wipes / but never the store, so these only
      # ever grow. Run on the machine itself; it reads the store with sudo and
      # never changes it. Removing what it lists is a decision, not a task.
      #
      # It descends only into directories on the way to a kept path, so a kept
      # directory's contents are never looked at, and an orphan directory is
      # listed once rather than file by file.
      persist-orphans = task {
        name = "persist-orphans";
        description = "List what this machine's persist store holds that no aspect declares. Read-only.";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.findutils
        ];
        text = ''
          set -- "$(hostname)"
          ${requireHost}
          ${requireKept}
          declare -A isKept=() isBetween=()
          for p in "''${kept[@]}"; do isKept["$p"]=1; done
          for p in "''${between[@]}"; do isBetween["$p"]=1; done

          sudo -v
          found=0
          walk() {
            local line type entry
            while IFS= read -r -d "" line; do
              type="''${line%% *}"
              entry="''${line#* }"
              if [ -n "''${isKept[$entry]:-}" ]; then
                continue
              elif [ "$type" = d ] &&[ -n "''${isBetween[$entry]:-}" ]; then
                walk "$entry"
              else
                printf '%s\n' "$entry"
                found=$((found + 1))
              fi
            done < <(sudo find "$1" -mindepth 1 -maxdepth 1 -printf '%y %p\0' | sort -z)
          }
          walk "$persist"

          if [ "$found" -eq 0 ]; then
            echo "nothing in $persist that $host does not declare" >&2
          else
            echo "$found undeclared under $persist on $host - nothing was changed" >&2
          fi
        '';
      };

      tasks = {
        inherit
          deploy
          build
          rebuild
          diff-host
          luks-device
          enroll-fido2
          unenroll-fido2
          secrets-updatekeys
          persist-orphans
          ;
      };
    in
    {
      # Three exposures, one definition. packages so 'nix build .#deploy' runs
      # shellcheck over it, apps so 'nix run .#deploy endgame' works, and
      # flake/devshell.nix puts the same derivations on $PATH.
      packages = tasks;

      # program takes the derivation directly: flake-parts coerces it through
      # lib.getExe, and writeShellApplication sets meta.mainProgram. The
      # description is what 'nix flake show' prints.
      apps = lib.mapAttrs (_: p: {
        program = p;
        meta.description = p.meta.description;
      }) tasks;
    };
}
