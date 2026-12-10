"""Kød-drop (stud-voxel): tegneserie-kølle med rødt kød, hvide fedtstriber og en knogle med knopper.
Kør:  python3 koed.py <ud-mappe>      -> koed.glb, koed.json, koed.html, led.json
Sjældenheden (almindelig, sjælden, episk, legendarisk, secret) vises med glød/effekter, ikke med en ny model."""
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voxlib import Figur, eksporter


def byg(skala=1.6):
    F = Figur(bounds=(-13, 8, 0, 10, -5, 5), scale=skala)
    U = F.union
    KOED = U(F.ellipsoid((2.0, 4.6, 0), (5.2, 3.9, 3.9)),            # kølle-kød (tykkest forrest)
             F.ellipsoid((-1.6, 4.4, 0), (3.2, 2.9, 2.9)))
    BEN = U(F.capsule((-2.5, 4.4, 0), (-9.6, 4.8, 0), 1.15, 1.1),     # knogle stikker ud bagpå
            F.sphere((-10.3, 4.9, -1.15), 1.55), F.sphere((-10.3, 4.9, 1.15), 1.55))
    F.del_('Koed', None, (0, 4.4, 0), KOED)
    F.del_('Ben', 'Koed', (-2.5, 4.4, 0), BEN)
    F.beskyt(BEN)
    F.voxeliser(oprydning=True)

    for kode, navn, hx in [(1, 'koed', '#9a2620'), (2, 'koedmork', '#5c1510'), (3, 'koedlys', '#c23a2a'),
                           (4, 'fedt', '#f6e2d2'), (5, 'ben', '#f2ead8'), (6, 'benskygge', '#cfc3a6')]:
        F.farve(kode, navn, hx)
    F.mal(F.solid, 1)
    koed, ben = F.er('Koed'), F.er('Ben')
    F.mal(koed & (F.ny > 0.55), 3)                                    # lys top
    F.mal(koed & (F.ny < -0.45), 2)                                   # mørk underside
    # fedtstriber: bølgede bånd på tværs af køllen
    boelge = np.sin(F.PX * 1.15 + np.sin(F.PY * 1.6) * 1.2 + F.PZ * 0.35)
    F.mal(koed & (boelge > 0.9) & (F.ny > -0.3), 4)
    F.mal(ben, 5)
    F.mal(ben & (F.ny < -0.35), 6)
    return F.byg('Kød')


if __name__ == '__main__':
    ud = sys.argv[1] if len(sys.argv) > 1 else 'ud_koed'
    m = byg()
    eksporter(m, ud, 'koed')
    print(f"kød  voxels {m['voxels']}  størrelse {m['size']}  trekanter {m['tris']}  -> {ud}/")
