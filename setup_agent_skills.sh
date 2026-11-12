#!/usr/bin/env bash
set -euo pipefail

dotfiles_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
skills_dir="$HOME/.agents/skills"
mkdir -p "$skills_dir"

for source in "$dotfiles_dir"/agents/skills/*; do
    [ -f "$source/SKILL.md" ] || continue
    destination="$skills_dir/$(basename "$source")"
    if [ -L "$destination" ] && [ "$(readlink "$destination")" = "$source" ]; then
        continue
    fi
    if [ -e "$destination" ] || [ -L "$destination" ]; then
        echo "WARNING: $destination already exists; preserving it."
        continue
    fi
    ln -s "$source" "$destination"
    echo "Linked $destination -> $source"
done
