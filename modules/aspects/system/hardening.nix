_: {
  den.aspects.hardening.nixos = _: {
    boot.kernel.sysctl = {
      "kernel.dmesg_restrict" = 1;
      "kernel.kptr_restrict" = 2;
      "kernel.unprivileged_bpf_disabled" = 1;
      # Level 1 avoids blinding privileged BPF programs, which the sched_ext scheduler needs.
      "net.core.bpf_jit_harden" = 1;
      "kernel.kexec_load_disabled" = 1;
      "kernel.yama.ptrace_scope" = 1;
    };

    boot.kernelParams = [
      "init_on_alloc=1"
      "slab_nomerge"
      "page_alloc.shuffle=1"
      "vsyscall=none"
    ];
  };
}
