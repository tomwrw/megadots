{ inputs, ... }:
{
  # Keep nyx's own nixpkgs pin so cached CachyOS kernel builds stay valid.
  flake-file.inputs.chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";

  den.aspects.cachyos-kernel.nixos =
    { pkgs, ... }:
    {
      imports = [
        inputs.chaotic.nixosModules.nyx-overlay
        inputs.chaotic.nixosModules.nyx-cache
      ];

      boot.kernelPackages = pkgs.linuxPackages_cachyos;
    };
}
