{
  inputs,
  den,
  lib,
  ...
}:
{
  flake-file.inputs.chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";

  # A CachyOS kernel from chaotic-cx/nyx, which is also where apps/steam.nix
  # gets proton-cachyos: one input, one cache, one set of build flags across
  # both. Which kernel is the host's choice, set in the roster as
  # settings.linux-kernel.variant.
  #
  # A static attrset with only the nixos block taking host: a whole-aspect
  # function would hide the settings below from den's generator.
  den.aspects.linux-kernel = {
    settings.variant = lib.mkOption {
      type = lib.types.enum [
        "lto"
        "lto-znver4"
        "lts"
        "server"
        "hardened"
        "gcc"
        "rc"
        "bore"
        "bmq"
        "eevdf"
        "rt-bore"
      ];
      default = "lto";
      description = ''
        Which CachyOS kernel to take, named exactly as chaotic-cx/nyx names it:
        the value is appended to linuxPackages_cachyos-. "lto" is the generic
        build with no -march and is what plain linuxPackages_cachyos resolves
        to; "lto-znver4" is AMD Zen 4 only.
      '';
    };

    includes = [ den.aspects.nyx-cache ];

    nixos =
      {
        config,
        host,
        pkgs,
        ...
      }:
      let
        cfg = host.settings.linux-kernel;
      in
      {
        # lto-znver4 is built for Zen 4 and dies on its first unsupported
        # instruction anywhere else - at boot, not at eval. Eval cannot see the
        # CPU, so it cannot tell Zen 4 from an older Zen, but it can see a host
        # that is not AMD at all: _hardware.nix turns on the vendor's microcode.
        assertions = [
          {
            assertion = cfg.variant != "lto-znver4" || config.hardware.cpu.amd.updateMicrocode;
            message = "host ${host.name}: settings.linux-kernel.variant is \"lto-znver4\", which is AMD Zen 4 only, but this host loads no AMD microcode (hardware.cpu.amd.updateMicrocode). Use \"lto\" for the generic build.";
          }
        ];

        # The linuxPackages_cachyos-* sets live in nyx's overlay, not in its
        # packages output. The module defaults to building them against nyx.s
        # own nixpkgs pin rather than this flake.s, which is what makes the
        # cache hit at all - overriding it means compiling.
        imports = [ inputs.chaotic.nixosModules.nyx-overlay ];

        # Trusting a third-party cache for the kernel, on the host whose
        # Secure Boot chain then signs whatever it boots. Accepted so that a
        # znver4 LTO kernel does not have to be compiled locally on every bump.
        boot.kernelPackages = pkgs."linuxPackages_cachyos-${cfg.variant}";
      };
  };
}
