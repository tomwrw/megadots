_: {
  # VSCodium with a fully declarative extension list and no mutable extension
  # directory.
  den.aspects.vscodium = {
    # Three separate directories, and missing any one of them costs something
    # that looks like a different bug entirely.
    persistHome.directories = [
      # Extension state: auth tokens, recently opened, workspace storage.
      ".config/VSCodium"

      # The *data folder*, which is not the config directory. Holds argv.json,
      # the cli directory and the first-run bookkeeping - without it every boot
      # is a first run, with no icons or highlighting on nix files until the
      # editor is quit and reopened.
      #
      # The extensions symlink Home Manager writes in here is fine inside a
      # persisted directory: activation replaces it every boot, so the copy in
      # /persist is only ever a stale pointer between generations.
      ".vscode-oss"

      # Application-scoped storage, a *third* location, and the one that holds
      # workspace trust:
      #
      #   .vscode-oss-shared/sharedStorage/state.vscdb
      #     content.trust.model.key -> {"uriTrustInfo":[{ ..., "trusted":true}]}
      #
      # VSCodium keeps it outside the user-data-dir entirely - the data folder
      # name with "-shared" appended - so persisting the config directory does
      # not cover it. Lose it and the first launch after a reboot asks whether
      # this repo is trusted, and an untrusted folder opens in Restricted Mode
      # with every code-running extension disabled.
      ".vscode-oss-shared"
    ];

    homeManager =
      { lib, pkgs, ... }:
      let
        # OpenCode's own extension, which nixpkgs does not package. Built from
        # the Open VSX release - VSCodium's marketplace - rather than the
        # Microsoft one, and pinned by hash like everything else here. All it
        # does is open a terminal running 'opencode' from PATH, so the CLI it
        # drives is the opencode aspect's, whatever version that is.
        opencode =
          let
            version = "1.0.1";
          in
          pkgs.vscode-utils.buildVscodeMarketplaceExtension {
            mktplcRef = {
              publisher = "sst-dev";
              name = "opencode";
              inherit version;
            };
            vsix = pkgs.fetchurl {
              url = "https://open-vsx.org/api/sst-dev/opencode/${version}/file/sst-dev.opencode-${version}.vsix";
              # .vsix, the only name the unpack hook recognises.
              name = "sst-dev-opencode-${version}.vsix";
              hash = "sha256-NyBnZDfgDY97F/9v22gTe9VwnuVy7SZc10ahxwpy3sY=";
            };
          };
      in
      {
        programs.vscodium = {
          enable = true;

          # Same stance as users.mutableUsers: the list below is the only source
          # of truth. Left mutable, anything installed from the UI lands in
          # ~/.vscode-oss/extensions and disappears on the next boot with no
          # error, the way a missing persist entry always does.
          mutableExtensionsDir = false;

          profiles.default = {
            extensions = [
              pkgs.vscode-extensions.jnoortheen.nix-ide
              opencode
              pkgs.vscode-extensions.nefrob.vscode-just-syntax
              pkgs.vscode-extensions.budparr.language-hugo-vscode
              pkgs.vscode-extensions.tamasfe.even-better-toml
              pkgs.vscode-extensions.yzhang.markdown-all-in-one
              pkgs.vscode-extensions.davidanson.vscode-markdownlint
              pkgs.vscode-extensions.redhat.vscode-yaml
              pkgs.vscode-extensions.ecmel.vscode-html-css
              pkgs.vscode-extensions.naumovs.color-highlight
              pkgs.vscode-extensions.formulahendry.auto-rename-tag
              pkgs.vscode-extensions.esbenp.prettier-vscode
            ];

            # No CSS or SCSS extension: VSCodium has both built in, and Prettier
            # above formats them. syler.sass-indented is not in nixpkgs anyway,
            # and with mutableExtensionsDir off an unpackaged extension is not
            # an option.

            # Nix IDE ships with the language server off, so without this the
            # extension is syntax highlighting and nothing else. The paths are
            # store paths on purpose: the defaults are the bare names "nixd" and
            # "nixfmt", resolved against whatever PATH the desktop entry started
            # VSCodium with.
            userSettings = {
              "nix.enableLanguageServer" = true;
              "nix.serverPath" = lib.getExe pkgs.nixd;
              "nix.formatterPath" = lib.getExe pkgs.nixfmt;
              "git.enableSmartCommit" = true;
              "git.confirmSync" = false;
              "[css]"."editor.defaultFormatter" = "esbenp.prettier-vscode";
              "[scss]"."editor.defaultFormatter" = "esbenp.prettier-vscode";
              "[markdown]"."editor.defaultFormatter" = "esbenp.prettier-vscode";
              "[yaml]"."editor.defaultFormatter" = "esbenp.prettier-vscode";
              "[json]"."editor.defaultFormatter" = "esbenp.prettier-vscode";
            };
          };
        };
      };
  };
}
