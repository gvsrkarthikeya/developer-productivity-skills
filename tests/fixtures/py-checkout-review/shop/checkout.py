import os
from decimal import Decimal, ROUND_HALF_UP

from . import codes

TAX_RATE = Decimal("0.08")
CENT = Decimal("0.01")


def _money(value):
    return Decimal(value).quantize(CENT, rounding=ROUND_HALF_UP)


def subtotal(items):
    return sum((_money(i["unit_price"]) * i["quantity"] for i in items), Decimal("0"))


def price_order(conn, items, code_id=None):
    sub = subtotal(items)
    discount = Decimal("0")
    if code_id:
        code = codes.find_code(conn, code_id)
        discount = code.amount
    taxed = (sub - discount) * (1 + TAX_RATE)
    total = _money(taxed)
    return {"subtotal": str(sub), "discount": str(discount), "total": str(total)}
