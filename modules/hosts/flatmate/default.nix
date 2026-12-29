{ den, ... }:
{
  den.aspects.flatmate = {
    includes = [
      den.aspects.base
      den.aspects.workstation
      den.aspects.dev

      den.aspects.boot.lanzaboote
      den.aspects.gnome
      den.aspects.surface-pro
    ];

    nixos.imports = [ ./_hardware.nix ];
  };
}
