{ den, lib, ... }:
{
  den.aspects.dev = {
    # The host takes the role; each user opts in to the editors and agents.
    settings.userTools = lib.mkEnableOption "the dev role's editors and tools for this user";

    includes = [ den.aspects.libvirt ];

    provides.to-users =
      { host, user, ... }:
      {
        name = "dev/user-tools(${user.userName}@${host.name})";
        includes = lib.optionals user.settings.dev.userTools [
          den.aspects.code-cursor
          den.aspects.opencode
          den.aspects.openchamber
          den.aspects.vscodium
        ];
      };
  };
}
