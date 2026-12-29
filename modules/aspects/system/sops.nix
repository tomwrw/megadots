{ inputs, lib, ... }:
{
  flake-file.inputs.sops-nix = {
    url = "github:Mic92/sops-nix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # sops-nix at host scope: each host decrypts its own secrets file with its own
  # age key. There are no user secrets - a user who administers the secrets
  # holds an age key that every host file is also encrypted to
  # (flake/sops-config.nix), and only the sops CLI ever reads it.
  den.aspects.sops = {
    # No default: a host's secrets file is encrypted to it, so a host without
    # one has no rule in .sops.yaml. Read by flake/sops-config.nix, not by the
    # system - the private half is the USB's age.txt.
    settings.recipient = lib.mkOption {
      type = lib.types.str;
      description = "This host's public age recipient: what its secrets file is encrypted to.";
      example = "age1...";
    };

    nixos =
      { config, host, ... }:
      {
        imports = [ inputs.sops-nix.nixosModules.sops ];
        sops = {
          defaultSopsFile = ../../hosts/${config.networking.hostName}/secrets.yaml;
          # Straight off the persist store rather than through a bind mount:
          # activation decrypts before impermanence has run.
          age.keyFile = "${host.persistRoot}/var/lib/sops-nix/key.txt";
          age.generateKey = false;
          # One decryption identity, spelled out. Otherwise sops-nix defaults
          # sshKeyPaths to the ed25519 host key and turns it into an age
          # identity at activation, which is a second way in that would change
          # behaviour if I ever rotated the host key.
          age.sshKeyPaths = [ ];
        };
      };
  };
}
