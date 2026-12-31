import runpy
import unittest
from pathlib import Path


class Allocation(unittest.TestCase):
    def test_snapshot(self):
        m = runpy.run_path(str(Path(__file__).with_name("refresh-core-catalog.py")))
        check = m["verify_snapshot_allocation"]
        repo = "Project-Shinkirou/art3m1s-core"
        tag, commit = 'snapshot-eead53799b3a-shinki-17', '662ba51a248079b46b9175d4debf8cacd1781c30'
        src = dict(repo="https://github.com/Alphaly2K/art3m1s-core", ref_kind="branch",
                   ref_name="master", commit='eead53799b3add392d8acd7a6f15a26e59147330')
        identity = dict(upstream=src, release_sequence=17,
                        adapter=dict(repo="https://github.com/" + repo, branch="shinki", commit=commit))
        check(repo, "art3m1s-core", tag, commit, identity)
        mobile = 'ea980feb0d4afc4064007707688c160cd061d121'
        record = dict(identity, release_sequence=18, adapter=dict(identity["adapter"], commit=mobile))
        check(repo, "art3m1s-core", 'snapshot-eead53799b3a-shinki-18', mobile, record)
        with self.assertRaises(ValueError):
            check(repo, "art3m1s-core", tag, mobile, record)
        with self.assertRaises(ValueError):
            check(repo, "art3m1s-core", 'snapshot-eead53799b3a-shinki-18', mobile, identity)
        for owner, name, ref, sha, record in [
            ("Project-Shinkirou/other", "other", tag, commit, identity),
            (repo, "art3m1s-core", "0.4.0-fix.1-shinki-17", commit, identity),
            (repo, "art3m1s-core", tag, "0"*40, identity),
            (repo, "art3m1s-core", tag, commit, None),
            (repo, "art3m1s-core", tag, commit, dict(identity, upstream=dict(src, commit="0"*40))),
            (repo, "art3m1s-core", tag, commit, dict(identity, upstream=dict(src, ref_kind="tag", ref_name="v0.4.0-fix.1"))),
        ]:
            with self.assertRaises(ValueError):
                check(owner, name, ref, sha, record)
