# 토스 대신 응답을 일부러 늦게 주는 가짜 PG. 승인 요청마다 DELAY 초 뒤 200 을 돌려준다.
import json, os, sys, time, threading
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler
DELAY = float(os.environ.get("PG_DELAY", "2"))
lock = threading.Lock(); count = {"confirm": 0, "inflight": 0, "max_inflight": 0}
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def _json(self, code, body):
        b = json.dumps(body).encode(); self.send_response(code)
        self.send_header("Content-Type", "application/json"); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_POST(self):
        n = int(self.headers.get("Content-Length", 0)); body = json.loads(self.rfile.read(n) or b"{}")
        if self.path == "/reset":
            with lock: count.update(confirm=0, inflight=0, max_inflight=0)
            return self._json(200, count)
        if self.path.endswith("/confirm"):
            with lock:
                count["confirm"] += 1; count["inflight"] += 1; count["max_inflight"] = max(count["max_inflight"], count["inflight"])
            time.sleep(DELAY)
            with lock: count["inflight"] -= 1
            return self._json(200, {"status": "DONE", "paymentKey": body.get("paymentKey"), "orderId": body.get("orderId"), "totalAmount": body.get("amount")})
        return self._json(200, {"status": "CANCELED"})
    def do_GET(self):
        if self.path == "/stats": return self._json(200, count)
        return self._json(404, {"code": "NOT_FOUND_PAYMENT"})
ThreadingHTTPServer.daemon_threads = True
ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1]) if len(sys.argv) > 1 else 9900), H).serve_forever()
