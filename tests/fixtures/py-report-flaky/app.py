from flask import Flask, jsonify, request

from report import build_report
from upstream import fetch_sales

app = Flask(__name__)
_cache = {}


@app.get("/reports/daily")
def daily_report():
    day = request.args.get("day")
    if not day:
        return jsonify({"error": "day is required"}), 400
    if day not in _cache:
        _cache[day] = build_report(fetch_sales(day))
    return jsonify(_cache[day])
