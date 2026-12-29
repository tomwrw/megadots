_: {
  den.aspects.fonts = {
    nixos =
      { pkgs, ... }:
      {
        fonts.packages = [
          pkgs.adwaita-fonts
          pkgs.dejavu_fonts
          pkgs.fira-code
          pkgs.hack-font
          pkgs.ibm-plex
          pkgs.inconsolata
          pkgs.liberation_ttf
          pkgs.nerd-fonts.dejavu-sans-mono
          pkgs.nerd-fonts.caskaydia-mono
          pkgs.noto-fonts
          pkgs.noto-fonts-color-emoji
          pkgs.roboto
          pkgs.roboto-mono
          pkgs.source-code-pro
        ];
      };

    provides.to-users.persistHome.directories = [ ".cache/fontconfig" ];
  };
}
