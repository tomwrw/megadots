_: {
  den.aspects.minecraft = {
    persistHome.directories = [ ".local/share/PrismLauncher" ];

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [ pkgs.prismlauncher ];
      };
  };
}
