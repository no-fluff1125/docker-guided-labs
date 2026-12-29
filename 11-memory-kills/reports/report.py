"""Adds up the sales in a large file."""
with open("/sales.csv") as f:
    rows = f.readlines()

total = sum(int(row.split(",")[1]) for row in rows)
print(f"rows={len(rows)} total={total}", flush=True)
