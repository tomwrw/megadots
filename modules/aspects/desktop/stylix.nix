{ inputs, ... }:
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

  # One entry per scope is the only sane state: empty means nothing emitted the
  # attribute, more than one means two aspects are claiming the look and the
  # winner would be whichever den collected first. A user who sets their own
  # theme still holds one entry - their own replaces the host's rather than
  # joining it (den/attributes.nix, den.policies.theme).
  pick = lib: theme: if theme == [ ] then null else lib.head theme;

  guard = lib: theme: [
    {
      assertion = lib.length theme == 1;
      message = "desktop.stylix: the theme attribute pool holds ${toString (lib.length theme)} entries, not one. The host's is set by roles/workstation.nix; a user may set their own in modules/users/<user>.";
    }
  ];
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
  # every user's session on it. Which scheme and which wallpaper come from the
  # theme attribute; this file owns the wiring and none of the taste.
  #
  # The host owns the look. The machine half below reads the host's own theme,
  # so the greeter is the same whoever logs in. Each session reads its user's
  # pool: a user with no theme of their own inherits the host's, one who sets
  # it changes their session and nothing else.
  #
  # The session half reaches every user through provides.to-users, so a user
  # does not include this aspect - being on a host that takes it is enough.
  den.aspects.stylix.provides.to-users.homeManager =
    {
      lib,
      pkgs,
      theme,
      ...
    }:
    let
      chosen = pick lib theme;
    in
    {
      imports = [ inputs.stylix.homeModules.stylix ];

      config = lib.mkMerge [
        { assertions = guard lib theme; }

        (lib.mkIf (chosen != null) {
          stylix = {
            enable = true;
            autoEnable = true;
            # Home Manager borrows the host's pkgs through useGlobalPkgs, so an
            # overlay here rebuilds packages the system already has.
            overlays.enable = false;
            base16Scheme = "${pkgs.base16-schemes}/share/themes/${chosen.scheme}.yaml";
            image = chosen.wallpaper;
            inherit (chosen) polarity;
            fonts = fonts pkgs;
            cursor = cursor pkgs;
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
        })
      ];
    };

  # The machine half, at host scope, so it reads the host's pool. The guard is
  # repeated here so a host that takes stylix without a theme is an error rather
  # than an unthemed machine.
  #
  # homeManagerIntegration.autoImport is off, and has to be. Left on, Stylix
  # pushes its own Home Manager module into home-manager.sharedModules while the
  # block above imports the same module through den; the module system keys the
  # two differently, evaluates both, and eval dies on 'stylix.base16' being
  # read-only and set twice. Turning it off also drops followSystem, which is no
  # loss: both halves read one attribute and set the same values.
  den.aspects.stylix.nixos =
    {
      lib,
      pkgs,
      theme,
      ...
    }:
    let
      chosen = pick lib theme;
    in
    {
      imports = [ inputs.stylix.nixosModules.stylix ];

      config = lib.mkMerge [
        { assertions = guard lib theme; }

        (lib.mkIf (chosen != null) {
          stylix = {
            enable = true;
            autoEnable = true;
            homeManagerIntegration.autoImport = false;
            base16Scheme = "${pkgs.base16-schemes}/share/themes/${chosen.scheme}.yaml";
            image = chosen.wallpaper;
            inherit (chosen) polarity;
            fonts = fonts pkgs;
            cursor = cursor pkgs;
            # Off for the same reason as the session half, and it has to be said
            # twice because targets are per scope. autoEnable turns it on at
            # system level and costs +44 MiB of Qt5 platform theme (qtbase 5.15,
            # adwaita-qt, qgnomeplatform) to theme applications neither host
            # installs.
            targets.qt.enable = false;
          };
        })
      ];
    };
}
