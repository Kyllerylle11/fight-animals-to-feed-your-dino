"""Baryonyx (sjælden, Magma-ægget) – lavet ud fra skabelonen Ceratosaurus – sur, delt i 18 led, klar til animation, med vækst-stadier.
Kør:  python3 eksempel_ceratosaurus.py <ud-mappe> [stadie]
      stadie = boss (standard) | baby | teen | mega | titan | alle   ('alle' = de 4 vækst-stadier i undermapper)
Kopiér filen til en ny figur og ret FORMER, FARVER og DETALJER. Design-enheder: kroppen ~71 lang.

VÆKST-STADIER (samme art, samme farver; mere detalje og flere voxels for hvert trin):
  baby  – færre voxels, lidt større hoved, små horn, ingen rygplader, ingen striber på lår
  teen  – mellem
  mega  – fulde horn, rygplader, striber
  titan – flest voxels, store horn, tættere rygplader, NEON-øjne
  boss  – som titan uden neon (bossen man kæmper mod)"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voxlib import Figur, eksporter

STADIER = {  # skala = voxels pr. design-enhed (flere voxels = højere), hoved = hovedets størrelse, horn = hornlængde
    'baby':  dict(skala=0.8,  hoved=1.25, horn=0.35, plader=0,  laarstriber=False, neon=False),
    'teen':  dict(skala=1.05, hoved=1.1,  horn=0.7,  plader=3,  laarstriber=True,  neon=False),
    'mega':  dict(skala=1.35, hoved=1.0,  horn=1.0,  plader=2,  laarstriber=True,  neon=False),
    'titan': dict(skala=1.6,  hoved=1.0,  horn=1.3,  plader=2,  laarstriber=True,  neon=True),
    'boss':  dict(skala=1.5,  hoved=1.0,  horn=1.0,  plader=2,  laarstriber=True,  neon=False),
}

def byg(stadie='boss'):
    st = STADIER[stadie]
    F = Figur(bounds=(-27, 66, 0, 50, -13, 14), scale=st['skala'])
    U = F.union
    # hovedet skaleres om sit led (37, 30): P() flytter et punkt, R() en radius
    hk, HP = st['hoved'], (37.0, 30.0)
    P = lambda x, y, z=0.0: (HP[0] + (x - HP[0]) * hk, HP[1] + (y - HP[1]) * hk, z * hk)
    R = lambda r: r * hk
    def horn(base, tip, r0, r1):    # horn vokser med stadiet (længde fra basen)
        b = P(*base); t = P(*tip); k = st['horn']
        return F.capsule(b, tuple(b[i] + (t[i] - b[i]) * k for i in range(3)), R(r0), R(r1))

    # ---------- 1. FORMER: én SDF pr. stiv del; barnet starter INDE i forælderen med rund ende ved pivot ----------
    F.del_('Krop', None, (19, 21, 0), F.ellipsoid((19, 22, 0), (12.5, 8.0, 6.8)))
    F.del_('Hals', 'Krop', (29.5, 24.5, 0), F.capsule((29.5, 24.5, 0), (36.5, 29.5, 0), 4.0, 3.4))      # slank hals = let at animere
    # Baryonyx: lille kranie, LANG smal krokodille-snude med "roset" for enden, lille kam på næsen, mange tænder
    KAM = U(F.rbox(P(46.0, 33.4), (R(2.6), R(.6 + .5 * st['horn']), R(.5)), R(.25)),
            F.rbox(P(50.5, 32.4), (R(1.6), R(.4 + .3 * st['horn']), R(.45)), R(.2)))
    HORN = KAM
    BRYN = U(F.rbox(P(42.6, 34.3, -2.6), (R(2.3), R(.7), R(.8)), R(.3), rotz=-15), F.rbox(P(42.6, 34.3, 2.6), (R(2.3), R(.7), R(.8)), R(.3), rotz=-15))
    F.del_('Hoved', 'Hals', (37, 30, 0), U(F.rbox(P(41.8, 32.0), (R(4.8), R(3.2), R(3.1)), R(1.3)),          # kranie
                                           F.rbox(P(50.0, 31.2), (R(6.8), R(1.9), R(1.9)), R(.8), rotz=-3),   # lang snude
                                           F.ellipsoid(P(56.4, 30.7), (R(2.3), R(1.9), R(2.2))),            # roset
                                           F.sphere(P(37.5, 30.5), R(3.2)),                                # led-kappe
                                           KAM, BRYN))
    F.del_('Kaebe', 'Hoved', (39, 29.4, 0), U(F.rbox(P(47.5, 28.6), (R(8.6), R(1.0), R(1.8)), R(.5), rotz=-3),
                                              F.ellipsoid(P(55.6, 28.4), (R(1.9), R(1.1), R(1.8))), F.sphere(P(39.2, 29.0), R(2.0))))
    F.del_('Hale1', 'Krop', (8, 22.5, 0), F.capsule((8, 22.5, 0), (0, 21.8, 0), 5.6, 4.3))
    F.del_('Hale2', 'Hale1', (0, 21.8, 0), F.capsule((0, 21.8, 0), (-8, 21.4, 0), 4.3, 3.0))
    F.del_('Hale3', 'Hale2', (-8, 21.4, 0), F.capsule((-8, 21.4, 0), (-15.5, 21.9, 0), 3.0, 1.8))
    F.del_('Hale4', 'Hale3', (-15.5, 21.9, 0), F.capsule((-15.5, 21.9, 0), (-23, 23.0, 0), 1.8, 0.8))
    TYNDT = []; KLOER = None
    for side, S in ((-1, 'V'), (1, 'H')):
        z = side * 5.6
        F.del_(f'Laar{S}', 'Krop', (19, 20, z), U(F.ellipsoid((19.5, 16, z), (5.0, 6.4, 2.9)), F.sphere((19, 19.5, z), 3.2)))
        F.del_(f'Skinneben{S}', f'Laar{S}', (20.5, 11, z), F.capsule((20.5, 11, z), (17.6, 4.6, z), 2.2, 1.8))
        fod = U(F.capsule((17.6, 4.6, z), (19.2, 1.6, z), 1.8, 1.6), F.rbox((20.6, 1.3, z), (3.6, 1.3, 2.1), .6),
                *[F.capsule((22, 1.3, z + dz), (25.6, 1.0, z + dz * 1.25), .95, .7) for dz in (-1.6, 0, 1.6)])   # 3 tæer fast i foden
        F.del_(f'Fod{S}', f'Skinneben{S}', (17.6, 4.6, z), fod)
        oa = F.capsule((28.2, 19.6, side * 3.6), (31.0, 15.8, side * 5.4), 2.0, 1.6)                         # kraftige arme
        kl = st['horn']
        KLO = F.capsule((34.4, 16.2, side * 5.0), (34.4 + 3.4 * kl, 16.2 - 2.6 * kl, side * 4.6), .75, .25)   # kæmpeklo
        ua = U(F.capsule((31.0, 15.8, side * 5.4), (34.0, 16.6, side * 5.4), 1.5, 1.2),
               F.capsule((34.0, 16.6, side * 5.9), (35.6, 15.4, side * 6.2), .6, .45), KLO)
        F.del_(f'Overarm{S}', 'Krop', (28.2, 19.6, side * 3.4), oa)
        F.del_(f'Underarm{S}', f'Overarm{S}', (30.8, 16.2, side * 5.2), ua)
        TYNDT += [fod, oa, ua]; KLOER = KLO if side < 0 else U(KLOER, KLO)
    F.beskyt(U(HORN, *TYNDT))                   # tynde ting overlever oprydningen

    # ---------- 2. VOXELS ----------
    F.voxeliser(bloed=('Hals', 'Hale1'), k=2.0)

    # ---------- 3. FARVER ----------
    for kode, navn, hx in [(1, 'skifer', '#3d5361'), (2, 'striber', '#1b2830'), (3, 'bug', '#e2c690'), (4, 'top', '#4f6d7c'),
                           (5, 'kam', '#e8681e'), (6, 'klo', '#ece0c2'), (7, 'mund', '#5a1620'), (8, 'tand', '#fff3d6'),
                           (10, 'pupil', '#120a08'), (11, 'bryn', '#162026'), (12, 'gloed', '#d8541a'), (13, 'fodklo', '#4a3a33')]:
        F.farve(kode, navn, hx)
    F.farve(9, 'oje', '#ffd23a', neon=st['neon'])
    F.koder = {'E': 9, 'P': 10, 'B': 11}
    F.mal(F.solid, 1)
    krop = F.er('Krop', 'Hals', 'Hale')
    F.mal((krop | F.er('Kaebe')) & (F.ny < -0.28), 3)
    F.mal(F.er('Kaebe') & (F.ny < 0.3), 3)
    F.mal((krop | F.er('Hoved')) & (F.ny > 0.8), 4)
    stribedele = krop | F.er('Hoved') | (F.er('Laar') if st['laarstriber'] else False)
    F.mal(stribedele & F.striber(4.0) & (F.ny > 0.1 + 0.4 * F.stoej()) & (F.V != 3), 2)
    F.mal(F.er('Hoved') & (HORN <= 0.35) & (F.PY > P(0, 32.6)[1]), 5)
    F.mal((BRYN <= 0) & (HORN > 0.35), 11)
    if st['laarstriber']: F.mal(krop & (F.ny > 0.93) & (abs(F.PZ) < 1.2), 12)
    F.mal(F.er('Fod') & (F.PX > 25.0), 13)
    F.mal(F.er('Underarm') & (KLOER <= 0.3) & (F.PX > 34.9), 6)
    F.mal(F.er('Underarm') & (F.PX > 35.2) & (KLOER > 0.3), 6)
    mundzone = (F.PX > P(40.0, 0)[0]) & (abs(F.PZ) < R(2.0))
    F.mal(F.er('Hoved') & (F.ny < -0.5) & mundzone, 7)
    F.mal(F.er('Kaebe') & (F.ny > 0.5) & mundzone, 7)

    # ---------- 4. PIXEL-DETALJER (voxel-enheder) ----------
    mx = P(57.5, 29.5)
    F.mund(y=mx[1], x_fra=P(40.5, 0)[0], x_til=mx[0], mund=7, tand=8, tand_hver=2)
    oje = ['BEPEE', '.EPEE'] if st['skala'] < 1.3 else ['BBEPEE', 'BEEPEE', '.EEPEE']   # større øje ved flere voxels
    ex = P(44.0, 33.0); F.oje(ex[0], ex[1], oje)
    nb = P(57.2, 31.2); F.hul(nb[0], nb[1], 7)
    if st['plader']: F.rygkam(-17, 34, hver=st['plader'], kode=2)

    navn = 'Baryonyx' + ('' if stadie == 'boss' else f' ({stadie})')
    return F.byg(navn)

if __name__ == '__main__':
    ud = sys.argv[1] if len(sys.argv) > 1 else 'ud_baryonyx'
    stadie = sys.argv[2] if len(sys.argv) > 2 else 'boss'
    for s in (['baby', 'teen', 'mega', 'titan'] if stadie == 'alle' else [stadie]):
        model = byg(s)
        mappe = os.path.join(ud, s) if stadie == 'alle' else ud
        eksporter(model, mappe, 'baryonyx' + ('' if s == 'boss' else '_' + s))
        print(f"{s:6s} voxels {model['voxels']:6d}  størrelse {model['size']}  trekanter {model['tris']:6d}  -> {mappe}/")
