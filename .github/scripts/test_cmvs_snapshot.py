import runpy
import unittest
from pathlib import Path


class Allocation(unittest.TestCase):
    def test_snapshot(self):
        m = runpy.run_path(str(Path(__file__).with_name("refresh-core-catalog.py")))
        check = m["verify_cmvs_allocation"]
        repo = "Project-Shinkirou/cmvs-rs"
        tag, commit = m["CMVS_TAG"], m["CMVS_ADAPTER"]
        src = dict(repo="https://github.com/Shizuku-in/cmvs-rs", ref_kind="branch",
                   ref_name="main", commit=m["CMVS_SOURCE"])
        identity = dict(upstream=src, release_sequence=6,
                        adapter=dict(repo="https://github.com/" + repo, branch="shinki", commit=commit))
        check(repo, "cmvs-rs", tag, commit, identity)
        for owner, name, ref, sha, record in [
            ("Project-Shinkirou/other", "other", tag, commit, identity),
            (repo, "cmvs-rs", "0.2.2-shinki-6", commit, identity),
            (repo, "cmvs-rs", tag, "0"*40, identity),
            (repo, "cmvs-rs", tag, commit, None),
            (repo, "cmvs-rs", tag, commit, dict(identity, upstream=dict(src, commit="0"*40))),
            (repo, "cmvs-rs", tag, commit, dict(identity, upstream=dict(src, ref_kind="tag", ref_name="v0.2.2"))),
        ]:
            with self.assertRaises(ValueError):
                check(owner, name, ref, sha, record)
