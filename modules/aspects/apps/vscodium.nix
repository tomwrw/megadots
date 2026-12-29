_: {
  den.aspects.vscodium = {
    persistHome.directories = [
      ".config/VSCodium"
      ".vscode-oss"
      ".vscode-oss-shared"
    ];

    homeManager =
      { lib, pkgs, ... }:
      let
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
              name = "sst-dev-opencode-${version}.vsix";
              hash = "sha256-NyBnZDfgDY97F/9v22gTe9VwnuVy7SZc10ahxwpy3sY=";
            };
          };
      in
      {
        programs.vscodium = {
          enable = true;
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
