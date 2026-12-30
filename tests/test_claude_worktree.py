import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "config/rex/claude_worktree.py"
SESSION = "00000000-0000-4000-8000-000000000000"


class ClaudeWorktreeTest(unittest.TestCase):
    def setUp(self):
        # The script matches paths under ~ and /Users, so use a fake home and ~ paths.
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.home = Path(temp.name).resolve()
        self.env = {**os.environ, "HOME": str(self.home)}
        self.env.pop("CLAUDE_CONFIG_DIR", None)
        self.git("init", "-q", str(self.home / "main"))
        self.git("-C", str(self.home / "main"), "-c", "user.name=t", "-c", "user.email=t@t",
                 "commit", "-q", "--allow-empty", "-m", "init")
        for name in ("one", "two"):
            self.git("-C", str(self.home / "main"), "worktree", "add", "-q", str(self.home / name))

    def git(self, *args):
        subprocess.run(["git", *args], check=True, env=self.env, capture_output=True)

    def find(self, *lines):
        project = self.home / ".claude/projects/p"
        project.mkdir(parents=True, exist_ok=True)
        (project / f"{SESSION}.jsonl").write_text("\n".join(
            line if isinstance(line, str) else json.dumps(
                {"message": {"content": [{"type": "tool_use", "input": line}]}})
            for line in lines))
        result = subprocess.run([sys.executable, str(SCRIPT), SESSION], env=self.env,
                                capture_output=True, text=True, check=True)
        return result.stdout.strip()

    def test_uses_most_recent_worktree(self):
        self.assertEqual(self.find({"file_path": "~/one/a.py"}, {"command": "git -C ~/two status"}),
                         str(self.home / "two"))

    def test_skips_main_checkout_and_new_files(self):
        self.assertEqual(self.find({"file_path": "~/one/new/dir/a.py"}, {"command": "cd ~/main && ls"}),
                         str(self.home / "one"))

    def test_prints_nothing_without_a_worktree(self):
        self.assertEqual(self.find({"command": "ls ~/main"}), "")

    def test_ignores_malformed_lines(self):
        self.assertEqual(self.find({"command": "ls ~/one"}, '{"tool_use" broken', '["tool_use"]'),
                         str(self.home / "one"))


if __name__ == "__main__":
    unittest.main()
