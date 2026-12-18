#!/usr/bin/env python3
import fcntl
import hashlib
import json
import os
from pathlib import Path
import shlex
import shutil
import stat
import subprocess
import sys
import tempfile


OWNER = 'codex-worktree-owner'
OFFERED = 'codex-worktree-cleanup-offered'
PYTHON = '/usr/bin/python3'
PRUNE_TIMEOUT = 60
DIALOG = '''
on run argv
    try
        set answer to display dialog (item 1 of argv) with title "Codex worktree cleanup" ¬
            buttons {"Keep", "Remove"} default button "Keep" cancel button "Keep" giving up after 120
        if not (gave up of answer) then return button returned of answer
    on error number -128
        return "Keep"
    end try
end run
'''
NOTIFICATION = '''
on run argv
    display notification (item 1 of argv) with title "Codex worktree cleanup"
end run
'''


def codex_home():
    return Path(os.environ.get('CODEX_HOME') or Path.home() / '.codex')


def register_hook():
    config = codex_home() / 'hooks.json'
    target = config.resolve()
    data = json.loads(target.read_text()) if target.exists() else {}
    hooks = data.setdefault('hooks', {})
    updated = False
    for event, action, timeout in (('Stop', 'offer', PRUNE_TIMEOUT + 15), ('Interrupt', 'interrupt', 3)):
        groups = hooks.setdefault(event, [])
        command = f'{PYTHON} "${{CODEX_HOME:-$HOME/.codex}}/hooks/worktree-cleanup.py" {action}'
        handler = next((hook for group in groups for hook in group['hooks']
                        if hook.get('command') == command), None)
        if handler is None:
            groups.append({'hooks': [{'type': 'command', 'command': command, 'timeout': timeout}]})
            updated = True
        elif handler.get('timeout') != timeout:
            handler['timeout'] = timeout
            updated = True
    if not updated:
        return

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
        watch_rex_pane('.', session)


def belongs_to(git_dir, session):
    try:
        return (git_dir / OWNER).read_text() == session
    except FileNotFoundError:
        return False


def worktrunk(cwd, *args):
    return ['wt', '-C', cwd, '--config-set', 'remove.delete-branch=true', *args]


def owned_worktrees(cwd, session, *, offered=None):
    common_dir = git_path(cwd, '--git-common-dir')
    if not common_dir:
        return set()
    return {
        marker.parent for marker in common_dir.glob(f'worktrees/*/{OWNER}')
        if belongs_to(marker.parent, session)
        and (offered is None or (marker.parent / OFFERED).is_file() == offered)
    }


def eligible_worktrees(cwd, session, *, offered):
    owned = owned_worktrees(cwd, session, offered=offered)
    if not owned:
        return

    current = git_path(cwd, '--show-toplevel')
    result = subprocess.run(
        worktrunk(cwd, 'step', 'prune', '--dry-run', '--min-age=0s', '--format=json'),
        capture_output=True, text=True, timeout=PRUNE_TIMEOUT, check=True,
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
    if owned_worktrees(cwd, event['session_id']):
        watch_rex_pane(cwd, event['session_id'])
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


def remove(cwd, paths, *, offered=True):
    session = os.environ.get('CODEX_THREAD_ID')
    if not session:
        raise SystemExit('Run cleanup from the Codex session that created the worktrees.')
    eligible = {str(path) for path, _, _ in eligible_worktrees(cwd, session, offered=offered)}
    approved = [path for path in paths if path in eligible]
    for path in paths:
        if path not in eligible:
            print(f'Skipped {path}. It is no longer eligible for cleanup.', flush=True)
    if approved:
        return subprocess.run(worktrunk(cwd, 'remove', '--foreground', *approved)).returncode
    return 0


def remind_on_interrupt():
    event = json.load(sys.stdin)
    session = event.get('session_id')
    if session and owned_worktrees(event['cwd'], session, offered=False):
        watch_rex_pane(event['cwd'], session)
        print(json.dumps({
            'systemMessage': (
                'This session has Worktrunk worktrees to review. '
                'Send "check worktree cleanup" in this chat to see what can be removed.'
            ),
        }))


def watch_rex_pane(cwd, session):
    block = os.environ.get('REX_BLOCK', '')
    if sys.platform != 'darwin' or not block.startswith('block:') or not shutil.which('rex'):
        return
    try:
        result = subprocess.run(
            ['git', '-C', cwd, 'worktree', 'list', '--porcelain', '-z'],
            capture_output=True, text=True, timeout=2, check=True,
        )
        primary = result.stdout.split('\0', 1)[0].removeprefix('worktree ')
        # The watcher must survive the terminal hangup and release Worktrunk's hook pipes.
        subprocess.Popen(
            [PYTHON, str(Path(__file__).resolve()), 'rex-close', block, primary],
            env={**os.environ, 'CODEX_THREAD_ID': session}, cwd=primary, start_new_session=True,
            stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        )
    except (OSError, subprocess.SubprocessError) as error:
        print(f'Rex close reminder could not start. {error}', file=sys.stderr)


def apple_script(script, message):
    return subprocess.run(
        ['osascript', '-e', script, message], capture_output=True, text=True, timeout=130,
    )


def cleanup_on_rex_close(block, primary):
    session = os.environ['CODEX_THREAD_ID']
    locks = codex_home() / 'rex-worktree-cleanup'
    locks.mkdir(mode=0o700, exist_ok=True)
    key = hashlib.sha256(os.fsencode(f'{block}\0{primary}\0{session}')).hexdigest()
    lock_path = locks / key
    with lock_path.open('a') as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return
        try:
            # Rex waits through the undo-close window before the pane is released.
            result = subprocess.run(
                ['rex', '--autostart=false', 'wait', '--json', block],
                capture_output=True, text=True,
            )
            closed = result.stdout.strip() and json.loads(result.stdout).get('block_id') == block
            if not closed and result.returncode != 3:
                return
            candidates = list(eligible_worktrees(primary, session, offered=None))
            if not candidates:
                return
            choices = '\n'.join(f'{branch} ({path})' for path, _, branch in candidates)
            answer = apple_script(DIALOG, 'Remove these worktrees and their merged local branches?\n\n' + choices)
            answer.check_returncode()
            if answer.stdout.strip() == 'Remove':
                status = remove(primary, [str(path) for path, _, _ in candidates], offered=None)
                if status:
                    apple_script(NOTIFICATION, f'Worktree cleanup was incomplete. Review with wt list in {primary}.')
        except (OSError, ValueError, subprocess.SubprocessError):
            apple_script(NOTIFICATION, f'Worktree cleanup could not finish. Review with wt list in {primary}.')
        finally:
            lock_path.unlink(missing_ok=True)


if __name__ == '__main__':
    action, *args = sys.argv[1:]
    if action == 'register-hook':
        register_hook()
    elif action == 'mark':
        mark()
    elif action in ('offer', 'interrupt'):
        try:
            (offer if action == 'offer' else remind_on_interrupt)()
        except (OSError, ValueError, subprocess.SubprocessError) as error:
            print(json.dumps({'systemMessage': f'Worktree cleanup check failed. {error}'}))
    elif action == 'remove':
        raise SystemExit(remove(args[0], args[1:]))
    elif action == 'rex-close':
        cleanup_on_rex_close(args[0], args[1])
    else:
        raise SystemExit(f'Unknown action {action!r}.')
