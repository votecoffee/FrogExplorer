# Woodland Field Guide

At Woodland Pond, press **O** or choose **Start → Field Guide** on a
controller. Use **Left / Right** or the on-screen buttons to browse nearby
species, and **Up / Down** or the mouse wheel to scroll. Close with **Esc / B**.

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
- A `link` block takes a `title` and an HTTPS `url` for a reference or
  other media. Click the link to open it in your browser. Photos and text
  in the game work offline.

## Bundle entries in the game

Add entries to [the bundled catalog](../game/data/woodland_field_guide.json)
using the same format. Place photos in `game/assets/woodland/field_guide/` and
include the source and license in the entry and
[asset credits](../ASSET_CREDITS.md). The species names come from
[`woodland_field_guide.gd`](../game/scripts/woodland_field_guide.gd).
