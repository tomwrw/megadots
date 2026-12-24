{ den, lib, ... }:
{
  den.aspects.gaming = {
    # Same two keys as roles/dev.nix: the host takes the role, the user opts in
    # (den.users.<name>.settings.gaming.userTools = true). The host half runs
    # for everyone - Steam is a system program - but the emulators, the
    # overlay and Minecraft only land in a session that asked for them.
    settings.userTools = lib.mkEnableOption "the gaming role's emulators and launchers for this user";

    # The host half: system services and programs.
    includes = [
      den.aspects.punktfunk
      den.aspects.steam
      den.aspects.sunshine
    ];

    # The user half. These used to hang off provides.<hostname> in the user
    # aspect, which meant a second gaming host was a user-file edit and
    # renaming a host switched them off silently - den matches provides.<name>
    # against the host name and says nothing when it does not match. Named per
    # user@host for the reason roles/dev.nix gives.
    provides.to-users =
      { host, user, ... }:
      {
        name = "gaming/user-tools(${user.userName}@${host.name})";
        includes = lib.optionals user.settings.gaming.userTools [
          den.aspects.emulation
          den.aspects.mangohud
          den.aspects.minecraft
        ];
      };
  };
}
