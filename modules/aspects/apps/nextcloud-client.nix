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
      {
        services.nextcloud-client = {
          enable = true;
          startInBackground = true;
        };

        # The service runs the client but does not install it, so without this
        # there is no launcher entry to bring the window back.
        home.packages = [ pkgs.nextcloud-client ];
      };
  };
}
