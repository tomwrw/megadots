{ lib, ... }:
{
  # The sops recipients that belong to neither a host nor a user. A host's is
  # its settings.sops.recipient below and a user's is den.users.<name>.ageRecipient;
  # flake/sops-config.nix renders .sops.yaml from all three, so which files exist
  # and who may read each comes from den.
  options.fleet.sops = {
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
    # Public age recipients - the private halves live on the USB.
    fleet.sops = {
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
        # Membership only: who is on this machine is the roster's call. Who
        # they are - email, keys, uid, their per-user settings - is
        # den.users.<name> in users/<name>/default.nix, the same on every host.
        users.tomwrw = { };
      };

      flatmate = {
        stateVersion = "26.05";
        settings = {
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
