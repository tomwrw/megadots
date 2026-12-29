{ inputs, ... }:
{
  den.aspects.proton-suite = {
    persistHome.directories = [ ".config/Proton" ];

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
