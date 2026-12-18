"""Build the browser demo in a staging directory without editor plugins."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
from zipfile import ZIP_DEFLATED, ZipFile

ROOT = Path(__file__).resolve().parents[1]
GODOT = os.environ.get("GODOT", "godot")


def build():
    destination = ROOT / "export" / "NETRUN-itch.zip"
    destination.parent.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory() as work:
        stage = Path(work) / "game"
        web = Path(work) / "web"
        web.mkdir()
        shutil.copytree(ROOT, stage, ignore=shutil.ignore_patterns(
            ".git", ".godot", "reports", "export", "credits.csv", "__pycache__"))
        project = stage / "project.godot"
        lines = project.read_text().splitlines()
        project.write_text("\n".join(
            "enabled=PackedStringArray()" if line.startswith("enabled=PackedStringArray(") else line
            for line in lines if not line.startswith("MCPRuntimeServer=")) + "\n")
        preset = stage / "export_presets.cfg"
        preset.write_text(preset.read_text().replace('exclude_filter="tests',
            'exclude_filter="addons/godot_mcp_toolkit/*, art_preview/*, tests', 1))
        # On a clean checkout the custom theme depends on unimported fonts and textures.
        settings = project.read_text()
        project.write_text("\n".join(line for line in settings.splitlines()
                                     if not line.startswith("theme/custom")) + "\n")
        editor = [GODOT, "--headless", "--path", str(stage)]
        subprocess.run(editor + ["--import"], check=True)
        project.write_text(settings)
        subprocess.run(editor + ["--export-release", "Web", str(web / "index.html")], check=True)
        for ext in ("html", "js", "pck", "wasm"):
            if not (web / ("index." + ext)).is_file():
                raise RuntimeError("Missing Web build component " + ext)
        with ZipFile(destination, "w", ZIP_DEFLATED) as out:
            for path in sorted(web.iterdir()):
                if path.is_file():
                    out.write(path, path.name)
            for family in ("fonts", "audio"):
                for path in (stage / "assets" / family).iterdir():
                    if path.suffix in {".md", ".txt"}:
                        out.write(path, "credits/" + family + "/" + path.name)
    print(destination)


if __name__ == "__main__":
    build()
