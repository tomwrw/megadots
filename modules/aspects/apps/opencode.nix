_: {
  den.aspects.opencode = {
    persistHome.directories = [
      ".local/share/opencode"
      ".local/state/opencode"
      ".config/opencode"
      ".cache/opencode"
      ".config/ai.opencode.desktop"
    ];

    homeManager =
      { pkgs, lib, ... }:
      {
        programs.opencode = {
          enable = true;
          mutableSettings = true;
          # OpenCode 2 reads cli.json, not tui.json; keep Stylix's theme selecting via cli.
          tui = lib.mkForce { };
          cli.theme = {
            name = "stylix";
            mode = "dark";
          };
        };

        home.packages = [ pkgs.opencode-desktop ];
      };
  };
}
