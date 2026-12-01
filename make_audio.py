import numpy as np, wave, os, subprocess
SR = 44100
rng = np.random.default_rng(5)

def t_(dur): return np.arange(int(dur * SR)) / SR
def env_exp(n, attack=0.004, decay=6.0, release=0.01):
    t = np.arange(n) / SR
    e = np.minimum(1.0, t / max(attack, 1e-4)) * np.exp(-decay * t)
    r = int(release * SR)
    if r > 0 and n > r: e[-r:] *= np.linspace(1, 0, r)
    return e
def lowpass(x, fc):
    a = np.exp(-2 * np.pi * fc / SR); y = np.zeros_like(x); p = 0.0
    for i in range(len(x)):
        p = (1 - a) * x[i] + a * p; y[i] = p
    return y
def highpass(x, fc): return x - lowpass(x, fc)
def sine(f, dur, ph=0): return np.sin(2*np.pi*f*t_(dur) + ph)
def tri(f, dur): return 2/np.pi * np.arcsin(np.sin(2*np.pi*f*t_(dur)))
def saw(f, dur): return 2*((f*t_(dur)) % 1.0) - 1
def sweep(f0, f1, dur):
    t = t_(dur); f = f0 + (f1 - f0) * (t / dur) ** 1.0
    return np.sin(2*np.pi*np.cumsum(f)/SR)

BELL = [(1.0, 1.0, 1.0), (2.76, 0.45, 1.7), (5.40, 0.22, 2.6), (8.93, 0.10, 4.0)]
def bell(f, dur, decay=5.0, vol=1.0, parts=BELL):
    n = int(dur * SR); t = np.arange(n) / SR; y = np.zeros(n)
    for r, a, dm in parts:
        if f * r < 18000:
            y += a * np.sin(2*np.pi*f*r*t) * np.exp(-decay * dm * t)
    y *= np.minimum(1.0, t / 0.002)
    r = min(n, int(.03 * SR)); y[-r:] *= np.linspace(1, 0, r)   # fade-out agar tidak terpotong
    return y * vol
def pluck(f, dur, decay=9.0, vol=1.0):
    t = t_(dur)
    y = (np.sin(2*np.pi*f*t) + .4*np.sin(2*np.pi*2*f*t) + .15*np.sin(2*np.pi*3*f*t)) * np.exp(-decay * t)
    y = y * np.minimum(1.0, t / 0.002)
    r = min(len(y), int(.03 * SR)); y[-r:] *= np.linspace(1, 0, r)
    return y * vol
def noise(dur): return rng.uniform(-1, 1, int(dur * SR))
def place(buf, sig, start, gain=1.0):
    i = int(start * SR); n = min(len(sig), len(buf) - i)
    if n > 0 and i >= 0: buf[i:i+n] += sig[:n] * gain
def finish(x, peak):
    x = np.asarray(x, dtype=np.float64)
    x = x - np.mean(x)
    m = np.max(np.abs(x)) or 1.0
    x = x / m * peak
    r = min(len(x), int(.012 * SR))      # fade-out singkat agar tidak ada bunyi klik di ujung
    x[-r:] *= np.linspace(1, 0, r)
    return x
def write_wav(path, x, stereo=False):
    x = np.clip(x, -1, 1)
    d = (x * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(2 if stereo else 1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(d.tobytes())

N = lambda d: np.zeros(int(d * SR))
sfx = {}

# klik UI: ketukan kayu halus
def s_click():
    b = N(.09)
    place(b, highpass(noise(.012), 1500) * np.exp(-np.arange(int(.012*SR))/SR*350), 0, .5)
    place(b, sine(1250, .06) * env_exp(int(.06*SR), decay=55), 0, .7)
    return b
sfx["click"] = (s_click(), .6)

def s_popup():
    b = N(.3)
    place(b, bell(880, .22, decay=9), 0, .8)
    place(b, bell(1318, .26, decay=9), .06, .7)
    return b
sfx["popup"] = (s_popup(), .5)

def s_tick():
    b = N(.07)
    place(b, sine(1700, .05) * env_exp(int(.05*SR), decay=70), 0, .8)
    place(b, bell(2600, .05, decay=40), 0, .3)
    return b
sfx["tick"] = (s_tick(), .45)

def s_hop():
    b = N(.16)
    y = sweep(260, 520, .12) * env_exp(int(.12*SR), attack=.003, decay=22)
    place(b, y, 0, .9); place(b, lowpass(noise(.02), 1200) * env_exp(int(.02*SR), decay=100), 0, .25)
    return b
sfx["hop"] = (s_hop(), .6)

def s_roll():
    dur = .8; b = N(dur)
    t = 0.0; k = 0
    while t < dur - .05:
        prog = t / dur
        amp = (1 - prog) ** 1.3 * rng.uniform(.5, 1.0)
        f = rng.uniform(1800, 4800)
        n = int(rng.uniform(.006, .016) * SR)
        click = highpass(rng.uniform(-1, 1, n), 900) * np.exp(-np.arange(n)/SR*260)
        ring = np.sin(2*np.pi*f*np.arange(n)/SR) * np.exp(-np.arange(n)/SR*320) * .7
        thud = np.sin(2*np.pi*rng.uniform(140, 260)*np.arange(int(.03*SR))/SR) * np.exp(-np.arange(int(.03*SR))/SR*90) * .5
        place(b, click + ring, t, amp * .8); place(b, thud, t, amp * .35)
        t += rng.uniform(.012, .05) * (0.6 + 1.6 * prog)
        k += 1
    return b
sfx["roll"] = (s_roll(), .85)

def s_coin_in():
    b = N(.7)
    place(b, bell(1976, .5, decay=7, parts=[(1,1,1),(2.0,.5,1.5),(3.0,.3,2.2)]), 0, .7)
    place(b, bell(2637, .6, decay=5.5, parts=[(1,1,1),(2.0,.5,1.5),(3.0,.3,2.2)]), .08, .8)
    place(b, highpass(noise(.03), 5000) * np.exp(-np.arange(int(.03*SR))/SR*120), 0, .15)
    return b
sfx["coin_in"] = (s_coin_in(), .55)

def s_coin_out():
    b = N(.55)
    place(b, tri(330, .3) * env_exp(int(.3*SR), decay=9), 0, .6)
    place(b, tri(247, .4) * env_exp(int(.4*SR), decay=7), .1, .6)
    place(b, bell(1500, .15, decay=20), 0, .25)
    return lowpass(b, 3500)
sfx["coin_out"] = (s_coin_out(), .6)

def s_buy():
    b = N(.9)
    for i, f in enumerate([523.25, 659.25, 783.99, 1046.5]):
        place(b, bell(f, .45, decay=5.5), i * .09, .8 if i == 3 else .6)
    return b
sfx["buy"] = (s_buy(), .55)

def s_build():
    b = N(.95)
    for st in (0.0, .17):
        th = lowpass(noise(.08), 700) * np.exp(-np.arange(int(.08*SR))/SR*45)
        place(b, th, st, .9)
        place(b, sine(150, .12) * env_exp(int(.12*SR), decay=28), st, .8)
        place(b, highpass(noise(.01), 2500) * np.exp(-np.arange(int(.01*SR))/SR*400), st, .5)
    for i, f in enumerate([392, 523.25, 659.25]):
        place(b, bell(f, .5, decay=5), .38 + i * .08, .55)
    return b
sfx["build"] = (s_build(), .6)

def s_festival():
    b = N(1.4)
    notes = [523.25, 659.25, 783.99, 1046.5, 1318.5]
    for i, f in enumerate(notes):
        place(b, bell(f, .5, decay=4.5), i * .09, .55)
    for f in (523.25, 659.25, 783.99, 1046.5):
        place(b, bell(f, 1.0, decay=2.6), .5, .4)
    sp = highpass(noise(1.0), 4000) * np.exp(-t_(1.0) * 2.5) * (0.5 + 0.5 * np.sin(2*np.pi*14*t_(1.0)))
    place(b, sp, .35, .22)
    return b
sfx["festival"] = (s_festival(), .6)

def s_jail():
    b = N(1.6)
    # benturan pintu besi + kunci
    place(b, sine(78, 1.2) * env_exp(int(1.2*SR), decay=3.2), 0, .9)
    place(b, bell(165, 1.4, decay=2.4, parts=[(1,1,1),(1.52,.6,1.2),(2.31,.4,1.6),(3.84,.25,2.2),(5.1,.15,3)]), 0, .55)
    place(b, lowpass(noise(.1), 1500) * np.exp(-np.arange(int(.1*SR))/SR*40), 0, .8)
    place(b, bell(2100, .12, decay=30), .45, .35); place(b, bell(1500, .15, decay=25), .56, .35)
    return b
sfx["jail"] = (s_jail(), .65)

def s_bankrupt():
    b = N(1.9)
    for i, f in enumerate([392, 349.2, 311.1, 261.6]):
        d = .32 if i < 3 else .9
        y = lowpass(saw(f, d) * .6 + saw(f * 1.005, d) * .4, 1400) * env_exp(int(d*SR), attack=.02, decay=2.2 if i == 3 else 4)
        place(b, y, i * .32, .7)
    place(b, sine(70, .5) * env_exp(int(.5*SR), decay=8), 1.0, .6)
    return b
sfx["bankrupt"] = (s_bankrupt(), .65)

def s_win():
    b = N(2.6)
    arp = [523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0]
    for i, f in enumerate(arp):
        place(b, bell(f, .6, decay=4.2), i * .11, .5)
    for f in (523.25, 659.25, 783.99, 1046.5):
        place(b, bell(f, 1.9, decay=1.9), .75, .45)
        place(b, tri(f / 2, 1.5) * env_exp(int(1.5*SR), attack=.05, decay=1.8), .75, .12)
    sp = highpass(noise(1.6), 5000) * np.exp(-t_(1.6) * 2.0) * (0.5 + 0.5 * np.sin(2*np.pi*11*t_(1.6)))
    place(b, sp, .7, .2)
    return b
sfx["win"] = (s_win(), .65)

# ---------------- musik gamelan (slendro) ----------------
def reverb(stereo, wet=.22, rt=1.5):
    n = int(rt * SR); t = np.arange(n) / SR
    out = np.zeros_like(stereo)
    for ch in range(2):
        ir = rng.normal(size=n) * np.exp(-t * 5.2)
        ir = lowpass(ir, 5000)
        L = len(stereo) + n
        F = np.fft.rfft(stereo[:, ch], L) * np.fft.rfft(ir, L)
        full = np.fft.irfft(F, L)
        out[:, ch] = full[:len(stereo)]
        tail = full[len(stereo):len(stereo) + n]
        out[:len(tail), ch] += 0  # ekor dilipat di bawah
        out[:, ch] += 0
        stereo_tail = tail
        out_tail = np.zeros(len(stereo)); out_tail[:len(stereo_tail)] = stereo_tail[:len(out_tail)]
        out[:, ch] += out_tail   # lipat ekor ke awal supaya loop mulus
    m = np.max(np.abs(out)) or 1.0
    return stereo * (1 - wet * .3) + out / m * np.max(np.abs(stereo)) * wet * 2.2

def make_music():
    BPM = 100; beat = 60 / BPM; step = beat / 2          # 8th note
    BARS = 16; steps = BARS * 8
    total = steps * step
    base = 293.66  # D
    deg = lambda d: base * 2 ** ((d * 240) / 1200.0)   # slendro; d bisa >4 (oktaf)
    n = int(total * SR)
    L = np.zeros(n); R = np.zeros(n)
    def put(sig, start, gain, pan=0.0):
        g1 = gain * np.cos((pan + 1) * np.pi / 4); g2 = gain * np.sin((pan + 1) * np.pi / 4)
        i = int(start * SR); m = min(len(sig), n - i)
        if m > 0:
            L[i:i+m] += sig[:m] * g1; R[i:i+m] += sig[:m] * g2
    # balungan (saron): derajat 0-4, oktaf = +5
    A = [2,3,4,3, 2,1,0,1,  2,3,4,3, 4,3,2,1]
    B = [4,4,3,2, 3,3,2,1,  0,1,2,3, 2,1,0,0]
    C = [2,2,3,4, 5,4,3,2,  4,3,2,1, 0,1,2,2]
    phrase = A + B + A + C   # 64 nada; 2 nada per birama
    mel = []
    for p in phrase: mel += [p, None]       # jatuh pada ketukan
    assert len(mel) == steps, (len(mel), steps)
    for i, d in enumerate(mel):
        if d is None: continue
        t0 = i * step
        f = deg(d)
        put(bell(f, 1.0, decay=4.6), t0, .55, -.2)           # saron
        if i % 2 == 0:
            put(bell(f / 2, 1.4, decay=3.2), t0, .22, .1)    # demung (oktaf bawah)
    # peking: ornamen oktaf atas pada 8th ganjil
    for i in range(0, steps, 1):
        d = mel[i - (i % 2)]
        if d is None: continue
        if i % 2 == 1:
            put(bell(deg(d + 5), .35, decay=9), i * step, .22, .5)
    # bonang: arpeggio pluck tiap birama (derajat gabungan)
    arp_roots = [phrase[(b * 4) % len(phrase)] for b in range(BARS)]
    for b in range(BARS):
        r = arp_roots[b]
        for k, dd in enumerate([0, 2, 4, 2, 0, 2, 4, 5]):
            put(pluck(deg(r + dd - 5 if r + dd - 5 >= 0 else r + dd), .5, decay=7), b * 8 * step + k * step, .22, -.55 if k % 2 else .55)
    # gong di awal tiap 4 birama, kempul di awal tiap 2 birama
    for b in range(0, BARS, 4):
        put(bell(base / 4, 6.0, decay=.9, parts=[(1,1,1),(1.5,.5,1.1),(2.02,.4,1.3),(2.76,.3,1.7),(4.1,.15,2.5)]), b * 8 * step, .75, 0)
    for b in range(0, BARS, 2):
        put(bell(base / 2, 2.0, decay=2.0), b * 8 * step + 4 * step, .35, -.1)
    # kendang: dung pada ketukan 1 & 3, tak pada 8th akhir
    for i in range(steps):
        t0 = i * step
        if i % 4 == 0:
            put(sweep(150, 85, .22) * env_exp(int(.22*SR), decay=14), t0, .55, 0)
        elif i % 4 == 3:
            tak = highpass(noise(.05), 1800) * np.exp(-np.arange(int(.05*SR))/SR*70)
            put(tak, t0, .22, .15)
        elif i % 8 == 6:
            put(sine(260, .08) * env_exp(int(.08*SR), decay=30), t0, .3, -.15)
    st = np.stack([L, R], axis=1)
    st = reverb(st, wet=.2)
    st = st - st.mean(axis=0)
    st = st / np.max(np.abs(st)) * .72
    return st

if __name__ == "__main__":
    os.makedirs("assets/audio", exist_ok=True)
    for name, (x, pk) in sfx.items():
        write_wav("assets/audio/%s.wav" % name, finish(x, pk))
        print(name, round(len(x) / SR, 2), "s")
    m = make_music()
    with wave.open("assets/audio/music_tmp.wav", "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(m, -1, 1) * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", "assets/audio/music_tmp.wav", "-c:a", "libvorbis", "-q:a", "4", "assets/audio/music.ogg"], check=True)
    os.remove("assets/audio/music_tmp.wav")
    print("music", round(len(m) / SR, 1), "s")
