import time

import requests

import settings


def fetch_sales(day):
    last_error = None
    for _ in range(settings.RETRIES):
        try:
            response = requests.get(
                f"{settings.UPSTREAM_URL}/sales",
                params={"day": day},
                headers={"Authorization": f"Bearer {settings.UPSTREAM_TOKEN}"},
            )
            response.raise_for_status()
            return response.json()
        except requests.RequestException as err:
            last_error = err
            time.sleep(settings.RETRY_SLEEP_SECONDS)
    raise last_error
