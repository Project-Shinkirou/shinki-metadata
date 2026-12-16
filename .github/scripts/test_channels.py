"""Check release routing for the two packages sharing one producer."""
import runpy
import unittest
from pathlib import Path

eligible = runpy.run_path(str(Path(__file__).with_name("refresh-core-catalog.py")))["eligible_release"]


class Channels(unittest.TestCase):
    def test_cry_channels(self):
        stable = "0.2.0-shinki-11"
        nightly = "nightly-1-e5d27557653e"
        for tag, pre, expected in [(stable, False, "CrySirror"), (stable, True, None),
                                   (nightly, True, "crysirror-nightly"), (nightly, False, None),
                                   ("nightly-invalid", True, None)]:
            release = dict(tag_name=tag, prerelease=pre, published_at="today", draft=False)
            for plugin in ("CrySirror", "crysirror-nightly"):
                self.assertEqual(eligible(plugin, release), expected == plugin)
                self.assertFalse(eligible(plugin, dict(release, draft=True)))
                self.assertFalse(eligible(plugin, dict(release, published_at=None)))
