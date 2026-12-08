import sys, os, random
from PIL import Image
D = sys.argv[1]; OUT = sys.argv[2]; mode = sys.argv[3] if len(sys.argv) > 3 else "sheet"
h = lambda v: tuple(int(v[i:i + 2], 16) for i in (0, 2, 4))
def mix(a, b, k): return tuple(int(a[i] + (b[i] - a[i]) * k) for i in range(3))
def dk(a, k): return tuple(int(v * k) for v in a)
SKIN = ["f1c8a4", "c68a5e", "8a5634", "5a3422", "3e2418"]
CLOTH = ["2e3550", "a8382a", "2a7a5a", "c8a040", "3a6a9a", "e8e4da", "d07a30"]
def zpal(rnd):
    g = (138, 128, 128)
    return {1: dk(mix(h(rnd.choice(SKIN)), (122, 140, 106), 0.55), 0.85), 2: dk(h(rnd.choice(["16100c", "4a3020", "8a8a8a", "c89a5a"])), 0.85),
            3: dk(mix(h(rnd.choice(CLOTH)), g, 0.35), 0.75), 5: dk(mix(h(rnd.choice(CLOTH)), g, 0.35), 0.75),
            6: dk(mix(h(rnd.choice(["3a4a6a", "2a2a30", "6a5038", "4a6494"])), g, 0.3), 0.8), 7: h("2a2420"), 4: h("7a1410")}
def paint(im, pal):
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0: continue
            slot = round(r / 16); k2 = g / 128.0
            c = (min(255, g * 2),) * 3 if slot == 15 else tuple(min(255, int(v * k2)) for v in pal.get(slot, (255, 0, 255)))
            px[x, y] = c + (255,)
    return im
rnd = random.Random(3)
files = sorted(f for f in os.listdir(D) if f.endswith(".png"))
if mode == "sheet":
    im = paint(Image.open(os.path.join(D, files[0])).convert("RGBA"), zpal(rnd))
    bg = Image.new("RGBA", im.size, (60, 70, 60, 255)); bg.alpha_composite(im)
    bg.resize((im.width * 2, im.height * 2), Image.NEAREST).save(OUT)
else:
    canvas = Image.new("RGBA", (1000, 200), (90, 105, 85, 255))
    for k in range(20):
        f = files[rnd.randrange(len(files))]
        row = 1 if k >= 10 else 0
        im = paint(Image.open(os.path.join(D, f)).convert("RGBA").crop((100 * (k % 3), 100 * row, 100 * (k % 3) + 100, 100 * row + 100)), zpal(rnd))
        canvas.alpha_composite(im, ((k % 10) * 100, row * 100))
    canvas.resize((2000, 400), Image.NEAREST).save(OUT)
