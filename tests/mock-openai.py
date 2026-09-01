#!/usr/bin/env python3
"""Tiny OpenAI-compatible mock (chat/completions, streaming + non-streaming, /models).
Used to verify the custom-provider config shape without spending tokens."""
import json, sys
from http.server import BaseHTTPRequestHandler, HTTPServer

REPLY = "MOCK_PROVIDER_OK"

class H(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        sys.stderr.write("[mock] %s %s\n" % (self.command, self.path))
    def do_GET(self):
        if self.path.rstrip("/").endswith("/models"):
            body = json.dumps({"object": "list", "data": [{"id": "default", "object": "model"}]}).encode()
            self.send_response(200); self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)
        else:
            self.send_response(404); self.end_headers()
    def do_POST(self):
        n = int(self.headers.get("Content-Length", 0)); req = json.loads(self.rfile.read(n) or b"{}")
        sys.stderr.write("[mock] auth=%s stream=%s model=%s\n" % (self.headers.get("Authorization"), req.get("stream"), req.get("model")))
        if req.get("stream"):
            self.send_response(200); self.send_header("Content-Type", "text/event-stream"); self.end_headers()
            def chunk(delta, finish=None, usage=None):
                d = {"id": "chatcmpl-mock", "object": "chat.completion.chunk", "created": 1, "model": req.get("model"),
                     "choices": [{"index": 0, "delta": delta, "finish_reason": finish}]}
                if usage: d["usage"] = usage
                self.wfile.write(("data: " + json.dumps(d) + "\n\n").encode()); self.wfile.flush()
            chunk({"role": "assistant", "content": ""}); chunk({"content": REPLY})
            chunk({}, "stop", {"prompt_tokens": 5, "completion_tokens": 3, "total_tokens": 8})
            self.wfile.write(b"data: [DONE]\n\n"); self.wfile.flush()
        else:
            body = json.dumps({"id": "chatcmpl-mock", "object": "chat.completion", "created": 1, "model": req.get("model"),
                "choices": [{"index": 0, "message": {"role": "assistant", "content": REPLY}, "finish_reason": "stop"}],
                "usage": {"prompt_tokens": 5, "completion_tokens": 3, "total_tokens": 8}}).encode()
            self.send_response(200); self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)

if __name__ == "__main__":
    HTTPServer(("0.0.0.0", int(sys.argv[1]) if len(sys.argv) > 1 else 8089), H).serve_forever()
