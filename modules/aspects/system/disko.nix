{ inputs, lib, ... }:
{
  flake-file.inputs.disko = {
    url = "github:nix-community/disko";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # LUKS-on-btrfs beneath a tmpfs root; persistent state lives in the persist subvolume.
  den.aspects.disko = {
    settings = {
      device = lib.mkOption {
        type = lib.types.str;
        description = "Stable /dev/disk/by-id path of the system disk (no partition suffix).";
        example = "/dev/disk/by-id/nvme-MODEL_SERIAL";
      };
      swapSize = lib.mkOption {
        type = lib.types.str;
        default = "8G";
        description = "btrfs swapfile size.";
      };
    };

    nixos =
      { host, ... }:
      let
        cfg = host.settings.disko;
      in
      {
        imports = [ inputs.disko.nixosModules.disko ];

        disko.devices = {
          nodev."/" = {
            fsType = "tmpfs";
            mountOptions = [
              "defaults"
              "size=25%"
              "mode=755"
            ];
          };

          disk.main = {
            type = "disk";
            inherit (cfg) device;
            content = {
              type = "gpt";
              partitions = {
                ESP = {
                  size = "1024M";
                  type = "EF00";
                  content = {
                    type = "filesystem";
                    format = "vfat";
                    mountpoint = "/boot";
                    mountOptions = [ "umask=0077" ];
                  };
                };
                luks = {
                  size = "100%";
                  content = {
                    type = "luks";
                    name = "crypted";
                    settings = {
                      allowDiscards = true;
                      bypassWorkqueues = true;
                    };
                    content = {
                      type = "btrfs";
                      extraArgs = [ "-f" ];

                      subvolumes = {
                        "/nix" = {
                          mountpoint = "/nix";
                          mountOptions = [
                            "subvol=nix"
                            "compress=zstd:1"
                            "noatime"
                          ];
                        };
                        "/persist" = {
                          mountpoint = host.persistRoot;
                          mountOptions = [
                            "subvol=persist"
                            "compress=zstd:1"
                            "noatime"
                          ];
                        };
                        "/swap" = {
                          swap.swapfile.size = cfg.swapSize;
                          mountpoint = "/swap";
                          mountOptions = [ "noatime" ];
                        };
                      };
                    };
                  };
                };
              };
            };
          };
        };

        # Activation reads the sops age key from the persist store, so it must be mounted in initrd.
        fileSystems.${host.persistRoot}.neededForBoot = true;
      };
  };
}
