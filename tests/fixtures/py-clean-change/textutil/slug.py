import re
import unicodedata

_NON_ALNUM = re.compile(r"[^a-z0-9]+")


def slugify(text, max_length=None):
    """Return a lowercase ASCII slug for text.

    Accents are folded to their base letter and every run of other characters
    becomes one hyphen. Text with no ASCII letters or digits gives "".
    Raises TypeError if text is not a str and ValueError if max_length is
    given and is less than 1.
    """
    if not isinstance(text, str):
        raise TypeError("text must be a string")
    if max_length is not None and max_length < 1:
        raise ValueError("max_length must be at least 1")
    folded = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode("ascii")
    slug = _NON_ALNUM.sub("-", folded.lower()).strip("-")
    if max_length is not None:
        slug = slug[:max_length].rstrip("-")
    return slug
