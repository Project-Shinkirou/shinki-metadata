"""Check the Web descriptor against the same immutable commit as native packages."""
import base64
import json
from pathlib import Path
import runpy
import sys
import unittest
from unittest.mock import Mock, patch


class WebRuntime(unittest.TestCase):
    def setUp(self):
        api = runpy.run_path(str(Path(__file__).with_name("refresh-core-catalog.py")))
        self.read = api["web_runtime_source"]
        self.expand = api["runtime_for_target"]
        self.native = dict(display_name="Demo", android_context="required", implementations=[
            dict(plugin_id="demo-one", family_id="one"), dict(plugin_id="demo-two", family_id="two")])
        self.subset = dict(self.native, implementations=self.native["implementations"][:1])
        self.tree = dict(truncated=False, tree=[dict(path=".shinki", type="tree", sha="b"*40)])

    def load(self, *answers):
        self.github = Mock(side_effect=answers)
        from types import SimpleNamespace
        def validate(base, web):
            if base != self.native or web != self.subset:
                raise ValueError("invalid subset")
            return web
        kit = SimpleNamespace(MAX_MANIFEST=8192, decode_json=json.loads, web_runtime_subset=validate)
        with patch.dict(self.read.__globals__, github=self.github), patch.dict(sys.modules, stage_core=kit):
            return self.read("Project-Shinkirou/demo", "a"*40, self.native)

    def test_exact_target(self):
        data = json.dumps(self.subset).encode()
        entry = dict(path="web-runtime.json", type="blob", mode="100644", sha="c"*40, size=len(data))
        blob = dict(encoding="base64", sha=entry["sha"], content=base64.b64encode(data))
        result = self.load(self.tree, dict(truncated=False, tree=[entry]), blob)
        self.assertEqual(self.github.call_args_list[0].args[0], "repos/Project-Shinkirou/demo/git/trees/"+"a"*40)
        self.assertEqual(self.github.call_args_list[-1].args[0], "repos/Project-Shinkirou/demo/git/blobs/"+"c"*40)
        web = self.expand(result, "wasm32-unknown-unknown")
        self.assertEqual(web["implementations"], self.subset["implementations"])
        self.assertEqual(web["android_context"], "optional")
        self.assertEqual(len(self.expand(self.native, "aarch64-linux-android")["implementations"]), 2)
        with self.assertRaises(ValueError):
            self.load(self.tree, dict(truncated=False, tree=[entry]), dict(blob, sha="d"*40))

    def test_absence_and_failures(self):
        self.assertEqual(self.load(self.tree, dict(truncated=False, tree=[])), self.native)
        for tree in (dict(truncated=True, tree=[]), dict(truncated=False, tree=[
                dict(path="web-runtime.json", type="blob", mode="120000", sha="c"*40, size=10)])):
            with self.assertRaises(ValueError):
                self.load(self.tree, tree)
        with self.assertRaises(OSError):
            self.load(self.tree, OSError("offline"))


if __name__ == "__main__":
    unittest.main()
