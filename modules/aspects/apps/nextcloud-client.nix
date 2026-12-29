_: {
  # The Nextcloud desktop sync client, started with the graphical session and
  # living in the tray (GNOME's AppIndicator extension shows it).
  den.aspects.nextcloud-client = {
    persistHome.directories = [
      # Accounts, the server URL and the folder list (nextcloud.cfg). The login
      # token is not here; it goes to the keyring, which desktop/gnome.nix
      # already persists.
      ".config/Nextcloud"
      # The client's sync logs.
      ".local/share/Nextcloud"
      # The default local sync folder. The sync journal (.sync_*.db) sits
      # inside it, so this one directory keeps both files and sync state.
      # Choosing another folder in the setup wizard means persisting that one
      # instead.
      "Nextcloud"
    ];

    homeManager =
      { pkgs, ... }:
      let
        # On GNOME, Qt draws its file dialogs with GTK3, which aborts with
        # "Settings schema 'org.gtk.Settings.FileChooser' is not installed"
        # unless GTK3's schema is on XDG_DATA_DIRS. nixpkgs' wrapper for
        # nextcloud-client does not add it (KeePassXC's does) and the session
        # does not provide it, so picking a folder to sync crashed the client.
        # Re-wrapping the binary adds it without rebuilding the client.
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

        # The service runs the client but does not install it, so without this
        # there is no launcher entry to bring the window back. The desktop
        # entry runs plain "nextcloud", so it finds this wrapper on PATH.
        home.packages = [ nextcloud ];
      };
  };
}
