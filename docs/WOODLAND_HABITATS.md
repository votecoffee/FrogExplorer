# Woodland NPC habitats

An NPC has a named habitat area and a movement rule. The area describes the
landscape it occupies, such as marsh, meadow, freshwater lakeshore, or
hardwood forest. Its movement rule says which parts of that area it can use.
A dragonfly can fly over a marsh pool, a water strider stays on the surface,
and a cottontail stays on dry footing. Birds and amphibians with authored dives
or shore transitions retain those phases.

The shipped [habitat map](../game/data/woodland_habitats.json) marks the
starting pond marsh and meadow and the Woodland Lake shoreline and basin.
The rest of the map uses the hardwood forest assignment. The area categories
are informed by [New York's descriptions of ecological communities](https://gisservices.dec.ny.gov/gis/erm/naturalHeritageCommunities.html).

## Designate an area

Add a region with a unique `id`, a `type` such as `swamp`,
`great_lakes_shore`, or `hardwood_forest`, and a polygon of `[x, z]` points in
Woodland-local metres. Use a simple polygon and let the game close the last
edge. List more specific overlapping areas first so they get priority at
spawn. An actor keeps its assigned area as it moves. Two named areas can
overlap where their edges meet.

For procedural terrain, call `world.wildlife_habitats.register_region(id, type,
contains)` before spawning the NPCs. The containment function takes a
Woodland-local `Vector2`. Use a map generator's own habitat query here so
animal boundaries follow edits to the landscape. Set `habitat_id` on a
resident record before its first pose to opt into a specific area. The
actor exposes the resolved `habitat_id` and `habitat_type` as metadata.

Place homes on terrain the species can use. A dry-land animal needs room
for its body on the bank. Aquatic species need enough depth, and flying
insects keep vertical clearance above the actual surface, including sloped
creek water. At runtime, the game samples longer steps at 12 cm intervals and
clips the movement at the first detected boundary. These constraints apply to NPCs. Player
controls still allow exploration across habitats.

## Verify

With the Windows Godot executable and installed game path, run

```powershell
& $Godot --headless --path $GamePath --script res://scripts/woodland_habitat_smoke.gd -- --test-session --no-ros
```

The smoke checks a flooded strip, a concave habitat boundary, translated
terrain, and several complete patrol cycles in the real Woodland scene.
