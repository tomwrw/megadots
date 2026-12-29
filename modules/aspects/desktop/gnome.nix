{ lib, ... }:
{
  den.aspects.gnome = {
    settings.xkbLayout = lib.mkOption {
      type = lib.types.str;
      default = "us";
      description = "XKB layout for the GNOME session and the GDM greeter.";
      example = "gb";
    };

    nixos =
      { host, pkgs, ... }:
      {
        programs.dconf.enable = true;
        services.xserver.xkb.layout = host.settings.gnome.xkbLayout;
        # Keep mDNS on the LAN-scoped firewall rule below.
        services.avahi.openFirewall = false;

        services = {
          # gcr handles FIDO2 keys poorly; apps/ssh.nix runs the plain agent instead.
          gnome.gcr-ssh-agent.enable = false;
          desktopManager.gnome.enable = true;
          displayManager.gdm = {
            enable = true;
            autoSuspend = false;
          };
        };

        environment = {
          gnome.excludePackages = [
            pkgs.gnome-tour
            pkgs.gedit
            pkgs.cheese
            pkgs.gnome-music
            pkgs.epiphany
            pkgs.geary
            pkgs.tali
            pkgs.iagno
            pkgs.hitori
            pkgs.atomix
            pkgs.yelp
            pkgs.gnome-contacts
            pkgs.gnome-initial-setup
            pkgs.orca
          ];
          systemPackages = [
            pkgs.dconf-editor
            pkgs.gnome-tweaks
          ];
        };

        services.speechd.enable = false;
      };

    provides.to-users.homeManager =
      {
        config,
        host,
        lib,
        pkgs,
        ...
      }:
      let
        liveFile = "${config.home.homeDirectory}/.config/monitors.xml";
        savedFile = "${host.persistRoot}/home/${config.home.username}/.config/monitors.xml";
      in
      {
        programs.gnome-shell = {
          enable = true;
          extensions = [
            { package = pkgs.gnomeExtensions.appindicator; }
            { package = pkgs.gnomeExtensions.user-themes; }
          ];
        };

        dconf.settings = lib.mapAttrs (_: lib.mapAttrs (_: lib.mkDefault)) {
          "org/gnome/settings-daemon/plugins/power".sleep-inactive-ac-type = "nothing";
          "org/gnome/desktop/interface" = {
            show-battery-percentage = true;
            enable-hot-corners = true;
          };
          "org/gnome/desktop/wm/preferences".button-layout = ":appmenu,minimize,maximize,close";
          "org/gnome/mutter" = {
            edge-tiling = true;
            dynamic-workspaces = true;
          };
          "org/gnome/desktop/peripherals/touchpad" = {
            tap-to-click = true;
            natural-scroll = true;
          };
        };

        home.sessionVariables.NIXOS_OZONE_WL = "1";

        xdg = {
          enable = true;
          mime.enable = true;
          mimeApps.enable = true;
        };

        # mutter replaces monitors.xml by rename, which defeats a plain persistence mount.
        home.activation.restoreGnomeMonitors = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          if [ ! -e ${lib.escapeShellArg liveFile} ] && [ -e ${lib.escapeShellArg savedFile} ]; then
            run ${pkgs.coreutils}/bin/install -Dm644 \
              ${lib.escapeShellArg savedFile} ${lib.escapeShellArg liveFile}
          fi
        '';

        systemd.user.paths.gnome-monitors-save = {
          Unit.Description = "Watch GNOME's saved display configuration";
          Path.PathChanged = liveFile;
          Install.WantedBy = [ "default.target" ];
        };

        systemd.user.services.gnome-monitors-save = {
          Unit.Description = "Copy GNOME's saved display configuration to ${host.persistRoot}";
          Service = {
            Type = "oneshot";
            ExecStart = "${pkgs.coreutils}/bin/install -Dm644 ${liveFile} ${savedFile}";
          };
        };
      };

    provides.to-users.persistHome.directories = [
      ".config/dconf"
      ".local/share/flatpak/db"
      ".local/share/keyrings"
    ];

    firewall.udp = [ 5353 ];

    persist.directories = [
      "/var/lib/AccountsService"
      {
        directory = "/var/lib/colord";
        user = "colord";
        group = "colord";
        mode = "0700";
      }
      "/var/lib/power-profiles-daemon"
      "/var/lib/udisks2"
    ];
  };
}
