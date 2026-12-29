_: {
  den.aspects.filen-desktop = {
    persistHome.directories = [ ".config/@filen" ];

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [
          # GCC 16 no longer pulls in <cstdint> transitively; drop once nixpkgs fixes this.
          (pkgs.filen-desktop.overrideAttrs (old: {
            env = (old.env or { }) // {
              CXXFLAGS = "-include cstdint";
            };
          }))
        ];
      };
  };
}
