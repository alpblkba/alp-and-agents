"""Test double, used only by tests/e2e/run-e2e.sh. Minimal Anthropic Messages API stand-in for driving Claude Code through hooks without a real model.
SCRIPT env (JSON list): {"tool": "Bash", "input": {...}} or {"say": "text"}. Only requests that offer tools consume the script; other requests get a short text reply. Every request is logged to LOG."""
import json, os, sys, itertools
from http.server import BaseHTTPRequestHandler, HTTPServer

LOG = os.environ["LOG"]
SCRIPT = json.loads(os.environ["SCRIPT"])
counter = itertools.count()


def ev(name, data):
    return ("event: %s\ndata: %s\n\n" % (name, json.dumps(data))).encode()


class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def do_GET(self):
        self.send_response(200)
        self.send_header("content-type", "application/json")
        self.end_headers()
        self.wfile.write(b'{"data":[]}')

    def do_HEAD(self):
        self.send_response(200)
        self.end_headers()

    def do_POST(self):
        n = int(self.headers.get("content-length", 0))
        raw = self.rfile.read(n) or b"{}"
        try:
            body = json.loads(raw)
        except Exception:
            body = {}
        with open(LOG, "a") as f:
            f.write(json.dumps({"path": self.path, "body": body}) + "\n")
        if "count_tokens" in self.path:
            self.send_response(200)
            self.send_header("content-type", "application/json")
            self.end_headers()
            self.wfile.write(b'{"input_tokens": 10}')
            return
        tools = [t.get("name") for t in body.get("tools", []) if isinstance(t, dict)]
        if "Bash" in tools:
            i = next(counter)
            act = SCRIPT[i] if i < len(SCRIPT) else {"say": "done"}
        else:
            act = {"say": "ok"}
        blocks = []
        if "tool" in act:
            blocks.append({"type": "tool_use", "id": "toolu_%d" % (1000 + len(blocks) + int(os.urandom(2).hex(), 16)), "name": act["tool"], "input": act["input"]})
            stop = "tool_use"
        else:
            blocks.append({"type": "text", "text": act["say"]})
            stop = "end_turn"
        msg = {"id": "msg_x", "type": "message", "role": "assistant", "model": body.get("model", "m"), "content": [], "stop_reason": None, "stop_sequence": None, "usage": {"input_tokens": 1, "output_tokens": 1}}
        if not body.get("stream"):
            msg["content"] = blocks
            msg["stop_reason"] = stop
            self.send_response(200)
            self.send_header("content-type", "application/json")
            self.end_headers()
            self.wfile.write(json.dumps(msg).encode())
            return
        self.send_response(200)
        self.send_header("content-type", "text/event-stream")
        self.end_headers()
        out = [ev("message_start", {"type": "message_start", "message": msg})]
        for idx, b in enumerate(blocks):
            if b["type"] == "text":
                out.append(ev("content_block_start", {"type": "content_block_start", "index": idx, "content_block": {"type": "text", "text": ""}}))
                out.append(ev("content_block_delta", {"type": "content_block_delta", "index": idx, "delta": {"type": "text_delta", "text": b["text"]}}))
            else:
                out.append(ev("content_block_start", {"type": "content_block_start", "index": idx, "content_block": {"type": "tool_use", "id": b["id"], "name": b["name"], "input": {}}}))
                out.append(ev("content_block_delta", {"type": "content_block_delta", "index": idx, "delta": {"type": "input_json_delta", "partial_json": json.dumps(b["input"])}}))
            out.append(ev("content_block_stop", {"type": "content_block_stop", "index": idx}))
        out.append(ev("message_delta", {"type": "message_delta", "delta": {"stop_reason": stop, "stop_sequence": None}, "usage": {"output_tokens": 1}}))
        out.append(ev("message_stop", {"type": "message_stop"}))
        for c in out:
            self.wfile.write(c)
        self.wfile.flush()


HTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
