"""Velociraptor – starter-dino (M1). Lavet med skillen stud-voxel-figurer ud fra skabelonen eksempel_ceratosaurus.py.
Ejernes valg 10. dec.: SØD som baby (store øjne, ingen brynkam), oliven-grøn med mørke striber og lys bug.
Fra Teen og op får den et vildere ansigt (lille øje under brynkam) – Teen kommer først i M3.
Kør:  python3 velociraptor.py <ud-mappe> [stadie]      stadie = baby (standard) | teen | mega | titan | alle
Velociraptor-træk: lang lav snude, lang stiv hale, lange slanke ben, seglklo på foden, fjer på armene.
Samme 18 led-navne som skabelonen, så animationer og tjek.py virker."""
import sys, os
HER = os.path.dirname(os.path.abspath(__file__))
for sti in (os.path.join(HER, '..', '..', 'skills', 'stud-voxel-figurer', 'scripts'), os.environ.get('VOXLIB', '')):
    if sti and os.path.exists(os.path.join(sti, 'voxlib.py')): sys.path.insert(0, sti)
from voxlib import Figur, eksporter

STADIER = {  # skala = voxels pr. design-enhed, hoved = hovedets størrelse, klo = seglklo/fjer-længde
    'baby':  dict(skala=0.9,  hoved=1.45,  klo=0.6,  fjer=0.5, plader=0, laarstriber=False, neon=False, soed=True),
    'teen':  dict(skala=1.05, hoved=1.12, klo=0.8,  fjer=0.8, plader=0, laarstriber=True,  neon=False, soed=False),
    'mega':  dict(skala=1.35, hoved=1.0,  klo=1.0,  fjer=1.0, plader=3, laarstriber=True,  neon=False, soed=False),
    'titan': dict(skala=1.6,  hoved=1.0,  klo=1.2,  fjer=1.2, plader=2, laarstriber=True,  neon=True,  soed=False),
}

def byg(stadie='baby'):
    st = STADIER[stadie]
    F = Figur(bounds=(-30, 58, 0, 44, -12, 13), scale=st['skala'])
    U = F.union
    hk, HP = st['hoved'], (36.0, 29.0)          # hovedet skaleres om sit led
    P = lambda x, y, z=0.0: (HP[0] + (x - HP[0]) * hk, HP[1] + (y - HP[1]) * hk, z * hk)
    R = lambda r: r * hk

    # ---------- 1. FORMER (barnet starter INDE i forælderen med rund ende ved pivot) ----------
    F.del_('Krop', None, (19, 21, 0), F.ellipsoid((19, 22, 0), (11.0, 7.0, 5.9)))                      # slank, vandret krop
    F.del_('Hals', 'Krop', (28.5, 24.0, 0), F.capsule((28.5, 24.0, 0), (35.0, 28.8, 0), 3.4, 2.8))        # slank S-hals
    FJERKAM = F.rbox(P(39.5, 34.2), (R(2.2), R(.5 + .5 * st['fjer']), R(.6)), R(.25), rotz=8)            # lille fjerkam på issen
    BRYN = U(F.rbox(P(42.0, 33.4, -2.5), (R(2.1), R(.6), R(.7)), R(.25), rotz=-15),
             F.rbox(P(42.0, 33.4, 2.5), (R(2.1), R(.6), R(.7)), R(.25), rotz=-15))
    hoved = [F.rbox(P(40.6, 31.4), (R(4.6), R(2.9), R(3.0)), R(1.3)),                                   # kranie
             F.rbox(P(47.4, 30.6), (R(4.4), R(1.8), R(2.1)), R(.8), rotz=3),                             # lang, lav snude (let opadbøjet)
             F.sphere(P(36.4, 29.5), R(3.0)),                                                            # led-kappe
             FJERKAM]
    if not st['soed']: hoved.append(BRYN)
    F.del_('Hoved', 'Hals', (36, 29, 0), U(*hoved))
    F.del_('Kaebe', 'Hoved', (38, 28.4, 0), U(F.rbox(P(44.6, 27.9), (R(7.0), R(.95), R(2.0)), R(.6), rotz=2), F.sphere(P(38.2, 28.1), R(1.8))))
    # lang, stiv hale der peger lige bagud
    F.del_('Hale1', 'Krop', (9, 22.6, 0), F.capsule((9, 22.6, 0), (1, 22.6, 0), 4.6, 3.4))
    F.del_('Hale2', 'Hale1', (1, 22.6, 0), F.capsule((1, 22.6, 0), (-7.5, 22.9, 0), 3.4, 2.3))
    F.del_('Hale3', 'Hale2', (-7.5, 22.9, 0), F.capsule((-7.5, 22.9, 0), (-16.5, 23.3, 0), 2.3, 1.5))
    HALESPIDS = F.capsule((-16.5, 23.3, 0), (-26.5, 23.9, 0), 1.7, 1.0)
    F.del_('Hale4', 'Hale3', (-16.5, 23.3, 0), HALESPIDS)
    TYNDT = []; SEGL = None; ARMFJER = None
    for side, S in ((-1, 'V'), (1, 'H')):
        z = side * 4.6
        # lår som kapsel med rund top om hoften (holder leddet lukket, når benet svinger)
        F.del_(f'Laar{S}', 'Krop', (19, 20, z), U(F.capsule((19, 19.6, z), (20.6, 12.4, z), 3.3, 2.5), F.sphere((19, 19.8, z), 3.3)))
        F.del_(f'Skinneben{S}', f'Laar{S}', (20.6, 12.0, z), F.capsule((20.6, 12.0, z), (17.8, 4.4, z), 1.9, 1.5))
        segl = F.capsule((20.4, 2.0, z), (21.0 + 1.6 * st['klo'], 2.0 + 2.6 * st['klo'], z), .75, .3)        # seglkloen, løftet
        fod = U(F.capsule((17.8, 4.4, z), (19.0, 1.5, z), 1.5, 1.35), F.rbox((20.2, 1.2, z), (3.0, 1.2, 1.8), .55),
                *[F.capsule((21.4, 1.2, z + dz), (24.6, 1.0, z + dz * 1.2), .85, .6) for dz in (-1.2, 1.2)], segl)   # 2 tæer + seglklo
        F.del_(f'Fod{S}', f'Skinneben{S}', (17.8, 4.4, z), fod)
        oa = F.capsule((27.0, 19.4, side * 3.0), (29.6, 15.8, side * 4.6), 1.45, 1.2)                             # starter inde i kroppen
        fjer = F.rbox((31.2, 15.0, side * 5.1), (2.4, .9 + .9 * st['fjer'], .45), .3, rotz=-20)                       # fjer-flap under armen
        ua = U(F.capsule((29.6, 15.8, side * 4.6), (32.4, 16.4, side * 4.8), 1.15, .95),
               F.capsule((32.4, 16.4, side * 4.4), (34.0, 15.2, side * 4.2), .55, .4), F.capsule((32.4, 16.4, side * 5.2), (34.0, 15.2, side * 5.5), .55, .4),
               fjer)
        F.del_(f'Overarm{S}', 'Krop', (27.0, 19.4, side * 3.0), oa)
        F.del_(f'Underarm{S}', f'Overarm{S}', (29.6, 15.8, side * 4.6), ua)
        TYNDT += [fod, oa, ua]
        SEGL = segl if SEGL is None else U(SEGL, segl)
        ARMFJER = fjer if ARMFJER is None else U(ARMFJER, fjer)
    F.beskyt(U(FJERKAM, HALESPIDS, *TYNDT))   # tynde ting (og halespidsen) overlever oprydningen

    # ---------- 2. VOXELS ----------
    F.voxeliser(bloed=('Hals', 'Hale1'), k=2.0)

    # ---------- 3. FARVER (oliven-grøn) ----------
    for kode, navn, hx in [(1, 'oliven', '#4f8a26'), (2, 'striber', '#2c4f15'), (3, 'bug', '#e6d6a0'), (4, 'top', '#62a52f'),
                           (5, 'fjer', '#e08a2c'), (6, 'klo', '#4a3a33'), (7, 'mund', '#5a1620'), (8, 'tand', '#fff3d6'),
                           (10, 'pupil', '#120a08'), (11, 'bryn', '#1e3510'), (12, 'glimt', '#ffffff')]:
        F.farve(kode, navn, hx)
    F.farve(9, 'oje', '#ffd23a', neon=st['neon'])
    F.koder = {'E': 9, 'P': 10, 'B': 11, 'W': 12}
    F.mal(F.solid, 1)
    krop = F.er('Krop', 'Hals', 'Hale')
    F.mal((krop | F.er('Kaebe')) & (F.ny < -0.28), 3)
    F.mal((krop | F.er('Hoved')) & (F.ny > 0.8), 4)
    stribedele = krop | F.er('Hoved') | (F.er('Laar') if st['laarstriber'] else False)
    F.mal(stribedele & F.striber(4.0) & (F.ny > 0.1 + 0.4 * F.stoej()) & (F.V != 3), 2)
    F.mal((FJERKAM <= 0.3) & (F.PY > P(0, 33.6)[1]), 5)
    F.mal(F.er('Underarm') & (ARMFJER <= 0.2), 2)                     # fjer under armen (mørkegrønne)
    if not st['soed']: F.mal((BRYN <= 0) & (FJERKAM > 0.3), 11)
    F.mal(F.er('Fod') & (F.PX > 23.6), 6)                                 # tåspidser
    F.mal(F.er('Fod') & (SEGL <= 0.2) & (F.PY > 2.0 + 1.5 * st['klo']), 6)  # seglkloens spids
    F.mal(F.er('Underarm') & (F.PX > 33.4) & (ARMFJER > 0.2), 6)         # fingerspidser
    mundzone = (F.PX > P(39.5, 0)[0]) & (abs(F.PZ) < R(2.2))
    F.mal(F.er('Hoved') & (F.ny < -0.5) & mundzone & (F.PX < P(50.3, 0)[0]), 7)        # gane (skjult under kæben)
    F.mal(F.er('Kaebe') & (F.PY > P(0, 28.1)[1]) & (abs(F.PZ) < R(1.4)) & (F.PX < P(50.3, 0)[0]), 7)   # tunge: kun kæbens skjulte top

    # ---------- 4. PIXEL-DETALJER (voxel-enheder) ----------
    mx = P(50.2, 28.9)
    F.mund(y=mx[1], x_fra=P(40.0, 0)[0], x_til=mx[0], mund=7, tand=8, tand_hver=3 if st['soed'] else 2, front_fra=None if st['soed'] else P(50.0, 0)[0])
    if st['soed']:
        ex = P(43.4, 33.0); F.oje(ex[0], ex[1], ['WPPP', 'PPPP', 'PPPP', 'PPPP'] if st['skala'] >= 0.9 else ['WPP', 'PPP', 'PPP'], saenk=False)   # sød: stort sort øje + hvidt glimt
    else:
        oje = ['BEPEE', '.EPEE'] if st['skala'] < 1.3 else ['BBEPEE', 'BEEPEE', '.EEPEE']
        ex = P(43.6, 32.6); F.oje(ex[0], ex[1], oje)
    nb = P(50.6, 31.6); F.hul(nb[0], nb[1], 7)
    if st['plader']: F.rygkam(-18, 30, hver=st['plader'], kode=5)

    navn = 'Velociraptor' + ('' if stadie == 'baby' else f' ({stadie})')
    return F.byg(navn)

if __name__ == '__main__':
    ud = sys.argv[1] if len(sys.argv) > 1 else 'ud_velociraptor'
    stadie = sys.argv[2] if len(sys.argv) > 2 else 'baby'
    for s in (['baby', 'teen', 'mega', 'titan'] if stadie == 'alle' else [stadie]):
        model = byg(s)
        mappe = os.path.join(ud, s) if stadie == 'alle' else ud
        eksporter(model, mappe, 'velociraptor' + ('' if s == 'baby' else '_' + s))
        print(f"{s:6s} voxels {model['voxels']:6d}  størrelse {model['size']}  trekanter {model['tris']:6d}  -> {mappe}/")
