"""Searches every file and layer of an image for some texts.   docker save IMAGE | python3 search_image.py TEXT...
Prints each text it found. Used by the check scripts."""
import gzip
import sys
import tarfile

texts = [t.encode() for t in sys.argv[1:] if t]
found = set()
with tarfile.open(fileobj=sys.stdin.buffer, mode="r|") as archive:
    for member in archive:
        if member.isfile():
            data = archive.extractfile(member).read()
            if data[:2] == b"\x1f\x8b":
                data = gzip.decompress(data)
            found.update(t for t in texts if t in data)
for t in sorted(found):
    print(t.decode())
