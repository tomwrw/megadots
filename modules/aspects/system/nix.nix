{ inputs, ... }:
{
  # The nix daemon: its settings, the registry, garbage collection and store
  # optimisation, and nix-ld. The n* aliases that drive it from the shell are
  # apps/nh.nix.
  den.aspects.nix.nixos =
    { lib, ... }:
    {
      nix = {
        # Makes "nix run nixpkgs#..." use the same nixpkgs the system was built
        # from. Only nixpkgs: mapping every input pulls each source into the
        # system closure, pushed on every rebuild and held for the GC window.
        registry.nixpkgs.flake = inputs.nixpkgs;

        settings = {
          # See https://jackson.dev/post/nix-reasonable-defaults/ for
          # explanation of sensible defaults.
          connect-timeout = 5;
          log-lines = 25;
          # Trust wheel so 'nixos-rebuild --target-host' can push closures I
          # built locally to my other hosts. Single admin, LAN only.
          trusted-users = [
            "root"
            "@wheel"
          ];
          # Not auto-optimise-store. That hashes and hard-links every store
          # path as it is written, on the critical path of every 'nr' -
          # nix.optimise below does the same dedupe weekly, off it.
          auto-optimise-store = false;

          # 500 MiB. The 1 MiB default is what "download buffer is full"
          # means: substitution stalls waiting for the unpacker on a fast link.
          download-buffer-size = 524288000;

          # Leave IFD on. Stylix reads its base16 scheme yaml out of a
          # derivation at eval time, so turning this off breaks the theming.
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

          # Free space mid-build once under 512MB, up to 1GB. mkDefault so a
          # host with a small disk can lower it.
          min-free = lib.mkDefault 536870912;
          max-free = lib.mkDefault 1073741824;
        };
        # Automatically clean up stale generations and store paths.
        gc = {
          automatic = true;
          dates = "weekly";
          # Delete generations older than 30 days.
          options = "--delete-older-than 30d";
        };
        # The dedupe auto-optimise-store used to do inline, see above.
        optimise = {
          automatic = true;
          dates = [ "weekly" ];
        };

        # Builds run at idle priority for CPU and I/O so 'nr' never competes
        # with the session: with max-jobs auto and cores 0 a build is every
        # thread writing tens of thousands of files, which is exactly the load
        # that turns a desktop into a slideshow.
        #
        # idle rather than batch for CPU. batch only drops wakeup preemption
        # and still runs at full weight, so build threads would still take
        # their even share from a game; idle is a token share until the
        # machine is otherwise quiet. The cost is that a rebuild during a game
        # crawls, which is what I want: the build can wait, the frame cannot.
        # Under sched_ext the policy is read as a weight rather than a hard
        # "only when idle", so it is softer there, not harder.
        #
        # The I/O class is honoured by mq-deadline and bfq but ignored by
        # kyber, which is what system/performance.nix puts NVMe on - so on the
        # system disk this is inert and kyber's own read-first policy does the
        # job. Kept for any other disk, and because it is the documented knob.
        daemonCPUSchedPolicy = "idle";
        daemonIOSchedClass = "idle";
      };

      programs.nix-ld.enable = true;
    };
}
