"""Offline catalog fixture. Does not call the public release verifier."""
import hashlib
import json
import zipfile
from unittest.mock import Mock, patch
import runpy
from pathlib import Path
import tempfile
import unittest

from catalog_v3 import game_configs, core_titles, patch_supplement, WEB_PROFILES, record, archived_assets, ABI, encode, sha, snapshot, stage


class Catalog(unittest.TestCase):
    def test_game_configs(self):
        rows = [{"runtime": {"implementations": [{"plugin_id": "example"}]}}]
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            folder = root / "resources/v1/r23/example"
            folder.mkdir(parents=True)
            self.assertEqual(game_configs(root, rows), {})
            (folder / "unrelated.toml").write_text("ignored = true")
            path = folder / "config.toml"
            data = b"canvas = [800, 600]\n"
            path.write_bytes(data)
            files = game_configs(root, rows)
            self.assertEqual(files, {"resources/v1/r23/example/config.toml": data})
            _, index = snapshot([], "1"*40, configs=files)
            self.assertEqual(json.loads(index)["files"][-1], {
                "path": path.relative_to(root).as_posix(), "sha256": sha(data), "size": len(data)})
            with self.assertRaises(ValueError):
                game_configs(root, [])
            for invalid in (b"", b"[", b"# empty", b"x" * 1048577):
                path.write_bytes(invalid)
                with self.assertRaises(ValueError):
                    game_configs(root, rows)

    def test_titles(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            path = root / "core-titles.json"
            for bad in ['{}', '{"demo":"A","demo":"B"}', '{"demo":" "}',
                        '{"demo":"A","shinki.emu.example":"example"}']:
                path.write_text(bad)
                with self.assertRaises(ValueError):
                    core_titles(root, [{"plugin_id": "demo"}])

    def test_patch_supplement_requires_registered_logical_core_and_script(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            path = root / "patches/catalog-v3/example.json"
            path.parent.mkdir(parents=True)
            rows = [{"plugin_id": "package", "runtime": {"implementations": [{"plugin_id": "logical"}]}}]
            entry = {"id": "example", "recipe": {"script": "example.luau"}, "emulators": ["logical"]}
            path.write_bytes(encode(entry))
            with self.assertRaisesRegex(ValueError, "missing v3 recipe"):
                patch_supplement(root, rows)
            (root / "patches/example.luau").write_text("return {}")
            self.assertEqual(patch_supplement(root, rows)["entries"], [entry])
            for bad in [dict(id="other"), dict(emulators=["typo"]), dict(emulators=["package"])]:
                path.write_bytes(encode(dict(entry, **bad)))
                with self.assertRaisesRegex(ValueError, "invalid v3 patch"):
                    patch_supplement(root, rows)
            path.write_bytes(encode(entry))
            duplicate = root / "patches/entries/example.json"
            duplicate.parent.mkdir()
            duplicate.write_bytes(encode(entry))
            with self.assertRaisesRegex(ValueError, "invalid v3 patch"):
                patch_supplement(root, rows)

    def test_early_release_pins_cover_published_targets(self):
        scripts = Path(__file__).parent
        root = scripts.parents[1]
        pins = json.loads((scripts / "early-releases.json").read_bytes())
        for plugin, pin in pins.items():
            assignment = root / "engines/producers" / (plugin + ".json")
            self.assertEqual(json.loads(assignment.read_bytes())["repo"], pin["repo"])
            for platform, asset in pin["assets"].items():
                row = json.loads((root / "engines/catalog-v3" / plugin / platform /
                                  (pin["tag"] + ".json")).read_bytes())
                self.assertEqual(row["url"], f'{pin["repo"]}/releases/download/{pin["tag"]}/{asset["name"]}')
                self.assertEqual((row["size"], row["sha256"], row["runtime"]["target"]),
                                 (asset["size"], asset["sha256"], asset["target"]))
                self.assertEqual(record(row)["platform"], platform.split("-")[0])

    def test_early_release_rejects_changed_tag_before_download(self):
        scripts = Path(__file__).parent
        api = runpy.run_path(str(scripts / "refresh-core-catalog.py"))
        plugin, pin = next(iter(json.loads((scripts / "early-releases.json").read_bytes()).items()))
        release = dict(tag_name=pin["tag"], published_at="2026", draft=False, prerelease=False)
        public = api["public_v3"]
        with patch.dict(public.__globals__, github=Mock(return_value=release),
                        tagged_commit=Mock(return_value="0"*40)):
            with self.assertRaisesRegex(ValueError, "historical source changed"):
                public(scripts.parents[1], plugin, pin["repo"], pin["tag"])

    def test_layout2_is_never_ingested_by_the_legacy_verifier(self):
        read = runpy.run_path(str(Path(__file__).with_name("refresh-core-catalog.py")))["read_package"]
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "example.zip"
            with zipfile.ZipFile(path, "w") as package:
                package.writestr("core.json", json.dumps({"abi": ABI}))
            data = path.read_bytes()
            asset = ("x86_64-pc-windows-msvc", "1.0.0", path.name, "https://example.invalid",
                     len(data), hashlib.sha256(data).hexdigest())
            verify = Mock()
            args = ("org/repo", "a"*40, "fixture", asset, path.parent)
            with patch.dict(read.__globals__, MAX_MANIFEST=4096, verify_standalone=verify), patch("subprocess.run"):
                self.assertIsNone(read(*args, legacy=True))
                verify.assert_not_called()
                self.assertEqual(read(*args)["abi"], ABI)
                verify.assert_called_once()
                path.write_bytes(data + b"x")
                with self.assertRaisesRegex(ValueError, "digest"):
                    read(*args, legacy=True)

    def test_channel_boundaries(self):
        api = runpy.run_path(str(Path(__file__).with_name("refresh-core-catalog.py")))
        release = dict(tag_name="1.2.3", immutable=True, published_at="2026", draft=False,
                       prerelease=False, body="", assets=[dict(name="fixture-web-wasm32.zip")])
        self.assertEqual(api["assets_for"](release, "repo", "fixture"), {})
        self.assertTrue(api["stable_v3"]("fixture", release))
        self.assertTrue(api["stable_v3"]("fixture", release | dict(immutable=False)))
        for change in (dict(body="<!-- shinki-emu-channel: abi4-preview -->"), dict(draft=True),
                       dict(prerelease=True), dict(published_at=None)):
            self.assertFalse(api["stable_v3"]("shinki.emu.cmvs", release | change))

    def test_mutable_release_reread(self):
        import base64
        api = runpy.run_path(str(Path(__file__).with_name("refresh-core-catalog.py")))
        verify = api["verified_v3_rows"]
        repo = "Project-Shinkirou/fixture"
        tag = "1.0.0"
        commit = "a" * 40
        target, platform = "x86_64-pc-windows-msvc", "windows-x86_64"
        verify.__globals__.update(PLATFORMS={target: platform}, MAX_ARCHIVE=1024)
        name = f"shinki-emu-core-fixture-{tag}-{platform}.zip"
        url = f"https://github.com/{repo}/releases/download/{tag}/{name}"
        asset = dict(id=2, name=name, state="uploaded", browser_download_url=url,
                     size=10, digest="sha256:" + "b"*64)
        release = dict(id=1, immutable=False, tag_name=tag, published_at="2026",
                       draft=False, prerelease=False, assets=[asset],
                       body=f"https://github.com/{repo}/tree/{commit}")
        assets = api["assets_for"](release, repo, "fixture")
        self.assertEqual(len(assets), 1)
        def run(current):
            with patch.dict(verify.__globals__, tagged_commit=lambda *_: commit,
                            github=Mock(side_effect=[dict(content=base64.b64encode(b"{}")), current]),
                            runtime_for_target=lambda *_: {}, SCHEMA_V2="fixture",
                            read_package=lambda *_: dict(abi=ABI, schema="fixture", runtime={})):
                return verify(repo, "fixture", release, assets, "MIT")
        self.assertEqual(run(release)[0]["sha256"], "b"*64)
        for change in (dict(id=9), dict(draft=True), dict(tag_name="different"),
                       dict(assets=[asset | dict(id=9)]),
                       dict(assets=[asset | dict(digest="sha256:"+"c"*64)]),
                       dict(assets=[asset | dict(browser_download_url="wrong")])):
            with self.assertRaises(ValueError):
                run(release | change)

    def test_legacy_receipts_cannot_be_relabelled(self):
        row = dict(platform="windows-x86_64", abi="shinki.emu.native.c.v3", release_tag="old",
                   version="1.0.0", runtime=dict(target="x86_64-pc-windows-msvc"), url="old", size=1, sha256="a"*64)
        assets = {row["platform"]: (row["runtime"]["target"], row["version"], "fixture", "old", 1, row["sha256"])}
        release = dict(tag_name="old", assets=[])
        self.assertTrue(archived_assets(release, assets, [row]))
        with self.assertRaisesRegex(ValueError, "historical asset changed"):
            archived_assets(release, assets, [dict(row, size=2)])
        self.assertFalse(archived_assets(release, assets, [dict(row, abi=ABI)]))

    def test_pre_runtime_archives_and_unindexed_releases(self):
        old = "shinki.emu.native.c.v3"
        row = dict(platform="windows-x86_64", abi=old, release_tag="old",
                   version="1.0.0", url="old", size=1, sha256="a"*64)
        assets = {row["platform"]: ("x86_64-pc-windows-msvc", row["version"], "fixture",
                                     "old", 1, row["sha256"])}
        release = dict(tag_name="old", assets=[])
        self.assertTrue(archived_assets(release, assets, [row], pre_runtime=True))
        with self.assertRaisesRegex(ValueError, "historical asset changed"):
            archived_assets(release, assets, [dict(row, sha256="b"*64)], pre_runtime=True)
        legacy = runpy.run_path(str(Path(__file__).with_name("refresh-core-catalog.py")))["legacy_only"]
        def classify(*abis):
            with patch.dict(legacy.__globals__, download_manifest=Mock(
                    side_effect=[(b"", dict(abi=abi)) for abi in abis])):
                return legacy(dict(enumerate(abis)))
        self.assertTrue(classify(old, old))
        self.assertFalse(classify(ABI))
        with self.assertRaisesRegex(ValueError, "unknown or mixed"):
            classify(old, ABI)

    def test_v4_only_release_needs_no_archived_v3_license(self):
        discover = runpy.run_path(str(Path(__file__).with_name("refresh-core-catalog.py")))["discover"]
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            producer = root / "example.json"
            producer.write_bytes(encode(dict(repo="https://github.com/Project-Shinkirou/example")))
            release = dict(tag_name="1.0.0", id=1, draft=False, prerelease=False, published_at="2026")
            assets = {"windows-x86_64": ("target", "1.0.0", "name", "url", 1, "a" * 64)}
            with patch.dict(discover.__globals__, github=lambda *a, **kw: [[release]],
                            assets_for=lambda *a: assets, legacy_only=lambda a: False):
                self.assertEqual(discover(root, producer), [])
                with patch.dict(discover.__globals__, legacy_only=lambda a: True):
                    with self.assertRaisesRegex(ValueError, "reviewed catalog license"):
                        discover(root, producer)

    def test_mixed_and_rollback(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            plugin = "example"
            repo = "https://github.com/Project-Shinkirou/example"
            registry = root / "engines/producers"
            registry.mkdir(parents=True)
            (registry / "example.json").write_bytes(encode(dict(repo=repo)))
            (root / "engines/core-titles.json").write_bytes(encode({"example": "Example"}))
            old = root / "v2.json"
            old.write_bytes(b"legacy")
            platforms = {"x86_64-pc-windows-msvc": "windows-x86_64", "wasm32-unknown-emscripten": "web-wasm32"}
            out = root / "v3"
            history = {}
            def build(version):
                rows = []
                history[version] = rows
                for target, platform in platforms.items():
                    row = dict(plugin_id=plugin, repo=repo, version=version, release_tag=version,
                               platform=platform, abi=ABI, runtime=dict(target=target))
                    if platform == "windows-x86_64" and version == "2.0.0":
                        row["runtime"]["implementations"] = [dict(plugin_id="logical", family_id="demo")]
                    if platform == "web-wasm32":
                        digest = row["sha256"] = sha(version.encode())
                        key = (plugin, version, digest)
                        with self.assertRaises(ValueError):
                            record(row)
                        WEB_PROFILES[key] = "browser" if version == "1.0.0" else "browser-portable-v1"
                        self.addCleanup(WEB_PROFILES.pop, key)
                        with self.assertRaises(ValueError):
                            record(dict(row, sha256="0" * 64))
                    path = root / "engines/catalog-v3" / plugin / platform / (version + ".json")
                    path.parent.mkdir(parents=True, exist_ok=True)
                    path.write_bytes(encode(row))
                    rows.append(row)
                stage(root, out, "1" * 40, platforms, lambda plugin, repo, tag: history[tag])
                data, index = [(out / name).read_bytes() for name in ("cores.json", "index.json")]
                self.assertEqual(sha(data), json.loads(index)["files"][0]["sha256"])
                titles = (out / "core-titles.json").read_bytes()
                self.assertEqual(json.loads(titles), {"example": "Example"})
                self.assertEqual(json.loads(index)["files"][1]["sha256"], sha(titles))
                self.assertEqual((out / "snapshots" / sha(index) / "core-titles.json").read_bytes(), titles)
                return data, index
            data, index = build("1.0.0")
            config = Path("resources/v1/r1/logical/config.toml")
            (root / config.parent).mkdir(parents=True)
            (root / config).write_text("canvas = [1024, 768]")
            data_v2, index_v2 = build("2.0.0")
            self.assertEqual((out / config).read_bytes(), (root / config).read_bytes())
            self.assertEqual((out / "snapshots" / sha(index_v2) / config).read_bytes(),
                             (root / config).read_bytes())
            self.assertNotIn(config.as_posix(), index.decode())
            entries = json.loads(data_v2)["entries"]
            self.assertEqual(len(entries), 4)
            self.assertEqual({e["variant"] for e in entries if e["platform"] == "web"},
                             {"browser", "browser-portable-v1"})
            rollback = out / "snapshots" / sha(index)
            self.assertEqual((rollback / "cores.json").read_bytes(), data)
            self.assertEqual((rollback / "index.json").read_bytes(), index)
            self.assertEqual(old.read_bytes(), b"legacy")
            with self.assertRaises(ValueError):
                stage(root, out, "1" * 40, platforms, lambda *args: [])
            native = root / "compatibility/catalog-v3/v1/r1/example/windows-x86_64-desktop.json"
            native.parent.mkdir(parents=True)
            schema = Path("schema/compatibility.v5.schema.json")
            (root / schema).parent.mkdir()
            (root / schema).write_bytes((Path(__file__).resolve().parents[2] / schema).read_bytes())
            entry = dict(vn_id="v1", release_id="r1", emulator=plugin, emulator_version="2.0.0",
                         platform="windows", architecture="x86_64", variant="desktop",
                         status="flawed", updated_at_unix_ms=1)
            native.write_bytes(encode(entry))
            stage(root, out, "1" * 40, platforms, lambda plugin, repo, tag: history[tag])
            self.assertEqual(json.loads((out / "compatibility-v5.json").read_bytes())["entries"], [entry])
            for change in [dict(emulator_version="3.0.0"), dict(release_id="r2"), dict(platform="web"),
                           dict(status="playable")]:
                native.write_bytes(encode(dict(entry, **change)))
                with self.assertRaisesRegex(ValueError, "native report"):
                    stage(root, out, "1" * 40, platforms, lambda plugin, repo, tag: history[tag])
            native.unlink()
            child = native.parents[1] / "logical" / native.name
            child.parent.mkdir()
            child.write_bytes(encode(dict(entry, emulator="logical")))
            stage(root, out, "1" * 40, platforms, lambda plugin, repo, tag: history[tag])
            child.write_bytes(encode(dict(entry, emulator="logical", emulator_version="1.0.0")))
            with self.assertRaisesRegex(ValueError, "native report"):
                stage(root, out, "1" * 40, platforms, lambda plugin, repo, tag: history[tag])
            child.unlink()
            report = root / "compatibility/entries/v1/r1/example/web-wasm32-browser.json"
            report.parent.mkdir(parents=True)
            report.write_bytes(encode(dict(platform="web", notes=json.dumps(dict(kind="synthetic")))))
            with self.assertRaisesRegex(ValueError, "work evidence"):
                stage(root, out, "1" * 40, platforms, lambda plugin, repo, tag: history[tag])
            with self.assertRaises(ValueError):
                snapshot(history["1.0.0"] * 2, "1" * 40)
            history["1.0.0"][0]["abi"] = "legacy"
            with self.assertRaises(ValueError):
                snapshot(history["1.0.0"], "1" * 40)


if __name__ == "__main__":
    unittest.main()
