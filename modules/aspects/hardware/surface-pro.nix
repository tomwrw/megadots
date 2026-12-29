{ inputs, ... }:
{
  flake-file.inputs.nixos-hardware = {
    url = "github:nixos/nixos-hardware";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.surface-pro.nixos =
    { config, lib, ... }:
    {
      imports = [ inputs.nixos-hardware.nixosModules.microsoft-surface-pro-intel ];

      # nixpkgs sets boot.kernelParams at normal priority, discarding nixos-hardware's mkDefault.
      boot.kernelParams = [ "mem_sleep_default=deep" ];

      assertions = [
        {
          assertion = lib.elem "mem_sleep_default=deep" config.boot.kernelParams;
          message = "hardware.surface-pro: mem_sleep_default=deep is missing from boot.kernelParams - S0ix standby is broken and the battery will drain overnight.";
        }
      ];
    };
}
