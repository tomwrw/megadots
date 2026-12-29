_: {
  den.aspects.system-packages.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        pkgs.age
        pkgs.fd
        pkgs.jq
        pkgs.just
        pkgs.pciutils
        pkgs.ripgrep
        pkgs.sops
        pkgs.unzip
      ];
    };
}
