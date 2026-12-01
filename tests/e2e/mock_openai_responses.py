"""Test double, used only by tests/e2e/run-e2e.sh. Minimal OpenAI Responses API stand-in for driving Codex through hooks without a real model.
Script: a list of actions in SCRIPT env (JSON). Each request pops the next action:
  {"call": "<shell command>"}  -> function call to the shell tool Codex offers
  {"say": "text"}              -> assistant message, ends the turn
All requests are appended to LOG as JSON lines."""
import json, os, sys, itertools
from http.server import BaseHTTPRequestHandler, HTTPServer

LOG = os.environ["LOG"]
SCRIPT = json.loads(os.environ["SCRIPT"])
counter = itertools.count()


def sse(ev, data):
    return ("event: %s\ndata: %s\n\n" % (ev, json.dumps(data))).encode()


class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def do_GET(self):
        self.send_response(200)
        self.send_header("content-type", "application/json")
        self.end_headers()
        self.wfile.write(b'{"data":[],"models":[]}')

    def do_POST(self):
        n = int(self.headers.get("content-length", 0))
        body = json.loads(self.rfile.read(n) or b"{}")
        with open(LOG, "a") as f:
            f.write(json.dumps(body) + "\n")
        i = next(counter)
        act = SCRIPT[i] if i < len(SCRIPT) else {"say": "done"}
        tools = [t.get("name") for t in body.get("tools", []) if isinstance(t, dict)]
        rid = "resp_%d" % i
        self.send_response(200)
        self.send_header("content-type", "text/event-stream")
        self.end_headers()
        out = [sse("response.created", {"type": "response.created", "response": {"id": rid}})]
        if "call" in act:
            if "exec_command" in tools:
                name, args = "exec_command", {"cmd": act["call"]}
            else:
                name, args = "shell", {"command": ["bash", "-lc", act["call"]]}
            item = {"type": "function_call", "id": "fc_%d" % i, "call_id": "call_%d" % i, "name": name, "arguments": json.dumps(args), "status": "completed"}
        else:
            item = {"type": "message", "id": "msg_%d" % i, "role": "assistant", "status": "completed", "content": [{"type": "output_text", "text": act["say"], "annotations": []}]}
        out.append(sse("response.output_item.added", {"type": "response.output_item.added", "output_index": 0, "item": item}))
        out.append(sse("response.output_item.done", {"type": "response.output_item.done", "output_index": 0, "item": item}))
        out.append(sse("response.completed", {"type": "response.completed", "response": {"id": rid, "output": [item], "usage": {"input_tokens": 1, "input_tokens_details": {"cached_tokens": 0}, "output_tokens": 1, "output_tokens_details": {"reasoning_tokens": 0}, "total_tokens": 2}}}))
        for chunk in out:
            self.wfile.write(chunk)
        self.wfile.flush()


HTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
