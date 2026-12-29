{ inputs, ... }:
{
  den.aspects.keepassxc = {
    persistHome.directories = [ ".local/state/keepassxc" ];

    homeManager =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      lib.mkMerge [
        {
          programs.keepassxc.enable = true;
          programs.keepassxc.settings.Browser = {
            Enabled = true;
            UpdateBinaryPath = false;
          };
        }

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
