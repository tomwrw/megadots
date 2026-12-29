_: {
  den.aspects.libvirt.nixos = _: {
    virtualisation.libvirtd = {
      enable = true;
      qemu.swtpm.enable = true;
    };

    programs.virt-manager.enable = true;

    # Guest DHCP and DNS on libvirt's bridge; other guest ports stay closed.
    networking.firewall.interfaces.virbr0 = {
      allowedUDPPorts = [
        53
        67
      ];
      allowedTCPPorts = [ 53 ];
    };

    # libvirt writes its secrets key without creating the directory.
    systemd.tmpfiles.rules = [ "d /var/lib/libvirt/secrets 0700 root root -" ];

    # Remove a libvirt secrets key this host cannot decrypt, so libvirtd can regenerate it.
    systemd.services.virt-secret-drop-stale-key = {
      before = [ "virt-secret-init-encryption.service" ];
      wantedBy = [ "libvirtd.service" ];
      unitConfig = {
        ConditionPathExists = "/var/lib/libvirt/secrets/secrets-encryption-key";
        RequiresMountsFor = "/var/lib/libvirt /var/lib/systemd";
      };
      serviceConfig.Type = "oneshot";
      script = ''
        if ! systemd-creds decrypt --name=secrets-encryption-key \
             /var/lib/libvirt/secrets/secrets-encryption-key - >/dev/null; then
          echo "secrets-encryption-key is undecryptable on this host, removing it so it gets regenerated"
          rm -f /var/lib/libvirt/secrets/secrets-encryption-key
        fi
      '';
    };
  };

  den.aspects.libvirt.persist.directories = [
    "/var/cache/libvirt"
    "/var/lib/libvirt"
    "/var/lib/swtpm-localca"
  ];

  den.aspects.libvirt.provides.to-users =
    { host, user, ... }:
    {
      name = "virtualisation.libvirt/libvirtd-group(${user.userName}@${host.name})";
      nixos.users.users.${user.userName}.extraGroups = [ "libvirtd" ];
    };
}
