_: {
  den.aspects.proton-suite = {
    persistHome.directories = [ ".config/Proton" ];

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [ pkgs.proton-vpn ];
      };
  };
}
