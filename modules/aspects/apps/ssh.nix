_: {
  den.aspects.ssh = {
    persistHome.directories = [ ".ssh" ];

    provides.to-hosts.nixos = _: {
      programs.ssh.enableAskPassword = true;
    };

    homeManager = _: {
      services.ssh-agent.enable = true;

      programs.ssh = {
        enable = true;
        enableDefaultConfig = false;
        settings."*" = {
          AddKeysToAgent = "yes";
          ForwardAgent = false;
        };
      };
    };
  };
}
