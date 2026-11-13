_: {
  # A set of command-line tools that replace or supplement the coreutils
  # defaults. nh and its helpers are apps/nh.nix.
  den.aspects.cli-apps.homeManager =
    { pkgs, ... }:
    {
      # eza goes through its Home Manager module and not home.packages:
      # programs.eza sets up the ls aliases, see apps/shell.nix.
      programs.eza.enable = true;

      home.packages = [
        pkgs.bc # arbitrary-precision calculator
        pkgs.fastfetch # system info
        pkgs.ncdu # disk usage analyzer
        pkgs.nix-diff # compare derivations
        pkgs.nix-output-monitor # nicer build logs
        pkgs.nixd # Nix language server
        pkgs.nixfmt # Nix formatter
        pkgs.nvd # Nix version diff

        # A script rather than an alias, so shellcheck runs over it at build
        # time.
        (pkgs.writeShellApplication {
          name = "hstat";
          runtimeInputs = [ pkgs.curl ];
          # Was an alias, which is why it never worked: an alias is literal
          # text, so $1 expanded to nothing in an interactive shell and curl
          # got a stray empty argument instead of the URL.
          text = ''
            curl -o /dev/null --silent --head --write-out '%{http_code}\n' "$1"
          '';
        })
      ];
    };
}
