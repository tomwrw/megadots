{ lib, ... }:
{
  den.aspects.git = {
    settings.signingKey = lib.mkOption {
      type = lib.types.str;
      default = ".ssh/id_ed25519";
      description = "Home-relative path of the SSH private key git signs commits with.";
      example = ".ssh/id_ed25519_sk_primary";
    };

    homeManager =
      { config, user, ... }:
      {
        home.shellAliases = {
          gst = "git status";
          gss = "git status -s";
          gd = "git diff";
          gds = "git diff --staged";
          glog = "git log --oneline --graph --decorate -20";
          gloga = "git log --oneline --graph --decorate --all";
          ga = "git add";
          gaa = "git add --all";
          gc = "git commit -m";
          gca = "git commit -a -m";
          gcane = "git commit --amend --no-edit";
          gp = "git push";
          gpu = "git push -u origin HEAD";
          gpf = "git push --force-with-lease";
          gl = "git pull";
          glr = "git pull --rebase";
          gf = "git fetch --all --prune";
          gsw = "git switch";
          gswc = "git switch -c";
          gco = "git checkout";
          gb = "git branch";
          gbd = "git branch -d";
          gsta = "git stash";
          gstp = "git stash pop";
        };

        programs.git = {
          enable = true;
          lfs.enable = true;
          ignores = [
            "result"
            "*.swp"
            "*.qcow2"
          ];
          settings = {
            alias = {
              s = "status";
              d = "diff";
              a = "add";
              c = "commit";
              p = "push";
              co = "checkout";
            };
            init.defaultBranch = "main";
            pull.rebase = false;
            commit.gpgsign = true;
            gpg.format = "ssh";
            gpg.ssh.allowedSignersFile = "${config.xdg.configHome}/git/allowed_signers";

            user.name = user.fullName;
            user.email = user.email;
            user.signingkey = "${config.home.homeDirectory}/${user.settings.git.signingKey}";
          };
        };

        xdg.configFile."git/allowed_signers".text = lib.concatMapStrings (k: "${user.email} ${k}\n") (
          lib.attrValues user.sshKeys
        );
      };
  };
}
