from dataclasses import dataclass
from datetime import date
from decimal import Decimal


class UnknownCode(Exception):
    pass


@dataclass
class Code:
    id: str
    amount: Decimal
    expires_at: date


def find_code(conn, code_id):
    row = conn.execute(
        "SELECT id, amount, expires_at FROM codes WHERE id = ?", (code_id,)
    ).fetchone()
    if row is None:
        raise UnknownCode(code_id)
    return Code(row[0], Decimal(row[1]), date.fromisoformat(row[2]))
