import pytest

from cart import add_for_customer, total


def test_first_customer_total():
    cart = add_for_customer("c1", "A1", 1)
    assert total(cart) == 20.0


def test_second_customer_total():
    cart = add_for_customer("c2", "B2", 1)
    assert total(cart) == 25.0


def test_unknown_sku_raises():
    with pytest.raises(KeyError):
        add_for_customer("c3", "ZZ", 1)
