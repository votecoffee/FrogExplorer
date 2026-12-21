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
OPENPRONOUNCE_WEIGHTS = "onnx/model_int8.onnx"
# Hugging Face's CTC vocabulary uses ligatures and plain g for these sounds.
IPA = str.maketrans({"ʧ": "tʃ", "ʤ": "dʒ", "g": "ɡ"})
CTC_MARKERS = {"", "<blank>", "<pad>", "<s>", "</s>", "<unk>", "|"}


class RecordingError(Exception):
    """A problem with the current take or the local model files."""


def prepare_audio(raw, rate, channels):
    import numpy as np

    audio = np.frombuffer(raw, dtype="<i2").reshape(-1, channels).astype(np.float32) / 32768
    # Remove input offset before measuring or choosing a channel.
    audio -= audio.mean(axis=0, keepdims=True)
    # A two-channel input with opposite phase would vanish if averaged.
    audio = audio[:, np.mean(audio * audio, axis=0).argmax()]
    window = max(1, rate // 100)
    blocks = np.pad(audio, (0, (-len(audio)) % window)).reshape(-1, window)
    energy = np.sqrt(np.mean(blocks * blocks, axis=1))
    if float(energy.max()) < 0.0025:
        raise RecordingError("No clear speech signal. Check the input level and try again.")
    # Consecutive windows keep a mic click from becoming a recognizable take.
    sustained_peak = float(np.median(np.sort(energy)[-min(5, len(energy)):]))
    above_floor = energy >= max(0.0025, sustained_peak * 0.055)
    active = np.flatnonzero(np.convolve(above_floor.astype(int), np.ones(5, dtype=int), mode="full") >= 3)
    if not len(active):
        raise RecordingError("Only a brief sound was detected. Record the whole word.")
    active -= 2  # Convert the rolling-window index back to its center.
    audio = audio[max(0, (active[0] - 10) * window):(active[-1] + 11) * window]
    factor = math.gcd(rate, MODEL_RATE)
    if rate != MODEL_RATE:
        from scipy.signal import resample_poly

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


def ctc_phones(indices, token_for):
    phones = []
    for index, _ in groupby(indices):
        token = token_for(int(index)).strip()
        if token not in CTC_MARKERS:
            phones.append(unicodedata.normalize("NFC", token.translate(IPA)))
    return phones


def decode_pasketti(processor, model, audio):
    import torch

    inputs = processor(audio, sampling_rate=MODEL_RATE, return_tensors="pt")
    with torch.inference_mode():
        predicted = model(**inputs).logits.argmax(dim=-1)
    predicted = predicted.cpu()
    heard = processor.batch_decode(predicted, skip_special_tokens=True)[0]
    phones = ctc_phones(predicted[0].tolist(), processor.tokenizer.convert_ids_to_tokens)
    return heard, phones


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
    # Collapse repeats before removing CTC blanks so a repeated phone can be heard twice.
    phones = ctc_phones(logits[0].argmax(axis=-1), lambda index: tokens.get(index, ""))
    return " ".join(phones), phones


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
