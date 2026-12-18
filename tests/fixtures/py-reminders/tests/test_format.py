from reminders.format import format_reminder


def test_format_shows_due_time_and_text(reminder):
    assert format_reminder(reminder) == "[2026-12-01 09:00] Pay rent"
