"""Black-box checks of the artifact users install; no Internet required."""
import json
import os
from pathlib import Path
import signal
import subprocess
import tempfile
import time
import unittest

CLI = Path(__file__).resolve().parents[1] / 'dist/yandex-internetometer'


class CommandLine(unittest.TestCase):
    def test_version(self):
        self.assertEqual(subprocess.check_output([CLI, '--version'], text=True).strip(),
                         'yandex-internetometer 0.1.0')

    def test_invalid_duration(self):
        run = subprocess.run([CLI, '--duration', '0', '--format=json'], capture_output=True, text=True)
        self.assertNotEqual(run.returncode, 0)
        self.assertFalse(json.loads(run.stdout)['ok'])
        self.assertIn('between', run.stderr)

    def test_interruption(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            fake = folder / 'curl'
            fake.write_text('#!/bin/sh\necho $$ > "$TEST_PID"\nexec sleep 30\n')
            fake.chmod(0o755)
            marker = folder / 'curl.pid'
            env = dict(os.environ, PATH=tmp + ':' + os.environ['PATH'], TMPDIR=tmp, TEST_PID=str(marker))
            p = subprocess.Popen([CLI, '--json'], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            try:
                for _ in range(100):
                    if marker.exists() and marker.stat().st_size:
                        break
                    time.sleep(0.1)
                pid = int(marker.read_text())
                p.send_signal(signal.SIGINT)
                p.communicate(timeout=8)
                self.assertEqual(p.returncode, 130)
                self.assertFalse(list(folder.glob('internetometer.*')))
                with self.assertRaises(ProcessLookupError):
                    os.kill(pid, 0)
            finally:
                if p.poll() is None:
                    p.kill()
                    p.wait()


if __name__ == '__main__':
    unittest.main()
