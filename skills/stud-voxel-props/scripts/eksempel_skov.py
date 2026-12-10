"""EKSEMPEL / SKABELON: Wildwood Forest – 9 props (8 + fakkel) i stil B (godkendt af ejerne 10. dec. 2026).
Kør:  python3 eksempel_skov.py <ud-mappe>
Giver: Forest.json, Forest_props.glb (alle props i én fil), glb/<Navn>.glb, klargoer.luau og Forest.html (3D-viser).
Kopiér filen til et nyt sæt (fx savanne) og ret FORMER og FARVER. Mål i studs; hver prop står på y = 0, midt i (0, 0).
Hver prop er en funktion, der returnerer statisk(F, dansk navn, engelsk Roblox-navn, fast=[kasser spilleren ikke går igennem])."""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from proplib import ny, voks, farver, accent, gloed, zoner, prik, statisk, eksporter_saet, PALET

# ---------------- props ----------------
def loevtrae():
    F = ny((-12, 13, 0, 28, -12, 12)); U = F.union
    F.del_('Stamme', None, (0, 0, 0), U(F.capsule((0, 0, 0), (0.6, 14, 0.3), 2.4, 1.7), F.ellipsoid((0, 0.5, 0), (3.8, 2.2, 3.8)),
                                       F.capsule((0.5, 10, 0), (4, 14, 1.5), 1.1, 0.8)))
    F.del_('Krone', 'Stamme', (0, 14, 0), U(F.ellipsoid((0, 17.5, 0), (8.5, 5.5, 8.5)), F.ellipsoid((3.5, 22, 2), (5.5, 4, 5.5)),
                                              F.ellipsoid((-3.5, 22.5, -2.5), (5, 4, 5)), F.ellipsoid((5, 16, -4), (4, 3.5, 4))))
    voks(F); k = farver(F, bark=PALET['bark'], blad=PALET['blad'])
    zoner(F, F.er('Stamme'), *k['bark']); F.mal(F.er('Stamme') & (F.PY < 2), k['bark'][2])
    zoner(F, F.er('Krone'), *k['blad'], top=0.5, bund=-0.4)
    return statisk(F, 'Løvtræ', 'OakTree', fast=[(-2, 0, -2, 3, 14, 3)])

def grantrae():
    F = ny((-9, 9, 0, 32, -9, 9)); U = F.union
    F.del_('Stamme', None, (0, 0, 0), U(F.capsule((0, 0, 0), (0, 10, 0), 1.9, 1.5), F.ellipsoid((0, 0.5, 0), (3, 1.8, 3))))
    lag = []
    for i, (y, r, h) in enumerate([(9, 8.0, 4.2), (15, 6.4, 3.8), (20.5, 4.8, 3.4), (25.5, 3.2, 3.0)]):
        lag.append(F.ellipsoid((0, y, 0), (r, h, r)))
    lag.append(F.capsule((0, 26, 0), (0, 31, 0), 1.6, 0.6))
    F.del_('Naale', 'Stamme', (0, 8, 0), U(*lag))
    F.beskyt(F.capsule((0, 26, 0), (0, 31, 0), 1.6, 0.6)); voks(F); k = farver(F, bark=PALET['bark'], gran=PALET['gran'])
    zoner(F, F.er('Stamme'), *k['bark'])
    zoner(F, F.er('Naale'), *k['gran'], top=0.5, bund=-0.35)
    return statisk(F, 'Grantræ', 'PineTree', fast=[(-2, 0, -2, 2, 9, 2)])

def kampesten():
    F = ny((-9, 9, 0, 10, -8, 8))
    s = F.smin(F.ellipsoid((0, 2.5, 0), (7, 5, 5.6)), F.sphere((2.5, 5, 1.2), 3.4), 1.5)
    F.del_('Sten', None, (0, 0, 0), np.maximum(s, -(F.PY - 0.01)))
    voks(F); k = farver(F, sten=PALET['sten']); mos = accent(F, 'mos')
    zoner(F, F.er('Sten'), *k['sten']); F.mal(F.er('Sten') & (F.PY < 1.5), k['sten'][2])
    F.mal(F.er('Sten') & (F.ny > 0.7) & (F.PX < -1), mos)          # mos som én samlet plet
    return statisk(F, 'Kampesten', 'Boulder', fast=[(-6, 0, -4, 6, 6, 4)])

def smaasten():
    F = ny((-8, 8, 0, 5, -7, 7))
    s = F.union(F.ellipsoid((-3, 1, -1), (3.2, 2.6, 2.8)), F.ellipsoid((2.5, 0.8, 1.5), (2.6, 2, 2.2)), F.ellipsoid((0.5, 0.5, -4), (1.8, 1.4, 1.8)))
    F.del_('Sten', None, (0, 0, 0), np.maximum(s, -(F.PY - 0.01)))
    voks(F); k = farver(F, sten=PALET['sten'])
    zoner(F, F.er('Sten'), *k['sten'])
    return statisk(F, 'Små sten', 'Pebbles')

def busk():
    F = ny((-10, 10, 0, 10, -7, 7))
    F.del_('Busk', None, (0, 0, 0), F.union(F.sphere((0, 3.5, 0), 4.6), F.sphere((4.3, 2.6, 1), 3.4), F.sphere((-4.1, 2.8, -0.8), 3.6)))
    voks(F); k = farver(F, blad=PALET['blad']); baer = accent(F, 'baer')
    zoner(F, F.er('Busk'), *k['blad'], top=0.5, bund=-0.3)
    prik(F, [(-5, 5, 1), (-2, 6, -1), (2, 7, 1), (5, 4, -1), (6, 3, 1), (-6, 3, -1)], baer)   # få små bær (1x1), spredt
    return statisk(F, 'Busk', 'Bush')

def bregne():
    F = ny((-11, 11, 0, 10, -11, 11))
    blade = [F.sphere((0, 1, 0), 1.6)]
    for i in range(6):     # tykke nok blade (radius >= 1), ellers hænger blokkene kun sammen på skrå
        a = i / 6 * 2 * math.pi + 0.3; c, s = math.cos(a), math.sin(a)
        h = 7.5 if i % 2 else 6.5; L = 8.5 if i % 2 else 7.5
        p1 = (c * 2.0, h, s * 2.0); p2 = (c * L * 0.7, h + 0.3, s * L * 0.7); p3 = (c * L, h * 0.5, s * L)
        blade += [F.capsule((0, 1, 0), p1, 1.3, 1.15), F.capsule(p1, p2, 1.15, 1.05), F.capsule(p2, p3, 1.05, 0.95)]
    s = F.union(*blade)
    F.del_('Bregne', None, (0, 0, 0), s); F.beskyt(s)
    voks(F, oprydning=False); k = farver(F, blad=PALET['bregne'])
    zoner(F, F.er('Bregne'), *k['blad'], top=0.45, bund=-0.25)
    return statisk(F, 'Bregne', 'Fern')

def svamp():
    F = ny((-7, 7, 0, 12, -7, 7))
    F.del_('Fod', None, (0, 0, 0), F.capsule((0, 0, 0), (0, 6.5, 0), 2.0, 1.6))
    hat = np.maximum(F.ellipsoid((0, 6.5, 0), (5.8, 4.4, 5.8)), -(F.PY - 6.0))
    F.del_('Hat', 'Fod', (0, 6, 0), hat)
    pletter = np.minimum.reduce([F.sphere(c, 1.5) for c in [(0, 10.8, 0), (3.8, 9, 1.6), (-3.2, 9, 2.6), (1, 8.6, -4), (-3.4, 8.4, -2.7), (4.4, 7.3, -2.1)]])
    voks(F); fod, fodm, hat, hatm, hvid = [accent(F, n) for n in ('fod', 'fod_moerk', 'svamp', 'svamp_moerk', 'prik')]
    F.mal(F.er('Fod'), fod); F.mal(F.er('Fod') & (F.PY > 4.5), fodm)            # skygge under hatten
    F.mal(F.er('Hat'), hat); F.mal(F.er('Hat') & (F.ny < -0.2), hatm)
    F.mal(F.er('Hat') & (pletter < 0.6) & (F.ny > 0.15) & (F.PY > 7.5), hvid)     # store hvide pletter, kun på oversiden
    return statisk(F, 'Svamp', 'Mushroom')

def traestub():
    F = ny((-7, 7, 0, 7, -7, 7)); U = F.union
    rod = [F.capsule((0, 1.2, 0), (math.cos(a) * 5.2, 0.9, math.sin(a) * 5.2), 1.7, 1.2) for a in (0.4, 2.2, 3.9, 5.3)]
    F.beskyt(np.maximum(F.union(*rod), -F.PY))
    F.del_('Stub', None, (0, 0, 0), np.maximum(U(F.capsule((0, 0, 0), (0, 5, 0), 3.2, 3.0), *rod), F.PY - 5.0))
    voks(F); k = farver(F, bark=PALET['bark']); ved, ring = accent(F, 'ved'), accent(F, 'ring')
    zoner(F, F.er('Stub'), *k['bark'], top=2, bund=-0.3)
    r = np.sqrt(F.PX ** 2 + F.PZ ** 2)
    top = F.er('Stub') & (F.ny > 0.6) & (F.PY > 4)
    F.mal(top, ved); F.mal(top & (np.abs(r - 1.8) < 0.5), ring)
    return statisk(F, 'Træstub', 'Stump', fast=[(-3, 0, -3, 3, 5, 3)])

def fakkel():
    """Fakkel (ejernes ønske 10. dec.), ca. 12 studs høj som hulens gamle fakler: 2x2 træskaft med to metalbånd,
    en metalskål, der bliver bredere foroven, og en flamme af lysende blokke, der smalner ind til en spids
    (gul forneden, orange i midten, rød i spidsen) med en lille sideflamme. Kasser i hele studs, så den er skarp."""
    F = ny((-4, 4, 0, 13, -4, 4)); U = F.union
    F.del_('Skaft', None, (0, 0, 0), F.rbox((0, 3.5, 0), (1, 3.5, 1), 0.0))                                   # y 0-7
    F.del_('Metal', 'Skaft', (0, 0, 0), U(F.rbox((0, 1.5, 0), (1.5, 0.5, 1.5), 0.3), F.rbox((0, 4.5, 0), (1.5, 0.5, 1.5), 0.3),
                                        F.rbox((0, 6.5, 0), (2, 0.5, 2), 0.0), F.rbox((0, 7.5, 0), (3, 0.5, 3), 1.0)))
    flamme = U(F.rbox((0, 9.0, 0), (2, 1.0, 2), 0.6),            # bred bund (y 8-10), hjørnerne skåret af
               F.rbox((0, 11.0, 0), (1, 1.0, 1), 0.0),           # smal midte (y 10-12)
               F.rbox((0, 12.5, 0), (1, 0.5, 1), 0.4),           # spids (y 12-13)
               F.rbox((1.5, 10.5, -0.5), (0.5, 0.5, 0.5), 0.0))  # lille sideflamme
    F.del_('Flamme', 'Metal', (0, 0, 0), flamme); F.beskyt(flamme)
    voks(F, oprydning=False); k = farver(F, bark=PALET['bark'], metal=PALET['metal'])
    gul, orange, roed = gloed(F, 'flamme_gul', '#ffd23a'), gloed(F, 'flamme_orange', '#ff8a1f'), gloed(F, 'flamme_roed', '#ff4a14')
    zoner(F, F.er('Skaft'), *k['bark'])
    zoner(F, F.er('Metal'), *k['metal'], top=0.5, bund=-0.4)
    fl = F.er('Flamme')
    F.mal(fl, gul); F.mal(fl & (F.PY > 10.0), orange); F.mal(fl & (F.PY > 12.0), roed)   # gul forneden, rød i spidsen
    return statisk(F, 'Fakkel', 'Torch')


PROPS = dict(loevtrae=loevtrae, grantrae=grantrae, kampesten=kampesten, smaasten=smaasten, busk=busk, bregne=bregne, svamp=svamp, traestub=traestub, fakkel=fakkel)

if __name__ == '__main__':
    ud = sys.argv[1]
    alle = {}
    for n, fn in PROPS.items():
        m = fn(); alle[n] = m
        print(f"{m['navn']:10s} {m['en']:10s} {m['size'][0]} x {m['size'][2]} x {m['size'][1]} studs (B x D x H)  {m['tris']} trekanter")
    eksporter_saet(alle, ud, 'Forest')
    print('skrev', ud)
