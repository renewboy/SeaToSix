"""Assemble the public static files next to the single-threaded Godot export."""
from pathlib import Path
from shutil import copy2, copytree
import argparse
import os
import subprocess

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "godot"
WEB = ROOT / "export/web"
SOUNDS = (
    "cover", "sea", "sea_light", "home", "harbour", "fan", "courtyard",
    "detail/channel", "detail/setting", "detail/sewn", "detail/lane",
    "detail/sparrows", "detail/cat", "detail/boil", "detail/horn",
    "detail/phone", "detail/pencil", "detail/steam",
    "bell", "gate", "billow", "paper", "fold", "water", "spoon",
    "detail/drain", "detail/hollow", "detail/hollow_air", "detail/landing", "detail/landing_air",
    "detail/banister", "detail/board_soft", "detail/iron_tap", "detail/chimes",
    "hand", "sticks", "toss", "awning", "call", "jump", "shell", "paper_edge",
    "detail/spray", "detail/pour", "detail/glass_tap", "detail/thread"
)


def copy_asset(src, dst):
    src, dst = Path(src), Path(dst)
    # Prefer the original cut when it is on this machine. Rebuilds without
    # the editing workspace use the self-contained 1080p web encode.
    if src == ROOT / "site/media/summer.mp4":
        master = ROOT / "export/trailer/把海送上六楼-宣传片-v7-1080p.mp4"
        if master.is_file():
            src = master
    if dst.exists() and (dst.stat().st_size, dst.stat().st_mtime_ns) == (
            src.stat().st_size, src.stat().st_mtime_ns):
        return dst
    # Existing requests may still be reading the previous byte range.
    staging = dst.with_name(dst.name + ".tmp")
    copy2(src, staging)
    staging.replace(dst)
    return dst


def assemble():
    WEB.mkdir(parents=True, exist_ok=True)
    source = ROOT / "site"
    copytree(source, WEB, copy_function=copy_asset, dirs_exist_ok=True,
             ignore=lambda directory, names: {"index.html"} if Path(directory) == source else set())
    target = WEB / "sound"
    target.mkdir(exist_ok=True)
    for stem in SOUNDS:
        src, = [p for p in (GAME / "sound").glob(stem + ".*") if p.suffix in {".mp3", ".wav"}]
        copy2(src, target / src.name)
    copy2(GAME / "GodotLicense.txt", WEB)
    copy2(GAME / "ui/LetterLicense.txt", WEB)
    # A UTF-8 signature also covers file:// and static hosts without a charset.
    credits = (GAME / "materials/Credits.txt").read_text(encoding="utf-8-sig")
    (WEB / "Credits.txt").write_text(credits, encoding="utf-8-sig")
    copy2(GAME / "ui/sea.svg", WEB)
    (WEB / "title").mkdir(exist_ok=True)
    for filename in ["sign.webp", "letters.webp", "ornaments.webp", "motion.gdshaderinc", "summer.meshdata"]:
        copy_asset(GAME / "ui/title" / filename, WEB / "title" / filename)
    for number in (2, 4, 6):
        src, = (ROOT / "design").glob(f"0{number}-*.png")
        dst = WEB / f"media/sketch-{number}.webp"
        if not dst.exists() or src.stat().st_mtime > dst.stat().st_mtime:
            subprocess.run(["cwebp", "-quiet", "-q", "91", src, "-o", dst], check=True)


def entry_page():
    # Switch the entry page last, after both sides of the browser bridge are ready.
    page = (ROOT / "site/index.html").read_text()
    for name in ("summer.css", "atelier/atelier.css", "summer.js", "progress.js", "media/summer.mp4", "Credits.txt"):
        stamp = (WEB / name).stat().st_mtime_ns
        page = page.replace(f'="./{name}"', f'="./{name}?v={stamp}"')
    temp = WEB / "index.html.tmp"
    temp.write_text(page)
    temp.replace(WEB / "index.html")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--site-only", action="store_true", help="reuse play.html and its existing runtime")
    args = parser.parse_args()
    assemble()
    if not args.site_only:
        godot = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
        subprocess.run([godot, "--headless", "--path", GAME, "--export-release", "Web"], check=True)
    entry_page()
