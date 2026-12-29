{ den, ... }:
{
  den.aspects.xbox-wireless = {
    includes = [ (den.batteries.unfree [ "xone-dongle-firmware" ]) ];

    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        stock = config.boot.kernelPackages.xone;

        # nixpkgs' 0.5.8 does not build on Linux 7.4; drop this override once it ships 0.6.0+.
        xone =
          lib.warnIf (lib.versionAtLeast stock.version "0.6.0")
            "xbox-wireless: nixpkgs now ships xone ${stock.version}; drop the 0.6.0 override and use hardware.xone.enable"
            (
              stock.overrideAttrs {
                version = "0.6.0";
                src = pkgs.fetchFromGitHub {
                  owner = "dlundqvist";
                  repo = "xone";
                  tag = "v0.6.0";
                  hash = "sha256-arvxHaUL+yWB49eBUOlB4JUhpAFCTSdx5QsLqLl7VkY=";
                };
              }
            );
      in
      {
        # Inlined from hardware.xone to use the overridden package; xpad is blacklisted for xone.
        boot.blacklistedKernelModules = [
          "xpad"
          "mt76x2u"
        ];
        boot.extraModulePackages = [ xone ];
        hardware.firmware = [ pkgs.xone-dongle-firmware ];
      };
  };
}
