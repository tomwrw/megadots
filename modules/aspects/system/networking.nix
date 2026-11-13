{ lib, ... }:
{
  # Hostname, DNS and the firewall, and the only place the firewall quirk becomes
  # rules. Which interface is the LAN, and which source subnets count as the
  # LAN, are the host's, set in the roster as settings.networking.
  #
  # A static attrset with only the nixos block taking host: a whole-aspect
  # function would hide the settings below from den's generator.
  den.aspects.networking = {
    settings = {
      lanInterface = lib.mkOption {
        type = lib.types.str;
        description = "Primary LAN interface name, for scoping firewall rules to the local network.";
        example = "enp8s0";
      };
      # No default. The interface alone is the same interface on any network
      # the machine joins - a laptop's Wi-Fi adapter at home and in a cafe - so
      # it is the source subnet that says "my network".
      lanSubnets = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        description = "Source subnets (CIDR) allowed to reach the ports aspects request. IPv6 entries contain a colon.";
        example = [ "192.168.1.0/24" ];
      };
    };

    nixos =
      { host, firewall, ... }:
      let
        cfg = host.settings.networking;

        # lib.unique because an aspect included at both host and user scope
        # contributes its ports twice once pipe.expose has run.
        tcp = lib.unique (lib.concatMap (f: f.tcp or [ ]) firewall);
        udp = lib.unique (lib.concatMap (f: f.udp or [ ]) firewall);

        v6 = lib.filter (lib.hasInfix ":") cfg.lanSubnets;
        v4 = lib.filter (s: !(lib.hasInfix ":" s)) cfg.lanSubnets;

        set = xs: "{ ${lib.concatMapStringsSep ", " toString xs} }";
        rule =
          family: subnets: proto: ports:
          lib.optionalString (subnets != [ ] && ports != [ ])
            "iifname \"${cfg.lanInterface}\" ${family} saddr ${set subnets} ${proto} dport ${set ports} accept";
      in
      {
        networking = {
          # nftables, for the source match below; the iptables backend has no
          # clean way to say "this port, this interface, these subnets".
          # libvirt follows it on its own (its firewallBackend defaults to
          # nftables once this is on).
          nftables.enable = true;

          # mkForce so no other aspect can turn the firewall off, even
          # though true is already the default.
          firewall.enable = lib.mkForce true;
          domain = "home.arpa";
          search = [ "home.arpa" ];

          # The only place that opens a LAN port. Aspects say what they need
          # through the 'firewall' quirk and this accepts it on the host's LAN
          # interface *from the LAN's subnets*, so no aspect needs to know
          # either and nothing can open a port globally by accident. A foreign
          # network that happens to reuse the same subnet still matches; that is
          # the residual edge.
          firewall.extraInputRules = lib.concatStringsSep "\n" (
            lib.filter (r: r != "") [
              (rule "ip" v4 "tcp" tcp)
              (rule "ip" v4 "udp" udp)
              (rule "ip6" v6 "tcp" tcp)
              (rule "ip6" v6 "udp" udp)
            ]
          );
        };

        assertions = [
          # Unset is already an error, since the setting has no default; this
          # catches an empty or placeholder value.
          {
            assertion = cfg.lanInterface != "" && cfg.lanInterface != "REPLACE_ME";
            message = "host ${host.name}: den.hosts.<system>.${host.name}.settings.networking.lanInterface must name a real interface (see 'ip -br link'); every LAN-scoped firewall rule hangs off it.";
          }
          # Without a subnet the rules above silently accept nothing, and a
          # port an aspect asked for would just be closed.
          {
            assertion = (tcp ++ udp) == [ ] || cfg.lanSubnets != [ ];
            message = "host ${host.name}: aspects request LAN ports (tcp ${toString tcp}; udp ${toString udp}) but settings.networking.lanSubnets is empty, so none of them would be reachable.";
          }
        ];
      };
  };
}
