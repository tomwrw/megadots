{ den, lib, ... }:
{
  den.aspects.gaming = {
    # The host takes the role; each user opts in to the emulators and launchers.
    settings.userTools = lib.mkEnableOption "the gaming role's emulators and launchers for this user";

    includes = [
      den.aspects.punktfunk
      den.aspects.steam
      den.aspects.sunshine
    ];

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
