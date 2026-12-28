{ lib, ... }:
{
  # git, signing every commit with SSH. Who it signs as - name, email, and the
  # keys that count as that person - comes from the user's den.users facts
  # (den/schema.nix), so this one aspect serves every user who includes it and
  # no user file repeats the wiring.
  den.aspects.git = {
    # Which of the user's keys signs, as a path under their home. A per-user
    # knob rather than a fact: the public halves in den.users.<name>.sshKeys
    # say who the user is, this says which private file on disk holds one.
    settings.signingKey = lib.mkOption {
      type = lib.types.str;
      default = ".ssh/id_ed25519";
      description = "Home-relative path of the SSH private key git signs commits with.";
      example = ".ssh/id_ed25519_sk_primary";
    };

    homeManager =
      { config, user, ... }:
      {
        # Shell aliases for git, next to git's own aliases below. home.shellAliases
        # and not programs.zsh.shellAliases - see the note in apps/shell.nix.
        home.shellAliases = {
          gst = "git status";
          gss = "git status -s";
          gd = "git diff";
          gds = "git diff --staged";
          glog = "git log --oneline --graph --decorate -20";
          gloga = "git log --oneline --graph --decorate --all";
          # stage
          ga = "git add";
          gaa = "git add --all";
          # commit (usage: gc \"message\")
          gc = "git commit -m";
          gca = "git commit -a -m";
          gcane = "git commit --amend --no-edit";
          # push / pull / fetch
          gp = "git push";
          gpu = "git push -u origin HEAD"; # first push of a branch (sets upstream)
          gpf = "git push --force-with-lease"; # safe force, e.g. after an amend
          gl = "git pull";
          glr = "git pull --rebase";
          gf = "git fetch --all --prune";
          # branch / switch
          gsw = "git switch";
          gswc = "git switch -c"; # create + switch to a new branch
          gco = "git checkout";
          gb = "git branch";
          gbd = "git branch -d";
          # stash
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

            # A path, not a "key::" literal. git only passes -U to ssh-keygen for
            # a literal, which means "this identity lives in an agent" - and
            # nothing here ever puts it in one, so every first commit of a login
            # failed with "Couldn't find key in agent". A path falls back to
            # reading the file, so it always completes: silently once the key is
            # loaded, after one passphrase prompt when it is not.
            user.signingkey = "${config.home.homeDirectory}/${user.settings.git.signingKey}";
          };
        };

        # Every one of the user's keys counts as them, so a commit signed with a
        # security key verifies the same as one signed with the plain key - and
        # the login keys in system/account.nix are the same list, so the two
        # can't drift apart.
        xdg.configFile."git/allowed_signers".text = lib.concatMapStrings (k: "${user.email} ${k}\n") (
          lib.attrValues user.sshKeys
        );
      };
  };
}
