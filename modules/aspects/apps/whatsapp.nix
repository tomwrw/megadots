_: {
  den.aspects.whatsapp = {
    persistHome.directories = [ ".local/share/karere" ];

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [ pkgs.karere ];
      };
  };
}
