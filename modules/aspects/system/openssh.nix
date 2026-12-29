_: {
  den.aspects.openssh = {
    nixos =
      { host, ... }:
      {
        services.openssh = {
          enable = true;
          # Port 22 is opened only through the LAN-scoped firewall attribute.
          openFirewall = false;
          settings = {
            PasswordAuthentication = false;
            KbdInteractiveAuthentication = false;
            PermitRootLogin = "no";
            X11Forwarding = false;
            AllowAgentForwarding = false;
            MaxAuthTries = 3;
            LoginGraceTime = 30;
            ClientAliveInterval = 300;
            ClientAliveCountMax = 2;
          };

          hostKeys = [
            {
              type = "ed25519";
              path = "${host.persistRoot}/etc/ssh/ssh_host_ed25519_key";
            }
          ];
        };
      };

    firewall.tcp = [ 22 ];
  };
}
