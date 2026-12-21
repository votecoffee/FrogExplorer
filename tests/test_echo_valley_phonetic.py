"""Exercise the local speech worker without loading model weights."""
from array import array
from contextlib import redirect_stdout
import importlib.util
import io
import json
import math
from pathlib import Path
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
        self.assertEqual(speech.ctc_phones(ids, tokens.__getitem__), ["k", "k", "æ", "t", "tʃ", "tʃ"])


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
        self.assertLess(len(audio), 9000)
        self.assertGreater(float(abs(audio).max()), 0.01)
        self.assertLess(abs(float(audio.mean())), 0.0002)
