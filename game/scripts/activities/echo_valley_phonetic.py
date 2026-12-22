"""Decode a short PCM take using the configured local phone recognizers."""

import argparse
from functools import partial
import hashlib
from itertools import groupby
import json
import math
import os
from pathlib import Path
import sys
import time
import unicodedata

MODEL_RATE = 16_000
# Leave room for the 15 second sentence enrollment timer and the final audio mix.
MAX_SECONDS = 15.5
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
VOICE_PROFILE_VERSION = 1
VOICE_SCALE_LIMIT = 0.20
VOICE_OFFSET_LIMIT = 1.25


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


def resample_for_model(audio, rate):
    """Convert a centered mono take to the model rate with a windowed sinc filter."""
    if rate == MODEL_RATE:
        return audio

    import numpy as np

    factor = math.gcd(rate, MODEL_RATE)
    up, down = MODEL_RATE // factor, rate // factor
    width = max(up, down)
    half_width = 10 * width
    kernel = np.sinc(np.arange(-half_width, half_width + 1, dtype=np.float64) / width)
    kernel *= np.kaiser(kernel.size, 5.0)
    kernel *= up / kernel.sum()

    # Arrange the zero-padded filter by fractional input position. Each output
    # uses only the taps for its phase, without materializing upsampled audio.
    radius = (half_width + up - 1) // up
    tap_count = 2 * radius + 1
    weights = np.zeros(tap_count * up, dtype=np.float32)
    offset = radius * up - half_width
    weights[offset:offset + kernel.size] = kernel
    phases = weights.reshape(tap_count, up)[::-1].T
    windows = np.lib.stride_tricks.sliding_window_view(np.pad(audio, radius), tap_count)

    result = np.empty((audio.size * up + down - 1) // down, dtype=np.float32)
    # Bound temporary work even at the highest supported capture rate.
    for start in range(0, result.size, 2048):
        end = min(start + 2048, result.size)
        centers, phase = np.divmod(np.arange(start, end, dtype=np.int64) * down, up)
        result[start:end] = np.einsum("ij,ij->i", windows[centers], phases[phase])
    return result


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
    return resample_for_model(audio, rate)


def load_pasketti(model_dir):
    import torch
    from transformers import Wav2Vec2Processor, WavLMForCTC

    torch.set_num_threads(min(4, os.cpu_count() or 1))
    options = {"local_files_only": True, "trust_remote_code": False}
    processor = Wav2Vec2Processor.from_pretrained(model_dir, **options)
    if sys.platform == "win32":
        from safetensors.torch import load
        from transformers import WavLMConfig

        # Windows can defer I/O on the mapped checkpoint until the first
        # forward pass. Read it sequentially during the model-loading phase.
        config = WavLMConfig.from_pretrained(model_dir, **options)
        weights = load((model_dir / "model.safetensors").read_bytes())
        model = WavLMForCTC.from_pretrained(None, config=config, state_dict=weights, **options)
    else:
        model = WavLMForCTC.from_pretrained(model_dir, use_safetensors=True, **options)
    return partial(decode_pasketti, processor, model.eval())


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


def openpronounce_session(model_dir):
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
    return session, vocab


def openpronounce_logits(session, audio):
    import numpy as np

    # The published graph takes a normalized 16 kHz waveform and emits CTC phone logits.
    waveform = ((audio - audio.mean()) / np.sqrt(audio.var() + 1e-7)).astype(np.float32)
    logits, = session.run(["logits"], {"input_values": waveform[None, :]})
    return logits[0]


def file_digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def openpronounce_fingerprint(model_dir):
    return [file_digest(model_dir / name) for name in (OPENPRONOUNCE_WEIGHTS, "vocab.json")]


def voice_adjustment(path, model_dir, size):
    import numpy as np

    try:
        with path.open("rb") as stream:
            payload = json.loads(stream.read(65537)) if path.stat().st_size <= 65536 else {}
        if payload.get("version") != VOICE_PROFILE_VERSION or payload.get("base") != openpronounce_fingerprint(model_dir):
            return None
        scale = np.asarray(payload["scale"], dtype=np.float32)
        offset = np.asarray(payload["offset"], dtype=np.float32)
        if (scale.shape == (size,) and offset.shape == (size,)
                and np.isfinite(scale).all() and np.isfinite(offset).all()
                and (np.abs(scale - 1) <= VOICE_SCALE_LIMIT + 1e-6).all()
                and (np.abs(offset) <= VOICE_OFFSET_LIMIT + 1e-6).all()):
            return scale, offset
    except (OSError, ValueError, TypeError, KeyError, AttributeError, OverflowError):
        pass
    return None


def load_openpronounce(model_dir, profile=None):
    session, vocab = openpronounce_session(model_dir)
    tokens = {index: phone for phone, index in vocab.items()}
    adjustment = voice_adjustment(profile, model_dir, len(tokens)) if profile is not None else None
    return partial(decode_openpronounce, session, tokens, adjustment=adjustment)


def decode_openpronounce(session, tokens, audio, adjustment=None):
    logits = openpronounce_logits(session, audio)
    if adjustment is not None:
        scale, offset = adjustment
        logits = logits * scale + offset
    return decode_phone_logits(logits, tokens.get)


def recognizer(backend, model_dir, progress=None, profile=None):
    decoder = None
    reported_error = False

    def recognize(audio):
        nonlocal decoder, reported_error
        started = time.perf_counter()
        response = {"backend": backend}
        try:
            if decoder is None:
                weights = OPENPRONOUNCE_WEIGHTS if backend == "openpronounce" else "model.safetensors"
                if not (model_dir / weights).is_file():
                    response.update(error="Local model weights are missing.", model_error=True)
                    return response
                load_decoder = load_openpronounce if backend == "openpronounce" else load_pasketti
                if progress is not None:
                    progress("loading", backend)
                decoder = (load_decoder(model_dir, profile)
                           if backend == "openpronounce" and profile is not None else load_decoder(model_dir))
            if progress is not None:
                progress("decoding", backend)
            heard, phones = decoder(audio)
            heard = unicodedata.normalize("NFC", " ".join(heard.translate(IPA).split()))
            if not heard:
                raise RecordingError("No speech sounds detected.")
            response.update(heard=heard, phones=phones, seconds=round(time.perf_counter() - started, 2))
            if backend == "openpronounce" and isinstance(decoder, partial) and decoder.keywords.get("adjustment") is not None:
                response["personalized"] = True
        except RecordingError as exc:
            response["error"] = str(exc)
        except Exception as exc:
            # A failed backend leaves the other result available during comparison.
            if not reported_error:
                print(f"{backend}: {type(exc).__name__}: {str(exc)[:1000]}", file=sys.stderr)
                reported_error = True
            response.update(error="Could not run this recognizer. Check the local speech setup.", model_error=True)
        return response

    return recognize


def recording_format(fields):
    if not isinstance(fields, list) or len(fields) != 3 or any(type(value) is not int for value in fields):
        raise RecordingError("Unsupported recording format.")
    rate, channels, size = fields
    if not 8000 <= rate <= 192000 or channels not in (1, 2):
        raise RecordingError("Unsupported recording format.")
    stride = 2 * channels
    if size < 1 or size % stride or size > rate * stride * MAX_SECONDS:
        raise RecordingError("Recording length is outside the supported range.")
    return rate, channels, size


def read_recording(rate, channels, size):
    recording_format([rate, channels, size])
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
    publish({"progress": {"phase": phase, "backend": backend}})


def analyze_recording(backend, recording, latest, recognizers, progress, stream_partial):
    if progress is not None:
        progress("preparing", "openpronounce" if backend == "compare" else backend)
    try:
        if latest is not None:
            recognize = recognizers[backend]
            earlier = recognize_take(recognize, recording)
            publish({"partial": earlier})
            return {"takes": [earlier, recognize_take(recognize, latest)]}
        if backend == "compare":
            audio = prepare_audio(*recording)
            compact = recognizers["openpronounce"](audio)
            if stream_partial:
                publish({"partial": compact})
            return {"results": [recognizers["pasketti"](audio), compact]}
        return recognize_take(recognizers[backend], recording)
    except RecordingError as exc:
        return {"error": str(exc)}
    except (OSError, ImportError, RuntimeError, ValueError, TypeError, AttributeError, KeyError) as exc:
        print(f"{type(exc).__name__}: {str(exc)[:1000]}", file=sys.stderr)
        return {"error": "The analyzer could not prepare this take. Check the local speech setup.", "restart": True}


def publish(result):
    print(json.dumps(result, ensure_ascii=True), flush=True)


def read_session_request(header, backend, recognizers, progress, stream_partial):
    if not header.endswith(b"\n"):
        raise RecordingError("The recording transfer was interrupted.")
    try:
        request = json.loads(header)
    except ValueError as exc:
        raise RecordingError("The recording transfer was interrupted.") from exc
    if not isinstance(request, dict) or "recording" not in request:
        raise RecordingError("Unsupported recording format.")
    selected = request.get("backend", backend)
    if not isinstance(selected, str) or (selected != backend and selected not in recognizers):
        raise RecordingError("The requested recognizer is not configured for this session.")
    first = recording_format(request["recording"])
    latest = None
    if "latest" in request:
        if selected == "compare":
            raise RecordingError("Choose one recognizer to analyze both takes.")
        latest = recording_format(request["latest"])
    return analyze_recording(selected, read_recording(*first), read_recording(*latest) if latest else None,
                             recognizers, progress, stream_partial)


def run_session(backend, recognizers, progress, stream_partial):
    # Each request is a JSON line followed by exactly the declared PCM bytes.
    # Keep model sessions after replying, and let the request's PCM go out of scope.
    while header := sys.stdin.buffer.readline(512):
        try:
            result = read_session_request(header, backend, recognizers, progress, stream_partial)
        except RecordingError as exc:
            publish({"error": str(exc), "restart": True})
            return
        publish(result)
        if result.get("restart"):
            return


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", type=Path)
    parser.add_argument("rate", type=int, nargs="?")
    parser.add_argument("channels", type=int, nargs="?")
    parser.add_argument("size", type=int, nargs="?")
    parser.add_argument("--backend", choices=("pasketti", "openpronounce", "compare"), default="pasketti")
    parser.add_argument("--second-model", type=Path)
    parser.add_argument("--stream-partial", action="store_true", help="Send the compact result before the final comparison")
    parser.add_argument("--stream-progress", action="store_true", help="Send status while preparing, loading and decoding")
    parser.add_argument("--latest", type=int, nargs=3, metavar=("RATE", "CHANNELS", "SIZE"), help="Decode a second take with the same recognizer")
    parser.add_argument("--session", action="store_true", help="Read multiple recording requests from the private input pipe")
    parser.add_argument("--voice-profile", type=Path, help="An optional local OpenPronounce voice adjustment")
    args = parser.parse_args()
    fields = [args.rate, args.channels, args.size]
    if args.backend == "compare" and args.second_model is None:
        parser.error("--second-model is required for comparison")
    if args.session and (any(value is not None for value in fields) or args.latest is not None):
        parser.error("a session gets recording formats from each request")
    if not args.session and any(value is None for value in fields):
        parser.error("rate, channels, and size are required for a single request")
    if args.latest and args.backend == "compare":
        parser.error("--latest requires a single recognizer")
    os.environ.update(HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1", HF_HUB_DISABLE_TELEMETRY="1")
    progress = publish_progress if args.stream_progress else None
    model_paths = {"openpronounce": args.second_model, "pasketti": args.model} if args.backend == "compare" else {
        args.backend: args.model,
    }
    recognizers = {backend: recognizer(backend, path, progress, args.voice_profile) for backend, path in model_paths.items()}
    if args.session:
        run_session(args.backend, recognizers, progress, args.stream_partial)
        return
    try:
        recording = read_recording(*fields)
        latest = read_recording(*args.latest) if args.latest else None
        response = analyze_recording(args.backend, recording, latest, recognizers, progress, args.stream_partial)
    except RecordingError as exc:
        response = {"error": str(exc)}
    publish(response)


if __name__ == "__main__":
    main()
