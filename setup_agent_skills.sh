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

# Skills from other repositories. Each run installs the latest version.
# install_skill REPOSITORY SKILL
install_skill() {
    if ! command -v npx >/dev/null 2>&1; then
        echo "WARNING: npx not found; skipping skill $2 from $1."
        return
    fi
    DISABLE_TELEMETRY=1 npx --yes skills@latest add "$1" --skill "$2" \
        --global --agent codex claude-code --yes </dev/null >/dev/null ||
        echo "WARNING: could not install skill $2 from $1."
}

install_skill mattpocock/skills codebase-design
install_skill mattpocock/skills domain-modeling

# install_skill_as REPOSITORY SKILL ALIAS: install skills/SKILL under another name.
# `npx skills` cannot rename a skill, so rename a temporary copy and install that.
install_skill_as() (
    repository="$1" skill="$2" alias="$3"
    checkout="$(mktemp -d)"
    trap 'rm -rf "$checkout"' EXIT
    source="$checkout/skills/$skill"

    if ! git clone --quiet --depth 1 "https://github.com/$repository.git" "$checkout" ||
        ! grep -q "^name: $skill\$" "$source/SKILL.md"; then
        echo "WARNING: could not fetch skill $skill from $repository."
        return
    fi

    # Codex takes the name from SKILL.md and its UI text from agents/openai.yaml.
    NAME="$skill" ALIAS="$alias" perl -pi -e 's/^name: \Q$ENV{NAME}\E$/name: $ENV{ALIAS}/' "$source/SKILL.md"
    if [ -f "$source/agents/openai.yaml" ]; then
        NAME="$skill" ALIAS="$alias" perl -pi -e \
            's/\$\Q$ENV{NAME}\E\b/\$$ENV{ALIAS}/g; s/^(\s*display_name:).*/$1 "$ENV{ALIAS}"/' \
            "$source/agents/openai.yaml"
    fi
    install_skill "$source" "$alias"
)

install_skill_as heydamir/unslop unslop unslop-ui

# Claude Code reads only ~/.claude/skills, so mirror every shared skill there.
for source in "$skills_dir"/*; do
    [ -f "$source/SKILL.md" ] || continue
    name="$(basename "$source")"
    destination="$claude_skills_dir/$name"
    # Skip skills that Claude Code already has, whether linked or installed separately.
    [ -f "$destination/SKILL.md" ] && continue
    link_skill "../../.agents/skills/$name" "$destination"
done
