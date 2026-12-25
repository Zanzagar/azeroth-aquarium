"""Run with tools/capped.sh python3 tests/test_codex_review.py. No live review."""
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import unittest

CAP_WARNING = 'capped.sh: WARNING: running WITHOUT the memory cap (systemd unreachable); see docs/agents/codex.md\n'
ROOT = Path(__file__).resolve().parents[1]


class ReviewTest(unittest.TestCase):
    def setUp(self):
        scratch = TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.root = Path(scratch.name)
        self.user = self.root / 'user'
        self.user.mkdir()
        self.caller = self.root / 'caller'
        self.caller.mkdir()
        self.home = self.root / 'state'
        self.home.mkdir()
        self.lock = self.root / 'heavy.lock'
        self.output = self.root / 'logs' / 'review.txt'
        self.called = self.root / 'request'
        # Neither a live model call nor a Windows process check belongs in this test.
        for name, body in [('tasklist.exe', 'exit 1'), ('codex', '''
printf '%s\\n' "$@" > "$CALL"
printf '%s' "$RESPONSE"
printf '%s' "$DIAGNOSTIC" >&2
exit "$STATUS"''')]:
            program = self.root / name
            program.write_text('#!/bin/sh\n' + body + '\n')
            program.chmod(0o700)

    def review(self, response, status=0, *, diagnostic='', tree=None, cdpath=None):
        env = dict(os.environ, PATH=str(self.root) + os.pathsep + os.environ['PATH'],
                   HOME=str(self.user), HEAVY_LOCK=str(self.lock),
                   CALL=str(self.called), RESPONSE=response, STATUS=str(status), DIAGNOSTIC=diagnostic)
        if self.home is None:
            env.pop('CODEX_HOME', None)
        else:
            env['CODEX_HOME'] = str(self.home)
        if cdpath is not None:
            env['CDPATH'] = str(cdpath)
        return subprocess.run([ROOT / 'tools/codex-review.sh', tree or self.root, self.output, 'Check storage'],
                              cwd=self.caller, capture_output=True, env=env, timeout=12, umask=0o022)

    def test_memory_cap_warning_reaches_caller_without_other_diagnostics(self):
        run = self.review('Verdict: approve\n', diagnostic=CAP_WARNING + 'private progress\n')
        self.assertEqual((run.returncode, run.stdout, run.stderr),
                         (0, b'Verdict: approve\n', b'codex-review.sh: WARNING: running WITHOUT the memory cap\n'))

    def test_read_only_state_stops_before_start(self):
        self.home.chmod(0o500)
        self.addCleanup(self.home.chmod, 0o700)
        self.assertFalse(os.access(self.home, os.W_OK), 'Run as the regular project user')
        run = self.review('Verdict: approve\n')
        self.assertEqual((run.returncode, self.called.exists(), b'read-only' in run.stderr),
                         (5, False, True))

    def test_failed_process_cannot_approve(self):
        run = self.review('Verdict: approve\n', 17)
        self.assertEqual((run.returncode, run.stdout, self.output.read_bytes()), (17, b'', b'Verdict: approve\n'))

    def test_missing_or_inexact_final_verdict(self):
        for text in ('', 'startup failed\n', 'Verdict: approve\nincomplete\n',
                     'Verdict: approve\n\n', 'Verdict: approve\r', 'Verdict: approve later\n', ' Verdict: approve\n'):
            with self.subTest(response=text):
                run = self.review(text)
                self.assertEqual((run.returncode, run.stdout, self.output.read_bytes()), (6, b'', text.encode()))

    def test_completed_review_preserves_pins_and_finding(self):
        for verdict, ending in [('approve', '\n'), ('needs-attention', '\r\n'), ('approve', '')]:
            with self.subTest(verdict=verdict, ending=ending):
                line = 'Verdict: ' + verdict
                text = 'Review details\n' + line + ending
                run = self.review(text)
                self.assertEqual((run.returncode, run.stdout, self.output.read_bytes(), self.called.read_text().splitlines()[:7]),
                                 (0, (line + '\n').encode(), text.encode(), ['exec', '--sandbox', 'read-only', '-m',
                                  'gpt-6.3-astra', '-c', 'model_reasoning_effort=ultra']))

    def test_unavailable_login_is_reported_without_repeating_the_log(self):
        error = 'Error: Not logged in. Run codex login.\n'
        for out, diagnostic in [(error, ''), ('Verdict: approve\n', error)]:
            with self.subTest(diagnostic=bool(diagnostic)):
                run = self.review('Review details\n' + out, 1, diagnostic=diagnostic)
                self.assertEqual((run.returncode, run.stdout, b'signed-in' in run.stderr, b'Review details' in run.stderr),
                                 (1, b'', True, False))

    def test_diagnostics_cannot_supply_a_verdict(self):
        run = self.review('', diagnostic='Verdict: approve\n')
        self.assertEqual((run.returncode, run.stdout, self.output.read_bytes()), (6, b'', b''))

    def test_relative_state_is_checked_in_the_review_worktree(self):
        self.home = Path('state')
        run = self.review('Verdict: approve\n')
        self.assertEqual((run.returncode, run.stdout, self.called.exists()), (0, b'Verdict: approve\n', True))

    def test_state_must_be_a_searchable_directory(self):
        file = self.root / 'ordinary-file'
        file.touch()
        file.chmod(0o700)  # Writable and executable, but still a file.
        blocked = self.root / 'no-search'
        blocked.mkdir(mode=0o600)
        self.addCleanup(blocked.chmod, 0o700)
        for state in (file, blocked):
            with self.subTest(state=state.name):
                self.called.unlink(missing_ok=True)
                self.home = state
                run = self.review('Verdict: approve\n')
                self.assertEqual((run.returncode, self.called.exists()), (5, False))

    def test_cli_can_create_default_state_in_a_fresh_home(self):
        self.home = None
        run = self.review('Verdict: approve\n')
        self.assertEqual((run.returncode, run.stdout, self.called.exists()), (0, b'Verdict: approve\n', True))

    def test_the_caller_cannot_supply_missing_explicit_state(self):
        (self.caller / 'missing').mkdir()
        self.home = Path('missing')
        run = self.review('Verdict: approve\n')
        self.assertEqual((run.returncode, self.called.exists()), (5, False))

    def test_dangling_default_state_is_not_a_fresh_home(self):
        self.home = None
        (self.user / '.codex').symlink_to(self.root / 'absent')
        run = self.review('Verdict: approve\n')
        self.assertEqual((run.returncode, self.called.exists()), (5, False))

    def test_relative_output_and_lock_stay_in_the_callers_directory(self):
        self.output = Path('logs/review.txt')
        self.lock = Path('locks/review')
        run = self.review('Verdict: approve\n')
        self.assertEqual((run.returncode, (self.caller / self.output).is_file(), (self.caller / self.lock).is_file(),
                          (self.root / self.output).exists(), (self.root / self.lock).exists()),
                         (0, True, True, False, False))

    def test_only_the_response_reaches_callers_and_both_logs_are_private(self):
        finding = 'Keep the new folder.\r\nVerdict: needs-attention\r\n'
        progress = 'Reviewing...\nVerdict: approve\n'
        run = self.review(finding, diagnostic=progress)
        logs = sorted(self.output.parent.glob('review.txt.stderr.*'))
        self.assertEqual((run.returncode, run.stdout, self.output.read_bytes(), self.output.stat().st_mode & 0o077,
                          [(p.read_bytes().removeprefix(CAP_WARNING.encode()), p.stat().st_mode & 0o077) for p in logs]),
                         (0, b'Verdict: needs-attention\n', finding.encode(), 0, [(progress.encode(), 0)]))

    def test_a_reused_output_name_does_not_inherit_old_log_permissions(self):
        self.output.parent.mkdir()
        self.output.write_text('Verdict: approve\n')
        self.output.chmod(0o644)
        run = self.review('Verdict: needs-attention\n')
        self.assertEqual((run.returncode, self.output.read_bytes(), self.output.stat().st_mode & 0o077),
                         (0, b'Verdict: needs-attention\n', 0))

    def test_a_shell_search_path_cannot_select_the_wrong_review_tree(self):
        search = self.root / 'search'
        for parent in [search, self.caller]:
            (parent / 'project').mkdir(parents=True)
        (self.caller / 'project' / 'state').mkdir()
        self.home = Path('state')
        run = self.review('Verdict: approve\n', tree='project', cdpath=search)
        self.assertEqual((run.returncode, run.stdout), (0, b'Verdict: approve\n'))

    def test_concurrent_publication_cannot_supply_another_reviewers_verdict(self):
        # Another reviewer publishes its complete answer at the same name
        # immediately after the first move. Neither reply can be trusted there.
        move = self.root / 'mv'
        move.write_text("""#!/bin/sh
set -eu
/usr/bin/mv "$@"
for destination in "$@"; do :; done
printf 'Verdict: approve\\n' > "$destination.other"
/usr/bin/mv -fT -- "$destination.other" "$destination"
""")
        move.chmod(0o700)
        for answer in ('incomplete\n', 'Verdict: needs-attention\n'):
            with self.subTest(answer=answer):
                run = self.review(answer)
                self.assertEqual((run.returncode, run.stdout, self.output.read_bytes()),
                                 (6, b'', b'Verdict: approve\n'))

    def test_in_place_change_after_publication_invalidates_the_answer(self):
        move = self.root / 'mv'
        move.write_text("""#!/bin/sh
set -eu
/usr/bin/mv "$@"
for destination in "$@"; do :; done
printf 'Verdict: needs-attention\\n' > "$destination"
""")
        move.chmod(0o700)
        run = self.review('Verdict: approve\n')
        self.assertEqual((run.returncode, run.stdout, self.output.read_bytes()),
                         (6, b'', b'Verdict: needs-attention\n'))


    def test_matching_late_writes_cannot_validate_a_stale_approval(self):
        # Keep a writable reference to the reviewer's stream, as a child
        # process inheriting stdout could. Append to both after publication.
        reviewer = self.root / 'codex'
        reviewer.write_text("""#!/bin/sh
set -eu
ln "$HOME"/../logs/review.txt.response.* "$CALL.stream"
printf '%s' "$RESPONSE"
""")
        move = self.root / 'mv'
        move.write_text("""#!/bin/sh
set -eu
/usr/bin/mv "$@"
for destination in "$@"; do :; done
printf 'Verdict: needs-attention\\n' >> "$CALL.stream"
printf 'Verdict: needs-attention\\n' >> "$destination"
""")
        move.chmod(0o700)
        run = self.review('Verdict: approve\n')
        self.assertEqual((run.returncode, run.stdout, self.output.read_bytes()),
                         (6, b'', b'Verdict: approve\nVerdict: needs-attention\n'))


    def test_publication_failure_keeps_the_review_process_status(self):
        self.output.mkdir(parents=True)
        for status, expected in [(17, 17), (0, 6)]:
            with self.subTest(status=status):
                run = self.review('Verdict: approve\n', status)
                self.assertEqual((run.returncode, run.stdout, b'publish' in run.stderr),
                                 (expected, b'', True))


if __name__ == '__main__':
    unittest.main()
