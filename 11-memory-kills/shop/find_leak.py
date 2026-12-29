"""Handles 200 visitors, then shows which lines created the memory that's still in use."""
import tracemalloc

tracemalloc.start()
import app  # noqa: E402

for product_id in range(1, 201):
    app.get_page(product_id)
for line in tracemalloc.take_snapshot().statistics("lineno")[:3]:
    print(line)
