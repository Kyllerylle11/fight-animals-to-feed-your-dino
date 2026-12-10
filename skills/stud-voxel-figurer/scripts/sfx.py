"""Alle lydeffekter til figurerne, syntetiseret fra bunden (ingen licens-problemer) -> WAV 44,1 kHz mono 16-bit.
Kør:  python3 sfx.py <ud-mappe>      (laver combat/, defeat/, rewards/ og roars/<art>/)
Brøl: hver art har sin egen "stemme" i ARTER nederst. Ny art = kopiér "standard" og ret tonehøjde (f0), formanter og skrig.
Filerne kan uploades til Roblox som lyd og afspilles med Sound-objekter."""
import sys, os, wave
import numpy as np

SR = 44100
rng = np.random.default_rng(3)


def t_(dur): return np.arange(int(SR * dur)) / SR
def env(t, a, d, kurve=4.0):
    """hurtig attack (a sek), eksponentielt henfald over d sek"""
    e = np.minimum(1, t / max(a, 1e-4)) * np.exp(-np.maximum(0, t - a) * kurve / d)
    return e
def sweep(f0, f1, t, dur):
    f = f0 * (f1 / f0) ** np.clip(t / dur, 0, 1)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)
def lp(x, fc):
    """1-pol lavpas (fc kan være array)"""
    fc = np.broadcast_to(fc, x.shape); a = 1 - np.exp(-2 * np.pi * fc / SR); y = np.zeros_like(x); s = 0.0
    for i in range(len(x)): s += a[i] * (x[i] - s); y[i] = s
    return y
def hp(x, fc): return x - lp(x, fc)
def bp(x, lo, hi): return hp(lp(x, hi), lo)
def stoej(n): return rng.standard_normal(n)
def mix(*lag):
    n = max(len(l) for l in lag); y = np.zeros(n)
    for l in lag: y[:len(l)] += l
    return y
def forsink(x, sek, n=None):
    p = np.zeros(int(SR * sek)); return np.concatenate([p, x])
def ekko(x, tid=.09, fb=.35, gange=5):
    y = x.copy()
    for k in range(1, gange + 1):
        d = int(SR * tid * k); y = np.concatenate([y, np.zeros(max(0, d + len(x) - len(y)))]); y[d:d + len(x)] += x * fb ** k
    return y
def gem(x, sti, peak=.89):
    x = np.tanh(x * 1.2); x = x / (np.abs(x).max() + 1e-9) * peak
    st = np.convolve(np.abs(x), np.ones(441) / 441, 'same'); slut = np.nonzero(st > .004)[0]
    if len(slut): x = x[:min(len(x), slut[-1] + int(SR * .05))]       # klip stille hale
    fade = min(len(x), int(SR * .01)); x[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(sti, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype(np.int16).tobytes())


from scipy.signal import butter, lfilter
def bpf(x, lo, hi, orden=2):
    b, a = butter(orden, [lo / (SR / 2), hi / (SR / 2)], 'band'); return lfilter(b, a, x)
def lpf(x, fc, orden=2):
    b, a = butter(orden, fc / (SR / 2)); return lfilter(b, a, x)
def hpf(x, fc, orden=2):
    b, a = butter(orden, fc / (SR / 2), 'high'); return lfilter(b, a, x)

def fald():           # tungt dunk + rumlen + småsten
    t = t_(1.3)
    boom = sweep(70, 30, t, .5) * env(t, .004, .7, 4) * 1.2
    rumle = lp(stoej(len(t)), 160) * env(t, .01, 1.0, 3.5) * 2.2
    sten = np.zeros(len(t))
    for _ in range(18):
        i = int(SR * (.04 + rng.random() * .5)); n = int(SR * .03); f = 1200 + rng.random() * 2500
        sten[i:i + n] += np.sin(2 * np.pi * f * t_(.03)) * env(t_(.03), .001, .03, 6) * (.12 + rng.random() * .12)
    return mix(boom, rumle, sten)
def poff():           # STOR POFF: dybt bump + kraftigt sus der falder + knitren af blokke + glimt
    t = t_(1.7)
    boom = sweep(130, 32, t, .5) * env(t, .002, .7, 4) * 1.5
    pop = sweep(1100, 160, t, .07) * env(t, .0005, .1, 5) * .9
    sus = lp(hp(stoej(len(t)), 150), 6000 * np.exp(-t * 2.6) + 250) * env(t, .015, 1.2, 3.2) * 1.6
    knit = np.zeros(len(t))
    for _ in range(70):
        i = int(SR * (.03 + rng.random() ** 1.6 * .9)); n = int(SR * .012)
        if i + n < len(t): knit[i:i + n] += hpf(stoej(n), 1500) * np.exp(-np.arange(n) / n * 5) * (.05 + rng.random() * .12)
    glimt = np.zeros(len(t))
    for k, f in enumerate([1568, 2093, 2637, 3136]):
        i = int(SR * (.12 + k * .06)); g = t_(.5)
        tone = (np.sin(2 * np.pi * f * g) + .3 * np.sin(2 * np.pi * f * 2.76 * g)) * env(g, .002, .5, 5) * .12
        glimt[i:i + len(g)] += tone[:len(glimt) - i]
    return np.tanh(mix(boom, pop, sus, knit, glimt) * 1.4)
def klink(f=None):    # én mønt: metallisk, uharmonisk
    t = t_(.35); f = f or 3000
    x = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * d) for r, a, d in [(1, .5, 14), (1.51, .35, 18), (2.27, .25, 24), (3.03, .15, 30)])
    return x * np.minimum(1, t / .001) + bp(stoej(len(t)), 3000, 9000) * env(t, .001, .01, 6) * .3
def moenter():        # mange mønter der spredes
    y = np.zeros(int(SR * 1.2))
    for _ in range(7):
        k = klink(2300 + rng.random() * 1200) * (.3 + rng.random() * .4); i = int(SR * rng.random() ** 1.5 * .6)
        y[i:i + len(k)] += k[:len(y) - i]
    return y
def koed_hop():       # blødt, vådt dunk
    t = t_(.3)
    dunk = sweep(160, 70, t, .12) * env(t, .002, .15, 5)
    klask = bp(stoej(len(t)), 250, 2200) * env(t, .001, .06, 5) * .55
    return mix(dunk, klask)
def glimt():          # sjældenheds-afsløring: stigende arpeggio med ekko
    y = np.zeros(int(SR * .9))
    for k, f in enumerate([1047, 1319, 1568, 2093, 2637]):
        g = t_(.5); tone = (np.sin(2 * np.pi * f * g) + .25 * np.sin(2 * np.pi * f * 3 * g)) * env(g, .003, .5, 5) * .3
        i = int(SR * k * .06); y[i:i + len(g)] += tone[:len(y) - i]
    y = ekko(y, .11, .35, 4)
    return y + bp(stoej(len(y)), 5000, 12000) * np.exp(-np.arange(len(y)) / SR * 3) * .05
def sug():            # mønterne suges hen til spilleren
    t = t_(.6)
    return lp(hp(stoej(len(t)), 600), 600 + 5000 * (t / .6) ** 2) * np.sin(np.pi * np.clip(t / .6, 0, 1)) ** 1.5 * .9
def opsamling():      # "ding" pr. mønt (afspilles med stigende tonehøjde)
    t = t_(.4)
    a = np.sin(2 * np.pi * 880 * t) * env(t, .004, .14, 5)
    t2 = t_(.35); b = (np.sin(2 * np.pi * 1319 * t2) + .12 * np.sin(2 * np.pi * 2638 * t2)) * env(t2, .004, .3, 5)
    return mix(a * .6, forsink(b * .7, .055))




# =====================================================================================================
# BRØL – én generator, forskellig "stemme" pr. art (forudindstillinger nederst i ARTER)
# Et brøl = stemme (harmoniske toner med jitter) + knurren (vocal fry) + ånde/hvæs + evt. skrig-lag
#           + mund-formanter der glider fra én vokal til en anden + bas + forvrængning + rum-ekko.
# =====================================================================================================
def additiv(f0, t, rolloff=1.15, fmax=7000):
    """båndbegrænset 'savtak' ud fra en tonehøjde-kurve (ingen aliasing)"""
    fase = 2 * np.pi * np.cumsum(f0) / SR; y = np.zeros(len(t)); K = int(fmax / max(40, f0.min()))
    for k in range(1, min(K, 90) + 1):
        a = (k ** -rolloff) * (f0 * k < fmax)
        y += a * np.sin(k * fase + rng.random() * 6.28)
    return y
def glat_stoej(n, fc): x = lpf(stoej(n), fc); return x / (np.abs(x).max() + 1e-9)
def formant_filter(x, formanter):
    return sum(g * bpf(x, max(60, c - bw / 2), c + bw / 2) for c, bw, g in formanter)
def rum(x, stor=1.0):
    """lille Schroeder-rumklang: størrelse giver 'stort dyr i stort rum'"""
    if stor <= 0: return x
    y = np.zeros(len(x) + int(SR * .9 * stor)); x2 = np.concatenate([x, np.zeros(len(y) - len(x))])
    for d, g in [(.0297, .77), (.0371, .74), (.0411, .72), (.0437, .7)]:
        n = int(SR * d * (.8 + .4 * stor)); b = np.zeros(n + 1); b[0] = 1; a = np.zeros(n + 1); a[0] = 1; a[n] = -g * min(.92, .85 + .05 * stor)
        y += lfilter(b, a, x2) * .25
    for d, g in [(.005, .7), (.0017, .7)]:
        n = int(SR * d); b = np.zeros(n + 1); b[0] = -g; b[n] = 1; a = np.zeros(n + 1); a[0] = 1; a[n] = -g; y = lfilter(b, a, y)
    return x2 * (1 - .25 * stor) + lpf(y, 5000) * .45 * stor

def broel(p, seed=0, doed=False):
    global rng
    rng = np.random.default_rng(seed)
    d = p['dur'] * (1.25 if doed else 1); t = t_(d); n = len(t)
    tid, hz = zip(*p['f0'])
    f0 = np.interp(t / d, tid, hz)
    if doed: f0 = f0 * np.interp(t / d, [0, .35, 1], [1.0, .9, .55])            # stemmen falder og knækker
    f0 = f0 * (1 + p.get('vib', 0) * np.sin(2 * np.pi * p.get('vibhz', 6) * t)) * (1 + p.get('jitter', .02) * glat_stoej(n, 25))
    stemme = additiv(f0, t, p.get('rolloff', 1.15))
    # knurren: rytmisk amplitude (vocal fry) med tilfældighed
    fry_hz = p.get('fry', 25) * (.75 if doed else 1) * (1 + .15 * glat_stoej(n, 3))
    fry = .5 + .5 * np.sin(2 * np.pi * np.cumsum(fry_hz) / SR); fry = (1 - p.get('frydybde', .5)) + p.get('frydybde', .5) * fry ** 2.5
    aande = stoej(n) * p.get('aande', .3)
    kilde = stemme * fry + aande * (.6 + .4 * fry)
    # vokal-glid: formanter fra A til B
    gl = ss_np(np.clip((t / d - p.get('glid_fra', .1)) / max(.05, p.get('glid_til', .5) - p.get('glid_fra', .1)), 0, 1))
    x = formant_filter(kilde, p['formA']) * (1 - gl) + formant_filter(kilde, p['formB']) * gl
    # skrig-lag (høj tone ovenpå, som rovdyr har)
    if p.get('skrig', 0):
        fs = f0 * p.get('skrig_ratio', 2.0) * (1 + .012 * np.sin(2 * np.pi * 7.5 * t))
        sk = formant_filter(additiv(fs, t, 1.5, 9000) * (.6 + .4 * fry), [(c * p.get('skrig_ratio', 2) / 2, bw * 1.3, g) for c, bw, g in p['formB']])
        se = ss_np(np.clip((t / d - .12) / .2, 0, 1)) * (1 - ss_np(np.clip((t / d - .55) / .4, 0, 1)) * (.9 if doed else .5))
        x = x + sk * se * p['skrig']
    # hvæs (krokodille-agtigt)
    if p.get('hvaes', 0):
        hv = bpf(stoej(n), 2500, 9000) * (np.exp(-t * 3) * .7 + .3 * ss_np(np.clip((t / d - .7) / .3, 0, 1)))
        x = x + hv * p['hvaes']
    # konvolut: svulmer op, holder, dør ud
    a = p.get('attack', .12) * (.7 if doed else 1)
    e = ss_np(np.clip(t / a, 0, 1)) * (1 - ss_np(np.clip((t / d - (.45 if doed else .62)) / (.55 if doed else .38), 0, 1)))
    # forslag: korte grynt før hovedbrølet
    pre = np.zeros(n)
    for k in range(p.get('grynt', 0)):
        g0 = .03 + k * .16; gt = t - g0; ge = (gt > 0) * np.exp(-np.maximum(gt, 0) * 22) * np.minimum(1, np.maximum(gt, 0) / .01)
        pre += ge
    if p.get('grynt', 0):
        e = e * ss_np(np.clip((t - (.03 + p['grynt'] * .16)) / max(a, .05), 0, 1)) + pre * .8
    y = np.tanh(hpf(x, p.get('hp', 90)) * e * p.get('drive', 3.0))
    sub = np.sin(2 * np.pi * np.cumsum(f0 * .5) / SR) * e * p.get('sub', .1)
    y = y + sub
    if doed:   # sidste udånding
        ud = bpf(stoej(n), 400, 2500) * ss_np(np.clip((t / d - .7) / .1, 0, 1)) * (1 - ss_np(np.clip((t / d - .82) / .18, 0, 1))) * .25
        y = y + ud
    return rum(y, p.get('rum', .8))
def ss_np(x): return x * x * (3 - 2 * x)

ARTER = {
    # Triceratops: dybt, hult BRØL som en blanding af elefant-rumlen og bison – planteæder, ikke et rovdyrs skrig
    'triceratops': dict(dur=1.9, f0=[(0, 78), (.18, 98), (.5, 92), (1, 66)], vib=.015, vibhz=4, jitter=.035, rolloff=.9,
                        fry=19, frydybde=.6, aande=.18, attack=.2, grynt=2, hp=110, drive=2.3, sub=.18, rum=1.0,
                        formA=[(380, 220, 1.0), (750, 260, .9), (2300, 500, .25)], formB=[(650, 260, 1.0), (1150, 320, .85), (2500, 600, .3)],
                        glid_fra=.15, glid_til=.55, skrig=.18, skrig_ratio=3.0),
    # Baryonyx: hvæsende krokodille-knurren + skingert rovdyr-skrig ovenpå
    'baryonyx': dict(dur=1.7, f0=[(0, 210), (.2, 300), (.55, 270), (1, 170)], vib=.02, vibhz=7, jitter=.05, rolloff=1.25,
                     fry=31, frydybde=.75, aande=.42, attack=.08, grynt=0, hp=160, drive=2.6, sub=.06, rum=.7,
                     formA=[(800, 300, 1.0), (1600, 420, .8), (2900, 700, .55)], formB=[(1000, 320, 1.0), (1900, 480, .85), (3200, 800, .6)],
                     glid_fra=.05, glid_til=.4, skrig=.55, skrig_ratio=1.9, hvaes=.5),
    # Ceratosaurus (boss): tungt, ru rovdyr-brøl med rumlen og et kort skrig
    'ceratosaurus': dict(dur=2.0, f0=[(0, 120), (.2, 175), (.6, 160), (1, 105)], vib=.018, vibhz=5.5, jitter=.045, rolloff=1.1,
                         fry=27, frydybde=.7, aande=.3, attack=.12, grynt=0, hp=100, drive=2.5, sub=.16, rum=1.0,
                         formA=[(550, 260, 1.0), (1100, 360, .8), (2500, 600, .4)], formB=[(700, 300, 1.0), (1300, 400, .85), (2700, 700, .45)],
                         glid_fra=.1, glid_til=.5, skrig=.3, skrig_ratio=2.2),
    # Velociraptor (starter): lille, hurtig rovdyr-baby – lyst, hvæsende kvidre-skrig uden dyb rumlen
    'velociraptor': dict(dur=1.3, f0=[(0, 300), (.2, 440), (.55, 400), (1, 270)], vib=.025, vibhz=8, jitter=.05, rolloff=1.3,
                         fry=34, frydybde=.6, aande=.35, attack=.06, grynt=0, hp=200, drive=2.3, sub=.03, rum=.5,
                         formA=[(850, 300, 1.0), (1700, 420, .8), (3000, 700, .45)], formB=[(1100, 340, 1.0), (2100, 480, .85), (3300, 800, .5)],
                         glid_fra=.05, glid_til=.4, skrig=.55, skrig_ratio=1.7, hvaes=.35),
    # standard for dinoer uden egen forudindstilling: kopier og ret f0/formanter/skrig
    'standard': dict(dur=1.7, f0=[(0, 140), (.2, 200), (.6, 180), (1, 120)], vib=.02, vibhz=6, jitter=.04, rolloff=1.15,
                     fry=26, frydybde=.6, aande=.3, attack=.1, grynt=0, hp=110, drive=2.4, sub=.1, rum=.8,
                     formA=[(600, 280, 1.0), (1200, 380, .8), (2600, 650, .4)], formB=[(750, 300, 1.0), (1400, 420, .85), (2800, 700, .45)],
                     glid_fra=.1, glid_til=.5, skrig=.35, skrig_ratio=2.0),
}
def brøl_variant(p, k):
    """variant k: lidt anden tonehøjde, længde og vokal, så to brøl aldrig er ens"""
    q = dict(p); r = np.random.default_rng(100 + k)
    sk = 1 + (r.random() - .5) * .16; q['f0'] = [(a, b * sk) for a, b in p['f0']]; q['dur'] = p['dur'] * (1 + (r.random() - .5) * .25)
    q['formB'] = [(c * (1 + (r.random() - .5) * .1), bw, g) for c, bw, g in p['formB']]; q['fry'] = p['fry'] * (1 + (r.random() - .5) * .2)
    return q

# =====================================================================================================
# SLAG – 5 varianter, så hvert slag lyder lidt forskelligt (vælg tilfældigt + PlaybackSpeed 0,9–1,1)
# =====================================================================================================
def hit(k):
    global rng
    rng = np.random.default_rng(10 + k); r = np.random.default_rng(50 + k)
    t = t_(.34)
    f_start = 170 + r.random() * 70; f_slut = 52 + r.random() * 18
    spark = sweep(f_start, f_slut, t, .09 + r.random() * .04) * env(t, .001, .12 + r.random() * .04, 5) * (.7 + r.random() * .25)
    smaeld = hpf(stoej(len(t)), 2000 + r.random() * 1500) * env(t, .0005, .015 + r.random() * .012, 6) * (1.1 + r.random() * .6)
    lo = 550 + r.random() * 400; hi = lo * (3.2 + r.random() * 1.2)
    thwack = bpf(stoej(len(t)), lo, hi) * env(t, .001, .06 + r.random() * .04, 6) * (1.8 + r.random() * .8)
    knock = np.sin(2 * np.pi * (260 + r.random() * 160) * t) * env(t, .001, .05, 6) * (.25 + r.random() * .25)
    knas = np.zeros(len(t))
    if k % 2 == 1:   # nogle varianter har et lille "knæk" (knogle/panser)
        for _ in range(4):
            i = int(SR * (.004 + r.random() * .03)); m = int(SR * .006)
            knas[i:i + m] += hpf(stoej(m), 1800) * np.exp(-np.arange(m) / m * 5) * .5
    return np.tanh(mix(spark, smaeld, thwack, knock, knas) * (2.3 + r.random() * .6))

# =====================================================================================================
# MAPPE-STRUKTUR (engelske filnavn, fordi de bruges i spillet)
# =====================================================================================================
def byg_alle(ud, arter=None):
    def skriv(rel, x):
        sti = os.path.join(ud, rel); os.makedirs(os.path.dirname(sti), exist_ok=True); gem(x, sti); print(f'{rel:38s} {len(x) / SR:.2f} s')
    for k in range(1, 6): skriv(f'combat/hit_{k:02d}.wav', hit(k))
    skriv('defeat/body_fall.wav', fald()); skriv('defeat/poof.wav', poff())
    skriv('rewards/coins_spill.wav', moenter()); skriv('rewards/coin_land.wav', klink()); skriv('rewards/coin_pickup.wav', opsamling())
    skriv('rewards/pickup_whoosh.wav', sug()); skriv('rewards/meat_bounce.wav', koed_hop()); skriv('rewards/meat_reveal.wav', glimt())
    for art in (arter or ARTER):
        p = ARTER[art]
        skriv(f'roars/{art}/roar_01.wav', broel(brøl_variant(p, 1), seed=1))
        skriv(f'roars/{art}/roar_02.wav', broel(brøl_variant(p, 2), seed=2))
        skriv(f'roars/{art}/death_roar.wav', broel(p, seed=3, doed=True))

if __name__ == '__main__':
    byg_alle(sys.argv[1] if len(sys.argv) > 1 else 'sfx')
