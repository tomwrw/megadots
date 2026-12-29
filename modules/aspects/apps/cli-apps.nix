_: {
  den.aspects.cli-apps.homeManager =
    { pkgs, ... }:
    {
      programs.eza.enable = true;

      home.packages = [
        pkgs.bc
        pkgs.fastfetch
        pkgs.ncdu
        pkgs.nix-diff
        pkgs.nix-output-monitor
        pkgs.nixd
        pkgs.nixfmt
        pkgs.nvd

        (pkgs.writeShellApplication {
          name = "hstat";
          runtimeInputs = [ pkgs.curl ];
          text = ''
            curl -o /dev/null --silent --head --write-out '%{http_code}\n' "$1"
          '';
        })
      ];
    };
}
