import os
import time

print("orders: starting")
payment_api = os.environ["PAYMENT_API_URL"]
print(f"orders: up, sending payments to {payment_api}")
while True:
    time.sleep(60)
