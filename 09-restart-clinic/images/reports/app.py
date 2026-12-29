import time

table = bytearray(150 * 1024 * 1024)  # loads last year's sales into memory
print("reports: up", flush=True)
while True:
    time.sleep(60)
