from dataclasses import asdict

from flask import Blueprint, abort, current_app, jsonify, request

from app.services import inventory

items_bp = Blueprint("items", __name__)


@items_bp.before_request
def require_api_key():
    key = current_app.config["API_KEY"]
    if key and request.headers.get("X-API-Key") != key:
        abort(401)


@items_bp.get("/")
def list_items():
    return jsonify([asdict(item) for item in inventory.list_items()])


@items_bp.get("/low-stock")
def low_stock():
    threshold = request.args.get(
        "threshold", default=current_app.config["LOW_STOCK_THRESHOLD"], type=int
    )
    return jsonify([asdict(item) for item in inventory.low_stock(threshold)])


@items_bp.get("/<sku>")
def get_item(sku):
    item = inventory.get(sku)
    if item is None:
        abort(404)
    return jsonify(asdict(item))
