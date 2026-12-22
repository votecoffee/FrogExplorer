"""Compare Echo Valley's offline recognizers on the same local WAV clips."""

import argparse
from collections import Counter
from dataclasses import dataclass
import json
import math
import os
from pathlib import Path
import platform
import runpy
from statistics import median
import subprocess
import sys
import time
import unicodedata
import wave


ROOT = Path(__file__).resolve().parents[1]
WORKER = ROOT / "game/scripts/activities/echo_valley_phonetic.py"
MODELS = {
    "pasketti": ("FROG_SPEECH_MODEL", "speech_model", "model.safetensors"),
    "openpronounce": ("FROG_SPEECH_OPENPRONOUNCE_MODEL", "speech_openpronounce_model", "onnx/model_int8.onnx"),
}
CONTROLS = {
    "minimal-pairs": ("cat", "cap", "thin", "pin"),
    "blends": ("frog", "train"),
    "pseudowords": ("vab", "fime"),
    "multisyllable": ("sunset", "cupcake", "unpacking", "retelling"),
}
RECORDED_CONTROLS = {"cat", "cap"}
MAX_WAV_SECONDS = 15.5
IPA_MARKS = str.maketrans("", "", "ˈˌːˑ\u0361\u035c")


@dataclass(frozen=True)
class Sample:
    id: str
    group: str
    wav: Path
    expected: tuple[str, ...]
    origin: str = "caller-supplied"


def normalized_phones(value):
    return "".join(unicodedata.normalize("NFC", value).translate(IPA_MARKS).split())


def bundled_samples():
    data = ROOT / "game/data"
    audio = ROOT / "game/assets/audio/echo_valley"
    phones = json.loads((data / "echo_valley_ipa.json").read_text(encoding="utf-8"))
    decode = json.loads((data / "echo_valley_decode.json").read_text(encoding="utf-8"))
    phones.update(("".join(row["letters"]), row["sounds"]) for rows in decode.values() for row in rows)
    syllables = json.loads((data / "echo_valley_syllables.json").read_text(encoding="utf-8"))
    for lesson in syllables:
        for parts in lesson["words"]:
            word = "".join("".join(part["letters"]) for part in parts)
            phones[word] = " ".join(part["sounds"] for part in parts)
    return [Sample(word, group, audio / f"{word}.wav", (phones[word],),
                   "recorded" if word in RECORDED_CONTROLS else "synthetic")
            for group, words in CONTROLS.items() for word in words]


def manifest_samples(manifest):
    rows = json.loads(manifest.read_text(encoding="utf-8-sig"))
    if not isinstance(rows, list) or not rows:
        raise ValueError("The manifest must be a nonempty JSON array.")
    samples = []
    ids = set()
    for index, row in enumerate(rows, 1):
        if not isinstance(row, dict) or not all(isinstance(row.get(key), str) and row[key].strip()
                                                for key in ("id", "group", "wav")):
            raise ValueError(f"Manifest entry {index} needs nonempty id, group and wav strings.")
        expected = row.get("expected")
        if isinstance(expected, str):
            expected = [expected]
        if not isinstance(expected, list) or not expected or not all(
            isinstance(value, str) and normalized_phones(value) for value in expected
        ):
            raise ValueError(f"Manifest entry {index} needs one or more expected IPA strings.")
        label = row["id"].strip()
        if label in ids:
            raise ValueError(f"Duplicate sample ID at manifest entry {index}.")
        ids.add(label)
        samples.append(Sample(label, row["group"].strip(), manifest.parent / row["wav"], tuple(expected)))
    return samples


def read_pcm(path):
    with wave.open(str(path), "rb") as clip:
        rate, channels, frames = clip.getframerate(), clip.getnchannels(), clip.getnframes()
        if (clip.getcomptype() != "NONE" or clip.getsampwidth() != 2 or channels not in (1, 2)
                or not 8000 <= rate <= 192000):
            raise ValueError("Use a 16-bit PCM WAV with one or two channels and a supported sample rate.")
        if not 0 < frames <= rate * MAX_WAV_SECONDS:
            raise ValueError(f"The clip must contain audio and be at most {MAX_WAV_SECONDS:g} seconds long.")
        pcm = clip.readframes(frames)
    if len(pcm) != frames * channels * 2:
        raise ValueError("The WAV ends before the declared audio length.")
    return rate, channels, pcm


def peak_rss_mib():
    if sys.platform == "win32":
        import ctypes
        from ctypes import wintypes

        class MemoryCounters(ctypes.Structure):
            _fields_ = [("cb", wintypes.DWORD), ("PageFaultCount", wintypes.DWORD)] + [
                (name, ctypes.c_size_t) for name in (
                    "PeakWorkingSetSize", "WorkingSetSize", "QuotaPeakPagedPoolUsage", "QuotaPagedPoolUsage",
                    "QuotaPeakNonPagedPoolUsage", "QuotaNonPagedPoolUsage", "PagefileUsage", "PeakPagefileUsage",
                )
            ]

        current_process = ctypes.WinDLL("kernel32").GetCurrentProcess
        current_process.restype = wintypes.HANDLE
        query = ctypes.WinDLL("psapi").GetProcessMemoryInfo
        query.argtypes = (wintypes.HANDLE, ctypes.POINTER(MemoryCounters), wintypes.DWORD)
        query.restype = wintypes.BOOL
        memory = MemoryCounters()
        memory.cb = ctypes.sizeof(memory)
        return round(memory.PeakWorkingSetSize / (1024 ** 2), 1) if query(current_process(), memory, memory.cb) else None
    if sys.platform in ("linux", "darwin"):
        import resource

        peak = resource.getrusage(resource.RUSAGE_SELF).ru_maxrss
        return round(peak / (1024 ** 2 if sys.platform == "darwin" else 1024), 1)
    return None


def worker_child():
    sys.argv = [str(WORKER), *sys.argv[2:]]
    runpy.run_path(str(WORKER), run_name="__main__")
    print(json.dumps({"peak_rss_mib": peak_rss_mib()}), flush=True)


def measure(python, backend, model, audio, expected, timeout):
    rate, channels, pcm = audio
    cmd = [python, "-I", "-B", "-u", str(Path(__file__).resolve()), "--worker-child",
           str(model), str(rate), str(channels), str(len(pcm)), "--backend", backend]
    started = time.perf_counter()
    try:
        run = subprocess.run(cmd, input=pcm, capture_output=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        return {"status": "timeout", "wall_seconds": round(time.perf_counter() - started, 3)}
    except OSError:
        return {"status": "worker-error", "error": "Could not launch the configured speech Python."}
    result = {"wall_seconds": round(time.perf_counter() - started, 3)}
    try:
        if run.returncode:
            raise ValueError("Nonzero worker exit")
        reply, resources = [json.loads(line) for line in run.stdout.splitlines()]
        result["peak_rss_mib"] = resources["peak_rss_mib"]
        if isinstance(reply.get("heard"), str) and normalized_phones(reply["heard"]):
            heard = normalized_phones(reply["heard"])
            result.update(status="match" if heard in expected else "different",
                          heard=reply["heard"], recognizer_seconds=reply["seconds"])
        elif isinstance(reply.get("error"), str):
            error = reply["error"]
            no_result = error in ("No speech sounds detected.", "No clear speech signal. Try another take.")
            status = "no-result" if no_result else "worker-error"
            result.update(status=status, error=error)
        else:
            raise ValueError("Incomplete worker result")
    except (AttributeError, KeyError, TypeError, ValueError):
        result.update(status="worker-error", error="The recognizer worker returned an invalid response.")
    return result


def summarize(results):
    valid = [row for row in results if row["status"] in ("match", "different", "no-result")]
    times = [row["wall_seconds"] for row in valid]
    peaks = [row["peak_rss_mib"] for row in valid if row["peak_rss_mib"] is not None]
    return {"clips": len(results), "counts": dict(sorted(Counter(row["status"] for row in results).items())),
            "median_wall_seconds": round(median(times), 3) if times else None,
            "max_peak_rss_mib": max(peaks, default=None)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True, help="Write a new JSON report")
    parser.add_argument("--manifest", type=Path, help="Use caller-supplied WAVs in place of the bundled controls")
    parser.add_argument("--backend", choices=("both", *MODELS), default="both")
    parser.add_argument("--timeout", type=float, default=60, help="Seconds allowed per clip per backend")
    args = parser.parse_args()
    if args.output.exists():
        parser.error("The report path already exists. Choose a new output file.")
    if not math.isfinite(args.timeout) or args.timeout <= 0:
        parser.error("--timeout must be a positive number.")
    backends = tuple(MODELS) if args.backend == "both" else (args.backend,)
    try:
        path = ROOT / ".local/settings.json"
        settings = json.loads(path.read_text(encoding="utf-8-sig")) if path.is_file() else {}
        if not isinstance(settings, dict):
            raise ValueError("Local launcher settings must be a JSON object.")
        python = os.environ.get("FROG_SPEECH_PYTHON") or settings.get("speech_python") or sys.executable
        models = {}
        for backend in backends:
            env, key, weights = MODELS[backend]
            model = os.environ.get(env) or settings.get(key)
            if not model or not (Path(model).expanduser() / weights).is_file():
                raise ValueError(f"Set {env} or {key} to the installed {backend} model folder.")
            models[backend] = Path(model).expanduser().resolve()
        samples = manifest_samples(args.manifest) if args.manifest else bundled_samples()
    except (OSError, KeyError, TypeError, ValueError) as exc:
        parser.error(str(exc))

    clips = []
    for index, sample in enumerate(samples, 1):
        print(f"Clip {index}/{len(samples)}", file=sys.stderr, flush=True)
        row = {"id": sample.id, "group": sample.group, "expected": sample.expected, "origin": sample.origin}
        try:
            audio = read_pcm(sample.wav)
        except ValueError as exc:
            row["results"] = {backend: {"status": "invalid-audio", "error": str(exc)} for backend in backends}
        except (OSError, EOFError, wave.Error):
            row["results"] = {backend: {"status": "invalid-audio", "error": "Could not read this WAV."}
                              for backend in backends}
        else:
            rate, channels, pcm = audio
            row["duration_seconds"] = round(len(pcm) / (rate * channels * 2), 3)
            expected = {normalized_phones(value) for value in sample.expected}
            row["results"] = {backend: measure(python, backend, model, audio, expected, args.timeout)
                              for backend, model in models.items()}
        clips.append(row)

    groups = sorted({sample.group for sample in samples})
    summary = {}
    for backend in backends:
        summary[backend] = summarize([clip["results"][backend] for clip in clips])
        summary[backend]["groups"] = {
            group: summarize([clip["results"][backend] for clip in clips if clip["group"] == group])
            for group in groups
        }
    report = {"schema_version": 1, "source": "manifest" if args.manifest else "bundled-controls",
              "system": platform.system(), "machine": platform.machine(),
              "timeout_seconds": args.timeout, "summary": summary, "clips": clips}
    try:
        with args.output.open("x", encoding="utf-8", newline="\n") as file:
            file.write(json.dumps(report, ensure_ascii=False, indent=2) + "\n")
    except OSError as exc:
        parser.error(f"Could not write the report: {exc}")
    for backend, result in summary.items():
        print(f"{backend}: {result['counts']}")
    print(f"Report written to {args.output}")
    return int(any(result["counts"].keys() & {"invalid-audio", "timeout", "worker-error"} for result in summary.values()))


if __name__ == "__main__":
    if sys.argv[1:2] == ["--worker-child"]:
        worker_child()
    else:
        raise SystemExit(main())
