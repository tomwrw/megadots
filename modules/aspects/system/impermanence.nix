{ inputs, ... }:
{
  # The persist store - the host's persistRoot, /persist unless set - and the
  # only consumer of the persist attribute. Aspects name their own paths and nothing
  # else: none of them import impermanence or know whether the machine rolls
  # back at all. The rollback itself is / being a tmpfs (system/disko.nix).

  # follows on both, or the lock grows a second nixpkgs and a second
  # home-manager that nothing here ever evaluates - impermanence declares them
  # for its own checks, not for the module imported below. chaotic is the one
  # input deliberately left unfollowed; see system/cachyos-kernel.nix for why.
  flake-file.inputs.impermanence = {
    url = "github:nix-community/impermanence";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.home-manager.follows = "home-manager";
  };

  den.aspects.impermanence.nixos =
    {
      config,
      host,
      persist,
      lib,
      utils,
      ...
    }:
    let
      # impermanence bind mounts a persisted dir in the initrd only if it is in
      # pathsNeededForBoot, and those mounts run before activation - so on a
      # first boot nothing has created their sources yet, and impermanence does
      # not create them itself. Derived from the config rather than hardcoded,
      # so adding a persisted dir cannot miss one.
      initrdDirs = lib.filter (
        d: lib.elem d.dirPath utils.pathsNeededForBoot
      ) config.environment.persistence.${host.persistRoot}.directories;
      bindUnits = map (d: "${utils.escapeSystemdPath "/sysroot${d.dirPath}"}.mount") initrdDirs;
    in
    {
      imports = [ inputs.impermanence.nixosModules.impermanence ];

      # Creates those sources in the initrd, after the store is mounted and
      # before the bind mounts that need them. The store is neededForBoot (see
      # system/disko.nix), so it is already at /sysroot<persistRoot> by then.
      # A no-op on every boot but the first.
      boot.initrd.systemd.services.persist-initrd-sources = lib.mkIf (initrdDirs != [ ]) {
        description = "Create the persist store's initrd bind mount sources";
        wantedBy = [ "initrd.target" ];
        requiredBy = bindUnits;
        before = bindUnits;
        unitConfig = {
          DefaultDependencies = "no";
          RequiresMountsFor = "/sysroot${host.persistRoot}";
        };
        serviceConfig.Type = "oneshot";
        script = "mkdir -p ${
          lib.concatMapStringsSep " " (
            d: lib.escapeShellArg "/sysroot${d.persistentStoragePath}${d.dirPath}"
          ) initrdDirs
        }";
      };

      # Don't import impermanence's Home Manager module anywhere. The NixOS
      # module adds it to home-manager.sharedModules itself, and importing it
      # again trips an assertion.
      environment.persistence.${host.persistRoot} = {
        # Per store, so it does not cover the home.persistence entries below.
        hideMounts = true;

        directories = [
          "/var/log"
          # Keeps UID/GID allocation stable with mutableUsers off. Must be
          # mounted before activation, which works because it is in
          # pathsNeededForBoot.
          "/var/lib/nixos"
          # random-seed, the systemd-boot counters and timer stamps. Mounts in
          # stage 2, still ordered before local-fs.target, so the seed is there
          # before systemd wants it.
          "/var/lib/systemd"
          {
            # sudo wants this 0700; impermanence defaults to 0755.
            directory = "/var/db/sudo/lectured";
            mode = "0700";
          }
          "/var/lib/alsa"
          "/var/lib/upower"
        ]
        ++ lib.concatMap (e: e.directories) persist;

        files = [
          # Bind mounted, not symlinked. impermanence seeds an "uninitialized"
          # file first, which stops systemd-boot's installer choking on an empty
          # machine-id during a fresh deploy; the symlink form hangs the boot
          # right after "Started D-Bus System Message Bus". impermanence then
          # leaves systemd-machine-id-commit to replace the placeholder on first
          # boot, so that unit must stay enabled or the ID is random every boot.
          "/etc/machine-id"
        ]
        ++ lib.concatMap (e: e.files) persist;
      };

      # /var/log is persisted above and journald was unbounded, so each
      # machine-id ever booted left its journal behind: 1.2 GiB across ~60
      # directories before the machine-id fix. journald only vacuums its own
      # machine-id directory, so the cap keeps *this* one honest; the stale
      # siblings are a one-off 'rm' by hand, not something to automate against
      # /var/log.
      services.journald.settings.Journal.SystemMaxUse = "512M";
    };

  # The user-scope half. It hangs off the host's inclusion of this aspect rather
  # than off the user aspect, on purpose: whether a home is impermanent is a
  # property of the machine, not of the person. provides.to-users runs it once
  # per user scope, so the pool below is that user's and nothing else.
  den.aspects.impermanence.provides.to-users.homeManager =
    {
      host,
      persistHome,
      lib,
      ...
    }:
    {
      home.persistence.${host.persistRoot} = {
        hideMounts = true;
        directories = lib.concatMap (e: e.directories) persistHome;
        files = lib.concatMap (e: e.files) persistHome;
      };
    };
}
