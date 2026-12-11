"""Skovens dyr (Wildwood Forest) – M1.4. Firbenede stud-voxel-figurer med 3D-skillens motor (voxlib).
Kør:  python3 skov_dyr.py <ud-mappe> [Rabbit|Squirrel|Fox|Wolf|Bear|alle]
Design-enheder = voxels (scale 1). Akser: x = frem (hovedet mod +x), y = op, z = bredde.
VOX = hvor mange studs én voxel er i Roblox (dyrene bygges af Parts med en stud pr. voxel).
Led (samme navne som skillens firbenede skabelon): Krop, Hals, Hoved, Kaebe, Hale1-3,
ForbenV/H, ForskinnebenV/H, ForpoteV/H, BagbenV/H, BagskinnebenV/H, BagpoteV/H."""
import sys, os
import numpy as np
SKILL = os.environ.get('SKILL', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'src/skills/stud-voxel-figurer/scripts'))
sys.path.insert(0, SKILL)
from voxlib import Figur, eksporter

# Størrelse i Roblox: VOX studs pr. voxel (baby-dinoen er 4 studs høj, spilleren 5)
VOX = {'Rabbit': 0.10, 'Squirrel': 0.10, 'Fox': 0.13, 'Wolf': 0.17, 'Bear': 0.22}

OJE_KODER = {'E': 9, 'P': 10, 'B': 11}


def blok_stoej(F, seed=7):
    sh = F.shape; g = np.random.default_rng(seed).random(tuple(n // 2 + 1 for n in sh))
    return np.kron(g, np.ones((2, 2, 2)))[:sh[0], :sh[1], :sh[2]]


def ben(F, side, S, pre, x, hofte_y, knae_y, z, laar, sk_r, pote, klo=False, U=None):
    """Ét ben: lår (pivot i hoften, starter inde i kroppen), skinneben, pote (+ evt. 3 tæer)."""
    U = U or F.union
    navn = 'Bagben' if pre == 'Bag' else 'Forben'
    F.del_(f'{navn}{S}', 'Krop', (x, hofte_y, z),
           U(F.ellipsoid((x, (hofte_y + knae_y) / 2, z), laar), F.sphere((x, hofte_y, z), laar[0] * .85)))
    py = pote[1] * 2
    F.del_(f'{pre}skinneben{S}', f'{navn}{S}', (x, knae_y, z), F.capsule((x, knae_y, z), (x, py, z), *sk_r))
    pl, ph, pw = pote
    form = U(F.sphere((x, py, z), sk_r[1]), F.rbox((x + pl * .45, ph, z), (pl, ph, pw), min(ph, pw) * .5))
    if klo:
        form = U(form, *[F.capsule((x + pl * 1.2, ph * .7, z + dz), (x + pl * 1.45 + .8, ph * .5, z + dz * 1.1), .7, .5)
                         for dz in (-pw * .55, 0, pw * .55)])
    F.del_(f'{pre}pote{S}', f'{pre}skinneben{S}', (x, py, z), form)
    return U(form, F.capsule((x, knae_y, z), (x, py, z), *sk_r))  # hele benet beskyttes (tynde skinneben)


# ---------------------------------------------------------------- KANIN
def rabbit():
    F = Figur(bounds=(-4, 28, 0, 27, -8, 8), scale=1.0); U = F.union
    F.del_('Krop', None, (10, 9, 0), U(F.ellipsoid((10, 7.6, 0), (8.0, 5.4, 5.4)), F.ellipsoid((5.5, 7.6, 0), (5.6, 6.0, 5.8))))
    F.del_('Hals', 'Krop', (16, 11, 0), F.capsule((15, 10.5, 0), (18.5, 13, 0), 3.8, 3.4))
    OREN = U(*[F.capsule((18.5, 16, s * 1.9), (16.2, 25, s * 2.6), 1.5, 1.2) for s in (-1, 1)])
    SNUDE = F.rbox((23.6, 12.6, 0), (1.9, 1.9, 2.4), 1.0)
    F.del_('Hoved', 'Hals', (18.5, 13, 0), U(F.rbox((20.2, 14, 0), (4.2, 3.9, 3.7), 2.0), SNUDE, OREN))
    F.del_('Kaebe', 'Hoved', (20, 11.6, 0), U(F.rbox((22.6, 10.7, 0), (2.2, .8, 1.8), .5), F.sphere((20.2, 11.4, 0), 1.6)))
    HALE = F.sphere((0.6, 10.5, 0), 2.6)
    F.del_('Hale1', 'Krop', (2.5, 10, 0), U(HALE, F.sphere((2.5, 10, 0), 1.6)))
    tynd = [OREN]
    for side, S in ((-1, 'V'), (1, 'H')):
        tynd.append(ben(F, side, S, 'For', 15.2, 7.5, 4.2, side * 2.7, (1.8, 2.6, 1.6), (1.25, 1.15), (1.4, .7, 1.2)))
        tynd.append(ben(F, side, S, 'Bag', 5.5, 8.5, 4.2, side * 3.6, (3.2, 3.6, 2.0), (1.4, 1.3), (2.8, .7, 1.3)))
    F.beskyt(U(*tynd))
    F.voxeliser(bloed=('Hals',), k=1.5)
    for kode, navn, hx in [(1, 'pels', '#9b7650'), (2, 'moerk', '#6e4f32'), (3, 'bug', '#efe4cc'), (4, 'top', '#b08a60'),
                           (5, 'oere', '#e39a9a'), (6, 'naese', '#d96f7a'), (7, 'mund', '#5a1620'), (8, 'tand', '#fff6e0'),
                           (10, 'pupil', '#120a08'), (11, 'bryn', '#4a3220')]:
        F.farve(kode, navn, hx)
    F.farve(9, 'oje', '#c8402a')
    F.koder = OJE_KODER
    F.mal(F.solid, 1)
    krop = F.er('Krop', 'Hals')
    F.mal((krop | F.er('Kaebe')) & (F.ny < -0.3), 3)
    F.mal(F.er('Kaebe'), 3)
    F.mal(F.er('Hoved') & (SNUDE <= 0.2) & (F.ny < 0.2), 3)
    F.mal((krop | F.er('Hoved')) & (F.ny > 0.75), 4)
    F.mal(F.er('Hale'), 3)
    F.mal(F.er('Forpote', 'Bagpote'), 3)
    st = blok_stoej(F, 3)
    F.mal(F.er('Krop') & (F.ny > 0.3 + 0.4 * st) & F.striber(3.0) & (F.PY > 10), 2)
    F.mal(F.er('Hoved') & (OREN <= 0) & (abs(F.PZ) < 2.4) & (F.nz * np.sign(F.PZ) < 0.3) & (F.PY > 17) & (F.PY < 24) & (F.nx > -0.2), 5)
    F.mal(F.er('Hoved') & (OREN <= 0) & (F.PY >= 24), 2)
    F.oje(21.2, 16.0, ['BBE', '.PE'])
    F.hul(25.2, 13.2, 6)
    F.mund(y=11.6, x_fra=22.5, x_til=24.5, mund=7, tand=8, tand_hver=9)
    return F.byg('Rabbit')


# ---------------------------------------------------------------- EGERN
def squirrel():
    F = Figur(bounds=(-9, 22, 0, 27, -7, 7), scale=1.0); U = F.union
    F.del_('Krop', None, (8, 7.5, 0), U(F.ellipsoid((8, 7.5, 0), (6.5, 4.6, 4.0)), F.ellipsoid((5, 7.2, 0), (4.2, 4.8, 4.3))))
    F.del_('Hals', 'Krop', (12.5, 9, 0), F.capsule((12, 8.6, 0), (14.5, 10.5, 0), 3.0, 2.8))
    OREN = U(*[F.capsule((15.2, 13.2, s * 1.9), (14.6, 16.4, s * 2.3), 1.1, .6) for s in (-1, 1)])
    SNUDE = F.rbox((19.2, 10.2, 0), (1.6, 1.6, 2.0), .9)
    F.del_('Hoved', 'Hals', (14.5, 10.5, 0), U(F.rbox((16.3, 11.3, 0), (3.6, 3.2, 3.2), 1.7), SNUDE, OREN))
    F.del_('Kaebe', 'Hoved', (16, 9.3, 0), U(F.rbox((18.3, 8.6, 0), (1.9, .7, 1.5), .4), F.sphere((16.2, 9.2, 0), 1.3)))
    # stor busket hale, der buer op over ryggen
    F.del_('Hale1', 'Krop', (2, 7.5, 0), F.capsule((2, 7.5, 0), (-3.5, 11.5, 0), 2.4, 3.6))
    F.del_('Hale2', 'Hale1', (-3.5, 11.5, 0), F.capsule((-3.5, 11.5, 0), (-3.8, 18.5, 0), 3.8, 4.2))
    F.del_('Hale3', 'Hale2', (-3.8, 18.5, 0), F.capsule((-3.8, 18.5, 0), (0.5, 23, 0), 4.2, 2.8))
    tynd = [OREN]
    for side, S in ((-1, 'V'), (1, 'H')):
        tynd.append(ben(F, side, S, 'For', 12.0, 6.0, 3.2, side * 2.2, (1.4, 1.9, 1.3), (1.0, .95), (1.2, .6, 1.0)))
        tynd.append(ben(F, side, S, 'Bag', 4.5, 7.0, 3.4, side * 3.0, (2.6, 3.0, 1.7), (1.1, 1.0), (2.2, .6, 1.1)))
    F.beskyt(U(*tynd))
    F.voxeliser(bloed=('Hals', 'Hale1'), k=1.5)
    for kode, navn, hx in [(1, 'pels', '#b4511f'), (2, 'moerk', '#7a3112'), (3, 'bug', '#f0dcb0'), (4, 'top', '#cc6a2c'),
                           (5, 'hale', '#a0461a'), (6, 'naese', '#3a2418'), (7, 'mund', '#5a1620'), (8, 'tand', '#fff6e0'),
                           (10, 'pupil', '#120a08'), (11, 'bryn', '#4a1e0a')]:
        F.farve(kode, navn, hx)
    F.farve(9, 'oje', '#2a1a10')
    F.koder = OJE_KODER
    F.mal(F.solid, 1)
    krop = F.er('Krop', 'Hals')
    F.mal((krop | F.er('Kaebe')) & (F.ny < -0.3), 3)
    F.mal(F.er('Kaebe'), 3)
    F.mal(F.er('Hoved') & (SNUDE <= 0.2) & (F.ny < 0.1), 3)
    F.mal((krop | F.er('Hoved')) & (F.ny > 0.75), 4)
    F.mal(F.er('Hale'), 5)
    st = blok_stoej(F, 5)
    F.mal(F.er('Hale') & (F.striber(3.0, 'y') ^ (st > .75)) & (abs(F.nz) < .7), 2)
    F.mal(F.er('Krop') & (abs(F.nz) > .6) & (F.PY > 7) & (F.PY < 9.2) & (F.PX > 3) & (F.PX < 12), 3)   # lys stribe på siden
    F.mal(F.er('Hoved') & (OREN <= 0) & (F.PY > 15.4), 2)
    F.oje(17.6, 12.8, ['BBE', '.PE'])
    F.hul(20.6, 10.6, 6, begge_sider=True)
    return F.byg('Squirrel')


# ---------------------------------------------------------------- RÆV
def fox():
    F = Figur(bounds=(-19, 32, 0, 27, -8, 8), scale=1.0); U = F.union
    F.del_('Krop', None, (10, 12, 0), U(F.ellipsoid((10, 12, 0), (10, 4.8, 4.2)), F.ellipsoid((15, 12.4, 0), (5, 5.2, 4.4))))
    F.del_('Hals', 'Krop', (18, 13.5, 0), F.capsule((17, 13, 0), (21, 15.5, 0), 3.4, 3.0))
    OREN = U(*[F.capsule((21.3, 18.5, s * 2.2), (20.6, 23.5, s * 2.8), 1.6, .5) for s in (-1, 1)])
    SNUDE = F.rbox((27.5, 14.8, 0), (3.2, 1.5, 1.6), .8, rotz=-6)
    F.del_('Hoved', 'Hals', (21, 15.5, 0), U(F.rbox((23, 16.5, 0), (3.6, 3.0, 3.4), 1.6), SNUDE, OREN))
    F.del_('Kaebe', 'Hoved', (23, 13.8, 0), U(F.rbox((26.8, 13.1, 0), (2.8, .7, 1.3), .4), F.sphere((23.2, 13.7, 0), 1.6)))
    F.del_('Hale1', 'Krop', (1.5, 12.5, 0), F.capsule((1.5, 12.5, 0), (-4.5, 10.5, 0), 2.0, 3.0))
    F.del_('Hale2', 'Hale1', (-4.5, 10.5, 0), F.capsule((-4.5, 10.5, 0), (-10.5, 9.0, 0), 3.0, 3.5))
    HALESPIDS = F.capsule((-10.5, 9.0, 0), (-16.5, 8.8, 0), 3.5, 1.6)
    F.del_('Hale3', 'Hale2', (-10.5, 9.0, 0), HALESPIDS)
    tynd = [OREN, SNUDE]
    for side, S in ((-1, 'V'), (1, 'H')):
        tynd.append(ben(F, side, S, 'For', 17.0, 10.5, 5.5, side * 2.6, (1.7, 3.2, 1.5), (1.15, 1.0), (1.5, .7, 1.2)))
        tynd.append(ben(F, side, S, 'Bag', 4.5, 11.5, 5.5, side * 2.9, (2.5, 4.0, 1.8), (1.2, 1.05), (1.6, .7, 1.25)))
    F.beskyt(U(*tynd))
    F.voxeliser(bloed=('Hals', 'Hale1'), k=1.5)
    for kode, navn, hx in [(1, 'pels', '#d2601a'), (2, 'moerk', '#9a3e0e'), (3, 'hvid', '#f4ecdc'), (4, 'top', '#e47a2e'),
                           (5, 'sok', '#2e211b'), (6, 'naese', '#1e1410'), (7, 'mund', '#5a1620'), (8, 'tand', '#fff6e0'),
                           (10, 'pupil', '#120a08'), (11, 'bryn', '#5a2208')]:
        F.farve(kode, navn, hx)
    F.farve(9, 'oje', '#ffc21f')
    F.koder = OJE_KODER
    F.mal(F.solid, 1)
    krop = F.er('Krop', 'Hals')
    F.mal((krop | F.er('Kaebe')) & (F.ny < -0.35), 3)
    F.mal(F.er('Kaebe'), 3)
    F.mal(F.er('Hoved') & (F.ny < -0.1) & (F.PX > 23), 3)                          # hvid kind og hage
    F.mal(F.er('Hoved') & (SNUDE <= 0.2) & (abs(F.nz) > .5) & (F.PY < 15.2), 3)
    F.mal((krop | F.er('Hoved')) & (F.ny > 0.75), 4)
    st = blok_stoej(F, 9)
    F.mal(F.er('Krop', 'Hale1', 'Hale2') & (F.ny > 0.25 + .5 * st) & (F.PY > 14.5), 2)    # mørkere ryg
    F.mal(F.er('Hale3') & (HALESPIDS <= 0) & (F.PX < -13.5), 3)                    # hvid halespids
    F.mal(F.er('Forskinneben', 'Forpote', 'Bagskinneben', 'Bagpote'), 5)          # sorte sokker
    F.mal(F.er('Hoved') & (OREN <= 0) & (F.PY > 21.2), 5)
    F.mal(F.er('Hoved') & (OREN <= 0) & (F.PY > 18.5) & (F.PY <= 21.2) & (F.nx > .4), 2)
    F.oje(25.0, 18.0, ['BBEP', '.EEP'])
    F.hul(30.6, 15.4, 6)
    F.mal(F.er('Hoved') & (SNUDE <= 0.2) & (F.PX > 30.1) & (F.PY > 14.8), 6)       # sort næsespids
    F.mund(y=13.9, x_fra=25.0, x_til=29.5, mund=7, tand=8, tand_hver=2)
    return F.byg('Fox')


# ---------------------------------------------------------------- ULV
def wolf():
    F = Figur(bounds=(-18, 34, 0, 30, -9, 9), scale=1.0); U = F.union
    F.del_('Krop', None, (11, 14, 0), U(F.ellipsoid((10, 13.8, 0), (10, 5.4, 4.8)), F.ellipsoid((16, 14.8, 0), (6, 6.6, 5.4))))
    F.del_('Hals', 'Krop', (19.5, 16, 0), F.capsule((18.5, 15.5, 0), (22.5, 18, 0), 4.4, 3.9))
    OREN = U(*[F.capsule((22.8, 21.6, s * 2.4), (22.0, 25.8, s * 2.8), 1.6, .5) for s in (-1, 1)])
    SNUDE = F.rbox((29.4, 16.8, 0), (3.4, 1.9, 2.0), .9, rotz=-4)
    BRYN = U(*[F.rbox((26.0, 20.6, s * 2.8), (2.0, .6, .8), .3, rotz=-18) for s in (-1, 1)])
    F.del_('Hoved', 'Hals', (22.5, 18, 0), U(F.rbox((24.6, 18.9, 0), (4.0, 3.4, 3.8), 1.7), SNUDE, OREN, BRYN))
    F.del_('Kaebe', 'Hoved', (24.5, 15.6, 0), U(F.rbox((28.6, 14.8, 0), (3.0, .8, 1.6), .4), F.sphere((24.8, 15.5, 0), 1.9)))
    F.del_('Hale1', 'Krop', (1.5, 15, 0), F.capsule((1.5, 15, 0), (-3.5, 12, 0), 2.2, 2.8))
    F.del_('Hale2', 'Hale1', (-3.5, 12, 0), F.capsule((-3.5, 12, 0), (-8.5, 9.0, 0), 2.8, 3.0))
    F.del_('Hale3', 'Hale2', (-8.5, 9.0, 0), F.capsule((-8.5, 9.0, 0), (-12.5, 6.5, 0), 3.0, 1.5))
    tynd = [OREN, SNUDE]
    for side, S in ((-1, 'V'), (1, 'H')):
        tynd.append(ben(F, side, S, 'For', 18.5, 12.5, 6.5, side * 3.1, (2.0, 3.6, 1.8), (1.4, 1.2), (1.8, .8, 1.4), klo=True))
        tynd.append(ben(F, side, S, 'Bag', 5.0, 13.5, 6.5, side * 3.4, (2.9, 4.4, 2.1), (1.45, 1.25), (1.9, .8, 1.45), klo=True))
    F.beskyt(U(*tynd))
    F.voxeliser(bloed=('Hals', 'Hale1'), k=1.8)
    for kode, navn, hx in [(1, 'pels', '#7b7f88'), (2, 'moerk', '#4a4d55'), (3, 'lys', '#d9d8d2'), (4, 'top', '#959aa3'),
                           (5, 'klo', '#3a3634'), (6, 'naese', '#1a1616'), (7, 'mund', '#5a1620'), (8, 'tand', '#fff6e0'),
                           (10, 'pupil', '#120a08'), (11, 'bryn', '#2c2d33')]:
        F.farve(kode, navn, hx)
    F.farve(9, 'oje', '#ffcf1f')
    F.koder = OJE_KODER
    F.mal(F.solid, 1)
    krop = F.er('Krop', 'Hals')
    F.mal((krop | F.er('Kaebe')) & (F.ny < -0.3), 3)
    F.mal(F.er('Kaebe'), 3)
    F.mal(F.er('Hoved') & (F.ny < -0.1) & (F.PX > 25), 3)
    F.mal(F.er('Hoved') & (SNUDE <= 0.2) & (abs(F.nz) > .5) & (F.PY < 17), 3)
    F.mal((krop | F.er('Hoved')) & (F.ny > 0.75), 4)
    st = blok_stoej(F, 11)
    F.mal(F.er('Krop', 'Hals', 'Hale') & (F.ny > 0.2 + .5 * st) & (F.PY > 16.5), 2)        # mørk saddel
    F.mal(F.er('Hale3') & (F.PX < -10.5), 2)
    F.mal(F.er('Hoved') & (OREN <= 0) & (F.PY > 24), 2)
    F.mal((BRYN <= 0) & ~(SNUDE <= 0), 11)
    F.mal(F.er('Forpote', 'Bagpote') & (F.PX > np.where(F.PX > 12, 18.5 + 2.4, 5.0 + 2.5)), 5)
    F.oje(26.4, 20.0, ['BBEP', '.EEP'])
    F.hul(32.6, 17.6, 6)
    F.mal(F.er('Hoved') & (SNUDE <= 0.2) & (F.PX > 32.2) & (F.PY > 17), 6)
    F.mund(y=15.8, x_fra=26.5, x_til=31.8, mund=7, tand=8, tand_hver=2)
    return F.byg('Wolf')


# ---------------------------------------------------------------- BJØRN
def bear():
    F = Figur(bounds=(-6, 40, 0, 30, -11, 11), scale=1.0); U = F.union
    F.del_('Krop', None, (15, 15, 0), U(F.ellipsoid((14, 13, 0), (12.5, 7.0, 7.2)), F.ellipsoid((20, 15, 0), (7, 8.0, 7.4))))   # pukkel over skuldrene
    F.del_('Hals', 'Krop', (25, 17, 0), F.capsule((24, 16.5, 0), (28.5, 17.5, 0), 5.6, 5.0))
    OREN = U(*[F.sphere((29.2, 23.0, s * 3.8), 1.8) for s in (-1, 1)])
    SNUDE = F.rbox((35.6, 16.4, 0), (2.8, 2.3, 2.6), 1.1)
    BRYN = U(*[F.rbox((32.0, 21.0, s * 3.3), (2.2, .7, .9), .3, rotz=-16) for s in (-1, 1)])
    F.del_('Hoved', 'Hals', (28.5, 17.5, 0), U(F.rbox((30.8, 18.8, 0), (5.2, 4.8, 5.0), 2.4), SNUDE, OREN, BRYN))
    F.del_('Kaebe', 'Hoved', (30.5, 15.0, 0), U(F.rbox((34.5, 14.1, 0), (2.8, 1.0, 2.1), .5), F.sphere((30.8, 14.9, 0), 2.2)))
    F.del_('Hale1', 'Krop', (2.5, 15.5, 0), U(F.sphere((1.6, 15.8, 0), 2.0), F.sphere((2.8, 15.5, 0), 1.6)))
    tynd = [OREN]
    for side, S in ((-1, 'V'), (1, 'H')):
        tynd.append(ben(F, side, S, 'For', 23.0, 13.0, 6.5, side * 4.6, (3.4, 4.2, 2.8), (2.4, 2.2), (2.6, 1.1, 2.2), klo=True))
        tynd.append(ben(F, side, S, 'Bag', 6.5, 13.5, 6.5, side * 4.8, (4.2, 5.0, 3.0), (2.5, 2.3), (2.8, 1.1, 2.3), klo=True))
    F.beskyt(U(*tynd))
    F.voxeliser(bloed=('Hals',), k=2.0)
    for kode, navn, hx in [(1, 'pels', '#6b4224'), (2, 'moerk', '#46290f'), (3, 'snude', '#b78655'), (4, 'top', '#7f5130'),
                           (5, 'klo', '#d8d0c0'), (6, 'naese', '#1a1210'), (7, 'mund', '#5a1620'), (8, 'tand', '#fff6e0'),
                           (10, 'pupil', '#120a08'), (11, 'bryn', '#2a170a'), (12, 'oereinde', '#9a6a44')]:
        F.farve(kode, navn, hx)
    F.farve(9, 'oje', '#ffb81f')
    F.koder = OJE_KODER
    F.mal(F.solid, 1)
    krop = F.er('Krop', 'Hals')
    F.mal((krop | F.er('Hoved')) & (F.ny > 0.75), 4)
    st = blok_stoej(F, 13)
    F.mal(F.er('Krop', 'Hals') & (F.ny < -0.2 + .3 * st), 2)
    F.mal(F.er('Forben', 'Forskinneben', 'Forpote', 'Bagben', 'Bagskinneben', 'Bagpote') & (F.ny < .6), 2)
    F.mal(F.er('Hoved') & (SNUDE <= 0.25), 3)
    F.mal(F.er('Kaebe'), 3)
    F.mal(F.er('Hoved') & (OREN <= 0) & (F.nx > .3), 12)
    F.mal((BRYN <= 0) & ~(SNUDE <= 0), 11)
    F.mal(F.er('Forpote', 'Bagpote') & (F.PX > np.where(F.PX > 15, 23 + 3.4, 6.5 + 3.6)), 5)
    F.oje(32.6, 20.2, ['BBEP', '.EEP'])
    F.mal(F.er('Hoved') & (SNUDE <= 0.2) & (F.PX > 37.4) & (F.PY > 16.5), 6)
    F.mund(y=15.0, x_fra=32.5, x_til=37.2, mund=7, tand=8, tand_hver=2)
    return F.byg('Bear')


DYR = {'Rabbit': rabbit, 'Squirrel': squirrel, 'Fox': fox, 'Wolf': wolf, 'Bear': bear}

if __name__ == '__main__':
    ud = sys.argv[1] if len(sys.argv) > 1 else 'ud'
    valg = sys.argv[2] if len(sys.argv) > 2 else 'alle'
    for navn in (DYR if valg == 'alle' else [valg]):
        m = DYR[navn]()
        m['vox'] = VOX[navn]
        eksporter(m, os.path.join(ud, navn), navn.lower())
        s = m['size']
        print(f"{navn:9s} voxels {m['voxels']:6d}  størrelse {s}  = {s[0]*VOX[navn]:.1f} x {s[1]*VOX[navn]:.1f} x {s[2]*VOX[navn]:.1f} studs  trekanter {m['tris']}")
