{ inputs, lib, ... }:
{
  flake-file.inputs.disko = {
    url = "github:nix-community/disko";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # A declarative LUKS-on-btrfs layout with subvolumes and a swapfile, on the
  # disk and at the swap size each host sets as settings.disko in the roster.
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
        # Name of the opened LUKS mapping. Bound once so the postCreateHook and
        # content.name below can't drift apart.
        luksName = "crypted";
      in
      {
        imports = [ inputs.disko.nixosModules.disko ];

        # No boot.tmp.cleanOnBoot. / comes back blank every boot anyway, so
        # there's nothing for it to clean.

        disko.devices = {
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
                      name = luksName;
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

                        # Snapshot the 'root' subvolume read-only while it's
                        # still empty. system/ephemeral-btrfs.nix restores this every
                        # boot, so it has to be taken at format time. Any later
                        # and it already has the system in it.
                        #
                        # It has to be '/mnt/root' and not '/mnt'. The plain
                        # mount lands on the top level, which by this point
                        # already holds root, nix, persist and swap as nested
                        # subvolumes, and btrfs snapshots don't recurse. Each
                        # nested subvolume comes out of the snapshot as an
                        # inode 2 placeholder (BTRFS_EMPTY_SUBVOL_DIR_OBJECTID),
                        # which the kernel makes permanently unwritable and
                        # fails with EPERM.
                        #
                        # nix, persist and swap get their real subvolumes
                        # mounted over the placeholders, so they look fine.
                        # /root does not: root.s home ends up read-only and
                        # everything that writes there breaks, down to
                        # nix-daemon losing its binary cache disk cache and
                        # rebuilding stdenv from source.
                        postCreateHook = ''
                          mount -t btrfs /dev/mapper/${luksName} /mnt
                          btrfs subvolume snapshot -r /mnt/root /mnt/root-blank
                          umount /mnt
                        '';

                        # zstd:1, what Fedora ships, rather than the level 3
                        # a bare "zstd" means. Level 3 buys a few percent of
                        # space for a noticeably slower write path; level 1
                        # decompresses at the same speed. This is only fstab -
                        # existing extents keep their level, there is no
                        # reformat, and no 'btrfs filesystem defrag -c' either,
                        # which would break the reflinks the root-blank
                        # rollback depends on.
                        subvolumes = {
                          # Rolled back to root-blank every boot. /home sits
                          # inside it on purpose: user state is opt-in through
                          # persist.home, as system state is through
                          # persist.system.
                          "/root" = {
                            mountpoint = "/";
                            mountOptions = [
                              "subvol=root"
                              "compress=zstd:1"
                              "noatime"
                            ];
                          };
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
