{ lib, ... }:
{
  den.schema.host = {
    # No default: this is a fact about when a machine was installed, not a
    # fleet-wide preference, and the one value NixOS asks you never to change
    # afterwards. Left on den.default it was a single number every host
    # inherited, so a machine installed two releases from now would silently
    # claim it was installed at 26.05.
    options.stateVersion = lib.mkOption {
      type = lib.types.str;
      description = "The NixOS release this host was first installed with. Set once, at install, and never changed.";
      example = "26.05";
    };

    # Where the state that survives the rollback is mounted. A fact about the
    # machine's storage rather than one aspect's knob, because several read it:
    # disko mounts it, impermanence collects into it, and ephemeral-btrfs, sops
    # (its age key), openssh (host keys), gnome (monitors.xml) and the deploy
    # task name files under it that they need before or outside impermanence's
    # bind mounts. The btrfs subvolume behind it is called "persist" whatever
    # this says.
    options.persistRoot = lib.mkOption {
      type = lib.types.str;
      default = "/persist";
      description = "Mountpoint of the store that survives the rollback.";
    };

    # How far along the x86-64 microarchitecture levels this machine's CPU
    # goes. Eval cannot see the CPU - _hardware.nix only records its vendor - so
    # this is declared, like the disk and the LAN interface. Check it on the
    # machine: '/lib64/ld-linux-x86-64.so.2 --help | grep supported'. Read by
    # what is built for a level (Proton-CachyOS v3) and by the Zen 4 kernel
    # guard. 1 is any x86-64, the default no CPU can fail.
    options.x86_64Level = lib.mkOption {
      type = lib.types.ints.between 1 4;
      default = 1;
      description = "Highest x86-64 microarchitecture level (x86-64-v1 to v4) the CPU supports.";
    };
  };

  # The load-bearing line in this file, and the one with no error to guide you
  # if it goes wrong. Every user gets both classes:
  #
  # - "homeManager" is the only thing that activates den's home-manager
  #   battery. Narrow this list and every user's Home Manager config stops
  #   being built, silently - no eval error, just a system with none of it.
  # - "user" is the NixOS-side class. It's what makes the `user` block in
  #   users/tomwrw/tomwrw.nix apply, which is where the account itself and its
  #   hashedPasswordFile come from.
  #
  # mkDefault so an individual user can still narrow it - a service account
  # with no home would set classes = [ "user" ].
  den.schema.user.config.classes = lib.mkDefault [
    "homeManager"
    "user"
  ];
}
