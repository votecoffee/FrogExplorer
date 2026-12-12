# Woodland Field Guide

Press **O** or choose **Start → Field Guide** on a controller. **Nearby** starts
with the species closest to you. **All species** includes the plants,
animals, and fungi you can encounter, the playable frogs and toads, and
reference cards for additional woodland plants. **With notes** shows cards
with text, photos, or source links, including
any you add locally. Cycle through the lists with **Tab / LB**. Use
**Left / Right** to select a species and **Up / Down** to scroll its notes.
You can also click a species or scroll either pane with the mouse wheel.
**Esc / B** closes the guide.

Choose **Track species** or press **Enter / A** when the selected species is
present on the current map. The guide closes and the directional cue follows
the nearest match as you move or turn the camera. It shows distance and, when
needed, whether to look above or below. Reopening the guide selects the
tracked species so you can stop tracking it.
Each local player has their own tracking target, which clears on travel.

The cards describe real habitats and identification clues. Some have separate
photos of bark, leaves, flowers, fruits, cones, seeds, or spore-bearing
structures. Mammal cards include tracks and scat, and the black rat snake card
shows the head and body pattern. Group names such as **Ant** and **Fly** show
an identified example. The eastern chipmunk and gray squirrel cards label
the scat photographs with the observer's attribution. The
[photo credits](WOODLAND_FIELD_GUIDE_PHOTO_CREDITS.md) list the original
sources and licenses for the additional bundled photographs.

## Add your own content

Create a `field_guide` directory in FrogExplorer’s user data folder. On Windows
this is normally `%APPDATA%/Godot/app_userdata/FrogExplorer/field_guide/`. On
Linux it is `${XDG_DATA_HOME:-~/.local/share}/godot/app_userdata/FrogExplorer/field_guide/`.

Save a UTF-8 file named `entries.json` in that directory and put any photo files
in its `photos/` subdirectory. The game reloads the file whenever you open the
guide. Use the exact common name displayed in the game as the entry key.
Local content appears after any bundled content for that species. An optional
local scientific name takes precedence over the bundled one.

```json
{
  "version": 1,
  "entries": {
    "White oak": {
      "scientific_name": "Quercus alba",
      "content": [
        {
          "type": "text",
          "title": "My trail notes",
          "text": "Look for the big oak past the footbridge."
        },
        {
          "type": "photo",
          "file": "my-oak.jpg",
          "text": "The oak beside our trail.",
          "credit": "Your name"
        }
      ]
    }
  }
}
```

- Use `text` blocks for facts, habitat notes, questions, or observations.
  The title is optional.
- A `photo` block uses a JPG, PNG, or WebP filename without a directory.
  Keep each local photo under 4 MiB. Optional fields include `text` for the
  caption, `credit`, `license`, and `url` for the original source.
  Bundled photos may also declare a `detail` such as `bark`, `foliage`,
  `track`, or `scales` to describe the subject of the image.
- A `link` block takes a `title` and an HTTPS `url` for a reference or
  other media. Click the link to open it in your browser. Photos and text
  in the game work offline.

## Bundle entries in the game

Add entries to [the bundled catalog](../game/data/woodland_field_guide.json)
using the same format. Place photos in `game/assets/woodland/field_guide/` and
include the source and license in the entry and
[asset credits](../ASSET_CREDITS.md). The species names come from
[`woodland_field_guide.gd`](../game/scripts/woodland_field_guide.gd).
