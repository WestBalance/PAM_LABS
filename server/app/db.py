# SQLite setup. The database file is created automatically on first start.
#
# To add your own entity: add a CREATE TABLE below, then copy the pattern
# of app/notes.py for its routes.

import sqlite3
from datetime import datetime, timezone
from pathlib import Path

# The project folder (the one holding requirements.txt), regardless of the
# current working directory — so app.db always lands in the same place.
BASE_DIR = Path(__file__).resolve().parent.parent

_SCHEMA = """
CREATE TABLE IF NOT EXISTS users (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  email         TEXT    NOT NULL UNIQUE,
  password_hash TEXT    NOT NULL,
  name          TEXT    NOT NULL,
  created_at    TEXT    NOT NULL
);

CREATE TABLE IF NOT EXISTS notes (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id    INTEGER NOT NULL REFERENCES users (id),
  title      TEXT    NOT NULL,
  content    TEXT    NOT NULL DEFAULT '',
  created_at TEXT    NOT NULL
);

CREATE TABLE IF NOT EXISTS files (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id    INTEGER NOT NULL REFERENCES users (id),
  name       TEXT    NOT NULL,
  mime_type  TEXT    NOT NULL,
  size       INTEGER NOT NULL,
  path       TEXT    NOT NULL,
  created_at TEXT    NOT NULL
);
CREATE TABLE IF NOT EXISTS clothes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL REFERENCES users(id),
  name TEXT NOT NULL, category TEXT NOT NULL, color TEXT NOT NULL,
  season TEXT NOT NULL, style TEXT NOT NULL,
  min_temperature REAL NOT NULL, max_temperature REAL NOT NULL,
  color_argb INTEGER, image_url TEXT, created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS outfits (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL REFERENCES users(id),
  name TEXT NOT NULL, occasion TEXT NOT NULL, season TEXT NOT NULL,
  weather TEXT NOT NULL, created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS outfit_items (
  outfit_id INTEGER NOT NULL REFERENCES outfits(id) ON DELETE CASCADE,
  clothing_id INTEGER NOT NULL REFERENCES clothes(id) ON DELETE CASCADE,
  PRIMARY KEY(outfit_id, clothing_id)
);
CREATE TABLE IF NOT EXISTS profiles (
  user_id INTEGER PRIMARY KEY REFERENCES users(id),
  city TEXT NOT NULL DEFAULT '', style TEXT NOT NULL DEFAULT ''
);

"""

# The single database connection, opened (and the schema applied) at import
# time. All route handlers are `async def`, so they all run on the event
# loop's single thread — one shared connection is safe here.
# isolation_level=None = autocommit: every INSERT/UPDATE/DELETE is written
# to disk immediately, which is what gives persistence across restarts.
conn = sqlite3.connect(
    BASE_DIR / "app.db", check_same_thread=False, isolation_level=None
)
conn.row_factory = sqlite3.Row  # rows behave like dicts: row["title"]
conn.execute("PRAGMA foreign_keys = ON")
conn.create_function("casefold", 1, lambda value: str(value or "").casefold())
conn.executescript(_SCHEMA)


def now_iso():
    """Current UTC time in ISO-8601, the format used for all timestamps."""
    return (
        datetime.now(timezone.utc)
        .isoformat(timespec="milliseconds")
        .replace("+00:00", "Z")
    )
