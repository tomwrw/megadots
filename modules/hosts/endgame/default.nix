{ den, ... }:
{
  den.aspects.endgame = {
    includes = [
      den.aspects.base
      den.aspects.workstation
      den.aspects.gaming
      den.aspects.dev

      den.aspects.boot.lanzaboote
      den.aspects.gnome
      den.aspects.cachyos-kernel
      den.aspects.scheduler
      den.aspects.xbox-wireless
    ];

    nixos.imports = [ ./_hardware.nix ];

    # Keep the RX 9070 XT awake while the KVM is switched away; retest after kernel bumps.
    nixos.boot.kernelParams = [ "amdgpu.runpm=0" ];
  };
}
