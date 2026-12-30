"""Build the static Cybertris site with Godot's single-threaded Web template."""
import argparse
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory

import soundfile as sf

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
OUT = BUILD / "web"


def stage(project, template):
    # Work in a clean project so editor imports and desktop audio stay untouched.
    for pattern in ("project.godot", "*.tscn", "*.gd", "*.gd.uid", "tools/shell.html"):
        for src in ROOT.glob(pattern):
            dest = project / src.relative_to(ROOT)
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, dest)

    presets = (ROOT / "export_presets.cfg").read_text(encoding="utf8")
    if template:
        if not template.is_file():
            raise FileNotFoundError(template)
        desktop, web = presets.split("[preset.1.options]")
        web = web.replace('custom_template/release=""',
                          f'custom_template/release="{template.resolve().as_posix()}"', 1)
        presets = desktop + "[preset.1.options]" + web
    (project / "export_presets.cfg").write_text(presets, encoding="utf8")

    shutil.copytree(ROOT / "assets", project / "assets", ignore=shutil.ignore_patterns("*.ogg"))
    for src in (ROOT / "assets").rglob("*.ogg"):
        dest = project / src.relative_to(ROOT)
        with sf.SoundFile(src) as original, sf.SoundFile(
            dest, "w", original.samplerate, original.channels,
            format="OGG", subtype="VORBIS", compression_level=0.76,
        ) as encoded:
            for block in original.blocks(blocksize=4096, dtype="float32"):
                encoded.write(block)
        if sf.info(dest).frames != sf.info(src).frames:
            raise RuntimeError(f"Audio duration changed: {src.name}")


def verify(site):
    for name in ("index.html", "index.js", "index.wasm", "index.pck", "index.icon.png",
                 "index.audio.worklet.js", "index.audio.position.worklet.js", "Godot-Notices.txt"):
        if not (site / name).stat().st_size:
            raise RuntimeError(f"Empty deployment file: {name}")
    html = (site / "index.html").read_text(encoding="utf8")
    if "$GODOT_" in html or 'src="index.js"' not in html or "threads: false" not in html:
        raise RuntimeError("Expected the Cybertris single-threaded web shell")


def build(godot, template):
    BUILD.mkdir(exist_ok=True)
    (BUILD / ".gdignore").touch()
    with TemporaryDirectory(dir=BUILD) as temp:
        project = Path(temp) / "project"
        site = Path(temp) / "site"
        site.mkdir()
        stage(project, template)
        base = [godot, "--headless", "--path", str(project)]
        subprocess.run([*base, "--import"], check=True)
        subprocess.run([*base, "--export-release", "Web", str(site / "index.html")], check=True)
        subprocess.run([godot, "--headless", "--path", str(ROOT),
                        "--script", "tests/notices.gd"], check=True)
        shutil.copy2(BUILD / "Godot-Notices.txt", site)
        verify(site)
        if OUT.exists():
            shutil.rmtree(OUT)
        site.rename(OUT)
    print("Web build:", OUT)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--template", type=Path, help="Optional web_nothreads_release.zip")
    args = parser.parse_args()
    build(args.godot, args.template)
