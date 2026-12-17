#!/usr/bin/env python3
"""Builds assets/audio from tools/audio/sources.json.

Soundza sources download into tools/audio/.cache (gitignored) and run through one ffmpeg chain each so the set shares a
level, band and light bit-crush. The combat loop is synthesized here (in-house, no third-party audio) until a Soundza
music loop replaces it. Needs ffmpeg. The keyless Soundza sample sounds download without SOUNDZA_API_KEY; any other
Soundza id needs that key in the environment.

Usage: python3 tools/audio/build_audio.py [--only name ...]
"""
import argparse
import array
import json
import math
import os
import random
import subprocess
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / "tools" / "audio" / ".cache"
SFX_DIR = ROOT / "assets" / "audio" / "sfx"
MUSIC_DIR = ROOT / "assets" / "audio" / "music"
API = "https://api.soundza.com/v1"
RATE = 44100


def fetch(sound_id: str, slug: str) -> Path:
    CACHE.mkdir(parents=True, exist_ok=True)
    path = CACHE / f"soundza-{slug}.wav"
    if path.exists():
        return path
    req = urllib.request.Request(f"{API}/sounds/{sound_id}/file", headers={"User-Agent": "netrun-build-audio"})
    key = os.environ.get("SOUNDZA_API_KEY", "")
    if key:
        req.add_header("Authorization", f"Bearer {key}")
    with urllib.request.urlopen(req) as resp:
        path.write_bytes(resp.read())
    return path


def ffmpeg(src: Path, dst: Path, chain: str, codec: list[str]) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(src), "-af", chain, "-ac", "1" if dst.suffix == ".wav" else "2",
                    *codec, str(dst)], check=True)


def synth_combat_loop(path: Path) -> None:
    """Tense minimal synth loop: sub pulse, muted arp, offbeat hats and a low drone. Tails wrap so the loop is seamless."""
    bpm = 104
    bars = 8
    beat = 60.0 / bpm
    n = int(round(bars * 4 * beat * RATE))
    left = array.array("f", bytes(4 * n))
    right = array.array("f", bytes(4 * n))
    rng = random.Random(13)

    def add(start_s: float, dur_s: float, voice, gain: float, pan: float = 0.0) -> None:
        start = int(start_s * RATE)
        length = int(dur_s * RATE)
        lg = gain * math.cos((pan + 1) * math.pi / 4)
        rg = gain * math.sin((pan + 1) * math.pi / 4)
        for i in range(length):
            v = voice(i / RATE, dur_s)
            j = (start + i) % n
            left[j] += v * lg
            right[j] += v * rg

    def hz(midi: int) -> float:
        return 440.0 * 2 ** ((midi - 69) / 12)

    def bass(freq: float):
        def v(t: float, d: float) -> float:
            env = math.exp(-t * 9.0) * min(1.0, t * 400)
            cutoff = 1.0 + 3.0 * math.exp(-t * 18.0)
            s = 0.0
            for k in range(1, 6):
                s += math.sin(2 * math.pi * freq * k * t) / k * min(1.0, cutoff / k)
            return s * env
        return v

    def pluck(freq: float):
        def v(t: float, d: float) -> float:
            env = math.exp(-t * 14.0) * min(1.0, t * 600)
            sq = 1.0 if math.sin(2 * math.pi * freq * t) >= 0 else -1.0
            return (0.35 * sq + 0.65 * math.sin(2 * math.pi * freq * t)) * env
        return v

    def hat(t: float, d: float) -> float:
        return (rng.random() * 2 - 1) * math.exp(-t * 70.0)

    def kick(t: float, d: float) -> float:
        f = 48 + 90 * math.exp(-t * 30)
        return math.sin(2 * math.pi * f * t) * math.exp(-t * 12.0)

    def drone(freq: float):
        def v(t: float, d: float) -> float:
            fade = min(1.0, t / 1.5, (d - t) / 1.5)
            wob = 1 + 0.003 * math.sin(2 * math.pi * 0.25 * t)
            return (math.sin(2 * math.pi * freq * wob * t) + 0.4 * math.sin(2 * math.pi * freq * 1.5 * t)) * fade
        return v

    # A minor, a slow i - VI - VII - v walk in the bass.
    roots = [45, 45, 41, 41, 43, 43, 40, 40]
    arp = [0, 7, 12, 15, 12, 7, 3, 7]
    eighth = beat / 2
    sixteenth = beat / 4
    for bar in range(bars):
        root = roots[bar]
        t0 = bar * 4 * beat
        for e in range(8):
            add(t0 + e * eighth, eighth * 0.95, bass(hz(root - 12)), 0.32)
        for s in range(16):
            if s % 2 == 1 and rng.random() < 0.5:
                continue
            note = root + 12 + arp[s % len(arp)]
            add(t0 + s * sixteenth, sixteenth * 2.5, pluck(hz(note)), 0.07, pan=0.5 if s % 4 < 2 else -0.5)
        for b in range(4):
            add(t0 + b * beat + eighth, 0.05, hat, 0.06, pan=0.25)
            if b in (0, 2):
                add(t0 + b * beat, 0.3, kick, 0.38)
    add(0.0, n / RATE, drone(hz(33)), 0.05, pan=-0.2)

    peak = max(max(abs(x) for x in left), max(abs(x) for x in right)) or 1.0
    scale = 0.7 / peak
    pcm = array.array("h", bytes(4 * n))
    for i in range(n):
        pcm[2 * i] = int(max(-1.0, min(1.0, left[i] * scale)) * 32767)
        pcm[2 * i + 1] = int(max(-1.0, min(1.0, right[i] * scale)) * 32767)
    import wave
    tmp = CACHE / "combat_loop_raw.wav"
    CACHE.mkdir(parents=True, exist_ok=True)
    with wave.open(str(tmp), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    ffmpeg(tmp, path, "lowpass=f=8000,volume=-5dB", ["-c:a", "libvorbis", "-q:a", "4"])


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--only", nargs="*")
    args = parser.parse_args()
    spec = json.loads((ROOT / "tools" / "audio" / "sources.json").read_text())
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
        if entry.get("synth") == "combat_loop":
            synth_combat_loop(dst)
        else:
            ffmpeg(fetch(entry["soundza_id"], entry["slug"]), dst, entry["filter"], ogg)
        print("music", entry["name"])
    return 0


if __name__ == "__main__":
    sys.exit(main())
