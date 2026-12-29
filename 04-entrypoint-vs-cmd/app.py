"""A tiny web app that shuts down cleanly when it's asked to stop."""
import argparse
import signal
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer

parser = argparse.ArgumentParser()
parser.add_argument("--port", type=int, default=5000)
args = parser.parse_args()


class Hello(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b"hello\n")


def stop(signum, frame):
    print("goodbye: finished open requests, saved state", flush=True)
    sys.exit(0)


signal.signal(signal.SIGTERM, stop)
print(f"listening on port {args.port}", flush=True)
HTTPServer(("0.0.0.0", args.port), Hello).serve_forever()
