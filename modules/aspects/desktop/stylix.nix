{ inputs, lib, ... }:
let
  # GNOME's own defaults, so a themed desktop still looks like the desktop it
  # is. Shared by both halves below so the session and the machine underneath it
  # cannot drift.
  #
  # Stylix's gnome target writes these three dconf keys from the values here:
  #
  #   font-name            = sansSerif  + sizes.applications      -> Adwaita Sans 11
  #   monospace-font-name  = monospace  + sizes.applications      -> Adwaita Mono 11
  #   document-font-name   = serif      + sizes.applications - 1  -> Adwaita Sans 10
  #
  # The first two are exactly what gsettings-desktop-schemas ships. The document
  # font is the one that cannot match: GNOME defaults it to Adwaita Sans 12 and
  # Stylix derives the size from sizes.applications, so it lands at 10. Not
  # worth an mkForce on the dconf key to chase.
  #
  # serif is Adwaita Sans because that is what GNOME's document font is - GNOME
  # ships no serif at all. The cost is that fontconfig's generic "serif" now
  # resolves to a sans; swap it for pkgs.dejavu_fonts / "DejaVu Serif" if
  # something that asks for a serif starts looking wrong.
  #
  # Family names verified with fc-scan, not guessed: a name fontconfig cannot
  # match fails by silently substituting DejaVu.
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

    # GNOME's interface size, and not deletable: the gnome target writes
    # font-name and monospace-font-name whatever happens, so dropping this line
    # does not fall back to GNOME's 11 - it falls back to Stylix's own default
    # of 12. Every dconf font key was a point larger than stock for exactly that
    # reason, back when the families were Stylix's DejaVu too.
    #
    # 'terminal' follows 'applications' unless set, so ghostty moves with it.
    sizes.applications = 11;
  };

  cursor = pkgs: {
    package = pkgs.adwaita-icon-theme;
    name = "Adwaita";
    size = 24;
  };

  # What both halves set from the host's settings.stylix. One function so the
  # session and the machine underneath it cannot drift.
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
  # Only the inputs this flake already has. Not 'systems', which is not a
  # top-level input here, and not the rest: base16-*, tinted-*,
  # firefox-gnome-theme and nur are the sources Stylix themes from, so
  # following those would point it at repositories that are not those themes.
  flake-file.inputs.stylix = {
    url = "github:nix-community/stylix";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.flake-parts.follows = "flake-parts";
  };

  # Theming at both scopes: the machine - GDM, the TTY palette, plymouth - and
  # every user's session on it. The look is the host's: scheme, wallpaper and
  # polarity are the settings below, whose defaults every host takes unless
  # the roster sets settings.stylix for it, and every session on the machine
  # wears the same one. This file owns the wiring.
  #
  # The session half reaches every user through provides.to-users, so a user
  # does not include this aspect - being on a host that takes it is enough.
  #
  # A static attrset with the class blocks taking host: a whole-aspect function
  # would hide the settings below from den's generator.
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
          # Home Manager borrows the host's pkgs through useGlobalPkgs, so an
          # overlay here rebuilds packages the system already has.
          overlays.enable = false;
          targets = {
            firefox = {
              firefoxGnomeTheme.enable = true;
              profileNames = [ "default" ];
            };
            # No obsidian.vaultNames here: Stylix needs the vault's absolute
            # path, and where the notes live is set with the rest of the
            # personal choices in the user's own aspect.
            qt.enable = false;
            # Nothing here runs river. autoEnable turns the target on anyway,
            # and it writes wayland.windowManager.river.settings - an option
            # Home Manager has renamed, so every eval warned about a window
            # manager no host uses.
            river.enable = false;
          };
        };
      };

    # The machine half, at host scope.
    #
    # homeManagerIntegration.autoImport is off, and has to be. Left on, Stylix
    # pushes its own Home Manager module into home-manager.sharedModules while
    # the block above imports the same module through den; the module system
    # keys the two differently, evaluates both, and eval dies on 'stylix.base16'
    # being read-only and set twice. Turning it off also drops followSystem,
    # which is no loss: both halves read the same settings and set the same
    # values.
    nixos =
      { host, pkgs, ... }:
      {
        imports = [ inputs.stylix.nixosModules.stylix ];

        stylix = look pkgs host.settings.stylix // {
          homeManagerIntegration.autoImport = false;
          # Off for the same reason as the session half, and it has to be said
          # twice because targets are per scope. autoEnable turns it on at
          # system level and costs +44 MiB of Qt5 platform theme (qtbase 5.15,
          # adwaita-qt, qgnomeplatform) to theme applications neither host
          # installs.
          targets.qt.enable = false;
        };
      };
  };
}
