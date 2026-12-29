{ den, ... }:
{
  # Deliver host-class settings only through explicit channels.
  den.migrations.user-host-content.acknowledged = true;

  den.default = {
    includes = [
      den.batteries.define-user
      den.batteries.hostname
    ];

    nixos =
      { host, ... }:
      {
        system.stateVersion = host.stateVersion;
        home-manager.backupFileExtension = "hm-backup";
        home-manager.useUserPackages = true;
        home-manager.useGlobalPkgs = true;
      };

    homeManager.home.stateVersion = "26.11";
  };

  # Accept host settings users send explicitly with provides.to-hosts.
  den.schema.host.includes = [ den.batteries.mutual-provider ];
}
