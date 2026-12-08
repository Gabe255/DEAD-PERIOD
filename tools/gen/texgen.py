"""Tileable, near-white detail textures for DEAD PERIOD (tinted in-game by each material's colour).
Run: python3 tools/gen/texgen.py  -> writes assets/textures/*.png"""
import numpy as np
from PIL import Image
rng = np.random.default_rng(11)
OUT = "assets/textures/"

def noise(n, scale, ax=1.0, ay=1.0):
    """Seamless noise: white noise low-passed in frequency space (wraps at the edges). ax/ay stretch it."""
    w = rng.standard_normal((n, n))
    fy = np.fft.fftfreq(n)[:, None] * n * ay
    fx = np.fft.fftfreq(n)[None, :] * n * ax
    r = np.sqrt(fx ** 2 + fy ** 2)
    f = np.exp(-(r / scale) ** 2)
    out = np.real(np.fft.ifft2(np.fft.fft2(w) * f))
    out -= out.min(); out /= out.max() + 1e-9
    return out

def fbm(n, base, octaves=4, ax=1.0, ay=1.0):
    t = np.zeros((n, n)); amp = 1.0; tot = 0
    for o in range(octaves):
        t += noise(n, base * 2 ** o, ax, ay) * amp; tot += amp; amp *= 0.5
    return t / tot

def save(name, v, rgb=(1, 1, 1)):
    v = np.clip(v, 0, 1)
    img = np.stack([v * rgb[0], v * rgb[1], v * rgb[2]], -1)
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), "RGB").save(OUT + name + ".png")

def lines(n, count, length, width, jitter=0.6):
    """Random wandering dark lines that wrap (cracks)."""
    m = np.zeros((n, n))
    for _ in range(count):
        x, y = rng.uniform(0, n, 2); a = rng.uniform(0, 2 * np.pi)
        for _ in range(length):
            a += rng.normal(0, jitter * 0.3)
            x = (x + np.cos(a)) % n; y = (y + np.sin(a)) % n
            for dx in range(-width, width + 1):
                m[int(y) % n, int(x + dx) % n] = 1
    return m

# grass: fine blades + clumps + lighter patches
n = 512
blades = noise(n, 160, ax=1.0, ay=0.3) * (0.6 + 0.4 * rng.random((n, n)))
g = 0.3 * fbm(n, 5) + 0.25 * fbm(n, 40) + 0.45 * blades
g = (g - g.min()) / (g.max() - g.min())
g = 0.6 + 0.4 * g
save("grass", g, (0.97, 1.0, 0.94))

# asphalt: speckled aggregate, worn patches, cracks
a = 0.7 + 0.12 * fbm(n, 10) + 0.12 * (rng.random((n, n)) > 0.93) - 0.1 * (rng.random((n, n)) > 0.95)
a += 0.06 * noise(n, 4)
cr = lines(n, 7, 220, 0, jitter=0.25)
a = a * (1 - 0.45 * cr)
save("asphalt", a)

# planks: 4 boards, grain, seams, nails
n = 256
grain = fbm(n, 24, ax=1.0, ay=0.08)
p = 0.72 + 0.22 * grain
bh = n // 4
for i in range(4):
    p[i * bh:(i + 1) * bh] *= rng.uniform(0.9, 1.05)
    p[i * bh:i * bh + 2] *= 0.55
    for x0 in rng.integers(0, n, 2):
        p[i * bh + 4:i * bh + 7, x0:x0 + 3] *= 0.6
        p[(i + 1) * bh - 7:(i + 1) * bh - 4, x0:x0 + 3] *= 0.6
save("planks", p)
save("crate", np.pad(p[8:-8, 8:-8], 8, constant_values=0.6))

# siding: lap boards with a shadow under each edge
s = 0.86 + 0.08 * fbm(n, 20, ax=1.0, ay=0.1)
bh = n // 8
for i in range(8):
    y0 = i * bh
    for k in range(bh):
        s[y0 + k] *= 0.8 + 0.2 * (k / bh) ** 0.5
    s[y0:y0 + 2] *= 0.6
save("siding", s)

# shingles: staggered tabs with dark gaps and granules
sh = 0.72 + 0.18 * fbm(n, 30) + 0.08 * (rng.random((n, n)) - 0.5)
rows, cols = 8, 6
rh, cw = n // rows, n // cols
for r in range(rows):
    tint = rng.uniform(0.88, 1.06, cols)
    off = (cw // 2) * (r % 2)
    for c in range(cols):
        x0 = (c * cw + off) % n
        xs = (np.arange(cw) + x0) % n
        sh[r * rh:(r + 1) * rh][:, xs] *= tint[c]
        sh[r * rh:(r + 1) * rh, x0] *= 0.5
    sh[r * rh:r * rh + 3] *= 0.55
save("shingles", sh)

# bark: vertical ridges
b = fbm(n, 30, ax=0.06, ay=1.0)
b = 0.55 + 0.45 * b + 0.08 * noise(n, 40)
save("bark", b)

# needles: dense short strokes
nd = 0.72 + 0.1 * fbm(n, 12)
for _ in range(5200):       # short needle strokes, light and dark, mostly slanting
    x, y = rng.uniform(0, n, 2); a = rng.normal(-0.9 if rng.random() < 0.5 else 0.9, 0.25)
    v = rng.choice([0.45, 0.55, 1.05, 1.15])
    for k in range(int(rng.uniform(5, 10))):
        xi = int(x + np.sin(a) * k) % n; yi = int(y - np.cos(a) * k) % n
        nd[yi, xi] = nd[yi, xi] * 0.4 + v * 0.6
save("needles", nd, (0.96, 1.0, 0.95))

# rock / concrete: blotches, pits, faint form lines
r = 0.74 + 0.16 * fbm(n, 8) + 0.06 * noise(n, 60) - 0.18 * (rng.random((n, n)) > 0.985)
save("rock", r)

# brick: running bond with mortar
br = np.full((n, n), 0.92)
rows, cols = 8, 4
rh, cw = n // rows, n // cols
for rr in range(rows):
    off = (cw // 2) * (rr % 2)
    for c in range(cols):
        x0 = (c * cw + off) % n
        xs = (np.arange(3, cw - 3) + x0) % n
        br[rr * rh + 3:(rr + 1) * rh - 3][:, xs] = rng.uniform(0.66, 0.84)
br *= 0.9 + 0.12 * fbm(n, 30)
save("brick", br)

# grain: very subtle all-purpose surface variation for furniture and trim
n = 128
gr = 0.88 + 0.12 * fbm(n, 16)
save("grain", gr)
print("textures done")
