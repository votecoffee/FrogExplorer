"""Synthesize the original frog calls, woodland ambience and pond splashes."""
import argparse
import base64
from pathlib import Path
import math,random,struct,wave
import subprocess
OUT=Path(__file__).resolve().parents[1]/'game/assets/audio'
OUT.mkdir(parents=True,exist_ok=True)
rate=22050

def pcm16(seconds, sample):
    return b"".join(
        struct.pack("<h", int(max(-1, min(1, sample(i / rate))) * 30000))
        for i in range(int(seconds * rate))
    )

def save(name,seconds,function):
 with wave.open(str(OUT/name),'wb') as w:
  w.setparams((1,2,rate,0,'NONE','not compressed'))
  w.writeframes(pcm16(seconds, function))
def croak(t):
 result=0
 for start,width,frequency in [(0,.22,115),(.24,.33,89)]:
  u=(t-start)/width
  if 0<u<1:
   envelope=math.sin(math.pi*u)**.65
   phase=2*math.pi*frequency*t+1.4*math.sin(2*math.pi*35*t)
   result+=(math.sin(phase)+.35*math.sin(phase*2)+.15*math.sin(phase*3))*envelope*.42
 return result
random.seed(710);phases=[random.uniform(0,math.tau) for _ in range(20)]
def woodland(t):
 water = sum(math.sin(math.tau*(37+i*13.35)*t+phases[i])*.004 for i in range(20))
 rustle = sum(math.sin(math.tau*(191+i*i*7.35)*t+phases[-1-i])*.003 for i in range(20))
 breeze = .56 + .25*math.sin(math.tau*.15*t) + .12*math.sin(math.tau*.35*t)
 return water + rustle*breeze


def write_native_stream(name, pcm):
    """Write small mono PCM clips without requiring a Godot import scan."""
    data = base64.b64encode(pcm).decode("ascii")
    (OUT / name).write_text(
        '[gd_resource type="AudioStreamWAV" format=4]\n\n'
        f'[resource]\nformat = 1\nmix_rate = {rate}\ndata = PackedByteArray("{data}")\n',
        encoding="utf-8",
        newline="\n",
    )


def pond_recordings(source, ffmpeg):
    clips = [
        ("cricket.ogg", "pond_cricket.tres", 0, 2.5, 700, .62),
        ("frog.wav", "pond_frogs.tres", 0, 4.65, 55, .90),
        ("bird.wav", "pond_bird.tres", 5.8, 5.55, 650, 1.15),
    ]
    for original, output, start, duration, cutoff, gain in clips:
        effects = f"highpass=f={cutoff},volume={gain},afade=t=in:d=0.08,afade=t=out:st={duration - .18:.3f}:d=0.18"
        pcm = subprocess.check_output([
            ffmpeg, "-v", "error", "-ss", str(start), "-i", str(source / original),
            "-af", effects, "-t", str(duration), "-ar", str(rate), "-ac", "1", "-f", "s16le", "-",
        ])
        if len(pcm) != round(duration * rate) * 2:
            raise ValueError(f"{original} does not contain the full excerpt")
        write_native_stream(output, pcm)

def save_splash(name, duration, seed, spray_gain, spray_decay, bubbles):
    """Layer a short rush of water over damped, upward-sweeping bubble pops."""
    noise = random.Random(seed)
    fast = slow = 0.0

    def sample(t):
        nonlocal fast, slow
        white = noise.uniform(-1.0, 1.0)
        fast += 0.56 * (white - fast)
        slow += 0.065 * (white - slow)
        water = (fast - slow) * spray_gain * min(1.0, t / 0.004) * math.exp(-t / spray_decay)
        for start, frequency, decay, gain in bubbles:
            age = t - start
            if age <= 0.0:
                continue
            # The pitch rises briefly as the bubble shrinks.
            phase = math.tau * frequency * (age + 1.9 * age * age)
            envelope = min(1.0, age / 0.003) * math.exp(-age / decay)
            water += gain * envelope * (math.sin(phase) + 0.14 * math.sin(phase * 2.0))
        return water * min(1.0, (duration - t) / 0.018)

    write_native_stream(name, pcm16(duration, sample))


def save_retriever_bark():
    """Synthesize a short, voiced woof with a rough onset and falling pitch."""
    noise = random.Random(714)
    phase = fast = slow = 0.0

    def sample(t):
        nonlocal phase, fast, slow
        white = noise.uniform(-1.0, 1.0)
        fast += .40 * (white - fast)
        slow += .073 * (white - slow)
        pitch = 136 + 125 * math.exp(-t / .035) + 17 * math.exp(-((t - .053) / .030) ** 2)
        phase += math.tau * (pitch + 22 * slow) / rate
        attack = min(t / .008, 1.0)
        decay = math.exp(-t / .069) * min((.24 - t) / .030, 1.0)
        voice = sum(gain * math.sin(phase * harmonic + angle)
                    for harmonic, gain, angle in [(1, .34, 0), (2, .31, .9), (3, .20, -.6),
                                                   (4, .099, .5), (6, .075, 1.9), (9, .045, -.4)])
        grit = (fast - slow) * (.19 + .31 * math.exp(-t / .034))
        return .86 * attack * decay * (voice + grit)

    write_native_stream("retriever_bark.tres", pcm16(.24, sample))


def save_retriever_shake():
    """Synthesize four diminishing bursts of wet fur and fine spray."""
    noise = random.Random(716)
    fast = slow = 0.0
    duration = .62
    # These are the spray times in the golden retriever's shake animation.
    throws = [(.105, 1.0), (.221, .89), (.335, .63), (.450, .40)]

    def sample(t):
        nonlocal fast, slow
        white = noise.uniform(-1.0, 1.0)
        fast += .49 * (white - fast)
        slow += .082 * (white - slow)
        fur = ejected = 0.0
        for start, strength in throws:
            age = t - start
            fur += strength * math.exp(-((age + .005) / .027) ** 2)
            if age > 0:
                ejected += strength * min(1.0, age / .006) * math.exp(-age / .038)
        edge = min(1.0, t / .028, (duration - t) / .042)
        return edge * (.62 * (fast - .70 * slow) * fur + .44 * (white - fast) * ejected)

    write_native_stream("retriever_shake.tres", pcm16(duration, sample))


def save_retriever_paddle():
    """Synthesize a low, short rush of water from a swimming paw."""
    noise = random.Random(714)
    fast = slow = 0.0
    duration = .151

    def sample(t):
        nonlocal fast, slow
        white = noise.uniform(-1., 1.)
        fast += .21 * (white - fast)
        slow += .039 * (white - slow)
        push = math.sin(math.pi * t / duration) ** 2.3
        eddy = math.exp(-((t - .067) / .030) ** 2) * math.sin(math.tau * 78. * t)
        return (.82 * (fast - slow) + .075 * eddy) * push

    write_native_stream("retriever_paddle.tres", pcm16(duration, sample))


def save_retriever_scratch():
    """Synthesize one soft scrape of claws through the neck ruff."""
    noise = random.Random(552)
    fast = slow = 0.0
    duration = .105

    def sample(t):
        nonlocal fast, slow
        white = noise.uniform(-1., 1.)
        fast += .42 * (white - fast)
        slow += .084 * (white - slow)
        tuft = sum(math.exp(-((t - center) / width) ** 2)
                   for center, width in ((.019,.007),(.039,.011),(.062,.012)))
        return (fast - slow) * tuft * min(1., t / .008, (duration - t) / .023)

    write_native_stream("retriever_scratch.tres", pcm16(duration, sample))


def save_turtle_pondweed_bite():
    """Synthesize a brief, muffled clip of an underwater leaf."""
    noise = random.Random(981)
    fast = slow = 0.0
    duration = .091

    def sample(t):
        nonlocal fast, slow
        white = noise.uniform(-1., 1.)
        fast += .16 * (white - fast)
        slow += .039 * (white - slow)
        clip = math.exp(-((t-.016)/.007)**2) + .52 * math.exp(-((t-.045)/.013)**2)
        return (fast - slow) * clip * min(1., t / .006, (duration - t) / .012)

    write_native_stream("turtle_pondweed_bite.tres", pcm16(duration, sample))


def save_opossum_hiss():
    noise = random.Random(814)
    fast = slow = throat = 0.0
    duration = .38
    breath_start = .055

    def sample(t):
        nonlocal fast, slow, throat
        # The warning pose opens the jaw before the first audible breath.
        onset = t - breath_start
        if onset <= 0.0:
            return 0.0
        white = noise.uniform(-1.0, 1.0)
        fast += .65 * (white - fast)
        slow += .12 * (white - slow)
        throat += .018 * (white - throat)
        breath = (fast - slow) * (.83 + .17 * math.sin(math.tau * 37 * onset))
        envelope = min(1.0, onset / .025, (duration - t) / .105)
        return (breath + .51 * (slow - throat)) * envelope * .44

    write_native_stream("opossum_hiss.tres", pcm16(duration, sample))


def save_opossum_ground_step():
    """Synthesize a small padded step with a soft litter rustle."""
    noise = random.Random(835)
    fast = slow = 0.0
    duration = .098

    def sample(t):
        nonlocal fast, slow
        white = noise.uniform(-1., 1.)
        fast += .35 * (white - fast)
        slow += .065 * (white - slow)
        touch = math.sin(math.tau * 107. * t) * math.exp(-t / .017)
        litter = math.exp(-((t-.022)/.014)**2) + .43 * math.exp(-((t-.051)/.019)**2)
        fade = min(1., t / .005, (duration - t) / .024)
        return fade * (.22 * touch + (fast - slow) * litter * .58)

    write_native_stream("opossum_ground_step.tres", pcm16(duration, sample))


def save_opossum_bark_step():
    """Synthesize a light cluster of claw taps and a short bark scrape."""
    noise = random.Random(820)
    grain = 0.0
    duration = .102

    def sample(t):
        nonlocal grain
        white = noise.uniform(-1.0, 1.0)
        grain += .32 * (white - grain)
        tap = 0.0
        for onset, pitch, strength in [(0., 845., .44), (.008, 1230., .26), (.019, 668., .18)]:
            age = t - onset
            if age > 0.:
                tap += strength * min(1., age / .0015) * math.exp(-age * 118.) * math.sin(math.tau * pitch * age)
        scrape = (white - grain) * .29 * min(1., t / .006) * math.exp(-t * 48.)
        return (tap + scrape) * min(1., (duration - t) / .023)

    write_native_stream("opossum_bark_step.tres", pcm16(duration, sample))


def save_retriever_pant():
    """Synthesize one soft breath, with a nasal intake and an open-mouth release."""
    noise = random.Random(719)
    upper = lower = 0.0
    duration = .24

    def sample(t):
        nonlocal upper, lower
        white = noise.uniform(-1.0, 1.0)
        upper += .47 * (white - upper)
        lower += .065 * (white - lower)
        inhale = math.exp(-((t - .056) / .026) ** 2)
        exhale = math.exp(-((t - .157) / .038) ** 2)
        edge = min(1., t / .012, (duration - t) / .022)
        air = inhale * (.36 * (upper - lower) + .075 * (white - upper))
        air += exhale * (.49 * (upper - lower) + .29 * (white - upper) + .19 * lower)
        return edge * air

    write_native_stream("retriever_pant.tres", pcm16(duration, sample))


def save_retriever_sniff():
    """Synthesize one quick nasal intake and a quieter release."""
    noise = random.Random(942)
    upper = lower = 0.0
    duration = .137

    def sample(t):
        nonlocal upper, lower
        white = noise.uniform(-1., 1.)
        upper += .49 * (white - upper)
        lower += .083 * (white - lower)
        intake = math.exp(-((t - .033) / .016) ** 2)
        release = math.exp(-((t - .099) / .022) ** 2)
        fade = min(1., t / .010, (duration - t) / .019)
        turbulence = .84 * (upper - lower) + .15 * (white - upper)
        return fade * (intake * turbulence + release * (.19 * (upper - lower) + .07 * lower))

    write_native_stream("retriever_sniff.tres", pcm16(duration, sample))


def save_retriever_yawn():
    """Synthesize a deep intake followed by a soft, slightly voiced release."""
    noise = random.Random(728)
    fast = slow = phase = 0.0
    duration = 1.31

    def sample(t):
        nonlocal fast, slow, phase
        white = noise.uniform(-1.0, 1.0)
        fast += .32 * (white - fast)
        slow += .047 * (white - slow)
        phase += math.tau * (110.0 - 24.0 * t + 13.0 * slow) / rate
        inhale = math.exp(-((t - .32) / .20) ** 2)
        release = math.exp(-((t - .90) / .18) ** 2)
        throat = math.sin(phase) + .31 * math.sin(2.0 * phase + .7)
        air = .68 * (fast - slow) + .084 * (white - fast)
        fade = min(1.0, t / .065, (duration - t) / .08)
        return fade * (inhale * air + release * (.62 * air + .057 * throat))

    write_native_stream("retriever_yawn.tres", pcm16(duration, sample))


def save_opossum_flank():
    """Synthesize a soft body contact followed by leaf litter settling."""
    noise = random.Random(823)
    low = upper = 0.0
    duration = .19
    leaves = [(0., .014, .44), (.021, .017, .22), (.049, .019, .13), (.083, .022, .065)]

    def sample(t):
        nonlocal low, upper
        white = noise.uniform(-1., 1.)
        low += .065 * (white - low)
        upper += .42 * (white - upper)
        rustle = sum(gain * min(1., (t - start) / .005) * math.exp(-(t - start) / decay)
                     for start, decay, gain in leaves if t > start)
        contact = .27 * low * min(1., t / .005) * math.exp(-t / .026)
        return (contact + (white - upper) * rustle) * min(1., (duration - t) / .024)

    write_native_stream("opossum_flank.tres", pcm16(duration, sample))


def save_opossum_groom():
    """Synthesize a short, soft brush through fur."""
    noise = random.Random(341)
    low = high = 0.0
    duration = .13

    def sample(t):
        nonlocal low, high
        white = noise.uniform(-1., 1.)
        low += .045 * (white - low)
        high += .24 * (white - high)
        envelope = math.sin(math.pi * t / duration) ** 1.7
        sweep = .72 + .16 * math.sin(math.tau * 57. * t)
        return (high - low) * envelope * sweep

    write_native_stream("opossum_groom.tres", pcm16(duration, sample))


def save_opossum_sniff():
    """Synthesize a short breath pulled through the nose."""
    noise = random.Random(467)
    fast = slow = 0.0
    duration = .12

    def sample(t):
        nonlocal fast, slow
        white = noise.uniform(-1., 1.)
        fast += .27 * (white - fast)
        slow += .043 * (white - slow)
        breath = min(1., t / .019) * max(0., 1. - t / duration) ** 2
        return (fast - slow) * (.78 + .17 * math.sin(math.tau * 33. * t)) * breath

    write_native_stream("opossum_sniff.tres", pcm16(duration, sample))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--pond-splashes", action="store_true", help="Generate only the two splash sounds.")
    mode.add_argument("--pond-recordings", type=Path, help="Convert the three credited pond field recordings.")
    mode.add_argument("--retriever-bark", action="store_true", help="Generate only the golden retriever's bark.")
    mode.add_argument("--retriever-shake", action="store_true", help="Generate only the golden retriever's wet coat shake.")
    mode.add_argument("--retriever-pant", action="store_true", help="Generate only the golden retriever's panting breath.")
    mode.add_argument("--retriever-sniff", action="store_true", help="Generate only the golden retriever's ground sniff.")
    mode.add_argument("--retriever-yawn", action="store_true", help="Generate only the golden retriever's resting yawn.")
    mode.add_argument("--retriever-paddle", action="store_true", help="Generate only the retriever's swimming water sound.")
    mode.add_argument("--retriever-scratch", action="store_true", help="Generate only the retriever's coat scratch.")
    mode.add_argument("--turtle-pondweed-bite", action="store_true", help="Generate only the turtle's pondweed bite.")
    mode.add_argument("--opossum-hiss", action="store_true", help="Generate only the opossum's hiss.")
    mode.add_argument("--opossum-ground-step", action="store_true", help="Generate only the opossum's ground step.")
    mode.add_argument("--opossum-bark-step", action="store_true", help="Generate only the opossum's bark contact sound.")
    mode.add_argument("--opossum-flank", action="store_true", help="Generate only the opossum's landing rustle.")
    mode.add_argument("--opossum-groom", action="store_true", help="Generate only the opossum's grooming brush.")
    mode.add_argument("--opossum-sniff", action="store_true", help="Generate only the opossum's ground sniff.")
    parser.add_argument("--ffmpeg", default="ffmpeg", help="FFmpeg executable for pond recording conversion.")
    args = parser.parse_args()
    if args.retriever_bark:
        save_retriever_bark()
        return
    if args.retriever_shake:
        save_retriever_shake()
        return
    if args.retriever_pant:
        save_retriever_pant()
        return
    if args.retriever_sniff:
        save_retriever_sniff()
        return
    if args.retriever_yawn:
        save_retriever_yawn()
        return
    if args.retriever_paddle:
        save_retriever_paddle()
        return
    if args.retriever_scratch:
        save_retriever_scratch()
        return
    if args.turtle_pondweed_bite:
        save_turtle_pondweed_bite()
        return
    if args.opossum_hiss:
        save_opossum_hiss()
        return
    if args.opossum_ground_step:
        save_opossum_ground_step()
        return
    if args.opossum_bark_step:
        save_opossum_bark_step()
        return
    if args.opossum_flank:
        save_opossum_flank()
        return
    if args.opossum_groom:
        save_opossum_groom()
        return
    if args.opossum_sniff:
        save_opossum_sniff()
        return
    if args.pond_recordings:
        pond_recordings(args.pond_recordings, args.ffmpeg)
        return
    if not args.pond_splashes:
        save("croak.wav", 0.70, croak)
        save("woodland.wav", 20, woodland)
        save_retriever_bark()
        save_retriever_shake()
        save_retriever_pant()
        save_retriever_sniff()
        save_retriever_yawn()
        save_retriever_paddle()
        save_retriever_scratch()
        save_turtle_pondweed_bite()
        save_opossum_hiss()
        save_opossum_ground_step()
        save_opossum_bark_step()
        save_opossum_flank()
        save_opossum_groom()
        save_opossum_sniff()
    save_splash("pond_plip.tres", 0.19, 704, 0.43, 0.025, [
        (0.002, 610, 0.014, 0.36),
        (0.033, 915, 0.013, 0.12),
        (0.062, 730, 0.016, 0.08),
    ])
    save_splash("pond_splash.tres", 0.39, 705, 0.84, 0.067, [
        (0.002, 230, 0.033, 0.36),
        (0.019, 385, 0.028, 0.20),
        (0.044, 552, 0.026, 0.17),
        (0.079, 810, 0.023, 0.13),
        (0.124, 472, 0.034, 0.09),
        (0.169, 910, 0.019, 0.06),
    ])


if __name__ == "__main__":
    main()
