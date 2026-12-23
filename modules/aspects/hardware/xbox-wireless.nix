{ den, ... }:
{
  # The Xbox Wireless dongle, driven by xone. Plugged into the machine that runs
  # the game, so a controller in the next room talks to it directly instead of
  # through the streaming client - PunktFunk then carries only picture and sound.
  den.aspects.xbox-wireless = {
    # The dongle's firmware is Microsoft's, fetched from Windows Update.
    includes = [ (den.batteries.unfree [ "xone-dongle-firmware" ]) ];

    # Nothing persisted: pairing lives on the dongle and the controller, not on
    # disk. xone is not in nixpkgs' or nyx's cache for the CachyOS kernel, so it
    # compiles locally after each kernel bump - a small module.
    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        stock = config.boot.kernelPackages.xone;

        # nixpkgs ships xone 0.5.8, which does not build on Linux 7.4
        # (dlundqvist/xone#273); 0.6.0 does. Its build and install are unchanged.
        xone =
          lib.warnIf (lib.versionAtLeast stock.version "0.6.0")
            "xbox-wireless: nixpkgs now ships xone ${stock.version}; drop the 0.6.0 override and go back to hardware.xone.enable"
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
        # nixpkgs' hardware.xone, inlined so it takes the package above: the
        # module hardcodes boot.kernelPackages.xone, and adding a second xone
        # beside it would collide in the module tree.
        #
        # Leaves out what the module also does, turning on xpad-noone to keep Xbox
        # 360 pads working with xpad blacklisted. It breaks the build: nixpkgs'
        # module aggregator now concatenates a <module>.ko.cer certificate for
        # every out-of-tree module, and xpad-noone's custom install ships none.
        # The cost is Xbox 360 controllers, which I do not use.
        #
        # xpad is blacklisted because xone drives Xbox One/Series pads, wired too.
        boot.blacklistedKernelModules = [
          "xpad"
          "mt76x2u"
        ];
        boot.extraModulePackages = [ xone ];
        hardware.firmware = [ pkgs.xone-dongle-firmware ];
      };
  };
}
