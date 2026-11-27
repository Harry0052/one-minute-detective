"""Renders every sound in assets/audio for One-Minute Detective.

All audio is synthesised from scratch by tools/audiokit.py (no samples, no
third-party recordings), so it is original and reproducible:

    python3 tools/make_audio.py          # needs numpy, scipy, soundfile

Sound effects are 16-bit mono WAV; the music loop is stereo Ogg Vorbis. The
four layers: tap (interface, footsteps), success (a moment seen, a clue
found, a case closed), failure (a wrong accusation - gentle) and ambience.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np

import audiokit as ak

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
KEY = 62  # D4 - the tune is in D minor
fx = ak.SFX(key=KEY, voice="marimba", scale="minor")
low = ak.SFX(key=KEY - 12, voice="pizz", scale="minor")
bell = ak.SFX(key=KEY + 12, voice="bell", scale="minor")


def mono(parts):
    return ak._mono(parts)


SOUNDS = {
    "tap": (low.tap(), dict(loud_db=-20)),
    "back": (low.back(), dict(loud_db=-20)),
    "toggle_on": (low.toggle(True), dict(loud_db=-20, max_len=0.25)),
    "toggle_off": (low.toggle(False), dict(loud_db=-20, max_len=0.25)),
    "step": (mono([(low.tick(), 0.0, 0.0), (low.tick(), 0.18, -2.0)]), dict(loud_db=-22, max_len=0.35)),
    "rewind": (fx.whoosh(False), dict(loud_db=-20, max_len=0.5, verb=0.2)),
    "seen": (mono([(fx.pop(2), 0.0, 0.0), (bell.chime(4), 0.04, -6.0)]), dict(loud_db=-19, max_len=0.6, verb=0.2)),
    "found": (mono([(fx.pickup(0), 0.0, 0.0), (fx.pickup(4), 0.07, -1.0)]), dict(loud_db=-17, max_len=0.6, verb=0.15)),
    "hint": (bell.chime(2), dict(loud_db=-20, max_len=0.8, verb=0.3)),
    "minute_over": (mono([(bell.chime(0), 0.0, 0.0), (bell.chime(0), 0.3, -3.0)]), dict(loud_db=-17, max_len=1.2, verb=0.35)),
    "solved": (bell.win(), dict(loud_db=-14, verb=0.35)),
    "wrong": (low.lose(), dict(loud_db=-19, max_len=1.0, verb=0.2)),
    "nope": (low.error(), dict(loud_db=-22, max_len=0.3)),
}

THEME = dict(
    bpm=100, root=50, mode="minor", bars=16, seed=1616, prog=[0, 5, 3, 4, 0, 5, 6, 4],
    reverb=dict(decay=1.2, bright=0.5, wet_db=-12), peak_db=-5.0,
    tracks=[
        dict(type="pad", gain=-28, send=0.4, kw=dict(cutoff=1200.0)),
        dict(type="bass", pattern="walk", gain=-15),
        dict(type="arp", inst="pizz", pattern="sparse", gain=-21, oct=1, send=0.2),
        dict(type="melody", inst="marimba", style="sing", gain=-18, oct=1, send=0.25),
        dict(type="drums", pattern="swing", gain=-22),
    ],
)


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, (raw, opts) in SOUNDS.items():
        x = ak.finish_sfx(raw, **opts)
        assert np.isfinite(x).all() and len(x) > 200, name
        ak.save_wav(os.path.join(OUT, name + ".wav"), x)
        st = ak.stats(x)
        print(f"{name:16s} {st['sec']:5.2f} {st['peak_db']:7.1f} {st['rms_db']:7.1f}")
    song = ak.Song(THEME).render()
    assert np.isfinite(song).all()
    ak.save_ogg(os.path.join(OUT, "theme.ogg"), song)
    print("theme", ak.stats(song))


if __name__ == "__main__":
    main()
