{ ... }:
{
  den.aspects.git.nixos = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.git ];
  };

  den.aspects.git.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.difftastic ];

      # The identity below is only the default. Each GitHub account's
      # folder sets its own (along with its SSH key and gh login) in
      # modules/github.nix.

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
