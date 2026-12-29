{ config, lib, ... }:
{
  perSystem =
    { system, ... }:
    {
      checks = lib.mapAttrs (_: nixos: nixos.config.system.build.toplevel) (
        lib.filterAttrs (
          _: nixos: nixos.pkgs.stdenv.hostPlatform.system == system
        ) config.flake.nixosConfigurations
      );
    };
}
