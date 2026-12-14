from decimal import Decimal

from . import checkout, codes, payments


def handle_checkout(conn, payload):
    try:
        priced = checkout.price_order(conn, payload["items"], payload.get("code"))
    except codes.UnknownCode:
        return 400, {"error": "unknown discount code"}
    receipt = payments.charge(Decimal(priced["total"]))
    return 200, {"order": priced, "receipt": receipt}
