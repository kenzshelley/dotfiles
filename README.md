# Kenz Dotfiles

## General Installation

1. Install iterm2 the old fashioned way
2. `./setup.sh`. Inclue the --work flag if installing work stuff too.
3. Open nvim; plugins should install automatically using Lazy
4. Set iterm fonts (preferences -> profiles -> text)
5. Use pyenv to install preferred python version

## Shared agent skills

Personal skills live in `agents/skills/`. Setup links each one into
`~/.agents/skills/`, which Codex and OpenCode discover globally, and mirrors
every skill there into `~/.claude/skills/` for Claude Code. Run
`./setup_agent_skills.sh` to install skills without running the full setup.
Existing skills are preserved. Each agent needs its own Notion and Linear
connections to use `write-design` and `design-tickets`.

## Worktrunk

Setup installs Worktrunk, links its configuration, and installs its Codex and
OpenCode integrations. Run `./setup_worktrunk.sh` to retry agent installation
after installing the Codex CLI. Existing OpenCode skills are preserved; new
installs use the official Worktrunk skill from v0.81.0.

Open a new shell, then run `wt list` or `wt switch -c mshelley.my-feature`.
New worktrees go under `~/programming/worktrees/<repo>/<branch>`.

Setup also installs Codex worktree cleanup hooks. Trust them in Codex with
`/hooks`. When a turn ends, Codex offers to remove clean, integrated worktrees
and their local branches once per worktree, in the session that created them
through Worktrunk. Reply `yes` to the offer to clean up. If you interrupt the
turn, the hook can show a reminder. Send `check worktree cleanup` in the same
chat to review the worktrees on the next turn.
On macOS, closing a Rex pane opens a confirmation dialog if that Codex session
has eligible worktrees. The dialog appears after Rex releases the pane, which
can take until the undo-close window expires.

## Git Setup

git-credential-manager handles storing your github personal access token in mac os keychain.
The first time you clone a private repo / try to push to a protected repo, a GUI will prompt you to enter the access token.
You can find the old access token in your password manager, or just create a new one on GH.

## Peripherals Setup

1. Install [logitech options](https://www.logitech.com/en-us/product/options) to setup mouse.
Change scroll direction to natural.
2. Edit modifier keys for keyboard in keyboard settings.

## Git Cleanup

Reload the shell with `source ~/.zshrc` after updating these helpers. They require
Python 3.9+, Git, and GitHub CLI (`gh`) to verify branch PR history.

- `gwc` removes eligible worktrees and their branches.
- `gbd` removes eligible branches without worktrees; checked-out branches point you to `gwc`.
- Add `--dry-run` to preview without deletion or prompts. This still fetches the default branch from origin.
- Add `--force` to ask for a literal `y` for each item needing an override.
- Combine `--force --dry-run` to preview which items would need confirmation.

Automatic cleanup requires a matching merged or closed PR. Merged PRs must
pass commit or patch verification; branches without a matching PR are retained
even when their commits are already in the default branch. Backup branches,
detached worktrees, uncertain merge status, local changes to tracked files,
non-ignored untracked files, and initialized submodules require individual force
confirmation. Force removal can discard local commits and files. Inspect the
listed worktree with `git -C <path> status --short` before approving.
Ignored files do not block cleanup and are removed with the worktree.

Create active agent worktrees with `git worktree add --lock --reason "Agent working" ...`
and unlock them with `git worktree unlock <path>` only when ready for cleanup.

The primary/current worktree, default/current branch, and locked worktrees remain
protected even with `--force`. GitHub or Git verification failures are reported
and cannot be overridden. Force confirmation requires an interactive terminal;
there is no blanket yes option. Cleanup prints a summary and returns nonzero on
failures. Run helper tests with `python3 -m unittest discover -s tests -v`.
