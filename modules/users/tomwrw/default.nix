{ den, ... }:
{
  den.users.tomwrw = {
    email = "tomwrw@proton.me";
    uid = 1000;
    ageRecipient = "age1l9qj6yujk9ezcepenlwx5knpyrrefw9d0304u73k7gunztmu9uvqcyv2tj";
    sshKeys = {
      plain = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFCIJ1LhkFDBZaZU/bf8Y3XyCXb3RnVxg4gRs6i+XbSe tomwrw";
      sk-primary = "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIPiQIe8ejl2D9ZLBZCHYyt7Iyh9jFHZ5iMYydq57DnDSAAAACnNzaDp0b213cnc= tomwrw-primary";
      sk-backup = "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIG+ODAzUIgoEOgf1+ijqOPCljmYoXn9HETmJ1kP5cuAFAAAACnNzaDp0b213cnc= tomwrw-backup";
    };
    settings = {
      dev.userTools = true;
      gaming.userTools = true;
    };
  };

  den.aspects.tomwrw = {
    includes = [
      den.batteries.primary-user
      (den.batteries.user-shell "zsh")

      den.aspects.btop
      den.aspects.cli-apps
      den.aspects.direnv
      den.aspects.nh
      den.aspects.ghostty
      den.aspects.shell
      den.aspects.shell.zsh

      den.aspects.ssh
      den.aspects.firefox
      den.aspects.git

      den.aspects.element
      den.aspects.signal
      den.aspects.tutanota-desktop
      den.aspects.vesktop
      den.aspects.whatsapp

      den.aspects.obsidian
      den.aspects.spotify

      den.aspects.bitwarden
      den.aspects.ente-auth
      den.aspects.ente-desktop
      den.aspects.filen-desktop
      den.aspects.keepassxc
      den.aspects.nextcloud-client
      den.aspects.proton-suite
    ];

    user.extraGroups = [
      "disk"
      "kvm"
      "video"
      "render"
      "audio"
      "input"
    ];

    persistHome.directories = [
      "Documents"
      "Downloads"
      "Pictures"
      "Projects"
      "Videos"
      "Music"
      "Syncthing"
      ".config/sops/age"
    ];

    homeManager =
      { config, ... }:
      {
        systemd.user.startServices = "sd-switch";
        programs.home-manager.enable = true;
        home.sessionPath = [ "$HOME/.local/bin" ];

        stylix.targets.obsidian.vaultNames = [
          "${config.home.homeDirectory}/Syncthing/02 Area/Notes"
        ];

        programs.nh.osFlake = "${config.home.homeDirectory}/Syncthing/02 Area/Development/megadots";
      };
  };
}
