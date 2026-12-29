{ den, ... }:
{
  den.aspects.obsidian = {
    includes = [ (den.batteries.unfree [ "obsidian" ]) ];
    persistHome.directories = [ ".config/obsidian" ];

    # programs.obsidian lets Stylix inject its CSS snippet.
    homeManager = _: {
      programs.obsidian.enable = true;
    };
  };
}
