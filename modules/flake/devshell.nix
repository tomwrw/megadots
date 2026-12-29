_: {
  perSystem =
    { pkgs, ... }:
    {
      devShells.default = pkgs.mkShell {
        packages = [
          pkgs.age
          pkgs.just
          pkgs.nixfmt
          pkgs.nixos-anywhere
          pkgs.nvd
          pkgs.sops
          pkgs.ssh-to-age
        ];
      };
    };
}
