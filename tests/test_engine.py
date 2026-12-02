"""Run upstream protocol tests, measuring upload against the actual fixture traffic."""
import runpy
import sys
import unittest

fixture = runpy.run_path(sys.argv.pop(1))


class EngineTests(fixture['Tests']):
    def check_upload(self, rate, streams, size):
        seconds = 3
        lines = [self.up(str(i), rate=rate) for i in range(streams)]
        code, output, error, sample, _, _, leftovers = self.run_engine(
            'upload', lines, seconds=seconds, streams=streams, size=size)
        self.assertEqual(code, 0, error)
        self.assertTrue(sample['final'])
        self.assertEqual(sample['errors'], 0)
        self.assertEqual(leftovers, [])

        # The throttle sets an upper bound. Scheduling and per-POST latency
        # can lower the actual throughput, particularly on hosted macOS.
        counters = fixture['C']
        with counters.lock:
            ticks = list(counters.ticks)
        expected = 0
        for sid in range(streams):
            series = [(t, n) for t, s, n in ticks if s == str(sid)]
            self.assertTrue(series)
            start = series[0][0] + 1000  # engine warm-up
            end = start + seconds * 1000
            self.assertGreaterEqual(series[-1][0], end - 100)
            received = sum(n for t, n in series if start < t <= end)
            expected += received * 8 / seconds / 1e6
        self.assertGreater(expected, 0)
        self.assertLessEqual(expected, streams * rate / 1e6 * 1.1)
        self.assertAlmostEqual(float(output), expected, delta=expected * 0.08)

    def test_slow_upload(self):
        self.check_upload(4e6, 1, 65536)

    def test_upload_matches_server_counter_with_ok_response(self):
        self.check_upload(40e6, 2, 1048576)


if __name__ == '__main__':
    unittest.main()
