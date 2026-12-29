_: {
  # OpenCode, both the CLI/TUI and the Electron desktop client. The desktop app
  # bundles the CLI from nixpkgs as its sidecar, so the two stay on one version.
  den.aspects.opencode = {
    # data holds auth.json (provider logins) and the session history, state
    # holds the TUI's recents and prompt history, and ai.opencode.desktop is
    # the desktop app's userData: settings, open windows and its own logs.
    #
    # config is kept for what OpenCode writes there itself - cli.json from the
    # TUI's settings, service.json, hand-made agents and commands. The Home
    # Manager links in it are replaced at every activation, so persisting the
    # directory does not pin them. cache is the language servers and npm
    # plugins OpenCode downloads, kept so a reboot does not mean fetching them
    # all again, or failing to while offline.
    persist.home.directories = [
      ".local/share/opencode"
      ".local/state/opencode"
      ".config/opencode"
      ".cache/opencode"
      ".config/ai.opencode.desktop"
    ];

    # programs.opencode rather than home.packages for the CLI: the HM module is
    # what Stylix's opencode target writes its theme through, as with obsidian.
    # The desktop client has no HM option of its own.
    homeManager =
      { pkgs, lib, ... }:
      {
        programs.opencode = {
          enable = true;

          # Leaves cli.json, tui.json and opencode.json to OpenCode, which
          # rewrites cli.json whenever a setting changes in the TUI. Home
          # Manager's own layer moves to home-manager-*.json and reaches
          # OpenCode through session variables instead, so it still loads from
          # any zsh login.
          mutableSettings = true;

          # Stylix picks its theme through tui, which OpenCode 2 ignores - it
          # replaced tui.json with cli.json and only migrates the old file once,
          # when no cli.json exists yet. The theme file Stylix writes under
          # themes/ still loads, so this only selects it the v2 way and drops
          # the dead tui layer along with its warning.
          #
          # The declarative layer wins over cli.json, so a theme picked in the
          # TUI lasts until the next launch only. Every other TUI setting sticks.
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
