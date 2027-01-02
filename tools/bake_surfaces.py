"""Bake single-span PBR maps for the table and concrete. No external inputs.

Run with NumPy, SciPy and Pillow from any directory. The game reads only PNGs.
The axes of the table atlas follow the planks, not a repeating square tile.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, map_coordinates

ART = Path(__file__).resolve().parents[1] / "game" / "art"
ART.mkdir(exist_ok=True)
RNG = np.random.default_rng(145)
W, H = 1536, 1024
Y, X = np.mgrid[0:H, 0:W].astype("f")


def noise(width, height=None):
    height = height or width
    rows, cols = int(H / height) + 3, int(W / width) + 3
    lattice = RNG.normal(0, 1, (rows, cols)).astype("f")
    return map_coordinates(lattice, [Y / height + 1, X / width + 1], order=1)


def paint(base, variation):
    return np.clip(np.array(base, dtype="f") + variation[:, :, None], 0, 255)


def mix(a, b, mask):
    t = np.clip(mask[:, :, None], 0, 1)
    return a * (1-t) + b * t


def save(name, color, height, rough):
    # Approximate occlusion from crevices below the local surface.
    ao = np.clip((height - gaussian_filter(height, 5)) * 0.25 + 1, 0.44, 1)
    dy, dx = np.gradient(gaussian_filter(height, 0.65))
    n = np.dstack((-dx, dy, np.ones_like(dx)))
    n /= np.linalg.norm(n, axis=2)[:, :, None]
    for suffix, data in (("albedo", color * ao[:, :, None]), ("normal", 127.5 * (n+1)),
                         ("rough", rough)):
        Image.fromarray(np.clip(data, 0, 255).astype("uint8")).save(ART / f"{name}_{suffix}.png")


def scratches(amount, vertical=False):
    mask = Image.new("L", (W, H))
    pen = ImageDraw.Draw(mask)
    for _ in range(amount):
        x, y = RNG.uniform(0, (W, H))
        n = RNG.exponential(6)
        a = RNG.uniform(-1, 1) if not vertical else RNG.normal(1.57, .25)
        pen.line((x, y, x+n*np.cos(a), y+n*np.sin(a)), int(RNG.uniform(30, 240)))
    return np.asarray(mask) / 255.0


def wood():
    # Tangential cuts bend around knots. End each board with a dark bevel.
    weave = noise(140, 55)
    cross = Y + weave * 4 + noise(31, 16) * .8
    knots = np.zeros_like(Y)
    for x, y, r in [(120,180,19),(340,805,31),(952,601,24),(780,110,13),(1240,345,17),(1375,730,18)]:
        radius = np.hypot((X-x)*.45, Y-y)
        cross += (Y-y) * np.exp(-radius/r) * 2.4
        knots += np.exp(-radius/(r*.6))
    rings = np.sin(cross * .81 + np.sin(cross*.125) + noise(120,18))
    fibers = noise(78, 1.4) + noise(16, 1.1) * .7
    fine = noise(1)
    plank = np.clip((Y + noise(55)*.6) // 128, 0, 7).astype(int)
    offset = np.array([-6, 6, -9, 4, -5, 0, 9, -4])[plank]
    seam = 64 - abs((Y + noise(42)*.55) % 128 - 64)
    groove = np.clip(1-seam/3.4, 0, 1)
    scar = scratches(6900)
    grain = offset + 10*weave + 7*fibers + 6*rings + 4*fine - knots*100 - groove*85
    # Wear runs across the planks where wrists have polished the finish.
    wear = np.exp(-((Y-849)/116)**2) * (.6+.15*noise(76))
    stains = np.zeros_like(X)
    for x, y, r in [(220,488,72),(239,478,69),(1192,662,59),(1328,363,47)]:
        d = np.hypot(X-x, Y-y)
        stains += (np.exp(-((d-r)/3.1)**2) + .23*(d<r)) * (.55+.22*noise(24))
    edge = np.minimum.reduce([X, Y, W-X, H-Y])
    damage = np.clip((7+5*noise(18)-edge)*.25 + scar, 0, 1)
    color = paint((121, 78, 48), grain - 45*stains + wear*14)
    color = mix(color, paint((201, 159, 108), grain*.45), damage*.74)
    height = -groove*4 - damage*1.4 + fibers*.08 + rings*.09 + fine*.055
    rough = 155 + 23*weave + 7*fibers + 6*fine - 76*wear + 41*damage + 42*stains
    save("oak", color, height, rough)


def concrete():
    coarse, flakes, pits, grit = noise(135), noise(21), noise(3), noise(1)
    height = noise(42)*.7 + flakes*.33 + pits*.22 + grit*.11
    holes = np.clip(-pits - 1.08, 0, 1)
    pigment = 13*coarse + 10*flakes + 6*pits + 9*grit - 45*holes
    paint_line = Y - 471 + 4*noise(72) + 3*grit
    missing = noise(81)*.7 + flakes*.6 + .41*grit + .4*pits
    chips = np.clip(4*(missing - 1.34 + np.exp(-abs(paint_line)/13)), 0, 1)
    teal = (paint_line > 0) * (1-chips)
    color = mix(paint((156, 154, 132), pigment), paint((49, 81, 74), pigment*.62), teal)
    stripe = (paint_line > 14)*(paint_line < 21)*(1-chips)
    color = mix(color, paint((165, 139, 94), pigment), stripe)
    runoff = np.clip(noise(7, 134)+noise(49, 160)*.8-.65, 0, 1)*.25
    damp = np.clip(.65 - np.minimum.reduce([Y,H-Y,X,W-X])*.0035 + coarse*.14, 0, .7)
    color = mix(color, paint((27, 21, 12), pigment*.25), runoff+damp)
    # Linked, branching plaster fractures and old form tie holes.
    cracks = Image.new("L", (W,H))
    pen = ImageDraw.Draw(cracks)
    def fracture(x, y, angle, count, width):
        for i in range(count):
            length = RNG.uniform(3,12)
            a = angle+RNG.normal(0,.54)
            px, py = x+length*np.cos(a), y+length*np.sin(a)
            pen.line((x,y,px,py), 220, width)
            if width > 1 and RNG.random() < .105:
                fracture(px,py,a+RNG.choice([-1,1])*.8,12,width-1)
            x,y = px,py
    for _ in range(14):
        fracture(*RNG.uniform(0,(W,H)), RNG.uniform(0,6.28), int(RNG.integers(16,63)), 2)
    for i in [114,502,1024,1430]:
        for j in [162,371,643,883]:
            pen.ellipse((i-5,j-5,i+5,j+5),fill=250)
    cut = np.asarray(cracks)/255 + scratches(3000,True)*.25
    height += teal*.5 - holes*.84 - cut*2
    save("cell", color*(1-.55*cut[:,:,None]), height, 215 - 45*teal + 12*flakes + 6*grit)


if __name__ == "__main__":
    wood()
    concrete()
