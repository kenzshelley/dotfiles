#!/usr/bin/env bash
set -euo pipefail

if command -v codex >/dev/null 2>&1; then
    wt config plugins codex install --yes
    codex plugin add worktrunk-markers@worktrunk
else
    echo "Codex CLI not found; run ./setup_worktrunk.sh after installing it."
fi

wt config plugins opencode install --yes

skill_dir="${OPENCODE_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/opencode}/skills/worktrunk"
if [ -e "$skill_dir" ] || [ -L "$skill_dir" ]; then
    echo "Preserving existing OpenCode skill at $skill_dir"
    exit 0
fi

# OpenCode's plugin supplies hooks; install the upstream configuration skill separately.
skill_version="0.81.0"
skill_tmp="$(mktemp -d)"
trap 'rm -rf "$skill_tmp"' EXIT
curl --fail --location --silent --show-error \
    "https://github.com/max-sixty/worktrunk/archive/refs/tags/v${skill_version}.tar.gz" \
    --output "$skill_tmp/worktrunk.tar.gz"
tar -xzf "$skill_tmp/worktrunk.tar.gz" -C "$skill_tmp" \
    "worktrunk-${skill_version}/skills/worktrunk"
mkdir -p "$(dirname "$skill_dir")"
mv "$skill_tmp/worktrunk-${skill_version}/skills/worktrunk" "$skill_dir"
echo "Installed OpenCode Worktrunk skill v${skill_version} at $skill_dir"
