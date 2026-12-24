{
  den,
  config,
  lib,
  ...
}:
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
  # Every Den attribute this config has, and everything that routes one. An
  # attribute is named data an aspect emits without knowing who reads it; a
  # policy decides where the data travels. One file, so there is never a second
  # place to look.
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

  # The look, read at both scopes: desktop.stylix themes the machine and every
  # session on it. The host states it (roles/workstation.nix); a user may state
  # their own, which then themes their session and nothing else.
  den.attributes.theme = {
    description = ''The look: { scheme = "rose-pine-moon"; wallpaper = ./snake.png; }, optionally polarity'';
    type = types.submodule {
      options = {
        scheme = mkOption {
          type = types.str;
          description = "A base16-schemes theme name.";
        };
        wallpaper = mkOption { type = types.path; };
        polarity = mkOption {
          type = types.enum [
            "dark"
            "light"
          ];
          default = "dark";
        };
      };
    };
  };

  # The terminal to run a terminal program in, stated once by whichever terminal
  # aspect is installed and read by anything that needs to open a window around
  # a command - apps/neovim.nix, for its desktop entry.
  #
  # It carries a function of pkgs rather than a package, because "run this
  # command" is not spelled the same way twice: ghostty and alacritty take
  # "-e cmd", wezterm takes "start -- cmd", kitty takes the command bare. The
  # flag belongs with the terminal that understands it, not with every consumer.
  # Applied by the consumer inside a class block, where pkgs exists - the same
  # trick desktop/stylix.nix uses for its font set.
  #
  # Nothing here says which terminal. Swapping ghostty for alacritty is emitting
  # this attribute from the new aspect and removing the old one from
  # users/tomwrw; no consumer changes.
  den.attributes.terminal = {
    description = ''How to run a command in a terminal window: { exec = pkgs: "\''${terminal} -e"; }'';
    type = types.submodule {
      options.exec = mkOption { type = types.functionTo types.str; };
    };
  };

  # One device in the mesh. Produced once per host, consumed once per user, so
  # it crosses both the fleet and the scope boundary. The syncthing aspect just
  # reads the pool it is handed and knows nothing about which machines I own.
  den.attributes.syncthing-peer = {
    description = ''One device in the Syncthing mesh: { name = "endgame"; id = "O5ZE76L-..."; }'';
    type = types.submodule {
      options = {
        name = mkOption { type = types.str; };
        id = mkOption { type = types.str; };
        # Empty means Syncthing's own "dynamic" default; apps/syncthing.nix
        # leaves the key out of the device rather than writing an empty list.
        addresses = mkOption {
          type = types.listOf types.str;
          default = [ ];
        };
      };
    };
  };

  # Every host announces itself into the pool, from its settings.syncthing -
  # declared by apps/syncthing.nix, whose producing half this is. Filtered here
  # rather than downstream, so a host that opted out emits nothing at all and
  # there is no disabled record travelling the pipe for a consumer to remember
  # to drop. A host that has not opted out must set its id: the setting has no
  # default, so a forgotten one is an eval error naming the option rather than
  # a machine that quietly leaves the mesh.
  den.aspects.fleet.syncthing-peer =
    { host, ... }:
    let
      cfg = host.settings.syncthing;
    in
    lib.optionalAttrs cfg.enable {
      syncthing-peer = [
        {
          inherit (host) name;
          inherit (cfg) id;
        }
      ];
    };

  # The consuming half, included by the syncthing aspect so the pipe binds at
  # the user scope where that aspect lands. Not on den.schema.user.includes,
  # which would bind it for users that never run Syncthing.
  #
  # collectAll rather than collect: collect only reaches siblings under a shared
  # parent, and the hosts are siblings of each other, not of a user.
  #
  # The predicate names 'host' and nothing else, and that is load-bearing even
  # though the body ignores it - den reads the formal argument names to filter
  # by entity kind. Simplifying it to (_: true), which every linter will offer,
  # names no kinds and matches nothing, and the mesh silently empties. The
  # deadnix exemption in flake/formatter.nix exists for this line.
  den.policies.syncthing-mesh =
    _:
    let
      inherit (den.lib.policy) pipe;
    in
    [
      (pipe.from "syncthing-peer" (
        [ (pipe.collectAll ({ host, ... }: true)) ]
        ++ lib.mapAttrsToList (
          name: peer:
          pipe.append {
            inherit name;
            inherit (peer) id addresses;
          }
        ) config.fleet.externalPeers
      ))
    ];

  # The host's theme, handed down to every user who has none of their own. A
  # pipe with no stages is all it takes: naming the attribute in a host-scope
  # policy is what lets a user's empty pool fall back to the host's. A user who
  # emits a theme reads only their own - it replaces the host's rather than
  # joining it, so the session sees one entry either way.
  #
  # The unused 'host' formal is what makes this a host-scope policy - den reads
  # the argument names, as the syncthing-mesh note below explains.
  den.policies.theme =
    { host, ... }:
    [ (den.lib.policy.pipe.from "theme" [ ]) ];

  den.schema.host.includes = [
    den.policies.theme

    # A host that forgot to announce itself would drop out of every other
    # machine's device list and quietly stop syncing, so the schema does it
    # rather than each host naming it.
    den.aspects.fleet.syncthing-peer

    # The attributes a user-scope aspect emits but a host-scope aspect reads:
    # system paths for impermanence and LAN ports for networking. Without this
    # they stay in the user scope and are dropped with no error. The host takes
    # them, rather than each user exposing them, because what reaches a machine
    # is the machine's call. persistHome is not listed: it is read in the user
    # scope it is emitted in.
    (den.batteries.user-attributes {
      attributes = [
        "persist"
        "firewall"
      ];
    })
  ];
}
