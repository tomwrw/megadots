{ den, lib, ... }:
{
  # Dev tooling, opted into per host rather than following the user onto every
  # machine. Keeping the decision in a role means no host name appears under
  # modules/users/.
  den.aspects.dev = {
    # Two keys, and both have to turn: the host takes the role, and the user
    # opts in (den.users.<name>.settings.dev.userTools = true). Off by default,
    # so a second person on a dev machine gets the VMs, not three editors and
    # an AI agent they never asked for.
    settings.userTools = lib.mkEnableOption "the dev role's editors and tools for this user";

    # The host half: a dev machine is one that can run VMs.
    includes = [
      den.aspects.libvirt
    ];

    # The user half. git is not here - it is baseline for someone who signs
    # commits, and the signing identity lives on the user anyway.
    #
    # Named per user@host, as system/libvirt.nix is: den applies a named aspect
    # once per identity, and an unnamed one reached for two users would leave
    # the second with the first's answer.
    provides.to-users =
      { host, user, ... }:
      {
        name = "dev/user-tools(${user.userName}@${host.name})";
        includes = lib.optionals user.settings.dev.userTools [
          den.aspects.claude-code
          den.aspects.code-cursor
          den.aspects.opencode
          den.aspects.openchamber
          den.aspects.vscodium
        ];
      };
  };
}
