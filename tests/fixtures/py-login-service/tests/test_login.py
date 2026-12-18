import unittest
from datetime import datetime, timedelta

from auth.login import login
from tests.helpers import FakeStore

NOW = datetime(2026, 12, 1, 9, 0, 0)


class LoginTest(unittest.TestCase):
    def setUp(self):
        self.store = FakeStore()
        self.store.add("ann@example.com", "correct horse")

    def test_valid_credentials_return_a_session(self):
        session = login(self.store, "ann@example.com", "correct horse", NOW)
        self.assertEqual(session["user_id"], 1)
        self.assertEqual(session["expires_at"], NOW + timedelta(minutes=30))


if __name__ == "__main__":
    unittest.main()
