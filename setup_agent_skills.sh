#!/usr/bin/env bash
set -euo pipefail

dotfiles_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
skills_dir="$HOME/.agents/skills"
claude_skills_dir="$HOME/.claude/skills"
mkdir -p "$skills_dir" "$claude_skills_dir"

# link_skill SOURCE DESTINATION: symlink unless DESTINATION already exists.
link_skill() {
    local source="$1" destination="$2"
    if [ -L "$destination" ] && [ "$(readlink "$destination")" = "$source" ]; then
        return
    fi
    if [ -e "$destination" ] || [ -L "$destination" ]; then
        echo "WARNING: $destination already exists; preserving it."
        return
    fi
    ln -s "$source" "$destination"
    echo "Linked $destination -> $source"
}

for source in "$dotfiles_dir"/agents/skills/*; do
    [ -f "$source/SKILL.md" ] || continue
    link_skill "$source" "$skills_dir/$(basename "$source")"
done

# Claude Code reads only ~/.claude/skills, so mirror every shared skill there.
for source in "$skills_dir"/*; do
    [ -f "$source/SKILL.md" ] || continue
    name="$(basename "$source")"
    destination="$claude_skills_dir/$name"
    # Skip skills that Claude Code already has, whether linked or installed separately.
    [ -f "$destination/SKILL.md" ] && continue
    link_skill "../../.agents/skills/$name" "$destination"
done
