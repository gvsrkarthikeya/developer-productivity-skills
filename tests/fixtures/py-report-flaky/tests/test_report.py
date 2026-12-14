from report import build_report


def test_build_report_totals():
    rows = [
        {"order_id": 1, "sku": "A", "amount": 10.0},
        {"order_id": 1, "sku": "B", "amount": 5.0},
        {"order_id": 2, "sku": "A", "amount": 7.5},
    ]
    result = build_report(rows)
    assert result["total"] == 22.5
    assert result["multi_line_orders"] == 1
