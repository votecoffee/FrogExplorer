"""Installer boundary checks use synthetic tiny assets, never private models."""
import hashlib
import importlib.util
import io
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch
import zipfile

SCRIPTS=Path(__file__).resolve().parents[1]/"scripts"
sys.path.insert(0,str(SCRIPTS))
from manage_assets import import_assets,safe_path
import bootstrap
from bootstrap import unpack,platform_key
from build_ros_windows import link_game, stage_game
import build_windows_portable as portable
from prepare_windows_game import base_assets, cache_is_current


class AssetImportTests(unittest.TestCase):
    def setUp(self):
        self.temporary=tempfile.TemporaryDirectory();self.root=Path(self.temporary.name)
        self.source=self.root/"source/game";self.target=self.root/"checkout";self.target.mkdir()
        self.asset=self.source/"assets/frogs/example.glb";self.asset.parent.mkdir(parents=True);self.asset.write_bytes(b"synthetic-asset")
        self.manifest={"files":[{"path":"assets/frogs/example.glb","size":15,"sha256":hashlib.sha256(b"synthetic-asset").hexdigest()}]}

    def tearDown(self):self.temporary.cleanup()

    def test_import_accepts_project_root_and_is_repeatable(self):
        self.assertEqual(import_assets(self.target,self.source.parent,self.manifest),1)
        self.assertEqual(import_assets(self.target,self.source,self.manifest),1)
        self.assertEqual((self.target/"game/assets/frogs/example.glb").read_bytes(),b"synthetic-asset")
        self.assertEqual(json.loads((self.target/".local/assets.json").read_bytes())["files"],1)

    def test_preflight_failure_copies_no_files(self):
        self.manifest["files"].append({"path":"assets/worlds/missing.glb","size":1,"sha256":"bad"})
        with self.assertRaisesRegex(ValueError,"No assets were copied"):import_assets(self.target,self.source,self.manifest)
        self.assertFalse((self.target/"game").exists())

    def test_same_length_corruption_is_rejected(self):
        self.asset.write_bytes(b"corrupted-asset")
        with self.assertRaises(ValueError):import_assets(self.target,self.source,self.manifest)
        self.assertFalse((self.target/"game").exists())

    def test_existing_different_destination_is_preserved(self):
        destination=self.target/"game/assets/frogs/example.glb";destination.parent.mkdir(parents=True);destination.write_bytes(b"mine")
        with self.assertRaisesRegex(ValueError,"preserve"):import_assets(self.target,self.source,self.manifest)
        self.assertEqual(destination.read_bytes(),b"mine")

    def test_unsafe_manifest_paths_are_rejected(self):
        for relative in ["../outside","/outside","assets/frogs/../../../outside","assets\\frogs\\outside","C:/outside"]:
            with self.subTest(relative=relative),self.assertRaises(ValueError):safe_path(self.target,relative)

    def test_unexpected_asset_category_is_rejected(self):
        self.manifest["files"][0]["path"]="scripts/injected.py"
        with self.assertRaisesRegex(ValueError,"category"):import_assets(self.target,self.source,self.manifest)


class ArchiveTests(unittest.TestCase):
    def test_safe_archive_extracts(self):
        with tempfile.TemporaryDirectory() as directory:
            root=Path(directory);archive=root/"engine.zip"
            with zipfile.ZipFile(archive,"w") as output:output.writestr("engine",b"test")
            unpack(archive,root/"unpack")
            self.assertEqual((root/"unpack/engine").read_bytes(),b"test")

    def test_archive_escape_is_rejected_before_extraction(self):
        with tempfile.TemporaryDirectory() as directory:
            root=Path(directory);archive=root/"engine.zip"
            with zipfile.ZipFile(archive,"w") as output:
                output.writestr("valid",b"safe");output.writestr("../escape",b"bad")
            with self.assertRaises(ValueError):unpack(archive,root/"unpack")
            self.assertFalse((root/"unpack/valid").exists());self.assertFalse((root/"escape").exists())

    def test_portable_checksum_matches_completed_zip(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory)
            bundle = output / "FrogExplorer"
            bundle.mkdir()
            exe = bundle / "FrogExplorer.exe"
            exe.write_bytes(b"synthetic Windows executable")
            archive_path = output / "FrogExplorer-windows-x64.zip"
            checksum_path = archive_path.with_suffix(".zip.sha256")

            portable.write_release_archive(bundle, archive_path, checksum_path)

            with zipfile.ZipFile(archive_path) as archive:
                self.assertIsNone(archive.testzip())
                self.assertEqual(archive.read("FrogExplorer/FrogExplorer.exe"), exe.read_bytes())
            digest = hashlib.sha256(archive_path.read_bytes()).hexdigest()
            self.assertEqual(checksum_path.read_bytes(), f"{digest}  {archive_path.name}\n".encode("ascii"))

    def test_packaging_failure_removes_new_zip_and_preserves_existing_checksum(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory)
            bundle = output / "FrogExplorer"
            bundle.mkdir()
            (bundle / "FrogExplorer.exe").write_bytes(b"synthetic Windows executable")
            archive_path = output / "FrogExplorer-windows-x64.zip"
            checksum_path = archive_path.with_suffix(".zip.sha256")
            checksum_path.write_bytes(b"existing checksum")

            with self.assertRaises(FileExistsError):
                portable.write_release_archive(bundle, archive_path, checksum_path)

            self.assertFalse(archive_path.exists())
            self.assertEqual(checksum_path.read_bytes(), b"existing checksum")


class PortableInputTests(unittest.TestCase):
    @staticmethod
    def windows_binary(machine):
        return b"MZ" + bytes(58) + b"\x40\0\0\0PE\0\0" + machine.to_bytes(2, "little")

    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        self.python_zip = self.root / "python.zip"
        self.output = self.root / "release"
        template = self.root / "template.exe"
        template.write_bytes(self.windows_binary(0x8664))
        license_file = self.root / "license.txt"
        license_file.write_bytes(b"synthetic license")
        self.argv = [
            "build_windows_portable.py", "--godot", str(template), "--template", str(template),
            "--python-zip", str(self.python_zip), "--godot-license", str(license_file),
            "--godot-copyright", str(license_file), "--output", str(self.output),
        ]

    def write_python_bundle(self, machine):
        binary = self.windows_binary(machine)
        with zipfile.ZipFile(self.python_zip, "w") as archive:
            for name in ("python.exe", "python3.dll", "python313.dll"):
                archive.writestr(name, binary)
            archive.writestr("python313.zip", b"synthetic standard library")
            archive.writestr("python313._pth", b"python313.zip\n")
            archive.writestr("LICENSE.txt", b"synthetic license")

    def test_embedded_x64_python_is_accepted_without_extracting(self):
        self.write_python_bundle(0x8664)
        portable.validate_python_bundle(self.python_zip, self.output)
        self.assertFalse(self.output.exists())

    def test_invalid_python_is_rejected_before_export(self):
        self.write_python_bundle(0x14C)
        x86_zip = self.python_zip.read_bytes()
        self.write_python_bundle(0x8664)
        damaged_zip = self.python_zip.read_bytes().replace(b"synthetic license", b"synthetic LICENSE")
        with zipfile.ZipFile(self.python_zip, "w") as archive:
            archive.writestr("python313.zip", b"synthetic standard library")
        incomplete_zip = self.python_zip.read_bytes()
        for payload, message in (
            (x86_zip, "python.exe must be a Windows x64 binary"),
            (damaged_zip, "Python ZIP is corrupt at LICENSE.txt"),
            (incomplete_zip, "Python ZIP is missing a nonempty python.exe"),
        ):
            with (
                self.subTest(message=message),
                patch.object(sys, "argv", self.argv),
                patch("sys.stderr", new_callable=io.StringIO) as stderr,
                patch.object(portable, "run_engine") as export,
                patch.object(portable, "verify_runtime") as verify_assets,
            ):
                self.python_zip.write_bytes(payload)
                with self.assertRaises(SystemExit) as caught:
                    portable.main()
                self.assertEqual(caught.exception.code, 2)
                self.assertIn(message, stderr.getvalue())
                self.assertFalse(self.output.exists())
                export.assert_not_called()
                verify_assets.assert_not_called()

    def test_failed_export_cleans_staging_and_can_retry_in_place(self):
        self.write_python_bundle(0x8664)
        checkout = self.root / "checkout"
        game = checkout / "game"
        activity = game / "scripts" / "activities"
        activity.mkdir(parents=True)
        (activity / "garden_python.py").write_bytes(b"# fixture\n")
        (checkout / "docs").mkdir()
        for name in ("LICENSE", "ASSET_CREDITS.md", "docs/WINDOWS_PORTABLE.md"):
            (checkout / name).write_bytes(b"fixture\n")

        errors = iter((1, 0))

        def export(command, log):
            result = next(errors)
            exe = Path(command[-1])
            exe.write_bytes(b"synthetic executable")
            log.write_bytes(b"failed export\n" if result else b"successful export\n")
            if not result:
                exe.with_suffix(".pck").write_bytes(b"synthetic game")
            return result

        with (
            patch.object(sys, "argv", self.argv),
            patch.object(portable, "ROOT", checkout),
            patch.object(portable.subprocess, "check_output", return_value=b""),
            patch.object(portable, "verify_runtime", return_value={}),
            patch.object(portable, "run_engine", side_effect=export),
            patch("builtins.print"),
        ):
            with self.assertRaisesRegex(SystemExit, "Godot export failed"):
                portable.main()
            self.assertEqual([path.name for path in self.output.iterdir()], ["export.log"])
            self.assertEqual((self.output / "export.log").read_bytes(), b"failed export\n")
            self.assertFalse((game / "export_presets.cfg").exists())

            portable.main()

        archive_path = self.output / "FrogExplorer-windows-x64.zip"
        self.assertEqual(
            {path.name for path in self.output.iterdir()},
            {"export.log", archive_path.name, f"{archive_path.name}.sha256"},
        )
        self.assertFalse((game / "export_presets.cfg").exists())
        with zipfile.ZipFile(archive_path) as archive:
            self.assertEqual(archive.read("FrogExplorer/FrogExplorer.pck"), b"synthetic game")
            self.assertEqual(archive.read("FrogExplorer/runtime/garden_python.py"), b"# fixture\n")

    @unittest.skipUnless(os.name == "nt", "requires Windows build-test mode")
    def test_portable_smoke_failure_leaves_no_release_archive(self):
        self.write_python_bundle(0x8664)
        with (
            patch.object(sys, "argv", [*self.argv, "--test"]),
            patch.object(portable, "ROOT", self.root),
            patch.object(portable.subprocess, "check_output", return_value=b""),
            patch.object(portable, "verify_runtime", return_value={}),
            patch.object(portable, "build_bundle"),
            patch.object(portable, "verify_bundle", side_effect=SystemExit("simulated smoke failure")),
            patch.object(portable, "write_release_archive") as archive,
            patch("builtins.print"),
        ):
            with self.assertRaisesRegex(SystemExit, "simulated smoke failure"):
                portable.main()
        archive.assert_not_called()
        self.assertEqual(list(self.output.iterdir()), [])

    def test_portable_check_requires_fresh_engine_output(self):
        log = self.root / "portable-travel.log"
        log.write_bytes(b"Godot Engine v4.7.2\nTRAVEL_ARRIVED helsinki_senate_square epoch=1\n")
        with patch.object(portable.subprocess, "run", return_value=subprocess.CompletedProcess([], 0, b"", b"")):
            with self.assertRaisesRegex(SystemExit, "Portable check failed"):
                portable.run_portable_check(self.root / "FrogExplorer.exe", log, self.root, {}, ())
        self.assertEqual(log.read_bytes(), b"")


class WorkspaceSettingsTests(unittest.TestCase):
    def test_configured_ros_workspace_survives_a_later_install(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory) / "checkout"
            root.mkdir()
            workspace = Path(directory) / "external workspace"
            engine = root / "godot"
            command = ["bootstrap.py", "--godot", str(engine)]
            prefix = root / "lyrical"
            prefix.mkdir()
            windows = sys.platform == "win32"
            (prefix / ("local_setup.ps1" if windows else "setup.bash")).touch()
            with (
                patch.object(bootstrap, "ROOT", root),
                patch.object(bootstrap, "logged") as logged,
                patch.object(bootstrap, "validate_engine", return_value="4.7"),
                patch("builtins.print"),
            ):
                with patch.object(
                    sys, "argv", [*command, "--ros-prefix", str(prefix), "--ros-workspace", str(workspace)]
                ):
                    bootstrap.main()
                with patch.object(sys, "argv", [*command, "--build-ros", "--test"]):
                    bootstrap.main()
            build_command = next(
                call.args[0] for call in logged.call_args_list if call.args[1].name == "build.log"
            )
            if windows:
                self.assertEqual(build_command[-3:], ["-RosWorkspace", str(workspace.resolve()), "-Test"])
            settings = json.loads((root / ".local/settings.json").read_bytes())
            self.assertEqual(settings["ros_workspace"], str(workspace.resolve()))

    @unittest.skipUnless(sys.platform == "win32", "requires Windows PowerShell")
    def test_direct_build_defaults_to_checkout_and_accepts_workspace_override(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory).resolve() / "checkout"
            scripts = root / "scripts"
            scripts.mkdir(parents=True)
            for name in ("build_windows.ps1", "project_paths.ps1"):
                (scripts / name).write_bytes((SCRIPTS / name).read_bytes())

            # Keep the real PowerShell path resolution and record the Python
            # entrypoint arguments without requiring a ROS underlay.
            executable = sys.executable.replace("'", "''")
            (scripts / "environment.ps1").write_bytes(
                ("param([int]$DomainId,[string]$RosPrefix)\n"
                 '. "$PSScriptRoot\\project_paths.ps1"\n'
                 f"$RosPython='{executable}'\n").encode("utf-8")
            )
            (scripts / "build_ros_windows.py").write_bytes(
                b"import json, sys\nprint(json.dumps(sys.argv[1:]))\n"
            )

            settings = root / ".local/settings.json"
            settings.parent.mkdir()
            original = json.dumps({"ros_workspace": str(root / "saved workspace")}).encode("utf-8")
            settings.write_bytes(original)
            command = [
                "powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
                "-File", str(scripts / "build_windows.ps1"), "-Test",
            ]
            external = root.parent / "external workspace"
            for options, expected in (
                ([], root / "ros2_ws"),
                (["-RosWorkspace", str(external)], external),
                (["-RosWorkspace", "local output"], root / "local output"),
            ):
                with self.subTest(options=options):
                    output = subprocess.run(
                        [*command, *options], cwd=directory, capture_output=True, text=True, check=True,
                    )
                    self.assertEqual(json.loads(output.stdout.splitlines()[-1]), [str(expected), "--test"])

            self.assertEqual(settings.read_bytes(), original)


class WindowsLaunchImportTests(unittest.TestCase):
    def test_woodland_textures_are_checked_by_the_warm_launcher(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "assets.json").write_text('{"files":[]}', encoding="utf-8")
            game = root / "game"
            texture = game / "assets/woodland/stone_rounded.png"
            texture.parent.mkdir(parents=True)
            texture.write_bytes(b"synthetic PNG")
            texture.with_suffix(".png.import").touch()
            with patch("prepare_windows_game.ROOT", root), patch("prepare_windows_game.MANIFEST", "assets.json"):
                self.assertEqual(base_assets(game), [texture])

    def test_echo_valley_audio_is_checked_by_the_warm_launcher(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "assets.json").write_text('{"files":[]}', encoding="utf-8")
            game = root / "game"
            word = game / "assets/audio/echo_valley/cat.wav"
            word.parent.mkdir(parents=True)
            word.write_bytes(b"synthetic WAV")
            with patch("prepare_windows_game.ROOT", root), patch("prepare_windows_game.MANIFEST", "assets.json"):
                self.assertEqual(base_assets(game), [word])

    def test_warm_base_imports_are_reused_until_an_input_or_output_changes(self):
        with tempfile.TemporaryDirectory() as directory:
            game = Path(directory)
            engine = game / "godot.exe"
            project = game / "project.godot"
            asset = game / "frog.glb"
            sidecar = game / "frog.glb.import"
            output = game / ".godot/imported/frog.scn"
            uid = game / ".godot/uid_cache.bin"
            classes = game / ".godot/global_script_class_cache.cfg"
            scan = game / ".godot/editor/filesystem_cache10"
            files = {
                engine: "engine", project: "project", asset: "model", output: "scene",
                sidecar: 'dest_files=["res://.godot/imported/frog.scn"]\n',
                uid: "uids", classes: "list=Array[Dictionary]([])", scan: "filesystem scan",
            }
            timestamp = 1_790_000_000
            for path, value in files.items():
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(value, encoding="utf-8")
                os.utime(path, (timestamp, timestamp))
            self.assertTrue(cache_is_current(engine, game, [asset]))
            for changed in (engine, project, asset, sidecar):
                with self.subTest(changed=changed.name):
                    os.utime(changed, (timestamp + 10, timestamp + 10))
                    self.assertFalse(cache_is_current(engine, game, [asset]))
                    os.utime(changed, (timestamp, timestamp))
            script = game / "scripts/player.gd"
            script.parent.mkdir()
            script.write_text("class_name FrogPlayer\nextends Node\n", encoding="utf-8")
            self.assertFalse(cache_is_current(engine, game, [asset]))
            classes.write_text(
                'list=Array[Dictionary]([{"class": &"FrogPlayer", "path": "res://scripts/player.gd"}])',
                encoding="utf-8",
            )
            self.assertTrue(cache_is_current(engine, game, [asset]))
            output.unlink()
            self.assertFalse(cache_is_current(engine, game, [asset]))


class WindowsStageTests(unittest.TestCase):
    @unittest.skipUnless(sys.platform == "win32", "requires Windows junctions")
    def test_stage_cleanup_leaves_the_game_source_intact(self):
        with tempfile.TemporaryDirectory() as directory:
            workspace = Path(directory)
            game = workspace / "source [with spaces]" / "game"
            game.mkdir(parents=True)
            asset = game / "source.glb"
            asset.write_bytes(b"original game asset")

            with tempfile.TemporaryDirectory(dir=workspace, prefix="staging area ") as stage_directory:
                stage = Path(stage_directory)
                if not link_game(game, stage):
                    self.skipTest("test volume does not support directory junctions")
                self.assertTrue((stage / "game/source.glb").samefile(asset))

            self.assertFalse(stage.exists())
            self.assertEqual(asset.read_bytes(), b"original game asset")

    def test_stage_copies_runtime_assets_when_a_junction_is_unavailable(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory) / "checkout"
            stage = Path(directory) / "stage"
            module = Path("ros2_ws/src/frog_explorer/frog_explorer/asset_files.py")
            files = {
                module: (SCRIPTS.parent / module).read_bytes(),
                Path("game/data/travel_places.json"): b'{"places":[]}',
                Path("game/assets/frogs/kept.glb"): b"runtime asset",
                Path("game/assets/worlds/unused.glb"): b"old cache",
            }
            for relative, contents in files.items():
                (root / relative).parent.mkdir(parents=True, exist_ok=True)
                (root / relative).write_bytes(contents)

            with patch("build_ros_windows.link_game", return_value=False), patch("builtins.print"):
                stage_game(root, stage)

            self.assertEqual((stage / "game/assets/frogs/kept.glb").read_bytes(), b"runtime asset")
            self.assertFalse((stage / "game/assets/worlds").exists())


if __name__=="__main__":unittest.main()
