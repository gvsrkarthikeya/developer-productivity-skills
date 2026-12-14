def legacy_total(items):
    return sum(i["unit_price"] * i["quantity"] for i in items) / len(items)
