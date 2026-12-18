# Set zsh as shell
if [ $SHELL != "/bin/zsh" ]; then
  echo "Changing shell to zsh"
  chsh -s /bin/zsh
fi

# Figure out if this is for work
if [ -z $1 ]; then
    IS_WORK=""
elif [ $1 == "--work" ]; then
    export IS_WORK="yes"
else
    echo "Invalid option $1. Pass no args, or the --work flag."
fi

# Install brew
if [ -z $(which brew) ]; then
    echo "Installing brew"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
    eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# Install brew things
brew bundle --file Brewfile

# Install pipx tools (LSP servers, etc. not available via brew)
pipx install basedpyright

if [ -n "$IS_WORK" ]; then
    echo "Installing work specific stuff"
    brew bundle --file Brewfile.work
    ./setup_work.sh
    # Create a flag file indicating that work stuff should be loaded in zshrc
    tap ~/.work
else
    echo "Skipping work specific stuff"
fi

# Install powerline fonts
if [ ! -d ./fonts ]; then
    ./install_fonts.sh
fi

# Install TPM (tmux plugin manager)
if [ ! -d "$HOME/.tmux/plugins/tpm" ]; then
  echo "Installing TPM"
  git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
fi

# Link dotfiles
mkdir -p ~/.config

link() {
    local src="$1" dst="$2"
    if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
        return
    fi
    if [ -e "$dst" ] && [ ! -L "$dst" ]; then
        echo "WARNING: $dst exists and is not a symlink — skipping. Move it manually first."
        return
    fi
    ln -fs "$src" "$dst"
    echo "Linked $dst -> $src"
}

DOTFILES="$(pwd)"
link "$DOTFILES/config/zsh/zshrc"             ~/.zshrc
link "$DOTFILES/config/zsh/.zsh_plugins.txt" ~/.zsh_plugins.txt
link "$DOTFILES/config/tmux/tmux.conf"       ~/.tmux.conf
REX_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/rex"
mkdir -p "$REX_CONFIG_DIR"
link "$DOTFILES/config/rex/init.lua" "$REX_CONFIG_DIR/init.lua"
mkdir -p ~/.config/herdr
link "$DOTFILES/config/herdr/config.toml" ~/.config/herdr/config.toml
mkdir -p ~/.local/bin
link "$DOTFILES/config/herdr/hwork" ~/.local/bin/hwork
mkdir -p ~/.config/herdr-app/mods
link "$DOTFILES/config/herdr-app/mods/hwork" ~/.config/herdr-app/mods/hwork
link "$DOTFILES/config/herdr-app/mods/hwork-spaces" ~/.config/herdr-app/mods/hwork-spaces
mkdir -p ~/.config/herdr-app/layouts
link "$DOTFILES/config/herdr-app/layouts/hwork-main.json" ~/.config/herdr-app/layouts/hwork-main.json
if command -v herdr >/dev/null 2>&1; then
    herdr plugin install lmilojevicc/herdr-splits.nvim --yes
fi
link "$DOTFILES/config/nvim"                 ~/.config/nvim
link "$DOTFILES/config/zsh/.p10k.zsh"        ~/.p10k.zsh
mkdir -p ~/.config/ghostty
link "$DOTFILES/config/ghostty/config"  ~/.config/ghostty/config
mkdir -p ~/.config/cmux
link "$DOTFILES/config/cmux/cmux.json" ~/.config/cmux/cmux.json
link "$DOTFILES/config/cmux/agent_status.py" ~/.config/cmux/agent_status.py
link "$DOTFILES/config/cmux/name_agent_tab.py" ~/.config/cmux/name_agent_tab.py
mkdir -p ~/.cmuxterm
link "$DOTFILES/config/cmux/automations.json" ~/.cmuxterm/automations.json
if [ ! -e ~/.local/state/cmux/tab-naming.json ]; then
    /usr/bin/python3 "$DOTFILES/config/cmux/name_agent_tab.py" --seed-existing
fi
mkdir -p ~/.config/direnv
link "$DOTFILES/config/direnv/direnv.toml" ~/.config/direnv/direnv.toml
CURSOR_USER="$HOME/Library/Application Support/Cursor/User"
mkdir -p "$CURSOR_USER"
link "$DOTFILES/config/cursor/settings.json"   "$CURSOR_USER/settings.json"
link "$DOTFILES/config/cursor/keybindings.json" "$CURSOR_USER/keybindings.json"
mkdir -p ~/.codex ~/.claude
link "$DOTFILES/agents/global.md" ~/.codex/AGENTS.md
CODEX_CONFIG_DIR="${CODEX_HOME:-$HOME/.codex}"
mkdir -p "$CODEX_CONFIG_DIR/hooks"
codex_cleanup_source="$DOTFILES/config/codex/worktree-cleanup.py"
codex_cleanup_link="$CODEX_CONFIG_DIR/hooks/worktree-cleanup.py"
link "$codex_cleanup_source" "$codex_cleanup_link"
if [ -L "$codex_cleanup_link" ] && [ "$(readlink "$codex_cleanup_link")" = "$codex_cleanup_source" ]; then
    /usr/bin/python3 "$codex_cleanup_link" register-hook
fi
link "$DOTFILES/agents/global.md" ~/.claude/CLAUDE.md
link "$DOTFILES/config/claude/settings.json" ~/.claude/settings.json
mkdir -p ~/.config/worktrunk
link "$DOTFILES/config/worktrunk/config.toml" ~/.config/worktrunk/config.toml
mkdir -p ~/.config/opencode
link "$DOTFILES/agents/global.md" ~/.config/opencode/AGENTS.md
link "$DOTFILES/config/opencode/cli.json" ~/.config/opencode/cli.json
link "$DOTFILES/config/opencode/opencode.json" ~/.config/opencode/opencode.json
mkdir -p ~/.pi/agent
link "$DOTFILES/agents/global.md" ~/.pi/agent/AGENTS.md
link "$DOTFILES/config/pi/keybindings.json" ~/.pi/agent/keybindings.json

"$DOTFILES/setup_agent_skills.sh"
"$DOTFILES/setup_worktrunk.sh"

# Wire up git delta config without overwriting ~/.gitconfig credentials
git config --global include.path "$DOTFILES/config/git/gitconfig"
