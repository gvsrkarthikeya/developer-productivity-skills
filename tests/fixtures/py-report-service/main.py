import json
import sys

import report_service


def main():
    try:
        config = report_service.load_config("config.json")
    except (OSError, ValueError) as err:
        print(f"cannot start: {err}")
        return 1
    ok = report_service.send_report(config, {"rows": 3})
    if ok:
        print("report sent")
    return 0


if __name__ == "__main__":
    sys.exit(main())
