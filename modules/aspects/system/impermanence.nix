{ inputs, ... }:
{
  # Keep the lock file free of duplicate nixpkgs and home-manager pins.
  flake-file.inputs.impermanence = {
    url = "github:nix-community/impermanence";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.home-manager.follows = "home-manager";
  };

  # Collects persisted paths into the host's persistRoot; aspects only declare their own paths.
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
      initrdDirs = lib.filter (
        d: lib.elem d.dirPath utils.pathsNeededForBoot
      ) config.environment.persistence.${host.persistRoot}.directories;
      bindUnits = map (d: "${utils.escapeSystemdPath "/sysroot${d.dirPath}"}.mount") initrdDirs;
    in
    {
      imports = [ inputs.impermanence.nixosModules.impermanence ];

      # Create initrd-backed persist directories before their bind mounts on first boot.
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

      environment.persistence.${host.persistRoot} = {
        hideMounts = true;

        directories = [
          "/var/log"
          "/var/lib/nixos"
          "/var/lib/systemd"
          {
            directory = "/var/db/sudo/lectured";
            mode = "0700";
          }
          "/var/lib/alsa"
          "/var/lib/upower"
        ]
        ++ lib.concatMap (e: e.directories) persist;

        files = [ "/etc/machine-id" ] ++ lib.concatMap (e: e.files) persist;
      };

      # journald only rotates its own machine-id directory; cap it explicitly.
      services.journald.settings.Journal.SystemMaxUse = "512M";
    };

  # Home persistence follows the machine, not the individual user.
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
