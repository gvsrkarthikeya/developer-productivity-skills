def build_report(rows):
    by_sku = {}
    for row in rows:
        by_sku[row["sku"]] = by_sku.get(row["sku"], 0) + row["amount"]

    shared_orders = 0
    for a in rows:
        for b in rows:
            if a is not b and a["order_id"] == b["order_id"]:
                shared_orders += 1

    return {
        "rows": len(rows),
        "total": round(sum(by_sku.values()), 2),
        "by_sku": by_sku,
        "multi_line_orders": shared_orders // 2,
    }
