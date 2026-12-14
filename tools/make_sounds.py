#!/usr/bin/env python3
"""Generate Wrap the Earth sound effects. Usage: python3 make_sounds.py [directory]"""

import math
import random
import struct
import sys
import wave
from pathlib import Path

RATE = 44_100
TAU = 2 * math.pi
DEST = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def buffer(seconds):
    return [0.0] * round(RATE * seconds)


def ping(track, offset, note, volume, decay, bend=0, bell=False):
    """Rounded pluck with pitch settling, fast-decaying overtones and a soft attack."""
    f = hz(note)
    start = round(offset * RATE)
    for i in range(start, len(track)):
        t = (i - start) / RATE
        env = volume * (1 - math.exp(-t * 680)) * math.exp(-t / decay)
        phase = TAU * f * (t + .026 * bend * (1 - math.exp(-t / .026)))
        body = math.sin(phase)
        if bell:
            body += .33 * math.sin(2.013 * phase) * math.exp(-t * 13)
            body += .16 * math.sin(3.716 * phase) * math.exp(-t * 33)
            body += .09 * math.sin(1.007 * phase)
        else:
            body += .40 * math.sin(2 * phase) * math.exp(-t * 6)
            body += .17 * math.sin(3 * phase) * math.exp(-t * 16)
        track[i] += body * env


def save(name, track, peak):
    """Add early reflections, taper the tail, then encode little-endian mono PCM."""
    mixed = track.copy()
    for delay, gain in ((.019, .085), (.033, -.048), (.058, .042)):
        lag = round(delay * RATE)
        for i in range(lag, len(track)):
            mixed[i] += gain * track[i - lag]
    for i in range(round(.025 * RATE)):
        mixed[-i - 1] *= .5 - .5 * math.cos(math.pi * i / (.025 * RATE))
    scale = peak * 32767 / max(map(abs, mixed))
    samples = [round(x * scale) for x in mixed]
    with wave.open(str(DEST / (name + '.wav')), 'wb') as wav:
        wav.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        wav.writeframes(struct.pack('<%dh' % len(samples), *samples))


def swoosh():
    """Filter air noise with two moving band-pass resonators and a faint whistle."""
    track = buffer(1.5)
    rng = random.Random(1837)
    phase = low = band = high_low = high_band = 0.0
    for i in range(len(track)):
        t = i / RATE
        x = i / (len(track) - 1)
        arc = math.sin(math.pi * x)
        # One pass near the listener, followed by a softer return.
        near = math.exp(-((x - .38) / .16) ** 2)
        far = math.exp(-((x - .78) / .14) ** 2)
        wind = rng.uniform(-1, 1)
        f = 2 * math.sin(math.pi * (390 + 830 * near + 410 * far) / RATE)
        low += f * band
        band += f * (wind - low - .52 * band)
        h = 2 * math.sin(math.pi * (2300 + 1300 * near + 900 * far) / RATE)
        high_low += h * high_band
        high_band += h * (wind - high_low - .72 * high_band)
        phase += TAU * (300 + 310 * arc + 90 * near - 70 * far) / RATE
        flutter = 1 + .055 * math.sin(43 * t) + .026 * math.sin(103 * t)
        env = arc ** .65 * (.32 + .65 * near + .55 * far)
        track[i] = env * flutter * (band + .20 * high_band + .09 * math.sin(phase))
    save('wrap', track, .18)


def main():
    DEST.mkdir(parents=True, exist_ok=True)
    start = buffer(.115)
    ping(start, 0, 74, 1.0, .027, -.43)
    save('start', start, .32)

    swoosh()

    miss = buffer(.43)
    ping(miss, 0, 57, .81, .048, .17)
    ping(miss, .125, 50, 1.0, .082, .28)
    save('miss', miss, .37)

    success = buffer(.74)
    for i, note in enumerate((74, 78, 81, 86)):
        ping(success, .081 * i, note, .85, .115, -.012, True)
    ping(success, .243, 62, .7, .125)
    ping(success, .315, 93, .26, .053, bell=True)
    save('success', success, .41)

    buy = buffer(.375)
    ping(buy, 0, 81, .84, .056, -.02, True)
    ping(buy, .072, 86, .72, .086, bell=True)
    ping(buy, .072, 74, .55, .077)
    save('buy', buy, .33)


if __name__ == '__main__':
    main()
