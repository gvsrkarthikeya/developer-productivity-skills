import json

import requests


def load_config(path):
    with open(path) as fh:
        data = json.load(fh)
    if "webhook_url" not in data:
        raise ValueError("webhook_url missing")
    return data


def build_body(rows):
    return {"rows": rows, "count": len(rows) if hasattr(rows, "__len__") else rows}


def send_report(config, report):
    response = requests.post(
        config["webhook_url"],
        json=build_body(report["rows"]),
        headers={"Authorization": "Bearer " + config["webhook_token"]},
    )
    print("webhook answered", response.status_code)
    return True
