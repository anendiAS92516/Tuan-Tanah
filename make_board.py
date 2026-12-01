from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
import math, random

import os
FD = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fonts") + os.sep   # font Fira Sans (lisensi OFL) ikut disertakan
def font(name, size): return ImageFont.truetype(FD + name, int(size))

K = 2            # skala output (supersampling)
S = 256          # piksel per sel pada bidang datar
U = S / 128.0
SIDE = 8
W_OUT, H_OUT = 1920, 1080

GROUP = {
 "LG": "8fe388", "DG": "2e8b57", "LB": "7fd6ff", "DB": "2c4fb3",
 "PK": "ff8fc7", "PU": "9b59d0", "OR": "ff9a3c", "RD": "d93a3a"}
def hx(s, a=255):
    return (int(s[0:2],16), int(s[2:4],16), int(s[4:6],16), a)

# (nama, jenis, kelompok, harga)  -- sama persis dengan tile_db.gd
T = [
 ("START","start",None,0),("Bandar Lampung","prop","LG",60),("Kesempatan","chance",None,0),
 ("Pekanbaru","prop","LG",70),("Gunung Kerinci","special",None,200),("Padang","prop","DG",90),
 ("Medan","prop","DG",100),("Banda Aceh","prop","DG",110),
 ("Penjara","jail",None,0),("Taman Mini","prop","LB",120),("Pontianak","prop","LB",130),
 ("Samarinda","prop","LB",140),("Kesempatan","chance",None,0),("Manado","prop","DB",150),
 ("Gunung Bromo","special",None,200),("Makassar","prop","DB",170),
 ("Festival","festival",None,0),("Jayapura","prop","PK",180),("Gunung Jaya","special",None,200),
 ("Flores","prop","PK",190),("Kesempatan","chance",None,0),("Lombok","prop","PU",200),
 ("Denpasar","prop","PU",210),("Mataram","prop","PU",220),
 ("Kereta Api","station",None,0),("Taman Nasional Komodo","special2",None,200),
 ("Yogyakarta","prop","OR",240),("Semarang","prop","OR",250),("Kesempatan","chance",None,0),
 ("Bandung","prop","RD",270),("Bayar Pajak","tax",None,0),("Jakarta","prop","RD",300)]

def path():
    p = []
    for i in range(SIDE): p.append((SIDE - i, SIDE))
    for i in range(SIDE): p.append((0, SIDE - i))
    for i in range(SIDE): p.append((i, 0))
    for i in range(SIDE): p.append((SIDE, i))
    return p

def fmt(n):  # 60 -> "Rp60.000"
    return "Rp%d.000" % n if n < 1000 else "Rp%d" % n

def wrap(d, text, fnt_name, size, maxw, maxlines):
    words = text.split()
    while size > 8:
        f = font(fnt_name, size)
        lines, cur = [], ""
        for w in words:
            t = (cur + " " + w).strip()
            if d.textlength(t, font=f) <= maxw: cur = t
            else:
                if cur: lines.append(cur)
                cur = w
        lines.append(cur)
        if len(lines) <= maxlines and all(d.textlength(l, font=f) <= maxw for l in lines):
            return lines, f
        size -= 1
    return lines, font(fnt_name, 8)

def text_block(d, cx, cy, lines, f, fill, stroke=None, sw=0, gap=1.1):
    h = f.size * gap
    y = cy - h * (len(lines) - 1) / 2
    for l in lines:
        d.text((cx, y), l, font=f, fill=fill, anchor="mm", stroke_width=sw, stroke_fill=stroke)
        y += h

# ---------------- ikon sederhana ----------------
def icon_mountain(d, cx, cy, s, c1, c2):
    d.polygon([(cx - s, cy + s*.6), (cx - s*.25, cy - s*.7), (cx + s*.2, cy + s*.6)], fill=c1)
    d.polygon([(cx - s*.1, cy + s*.6), (cx + s*.5, cy - s*.35), (cx + s*1.05, cy + s*.6)], fill=c2)
    d.polygon([(cx - s*.25, cy - s*.7), (cx - s*.42, cy - s*.35), (cx - s*.25, cy - s*.42), (cx - s*.07, cy - s*.35)], fill=(255,255,255,255))
def icon_leaf(d, cx, cy, s, c1, c2):
    d.ellipse([cx - s*.9, cy - s*.7, cx + s*.2, cy + s*.5], fill=c1)
    d.ellipse([cx - s*.2, cy - s*.5, cx + s*.9, cy + s*.7], fill=c2)
    d.rectangle([cx - s*.07, cy, cx + s*.07, cy + s*.9], fill=(109,76,46,255))
def icon_star(d, cx, cy, s, fill, outline=None):
    pts = []
    for i in range(10):
        r = s if i % 2 == 0 else s * .45
        a = -math.pi/2 + i * math.pi / 5
        pts.append((cx + r*math.cos(a), cy + r*math.sin(a)))
    d.polygon(pts, fill=fill, outline=outline)
def icon_bars(d, cx, cy, s):
    d.rounded_rectangle([cx - s, cy - s*.8, cx + s, cy + s*.8], radius=s*.2, outline=(255,255,255,255), width=int(s*.18))
    for i in range(-2, 3):
        d.rectangle([cx + i*s*.4 - s*.06, cy - s*.8, cx + i*s*.4 + s*.06, cy + s*.8], fill=(255,255,255,255))
def icon_train(d, cx, cy, s):
    d.rounded_rectangle([cx - s*.8, cy - s*.7, cx + s*.8, cy + s*.4], radius=s*.25, fill=(255,255,255,255))
    d.rectangle([cx - s*.6, cy - s*.5, cx + s*.6, cy - s*.05], fill=(60,150,200,255))
    for dx in (-.4, .4): d.ellipse([cx + dx*s - s*.14, cy + s*.22, cx + dx*s + s*.14, cy + s*.5], fill=(60,60,70,255))
    d.line([cx - s*1.0, cy + s*.75, cx + s*1.0, cy + s*.75], fill=(255,255,255,255), width=int(s*.12))
def icon_coin(d, cx, cy, s, f):
    d.ellipse([cx - s*.8, cy - s*.8, cx + s*.8, cy + s*.8], fill=(255,213,79,255), outline=(255,255,255,255), width=int(s*.1))
    d.text((cx, cy), "$", font=f, fill=(120,80,0,255), anchor="mm")
def icon_arrow(d, cx, cy, s):
    d.polygon([(cx - s, cy - s*.35), (cx + s*.2, cy - s*.35), (cx + s*.2, cy - s*.8), (cx + s, cy),
               (cx + s*.2, cy + s*.8), (cx + s*.2, cy + s*.35), (cx - s, cy + s*.35)], fill=(255,255,255,255))

# ---------------- bidang datar papan ----------------
def make_flat():
    N = 9 * S
    im = Image.new("RGBA", (N, N), hx("efe5c6"))
    d = ImageDraw.Draw(im)
    # ---- halaman tengah: taman + plaza + kolam bermotif kawung ----
    Ni = N
    d.rounded_rectangle([S - 2*U, S - 2*U, 8*S + 2*U, 8*S + 2*U], radius=22*U, fill=hx("c9b98e"))
    lawn = Image.new("RGBA", (Ni, Ni), (0,0,0,0))
    ld = ImageDraw.Draw(lawn)
    st = S // 2
    for i in range(0, 2 * 9):
        for j in range(0, 2 * 9):
            ld.rectangle([i*st, j*st, (i+1)*st, (j+1)*st], fill=hx("5f9f48") if (i + j) % 2 == 0 else hx("579744"))
    lm = Image.new("L", (Ni, Ni), 0)
    ImageDraw.Draw(lm).rounded_rectangle([S + 3*U, S + 3*U, 8*S - 3*U, 8*S - 3*U], radius=18*U, fill=255)
    lawn.putalpha(lm)
    im = Image.alpha_composite(im, lawn)
    d = ImageDraw.Draw(im)
    # petak bunga di empat sudut taman
    random.seed(7)
    for (bx, by) in ((1.5, 1.5), (7.5, 1.5), (1.5, 7.5), (7.5, 7.5)):
        cx, cy = bx * S, by * S
        d.ellipse([cx - .42*S, cy - .42*S, cx + .42*S, cy + .42*S], fill=hx("8d6e4a"))
        d.ellipse([cx - .36*S, cy - .36*S, cx + .36*S, cy + .36*S], fill=hx("3f8a3a"))
        for _ in range(26):
            ang = random.random() * math.tau; rr = math.sqrt(random.random()) * .30 * S
            fx, fy = cx + rr*math.cos(ang), cy + rr*math.sin(ang)
            col = random.choice(["ff5c8a", "ffd54f", "ffffff", "ff8a65", "ba68c8"])
            r = 7*U
            d.ellipse([fx - r, fy - r, fx + r, fy + r], fill=hx(col))
    # plaza pasir
    d.rounded_rectangle([2*S - 4*U, 2*S - 4*U, 7*S + 4*U, 7*S + 4*U], radius=24*U, fill=hx("d6c79a"))
    d.rounded_rectangle([2*S, 2*S, 7*S, 7*S], radius=20*U, fill=hx("eadfbc"))
    # kolam
    c0, c1 = 2.5 * S, 6.5 * S
    d.rounded_rectangle([c0 - 10*U, c0 - 10*U, c1 + 10*U, c1 + 10*U], radius=22*U, fill=hx("b9ad8a"))
    pond = Image.new("RGBA", (N, N), (0,0,0,0))
    ImageDraw.Draw(pond).rounded_rectangle([c0, c0, c1, c1], radius=16*U, fill=hx("1f7a99"))
    grad = Image.new("RGBA", (N, N), (0,0,0,0))
    gd = ImageDraw.Draw(grad)
    cx = cy = 4.5 * S
    for i in range(40, 0, -1):
        r = i / 40
        gd.ellipse([cx - 2.6*S*r, cy - 2.6*S*r, cx + 2.6*S*r, cy + 2.6*S*r], fill=(80, 200, 220, int(46 * (1 - r)) + 6))
    pond = Image.alpha_composite(pond, grad)
    pm = Image.new("L", (N, N), 0)
    ImageDraw.Draw(pm).rounded_rectangle([c0, c0, c1, c1], radius=16*U, fill=255)
    pat = Image.new("RGBA", (N, N), (0,0,0,0))
    ptd = ImageDraw.Draw(pat)
    step = 40 * U
    n = int(N / step) + 2
    for i in range(n):
        for j in range(n):
            x, y = i * step, j * step
            for dx, dy in ((0.5, 0), (-0.5, 0), (0, 0.5), (0, -0.5)):
                ex, ey = x + dx * step * .55, y + dy * step * .55
                rx, ry = (step*.27, step*.14) if dx != 0 else (step*.14, step*.27)
                ptd.ellipse([ex - rx, ey - ry, ex + rx, ey + ry], outline=(255,255,255,50), width=int(1.5*U))
    pond.putalpha(ImageChops.multiply(pond.getchannel("A"), pm))
    pat.putalpha(ImageChops.multiply(pat.getchannel("A"), pm))
    im = Image.alpha_composite(im, pond)
    im = Image.alpha_composite(im, pat)
    d = ImageDraw.Draw(im)
    # logo
    lf = font("FiraSans-Black.ttf", 74*U); sf = font("FiraSans-ExtraBold.ttf", 38*U)
    d.text((N/2, N/2 - 30*U), "TUAN", font=lf, fill=hx("ffd54f"), anchor="mm", stroke_width=int(8*U), stroke_fill=hx("1b2a38"))
    d.text((N/2, N/2 + 40*U), "TANAH", font=sf, fill=(255,255,255,255), anchor="mm", stroke_width=int(6*U), stroke_fill=hx("1b2a38"))
    icon_star(d, N/2 - 300*U, N/2 + 4*U, 16*U, hx("ffd54f"), hx("1b2a38"))
    icon_star(d, N/2 + 300*U, N/2 + 4*U, 16*U, hx("ffd54f"), hx("1b2a38"))

    # petak cincin
    m = 3 * U
    for i, (gx, gy) in enumerate(path()):
        name, kind, grp, price = T[i]
        x0, y0, x1, y1 = gx * S + m, gy * S + m, (gx + 1) * S - m, (gy + 1) * S - m
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        w = x1 - x0
        corner = i % 8 == 0
        pad = 6 * U
        if kind == "prop":
            d.rounded_rectangle([x0, y0, x1, y1], radius=5*U, fill=hx("faf4de"), outline=hx("b9a878"), width=int(2*U))
            band = 30 * U
            col = hx(GROUP[grp])
            if gy == SIDE:   bx = [x0, y1 - band, x1, y1]
            elif gy == 0:    bx = [x0, y0, x1, y0 + band]
            elif gx == 0:    bx = [x0, y0, x0 + band, y1]
            else:            bx = [x1 - band, y0, x1, y1]
            d.rounded_rectangle(bx, radius=4*U, fill=col, outline=tuple(max(0, v - 70) for v in col[:3]) + (255,), width=int(2*U))
            # area teks = sisa
            tx0, ty0, tx1, ty1 = x0, y0, x1, y1
            if gy == SIDE: ty1 -= band
            elif gy == 0:  ty0 += band
            elif gx == 0:  tx0 += band
            else:          tx1 -= band
            tcx, tcy = (tx0 + tx1) / 2, (ty0 + ty1) / 2
            lines, f = wrap(d, name, "FiraSans-ExtraBold.ttf", 21 * U, (tx1 - tx0) - 2*pad, 2)
            text_block(d, tcx, tcy - 9*U, lines, f, hx("2b2b3a"))
            pf = font("FiraSans-Bold.ttf", 15 * U)
            d.text((tcx, tcy + (len(lines) * 10 + 8) * U / 1.0 * .9), fmt(price), font=pf, fill=hx("6b5a3a"), anchor="mm")
        else:
            base = {"start":"66bb6a","chance":"ffb74d","jail":"90a4ae","festival":"ba68c8",
                    "station":"4fc3f7","tax":"e57373","special":"f0d98a","special2":"f0d98a"}[kind]
            col = hx(base)
            dark = tuple(max(0, v - 80) for v in col[:3]) + (255,)
            d.rounded_rectangle([x0, y0, x1, y1], radius=6*U, fill=col, outline=dark, width=int(3*U))
            d.rounded_rectangle([x0 + 7*U, y0 + 7*U, x1 - 7*U, y1 - 7*U], radius=4*U, outline=(255,255,255,90), width=int(2*U))
            light = kind in ("special", "special2")
            tc = hx("3a2f10") if light else (255,255,255,255)
            sc = None if light else hx("000000", 140)
            sw = 0 if light else int(3*U)
            iy = cy - 26*U
            if kind == "special":   icon_mountain(d, cx, iy, 28*U, hx("7a8f5a"), hx("5d7a45"))
            elif kind == "special2": icon_leaf(d, cx, iy, 26*U, hx("43a047"), hx("2e7d32"))
            elif kind == "chance":
                d.text((cx, iy), "?", font=font("FiraSans-Black.ttf", 66*U), fill=(255,255,255,255), anchor="mm", stroke_width=int(4*U), stroke_fill=hx("a15c00"))
            elif kind == "jail":    icon_bars(d, cx, iy, 26*U)
            elif kind == "festival": icon_star(d, cx, iy, 30*U, hx("ffe082"), hx("6a1b9a"))
            elif kind == "station":  icon_train(d, cx, iy, 28*U)
            elif kind == "tax":      icon_coin(d, cx, iy, 26*U, font("FiraSans-Black.ttf", 34*U))
            elif kind == "start":    icon_arrow(d, cx, iy, 28*U)
            label = name.upper() if kind not in ("special", "special2") else name
            lines, f = wrap(d, label, "FiraSans-ExtraBold.ttf", 21 * U, w - 2*pad, 3 if kind == "special2" else 2)
            text_block(d, cx, cy + 22*U + (6*U if len(lines) == 1 else 0), lines, f, tc, sc, sw)
            if price and kind not in ('special', 'special2'):
                d.text((cx, y1 - 16*U), fmt(price), font=font("FiraSans-Bold.ttf", 14*U), fill=hx("6b5a3a"), anchor="mm")
    # bingkai luar
    d.rectangle([0, 0, N - 1, N - 1], outline=hx("5b4630"), width=int(6*U))
    return im

def to_iso(flat):
    out = Image.new("RGBA", (W_OUT * K, H_OUT * K), (0, 0, 0, 0))
    a = S / (128.0 * K); b = S / 64.0 / K
    coeffs = (a, b, -4.5 * S - 0.0, -a, b, 4.5 * S)
    # koreksi karena X,Y pada skala K: (X/K, Y/K)
    coeffs = (S/(128.0*K), S/(64.0*K), -4.5*S, -S/(128.0*K), S/(64.0*K), 4.5*S)
    return flat.transform(out.size, Image.AFFINE, coeffs, resample=Image.BICUBIC)

def P(wx, wy):  # koordinat dunia -> piksel output
    return ((wx + 576) * K, (wy + 32) * K)

def make_board():
    flat = make_flat()
    top = to_iso(flat)
    canvas = Image.new("RGBA", top.size, (0, 0, 0, 0))
    T_ = 28
    # bayangan
    sh = Image.new("RGBA", top.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    sd.polygon([P(0, 256 + T_ + 10 - 276), P(554, 256 + T_ + 10), P(0, 256 + T_ + 10 + 276), P(-554, 256 + T_ + 10)], fill=(0, 0, 0, 120))
    sh = sh.filter(ImageFilter.GaussianBlur(12 * K))
    canvas = Image.alpha_composite(canvas, sh)
    d = ImageDraw.Draw(canvas)
    # sisi tebal
    d.polygon([P(-576, 256), P(0, 544), P(0, 544 + T_), P(-576, 256 + T_)], fill=hx("8d6e4a"))
    d.polygon([P(0, 544), P(576, 256), P(576, 256 + T_), P(0, 544 + T_)], fill=hx("6d5236"))
    d.line([P(-576, 256 + 4), P(0, 544 + 4)], fill=hx("a98a62"), width=2 * K)
    d.line([P(0, 544 + 4), P(576, 256 + 4)], fill=hx("8a6c48"), width=2 * K)
    d.line([P(0, 544), P(0, 544 + T_)], fill=hx("4a3824"), width=2 * K)
    canvas = Image.alpha_composite(canvas, top)
    d = ImageDraw.Draw(canvas)
    d.line([P(-576, 256), P(0, -32), P(576, 256), P(0, 544), P(-576, 256)], fill=hx("5b4630"), width=2 * K)
    return canvas.resize((W_OUT, H_OUT), Image.LANCZOS)

if __name__ == "__main__":
    import os
    os.makedirs("assets", exist_ok=True)
    b = make_board()
    b.save("assets/board.png", optimize=True)
    print("board", b.size)
