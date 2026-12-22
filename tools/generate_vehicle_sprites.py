from __future__ import annotations

import os
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def find_godot() -> str:
    candidates = [
        os.environ.get("GODOT4", ""),
        os.environ.get("GODOT", ""),
        shutil.which("godot") or "",
        str(Path(os.environ.get("LOCALAPPDATA", "")) / "Microsoft" / "WinGet" / "Links" / "godot.exe"),
    ]
    for candidate in candidates:
        if candidate and Path(candidate).exists():
            return candidate
    raise SystemExit("Godot 4 executable not found; set GODOT4 or put godot on PATH")


def main() -> None:
    command = [find_godot(), "--path", str(ROOT), "--script", "res://tools/render_vehicle_sprites.gd"]
    subprocess.run(command, cwd=ROOT, check=True)


if __name__ == "__main__":
    main()
