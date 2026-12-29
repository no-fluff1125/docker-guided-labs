"""Shows product pages. Building a page is slow, so finished pages are kept in a cache."""
import time

CACHE = {}


def build_page(product_id):
    return f"<h1>Product {product_id}</h1>".ljust(250_000)


def get_page(product_id):
    if product_id not in CACHE:
        CACHE[product_id] = build_page(product_id)
    return CACHE[product_id]


def memory_mb():
    with open("/proc/self/statm") as f:
        return int(f.read().split()[1]) * 4096 // 1_000_000


if __name__ == "__main__":
    # Simulated visitors, 20 per second. Every second visitor looks at the popular product 1.
    visitor = 0
    while True:
        visitor += 1
        get_page(1 if visitor % 2 else visitor)
        if visitor % 100 == 0:
            print(f"shop: {visitor} visitors, using {memory_mb()} MB", flush=True)
        time.sleep(0.05)
