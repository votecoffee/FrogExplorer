"""Decode a short PCM take using the configured local phone recognizers."""

import argparse
from functools import partial
from itertools import groupby
import json
import math
import os
from pathlib import Path
import sys
import time
import unicodedata

MODEL_RATE = 16_000
MAX_SECONDS = 8.5
RMS_SIGNAL_FLOOR = 0.0025
RELATIVE_SIGNAL_FLOOR = 0.055
SIGNAL_WINDOW_SPAN = 5
ACTIVE_WINDOWS_REQUIRED = 3
MIN_BACKGROUND_WINDOWS = 75
BACKGROUND_EDGE_WINDOWS = 10
BACKGROUND_EDGE_RANK = 2
BACKGROUND_MARGIN = 1.7
EDGE_PADDING_WINDOWS = 18
OPENPRONOUNCE_WEIGHTS = "onnx/model_int8.onnx"
# Hugging Face's CTC vocabulary uses ligatures and plain g for these sounds.
IPA = str.maketrans({"ʧ": "tʃ", "ʤ": "dʒ", "g": "ɡ"})
CTC_MARKERS = {"", "<blank>", "<pad>", "<s>", "</s>", "|"}
UNCLEAR_PHONE = "?"
# A close runner-up signals ambiguity in the model output, separate from pronunciation.
MIN_PHONE_LOGIT_MARGIN = math.log(1.5)


class RecordingError(Exception):
    """A problem with the current take or the local model files."""


def speech_windows(energy):
    """Find a sustained signal in one channel using the game's capture rules."""
    import numpy as np

    ranked = np.sort(energy)
    if not ranked.size or ranked[-1] < RMS_SIGNAL_FLOOR:
        raise RecordingError("No clear speech signal. Check the input level and try again.")

    reference = ranked[-min(3, ranked.size)]
    signal_floor = max(RMS_SIGNAL_FLOOR, reference * RELATIVE_SIGNAL_FLOOR)
    background = 0.0
    if energy.size >= MIN_BACKGROUND_WINDOWS:
        start = np.sort(energy[:BACKGROUND_EDGE_WINDOWS])
        end = np.sort(energy[-BACKGROUND_EDGE_WINDOWS:])
        background = min(start[BACKGROUND_EDGE_RANK], end[BACKGROUND_EDGE_RANK])
    background_floor = background * BACKGROUND_MARGIN
    above_floor = energy >= max(signal_floor, background_floor)
    active = np.flatnonzero(np.convolve(above_floor, np.ones(SIGNAL_WINDOW_SPAN, dtype=int), mode="full")
                            >= ACTIVE_WINDOWS_REQUIRED)
    if not active.size:
        if background_floor > signal_floor:
            raise RecordingError(
                "The word did not stand out from the background sound. "
                "Try a quieter spot or move closer to the microphone."
            )
        raise RecordingError("Only a brief sound was detected. Record the whole word.")

    # A channel with louder steady noise should not beat a quieter word.
    clarity = reference / max(RMS_SIGNAL_FLOOR, background)
    return active - SIGNAL_WINDOW_SPAN // 2, clarity


def prepare_audio(raw, rate, channels):
    import numpy as np

    audio = np.frombuffer(raw, dtype="<i2").reshape(-1, channels).astype(np.float32) / 32768
    window = max(1, round(rate * 0.01))
    complete = len(audio) // window * window
    # Match the recorder: use variance over complete 10 ms windows to ignore input offset.
    energy = audio[:complete].reshape(-1, window, channels).std(axis=1)
    candidates = []
    problems = []
    for channel in range(channels):
        try:
            active, clarity = speech_windows(energy[:, channel])
            candidates.append((clarity, channel, active))
        except RecordingError as exc:
            problems.append(exc)
    if not candidates:
        # Diagnose the louder channel when neither had a sustained signal.
        loudest = int(energy.max(axis=0).argmax()) if complete else 0
        raise problems[loudest]

    _, channel, active = max(candidates, key=lambda candidate: candidate[0])
    start = max(0, (active[0] - EDGE_PADDING_WINDOWS) * window)
    end = (active[-1] + EDGE_PADDING_WINDOWS + 1) * window
    # Keep low-energy consonants near the word. Remove the selected channel's DC
    # offset after cropping so the speech model receives a centered waveform.
    audio = audio[start:end, channel].copy()
    audio -= audio.mean()
    if rate != MODEL_RATE:
        from scipy.signal import resample_poly

        factor = math.gcd(rate, MODEL_RATE)
        audio = resample_poly(audio, MODEL_RATE // factor, rate // factor)
    return audio


def load_pasketti(model_dir):
    import torch
    from transformers import Wav2Vec2Processor, WavLMForCTC

    torch.set_num_threads(min(4, os.cpu_count() or 1))
    options = {"local_files_only": True, "trust_remote_code": False}
    processor = Wav2Vec2Processor.from_pretrained(model_dir, **options)
    model = WavLMForCTC.from_pretrained(model_dir, use_safetensors=True, **options).eval()
    return partial(decode_pasketti, processor, model)


def ctc_phones(indices, token_for, margins=None):
    phones = []
    for index, run in groupby(enumerate(indices), key=lambda frame: frame[1]):
        token = token_for(int(index))
        token = token.strip() if token is not None else UNCLEAR_PHONE
        if token in CTC_MARKERS:
            continue
        if token == "<unk>" or UNCLEAR_PHONE in token:
            phones.append(UNCLEAR_PHONE)
            continue
        # CTC can peak on one frame. Treat the run as unclear only if no frame
        # strongly favors its winner, so ordinary lead-in and tail frames do not mask it.
        if margins is not None and all(margins[frame] < MIN_PHONE_LOGIT_MARGIN for frame, _ in run):
            phones.append(UNCLEAR_PHONE)
            continue
        phones.append(unicodedata.normalize("NFC", token.translate(IPA)))
    return phones


def decode_phone_logits(logits, token_for):
    import numpy as np

    ids = logits.argmax(axis=-1)
    best = np.take_along_axis(logits, ids[:, None], axis=-1)[:, 0]
    second = np.partition(logits, -2, axis=-1)[:, -2]
    phones = ctc_phones(ids, token_for, best - second)
    return " ".join(phones), phones


def decode_pasketti(processor, model, audio):
    import torch

    inputs = processor(audio, sampling_rate=MODEL_RATE, return_tensors="pt")
    with torch.inference_mode():
        logits = model(**inputs).logits[0].cpu().numpy()
    return decode_phone_logits(logits, processor.tokenizer.convert_ids_to_tokens)


def load_openpronounce(model_dir):
    import onnxruntime as ort

    options = ort.SessionOptions()
    options.intra_op_num_threads = min(4, os.cpu_count() or 1)
    options.inter_op_num_threads = 1
    session = ort.InferenceSession(
        str(model_dir / OPENPRONOUNCE_WEIGHTS),
        sess_options=options,
        providers=["CPUExecutionProvider"],
    )
    vocab = json.loads((model_dir / "vocab.json").read_text(encoding="utf-8"))
    tokens = {index: phone for phone, index in vocab.items()}
    return partial(decode_openpronounce, session, tokens)


def decode_openpronounce(session, tokens, audio):
    import numpy as np

    # The published graph takes a normalized 16 kHz waveform and emits CTC phone logits.
    waveform = ((audio - audio.mean()) / np.sqrt(audio.var() + 1e-7)).astype(np.float32)
    logits, = session.run(["logits"], {"input_values": waveform[None, :]})
    return decode_phone_logits(logits[0], tokens.get)


def recognizer(backend, model_dir, progress=None):
    decoder = None

    def recognize(audio):
        nonlocal decoder
        started = time.perf_counter()
        response = {"backend": backend}
        try:
            if decoder is None:
                weights = OPENPRONOUNCE_WEIGHTS if backend == "openpronounce" else "model.safetensors"
                if not (model_dir / weights).is_file():
                    raise RecordingError("Local model weights are missing.")
                load_decoder = load_openpronounce if backend == "openpronounce" else load_pasketti
                if progress is not None:
                    progress("loading", backend)
                decoder = load_decoder(model_dir)
            if progress is not None:
                progress("decoding", backend)
            heard, phones = decoder(audio)
            heard = unicodedata.normalize("NFC", " ".join(heard.translate(IPA).split()))
            if not heard:
                raise RecordingError("No speech sounds detected.")
            response.update(heard=heard, phones=phones, seconds=round(time.perf_counter() - started, 2))
        except RecordingError as exc:
            response["error"] = str(exc)
        except Exception as exc:
            # A failed backend leaves the other result available during comparison.
            print(f"{backend}: {type(exc).__name__}: {str(exc)[:1000]}", file=sys.stderr)
            response["error"] = "Could not run this recognizer. Check the local speech setup."
        return response

    return recognize


def read_recording(rate, channels, size):
    if not 8000 <= rate <= 192000 or channels not in (1, 2):
        raise RecordingError("Unsupported recording format.")
    stride = 2 * channels
    if size < 1 or size % stride or size > rate * stride * MAX_SECONDS:
        raise RecordingError("Recording length is outside the supported range.")
    raw = sys.stdin.buffer.read(size)
    if len(raw) != size:
        raise RecordingError("The recording transfer was interrupted.")
    return raw, rate, channels


def recognize_take(recognize, recording):
    try:
        return recognize(prepare_audio(*recording))
    except RecordingError as exc:
        return {"error": str(exc)}


def publish_progress(phase, backend):
    print(json.dumps({"progress": {"phase": phase, "backend": backend}}), flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", type=Path)
    parser.add_argument("rate", type=int)
    parser.add_argument("channels", type=int)
    parser.add_argument("size", type=int)
    parser.add_argument("--backend", choices=("pasketti", "openpronounce", "compare"), default="pasketti")
    parser.add_argument("--second-model", type=Path)
    parser.add_argument("--stream-partial", action="store_true", help="Send the compact result before the final comparison")
    parser.add_argument("--stream-progress", action="store_true", help="Send status while preparing, loading and decoding")
    parser.add_argument("--latest", type=int, nargs=3, metavar=("RATE", "CHANNELS", "SIZE"), help="Decode a second take with the same recognizer")
    args = parser.parse_args()
    if args.backend == "compare" and args.second_model is None:
        parser.error("--second-model is required for comparison")
    if args.latest and args.backend == "compare":
        parser.error("--latest requires a single recognizer")
    os.environ.update(HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1", HF_HUB_DISABLE_TELEMETRY="1")
    progress = publish_progress if args.stream_progress else None
    try:
        recording = read_recording(args.rate, args.channels, args.size)
        latest = read_recording(*args.latest) if args.latest else None
        if progress is not None:
            progress("preparing", "openpronounce" if args.backend == "compare" else args.backend)
        if latest is not None:
            recognize = recognizer(args.backend, args.model, progress)
            earlier_result = recognize_take(recognize, recording)
            print(json.dumps({"partial": earlier_result}, ensure_ascii=True), flush=True)
            response = {"takes": [earlier_result, recognize_take(recognize, latest)]}
        elif args.backend == "compare":
            audio = prepare_audio(*recording)
            compact = recognizer("openpronounce", args.second_model, progress)(audio)
            if args.stream_partial:
                print(json.dumps({"partial": compact}, ensure_ascii=True), flush=True)
            response = {"results": [recognizer("pasketti", args.model, progress)(audio), compact]}
        else:
            response = recognize_take(recognizer(args.backend, args.model, progress), recording)
    except RecordingError as exc:
        response = {"error": str(exc)}
    except (OSError, ImportError, RuntimeError, ValueError, TypeError, AttributeError, KeyError) as exc:
        print(f"{type(exc).__name__}: {str(exc)[:1000]}", file=sys.stderr)
        response = {"error": "The analyzer could not load. Check the local Python and model setup."}
    print(json.dumps(response, ensure_ascii=True), flush=True)


if __name__ == "__main__":
    main()
