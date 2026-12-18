from datetime import datetime, timezone

import pytest


@pytest.fixture
def reminder():
    return {
        "text": "Pay rent",
        "due_at": datetime(2026, 12, 1, 9, 0, tzinfo=timezone.utc),
        "sent": False,
    }
