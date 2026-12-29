{ den, ... }:
{
  den.aspects.workstation = {
    includes = [
      den.aspects.audio
      den.aspects.bluetooth
      den.aspects.graphics

      den.aspects.fonts
      den.aspects.networkmanager
      den.aspects.stylix
    ];

    # A desktop aspect must be chosen by the host; fail early instead of booting to a black screen.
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
