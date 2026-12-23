"""Keep the offline field guide in step with the game's species roster."""

import json
from pathlib import Path
import re
import unittest


GAME = Path(__file__).resolve().parents[1] / "game"
PHOTO_DIR = GAME / "assets/woodland/field_guide"
ILLUSTRATED_OPTIONAL_CARDS = {
    "Acorn weevil", "American black bear", "American kestrel", "American mink", "American red squirrel", "Aphid",
    "Bald eagle", "Barn owl", "Barn swallow", "Blue jay", "Bobcat", "Canada lynx", "Caribou",
    "Channel catfish", "Cicada", "Coyote", "Crow", "Eastern bluebird", "Eastern fox squirrel",
    "Eastern diamondback rattlesnake", "Eastern screech owl", "Elk", "Field mouse", "Garden snail", "Grasshopper", "Gray wolf",
    "Groundhog", "Honey bee", "House cricket", "House sparrow", "Jewel beetle", "Katydid",
    "Lady beetle", "Largemouth bass", "Moose", "Mosquito", "Mute swan", "North American beaver",
    "North American porcupine", "North American river otter", "Northern cardinal", "Northern pike",
    "Peregrine falcon", "Pileated woodpecker", "Pine marten", "Praying mantis", "Quail",
    "Raccoon", "Rainbow trout", "Red fox", "Red-headed woodpecker", "Red-tailed hawk",
    "Ruby-throated hummingbird", "Sandhill crane", "Striped skunk", "Sturgeon", "Wolf spider",
    "Wood duck", "Yellow garden spider",
}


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

    def test_downloaded_wildlife_notes_use_registered_names(self):
        guide = (GAME / "scripts/woodland_field_guide.gd").read_text(encoding="utf-8")
        roster = re.search(r"const OPTIONAL_ANIMAL_NAMES\s*:=\s*\{(.*?)\}", guide, re.S)
        self.assertIsNotNone(roster)
        names = set(re.findall(r':\s*"([^"]+)"', roster.group(1)))
        notes = self.catalog["optional_entries"]
        sourced_names = {"Caribou", "Eastern fox squirrel", "Red-headed woodpecker"} | ILLUSTRATED_OPTIONAL_CARDS
        self.assertLessEqual(sourced_names, notes.keys())
        self.assertLessEqual(notes.keys(), names)
        self.assertTrue(notes.keys().isdisjoint(self.entries))
        for name, entry in notes.items():
            with self.subTest(species=name):
                self.assertTrue(any(
                    block["type"] == "text" and block["text"].strip()
                    for block in entry["content"]
                ))
        for name in sourced_names:
            with self.subTest(species=name):
                entry = notes[name]
                self.assertTrue(entry["scientific_name"].strip())
                self.assertTrue(any(
                    block["type"] == "link" and block["url"].startswith("https://")
                    for block in entry["content"]
                ))

    def test_illustrated_optional_cards_have_habitat_identification_and_a_photo(self):
        for name in ILLUSTRATED_OPTIONAL_CARDS:
            with self.subTest(species=name):
                blocks = self.catalog["optional_entries"][name]["content"]
                titles = {block["title"] for block in blocks
                          if block["type"] == "text" and block["text"].strip()}
                self.assertLessEqual({"Habitat", "Identification"}, titles)
                self.assertTrue(any(block["type"] == "photo" for block in blocks))

    def test_photo_files_and_identification_details(self):
        files = set()
        roles = {}
        for name, entry in (self.entries | self.catalog["optional_entries"]).items():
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
        for name in ("White oak", "Paper birch", "Eastern white pine", "American sycamore",
                     "Eastern cottonwood", "Black spruce"):
            self.assertTrue({"bark", "foliage", "fruit", "seed"} <= roles[name], name)
