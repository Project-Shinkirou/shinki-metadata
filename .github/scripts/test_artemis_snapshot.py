import runpy
import unittest
from pathlib import Path


class Allocation(unittest.TestCase):
    def test_snapshot(self):
        m = runpy.run_path(str(Path(__file__).with_name("refresh-core-catalog.py")))
        check = m["verify_artemis_allocation"]
        repo = "Project-Shinkirou/art3m1s-core"
        tag, commit = m["ARTEMIS_TAG"], m["ARTEMIS_ADAPTER"]
        src = dict(repo="https://github.com/Alphaly2K/art3m1s-core", ref_kind="branch",
                   ref_name="master", commit=m["ARTEMIS_SOURCE"])
        identity = dict(upstream=src, release_sequence=16,
                        adapter=dict(repo="https://github.com/" + repo, branch="shinki", commit=commit))
        check(repo, "art3m1s-core", tag, commit, identity)
        for owner, name, ref, sha, record in [
            ("Project-Shinkirou/other", "other", tag, commit, identity),
            (repo, "art3m1s-core", "0.4.0-fix.1-shinki-16", commit, identity),
            (repo, "art3m1s-core", tag, "0"*40, identity),
            (repo, "art3m1s-core", tag, commit, None),
            (repo, "art3m1s-core", tag, commit, dict(identity, upstream=dict(src, commit="0"*40))),
            (repo, "art3m1s-core", tag, commit, dict(identity, upstream=dict(src, ref_kind="tag", ref_name="v0.4.0-fix.1"))),
        ]:
            with self.assertRaises(ValueError):
                check(owner, name, ref, sha, record)
