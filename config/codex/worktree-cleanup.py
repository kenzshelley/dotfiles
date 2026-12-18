#!/usr/bin/env python3
import json
import os
from pathlib import Path
import shlex
import stat
import subprocess
import sys
import tempfile


OWNER = 'codex-worktree-owner'
OFFERED = 'codex-worktree-cleanup-offered'
PYTHON = '/usr/bin/python3'


def codex_home():
    return Path(os.environ.get('CODEX_HOME') or Path.home() / '.codex')


def register_hook():
    config = codex_home() / 'hooks.json'
    target = config.resolve()
    data = json.loads(target.read_text()) if target.exists() else {}
    stop = data.setdefault('hooks', {}).setdefault('Stop', [])
    command = f'{PYTHON} "${{CODEX_HOME:-$HOME/.codex}}/hooks/worktree-cleanup.py" offer'
    if any(hook.get('command') == command for group in stop for hook in group['hooks']):
        return
    stop.append({'hooks': [{'type': 'command', 'command': command, 'timeout': 12}]})

    with tempfile.NamedTemporaryFile(mode='w', dir=target.parent, delete=False) as temporary:
        pending = Path(temporary.name)
        try:
            if target.exists():
                os.fchmod(temporary.fileno(), stat.S_IMODE(target.stat().st_mode))
            json.dump(data, temporary, indent=2)
            temporary.write('\n')
            temporary.close()
            pending.replace(target)
        finally:
            pending.unlink(missing_ok=True)


def git_path(cwd, option):
    result = subprocess.run(
        ['git', '-C', cwd, 'rev-parse', '--path-format=absolute', option],
        capture_output=True, text=True, timeout=2,
    )
    return Path(result.stdout.rstrip('\n')) if result.returncode == 0 else None


def mark():
    session = os.environ.get('CODEX_THREAD_ID')
    if not session:
        return
    git_dir = git_path('.', '--git-dir')
    if git_dir and git_dir.parent.name == 'worktrees':
        # Git removes the marker with the checkout, even if the branch name is reused.
        try:
            with (git_dir / OWNER).open('x') as marker:
                marker.write(session)
        except FileExistsError:
            pass


def belongs_to(git_dir, session):
    try:
        return (git_dir / OWNER).read_text() == session
    except FileNotFoundError:
        return False


def worktrunk(cwd, *args):
    return ['wt', '-C', cwd, '--config-set', 'remove.delete-branch=true', *args]


def eligible_worktrees(cwd, session, *, offered):
    common_dir = git_path(cwd, '--git-common-dir')
    if not common_dir:
        return
    owned = {
        marker.parent for marker in common_dir.glob(f'worktrees/*/{OWNER}')
        if belongs_to(marker.parent, session) and (marker.parent / OFFERED).is_file() == offered
    }
    if not owned:
        return

    current = git_path(cwd, '--show-toplevel')
    result = subprocess.run(
        worktrunk(cwd, 'step', 'prune', '--dry-run', '--min-age=0s', '--format=json'),
        capture_output=True, text=True, timeout=7, check=True,
    )
    output = result.stdout.strip()
    rows = json.loads(output) if output.startswith('[') else map(json.loads, output.splitlines())
    for row in rows:
        if row.get('kind') != 'worktree' or not row.get('branch_deleted'):
            continue
        path = Path(row['path'])
        if path == current:
            continue
        git_dir = git_path(path, '--git-dir')
        if git_dir in owned:
            yield path, git_dir, row['branch']


def offer():
    event = json.load(sys.stdin)
    if event.get('stop_hook_active') or not event.get('session_id'):
        return

    cwd = event['cwd']
    paths = []
    labels = []
    for path, git_dir, branch in eligible_worktrees(cwd, event['session_id'], offered=False):
        try:
            (git_dir / OFFERED).touch(exist_ok=False)
        except FileExistsError:
            continue
        paths.append(str(path))
        labels.append(f'{branch} ({path})')
    if paths:
        script = codex_home() / 'hooks' / 'worktree-cleanup.py'
        command = shlex.join([PYTHON, str(script), 'remove', cwd, *paths])
        print(json.dumps({
            'decision': 'block',
            'reason': (
                'Keep your task summary and ask whether to remove these clean, integrated '
                'worktrees and their local branches: ' + ', '.join(labels) + '. '
                'Wait for the user to explicitly approve cleanup in a new message. '
                'After approval, run this command and report the result: ' + command
            ),
        }))


def remove(cwd, paths):
    session = os.environ.get('CODEX_THREAD_ID')
    if not session:
        raise SystemExit('Run cleanup from the Codex session that created the worktrees.')
    eligible = {str(path) for path, _, _ in eligible_worktrees(cwd, session, offered=True)}
    approved = [path for path in paths if path in eligible]
    for path in paths:
        if path not in eligible:
            print(f'Skipped {path}. It is no longer eligible for cleanup.', flush=True)
    if approved:
        return subprocess.run(worktrunk(cwd, 'remove', '--foreground', *approved)).returncode
    return 0


if __name__ == '__main__':
    action, *args = sys.argv[1:]
    if action == 'register-hook':
        register_hook()
    elif action == 'mark':
        mark()
    elif action == 'offer':
        try:
            offer()
        except (OSError, ValueError, subprocess.SubprocessError) as error:
            print(json.dumps({'systemMessage': f'Worktree cleanup check failed. {error}'}))
    elif action == 'remove':
        raise SystemExit(remove(args[0], args[1:]))
    else:
        raise SystemExit(f'Unknown action {action!r}.')
