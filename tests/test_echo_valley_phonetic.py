"""Exercise the local speech worker without loading model weights."""
from array import array
from contextlib import redirect_stdout
import importlib.util
import io
import json
import math
from pathlib import Path
from random import Random
import unittest
from unittest.mock import patch

WORKER = Path(__file__).resolve().parents[1] / "game/scripts/activities/echo_valley_phonetic.py"
spec = importlib.util.spec_from_file_location("echo_valley_phonetic", WORKER)
speech = importlib.util.module_from_spec(spec)
spec.loader.exec_module(speech)


class PhoneTokensTests(unittest.TestCase):
    def test_ctc_repeats_blank_and_affricates(self):
        tokens = ["<blank>", "k", "æ", "t", "|", "ʧ", "<unk>"]
        ids = [1, 1, 0, 1, 2, 2, 0, 3, 4, 5, 6, 5]
        self.assertEqual(speech.ctc_phones(ids, tokens.__getitem__), ["k", "k", "æ", "t", "tʃ", "?", "tʃ"])

    def test_model_unknown_tokens_and_missing_ids_remain_visible(self):
        tokens = {0: "<pad>", 1: "k", 2: "??", 3: "<unk>", 4: "t"}
        self.assertEqual(speech.ctc_phones([1, 2, 2, 0, 3, 0, 9, 4], tokens.get), ["k", "?", "?", "?", "t"])

    @unittest.skipUnless(importlib.util.find_spec("numpy"), "optional local speech dependency")
    def test_close_calls_are_retained_and_one_clear_frame_saves_a_ctc_run(self):
        import numpy as np

        tokens = ["<blank>", "k", "æ", "t"]
        logits = np.array([
            [4.0, 1.0, 0.0, 0.0],
            [0.0, 2.2, 2.0, 0.0],
            [0.0, 2.8, 2.1, 0.0],
            [0.0, 1.0, 1.2, 0.0],
            [0.0, 1.4, 1.4, 2.0],
            [0.0, 1.5, 2.1, 2.1],
            [0.0, 1.0, 1.2, 0.0],
        ])
        heard, phones = speech.decode_phone_logits(logits, tokens.__getitem__)
        self.assertEqual(phones, ["k", "?", "t", "?"])
        self.assertEqual(heard, "k ? t ?")


class WorkerProgressTests(unittest.TestCase):
    @staticmethod
    def _run_worker(arguments):
        output = io.StringIO()

        def decoder(_audio):
            return "k æ t", ["k", "æ", "t"]

        with (
            patch("sys.argv", ["worker", "model", "16000", "1", "3200", *arguments]),
            patch.dict("os.environ", {}),
            patch.object(speech, "read_recording", return_value=(b"pcm", 16000, 1)),
            patch.object(speech, "prepare_audio", return_value="waveform"),
            patch.object(Path, "is_file", return_value=True),
            patch.object(speech, "load_openpronounce", return_value=decoder) as compact,
            patch.object(speech, "load_pasketti", return_value=decoder) as pasketti,
            redirect_stdout(output),
        ):
            speech.main()
        return [json.loads(line) for line in output.getvalue().splitlines()], compact.call_count, pasketti.call_count

    def test_paired_progress_loads_once_and_keeps_the_earlier_result(self):
        messages, compact, pasketti = self._run_worker([
            "--backend", "openpronounce", "--latest", "16000", "1", "3200", "--stream-progress",
        ])
        self.assertEqual((compact, pasketti), (1, 0))
        self.assertEqual([message.get("progress", {}).get("phase") for message in messages],
                         ["preparing", "loading", "decoding", None, "decoding", None])
        self.assertEqual(messages[3]["partial"], messages[-1]["takes"][0])
        self.assertEqual(messages[4]["progress"]["backend"], "openpronounce")

    def test_compare_marks_each_model_and_preserves_legacy_output(self):
        arguments = ["--backend", "compare", "--second-model", "compact", "--stream-partial"]
        messages, compact, pasketti = self._run_worker([*arguments, "--stream-progress"])
        self.assertEqual((compact, pasketti), (1, 1))
        self.assertEqual([message["progress"]["phase"] for message in messages if "progress" in message],
                         ["preparing", "loading", "decoding", "loading", "decoding"])
        self.assertEqual([message["progress"]["backend"] for message in messages if "progress" in message],
                         ["openpronounce", "openpronounce", "openpronounce", "pasketti", "pasketti"])
        self.assertEqual(messages[3]["partial"]["backend"], "openpronounce")
        self.assertEqual([result["backend"] for result in messages[-1]["results"]],
                         ["pasketti", "openpronounce"])
        legacy, _, _ = self._run_worker(arguments)
        self.assertEqual([set(message) for message in legacy], [{"partial"}, {"results"}])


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
        self.assertLess(len(audio), 10500)
        self.assertGreater(float(abs(audio).max()), 0.01)
        self.assertLess(abs(float(audio.mean())), 0.0002)

    def test_steady_background_without_a_word_is_rejected(self):
        rng = Random(17)
        samples = array("h", (rng.randrange(-460, 461) for _ in range(16000)))
        with self.assertRaisesRegex(speech.RecordingError, "background sound"):
            speech.prepare_audio(samples.tobytes(), 16000, 1)

    def test_quieter_clear_stereo_channel_beats_louder_noisy_channel(self):
        rng = Random(19)
        samples = array("h")
        for index in range(16000):
            envelope = 1 if 4800 <= index < 10100 else 0
            voice = round(700 * envelope * math.sin(index * 2 * math.pi * 220 / 16000))
            loud = round(5200 * envelope * math.sin(index * 2 * math.pi * 180 / 16000))
            samples.extend((voice + rng.randrange(-140, 141), loud + rng.randrange(-3100, 3101)))
        audio = speech.prepare_audio(samples.tobytes(), 16000, 2)
        self.assertGreater(float(abs(audio).max()), 0.02)
        self.assertLess(float(abs(audio).max()), 0.03)
        self.assertLess(len(audio), 14500)

    def test_crop_keeps_quiet_sounds_before_and_after_the_louder_body(self):
        samples = array("h", [0] * 24000)
        for index in range(9000, 12000):
            samples[index] = round(11000 * math.sin(index * 2 * math.pi * 220 / 16000))
        for start in (6500, 13000):
            for index in range(start, start + 1400):
                samples[index] = 160 if index % 2 == 0 else -160
        audio = speech.prepare_audio(samples.tobytes(), 16000, 1)
        body = [index for index, sample in enumerate(audio) if abs(sample) > 0.1]
        for edge in (audio[:body[0]], audio[body[-1] + 1:]):
            self.assertGreaterEqual(sum(0.004 < abs(sample) < 0.008 for sample in edge), 1400)
        self.assertLess(len(audio), len(samples))
