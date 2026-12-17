#!/usr/bin/env python3
"""Builds assets/audio from tools/audio/sources.json.

Catalog SFX download into tools/audio/.cache (gitignored); generated music loops download by job id. Each asset runs
through one ffmpeg chain so the set shares level, band and light bit-crush. Needs ffmpeg and SOUNDZA_API_KEY for the
curated catalog (not the keyless samples).

Usage:
  python3 tools/audio/build_audio.py [--only name ...]
  python3 tools/audio/build_audio.py --search type=sound_effect q='sci-fi ui' per_page=10
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / "tools" / "audio" / ".cache"
SFX_DIR = ROOT / "assets" / "audio" / "sfx"
MUSIC_DIR = ROOT / "assets" / "audio" / "music"
SOURCES = ROOT / "tools" / "audio" / "sources.json"
API = "https://api.soundza.com/v1"
RATE = 44100


def _headers() -> dict[str, str]:
    h = {"User-Agent": "netrun-build-audio"}
    key = os.environ.get("SOUNDZA_API_KEY", "")
    if key:
        h["Authorization"] = f"Bearer {key}"
    return h


def api(method: str, path: str, body: dict | None = None, timeout: float = 120) -> tuple[int, dict]:
    data = json.dumps(body).encode() if body is not None else None
    hdrs = _headers()
    if body is not None:
        hdrs = {**hdrs, "Content-Type": "application/json"}
    req = urllib.request.Request(f"{API}{path}", data=data, method=method, headers=hdrs)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            raw = resp.read()
            return resp.status, json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        payload = e.read().decode(errors="replace")
        try:
            return e.code, json.loads(payload)
        except json.JSONDecodeError:
            return e.code, {"error": payload}


def search_sounds(**params: str | int | float | bool) -> dict:
    """GET /v1/sounds/search. Pass type, q, pack, good_for, max_duration, per_page, etc."""
    clean = {k: v for k, v in params.items() if v is not None}
    qs = urllib.parse.urlencode(clean, doseq=True)
    _, data = api("GET", f"/sounds/search?{qs}")
    return data


def poll_music(job_id: str, interval: float = 3.0, max_wait: float = 300.0) -> dict:
    deadline = time.time() + max_wait
    job: dict = {}
    while time.time() < deadline:
        _, job = api("GET", f"/music/{job_id}")
        status = job.get("status")
        if status == "succeeded":
            return job
        if status in ("failed", "canceled", "error"):
            raise RuntimeError(f"music {job_id}: {job.get('error') or status}")
        time.sleep(interval)
    raise TimeoutError(f"music {job_id} not ready: {job.get('status')}")


def generate_music(payload: dict) -> dict:
    """POST /v1/music and poll GET /v1/music/{id} until the loop WAV is ready."""
    status, job = api("POST", "/music", payload)
    if status not in (200, 202):
        raise RuntimeError(f"music POST {status}: {job}")
    if job.get("status") == "succeeded":
        return job
    return poll_music(job["id"])


def fetch(sound_id: str, slug: str) -> Path:
    CACHE.mkdir(parents=True, exist_ok=True)
    path = CACHE / f"soundza-{slug}.wav"
    if path.exists() and path.stat().st_size > 200:
        return path
    req = urllib.request.Request(f"{API}/sounds/{sound_id}/file", headers=_headers())
    with urllib.request.urlopen(req) as resp:
        path.write_bytes(resp.read())
    return path


def fetch_music_wav(job_id: str, name: str) -> Path:
    CACHE.mkdir(parents=True, exist_ok=True)
    path = CACHE / f"music-{name}.wav"
    if path.exists() and path.stat().st_size > 1000:
        return path
    _, job = api("GET", f"/music/{job_id}")
    if job.get("status") != "succeeded":
        job = poll_music(job_id)
    loop = job.get("loop") or {}
    url = loop.get("url")
    if not url:
        raise RuntimeError(f"no loop url for music job {job_id}")
    req = urllib.request.Request(url, headers={"User-Agent": "netrun-build-audio"})
    with urllib.request.urlopen(req) as resp:
        path.write_bytes(resp.read())
    (CACHE / f"music-{name}.json").write_text(
        json.dumps({"music_id": job_id, "loop": loop, "ai_content": job.get("ai_content")}, indent=2)
    )
    return path


def ffmpeg(src: Path, dst: Path, chain: str, codec: list[str]) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        [
            "ffmpeg",
            "-v",
            "error",
            "-y",
            "-i",
            str(src),
            "-af",
            chain,
            "-ac",
            "1" if dst.suffix == ".wav" else "2",
            *codec,
            str(dst),
        ],
        check=True,
    )


def cmd_search(argv: list[str]) -> int:
    params: dict[str, str] = {}
    for item in argv:
        key, _, val = item.partition("=")
        params[key] = val
    data = search_sounds(**params)
    for sound in data.get("sounds", [])[: int(params.get("per_page", 15))]:
        slug = sound.get("url", "").rsplit("/", 1)[-1]
        print(f'{sound["id"]}\t{sound.get("title")}\t{sound.get("duration")}s\t{slug}')
    return 0


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--only", nargs="*")
    parser.add_argument("--search", nargs="+", metavar="KEY=VAL", help="Run Soundza search and print id, title, duration, slug")
    args = parser.parse_args()
    if args.search is not None:
        return cmd_search(args.search)

    spec = json.loads(SOURCES.read_text())
    wav = ["-c:a", "pcm_s16le", "-ar", str(RATE)]
    ogg = ["-c:a", "libvorbis", "-q:a", "4", "-ar", str(RATE)]

    for entry in spec["sfx"]:
        if args.only and entry["name"] not in args.only:
            continue
        src = fetch(entry["soundza_id"], entry["slug"])
        chain = "silenceremove=start_periods=1:start_threshold=-50dB," + entry["filter"] + ",afade=t=in:d=0.003"
        ffmpeg(src, SFX_DIR / f"{entry['name']}.wav", chain, wav)
        print("sfx", entry["name"])

    for entry in spec["music"]:
        if args.only and entry["name"] not in args.only:
            continue
        dst = MUSIC_DIR / f"{entry['name']}.ogg"
        if entry.get("music_id"):
            src = fetch_music_wav(entry["music_id"], entry["name"])
        elif entry.get("soundza_id"):
            src = fetch(entry["soundza_id"], entry["slug"])
        else:
            raise SystemExit(f"music entry {entry['name']} needs music_id or soundza_id")
        ffmpeg(src, dst, entry["filter"], ogg)
        print("music", entry["name"])

    return 0


if __name__ == "__main__":
    sys.exit(main())