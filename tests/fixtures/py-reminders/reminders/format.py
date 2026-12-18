def format_reminder(reminder):
    return f"[{reminder['due_at']:%Y-%m-%d %H:%M}] {reminder['text']}"
