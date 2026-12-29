{ den, ... }:
{
  den.aspects.endgame = {
    includes = [
      # Roles
      den.aspects.base
      den.aspects.workstation
      den.aspects.gaming
      den.aspects.dev

      # The choices only this machine makes
      den.aspects.boot.lanzaboote
      den.aspects.gnome
      den.aspects.cachyos-kernel
      den.aspects.scheduler
      den.aspects.xbox-wireless
    ];

    # nixos-generate-config output for this machine. Imported straight in rather
    # than wrapped in an aspect: it is not reusable, it belongs to this host, and
    # it sits next to this file. The '_' prefix keeps import-tree from picking it
    # up as a module of its own.
    nixos.imports = [ ./_hardware.nix ];

    # Keeps the RX 9070 XT powered while it has no display. The monitor is on
    # its HDMI through a KVM, and switching the KVM away drops the link. Since
    # the 2026-11-11 bump (kernel 7.3.4, mutter 51) amdgpu then runtime-suspends
    # the card, and the switch back is the likely cause of the full freeze in the
    # 2026-11-13 logs. 7.3.1 never suspended it. Costs the card's idle draw while
    # the KVM is on another input; the iGPU does not runtime-suspend, so this
    # only changes the dGPU. Worth retesting without it after a kernel bump.
    nixos.boot.kernelParams = [ "amdgpu.runpm=0" ];
  };
}
