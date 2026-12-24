{
  den,
  lib,
  ...
}:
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
      den.aspects.neovim
      # The parent carries the shell-agnostic aliases, the sub-aspect is the
      # shell that renders them. A provides child does not pull its parent in,
      # so both are listed - as roles/base.nix does for den.aspects.boot.
      den.aspects.shell
      den.aspects.shell.zsh

      # Secrets, keys and sync
      den.aspects.sops
      den.aspects.ssh
      den.aspects.syncthing

      # Desktop and browser
      den.aspects.firefox
      den.aspects.stylix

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
      den.aspects.proton-suite
    ];

    # neededForUsers so the hash is on disk before users are created, which is
    # what makes a declarative account with no mutable password work at all.
    #
    # No avatar here. accountsservice writes both the image and its Icon= key
    # under /var/lib/AccountsService, which desktop/gnome.nix persists, so a
    # picture set in Settings survives the rollback on its own.
    #
    # provides.to-hosts, not a bare nixos block: since den #694 a user aspect's
    # own nixos block stays with the user, and only a channel that names the
    # host as its target reaches the machine.
    provides.to-hosts.nixos = _: {
      sops.secrets."users/tomwrw/password".neededForUsers = true;
    };

    # den's 'user' class puts these straight onto users.users.tomwrw. osConfig
    # is the parent NixOS config, since this module's own 'config' belongs to
    # the user class.
    user =
      { osConfig, user, ... }:
      {
        inherit (user) uid;

        hashedPasswordFile = osConfig.sops.secrets."users/tomwrw/password".path;
        openssh.authorizedKeys.keys = lib.attrValues user.sshKeys;

        extraGroups = [
          "disk"
          "kvm"
          "video"
          "render"
          "audio"
          "input"
        ];
      };

    # The taste. aspects/desktop/stylix.nix owns the wiring; this is the only
    # place that says which scheme and which picture. An attribute rather than an
    # option because Stylix themes the host as well as the session, and a NixOS
    # module cannot read a Home Manager option.
    theme = {
      scheme = "rose-pine-moon";
      wallpaper = ../../../assets/wallpaper/samuri.jpg;
    };

    # / goes back to a blank snapshot every boot and /home is inside it, so my
    # home keeps only what is listed here or in an app aspect's own persistHome
    # block.
    persistHome.directories = [
      "Documents"
      "Downloads"
      "Pictures"
      "Videos"
      "Music"
    ];

    homeManager =
      { config, user, ... }:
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
        # shape as the vault above, out of the same Syncthing tree, so it
        # resolves on every host that syncs it.
        #
        # One consequence: "nh os switch" now means this flake even while
        # standing in another checkout. "nh os switch ." overrides it for the
        # one-off.
        programs.nh.osFlake = "${config.home.homeDirectory}/Syncthing/02 Area/Development/megadots";

        programs.git.settings.user.name = user.fullName;
        programs.git.settings.user.email = user.email;

        # A path, not a "key::" literal. git only passes -U to ssh-keygen for a
        # literal, which means "this identity lives in an agent" - and nothing
        # here ever puts it in one, so every first commit of a login failed with
        # "Couldn.t find key in agent". A path falls back to reading the file, so
        # it always completes: silently once the key is loaded, after one
        # passphrase prompt when it is not.
        programs.git.settings.user.signingkey = "${config.home.homeDirectory}/.ssh/id_ed25519";

        xdg.configFile."git/allowed_signers".text = lib.concatMapStrings (k: "${user.email} ${k}\n") (
          lib.attrValues user.sshKeys
        );
      };

    # No host-specific extras here - they come from the roles a host takes,
    # through provides.to-users, so this file never names a machine.
  };
}
