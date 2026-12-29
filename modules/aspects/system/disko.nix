{ inputs, lib, ... }:
{
  flake-file.inputs.disko = {
    url = "github:nix-community/disko";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # A declarative LUKS-on-btrfs layout with subvolumes and a swapfile, on the
  # disk and at the swap size each host sets as settings.disko in the roster,
  # under a tmpfs /.
  #
  # A static attrset with only the nixos block taking host: a whole-aspect
  # function would hide the settings below from den's generator.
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

        # No boot.tmp.cleanOnBoot. / is a tmpfs and starts empty every boot, so
        # there's nothing for it to clean.

        disko.devices = {
          # The rollback. / lives in RAM and is gone at power-off, so nothing
          # survives a boot unless impermanence binds it in from the persist
          # store. /home sits inside it on purpose: user state is opt-in through
          # persistHome, as system state is through persist.
          #
          # size caps what the unpersisted part of / can hold at a quarter of
          # RAM. tmpfs only takes what is used, and swap backs it. Nix builds
          # don't count against it - the daemon builds in /nix/var/nix/builds,
          # on the nix subvolume. mode=755, or / comes up 1777 like /tmp and
          # sshd, among others, refuses to trust anything under it.
          nodev."/" = {
            fsType = "tmpfs";
            mountOptions = [
              "defaults"
              "size=25%"
              "mode=755"
            ];
          };

          disk = {
            main = {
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
                      # .settings., not .extraOpenArgs.: disko passes settings
                      # through to boot.initrd.luks.devices, where extraOpenArgs
                      # only applies to its install-time cryptsetup open.
                      settings = {
                        # TRIM leaks which blocks are unused. Worth it for SSD
                        # life and speed.
                        allowDiscards = true;
                        # Skip dm-crypt.s queues: on NVMe they cost more latency
                        # than they buy throughput.
                        bypassWorkqueues = true;
                      };
                      content = {
                        type = "btrfs";
                        extraArgs = [ "-f" ];

                        # zstd:1, what Fedora ships, rather than the level 3
                        # a bare "zstd" means. Level 3 buys a few percent of
                        # space for a noticeably slower write path; level 1
                        # decompresses at the same speed. This is only fstab -
                        # existing extents keep their level, and there is no
                        # reformat.
                        subvolumes = {
                          "/nix" = {
                            mountpoint = "/nix";
                            mountOptions = [
                              "subvol=nix"
                              "compress=zstd:1"
                              "noatime"
                            ];
                          };
                          # The subvolume is "persist" on every host; where it
                          # mounts is the host's persistRoot.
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
                            mountOptions = [
                              "noatime"
                            ];
                          };
                        };
                      };
                    };
                  };
                };
              };
            };
          };
        };

        # impermanence asserts this too, but it belongs here where the mount is
        # declared. Activation reads the sops age key off the persist store, so
        # it has to be mounted in the initrd.
        fileSystems.${host.persistRoot}.neededForBoot = true;
      };
  };
}
