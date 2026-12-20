"""Check release routing for the two packages sharing one producer."""
import runpy
import json
import sys
import tempfile
from unittest.mock import patch
import unittest
from pathlib import Path

script = runpy.run_path(str(Path(__file__).with_name("refresh-core-catalog.py")))
eligible = script["eligible_release"]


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

    def test_preview_is_not_eligible_for_legacy_or_nightly(self):
        marker = "<!-- shinki-emu-channel: abi4-preview -->"
        release = dict(tag_name="1.0.0-shinki-8", prerelease=True, body=marker,
                       published_at="today", draft=False)
        for plugin in ("rfvp", "CrySirror", "shinki.emu.cmvs", "shinki.emu.musica"):
            self.assertFalse(eligible(plugin, release))
            self.assertTrue(eligible(plugin, release, preview=True))
            for change in (dict(prerelease=False), dict(body=None), dict(draft=True),
                           dict(published_at=None), dict(tag_name="nightly-2-e5d27557653e")):
                self.assertFalse(eligible(plugin, dict(release, **change), preview=True))
        self.assertFalse(eligible("crysirror-nightly", release, preview=True))
        self.assertTrue(eligible("shinki.emu.cmvs", dict(release, body="legacy")))
        self.assertTrue(eligible("shinki.emu.musica", dict(release, body="legacy")))

    def test_preview_output_is_separate_and_exclusive(self):
        from types import SimpleNamespace
        with tempfile.TemporaryDirectory() as td:
            root = Path(td) / "metadata"
            producers = root / "engines" / "producers"
            producers.mkdir(parents=True)
            (producers / "demo.json").write_text("{}")
            live = root / "engines" / "runtime-cores"
            output = Path(td) / "candidate.json"
            stage = SimpleNamespace(ABI="shinki.emu.native.c.v4", MAX_ARCHIVE=100,
                                    MAX_MANIFEST=100, PLATFORMS={})
            modules = dict(stage_core=stage, core_runtime=SimpleNamespace(SCHEMA_V2="v2"),
                           verify_core_asset=SimpleNamespace(verify_standalone=None))
            args = ["refresh", "--root", str(root), "--corekit", td]
            def discover(engines, assignment, preview=False):
                self.assertTrue(preview)
                return [{"plugin_id": "demo"}]

            def invoke(*extra):
                with patch.object(sys, "argv", args + list(extra)), patch.object(sys, "path", sys.path[:]), \
                     patch.dict(sys.modules, modules), patch.dict(script["main"].__globals__, discover=discover):
                    script["main"]()

            with self.assertRaises(ValueError):
                invoke()
            with self.assertRaises(ValueError):
                invoke("--abi4-preview-output", str(root / "candidate.json"))
            invoke("--abi4-preview-output", str(output))
            self.assertEqual(json.loads(output.read_text()), [{"plugin_id": "demo"}])
            with self.assertRaises(FileExistsError):
                invoke("--abi4-preview-output", str(output))
            self.assertFalse(live.exists())
