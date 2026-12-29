_: {
  den.aspects.shell.zsh = {
    persistHome.directories = [ ".local/share/zsh" ];

    homeManager =
      { config, ... }:
      {
        programs.fzf.enable = true;

        programs.zsh = {
          dotDir = "${config.xdg.configHome}/zsh";
          autosuggestion.enable = true;
          enableCompletion = true;
          history = {
            path = "${config.xdg.dataHome}/zsh/.zsh_history";
            size = 8000;
          };
        };

        programs.starship = {
          enable = true;
          settings = {
            add_newline = false;
            directory = {
              truncation_length = 2;
              format = "[$path]($style)[$read_only]($read_only_style) ";
            };
            git_commit.disabled = false;
            hostname = {
              ssh_only = false;
              format = "[$hostname]($style) ";
            };
            username.show_always = true;
          };
        };
      };
  };
}
