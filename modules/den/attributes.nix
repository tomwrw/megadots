{ lib, ... }:
let
  inherit (lib) mkOption types;

  # What impermanence takes for one store: a path, or an attrset such as
  # { directory = "/var/db/sudo/lectured"; mode = "0700"; }.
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
  # Every Den attribute this config has. An attribute is named data an aspect
  # emits without knowing who reads it; its one consumer decides what the data
  # becomes. One file, so there is never a second place to look. None needs a
  # policy: each is read in the scope it is emitted in.
  #
  # Each declares the type of one entry, so den checks every value as it is
  # emitted and fills in the defaults. A wrong value fails at the aspect that
  # wrote it, and the readers below never need an `or` for a missing key.
  #
  # No 'unfree' attribute: den.batteries.unfree does the same job and more,
  # emitting into the class being resolved *and* into the host's OS class, so an
  # unfree package declared by a user aspect is allowed on the host too.

  # State that has to survive the rollback, as den's own docs name it ("Every
  # aspect declares what it persists"): two attributes, because system and home
  # paths land in different option trees.
  #
  #   persist.directories     = [ "/var/lib/fwupd" ];   -> environment.persistence
  #   persistHome.directories = [ ".ssh" ];             -> home.persistence
  #
  # An aspect names only its own paths, never the store: no producer mentions
  # impermanence or where the store is. system/impermanence.nix is the only
  # consumer, and it is what decides the store exists at all. Where it is
  # mounted is the host's persistRoot (den/schema.nix); the few aspects that
  # need a file there before or outside the bind mounts (sops, openssh, gnome)
  # read that, not a path of their own.
  #
  # A path claimed twice is an eval error, not a second bind mount. impermanence
  # pools the system entries with every Home Manager user's and asserts that no
  # directory or file appears in it more than once, so two aspects persisting the
  # same path have to be reconciled rather than racing.
  #
  # Both persist and the firewall attribute below are read at host scope, so
  # only a host-scope aspect may emit them - a role, a host, or anything those
  # include. From a user-scope aspect they would stay in the user's pool, where
  # nothing reads them; the guard at the end of this file makes that an eval
  # error instead of a silent drop. persistHome is the one a user aspect can
  # emit.
  den.attributes.persist = {
    description = "System paths that survive the rollback: { directories, files }";
    type = paths;
  };

  den.attributes.persistHome = {
    description = "Home-relative paths that survive the rollback: { directories, files }";
    type = paths;
  };

  # LAN-scoped firewall ports, aggregated by system/networking.nix and accepted
  # only on the host's LAN interface, from its LAN subnets
  # (settings.networking).
  #
  # No per-entry interface and no global escape hatch, because LAN-only is the
  # whole point. An aspect should never set networking.firewall.* itself, or a
  # module's own openFirewall option, which opens the port everywhere. The one
  # exception is system/libvirt.nix, and only for DHCP and DNS on the VM bridge
  # it creates: that traffic comes from guests, not from the LAN.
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

  # The guard for the host-scope rule above. A user scope's pool holds only what
  # that user's own aspects emitted - nothing routes a host's entries down - so
  # any persist or firewall entry in it is one nothing will ever read. Asserted
  # rather than routed: the fix is to move the emission, not to carry it.
  #
  # A function of host and user with a name built from both, the pattern
  # system/account.nix uses, so it runs once per user rather than for the
  # first user only.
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
                message = "den attributes: an aspect in ${user.userName}'s user scope on ${host.name} emits persist (${toString (map builtins.toJSON persist)}) or firewall (${toString (map builtins.toJSON firewall)}). Both are read at host scope only, so these would be dropped. Emit them from a host-scope aspect (a role, a host, or something they include), or add den.batteries.user-attributes to den.schema.host.includes.";
              }
            ];
          };
      }
    )
  ];
}
