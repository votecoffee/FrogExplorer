# Playable-character checks

A model can be used by Woodland NPCs and the Field Guide while it is being
prepared for play. The character picker, direct selection, and LAN host
all use the same availability check. The full roster keeps its existing
IDs for saved preferences and multiplayer. A saved character awaiting
approval loads the starting frog until the player picks a replacement or
their saved choice becomes available.

Before adding a woodland animal to [the controls profiles](../game/scripts/playable_wildlife.gd),
exercise it in Woodland Pond with the keyboard and gamepad. Add its case
to [the character smoke test](../game/scripts/character_smoke.gd).

- Check idle, walking or other ground movement, steering, slopes, and the
  transition back to idle. Match the feet, body motion, and speed to the animal.
- Bind X / Space to the species' jump, takeoff and landing, or an appropriate
  alternative. The painted turtle uses a shell tuck on land.
- Give A / V a usable sound and an accompanying visible action. Give Y / F
  a visible forage, sniff, peck, or catch action. Award a caught fly only for
  species with that behavior.
- Give B / G at least one distinct, interruptible or finite gesture suited to
  the species. Multiple moves rotate on repeated presses. Check the return
  to normal movement.
- Exercise swimming and climbing only where appropriate. Test water entry
  and exit, surface swimming or diving as specified, and trunk entry,
  movement, and release for climbers. Check flight and landing for birds.
  A chickadee can take off again when it reaches deep water.
- Check that the model, motions, and sound load in a packaged build, that
  the picker labels the actions, and that selection restores correctly.
  Keep the raw roster entries and save IDs stable.

The retriever uses surface paddling, the opossum uses surface swimming and
trunk climbing, the painted turtle dives, and waterfowl can dabble.
The turtle's synthesized hiss accompanies shell withdrawal. [Virginia
opossum species account](https://www.ncwildlife.gov/species/virginia-opossum)
· [Painted turtle withdrawal study](https://onlinelibrary.wiley.com/doi/full/10.1111/eth.13377)

For a new frog or toad, check the full shared motion library, call sound,
and applicable movement before enabling the entry in [the frog pilot](../game/scripts/frog.gd).
The startup smoke test verifies the existing frog motion libraries.
