{ den, lib, ... }:
{
  # Builds each user's OS account from the facts declared in den.users.
  # Named per user@host so Den applies it once per identity.
  den.aspects.account.includes = [
    (
      { host, user, ... }:
      {
        name = "account(${user.userName}@${host.name})";

        provides.to-hosts.nixos = _: {
          sops.secrets."users/${user.name}/password".neededForUsers = true;
        };

        user =
          { osConfig, ... }:
          {
            hashedPasswordFile = osConfig.sops.secrets."users/${user.name}/password".path;
            openssh.authorizedKeys.keys = lib.attrValues user.sshKeys;
          }
          // lib.optionalAttrs (user.uid != null) { inherit (user) uid; };
      }
    )
  ];

  den.schema.user.includes = [ den.aspects.account ];
}
