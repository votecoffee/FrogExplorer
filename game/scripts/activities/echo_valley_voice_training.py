"""Fit a small OpenPronounce calibration to reviewed local sentence recordings."""

import argparse
import importlib.util
import json
import math
from pathlib import Path
import time
import unicodedata
import wave

MIN_ENROLLMENT = 16
MIN_CHECK = 6
EPOCHS = 16
VOICE_MARKS = str.maketrans("", "", "ˈˌːˑ\u0361\u035c")

spec = importlib.util.spec_from_file_location(
    "echo_valley_phonetic", Path(__file__).with_name("echo_valley_phonetic.py"))
speech = importlib.util.module_from_spec(spec)
spec.loader.exec_module(speech)


def profile_phone(value):
    # OpenPronounce uses ɚ where the sentence bank may mark stressed ɝ.
    return unicodedata.normalize("NFC", value.translate(speech.IPA).translate(VOICE_MARKS)).replace("ɝ", "ɚ")


def target_ids(label, vocab):
    normalized = {}
    for phone, index in vocab.items():
        if phone not in speech.CTC_MARKERS and "?" not in phone:
            normalized.setdefault(profile_phone(phone), index)
    ids = []
    for phone in label.split():
        value = profile_phone(phone)
        if value not in normalized:
            raise speech.RecordingError("A reviewed pronunciation uses a sound outside the model's inventory.")
        ids.append(vocab.get(value, normalized[value]))
    if not ids:
        raise speech.RecordingError("The review has no usable pronunciation.")
    return ids


def distance(expected, heard):
    costs = list(range(len(heard) + 1))
    for phone in expected:
        next_row = [costs[0] + 1]
        for index, estimate in enumerate(heard):
            next_row.append(min(next_row[-1] + 1, costs[index + 1] + 1, costs[index] + (phone != estimate)))
        costs = next_row
    return costs[-1]


def improves_on_check(before, after, phones):
    minimum_gain = max(2, math.ceil(phones * 0.02))
    return sum(before) - sum(after) >= minimum_gain and all(
        updated <= original + 1 for original, updated in zip(before, after, strict=True))


def write_json(path, payload):
    temp = path.with_suffix(".part")
    temp.write_text(json.dumps(payload, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
    for attempt in range(5):
        try:
            temp.replace(path)
        except PermissionError:
            if attempt == 4:
                raise
            time.sleep(0.03)
        else:
            return


def read_audio(path):
    with wave.open(str(path), "rb") as clip:
        rate, channels, frames = clip.getframerate(), clip.getnchannels(), clip.getnframes()
        if clip.getsampwidth() != 2 or clip.getcomptype() != "NONE":
            raise speech.RecordingError("Use the original 16-bit PCM recording.")
        _, _, byte_count = speech.recording_format([rate, channels, frames * channels * 2])
        raw = clip.readframes(frames)
    if len(raw) != byte_count:
        raise speech.RecordingError("A recording is incomplete.")
    return raw, rate, channels


def extract_examples(folder, rows, session, vocab, seen_audio, progress):
    examples = []
    excluded = 0
    for count, row in enumerate(rows, 1):
        progress(count)
        try:
            source = (folder / row["wav"]).resolve(strict=True)
            if not source.is_relative_to(folder) or source.name != "audio.wav":
                raise speech.RecordingError("The recording must belong to this player.")
            if source.stat().st_size > 12 * 1024 * 1024:
                raise speech.RecordingError("The recording exceeds the enrollment size limit.")
            digest = speech.file_digest(source)
            if digest in seen_audio:
                raise speech.RecordingError("This audio was already used in enrollment or the separate check.")
            ids = target_ids(row["expected"], vocab)
            waveform = speech.prepare_audio(*read_audio(source))
            logits = speech.openpronounce_logits(session, waveform)
            if len(logits) < len(ids) + sum(a == b for a, b in zip(ids, ids[1:])):
                raise speech.RecordingError("The recording is too short for the reviewed pronunciation.")
            seen_audio.add(digest)
            examples.append((logits, ids))
        except (KeyError, TypeError, OSError, ValueError, EOFError, wave.Error, speech.RecordingError):
            excluded += 1
    return examples, excluded


def fit_calibration(examples, progress):
    import torch
    from torch.nn import functional as nn
    from torch.nn.utils.rnn import pad_sequence

    sequences = [torch.from_numpy(logits) for logits, _ in examples]
    tokens = [torch.tensor(ids, dtype=torch.long) for _, ids in examples]
    frames = [len(seq) for seq in sequences]
    lengths = [len(row) for row in tokens]
    padded = pad_sequence(sequences)
    targets = torch.cat(tokens)
    latent = torch.zeros((2, padded.shape[-1]), requires_grad=True)
    optimizer = torch.optim.Adam([latent], lr=0.06)
    for epoch in range(EPOCHS):
        optimizer.zero_grad()
        scale = 1 + speech.VOICE_SCALE_LIMIT * latent[0].tanh()
        offset = speech.VOICE_OFFSET_LIMIT * latent[1].tanh()
        predictions = (padded * scale + offset).log_softmax(-1)
        loss = nn.ctc_loss(predictions, targets, frames, lengths, blank=0) + 0.02 * latent.square().mean()
        if not torch.isfinite(loss):
            raise speech.RecordingError("The reviewed clips did not yield a stable training result.")
        loss.backward()
        optimizer.step()
        progress(epoch + 1)
    with torch.no_grad():
        return (1 + speech.VOICE_SCALE_LIMIT * latent[0].tanh()).numpy(), (speech.VOICE_OFFSET_LIMIT * latent[1].tanh()).numpy()


def evaluate(examples, tokens, calibration):
    scale, offset = calibration
    original = []
    fitted = []
    for logits, ids in examples:
        expected = [profile_phone(tokens[index]) for index in ids]
        _, baseline = speech.decode_phone_logits(logits, tokens.get)
        _, adjusted = speech.decode_phone_logits(logits * scale + offset, tokens.get)
        original.append(distance(expected, [profile_phone(phone) for phone in baseline]))
        fitted.append(distance(expected, [profile_phone(phone) for phone in adjusted]))
    return original, fitted


def train(model_dir, request, report):
    import torch

    torch.set_num_threads(min(3, torch.get_num_threads()))
    request = request.resolve(strict=True)
    job = request.parent
    slot = job.parent
    data = json.loads(request.read_bytes())
    enrollment = data["enrollment"]
    check = data["check"]
    if (not MIN_ENROLLMENT <= len(enrollment) <= 32 or not MIN_CHECK <= len(check) <= 8
            or data["enrollment_visit"] == data["check_visit"]):
        raise speech.RecordingError("Review enough separate enrollment and check sentences before training.")
    report("loading", message="Loading the local speech model.")
    base = speech.openpronounce_fingerprint(model_dir)
    session, vocab = speech.openpronounce_session(model_dir)
    if vocab.get("<pad>") != 0 or set(vocab.values()) != set(range(len(vocab))):
        raise speech.RecordingError("The local phone vocabulary is incompatible with voice training.")
    used_audio = set()
    practice, omitted = extract_examples(slot, enrollment, session, vocab, used_audio, lambda count: report(
        "enrollment", message=f"Reading enrollment recording {count} of {len(enrollment)}."))
    verification, rejected_check = extract_examples(slot, check, session, vocab, used_audio, lambda count: report(
        "check", message=f"Reading check recording {count} of {len(check)}."))
    if len(practice) < MIN_ENROLLMENT or len(verification) < MIN_CHECK:
        raise speech.RecordingError(
            f"Usable reviewed clips: {len(practice)} enrollment and {len(verification)} check. "
            f"Review at least {MIN_ENROLLMENT} enrollment and {MIN_CHECK} different check recordings with clear audio and IPA labels.")
    calibration = fit_calibration(practice, lambda epoch: report(
        "fitting", message=f"Training on this player's enrollment recordings. Pass {epoch} of {EPOCHS}."))
    tokens = {index: phone for phone, index in vocab.items()}
    before, after = evaluate(verification, tokens, calibration)
    phone_count = sum(len(ids) for _, ids in verification)
    current = speech.voice_adjustment(slot / "voice-profile.json", model_dir, len(vocab))
    if current is not None:
        _, previous = evaluate(verification, tokens, current)
    else:
        previous = before
    approved = improves_on_check(before, after, phone_count) and improves_on_check(previous, after, phone_count)
    summary = {
        "enrollment_count": len(practice), "check_count": len(verification), "check_phones": phone_count,
        "errors_before": sum(previous), "errors_after": sum(after), "errors_shared": sum(before),
        "omitted": omitted + rejected_check,
        "errors_by_sentence_before": before, "errors_by_sentence_after": after,
        "enrollment_visit": data["enrollment_visit"], "check_visit": data["check_visit"],
    }
    if approved and base != speech.openpronounce_fingerprint(model_dir):
        raise speech.RecordingError("The local speech model changed during training. Start another run.")
    if approved:
        scale, offset = calibration
        write_json(job / "candidate.json", {
            "version": speech.VOICE_PROFILE_VERSION, "base": base, "scale": scale.tolist(), "offset": offset.tolist(),
            "summary": summary,
        })
    report("approved" if approved else "no_gain", **summary)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", type=Path)
    parser.add_argument("request", type=Path)
    args = parser.parse_args()

    def report(status, **details):
        write_json(args.request.with_name("status.json"), dict(status=status, **details))

    try:
        train(args.model, args.request, report)
    except speech.RecordingError as error:
        report("error", message=str(error))
    except (OSError, ValueError, KeyError, TypeError, ImportError, RuntimeError) as error:
        report("error", message=f"Training could not finish. Check the local speech setup. ({type(error).__name__})")


if __name__ == "__main__":
    main()
