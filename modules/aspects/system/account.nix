{ den, lib, ... }:
{
  # Every user's OS account, built from the facts in den.users.<name>
  # (den/schema.nix), so a user's own file holds what they chose rather than
  # how an account is put together. On den.schema.user.includes below, so no
  # user can be left without one.
  #
  # A function of host and user with a name built from both, the pattern
  # system/libvirt.nix uses: den applies a named aspect once per identity, and
  # one plain aspect reached through two users would set up the first and skip
  # the second.
  #
  # The password hash is the sops secret users/<name>/password in each host's
  # secrets file - a NixOS secret, so system/sops.nix's host defaultSopsFile -
  # and every host the user is on needs it. neededForUsers so it is on disk
  # before users are created,
  # which is what makes a declarative account with no mutable password work at
  # all; that one line has to reach the host, so it takes provides.to-hosts
  # (den/defaults.nix includes mutual-provider on every host).
  den.aspects.account.includes = [
    (
      { host, user, ... }:
      {
        name = "account(${user.userName}@${host.name})";

        provides.to-hosts.nixos = _: {
          sops.secrets."users/${user.name}/password".neededForUsers = true;
        };

        # den's user class puts these straight onto users.users.<userName>.
        # osConfig is the host's NixOS config; this module's own config is the
        # user class.
        #
        # uid is left out, not set under mkIf, when the user has none: den's
        # user class is its own module eval, and an mkIf false there leaves an
        # option with no value that throws as soon as NixOS reads it. Leaving
        # the key out lets NixOS allocate one.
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
