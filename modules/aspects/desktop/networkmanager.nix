_: {
  den.aspects.networkmanager = {
    nixos = _: {
      networking.networkmanager.enable = true;
    };

    persist.directories = [
      "/etc/NetworkManager/system-connections"
      "/var/lib/NetworkManager"
    ];
  };
}
