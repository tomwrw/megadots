_: {
  # The Element Matrix client.
  den.aspects.element = {
    persistHome.directories = [ ".config/Element" ];

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [ pkgs.element-desktop ];
      };
  };
}
