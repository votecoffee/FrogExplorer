"""Keep the offline field guide in step with the game's species roster."""

import json
from pathlib import Path
import re
import unittest


GAME = Path(__file__).resolve().parents[1] / "game"
PHOTO_DIR = GAME / "assets/woodland/field_guide"


class WoodlandFieldGuideTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.catalog = json.loads(
            (GAME / "data/woodland_field_guide.json").read_text(encoding="utf-8")
        )
        cls.entries = cls.catalog["entries"]

    def test_all_registered_species_and_playable_frogs_have_offline_cards(self):
        guide = (GAME / "scripts/woodland_field_guide.gd").read_text(encoding="utf-8")
        names = set()
        for section in ("PLANT_NAMES", "ANIMAL_NAMES", "FUNGUS_NAMES"):
            body = re.search(rf"const {section}\s*:=\s*\{{(.*?)\}}", guide, re.S)
            self.assertIsNotNone(body, section)
            names.update(re.findall(r':\s*"([^"]+)"', body.group(1)))
        roster = (GAME / "scripts/frog.gd").read_text(encoding="utf-8")
        frog_list = re.search(r"const SPECIES\s*=\s*\[(.*?)\]", roster, re.S)
        guide_frogs = re.search(r"const PLAYABLE_FROGS\s*:=\s*\[(.*?)\]", guide, re.S)
        frogs = set(re.findall(r'"name"\s*:\s*"([^"]+)"', frog_list.group(1)))
        self.assertEqual(frogs, set(re.findall(r'"([^"]+)"', guide_frogs.group(1))))
        reference = re.search(r"const REFERENCE_PLANTS\s*:=\s*\[(.*?)\]", guide, re.S)
        references = set(re.findall(r'"([^"]+)"', reference.group(1)))
        self.assertEqual(self.catalog["version"], 1)
        self.assertEqual(names | frogs | references, self.entries.keys())
        for name, entry in self.entries.items():
            with self.subTest(species=name):
                self.assertTrue(entry["scientific_name"].strip())
                blocks = entry["content"]
                text_titles = {b["title"] for b in blocks if b["type"] == "text" and b["text"].strip()}
                self.assertTrue({"Habitat", "Identification"} <= text_titles)
                self.assertTrue(any(b["type"] == "photo" for b in blocks))
                self.assertTrue(any(b["type"] == "link" and b["url"].startswith("https://") for b in blocks))

    def test_photo_files_and_identification_details(self):
        files = set()
        roles = {}
        for name, entry in self.entries.items():
            roles[name] = set()
            for photo in (b for b in entry["content"] if b["type"] == "photo"):
                with self.subTest(species=name, photo=photo["file"]):
                    filename = photo["file"]
                    self.assertRegex(filename, r"^[a-z0-9-]+\.jpg$")
                    self.assertNotIn(filename, files)
                    files.add(filename)
                    self.assertTrue(photo["credit"].strip())
                    self.assertTrue(photo["license"].strip())
                    self.assertTrue(photo["url"].startswith("https://"))
                    path = PHOTO_DIR / filename
                    self.assertLess(path.stat().st_size, 4 * 1024 * 1024)
                    with path.open("rb") as image:
                        self.assertEqual(image.read(2), b"\xff\xd8")
                    roles[name].add(photo.get("detail", "portrait"))
        self.assertEqual(files, {path.name for path in PHOTO_DIR.glob("*.jpg")})
        for name in ("Eastern gray squirrel", "Eastern chipmunk", "Muskrat",
                     "Virginia opossum", "White-tailed deer", "Eastern cottontail", "Golden retriever"):
            self.assertTrue({"track", "scat"} <= roles[name], name)
        self.assertTrue({"head", "scales"} <= roles["Black rat snake"])
        for name in ("White oak", "Paper birch", "Eastern white pine", "American sycamore"):
            self.assertTrue({"bark", "foliage", "fruit", "seed"} <= roles[name], name)
