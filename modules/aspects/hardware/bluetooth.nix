_: {
  den.aspects.bluetooth.nixos = _: {
    hardware.bluetooth.enable = true;
  };

  den.aspects.bluetooth.persist.directories = [ "/var/lib/bluetooth" ];
}
