{ lib, ... }:
let
  # GitHub accounts on this machine. Each one's repos live under
  # ~/Projects/<name>/; that folder picks the SSH key below. The matching
  # commit identity (name/email) is set in modules/git.nix.
  accounts = [ "lessuselesss" "blessuselessk" ];
in
{
  den.aspects.github.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.gh ];

      # One SSH host alias per account, each presenting only that account's
      # key. Needs den.aspects.ssh (which turns programs.ssh on). `gh auth` can't switch accounts by folder (see cli/cli
      # docs/multiple-accounts.md), so per-repo push/pull auth goes over
      # SSH instead.
      programs.ssh.settings = lib.genAttrs (map (a: "github.com-${a}") accounts) (host: {
        HostName = "github.com";
        User = "git";
        IdentityFile = "~/.ssh/id_ed25519_${lib.removePrefix "github.com-" host}";
        IdentitiesOnly = true;
      });

      programs.git = {
        settings = {
          github.user = "blessuselessk";

          # Let git ask `gh` for GitHub credentials (HTTPS remotes outside
          # the ~/Projects/<account>/ trees, which the rewrite below doesn't
          # cover). Needs `gh auth login` once. The leading "" drops any
          # helper set earlier in git's config chain.
          credential = lib.genAttrs [ "https://github.com" "https://gist.github.com" ] (_: {
            helper = [ "" "!gh auth git-credential" ];
          });
        };

        # Inside ~/Projects/<account>/, rewrite github.com URLs (however the
        # repo was cloned - gh defaults to https) to that account's SSH host
        # alias, so the right key is used without editing the remote.
        includes = map (a: {
          condition = "gitdir:~/Projects/${a}/";
          contents.url."git@github.com-${a}:".insteadOf = [
            "https://github.com/"
            "git@github.com:"
          ];
        }) accounts;
      };
    };
}
