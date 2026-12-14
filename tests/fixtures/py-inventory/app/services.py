from app.models import Item


class InventoryService:
    def __init__(self):
        self._items = {
            "A100": Item("A100", "Widget", 12),
            "B200": Item("B200", "Gadget", 2),
            "C300": Item("C300", "Doohickey", 0),
        }

    def list_items(self):
        return list(self._items.values())

    def low_stock(self, threshold):
        return [item for item in self._items.values() if item.quantity <= threshold]

    def get(self, sku):
        return self._items.get(sku)


inventory = InventoryService()
