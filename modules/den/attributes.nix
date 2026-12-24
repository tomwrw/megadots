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

  # State that has to survive the rollback, in two keys because the two halves
  # land in different option trees in different classes:
  #
  #   persist.system.directories = [ "/var/lib/fwupd" ];   -> environment.persistence
  #   persist.home.directories   = [ ".ssh" ];             -> home.persistence
  #
  # They cannot share one key. den.aspects.sops is included at host scope and
  # at user scope, so a single flat list would push ".config/sops/age" into
  # environment.persistence as though it were an absolute path. Naming the two
  # means each consumer reads its own and ignores the other.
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
    description = "Paths that survive the rollback: { system = { directories, files }; home = { directories, files }; }";
    type = types.submodule {
      options = {
        system = mkOption {
          type = paths;
          default = { };
        };
        home = mkOption {
          type = paths;
          default = { };
        };
      };
    };
  };

  # Exposed so a user-scope aspect's system paths reach the host consumer.
  # Without this they are collected in the user scope and silently discarded.
  # Expose copies rather than moves, so the home entries an aspect emits in the
  # same breath are still readable where they are consumed.
  den.policies.persist =
    _:
    let
      inherit (den.lib.policy) pipe;
    in
    [ (pipe.from "persist" [ pipe.expose ]) ];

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

  den.policies.firewall =
    _:
    let
      inherit (den.lib.policy) pipe;
    in
    [ (pipe.from "firewall" [ pipe.expose ]) ];

  # The look, stated once by a user and read at both scopes: desktop.stylix
  # themes the Home Manager session and the host underneath it, and a NixOS
  # module cannot read a Home Manager option.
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

  # A host that forgot to announce itself would drop out of every other
  # machine's device list and quietly stop syncing, so the schema does it rather
  # than each host naming it.
  den.schema.host.includes = [ den.aspects.fleet.syncthing-peer ];

  # Attributes a user-scope aspect emits but a host-scope aspect consumes.
  # Without these the data is collected in the user scope and dropped with no
  # error.
  den.schema.user.includes = [
    den.policies.persist
    den.policies.firewall
  ];
}
