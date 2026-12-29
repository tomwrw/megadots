_: {
  den.hosts.x86_64-linux = {
    endgame = {
      stateVersion = "26.11";
      settings = {
        disko = {
          device = "/dev/disk/by-id/nvme-Sabrent_SB-RKT5-2TB_48836385600606";
          swapSize = "48G";
        };
        networking = {
          lanInterface = "enp8s0";
          lanSubnets = [ "10.20.0.0/16" ];
        };
        gnome.xkbLayout = "gb";
        sops.recipient = "age1hwdpgjlttsgxlu0qtqd4x752tx3ucn8n6ghc3etwnmru430ugcvquv4kkg";
      };
      users.tomwrw = { };
    };

    flatmate = {
      stateVersion = "26.11";
      settings = {
        disko = {
          device = "/dev/disk/by-id/nvme-KBG40ZPZ512G_TOSHIBA_MEMORY_89R201INNLAP";
          swapSize = "24G";
        };
        networking = {
          lanInterface = "wlp0s20f3";
          lanSubnets = [ "10.20.0.0/16" ];
        };
        gnome.xkbLayout = "gb";
        sops.recipient = "age16v6x8zjr8q3mhavct60resfte35xd4e624pu263zk938c9e7m4ys8e2qwm";
      };
      users.tomwrw = { };
    };
  };
}
