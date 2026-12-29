{ inputs, ... }:
{
  den.aspects.nix.nixos =
    { lib, ... }:
    {
      nix = {
        registry.nixpkgs.flake = inputs.nixpkgs;

        settings = {
          connect-timeout = 5;
          log-lines = 25;
          trusted-users = [
            "root"
            "@wheel"
          ];
          auto-optimise-store = false;
          download-buffer-size = 524288000;
          # Stylix reads its base16 scheme via IFD at evaluation time.
          allow-import-from-derivation = true;

          warn-dirty = false;
          experimental-features = [
            "nix-command"
            "flakes"
          ];
          max-jobs = "auto";
          cores = 0;
          show-trace = true;
          sandbox = true;
          keep-build-log = true;
          fallback = true;

          min-free = lib.mkDefault 536870912;
          max-free = lib.mkDefault 1073741824;
        };

        gc = {
          automatic = true;
          dates = "weekly";
          options = "--delete-older-than 30d";
        };

        optimise = {
          automatic = true;
          dates = [ "weekly" ];
        };

        # Keep builds from competing with an interactive session.
        daemonCPUSchedPolicy = "idle";
        daemonIOSchedClass = "idle";
      };

      programs.nix-ld.enable = true;
    };
}
