_: {
  # Vesktop, an alternative Discord client.
  den.aspects.vesktop = {
    persistHome.directories = [ ".config/vesktop" ];

    homeManager = _: {
      programs.vesktop.enable = true;
    };
  };
}
