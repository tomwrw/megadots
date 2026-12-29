{ inputs, ... }:
{
  # Deliberately not following nixpkgs: nyx builds the kernel against its own
  # pin, and overriding it invalidates every hash their cache is keyed on, which
  # turns a download into compiling a kernel on every bump.
  flake-file.inputs.chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";

  # The CachyOS kernel from chaotic-cx/nyx, the plain one: linuxPackages_cachyos
  # is upstream CachyOS's default build (clang, thin LTO, no -march), so it runs
  # on any x86-64 and is the variant nyx caches. A host takes it by including
  # this aspect; one that doesn't stays on the nixpkgs kernel.
  den.aspects.cachyos-kernel.nixos =
    { pkgs, ... }:
    {
      # The linuxPackages_cachyos sets live in nyx's overlay, not in its
      # packages output; nyx-cache adds the substituter and key from nyx's own
      # nixConfig, so neither is copied here to go stale.
      imports = [
        inputs.chaotic.nixosModules.nyx-overlay
        inputs.chaotic.nixosModules.nyx-cache
      ];

      # Trusting a third-party cache for the kernel, on a host whose Secure Boot
      # chain then signs whatever it boots. Accepted so that the kernel is a
      # download rather than a local build on every bump.
      boot.kernelPackages = pkgs.linuxPackages_cachyos;
    };
}
