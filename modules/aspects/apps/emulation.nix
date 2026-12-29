_: {
  den.aspects.emulation = {
    persistHome.directories = [
      ".config/Ryujinx"
      ".local/share/Cemu"
    ];

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [
          pkgs.ryubing
          pkgs.cemu
        ];
      };
  };
}
