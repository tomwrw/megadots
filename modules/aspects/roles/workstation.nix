{ den, ... }:
{
  # Everything that only makes sense in front of a screen. fonts and
  # networkmanager sit here rather than in base, so a headless host is not
  # handed fourteen font packages and a Wi-Fi daemon it cannot drive.
  #
  # No desktop environment, deliberately. The choice sits on the host next to
  # its bootloader, so moving a machine to another desktop never touches this
  # file. Two desktops at once is a working session with the wrong greeter and
  # two sets of portals; none at all builds perfectly and boots to a black
  # screen.
  den.aspects.workstation = {
    includes = [
      # Hardware the session needs
      den.aspects.audio
      den.aspects.bluetooth
      den.aspects.graphics

      # The session itself
      den.aspects.fonts
      den.aspects.networkmanager
      den.aspects.stylix
    ];

    # The fleet's look, owned by the machine rather than by whoever logs in
    # first: GDM, the TTY and plymouth wear it, and so does every session whose
    # user sets no theme of their own. desktop/stylix.nix owns the wiring; this
    # is the only place that says which scheme and which picture.
    theme = {
      scheme = "rose-pine-moon";
      wallpaper = ../../../assets/wallpaper/samuri.jpg;
    };

    # The black-screen half of the note above, caught at eval. Every desktop
    # aspect brings its display manager, so a workstation without one has no
    # desktop on the host.
    nixos =
      { config, host, ... }:
      {
        assertions = [
          {
            assertion = config.services.displayManager.enable;
            message = "host ${host.name}: takes the workstation role but no desktop aspect (e.g. den.aspects.gnome) - it would build and boot to a black screen. Add one to hosts/${host.name}/default.nix.";
          }
        ];
      };
  };
}
