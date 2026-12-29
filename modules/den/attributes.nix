{ lib, ... }:
let
  inherit (lib) mkOption types;

  paths = types.submodule {
    options = {
      directories = mkOption {
        type = types.listOf (types.either types.str types.attrs);
        default = [ ];
      };
      files = mkOption {
        type = types.listOf (types.either types.str types.attrs);
        default = [ ];
      };
    };
  };
in
{
  # Data aspects emit for consumers elsewhere. Each value is typed where it is emitted.
  den.attributes.persist = {
    description = "System paths that survive the rollback: { directories, files }";
    type = paths;
  };

  den.attributes.persistHome = {
    description = "Home-relative paths that survive the rollback: { directories, files }";
    type = paths;
  };

  # LAN-scoped firewall ports, turned into rules by system/networking.nix.
  den.attributes.firewall = {
    description = "LAN-scoped firewall ports an aspect needs: { tcp = [ ... ]; udp = [ ... ]; }";
    type = types.submodule {
      options = {
        tcp = mkOption {
          type = types.listOf types.port;
          default = [ ];
        };
        udp = mkOption {
          type = types.listOf types.port;
          default = [ ];
        };
      };
    };
  };

  # persist and firewall are read at host scope; a user-scope emission would be dropped.
  den.schema.user.includes = [
    (
      { host, user, ... }:
      {
        name = "attribute-scope-guard(${user.userName}@${host.name})";
        homeManager =
          { persist, firewall, ... }:
          {
            assertions = [
              {
                assertion = persist == [ ] && firewall == [ ];
                message = "den attributes: an aspect in ${user.userName}'s user scope on ${host.name} emits persist or firewall, which are only read at host scope. Emit them from a host-scope aspect or add den.batteries.user-attributes.";
              }
            ];
          };
      }
    )
  ];
}
