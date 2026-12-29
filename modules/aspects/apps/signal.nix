_: {
  # Signal Desktop.
  den.aspects.signal = {
    persistHome.directories = [ ".config/Signal" ];

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [ pkgs.signal-desktop ];
      };
  };
}
