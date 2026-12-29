{ inputs, ... }:
{
  # Upstream's own flake - nixpkgs has no OpenChamber. Its OpenCode input is
  # read only as a source tree (it callPackages ${opencode}/nix/*.nix against
  # OpenChamber's nixpkgs), so the nixpkgs that OpenCode's flake declares is
  # never evaluated; follows keeps it out of the lock rather than pinning a
  # third one. bun2nix already follows OpenChamber's nixpkgs, so this reaches
  # it too.
  #
  # Pinned to v2.12.0, the last tag whose desktop package builds. From v2.12.1
  # (ed1a4f995f, "start the web and CLI server from one bundle") gui.nix runs
  # bundle-server-runtime.mjs, which imports vite, without vite on its
  # resolution path - "Cannot find package 'vite'", against upstream's own
  # nixpkgs as well as ours. openchamber/openchamber#9796; drop the tag once it
  # is closed.
  flake-file.inputs.openchamber = {
    url = "github:openchamber/openchamber/v2.12.0";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.opencode.inputs.nixpkgs.follows = "nixpkgs";
  };

  # OpenChamber, the web UI and desktop client for OpenCode sessions. Both run
  # their own OpenCode CLI, pinned by the flake to the version OpenChamber was
  # built against, rather than the opencode aspect's one from nixpkgs.
  den.aspects.openchamber = {
    # openchamber is the server's data dir - settings.json, chats and the
    # projects list - shared by the web server and the desktop app's embedded
    # one. OpenChamber is the Electron userData: window state, the desktop's
    # own preferences and logs. The sessions themselves are OpenCode's, under
    # the opencode aspect's ~/.local/share/opencode.
    persistHome.directories = [
      ".config/openchamber"
      ".config/OpenChamber"
    ];

    # No service. upstream's nixosModules.openchamber runs the web server as a
    # system unit; here 'openchamber' is started by hand when the browser UI
    # is wanted, and the desktop app needs neither.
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
