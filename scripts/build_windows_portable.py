"""Build the portable Windows x64 download from a fresh FrogExplorer checkout."""
import argparse
from pathlib import Path
import shutil
import subprocess
from zipfile import ZipFile, ZIP_DEFLATED

from manage_assets import sha256
from runtime_assets import verify as verify_runtime
from wait_engine import run_engine


ROOT = Path(__file__).resolve().parents[1]
PRESET = '''[preset.0]
name="Windows Desktop"
platform="Windows Desktop"
runnable=true
custom_features="frog_portable"
export_filter="all_resources"
include_filter="*.json"
exclude_filter=""
script_export_mode=0

[preset.0.options]
custom_template/release="{template}"
debug/export_console_wrapper=0
binary_format/embed_pck=false
binary_format/architecture="x86_64"
application/modify_resources=false
codesign/enable=false
'''


def write_release_archive(bundle, archive_path, checksum_path):
    with ZipFile(archive_path, "x", compression=ZIP_DEFLATED, compresslevel=3) as archive:
        for path in sorted(bundle.rglob("*")):
            if path.is_file():
                archive.write(path, path.relative_to(bundle.parent))

    digest = sha256(archive_path)
    with checksum_path.open("x", encoding="ascii", newline="\n") as checksum:
        checksum.write(f"{digest}  {archive_path.name}\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for argument in ("godot", "template", "python-zip", "godot-license", "godot-copyright", "output"):
        parser.add_argument("--" + argument, required=True, type=Path)
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    archive_path = output / "FrogExplorer-windows-x64.zip"
    checksum_path = archive_path.with_suffix(".zip.sha256")
    bundle = output / "FrogExplorer"
    for path in (archive_path, checksum_path, bundle):
        if path.exists() or path.is_symlink():
            parser.error(f"Use an unused output directory. Already present: {path}")

    game = ROOT / "game"
    preset = game / "export_presets.cfg"
    tracked = subprocess.check_output(["git", "ls-files", "-z", "--", "game"], cwd=ROOT)
    tracked_paths = {ROOT / path.decode("utf-8") for path in tracked.split(b"\0") if path}
    extracted_prefixes = tuple(
        path.stem + "_" for path in tracked_paths if path.parent == game / "assets/frogs"
        and path.suffix == ".glb"
    )
    extra_assets = [
        path.relative_to(ROOT) for path in (game / "assets").rglob("*")
        if path.is_file() and path not in tracked_paths and path.suffix != ".import"
        and not (path.suffix == ".png" and path.parent == game / "assets/frogs"
                 and path.name.startswith(extracted_prefixes))
    ]
    if extra_assets:
        parser.error(f"Build from a fresh checkout without local assets ({extra_assets[0]})")
    print(f"Verified bundled runtime assets: {verify_runtime(ROOT)}", flush=True)
    bundle.mkdir()
    exe = bundle / "FrogExplorer.exe"
    engine = str(args.godot.resolve())
    with preset.open("x", encoding="utf-8", newline="\n") as stream:
        stream.write(PRESET.format(template=args.template.resolve().as_posix()))
    try:
        export_log = output / "export.log"
        if run_engine([engine, "--headless", "--path", str(game), "--export-release", "Windows Desktop", str(exe)], export_log):
            raise SystemExit(f"Godot export failed. See {export_log}")
    finally:
        preset.unlink()
    if not exe.is_file() or not exe.with_suffix(".pck").is_file():
        raise SystemExit("Godot did not produce both Windows release files.")

    runtime = bundle / "runtime"
    runtime.mkdir()
    with ZipFile(args.python_zip) as archive:
        archive.extractall(runtime)
    shutil.copy2(game / "scripts/activities/garden_python.py", runtime)
    shutil.copy2(ROOT / "LICENSE", bundle / "LICENSE.txt")
    shutil.copy2(ROOT / "ASSET_CREDITS.md", bundle)
    shutil.copy2(args.godot_license, bundle / "Godot-LICENSE.txt")
    shutil.copy2(args.godot_copyright, bundle / "Godot-COPYRIGHT.txt")
    shutil.copy2(ROOT / "docs/WINDOWS_PORTABLE.md", bundle / "START_HERE.md")
    write_release_archive(bundle, archive_path, checksum_path)
    print(archive_path)
    print(checksum_path)


if __name__ == "__main__":
    main()
