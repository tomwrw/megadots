{ inputs, ... }:
{
  # Follow punktfunk's nixpkgs pin so its binary cache remains valid.
  flake-file.inputs.punktfunk.url = "git+https://git.unom.io/unom/punktfunk?ref=nix-stable";

  den.aspects.punktfunk = {
    nixos =
      {
        host,
        lib,
        pkgs,
        ...
      }:
      {
        imports = [ inputs.punktfunk.nixosModules.default ];

        nix.settings = {
          substituters = [ "https://nix.unom.io" ];
          trusted-public-keys = [ "punktfunk-cache-1:yhOJmHxzg6tzXpxSFzlYn6Pc6r0jHprsWqt8MZC654o=" ];
        };

        services.punktfunk.host = {
          enable = true;
          users = lib.attrNames host.users;
          desktopSession = true;
          gamescopeHdr = true;

          # libinput 1.33's camera-lens-cover constant needs newer wlroots than gamescope 3.17 vendors.
          gamescopePackage =
            (inputs.punktfunk.lib.packagesWith pkgs).punktfunk-gamescope.overrideAttrs
              (old: {
                env = (old.env or { }) // {
                  NIX_CFLAGS_COMPILE = toString (old.env.NIX_CFLAGS_COMPILE or "") + " -Wno-error=switch";
                };
              });

          settings.PUNKTFUNK_MGMT_BIND = "0.0.0.0:47991";
        };

        services.punktfunk.web.autoStart = true;
      };

    provides.to-users.persistHome.directories = [ ".config/punktfunk" ];

    firewall = {
      tcp = [
        47991
        47992
        47993
      ];
      udp = [
        9777
        9778
        5353
      ];
    };
  };
}
