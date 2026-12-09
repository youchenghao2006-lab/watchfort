"""Render two original, loopable cues from their scores.

Requires Python, NumPy, SciPy, and either SoundFile or ffmpeg:
python compose_score.py [--ffmpeg path/to/ffmpeg]
"""

import argparse
from pathlib import Path
import subprocess
import tempfile

import numpy as np
from scipy import signal
from scipy.io import wavfile
from quay_ensemble import arrange as arrange_quay
from watch_ensemble import arrange as arrange_watch


RATE = 44100
TAU = 2 * np.pi
NAMES = {"d": 2, "e": 4, "g": 7, "a": 9, "c": 0}
OUT = Path(__file__).resolve().parents[1] / "audio" / "score"


def hz(name):
    midi = 12 * (int(name[1]) + 1) + NAMES[name[0]]
    return 440 * 2 ** ((midi - 69) / 12)


def clock(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def band(values, freq, width):
    b, a = signal.iirpeak(freq, width, fs=RATE)
    return signal.lfilter(b, a, values)


def cutoff(t, seconds, ramp):
    return np.clip((seconds - t) / ramp, 0, 1) ** 2


def silk(note, length, rng, bent=False):
    f = hz(note)
    seconds = length + .96
    t = clock(seconds)
    # A left-hand press pulls the ringing string slightly sharp and relaxes.
    bend = .010 * np.exp(-((t - length * .65) / .13) ** 2) if bent else 0
    fundamental = TAU * f * np.cumsum(
        1 + bend + .0037 * np.exp(-t * 19), dtype=float) / RATE
    vibration = np.zeros_like(t)
    pick = rng.uniform(.16, .25)
    for partial in range(1, min(13, int(13800 / f))):
        strength = np.sin(np.pi * pick * partial) / partial ** 1.35
        decay = np.exp(-t * (1.55 + .48 * partial ** 1.12))
        phase = partial * (1 + partial ** 2 * .000033) * fundamental
        vibration += strength * decay * (
            .74 * np.sin(phase) + .26 * np.sin(phase * 1.0018 + .35))
    vibration *= (1 - np.exp(-t * 170)) * cutoff(t, seconds, .2)
    nail = band(rng.standard_normal(len(t)), 2200, 1.3)
    return vibration + .072 * nail * np.exp(-t * 76) * (1 - np.exp(-t * 600))


def flute(note, length, rng, bright=False):
    f = hz(note)
    t = clock(length)
    envelope = np.minimum(1, t / .15) ** 1.25 * cutoff(t, length, min(.27, .4 * length))
    # Scoop into the fingerhole, then let vibrato grow a little on held notes.
    breath_knots = rng.uniform(-1, 1, int(length * 11) + 3)
    breath = np.interp(t * 11, np.arange(len(breath_knots)), breath_knots)
    pitch = 1 - .026 * np.exp(-t * 19) + .0013 * breath
    pitch += .0033 * np.sin(TAU * 4.6 * t) * np.clip(t - .18, 0, .8)
    phase = TAU * f * np.cumsum(pitch) / RATE
    pipe = np.sin(phase) + .19 * np.sin(2 * phase + .6) + .105 * np.sin(3 * phase)
    if bright:
        pipe += .14 * np.sin(phase * 3 + .34) + .105 * np.sin(phase * 5)
    turbulence = rng.standard_normal(len(t))
    air = band(turbulence, 1250, .85) + .24 * band(turbulence, 2850, 1.2)
    return envelope * (.40 * pipe * (1 + .085 * breath) + .21 * air)


def bowed(note, length, rng, slide):
    """Model a bowed string feeding the small resonant body of a huqin."""
    f = hz(note)
    t = clock(length + .09)
    # A stopped string settles from a finger slide; vibrato comes from the
    # left hand only after the bow has caught the note.
    cents = slide * 100 * np.exp(-t / .052)
    cents += (9 + 1.6 * np.sin(TAU * .73 * t)) * np.sin(TAU * 5.15 * t) * np.clip((t - .1) / .28, 0, 1)
    phase = TAU * f * np.cumsum(2 ** (cents / 1200)) / RATE
    grain = rng.standard_normal(len(t))
    stroke = np.zeros_like(t)
    for n in range(1, min(23, int(13400 / f))):
        harmonic = n * f
        skin = .64 + .76 * np.exp(-((harmonic - 1180) / 620) ** 2)
        skin += .33 * np.exp(-((harmonic - 2450) / 780) ** 2)
        stroke += skin * np.sin(n * phase) / n ** 1.28
    swell = (.83 + .17 * np.sin(np.pi * np.clip(t / length, 0, 1))) * (1 - np.exp(-t * 28))
    rosin = band(grain, 1800, 1.2) * (.029 + .060 * np.exp(-t * 24))
    return (.48 * stroke + rosin) * swell * cutoff(t, length + .09, min(.2, length * .45))


def round_lute(note, length, rng):
    """A lower, round-bodied plucked voice, damped by the stopping hand."""
    f = hz(note)
    t = clock(length + .23)
    phase = TAU * f * (t + .00019 * (1 - np.exp(-t * 41)))
    strike = rng.uniform(.24, .31)
    string = np.zeros_like(t)
    for n in range(1, min(13, int(12500 / f))):
        ringing = np.sin(n * phase * (1 + .000019 * n * n))
        string += np.sin(np.pi * strike * n) / n ** 1.40 * ringing * np.exp(-t * (2.1 + .63 * n))
    wood = .24 * band(string, 230, 1.25) + .14 * band(string, 470, 1.7)
    brush = band(rng.standard_normal(len(t)), 1040, 1.3) * np.exp(-t * 63)
    return (.93 * string + wood + .075 * brush) * (1 - np.exp(-t * 260)) * cutoff(t, length + .23, .23)


def pear_lute(note, length, rng, tremolo):
    """Alternating nail positions give each pipa tremolo stroke its own attack."""
    f = hz(note)
    seconds = length + .27
    out = np.zeros(round(seconds * RATE))
    onset = .0
    i = 0
    while onset < length:
        start = round(onset * RATE)
        t = clock(min(.9, (len(out) - start) / RATE))
        pick = rng.uniform(.10, .145) if i % 2 == 0 else rng.uniform(.15, .19)
        phase = TAU * f * (t + .00017 * (1 - np.exp(-t * 45))) * rng.uniform(.99955, 1.00045)
        stroke = np.zeros_like(t)
        for n in range(1, min(19, int(14200 / f))):
            pluck = np.sin(np.pi * pick * n) / n ** 1.23
            stroke += pluck * np.sin(phase * n * (1 + .000036 * n*n)) * np.exp(-t * (4.3 + n * 1.2))
        nail = band(rng.standard_normal(len(t)), 2800, 1.1) * np.exp(-t * 95)
        stroke = (1 - np.exp(-t * 450)) * (stroke + .14 * nail)
        weight = [.97, .72, .78, .62, .81][i % 5] if tremolo else 1.0
        out[start:start+len(t)] += weight * stroke
        if not tremolo:
            break
        i += 1
        onset += rng.uniform(.086, .112)
    t = np.arange(len(out)) / RATE
    return out * cutoff(t, seconds, .24)


def mouth_organ(notes, length, rng):
    """Free reeds share a breath, with a separate tongue and pipe for each pitch."""
    if isinstance(notes, str):
        notes = [notes]
    t = clock(length + .10)
    chord = np.zeros_like(t)
    for note in notes:
        delay = rng.uniform(.009, .040)
        age = np.maximum(t - delay, 0)
        f = hz(note) * rng.uniform(.9991, 1.0009)
        phase = TAU * f * age
        reed = np.sin(phase) + .31 * np.sin(phase * 2 + .4) + .24 * np.sin(phase * 3 + .9)
        reed += .13 * np.sin(phase * 5 - .3) + .07 * np.sin(phase * 6 + .65)
        chord += reed * (1 - np.exp(-age * 17))
    breath = .83 + .17 * np.sin(np.pi * np.clip(t / length, 0, 1))
    return .37 * chord / np.sqrt(len(notes)) * breath * cutoff(t, length + .10, min(.28, length * .4))


def drum(low, rng):
    seconds = .68 if low else .19
    t = clock(seconds)
    if low:
        phase = TAU * (85 * t + .98 * (1 - np.exp(-28 * t)))
        skin = .65 * np.sin(phase) + .26 * np.sin(phase * 1.52) * np.exp(-t * 8)
        return (1 - np.exp(-t * 240)) * (
            skin * np.exp(-t * 9.8) +
            band(rng.standard_normal(len(t)), 520, .85) * .29 * np.exp(-t * 47)
        ) * cutoff(t, seconds, .12)
    tap = np.zeros_like(t)
    for f, strength, damping in [(690, .35, 36), (1120, .20, 42), (1740, .12, 62)]:
        tap += np.sin(TAU * f * t) * strength * np.exp(-damping * t)
    return tap * (1 - np.exp(-t * 650)) * cutoff(t, seconds, .05)


def wrap_add(data, start, values):
    start %= len(data)
    count = min(len(values), len(data) - start)
    data[start:start + count] += values[:count]
    if count < len(values):
        data[:len(values) - count] += values[count:]


class Score:
    def __init__(self, tempo, seed):
        self.beat = 60 / tempo
        self.bright_pipe = False
        self.rng = np.random.default_rng(seed)
        self.mix = np.zeros((round(64 * self.beat * RATE), 2))

    def add(self, sound, beat, gain, pan, time_offset=0):
        if beat == 0:
            time_offset = .018 + abs(time_offset)
        start = round((beat * self.beat + time_offset) * RATE)
        stereo = np.array([np.cos(pan * np.pi / 2), np.sin(pan * np.pi / 2)])
        wrap_add(self.mix, start, sound[:, None] * gain * stereo)

    def pick(self, beat, note, gain, pan=.36, length=1.1, bent=False):
        self.add(silk(note, length * self.beat, self.rng, bent), beat, gain, pan,
                 self.rng.uniform(-.012, .012))

    def blow(self, beat, note, beats, gain, pan=.61):
        self.add(flute(note, beats * self.beat, self.rng, bright=self.bright_pipe), beat, gain, pan)

    def bow(self, beat, note, beats, gain, pan=.43, slide=0.0):
        self.add(bowed(note, beats * self.beat, self.rng, slide), beat, gain, pan)

    def lute(self, beat, note, beats, gain, pan=.30):
        self.add(round_lute(note, beats * self.beat, self.rng), beat, gain, pan,
                 self.rng.uniform(-.009, .008))

    def pipa(self, beat, note, beats, gain, pan=.62, tremolo=False):
        self.add(pear_lute(note, beats * self.beat, self.rng, tremolo), beat, gain, pan,
                 self.rng.uniform(-.007, .007))

    def reeds(self, beat, notes, beats, gain, pan=.58):
        self.add(mouth_organ(notes, beats * self.beat, self.rng), beat, gain, pan)

    def strike(self, beat, gain, low):
        self.add(drum(low, self.rng), beat, gain, .49 if low else .71,
                 self.rng.uniform(-.008, .008))


def quay():
    return arrange_quay(Score(68, 449))


def watch():
    score = Score(92, 518)
    score.bright_pipe = True
    return arrange_watch(score)


def master(score, peak_db):
    # Circular room reflections retain the preceding phrase at the loop seam.
    dry = score.mix
    out = dry.copy()
    for delay, gain in [(.032, .12), (.071, .09), (.108, .075), (.172, .047),
                        (.263, .037), (.379, .027), (.509, .014)]:
        reflection = np.roll(dry[:, ::-1], round(delay * RATE), axis=0)
        out += reflection * gain
    out -= np.mean(out, axis=0)
    # Both cues end on a quiet release. Give lossy decoders a zero crossing
    # at the restart, before the next bar's (slightly laid-back) downbeat.
    ramp = np.sin(np.linspace(0, np.pi / 2, round(.014 * RATE))) ** 2
    out[:len(ramp)] *= ramp[:, None]
    out[-len(ramp):] *= ramp[::-1, None]
    out *= 10 ** (peak_db / 20) / np.max(np.abs(out))
    return out.astype(np.float32)


def render(ffmpeg):
    OUT.mkdir(parents=True, exist_ok=True)
    try:
        import soundfile
    except ImportError:
        soundfile = None
        encoders = subprocess.run([ffmpeg, "-encoders"], check=True, capture_output=True).stdout
        encoder = ["-c:a", "libvorbis", "-q:a", "6"] if b"libvorbis" in encoders else [
            "-c:a", "vorbis", "-strict", "experimental", "-b:a", "176k"]
    with tempfile.TemporaryDirectory(dir=OUT.parent) as scratch:
        # Match the preceding edition's dialogue and battle effects by ear-level (LUFS).
        for name, arrange, peak in [("quay", quay, -5.6), ("watch", watch, -6.0)]:
            track = master(arrange(), peak)
            output = Path(scratch) / (name + ".ogg")
            if soundfile:
                with soundfile.SoundFile(output, mode="w", samplerate=RATE, channels=2,
                                         format="OGG", subtype="VORBIS") as writer:
                    for start in range(0, len(track), 8192):
                        writer.write(track[start:start + 8192])
                if soundfile.info(output).frames != len(track):
                    raise ValueError(f"Incomplete Vorbis file: {name}")
            else:
                wav = Path(scratch) / (name + ".wav")
                wavfile.write(wav, RATE, track)
                subprocess.run([ffmpeg, "-y", "-loglevel", "error", "-i", str(wav),
                                *encoder, str(output)], check=True)
            print(f"{name}  {len(track) / RATE:.3f}s  peak {peak:.1f} dBFS")
        for name in ("quay.ogg", "watch.ogg"):
            (Path(scratch) / name).replace(OUT / name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ffmpeg", default="ffmpeg")
    render(parser.parse_args().ffmpeg)
