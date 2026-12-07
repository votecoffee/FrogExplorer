"""Synthesize the original frog calls, woodland ambience and pond splashes."""
import argparse
import base64
from pathlib import Path
import math,random,struct,wave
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
 water=sum(math.sin(math.tau*(37+i*13)*t+phases[i])*.004 for i in range(20))
 birds=0
 for start,pitch in [(2,2100),(6,2600),(11,1850),(15,2300)]:
  u=t-start
  if 0<u<.8:
   env=math.sin(math.pi*u/.8)**2
   birds+=math.sin(math.tau*(pitch*u+130*math.sin(u*19)))*env*.06
 return water+birds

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

    # Native AudioStreamWAV resources can load without a project-wide import scan.
    data = base64.b64encode(pcm16(duration, sample)).decode("ascii")
    (OUT / name).write_text(
        '[gd_resource type="AudioStreamWAV" format=4]\n\n'
        f'[resource]\nformat = 1\nmix_rate = {rate}\ndata = PackedByteArray("{data}")\n',
        encoding="utf-8",
        newline="\n",
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pond-splashes", action="store_true", help="Generate only the two splash sounds.")
    args = parser.parse_args()
    if not args.pond_splashes:
        save("croak.wav", 0.70, croak)
        save("woodland.wav", 20, woodland)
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
