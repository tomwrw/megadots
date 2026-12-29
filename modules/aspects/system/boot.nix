{ inputs, ... }:
{
  flake-file.inputs.lanzaboote = {
    url = "github:nix-community/lanzaboote";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.boot = {
    nixos.boot.loader = {
      efi.canTouchEfiVariables = true;
      timeout = 10;
      systemd-boot.configurationLimit = 8;
      # Prevent console users from editing kernel parameters past Secure Boot.
      systemd-boot.editor = false;
    };

    systemd-boot.nixos.boot.loader.systemd-boot.enable = true;

    lanzaboote = {
      nixos =
        { pkgs, ... }:
        {
          imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

          boot.lanzaboote = {
            enable = true;
            pkiBundle = "/var/lib/sbctl";
            autoGenerateKeys.enable = true;
            autoEnrollKeys = {
              enable = true;
              autoReboot = true;
            };
            # Keep the default: allowUnsigned follows autoGenerateKeys, which lets
            # a from-scratch deploy boot unsigned images until first-boot signing.
          };

          environment.systemPackages = [ pkgs.sbctl ];
        };

      persist.directories = [ "/var/lib/sbctl" ];
    };
  };
}
