# Install FrogExplorer

[Project overview](../README.md) · [Controls and saves](PLAYING.md) · [Build and ROS reference](DEVELOPMENT.md)

## Windows x64 portable download

Extract the [Windows ZIP](https://github.com/votecoffee/FrogExplorer/releases/latest/download/FrogExplorer-windows-x64.zip) and run `FrogExplorer.exe` from the extracted folder. Keep the files together. The download includes Godot, Python for Lily Code Garden, six frogs and 16 base city and landmark packs. It is unsigned. Use the source setup below for ROS 2 or optional high-resolution city packs.

## Source installation prerequisites

- Windows x64, Linux x64, or Linux ARM64 with an OpenGL-capable graphics driver.
- [Python 3.10 or newer](https://www.python.org/downloads/) on `PATH` and [Git](https://git-scm.com/downloads).
- Internet access for the initial Godot download, or an existing Godot 4.7+ executable.
- Optional: a separately installed [ROS 2 Lyrical underlay](https://docs.ros.org/en/lyrical/Get-Started/Installation.html). The installer does not install ROS or modify system packages.

Windows is the tested platform. Linux/ARM64 scripts are provided; Linux and Raspberry Pi graphics/performance have not been qualified.

## Windows source install

```powershell
git clone https://github.com/votecoffee/FrogExplorer.git
cd FrogExplorer
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/install_windows.ps1 -Test
.\Start-FrogExplorer.cmd
```

The installer downloads **Godot 4.7.2** from its official GitHub release, verifies the pinned SHA-256, unpacks it under ignored `tools/`, imports the project, and optionally runs a headless gameplay check. Settings go in ignored `.local/settings.json`; logs and test reports go in ignored `state/`. No administrator rights, global Python packages or global execution-policy changes are required.

A fresh clone includes six animated frogs, all 16 city/landmark tile packs, synthesized audio, the authored vehicles and the woodland pond. The red-eyed tree frog has original authored geometry, textures, rig and 29 motion clips. Procedural starter frogs supply the 28 shared animation names if a model is absent.

To use an existing engine or install offline:

```powershell
.\scripts\install_windows.ps1 -GodotPath "C:\path\to\godot.exe" -SkipDownload -Test
```

## Included scenery and optional local assets

The repository includes **six animated frogs, the golden retriever and all 16 city and landmark tile packs**. The installer verifies their checksums and imports the Godot resources. The original red-eyed tree frog is MIT-licensed and includes a reproducible Blender builder. Other models and scenery retain their individual licenses, including noncommercial restrictions for some assets. See [asset credits](../ASSET_CREDITS.md).

Optional municipal packs add **4 x 4 km of Helsinki**, plus photographed **Lyon
and Strasbourg** samples about one kilometre square each. Prepare them using
the [city pack installation guide](CITY_PACKS.md). They use multiple source
detail levels and precise nearby collision. Large downloads and generated
meshes remain outside the base Git bundle.

To retain the earlier reference models and full-scene files for authoring, the importer accepts an existing project directory, its `game/` directory, or its `game/assets/` directory:

```powershell
.\scripts\install_windows.ps1 -AssetSource "D:\path\to\existing\FrogExplorer" -Test
```

It verifies every file against `config/assets.lock.json` before copying anything and preserves differing destination files. Existing third-party bundled files already match that reference set; additional original scenes, texture sources and the historical restricted model remain ignored. The red-eyed species selects the new `red_eye_original.glb`; importing the historical `red_eye.glb` does not replace it. Your originals remain intact. See [asset import and rebuild procedures](ASSETS.md) and [asset credits](../ASSET_CREDITS.md).

## Enable ROS 2 Lyrical on Windows

Install ROS separately using the [official Windows instructions](https://docs.ros.org/en/lyrical/Get-Started/Installation/Windows-Install-Binary.html), including the underlay's Python and colcon dependencies. Then configure that existing installation and build only this project's package:

```powershell
.\scripts\install_windows.ps1 -WithRos -RosPrefix "C:\path\to\lyrical" -BuildRos -Test
.\Start-FrogExplorer.cmd
```

The prefix must contain `local_setup.ps1`. The launcher recognizes the usual `.pixi/envs/default/python.exe` layout; pass `-RosPython "C:\path\to\ros-python.exe"` for another layout. ROS uses its own compatible Python, rather than assuming the installer's Python has `rclpy`.

The Windows build defaults to the checkout's `ros2_ws` directory. A checkout on C: keeps `build`, `install` and `log` on C:. After ROS is configured, the default launcher opens the game while the bridge starts in the background. The game connects when the bridge is ready and can be played standalone if ROS is unavailable. Use `-WithRos` to wait for the bridge before opening, or `-WithoutRos` to skip ROS startup. Bridge progress and errors are written to `state/bridge.log` and `state/bridge_errors.log`.

Pass `-RosWorkspace` to build into a separate workspace for one run. For example:

```powershell
.\scripts\build_windows.ps1 -RosWorkspace "J:\workspaces\FrogExplorer" -Test
```

To configure the launcher and future installer runs to use an external workspace, pass the same option to the installer:

```powershell
.\scripts\install_windows.ps1 -WithRos -RosPrefix "C:\path\to\lyrical" -RosWorkspace "J:\workspaces\FrogExplorer" -BuildRos -Test
.\Start-FrogExplorer.cmd
```

The installer saves the path in `.local/settings.json`. The launcher opens the installed game and starts ROS from the same installation when enabled. Direct calls to `build_windows.ps1` use the checkout's workspace unless you pass `-RosWorkspace`. Use `-Editor` to edit the checkout's game.

For Windows builds that cross drive letters, FrogExplorer stages the package source on the workspace drive. Colcon reads the game assets through a temporary directory junction and installs regular copies. When the workspace filesystem cannot create a junction, the build stages the selected runtime assets as copies.

ROS installs preserve and compare source asset timestamps at full precision, so edits within the same second can trigger an update. When a previous install rounded an asset timestamp, the build restores its precision after verifying that the file bytes match.

## Linux and Raspberry Pi

```bash
git clone https://github.com/votecoffee/FrogExplorer.git
cd FrogExplorer
bash scripts/install_linux.sh --test
bash scripts/run_linux.sh
```

The installer selects the pinned Linux x64 or ARM64 engine for the current machine. To import your assets, add `--asset-source /path/to/existing/FrogExplorer`. To use an existing engine, add `--godot /path/to/godot --skip-download`.

For ROS, first install a Lyrical underlay for your OS using the [official instructions](https://docs.ros.org/en/lyrical/Get-Started/Installation.html), then:

```bash
bash scripts/install_linux.sh --with-ros --ros-prefix /opt/ros/lyrical --build-ros --test
bash scripts/run_linux.sh --with-ros
# Explicit standalone play:
bash scripts/run_linux.sh --without-ros
```

Add `--ros-workspace /path/to/workspace` to the installer to build and run from a separate ROS workspace.

The pond is available on every supported platform. Real-world packs currently remain filtered out on Linux/Pi until qualified. The larger scans need performance work before claiming Pi suitability.

## Windows launcher

```powershell
.\Start-FrogExplorer.cmd
.\scripts\run_windows.ps1 -WithoutRos
.\scripts\run_windows.ps1 -WithRos
.\scripts\run_windows.ps1 -Editor
# Start in an included world pack:
.\scripts\run_windows.ps1 -Place helsinki_senate_square
```

The Windows launcher reuses the imported base game on subsequent starts. It
imports automatically when the base cache needs refreshing, then starts ROS
when configured. The [HD city packs](CITY_PACKS.md) load their source
photographs as scenery streams in. Use `.\Start-FrogExplorer.cmd -ImportAssets`
to rescan other custom assets. The console shows the current startup phase
and the log path under `state/`.
