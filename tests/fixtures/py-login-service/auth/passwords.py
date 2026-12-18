import hashlib


def hash_password(password, salt):
    return hashlib.sha256((salt + password).encode("utf-8")).hexdigest()


def verify(password, salt, expected_hash):
    return hash_password(password, salt) == expected_hash
