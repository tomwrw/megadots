{ inputs, lib, ... }:
let
  fonts = pkgs: {
    monospace = {
      package = pkgs.adwaita-fonts;
      name = "Adwaita Mono";
    };
    sansSerif = {
      package = pkgs.adwaita-fonts;
      name = "Adwaita Sans";
    };
    serif = {
      package = pkgs.adwaita-fonts;
      name = "Adwaita Sans";
    };
    emoji = {
      package = pkgs.noto-fonts-color-emoji;
      name = "Noto Color Emoji";
    };
    sizes.applications = 11;
  };

  cursor = pkgs: {
    package = pkgs.adwaita-icon-theme;
    name = "Adwaita";
    size = 24;
  };

  look = pkgs: cfg: {
    enable = true;
    autoEnable = true;
    base16Scheme = "${pkgs.base16-schemes}/share/themes/${cfg.scheme}.yaml";
    image = cfg.wallpaper;
    inherit (cfg) polarity;
    fonts = fonts pkgs;
    cursor = cursor pkgs;
  };
in
{
  flake-file.inputs.stylix = {
    url = "github:nix-community/stylix";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.flake-parts.follows = "flake-parts";
  };

  # Theme both the machine and every user session from the host's settings.
  den.aspects.stylix = {
    settings = {
      scheme = lib.mkOption {
        type = lib.types.str;
        default = "rose-pine-moon";
        description = "A base16-schemes theme name.";
        example = "gruvbox-dark-hard";
      };
      wallpaper = lib.mkOption {
        type = lib.types.path;
        default = ../../../assets/wallpaper/samuri.jpg;
        description = "The wallpaper, which Stylix also reads the palette's accents against.";
      };
      polarity = lib.mkOption {
        type = lib.types.enum [
          "dark"
          "light"
        ];
        default = "dark";
        description = "Whether the theme is dark or light. GNOME's color-scheme follows it.";
      };
    };

    provides.to-users.homeManager =
      { host, pkgs, ... }:
      {
        imports = [ inputs.stylix.homeModules.stylix ];

        stylix = look pkgs host.settings.stylix // {
          overlays.enable = false;
          targets = {
            firefox = {
              firefoxGnomeTheme.enable = true;
              profileNames = [ "default" ];
            };
            qt.enable = false;
            river.enable = false;
          };
        };
      };

    nixos =
      { host, pkgs, ... }:
      {
        imports = [ inputs.stylix.nixosModules.stylix ];

        stylix = look pkgs host.settings.stylix // {
          # Both halves are imported explicitly; Stylix's auto-import would evaluate them twice.
          homeManagerIntegration.autoImport = false;
          targets.qt.enable = false;
        };
      };
  };
}
