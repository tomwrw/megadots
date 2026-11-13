{
  den,
  ...
}:
{
  den.default = {
    includes = [
      den.batteries.define-user
      den.batteries.hostname
    ];

    # Parametric on host so system.stateVersion comes from the roster rather
    # than being one number every machine inherits - see den/schema.nix. The
    # nixos class only ever resolves at host scope, so host is always present
    # here.
    nixos =
      { host, ... }:
      {
        system.stateVersion = host.stateVersion;
        home-manager.backupFileExtension = "hm-backup";
        home-manager.useUserPackages = true;
        home-manager.useGlobalPkgs = true;
      };

    homeManager.home.stateVersion = "26.05";
  };

  # What carries a user aspect's provides.to-hosts onto its machines - the
  # user, ssh and stylix aspects all send their system settings that way. den
  # turns it on by default only until 2027-01-01 (#694), so it is named here
  # rather than left to the default. provides.to-users, which the roles and
  # host-scope aspects use in the other direction, is built in and needs nothing.
  den.schema.host.includes = [ den.batteries.mutual-provider ];
}
