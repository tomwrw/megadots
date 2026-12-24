_: {
  # An sshd accepting keys only, firewalled to the LAN by the firewall attribute rather than openFirewall.
  den.aspects.openssh = {
    nixos =
      { host, ... }:
      {
        services.openssh = {
          enable = true;
          # Upstream defaults this to true, so it has to be an explicit false or
          # sshd reopens port 22 on every interface.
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

          # Host keys live on the persist store (the host's persistRoot) because
          # / gets wiped every boot. Setting the path here and not in the
          # impermanence aspect means a host can't lose its identity, and break
          # every known_hosts, just by skipping that aspect. Only listing ed25519
          # also drops the default RSA key.
          hostKeys = [
            {
              type = "ed25519";
              path = "${host.persistRoot}/etc/ssh/ssh_host_ed25519_key";
            }
          ];
        };
      };

    # LAN only, instead of openFirewall opening it everywhere. system/networking.nix
    # puts it on the LAN interface, from the LAN's subnets.
    firewall.tcp = [ 22 ];
  };
}
