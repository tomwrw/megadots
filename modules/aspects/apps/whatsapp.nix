_: {
  # A WhatsApp desktop client.
  den.aspects.whatsapp = {
    persistHome.directories = [ ".local/share/karere" ];

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [ pkgs.karere ];
      };
  };
}
