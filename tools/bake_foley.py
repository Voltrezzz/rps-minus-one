"""Build original mono Foley, with no input recordings. Python 3 and NumPy."""
import wave
from pathlib import Path
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "game" / "sound"
RATE = 24000
rng = np.random.default_rng(6204)


def time(duration):
    return np.arange(round(duration * RATE)) / RATE


def sine(cycles):
    return np.sin(np.pi * 2 * cycles)


def band(t, hz, width):
    # Shaping discrete FFT bins gives periodic noise for seamless room loops.
    f = np.fft.rfftfreq(len(t), 1 / RATE)
    spectrum = np.fft.rfft(rng.normal(size=len(t)))
    y = np.fft.irfft(spectrum * np.exp(-0.5 * ((f - hz) / width)**2), len(t))
    return y / y.std()


def pulse(t, onset, attack, tail):
    a = np.maximum(t - onset, 0)
    return -np.expm1(-a / attack) * np.exp(-a / tail)


def write(name, x, peak, loop=False):
    if not loop:
        # Two short early reflections off concrete, then taper the tail.
        for delay, gain in [(407, .16), (683, -.09)]:
            x[delay:] += gain * x[:-delay].copy()
        x[-240:] *= np.linspace(1, 0, 240)
    x -= x.mean()
    data = np.rint(x * (32767 * peak / np.max(np.abs(x)))).astype('<i2')
    with wave.open(str(OUT / (name + '.wav')), 'wb') as out:
        out.setparams((1, 2, RATE, 0, 'NONE', 'NONE'))
        out.writeframes(data.tobytes())


t = time(4)
write('ballast', (.78 + .06 * sine(.75*t)) * sine(100*t) + .19*sine(200*t)
      + .07*sine(400*t) + .035*band(t, 1260, 320), .16, True)

t = time(13)
rumble = .57 * band(t, 90, 32) + .13 * band(t, 215, 63)
for start in (2.3, 2.79, 9.7):
    age = (t - start) % 13
    rumble += pulse(age, 0, .022, .43) * (1.3*sine(117*age) + .6*band(t, 400, 172))
write('pipes', rumble * (.78 + .22*sine(t/13)), .28, True)

t = time(9)
air = band(t, 1230, 420) + .55 * band(t, 413, 109)
breath = np.zeros_like(t)
for start in (0, 4.38):
    breath += .58 * air * pulse(t, start, .54, .44)
    breath += (.6*air + .85*band(t, 505, 140)) * pulse(t, start+1.73, .27, .56)
breath *= np.minimum(1, (9-t)*3)
write('breath', breath, .21, True)

t = time(.92)
strain = (sine(137*t+17*t*t) + .4*sine(399*t+53*t*t) + .3*band(t, 131, 85))
write('chair', strain * (pulse(t, 0, .084, .21)+pulse(t, .34, .045, .08))
      * (.7 + .3*sine(32*t)) + band(t, 76, 30)*pulse(t, .54, .01, .078), .48)

t = time(.55)
write('cloth', (band(t, 692, 451) + .29*band(t, 3550, 1450)) *
      (pulse(t, .01, .069, .09)+.6*pulse(t, .15, .04, .107)), .36)
write('fingers', (band(t, 3200, 1710) + 1.2*band(t, 531, 216)) *
      (pulse(t, .01, .005, .028)+.54*pulse(t, .069, .007, .041)), .35)
wood = sine(108*t+1.3*(1-np.exp(-64*t))) + .41*sine(189*t) + .44*band(t, 151, 75)
write('wood', wood*pulse(t, 0, .002, .072) + .56*band(t, 800, 682)*pulse(t, 0, .001, .014), .63)

t = time(.7)
for name, strikes in [('relay', [0,.03]), ('counter', [0,.042,.115,.26]), ('draw', [0,.123])]:
    x = np.zeros_like(t)
    for j, s in enumerate(strikes):
        a = t-s
        x += (sine((181+21*j)*a) + .47*sine(716*a) + .24*sine(1910*a)) * pulse(t, s, .001, .037)
        x += .79*band(t, 2078, 1400)*pulse(t, s, .0004, .012)
    if name == 'counter':
        x += 1.4*sine(96*t)*pulse(t,.25,.005,.08)
    if name == 'draw':
        x = .35*x + band(t, 277, 102)*pulse(t, 0, .01, .14)
    write(name, x, .46)
