#!/usr/bin/env python3
"""Print the linked Git worktree a Claude Code session used most recently.

Usage: claude_worktree.py SESSION_ID

Reads the session's transcript, newest first, for paths in tool calls. Prints
nothing when no path is inside a linked worktree. The transcript format is
internal to Claude Code, so anything unexpected is skipped.
"""

import json
import os
import re
import subprocess
import sys
from pathlib import Path

PATH = re.compile(r"""(?:~|/Users/[^/\s"';|&]+)/[^\s"'`;|&<>(){}$*\\:,]+""")
INPUT_KEYS = ("file_path", "path", "command")


def linked_worktree(path, cache):
    """Return the linked worktree containing path, or None."""
    path = os.path.expanduser(path)
    while not os.path.isdir(path):
        path = os.path.dirname(path)
    if path not in cache:
        result = subprocess.run(
            ["git", "-C", path, "rev-parse", "--path-format=absolute",
             "--show-toplevel", "--git-dir", "--git-common-dir"],
            capture_output=True, text=True,
        )
        lines = result.stdout.splitlines()
        # Only a linked worktree has a Git directory apart from the shared one.
        linked = result.returncode == 0 and len(lines) == 3 and lines[1] != lines[2]
        cache[path] = lines[0] if linked else None
    return cache[path]


def tool_inputs(transcript):
    """Yield each tool call's input, newest first."""
    lines = transcript.read_text(encoding="utf-8", errors="ignore").splitlines()
    for line in reversed(lines):
        if '"tool_use"' not in line:
            continue
        try:
            content = json.loads(line)["message"]["content"]
        except (ValueError, KeyError, TypeError):
            continue
        for block in reversed(content if isinstance(content, list) else []):
            if isinstance(block, dict) and block.get("type") == "tool_use":
                tool_input = block.get("input")
                if isinstance(tool_input, dict):
                    yield tool_input


def latest_worktree(transcript):
    cache = {}
    for tool_input in tool_inputs(transcript):
        text = "\n".join(str(tool_input.get(key, "")) for key in INPUT_KEYS)
        for path in reversed(PATH.findall(text)):
            worktree = linked_worktree(path, cache)
            if worktree:
                return worktree
    return None


def main():
    session_id = sys.argv[1] if len(sys.argv) == 2 else ""
    if not re.fullmatch(r"[0-9a-fA-F-]{36}", session_id):
        sys.exit("Usage: claude_worktree.py SESSION_ID")
    config = Path(os.environ.get("CLAUDE_CONFIG_DIR") or Path.home() / ".claude")
    for transcript in config.glob(f"projects/*/{session_id}.jsonl"):
        worktree = latest_worktree(transcript)
        if worktree:
            print(worktree)
            return


if __name__ == "__main__":
    main()
