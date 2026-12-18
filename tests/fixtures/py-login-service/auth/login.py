from datetime import timedelta

from . import passwords, settings


class AuthError(Exception):
    pass


def login(store, email, password, now):
    if not email or not password:
        raise ValueError("email and password are required")
    if len(password) > settings.MAX_PASSWORD_LENGTH:
        raise ValueError("password too long")

    user = store.find_by_email(email.strip().lower())
    if user is None:
        raise AuthError("invalid credentials")

    if not passwords.verify(password, user["salt"], user["password_hash"]):
        user["failed_attempts"] += 1
        store.save(user)
        raise AuthError("invalid credentials")

    if user["disabled"]:
        raise AuthError("account disabled")

    user["failed_attempts"] = 0
    store.save(user)
    return {
        "user_id": user["id"],
        "expires_at": now + timedelta(minutes=settings.SESSION_MINUTES),
    }
