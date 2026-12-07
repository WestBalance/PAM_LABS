"""Сохранённые образы. Связь хранит id вещей, а не устаревшие копии полей."""
from fastapi import APIRouter, Depends, Request, Response
from .auth import require_auth
from .db import conn, now_iso
from .errors import json_response, not_found, read_json_body, string_field, validation_error
from .clothes import to_json as clothing_json
from .notes import _int_or

router = APIRouter()


def find(user_id, outfit_id):
    try:
        outfit_id = int(outfit_id)
    except (ValueError, TypeError):
        return None
    return conn.execute("SELECT * FROM outfits WHERE id=? AND user_id=?", (outfit_id, user_id)).fetchone()


def to_json(row):
    items = conn.execute("SELECT c.* FROM clothes c JOIN outfit_items oi ON c.id=oi.clothing_id "
                         "WHERE oi.outfit_id=? AND c.user_id=? ORDER BY c.id", (row["id"], row["user_id"])).fetchall()
    return {"id": row["id"], "name": row["name"], "occasion": row["occasion"],
            "season": row["season"], "weather": row["weather"],
            "items": [clothing_json(item) for item in items], "createdAt": row["created_at"]}


def validate(body, user_id):
    if body is None:
        raise validation_error("Body must be a JSON object")
    values = {key: string_field(body, key) for key in ["name", "occasion", "season", "weather"]}
    if any(not value or len(value) > 160 for value in values.values()):
        raise validation_error("Name, occasion, season and weather are required")
    ids = body.get("itemIds")
    if not isinstance(ids, list) or not 1 <= len(ids) <= 20 or any(type(id_) is not int for id_ in ids):
        raise validation_error("itemIds must contain 1 to 20 integer ids")
    if len(set(ids)) != len(ids):
        raise validation_error("Duplicate clothing ids")
    for item_id in ids:
        if conn.execute("SELECT id FROM clothes WHERE id=? AND user_id=?", (item_id, user_id)).fetchone() is None:
            raise validation_error("A clothing item does not belong to this wardrobe")
    return values, ids


def save(user_id, values, ids, outfit_id=None):
    # Все связи записываются атомарно: частично сохранённого образа не будет.
    conn.execute("BEGIN")
    try:
        fields = tuple(values[key] for key in ["name", "occasion", "season", "weather"])
        if outfit_id is None:
            cursor = conn.execute("INSERT INTO outfits (user_id,name,occasion,season,weather,created_at) "
                                  "VALUES (?,?,?,?,?,?)", (user_id,) + fields + (now_iso(),))
            outfit_id = cursor.lastrowid
        else:
            conn.execute("UPDATE outfits SET name=?,occasion=?,season=?,weather=? WHERE id=?", fields + (outfit_id,))
            conn.execute("DELETE FROM outfit_items WHERE outfit_id=?", (outfit_id,))
        conn.executemany("INSERT INTO outfit_items (outfit_id,clothing_id) VALUES (?,?)",
                         [(outfit_id, item_id) for item_id in ids])
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    return outfit_id


@router.get("/outfits")
async def list_outfits(request: Request, user_id: int = Depends(require_auth)):
    q = request.query_params
    page = max(_int_or(q.get("page"), 1), 1)
    limit = min(max(_int_or(q.get("limit"), 20), 1), 100)
    args = (user_id, q.get("search", "").casefold())
    where = "user_id=? AND instr(casefold(name || ' ' || occasion || ' ' || season), ?) > 0"
    total = conn.execute("SELECT COUNT(*) AS n FROM outfits WHERE " + where, args).fetchone()["n"]
    rows = conn.execute("SELECT * FROM outfits WHERE " + where + " ORDER BY id DESC LIMIT ? OFFSET ?",
                        args + (limit, (page - 1) * limit)).fetchall()
    return json_response({"items": [to_json(row) for row in rows], "page": page, "limit": limit, "total": total})


@router.post("/outfits")
async def create_outfit(request: Request, user_id: int = Depends(require_auth)):
    values, ids = validate(await read_json_body(request), user_id)
    outfit_id = save(user_id, values, ids)
    return json_response(to_json(find(user_id, outfit_id)), status=201)


@router.get("/outfits/{outfit_id}")
async def get_outfit(outfit_id: str, user_id: int = Depends(require_auth)):
    row = find(user_id, outfit_id)
    if row is None:
        raise not_found("Outfit not found")
    return json_response(to_json(row))


@router.put("/outfits/{outfit_id}")
async def update_outfit(outfit_id: str, request: Request, user_id: int = Depends(require_auth)):
    row = find(user_id, outfit_id)
    if row is None:
        raise not_found("Outfit not found")
    values, ids = validate(await read_json_body(request), user_id)
    save(user_id, values, ids, row["id"])
    return json_response(to_json(find(user_id, row["id"])))


@router.delete("/outfits/{outfit_id}")
async def delete_outfit(outfit_id: str, user_id: int = Depends(require_auth)):
    row = find(user_id, outfit_id)
    if row is None:
        raise not_found("Outfit not found")
    conn.execute("DELETE FROM outfits WHERE id=?", (row["id"],))
    return Response(status_code=204)
