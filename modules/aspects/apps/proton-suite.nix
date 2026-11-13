_: {
  # The Proton Pass and VPN desktop clients.
  den.aspects.proton-suite = {
    # UNVERIFIED: session and login state for both apps. Check 'ls ~/.config'
    # after first run.
    persist.home.directories = [
      ".config/Proton"
    ];

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [
          pkgs.proton-pass
          pkgs.proton-vpn
        ];
      };
  };
}
