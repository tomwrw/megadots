{
  config,
  inputs,
  lib,
  ...
}:
let
  # Assembled from fragments rather than written whole, because this file is
  # part of the source tree the check greps: a complete literal would match
  # itself. Splitting them beats grep --exclude, which would put a blind spot in
  # exactly the file someone would edit to hide a key.
  needles = [
    ("AGE-SECRET" + "-KEY-1")
    ("BEGIN " + "OPENSSH PRIVATE KEY")
    ("BEGIN " + "RSA PRIVATE KEY")
    ("BEGIN " + "EC PRIVATE KEY")
    ("BEGIN " + "PGP PRIVATE KEY BLOCK")
  ];
in
{
  # Four checks, and treefmt and flake-file add their own.
  #
  # Building every host catches anything that has stopped evaluating or
  # building. routing catches what still builds but is wrong: the failures this
  # repo's comments call silent, because nothing errors when they happen.
  # controls proves that routing and the guards can still fail at all.
  perSystem =
    { pkgs, system, ... }:
    let
      hosts = lib.filterAttrs (
        _: nixos: nixos.pkgs.stdenv.hostPlatform.system == system
      ) config.flake.nixosConfigurations;

      # Every host that announces itself, on any system, plus the external
      # peers: what each user's Syncthing device list has to be.
      mesh = lib.sort lib.lessThan (
        lib.concatMap (
          sys: lib.attrNames (lib.filterAttrs (_: h: h.settings.syncthing.enable) config.den.hosts.${sys})
        ) (lib.attrNames config.den.hosts)
        ++ lib.attrNames config.fleet.externalPeers
      );

      # Plain facts read off one evaluated host, each with what it means when it
      # is false.
      factsOf =
        name: nixos:
        let
          c = nixos.config;
          roster = config.den.hosts.${system}.${name};
          fw = c.networking.firewall;

          lines = lib.filter (l: l != "") (lib.splitString "\n" fw.extraInputRules);
          portsIn =
            proto: line:
            let
              m = builtins.match ".* ${proto} dport \\{ ([0-9, ]+) } accept" line;
            in
            if m == null then [ ] else map lib.toInt (lib.splitString ", " (lib.head m));
          tcp = lib.concatMap (portsIn "tcp") lines;
          udp = lib.concatMap (portsIn "udp") lines;

          homes = map (u: c.home-manager.users.${u}) (lib.attrNames roster.users);
          homeDirs = hm: map (d: d.directory) hm.home.persistence.${roster.persistRoot}.directories;
          persisted = c.environment.persistence.${roster.persistRoot};

          fact = ok: msg: {
            inherit ok;
            msg = "${name}: ${msg}";
          };
        in
        [
          # The firewall (system/networking.nix): LAN ports only, from the LAN.
          (fact (
            fw.allowedTCPPorts ++ fw.allowedUDPPorts ++ fw.allowedTCPPortRanges ++ fw.allowedUDPPortRanges
            == [ ]
          ) "a port is open on every interface")
          (fact (lib.all (
            i: i == "virbr0" || fw.interfaces.${i}.allowedTCPPorts ++ fw.interfaces.${i}.allowedUDPPorts == [ ]
          ) (lib.attrNames fw.interfaces)) "a port is open on an interface without the subnet match")
          (fact (lib.all (
            l:
            lib.hasPrefix "iifname \"${roster.settings.networking.lanInterface}\" " l
            && lib.hasInfix " saddr { " l
          ) lines) "an input rule is not scoped to the LAN interface and its subnets")
          (fact (lib.all (
            l:
            let
              ps = portsIn "tcp" l ++ portsIn "udp" l;
            in
            lib.unique ps == ps
          ) lines) "a port is listed twice in one rule")

          # A feature and its port arrive together or not at all - which also
          # varies by role, since only a gaming host runs Sunshine.
          (fact (c.services.openssh.enable == lib.elem 22 tcp) "sshd and port 22 disagree")
          (fact (c.services.sunshine.enable == lib.elem 47989 tcp) "Sunshine and port 47989 disagree")
          # Syncthing's ports come from user scope, so this is the expose policy.
          (fact (lib.all (
            hm: hm.services.syncthing.enable -> lib.elem 22000 tcp && lib.elem 21027 udp
          ) homes) "a user runs Syncthing but its ports did not reach the host")

          # persist and persistHome (den/attributes.nix): each lands in its own store.
          (fact (
            lib.all (d: lib.hasPrefix "/" d.dirPath) persisted.directories
            && lib.all (f: lib.hasPrefix "/" f.filePath) persisted.files
          ) "a home-relative path reached environment.persistence")
          (fact (lib.all (
            hm: lib.elem ".ssh" (homeDirs hm)
          ) homes) "a user's .ssh is not persisted (user scope)")
          (fact (
            c.services.desktopManager.gnome.enable -> lib.all (hm: lib.elem ".config/dconf" (homeDirs hm)) homes
          ) "GNOME's dconf is not persisted for a user (host to user)")

          # syncthing-peer (den/attributes.nix): the cross-host pipe.
          (fact (lib.all (
            hm:
            hm.services.syncthing.enable
            -> lib.sort lib.lessThan (lib.attrNames hm.services.syncthing.settings.devices) == mesh
          ) homes) "a user's Syncthing devices are not every announcing host plus fleet.externalPeers")

          # The installed system mounts by partition label, so only disko's
          # scripts read the disk path - and nothing else in CI would. Forced for
          # its error, which names a missing settings.disko.device.
          (fact (
            builtins.unsafeDiscardStringContext c.system.build.diskoScript.drvPath != ""
          ) "disko does not evaluate")
        ];

      failures = lib.concatMap (f: lib.optional (!f.ok) f.msg) (
        lib.concatLists (lib.mapAttrsToList factsOf hosts)
      );

      # Here for their builds: nixpkgs runs nft --check on a ruleset while
      # building it, and CI only instantiates hosts.
      nftUnits = lib.mapAttrsToList (_: nixos: nixos.config.systemd.units."nftables.service".unit) (
        lib.filterAttrs (_: nixos: nixos.config.networking.nftables.enable) hosts
      );

      # The guards in the tree and the facts above only ever see healthy hosts,
      # where passing proves nothing about whether they can still fail. These are
      # the real hosts with something deliberately broken, through
      # extendModules, and every expectation has to fire - so a guard that has
      # stopped being able to fail, a typo in the option it reads, say, breaks
      # CI instead of passing forever.
      #
      # Named hosts on purpose: these are the ones that carry the guards, and
      # both are x86_64-linux, this flake's only system. A missing one fails
      # the check rather than skipping it - an empty list would pass while
      # testing nothing, which is the failure this check exists to catch.
      controlTargets = [
        "endgame"
        "flatmate"
      ];
      missingTargets = lib.filter (n: !(hosts ? ${n})) controlTargets;

      controls = lib.optionals (missingTargets == [ ]) (
        let
          net = config.den.hosts.${system}.endgame.settings.networking;
          endgame = hosts.endgame.extendModules {
            modules = [
              (
                { lib, ... }:
                {
                  hardware.cpu.amd.updateMicrocode = lib.mkForce false;
                  services.displayManager.enable = lib.mkForce false;
                  networking.firewall.allowedTCPPorts = [ 9 ];
                  services.sunshine.enable = lib.mkForce false;
                  networking.firewall.extraInputRules = lib.mkAfter "iifname \"${net.lanInterface}\" ip saddr { ${lib.concatStringsSep ", " net.lanSubnets} } tcp dport { 9, 9 } accept";
                }
              )
            ];
          };
          flatmate = hosts.flatmate.extendModules {
            modules = [ ({ lib, ... }: { boot.kernelParams = lib.mkForce [ ]; }) ];
          };

          assertionFired =
            nixos: needle: lib.any (a: !a.assertion && lib.hasInfix needle a.message) nixos.config.assertions;
          factFired =
            name: nixos: msg:
            lib.any (f: !f.ok && f.msg == "${name}: ${msg}") (factsOf name nixos);
        in
        [
          {
            what = "the Zen 4 kernel guard (system/linux-kernel.nix)";
            fired = assertionFired endgame "lto-znver4";
          }
          {
            what = "the workstation desktop guard (roles/workstation.nix)";
            fired = assertionFired endgame "no desktop aspect";
          }
          {
            what = "the Surface standby guard (hardware/surface-pro.nix)";
            fired = assertionFired flatmate "mem_sleep_default";
          }
          {
            what = "routing: a port open on every interface";
            fired = factFired "endgame" endgame "a port is open on every interface";
          }
          {
            what = "routing: Sunshine and its port disagreeing";
            fired = factFired "endgame" endgame "Sunshine and port 47989 disagree";
          }
          {
            what = "routing: a port twice in one rule";
            fired = factFired "endgame" endgame "a port is listed twice in one rule";
          }
        ]
      );
      unfired = map (c: c.what) (lib.filter (c: !c.fired) controls);
    in
    {
      checks = lib.mapAttrs (_: nixos: nixos.config.system.build.toplevel) hosts // {
        # Failures are reported by the build rather than thrown at eval, so
        # 'nix flake show' still works while one is red.
        routing = pkgs.runCommand "check-routing" { } ''
          ${lib.concatMapStrings (u: "test -e ${u}\n") nftUnits}
          ${lib.optionalString (failures != [ ]) ''
            printf 'check-routing: %s\n' ${lib.escapeShellArgs failures} >&2
            exit 1
          ''}
          touch "$out"
        '';

        controls = pkgs.runCommand "check-controls" { } ''
          ${lib.optionalString (missingTargets != [ ]) ''
            printf 'check-controls: targets %s, which this flake no longer has - renamed? update controlTargets in flake/checks.nix\n' ${lib.escapeShellArg (lib.concatStringsSep ", " missingTargets)} >&2
            exit 1
          ''}
          ${lib.optionalString (unfired != [ ]) ''
            printf 'check-controls: no longer fires: %s\n' ${lib.escapeShellArgs unfired} >&2
            exit 1
          ''}
          touch "$out"
        '';

        # The one mistake a public repo cannot take back.
        secrets =
          let
            needleFile = pkgs.writeText "secret-needles" (lib.concatStringsSep "\n" needles);
          in
          pkgs.runCommand "check-secrets" { src = inputs.self; } ''
            cd "$src"

            # -I skips binaries so the wallpapers aren't scanned as text, -F
            # takes the needles literally, -f reads them from the file.
            if grep -rIl -F -f ${needleFile} .; then
              echo "check-secrets: the files listed above contain plaintext key material" >&2
              exit 1
            fi

            # sops leaves a 'sops:' metadata block on everything it encrypts,
            # so the absence of one means a secrets.yaml was committed in the
            # clear. Each host and user keeps its own next to its module.
            shopt -s nullglob
            files=(modules/hosts/*/secrets.yaml modules/users/*/secrets.yaml)
            if [ ''${#files[@]} -eq 0 ]; then
              echo "check-secrets: found no secrets.yaml under modules/hosts or modules/users - has the layout moved?" >&2
              exit 1
            fi
            for f in "''${files[@]}"; do
              if ! grep -q '^sops:' "$f"; then
                echo "check-secrets: $f is not sops-encrypted" >&2
                exit 1
              fi
            done

            touch "$out"
          '';
      };
    };
}
