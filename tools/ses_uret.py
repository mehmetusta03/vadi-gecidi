"""Oyunun butun seslerini sifirdan uretir (dis kaynak, telif yok).
Calistirma: python tools/ses_uret.py   ->  sounds/*.wav (22050 Hz, mono, 16 bit)"""
import array, math, os, random, wave

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "sounds")
TAU = math.tau
rnd = random.Random(7)


def buf(sec): return [0.0] * int(sec * SR)


def save(name, b, peak=0.85, fade=0.008):
    m = max(1e-9, max(abs(x) for x in b))
    n = int(fade * SR)
    for i in range(min(n, len(b))):
        b[-1 - i] *= i / n
    a = array.array("h", (int(max(-1, min(1, x / m * peak)) * 32767) for x in b))
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(a.tobytes())


def tone(b, f0, f1, dur, amp, decay, at=0.0, shape="sin", vib=0.0):
    """f0'dan f1'e kayan, ustel sonen ton"""
    ph = 0.0; s = int(at * SR); n = int(dur * SR)
    for i in range(min(n, len(b) - s)):
        t = i / SR
        f = f0 * (f1 / f0) ** (i / n) * (1 + vib * math.sin(TAU * 27 * t))
        ph += f / SR
        x = math.sin(TAU * ph)
        if shape == "saw": x = 2 * (ph % 1) - 1
        elif shape == "sq": x = 0.6 if ph % 1 < 0.5 else -0.6
        b[s + i] += x * amp * math.exp(-t * decay) * min(1, i / 40)


def noise(b, dur, amp, decay, lo, hi=0.0, at=0.0, attack=0.001, sweep=1.0):
    """Alcak geciren (lo Hz), istege bagli yuksek geciren (hi Hz) gurultu"""
    s = int(at * SR); n = int(dur * SR); y = y2 = h = 0.0
    for i in range(min(n, len(b) - s)):
        t = i / SR
        c = 1 - math.exp(-TAU * lo * sweep ** (i / n) / SR)
        y += c * (rnd.uniform(-1, 1) - y); y2 += c * (y - y2)
        x = y2
        if hi:
            h += (1 - math.exp(-TAU * hi / SR)) * (x - h); x -= h
        b[s + i] += x * amp * math.exp(-t * decay) * min(1, t / attack)


def drive(b, k):
    for i, x in enumerate(b): b[i] = math.tanh(x * k)


def loop_noise(sec, layers, swell):
    """Basi ve sonu birlesen gurultu dongusu"""
    x = int(1.0 * SR); b = buf(sec + 1.0)
    for lo, hi, amp in layers: noise(b, sec + 1.0, amp, 0, lo, hi)
    n = int(sec * SR)
    out = b[:n]
    for i in range(x):
        k = i / x
        out[i] = b[i] * math.sqrt(k) + b[n + i] * math.sqrt(1 - k)
    for i in range(n):
        t = i / n
        out[i] *= 1 + swell * (math.sin(TAU * 2 * t) * 0.6 + math.sin(TAU * 5 * t + 1) * 0.4)
    return out


def weapons():
    b = buf(.22); tone(b, 1300, 190, .16, .8, 22, shape="saw"); noise(b, .12, 1.6, 45, 5000, 500); drive(b, 1.6); save("silah0", b)
    b = buf(.6); noise(b, .5, 5, 13, 3200, sweep=.2); tone(b, 150, 42, .3, 1.5, 13); drive(b, 2.6)
    noise(b, .05, .7, 60, 6000, 1500, at=.36); noise(b, .05, .8, 60, 5000, 1200, at=.46); save("silah1", b)
    b = buf(.2); noise(b, .16, 4, 32, 5200, 200, sweep=.4); tone(b, 260, 70, .1, 1.1, 30); drive(b, 2.2); save("silah2", b)
    b = buf(.4); tone(b, 210, 62, .28, 1.4, 13); noise(b, .2, 2, 24, 1500); drive(b, 1.8); save("silah3", b)
    b = buf(.6); tone(b, 180, 900, .12, .7, 3, shape="saw"); tone(b, 1100, 110, .42, 1, 7, at=.1, vib=.06); noise(b, .3, 1.4, 12, 3500, 600, at=.1); drive(b, 1.5); save("silah4", b)
    b = buf(1.0); noise(b, 1.0, 4, 4, 2600, 120, attack=.02, sweep=.35); tone(b, 120, 45, .4, 1.2, 8); drive(b, 1.9); save("silah5", b)
    b = buf(.09); noise(b, .03, 2, 120, 6000, 1500); tone(b, 1700, 1100, .04, .4, 90); save("bos", b, .5)
    b = buf(1.5); noise(b, 1.5, 7, 4, 1900, sweep=.08); tone(b, 95, 26, .9, 2, 4.5); noise(b, .07, 4, 40, 7000); drive(b, 2.4); save("patlama", b, .95)


def creatures():
    b = buf(.09); noise(b, .06, 2, 60, 3600, 400); tone(b, 420, 180, .06, .9, 40); save("isabet", b, .6)
    b = buf(.4); tone(b, 520, 80, .3, 1, 11, shape="sq"); noise(b, .35, 2.4, 12, 2200, sweep=.3); tone(b, 900, 1500, .09, .5, 14, at=.02); drive(b, 1.5); save("olum", b)
    b = buf(.9); noise(b, .9, 4, 3.2, 500, attack=.12); tone(b, 55, 82, .8, .9, 2.5, vib=.2); drive(b, 1.8); save("dogus", b)
    b = buf(.45); tone(b, 120, 330, .4, 1, 3, shape="saw", vib=.35); noise(b, .4, 1.6, 4, 1500, 200, attack=.05); drive(b, 1.7)
    y = 0
    for i, x in enumerate(b): y += .28 * (x - y); b[i] = y
    save("hirla", b)
    b = buf(.3); tone(b, 2100, 260, .25, 1, 12, shape="sq", vib=.04); save("lazer", b, .6)
    b = buf(.9); tone(b, 85, 28, .7, 2, 6); noise(b, .7, 5, 8, 900, sweep=.3); drive(b, 2.2); save("yere_vur", b, .95)
    b = buf(2.6); tone(b, 62, 96, 1.1, 1, .6, shape="saw", vib=.3); tone(b, 96, 40, 1.5, 1.1, 1.2, at=1.05, shape="saw", vib=.3); noise(b, 2.4, 2.5, 1.2, 800, attack=.3); drive(b, 2)
    y = 0
    for i, x in enumerate(b): y += .2 * (x - y); b[i] = y
    save("kral", b, .95)


def player():
    b = buf(.35); tone(b, 210, 90, .22, 1.2, 13); noise(b, .2, 2, 20, 1400); drive(b, 1.6); save("yaralan", b, .8)
    for k in range(3):
        b = buf(.16); noise(b, .13, 2.5, 34, 900 + k * 260, 90); tone(b, 88 + k * 7, 55, .08, .6, 38); save("adim%d" % k, b, .6)
    b = buf(.25); noise(b, .22, 3, 20, 700); tone(b, 105, 45, .16, 1.2, 20); save("inis", b, .7)


def jingle(name, notes, step, decay=5, peak=.6, shape="sin"):
    b = buf(step * len(notes) + .7)
    for i, f in enumerate(notes):
        tone(b, f, f, .7, .7, decay, at=i * step, shape=shape); tone(b, f * 2, f * 2, .5, .25, decay * 1.6, at=i * step)
    save(name, b, peak)


def ui():
    b = buf(.07); tone(b, 880, 660, .05, 1, 60); save("tik", b, .35)
    jingle("topla", [660, 990], .06, 12, .45)
    jingle("silah_al", [392, 523, 784], .08, 7, .6)
    jingle("kontrol", [392, 494, 587, 784], .11, 5, .6)
    jingle("secim", [523, 659, 880], .07, 6, .55)
    jingle("kazan", [392, 523, 659, 784, 1047, 1319], .15, 3, .7)
    jingle("kaybet", [330, 311, 262, 196], .28, 3, .65)
    b = buf(2.8); noise(b, 2.8, 6, 1.5, 420, attack=.03, sweep=.25); noise(b, .25, 3, 14, 3500); tone(b, 60, 30, 1.6, 1, 2); drive(b, 1.8); save("gok", b, .9)


def loops():
    save("ruzgar", loop_noise(8, [(420, 60, 3), (1500, 500, .7)], .35), .5, 0)
    save("firtina", loop_noise(8, [(170, 0, 9), (700, 120, 3), (2600, 900, .8)], .25), .85, 0)
    n = int(SR * 2.0); b = [0.0] * n; rate = 11 * 2  # 2 saniyede tam 22 pervane vurusu
    body = loop_noise(2.0, [(900, 50, 4)], 0)
    for i in range(n):
        ph = (i / n * rate) % 1
        b[i] = body[i] * (.25 + 1.6 * math.exp(-ph * 6)) + .5 * math.sin(TAU * 92 * i / SR) * math.exp(-ph * 4)
    save("heli", b, .85, 0)


def music():
    """32 saniye, 90 bpm, La minor. 'muzik' sakin katman, 'gerilim' ustune binen davul katmani."""
    beat = 60 / 90; total = 48 * beat; n = int(total * SR)
    def add(b, f, at, dur, amp, decay, attack=.005, harm=((1, 1), (2, .35), (3, .12))):
        s = int(at * SR); m = int(dur * SR); rel = int(.06 * SR)
        for h, ha in harm:
            w = TAU * f * h / SR
            for i in range(m):
                t = i / SR
                b[(s + i) % n] += math.sin(w * i) * amp * ha * min(1, t / attack) * math.exp(-t * decay) * min(1, (m - i) / rel)
    N = lambda k: 440 * 2 ** ((k - 69) / 12)
    chords = [[45, 57, 60, 64], [41, 57, 60, 65], [48, 55, 60, 64], [40, 56, 59, 64]] * 2
    b = [0.0] * n
    for c, ch in enumerate(chords):
        at = c * 6 * beat
        add(b, N(ch[0] - 12), at, 6 * beat, .5, .12, .3)
        for k in ch[1:]:
            add(b, N(k), at, 6.6 * beat, .13, .1, 1.1, ((1, 1), (1.004, .9), (2, .2)))
        for i, q in enumerate([1, 2, 3, 2, 1, 3, 2, 3, 1, 2, 3, 2]):
            if c >= 2 or i % 3 == 0:
                add(b, N(ch[q] + 12), at + i * beat / 2, 1.2, .16, 4)
    save("muzik", b, .7, 0)
    g = [0.0] * n
    def drum(at, kind):
        d = buf(.35)
        if kind == "k": tone(d, 130, 42, .28, 1.6, 12); noise(d, .02, 1, 80, 3000)
        elif kind == "s": noise(d, .2, 2.4, 18, 3200, 300); tone(d, 190, 120, .1, .5, 22)
        else: noise(d, .05, .9, 70, 7000, 2500)
        s = int(at * SR)
        for i, x in enumerate(d): g[(s + i) % n] += x
    for i in range(48):
        at = i * beat
        if i % 4 in (0, 3): drum(at, "k")
        if i % 4 == 2: drum(at, "s")
        if i % 4 == 1: drum(at + beat / 2, "k")
        for q in range(4): drum(at + q * beat / 4, "h")
        root = chords[i // 6][0]
        for q in range(2): add(g, N(root - 12), at + q * beat / 2, .28, .5, 6, .004, ((1, 1), (2, .6), (3, .4), (4, .25)))
    drive(g, 1.1)
    save("gerilim", g, .7, 0)


def yetenek():
    rnd.seed(99)
    b = buf(.32); noise(b, .3, 4, 9, 2600, 350, attack=.05, sweep=.25); tone(b, 320, 110, .2, .25, 10); save("atil", b, .7)
    b = buf(1.5); noise(b, .5, 5, 9, 6500, 1200, sweep=.4); tone(b, 140, 50, .4, 1.3, 9)
    for i, f in enumerate([2093, 2637, 3136, 2349, 3520, 2794, 4186]): tone(b, f, f * .98, .7, .28, 6, at=.05 + i * .07)
    drive(b, 1.5); save("buz", b, .9)
    b = buf(1.8); tone(b, 70, 260, .7, 1.2, .8, shape="saw", vib=.12); tone(b, 105, 390, .7, .7, .8, shape="saw"); noise(b, 1.2, 5, 4, 1800, at=.6, sweep=.15); tone(b, 110, 38, .9, 2, 4, at=.62); drive(b, 2.2); save("ofke", b, .95)
    n = int(SR * 1.6); b = [0.0] * n  # 4 vuruslu, kesintisiz donen kalp atisi + ates ugultusu
    ates = loop_noise(1.6, [(420, 40, 5)], 0)
    for i in range(n):
        t = i / SR; ph = (t / .4) % 1
        b[i] = ates[i] * .8 + math.sin(TAU * 55 * t) * .35 + math.sin(TAU * (45 + 50 * math.exp(-ph * 14)) * ph * .4) * 1.5 * math.exp(-ph * 6)
    drive(b, 1.6); save("ofke_dongu", b, .85, 0)
    b = buf(1.1); tone(b, 300, 45, .9, 1.2, 3, shape="saw"); noise(b, 1.0, 4, 4, 2200, sweep=.1); drive(b, 1.6); save("ofke_bit", b, .8)
    b = buf(.8)
    for i, f in enumerate([784, 1175, 1568]): tone(b, f, f, .5, .6, 6, at=i * .06); tone(b, f * 2, f * 2, .4, .2, 9, at=i * .06)
    save("hazir", b, .6)


def seckin():
    rnd.seed(123)
    b = buf(.25); tone(b, 1850, 1780, .2, .8, 18); tone(b, 2790, 2700, .2, .5, 24); noise(b, .03, 1.5, 90, 7000, 2500); save("kalkan", b, .6)
    b = buf(1.1); noise(b, .7, 5, 7, 7500, 1800, sweep=.5); tone(b, 240, 70, .3, 1.2, 12)
    for i in range(9): f = rnd.uniform(1600, 4200); tone(b, f, f * .97, .4, .35, 12, at=.02 + i * .05)
    drive(b, 1.6); save("kalkan_kir", b, .9)
    b = buf(1.0)
    for i, f in enumerate([523, 659, 784, 1047]): tone(b, f, f * 1.01, .6, .5, 4.5, at=i * .08, vib=.01)
    save("iyiles", b, .6)


def bolumler():
    """2. ve 3. bolumun sesleri: cig, zehirli sis, yagmur, elektrik, Yeti, robotlar"""
    rnd.seed(333)
    save("yagmur", loop_noise(4.0, [(7500, 1200, 1.0), (1600, 250, .8)], .03), .6, 0)
    b = loop_noise(4.0, [(150, 22, 7), (600, 90, 1.2)], .3); drive(b, 1.3); save("cig", b, .9, 0)
    save("sis", loop_noise(4.0, [(1100, 160, 2), (4500, 1800, .5)], .35), .7, 0)
    b = buf(1.1)
    for i in range(16): noise(b, .05, rnd.uniform(1, 3), 50, 8000, 1500, at=rnd.uniform(0, .95))
    tone(b, 100, 100, 1.0, .7, 1.5, shape="sq"); tone(b, 203, 197, 1.0, .4, 1.5, shape="saw"); drive(b, 1.8); save("elektrik", b, .7)
    b = buf(1.7); tone(b, 190, 62, 1.5, 1.2, 1.4, shape="saw", vib=.09); tone(b, 95, 40, 1.5, 1.2, 1.2, vib=.05); noise(b, 1.5, 3, 2, 900, 120)
    drive(b, 1.8); save("yeti", b, .9)
    b = buf(1.8); tone(b, 58, 44, 1.7, 1.2, 1.0, shape="sq", vib=.03); tone(b, 233, 116, 1.1, .5, 1.6, shape="saw", vib=.12)
    for i in range(6): tone(b, 620 + 90 * i, 600 + 90 * i, .3, .35, 12, at=.1 + i * .13)
    noise(b, 1.6, 1.5, 2, 2500, 300); drive(b, 1.7); save("robot", b, .9)
    b = buf(.42)
    for i in range(3): tone(b, 1760, 1760, .08, .8, 10, at=i * .13, shape="sq")
    save("bip", b, .6)


def doktur():
    """Ham konusmayi (tools/doktur_ham.wav) inceltip titretir, basindaki sonundaki sessizligi atar."""
    with wave.open(os.path.join(os.path.dirname(__file__), "doktur_ham.wav")) as w:
        sr, ch = w.getframerate(), w.getnchannels()
        a = array.array("h", w.readframes(w.getnframes()))[::ch]
    esik = max(abs(x) for x in a) * .03
    ses = [i for i, x in enumerate(a) if abs(x) > esik]
    a = a[max(0, ses[0] - 200):ses[-1] + 800]
    b = []; pos = 0.0; i = 0
    while pos < len(a) - 1:
        k = int(pos); f = pos - k
        b.append((a[k] * (1 - f) + a[k + 1] * f) / 32768)
        pos += sr / SR * 1.32 * (1 + .035 * math.sin(TAU * 7.5 * i / SR)); i += 1
    drive(b, 2.0)
    save("doktur", b, .95)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    import sys
    if sys.argv[1:] == ["doktur"]: doktur(); sys.exit()
    if sys.argv[1:] == ["bolumler"]: bolumler(); sys.exit()
    for f in (weapons, creatures, player, ui, loops, music, yetenek, seckin, bolumler, doktur): f()
    print(len(os.listdir(OUT)), "dosya")
