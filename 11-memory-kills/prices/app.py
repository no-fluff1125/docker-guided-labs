"""Loads the price list into memory once, then answers questions about it."""
import time

price_list = bytearray(80_000_000)
print("prices: up", flush=True)
while True:
    time.sleep(60)
