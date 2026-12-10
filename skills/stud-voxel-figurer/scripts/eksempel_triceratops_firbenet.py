"""Triceratops – sur, firbenet, delt i led, klar til animation, med vækst-stadier.
Kør:  python3 triceratops.py <ud-mappe> [stadie]   (stadie = baby | teen | mega | titan | boss | alle)
Akser: x = frem (hovedet mod +x), y = op, z = bredde. Design-enheder: ~75 lang."""
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voxlib import Figur, eksporter

STADIER = {
    'baby':  dict(skala=0.8,  hoved=1.2,  horn=0.35, pigge=0,  knopper=0, striber=False, neon=False),
    'teen':  dict(skala=1.05, hoved=1.08, horn=0.7,  pigge=0,  knopper=4, striber=True,  neon=False),
    'mega':  dict(skala=1.25, hoved=1.0,  horn=1.0,  pigge=7,  knopper=3, striber=True,  neon=False),
    'titan': dict(skala=1.4,  hoved=1.0,  horn=1.3,  pigge=11, knopper=2, striber=True,  neon=True),
    'boss':  dict(skala=1.35, hoved=1.0,  horn=1.0,  pigge=9,  knopper=3, striber=True,  neon=False),
}


def byg(stadie='mega'):
    st = STADIER[stadie]
    F = Figur(bounds=(-19, 64, 0, 46, -15, 15), scale=st['skala'])
    U = F.union
    hk, HP, DY = st['hoved'], (38.0, 21.0), -2.0             # hovedet skaleres om halsleddet
    P = lambda x, y, z=0.0: (HP[0] + (x - HP[0]) * hk, HP[1] + (y + DY - HP[1]) * hk, z * hk)
    R = lambda r: r * hk

    SKC = P(38.2, 30.0)
    def horn(base, tip, r0, r1):
        b = P(*base); t = P(*tip); k = st['horn']
        return F.capsule(b, tuple(b[i] + (t[i] - b[i]) * k for i in range(3)), R(r0), R(r1))

    # ---------- 1. FORMER ----------
    F.del_('Krop', None, (20, 20, 0), F.ellipsoid((20, 18.5, 0), (15.5, 9.2, 8.2)))
    F.del_('Hals', 'Krop', (33, 20, 0), F.capsule((33, 20, 0), (38, 21, 0), 5.8, 5.2))

    # hoved: kranie, næb, nakkeskjold, 3 horn, brynkam
    SKJOLD = np.maximum(F.rbox(SKC, (R(1.4), R(10.5), R(11.5)), R(0.9), rotz=46),
                        F.ellipsoid(SKC, (R(10.5), R(10.0), R(10.8))))
    BRYNHORN = U(horn((46.5, 27.0, -2.8), (54.5, 33.5, -3.8), 1.25, .35),
                 horn((46.5, 27.0, 2.8), (54.5, 33.5, 3.8), 1.25, .35))
    NAESEHORN = horn((52.0, 24.8, 0), (53.6, 28.2, 0), 1.05, .4)
    HORN = U(BRYNHORN, NAESEHORN)
    if st['pigge']:      # pigge langs nakkeskjoldets kant (vildere for hvert stadie)
        op = np.array([-np.sin(np.radians(46)), np.cos(np.radians(46)), 0.0]); c = np.array(SKC)
        for t in np.radians(np.linspace(-95, 95, st['pigge'])):
            d = np.cos(t) * op + np.sin(t) * np.array([0, 0, 1.0])
            HORN = U(HORN, F.capsule(tuple(c + d * R(9.0)), tuple(c + d * R(11.6)), R(0.95), R(0.3)))
    BRYN = U(F.rbox(P(47.2, 26.6, -3.7), (R(2.4), R(.7), R(.9)), R(.3), rotz=-15),
             F.rbox(P(47.2, 26.6, 3.7), (R(2.4), R(.7), R(.9)), R(.3), rotz=-15))
    NAEB = F.rbox(P(55.5, 20.2), (R(2.0), R(2.4), R(1.9)), R(0.9), rotz=-25)
    F.del_('Hoved', 'Hals', (*HP, 0.0), U(F.rbox(P(45.0, 23.2), (R(6.2), R(4.4), R(4.3)), R(1.8)),
                                   F.rbox(P(51.5, 22.0), (R(3.4), R(3.2), R(2.7)), R(1.1), rotz=-10),
                                   NAEB, F.sphere(P(38.5, 23.0), R(4.2)), SKJOLD, HORN, BRYN))
    F.del_('Kaebe', 'Hoved', P(41, 19.8), U(F.rbox(P(47.5, 18.6), (R(6.8), R(1.4), R(3.3)), R(.8), rotz=-5),
                                            F.rbox(P(54.2, 17.8), (R(1.4), R(1.2), R(1.5)), R(.6), rotz=-20),
                                            F.sphere(P(41.2, 19.6), R(2.3))))
    # hale
    F.del_('Hale1', 'Krop', (6, 21.5, 0), F.capsule((6, 19.5, 0), (-2, 18, 0), 5.6, 4.2))
    F.del_('Hale2', 'Hale1', (-2, 18, 0), F.capsule((-2, 18, 0), (-9, 16.2, 0), 4.2, 2.8))
    F.del_('Hale3', 'Hale2', (-9, 16.2, 0), F.capsule((-9, 16.2, 0), (-15.5, 14.8, 0), 2.8, 1.2))

    # ben (firbenet): Krop -> ForbenX -> ForskinnebenX -> ForpoteX, og Bagben… tilsvarende
    TYNDT = []
    for side, S in ((-1, 'V'), (1, 'H')):
        z = side * 6.4
        for pre, x, laar, sk_r, pote_l in (('Bag', 11.0, (4.4, 5.0, 3.1), (2.7, 2.4), 3.3),
                                            ('For', 30.0, (3.8, 4.4, 2.9), (2.4, 2.1), 2.9)):
            ben = 'Bagben' if pre == 'Bag' else 'Forben'
            F.del_(f'{ben}{S}', 'Krop', (x, 15.0, z),
                   U(F.ellipsoid((x + .4, 11.5, z), laar), F.sphere((x, 14.5, z), laar[0] * .8)))
            F.del_(f'{pre}skinneben{S}', f'{ben}{S}', (x + .5, 7.6, z),
                   F.capsule((x + .5, 7.6, z), (x + .2, 3.2, z), *sk_r))
            pote = U(F.capsule((x + .2, 3.2, z), (x + .5, 1.4, z), sk_r[1], sk_r[1] * .95),
                     F.rbox((x + 1.0, 1.25, z), (pote_l, 1.25, 2.5), .6),
                     *[F.capsule((x + pote_l - .4, 1.0, z + dz), (x + pote_l + 1.3, .9, z + dz * 1.15), .8, .6) for dz in (-1.5, 0, 1.5)])
            F.del_(f'{pre}pote{S}', f'{pre}skinneben{S}', (x + .2, 3.2, z), pote)
            TYNDT.append(pote)
    F.beskyt(U(HORN, NAEB, *TYNDT))

    # ---------- 2. VOXELS ----------
    F.voxeliser(bloed=('Hals', 'Hale1'), k=2.0)

    # ---------- 3. FARVER ----------
    for kode, navn, hx in [(1, 'groen', '#4f7326'), (2, 'striber', '#263a12'), (3, 'bug', '#e2c690'), (4, 'top', '#6a9030'),
                           (5, 'horn', '#eadcb4'), (6, 'klo', '#4a3a33'), (7, 'mund', '#5a1620'), (8, 'tand', '#fff3d6'),
                           (10, 'pupil', '#120a08'), (11, 'bryn', '#1e2a0e'), (12, 'skjold', '#b13a1a'),
                           (13, 'skjoldkant', '#e8901e'), (14, 'naeb', '#3b3230')]:
        F.farve(kode, navn, hx)
    F.farve(9, 'oje', '#ffd23a', neon=st['neon'])
    F.koder = {'E': 9, 'P': 10, 'B': 11}
    F.mal(F.solid, 1)
    krop = F.er('Krop', 'Hals', 'Hale')
    F.mal((krop | F.er('Kaebe')) & (F.ny < -0.35), 3)
    F.mal(F.er('Kaebe') & (F.ny < 0.3), 3)
    F.mal((krop | F.er('Hoved')) & (F.ny > 0.8), 4)
    stribedele = krop | F.er('Hoved') | (F.er('Bagben', 'Forben') if st['striber'] else False)
    sh = F.shape; g = np.random.default_rng(7).random(tuple(n // 2 + 1 for n in sh))      # blokket støj = færre trekanter
    stoej = np.kron(g, np.ones((2, 2, 2)))[:sh[0], :sh[1], :sh[2]]
    F.mal(stribedele & F.striber(4.0) & (F.ny > 0.1 + 0.4 * stoej) & (F.V != 3), 2)
    # nakkeskjold: rødt med orange kant og mørke striber ud mod kanten
    skjold = F.er('Hoved') & (SKJOLD <= 0.3) & (F.PX < P(42.5, 0)[0])
    F.mal(skjold, 12)
    if st['striber']:
        vinkel = np.arctan2(F.PY - P(0, 23)[1], F.PZ)
        F.mal(skjold & ((np.floor(vinkel * 9 / np.pi) % 2) == 0) & (SKJOLD > -0.9 * hk) & (F.PY > P(0, 27)[1]), 2)
    rand = F.ellipsoid(SKC, (R(10.5), R(10.0), R(10.8)))
    F.mal(skjold & (rand > -1.4 / st['skala'] - .2) & (F.PY > P(0, 24)[1]), 13)
    F.mal(F.er('Hoved', 'Kaebe') & (NAEB <= 0.4) | (F.er('Kaebe') & (F.PX > P(52.8, 0)[0])), 14)
    F.mal(F.er('Hoved') & (HORN <= 0.35) & (F.PY > P(0, 24.5)[1]), 5)
    F.mal((BRYN <= 0) & (HORN > 0.35), 11)
    F.mal(F.er('Bagpote', 'Forpote') & (F.PX > np.where(F.PX > 20, 30 + 2.9 + .4, 11 + 3.3 + .4)), 6)
    mundzone = (F.PX > P(43.0, 0)[0]) & (F.PX < P(53.0, 0)[0]) & (abs(F.PZ) < R(2.8))
    F.mal(F.er('Hoved') & (F.ny < -0.5) & mundzone, 7)
    F.mal(F.er('Kaebe') & (F.ny > 0.5) & mundzone, 7)

    # ---------- 4. PIXEL-DETALJER ----------
    my = P(0, 19.9)[1]
    F.mund(y=my, x_fra=P(43, 0)[0], x_til=P(53, 0)[0], mund=7, tand=8, tand_hver=3)
    oje = ['BEPEE', '.EPEE'] if st['skala'] < 1.2 else ['BBEPEE', 'BEEPEE', '.EEPEE']
    ex = P(48.4, 25.9); F.oje(ex[0], ex[1], oje)
    nb = P(53.6, 23.2); F.hul(nb[0], nb[1], 7)
    if st['knopper']: F.rygkam(-8, 33, hver=st['knopper'], kode=2)

    navn = 'Triceratops' + ('' if stadie == 'boss' else f' ({stadie})')
    return F.byg(navn)


if __name__ == '__main__':
    ud = sys.argv[1] if len(sys.argv) > 1 else 'ud_triceratops'
    stadie = sys.argv[2] if len(sys.argv) > 2 else 'mega'
    for s in (['baby', 'teen', 'mega', 'titan'] if stadie == 'alle' else [stadie]):
        model = byg(s)
        mappe = os.path.join(ud, s) if stadie == 'alle' else ud
        eksporter(model, mappe, 'triceratops' + ('' if s == 'boss' else '_' + s))
        print(f"{s:6s} voxels {model['voxels']:6d}  størrelse {model['size']}  trekanter {model['tris']:6d}  -> {mappe}/")
