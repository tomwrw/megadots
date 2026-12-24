{ den, ... }:
{
  # Facts about me, the same on every host I log into (den/schema.nix declares
  # them). Each host that lists me in den/hosts.nix receives them; the host,
  # not this file, decides whether I'm on it.
  den.users.tomwrw = {
    email = "tomwrw@proton.me";
    # The account's uid, pinned for deploy - see den/schema.nix.
    uid = 1000;
    # Public half; the private one lives on the USB.
    ageRecipient = "age1l9qj6yujk9ezcepenlwx5knpyrrefw9d0304u73k7gunztmu9uvqcyv2tj";
    # Login credentials (authorizedKeys) and commit signing identities
    # (allowed_signers) both, so the two lists can't drift apart.
    sshKeys = {
      plain = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFCIJ1LhkFDBZaZU/bf8Y3XyCXb3RnVxg4gRs6i+XbSe tomwrw";
      sk-primary = "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIPiQIe8ejl2D9ZLBZCHYyt7Iyh9jFHZ5iMYydq57DnDSAAAACnNzaDp0b213cnc= tomwrw-primary";
      sk-backup = "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIG+ODAzUIgoEOgf1+ijqOPCljmYoXn9HETmJ1kP5cuAFAAAACnNzaDp0b213cnc= tomwrw-backup";
    };
    # The user half of each role, wherever a host takes it. Off unless asked
    # for, so these say "yes" rather than a newcomer having to say "no".
    settings = {
      dev.userTools = true;
      gaming.userTools = true;
    };
  };

  den.aspects.tomwrw = {

    # Everything here follows me onto every host. Anything host-specific comes
    # from the roles that host takes, through provides.to-users, so this file
    # never names a machine.
    includes = [
      # The account itself
      den.batteries.primary-user
      (den.batteries.user-shell "zsh")

      # Shell and terminal
      den.aspects.btop
      den.aspects.cli-apps
      den.aspects.direnv
      den.aspects.nh
      den.aspects.ghostty
      # The parent carries the shell-agnostic aliases, the sub-aspect is the
      # shell that renders them. A provides child does not pull its parent in,
      # so both are listed - as roles/base.nix does for den.aspects.boot.
      den.aspects.shell
      den.aspects.shell.zsh

      # Keys
      den.aspects.ssh

      # Desktop and browser. No stylix: the look is the host's
      # (roles/workstation.nix), and setting theme here would change only my
      # session.
      den.aspects.firefox

      # Development
      den.aspects.git

      # Messaging
      den.aspects.element
      den.aspects.signal
      den.aspects.tutanota-desktop
      den.aspects.vesktop
      den.aspects.whatsapp

      # Productivity and media
      den.aspects.obsidian
      den.aspects.spotify

      # Passwords and storage
      den.aspects.bitwarden
      den.aspects.ente-auth
      den.aspects.ente-desktop
      den.aspects.filen-desktop
      den.aspects.keepassxc
      den.aspects.nextcloud-client
      den.aspects.proton-suite
    ];

    # The account itself - uid, password, authorized keys - is built from the
    # facts above by system/account.nix; only the groups are my choice.
    #
    # No avatar here. accountsservice writes both the image and its Icon= key
    # under /var/lib/AccountsService, which desktop/gnome.nix persists, so a
    # picture set in Settings survives the rollback on its own.
    user.extraGroups = [
      "disk"
      "kvm"
      "video"
      "render"
      "audio"
      "input"
    ];

    # / goes back to a blank snapshot every boot and /home is inside it, so my
    # home keeps only what is listed here or in an app aspect's own persistHome
    # block.
    persistHome.directories = [
      "Documents"
      "Downloads"
      "Pictures"
      "Videos"
      "Music"
      # A plain folder now, no longer synced: the name outlived Syncthing. This
      # checkout and the notes vault below live in it.
      "Syncthing"
      # My admin age key, which every host's secrets file is also encrypted to:
      # what lets the sops CLI open them from here. Nothing on the system reads
      # it - each host decrypts with its own key. The directory rather than
      # keys.txt, as apps/ssh.nix does, so a key deploy drops in before first
      # boot is covered however it arrives.
      ".config/sops/age"
    ];

    homeManager =
      { config, ... }:
      {
        systemd.user.startServices = "sd-switch";
        programs.home-manager.enable = true;
        home.sessionPath = [ "$HOME/.local/bin" ];

        # Stylix needs the vault.s absolute path to drop a CSS snippet in. Built
        # from homeDirectory so this carries the layout but not the username.
        stylix.targets.obsidian.vaultNames = [
          "${config.home.homeDirectory}/Syncthing/02 Area/Notes"
        ];

        # Where this checkout lives, for apps/nh.nix: exports NH_OS_FLAKE, which
        # is what lets the nix aliases in system/nix.nix and nfmt/nopt reach this
        # repo from any directory. The mutable checkout, deliberately - not
        # inputs.self, which evaluates to a /nix/store path that nix flake
        # update cannot write a lock file into. Same homeDirectory-relative
        # shape as the vault above, in the same persisted ~/Syncthing folder.
        #
        # One consequence: "nh os switch" now means this flake even while
        # standing in another checkout. "nh os switch ." overrides it for the
        # one-off.
        programs.nh.osFlake = "${config.home.homeDirectory}/Syncthing/02 Area/Development/megadots";
      };

    # No host-specific extras here - they come from the roles a host takes,
    # through provides.to-users, so this file never names a machine.
  };
}
