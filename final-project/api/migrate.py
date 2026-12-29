"""Adds the "pinned" column to the notes table. It's safe to run more than once."""
from database import connect

with connect().cursor() as cur:
    cur.execute("ALTER TABLE notes ADD COLUMN IF NOT EXISTS pinned boolean NOT NULL DEFAULT false")
print("migration done")
