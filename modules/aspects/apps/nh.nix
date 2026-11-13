_: {
  # nh, the nixos-rebuild wrapper the n* aliases in system/nix.nix drive, and
  # the helpers that cannot be aliases.
  #
  # Which flake it rebuilds is the user's fact, not this aspect's: users/tomwrw
  # sets programs.nh.osFlake, which exports NH_OS_FLAKE. Without it the aliases
  # and nfmt/nopt have no flake to reach.
  den.aspects.nh.homeManager =
    { pkgs, ... }:
    {
      # nh.clean stays off. system/nix.nix already runs nix.gc weekly, and two
      # garbage collectors with different retention on one store is how I lose
      # the generation I wanted.
      programs.nh.enable = true;

      # The helpers that cannot be aliases, because they need an argument in
      # the middle of a command or a working directory. Scripts rather than
      # zsh functions so they behave the same in whatever shell I end up in,
      # and so shellcheck runs over them at build time.
      #
      # nfmt and nopt read NH_OS_FLAKE; ngdiff takes generation numbers as
      # ngen prints them.
      home.packages = [
        (pkgs.writeShellApplication {
          name = "nfmt";
          # nix fmt has no --flake, it resolves the formatter from the flake in
          # the working directory - so unlike nu and ncheck this one has to cd.
          text = ''
            cd "$NH_OS_FLAKE" && exec nix fmt "$@"
          '';
        })

        (pkgs.writeShellApplication {
          name = "nopt";
          # Reads the option out of the flake, so it answers before a rebuild.
          # nixos-option only ever shows the running system.
          text = ''
            exec nix eval "$NH_OS_FLAKE#nixosConfigurations.$(hostname).config.$1"
          '';
        })

        (pkgs.writeShellApplication {
          name = "ngdiff";
          runtimeInputs = [ pkgs.nvd ];
          text = ''
            exec nvd diff \
              "/nix/var/nix/profiles/system-$1-link" \
              "/nix/var/nix/profiles/system-$2-link"
          '';
        })
      ];
    };
}
