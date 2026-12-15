#!/usr/bin/env python3
"""Sprite Fusion wrapper: the only place in the repo that talks to the generator API.

The API key is read from the environment variable SPRITE_FUSION_API_KEY and nothing else. It is never
printed, logged, written to disk or put in the ledger; every message passes through a redaction filter.

Subcommands (all accept --dry-run: print the request and its credit cost, no network):
  credits                     print the account balance and the ledger totals
  palettes [--save]           list saved palettes; --save stores the NETRUN palette once under its name
  generate                    one single sprite (count 1 is fixed), tagged, with the NETRUN palette
  snap                        free: snap a local PNG or an asset to the palette (POST /palette-snaps)
  tag                         set the tags of an asset
  download                    download an asset PNG to art/concepts/raw/

Credit guard (before every paid call): refuses when the ledger total plus the cost passes HARD_CAP, when the
balance after the cost would be under FLOOR, or when the stage budget in art/ledger/budget.yaml is used up.
Every paid call appends one line of numbers and ids to art/ledger/credits.csv.
"""
import argparse
import base64
import csv
import datetime
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import palette as pal  # noqa: E402

ROOT = pal.ROOT
API_BASE = os.environ.get("SPRITE_FUSION_API_BASE", "https://www.spritefusion.com/api/v1")
KEY_VAR = "SPRITE_FUSION_API_KEY"
HARD_CAP = 330
FLOOR = 22
SIZES = (16, 24, 32, 48, 64, 80, 96, 112, 128)
LEDGER = ROOT / "art" / "ledger" / "credits.csv"
BUDGET = ROOT / "art" / "ledger" / "budget.yaml"
RAW_DIR = ROOT / "art" / "concepts" / "raw"
PALETTE_NAME = "netrun-evangelion17"
TAG = "netrun"
LEDGER_FIELDS = ["date", "stage", "asset_id", "operation", "credits", "request_id", "result_asset_ids", "local_path", "balance_after"]
BANNED_PROMPT = re.compile(r"(pixel[- ]?art|pixel[- ]?perfect|crisp|transparent background|\b\d+\s*(x|by)\s*\d+\b|\b\d+\s*px\b)", re.I)


class SfError(Exception):
    pass


def _key():
    return os.environ.get(KEY_VAR, "")


def redact(text):
    k = _key()
    text = str(text)
    if k:
        text = text.replace(k, "[REDACTED]")
    return re.sub(r"sf_live_[A-Za-z0-9_\-]+", "[REDACTED]", text)


def say(*parts):
    print(redact(" ".join(str(p) for p in parts)))


def read_budget():
    caps = {}
    if BUDGET.exists():
        for line in BUDGET.read_text().splitlines():
            line = line.split("#", 1)[0].strip()
            m = re.match(r"^([A-Za-z0-9_]+):\s*(\d+)$", line)
            if m:
                caps[m.group(1)] = int(m.group(2))
    return caps


def read_ledger():
    if not LEDGER.exists():
        return []
    with open(LEDGER, newline="") as f:
        return list(csv.DictReader(f))


def ledger_totals(rows=None):
    rows = read_ledger() if rows is None else rows
    total, per_stage = 0, {}
    for r in rows:
        c = int(r["credits"])
        total += c
        per_stage[r["stage"]] = per_stage.get(r["stage"], 0) + c
    return total, per_stage


def append_ledger(row):
    LEDGER.parent.mkdir(parents=True, exist_ok=True)
    new = not LEDGER.exists()
    with open(LEDGER, "a", newline="") as f:
        w = csv.DictWriter(f, fieldnames=LEDGER_FIELDS)
        if new:
            w.writeheader()
        w.writerow(row)


def cost_of(size):
    if size not in SIZES:
        raise SfError(f"size must be one of {SIZES}")
    if size >= 96:
        raise SfError("sizes of 96 and up cost 5 credits and are not allowed by the art plan (80 or less only)")
    return 3


def check_guard(cost, balance, stage, use_reserve=False):
    """Raise SfError when a paid call of `cost` credits is not allowed."""
    total, per_stage = ledger_totals()
    if total + cost > HARD_CAP:
        raise SfError(f"hard cap: {total} spent + {cost} would pass {HARD_CAP}")
    if balance is not None and balance - cost < FLOOR:
        raise SfError(f"floor: balance {balance} - {cost} would drop under {FLOOR}")
    caps = read_budget()
    if stage not in caps:
        raise SfError(f"stage '{stage}' has no cap in art/ledger/budget.yaml")
    if per_stage.get(stage, 0) + cost > caps[stage] and not use_reserve:
        raise SfError(f"stage cap: '{stage}' has used {per_stage.get(stage, 0)} of {caps[stage]}")
    return True


class Api:
    def __init__(self, base=None):
        self.base = (base or API_BASE).rstrip("/")

    def _request(self, method, path, body=None, stream=False, retries=3):
        key = _key()
        if not key:
            raise SfError(f"{KEY_VAR} is not set in the environment")
        data = json.dumps(body).encode() if body is not None else None
        headers = {"Authorization": f"Bearer {key}", "User-Agent": "netrun-art-tools"}
        if data is not None:
            headers["Content-Type"] = "application/json"
        attempt = 0
        while True:
            req = urllib.request.Request(self.base + path, data=data, headers=headers, method=method)
            try:
                return urllib.request.urlopen(req, timeout=300)
            except urllib.error.HTTPError as e:
                # Only a 429 (rate limit) is retried, and only before any stream started, so nothing was charged.
                if e.code == 429 and attempt < retries:
                    wait = int(e.headers.get("Retry-After", "5") or 5)
                    attempt += 1
                    say(f"429, waiting {wait}s")
                    time.sleep(wait)
                    continue
                detail = e.read().decode(errors="replace")[:300]
                raise SfError(f"HTTP {e.code} on {method} {path}: {detail}")
            except urllib.error.URLError as e:
                raise SfError(f"network error on {method} {path}: {e.reason}")

    def json(self, method, path, body=None):
        with self._request(method, path, body) as r:
            return json.loads(r.read().decode())

    def credits(self):
        return int(self.json("GET", "/credits")["credits"])

    def png(self, path, body):
        with self._request("POST", path, body) as r:
            return r.read()

    def sse(self, path, body):
        """Yield decoded events. The caller must not retry on interruption (an output may be charged)."""
        r = self._request("POST", path, body)
        try:
            for raw in r:
                line = raw.decode().strip()
                if line.startswith("data:"):
                    yield json.loads(line[5:].strip())
        finally:
            r.close()


def find_palette(api, name=PALETTE_NAME):
    for p in api.json("GET", "/palettes").get("palettes", []):
        if p["name"] == name:
            return p
    return None


def cmd_credits(args):
    total, per_stage = ledger_totals()
    say(f"ledger: {total} spent of {HARD_CAP} cap, per stage {per_stage}")
    if args.dry_run:
        say("dry-run: GET /credits")
        return 0
    say(f"balance: {Api().credits()} credits (floor {FLOOR})")
    return 0


def cmd_palettes(args):
    colors = ["#" + h for h in pal.HEX]
    if args.dry_run:
        say(f"dry-run: {'POST' if args.save else 'GET'} /palettes", json.dumps({"name": PALETTE_NAME, "colors": colors}) if args.save else "")
        return 0
    api = Api()
    existing = find_palette(api)
    if args.save and not existing:
        existing = api.json("POST", "/palettes", {"name": PALETTE_NAME, "colors": colors})["palette"]
        say("saved palette", PALETTE_NAME, existing["id"])
    for p in api.json("GET", "/palettes").get("palettes", []):
        say(p["id"], p["name"], len(p["colors"]), "colors")
    return 0


def cmd_generate(args):
    if BANNED_PROMPT.search(args.prompt):
        raise SfError("prompt contains a phrase the API guide asks us to leave out (size, 'pixel art', 'crisp', 'transparent background')")
    cost = cost_of(args.size)
    body = {"operation": "generate", "prompt": args.prompt, "size": args.size, "count": 1,
            "palette": {"id": "<id of %s>" % PALETTE_NAME}, "tags": [TAG]}
    if args.dry_run:
        say("dry-run: POST /generate", json.dumps(body), f"cost {cost} credits, stage {args.stage}")
        check_guard(cost, None, args.stage, args.reserve)
        say("guard: ok (balance not read in dry-run)")
        return 0
    api = Api()
    balance = api.credits()
    check_guard(cost, balance, args.stage, args.reserve)
    pal_obj = find_palette(api)
    if not pal_obj:
        raise SfError(f"palette {PALETTE_NAME} is not saved yet: run 'sf.py palettes --save'")
    body["palette"] = {"id": pal_obj["id"]}
    tags = {t["name"] for t in api.json("GET", "/tags").get("tags", [])}
    say(f"tag '{TAG}' {'exists' if TAG in tags else 'will be created'}")
    request_id, outputs, remaining, status = "", [], balance, "interrupted"
    try:
        for ev in api.sse("/generate", body):
            if ev["type"] == "started":
                request_id = ev.get("request_id", "")
                remaining = ev.get("credits", {}).get("remaining", remaining)
            elif ev["type"] == "output":
                outputs.append(ev["asset"])
            elif ev["type"] == "completed":
                status = ev.get("status", "failed")
                remaining = ev.get("credits", {}).get("remaining", remaining)
    except SfError:
        raise
    except Exception as e:  # stream cut: never auto-retry, record what is known
        say("stream problem:", type(e).__name__)
    spent = max(0, balance - remaining)
    paths = []
    for a in outputs:
        paths.append(download(a["assetUrl"], RAW_DIR / f"{a['id']}.png"))
    append_ledger({"date": datetime.date.today().isoformat(), "stage": args.stage, "asset_id": args.id,
                   "operation": "generate", "credits": spent, "request_id": request_id,
                   "result_asset_ids": " ".join(a["id"] for a in outputs),
                   "local_path": " ".join(str(Path(p).relative_to(ROOT)) for p in paths), "balance_after": remaining})
    say(f"status {status}, spent {spent}, balance {remaining}, outputs {[a['id'] for a in outputs]}")
    return 0 if status == "succeeded" else 2


def download(url, dest):
    dest = Path(dest)
    dest.parent.mkdir(parents=True, exist_ok=True)
    req = urllib.request.Request(url, headers={"User-Agent": "netrun-art-tools"})
    with urllib.request.urlopen(req, timeout=120) as r:
        dest.write_bytes(r.read())
    return dest


def cmd_snap(args):
    src = Path(args.input)
    body = {"palette": {"id": "<id of %s>" % PALETTE_NAME}, "mode": args.mode}
    if args.dry_run:
        say("dry-run: POST /palette-snaps", json.dumps(body), "cost 0 credits")
        return 0
    api = Api()
    pal_obj = find_palette(api)
    if not pal_obj:
        raise SfError(f"palette {PALETTE_NAME} is not saved yet")
    data = "data:image/png;base64," + base64.b64encode(src.read_bytes()).decode()
    out = api.png("/palette-snaps", {"inputs": [{"data_url": data}], "palette": {"id": pal_obj["id"]}, "mode": args.mode})
    Path(args.out).parent.mkdir(parents=True, exist_ok=True)
    Path(args.out).write_bytes(out)
    say("wrote", args.out)
    return 0


def cmd_tag(args):
    body = {"tags": args.tags}
    if args.dry_run:
        say("dry-run: PATCH /assets/" + args.asset, json.dumps(body))
        return 0
    Api().json("PATCH", f"/assets/{args.asset}", body)
    say("tagged", args.asset)
    return 0


def cmd_download(args):
    if args.dry_run:
        say("dry-run: download asset", args.asset)
        return 0
    asset = Api().json("GET", f"/assets/{args.asset}")["asset"]
    dest = download(asset["assetUrl"], Path(args.out) if args.out else RAW_DIR / f"{args.asset}.png")
    say("wrote", dest)
    return 0


def build_parser():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)

    def add(name, fn, **kw):
        p = sub.add_parser(name, **kw)
        p.add_argument("--dry-run", action="store_true")
        p.set_defaults(fn=fn)
        return p

    add("credits", cmd_credits)
    p = add("palettes", cmd_palettes)
    p.add_argument("--save", action="store_true")
    p = add("generate", cmd_generate)
    p.add_argument("--prompt", required=True)
    p.add_argument("--size", type=int, required=True)
    p.add_argument("--stage", required=True, help="budget stage key, e.g. stage0")
    p.add_argument("--id", required=True, help="asset id from the manifest, e.g. ice_crystal_a1")
    p.add_argument("--reserve", action="store_true", help="draw from the reserve (needs a ledger note by the Art lead)")
    p = add("snap", cmd_snap)
    p.add_argument("--input", required=True)
    p.add_argument("--out", required=True)
    p.add_argument("--mode", choices=["nearest", "lightness"], default="nearest")
    p = add("tag", cmd_tag)
    p.add_argument("--asset", required=True)
    p.add_argument("tags", nargs="+")
    p = add("download", cmd_download)
    p.add_argument("--asset", required=True)
    p.add_argument("--out")
    return ap


def main(argv=None):
    args = build_parser().parse_args(argv)
    try:
        return args.fn(args)
    except SfError as e:
        print("sf.py:", redact(e), file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
