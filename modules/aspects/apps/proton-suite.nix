{ inputs, ... }:
{
  # The Proton Pass and VPN desktop clients, and Proton Pass in the browser.
  den.aspects.proton-suite = {
    # UNVERIFIED: session and login state for both apps. Check 'ls ~/.config'
    # after first run.
    persistHome.directories = [
      ".config/Proton"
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
          home.packages = [
            pkgs.proton-pass
            pkgs.proton-vpn
          ];
        }

        # The browser add-on travels with the service rather than with the
        # browser, so a user who takes Firefox without Proton gets Firefox
        # without it. Appended to apps/firefox.nix's policy-installed list,
        # pinned the same way, and only where that aspect turned Firefox on -
        # otherwise this would enable nothing and install an add-on into a
        # browser that is not there.
        (lib.mkIf config.programs.firefox.enable {
          programs.firefox.globalExtensions = [
            {
              package = inputs.firefox-addons.packages.${pkgs.stdenv.hostPlatform.system}.proton-pass;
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
