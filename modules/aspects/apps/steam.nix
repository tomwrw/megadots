{ inputs, den, ... }:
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
        # The build the CPU can run, from the host's declared x86_64Level
        # (den/schema.nix), so there is no choice to get wrong per host: v3
        # where the level allows it, the generic build everywhere else. nyx has
        # no v4 build, so a level-4 CPU takes v3 too. The v3 one is named -bin
        # since nyx renamed it; the generic build kept its name.
        protonCachyos =
          if host.x86_64Level >= 3 then chaotic.proton-cachyos-bin_x86_64_v3 else chaotic.proton-cachyos;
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
            # The build the host's x86_64Level allows; see above.
            protonCachyos
          ];
        };
        programs.gamemode.enable = true;
        hardware.steam-hardware.enable = true;

        environment.systemPackages = [ pkgs.game-devices-udev-rules ];
      };

    # Included at host scope by roles/gaming.nix, but persistHome is read in a
    # user scope - so this takes the provides.to-users route or it lands in the
    # host pool where nothing reads it.
    provides.to-users.persistHome.directories = [
      ".steam"
      ".local/share/Steam"
    ];
  };
}
