"""Turn the Dead Signal web zip into files for a private claude.ai artifact page.

The host caps each file at 32 MiB, so the engine is split in two and joined in the browser.
Run tools/itch_demo.py --dead-signal first; the result lands in export/artifact/.
"""
from pathlib import Path
import re
import shutil
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "export" / "artifact"
PART = 20 * 1024 * 1024

# Godot asks for index.wasm and index.pck; answer from the files the host accepts.
LOADER = """<script>
(function () {
	const parts = { "index.wasm": [%s], "index.pck": ["game.bin"] };
	const plain = window.fetch.bind(window);
	window.fetch = async function (input, init) {
		const name = String(input && input.url || input).split("?")[0].split("/").pop();
		if (!parts[name]) return plain(input, init);
		const buffers = [];
		for (const file of parts[name]) {
			const response = await plain(file);
			if (!response.ok) return response;
			buffers.push(await response.arrayBuffer());
		}
		const blob = new Blob(buffers);
		const type = name.endsWith(".wasm") ? "application/wasm" : "application/octet-stream";
		return new Response(blob, { status: 200, headers: { "Content-Type": type, "Content-Length": String(blob.size) } });
	};
})();
</script>
<div id="rotate">Turn your phone sideways to play.</div>
"""

STYLE = """#rotate { display: none; position: fixed; inset: 0; z-index: 5; background: black; color: white;
	font: 18px sans-serif; align-items: center; justify-content: center; text-align: center; }
@media (orientation: portrait) and (pointer: coarse) { #rotate { display: flex; } }
"""


def main():
    shutil.rmtree(OUT, ignore_errors=True)
    OUT.mkdir(parents=True)
    with ZipFile(ROOT / "export" / "DeadSignal-web.zip") as src:
        wasm = src.read("index.wasm")
        names = []
        for i in range(0, len(wasm), PART):
            names.append("engine%d.wasm" % len(names))
            (OUT / names[-1]).write_bytes(wasm[i:i + PART])
        (OUT / "game.bin").write_bytes(src.read("index.pck"))
        for name in ("index.js", "index.png", "index.audio.worklet.js", "index.audio.position.worklet.js"):
            (OUT / name).write_bytes(src.read(name))
        for name in src.namelist():
            if name.startswith("credits/"):
                # Flat names: one text file each, readable on the host.
                (OUT / name.replace("/", "-")).write_bytes(src.read(name))
        page = src.read("index.html").decode()
    page = page.replace("<title>NETRUN</title>",
        '<title>Dead Signal</title>\n'
        '\t\t<meta name="claude:search" content="Dead Signal, a playable game prototype: explore a network and '
        'breach its security with number cards, where POWER times REP times SYNC makes the score. '
        'Pixel art, played sideways on a phone or on a computer.">')
    page = re.sub(r"<link[^>]*(icon)[^>]*>\n?", "", page)
    page = page.replace("</style>", STYLE + "</style>")
    loader = LOADER % ", ".join('"%s"' % n for n in names)
    page = page.replace('<script src="index.js"></script>', loader + '\t\t<script src="index.js"></script>')
    assert "claude:search" in page and "engine0.wasm" in page
    (OUT / "index.html").write_text(page)
    for path in sorted(OUT.iterdir()):
        print("%10d  %s" % (path.stat().st_size, path.name))


if __name__ == "__main__":
    main()
