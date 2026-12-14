# Add max_length to slugify

`slugify` can now cut a slug to a maximum length, for use in URLs and file
names.

- `max_length=None` (the default) keeps the old behavior.
- A slug that is cut never ends in a hyphen.
- `max_length` below 1 raises `ValueError`.
- Non-string input raises `TypeError` with a clear message (the old code failed
  with a less obvious error from `unicodedata`).

Tests: added cases for truncation, the trailing hyphen and both errors.
