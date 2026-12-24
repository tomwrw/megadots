{ lib, ... }:
{
  # Syncthing peers this config doesn't build. They can't live in den.hosts,
  # which describes whole machines and turns each entry into a
  # nixosConfiguration; the TrueNAS box is just a device ID to trust, paired by
  # hand in its own GUI.
  #
  # Declared here rather than in the syncthing aspect because this is roster
  # data - which machines I own and how they find each other. attributes.nix
  # appends what's here onto the peer pipe.
  options.fleet.externalPeers = lib.mkOption {
    default = { };
    description = "Syncthing peers outside the den fleet, keyed by device name.";
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          id = lib.mkOption {
            type = lib.types.str;
            description = "The peer's Syncthing device ID.";
          };
          addresses = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = ''
              Explicit addresses, for a peer local discovery can't find. Left
              empty, Syncthing falls back to its own "dynamic" default.
            '';
          };
        };
      }
    );
  };

  # The sops recipients that are not a host's own. A host's is its
  # settings.sops.recipient below; flake/sops-config.nix renders .sops.yaml from
  # both, so which files exist and who may read each comes from the roster.
  options.fleet.sops = {
    users = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      description = "Each user's age recipient, keyed by user name. Their own file and every host file they are on are encrypted to it.";
    };
    recovery = lib.mkOption {
      type = lib.types.listOf (
        lib.types.submodule {
          options = {
            name = lib.mkOption {
              type = lib.types.str;
              description = "Anchor name in .sops.yaml.";
            };
            recipient = lib.mkOption {
              type = lib.types.str;
              description = "The age recipient.";
            };
          };
        }
      );
      default = [ ];
      description = "Recipients every secrets file is also encrypted to, so it can be recovered without any host or user key. In order.";
    };
  };

  config = {
    # Addresses are pinned rather than left dynamic. Relays and global discovery
    # are off, so the only thing that could locate a peer is a local announce on
    # 21027, and an appliance running Syncthing in a container often can't
    # broadcast onto the LAN at all.
    fleet.externalPeers = {
      nas = {
        # TrueNAS Syncthing GUI: Actions > Show ID.
        id = "F7JXVJN-DXADY4D-OGQGPUG-ENDQEDW-5PROBMK-E37HIYE-6OJ4HKW-25W4YQX";
        addresses = [ "tcp://syncthing.extranet.casa:20978" ];
      };
    };

    # Public age recipients - the private halves live on the USB.
    fleet.sops = {
      users.tomwrw = "age1l9qj6yujk9ezcepenlwx5knpyrrefw9d0304u73k7gunztmu9uvqcyv2tj";
      # Token2 FIDO2 recovery recipients (age-plugin-fido2-hmac); decryption
      # needs the physical token + PIN + the identity stub from the USB stick.
      recovery = [
        {
          name = "fido2-primary";
          recipient = "age16jxva560hz7y8etu7su98vs6krt7fwnyzfuc7ly59svc9w2xeq6skqxq0f";
        }
        {
          name = "fido2-backup";
          recipient = "age1nleypjj6d0c5mkdnq6ua4ca6kpgu5r0htknl3l0elly6uvu704sqgdfzru";
        }
      ];
    };

    den.hosts.x86_64-linux = {
      endgame = {
        stateVersion = "26.05";
        # Zen 4. Verify via '/lib64/ld-linux-x86-64.so.2 --help | grep supported'.
        x86_64Level = 4;
        settings = {
          syncthing = {
            id = "O5ZE76L-VFVTOEB-LBIKRRS-LNJKJTN-SOPSNTS-NMTNUHO-OOO453I-PXDOBAI";
            folder = "Syncthing";
          };
          linux-kernel.variant = "lto-znver4";
          disko = {
            device = "/dev/disk/by-id/nvme-Sabrent_SB-RKT5-2TB_48836385600606";
            swapSize = "48G";
          };
          # Verify via 'ip -br addr' on host.
          networking = {
            lanInterface = "enp8s0";
            lanSubnets = [ "10.20.0.0/16" ];
          };
          gnome.xkbLayout = "gb";
          sops.recipient = "age1hwdpgjlttsgxlu0qtqd4x752tx3ucn8n6ghc3etwnmru430ugcvquv4kkg";
        };
        users.tomwrw = { };
      };

      flatmate = {
        stateVersion = "26.05";
        settings = {
          syncthing = {
            id = "PSSB5YD-TVF4BXM-RH4E5DY-NZYON6Y-LKBBBGL-HHNIB2T-K6QRHIM-FTHKUAF";
            folder = "Syncthing";
          };
          disko = {
            device = "/dev/disk/by-id/nvme-KBG40ZPZ512G_TOSHIBA_MEMORY_89R201INNLAP";
            swapSize = "24G";
          };
          # Verify via 'ip -br addr' on host.
          networking = {
            lanInterface = "wlp0s20f3";
            lanSubnets = [ "10.20.0.0/16" ];
          };
          gnome.xkbLayout = "gb";
          sops.recipient = "age16v6x8zjr8q3mhavct60resfte35xd4e624pu263zk938c9e7m4ys8e2qwm";
        };
        users.tomwrw = { };
      };
    };
  };
}
