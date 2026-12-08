# Zombie generator: the same bodies/outfits/hair as the survivor generator (npcgen.py), but turned:
# dead eyes, open jaw, blood (palette slot 4), torn clothes, hunched reaching arms, shamble,
# lunge, topple-over deaths, a headshot death and a crawl. Palette-index sheets, recoloured in game.
import math, os, sys, random
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[1]
src = open(os.path.join(HERE, "npcgen.py")).read()
src = src[:src.index("\nBUILDS =")]
src = src.replace("OUT = sys.argv[1]", "")
src = src.replace('SLOTS = {"@skin": 1,', 'SLOTS = {"@blood": 4, "@skin": 1,')
# zombie arms branch
src = src.replace("""        if gun:
            hand = (tx - 7, sy + 12)""", """        if pose.get("zarm") is not None:
            k = pose["zarm"] if side > 0 else pose.get("zarmL", pose["zarm"])
            el = (sx + side * 4, sy + 9 - k * 2)
            hand = (sx + side * (3 - k * 2), sy + 15 - k * 7)
            if pose.get("crawl") is not None:
                c = pose["crawl"] * side
                el = (sx + side * 6, sy + 8 + c)
                hand = (sx + side * (9 + c), FEET - 1)
            limb(d, (sx, sy), el, aw, sleeve)
            limb(d, el, hand, aw - 1, skin if pose.get("torn_sleeve", 0) == side else sleeve)
            d.ellipse([hand[0] - 2.5, hand[1] - 2.5, hand[0] + 2.5, hand[1] + 2.5], fill=skin)
            continue
        if gun:
            hand = (tx - 7, sy + 12)""")
src = src.replace("""    # arms
""", """    if pose.get("z"):
        zface(d, hx, hy, hr, tx, sh_y, hip_y, cx, hw, shw, pose, t)
    # arms
""")
exec(src)

BLOOD = hexc("@blood")


def zface(d, hx, hy, hr, tx, sh_y, hip_y, cx, hw, shw, pose, t):
    skin = hexc("@skin")
    rnd = random.Random(t["wseed"])
    # wounds and blood on the clothes (same spots every frame)
    for _ in range(rnd.randint(2, 4)):
        wx = tx + rnd.uniform(-shw + 2, shw - 3); wy = rnd.uniform(sh_y + 3, hip_y - 2)
        r = rnd.uniform(1.0, 2.4)
        d.ellipse([wx - r, wy - r * 0.8, wx + r, wy + r], fill=dark(BLOOD, 0.7))
        d.line([(wx, wy), (wx + rnd.uniform(-1, 1), wy + r + rnd.uniform(2, 6))], fill=BLOOD)   # drip
    for _ in range(rnd.randint(1, 2)):   # torn holes in the shirt showing grey skin
        wx = tx + rnd.uniform(-shw + 3, shw - 4); wy = rnd.uniform(sh_y + 5, hip_y - 4)
        d.polygon([(wx - 2, wy - 1), (wx + 2, wy - 2), (wx + 1, wy + 2), (wx - 1, wy + 3)], fill=dark(skin, 0.8))
    for side in (-1, 1):   # torn knees
        if rnd.random() < 0.6:
            kx = cx + side * hw * 0.7 + side; ky = hip_y + 18
            d.rectangle([kx - 2, ky - 1, kx + 2, ky + 2], fill=dark(skin, 0.85))
    if pose.get("nohead"):
        d.rectangle([0, 0, 99, sh_y - 3], fill=(0, 0, 0, 0))
        d.ellipse([tx - 4, sh_y - 5, tx + 4, sh_y + 1], fill=BLOOD)
        d.rectangle([tx - 2, sh_y - 3, tx + 2, sh_y - 1], fill=dark(BLOOD, 0.6))
        return
    # dead face: dark sockets, pale eyes, no pupils, slack jaw with teeth, blood down the chin
    for exo in (-2.6, 2.6):
        d.rectangle([hx + exo - 2, hy - 2, hx + exo + 2, hy + 1.5], fill=dark(skin, 0.55))
        d.rectangle([hx + exo - 1, hy - 1, hx + exo + 1, hy + 0.5], fill=hexc("e8e8d0"))
    jaw = pose.get("jaw", 2)
    d.rectangle([hx - 2.5, hy + 3, hx + 2.5, hy + 4 + jaw], fill=hexc("2a0a08"))
    d.line([(hx - 2, hy + 3), (hx + 2, hy + 3)], fill=hexc("d8d0b0"))
    d.line([(hx - 1, hy + 4 + jaw), (hx - 1, hy + 6 + jaw)], fill=BLOOD)
    d.line([(hx + 1.5, hy + 4 + jaw), (hx + 1.5, hy + 5 + jaw)], fill=BLOOD)
    if rnd.random() < 0.5:   # a gash on the head
        d.line([(hx - hr + 2, hy - 4), (hx - 1, hy - 2)], fill=BLOOD, width=1)


def zfig(t, **pose):
    pose.setdefault("z", True)
    pose.setdefault("zarm", 0.0)
    return figure(t, pose)


def topple(im, ang, lie=False):
    """fall over backwards-right, pivoting on the feet; lying frames slide into view at the bottom"""
    big = Image.new("RGBA", (300, 300), (0, 0, 0, 0))
    big.alpha_composite(im, (100, 100))
    r = big.rotate(-ang, resample=Image.NEAREST, center=(150, 100 + FEET))
    a = math.radians(ang)
    ox = -math.sin(a) * 38; oy = math.sin(a) * 4
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    out.alpha_composite(r.crop((int(100 - ox), int(100 - oy), int(200 - ox), int(200 - oy))))
    return out


def zanims(t):
    A = {}
    A["idle"] = [zfig(t, bob=(1 if i in (1, 2) else 0), heady=(1 if i in (1, 2) else 0), headx=-1, lean=-1, zarm=0.3 + 0.2 * (i % 2), jaw=2 + i % 2) for i in range(4)]
    w, r = [], []
    for i in range(8):
        p = i / 8 * math.tau
        lift = max(math.sin(p), 0) * 3; lift2 = max(-math.sin(p), 0) * 4   # dragging one leg
        w.append(zfig(t, bob=-abs(math.sin(p)) * 1.2, liftL=lift, liftR=lift2, sway=math.sin(p) * 1.6, headx=math.sin(p) * 1.2 - 1,
                      lean=math.sin(p) * 1.5, zarm=0.8 + 0.3 * math.sin(p), zarmL=0.8 - 0.3 * math.sin(p), jaw=2 + (i % 3 == 0)))
        lift = max(math.sin(p), 0) * 7; lift2 = max(-math.sin(p), 0) * 7
        r.append(zfig(t, bob=-abs(math.sin(p)) * 2.5, liftL=lift, liftR=lift2, sway=math.sin(p) * 1.2, headx=1, heady=1, lean=2,
                      zarm=1.6 + 0.4 * math.sin(p), zarmL=1.6 - 0.4 * math.sin(p), jaw=3))
    A["walk"] = w
    A["run"] = r
    A["attack"] = [zfig(t, zarm=[0.8, 1.6, 2.4, 2.6, 1.2][i], lean=[0, -1, 2, 3, 1][i], heady=[0, -1, 1, 2, 0][i], jaw=[2, 3, 4, 4, 2][i], bob=[0, -1, 1, 1, 0][i]) for i in range(5)]
    A["hurt"] = [zfig(t, lean=-3, headx=-3, heady=-1, zarm=-0.4, jaw=4), zfig(t, lean=-1, headx=-1, zarm=0.2, jaw=3)]
    stand = zfig(t, zarm=0.3, jaw=4, headx=-2, lean=-2)
    nohead = zfig(t, zarm=0.3, lean=-2, nohead=True)
    A["death"] = [topple(stand, a) for a in (0, 12, 32, 55, 75, 88, 90)]
    A["death_hs"] = [topple(nohead, a) for a in (0, 10, 30, 55, 75, 88, 90)]
    A["crawl"] = [zfig(t, bob=44, crawl=[-2, -1, 1, 2, 1, -1][i], zarm=0, heady=1, jaw=2 + i % 2) for i in range(6)]
    A["crawl_death"] = []
    for i in range(5):
        f = zfig(t, bob=44 + i * 3, crawl=0, heady=2 + i, jaw=4)
        A["crawl_death"].append(f)
    return A


ROWS = ["idle", "walk", "run", "attack", "hurt", "death", "death_hs", "crawl", "crawl_death"]
BUILDS = {"slim": dict(sw=0.9, belly=0), "mid": dict(sw=1.0, belly=1), "big": dict(sw=1.15, belly=4)}
TOPS = {"tee": "", "hoodie": "hoodie", "vest": "ranger", "overalls": "overalls_goggles"}
HAIRS = ["short", "long", "afro", "bun", "cap"]
os.makedirs(OUT, exist_ok=True)
only = sys.argv[2] if len(sys.argv) > 2 else ""
n = 0
for b, bd in BUILDS.items():
    for tp, ex in TOPS.items():
        for hr in HAIRS:
            name = "%s_%s_%s" % (b, tp, hr)
            if only and only != name:
                continue
            t = dict(skin="@skin", hair="@hair", style=hr, top="@top", top2="@top", inner="@inner", pants="@pants", shoes="@shoes", extra=ex,
                     wseed=hash(name) & 0xffff, **bd)
            A = zanims(t)
            sheet = Image.new("RGBA", (W * 8, H * len(ROWS)), (0, 0, 0, 0))
            for r_, a in enumerate(ROWS):
                for i, f in enumerate(A[a]):
                    sheet.alpha_composite(f, (i * W, r_ * H))
            sheet.save(os.path.join(OUT, name + ".png"), optimize=True)
            n += 1
print("zombie sheets", n)
