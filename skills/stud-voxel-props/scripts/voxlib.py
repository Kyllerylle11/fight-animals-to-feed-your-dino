"""voxlib – byg stud-voxel-figurer (stil A: 1 voxel = 1 stud) til Roblox.

Arbejdsgang:  bløde grundformer (SDF) i DESIGN-enheder  ->  voxels (skala = voxels pr. design-enhed)
              -> oprydning  -> farver efter flade-retning  -> pixel-detaljer i VOXEL-enheder
              -> dele (led) med skjult fyld  -> greedy mesh pr. del pr. farve, UV = voxel-koordinater
              -> model.json + .glb (hierarki med led) + led.json + 3D-viser (.html)

Akser: x = frem (hovedet mod +x), y = op, z = bredde (venstre = -z). Figuren står på y = 0.
Kræver: numpy, scipy, trimesh, pillow.
"""
import json, math, os, base64
import numpy as np
from scipy.ndimage import binary_erosion, binary_opening, binary_closing, generate_binary_structure

ST = generate_binary_structure(3, 1)
HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, '..', 'assets')


class Figur:
    def __init__(self, bounds, scale=1.0):
        """bounds = (x0, x1, y0, y1, z0, z1) i design-enheder. scale = voxels pr. design-enhed
        (1.0 = som Ceratosaurus v1; 1.2 = lidt flere voxels; 1.5 = markant flere)."""
        x0, x1, y0, y1, z0, z1 = bounds
        self.s = scale
        self.i0 = np.array([math.floor(x0 * scale), math.floor(y0 * scale), math.floor(z0 * scale)])
        i1 = np.array([math.ceil(x1 * scale), math.ceil(y1 * scale), math.ceil(z1 * scale)])
        ix, iy, iz = [np.arange(a, b) for a, b in zip(self.i0, i1)]
        # voxel-centre i design-enheder
        self.PX, self.PY, self.PZ = np.meshgrid((ix + .5) / scale, (iy + .5) / scale, (iz + .5) / scale, indexing='ij')
        self.shape = self.PX.shape
        self.seg = []          # dele: dict(name, parent, pivot, sdf)
        self.protect = None    # tynde ting, som oprydningen ikke må fjerne
        self.V = None

    # ---------------- grundformer (SDF, negativ = inde) ----------------
    def ellipsoid(self, c, r):
        P = self
        return (np.sqrt(((P.PX - c[0]) / r[0]) ** 2 + ((P.PY - c[1]) / r[1]) ** 2 + ((P.PZ - c[2]) / r[2]) ** 2) - 1) * min(r)
    def sphere(self, c, r):
        return np.sqrt((self.PX - c[0]) ** 2 + (self.PY - c[1]) ** 2 + (self.PZ - c[2]) ** 2) - r
    def capsule(self, a, b, ra, rb=None):
        """Kapsel fra a til b med radius ra -> rb (aftagende = hale, ben, horn)."""
        rb = ra if rb is None else rb
        a = np.array(a, float); b = np.array(b, float); ba = b - a
        pa = np.stack([self.PX - a[0], self.PY - a[1], self.PZ - a[2]], -1)
        h = np.clip((pa @ ba) / (ba @ ba), 0, 1)
        return np.linalg.norm(pa - h[..., None] * ba, axis=-1) - (ra + (rb - ra) * h)
    def rbox(self, c, half, rnd, rotz=0.0):
        """Afrundet kasse (hoved, snude, kæbe, fod). rotz = hældning i grader (negativ = ned mod snuden)."""
        x = self.PX - c[0]; y = self.PY - c[1]; z = self.PZ - c[2]
        if rotz:
            cr, sr = math.cos(math.radians(rotz)), math.sin(math.radians(rotz)); x, y = x * cr + y * sr, -x * sr + y * cr
        q = np.stack([np.abs(x) - half[0] + rnd, np.abs(y) - half[1] + rnd, np.abs(z) - half[2] + rnd], -1)
        return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - rnd
    @staticmethod
    def union(*sdfs): return np.minimum.reduce(list(sdfs))
    @staticmethod
    def smin(a, b, k):
        """Blød sammensmeltning (organiske overgange). Brug KUN mellem krop/hals/hale, aldrig på lemmer."""
        h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)

    # ---------------- dele / led ----------------
    def del_(self, name, parent, pivot, sdf):
        """Én stiv del. pivot = leddets omdrejningspunkt (design-enheder). Barn-delens form SKAL starte
        inde i forælderen og have en rund ende ved pivot (kugle/kapsel) = led-kappe."""
        self.seg.append(dict(name=name, parent=parent, pivot=tuple(pivot), sdf=sdf))
    def beskyt(self, sdf):
        """Tynde detaljer (horn, fingre, tæer, pigge) der ellers fjernes af oprydningen."""
        m = sdf <= 0
        self.protect = m if self.protect is None else (self.protect | m)

    # ---------------- voxelisering ----------------
    def voxeliser(self, bloed=(), k=2.0, oprydning=True):
        """bloed = navne på dele, der smeltes blødt sammen med den første del (typisk 'Hals','Hale1')."""
        names = [s['name'] for s in self.seg]
        D = np.stack([s['sdf'] for s in self.seg], 0)
        self.names, self.D = names, D
        union = D.min(0)
        if bloed:
            soft = self.seg[0]['sdf']
            for n in bloed: soft = self.smin(soft, self.seg[names.index(n)]['sdf'], k)
            union = np.minimum(union, soft)
        solid = union <= 0
        if oprydning:
            solid = binary_opening(binary_closing(solid, ST), ST)
            if self.protect is not None: solid |= self.protect
        self.union, self.solid = union, solid
        self.owner = np.argmin(D, 0)
        gx, gy, gz = np.gradient(union)
        n = np.sqrt(gx ** 2 + gy ** 2 + gz ** 2) + 1e-6
        self.nx, self.ny, self.nz = gx / n, gy / n, gz / n
        self.V = np.zeros(self.shape, np.int16)
        self.pal = {}
        return self

    # ---------------- farver ----------------
    def farve(self, kode, navn, hexfarve, neon=False):
        """neon=True: lyser (øjne på Titan, magi) og får ingen studs."""
        self.pal[kode] = (navn, hexfarve, neon)
    def er(self, *dele):
        """Maske: voxels der ejes af de nævnte dele (navne eller præfiks, fx 'Hale' rammer Hale1..4)."""
        idx = [i for i, n in enumerate(self.names) if any(n == d or n.startswith(d) for d in dele)]
        return np.isin(self.owner, idx)
    def mal(self, maske, kode):
        self.V[self.solid & maske] = kode
    def stoej(self, seed=7):
        return np.random.default_rng(seed).random(self.shape)
    def striber(self, bredde=4.0, akse='x'):
        """Tværstriber: sand på hver anden 'bredde' design-enheder."""
        P = {'x': self.PX, 'y': self.PY, 'z': self.PZ}[akse]
        return (np.floor((P + 1000) / bredde) % 2) == 0

    # ---------------- pixel-detaljer (voxel-enheder) ----------------
    def gi(self, x, y, z=0.0):
        """design-koordinat -> voxel-indeks i gitteret."""
        return (int(math.floor(x * self.s)) - self.i0[0], int(math.floor(y * self.s)) - self.i0[1], int(math.floor(z * self.s)) - self.i0[2])
    def _sz(self, xi, yi, side):
        c = np.nonzero(self.V[xi, yi, :])[0]
        return None if len(c) == 0 else (c.min() if side < 0 else c.max())
    def oje(self, x, y, moenster, saenk=True):
        """Øje på begge sider. (x,y) = design-anker (øjets forreste-øverste hjørne). moenster = liste af
        rækker (øverst først), hvert tegn = farvekode-bogstav fra 'koder' eller '.' (spring over), fx
        ['BEEP', 'EEPE']. Øjet sænkes 1 voxel (skygge under brynet = sur)."""
        for side in (-1, 1):
            xi0, yi0, _ = self.gi(x, y)
            for r, row in enumerate(moenster):
                for c, ch in enumerate(row):
                    if ch == '.': continue
                    xi, yi = xi0 - c, yi0 - r
                    zi = self._sz(xi, yi, side)
                    if zi is None: continue
                    kode = self.koder[ch]
                    if saenk:
                        self.V[xi, yi, zi] = 0; self.V[xi, yi, zi - side] = kode
                        self.owner[xi, yi, zi - side] = self.owner[xi, yi, zi]
                    else:
                        self.V[xi, yi, zi] = kode
    def mund(self, y, x_fra, x_til, mund, tand, tand_hver=2, raekker=1, front_fra=None):
        """Mund som 1 voxel fordybning langs siden (+ evt. forenden). Tænder hver 'tand_hver' voxel i øverste række."""
        for r in range(raekker):
            yi = self.gi(0, y)[1] - r
            for xi in range(self.gi(x_fra, 0)[0], self.gi(x_til, 0)[0] + 1):
                for side in (-1, 1):
                    zi = self._sz(xi, yi, side)
                    if zi is None: continue
                    self.V[xi, yi, zi] = tand if (r == 0 and (xi % tand_hver) == 1) else 0
                    if self.V[xi, yi, zi - side] != 0: self.V[xi, yi, zi - side] = mund
            if front_fra is not None:
                for zi in range(self.shape[2]):
                    c = np.nonzero(self.V[:, yi, zi])[0]
                    if len(c) and c.max() >= self.gi(front_fra, 0)[0]:
                        f = c.max(); self.V[f, yi, zi] = tand if (r == 0 and zi % 2 == 0) else 0
                        if self.V[f, yi, zi] == 0 and self.V[f - 1, yi, zi] != 0: self.V[f - 1, yi, zi] = mund
    def hul(self, x, y, kode, begge_sider=True):
        """1-voxel hul (næsebor) med mørk bund."""
        for side in ((-1, 1) if begge_sider else (1,)):
            xi, yi, _ = self.gi(x, y); zi = self._sz(xi, yi, side)
            if zi is not None: self.V[xi, yi, zi] = 0; self.V[xi, yi, zi - side] = kode
    def rygkam(self, x_fra, x_til, hver, kode):
        """Små knopper/plader langs rygraden (hver 'hver' voxel)."""
        zc = self.gi(0, 0, 0)[2]
        for xi in range(self.gi(x_fra, 0)[0], self.gi(x_til, 0)[0], hver):
            c = np.nonzero(self.V[xi, :, zc])[0]
            if len(c) and c.max() + 1 < self.shape[1]:
                self.V[xi, c.max() + 1, zc] = kode; self.owner[xi, c.max() + 1, zc] = self.owner[xi, c.max(), zc]

    # ---------------- mesh ----------------
    @staticmethod
    def greedy(vox):
        """Greedy meshing pr. farve. Flader kun hvor naboen er tom. Returnerer {farve: [(hjørner, normal, uv-akser)]}."""
        out = {}; dims = vox.shape
        for axis in range(3):
            ua, va = [a for a in range(3) if a != axis]
            for sign in (1, -1):
                sl = [slice(None)] * 3
                nb = np.zeros_like(vox)
                if sign > 0:
                    src = [slice(None)] * 3; src[axis] = slice(1, None); dst = [slice(None)] * 3; dst[axis] = slice(0, -1)
                else:
                    src = [slice(None)] * 3; src[axis] = slice(0, -1); dst = [slice(None)] * 3; dst[axis] = slice(1, None)
                nb[tuple(dst)] = vox[tuple(src)]
                vis = np.where((vox != 0) & (nb == 0), vox, 0)
                for d in range(dims[axis]):
                    idx = [slice(None)] * 3; idx[axis] = d
                    mask = vis[tuple(idx)].copy()
                    if not mask.any(): continue
                    used = np.zeros(mask.shape, bool)
                    for i, j in zip(*np.nonzero(mask)):
                        if used[i, j]: continue
                        c = mask[i, j]; w = 1
                        while i + w < mask.shape[0] and mask[i + w, j] == c and not used[i + w, j]: w += 1
                        h = 1
                        while j + h < mask.shape[1] and np.all(mask[i:i + w, j + h] == c) and not used[i:i + w, j + h].any(): h += 1
                        used[i:i + w, j:j + h] = True
                        plane = d + (1 if sign > 0 else 0); corners = []
                        for a, b in ((i, j), (i + w, j), (i + w, j + h), (i, j + h)):
                            p = [0, 0, 0]; p[axis] = plane; p[ua] = a; p[va] = b; corners.append(p)
                        n = [0, 0, 0]; n[axis] = sign
                        out.setdefault(int(c), []).append((corners, n, (ua, va)))
        return out
    @staticmethod
    def quads(quads):
        pos, nrm, uv, idx = [], [], [], []
        for corners, n, (ua, va) in quads:
            base = len(pos) // 3; cs = corners
            a, b, c = [np.array(p, float) for p in cs[:3]]
            if np.dot(np.cross(b - a, c - a), n) < 0: cs = cs[::-1]
            for p in cs:
                pos += p; nrm += n; uv += [p[ua], p[va]]     # UV = voxel-koordinater -> 1 stud pr. voxel
            idx += [base, base + 1, base + 2, base, base + 2, base + 3]
        return pos, nrm, uv, idx

    def byg(self, navn):
        """Del op i led med skjult fyld og lav meshes. Returnerer model-dict (voxel-enheder, 1 voxel = 1 stud)."""
        vis = self.V != 0
        segs, tris = [], 0
        for k, s in enumerate(self.seg):
            own = vis & (self.owner == k)
            # Skjult fyld = delens egen form inde i naboerne, HELT UD TIL OVERFLADEN (ingen erosion), så led-kappen
            # er en hel kugle om pivot og ikke åbner en revne, når leddet drejer (10. dec.: hul i halen ved sving).
            # Fyldet får præcis samme farve som naboens voxel samme sted, så de dobbelte flader i hvilestilling er
            # ens (ingen flimmer), og et drejet led viser samme farver som overfladen i stedet for en fremmed farve.
            fyld = (s['sdf'] <= 0) & vis & (self.owner != k)
            if s['parent'] is not None:   # ekstra led-kugle om pivot (radius = afstand til nærmeste tomme voxel)
                piv_v = np.array(s['pivot'], float) * self.s - self.i0
                cidx = np.clip(np.floor(piv_v).astype(int), 0, np.array(self.shape) - 1)
                if vis[tuple(cidx)]:
                    from scipy.ndimage import distance_transform_edt
                    if not hasattr(self, '_edt'): self._edt = distance_transform_edt(vis)
                    r = self._edt[tuple(cidx)]
                    gx, gy, gz = np.ogrid[:self.shape[0], :self.shape[1], :self.shape[2]]
                    kugle = ((gx + .5 - piv_v[0]) ** 2 + (gy + .5 - piv_v[1]) ** 2 + (gz + .5 - piv_v[2]) ** 2) <= (r - .5) ** 2
                    fyld |= kugle & vis & ~own
            Vs = np.zeros_like(self.V); Vs[own] = self.V[own]
            if fyld.any():
                Vs[fyld] = self.V[fyld]
            nz = np.argwhere(Vs != 0)
            if len(nz) == 0: continue
            lo = np.maximum(nz.min(0) - 1, 0); hi = nz.max(0) + 2
            sub = Vs[lo[0]:hi[0], lo[1]:hi[1], lo[2]:hi[2]]
            piv = np.array(s['pivot'], float) * self.s
            meshes = []
            for c, qs in self.greedy(sub).items():
                p, n, u, i = self.quads(qs)
                P = np.array(p, float).reshape(-1, 3) + (lo + self.i0) - piv
                t = len(i) // 3; tris += t
                meshes.append(dict(key=self.pal[c][0], color=self.pal[c][1], neon=bool(self.pal[c][2]), studs=not self.pal[c][2], pos=P.round(4).ravel().tolist(),
                                   nrm=n, uv=[float(v) for v in u], idx=i, tris=t))
            segs.append(dict(name=s['name'], parent=s['parent'], pivot=[round(float(v), 4) for v in piv],
                             voxels=int(own.sum()), filler=int(fyld.sum()), meshes=meshes))
        nz = np.argwhere(vis); size = (nz.max(0) - nz.min(0) + 1).tolist()
        cx = float((nz.min(0)[0] + nz.max(0)[0] + 1) / 2 + self.i0[0])
        return dict(name=navn, voxels=int(vis.sum()), tris=tris, size=size, center=cx, rig=True,
                    palette={v[0]: v[1] for v in self.pal.values()}, segments=segs)


# ---------------- eksport ----------------
def eksporter(model, mappe, filnavn):
    """Skriver <filnavn>.json (model), <filnavn>.glb (hierarki: én node pr. led, meshes pr. farve), led.json og <filnavn>.html (3D-viser)."""
    import trimesh
    from PIL import Image
    from trimesh.visual.material import PBRMaterial
    from trimesh.visual import TextureVisuals
    os.makedirs(mappe, exist_ok=True)
    json.dump(model, open(os.path.join(mappe, filnavn + '.json'), 'w'))
    col = Image.open(os.path.join(ASSETS, 'stud_1x1_color.png')).convert('RGB').resize((256, 256))
    nrm = Image.open(os.path.join(ASSETS, 'stud_1x1_normal_opengl.png')).convert('RGB').resize((256, 256))
    sc = trimesh.Scene(); piv = {s['name']: np.array(s['pivot']) for s in model['segments']}
    for s in model['segments']:
        T = np.eye(4)
        T[:3, 3] = piv[s['name']] - (piv[s['parent']] if s['parent'] else np.array([model['center'], 0, 0]))
        sc.graph.update(frame_to=s['name'], frame_from=(s['parent'] or sc.graph.base_frame), matrix=T)
    for s in model['segments']:
        for g in s['meshes']:
            rgb = [int(g['color'][i:i + 2], 16) / 255 for i in (1, 3, 5)]
            mat = PBRMaterial(name=g['key'], baseColorFactor=rgb + [1.0], roughnessFactor=0.62, metallicFactor=0.0,
                              baseColorTexture=None if g.get('neon') else col, normalTexture=None if g.get('neon') else nrm,
                              emissiveFactor=rgb if g.get('neon') else None)
            m = trimesh.Trimesh(vertices=np.array(g['pos']).reshape(-1, 3), faces=np.array(g['idx']).reshape(-1, 3),
                                vertex_normals=np.array(g['nrm']).reshape(-1, 3),
                                visual=TextureVisuals(uv=np.array(g['uv']).reshape(-1, 2), material=mat), process=False)
            sc.add_geometry(m, node_name=f"{s['name']}_{g['key']}", geom_name=f"{s['name']}_{g['key']}", parent_node_name=s['name'])
    sc.export(os.path.join(mappe, filnavn + '.glb'))
    json.dump([{'del': s['name'], 'foraelder': s['parent'], 'omdrejningspunkt_studs': s['pivot']} for s in model['segments']],
              open(os.path.join(mappe, 'led.json'), 'w'), ensure_ascii=False, indent=1)
    viser(model, os.path.join(mappe, filnavn + '.html'))


def viser(model, sti):
    """Selvstændig 3D-viser (three.js fra jsdelivr): drej/zoom, varianter, 'Vis led', __pose/__setView til tjek."""
    def b64(p, size=256):
        from PIL import Image; import io
        im = Image.open(p).convert('RGB').resize((size, size)); b = io.BytesIO(); im.save(b, 'PNG', optimize=True)
        return base64.b64encode(b.getvalue()).decode()
    t = open(os.path.join(ASSETS, 'viser_skabelon.html'), encoding='utf-8').read()
    t = t.replace('__MODEL__', json.dumps(model)).replace('__TITLE__', model['name'])
    t = t.replace('__TEXC__', b64(os.path.join(ASSETS, 'stud_1x1_color.png'))).replace('__TEXN__', b64(os.path.join(ASSETS, 'stud_1x1_normal_opengl.png')))
    open(sti, 'w', encoding='utf-8').write(t)
