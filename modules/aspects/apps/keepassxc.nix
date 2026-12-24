{ inputs, ... }:
{
  # KeePassXC, and its browser add-on in Firefox.
  den.aspects.keepassxc = {
    # The local config, kept apart from keepassxc.ini: recently opened
    # databases, the last one opened, window geometry. The ini itself is not
    # persisted, because Home Manager writes it below. The database files are
    # wherever you save them, so put them under a persisted directory.
    persistHome.directories = [
      ".local/state/keepassxc"
    ];

    homeManager =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      lib.mkMerge [
        {
          # Also registers KeePassXC's native messaging manifest with Firefox,
          # which is what lets the add-on talk to the app.
          programs.keepassxc.enable = true;

          # Non-empty settings make keepassxc.ini a read-only link into the
          # store, so changes made in the GUI are not saved and KeePassXC
          # reports an access error for the file (HM #8257). Set options here
          # instead. UpdateBinaryPath is off so KeePassXC does not try to
          # rewrite the manifest Home Manager installed.
          programs.keepassxc.settings.Browser = {
            Enabled = true;
            UpdateBinaryPath = false;
          };
        }

        # The add-on, appended to apps/firefox.nix's list the same way
        # proton-suite does it, and only where Firefox is on.
        (lib.mkIf config.programs.firefox.enable {
          programs.firefox.globalExtensions = [
            {
              package = inputs.firefox-addons.packages.${pkgs.stdenv.hostPlatform.system}.keepassxc-browser;
              settings = {
                default_area = "navbar";
                private_browsing = true;
              };
            }
          ];
        })
      ];
  };
}
