# FrogExplorer

<img src="game/icon.svg" width="64" align="right" alt="FrogExplorer logo">

A Godot frog exploration game with an optional ROS 2 Lyrical bridge. Walk around a woodland pond, jump, catch flies, croak, climb trees, swim, grow or shrink, fly under a helium balloon, and drive a convertible.

**[Download FrogExplorer for Windows x64](https://github.com/votecoffee/FrogExplorer/releases/latest/download/FrogExplorer-windows-x64.zip)** · [Release notes and checksum](https://github.com/votecoffee/FrogExplorer/releases/latest)

![FrogExplorer on Windows showing a red-eyed tree frog on a lily pad in Woodland Pond](docs/images/frogexplorer-windows.jpg)

The ROS package is named `frog_explorer`. This repository contains its source, the Godot project, reviewed runtime assets, asset-building tools and installation scripts. ROS itself, downloaded tools, generated workspaces and original asset downloads live outside Git.

## Table of Contents

- [Install](#install)
- [Usage](#usage)
- [Controls](#controls)
- [World travel](#world-travel)
- [ROS interface](#ros-interface)
- [Development](#development)
- [Maintainers](#maintainers)
- [Contributing](#contributing)
- [License](#license)

## Install

### Windows x64 portable download

Extract the [Windows ZIP](https://github.com/votecoffee/FrogExplorer/releases/latest/download/FrogExplorer-windows-x64.zip) and run `FrogExplorer.exe` from the extracted folder. Keep the files together. The download includes Godot, Python for Lily Code Garden, six frogs and 16 base city and landmark packs. It is unsigned. Use the source setup below for ROS 2 or optional high-resolution city packs.

### Source installation prerequisites

- Windows x64, Linux x64, or Linux ARM64 with an OpenGL-capable graphics driver.
- [Python 3.10 or newer](https://www.python.org/downloads/) on `PATH` and [Git](https://git-scm.com/downloads).
- Internet access for the initial Godot download, or an existing Godot 4.7+ executable.
- Optional: a separately installed [ROS 2 Lyrical underlay](https://docs.ros.org/en/lyrical/Get-Started/Installation.html). The installer does not install ROS or modify system packages.

Windows is the tested platform. Linux/ARM64 scripts are provided; Linux and Raspberry Pi graphics/performance have not been qualified.

### Windows: first install

```powershell
git clone https://github.com/votecoffee/FrogExplorer.git
cd FrogExplorer
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/install_windows.ps1 -Test
.\Start-FrogExplorer.cmd
```

The installer downloads **Godot 4.7.2** from its official GitHub release, verifies the pinned SHA-256, unpacks it under ignored `tools/`, imports the project, and optionally runs a headless gameplay check. Settings go in ignored `.local/settings.json`; logs and test reports go in ignored `state/`. No administrator rights, global Python packages or global execution-policy changes are required.

A fresh clone includes six animated frogs, all 16 city/landmark tile packs, synthesized audio, the authored vehicles and the woodland pond. The red-eyed tree frog has original authored geometry, textures, rig and 28 motion clips. Procedural starter frogs supply all 28 animation names if a model is absent.

To use an existing engine or install offline:

```powershell
.\scripts\install_windows.ps1 -GodotPath "C:\path\to\godot.exe" -SkipDownload -Test
```

### Included scenery and optional local assets

The repository includes **six animated frogs, the golden retriever and all 16 city and landmark tile packs**. The installer verifies their checksums and imports the Godot resources. The original red-eyed tree frog is MIT-licensed and includes a reproducible Blender builder. Other models and scenery retain their individual licenses, including noncommercial restrictions for some assets. See [asset credits](ASSET_CREDITS.md).

Optional municipal packs add **4 x 4 km of Helsinki**, plus photographed **Lyon
and Strasbourg** samples about one kilometre square each. Prepare them using
the [city pack installation guide](docs/CITY_PACKS.md). They use multiple source
detail levels and precise nearby collision. Large downloads and generated
meshes remain outside the base Git bundle.

To retain the earlier reference models and full-scene files for authoring, the importer accepts an existing project directory, its `game/` directory, or its `game/assets/` directory:

```powershell
.\scripts\install_windows.ps1 -AssetSource "D:\path\to\existing\FrogExplorer" -Test
```

It verifies every file against `config/assets.lock.json` before copying anything and preserves differing destination files. Existing third-party bundled files already match that reference set; additional original scenes, texture sources and the historical restricted model remain ignored. The red-eyed species selects the new `red_eye_original.glb`; importing the historical `red_eye.glb` does not replace it. Your originals remain intact. See [asset import and rebuild procedures](docs/ASSETS.md) and [asset credits](ASSET_CREDITS.md).

### Enable ROS 2 Lyrical on Windows

Install ROS separately using the [official Windows instructions](https://docs.ros.org/en/lyrical/Get-Started/Installation/Windows-Install-Binary.html), including the underlay's Python and colcon dependencies. Then configure that existing installation and build only this project's package:

```powershell
.\scripts\install_windows.ps1 -WithRos -RosPrefix "C:\path\to\lyrical" -BuildRos -Test
.\Start-FrogExplorer.cmd
```

The prefix must contain `local_setup.ps1`. The launcher recognizes the usual `.pixi/envs/default/python.exe` layout; pass `-RosPython "C:\path\to\ros-python.exe"` for another layout. ROS uses its own compatible Python, rather than assuming the installer's Python has `rclpy`.

The Windows build defaults to the checkout's `ros2_ws` directory. A checkout on C: keeps `build`, `install` and `log` on C:. After ROS is configured, the default launcher opens the game while the bridge starts in the background. The game connects when the bridge is ready and can be played standalone if ROS is unavailable. Use `-WithRos` to wait for the bridge before opening, or `-WithoutRos` to skip ROS startup. Bridge progress and errors are written to `state/bridge.log` and `state/bridge_errors.log`.

Pass `-RosWorkspace` to build into a separate workspace for one run. For example:

```powershell
.\scripts\build_windows.ps1 -RosWorkspace "G:\workspaces\FrogExplorer" -Test
```

To configure the launcher and future installer runs to use an external workspace, pass the same option to the installer:

```powershell
.\scripts\install_windows.ps1 -WithRos -RosPrefix "C:\path\to\lyrical" -RosWorkspace "G:\workspaces\FrogExplorer" -BuildRos -Test
.\Start-FrogExplorer.cmd
```

The installer saves the path in `.local/settings.json`. The launcher opens the installed game and starts ROS from the same installation when enabled. Direct calls to `build_windows.ps1` use the checkout's workspace unless you pass `-RosWorkspace`. Use `-Editor` to edit the checkout's game.

For Windows builds that cross drive letters, FrogExplorer stages the package source on the workspace drive. Colcon reads the game assets through a temporary directory junction and installs regular copies. When the workspace filesystem cannot create a junction, the build stages the selected runtime assets as copies.

ROS installs preserve and compare source asset timestamps at full precision, so edits within the same second can trigger an update. When a previous install rounded an asset timestamp, the build restores its precision after verifying that the file bytes match.

### Linux and Raspberry Pi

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

## Usage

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
when configured. The [HD city packs](docs/CITY_PACKS.md) load their source
photographs as scenery streams in. Use `.\Start-FrogExplorer.cmd -ImportAssets`
to rescan other custom assets. If startup stops, the console reports the phase
and the log path under `state/`.

Use Logitech **F710 or F310 controllers in X mode**. Keep the controller's MODE light off for the normal stick/D-pad arrangement. Keyboard controls work alongside the gamepad. **F2** shows detected devices and axes.

Press **Start on each additional controller** to join up to four local frogs. Two players use left/right split screen; three or four use a grid. Each player owns their frog, size, camera and vehicle. Keyboard input belongs to Player 1.

**F4** opens LAN host/join controls for up to eight frogs across computers. Use the same Windows download on every computer, or match the source revision, Godot version and optional assets across source installations. The host's Player 1 chooses travel for the group. ENet uses UDP **24970** by default; allow that port on the host's local firewall when connecting from another computer. Asset files are not streamed to clients. LAN clients suspend their local ROS bridge ownership. Flies animate between host updates, and the host decides catches and respawns.

```powershell
.\scripts\run_windows.ps1 -HostLan
.\scripts\run_windows.ps1 -JoinLan 192.168.1.20:24970
```

Linux equivalents are `--host 24970` and `--join 192.168.1.20:24970`.

## Controls

Click the gold **Menu** button at the upper left, press **Esc**, or press
**Start** on your assigned controller. The button is also visible in split screen.
Choose **Travel** to browse places, open your **Favorites** or **Recent
destinations**, jump to the **Activities** filter, pick a random
destination, or return to Woodland Pond. **Back to Travel** returns to the
menu item you opened. The menu also opens **Players & saves**, **Characters**, and
**Rides & size**, and shows shortcuts beside the actions they trigger.

Click the minimap in the lower-right corner, press **U**, or choose
**Start → Current map**. Select a spot or landmark with the mouse, arrows, or
D-pad. The map marks the selected landing and shows its distance. Press
**Jump here**, **Enter**, or **A** to confirm. In local split screen, use your own
minimap. On LAN, the host can jump on the map.

In Woodland Pond, the overhead map shows color-coded habitats and pale gold
lines for signed trails. Select a habitat or landmark in the side legend to
preview its landing and read about its landscape, regional reference and wildlife.
On smaller windows, **Back to legend** returns to the habitat list. **Tab** or
the controller bumpers cycle the three wetland stops. The lower-right minimap
previews the same landscape and marks your position.

Press **O**, or choose **Start → Field Guide** on the controller. Switch
between **Nearby**, **All species**, and **With notes** with **Tab / LB**. Use **Left / Right**
on the keyboard or D-pad to select a species, **Up / Down** to scroll its
notes, and **Enter / A** to track a species found on the current map. The
guide closes and an arrow shows the direction and distance to the nearest
match. Reopen the guide to stop tracking. **Esc / B** closes the guide.

The guide includes scientific names, habitat notes, identification clues,
and real photographs. Compare bark, leaves, and reproductive structures on
plant cards, or tracks, scat, and markings on wildlife cards. The six
playable frogs and toads also have reference cards. You can add notes and
photos without rebuilding the game. See [adding Field Guide content](docs/WOODLAND_FIELD_GUIDE.md).

Nearby species names appear directly above the plant, animal, or insect for
about five seconds. Press **F6** to show them again. Set **Menu → More actions →
Species labels** to **Timed**, **Always show nearby**, or **Off**. The active
player slot remembers the setting. Double-click a plant or animal to open its
Field Guide entry, even with labels off.


Open the scrollable **Controls** popup from the menu or press **F1** while
exploring. Scroll with the arrow keys, D-pad, or mouse wheel. Page Up and
Page Down jump by a screen. Echo Valley shows the current trail's bindings
at the top of the guide.

| Gamepad | Keyboard | Action |
|---|---|---|
| Left stick / D-pad | WASD / arrows | Move; steer in behind/first-person views |
| Right stick left/right | J/L or Z/E | Strafe; move around a tree trunk |
| Right stick up/down | I/K or Page Up/Down | Swim depth; bird or balloon altitude |
| X | Space / X | Jump, take off or land as a bird, or exit a ride |
| Y | F / Y | Feed or try to catch a nearby fly |
| A | V | Croak as a frog or react as wildlife |
| B | G / B | Play a silly motion or wildlife gesture |
| Start → Field Guide | O | Browse or track plants, animals, and fungi |
| | F6 | Reveal nearby species names for five seconds |
| LB | Tab / Q | Open the character picker |
| RB | C | Overhead → behind → first person |
| LT / RT | + / - | Grow / shrink in size mode |
| L3 | F3 | Toggle size controls / ride controls |
| LT / RT in ride mode | 1 / 2 | Balloon or bird takeoff / convertible |
| — | 3 | Controlled vehicle landing / dismount |
| — | 0 | Attempt default 1× size |
| Back / Select | T | Random travel; cancel an in-progress trip |
| R3 | N | Places list and coverage map toggle |
| Start → Current map | U / Click minimap | Open the current map and jump to a spot |
| R3 → Players & saves | P | Choose a local player |
| A at an activity | F5 | Start or restart a race, or open the Garden or Echo Valley panel |
| Select Woodland pond | H | Return home |
| — | R | Recover at current arrival point |
| Start | Escape | Game menu; extra-controller Start joins |
| Menu → Controls | F1 | Scrollable keyboard and gamepad reference |
| — | F2 | Controller diagnostics and tile coverage map |
| — | F4 | LAN menu |
| — | M | Mute |

In menus, use the left stick/D-pad or arrows to select, **A / Enter** to activate and **B / Escape** to close.

**LB / Tab / Q** opens the character picker. Each player chooses their own
character. There are six frogs and toads and ten other bundled characters.
The [optional Woodland models](docs/ASSETS.md#install-optional-woodland-pond-wildlife-models)
add up to 63 more choices and upgrade the mallard and Canada goose in place.
The picker shows each animal's actions. See the
[playable-character checks](docs/PLAYABLE_WILDLIFE.md) for details.

| Animal | X / Space | A / V | Y / F | B / G |
| --- | --- | --- | --- | --- |
| Frogs and toads | Jump | Call | Catch a fly | Frog antics |
| Golden retriever | Bound | Bark | Sniff, take a biscuit, or drink at shore | Cycle play bow, sit, lie down, and scratch |
| Virginia opossum | Bound | Hiss | Sniff / eat berries | Cycle play dead, face grooming, and gathering leaf bedding |
| Painted turtle | Tuck on land / quick dive at the surface | Hiss and retract | Eat duckweed or pondweed | Bask on land / rest on the pond bed |
| Black-capped chickadee | Take off or land | Call | Peck at seeds | Cock head |
| Mallard | Take off or land | Quack | Nibble pondweed | Shake out feathers |
| Canada goose | Take off or land | Honk | Graze on grass | Stretch wings |
| Eastern gray squirrel | Bound | Kuk and quaa | Gnaw an acorn | Alternate tail flag and lookout |
| Eastern chipmunk | Bound | Chirp | Stow a seed | Alternate lookout and tail twitch |
| White-tailed deer (doe) | Leap | Snort and stamp | Browse leafy shoots | Raise the white tail and scan |
| Eastern cottontail | Leap | Thump the ground twice | Nibble clover | Turn the ears and listen |
| Other mammals | Bound | Call or contact sound | Forage | Species gesture |
| Other birds and flying insects | Take off or land | Call, drum or wing sound | Feed | Species gesture |
| Fish | Tail burst | Splash, plip or rasp | Feed | Fin or body gesture |
| Other invertebrates | Hop or brace | Chirp, tap or rustle | Feed | Species gesture |

In **Woodland Pond**, follow the distance and direction beside your animal's
food count. Look along the paths for dog biscuits, on the bank for berries,
acorns, seeds, cones, grubs, bark, nectar, leaf litter, scraps, grass, leafy shoots or clover, and
in the pond for duckweed, pondweed or aquatic larvae. Face the food
and press **F** or **Y** when the prompt appears. Stay within reach until
the bite lands. Each portion feeds one player and returns after 22 seconds.
Each animal keeps its own total when you switch characters during play.

The white-tailed doe walks on four independently planted hooves and shifts to
a diagonal trot as she picks up speed. The cottontail goes from low hops to
longer bounds. Use **X / Space** for a separate leap. Listen for hoof or paw
contacts on dry land.
Both paddle at the surface. Look for small clumps of clover and taller green
shoots on the bank. A bite lands partway through the feeding motion.

The golden retriever uses a bundled textured coat and articulated skeleton.
After a sustained trot it pants and gradually lowers its tail. After swimming
it shakes off when you stop on dry ground. During a longer pause it gathers
its rear paws and sits back on its haunches. It can bark while seated.
Move at any point during the sit to get back up. **B / G** cycles through the
play bow, sit, lie-down, and scratch. To scratch, the dog settles onto one
haunch, rakes the fur below its ear with a hind paw, and replants it before moving.
As it speeds up, the four-beat walk opens into a longer trot with diagonal
paws landing together. It takes a short finishing step when you stop mid-stride.
In the behind or first-person view, hold **S** or pull the left stick back
to back up slowly. The dog picks up its hind paws and takes short steps.
It can also jump and paddle at the water's surface. In deep water it keeps
treading when you release movement. Steer to lengthen the outside strokes.
The forepaws fold inward on recovery, and stronger strokes make a soft rush
of water.
Birds take off under their own power with **X / Space**, **1**, **LT** in ride
mode, or **Take off** in the **Rides & size** menu. Steer with the left stick or
movement keys and use the right stick up/down or **I / K** to change altitude.
Release the movement controls to glide. Press **X / Space** again for a
controlled landing. You can steer during the approach or use the jump or
takeoff control to resume flight. Each bird has its own flight speed,
acceleration, and wingbeat.

The mallard and Canada goose paddle at the surface. Hold the right stick
down or **K** to tip forward and dabble, then release to sit upright.

The painted turtle and Virginia opossum use the same [bundled textured
models](docs/ASSETS.md#rebuild-the-bundled-turtle-and-opossum) in the pond and as playable characters.

The painted turtle crawls on land and rows with all four feet in the pond.
Planted feet make soft taps on dry ground and small plips in the shallows.
In a tight turn it holds the inside feet steady. Release movement to glide.
It slowly looks around when you stop on land. Use the right stick or
**I / K** to dive and surface. On land, **X / Space** draws the head and feet
under the shell. **A / V** adds a short hiss. The turtle peeks out before
planting its feet and standing up. Move to shorten the pause. At the surface,
tap **X / Space** to dip the head, kick with both hind feet and glide under.
Press **B / G** on dry ground to bask. The turtle rests on its shell,
stretches its hind legs and relaxes its neck between slow looks. It stays
settled until you move or press **B / G** again. Listen for the hind claws
touching down as it brings its feet back under the shell. On the east side
of Woodland Pond, swim into the low end of the basking stone and crawl
onto its exposed top. Press **B / G** there to bask.
Dive near the pond bed and press **B / G** to settle on the lower shell.
Move, ascend, or press **B / G** again to swim away.
Press **Y / F** to snap at floating duckweed while swimming or wading.
Dive to the tops of the rooted pondweed shoots and face a leaf. Press
**Y / F** to hold depth briefly, clip the leaf, and swallow.
The Virginia opossum walks, jumps, climbs trunks and paddles at the surface.
The tail sweeps beneath the surface as the front paws make soft water sounds.
On a trunk it alternates its grips and curls its tail around the side.
When you stop, it braces all four paws against the bark. Tap down for a short
backward step. Hold down and it turns to descend headfirst if there is room.
Hold up to turn back toward the canopy. Near the ground or on a narrow trunk
it backs down instead. On a slow walk, the hind paws land just behind and to
the side of the forepaws' tracks. Listen for soft ground rustles and small
splashes in the shallows. At rest the opossum sniffs and pauses to listen.
Press **A / V** to gape and hiss. Use **Y / F** to eat a nearby berry or sniff
the ground for food. Move to end the search. Press **B / G** to play dead
on land. It curls onto one side and slowly uncurls. Move to get up early.
On the third **B / G** gesture, it gathers leaves and passes them under
its body into a loop of its tail. Walk once the paws are back down, then
press **B / G** to set the leaves down.
The muskrat can also dive and surface with the right stick or **I / K**.
Its hind feet alternate through each stroke while the forepaws tuck.
Release movement to glide, or steer up a shallow bank to resume walking.

On land, hold a movement key or the D-pad to reach full crawl speed in about 0.8 seconds. A partial stick deflection ramps toward a slower speed. Releasing movement brakes the frog to rest. The walk animation follows how far the frog moves, reverses when backing up, and returns to idle when a wall blocks movement.

In the behind and first-person views, steer left or right while standing still to take small steps in place. A light stick deflection steps more slowly. Add forward or backward input to steer while walking.

All six frogs plant their feet between steps, including when backing up on gentle slopes. The toads place one foot at a time and keep three feet planted during steady walking.

All six frogs settle their feet when they stop and hold that stance during idle.

Ground jumps start with a brief crouch. The pose follows takeoff, ascent and descent, then recovers when the frog touches down. Jumping off a tree pushes outward. In deep water, press X or Space to swim up and jump at the surface. You can steer while rising, and a second press cancels the pending jump. At the surface, the jump is immediate.

Walk into a trunk and keep holding your approach direction to climb in any camera view. The right stick or J/L circles the trunk while you climb. Release movement or change direction to use up/down for ascent and descent and either horizontal input for circling. The climb animation follows the distance the frog moves, reverses on descent, and holds when the frog stops or hits an obstacle. The body and first-person camera ease into and out of the climb pose. X/Space turns the frog outward and jumps away. Circle to the side facing another trunk and jump while holding movement toward it to catch the bark and keep climbing. Try the close pair of trees on the north side of Woodland Pond.

You start on the bank of the isolated Vernal Pond. Open the map with **U** to
find it near the center. Lake Ontario runs along the top edge. Follow the
signed paths to the wetland loop, Woodland Lake, the Oak Opening, or the
Adirondack mountain lake and fire tower in the northeast.

At Woodland Pond, watch for green darners over the sedge, painted turtles
swimming in the shallows or basking on the bank, black-capped chickadees
above the water, and an eastern gray squirrel bounding along the shoreline.
Chickadees rest on low branches, darners hang from reeds between flights,
and the squirrel sniffs out a shore acorn, lifts it in both paws and eats
it a bite at a time. Watch for cottontails nibbling clover and deer browsing
leafy shoots. The plants get shorter as they eat and grow back after they
move on. Give them some space or they will stop and watch you.
The gray squirrel and eastern chipmunks use [bundled textured models](docs/ASSETS.md#rebuild-the-bundled-squirrel-and-chipmunk).
Listen for a pair of chirps when a chipmunk drops to all fours and darts into cover.
Approach slowly to watch the wildlife. A frog that gets too close sends turtles
underwater and prompts perched chickadees and darners to take flight early.
Give the basking turtle some room and it will climb back onto its stone.
Shrub thickets, fallen leaves, and a deeper tree line surround the clearing. Spatial recordings
of birds, frogs, and crickets play from different parts of the pond and become
muffled underwater. [Recording credits](ASSET_CREDITS.md#woodland-pond-recordings)

Woodland Pond can use [optional textured wildlife models](docs/ASSETS.md#install-optional-woodland-pond-wildlife-models) from a local download folder.

The shallow shelves show gravel on the pond bed. The water darkens toward
the center and picks up soft woodland reflections when viewed from the bank.
Grass and leaf litter give way to damp soil at the shore, with patches of
moss around tree roots.
The climbable trunks have ridged bark, and the south-bank log shows growth
rings at both ends.

The woodland extends 420 × 420 m. Follow the signs from the starting pond to
the Great Oak and Woodland Lake. Climb the oak's thick trunk and step
onto its lower branch. The lake is roughly 58 × 48 m and reaches about 7 m deep.
Watch for a white-tailed doe and an antlered buck browsing along the trail.
Eastern cottontails hop at the edge of the brush. The [deer and rabbits](docs/ASSETS.md#rebuild-the-bundled-deer-and-rabbit)
use textured, jointed models. Belted kingfishers perch above the starting
pond and the larger lake, then plunge into the water.
Ducks and geese paddle on the surface, fish swim below it, and crawdads walk
along the shallower bed. Mist drifts over the north shore, and large boulders
line several banks.
Look up through the canopy for sunlit cumulus clouds and high cirrus wisps.
The same sky colors the distance haze and appears in reflections on the lake.
When you get close to a plant, animal, or fungus, its name appears near the
bottom center for three seconds. Step away and approach again to see the name
again. In split screen, each player gets their own notices.

Follow the worn dirt trail from the pond toward the lake. Slate and
sandstone chips lie in the tread, with leaf litter and low sedge along its
edges. Look for the rocky creek below the south side of the trail. It starts at a
hillside spring, where water trickles over shale into a pool edged by
marsh marigold and ferns. Follow the creek downhill through shallow cobble
riffles and clearer pools to the lake's west inlet.
Gravel gathers on low shelves inside the bends, with coarser stones at the
upstream ends and fine shingle along the wet edge. Foam rides the faster riffles,
splits around the larger stones, and curls behind them.
The [Woodland roadmap](docs/WOODLAND_ROADMAP.md) tracks scenery
work and describes how to install the optional hollow trunk.

In Woodland Pond, press **U** or open the minimap. Choose **Woodland Marsh**,
**Dense Reed Bed**, or **Maple Swamp** to select a landing. Use **Tab** on a
keyboard or **LB/RB** on a controller to select a wetland, then confirm with
**Jump here**, **Enter**, or **A**. The reed-bed stop lands on the trail overlooking the cattails.

On foot, follow the **Marsh & Maple Swamp** sign past the Great Oak. The spur
opens onto a freshwater marsh with a dense cattail and bulrush bed,
marsh marigolds, and black willows rooted in shallow water. Black chokeberry
thickets on the upper bank carry glossy leaves and clusters of dark fruit.
Swim across the open pool or follow the channel into the shaded swamp, where
red maples and willows grow on raised root mounds. Look for Jack-in-the-pulpit
on the damp soil between the trees and pale Allegheny vine flowers hanging
from branches on fallen logs.
Beyond the swamp, a sign points over the low rise to **Sphagnum Bog**.
Look for purple pitcher plants on the moss hummocks around its shallow pool.

Listen for the ducklike calls of wood frogs at Vernal Pond. Look for dark-masked
adults and clumps of eggs in the southeast shallows. Green frogs breed along
the western shore of Woodland Lake. Over ten minutes of play, a fresh clutch hatches
into tadpoles, develops hind legs and then front legs, and becomes froglets
that come ashore as their tails shrink. Adults remain by the banks, and
staggered clutches let you see several stages in one visit. The clutches keep
their age when you travel during the same session.

Great blue herons take deliberate steps along the shallows, stand still to
watch for prey, and leave a ripple when they strike. Get close and a heron will
plant both feet and lift its head to watch you. Move closer and it takes wing,
circling over the lake until its landing spot is clear. Muskrats swim along the lake's
reed beds. At the starting pond and along the trail, look for tiger swallowtails
above damp patches and spotted salamanders crawling among fallen leaves.
Water striders skate across both pools. Get too close and striders skip across
the surface, muskrats slap the water before diving, and salamanders hurry away
then wait for the frog to leave. [Wildlife references](ASSET_CREDITS.md#woodland-wildlife-references)

Woodland NPCs have named habitats and movement rules. Land animals stay on
dry footing, flying insects keep clearance above water, and fish and
water-surface animals stay over water. See the [habitat map and authoring
guide](docs/WOODLAND_HABITATS.md). Habitat names appear briefly at the top
as you enter. Listen for wind on the ridge, running water by the creek,
or waves on the Lake Ontario shore.

Open **Field Guide** with **O** or **Start → Field Guide**, then choose
**Scavenger hunt**. You can also press **H / Y** inside the guide. Each
round draws two plants, two insects, and two other animals present in
Woodland Pond. Get close to each target to check it off. Select a target
and press **Enter / A** to use its tracking arrow. The last find
triggers a burst of color and a chime. Your save slot keeps the checklist
and finds. Choose **New round** after finishing to draw another list.

Opossums, chipmunks, and black rat snakes roam the forest floor, and downy
woodpeckers climb and peck on the trunks. Look closely for hopping crickets,
ant trails, roly-polies that curl into balls, and earthworms in damp soil.
Giant water bugs paddle just below the surface. Luna moths flutter in the
shade, and orange monarch butterflies join the tiger swallowtails.
At frog height, look for the rat snake's bending body, the chipmunk's coat
stripes, overlapping plates on roly-polies, and the different patterns on
each moth and butterfly.
As a frog approaches, opossums pause and look up, chipmunks bolt into low
brush and wait for the frog to leave, and rat snakes slip away across dry
ground.

The woodland draws from native Western New York plants. Broad white
oaks, tiered eastern white pines, red maples, and drooping eastern hemlocks grow
inland. Along the trail, look for paper birches, sugar maples, smooth gray
American beeches, and shagbark hickories with five leaflets. Tulip trees have
tall trunks and notched leaves. American sycamores with patchy pale bark grow
near the lake alongside black willows and northern white cedars. American
basswood has a broad crown, toothed heart-shaped leaves, and pale bracts
with small hanging nutlets. Look for leafy shoots around the base. Around the
starting clearing you can climb the regional hardwoods alongside red maples,
hemlocks, and cedars. Low hemlocks and beech saplings fill gaps under taller
crowns. Look for young paper birches at the edge of the clearing and red
maple saplings on the damp banks.
Look for mayapple, Christmas fern, lowbush blueberry, and Pennsylvania
sedge on the forest floor. White trillium and heart-leaved wild ginger grow
under trees. Look close to the ground for wild strawberry on open edges
and partridgeberry runners in the shade. New England asters along the trail
carry buds, purple flowers, and dry seed heads. Look for green sensitive fern
fronds and brown bead-like spore stalks on damp banks alongside spotted
jewelweed. Red-osier dogwood has red stems and pale berries. Northern spicebush
arches over the creek banks and grows around the pond, with smooth-edged
leaves and glossy oval fruit tucked along the twigs. Cardinal flower
spikes on the banks range from closed buds to red blooms and seed capsules. Broadleaf
cattails gather in beds in the shallows, with some spikes beginning to shed
their down. Northern blue flag grows behind them and by the creek, with
violet flowers, folded buds, and green seed pods.
Marsh marigold, skunk cabbage, and tussock sedge also grow at the water's edge.

Along the creek and in sheltered lake coves, look for the dark bands on
scouring rush stems above water and the pale, purple-marked flowers of
American water-willow rooted in the shallows. In both ponds, purple
pickerelweed and broadleaf arrowhead rise from the shallows.
Look for northern water-plantain's open flower clusters near the muddy
edge and softstem bulrush's round stems farther out in quiet coves.
Beck's water-marigold has finely divided leaves below the surface and
toothed leaves with small yellow flowers above it.
Look for spatterdock's notched floating leaves, yellow cups, and green seed
pods. Thin reddish leaves grow on the same plant below the surface.
Common duckweed collects in broken patches in quiet coves, with fine
roots hanging below the fronds. Floating leaves rise and fall with the
small surface waves. Look for giant bur-reed's round fruit heads in
shallow water, six-petaled yellow water stargrass flowers at the surface,
and oval pondweed leaves beside upright spikes.
Below the surface, large-leaf pondweed has broad, curled leaves that
alternate along the stem. Wild celery ribbons and waterweed shoots bend
in the current, with the waterweed's short leaves grouped around each stem.
Coontail has forked leaves crowded toward the tips of its loose stems,
which sway above the bed.
Fragrant water lilies have rounded pads with fine veins, reddish undersides,
and white flowers above the surface. In the larger lake, they grow in scattered
beds along the shore with open water between them.
At frog height, look for the oak's branching roots disappearing into the
soil, peeling birch bark, narrow cedar ridges, and raised veins on leaves.
Look up through the Great Oak's tapering outer branches. Open and dense
sprays mix through the canopy, and the breeze moves the tips of the shoots.
The clearing's climbable trunks flare into roots near the ground. Cedar and
red maple have wider surface roots, and bank plants sit into the slope.
Fern crowns, blueberry shrubs, skunk cabbage, and mayapple vary from one
plant to the next. Look for stocking-shaped fern leaflets, lowbush blueberries
at different stages of ripeness, and mayapple flowers or fruit under a fork
between the two leaves.
Granite, slate, and sandstone show different grain, layering, moss, and lichen
when you get close. Sandstone and shale ledges step down to Woodland Lake,
with broken rock and gravel below their exposed faces.
Near the ground, look for low moss cushions on shaded
soil, curled bark and twigs around fallen wood, and acorns or pine cones under
their trees. Small patches of leaf debris collect along the creek bends.
[Woodland reference species](ASSET_CREDITS.md#woodland-species-and-rock-references)

The trail's worn soil continues from the clearing into the woodland. Look for
oak and birch litter, pine needle bundles, and patches of moss around the trees.
The larger lake has pebble bars and stripped driftwood along the shallows.
Both shorelines grade from dry soil into darker wet mud and submerged silt.
Small strips of stranded leaves and reed fragments collect just above the water.
Off the trail, fallen trunks range from newly broken wood with snapped limbs to
moss-covered logs that have begun to sink into the soil. Look closely for
banded turkey tails, pale oyster mushroom fans, and clusters of pear-shaped
puffballs. Nearby fungi are included in species labels and the Field Guide.
On the water, look for mallards and Canada geese leaving wakes, schools of
golden shiners and yellow perch, and northern crayfish opening their claws
near the lakebed.
At the shallow feeding spots, mallards tip tail-up and geese stretch their
necks underwater. Watch for small ripples where their bills enter the lake.
When a frog gets close, nearby ducks or geese follow the first bird to notice
it. They raise their heads, stop feeding and paddle clear with room between
them. Startled shiners and perch flick their tails into a quick turn. The
reaction travels through the school as the fish spread out and dive, then
they come back together. Crayfish raise their claws and back away. Get
closer in deeper water and they curl their tails to shoot backward before
settling on the lakebed.
Nearby crowns filter light through gaps in the leaves. The breeze moves
the crowns, fern fronds, and cattail tops while the roots stay in place.

Woodland trunks narrow toward the top, and the frog follows that taper as it climbs. The leaning tree on the west bank has a wide branch perch. Climb to just below the branch, circle to face its tip, then jump outward and hold movement along the branch. You can also circle to the side above the branch and climb down with the left stick, S, or Down. On the branch, change direction to walk along it or hop sideways to the forest floor. You can turn back and walk onto the same trunk, or follow the branch to its tip and jump toward the next trunk. Keep holding movement toward the next tree to catch the bark and climb. Above the higher branch, circle to the north side of that trunk and climb down onto the second perch. Walk toward the tip to get within tongue range of the fly above the branch. Watch for short darts between slower stretches of flight. The jaw opens before the tongue extends, and the frog finishes the swallow after the tongue returns. The catch prompt appears when a fly is in range with a clear path, and the tongue needs that path until it reaches the fly. The red-eyed tree frog alternates diagonal pairs of feet on the bark.

Enter the pond to swim. Water slows a falling frog as it submerges, so a hop ends with a brief dip before the frog floats back up. Hold right-stick down or K to dive and right-stick up or I to rise. The frog tilts as it changes depth, and the first-person view stays level. Kicks follow how far the frog swims, including during dives, rises, and strafing. Release movement to glide to a stop with the rear legs extended. A held rise brakes gently below the waterline. Releasing depth input floats the frog toward its resting depth in the same glide pose.

Swimming depth and camera effects follow the local water surface, even when it sits above or below the location's zero elevation. Fog fades in as the camera goes below the waterline. In split-screen, each view has its own fog and the shared pond ambience gets quieter and more muffled as Player 1's camera goes under.

Walk through the shallows to wade with your feet on the bed, then swim once the water is deep enough for your frog's size. Wet footsteps make small ripples and quiet taps. On the way out, the shore-exit animation waits for footing before the frog wades back to dry ground. Movement controls remain active during the entry and exit animations. Jump, fly-catching, croak and silly-motion buttons can interrupt them. Near the surface, each swim kick leaves a pair of ripples behind the hind feet. The wake fades as the frog glides. A faster splash sounds louder, throws droplets higher, and sends a wider ring across the water. In the western shallows, a fly lands on a lily pad, folds its wings for a moment, and takes off again. Face the pad from nearby water and jump onto it. Walk off the edge to swim again.

The west bank has a shallow shelf for wading and a boulder you can swim around. You can jump over the fallen log on the south bank or land on top of it. On the northwest bank, use Jump from the water to reach the flat rock ledge and walk onto dry ground. If your frog is too small to clear the face, swim around it to the gentler bank.

Size ranges from **0.25× to 16×**, subject to physical clearance. Movement speed and camera distance scale with size. All six frogs keep reachable foot contacts while growing or shrinking, both mid-stride and while standing. If growth stops near the base or top of a trunk, move toward the middle before growing further. In ride mode the frog hangs from a helium-balloon tether or drives a green convertible. Right-stick input raises/lowers and strafes the balloon. Jumping from a balloon deploys a parachute; a new balloon is allowed before landing, while a car requires touchdown. Jumping from a car removes it and decelerates the frog to a stop.

Hold movement keys or the D-pad to ramp up balloon speed over about four seconds. At normal frog size, full joystick or digital input reaches **36 m/s** (about 130 km/h); small stick movements give finer control, and releasing the controls brakes to a hover. Balloon altitude controls reach **12 m/s**. The parachute accelerates to a **12 m/s** descent, so returning from a high flight is quicker. Ride speeds continue to scale with frog size, with upper limits.

## World travel

### Manual activities

Open Places with **N / R3** to select these single-player destinations. Random travel skips them. Press **F5** or the gamepad's **A** button after arrival.

| Destination | Activity |
| --- | --- |
| Kingfisher Circuit | Board the convertible and drive two timed laps. The first start-line crossing starts the clock. Drive through each gate in order. |
| Cloudring Course | Fly through eight rings in order as a bird or with a helium balloon. The next ring glows gold. Each bird species and the balloon have their own personal best and splits. Changing bird species or size ends a timed bird run. Use the right stick or I/K and J/L for altitude and strafe. |
| Lily Code Garden | Type Python in a popup editor and program Pondbot to water and gather lilies across 18 scored puzzles and five renewable nurseries. |
| Echo Valley | Practice English phonics at a woodland outpost. Choose short lessons, try word and listening games, or record a word and compare it with a spoken example. |

Press **F5 / A** again to restart a race. The course shows your current time and saved personal best. After your first timed finish, the HUD compares each gate or ring to your fastest run with recorded splits. In Cloudring, follow the bearing and the **Climb**, **Descend**, or **Level** cue for the active ring. If you miss it, fly back to the blue **Turn here** marker, then turn and cross the ring from its entry side. Use **H** or Places to return to the pond.

### Players and saves

In Woodland Pond, press **P** or click the active player’s name. On a
controller, press **R3** and choose **Players & saves** above the first
destination. Choose **Add player** and enter a nickname or leave it blank
for a numbered slot. There are six local slots. Choose **Rename** to
change the nickname on an existing slot.

Existing saves belong to **Player 1**. Each new player starts with separate
Echo Valley lessons, assessment results, focus areas and rewards, Lily Code
Garden drafts and unlocks, race records, and travel favorites and history.
Each slot also remembers its last character, camera view, LT/RT trigger
mode, mute preference, random travel category, and map display settings.
After you add a second player, FrogExplorer asks who's playing at launch.
Switching players during solo play returns you to Woodland Pond.
During split-screen or LAN play, local travel history and favorites belong
to the primary player's slot.


In **Echo Valley**, walk up to a building's doorway or the Spelling Bee
pavilion entrance to open its activity. Close the panel and step away
before walking back in. **Esc / B** steps outside from the station's main
screen. **F5 / A** offers quick access, including at the
Crystal Garden and the Lantern Lookout bench. Use the arrows or D-pad
to move between controls, **Enter / A** to select, **L / Y** to replay the
current word during an exercise, and **Esc / B** to go back.
Model words and story narration use live text-to-speech through an installed
English system voice. Bundled Piper synthesis covers the specific
pronunciations of made-up words and supplies a fallback where a system
voice is unavailable.
The Learning Center offers ten starter lessons, six vowel-team lessons,
and spaced review. Lessons, checkpoints, and firefly rewards save locally.
Under **Browse lessons**, practice **AI** and **AY** for long A, **OA** and
**OW** for long O, or **EE** and **EA** for long E. Each pair links to a
Story Trail passage with optional narration and comprehension questions.
Choose a **Vowel Team Sort** from the lessons or the Practice Arcade.
Press **L / Y** to hear the word. In the long-A and long-O rounds, choose
the vowel team by its position. In **EE or EA**, read the sentence and
choose the word that fits, as with *see* and *sea*. Each round saves its
own scores in **Recent practice**.
Open a lesson and choose **Say the sound** for three self-paced speaking
prompts. Say the highlighted sound and the whole word, then use **L / Y**
to hear the reference. This practice works without a microphone.
**Next up** prioritizes a paused lesson, the oldest due review, then a
suggested lesson. Open **Review schedule** from the Learning Center or
Progress to start any due review and see which patterns are coming up.
Open **Progress → Recent practice** to see your latest 50 finished rounds,
with first-try counts for scored rounds and playback counts for Decode Trail.
Round history starts with this update. Earlier practice totals remain available.
Choose **Progress → Export CSVs → Save CSV files** to save a local snapshot.
Use **Open export folder** for `practice-totals.csv` and `recent-rounds.csv`.
Each export creates a separate folder alongside the local Echo Valley save.
Choose **Progress → Practice goal** to set one to five rounds for a pattern
and activity. Solve every prompt in a round to count it. Check the goal
from Progress or the Learning Center, or remove it from its own screen.
Choose **Check where to start** for a listening check. Each starter pattern starts
with two words, with a third if the answers split or you skip a word.
Results separate skips from misses and suggest the first pattern with
two misses. Reopen them with **Latest listening check results**.
Under **Check where to start**, choose **Sound counting check** to hear
12 words and mark one box per sound with **Space / X**. Press **L / Y** to
hear a word again. Results show your counts and skips, with a shortcut to
Sound Boxes practice.
Choose **Spelling check** from the same menu to spell 12 spoken words
across the starter patterns. Type your answer and press **Enter**, or open
the controller alphabet with **X**. Replay with **F6 / Y** and compare
your answers after the check.
Open **Practice plan** in the Learning Center to see what each check
suggests and start the matching lesson, Sound Boxes round, or Word Dictation.
For focused word study, open **Learning Center → Word Study Focus**.
Choose **Choose focus areas** to add one or more spelling patterns, sets
of made-up words to decode, or longer-word sets. A parent or tutor can use
recommendations from an independent assessment to select these targets.
You can also add the suggested spelling target from the in-game check or
try two-syllable words directly.

Open **Learning Center → Word Study Check · with a helper** for an optional
starting check on the **AI vowel team** and **words with two closed
syllables**. The helper dictates the spelling words for paper responses,
then listens to the learner read. A second word checks the same pattern
when a first attempt needs help. Reading and spelling results are separate.
You can pause and resume, or add an individual suggestion to Word Study
Focus. The check saves observations for the active player slot and uses
no microphone or typed responses.

Open **Learning Center → Word Study Course** to browse 125 word lessons
by chapter. Each lesson offers guided words, a reading prompt, paper
dictation with a helper, and a sentence. **My Course Plan** keeps the
reading and spelling tasks you choose. Open **Choose a course check**
to pick up to two patterns and sample reading, spelling on paper, or
both with a helper. The active player can resume an unfinished check
or revisit their **Saved course check results** by pattern.

For a short first session, choose [Plan a first visit](docs/echo-valley/course.md#plan-a-first-visit)
with a helper. Choose one of 14 activities, from listening to a story
to reading a science report. Any reader can start in any of the six
settings. Return through **My Course Plan → Review first visits** to
resume or see the next step for that activity. The helper chooses what
to practice. The game assigns no grade or score for this visit.

In the [offline fieldbook](docs/echo-valley/course.md#compare-two-helper-sheets),
two helpers can print matching sheets for a visit, record the same response
independently and check where their labels differed. The private review
keeps reading, spelling and individual word parts separate.
To rehearse first, choose [Practice observing](docs/echo-valley/course.md#practice-observing).
One or two helpers can try 24 fictional cases and discuss the worked
labels without changing learner records.
For a later visit, use [Teach and revisit](docs/echo-valley/course.md#teach-and-revisit)
to pick one feature, print its teaching guide and reopen the same task from
paper. Dates and observations stay private to the tab until you print.

For an unscored activity, choose **Word Study Course → Story and sound
play**. A helper can offer a story, two-line page, picture choice, blank
counters or an optional letter activity. Pick one form, allow a gesture
or communication aid and stop at any time. **Back to helper** covers the
screen before private notes reopen. Mode, support and opened materials
save with the visit. Typed responses stay in the session unless the helper
chooses **Save private text for both invitations**. See the
[shared play guide](docs/echo-valley/game-guide.md#story-and-sound-play).

In **Word Study Course**, choose [Letters and first words](docs/echo-valley/game-guide.md#letters-and-first-words)
to check a letter or a short reading or spelling pair. Choose
[Consonants and spelling choices](docs/echo-valley/game-guide.md#consonants-and-spelling-choices)
to check a particular sound, blend or spelling. Choose
[Long vowels and final e checks](docs/echo-valley/game-guide.md#long-vowels-and-final-e-checks)
for 49 features across 19 lessons. Open
[Alternating vowels and r checks](docs/echo-valley/game-guide.md#alternating-vowels-and-r-checks)
for 35 more features, including different readings of the same spelling,
written r and related words such as *wear* and *wears*.
[Syllables and longer words](docs/echo-valley/game-guide.md#syllables-and-longer-words)
adds 22 checks and 14 short reports. Track the first grouping, a later
correction and understanding separately.
[Word endings and contractions](docs/echo-valley/game-guide.md#word-endings-and-contractions)
adds 29 checks for spoken and written endings, doubling and contractions.
Try a three-word review, then dictate a different set of words.
[Prefixes and word families](docs/echo-valley/game-guide.md#prefixes-and-word-families)
adds 32 checks and 24 short reports. Search privately by word, related
word or lesson ID. Record pronunciation, meaning and family connections
separately from the first reading or spelling.
A helper can pause, correct a record or choose practice.
These visits leave scores and placement
unchanged. Typed notes stay in the session unless explicitly saved.

Words already shown in the course or in outpost reading and spelling
panels are marked as rehearsal when they come up in a course check.
Choose **Focused checks** for specific spelling patterns or **Join two
closed written parts** for longer words. The joining check starts with
the whole word. A helper can then check the two parts separately.
For number and ownership, choose **More than one, no ownership**, **One owner**,
or **Several owners, regular plural**. A helper can offer a written choice
or paper dictation and check the meaning separately.
Focused results keep each visit, with matching practice available for
**My Course Plan**.
After a check on roots, combining forms or word stress, choose **Try a
subject passage** to use the matching form in a new context. To return
to an earlier form, open **View focused visits**. Helpers can record
individual word parts or each word’s stress under **Review turn 1 privately**.
Choose **Word applications** for a single reading or paper spelling
example. Some activities use sentences to show how the same spelling
can sound different in context. The helper can log the visit and choose
practice for **My Course Plan**.
Choose **Mixed visits** to try a short set of related checks in one
direction. You can pause the visit or finish with the completed checks.
Results and practice choices stay separate for each skill.
Choose **Word recall** for a single word in reading or paper spelling.
Try Form A with a helper, then return on a later day for Form B in the
same direction. The helper can mark recent practice as rehearsal,
review both dated visits, and choose guided practice for **My Course Plan**.
For some vowel and ending checks, open **View focused visits and review
responses**. A helper can save the original response and separate
observations, then reveal the highlighted spelling and comparison privately.
Word-building reviews can also record how the learner recovered a base
or related word, handled a spelling change, or explained an affix.
During a check, choose **Save and pause** to come back to the same word.
After two consecutive difficulties on fresh words, Echo Valley offers a
break before showing the next word. **Finish with completed checks**
saves finished directions so you can stop early.
Choose **Subject vocabulary** for a short helper-led visit with words from
reports and field notes. Dictate on paper, then show the learner the
unmarked words and passage. After reading, the helper can check the target
letters or each word’s main beat privately. On transfer cards, ask for a
related word before revealing a possible response. Save only the observations
you made for that player and form. Choose a family for **My Course Plan**
when you want to practice it together.
Open **Guided practice** for helper-led cards you can use without a
check. Each card offers something to listen for, an example to model,
and a task to try together. You can also open the cards from the matching
word lessons or lesson observations and save them to **My Course Plan**.
Choose **Long vowels & final e** for 19 reading practice lessons. Each
opens on a sentence for the learner. **Show helper notes** reveals the
model and follow-up activities. A helper can record the full set of
examples after sharing it so later checks can account for familiar words.
**Alternating vowels and r practice** offers nine more guided lessons.
**Longer word practice** adds seven lessons on whole words and their parts.
Choose **Reserve an ea family** to set aside one unfamiliar word family,
teach the other two, and record one reading or paper-spelling attempt.
Check prior work with the helper before starting. The active player's
saved encounters include words from the same family, such as *daybreak*.
Use **Find practice** to look up a skill or lesson ID, or browse the
results by chapter. Open a word lesson, guided card, focused skill or
subject-vocabulary card and save the practice you want in **My Course Plan**.
The plan groups a skill's reading and spelling tasks and puts the first
two skills **Up next**. Use **Practice next** or **Move to later** to
change the order for the active player.

After finishing the same check again, choose **Compare attempts** from its
results on the starter checks. Listening compares patterns, and the other
starter checks pair shared words.
Choose a game in the **Practice Arcade** to start right away. Echo Valley
selects the practice set and words. It uses your active practice goal or
Word Study Focus when relevant, and uses recent rounds to choose the next
story, vowel sort, or decoding set. To pick deliberately, open
**Choose a level or set**, select a game, and browse its grouped choices.
For Lily Pad Crossing, Word Forge, and Story Trail, that screen also offers
**Play in the panel**.

In **Lily Pad Crossing**, move along the dock with **WASD / left stick**, then
use **Space / X** to land on the pad with the word you heard. **F / Y**
replays the word. Each correct landing advances to the next dock.
**R** resets to the current dock. **F5 / A** returns to the arcade.
Choose **Word Forge** to spell from audio in the
courtyard. Walk onto letter groups in order, then step on **Check**.
Use **F / Y** to replay and **B** to undo the last group. **R** returns you
to the start with your draft, and **F5 / A** returns to the arcade. The
panel version shares progress and rewards with the courtyard.
Open **Sound Boxes** in the Practice Arcade to hear a word and add one
box per sound. **Space / X** adds a box and **L / Y** replays the word.
Check your count to see the spellings for each sound. You can also open
Sound Boxes from a lesson's introduction.
Open **Sound Pairs** for a mixed round, or use the manual picker for
first, middle, or last sounds and individual pairs. Replay with
**L / Y** and compare the two
spellings after a correct answer. After a round, **Review pairs** practices
both words from any pair that had a miss, a hint, or a skipped question.
Open **Word Dictation** from the Practice Arcade or a lesson's introduction
to spell from audio. Replay with **F6 / Y**. Type the word and press **Enter**,
or press **X** to open the alphabet and use the **D-pad / A** to pick letters
and check the spelling. Ask for a hint if you get stuck. The sound-by-sound
spelling appears after a correct answer or when you choose **Show spelling**
after a try.

Walk up to the **Spelling Bee** pavilion south of the Echo Valley plaza,
or choose **Spelling Bee** from the outpost menu. **Start round**
picks eight words and adjusts the next round to your score. It moves up after
seven unaided spellings and down after four or fewer if you tried at least six.
**Choose a level or skill** opens three recorded
sets and the [Spelling Bee library](docs/echo-valley/spelling-bee.md).
For a first visit, choose [Find a starting point](docs/echo-valley/spelling-bee.md#find-a-starting-point)
in Spelling Bee or in the offline caller’s **Guided visits**. A helper can
choose preschool play, sample a spelling pattern or browse by skill.
The guide leaves the player’s level and scores unchanged.
After a lesson, [More practice](docs/echo-valley/spelling-bee.md#more-practice)
offers short sets with two clues per word. **Continue** skips answers
already shown in this activity. Choose a numbered set for repeats.
**Last practice** returns to the player's pattern in the game. In the
offline caller, use **Save progress** before closing the tab.
Use a keyboard, a controller in the game or a blank worksheet from the
offline caller.
To [review the clues with two helpers](docs/echo-valley/spelling-bee.md#review-the-clues-with-two-helpers),
use the separate Clue Lab copies. Each helper tries both sentences without
seeing the key. The coordinator can compare answers and flag competing spellings.

Choose a single skill or mix eight skills from any of 16 levels.
Each of the 128 skills offers [three eight-word rounds](docs/echo-valley/spelling-bee.md#practice-eight-words-at-a-time)
with 24 different targets. Use **New round** to stay with the same skill.
The offline caller can also preview three mixed rounds. Its
[skill key](docs/echo-valley/spelling-bee.md#follow-a-skill-across-mixed-visits)
connects each answer to a practice sheet. The fixed visits include a
separate record for each level.
The [offline caller](docs/echo-valley/spelling-bee.md#build-a-personal-review-list)
also accepts a learner’s practice words or one of 16 editable starter lists.
Save the remaining spellings as text and print a plan with teaching notes.
[Guided visits](docs/echo-valley/spelling-bee.md#guided-visits) lets a helper
record one to eight attempts, choose related practice and save a private
schedule for next time. The caller and game keep separate records.
[Pattern checks](docs/echo-valley/spelling-bee.md#pattern-checks) offer two
short sets per pattern. Helpers can distinguish a correct spelling of the
target letters from a correct whole word, then choose what to practice next.
Open the [Teaching plan](docs/echo-valley/spelling-bee.md#teaching-plan)
to turn saved results into short lessons. Each includes two word cards
to show the learner and a separate word to dictate with the cards covered.
In the game, choose a level and open [Pattern lessons](docs/echo-valley/spelling-bee.md#pattern-lessons-in-the-game).
Study two examples, then use the sentence and meaning clue to spell a third
word. **Study pattern** on a results screen can take you to a matching lesson.
Lesson attempts leave scores, scheduled reviews and paused rounds unchanged.
For a paper check, choose **Pattern checks · helper** at any level.
Keep the key facing you, dictate up to three words and mark each response.
**My pattern plan** shows which spelling patterns to teach next. You can
[add the game checks to the offline caller](docs/echo-valley/spelling-bee.md#take-game-checks-to-the-offline-caller)
and keep that learner’s existing visits and review dates.
For a shorter round, select **Choose a pattern · four words**.
Each of the 222 patterns offers at least three rounds of four distinct words.
Use **Next four words** to continue on the same pattern.
Choose **Mix two patterns** to practice two examples of each in mixed
order. Each comparison supports six rounds before a word repeats.
The results show the two groups and a sentence using both.
Short rounds keep your adaptive level and best scores unchanged.
Choose [Sentence practice](docs/echo-valley/spelling-bee.md#sentence-practice)
to spell two missing words together. Read and cover the sentence or have
a helper read it. Each comparison has a second sentence for another day.
In word rounds, replay with **F6 / Y**, type and press **Enter**, or use **X** to open the
controller alphabet. The library shows a sentence with a blank and uses
the device’s English voice when available. **Reveal shuffled letters** allows
silent practice and leaves personal bests unchanged. Review spellings at
the end and choose a missed skill to practice next. **Review my words**
brings back up to eight missed, skipped or hint-assisted words per player.
An unaided retry schedules the word for the next day. **Review due words**
appears when a follow-up is ready. Each successful follow-up extends the
wait until the last check at 30 days. Follow-ups alternate between two
sentences for each spelling. Both review modes leave bests alone.
Spell the word at the blank. An ellipsis (…) in a review sentence covers
another queued or due spelling. **Use in a sentence** keeps the full context.
After a successful review, **Try related words** offers a different example
when available. Results show the spelling connection and a writing idea.

Open **Decode Trail** to sound out made-up words across the ten patterns.
Read the word aloud, then press **L / Y** or choose **Hear and compare** to
hear the reference and see its sounds. **Show letter groups** gives a hint
before you listen. The journal counts references opened. No microphone is needed.
In the Decode Trail level picker, choose **Two closed syllables** or
**Closed + silent E** for compound words such as
**sunset** and **cupcake**. Start with the whole word or choose **Show syllables**
to see where it splits. **L / Y** plays the full word and shows how the letters
in each syllable map to sounds.
Choose **Prefixes + -ing** under **Three syllables** for words
such as **unpacking** and **retelling**. Reveal the prefix, base word, and
ending when you need help.
Choose **Play in the panel** in the Story Trail level picker to read stories that practice short vowels,
digraphs, blends, and silent E. Read at your own pace, then choose
**Answer questions**. The passage stays visible. **Hint** points you to a
sentence or pair of clues, and **L / Y** reads the story aloud when you want help.
Choose **The Kite at the Lake** for a longer Silent E story with three
questions about how events connect.
Start **Story Trail** from the Arcade to walk past numbered posts
that display parts of the story. After all four posts, step onto an answer stone
in the clearing. **B** points to a sign to reread and **F / Y** reads the story
aloud. Step onto **Continue** or **Finish** after a correct answer.
**F5 / A** returns to the arcade. Both versions share story progress.
Open **Crystal Garden** from the outpost menu or press **F5 / A** near
the stone circle north of the plaza. Match all three words in a **Lily Pad
Crossing** round to light Listening, solve every word in a **Word Forge** or **Word Dictation**
round to light Spelling, and answer two **Story Trail** questions correctly
to light Reading. The ring glows when all three are lit. Existing practice
progress counts automatically.
All three crystals restore the **north footbridge** and earn the **Lantern
Lookout Cup**. Follow the path past the garden, up the ramp, and across the
bridge for fireworks and a short fanfare on your first visit to the trophy.
Press **F5 / A** near the cup to replay the show or by the reading bench
to open Story Trail.
In the optional Speech Laboratory, select your microphone and use **Check mic**
to see the input level without keeping a recording. Choose **Record**, then
**Hear both** to play the reference followed by your take. Record the word
again to enable **Hear both takes**, which plays the earlier take and then
the latest. **Next word** cycles through the selected pattern. The lab
clears both takes when you switch words or leave the screen.
The optional local analyzer compares the expected
sounds with what Pasketti Phonetic or OpenPronounce heard. Choose one
recognizer and select **Analyze both takes** to review both recordings with one
model load. **Compare both** runs two recognizers on the latest take and shows
the OpenPronounce reading first. **Cancel analysis** keeps the takes and any
result already shown.
**Game menu → More actions → Speech recordings** controls optional local WAV
and context files in `Recordings` beside the launcher or standalone executable.
It defaults to off for each player. See the [speech setup](docs/ECHO_VALLEY_SPEECH.md).
The source checkout includes an [offline speech benchmark](docs/ECHO_VALLEY_SPEECH.md#offline-benchmark)
for running both models on bundled controls or local recordings.
See the [Echo Valley roadmap](docs/ECHO_VALLEY_ROADMAP.md) for the next milestones.

Lily Code Garden opens each new board with a **Goal** and an empty Python
editor. Choose **Show hint** or press **F6** for a clue, and choose **Next hint**
if you need more help. **Commands** opens the language reference. Drafts you
write save automatically. Press **Tab** to indent or **Shift+Tab** to unindent.
The [Lily Code Garden roadmap](docs/LILY_CODE_GARDEN_ROADMAP.md) tracks
challenge coverage, missing gameplay systems, and planned work.

In source builds, choose **Pond campaign** from the board selector to start a
garden that carries over between programs and sessions. Gather three reeds to
unlock an expansion, then grow your first marshroot on the new soil. The goal
updates as you progress, and hints explain how each crop works. The campaign
saves its field, inventory, research, and draft separately from lesson and
nursery progress. Spend marshroots in **Research** to fit a five-dose cistern
or open a second growing bed and unlock watermint. The cistern increases
capacity at your next fill.

Python programs can read the campaign inventory with `stock("reeds")` or
`stock("marshroots")`. Pass a quoted research name to `research_cost()`,
`researched()`, or `can_research()` to check the cost, ownership, or whether
it can be bought now. `buy_research()` spends one turn on a successful
purchase. The names are `"expansion"` for the reed purchase and `"cistern"`
or `"east_bank"` for marshroot purchases. **Check** and **Review** simulate
these purchases on a copy of the field.

Either prepared bed can grow either crop once **East bank** is unlocked.
`seed_cost()` gives the price in reeds and `crop_is()` checks the current
bed. Use `stock("watermint")` to read the new harvest balance.

| Python call | Reeds to plant | Water doses | Actions to ripen after the final watering |
| --- | --- | --- | --- |
| `plant("marshroot")` or `plant()` | 1 | 2 | 1 |
| `plant("watermint")` | 2 | 1 | 2 |

Use **Check** to forecast your program. Check starts lessons from a fresh
board and previews nurseries and the campaign from their current state. It reports the expected
harvest and action count or marks the command that would fail. Open **Review**
and use the slider or **Left/Right** to see Pondbot's position, water supply,
and plants after each action. Choose **Back to board** to return to play.
Use **Run / Ctrl+Enter** to run or pause, **Step / F10** for one command, and
**F9** to place a breakpoint at the cursor. **Stop** lets you edit while keeping
the current board visible. **Reset board** returns it to its starting state.
**Esc** closes the editor.

In **Review** or **Best program**, choose **Play** or press **Space** with the timeline focused to watch the preview advance. Choose **Pause** or move the slider to stop at an action. Playing again at the end restarts the preview.

**Compare drafts** also has **Play** and **Pause**. Both drafts advance on the shared timeline. A shorter or blocked draft holds its last board while the other continues. Turn on **Pause at differences** to stop at each new difference in the selected view. Press **Space** with the timeline focused to continue to the next difference.

Review, Best program, and Compare drafts share a playback speed of **0.5×**, **1×**, **2×**, or **4×**. Choose a speed beside **Play** or press **F8** with the timeline focused. The speed can change during playback.

Place the cursor on a board command and press **Ctrl+F10** to run until just before that command. This works from a new or paused run in either language. If an earlier breakpoint pauses the run, use **Resume** to continue toward the cursor line. The temporary stop is used once. **Stop** and **Reset board** clear it.

To reproduce a specific preview step on the live board, run **Check**, open **Review**, and select an action. Choose **Run to action** or press **Ctrl+F10** with the timeline focused. The draft runs from its normal starting board and pauses after that action. Use **Resume** to continue past an earlier breakpoint. If the action ends the program, the run finishes normally.

In **Review**, use **Previous breakpoint** and **Next breakpoint** to jump between actions on marked lines. With the timeline focused, use **Shift+Page Up** and **Shift+Page Down**. Turn on **Pause at breakpoints** to stop playback after each marked action, including repeated visits in a loop. Press **Space** with the timeline focused to resume. During a live run, a breakpoint pauses before its command.

Breakpoints save with each draft and return when you reopen it. A new copy starts with its own empty breakpoint list.

Choose **Breakpoints** or press **Ctrl+F9** to list all the marks in the current draft. Use **Up/Down** to select one, **Enter** to open its source line, or **Delete** to remove it. **Esc** closes the focused panel.

Choose **Mute all** in the panel to skip line breakpoints during live runs. You can still navigate the marks in Review and use temporary stops such as **Run to action**. Choose **Unmute** or close the editor to restore the pauses.

The first three lessons are available when you arrive. A completed puzzle adds its lilies to the garden total once. Later sets open at **2**, **8**, **18**, and **26** earned lilies. **Paired springs**, **Spur survey**, and **Causeway circuit** unlock at **36**, **42**, and **48** earned lilies. The lesson list shows the requirement beside each locked puzzle. After a clear, press **Ctrl+Page Down** or choose **Next lesson** to open the first available unfinished puzzle. Earlier drafts and completed boards stay accessible.

Lily Code Garden uses Python 3.10 or newer to parse the garden language. The supported subset includes Pondbot calls, `def`, `if` / `elif` / `else`, `while`, `for` with `range()`, `break`, and `continue`. The game interprets these through Pondbot's board simulator. The Python executable is found on `PATH`. Set `FROG_GARDEN_PYTHON` to its full path if needed.

Use `hop(east)` to move one tile. The game provides `north`, `east`, `south`, and `west` as direction values. Use `has_water()` to check the tank. The tile tests `spring()`, `lily()`, `thirsty()`, `growing()`, and `ripe()` inspect the current tile by default. Pass a direction to inspect the neighboring tile, as in `lily(north)`. Use `clear(east)` before hopping into an unfamiliar tile. Combine tests with `not`, `and`, `or`, and parentheses.

In **Nursery beds**, sow a lily on a prepared brown bed with `plant()`. Test for a bed with `empty_bed()` or look ahead with `empty_bed(east)`. A new lily needs water before it can grow. The harvest target includes both seedbeds and lilies already planted.

**Switchback beds** opens at 26 earned lilies. Its spurs branch off a central
causeway, and its action target is 36.

**Open nursery** also opens at 26 earned lilies. Harvested beds can be planted
again. Write a program that can keep producing, or set a **Harvest target**
and see how efficiently Pondbot can reach it. New runs start from the current
position and crops. **Reset board** clears the board and returns Pondbot to the
spring. **Check** previews up to 256 actions on a copy of the live board.

Live nursery harvests build a shared balance for upgrades. While Pondbot is
stopped in Open nursery, spend **12 nursery lilies** to unlock **Willow
nursery**, with five renewable beds and a gap in the south row. First clears of
scored puzzles fund lesson unlocks.

After unlocking Willow nursery, spend **24 nursery lilies** on the reservoir upgrade. The next fill gives Pondbot six doses in every nursery. Willow nursery's five beds can be watered from one full reservoir. Scored lessons use a three-dose tank.

After fitting the reservoir, spend **32 nursery lilies** on the reach tool. It lets Pondbot plant or water an adjacent bed in the nurseries. A lily watered before a hop can ripen during the hop. Use `has_reach_tool()` to check availability in Python. Classic Pondbot uses commands such as `plant east` and `water east`.

```python
if has_reach_tool() and empty_bed(east) and has_water():
    plant(east)
    water(east)
    hop(east)
    gather()
```

Spend **40 nursery lilies** after buying the reach tool to unlock **Lotus marsh**. Its purple lotus beds need two water doses and ripen three actions after their final watering. A ripe lotus adds three nursery lilies to your balance.

After opening Lotus marsh, spend **56 nursery lilies** on the harvest hook. Use `gather(direction)` from the neighboring tile when a crop is ripe. Check ownership with `has_harvest_hook()` in Python. Classic Pondbot uses commands such as `gather north`.

After buying the harvest hook, spend **72 nursery lilies** to unlock **Stone
ring nursery**. Each bank has two lotus beds and two lily beds, which need six
doses of water in total. There are two springs on the circuit.

After unlocking Stone ring nursery, spend **96 nursery lilies** on **Speed control**. In any nursery, choose 1×, 2×, or 4× beside **Run**, or press **F8** to cycle through them. You can change speed during a run. Crops still ripen after the same number of actions, and **Step** and breakpoints work at every speed.

After fitting speed control, spend **128 nursery lilies** to unlock **Alder
Crossing**. The two banks have different shapes and different water needs.

Use `harvest_count()` for lilies earned by the current program and `action_count()` for completed board actions. A new run starts both at zero even when the nursery already has crops. Pausing, stepping, or resuming an active run keeps its counts. A lotus adds three to the harvest count. Check and Review use their own preview counts. In Classic Pondbot, use `harvest_count` and `action_count` in comparisons.

Set **Harvest target** in a nursery and read it with `harvest_target()` in Python or `harvest_target` in Classic Pondbot. Each nursery remembers its own target. Read the target from your program so you can reuse the same code with a new quota. Decide where to check it and when to end the run. Scored lessons report the board's required harvest.

Nursery summaries show how many lilies the program gathered, how many actions it completed, whether it met the target, and how many water doses and fills it used. Check reports the preview. Run and Stop report the live program. In Review, scrub through the preview to see its water use and fills at each step. Every successful `fill()` counts, including top-ups.

For a nursery personal best, use **Reset board**, then complete a live program that meets the harvest target. Records compare runs with the same starting board, target, and nursery tools. Fewer actions win, followed by fewer water doses and fewer fills. **Check** shows the differences from the saved best when the preview reaches the same target from a reset board. Personal bests save locally across restarts. Open **Best program** to read the saved code and replay it from a fresh board. The live nursery and current draft stay available when you return. Choose **Edit a copy** to make a saved, editable copy in the recorded language. In the editor, choose **Duplicate draft** to save the code you’re editing as a new copy and open it. You can duplicate the main draft or any copy. Use the draft menu above the editor to switch between the main draft and copies. Choose **Rename** to name the selected copy, then press **Enter** or **Save name**. An empty name restores its numbered label. Each board and language remembers its selected draft when you return or restart. Choose **Compare drafts** to preview the current draft alongside a saved draft or your **Personal best** in the same language. Nursery bests match the current board, tools, and harvest target. Selecting one starts both previews from **Fresh nursery**. In the Source view, choose **Edit a copy** to edit the best program as a new draft. Both forecasts start from the same board. In nurseries, choose **Live nursery** to use the current beds and tank or **Fresh nursery** to preview a reset with your current tools and harvest target. Lessons always start fresh. The comparison shows harvest, actions, water use, and errors without running either draft on the board. Drag the shared slider or focus it and use **Left/Right** to see both routes at the same action count. Each preview shows its command, location, tank, and a board with the same symbols as the live garden. Gold outlines mark tiles where Pondbot or the plants differ between drafts. Select **First difference** to jump to the earliest different command, direction, or stopping point in the preview. Use **Previous** and **Next** to move between differences, or press **Page Up/Page Down** while the slider has focus. A shorter route holds its ending state. Nursery comparisons begin with a 256-action limit. **Extend preview** doubles the limit for both drafts up to 4,096 actions without moving the slider. The comparison remembers the extended limit for the session. Use the view menu below the previews to switch between **Boards** and **Source** at the selected action. Source shows both drafts side by side and marks the action or error line. Select **Edit current draft** or **Edit other draft** to open that draft at the preview cursor. Switching drafts saves your current edits. During the session, reopening **Compare drafts** restores the drafts, starting board choice, view, and action and refreshes both previews. If you edit the other draft, it becomes the left pane. If the new previews end sooner, the slider stops at the last available action. **Results** shows the lilies harvested, actions, water doses, and fills for both previews. Its target row shows the first action where each draft reaches the harvest goal. Select that action to move the shared slider there. In the **Totals at** menu, use **Selected action** to follow the slider or **First target action** to see each draft’s costs when it first reaches the goal. A draft that has yet to reach the goal has no totals in that mode. The difference column subtracts the current draft from the other draft. In **Selected action** mode, use the difference buttons to jump to changes in the totals. In Python comparisons, the menu also offers **Variables** and **Print output**. In Source, the difference buttons jump between different board actions and stopping points. In Variables and Print output, they jump between Python differences. Variables align by name and highlight different values or missing assignments in gold. Print output highlights different messages emitted at the selected action. The preview scrolls to the first highlighted line. Scroll the right sidebar to see the command guide on taller boards. Older score-only records gain code when matched or improved. For runs longer than 4,096 actions the replay shows the first 4,096, and the entire source stays available.

Use Python `print("Tank ready", has_water())` to show messages and sensor readings with their source line numbers. **Program output** shows the live run, and **Check output** shows the final messages from the preview. **Review** and **Best program** show the latest 32 messages at the selected action, so rewinding brings earlier output back into view. Use **Previous print** and **Next print**, or **Alt+Page Up/Page Down** with the timeline focused, to jump between actions that printed messages. Turn on **Pause on print** to stop playback when new output appears. Messages printed together share a stop, and printing costs no board actions.

`water_level()` returns the remaining doses and `tank_capacity()` returns the tank's limit. `column()` counts from the left edge and `row()` counts from the top, both starting at zero. Print the readings with `print(column(), row(), water_level())` or compare them in a route. For example, use `while column() < 2 and clear(east):` with an indented `hop(east)` to move toward column 2. Use `spring() and water_level() < tank_capacity()` in an `if` before filling. Classic Pondbot uses comparisons such as `if water_level < tank_capacity`.

Save a numeric reading or a Boolean in a Python variable, such as `start = column()` or `had_water = has_water()`. Assign values with `=` and update counters with `+=` or `-=`. Assignments and named loop counters inside a function belong to that call. If a function assigns a name anywhere in its body, initialize that local value before reading it. Functions can read other variables from the main program. Run and Check each start with fresh variables, and Resume keeps the current values.

Press **F7** or choose **Variables** to inspect the current Python values. The panel labels local variables with their function name. **Check** shows the final simulated values. In **Review** and **Best program**, move the action slider to see which values the program had at each point. The initial position includes assignments made before Pondbot's first action.

Press **Shift+F7** or choose **Call stack** in the inspector to see the active Python functions, with the innermost call first. Each entry gives the line where that function was called, including functions with no local variables. In **Review** and **Best program**, the call stack follows the action slider. Press **F7** to return to variable values.

Double-click a call stack entry to open the call site in the source. From the open stack, press **Shift+F7** again to focus the list, then use **Up/Down** and **Enter**. **Esc** returns focus to the source. Opening a call site keeps the execution marker and replay position in place.

Select a call to see its local variables beside the stack. The selection follows that call as you step or scrub while it stays active. Press **F7** to see all active local values and top-level variables together.

Press **Ctrl+F7** or choose **Changes** in the inspector to see assignments, value changes, and locals that went out of scope after the last board action. **Check** shows the last previewed action. In **Review** and **Best program**, each slider position compares with the preceding action, so rewinding shows the same changes as stepping forward. Choose **Previous change** or **Next change** to skip unchanged actions. With the slider focused, use **Page Up/Page Down** to jump between changes or **Left/Right** to move one action at a time.

In a replay, choose a variable from **All variables** to filter the Changes list and jump only to changes for that name. Local names include their function, so you can follow a local independently of a top-level variable. The filter keeps your current action selected and returns to **All variables** if the next replay has no matching name.

Choose **History** beside a followed variable to see its starting value and every change. Double-click an entry to jump to that action, or press **Ctrl+Shift+F7** to focus History and use **Up/Down** and **Enter**. **Esc** returns focus to the timeline, and **Ctrl+F7** switches back to the changes for the current action.

Select a History entry and choose **Source line** or press **F12** with the list focused to open the Python line responsible for the change. Parameter assignments and scope exits point to the call site. This keeps the replay position and execution marker in place.

In **Review**, follow a variable and choose **Run to change** to start the draft on the live board. Pondbot pauses after the first completed action that changes the value, assigns it, or takes it out of scope. A change on the final action still lets the program finish normally. Earlier breakpoints pause before their commands, and **Resume** keeps watching. After a variable stop, **Resume** runs normally. **Step** cancels a pending stop. **Stop** and **Reset board** clear the followed variable from the live run.

Once a live run has a followed variable, choose **Next change** while paused to watch the same variable again from the current board. **Ctrl+Shift+Enter** works for both **Run to change** and **Next change**. You can step between stops and continue watching later in the same run.

During any paused Python run, open the inspector with **F7** and use **Watch** to choose a variable for **Next change**. **Ctrl+Shift+F7** focuses the Watch menu. Choosing a variable keeps the board paused and replaces the previous selection. Choose **Off** to clear it. A watched local stays available when it goes out of scope, so you can watch for its next assignment.

Use **Stop when** to choose **Equals**, **At least**, or **At most**, enter a value, then choose **Next match** or press **Ctrl+Shift+Enter**. **Equals** accepts a signed 32-bit integer or Python's `True` and `False`. **At least** and **At most** compare integers. Pondbot pauses when the condition becomes true after a board action. If it's already true when you resume, it must become false before it can trigger again.

To preview a condition, follow a variable in **Review** or **Best program** and set **Stop when** there. **Previous match**, **Next match**, and **Page Up/Page Down** jump to the actions that make the condition true. In **History**, turn on **Matches only** to list those actions. Press **Enter** on a match to jump to it, or **F12** to open its Python source line. Choose **Run to match** in Review to use the same condition on the live board.

Turn on **Pause on match** to stop preview playback at each action where the condition becomes true. With **Stop when** set to **Changes**, use **Pause on change**. Press **Space** with the timeline focused to resume.

After a live variable stop, choose **Source line** in the inspector or press **F12** from the editor to open the assignment or call site that triggered it. Pondbot stays paused at the next board command.

While paused inside a Python function, press **Shift+F11** in the editor to **Step out**. Pondbot finishes that call and pauses before the next board command so you can see the caller's variables and any returned value. If a breakpoint pauses the run before the function returns, choose **Resume** to continue stepping out. **Step**, **Stop**, and **Reset board** clear the request.

```python
start = column()
hops = 0
while hops < 2 and clear(east):
    hop(east)
    hops += 1
print("Started at", start, "and hopped", hops, "times")
```

Use `for bed in range(2):` to count from zero or `for bed in range(2, 0, -1):` to count down. A range takes up to 16 iterations, excludes its stop value, and reads its bounds once on entry. Bounds can come from variables or garden readings. Use `for _ in range(...):` when you just need repetition.

Define reusable functions above their first call. Functions can accept direction parameters, as in `def seek(heading):` with `hop(heading)` inside. `seek(north)` then uses north for that call. Use a bare `return` to end a function early and resume just after its call.

Use `int` for whole-number parameters and `bool` for parameters that accept `True` or `False`. Leave direction parameters unannotated. A call evaluates its inputs before running the function, so the same route can take a different direction, count, or sensor result each time.

```python
def walk(heading, count: int):
    for _ in range(count):
        if not clear(heading):
            return
        hop(heading)

walk(east, 2)
walk(west, 1)
```

To use a function's result, return a whole number or a Boolean and assign the call to a variable. A call used in an assignment must return a value on the path it takes. Here, `ready` stores the reading from `clear(east)`.

```python
def can_hop(heading):
    return clear(heading)

ready = can_hop(east)
if ready:
    hop(east)
```

`break` exits the innermost loop and `continue` advances it. A `while` loop stops with a line error if it repeats without an action or a change to a variable. Scored puzzles allow up to 16 iterations of each `while` loop and 256 board actions. Programs that keep computing without an action also have an instruction limit.

Each board has an action target and saves your fewest actions for a completed run. Open **Best program** to read and replay the source that earned the score. Use **Back to draft** or **Esc** to return to the editor. Select **Classic Pondbot** in the language menu to open an earlier draft written with commands such as `hop east` and `repeat 2`. The two formats have separate drafts and share each puzzle's score. Drafts, completed puzzles, and best programs save locally across restarts.

### Real-world maps

The catalog includes **12 city areas and four historic destinations**: Helsinki, five US cities, Tokyo, Shanghai, Berlin, Moscow, Montréal, Mexico City, Machu Picchu, a Great Wall section, Giza and the Colosseum. A fresh clone includes their runtime tiles and the pond. Places offers travel to installed maps that are qualified for your device.

Three additional optional entries provide the larger Helsinki city centre,
Lyon Bellecour and Strasbourg cathedral district. The game checks these maps
in stages as you arrive and explore. If a tile is unavailable, you can continue
exploring other routes. The small Helsinki pack remains available
alongside the expanded one. See [coverage, preparation commands and
limitations](docs/CITY_PACKS.md).

The Places list marks large maps (at least 1 km² of mapped bounds) with an
expanding-map icon, and detailed municipal photomesh packs with an **HD** badge.
**High detail** also shows unavailable optional packs. Select one to see its
status, or open the **HD map setup guide** from that filter. Places keeps each
HD map's latest load error during the session, even if you travel elsewhere.
Random travel skips the map until a manual retry succeeds or you restart.
If the larger Helsinki map is unavailable or fails to load, choose **Visit
smaller map** below it to travel to Senate Square.
Press left/right on the keyboard or D-pad to filter the list by city, landmark,
activity, size, or detail. You can also click a filter. Press `/` or click
**Search places** to search within the active filter by name. Use up/down to change
the selected result, Enter to travel, and Esc to leave the search field. The
browse filter leaves your random travel category unchanged. The selected location shows its mapped
dimensions. HD describes aerial mesh detail, and close-up reconstruction
artifacts can remain.

Click a star beside a place, or select the place and press **Y** on the
controller or **F** on the keyboard. The **Favorites** filter shows your
starred destinations and remembers them across game sessions.
**Recent** lists available destinations from your travel history, newest
first. Select a destination there to revisit it.

Worlds have bounded coverage and varying detail. At a gap in mapped scenery, the frog stops at the edge so you can turn back and take another route. Montréal is a short sidewalk scan; Shanghai is simplified architecture. Water and trees in imported scenes do not gain swimming or climbing volumes automatically. Travel restores every frog to default size and clears vehicles; failed or cancelled travel preserves the old world. City/history category preferences and recent visits influence random selection.

All 16 city/landmark packs use **streamed tiles**: full detail and collision near each frog, a coarse distant overview for balloon exploration, and unloading outside the group's active regions. Tile size follows the area's scale, from 16 m for short scans to 256 m for wide city cuts. Small scans can fit entirely in the nearby region. Original scene imports remain compatible. In a streamed map, press **F2** for coverage and diagnostics, or open Places with **R3 / N** and select **Show coverage map** to see coverage alone. See [the tiling guide](docs/TILING.md).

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

## Development

```powershell
python -m unittest discover -s tests -v
python scripts/repo_check.py
.\scripts\run_windows.ps1 -WithoutRos -Smoke
.\scripts\run_windows.ps1 -WithRos -Smoke
.\scripts\build_windows.ps1 -Test
```

The first three commands support the public installation. Building ROS requires its configured underlay. The bundled packs support the city/travel/tiling regressions; source-GLB comparisons and rebuilding scenery require the optional original reference files. Native scripts and world/vehicle exporters are in `scripts/`; world-data Python dependencies are pinned in `scripts/worlds/requirements.txt`. See [asset tooling](docs/ASSETS.md).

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

| Path | Contents |
|---|---|
| `game/` | Godot gameplay, starter geometry, six animated frogs and 16 runtime tile packs |
| `ros2_ws/src/frog_explorer/` | Custom ROS bridge, launch and package source |
| `scripts/` | Installers, launchers, exporters and validation tools |
| `config/` | Engine checksums, optional-asset identities and world recipes |
| `.local/`, `state/`, `tools/` | Ignored machine settings, reports and downloads |

## Maintainers

[@votecoffee](https://github.com/votecoffee).

## Contributing

Open an [issue](https://github.com/votecoffee/FrogExplorer/issues) or pull request with the problem, expected behavior and relevant local checks. Keep personal paths, credentials, raw captures, original downloads and generated workspaces outside Git. Runtime assets must match the reviewed inventory and retain their source credits. Keep native hardware validation separate from injected/headless results.

## License

[MIT](LICENSE) for FrogExplorer's authored code, procedural starter geometry, synthesized audio and original vehicle assets. Copyright © 2026 FrogExplorer contributors. Imported models, worlds and downloaded Godot retain their own terms. See [ASSET_CREDITS.md](ASSET_CREDITS.md).
