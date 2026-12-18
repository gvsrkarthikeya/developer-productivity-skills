from fastapi import Header, HTTPException

from . import settings


def require_admin(authorization: str | None = Header(default=None)):
    if authorization != f"Bearer {settings.ADMIN_TOKEN}":
        raise HTTPException(status_code=403, detail="admin token required")
