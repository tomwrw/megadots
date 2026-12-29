_: {
  den.aspects.firmware = {
    nixos = _: {
      hardware.enableRedistributableFirmware = true;
      services.fwupd.enable = true;
    };

    persist.directories = [
      "/var/lib/fwupd"
      "/var/cache/fwupd"
    ];
  };
}
