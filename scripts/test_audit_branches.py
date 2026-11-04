"""Exercise branch classification and safety on isolated synthetic Git history."""
import importlib.util
from pathlib import Path
import subprocess
import tempfile
import unittest

spec = importlib.util.spec_from_file_location("audit_branches", Path(__file__).with_name("audit_branches.py"))
audit = importlib.util.module_from_spec(spec)
spec.loader.exec_module(audit)


class BranchAuditTest(unittest.TestCase):
    def test_ancestry_symbolic_refs_and_no_mutation(self):
        with tempfile.TemporaryDirectory() as temp:
            repo = Path(temp)
            def git(*args):
                return audit.git(repo, *args)
            git("init", "-b", "main")
            git("config", "user.name", "Synthetic test")
            git("config", "user.email", "synthetic@example.invalid")
            def commit(value):
                (repo / "fixture").write_text(value)
                git("add", "fixture")
                git("commit", "-m", value)
                return git("rev-parse", "HEAD")
            old = commit("old")
            base = commit("base")
            git("update-ref", "refs/remotes/origin/main", base)
            git("update-ref", "refs/remotes/origin/merged", old)
            git("symbolic-ref", "refs/remotes/origin/HEAD", "refs/remotes/origin/main")
            ahead = commit("ahead")
            git("update-ref", "refs/remotes/origin/candidate", ahead)
            git("checkout", "--detach", old)
            divergent = commit("divergent")
            git("update-ref", "refs/remotes/origin/safety/keep", divergent)
            (repo / "unsaved").write_text("preserve me")
            before = (git("show-ref"), git("status", "--porcelain"), git("rev-parse", "HEAD"))
            data = audit.inventory(repo)
            rows = {r["ref"]: r for r in data["branches"]}
            self.assertEqual(set(rows), {"origin/main", "origin/merged", "origin/candidate", "origin/safety/keep"})
            self.assertEqual(rows["origin/merged"]["state"], "contained")
            self.assertEqual(rows["origin/main"]["state"], "identical")
            self.assertEqual(rows["origin/candidate"]["state"], "ahead")
            self.assertEqual(rows["origin/safety/keep"]["state"], "diverged")
            self.assertTrue(rows["origin/safety/keep"]["protected"])
            self.assertEqual(data["current"], {"ahead": 1, "behind": 1, "state": "diverged"})
            cli = subprocess.run(["python3", str(Path(audit.__file__)), "--repo", temp,
                                  "--require-current"], capture_output=True, text=True)
            self.assertEqual(cli.returncode, 1)
            self.assertIn("STALE BASELINE", cli.stderr)
            git("checkout", "--detach", ahead)
            current = subprocess.run(["python3", str(Path(audit.__file__)), "--repo", temp,
                                      "--require-current"], capture_output=True, text=True)
            self.assertEqual(current.returncode, 0)
            git("checkout", "--detach", divergent)
            self.assertEqual(before, (git("show-ref"), git("status", "--porcelain"), git("rev-parse", "HEAD")))
            self.assertEqual((repo / "unsaved").read_text(), "preserve me")


if __name__ == "__main__":
    unittest.main()
