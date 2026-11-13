{ lib, ... }:
{
  # Hostname, DNS and the firewall, and the only place the firewall quirk becomes
  # interface-scoped rules. Which interface is the LAN is the host's, set in the
  # roster as settings.networking.lanInterface.
  #
  # A static attrset with only the nixos block taking host: a whole-aspect
  # function would hide the settings below from den's generator.
  den.aspects.networking = {
    settings.lanInterface = lib.mkOption {
      type = lib.types.str;
      description = "Primary LAN interface name, for scoping firewall rules to the local network.";
      example = "enp8s0";
    };

    nixos =
      { host, firewall, ... }:
      let
        cfg = host.settings.networking;
      in
      {
        networking = {
          # mkForce so no other aspect can turn the firewall off, even
          # though true is already the default.
          firewall.enable = lib.mkForce true;
          domain = "home.arpa";
          search = [ "home.arpa" ];

          # The only place that touches the firewall. Aspects say what ports
          # they need through the 'firewall' quirk and this puts them on the
          # host's LAN interface, so no aspect needs to know the interface
          # name and nothing can open a port globally by accident.
          #
          # lib.unique because an aspect included at both host and user
          # scope contributes its ports twice once pipe.expose has run.
          firewall.interfaces.${cfg.lanInterface} = {
            allowedTCPPorts = lib.unique (lib.concatMap (f: f.tcp or [ ]) firewall);
            allowedUDPPorts = lib.unique (lib.concatMap (f: f.udp or [ ]) firewall);
          };
        };

        # Unset is already an error, since the setting has no default; this
        # catches an empty or placeholder value.
        assertions = [
          {
            assertion = cfg.lanInterface != "" && cfg.lanInterface != "REPLACE_ME";
            message = "host ${host.name}: den.hosts.<system>.${host.name}.settings.networking.lanInterface must name a real interface (see 'ip -br link'); every LAN-scoped firewall rule hangs off it.";
          }
        ];
      };
  };
}
