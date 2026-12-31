import copy
import json
from pathlib import Path
import runpy
import unittest
from unittest.mock import patch


class ReviewedSnapshot(unittest.TestCase):
    def test_another_revision_of_the_same_upstream_requires_exact_review(self):
        folder = Path(__file__).parent
        verify = runpy.run_path(str(folder / "refresh-core-catalog.py"))["verify_snapshot_allocation"]
        records = json.loads((folder / "reviewed-snapshots.json").read_bytes())
        plugin = "art3m1s-core"
        entry = copy.deepcopy(records[plugin][-1])
        entry["release_sequence"] += 1
        entry["adapter"]["commit"] = "a" * 40
        repo = entry["adapter"]["repo"].removeprefix("https://github.com/")
        tag = f"snapshot-{entry['upstream']['commit'][:12]}-shinki-{entry['release_sequence']}"
        args = repo, plugin, tag, entry["adapter"]["commit"], entry
        with self.assertRaises(ValueError):
            verify(*args)
        records[plugin].append(entry)
        with patch.dict(verify.__globals__, read_json=lambda path: records):
            verify(*args)
            with self.assertRaises(ValueError):
                verify(repo, plugin, tag, "b" * 40, entry)
            with self.assertRaises(ValueError):
                verify(repo, plugin, tag, entry["adapter"]["commit"], None)
