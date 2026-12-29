{ den, ... }:
{
  den.aspects.base.includes = [
    den.aspects.boot
    den.aspects.disko
    den.aspects.impermanence
    den.aspects.initrd

    den.aspects.networking
    den.aspects.openssh

    den.aspects.fido2
    den.aspects.hardening
    den.aspects.security
    den.aspects.sops

    den.aspects.firmware
    den.aspects.locale
    den.aspects.nix
    den.aspects.performance
    den.aspects.system-packages
  ];
}
