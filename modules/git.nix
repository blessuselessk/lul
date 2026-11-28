{ ... }:
{
  den.aspects.git.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.git ];
  };

  den.aspects.git.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.difftastic ];

      # Two accounts, one machine. Convention: repos live under
      # ~/Projects/<username>/ and that folder name picks the commit
      # identity via includeIf below. The GitHub side of each account (SSH
      # key, URL rewrite, gh credentials) lives in modules/github.nix.
      programs.ssh = {
        enable = true;
        # Home-manager's built-in `programs.ssh` defaults are on their way
        # out (see the eval warning). Pin the same values explicitly under
        # settings."*" instead of relying on enableDefaultConfig.
        enableDefaultConfig = false;
        settings = {
          "*" = {
            ForwardAgent = false;
            AddKeysToAgent = "no";
            Compression = false;
            ServerAliveInterval = 0;
            ServerAliveCountMax = 3;
            HashKnownHosts = false;
            UserKnownHostsFile = "~/.ssh/known_hosts";
            ControlMaster = "no";
            ControlPath = "~/.ssh/master-%r@%n:%p";
            ControlPersist = "no";
          };
        };
      };

      programs.git = {
        enable = true;
        signing.format = "ssh";
        settings = {
          user.name = "Ashley Barr";
          user.email = "261668912+blessuselessk@users.noreply.github.com";
          init.defaultBranch = "main";
          pull.rebase = true;
          pager.difftool = true;
          diff.tool = "difftastic";
          difftool.prompt = false;
          difftool.difftastic.cmd = "${pkgs.difftastic}/bin/difft $LOCAL $REMOTE";
          core.editor = "vim";
          alias = {
            "dff" = "difftool";
            "fap" = "fetch --all -p";
            "rm-merged" =
              "for-each-ref --format '%(refname:short)' refs/heads | grep -vxE 'master|main' | xargs git branch -D";
            "recents" =
              "for-each-ref --sort=committerdate refs/heads/ --format='%(HEAD) %(color:yellow)%(refname:short)%(color:reset) - %(color:red)%(objectname:short)%(color:reset) - %(contents:subject) - %(authorname) (%(color:green)%(committerdate:relative)%(color:reset))'";
          };
        };
        includes = [
          {
            # ~/Projects/lessuselesss/** -> lessuselesss identity
            condition = "gitdir:~/Projects/lessuselesss/";
            contents.user = {
              name = "lessuseless";
              email = "179788364+lessuselesss@users.noreply.github.com";
            };
          }
          {
            # ~/Projects/blessuselessk/** -> blessuselessk identity
            condition = "gitdir:~/Projects/blessuselessk/";
            contents.user = {
              name = "Ashley Barr";
              email = "261668912+blessuselessk@users.noreply.github.com";
            };
          }
        ];
        ignores = [
          ".DS_Store"
          "*.swp"
          ".direnv"
          ".envrc"
          ".envrc.local"
          ".env"
          ".env.local"
          ".jj"
          "devshell.toml"
          ".tool-versions"
          "*.key"
          "target"
          "result"
          "out"
          "old"
          "*~"
          ".aider*"
          ".crush*"
          "CRUSH.md"
          "GEMINI.md"
          "CLAUDE.md"
          ".workspaces"
          ".agents"
          ".claude"
          "AGENT*"
        ];
        lfs.enable = true;
      };

      programs.delta.enable = true;
      programs.delta.options = {
        line-numbers = true;
        side-by-side = false;
      };
    };
}
