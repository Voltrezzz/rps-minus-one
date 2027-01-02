"""Short original Foley cue for surviving a blank. No external samples."""
import math
from pathlib import Path
import struct
import wave

RATE = 24000
def beat(t):
    value = 0
    for onset, volume in [(0,1), (.53,.83), (1.13,.53)]:
        for offset, frequency, gain in [(0,61,1), (.146,83,.68)]:
            a = t - onset - offset
            if 0 < a < .35:
                phase = math.tau * (frequency*a + .55*(1-math.exp(-42*a)))
                envelope = (1-math.exp(-90*a)) * math.exp(-23*a)
                value += volume * gain * envelope * (math.sin(phase) + .31*math.sin(2*phase))
    return value

with wave.open(str(Path(__file__).resolve().parents[1]/'game/sound/heartbeat.wav'),'wb') as out:
    out.setparams((1,2,RATE,0,'NONE','NONE'))
    out.writeframes(b''.join(struct.pack('<h',round(26500*beat(i/RATE))) for i in range(39600)))
