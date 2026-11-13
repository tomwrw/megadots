# den's aspect-settings pattern: where a value that differs between machines
# lives, when it belongs to one aspect rather than to the machine itself.
#
# An aspect declares its tunables next to the code that reads them
# (den.aspects.<name>.settings.<opt> = lib.mkOption ...), the roster sets them
# (den.hosts.<sys>.<host>.settings.<name>.<opt> in den/hosts.nix), and the
# aspect reads host.settings.<name>.<opt>. A wrong value fails its option type
# at the exact path, and a setting with no default fails on any host that takes
# the aspect without setting it - so nothing falls back silently.
#
# den/schema.nix keeps only facts about the machine itself, like stateVersion.
#
# Two traps, both from den's guide. Settings must sit on a static aspect
# attrset: a whole-aspect function ({ host, ... }: { ... }) hides them from the
# generator, so make the class modules parametric instead. And an aspect's
# settings block is not merged across files - the last definition wins
# silently - so declare it once, in the aspect's own file.
{ den, lib, ... }:
{
  den.reservedKeys = [ "settings" ];

  # Hosts only. Nothing per-user is an aspect knob yet; den.schema.user takes
  # the same option if one turns up.
  den.schema.host.imports = [
    {
      options.settings = lib.mkOption {
        type = import ./_settings-type.nix { inherit den lib; };
        default = { };
        description = "Per-aspect typed settings, one subtree per aspect that declares a settings block.";
      };
    }
  ];
}
