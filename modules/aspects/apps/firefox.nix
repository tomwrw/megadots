{ inputs, ... }:
{
  flake-file.inputs.firefox-addons = {
    url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.firefox.persistHome.directories = [
    ".config/mozilla/firefox"
    ".cache/mozilla"
  ];

  den.aspects.firefox.homeManager =
    { pkgs, ... }:
    {
      programs.firefox = {
        enable = true;
        policies = {
          AppAutoUpdate = false;
          BackgroundAppUpdate = false;
          DontCheckDefaultBrowser = true;
          DisableTelemetry = true;
          DisableFirefoxStudies = true;
          DisablePocket = true;
          DisableFirefoxScreenshots = true;
          DisableForgetButton = true;
          DisableMasterPasswordCreation = true;
          DisplayBookmarksToolbar = "never";
          DisplayMenuBar = "never";
          PasswordManagerEnabled = false;
          OfferToSaveLogins = false;
          AutofillAddressEnabled = false;
          AutofillCreditCardEnabled = false;
          OverrideFirstRunPage = "";
          PictureInPicture.Enabled = false;
          PromptForDownloadLocation = false;
          HardwareAcceleration = true;
          TranslateEnabled = true;
          Homepage.StartPage = "previous-session";
          UserMessaging = {
            UrlbarInterventions = false;
            SkipOnboarding = true;
          };
          FirefoxSuggest = {
            WebSuggestions = false;
            SponsoredSuggestions = false;
            ImproveSuggest = false;
          };
          EnableTrackingProtection = {
            Value = true;
            Cryptomining = true;
            Fingerprinting = true;
          };
          FirefoxHome = {
            Search = true;
            TopSites = false;
            SponsoredTopSites = false;
            Highlights = false;
            Pocket = false;
            SponsoredPocket = false;
            Snippets = false;
          };
          Handlers.schemes.vscode = {
            action = "useSystemDefault";
            ask = false;
          };
          Handlers.schemes.element = {
            action = "useSystemDefault";
            ask = false;
          };

          Preferences = {
            "browser.urlbar.suggest.searches" = true;
            "browser.urlbar.shortcuts.bookmarks" = false;
            "browser.urlbar.shortcuts.history" = false;
            "browser.urlbar.shortcuts.tabs" = false;
            "browser.urlbar.placeholderName" = "ddg";
            "browser.urlbar.placeholderName.private" = "ddg";
            "browser.aboutConfig.showWarning" = false;
            "browser.warnOnQuitShortcut" = false;
            "browser.tabs.loadInBackground" = true;
            "media.ffmpeg.vaapi.enabled" = true;
            "browser.in-content.dark-mode" = true;
            "ui.systemUsesDarkTheme" = true;
            "extensions.update.enabled" = false;
            "widget.use-xdg-desktop-portal.file-picker" = 1;
            "signon.management.page.breach-alerts.enabled" = false;
            "extensions.formautofill.creditCards.enabled" = false;
          };
        };

        globalExtensions =
          with inputs.firefox-addons.packages.${pkgs.stdenv.hostPlatform.system};
          let
            pinned = {
              default_area = "navbar";
              private_browsing = true;
            };
          in
          [
            {
              package = multi-account-containers;
              settings = pinned;
            }
            {
              package = ublock-origin;
              settings = pinned;
            }
          ];

        profiles.default = {
          isDefault = true;

          search = {
            force = true;
            default = "ddg";
            engines = {
              google.metaData.hidden = true;
              bing.metaData.hidden = true;
              ebay.metaData.hidden = true;
              amazondotcom-us.metaData.hidden = true;
              wikipedia.metaData.hidden = true;
            };
          };
        };
      };

      xdg.mimeApps.enable = true;
      xdg.mimeApps.defaultApplications = {
        "x-scheme-handler/http" = [ "firefox.desktop" ];
        "x-scheme-handler/https" = [ "firefox.desktop" ];
        "text/html" = [ "firefox.desktop" ];
        "application/pdf" = [ "firefox.desktop" ];
      };
    };
}
