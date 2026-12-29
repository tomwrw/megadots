_: {
  den.aspects.bitwarden = {
    persistHome.directories = [
      ".config/Bitwarden"
      ".config/Bitwarden CLI"
    ];

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [
          pkgs.bitwarden-desktop
          pkgs.bitwarden-cli
        ];
      };
  };
}
