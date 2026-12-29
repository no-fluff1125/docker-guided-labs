"""Sends 4000 visitors as fast as possible. check.sh uses this."""
import app

real_build_page, builds = app.build_page, 0


def counting_build_page(product_id):
    global builds
    builds += 1
    return real_build_page(product_id)


app.build_page = counting_build_page
for visitor in range(1, 4001):
    app.get_page(1 if visitor % 2 else visitor)
print(f"survived=yes from_cache={4000 - builds} memory={app.memory_mb()}")
