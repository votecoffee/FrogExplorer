"""Build the portable Windows x64 download from a fresh FrogExplorer checkout."""
import argparse
from contextlib import ExitStack
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
from tempfile import TemporaryDirectory
from zipfile import BadZipFile, ZipFile, ZIP_DEFLATED
from zlib import error as ZlibError

from bootstrap import unpack, validate_archive_paths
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


def require_windows_x64(stream, name):
    header = stream.read(64)
    if len(header) == 64 and header[:2] == b"MZ":
        pe_offset = int.from_bytes(header[60:64], "little")
        if pe_offset >= len(header):
            stream.seek(pe_offset)
            if stream.read(6) == b"PE\0\0\x64\x86":
                return
    raise ValueError(f"{name} must be a Windows x64 binary")


def validate_python_bundle(zip_path, destination):
    with ZipFile(zip_path) as archive:
        validate_archive_paths(archive, destination)
        files = {item.filename: item.file_size for item in archive.infolist() if not item.is_dir()}
        standard_libraries = [
            name.removesuffix(".zip") for name in files
            if (match := re.fullmatch(r"python3(\d+)\.zip", name)) and int(match[1]) >= 10
        ]
        if len(standard_libraries) != 1:
            raise ValueError("Python ZIP must contain one root-level Python 3.10+ standard library")

        version = standard_libraries[0]
        binaries = ("python.exe", "python3.dll", f"{version}.dll")
        for name in (*binaries, f"{version}.zip", f"{version}._pth", "LICENSE.txt"):
            if not files.get(name):
                raise ValueError(f"Python ZIP is missing a nonempty {name}")
        for name in binaries:
            with archive.open(name) as stream:
                require_windows_x64(stream, name)

        damaged = archive.testzip()
        if damaged is not None:
            raise ValueError(f"Python ZIP is corrupt at {damaged}")


def embedded_image_digests(model):
    """Identify the embedded PNG and JPEG payloads Godot may extract."""
    formats = {"image/png": ".png", "image/jpeg": ".jpg"}
    with model.open("rb") as stream:
        magic, version, _, size, kind = struct.unpack("<4sIII4s", stream.read(20))
        if (magic, version, kind) != (b"glTF", 2, b"JSON"):
            raise ValueError(f"Expected a glTF 2.0 binary: {model}")
        document = json.loads(stream.read(size))
        binary_header = stream.read(8)
        if not binary_header:
            return set()
        data_size, kind = struct.unpack("<I4s", binary_header)
        data_start = stream.tell()
        if kind != b"BIN\0":
            return set()

        digests = set()
        for image in document.get("images", []):
            extension = formats.get(image.get("mimeType"))
            if extension is None or "bufferView" not in image:
                continue
            view = document["bufferViews"][image["bufferView"]]
            offset = view.get("byteOffset", 0)
            length = view["byteLength"]
            if view.get("buffer", 0) != 0 or length <= 0 or offset < 0 or offset + length > data_size:
                raise ValueError(f"Embedded image is outside the GLB data: {model}")
            stream.seek(data_start + offset)
            payload = stream.read(length)
            if len(payload) != length:
                raise ValueError(f"Truncated embedded image: {model}")
            digests.add((extension, hashlib.sha256(payload).hexdigest()))
        return digests


def unexpected_assets(game, tracked_paths):
    model_folders = {game / "assets/frogs", game / "assets/woodland"}
    models = {
        path: embedded_image_digests(path) for path in tracked_paths
        if path.parent in model_folders and path.suffix == ".glb"
    }
    for path in (game / "assets").rglob("*"):
        if not path.is_file() or path in tracked_paths or path.suffix == ".import":
            continue
        candidates = [
            digests for model, digests in models.items()
            if model.parent == path.parent and path.name.startswith(model.stem + "_")
        ]
        if candidates and path.suffix in {".png", ".jpg"}:
            identity = (path.suffix, sha256(path))
            if any(identity in digests for digests in candidates):
                continue
        yield path


def write_release_archive(bundle, archive_path, checksum_path):
    with ExitStack() as rollback:
        with archive_path.open("xb") as stream:
            rollback.callback(archive_path.unlink, missing_ok=True)
            with ZipFile(stream, "w", compression=ZIP_DEFLATED, compresslevel=3) as archive:
                for path in sorted(bundle.rglob("*")):
                    if path.is_file():
                        archive.write(path, path.relative_to(bundle.parent))

        digest = sha256(archive_path)
        with checksum_path.open("x", encoding="ascii", newline="\n") as checksum:
            rollback.callback(checksum_path.unlink, missing_ok=True)
            checksum.write(f"{digest}  {archive_path.name}\n")
        rollback.pop_all()


def build_bundle(args, bundle, export_log):
    game = ROOT / "game"
    preset = game / "export_presets.cfg"
    exe = bundle / "FrogExplorer.exe"
    engine = str(args.godot.resolve())
    bundle.mkdir()

    preset_stream = preset.open("x", encoding="utf-8", newline="\n")
    try:
        with preset_stream:
            preset_stream.write(PRESET.format(template=args.template.resolve().as_posix()))
        command = [engine, "--headless", "--path", str(game), "--export-release", "Windows Desktop", str(exe)]
        if run_engine(command, export_log):
            raise SystemExit(f"Godot export failed. See {export_log}")
    finally:
        preset.unlink()
    if not exe.is_file() or not exe.with_suffix(".pck").is_file():
        raise SystemExit("Godot did not produce both Windows release files.")

    runtime = bundle / "runtime"
    runtime.mkdir()
    unpack(args.python_zip, runtime)
    shutil.copy2(game / "scripts/activities/garden_python.py", runtime)
    shutil.copy2(ROOT / "LICENSE", bundle / "LICENSE.txt")
    shutil.copy2(ROOT / "ASSET_CREDITS.md", bundle)
    shutil.copy2(args.godot_license, bundle / "Godot-LICENSE.txt")
    shutil.copy2(args.godot_copyright, bundle / "Godot-COPYRIGHT.txt")
    shutil.copy2(ROOT / "docs/WINDOWS_PORTABLE.md", bundle / "START_HERE.md")


def run_portable_check(exe, log, profile, environment, game_args):
    command = [
        str(exe), "--headless", "--log-file", str(log), "--max-fps", "120",
        "--", "--no-ros", "--test-session", *game_args,
    ]
    log.write_bytes(b"")
    try:
        result = subprocess.run(command, cwd=profile, env=environment, timeout=150, capture_output=True)
    except subprocess.TimeoutExpired as error:
        raise SystemExit(f"Portable check timed out. See {log}") from error
    except OSError as error:
        raise SystemExit(f"Could not launch the portable executable. {error}") from error

    output = log.read_text(encoding="utf-8", errors="replace")
    console = (result.stdout + result.stderr).decode("utf-8", errors="replace")
    logged = set(output.splitlines())
    additional = [line for line in console.splitlines() if line and line not in logged]
    if additional:
        output += "\n" + "\n".join(additional) + "\n"
        log.write_text(output, encoding="utf-8", newline="\n")
    errors = ("ERROR:", "Parse Error", "TRAVEL_FAILED")
    if result.returncode or "Godot Engine " not in output or any(token in output for token in errors):
        raise SystemExit(f"Portable check failed. See {log}")
    return output.splitlines()


def verify_bundle(bundle, output):
    exe = bundle.resolve() / "FrogExplorer.exe"
    travel_log = output.resolve() / "portable-helsinki.log"
    activity_log = output.resolve() / "portable-activities.log"
    with TemporaryDirectory(prefix="frogexplorer-test-", dir=output) as profile:
        environment = dict(os.environ)
        environment.pop("FROG_GARDEN_PYTHON", None)
        for variable in ("APPDATA", "LOCALAPPDATA", "TEMP", "TMP"):
            environment[variable] = profile
        lines = run_portable_check(
            exe, travel_log, profile, environment,
            ("--place=helsinki_senate_square", "--quit-frames=1200"),
        )
        if not any(line.startswith("TRAVEL_ARRIVED helsinki_senate_square epoch=") for line in lines):
            raise SystemExit(f"The portable game did not reach Helsinki. See {travel_log}")
        print("Packaged travel to Helsinki passed.", flush=True)
        lines = run_portable_check(exe, activity_log, profile, environment, ("--activity-smoke",))

    marker = "ACTIVITY_SMOKE "
    report_line = next((line.removeprefix(marker) for line in lines if line.startswith(marker)), "{}")
    try:
        report = json.loads(report_line)
    except json.JSONDecodeError as error:
        raise SystemExit(f"The activity report is unreadable. See {activity_log}") from error
    checks = report.get("checks") if isinstance(report, dict) else None
    if type(checks) is not int or checks <= 0 or report.get("failures") != []:
        raise SystemExit(f"Packaged activity checks did not pass. See {activity_log}")
    print(f"Passed {checks} packaged activity checks.", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for argument in ("godot", "template", "python-zip", "godot-license", "godot-copyright", "output"):
        parser.add_argument("--" + argument, required=True, type=Path)
    parser.add_argument("--test", action="store_true", help="Run headless checks of the exported game before zipping it")
    args = parser.parse_args()
    if args.test and os.name != "nt":
        parser.error("--test requires a Windows host to run the exported game.")
    output = args.output.resolve()
    archive_path = output / "FrogExplorer-windows-x64.zip"
    checksum_path = archive_path.with_suffix(".zip.sha256")
    staging = output / ".frogexplorer-build"

    for argument in ("godot", "template", "python_zip", "godot_license", "godot_copyright"):
        path = getattr(args, argument)
        if not path.is_file() or not path.stat().st_size:
            parser.error(f"--{argument.replace('_', '-')} requires a nonempty file. Given: {path}")

    try:
        with args.template.open("rb") as stream:
            require_windows_x64(stream, "Godot export template")
        validate_python_bundle(args.python_zip, staging / "runtime")
    except (BadZipFile, OSError, RuntimeError, ValueError, ZlibError) as error:
        parser.error(f"Invalid portable build input. {error}")

    game = ROOT / "game"
    tracked = subprocess.check_output(["git", "ls-files", "-z", "--", "game"], cwd=ROOT)
    tracked_paths = {ROOT / path.decode("utf-8") for path in tracked.split(b"\0") if path}
    try:
        extra_asset = next(unexpected_assets(game, tracked_paths), None)
    except (OSError, ValueError, struct.error) as error:
        parser.error(f"Could not verify imported model textures. {error}")
    if extra_asset is not None:
        parser.error(f"Build from a fresh checkout without local assets ({extra_asset.relative_to(ROOT)})")
    try:
        staging.mkdir(parents=True)
    except FileExistsError:
        parser.error(f"Build staging already exists. Choose another output directory: {staging}")
    try:
        for path in (archive_path, checksum_path):
            if path.exists() or path.is_symlink():
                parser.error(f"Use an output directory without release files. Already present: {path}")
        print(f"Verified bundled runtime assets: {verify_runtime(ROOT)}", flush=True)
        with TemporaryDirectory(dir=staging) as directory:
            bundle = Path(directory) / "FrogExplorer"
            build_bundle(args, bundle, output / "export.log")
            if args.test:
                verify_bundle(bundle, output)
            write_release_archive(bundle, archive_path, checksum_path)
    finally:
        staging.rmdir()
    print(archive_path)
    print(checksum_path)


if __name__ == "__main__":
    main()
