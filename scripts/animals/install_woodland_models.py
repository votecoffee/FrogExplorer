"""Install the optional Woodland Pond models from their local Downloads files."""

import argparse
import hashlib
import json
import os
from pathlib import Path
from shutil import copyfileobj
from tempfile import NamedTemporaryFile


ROOT = Path(__file__).resolve().parents[2]
INDEX = ROOT / "config/woodland_models.lock.json"
TARGET = ROOT / "game/assets/local_woodland_models"


def digest(path):
    checksum = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            checksum.update(chunk)
    return checksum.hexdigest()


def stage(original, target, checksum):
    with NamedTemporaryFile(dir=TARGET, suffix=".tmp", delete=False) as output:
        temporary = Path(output.name)
    try:
        with original.open("rb") as stream, temporary.open("wb") as output:
            copyfileobj(stream, output)
        if digest(temporary) != checksum:
            raise ValueError(f"Source changed while staging: {original}")
        try:
            os.link(temporary, target)
        except FileExistsError:
            if digest(target) != checksum:
                raise ValueError(f"Destination already contains a different model: {target}") from None
            return False
        return True
    finally:
        temporary.unlink()


def install(source):
    models = json.loads(INDEX.read_text(encoding="utf-8"))
    plans = []
    for name, checksum in models.items():
        original = source / f"{name}.glb"
        target = TARGET / original.name
        has_original = original.is_file()
        if has_original and digest(original) != checksum:
            raise ValueError(f"Model differs from the reviewed download: {original}")
        if target.exists():
            if digest(target) != checksum:
                raise ValueError(f"Destination already contains a different model: {target}")
        elif has_original:
            plans.append((original, target, checksum))
    TARGET.mkdir(parents=True, exist_ok=True)
    installed = sum(stage(*plan) for plan in plans)
    available = sum((TARGET / f"{name}.glb").is_file() for name in models)
    print(f"{available}/{len(models)} optional models available, {installed} installed.")
    return 0 if available else 1


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, nargs="?", default=Path.home() / "Downloads")
    args = parser.parse_args()
    if not args.source.is_dir():
        parser.error(f"Source directory does not exist: {args.source}")
    try:
        return install(args.source)
    except (OSError, ValueError) as failure:
        parser.exit(1, f"{failure}\n")


if __name__ == "__main__":
    raise SystemExit(main())
