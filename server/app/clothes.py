"""CRUD гардероба: тот же паттерн маршрутов, что в notes.py."""
import math
import re
from fastapi import APIRouter, Depends, Request, Response
from .auth import require_auth
from .db import conn, now_iso
from .errors import json_response, not_found, read_json_body, string_field, validation_error
from .notes import _int_or

router = APIRouter()
CATEGORIES = {"Верх", "Низ", "Верхняя одежда", "Обувь", "Платье", "Аксессуары"}
SEASONS = {"Лето", "Осень", "Зима", "Весна", "Весна / осень", "Всесезонный"}
STYLES = {"Повседневный", "Деловой", "Классический", "Спортивный"}


def to_json(row):
    return {"id": row["id"], "name": row["name"], "category": row["category"],
            "color": row["color"], "season": row["season"], "style": row["style"],
            "minTemperature": row["min_temperature"], "maxTemperature": row["max_temperature"],
            "colorArgb": row["color_argb"], "imageUrl": row["image_url"],
            "createdAt": row["created_at"]}


def find(user_id, item_id):
    try:
        item_id = int(item_id)
    except (ValueError, TypeError):
        return None
    return conn.execute("SELECT * FROM clothes WHERE id=? AND user_id=?", (item_id, user_id)).fetchone()


def validate(body, user_id):
    if body is None:
        raise validation_error("Body must be a JSON object")
    values = {key: string_field(body, key) for key in ["name", "category", "color", "season", "style"]}
    if not values["name"] or not 2 <= len(values["name"]) <= 80:
        raise validation_error("Name must contain 2 to 80 characters")
    if not values["color"] or len(values["color"]) > 80:
        raise validation_error("Color is required")
    if values["category"] not in CATEGORIES or values["season"] not in SEASONS or values["style"] not in STYLES:
        raise validation_error("Invalid category, season or style")
    for key in ["minTemperature", "maxTemperature"]:
        value = body.get(key)
        if type(value) not in (int, float) or not math.isfinite(value) or not -30 <= value <= 45:
            raise validation_error("Temperature must be a number between -30 and 45")
        values[key] = value
    if values["minTemperature"] > values["maxTemperature"]:
        raise validation_error("Invalid temperature range")
    argb = body.get("colorArgb")
    if argb is not None and (type(argb) is not int or not 0 <= argb <= 0xFFFFFFFF):
        raise validation_error("Invalid colorArgb")
    values["colorArgb"] = argb
    url = body.get("imageUrl")
    if url is not None:
        match = re.fullmatch(r"/files/([0-9]+)", url) if isinstance(url, str) else None
        if not match or conn.execute("SELECT id FROM files WHERE id=? AND user_id=?",
                                      (int(match[1]), user_id)).fetchone() is None:
            raise validation_error("Image must be an uploaded file of this user")
    values["imageUrl"] = url
    return values


def fields(values):
    return tuple(values[key] for key in ["name", "category", "color", "season", "style",
                                        "minTemperature", "maxTemperature", "colorArgb", "imageUrl"])


@router.get("/clothes")
async def list_clothes(request: Request, user_id: int = Depends(require_auth)):
    q = request.query_params
    page = max(_int_or(q.get("page"), 1), 1)
    limit = min(max(_int_or(q.get("limit"), 20), 1), 100)
    search = q.get("search", "").casefold()
    where = "user_id=? AND instr(casefold(name || ' ' || category || ' ' || color), ?) > 0"
    args = (user_id, search)
    total = conn.execute("SELECT COUNT(*) AS n FROM clothes WHERE " + where, args).fetchone()["n"]
    rows = conn.execute("SELECT * FROM clothes WHERE " + where + " ORDER BY id DESC LIMIT ? OFFSET ?",
                        args + (limit, (page - 1) * limit)).fetchall()
    return json_response({"items": [to_json(row) for row in rows], "page": page, "limit": limit, "total": total})


@router.post("/clothes")
async def create_clothing(request: Request, user_id: int = Depends(require_auth)):
    values = validate(await read_json_body(request), user_id)
    cursor = conn.execute("INSERT INTO clothes (user_id,name,category,color,season,style,"
                          "min_temperature,max_temperature,color_argb,image_url,created_at) "
                          "VALUES (?,?,?,?,?,?,?,?,?,?,?)", (user_id,) + fields(values) + (now_iso(),))
    return json_response(to_json(find(user_id, cursor.lastrowid)), status=201)


@router.get("/clothes/{item_id}")
async def get_clothing(item_id: str, user_id: int = Depends(require_auth)):
    row = find(user_id, item_id)
    if row is None:
        raise not_found("Clothing item not found")
    return json_response(to_json(row))


@router.put("/clothes/{item_id}")
async def update_clothing(item_id: str, request: Request, user_id: int = Depends(require_auth)):
    row = find(user_id, item_id)
    if row is None:
        raise not_found("Clothing item not found")
    values = validate(await read_json_body(request), user_id)
    conn.execute("UPDATE clothes SET name=?,category=?,color=?,season=?,style=?,min_temperature=?,"
                 "max_temperature=?,color_argb=?,image_url=? WHERE id=?", fields(values) + (row["id"],))
    return json_response(to_json(find(user_id, row["id"])))


@router.delete("/clothes/{item_id}")
async def delete_clothing(item_id: str, user_id: int = Depends(require_auth)):
    row = find(user_id, item_id)
    if row is None:
        raise not_found("Clothing item not found")
    conn.execute("DELETE FROM clothes WHERE id=?", (row["id"],))
    return Response(status_code=204)
