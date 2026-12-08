# Survivors drawn exactly like the zombies (same 100x100 frames, proportions, shading, outline),
# but alive: real eyes, clean clothes, each one's own look. Front-facing like the zombies.
import math, os, sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops
OUT = sys.argv[1]
W, H = 100, 100
FEET = 97


SLOTS = {"@skin": 1, "@hair": 2, "@top": 3, "@inner": 5, "@pants": 6, "@shoes": 7}
GRAY = 15


def hexc(v, a=255):
    if isinstance(v, str) and v.startswith("@"):
        return (SLOTS[v] * 16, 128, 0, a)
    v = v.lstrip('#'); r, g, b = int(v[0:2], 16), int(v[2:4], 16), int(v[4:6], 16)
    lum = int((r * 0.3 + g * 0.59 + b * 0.11) / 2)
    return (GRAY * 16, lum, 0, a)


def dark(c, k=0.7): return (c[0], int(c[1] * k), 0, c[3])


def lite(c, k=1.18): return (c[0], min(int(c[1] * k), 255), 0, c[3])


PEOPLE_OLD = {
    "mom": dict(skin="6a4630", hair="1a120e", style="bob", top="2a3a6a", top2="1e2c52", inner="d8d8e0",
                pants="2a2a34", shoes="1a1a1a", sw=0.95, belly=0, extra=""),
    "lunch": dict(skin="d8a880", hair="e8e8e8", style="short", top="f0f0ea", top2="d0d0c8", inner="6a9a6a",
                  pants="4a4a52", shoes="2a2a2a", sw=1.1, belly=3, extra=""),
    "kid2": dict(skin="8a5a3a", hair="1a1210", style="twists", top="d8a020", top2="b08018", inner="d8a020",
                 pants="3a3a5a", shoes="e0e0e0", sw=0.95, belly=0, extra="hoodie"),
}


PEOPLE = {
    "ben": dict(skin="7a4c30", hair="1c130e", style="afro", top="2e3550", top2="252b42", inner="e8e6e0",
                pants="a6a6aa", shoes="18181a", sw=0.9, belly=1, extra="tee_print", kid=1.32, grin=1, stripe="c8f030"),
    "ava": dict(skin="5c3826", hair="16100c", style="puffbun", top="eee8e2", top2="d4ccc4", inner="eee8e2",
                pants="4a6494", shoes="e88ac8", sw=0.85, belly=0, extra="hoodie_skirt", kid=1.28, grin=2),
}


def limb(d, a, b, w, col):
    sh = dark(col, 0.72)
    d.line([a, b], fill=sh, width=w); d.ellipse([b[0] - w / 2, b[1] - w / 2, b[0] + w / 2, b[1] + w / 2], fill=sh)
    d.ellipse([a[0] - w / 2, a[1] - w / 2, a[0] + w / 2, a[1] + w / 2], fill=sh)
    d.line([(a[0] - 1, a[1]), (b[0] - 1, b[1])], fill=col, width=max(w - 2, 1))


def rifle(d, a, b):
    """a = stock end, b = muzzle end"""
    d.line([a, b], fill=hexc("1e1e22"), width=4)
    d.line([(a[0], a[1] - 1), (b[0], b[1] - 1)], fill=hexc("44444c"), width=1)
    sx = a[0] + (b[0] - a[0]) * 0.28; sy = a[1] + (b[1] - a[1]) * 0.28
    d.line([a, (sx, sy)], fill=hexc("6a4428"), width=5)          # wooden stock


def figure(t, pose):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    sw = t["sw"]; cx = W / 2 + pose.get("sway", 0)
    skin = hexc(t["skin"]); top = hexc(t["top"]); top2 = hexc(t["top2"]); inner = hexc(t["inner"])
    pants = hexc(t["pants"]); shoes = hexc(t["shoes"]); hair = hexc(t["hair"])
    bob = pose.get("bob", 0)
    hip_y = FEET - 40 + bob
    sh_y = hip_y - 30
    hw = 7 * sw; shw = 10.5 * sw
    ex = t["extra"]
    # long hair goes behind the body
    hx = cx + pose.get("headx", 0); hy = sh_y - 9 + pose.get("heady", 0)
    hr = 6.5 * (1 + (sw - 1) * 0.25) * t.get("kid", 1.0)
    if t.get("kid"):
        hy -= (hr - 6.5) * 0.6
    if t["style"] == "long":
        d.rectangle([hx - hr - 1, hy - 2, hx + hr + 1, sh_y + 12], fill=dark(hair, 0.85))
    if ex == "scarf_pack":   # backpack peeking out behind
        d.rounded_rectangle([cx - shw - 3, sh_y + 2, cx + shw + 3, hip_y - 4], radius=3, fill=hexc("4a4030"))
    # legs
    for side, lift in ((-1, pose.get("liftL", 0)), (1, pose.get("liftR", 0))):
        lhx = cx + side * hw * 0.55
        fx = cx + side * (hw * 0.7 + pose.get("spread", 0))
        fy = FEET - 3 - lift
        kx = (lhx + fx) / 2 + side * (1 + lift * 0.2) + (5 + side * 2) * pose.get("crouch", 0); ky = (hip_y + fy) / 2 - lift * 0.3
        lw = int(8 * min(sw, 1.2))
        limb(d, (lhx, hip_y), (kx, ky), lw, pants); limb(d, (kx, ky), (fx, fy - 2), lw - 1, pants)
        d.rounded_rectangle([fx - lw / 2 - 1, fy - 4, fx + lw / 2 + 2, fy + 1], radius=1, fill=shoes)
        d.line([(fx - lw / 2, fy + 1), (fx + lw / 2 + 1, fy + 1)], fill=dark(shoes, 0.6))
        if t.get("stripe"):
            d.line([(fx - lw / 2, fy - 2), (fx + lw / 2 + 1, fy - 3)], fill=hexc(t["stripe"]), width=1)
    # torso
    tx = cx + pose.get("lean", 0)
    belly = t["belly"]
    body = [(tx - shw, sh_y), (tx + shw, sh_y), (cx + hw + 2 + belly, hip_y + 3), (cx - hw - 2 - belly, hip_y + 3)]
    d.polygon(body, fill=top)
    d.polygon([(tx + shw * 0.15, sh_y), (tx + shw, sh_y), (cx + hw + 2 + belly, hip_y + 3), (cx + 1, hip_y + 3)], fill=top2)
    if ex in ("hoodie",):
        # open jacket / hoodie: inner shirt strip, hood around the neck, drawstrings, pocket
        d.polygon([(tx - 3, sh_y), (tx + 3, sh_y), (cx + 3, hip_y + 2), (cx - 3, hip_y + 2)], fill=inner)
        d.line([(tx, sh_y + 1), (cx, hip_y + 2)], fill=dark(inner, 0.75))
        d.polygon([(tx - shw + 1, sh_y - 1), (tx + shw - 1, sh_y - 1), (tx + 5, sh_y + 5), (tx - 5, sh_y + 5)], fill=dark(inner, 0.9) if t["top"] == "26262c" else dark(top, 0.85))
        if t["top"] == "26262c":   # puffer jacket ridges
            for yy in range(int(sh_y) + 6, int(hip_y), 6):
                d.line([(tx - shw + 2, yy), (tx - 4, yy)], fill=hexc("3a3a42"))
                d.line([(tx + 4, yy), (cx + hw + 1, yy)], fill=hexc("121216"))
    if ex == "tee_print":   # a red comic-style print on the chest (no logo)
        d.polygon([(tx + 1, sh_y + 3), (tx - 4, sh_y + 9), (tx, sh_y + 9), (tx - 2, sh_y + 15), (tx + 4, sh_y + 7), (tx, sh_y + 7)], fill=hexc("e0302a"))   # lightning bolt
    if ex == "hoodie_skirt":
        d.polygon([(tx - shw + 1, sh_y - 1), (tx + shw - 1, sh_y - 1), (tx + 5, sh_y + 5), (tx - 5, sh_y + 5)], fill=dark(top, 0.88))   # hood
        for k, c in enumerate(["f0f0f4", "b060d0", "f0f0f4", "d040a0", "f0f0f4"]):                                                 # bead necklace
            d.point((tx - 4 + k * 2, sh_y + 3 + (1 if k in (1, 3) else (2 if k == 2 else 0))), fill=hexc(c))

    if ex == "overalls_goggles":
        d.polygon([(tx - shw, sh_y), (tx + shw, sh_y), (tx + shw - 2, sh_y + 8), (tx - shw + 2, sh_y + 8)], fill=inner)  # tee
        d.rectangle([tx - shw + 3, sh_y, tx - shw + 6, sh_y + 12], fill=top)
        d.rectangle([tx + shw - 6, sh_y, tx + shw - 3, sh_y + 12], fill=top2)
        d.rectangle([tx - 7, sh_y + 10, tx + 7, sh_y + 18], fill=lite(top, 1.08))           # bib
        d.rectangle([tx - 4, sh_y + 12, tx + 4, sh_y + 15], fill=dark(top, 0.8))            # pocket
        d.rectangle([cx - hw - 2, hip_y - 2, cx + hw + 2, hip_y + 1], fill=hexc("6a4428"))  # tool belt
        d.rectangle([cx + hw - 1, hip_y - 1, cx + hw + 2, hip_y + 6], fill=hexc("8a8a92"))  # wrench
    if ex == "scarf_pack":
        d.line([(tx - shw + 3, sh_y), (cx - hw + 1, hip_y - 4)], fill=hexc("3a3024"), width=2)   # pack straps
        d.line([(tx + shw - 3, sh_y), (cx + hw - 1, hip_y - 4)], fill=hexc("3a3024"), width=2)
        d.line([(tx, sh_y + 3), (cx, hip_y + 2)], fill=dark(top, 0.7))                           # zipper
    if ex == "ranger":
        d.polygon([(tx - 3, sh_y), (tx + 3, sh_y), (tx, sh_y + 6)], fill=inner)
        for px_ in (-6, 6):
            d.rectangle([tx + px_ - 3, sh_y + 6, tx + px_ + 2, sh_y + 11], fill=dark(top, 0.8))  # chest pockets
        d.rectangle([tx - 7, sh_y + 6, tx - 5, sh_y + 8], fill=hexc("d8b040"))                  # badge
        d.rectangle([cx - hw - 3, hip_y - 2, cx + hw + 3, hip_y + 1], fill=hexc("3a2a1c"))       # belt
    # neck + head
    d.rectangle([tx - 2, sh_y - 4, tx + 2, sh_y + 1], fill=dark(skin, 0.82))
    d.ellipse([hx - hr, hy - hr - 1, hx + hr, hy + hr + 1], fill=dark(skin, 0.8))
    d.ellipse([hx - hr, hy - hr - 1, hx + hr - 2, hy + hr], fill=skin)
    st = t["style"]
    if st == "twists":
        d.ellipse([hx - hr - 1.5, hy - hr - 5, hx + hr + 1.5, hy - 3], fill=hair)          # rounded top
        d.rectangle([hx - hr - 1, hy - 5, hx - hr + 1, hy], fill=hair)                  # sides
        d.rectangle([hx + hr - 1, hy - 5, hx + hr + 1, hy], fill=hair)
        for k in range(-3, 4):                                                              # twist texture
            for r_ in range(3):
                px_ = hx + k * 2 + (r_ % 2); py_ = hy - hr - 3 + r_ * 2
                d.point((px_, py_), fill=dark(hair, 0.6))
        for k in range(-3, 4, 2):                                                           # bumpy outline
            d.ellipse([hx + k * 2 - 1, hy - hr - 6, hx + k * 2 + 1, hy - hr - 4], fill=hair)
    elif st == "afro_cap":
        d.ellipse([hx - hr - 4, hy - hr - 4, hx + hr + 4, hy - 2], fill=hair)                     # big curls above
        for sd in (-1, 1):                                                                       # and puffing out the sides
            d.ellipse([hx + sd * (hr + 1) - 3, hy - 6, hx + sd * (hr + 1) + 3, hy + 2], fill=hair)
        d.chord([hx - hr - 1, hy - hr - 6, hx + hr + 1, hy - 3], 180, 360, fill=hexc("d02a2a"))   # red cap
        d.line([(hx - hr, hy - hr - 2), (hx + hr, hy - hr - 2)], fill=hexc("4a8ad8"))             # blue trim
        d.rectangle([hx - hr - 1, hy - 5, hx + hr + 4, hy - 4], fill=hexc("a81e20"))              # brim
        d.ellipse([hx - 4, hy - hr - 5, hx - 1, hy - hr - 2], fill=hexc("f4f0e8"))                # two white patches
        d.ellipse([hx + 1, hy - hr - 5, hx + 4, hy - hr - 2], fill=hexc("f4f0e8"))
    elif st == "afro":   # big round curls, no hat
        d.ellipse([hx - hr - 4, hy - hr - 7, hx + hr + 4, hy - 1], fill=hair)
        for sd in (-1, 1):
            d.ellipse([hx + sd * (hr + 1) - 3, hy - 7, hx + sd * (hr + 1) + 3, hy + 2], fill=hair)
        for k in range(-4, 5, 2):   # curl texture + bumpy top
            d.ellipse([hx + k * 1.8 - 1.5, hy - hr - 9, hx + k * 1.8 + 1.5, hy - hr - 6], fill=hair)
            d.point((hx + k * 1.8, hy - hr - 3), fill=dark(hair, 0.6))
            d.point((hx + k * 1.8 + 1, hy - hr), fill=dark(hair, 0.6))
    elif st == "puffbun":
        d.chord([hx - hr - 1, hy - hr - 2, hx + hr + 1, hy + hr * 0.5], 180, 360, fill=hair)
        d.ellipse([hx - 5, hy - hr - 9, hx + 5, hy - hr + 0], fill=hair)                          # puff on top
        for k in range(-2, 3):
            d.point((hx + k * 2, hy - hr - 6 + abs(k)), fill=dark(hair, 0.6))
        d.polygon([(hx - 9, hy - hr - 6), (hx - 3, hy - hr - 3), (hx - 9, hy - hr + 0)], fill=hexc("e02a2a"))   # big red bow
        d.polygon([(hx - 3, hy - hr - 3), (hx + 1, hy - hr - 7), (hx + 1, hy - hr + 1)], fill=hexc("c81e1e"))
        d.rectangle([hx - 4, hy - hr - 4, hx - 2, hy - hr - 2], fill=hexc("a01818"))
        d.point((hx - hr + 0.5, hy + 1), fill=hexc("f0f0f4")); d.point((hx + hr - 1.5, hy + 1), fill=hexc("f0f0f4"))   # stud earrings
    elif st == "bun":
        d.chord([hx - hr - 1, hy - hr - 2, hx + hr + 1, hy + hr * 0.5], 180, 360, fill=hair)
        d.ellipse([hx - 4, hy - hr - 8, hx + 4, hy - hr + 0], fill=hair)
    elif st == "cap":
        d.chord([hx - hr, hy - hr - 2, hx + hr, hy + hr * 0.4], 180, 360, fill=hair)
        d.chord([hx - hr - 1, hy - hr - 4, hx + hr + 1, hy - 1], 180, 360, fill=hexc("@inner"))
        d.rectangle([hx - hr - 1, hy - 4, hx + hr + 4, hy - 3], fill=dark(hexc("@inner"), 0.75))
    elif st == "bob":
        d.chord([hx - hr - 1, hy - hr - 2, hx + hr + 1, hy + hr * 0.9], 180, 360, fill=hair)
        d.rectangle([hx - hr - 1, hy - 2, hx - hr + 2, hy + 5], fill=hair)
        d.rectangle([hx + hr - 2, hy - 2, hx + hr + 1, hy + 5], fill=hair)
        d.polygon([(hx - hr, hy - 3), (hx + 2, hy - 3), (hx - 2, hy - 1)], fill=hair)            # bangs
    elif st == "long":
        d.chord([hx - hr - 1, hy - hr - 2, hx + hr + 1, hy + hr * 0.7], 180, 360, fill=hair)
        d.rectangle([hx - hr - 1, hy - 3, hx - hr + 1, hy + 7], fill=hair)
        d.rectangle([hx + hr - 1, hy - 3, hx + hr + 1, hy + 7], fill=hair)
    elif st == "short":
        d.chord([hx - hr, hy - hr - 2, hx + hr, hy + hr * 0.4], 180, 360, fill=hair)
    elif st == "hat_beard":
        d.chord([hx - hr, hy - 1, hx + hr, hy + hr + 3], 0, 180, fill=hair)                       # beard
        d.rectangle([hx - 2, hy + 3, hx + 2, hy + 4], fill=dark(skin, 0.6))
        d.rectangle([hx - hr - 4, hy - hr + 1, hx + hr + 4, hy - hr + 3], fill=hexc("6a5a3a"))    # brim
        d.polygon([(hx - hr + 1, hy - hr + 1), (hx + hr - 1, hy - hr + 1), (hx + hr - 3, hy - hr - 5), (hx - hr + 3, hy - hr - 5)], fill=hexc("7a6a46"))
        d.line([(hx - hr + 1, hy - hr), (hx + hr - 1, hy - hr)], fill=hexc("3a2a1c"))
    # face: alive eyes, brows, nose, mouth
    look = pose.get("look", 0)
    for exo in (-2.6, 2.6):
        d.rectangle([hx + exo - 1.5, hy - 1, hx + exo + 1.5, hy + 1], fill=hexc("f4f0e8"))
        d.rectangle([hx + exo - 0.5 + look, hy - 1, hx + exo + 0.5 + look, hy + 1], fill=hexc("1a1410"))
        d.line([(hx + exo - 1.5, hy - 3), (hx + exo + 1.5, hy - 3)], fill=dark(hair, 0.9) if st != "hat_beard" else hexc("6a645a"))
    d.point((hx, hy + 2), fill=dark(skin, 0.72))
    mouth = pose.get("mouth", 0)
    if t.get("grin") and not mouth:   # big kid grin; Ava's missing a front tooth
        d.rectangle([hx - 2, hy + 4, hx + 2, hy + 5], fill=hexc("f4f0ea"))
        d.line([(hx - 2, hy + 6), (hx + 2, hy + 6)], fill=dark(skin, 0.6))
        if t["grin"] == 2:
            d.point((hx, hy + 4), fill=hexc("6a2420"))
    elif st != "hat_beard" or mouth:
        if mouth:
            d.rectangle([hx - 1.5, hy + 3.5, hx + 1.5, hy + 3.5 + mouth], fill=hexc("4a1a18"))
        else:
            d.line([(hx - 1.5, hy + 4), (hx + 1.5, hy + 4)], fill=dark(skin, 0.6))
    # arms
    sleeve = top if ex not in ("overalls_goggles", "tee_print") else inner
    gun = pose.get("gun")
    for side in (-1, 1):
        sx = tx + side * (shw - 1); sy = sh_y + 2
        aw = int(6 * min(sw, 1.25))
        fight = pose.get("fight")
        if fight:
            # fists up; the right hand (screen right) throws: "jab"/"cross" straight out, "hook" curls round
            k = pose.get("reach", 0.0)
            if side > 0 and k > 0:
                if fight == "hook":
                    el = (sx + 8 * k, sy - 3 * k)
                    hand = (sx + 6 + 9 * k, sy - 4 - 4 * k)
                else:
                    el = (sx + 9 * k, sy + 2)
                    hand = (sx + 8 + 14 * k, sy + 1)
            else:
                el = (sx + side * 3, sy + 9)
                hand = (tx + side * 4, sy - 2)
            limb(d, (sx, sy), el, aw, sleeve)
            limb(d, el, hand, aw - 1, sleeve if ex not in ("overalls_goggles",) else skin)
            d.ellipse([hand[0] - 3, hand[1] - 3, hand[0] + 3, hand[1] + 3], fill=skin)   # fist
            d.line([(hand[0] - 2, hand[1] - 1), (hand[0] + 2, hand[1] - 1)], fill=dark(skin, 0.7))
            continue
        if pose.get("search") is not None:
            # crouched, both hands out in front digging through something (screen right), rummaging
            k = pose["search"]
            hand = (tx + 13 + side * 3 + k * side, sy + 21 - (k if side > 0 else -k))
            el = (sx + side * 2 + 3, sy + 9)
            limb(d, (sx, sy), el, aw, sleeve)
            limb(d, el, hand, aw - 1, sleeve if ex not in ("overalls_goggles",) else skin)
            d.ellipse([hand[0] - 2.5, hand[1] - 2.5, hand[0] + 2.5, hand[1] + 2.5], fill=skin)
            continue
        if pose.get("aim") is not None:
            # rifle up at the shoulder, pointing out to screen right; recoil kicks it back
            rc = pose.get("recoil", 0)
            hand = (tx + 18 - rc, sy + 3 - rc * 0.5) if side > 0 else (tx + 6 - rc, sy + 5)
            el = (sx + side * 2 + 4, sy + 8)
            limb(d, (sx, sy), el, aw, sleeve)
            limb(d, el, hand, aw - 1, sleeve if ex not in ("overalls_goggles",) else skin)
            d.ellipse([hand[0] - 2.5, hand[1] - 2.5, hand[0] + 2.5, hand[1] + 2.5], fill=skin)
            if side > 0:
                mz = (tx + 32 - rc, sy + 1 - rc * 0.5)
                rifle(d, (tx + 1 - rc, sy + 6), mz)
                if pose.get("flash"):
                    d.polygon([(mz[0], mz[1] - 4), (mz[0] + 9, mz[1]), (mz[0], mz[1] + 4), (mz[0] + 3, mz[1])], fill=hexc("ffd060"))
                    d.ellipse([mz[0] - 1, mz[1] - 2, mz[0] + 4, mz[1] + 2], fill=hexc("fff4c0"))
            continue
        if gun:
            hand = (tx - 7, sy + 12) if side < 0 else (tx + 7, sy + 15)
            hand = (hand[0] + pose.get("gunx", 0), hand[1] + pose.get("guny", 0))
            el = (sx + side * 2, sy + 10)
        elif side > 0 and pose.get("wave") is not None:
            wv = pose["wave"]
            el = (sx + 6, sy - 2)
            hand = (sx + 8 + wv, sy - 12)
        else:
            sw_ = pose.get("swingL" if side < 0 else "swingR", 0)
            gest = pose.get("gesture", 0) if side > 0 else 0
            el = (sx + side * 2, sy + 11 - abs(sw_) * 0.2)
            hand = (sx + side * (2 + gest * 0.6), sy + 22 - sw_ - gest)
        limb(d, (sx, sy), el, aw, sleeve)
        limb(d, el, hand, aw - 1, sleeve if ex not in ("overalls_goggles",) else skin)
        d.ellipse([hand[0] - 2.5, hand[1] - 2.5, hand[0] + 2.5, hand[1] + 2.5], fill=skin)
        if gun and side < 0:
            rifle(d, (tx + 13 + pose.get("gunx", 0), sy + 20 + pose.get("guny", 0)), (tx - 17 + pose.get("gunx", 0), sy + 6 + pose.get("guny", 0)))
    # outline (same as the zombies)
    a = im.split()[3]
    edge = ImageChops.subtract(a.filter(ImageFilter.MaxFilter(3)), a)
    ol = Image.new("RGBA", im.size, (GRAY * 16, 11, 0, 255)); ol.putalpha(edge)
    out = Image.new("RGBA", im.size, (0, 0, 0, 0)); out.alpha_composite(ol); out.alpha_composite(im)
    return out


def strip(frames):
    s = Image.new("RGBA", (W * len(frames), H), (0, 0, 0, 0))
    for i, f in enumerate(frames): s.alpha_composite(f, (i * W, 0))
    return s


def anims(t):
    A = {}
    A["idle"] = [figure(t, dict(bob=(1 if i in (1, 2) else 0), heady=(0.5 if i in (1, 2) else 0))) for i in range(4)]
    A["talk"] = [figure(t, dict(mouth=[0, 2, 1, 2][i], gesture=[0, 4, 6, 3][i], headx=[0, 0.6, 0, -0.6][i])) for i in range(4)]
    w, g = [], []
    for i in range(8):
        p = i / 8 * math.tau
        lift = max(math.sin(p), 0) * 5; lift2 = max(-math.sin(p), 0) * 5
        base = dict(bob=-abs(math.sin(p)) * 1.5, liftL=lift, liftR=lift2, sway=math.sin(p) * 0.8)
        w.append(figure(t, dict(base, swingL=math.sin(p) * 4, swingR=-math.sin(p) * 4)))
        g.append(figure(t, dict(base, gun=True, guny=-abs(math.sin(p)) * 1.0)))
    A["walk"] = w
    A["guard_run"] = g if not t.get("kid") else w
    A["guard_idle"] = [figure(t, dict(gun=True, bob=i % 2, look=1)) for i in range(2)] if not t.get("kid") else A["idle"][:2]
    A["wave"] = [figure(t, dict(wave=[0, 3, 0, -3][i], mouth=1 if i % 2 else 0)) for i in range(4)]
    for kind in ("jab", "cross", "hook"):
        reach = [0.0, 0.0, 1.0, 1.0, 0.4]
        lean = [0, -1, 2 if kind != "jab" else 1, 2 if kind != "jab" else 1, 0]
        A[kind] = [figure(t, dict(fight=kind, reach=reach[i], sway=lean[i], mouth=2 if i == 2 else 0)) for i in range(5)]
    A["aim"] = [figure(t, dict(aim=1, bob=i % 2)) for i in range(2)]
    A["shoot"] = [figure(t, dict(aim=1, recoil=[0, 0, 2, 1, 0, 0][i], flash=(i == 2))) for i in range(6)]
    A["search"] = [figure(t, dict(search=[0, 2, -1, 1][i], bob=13, crouch=1, spread=2, lean=4, heady=2, look=1)) for i in range(4)]
    return A



BUILDS = {"slim": dict(sw=0.9, belly=0), "mid": dict(sw=1.0, belly=1), "big": dict(sw=1.15, belly=4)}
TOPS = {"tee": "", "hoodie": "hoodie", "vest": "ranger", "overalls": "overalls_goggles"}
HAIRS = ["short", "bob", "long", "twists", "afro", "bun", "cap"]
ROWS = ["idle", "walk", "talk", "wave"]
os.makedirs(OUT, exist_ok=True)
n = 0
for b, bd in BUILDS.items():
    for tp, ex in TOPS.items():
        for hr in HAIRS:
            t = dict(skin="@skin", hair="@hair", style=hr, top="@top", top2="@top", inner="@inner", pants="@pants", shoes="@shoes", extra=ex, **bd)
            A = anims(t)
            sheet = Image.new("RGBA", (W * 8, H * len(ROWS)), (0, 0, 0, 0))
            for r, a in enumerate(ROWS):
                for i, f in enumerate(A[a]):
                    sheet.alpha_composite(f, (i * W, r * H))
            sheet.save(os.path.join(OUT, "%s_%s_%s.png" % (b, tp, hr)))
            n += 1
print("combos", n)
