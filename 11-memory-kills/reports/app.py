"""Runs the sales report in a separate worker process, again and again, like a web server with workers."""
import subprocess
import sys
import time

print("reports: up", flush=True)
while True:
    result = subprocess.run([sys.executable, "report.py"])
    if result.returncode == 0:
        print("reports: report finished", flush=True)
    else:
        print("reports: report failed, trying again soon", flush=True)
    time.sleep(8)
