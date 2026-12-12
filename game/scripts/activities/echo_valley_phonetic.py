"""Decode one short in-memory PCM recording using a local Pasketti snapshot."""

import argparse
import json
import math
import os
from pathlib import Path
import sys
import time
import unicodedata

MODEL_RATE = 16_000
MAX_SECONDS = 8.5
# Hugging Face's CTC vocabulary uses ligatures and plain g for these sounds.
IPA = str.maketrans({"ʧ": "tʃ", "ʤ": "dʒ", "g": "ɡ"})


class RecordingError(Exception):
    """A problem with the current take or the local model files."""


def prepare_audio(raw, rate, channels):
    import numpy as np
    from scipy.signal import resample_poly

    audio = np.frombuffer(raw, dtype="<i2").reshape(-1, channels).astype(np.float32) / 32768
    # A two-channel input with opposite phase would vanish if averaged.
    audio = audio[:, np.mean(audio * audio, axis=0).argmax()]
    window = max(1, rate // 100)
    blocks = np.pad(audio, (0, (-len(audio)) % window)).reshape(-1, window)
    energy = np.sqrt(np.mean(blocks * blocks, axis=1))
    active = np.flatnonzero(energy >= max(0.0025, float(energy.max()) * 0.055))
    if not len(active):
        raise RecordingError("No clear speech signal. Try another take.")
    audio = audio[max(0, (active[0] - 10) * window):(active[-1] + 11) * window]
    factor = math.gcd(rate, MODEL_RATE)
    if rate != MODEL_RATE:
        audio = resample_poly(audio, MODEL_RATE // factor, rate // factor)
    return audio


def decode(model_dir, audio):
    # During analysis load only explicit local files. Audio never reaches a service.
    os.environ.update(HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1", HF_HUB_DISABLE_TELEMETRY="1")
    import torch
    from transformers import AutoModelForCTC, AutoProcessor

    torch.set_num_threads(min(4, os.cpu_count() or 1))
    options = {"local_files_only": True, "trust_remote_code": False}
    processor = AutoProcessor.from_pretrained(model_dir, **options)
    model = AutoModelForCTC.from_pretrained(model_dir, use_safetensors=True, **options).eval()
    inputs = processor(audio, sampling_rate=MODEL_RATE, return_tensors="pt")
    with torch.inference_mode():
        predicted = model(**inputs).logits.argmax(dim=-1)
    decoded = processor.batch_decode(predicted.cpu(), skip_special_tokens=True)[0]
    return unicodedata.normalize("NFC", " ".join(decoded.translate(IPA).split()))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", type=Path)
    parser.add_argument("rate", type=int)
    parser.add_argument("channels", type=int)
    parser.add_argument("size", type=int)
    args = parser.parse_args()
    started = time.perf_counter()
    try:
        if not 8000 <= args.rate <= 192000 or args.channels not in (1, 2):
            raise RecordingError("Unsupported recording format.")
        stride = 2 * args.channels
        if args.size < 1 or args.size % stride or args.size > args.rate * stride * MAX_SECONDS:
            raise RecordingError("Recording length is outside the supported range.")
        raw = sys.stdin.buffer.read(args.size)
        if len(raw) != args.size:
            raise RecordingError("The recording transfer was interrupted.")
        if not (args.model / "model.safetensors").is_file():
            raise RecordingError("Local Pasketti model files are missing.")
        audio = prepare_audio(raw, args.rate, args.channels)
        heard = decode(args.model, audio)
        if not heard:
            raise RecordingError("The model did not detect any speech sounds. Try another take.")
        response = {"heard": heard, "seconds": round(time.perf_counter() - started, 2)}
    except RecordingError as exc:
        response = {"error": str(exc)}
    except (OSError, ImportError, RuntimeError, ValueError, TypeError, AttributeError, KeyError) as exc:
        print(f"{type(exc).__name__}: {str(exc)[:1000]}", file=sys.stderr)
        response = {"error": "The analyzer could not load. Check the local Python and model setup."}
    print(json.dumps(response, ensure_ascii=True), flush=True)


if __name__ == "__main__":
    main()
