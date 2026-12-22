# Develop FrogExplorer

[Install from source](INSTALLATION.md) · [Asset tools](ASSETS.md) · [World tiling](TILING.md)

## ROS interface

After configuring ROS:

```powershell
. .\scripts\environment.ps1
. (Join-Path (Resolve-FrogRosWorkspace) 'install\local_setup.ps1')
ros2 launch frog_explorer explorer.launch.py
ros2 topic echo /frog_explorer/state
```

| Topic | Type | Meaning |
|---|---|---|
| `/frog_explorer/pose` | `geometry_msgs/PoseStamped` | Host Player 1 pose |
| `/tf` | `tf2_msgs/TFMessage` | Local `woodland` → `frog_base` transform |
| `/frog_explorer/state` | `std_msgs/String` | JSON state, water depth in meters, world/epoch, vehicles and player roster |
| `/frog_explorer/events` | `std_msgs/String` | Actions and transitions |
| `/frog_explorer/input/joy` | `sensor_msgs/Joy` | Native controller state |
| `/frog_explorer/cmd_vel` | `geometry_msgs/Twist` | Forward/left/up m/s; yaw rad/s |
| `/frog_explorer/action` | `std_msgs/String` | Actions include `jump`, `croak`, and `next_frog` to open the character picker |
| `/frog_explorer/size` | `std_msgs/Float32` | Absolute size multiplier |
| `/frog_explorer/travel` | `std_msgs/String` | Installed place ID, `random`, `home` or `cancel` |
| `/frog_explorer/cmd/joy` | `sensor_msgs/Joy` | Standardized external controller input |
| `/clock` | `rosgraph_msgs/Clock` | Game time |

```powershell
ros2 topic pub --once /frog_explorer/action std_msgs/msg/String "{data: jump}"
ros2 topic pub --rate 10 /frog_explorer/cmd_vel geometry_msgs/msg/Twist "{linear: {x: 0.4}}"
```

Velocity commands expire after 0.3 seconds without renewal. ROS domain defaults to **79**, with localhost discovery. Game/bridge UDP ports are **17776/17777**; run one bridge/game pair per port pair. The game remains usable without ROS.

The `woodland` frame is local to the current place. Travel changes `map_epoch`; reset accumulated trajectories when it changes. Axis conversion is ROS X = −Godot Z, ROS Y = −Godot X, ROS Z = Godot Y. No continuous Earth-fixed transform is published.

## Build and test

```powershell
python -m unittest discover -s tests -v
python scripts/repo_check.py
.\scripts\run_windows.ps1 -WithoutRos -Smoke
.\scripts\run_windows.ps1 -WithRos -Smoke
.\scripts\build_windows.ps1 -Test
```

The first three commands support the public installation. Building ROS requires its configured underlay. The bundled packs support the city/travel/tiling regressions; source-GLB comparisons and rebuilding scenery require the optional original reference files. Native scripts and world/vehicle exporters are in `scripts/`; world-data Python dependencies are pinned in `scripts/worlds/requirements.txt`. See [asset tooling](ASSETS.md).

### Windows release build

Build the portable Windows ZIP from a fresh checkout with
`python scripts/build_windows_portable.py --help`. Use the Godot editor and
Windows x64 release template from the same [upstream Godot release](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable),
its license and copyright notices, and the [Windows x64 Python embeddable package](https://www.python.org/downloads/release/python-31317/).
Choose an output directory without existing release files. The builder checks
the Windows x64 template and embedded Python ZIP before export, then writes both
`FrogExplorer-windows-x64.zip` and its `.zip.sha256` checksum file.
It keeps `export.log` and clears temporary staging on exit, so a failed export
can be retried in the same directory.
On Windows, pass `--test` to launch the exported game headlessly and verify
Helsinki travel and the activity suite, including Lily Code Garden with its
bundled Python. The builder writes the ZIP only after both checks pass and
keeps the `portable-*.log` files in the output directory.

### Movement regressions

The climbing suite checks 16 approach headings in all three cameras for each frog. It also checks tapered and leaning trunks, climb animation at different speeds and sizes, blocked strokes, complete orbits, jumps between trunks and from the branch tip to the next tree, branch landings, climb-down dismounts onto the branch, walk-on returns to the trunk, resize clearance at both ends of a trunk, and LAN pose interpolation. Run it against an imported game.

```powershell
python scripts/wait_engine.py --log state/climb.log -- tools/godot/Godot_v4.7.2-stable_win64.exe --headless --path game --script res://scripts/climb_smoke.gd -- --test-session --no-ros
```

The gait suite samples the six full frog models and checks cadence at three sizes and planted contacts while walking or standing through a size change, reverse playback, blocked movement and turns in place. It measures walking and standing toe contacts, checks the toads' three-foot support, and verifies jump timing, torso lift and landing after a long drop. Run it with the imported frog assets.

```powershell
python scripts/wait_engine.py --log state/gait.log -- tools/godot/Godot_v4.7.2-stable_win64.exe --headless --path game --fixed-fps 60 --script res://scripts/gait_smoke.gd -- --test-session --no-ros
```

The swim suite checks stroke timing for all six frogs, gliding, depth movement and buoyancy, scaled strafing, underwater obstructions, and LAN pose interpolation. It measures surface braking and water jumps at three sizes, checks the first-person camera horizon, and exercises real shoreline crossings, the fallen log, the boulder, wading on the shelf, and jumping from the water onto the rock ledge. It also checks independent fog in split-screen, the pond ambience bus, and swim behavior and depth reporting when the pond is moved above or below zero elevation.

```powershell
python scripts/wait_engine.py --log state/swim.log -- tools/godot/Godot_v4.7.2-stable_win64.exe --headless --path game --fixed-fps 60 --script res://scripts/swim_smoke.gd -- --test-session --no-ros
```

The public source has Windows headless and ROS checks. Physical controllers, rendered frame rate, Linux/Pi operation and separate physical LAN computers require native acceptance. Generated validation reports stay local; no automated GitHub Actions jobs consume build minutes.

## Repository layout

| Path | Contents |
|---|---|
| `game/` | Godot gameplay, starter geometry, six animated frogs and 16 runtime tile packs |
| `ros2_ws/src/frog_explorer/` | Custom ROS bridge, launch and package source |
| `scripts/` | Installers, launchers, exporters and validation tools |
| `config/` | Engine checksums, optional-asset identities and world recipes |
| `.local/`, `state/`, `tools/` | Ignored machine settings, reports and downloads |

## Contributing

Open an [issue](https://github.com/votecoffee/FrogExplorer/issues) or pull request with the problem, expected behavior and relevant local checks. Keep personal paths, credentials, raw captures, original downloads and generated workspaces outside Git. Runtime assets must match the reviewed inventory and retain their source credits. Keep native hardware validation separate from injected/headless results.
