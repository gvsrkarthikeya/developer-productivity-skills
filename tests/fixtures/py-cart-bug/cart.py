from catalog import unit_price

carts = {}


def add_to_cart(item, cart=[]):
    cart.append(item)
    return cart


def add_for_customer(customer_id, sku, qty):
    item = {"sku": sku, "qty": qty, "price": unit_price(sku)}
    carts[customer_id] = add_to_cart(item)
    return carts[customer_id]


def total(cart):
    return round(sum(i["price"] * i["qty"] for i in cart), 2)
