"""Tests for tools/art/sf.py against a local fake API (no network, no real key)."""
import io
import json
import sys
import tempfile
import threading
import unittest
from contextlib import redirect_stderr, redirect_stdout
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools" / "art"))
import sf  # noqa: E402

FAKE_KEY = "sf_live_TESTKEY_do_not_leak"


class FakeApi(BaseHTTPRequestHandler):
    state = {"credits": 352, "calls": [], "rate_limited": False, "palette": None}

    def log_message(self, *a):
        pass

    def _send(self, code, obj, headers=None):
        data = json.dumps(obj).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        for k, v in (headers or {}).items():
            self.send_header(k, v)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        st = FakeApi.state
        st["calls"].append(("GET", self.path, self.headers.get("Authorization")))
        if self.path.startswith("/img/"):
            data = b"\x89PNG-fake"
            self.send_response(200)
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            return self.wfile.write(data)
        if self.headers.get("Authorization") != "Bearer " + FAKE_KEY:
            return self._send(401, {"error": {"code": "unauthorized", "message": "no"}})
        if self.path == "/credits":
            return self._send(200, {"credits": st["credits"]})
        if self.path == "/palettes":
            return self._send(200, {"palettes": [st["palette"]] if st["palette"] else [], "presets": []})
        if self.path == "/tags":
            return self._send(200, {"tags": []})
        self._send(404, {})

    def do_POST(self):
        st = FakeApi.state
        n = int(self.headers.get("Content-Length", 0))
        body = json.loads(self.rfile.read(n) or b"{}")
        st["calls"].append(("POST", self.path, body))
        if self.path == "/palettes":
            st["palette"] = {"id": "pal_1", "name": body["name"], "colors": body["colors"]}
            return self._send(201, {"palette": st["palette"]})
        if self.path == "/generate":
            if st["rate_limited"]:
                st["rate_limited"] = False
                return self._send(429, {"error": {"code": "rate"}}, {"Retry-After": "0"})
            st["credits"] -= 3
            port = self.server.server_address[1]
            events = [
                {"type": "started", "request_id": "req_1", "credits": {"reserved": 3, "remaining": st["credits"]}},
                {"type": "output", "index": 0, "asset": {"id": "asset_1", "type": "image",
                                                         "assetUrl": f"http://127.0.0.1:{port}/img/asset_1.png"}},
                {"type": "completed", "status": "succeeded", "output_count": 1, "credits": {"remaining": st["credits"]}},
            ]
            payload = "".join("data: " + json.dumps(e) + "\n\n" for e in events).encode()
            self.send_response(200)
            self.send_header("Content-Type", "text/event-stream")
            self.send_header("Content-Length", str(len(payload)))
            self.end_headers()
            return self.wfile.write(payload)
        self._send(404, {})


class SfTest(unittest.TestCase):
    def setUp(self):
        self.srv = HTTPServer(("127.0.0.1", 0), FakeApi)
        threading.Thread(target=self.srv.serve_forever, daemon=True).start()
        FakeApi.state.update({"credits": 352, "calls": [], "rate_limited": False, "palette": None})
        self.tmp = Path(tempfile.mkdtemp())
        (self.tmp / "budget.yaml").write_text("stage0: 18\nstage3: 216\n")
        self.patches = [
            mock.patch.object(sf, "API_BASE", f"http://127.0.0.1:{self.srv.server_address[1]}"),
            mock.patch.object(sf, "LEDGER", self.tmp / "credits.csv"),
            mock.patch.object(sf, "BUDGET", self.tmp / "budget.yaml"),
            mock.patch.object(sf, "RAW_DIR", self.tmp / "raw"),
            mock.patch.object(sf, "ROOT", self.tmp),
            mock.patch.dict("os.environ", {sf.KEY_VAR: FAKE_KEY}),
        ]
        for p in self.patches:
            p.start()

    def tearDown(self):
        for p in self.patches:
            p.stop()
        self.srv.shutdown()

    def run_sf(self, *argv):
        out, err = io.StringIO(), io.StringIO()
        with redirect_stdout(out), redirect_stderr(err):
            code = sf.main(list(argv))
        return code, out.getvalue() + err.getvalue()

    def gen(self, *extra, stage="stage0", size="32"):
        return self.run_sf("generate", "--stage", stage, "--id", "t1", "--size", size, "--prompt", "A glass fox", *extra)

    def test_dry_run_makes_no_network_calls_and_no_key_needed(self):
        with mock.patch.dict("os.environ", {sf.KEY_VAR: ""}):
            code, out = self.gen("--dry-run")
        self.assertEqual(code, 0)
        self.assertIn("cost 3 credits", out)
        self.assertEqual(FakeApi.state["calls"], [])

    def test_missing_key_is_reported_not_printed(self):
        with mock.patch.dict("os.environ", {sf.KEY_VAR: ""}):
            code, out = self.run_sf("credits")
        self.assertEqual(code, 1)
        self.assertIn("is not set", out)

    def test_generate_appends_ledger_and_never_leaks_the_key(self):
        self.assertEqual(self.run_sf("palettes", "--save")[0], 0)
        code, out = self.gen()
        self.assertEqual(code, 0, out)
        rows = sf.read_ledger()
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0]["credits"], "3")
        self.assertEqual(rows[0]["balance_after"], "349")
        self.assertEqual(rows[0]["request_id"], "req_1")
        self.assertNotIn(FAKE_KEY, out)
        self.assertNotIn(FAKE_KEY, (self.tmp / "credits.csv").read_text())
        gen_call = [c for c in FakeApi.state["calls"] if c[1] == "/generate"][0]
        self.assertEqual(gen_call[2]["count"], 1)
        self.assertEqual(gen_call[2]["palette"], {"id": "pal_1"})
        self.assertEqual(gen_call[2]["tags"], ["netrun"])

    def test_requires_saved_palette(self):
        code, out = self.gen()
        self.assertEqual(code, 1)
        self.assertIn("palettes --save", out)
        self.assertEqual(sf.read_ledger(), [])

    def test_stage_cap(self):
        self.run_sf("palettes", "--save")
        for _ in range(6):
            self.assertEqual(self.gen()[0], 0)
        code, out = self.gen()
        self.assertEqual(code, 1)
        self.assertIn("stage cap", out)
        self.assertEqual(sf.ledger_totals()[0], 18)

    def test_hard_cap_blocks_even_the_reserve(self):
        self.run_sf("palettes", "--save")
        sf.append_ledger({"date": "d", "stage": "stage3", "asset_id": "x", "operation": "generate", "credits": 329,
                          "request_id": "", "result_asset_ids": "", "local_path": "", "balance_after": 23})
        code, out = self.gen("--reserve")
        self.assertEqual(code, 1)
        self.assertIn("hard cap", out)

    def test_floor_blocks_when_balance_is_low(self):
        self.run_sf("palettes", "--save")
        FakeApi.state["credits"] = 24
        code, out = self.gen()
        self.assertEqual(code, 1)
        self.assertIn("floor", out)
        self.assertFalse([c for c in FakeApi.state["calls"] if c[1] == "/generate"])

    def test_429_before_the_stream_is_retried_once(self):
        self.run_sf("palettes", "--save")
        FakeApi.state["rate_limited"] = True
        code, out = self.gen()
        self.assertEqual(code, 0, out)
        self.assertEqual(len([c for c in FakeApi.state["calls"] if c[1] == "/generate"]), 2)
        self.assertEqual(sf.ledger_totals()[0], 3)

    def test_prompt_rules_and_sizes(self):
        self.assertEqual(self.run_sf("generate", "--dry-run", "--stage", "stage0", "--id", "x", "--size", "32",
                                     "--prompt", "crisp pixel art fox")[0], 1)
        self.assertEqual(self.gen("--dry-run", size="96")[0], 1)
        self.assertEqual(self.gen("--dry-run", size="33")[0], 1)

    def test_redact(self):
        self.assertNotIn(FAKE_KEY, sf.redact("boom " + FAKE_KEY))
        self.assertNotIn("sf_live_abc123", sf.redact("x sf_live_abc123 y"))


if __name__ == "__main__":
    unittest.main()
