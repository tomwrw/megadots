{ den, ... }:
{
  # Steam, including Proton and a persisted game library.
  den.aspects.steam = {
    includes = [
      (den.batteries.unfree [
        "steam"
        "steam-unwrapped"
      ])
    ];

    nixos =
      { pkgs, ... }:
      {
        programs.steam = {
          enable = true;
          # Both, not one: Proton-CachyOS carries the newer upstream base and
          # the CachyOS patches, GE-Proton the media codecs and per-game fixes
          # it has always carried. Steam picks per game, so the choice stays in
          # the game's properties rather than here. Both are upstream's own
          # release tarballs, repackaged by nixpkgs - nothing to build, and no
          # third-party cache to trust.
          extraCompatPackages = [
            pkgs.proton-ge-bin
            pkgs.proton-cachyos-bin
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
