_: {
  den.aspects.nh.homeManager =
    { host, pkgs, ... }:
    {
      programs.nh.enable = true;

      home.shellAliases = {
        nr = "nh os switch -H ${host.name}";
        nb = "nh os build -H ${host.name}";
        nt = "nh os test -H ${host.name}";
        nd = "nh os build -H ${host.name} --diff always";
        nboot = "nh os boot -H ${host.name}";
        ndry = "nh os switch -H ${host.name} --dry";
        nru = "nh os switch -H ${host.name} --update";

        nu = ''nix flake update --flake "$NH_OS_FLAKE"'';
        ncheck = ''nix flake check "$NH_OS_FLAKE"'';
        nshow = ''nix flake show "$NH_OS_FLAKE"'';
        nmeta = ''nix flake metadata "$NH_OS_FLAKE"'';

        ngen = "nh os info";
        nback = "nh os rollback --ask";
        nclean = "nh clean all --keep 5 --keep-since 30d --ask";

        ns = "nh search";
        nso = "nh search options";
        nsp = "nix search nixpkgs";
        nrepl = "nh os repl -H ${host.name}";
        nwhy = "nix why-depends";
      };

      home.packages = [
        (pkgs.writeShellApplication {
          name = "nfmt";
          text = ''
            cd "$NH_OS_FLAKE" && exec nix fmt "$@"
          '';
        })

        (pkgs.writeShellApplication {
          name = "nopt";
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
