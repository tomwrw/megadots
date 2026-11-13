{
  inputs,
  den,
  lib,
  ...
}:
{
  # CachyOS/proton-cachyos is a Proton source tree, not a flake, and building it
  # is hours of wine and mingw. chaotic-cx/nyx packages the same tree and caches
  # the result, so this input is really a route to their binary.
  #
  # Deliberately not following nixpkgs: chaotic builds against its own pin, and
  # overriding it invalidates every hash their cache is keyed on, which turns
  # this back into the source build the input exists to avoid.
  flake-file.inputs.chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";

  # Steam, including Proton and a persisted game library.
  den.aspects.steam = {
    # Which Proton-CachyOS build, per host. The generic one runs anywhere;
    # x86_64_v3 is compiled for Haswell / Zen 1 and newer, and on an older CPU
    # it is an illegal instruction away from crashing - the game, not the host.
    # Eval cannot see the CPU, so the default is the one that cannot crash.
    settings.proton = lib.mkOption {
      type = lib.types.enum [
        "generic"
        "x86_64_v3"
      ];
      default = "generic";
      description = "Proton-CachyOS build: generic, or x86_64_v3 for CPUs from Haswell / Zen 1 on.";
    };

    includes = [
      (den.batteries.unfree [
        "steam"
        "steam-unwrapped"
      ])
      # Same trade as the kernel in system/linux-kernel.nix: trust nyx's cache
      # rather than build a 1.6 GiB Proton closure here.
      den.aspects.nyx-cache
    ];

    nixos =
      { host, pkgs, ... }:
      let
        chaotic = inputs.chaotic.packages.${pkgs.stdenv.hostPlatform.system};
        protonCachyos =
          {
            generic = chaotic.proton-cachyos;
            x86_64_v3 = chaotic.proton-cachyos_x86_64_v3;
          }
          .${host.settings.steam.proton};
      in
      {
        programs.steam = {
          enable = true;
          # Both, not one: Proton-CachyOS carries the newer upstream base and
          # the CachyOS patches, GE-Proton the media codecs and per-game fixes
          # it has always carried. Steam picks per game, so the choice stays in
          # the game's properties rather than here.
          extraCompatPackages = [
            pkgs.proton-ge-bin
            # The build settings.proton names; see above.
            protonCachyos
          ];
        };
        programs.gamemode.enable = true;
        hardware.steam-hardware.enable = true;

        environment.systemPackages = [ pkgs.game-devices-udev-rules ];
      };

    # Included at host scope by roles/gaming.nix, but persist.home is read in a
    # user scope - so this takes the provides.to-users route or it lands in the
    # host pool where nothing reads it.
    provides.to-users.persist.home.directories = [
      ".steam"
      ".local/share/Steam"
    ];
  };
}
