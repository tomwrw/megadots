_: {
  # An SSH client and agent, with ~/.ssh persisted so keys put there survive the
  # rollback.
  #
  # The agent matters because desktop/gnome.nix turns gcr-ssh-agent off (poor
  # FIDO2 support). With nothing in its place SSH_AUTH_SOCK is unset, and
  # together with commit.gpgsign and a passphrased signing key that makes
  # 'git commit' fail with "failed to write commit object".
  #
  # Included from the user aspect rather than a role: den drops a bare
  # homeManager block on a host-scope aspect. The one system setting takes
  # provides.to-hosts back up, because from a user scope a bare nixos block
  # stays with the user (den #694).
  den.aspects.ssh = {
    # The whole directory, not a list of files. Anything dropped in ~/.ssh then
    # survives by construction, whether it arrived from a deploy, from scp or
    # from ssh-keygen - where a file list needed an invariant to police it,
    # because adding a key to the deploy and forgetting to persist it left the
    # key working until the first reboot.
    persist.home.directories = [ ".ssh" ];

    provides.to-hosts.nixos = _: {
      # NixOS works out a usable askpass but leaves this off unless
      # services.xserver.enable is set. Off, SSH_ASKPASS is never exported and
      # OpenSSH falls back to a binary nixpkgs doesn't build - which is where
      # "ssh_askpass: exec(...): No such file or directory" comes from.
      #
      # Which one is the desktop's: GNOME's seahorse and Plasma's ksshaskpass
      # each set programs.ssh.askPassword with mkDefault, and anywhere else
      # nixpkgs falls back to x11-ssh-askpass, which works on any graphical
      # host. Set programs.ssh.askPassword only to prefer a different one.
      programs.ssh.enableAskPassword = true;
    };

    homeManager = _: {
      services.ssh-agent.enable = true;

      programs.ssh = {
        enable = true;
        # Home Manager warns the legacy programs.ssh defaults are going away.
        enableDefaultConfig = false;
        settings."*" = {
          # One passphrase prompt a session instead of one per operation.
          AddKeysToAgent = "yes";
          # Never let a remote host reach back through the agent.
          ForwardAgent = false;
        };
      };
    };
  };
}
