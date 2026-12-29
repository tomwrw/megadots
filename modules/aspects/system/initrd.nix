_: {
  den.aspects.initrd.nixos = _: {
    systemd.services.systemd-vconsole-setup.after = [ "local-fs.target" ];
  };
}
