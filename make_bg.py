from PIL import Image, ImageDraw, ImageFilter
import math, random
random.seed(11)
K = 2
W, H = 1920, 1080
def hx(s, a=255): return (int(s[0:2],16), int(s[2:4],16), int(s[4:6],16), a)
def Pw(wx, wy):  # dunia -> piksel (sprite berpusat di (0,256))
    return ((wx + 960) * K, (wy - 256 + 540) * K)

def outside_board(wx, wy, pad=1.0):
    return abs(wx) / (640 * pad) + abs(wy - 256) / (340 * pad) > 1.0

def make():
    im = Image.new("RGBA", (W*K, H*K), hx("5a9a45"))
    d = ImageDraw.Draw(im)
    # petak isometrik bergantian
    for gx in range(-16, 26):
        for gy in range(-16, 26):
            wx, wy = (gx - gy) * 64, (gx + gy) * 32
            if abs(wx) > 1100 or wy < -400 or wy > 950: continue
            c = hx("5a9a45") if (gx + gy) % 2 == 0 else hx("55943f")
            d.polygon([Pw(wx, wy - 32), Pw(wx + 64, wy), Pw(wx, wy + 32), Pw(wx - 64, wy)], fill=c)
    # tekstur rumput
    for _ in range(9000):
        x, y = random.uniform(0, W*K), random.uniform(0, H*K)
        l = random.uniform(5, 11) * K / 2
        g = random.choice([hx("6fb356", 120), hx("4a8638", 120), hx("7bc261", 90)])
        d.line([(x, y), (x + random.uniform(-3, 3), y - l)], fill=g, width=K)
    # bunga kecil
    for _ in range(140):
        wx, wy = random.uniform(-950, 950), random.uniform(-280, 790)
        if not outside_board(wx, wy, 1.12): continue
        x, y = Pw(wx, wy)
        col = random.choice(["ffffff", "fff176", "ff8a80", "f48fb1"])
        r = random.uniform(2.5, 4) * K / 1.5
        d.ellipse([x - r, y - r, x + r, y + r], fill=hx(col))
    # jalan setapak batu melingkari papan (halus)
    path = Image.new("RGBA", im.size, (0, 0, 0, 0))
    pd = ImageDraw.Draw(path)
    pd.polygon([Pw(0, 256 - 330), Pw(660, 256), Pw(0, 256 + 330), Pw(-660, 256)], fill=hx("d9cfa8", 70))
    path = path.filter(ImageFilter.GaussianBlur(26 * K))
    im = Image.alpha_composite(im, path)

    deco = []   # (y_urut, fungsi)
    def tree(wx, wy, s=1.0):
        deco.append((wy, lambda d_, im_: _tree(im_, wx, wy, s)))
    def palm(wx, wy, s=1.0, lean=1):
        deco.append((wy, lambda d_, im_: _palm(im_, wx, wy, s, lean)))
    def rock(wx, wy, s=1.0):
        deco.append((wy, lambda d_, im_: _rock(im_, wx, wy, s)))

    pts = []
    tries = 0
    while len(pts) < 46 and tries < 5000:
        tries += 1
        wx, wy = random.uniform(-930, 930), random.uniform(-250, 780)
        if not outside_board(wx, wy, 1.14) or not outside_board(wx, wy - 110, 1.06): continue
        if any((wx-a)**2 + ((wy-b)*1.6)**2 < 120**2 for a, b in pts): continue
        pts.append((wx, wy))
    for i, (wx, wy) in enumerate(pts):
        r = random.random()
        if r < .45: tree(wx, wy, random.uniform(.9, 1.35))
        elif r < .8: palm(wx, wy, random.uniform(.9, 1.25), random.choice([-1, 1]))
        else: rock(wx, wy, random.uniform(.8, 1.3))
    deco.sort(key=lambda t: t[0])
    for _, fn in deco:
        fn(None, im)
    # vinyet radial halus
    import numpy as np
    yy, xx = np.mgrid[0:H*K, 0:W*K]
    r = np.sqrt(((xx / (W*K) - .5) * 2) ** 2 + ((yy / (H*K) - .5) * 2) ** 2)
    al = (np.clip((r - .75) / .85, 0, 1) ** 1.6 * 120).astype("uint8")
    dark = Image.new("RGBA", im.size, (8, 28, 8, 0))
    dark.putalpha(Image.fromarray(al, "L"))
    im = Image.alpha_composite(im, dark)
    return im.resize((W, H), Image.LANCZOS).convert("RGB")

def _shadow(im, x, y, rx, ry, a=70):
    sh = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse([x - rx, y - ry, x + rx, y + ry], fill=(0, 0, 0, a))
    sh = sh.crop((int(x - rx*2), int(y - ry*2), int(x + rx*2), int(y + ry*2))).filter(ImageFilter.GaussianBlur(6 * K))
    im.alpha_composite(sh, (int(x - rx*2), int(y - ry*2)))

def _tree(im, wx, wy, s):
    x, y = Pw(wx, wy); k = K * s
    _shadow(im, x + 10*k, y + 2*k, 34*k, 12*k)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([x - 5*k, y - 26*k, x + 5*k, y + 2*k], radius=3*k, fill=hx("6d4c2e"))
    d.rounded_rectangle([x - 5*k, y - 26*k, x - 1*k, y + 2*k], radius=2*k, fill=hx("7d5a38"))
    for (dx, dy, r, c) in ((0, -50, 26, "2e7d32"), (-15, -40, 18, "388e3c"), (16, -42, 17, "43a047"),
                           (-3, -62, 17, "4caf50"), (8, -54, 13, "66bb6a")):
        d.ellipse([x + (dx - r)*k, y + (dy - r)*k, x + (dx + r)*k, y + (dy + r)*k], fill=hx(c))
    d.ellipse([x + (-12)*k, y + (-70)*k, x + 4*k, y + (-58)*k], fill=hx("a5d6a7", 150))

def _palm(im, wx, wy, s, lean):
    x, y = Pw(wx, wy); k = K * s
    _shadow(im, x + 14*k * lean, y + 2*k, 36*k, 11*k)
    d = ImageDraw.Draw(im)
    top = (x + 16*k*lean, y - 86*k)
    n = 14
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append((x + (top[0] - x) * t * t + 0, y + (top[1] - y) * t))
    for i in range(n):
        w = (7 - 3 * i / n) * k
        d.line([pts[i], pts[i + 1]], fill=hx("8a6a46") if i % 2 == 0 else hx("6d5236"), width=int(w))
    tx, ty = pts[-1]
    for ang, ln in ((-170, 46), (-140, 50), (-110, 44), (-70, 44), (-40, 50), (-10, 46), (20, 36), (160, 36), (95, 30), (60, 30), (120, 30)):
        a = math.radians(ang)
        ex, ey = tx + math.cos(a) * ln * k, ty + math.sin(a) * ln * k * .8 + (14 * k if abs(math.sin(a)) < .5 else 0)
        mx, my = (tx + ex) / 2, (ty + ey) / 2 - 12 * k
        poly = [(tx, ty), (mx - 5*k, my - 3*k), (ex, ey), (mx + 5*k, my + 6*k)]
        d.polygon(poly, fill=hx("2e9b3f") if ang % 20 else hx("3bb04e"))
        d.line([(tx, ty), (mx, my), (ex, ey)], fill=hx("1f7a2e"), width=max(1, int(1.5*k)))
    for dx in (-5, 4):
        d.ellipse([tx + (dx - 5)*k, ty + 1*k, tx + (dx + 5)*k, ty + 11*k], fill=hx("6d4c2e"))

def _rock(im, wx, wy, s):
    x, y = Pw(wx, wy); k = K * s
    _shadow(im, x + 6*k, y + 4*k, 28*k, 9*k)
    d = ImageDraw.Draw(im)
    d.polygon([(x - 26*k, y), (x - 18*k, y - 20*k), (x + 4*k, y - 26*k), (x + 24*k, y - 12*k), (x + 28*k, y)], fill=hx("8d949e"))
    d.polygon([(x - 18*k, y - 20*k), (x + 4*k, y - 26*k), (x + 2*k, y - 8*k), (x - 22*k, y - 6*k)], fill=hx("aab1ba"))
    d.polygon([(x + 4*k, y - 26*k), (x + 24*k, y - 12*k), (x + 28*k, y), (x + 2*k, y - 8*k)], fill=hx("6f7680"))

if __name__ == "__main__":
    import os; os.makedirs("assets", exist_ok=True)
    make().save("assets/background.png", optimize=True)
    print("ok")
