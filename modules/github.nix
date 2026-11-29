{ lib, ... }:
let
  # Every GitHub account's repos live in its own folder:
  #
  #   ~/Projects/github/<account>/<repo>
  #   ~/Projects/github/<account>/<org>/<repo>   orgs named after the account
  #   ~/Projects/github/<org>/<repo>             one-off orgs; no account setup
  #
  # Inside an account's folder, everything below is scoped to that account:
  # commit identity, SSH key (via the URL rewrite) and the gh CLI login
  # (via the folder's .envrc). Outside them, git and gh fall back to the
  # defaults: modules/git.nix's identity and gh's own ~/.config/gh.
  forgeDir = "Projects/github"; # relative to $HOME

  accounts = {
    blessuselessk = {
      name = "Ashley Barr";
      email = "261668912+blessuselessk@users.noreply.github.com";
      key = "id_ed25519_blessuselessk";
    };
    lessuselesss = {
      name = "lessuseless";
      email = "179788364+lessuselesss@users.noreply.github.com";
      key = "id_ed25519_lessuselesss";
    };
    # Renamed from bahiamovementcenter, hence the key's name.
    costacombat = {
      name = "Costa Combat";
      email = "332292244+costacombat@users.noreply.github.com";
      key = "id_ed25519_bahiamovement";
    };
  };

  # The old ~/Projects/<account>/ folders, still matched so those repos keep
  # their identity and key until they are moved under forgeDir. Delete this
  # once the move is done. (~/Projects/costacombat is the shared /srv folder,
  # not an account tree, so it is not listed.)
  legacyDirs = [ "blessuselessk" "lessuselesss" ];

  dirsOf = a: [ "~/${forgeDir}/${a}/" ] ++ lib.optional (lib.elem a legacyDirs) "~/Projects/${a}/";
  ghConfigDir = a: "$HOME/.config/gh-${a}";
in
{
  den.aspects.github.homeManager =
    { config, pkgs, ... }:
    {
      home.packages = [ pkgs.gh ];

      # One SSH host alias per account, each presenting only that account's
      # key. Needs den.aspects.ssh (which turns programs.ssh on).
      programs.ssh.settings = lib.mapAttrs' (a: acct: lib.nameValuePair "github.com-${a}" {
        HostName = "github.com";
        User = "git";
        IdentityFile = "~/.ssh/${acct.key}";
        IdentitiesOnly = true;
      }) accounts;

      programs.git = {
        settings = {
          github.user = "blessuselessk";

          # Let git ask `gh` for GitHub credentials. Only used for HTTPS
          # remotes outside the account folders (inside them, the rewrite
          # below switches to SSH). The leading "" drops any helper set
          # earlier in git's config chain.
          credential = lib.genAttrs [ "https://github.com" "https://gist.github.com" ] (_: {
            helper = [ "" "!gh auth git-credential" ];
          });
        };

        # Inside an account's folder: commit as that account, and rewrite
        # github.com URLs (however the repo was cloned - gh defaults to
        # https) to its SSH host alias, so its key is used without editing
        # the remote.
        includes = lib.concatLists (lib.mapAttrsToList (a: acct:
          map (dir: {
            condition = "gitdir:${dir}";
            contents = {
              user = { inherit (acct) name email; };
              url."git@github.com-${a}:".insteadOf = [
                "https://github.com/"
                "git@github.com:"
              ];
            };
          }) (dirsOf a)
        ) accounts);
      };

      # Each account folder's .envrc points gh at that account's own config
      # folder, so `gh` commands act as that account. Log in once per
      # account: `GH_CONFIG_DIR=~/.config/gh-<account> gh auth login`.
      #
      # direnv loads only the nearest .envrc, so a repo with its own
      # .envrc must start with `source_up_if_exists` to keep this.
      home.file = lib.mapAttrs' (a: _: lib.nameValuePair "${forgeDir}/${a}/.envrc" {
        text = ''
          # Managed by Nix (modules/github.nix). Scopes the gh CLI to ${a}.
          export GH_CONFIG_DIR="${ghConfigDir a}"
        '';
      }) accounts;

      # Allow exactly these .envrc files without `direnv allow`, since Nix
      # writes them. Repo .envrc files below them still need allowing.
      programs.direnv.config.whitelist.exact = lib.mapAttrsToList
        (a: _: "${config.home.homeDirectory}/${forgeDir}/${a}/.envrc") accounts;
    };
}
