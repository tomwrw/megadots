{ den, lib, ... }:
{
  # Syncthing, wired to whatever device mesh the syncthing-peer pipe hands it.
  # Knows no fleet of its own.
  den.aspects.syncthing = {
    # Per host, set in the roster. Read here and by the producer half of the
    # mesh in den/attributes.nix, which is the one place outside this aspect that
    # needs them: every host announces itself, whether or not a user on it runs
    # Syncthing.
    settings = {
      enable = lib.mkEnableOption "participation in the Syncthing mesh" // {
        default = true;
      };
      # No default. A host that takes part has to say who it is, so leaving it
      # out fails eval with this option's path instead of dropping the machine
      # out of every other device list.
      id = lib.mkOption {
        type = lib.types.str;
        description = "This host's Syncthing device ID (must match its provisioned cert).";
      };
      # Where the synced tree lives, relative to the home. The default is
      # Syncthing's own (~/Sync); this fleet's choice is set in the roster.
      folder = lib.mkOption {
        type = lib.types.str;
        default = "Sync";
        description = "Home-relative path of the synced folder.";
        example = "Documents/Sync";
      };
    };

    # The policy binds the pool at this aspect.s scope. Without it the attribute
    # argument below is an empty list and every machine ends up alone in its
    # own mesh - valid config that syncs nothing.
    #
    # sops because the key, cert and GUI password below are sops secrets. It
    # worked before only because users/tomwrw happens to include sops too; named
    # here, this aspect carries its own prerequisite. den keeps one copy when
    # both include it.
    includes = [
      den.policies.syncthing-mesh
      den.aspects.sops
    ];

    # 22000 is sync traffic, 21027 local discovery. LAN only, since relays and
    # global announce are off below. This aspect comes in at user scope, so the
    # ports reach system/networking.nix only because the host takes them (den/attributes.nix).
    firewall = {
      tcp = [ 22000 ];
      udp = [
        22000
        21027
      ];
    };

    # The synced tree is real data and has to survive the rollback. The state
    # dir is just the index database, so losing that costs a rescan rather
    # than data, but that's slow on a big folder.
    #
    # A function of the host, because which folder is a setting: den calls it
    # at this producing scope and the collector receives a plain record.
    persistHome =
      { host, ... }:
      {
        directories = [
          host.settings.syncthing.folder
          ".local/state/syncthing"
        ];
      };

    homeManager =
      {
        host,
        syncthing-peer,
        config,
        lib,
        ...
      }:
      let
        # The whole mesh, fleet hosts and external peers alike, already gathered
        # by den.policies.syncthing-mesh. One record per producer, so a name is
        # only ever written down once - and if it ever is twice (an external
        # peer named like a host, say), the assertion below says so, because
        # listToAttrs would otherwise keep the first and silently drop the
        # other device.
        names = map (p: p.name) syncthing-peer;
        duplicates = lib.unique (lib.filter (n: lib.count (x: x == n) names > 1) names);
        # addresses only when set, so a peer without any gets Syncthing's
        # "dynamic" default rather than an empty list.
        allDevices = lib.listToAttrs (
          map (
            p:
            lib.nameValuePair p.name (
              { inherit (p) id; } // lib.optionalAttrs (p.addresses != [ ]) { inherit (p) addresses; }
            )
          ) syncthing-peer
        );
      in
      {
        assertions = [
          {
            assertion = duplicates == [ ];
            message = "apps/syncthing.nix: the mesh has more than one device named ${lib.concatStringsSep ", " duplicates}; a host and an entry in fleet.externalPeers (den/hosts.nix) must not share a name.";
          }
        ];

        sops.secrets = {
          "syncthing/${host.name}/key" = { };
          "syncthing/${host.name}/cert" = { };
          "syncthing/${host.name}/guiPassword" = { };
        };

        services.syncthing = {
          enable = true;
          key = config.sops.secrets."syncthing/${host.name}/key".path;
          cert = config.sops.secrets."syncthing/${host.name}/cert".path;
          guiCredentials = {
            username = "admin";
            passwordFile = config.sops.secrets."syncthing/${host.name}/guiPassword".path;
          };
          overrideDevices = true;
          overrideFolders = true;
          settings = {
            devices = allDevices;
            options = {
              relaysEnabled = false;
              globalAnnounceEnabled = false;
              localAnnounceEnabled = true;
              natEnabled = false;
              urAccepted = -1;
            };

            # "Syncthing" is the folder ID every peer, the NAS included, has
            # agreed on - renaming it is a new folder, not a move. Only where
            # it lives on disk is a setting.
            folders.Syncthing = {
              path = "${config.home.homeDirectory}/${host.settings.syncthing.folder}";
              devices = builtins.attrNames allDevices;
              versioning = {
                type = "staggered";
                params = {
                  cleanInterval = "3600";
                  maxAge = "2592000";
                };
              };
            };
          };
        };

      };
  };
}
