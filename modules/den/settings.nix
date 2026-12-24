# den's aspect-settings pattern: where a value that differs between machines,
# or between people, lives when it belongs to one aspect rather than to the
# machine or person itself.
#
# An aspect declares its tunables next to the code that reads them
# (den.aspects.<name>.settings.<opt> = lib.mkOption ...), the roster sets them
# (den.hosts.<sys>.<host>.settings.<name>.<opt> in den/hosts.nix), and the
# aspect reads host.settings.<name>.<opt>. A wrong value fails its option type
# at the exact path, and a setting with no default fails on any host that takes
# the aspect without setting it - so nothing falls back silently.
#
# The same pattern serves users: the aspect declares the knob once, a user sets
# it in den.users.<user>.settings.<aspect>, and the aspect reads
# user.settings.<aspect>.
#
# den/schema.nix keeps only facts about the entity itself - a machine's
# stateVersion, a person's email - not knobs of any one aspect.
#
# Two traps, both from den's guide. Settings must sit on a static aspect
# attrset: a whole-aspect function ({ host, ... }: { ... }) hides them from the
# generator, so make the class modules parametric instead. And an aspect's
# settings block is not merged across files - the last definition wins
# silently - so declare it once, in the aspect's own file.
{ den, lib, ... }:
let
  settingsOption = {
    options.settings = lib.mkOption {
      type = import ./_settings-type.nix { inherit den lib; };
      default = { };
      description = "Per-aspect typed settings, one subtree per aspect that declares a settings block.";
    };
  };
in
{
  den.reservedKeys = [ "settings" ];

  # The same tree on hosts and on users, so one settings block serves both: a
  # per-host knob is set in the roster and read as host.settings.<aspect>, a
  # per-user knob is set in den.users.<name>.settings and read as
  # user.settings.<aspect> - roles/dev.nix's userTools, for one. Every entity
  # gets every aspect's subtree, whether it means anything there or not;
  # user.settings.disko exists and nothing reads it. A setting with no default
  # only errors when read, so the host-only ones cost a user nothing.
  den.schema.host.imports = [ settingsOption ];
  den.schema.user.imports = [ settingsOption ];
}
