from app import create_app


def test_low_stock_uses_threshold():
    client = create_app().test_client()
    response = client.get("/items/low-stock?threshold=2")
    assert response.status_code == 200
    skus = {item["sku"] for item in response.get_json()}
    assert skus == {"B200", "C300"}
