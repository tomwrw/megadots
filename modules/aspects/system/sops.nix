{ inputs, lib, ... }:
{
  flake-file.inputs.sops-nix = {
    url = "github:Mic92/sops-nix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # Each host decrypts its own secrets file with the age key on the persist store.
  den.aspects.sops = {
    settings.recipient = lib.mkOption {
      type = lib.types.str;
      description = "This host's public age recipient.";
      example = "age1...";
    };

    nixos =
      { config, host, ... }:
      {
        imports = [ inputs.sops-nix.nixosModules.sops ];
        sops = {
          defaultSopsFile = ../../hosts/${config.networking.hostName}/secrets.yaml;
          age.keyFile = "${host.persistRoot}/var/lib/sops-nix/key.txt";
          age.generateKey = false;
          age.sshKeyPaths = [ ];
        };
      };
  };
}
