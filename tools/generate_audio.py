"""Generate the original theme and basic SFX for Los Cuatro Reinos.

Pure Python standard library, no samples or external downloads. Run from the project root:
    python tools/generate_audio.py
"""

from array import array
from pathlib import Path
import math
import random

SR = 32000
BPM = 100.0
BEAT = 60.0 / BPM
BARS = 16
TOTAL_BEATS = BARS * 4
TOTAL_SAMPLES = int(round(TOTAL_BEATS * BEAT * SR))
OUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "audio"

# Chords: bass root and four arpeggio tones, all as MIDI notes.
CHORDS = {
    "Am": (45, [57, 64, 69, 72]),
    "F": (41, [53, 60, 65, 69]),
    "C": (48, [60, 64, 67, 72]),
    "G": (43, [55, 62, 67, 71]),
    "Dm": (50, [62, 65, 69, 74]),
}
PROGRESSION = [
    "Am", "F", "C", "G", "Am", "F", "C", "G",
    "F", "C", "G", "Am", "F", "C", "G", "Am",
]
MELODY = [
    [(0, "E5", 0.5), (0.5, "A5", 0.5), (1, "G5", 0.5), (1.5, "E5", 0.5), (2, "D5", 0.5), (2.5, "E5", 0.5), (3, "C5", 1)],
    [(0, "F5", 0.5), (0.5, "E5", 0.5), (1, "C5", 0.5), (1.5, "D5", 0.5), (2, "E5", 0.5), (2.5, "F5", 0.5), (3, "A5", 1)],
    [(0, "G5", 0.5), (0.5, "E5", 0.5), (1, "D5", 0.5), (1.5, "C5", 0.5), (2, "E5", 0.5), (2.5, "G5", 0.5), (3, "E5", 1)],
    [(0, "D5", 0.5), (0.5, "E5", 0.5), (1, "G5", 0.5), (1.5, "A5", 0.5), (2, "G5", 0.5), (2.5, "D5", 0.5), (3, "B4", 1)],
    [(0, "E5", 0.5), (0.5, "A5", 0.5), (1, "G5", 0.5), (1.5, "E5", 0.5), (2, "D5", 0.5), (2.5, "E5", 0.5), (3, "C5", 1)],
    [(0, "F5", 0.5), (0.5, "E5", 0.5), (1, "C5", 0.5), (1.5, "D5", 0.5), (2, "E5", 0.5), (2.5, "G5", 0.5), (3, "F5", 1)],
    [(0, "E5", 0.5), (0.5, "G5", 0.5), (1, "A5", 0.5), (1.5, "G5", 0.5), (2, "E5", 0.5), (2.5, "D5", 0.5), (3, "C5", 1)],
    [(0, "D5", 0.5), (0.5, "E5", 0.5), (1, "D5", 0.5), (1.5, "B4", 0.5), (2, "C5", 0.5), (2.5, "D5", 0.5), (3, "G4", 1)],
    [(0, "C5", 0.5), (0.5, "F5", 0.5), (1, "A5", 0.5), (1.5, "G5", 0.5), (2, "F5", 0.5), (2.5, "E5", 0.5), (3, "D5", 1)],
    [(0, "E5", 0.5), (0.5, "G5", 0.5), (1, "E5", 0.5), (1.5, "D5", 0.5), (2, "C5", 0.5), (2.5, "E5", 0.5), (3, "G5", 1)],
    [(0, "D5", 0.5), (0.5, "G5", 0.5), (1, "B4", 0.5), (1.5, "C5", 0.5), (2, "D5", 0.5), (2.5, "G5", 0.5), (3, "D5", 1)],
    [(0, "E5", 0.5), (0.5, "A5", 0.5), (1, "E5", 0.5), (1.5, "D5", 0.5), (2, "C5", 0.5), (2.5, "A4", 0.5), (3, "C5", 1)],
    [(0, "A4", 0.5), (0.5, "C5", 0.5), (1, "F5", 0.5), (1.5, "E5", 0.5), (2, "D5", 0.5), (2.5, "C5", 0.5), (3, "A4", 1)],
    [(0, "G4", 0.5), (0.5, "C5", 0.5), (1, "E5", 0.5), (1.5, "G5", 0.5), (2, "E5", 0.5), (2.5, "D5", 0.5), (3, "C5", 1)],
    [(0, "D5", 0.5), (0.5, "E5", 0.5), (1, "G5", 0.5), (1.5, "A5", 0.5), (2, "B5", 0.5), (2.5, "A5", 0.5), (3, "G5", 1)],
    [(0, "E5", 1), (1, "C5", 1), (2, "A4", 1), (3, "A4", 0.5)],
]
ARP_PATTERN = [0, 1, 2, 3, 2, 1, 2, 3]
NOTE_OFFSETS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi_freq(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def note_to_midi(name: str) -> int:
    step = NOTE_OFFSETS[name[0]]
    octave = int(name[1:])
    return 12 * (octave + 1) + step


def add_mono(left, right, start_sec: float, samples, gain: float, pan: float = 0.0) -> None:
    start = int(round(start_sec * SR)) % len(left)
    gl = gain * min(1.0, 1.0 - pan)
    gr = gain * min(1.0, 1.0 + pan)
    total = len(left)
    for i, value in enumerate(samples):
        idx = (start + i) % total
        left[idx] += value * gl
        right[idx] += value * gr


def add_echo(left, right, start_sec: float, samples, gain: float, pan: float) -> None:
    add_mono(left, right, start_sec, samples, gain, pan)
    add_mono(left, right, start_sec + 0.75 * BEAT, samples, gain * 0.22, -pan)
    add_mono(left, right, start_sec + 1.5 * BEAT, samples, gain * 0.07, pan)


def flute(freq: float, duration: float) -> list[float]:
    gate = duration * 0.88
    release = 0.14
    count = int((gate + release) * SR)
    out = [0.0] * count
    phase = 0.0
    for i in range(count):
        t = i / SR
        if t < 0.025:
            env = t / 0.025
        elif t < 0.11:
            env = 1.0 - 0.18 * (t - 0.025) / 0.085
        elif t < gate:
            env = 0.82
        else:
            env = 0.82 * max(0.0, 1.0 - (t - gate) / release)
        vib = 1.0 + 0.006 * math.sin(2 * math.pi * 5.1 * t) * min(1.0, t / 0.2)
        phase += freq * vib / SR
        wave = 0.72 * math.sin(2 * math.pi * phase) + 0.20 * math.sin(4 * math.pi * phase) + 0.08 * math.sin(6 * math.pi * phase)
        out[i] = wave * env
    return out


def pluck(freq: float, duration: float) -> list[float]:
    gate = duration * 0.88
    release = 0.07
    count = int((gate + release) * SR)
    out = [0.0] * count
    phase = 0.0
    for i in range(count):
        t = i / SR
        env = min(1.0, t / 0.004) * math.exp(-t / 0.14)
        if t > gate:
            env *= max(0.0, 1.0 - (t - gate) / release)
        phase += freq / SR
        tri = 4.0 * abs(((phase % 1.0) + 0.25) % 1.0 - 0.5) - 1.0
        out[i] = (0.75 * tri + 0.25 * math.sin(2 * math.pi * phase)) * env
    return out


def bass(freq: float, duration: float) -> list[float]:
    gate = duration * 0.86
    release = 0.09
    count = int((gate + release) * SR)
    out = [0.0] * count
    phase = 0.0
    for i in range(count):
        t = i / SR
        if t < 0.008:
            env = t / 0.008
        elif t < gate:
            env = 0.65 + 0.35 * math.exp(-t / 0.12)
        else:
            env = 0.65 * max(0.0, 1.0 - (t - gate) / release)
        phase += freq / SR
        tri = 4.0 * abs(((phase % 1.0) + 0.25) % 1.0 - 0.5) - 1.0
        out[i] = (0.7 * tri + 0.3 * math.sin(2 * math.pi * phase)) * env
    return out


def pad(freq: float, duration: float) -> list[float]:
    attack = 0.35
    release = 0.35
    count = int((duration + release) * SR)
    out = [0.0] * count
    phase = 0.0
    for i in range(count):
        t = i / SR
        if t < attack:
            env = t / attack
        elif t < duration:
            env = 1.0
        else:
            env = max(0.0, 1.0 - (t - duration) / release)
        phase += freq / SR
        tri = 4.0 * abs(((phase % 1.0) + 0.25) % 1.0 - 0.5) - 1.0
        out[i] = (0.6 * tri + 0.4 * math.sin(2 * math.pi * phase)) * env
    return out


def drum_low() -> list[float]:
    count = int(0.32 * SR)
    out = [0.0] * count
    phase = 0.0
    for i in range(count):
        t = i / SR
        f = 48.0 + 78.0 * math.exp(-t / 0.04)
        phase += f / SR
        env = min(1.0, t / 0.002) * math.exp(-t / 0.09)
        out[i] = math.sin(2 * math.pi * phase) * env
    return out


def tambourine(rng: random.Random) -> list[float]:
    count = int(0.13 * SR)
    out = [0.0] * count
    prev = 0.0
    for i in range(count):
        t = i / SR
        noise = rng.uniform(-1.0, 1.0)
        high = noise - 0.7 * prev
        prev = noise
        env = min(1.0, t / 0.002) * math.exp(-t / 0.035)
        out[i] = high * env * (0.7 if i % 2 == 0 else 0.45)
    return out


def build_theme() -> tuple[list[float], list[float]]:
    left = [0.0] * TOTAL_SAMPLES
    right = [0.0] * TOTAL_SAMPLES
    rng = random.Random(411)
    lead_cache = {}
    pluck_cache = {}
    bass_cache = {}
    pad_cache = {}
    low_drum = drum_low()
    shaker = tambourine(rng)

    for bar, chord_name in enumerate(PROGRESSION):
        bar_start = bar * 4 * BEAT
        root, arp = CHORDS[chord_name]
        for beat, note_name, length in MELODY[bar]:
            key = (note_name, length)
            if key not in lead_cache:
                lead_cache[key] = flute(midi_freq(note_to_midi(note_name)), length * BEAT)
            add_echo(left, right, bar_start + beat * BEAT, lead_cache[key], 0.17, 0.0)
        for step, index in enumerate(ARP_PATTERN):
            midi = arp[index]
            key = (midi, 0.5)
            if key not in pluck_cache:
                pluck_cache[key] = pluck(midi_freq(midi), 0.5 * BEAT)
            pan = -0.32 if step % 2 == 0 else 0.32
            add_echo(left, right, bar_start + step * 0.5 * BEAT, pluck_cache[key], 0.085, pan)
        for beat in range(4):
            key = (root, 1.0)
            if key not in bass_cache:
                bass_cache[key] = bass(midi_freq(root), 1.0 * BEAT)
            add_mono(left, right, bar_start + beat * BEAT, bass_cache[key], 0.17, 0.0)
        for midi in arp[:3]:
            key = (midi, 4)
            if key not in pad_cache:
                pad_cache[key] = pad(midi_freq(midi), 4 * BEAT)
            add_mono(left, right, bar_start, pad_cache[key], 0.024, -0.2 if midi % 2 == 0 else 0.2)
        for beat in (0.0, 2.0):
            add_mono(left, right, bar_start + beat * BEAT, low_drum, 0.15, 0.0)
        for step in range(8):
            add_mono(left, right, bar_start + step * 0.5 * BEAT, shaker, 0.028 if step % 2 == 0 else 0.018, 0.18 if step % 2 == 0 else -0.18)

    peak = max(max(abs(v) for v in left), max(abs(v) for v in right))
    scale = 0.80 / peak if peak > 0 else 1.0
    return [v * scale for v in left], [v * scale for v in right]


def clamp16(value: float) -> int:
    return int(max(-1.0, min(1.0, value)) * 32767)


def write_wav(path: Path, channels: list[list[float]], rate: int = SR) -> None:
    n = len(channels[0])
    pcm = array("h")
    for i in range(n):
        for channel in channels:
            pcm.append(clamp16(channel[i]))
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "wb") as raw:
        import wave
        with wave.open(raw, "wb") as wf:
            wf.setnchannels(len(channels))
            wf.setsampwidth(2)
            wf.setframerate(rate)
            wf.writeframes(pcm.tobytes())


def write_sfx(name: str, samples: list[float], gain: float = 1.0) -> None:
    peak = max(abs(v) for v in samples) or 1.0
    scaled = [v / peak * 0.78 * gain for v in samples]
    write_wav(OUT_DIR / f"{name}.wav", [scaled])
    print(f"wrote {name}.wav ({len(samples) / SR:.2f}s)")


def tone(freq: float, duration: float, wave_kind: str = "sine", attack: float = 0.004, decay: float = 0.12) -> list[float]:
    count = int(duration * SR)
    out = [0.0] * count
    phase = 0.0
    for i in range(count):
        t = i / SR
        env = min(1.0, t / attack) * math.exp(-t / decay) if attack > 0 else math.exp(-t / decay)
        tail = min(1.0, max(0.0, (duration - t) / 0.012))
        phase += freq / SR
        if wave_kind == "tri":
            val = 4.0 * abs(((phase % 1.0) + 0.25) % 1.0 - 0.5) - 1.0
        elif wave_kind == "square":
            val = 1.0 if (phase % 1.0) < 0.5 else -1.0
        else:
            val = math.sin(2 * math.pi * phase)
        out[i] = val * env * tail
    return out


def mix_into(dst: list[float], src: list[float], start: int = 0, gain: float = 1.0) -> None:
    for i, value in enumerate(src):
        idx = start + i
        if 0 <= idx < len(dst):
            dst[idx] += value * gain


def build_sfx() -> None:
    rng = random.Random(1972)
    # UI click.
    click = [0.0] * int(0.07 * SR)
    mix_into(click, tone(1100.0, 0.06, "sine", 0.001, 0.018))
    for i in range(len(click)):
        click[i] += rng.uniform(-1.0, 1.0) * math.exp(-(i / SR) / 0.006) * 0.25
    write_sfx("ui_click", click, 0.6)

    # Select unit: soft two-note chime.
    select = [0.0] * int(0.18 * SR)
    mix_into(select, tone(659.25, 0.1, "tri", 0.002, 0.05), 0, 0.8)
    mix_into(select, tone(880.0, 0.12, "tri", 0.002, 0.06), int(0.05 * SR), 0.7)
    write_sfx("select", select, 0.55)

    # Move: soft step.
    move = [0.0] * int(0.14 * SR)
    mix_into(move, tone(150.0, 0.12, "sine", 0.002, 0.035), 0, 0.9)
    for i in range(len(move)):
        t = i / SR
        move[i] += rng.uniform(-1.0, 1.0) * math.exp(-t / 0.025) * 0.3
    write_sfx("move", move, 0.5)

    # Arrow: twang plus falling whoosh.
    arrow = [0.0] * int(0.28 * SR)
    mix_into(arrow, tone(720.0, 0.16, "tri", 0.001, 0.045), 0, 0.8)
    phase = 0.0
    for i in range(len(arrow)):
        t = i / SR
        freq = 950.0 * math.exp(-t / 0.09) + 260.0
        phase += freq / SR
        noise = rng.uniform(-1.0, 1.0) * math.exp(-((t - 0.04) ** 2) / 0.0025) * 0.35
        arrow[i] += math.sin(2 * math.pi * phase) * math.exp(-t / 0.08) * 0.35 + noise
    write_sfx("arrow", arrow, 0.7)

    # Basic melee hit: thud plus metallic clang.
    hit = [0.0] * int(0.3 * SR)
    mix_into(hit, tone(95.0, 0.22, "sine", 0.002, 0.06), 0, 1.0)
    for freq, gain, decay in ((430.0, 0.45, 0.045), (671.0, 0.32, 0.035), (1210.0, 0.22, 0.03)):
        mix_into(hit, tone(freq, 0.22, "tri", 0.001, decay), 0, gain)
    for i in range(len(hit)):
        t = i / SR
        hit[i] += rng.uniform(-1.0, 1.0) * math.exp(-t / 0.02) * 0.25
    write_sfx("hit", hit, 0.8)

    # Defeat: descending fall.
    defeat = [0.0] * int(0.55 * SR)
    phase = 0.0
    for i in range(len(defeat)):
        t = i / SR
        freq = 330.0 * math.exp(-t / 0.28) + 70.0
        phase += freq / SR
        env = min(1.0, t / 0.01) * math.exp(-t / 0.28) * min(1.0, (0.55 - t) / 0.08)
        defeat[i] = (0.75 * math.sin(2 * math.pi * phase) + 0.25 * math.sin(4 * math.pi * phase)) * env
    write_sfx("defeat", defeat, 0.75)

    # Turn horn: two horn notes.
    turn = [0.0] * int(0.75 * SR)
    mix_into(turn, tone(293.66, 0.42, "tri", 0.04, 0.45), 0, 0.8)
    mix_into(turn, tone(440.0, 0.38, "tri", 0.04, 0.45), int(0.26 * SR), 0.8)
    mix_into(turn, tone(146.83, 0.65, "sine", 0.03, 0.5), 0, 0.35)
    write_sfx("turn", turn, 0.65)

    # Victory fanfare: A minor / C major lift.
    victory = [0.0] * int(1.7 * SR)
    for index, midi in enumerate((69, 72, 76, 81, 84)):
        start = index * int(0.13 * SR)
        mix_into(victory, tone(midi_freq(midi), 0.55, "tri", 0.006, 0.32), start, 0.7)
    mix_into(victory, tone(midi_freq(57), 1.1, "tri", 0.02, 0.85), int(0.5 * SR), 0.4)
    mix_into(victory, tone(midi_freq(64), 1.1, "tri", 0.02, 0.85), int(0.5 * SR), 0.32)
    write_sfx("victory", victory, 0.85)


def main() -> None:
    left, right = build_theme()
    write_wav(OUT_DIR / "theme.wav", [left, right])
    print(f"wrote theme.wav ({TOTAL_SAMPLES / SR:.2f}s, {TOTAL_SAMPLES} frames)")
    build_sfx()


if __name__ == "__main__":
    main()
