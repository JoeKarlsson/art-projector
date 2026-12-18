"""python3 -m unittest discover tests"""
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
import config  # noqa: E402  # tools/ joins sys.path on the line above


class ReadLoopsTest(unittest.TestCase):
    def loops_from(self, text):
        with tempfile.NamedTemporaryFile("w", suffix=".txt", delete=False) as f:
            f.write(text)
        self.addCleanup(os.remove, f.name)
        return config.read_loops(f.name)

    def test_skips_comments_and_blank_lines(self):
        loops = self.loops_from("# loops\n\njellyfish http://nas:8000/j.mp4\nembers https://x/e.mp4\n")
        self.assertEqual(loops, [["jellyfish", "http://nas:8000/j.mp4"], ["embers", "https://x/e.mp4"]])

    def test_rejects_a_line_without_a_url(self):
        with self.assertRaises(SystemExit):
            self.loops_from("jellyfish /Users/me/j.mp4\n")

    def test_missing_file_means_no_loops(self):
        self.assertEqual(config.read_loops("/nonexistent/loops.txt"), [])

    def test_brs_lists_each_loop(self):
        brs = config.config_brs("http://immich:2283/", [["koi", "http://nas/koi.mp4"]])
        self.assertIn('return "http://immich:2283"', brs)
        self.assertIn('{ name: "koi", url: "http://nas/koi.mp4" }', brs)


if __name__ == "__main__":
    unittest.main()
