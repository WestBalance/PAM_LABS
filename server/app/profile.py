from fastapi import APIRouter, Depends
from .auth import require_auth
from .db import conn
from .errors import json_response, unauthorized

router = APIRouter()


@router.get("/profile")
async def profile(user_id: int = Depends(require_auth)):
    user = conn.execute("SELECT name,email FROM users WHERE id=?", (user_id,)).fetchone()
    if user is None:
        raise unauthorized()
    extra = conn.execute("SELECT city,style FROM profiles WHERE user_id=?", (user_id,)).fetchone()
    return json_response({"name": user["name"], "email": user["email"],
                          "city": extra["city"] if extra else "", "style": extra["style"] if extra else ""})
