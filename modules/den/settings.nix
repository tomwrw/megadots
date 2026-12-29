{ den, lib, ... }:
let
  settingsOption = {
    options.settings = lib.mkOption {
      type = import ./_settings-type.nix { inherit den lib; };
      default = { };
      description = "Per-aspect typed settings.";
    };
  };
in
{
  # Each aspect declares its own settings block; hosts and users set values under settings.
  den.reservedKeys = [ "settings" ];

  den.schema.host.imports = [ settingsOption ];
  den.schema.user.imports = [ settingsOption ];
}
