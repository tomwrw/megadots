{ config, lib, ... }:
let
  fleetDevices = config.fleet.syncthing.devices;
in
{
  den.aspects.syncthing = {
    settings = {
      folders = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [
          "Projects"
          "Pictures"
          "Music"
          "Videos"
          "Documents"
        ];
        description = "Home-relative folders to sync with the fleet.";
      };
      listenPort = lib.mkOption {
        type = lib.types.port;
        default = 22000;
        description = "Syncthing sync TCP/QUIC port.";
      };
      discoveryPort = lib.mkOption {
        type = lib.types.port;
        default = 21027;
        description = "Syncthing local discovery UDP port.";
      };
    };

    persistHome.directories = [ ".local/state/syncthing" ];

    firewall =
      { user, ... }:
      {
        tcp = [ user.settings.syncthing.listenPort ];
        udp = [
          user.settings.syncthing.listenPort
          user.settings.syncthing.discoveryPort
        ];
      };

    includes = [
      (
        { host, user, ... }:
        {
          name = "syncthing-host-secrets(${user.userName}@${host.name})";

          provides.to-hosts.nixos = _: {
            sops.secrets."syncthing/${user.userName}/${host.name}/cert" = {
              owner = user.userName;
              mode = "0400";
            };
            sops.secrets."syncthing/${user.userName}/${host.name}/key" = {
              owner = user.userName;
              mode = "0400";
            };
          };
        }
      )
    ];

    homeManager =
      {
        config,
        host,
        lib,
        pkgs,
        user,
        ...
      }:
      let
        cfg = user.settings.syncthing;
        secretRoot = "/run/secrets/syncthing/${user.userName}/${host.name}";
        peers = lib.filterAttrs (
          _: device: device.user == user.userName && device.host != host.name
        ) fleetDevices;
      in
      {
        home.packages = [ pkgs.syncthing ];

        home.activation.createSyncthingFolders = lib.hm.dag.entryAfter [ "writeBoundary" ] (
          lib.concatMapStrings (folder: ''
            run ${pkgs.coreutils}/bin/mkdir -p ${lib.escapeShellArg "${config.home.homeDirectory}/${folder}"}
          '') cfg.folders
        );

        services.syncthing = {
          enable = true;
          key = "${secretRoot}/key";
          cert = "${secretRoot}/cert";
          overrideDevices = true;
          overrideFolders = true;

          settings = {
            devices = lib.mapAttrs (
              _: device:
              {
                inherit (device) id name;
              }
              // lib.optionalAttrs (device.addresses != [ ]) { inherit (device) addresses; }
            ) peers;

            folders = lib.listToAttrs (
              map (
                folder:
                lib.nameValuePair folder {
                  id = "${user.userName}-${lib.toLower folder}";
                  label = folder;
                  path = "~/${folder}";
                  devices = builtins.attrNames peers;
                }
              ) cfg.folders
            );

            options = {
              globalAnnounceEnabled = false;
              localAnnounceEnabled = true;
              localAnnouncePort = cfg.discoveryPort;
              localAnnounceMCAddr = "[ff12::8384]:${toString cfg.discoveryPort}";
              relaysEnabled = false;
              natEnabled = false;
              urAccepted = -1;
              autoUpgradeIntervalH = 0;
              startBrowser = false;
              listenAddresses = [
                "tcp://0.0.0.0:${toString cfg.listenPort}"
                "quic://0.0.0.0:${toString cfg.listenPort}"
              ];
            };
          };
        };
      };
  };
}
