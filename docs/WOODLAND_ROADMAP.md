# Woodland roadmap

## In the woodland

- Hills, hollows, and uneven banks shape the ground from Woodland Pond to
  Woodland Lake. A rocky creek runs below part of the trail and feeds the
  lake at its west inlet. Patchy sandstone and slate outcrops break up the
  steeper lake slopes. Watch small wakes form around creek stones and fade
  into the lake below layers of low clouds and high wisps.
- Tree roots follow the new slopes. Ferns, sedges, jewelweed, and red-osier
  dogwood grow along the creek, with wet gravel and sediment around the
  waterline. Bands of scouring rush occupy the damp bank while flowering
  American water-willow grows in the shallows beside it and in lake coves.
  Aquatic patches in the pond and lake vary in size from center to edge.
- Moss cushions follow the soil around roots and fallen logs. Bark flakes,
  branches, acorns, and pine cones sit among the leaf litter. Creek debris
  gathers in short strips above the water at bends.
- The optional hollow trunk stands between the trail and the creek, with its
  opening facing the trail. Copy `hollow-tree-trunk.glb` into
  `user://woodland/` to load it on that machine. In a standard Windows
  installation this directory is
  `%APPDATA%/Godot/app_userdata/FrogExplorer/woodland/`.

## Planned work

- [ ] Confirm the hollow trunk's source and license before including it in
  a shared build.

### Habitat allocations

- [ ] Map each habitat as a named area with explicit boundaries. Reuse the
  existing habitat registry and the terrain generator's basin, shoreline,
  and channel outlines where available. Mark transitions and smaller
  zones such as shallow water, wet banks, dry rises, and sheltered understory
  where they change what can live there. See the
  [habitat authoring guide](WOODLAND_HABITATS.md).
- [ ] Audit the starting pond marsh, wet meadow, Woodland Lake shoreline
  and basin, and the surrounding hardwood forest. Give each area a roster
  of locally appropriate plants, insects, and other animals. Record which
  species are already present, which need moving, and which are missing.
- [ ] Add allocations for habitats without their own mapped area or roster.
  Review the creek spring, riffles, and inlet, the lake's rocky slopes and
  ledges, and the conifer stands. Add separate allocations as Woodland
  Marsh and its reed bed, Maple Swamp, Sphagnum Bog, and future fen and
  cedar-swamp areas come online.
- [ ] Put the roster on the map. Assign plant colonies to suitable light,
  soil moisture, and water depths. Give animals and insects suitable
  spawn sites, shelter, and movement ranges. Record regular residents and
  occasional visitors so they can share edges and corridors where appropriate.
- [ ] Play through each area to check for missing groups, misplaced species,
  and gaps at habitat boundaries. Verify the intended species can be found
  through the Field Guide and that NPCs stay within their assigned habitat
  and movement rules.
