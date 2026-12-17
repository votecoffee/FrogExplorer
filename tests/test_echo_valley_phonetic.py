"""Exercise the local speech worker without loading model weights."""
from array import array
import importlib.util
import math
from pathlib import Path
import unittest

WORKER = Path(__file__).resolve().parents[1] / "game/scripts/activities/echo_valley_phonetic.py"
spec = importlib.util.spec_from_file_location("echo_valley_phonetic", WORKER)
speech = importlib.util.module_from_spec(spec)
spec.loader.exec_module(speech)


class PhoneTokensTests(unittest.TestCase):
    def test_ctc_repeats_blank_and_affricates(self):
        tokens = ["<blank>", "k", "æ", "t", "|", "ʧ", "<unk>"]
        ids = [1, 1, 0, 1, 2, 2, 0, 3, 4, 5, 6, 5]
        self.assertEqual(speech.ctc_phones(ids, tokens.__getitem__), ["k", "k", "æ", "t", "tʃ", "tʃ"])


@unittest.skipUnless(
    importlib.util.find_spec("numpy") and importlib.util.find_spec("scipy"),
    "optional local speech dependencies",
)
class AudioPreparationTests(unittest.TestCase):
    def test_offset_and_isolated_pop_do_not_decode_as_a_word(self):
        offset = array("h", [3000] * 8000)
        with self.assertRaisesRegex(speech.RecordingError, "No clear speech"):
            speech.prepare_audio(offset.tobytes(), 16000, 1)
        pop = array("h", [0] * 8000)
        pop[1000] = 26000
        pop[1001] = -26000
        with self.assertRaisesRegex(speech.RecordingError, "brief sound"):
            speech.prepare_audio(pop.tobytes(), 16000, 1)

    def test_quiet_opposite_phase_input_keeps_the_utterance_and_trims_edges(self):
        samples = array("h")
        for index in range(16000):
            voice = (
                round(360 * math.sin(index * 2 * math.pi * 220 / 16000))
                if 5200 <= index < 9200
                else 0
            )
            samples.extend((voice + 400, -voice + 400))
        audio = speech.prepare_audio(samples.tobytes(), 16000, 2)
        self.assertGreater(len(audio), 4000)
        self.assertLess(len(audio), 9000)
        self.assertGreater(float(abs(audio).max()), 0.01)
        self.assertLess(abs(float(audio.mean())), 0.0002)
