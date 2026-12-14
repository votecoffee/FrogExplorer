import json
from pathlib import Path
import struct
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
from build_windows_portable import unexpected_assets  # noqa: E402


class WindowsPortableAssets(unittest.TestCase):
    def test_only_embedded_textures_from_tracked_models_are_allowed(self):
        with tempfile.TemporaryDirectory() as folder:
            game = Path(folder)
            woodland = game / "assets/woodland"
            woodland.mkdir(parents=True)
            model = woodland / "chipmunk.glb"
            texture = woodland / "chipmunk_diffuse.jpg"
            pixels = b"native approved embedded JPEG"
            document = {
                "images": [{"bufferView": 0, "mimeType": "image/jpeg"}],
                "bufferViews": [{"buffer": 0, "byteLength": len(pixels)}],
            }
            header = json.dumps(document).encode()
            header += b" " * (-len(header) % 4)
            binary = pixels + b"\0" * (-len(pixels) % 4)
            model.write_bytes(
                struct.pack("<4sIII4s", b"glTF", 2, 28 + len(header) + len(binary), len(header), b"JSON")
                + header + struct.pack("<I4s", len(binary), b"BIN\0") + binary
            )
            texture.write_bytes(pixels)
            self.assertEqual(list(unexpected_assets(game, {model})), [])

            texture.write_bytes(b"an unrelated local JPEG")
            self.assertEqual(list(unexpected_assets(game, {model})), [texture])

            texture.write_bytes(pixels)
            unrelated = woodland / "downloaded_diffuse.jpg"
            unrelated.write_bytes(pixels)
            self.assertEqual(list(unexpected_assets(game, {model})), [unrelated])


if __name__ == "__main__":
    unittest.main()
