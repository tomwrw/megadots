_: {
  # CachyOS-style interactive scheduling: sched_ext plus ananicy-cpp.
  den.aspects.scheduler.nixos =
    { pkgs, ... }:
    {
      services.scx-loader = {
        enable = true;
        schedsPackages = [ pkgs.scx.rustscheds ];
        config.default_sched = "scx_bpfland";
      };

      services.ananicy = {
        enable = true;
        package = pkgs.ananicy-cpp;
        rulesProvider = pkgs.ananicy-rules-cachyos;
      };
    };
}
