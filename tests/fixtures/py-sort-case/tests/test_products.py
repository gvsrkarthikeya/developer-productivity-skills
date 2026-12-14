from products import sort_products


def test_sorts_lowercase_names():
    assert sort_products(["pear", "apple", "mango"]) == ["apple", "mango", "pear"]
