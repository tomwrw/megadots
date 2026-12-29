_: {
  den.aspects.nextcloud-client = {
    persistHome.directories = [
      ".config/Nextcloud"
      ".local/share/Nextcloud"
      "Nextcloud"
    ];

    homeManager =
      { pkgs, ... }:
      let
        # Qt file dialogs need GTK3's schema on XDG_DATA_DIRS under GNOME.
        nextcloud = pkgs.symlinkJoin {
          name = "nextcloud-client-gtk-schemas";
          paths = [ pkgs.nextcloud-client ];
          nativeBuildInputs = [ pkgs.makeWrapper ];
          postBuild = ''
            wrapProgram $out/bin/nextcloud \
              --prefix XDG_DATA_DIRS : ${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}
          '';
        };
      in
      {
        services.nextcloud-client = {
          enable = true;
          package = nextcloud;
          startInBackground = true;
        };

        home.packages = [ nextcloud ];
      };
  };
}
