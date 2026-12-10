"""SKABELON: Ceratosaurus (boss) – sur, delt i 18 led, klar til animation.
Kopiér filen, omdøb, og ret former/farver/detaljer til den nye figur. Kør:  python3 eksempel_ceratosaurus.py <ud-mappe>
Design-enheder: kroppen ~71 lang. SKALA = voxels pr. design-enhed (1.2 = lidt flere voxels end v1)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voxlib import Figur, eksporter

SKALA = 1.2
F = Figur(bounds=(-27, 58, 0, 44, -12, 13), scale=SKALA)
U = F.union

# ---------- 1. FORMER: én SDF pr. stiv del. Barnet starter INDE i forælderen med rund ende ved pivot ----------
F.del_('Krop', None, (19, 21, 0), F.ellipsoid((19, 22, 0), (12.5, 8.0, 6.8)))
F.del_('Hals', 'Krop', (29.5, 24.5, 0), F.capsule((29.5, 24.5, 0), (36.5, 29.5, 0), 4.0, 3.4))        # slank hals = let at animere
HORN = U(F.capsule((48.2, 33.6, 0), (49.4, 39.8, 0), 1.6, .5), F.capsule((47.2, 33.6, 0), (48.6, 37.8, 0), 1.2, .5),
         F.capsule((42.2, 35.6, -2.9), (43.6, 38.8, -3.7), 1.1, .4), F.capsule((42.2, 35.6, 2.9), (43.6, 38.8, 3.7), 1.1, .4))
BRYN = U(F.rbox((43.8, 35.3, -3.3), (2.7, .75, .9), .3, rotz=-15), F.rbox((43.8, 35.3, 3.3), (2.7, .75, .9), .3, rotz=-15))
F.del_('Hoved', 'Hals', (37, 30, 0), U(F.rbox((42.5, 32.2, 0), (5.8, 3.6, 3.7), 1.5),         # kranie (~1/4 af længden)
                                       F.rbox((49.5, 31.4, 0), (3.4, 2.7, 2.9), 1.1, rotz=-4),  # snude
                                       F.sphere((37.5, 30.5, 0), 3.4),                         # led-kappe
                                       HORN, BRYN))
F.del_('Kaebe', 'Hoved', (39, 29.4, 0), U(F.rbox((45.0, 28.4, 0), (6.6, 1.25, 3.0), .8, rotz=-3), F.sphere((39.2, 29.0, 0), 2.0)))
F.del_('Hale1', 'Krop', (8, 22.5, 0), F.capsule((8, 22.5, 0), (0, 21.8, 0), 5.6, 4.3))
F.del_('Hale2', 'Hale1', (0, 21.8, 0), F.capsule((0, 21.8, 0), (-8, 21.4, 0), 4.3, 3.0))
F.del_('Hale3', 'Hale2', (-8, 21.4, 0), F.capsule((-8, 21.4, 0), (-15.5, 21.9, 0), 3.0, 1.8))
F.del_('Hale4', 'Hale3', (-15.5, 21.9, 0), F.capsule((-15.5, 21.9, 0), (-23, 23.0, 0), 1.8, 0.8))
TYNDT = []
for side, S in ((-1, 'V'), (1, 'H')):
    z = side * 5.6
    F.del_(f'Laar{S}', 'Krop', (19, 20, z), U(F.ellipsoid((19.5, 16, z), (5.0, 6.4, 2.9)), F.sphere((19, 19.5, z), 3.2)))
    F.del_(f'Skinneben{S}', f'Laar{S}', (20.5, 11, z), F.capsule((20.5, 11, z), (17.6, 4.6, z), 2.2, 1.8))
    fod = U(F.capsule((17.6, 4.6, z), (19.2, 1.6, z), 1.8, 1.6), F.rbox((20.6, 1.3, z), (3.6, 1.3, 2.1), .6),
            *[F.capsule((22, 1.3, z + dz), (25.6, 1.0, z + dz * 1.25), .95, .7) for dz in (-1.6, 0, 1.6)])   # 3 tæer fast i foden
    F.del_(f'Fod{S}', f'Skinneben{S}', (17.6, 4.6, z), fod)
    oa = F.capsule((28.2, 19.6, side * 3.4), (30.8, 16.2, side * 5.2), 1.6, 1.3)                         # starter inde i kroppen
    ua = U(F.capsule((30.8, 16.2, side * 5.2), (33.6, 17.0, side * 5.4), 1.25, 1.0),
           F.capsule((33.6, 17.0, side * 5.0), (35.3, 15.8, side * 4.8), .6, .45), F.capsule((33.6, 17.0, side * 5.8), (35.3, 15.8, side * 6.1), .6, .45))
    F.del_(f'Overarm{S}', 'Krop', (28.2, 19.6, side * 3.4), oa)
    F.del_(f'Underarm{S}', f'Overarm{S}', (30.8, 16.2, side * 5.2), ua)
    TYNDT += [fod, oa, ua]
F.beskyt(U(HORN, *TYNDT))                       # tynde ting overlever oprydningen

# ---------- 2. VOXELS ----------
F.voxeliser(bloed=('Hals', 'Hale1'), k=2.0)    # blødt kun krop/hals/hale

# ---------- 3. FARVER (mal efter flade-retning: ny < 0 = underside, ny > 0 = top) ----------
for kode, navn, hx in [(1, 'rodbrun', '#8a3b22'), (2, 'striber', '#3a1a12'), (3, 'bug', '#e6cc98'), (4, 'top', '#a64a28'),
                       (5, 'horn', '#f28c28'), (6, 'klo', '#4a3a33'), (7, 'mund', '#5a1620'), (8, 'tand', '#fff3d6'),
                       (9, 'oje', '#ffd23a'), (10, 'pupil', '#120a08'), (11, 'bryn', '#2a120c')]:
    F.farve(kode, navn, hx)
F.koder = {'E': 9, 'P': 10, 'B': 11}
F.mal(F.solid, 1)
krop = F.er('Krop', 'Hals', 'Hale')
F.mal((krop | F.er('Kaebe')) & (F.ny < -0.28), 3)                       # lys bug/hals/kæbe-underside
F.mal(F.er('Kaebe') & (F.ny < 0.3), 3)
F.mal((krop | F.er('Hoved')) & (F.ny > 0.8), 4)                         # lys top (3. nuance = dybde)
F.mal((krop | F.er('Hoved', 'Laar')) & F.striber(4.0) & (F.ny > 0.1 + 0.4 * F.stoej()) & (F.V != 3), 2)   # pixel-striber
F.mal((HORN <= 0.35) & (F.PY > 33.5), 5)
F.mal((BRYN <= 0) & (HORN > 0.35), 11)                                  # brynkam = sur
F.mal(F.er('Fod') & (F.PX > 25.0), 6)                                   # kun klo-spidser
F.mal(F.er('Underarm') & (F.PX > 34.8), 6)
mundzone = (F.PX > 40.5) & (abs(F.PZ) < 2.6)
F.mal(F.er('Hoved') & (F.ny < -0.5) & mundzone, 7)                      # gane (ses når kæben åbner)
F.mal(F.er('Kaebe') & (F.ny > 0.5) & mundzone, 7)                       # tunge

# ---------- 4. PIXEL-DETALJER (voxel-enheder) ----------
F.mund(y=29.6, x_fra=41, x_til=52, mund=7, tand=8, front_fra=50)        # overtænder sidder på Hoved -> munden kan åbne
F.oje(45.5, 33.5, ['BEPEE', '.EPEE'])                                   # lille, sænket, lodret pupil, bryn tynger forreste pixel
F.hul(51.5, 32.5, 7)                                                    # næsebor
F.rygkam(-17, 36, hver=2, kode=2)                                       # knogleplader langs ryggen

# ---------- 5. BYG + EKSPORT ----------
model = F.byg('Ceratosaurus (boss)')
ud = sys.argv[1] if len(sys.argv) > 1 else 'ud_ceratosaurus'
eksporter(model, ud, 'ceratosaurus')
print(f"voxels {model['voxels']}  størrelse {model['size']}  trekanter {model['tris']}  dele {len(model['segments'])}  -> {ud}/")
