import json
import os
import urllib.request
from datetime import datetime, timezone


def due_reminders(reminders):
    now = datetime.now(timezone.utc)
    return [r for r in reminders if not r["sent"] and r["due_at"] <= now]


def send_due(reminders):
    url = os.environ["REMINDER_WEBHOOK_URL"]
    sent = 0
    for reminder in due_reminders(reminders):
        body = json.dumps({"text": reminder["text"]}).encode("utf-8")
        request = urllib.request.Request(
            url, data=body, headers={"content-type": "application/json"}
        )
        urllib.request.urlopen(request, timeout=5)
        reminder["sent"] = True
        sent += 1
    return sent
