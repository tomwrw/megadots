{ inputs, ... }:
{
  flake-file.inputs.treefmt-nix = {
    url = "github:numtide/treefmt-nix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  imports = [ inputs.treefmt-nix.flakeModule ];

  perSystem = {
    treefmt = {
      programs.nixfmt.enable = true;
      programs.statix.enable = true;

      # Every check on. One caveat if a policy comes back: den dispatches on the
      # *names* of a function's formal arguments, so a policy like
      # '{ host, ... }: [ ... ]' that never mentions host is still load-bearing,
      # and deadnix would rewrite it to _, which names no entity kind and runs
      # for nothing. Set no-lambda-pattern-names = true here if that happens.
      programs.deadnix.enable = true;
    };
  };
}
