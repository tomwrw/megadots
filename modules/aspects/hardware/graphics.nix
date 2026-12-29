_: {
  den.aspects.graphics = {
    nixos = _: {
      hardware.graphics = {
        enable = true;
        enable32Bit = true;
      };
    };

    # Avoid recompiling shader caches on every boot.
    provides.to-users.persistHome.directories = [
      ".cache/mesa_shader_cache"
      ".cache/radv_builtin_shaders"
    ];
  };
}
