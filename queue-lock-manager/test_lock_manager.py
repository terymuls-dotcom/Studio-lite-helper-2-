import tempfile
import unittest
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from lock_manager import QueueLockManager, LockLost

class QueueLockTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.manager = QueueLockManager(Path(self.tmp.name) / "queue.sqlite")
        self.manager.enqueue("job-a", "Claude")
        self.manager.enqueue("job-b", "Gemini")

    def tearDown(self):
        self.tmp.cleanup()

    def test_only_one_agent_owns_domain_lock(self):
        self.assertTrue(self.manager.acquire("job-a", "DOMAIN", "ANIMATING", now=100))
        self.assertFalse(self.manager.acquire("job-b", "DOMAIN", "ANIMATING", now=100))
        with self.assertRaises(LockLost):
            self.manager.guarded_mutation("job-b", "DOMAIN", "ANIMATING",
                lambda db: db.execute("CREATE TABLE forbidden(x)"), now=101)

    def test_owner_can_mutate_under_live_lock(self):
        self.manager.acquire("job-a", "ASSET", "asset-17", now=100)
        result = self.manager.guarded_mutation("job-a", "ASSET", "asset-17",
            lambda db: db.execute("CREATE TABLE audit(event TEXT)").rowcount, now=101)
        self.assertEqual(result, -1)

    def test_expired_lock_cannot_mutate(self):
        self.manager.acquire("job-a", "DOMAIN", "GUI", lease_seconds=5, now=100)
        with self.assertRaises(LockLost):
            self.manager.guarded_mutation("job-a", "DOMAIN", "GUI",
                lambda db: db.execute("CREATE TABLE forbidden(x)"), now=105)

    def test_heartbeat_renews_only_owner_lease(self):
        self.manager.acquire("job-a", "PLAYTEST", "place-1", now=100)
        self.manager.heartbeat("job-a", "PLAYTEST", "place-1", now=110)
        self.assertTrue(self.manager.acquire("job-b", "PLAYTEST", "place-1", now=120) is False)

if __name__ == "__main__":
    unittest.main()
