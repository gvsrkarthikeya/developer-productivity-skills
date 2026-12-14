import sqlite3
import unittest

from shop import checkout


def make_db():
    conn = sqlite3.connect(":memory:")
    conn.execute("CREATE TABLE codes (id TEXT, amount TEXT, expires_at TEXT)")
    conn.execute("INSERT INTO codes VALUES ('SAVE5', '5.00', '2099-01-01')")
    return conn


class CheckoutTest(unittest.TestCase):
    def test_discount_applied_before_tax(self):
        items = [{"unit_price": "10.00", "quantity": 2}]
        result = checkout.price_order(make_db(), items, "SAVE5")
        self.assertEqual(result["total"], "16.20")


if __name__ == "__main__":
    unittest.main()
