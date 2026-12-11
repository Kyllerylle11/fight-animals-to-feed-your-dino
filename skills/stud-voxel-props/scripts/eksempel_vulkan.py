"""Vulkanen i baggrunden af Wildwood Forest (ejernes ønske 10. dec.: lav vulkanen om med skillen).
Stor baggrunds-prop: bygget af blokke på 4 studs (Figur(..., scale=1/4)) – studs er stadig 1 stud, men der er langt
færre Parts. Kegle med uregelmæssig kant (formen, ikke farven), krater med lava, to lavastrømme ned ad forsiden (-z,
mod dalen). Rolige farver: lys top, grundfarve, mørk bund. Lava er lysende (gloed).
Kør:  python3 til_parts.py eksempel_vulkan.py Forest byg_vulkan.luau"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from voxlib import Figur
from proplib import voks, farver, gloed, zoner, statisk

BLOK = 4
H, R0, RT, RC = 152, 100, 20, 15        # højde, radius ved bunden, radius ved toppen, kraterets radius
STEN = ('#4e3f38', '#64534a', '#372c27')

def vulkan():
    F = Figur((-R0 - 12, R0 + 12, -BLOK * 3, H + 8, -R0 - 12, R0 + 12), scale=1 / BLOK)
    r = np.sqrt(F.PX ** 2 + F.PZ ** 2); th = np.arctan2(F.PZ, F.PX)
    kant = 1 + 0.07 * np.sin(3 * th + 1.0) + 0.04 * np.sin(7 * th + 2.0)          # uregelmæssig form
    R = (R0 - (R0 - RT) * np.clip(F.PY / H, 0, 1)) * kant
    kegle = np.maximum.reduce([r - R, F.PY - H, -F.PY])
    krater = np.maximum(r - RC, H - 16 - F.PY)                                     # hul i toppen
    F.del_('Vulkan', None, (0, 0, 0), np.maximum(kegle, -krater))
    lava_pool = np.maximum.reduce([r - RC, F.PY - (H - 10), (H - 18) - F.PY])      # lava i bunden af krateret
    F.del_('Krater', 'Vulkan', (0, 0, 0), lava_pool)
    voks(F, oprydning=False)
    k = farver(F, sten=STEN)
    lava, lys = gloed(F, 'lava', '#ff6a1a'), gloed(F, 'lava_lys', '#ffb02e')
    zoner(F, F.er('Vulkan'), *k['sten'], top=0.5, bund=-0.3)
    F.mal(F.er('Krater'), lys)
    # to lavastrømme ned ad forsiden (mod dalen, -z), bølgende, fra kraterkanten til ca. 40 % af højden
    for midt, faser in ((-math.pi / 2 - 0.22, 0.0), (-math.pi / 2 + 0.3, 1.7)):
        bue = midt + 0.12 * np.sin(F.PY / 18 + faser)
        bredde = 6.0 / np.maximum(r, 1)                                               # ca. 6 studs bred strøm
        strom = F.er('Vulkan') & (np.abs(th - bue) < bredde) & (F.PY > H * 0.4) & (F.ny > -0.2)
        F.mal(strom, lava)
    return statisk(F, 'Vulkan', 'Volcano')

PROPS = dict(vulkan=vulkan)
