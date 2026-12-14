from functools import lru_cache

PRICES = {"A1": 20.0, "B2": 25.0}


@lru_cache(maxsize=None)
def unit_price(sku):
    return PRICES[sku]
