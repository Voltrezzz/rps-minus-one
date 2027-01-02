"""Verify a Godot audio_probe.gd stereo capture made at 30 frames per second."""
from array import array
from math import sqrt
import sys
import wave


with wave.open(sys.argv[1]) as track:
    if track.getnchannels() != 2 or track.getsampwidth() != 4:
        raise ValueError("Expected two channels of 32-bit PCM")
    rate = track.getframerate()
    pcm = array("i", track.readframes(track.getnframes()))
if sys.byteorder != "little":
    pcm.byteswap()


def rms(name, start, end):
    data = pcm[2*(start*rate//30):2*(end*rate//30)]
    levels = [sqrt(sum(x*x for x in data[i::2]) / (len(data)//2)) / 2**31 for i in (0, 1)]
    print(name, *[round(n, 7) for n in levels])
    return levels


ambient = rms("room", 4, 12)
left = rms("left tap", 27, 35)
right = rms("right tap", 43, 51)
muted = rms("muted score change", 63, 76)
music = rms("score alone", 89, 104)
paused = rms("pause", 112, 116)
if not (min(ambient) > .001 and min(music) > .001 and
        left[0] > left[1]*1.1 and right[1] > right[0]*1.1 and
        max(muted + paused) == 0 and max(map(abs, pcm)) < 2**31 - 1):
    raise SystemExit("Check music, panning, mute, pause or clipping")
