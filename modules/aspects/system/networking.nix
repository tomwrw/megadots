{ lib, ... }:
{
  # Hostname, DNS and the single consumer of the firewall attribute.
  den.aspects.networking = {
    settings = {
      lanInterface = lib.mkOption {
        type = lib.types.str;
        description = "Primary LAN interface name, for scoping firewall rules to the local network.";
        example = "enp8s0";
      };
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
        tcp = lib.unique (lib.concatMap (f: f.tcp) firewall);
        udp = lib.unique (lib.concatMap (f: f.udp) firewall);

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
          nftables.enable = true;
          firewall.enable = lib.mkForce true;
          domain = "home.arpa";
          search = [ "home.arpa" ];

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
          {
            assertion = cfg.lanInterface != "";
            message = "host ${host.name}: settings.networking.lanInterface must name the LAN interface (see 'ip -br link').";
          }
          {
            assertion = (tcp ++ udp) == [ ] || cfg.lanSubnets != [ ];
            message = "host ${host.name}: aspects request LAN ports but settings.networking.lanSubnets is empty.";
          }
        ];
      };
  };
}
