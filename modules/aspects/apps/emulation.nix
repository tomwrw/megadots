_: {
  # Switch and Wii U emulators, with their state directories persisted.
  den.aspects.emulation = {
    # Emulator config, firmware, keys and saves. Game dumps are my own
    # problem, so wherever I keep those needs to sit under something already
    # persisted, like ~/Documents in the user aspect, or get its own entry.
    persist.home.directories = [
      ".config/Ryujinx"
      ".local/share/Cemu"
    ];

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [
          pkgs.ryubing
          pkgs.cemu
        ];
      };
  };
}
