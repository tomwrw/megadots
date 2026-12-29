_: {
  den.aspects.direnv = {
    persistHome.directories = [ ".local/share/direnv" ];

    homeManager = _: {
      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
      };
    };
  };
}
