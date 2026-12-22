"""Exercise the local speech worker without loading model weights."""
from array import array
from contextlib import redirect_stdout
import importlib.util
import io
import json
import math
from pathlib import Path
from random import Random
import runpy
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch
import wave

WORKER = Path(__file__).resolve().parents[1] / "game/scripts/activities/echo_valley_phonetic.py"
spec = importlib.util.spec_from_file_location("echo_valley_phonetic", WORKER)
speech = importlib.util.module_from_spec(spec)
spec.loader.exec_module(speech)


class EnrollmentAudioTests(unittest.TestCase):
    def test_sentence_length_wav_reaches_worker_with_the_same_limit(self):
        benchmark = runpy.run_path(str(WORKER.parents[3] / "scripts/benchmark_echo_valley_speech.py"))
        rate = 16000
        with TemporaryDirectory() as folder:
            path = Path(folder) / "sentence.wav"
            with wave.open(str(path), "wb") as clip:
                clip.setparams((1, 2, rate, 0, "NONE", "not compressed"))
                clip.writeframes(bytes(2 * rate * 15))
            rate, channels, pcm = benchmark["read_pcm"](path)
            self.assertEqual(speech.recording_format([rate, channels, len(pcm)]), (rate, channels, len(pcm)))
            self.assertEqual(benchmark["MAX_WAV_SECONDS"], speech.MAX_SECONDS)
            with wave.open(str(path), "wb") as clip:
                clip.setparams((1, 2, rate, 0, "NONE", "not compressed"))
                clip.writeframes(bytes(2 * rate * 16))
            with self.assertRaises(ValueError):
                benchmark["read_pcm"](path)
            with self.assertRaises(speech.RecordingError):
                speech.recording_format([rate, channels, 2 * rate * 16])


class VoiceTrainingTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.training = runpy.run_path(str(WORKER.with_name("echo_valley_voice_training.py")))

    def test_check_requires_a_measurable_gain_without_large_individual_regressions(self):
        improves = self.training["improves_on_check"]
        self.assertTrue(improves([4, 3, 2], [2, 2, 2], 100))
        self.assertFalse(improves([4, 3, 2], [1, 5, 1], 100))
        self.assertFalse(improves([4, 3, 2], [3, 3, 2], 100))
        self.assertEqual(self.training["distance"](["k", "æ", "t"], ["k", "ɛ"]), 2)

    def test_reviewed_tokens_use_the_model_vocabulary(self):
        ids = self.training["target_ids"]
        vocab = {"<pad>": 0, "ɡ": 1, "ɚ": 2, "tʃ": 3}
        self.assertEqual(ids("g ɝ t͡ʃ", vocab), [1, 2, 3])
        with self.assertRaises(self.training["speech"].RecordingError):
            ids("n ?", vocab)

    @unittest.skipUnless(importlib.util.find_spec("numpy"), "optional local speech dependency")
    def test_incompatible_or_corrupt_adjustment_falls_back_to_the_shared_model(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "onnx").mkdir()
            (root / speech.OPENPRONOUNCE_WEIGHTS).write_bytes(b"first model")
            (root / "vocab.json").write_text("{}", encoding="utf-8")
            file = root / "voice-profile.json"
            profile = {
                "version": speech.VOICE_PROFILE_VERSION, "base": speech.openpronounce_fingerprint(root),
                "scale": [1.0, 1.15], "offset": [0.0, -0.5],
            }
            file.write_text(json.dumps(profile), encoding="utf-8")
            self.assertIsNotNone(speech.voice_adjustment(file, root, 2))
            self.assertIsNone(speech.voice_adjustment(file, root, 3))
            file.write_text(json.dumps(dict(profile, offset=[0.0, 100])), encoding="utf-8")
            self.assertIsNone(speech.voice_adjustment(file, root, 2))
            file.write_text(json.dumps(profile), encoding="utf-8")
            (root / speech.OPENPRONOUNCE_WEIGHTS).write_bytes(b"different model")
            self.assertIsNone(speech.voice_adjustment(file, root, 2))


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


class RecognizerFailureTests(unittest.TestCase):
    def test_missing_weights_yields_a_model_error(self):
        with patch.object(Path, "is_file", return_value=False):
            result = speech.recognizer("pasketti", Path("missing"))("waveform")
        self.assertEqual(result, {"backend": "pasketti", "error": "Local model weights are missing.",
                                  "model_error": True})

    def test_an_empty_decode_is_not_a_model_error(self):
        with (
            patch.object(Path, "is_file", return_value=True),
            patch.object(speech, "load_pasketti", return_value=lambda _audio: ("", [])),
        ):
            result = speech.recognizer("pasketti", Path("model"))("waveform")
        self.assertEqual(result, {"backend": "pasketti", "error": "No speech sounds detected."})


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


class WorkerSessionTests(unittest.TestCase):
    @staticmethod
    def _request(payload, latest=None, backend=None):
        request = {"recording": [16000, 1, len(payload)]}
        if backend is not None:
            request["backend"] = backend
        if latest is not None:
            request["latest"] = [16000, 1, len(latest)]
        return json.dumps(request).encode("utf-8") + b"\n" + payload + (latest or b"")

    def test_consecutive_single_and_paired_requests_reuse_the_decoder(self):
        requests = self._request(b"t\n") + self._request(b"k\x00", b"p\r")
        responses = io.StringIO()
        decoded = []

        def decoder(audio):
            decoded.append(audio)
            return "k æ t", ["k", "æ", "t"]

        with (
            patch("sys.argv", ["worker", "model", "--session", "--backend", "openpronounce", "--stream-progress"]),
            patch("sys.stdin", io.TextIOWrapper(io.BytesIO(requests))),
            patch.dict("os.environ", {}),
            patch.object(Path, "is_file", return_value=True),
            patch.object(speech, "prepare_audio", side_effect=lambda raw, _rate, _channels: raw),
            patch.object(speech, "load_openpronounce", return_value=decoder) as loader,
            redirect_stdout(responses),
        ):
            speech.main()
        self.assertEqual(loader.call_count, 1)
        self.assertEqual(decoded, [b"t\n", b"k\x00", b"p\r"])
        rows = [json.loads(line) for line in responses.getvalue().splitlines()]
        self.assertEqual([r["progress"]["phase"] for r in rows if "progress" in r],
                         ["preparing", "loading", "decoding", "preparing", "decoding", "decoding"])
        self.assertEqual([row["partial"] for row in rows if "partial" in row], rows[-1]["takes"][:1])

    def test_a_wrong_length_closes_the_session_without_consuming_another_request(self):
        stream = self._request(b"a") + self._request(b"ok")
        responses = io.StringIO()
        with (
            patch("sys.stdin", io.TextIOWrapper(io.BytesIO(stream))),
            patch.object(speech, "prepare_audio") as prepare,
            redirect_stdout(responses),
        ):
            speech.run_session("pasketti", {}, None, False)
        self.assertEqual(json.loads(responses.getvalue()),
                         {"error": "Recording length is outside the supported range.", "restart": True})
        prepare.assert_not_called()

    def test_session_selects_each_recognizer_without_reloading_for_retakes(self):
        requests = b"".join([
            self._request(b"01", backend="openpronounce"),
            self._request(b"01", backend="pasketti"),
            self._request(b"01", b"02", backend="openpronounce"),
            self._request(b"02", backend="pasketti"),
        ])
        responses = io.StringIO()
        decoded = []

        def decode(backend, audio):
            decoded.append((backend, audio))
            return "k æ t", ["k", "æ", "t"]

        with (
            patch("sys.argv", ["worker", "large", "--session", "--backend", "compare",
                              "--second-model", "small", "--stream-partial", "--stream-progress"]),
            patch("sys.stdin", io.TextIOWrapper(io.BytesIO(requests))),
            patch.dict("os.environ", {}),
            patch.object(Path, "is_file", return_value=True),
            patch.object(speech, "prepare_audio", side_effect=lambda raw, _rate, _channels: raw),
            patch.object(speech, "load_openpronounce", return_value=lambda audio: decode("openpronounce", audio)) as small,
            patch.object(speech, "load_pasketti", return_value=lambda audio: decode("pasketti", audio)) as large,
            redirect_stdout(responses),
        ):
            speech.main()
        self.assertEqual((small.call_count, large.call_count), (1, 1))
        self.assertEqual(decoded, [("openpronounce", b"01"), ("pasketti", b"01"),
                                   ("openpronounce", b"01"), ("openpronounce", b"02"), ("pasketti", b"02")])
        rows = [json.loads(line) for line in responses.getvalue().splitlines()]
        self.assertEqual([row["backend"] for row in rows if "heard" in row], ["openpronounce", "pasketti", "pasketti"])
        self.assertEqual([row["partial"]["backend"] for row in rows if "partial" in row], ["openpronounce"])
        self.assertEqual([take["backend"] for row in rows for take in row.get("takes", [])],
                         ["openpronounce", "openpronounce"])

    def test_session_rejects_unconfigured_or_invalid_recognizers(self):
        for backend in ("pasketti", "compare", ["openpronounce"]):
            with self.subTest(backend=backend):
                responses = io.StringIO()
                requests = self._request(b"ab", backend=backend) + self._request(b"cd")
                recognize = unittest.mock.Mock()
                with (
                    patch("sys.stdin", io.TextIOWrapper(io.BytesIO(requests))) as stream,
                    redirect_stdout(responses),
                ):
                    speech.run_session("openpronounce", {"openpronounce": recognize}, None, False)
                    self.assertEqual(stream.buffer.read(), b"ab" + self._request(b"cd"))
                self.assertEqual(json.loads(responses.getvalue()), {
                    "error": "The requested recognizer is not configured for this session.", "restart": True,
                })
                recognize.assert_not_called()

    def test_compare_reuses_both_decoders_and_streams_each_compact_result(self):
        responses = io.StringIO()
        stream = self._request(b"a\n") * 2

        def decoder(_audio):
            return "k æ t", ["k", "æ", "t"]

        with (
            patch("sys.argv", ["worker", "large", "--session", "--backend", "compare",
                              "--second-model", "small", "--stream-partial", "--stream-progress"]),
            patch("sys.stdin", io.TextIOWrapper(io.BytesIO(stream))),
            patch.dict("os.environ", {}),
            patch.object(Path, "is_file", return_value=True),
            patch.object(speech, "prepare_audio", return_value="waveform"),
            patch.object(speech, "load_openpronounce", return_value=decoder) as small,
            patch.object(speech, "load_pasketti", return_value=decoder) as large,
            redirect_stdout(responses),
        ):
            speech.main()
        self.assertEqual((small.call_count, large.call_count), (1, 1))
        rows = [json.loads(line) for line in responses.getvalue().splitlines()]
        self.assertEqual([r["partial"]["backend"] for r in rows if "partial" in r], ["openpronounce", "openpronounce"])
        self.assertEqual(len([row for row in rows if "results" in row]), 2)


@unittest.skipUnless(importlib.util.find_spec("numpy"), "optional local speech dependency")
class AudioPreparationTests(unittest.TestCase):
    def test_rate_conversion_retains_duration_and_impulse_position(self):
        import numpy as np

        for rate in (8000, 11025, 16000, 22050, 44100, 48000, 96000, 192000):
            with self.subTest(rate=rate):
                audio = np.zeros(rate + 1, dtype=np.float32)
                impulse = rate // 2
                audio[impulse] = 1
                output = speech.resample_for_model(audio, rate)
                self.assertEqual(output.size, (audio.size * speech.MODEL_RATE + rate - 1) // rate)
                self.assertEqual(output.dtype, np.float32)
                self.assertEqual(int(output.argmax()), round(impulse * speech.MODEL_RATE / rate))

    def test_conversion_keeps_the_voice_band_and_rejects_aliases(self):
        import numpy as np

        rate = 44100
        seconds = np.arange(rate // 4) / rate
        for frequency, limit in ((6500, 0.015), (12000, 0.003)):
            with self.subTest(frequency=frequency):
                audio = np.sin(2 * np.pi * frequency * seconds).astype(np.float32)
                output = speech.resample_for_model(audio, rate)[64:-64]
                expected = (np.sin(2 * np.pi * frequency *
                                   np.arange(64, 64 + output.size) / speech.MODEL_RATE)
                            if frequency < speech.MODEL_RATE / 2 else 0)
                self.assertLess(float(np.sqrt(np.mean((output - expected) ** 2))), limit)

    def test_non_model_rate_takes_need_only_numpy_for_preparation(self):
        rate = 48000
        samples = array("h", (
            round(6000 * math.sin(index * 2 * math.pi * 220 / rate))
            for index in range(rate // 3)
        ))
        with patch.dict("sys.modules", {"scipy": None, "scipy.signal": None}):
            audio = speech.prepare_audio(samples.tobytes(), rate, 1)
        self.assertGreater(float(abs(audio).max()), 0.15)
        self.assertEqual(len(audio), math.ceil(len(samples) * speech.MODEL_RATE / rate))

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
