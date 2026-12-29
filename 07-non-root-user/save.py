"""Adds one note to /data/notes.txt and says how many there are."""
import os
from pathlib import Path

notes = Path("/data/notes.txt")
with notes.open("a") as f:
    f.write(f"a note written by user {os.getuid()}\n")
count = len(notes.read_text().splitlines())
print(f"running as user {os.getuid()}, {count} notes saved")
