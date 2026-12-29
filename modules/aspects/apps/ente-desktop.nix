_: {
  den.aspects.ente-desktop = {
    persistHome.directories = [ ".config/ente" ];

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [ pkgs.ente-desktop ];
      };
  };
}
