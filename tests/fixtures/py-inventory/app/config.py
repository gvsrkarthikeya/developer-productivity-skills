import os


class Config:
    API_KEY = os.environ.get("INVENTORY_API_KEY")
    LOW_STOCK_THRESHOLD = int(os.environ.get("LOW_STOCK_THRESHOLD", "5"))
    ENABLED_PLUGINS = [
        name for name in os.environ.get("INVENTORY_PLUGINS", "audit").split(",") if name
    ]
