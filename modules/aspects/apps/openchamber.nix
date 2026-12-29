{ inputs, ... }:
{
  # Pinned to the last tag whose desktop package builds (upstream issue #9796).
  flake-file.inputs.openchamber = {
    url = "github:openchamber/openchamber/v2.12.0";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.opencode.inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.openchamber = {
    persistHome.directories = [
      ".config/openchamber"
      ".config/OpenChamber"
    ];

    homeManager =
      { pkgs, ... }:
      let
        oc = inputs.openchamber.packages.${pkgs.stdenv.hostPlatform.system};
      in
      {
        home.packages = [
          oc.openchamber
          oc.openchamber-desktop
        ];
      };
  };
}
