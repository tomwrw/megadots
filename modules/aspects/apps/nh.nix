_: {
  # nh, the nixos-rebuild wrapper, and every n* command that drives it or the
  # nix CLI: the aliases below and the helpers that cannot be aliases.
  #
  # Which flake it rebuilds is the user's fact, not this aspect's: users/tomwrw
  # sets programs.nh.osFlake, which exports NH_OS_FLAKE. Without it the aliases
  # and nfmt/nopt have no flake to reach.
  #
  # The aliases name the host they rebuild. A user's homeManager module on a
  # host gets that host as an argument, so ${host.name} resolves at eval time:
  # endgame's generation carries "-H endgame" and flatmate's "-H flatmate". nh
  # would default -H to the running hostname if left off, but then reading the
  # alias would not tell me what it rebuilds.
  #
  # An "n" prefix rather than "nix-": nix owns that namespace already
  # (nix-build, nix-shell, nix-store, nix-collect-garbage, nix-diff and nine
  # more), so nix-b and nix-d could never be tab-completed. This matches the
  # git aliases in apps/git.nix. The everyday verbs are two characters; the
  # occasional and the destructive ones are spelled out, so nboot cannot be a
  # fat-fingered nb.
  #
  # Aliases and not tasks because they cover the other axis: the flake apps in
  # flake/tasks.nix drive *either* host *from the checkout*, these drive *this*
  # host *from anywhere*.
  den.aspects.nh.homeManager =
    { host, pkgs, ... }:
    {
      # nh.clean stays off. system/nix.nix already runs nix.gc weekly, and two
      # garbage collectors with different retention on one store is how I lose
      # the generation I wanted.
      programs.nh.enable = true;

      # home.shellAliases and not programs.zsh.shellAliases - see apps/shell.nix.
      home.shellAliases = {
        # Rebuild. nh wraps nixos-rebuild with a package diff and nom progress;
        # it finds the flake through NH_OS_FLAKE, so none of these need to be
        # run from the checkout.
        nr = "nh os switch -H ${host.name}";
        nb = "nh os build -H ${host.name}";
        nt = "nh os test -H ${host.name}"; # activate now, leave the bootloader alone
        nd = "nh os build -H ${host.name} --diff always"; # build, then show what would change
        nboot = "nh os boot -H ${host.name}"; # stage for next boot, do not activate
        ndry = "nh os switch -H ${host.name} --dry";
        nru = "nh os switch -H ${host.name} --update"; # update inputs, then switch

        # Flake maintenance. These take the flake explicitly rather than
        # relying on the working directory, so they reach this repo from
        # anywhere. nu covers a single input for free - "nu nixpkgs" appends it
        # as a positional argument.
        nu = ''nix flake update --flake "$NH_OS_FLAKE"'';
        ncheck = ''nix flake check "$NH_OS_FLAKE"'';
        nshow = ''nix flake show "$NH_OS_FLAKE"'';
        nmeta = ''nix flake metadata "$NH_OS_FLAKE"'';

        # Generations and the store.
        ngen = "nh os info";
        nback = "nh os rollback --ask";
        # --keep-since 30d and not "-d --delete-old", which took every old
        # generation including yesterday's working one. This matches the window
        # nix.gc applies weekly in system/nix.nix - two collectors with
        # different retention on one store is how I lose the generation I
        # wanted.
        nclean = "nh clean all --keep 5 --keep-since 30d --ask";

        # Search and inspect. ns queries search.nixos.org against
        # nixos-unstable, which is the nixpkgs this flake tracks; nsp is slower
        # but evaluates the *pinned* nixpkgs and works offline.
        ns = "nh search";
        nso = "nh search options";
        nsp = "nix search nixpkgs";
        nrepl = "nh os repl -H ${host.name}";
        nwhy = "nix why-depends";
      };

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
