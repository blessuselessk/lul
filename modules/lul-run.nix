{
  # `lul-run "directive"`: hands a change to a headless Claude session, which
  # opens a PR against main, waits for CI and merges it. The script then waits
  # for main's build-systems run (so the closure is in Cachix) and switches
  # hornicorn. A failed CI run or switch is sent back into the same Claude
  # session to fix, up to 3 times. Runs in the background; the log is
  # ~/lul-run-<timestamp>.log.
  #
  # Runs as the calling user, not via `sudo -iu lessuseless`. The only root
  # step is the exact switch command allowed in the sudo rule below. That
  # gives no power the GitHub repo doesn't already have: whoever can merge to
  # main already decides what hornicorn switches to.
  den.aspects.lul-run.nixos =
    { pkgs, ... }:
    let
      # No "#hornicorn" (kept out of sudoers): nixos-rebuild picks the config
      # matching the hostname, which is hornicorn.
      switchCmd = "/run/current-system/sw/bin/nixos-rebuild switch --refresh --flake github:blessuselessk/lul";
    in
    {
      security.sudo.extraRules = [
        {
          users = [ "costacombat" ];
          commands = [
            {
              # sudoers needs ":" escaped inside command arguments.
              command = builtins.replaceStrings [ ":" ] [ "\\:" ] switchCmd;
              options = [ "NOPASSWD" ];
            }
          ];
        }
      ];

      environment.systemPackages = [
        (pkgs.writeShellApplication {
          name = "lul-run";
          runtimeInputs = with pkgs; [
            coreutils
            git
            gh
            util-linux
          ];
          text = ''
            [ $# -ge 1 ] && [ -n "$1" ] || { echo 'usage: lul-run "directive"'; exit 1; }

            if [ -z "''${LUL_BG:-}" ]; then
              log="$HOME/lul-run-$(date +%Y%m%d-%H%M%S).log"
              LUL_BG=1 setsid nohup "$0" "$@" >"$log" 2>&1 </dev/null &
              echo "running in background (pid $!), log: $log"
              echo "follow: tail -f $log"
              exit 0
            fi

            say() { echo "[$(date '+%F %T')] $*"; }
            repo="''${LUL_DIR:-$HOME/Projects/github/blessuselessk/lul}"
            cd "$repo"
            git fetch -q origin main
            branch="lul-run/$(date +%Y%m%d-%H%M%S)"
            wt="$(mktemp -d)/lul"
            # A fresh worktree off origin/main, so the session never touches
            # uncommitted work in your checkout.
            git worktree add -q -b "$branch" "$wt" origin/main
            trap 'git -C "$repo" worktree remove --force "$wt" 2>/dev/null || true' EXIT
            cd "$wt"

            sid=$(cat /proc/sys/kernel/random/uuid)
            allowed="Read,Edit,Write,Bash(git *),Bash(gh pr create *),Bash(gh pr checks *),Bash(gh pr view *),Bash(gh pr merge *),Bash(gh run *),Bash(nix build *),Bash(nix eval *),Bash(nix flake *),Bash(nix run .#write-flake),Bash(hornicorn-rebuild-vm *)"
            # shortcut: these deny rules only bind Claude, not the GitHub token.
            # Real enforcement is the sensitive-guard required check; it is only
            # airtight when this runs as a GitHub account that is not a repo admin.
            denied="Bash(*--admin*),Bash(gh api *),Bash(gh pr edit *),Bash(gh label *),Bash(gh ruleset *),Bash(git push *main*),Bash(git push *--force*),Bash(git push * -f*)"
            steps="You are in a git worktree on branch $branch, based on origin/main. Follow CLAUDE.md. When you are confident the change is in place: commit, push this branch, open a PR against main with gh pr create, run gh pr checks --watch until CI is green (fix and push if it fails), then gh pr merge --squash --delete-branch. If the sensitive-guard check fails, stop and say so: that change needs the owner's review, so do not try to get around it."

            ask() { claude -p "$@" --allowedTools "$allowed" --disallowedTools "$denied"; }

            # Waits for main to move past $1, then for build-systems on the new
            # head. Prints nothing; returns non-zero if main didn't move or CI failed.
            wait_main() {
              local before="$1" head run=""
              git fetch -q origin main
              head=$(git rev-parse origin/main)
              [ "$head" != "$before" ] || { say "main did not move: nothing was merged"; return 2; }
              say "main is now $head; waiting for build-systems"
              for _ in $(seq 60); do
                run=$(gh run list -R blessuselessk/lul --workflow build-systems.yml --commit "$head" --json databaseId -q '.[0].databaseId // empty')
                [ -n "$run" ] && break
                sleep 10
              done
              [ -n "$run" ] || { say "no build-systems run showed up for $head"; return 1; }
              gh run watch -R blessuselessk/lul "$run" --exit-status >/dev/null
            }

            say "directive: $1"
            say "session: $sid (step in with: claude --resume $sid)"
            before=$(git rev-parse origin/main)
            ask --session-id "$sid" "$1. $steps"

            for i in 1 2 3; do
              if wait_main "$before"; then
                say "rebuild attempt $i"
                if out=$(sudo -n ${switchCmd} 2>&1); then
                  echo "$out" | tail -n 20
                  say "fin"
                  exit 0
                fi
                echo "$out" | tail -n 80
                msg="The PR merged and CI passed, but switching hornicorn failed: $(echo "$out" | tail -n 80). Fix it in a new PR. $steps"
              else
                [ $? -eq 2 ] && { say "stopping: see the session output above"; exit 1; }
                msg="Your PR merged, but the build-systems run on main failed (gh run list --workflow build-systems.yml -b main). Fix it in a new PR. $steps"
              fi
              before=$(git rev-parse origin/main)
              git switch -q -C "$branch-fix$i" origin/main
              ask --resume "$sid" "$msg"
            done
            say "still failing after 3 tries"
            exit 1
          '';
        })
      ];
    };
}
