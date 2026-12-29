_: {
  den.aspects.sunshine = {
    nixos = _: {
      hardware.uinput.enable = true;

      # Leave Sunshine's settings alone so it keeps its writable config and web UI works.
      services.sunshine = {
        enable = true;
        autoStart = true;
      };

      systemd.user.services.sunshine.unitConfig.ConditionUser = "!gdm-greeter";
    };

    provides.to-users.persistHome.directories = [ ".config/sunshine" ];

    firewall = {
      tcp = [
        47984
        47989
        47990
        48010
      ];
      udp = [
        47998
        47999
        48000
        48002
        48010
      ];
    };
  };
}
