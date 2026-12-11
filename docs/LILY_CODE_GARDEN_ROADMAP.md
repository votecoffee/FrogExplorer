# Lily Code Garden roadmap

**Coverage is partial.** FrogExplorer v0.1.3 ships 18 scored boards and five
renewable nurseries. They cover keyboard programming, finite and continuous
loops, path planning, planting, refill trips, crop tests, reusable functions,
and local optimization. Pondbot also has goal-first prompts, optional hints,
saved drafts, Check and Review, breakpoints, a variable inspector, and local
records. Nursery harvests fund equipment and new boards. [Board catalog](../game/scripts/activities/garden_program.gd), [Python capabilities](../game/scripts/activities/garden_python.py), [Garden progression](../game/scripts/activities/activity_progress.gd)

The December 11, 2026 audit uses the reference game's released base campaign,
research unlocks, achievement goals, and benchmark categories. The base game
advances through a continuous field and a resource economy, so challenge
coverage is measured by the problems a player can solve. Each addition below
uses original Pondbot actions, board layouts, goals, and reward values.
[Base game](https://store.steampowered.com/app/2060160/The_Farmer_Was_Replaced/),
[Research unlocks](https://thefarmerwasreplaced.wiki.gg/wiki/Tooltips_Unlocks),
[Achievement goals](https://steamcommunity.com/achievements/2060160),
[Benchmark categories](https://thefarmerwasreplaced.wiki.gg/wiki/Leaderboard)

## Base-game challenge coverage

| Reference challenge | Lily Code Garden today | Roadmap |
| --- | --- | --- |
| First command, repeated harvesting, and a loop that keeps working | Comparable across First Bloom and Open Nursery. | Add a single-plot opening where the first harvest buys the next tool. Introduce commands as the player needs them. |
| Read ripeness, react to a blocked move, and cover an expanding grid | Comparable for fixed layouts. Pondbot has crop tests, direction checks, and row and column readings. | Add variable-size traversal, a measured field size, reversible field-size limits for debugging, and wraparound challenges on fields designed for it. |
| Regrowing grass and sustained hay production | Renewable seedbeds require explicit planting. | Add a naturally regrowing wetland crop and first-harvest, continuous-production, and throughput goals. |
| Bushes, trees, and wood production | Planned. | Add an early shrub and a slower, higher-yield tree. Test dense planting against spacing that reduces competition between neighbors. |
| Till the ground, plant carrots, and balance crop inputs | Prepared seedbeds and planting are shipped. | Add ground conversion, ground and crop sensors, selectable crops, planting costs, and a root-crop rotation that can fund later crops. |
| Keep a field moist while water arrives and soil dries | Springs, a limited tank, a reservoir upgrade, and refill routing are shipped. | Add tile moisture, adjustable watering, decay, passive supply, and a goal that checks moisture across the entire field. |
| Accelerate growth, produce an infection byproduct, and cure crops | Planned. | Add a finite growth aid with an original blight trade-off, treatment and spread rules, and a challenge where the byproduct funds another activity. |
| Merge pumpkins and repair failed patches | Planned. | Add a merging crop. Revisit failed squares, replant them, and wait until an entire patch can be gathered together. |
| Harvest high-value sunflowers in the right order | Planned. | Add a crop with measurable yield ranks, an order bonus, and a resource that can speed up work. |
| Discover suitable companion plants | Planned. | Add a sensor that returns the requested crop and location. Track placements and harvest bonuses across several species. |
| Sort cacti using neighboring swaps and trigger a chain harvest | Planned. | Add a measurable crop, adjacent swaps, and ordered chain gathering. Include both a productive sort and a reverse-order challenge. |
| Use a crop byproduct to generate a maze and find treasure | Fixed obstacles and side routes are shipped. | Build seeded reed mazes with per-edge movement checks, a treasure sensor, and goals from a small maze to a field-wide one. |
| Reuse the same maze as treasure moves and shortcuts open | Planned. | Add relocation, mutable passages, and a repeat-run goal that exercises stored routes and revisiting decisions. |
| Grow a dinosaur tail, avoid it, and harvest its accumulated value | Planned. | Build an original growing-trail challenge with collectible waypoints, collision constraints, and short, long, and board-filling goals. |
| Compare costs and automate research across resources | A single nursery balance funds purchases in a fixed order. | Add an inventory, a visible research tree, cost and level queries, resource and effect previews, and script-driven unlock decisions. |
| Optimize code and movement against a simulation clock | Step counts, water and fill counts, replay, and nursery playback speed are shipped. | Add a versioned game clock with operation costs, time and yield statistics, per-run speed controls, and reproducible efficiency challenges. |
| Coordinate workers across a shared farm | One programmable Pondbot per garden. | Add independent worker state, a shared field and inventory, a worker budget, spawn and join, row partitioning, and scenarios with contested actions. |
| Start from scratch and reach a late-game unlock automatically | Reset board restores a garden preset. | Add an isolated clean-campaign run that grows from the first plot to a late research milestone entirely under program control. |

Crop and field references. [Movement and expansion](https://thefarmerwasreplaced.wiki.gg/wiki/Expand),
[Grass and soil](https://thefarmerwasreplaced.wiki.gg/wiki/Tooltips_Entities),
[Carrots](https://thefarmerwasreplaced.wiki.gg/wiki/Carrots),
[Tree spacing](https://thefarmerwasreplaced.wiki.gg/wiki/Tree),
[Watering](https://thefarmerwasreplaced.wiki.gg/wiki/Watering),
[Fertilizer](https://thefarmerwasreplaced.wiki.gg/wiki/Fertilizer),
[Pumpkins](https://thefarmerwasreplaced.wiki.gg/wiki/Pumpkins),
[Sunflowers](https://thefarmerwasreplaced.wiki.gg/wiki/Sunflowers),
[Companion planting](https://thefarmerwasreplaced.wiki.gg/wiki/Polyculture),
[Cactus sorting](https://thefarmerwasreplaced.wiki.gg/wiki/Cactus).

Automation references. [Maze behavior](https://thefarmerwasreplaced.wiki.gg/wiki/Mazes),
[Growing tails](https://thefarmerwasreplaced.wiki.gg/wiki/Dinosaurs),
[Worker programs](https://thefarmerwasreplaced.wiki.gg/wiki/Megafarm),
[Simulation timing](https://thefarmerwasreplaced.wiki.gg/wiki/Timing),
[Inventory and unlock queries](https://thefarmerwasreplaced.wiki.gg/wiki/Available_Functions).

## Base-game achievement goals

These groups account for all **59 base-game achievements** on Steam. The
roadmap uses Pondbot milestones for the same kinds of accomplishments.
[Official achievement list](https://steamcommunity.com/achievements/2060160)

| Group | Reference goals | Planned Pondbot coverage |
| --- | ---: | --- |
| Programming and workspace | 7 | First execution, persistent loop, handled runtime failure, passing a function as a value, circular dependencies, bounded recursion failure, and a sizable workspace of scripts. |
| Cultivation | 8 | First plantings of the six crop types represented by bushes, carrots, trees, pumpkins, sunflowers and cacti, plus whole-field moisture and plant recovery. |
| Field and worker scale | 4 | First and maximum field expansion, first coordinated workers, and a full-capacity crew. |
| Specialty challenges | 8 | Full-size merged crop, reverse sorting, first maze generation, field-wide maze solve, repeat treasure relocation, first trail mode, long trail, and a trail that fills its board. |
| Production and efficiency | 24 | Introductory, cumulative, and timed goals for each of eight resource families represented by hay, wood, carrots, pumpkins, power, cactus, gold, and bones. |
| Cosmetics and playful goals | 5 | First and repeated playful actions, a garden companion interaction, first cosmetic, and coordinated outfits for several Pondbots. |
| Campaign mastery | 3 | Complete the research tree, earn a benchmark ranking, and complete a fully automated fresh-campaign run. |

Plan **16 benchmark formats** based on the reference categories. Provide a
one-worker and an open-capacity quota run for each of hay, wood, carrots,
pumpkins, sunflower power, cactus, and maze treasure. Add a growing-trail
resource run and a full fresh-campaign automation run. Start with local records
on isolated scenarios. Give every benchmark versioned starting tools,
inventory, field size, worker cap, seeds, termination rules, and scoring units.
[Benchmark categories and variants](https://thefarmerwasreplaced.wiki.gg/wiki/Leaderboard)

## Gameplay and workspace systems

- **Persistent campaign.** Add fields, plants, inventory, upgrades, and
  research saves. Keep the scored boards and their action targets available.
  Provide explicit reset choices for the field and for a fresh campaign,
  with an isolated snapshot for testing full automation. [Base campaign](https://store.steampowered.com/app/2060160/The_Farmer_Was_Replaced/), [Reset history](https://thefarmerwasreplaced.wiki.gg/wiki/Reset)
- **Progressive tools.** Unlock field size, new crops, richer readings,
  utilities, editor help, simulation, and worker capacity as the player finds a
  use for them. Add an all-language-features option for experienced players
  alongside the learning path. [Unlock descriptions](https://thefarmerwasreplaced.wiki.gg/wiki/Tooltips_Unlocks), [Developer update on language access](https://store.steampowered.com/news/app/2060160/view/529864539779367364)
- **Richer Python.** Extend arithmetic and numeric operations, iteration over
  values, indexing, lists, tuples, dictionaries, sets, general text values,
  membership, unpacking, scoped state, optional parameters, bounded recursion,
  and functions as values. Add utility functions and seedable randomness.
  Resolve imports through the saved garden workspace and report errors at
  their source lines. [Language reference](https://thefarmerwasreplaced.wiki.gg/wiki/Tooltips_Code), [Function behavior](https://thefarmerwasreplaced.wiki.gg/wiki/Functions), [Imports](https://thefarmerwasreplaced.wiki.gg/wiki/Import)
- **Script workspace.** Give players named reusable scripts and a way to work
  with more than one file. Add contextual signatures and help for unlocked
  tools, search within scripts, keyboard navigation, resizing, and optional
  editing of exported drafts with reload and conflict handling. Preserve the
  current goal-first editor, draft comparison, and side-by-side previews.
  [Code workspace](https://thefarmerwasreplaced.wiki.gg/wiki/First_Program),
  [External editor and workspace updates](https://steamcommunity.com/app/2060160/announcements/)
- **World and economy controls.** Add soil and entity readings, a general
  measurement action, items that can be counted and spent, crop and upgrade
  costs, replenishment and yield upgrades, action success results, and
  deliberately chosen edge rules for each challenge. [Reference functions](https://thefarmerwasreplaced.wiki.gg/wiki/Available_Functions)
- **Time, replay, and diagnostics.** Extend Check into isolated seeded
  simulation with configurable start state, batch execution, timing and yield
  profiles, and diffs across runs. Add field inspectors, faster logging,
  per-worker debugging, and scenario replays. [Seeded simulation](https://thefarmerwasreplaced.wiki.gg/wiki/Simulation), [Timing model](https://thefarmerwasreplaced.wiki.gg/wiki/Timing)
- **Rewards and discovery.** Add original cosmetics, unlockable interactions,
  a late-game discovery tied to the trail resource, a hidden cosmetic goal,
  and a local milestone log. Shared rankings become a
  follow-on once a verifier can replay submissions with the same rules.
  [Hats](https://thefarmerwasreplaced.wiki.gg/wiki/Hats), [Achievement goals](https://steamcommunity.com/achievements/2060160)

Seed trading and the old prestige reset belong to the reference game's legacy
releases. Current campaign work uses direct crop costs and isolated fresh-run
benchmarks. [Retired item economy](https://thefarmerwasreplaced.wiki.gg/wiki/Item_Costs), [Reset history](https://thefarmerwasreplaced.wiki.gg/wiki/Reset)

## Implementation order

Issues are grouped in the [Lily Code Garden automation roadmap milestone](https://github.com/votecoffee/FrogExplorer/milestone/1).

| Order | Work | Acceptance |
| --- | --- | --- |
| 1 | Persistent field and research tree [#1](https://github.com/votecoffee/FrogExplorer/issues/1) | **Pond campaign** supports reed-funded expansion and two research branches. Players can buy upgrades by hand or automate all three purchases with Python. East bank unlocks watermint as an alternative to marshroot on either bed. The field, crop choices, draft, and upgrades survive reload. Next, add further research tiers and campaign start options. |
| 2 | Python collections and script workspace [#2](https://github.com/votecoffee/FrogExplorer/issues/2) | Use a saved module and collections to survey a field. Report cyclic or invalid imports at the source, and exercise existing debugging and draft flows. |
| 3 | Crop logistics and specialty harvests [#3](https://github.com/votecoffee/FrogExplorer/issues/3) | Ship original goals and optional hints for irrigation, spacing, treatment, companions, merging, ranking, and sorting. Test resource costs, wrong harvest orders, and crop recovery. |
| 4 | Seeded mazes and growing trails [#4](https://github.com/votecoffee/FrogExplorer/issues/4) | Solve more than one seed, repeat a maze after passages change, and complete both a short and board-filling trail. |
| 5 | Parallel Pondbot programs [#5](https://github.com/votecoffee/FrogExplorer/issues/5) | Resolve competing actions deterministically, reproduce two-worker and larger crew runs, and show the active worker in the debugger. |
| 6 | Benchmarks and mastery goals [#6](https://github.com/votecoffee/FrogExplorer/issues/6) | Replay fixed scenarios with identical results at different render and playback speeds. Preserve live saves and verify quota, one-worker, specialist, and fresh-campaign goals. |

The first playable milestone is a small field where the harvest pays for a
larger field and a new crop. Preserve original boards, saves, goals, and
optional hints as later mechanics arrive. Run the existing Windows activity
smoke suite and add deterministic fixtures for each new rule. Measure large
fields and worker counts on Windows and the intended Linux and Pi targets
before choosing default capacities.

## Optional underground expansion

The Miner Was Replaced is a separate reference DLC. Candidate Pondbot challenges
include layered digging, hardness and drill upgrades, cave-in avoidance,
excavating coal, iron and quartz, rice on clay, bamboo production, recovering
buried crops, sorting and matching mushroom blocks, deduction from a hazard
grid, following underground treasure clues, and reconstructing a buried
structure. Include resource quotas, depth goals, block placement and color
construction, and underground-only benchmark runs if this branch is selected.
These candidates follow the base garden work. [DLC overview](https://store.steampowered.com/app/4521700/The_Miner_Was_Replaced/),
[Mining mechanics](https://thefarmerwasreplaced.wiki.gg/wiki/Mining),
[Mushrooms](https://thefarmerwasreplaced.wiki.gg/wiki/Mushrooms),
[Treasure paths](https://thefarmerwasreplaced.wiki.gg/wiki/Treasure_Map),
[Hazard deduction](https://thefarmerwasreplaced.wiki.gg/wiki/Dynamite),
[DLC milestones](https://steamcommunity.com/achievements/2060160)
