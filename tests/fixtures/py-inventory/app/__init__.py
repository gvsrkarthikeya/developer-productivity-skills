import importlib

from flask import Flask

from app.config import Config
from app.routes import items_bp


def load_plugins(app):
    for name in app.config["ENABLED_PLUGINS"]:
        module = importlib.import_module(f"app.plugins.{name}")
        module.init_app(app)


def create_app():
    app = Flask(__name__)
    app.config.from_object(Config)
    app.register_blueprint(items_bp, url_prefix="/items")
    load_plugins(app)
    return app
