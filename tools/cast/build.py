"""Rebuild the Godot cast meshes and their shared pigment map."""

import argparse
from pathlib import Path
import shutil
import subprocess
import tempfile

from geometry import humpback, minnow
from pigment import pigment

HERE = Path(__file__).resolve().parent


def build():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--godot", default="godot", help="Path to the Godot 4 executable"
    )
    parser.add_argument(
        "--output", type=Path, default=HERE.parents[1] / "godot" / "cast"
    )
    args = parser.parse_args()

    with tempfile.TemporaryDirectory() as temp:
        project = Path(temp)
        (project / "cast").mkdir()
        (project / "project.godot").write_text("config_version=5\n", encoding="utf-8")
        shutil.copyfile(HERE / "pack.gd", project / "pack.gd")
        humpback().write(project / "humpback.raw")
        minnow().write(project / "minnow.raw")
        pigment().tofile(project / "grain.raw")
        subprocess.run(
            [
                args.godot,
                "--headless",
                "--path",
                str(project),
                "--script",
                "res://pack.gd",
            ],
            check=True,
        )
        args.output.mkdir(exist_ok=True, parents=True)
        for asset in ("humpback.res", "minnow.res", "grain.res"):
            shutil.copyfile(project / "cast" / asset, args.output / asset)
            print(args.output / asset)


if __name__ == "__main__":
    build()
