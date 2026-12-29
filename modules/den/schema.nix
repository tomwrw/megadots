{ lib, ... }:
{
  den.schema.host = {
    # Set once when the machine is installed; never change afterwards.
    options.stateVersion = lib.mkOption {
      type = lib.types.str;
      description = "The NixOS release this host was first installed with.";
      example = "26.05";
    };

    options.persistRoot = lib.mkOption {
      type = lib.types.str;
      default = "/persist";
      description = "Mountpoint of the store that survives the rollback.";
    };
  };

  # Facts about a person, shared across every host they log into.
  den.schema.user.imports = [
    (
      { config, ... }:
      {
        options = {
          email = lib.mkOption {
            type = lib.types.str;
            description = "The user's email address, used for git identity and commit signing.";
          };
          fullName = lib.mkOption {
            type = lib.types.str;
            default = config.userName;
            defaultText = lib.literalExpression "userName";
            description = "The name the user signs commits with.";
          };
          sshKeys = lib.mkOption {
            type = lib.types.attrsOf lib.types.str;
            default = { };
            description = "The user's public SSH keys, by name.";
          };
          ageRecipient = lib.mkOption {
            type = lib.types.str;
            description = "The user's public age recipient for the host secrets files they can read.";
            example = "age1...";
          };
          uid = lib.mkOption {
            type = lib.types.nullOr lib.types.int;
            default = null;
            description = "A fixed uid for the account, or null to let NixOS allocate one.";
          };
        };
      }
    )
  ];

  # Every user gets a NixOS account and a Home Manager environment unless they narrow this list.
  den.schema.user.config.classes = lib.mkDefault [
    "homeManager"
    "user"
  ];
}
