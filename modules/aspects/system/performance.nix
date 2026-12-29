_: {
  # Desktop-latency tuning adapted from cachyos-settings; security trades live in hardening.nix.
  den.aspects.performance.nixos = _: {
    boot.kernel.sysctl = {
      "vm.dirty_bytes" = 268435456;
      "vm.dirty_background_bytes" = 67108864;
      "vm.dirty_writeback_centisecs" = 1500;
      "vm.vfs_cache_pressure" = 50;
      "kernel.nmi_watchdog" = 0;
      "net.core.netdev_max_backlog" = 4096;
    };

    boot.blacklistedKernelModules = [
      "iTCO_wdt"
      "sp5100_tco"
    ];

    services.udev.extraRules = ''
      ACTION=="add|change", KERNEL=="sd[a-z]*", ATTR{queue/rotational}=="1", ATTR{queue/scheduler}="bfq"
      ACTION=="add|change", KERNEL=="sd[a-z]*|mmcblk[0-9]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="mq-deadline"
      ACTION=="add|change", KERNEL=="nvme[0-9]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="kyber"
    '';

    # Split heavily zero-filled huge pages instead of pinning 2 MiB for sparse allocations.
    systemd.tmpfiles.rules = [
      "w! /sys/kernel/mm/transparent_hugepage/khugepaged/max_ptes_none - - - - 409"
    ];

    systemd.oomd = {
      enableRootSlice = true;
      enableUserSlices = true;
      settings.OOM.DefaultMemoryPressureDurationSec = "20s";
    };
  };
}
