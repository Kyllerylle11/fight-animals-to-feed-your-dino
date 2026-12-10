"""proplib – pynt/props i stil B (besluttet 10. dec. 2026): 1 blok = 1 stud som dinoerne, men ROLIGE farver.
Bygger oven på voxlib.py (samme motor som dinoerne). Props er statiske: én del, ingen led, intet skjult fyld.

Mål i studs. x = bredde, y = op, z = dybde. Hver prop står på y = 0 med midten i (0, 0).
Brug:
    from proplib import ny, voks, farver, zoner, prik, statisk, eksporter_saet
    def busk():
        F = ny((-10, 10, 0, 10, -7, 7))                           # ramme i studs
        F.del_('Busk', None, (0, 0, 0), F.union(F.sphere(...), ...)) # bløde former (SDF)
        voks(F)                                                   # -> voxels (1 pr. stud)
        k = farver(F, blad=PALET['blad'])                         # 3 nuancer: grund, lys top, mørk bund
        zoner(F, F.er('Busk'), *k['blad'])                        # mal efter flade-retning – INGEN støj
        return statisk(F, 'Busk', 'Bush')                         # dansk navn, engelsk Roblox-navn
    eksporter_saet({'busk': busk()}, 'ud', 'Forest')
"""
import os, sys, json, math, base64, io
HER = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HER)
import numpy as np
from voxlib import Figur

ASSETS = os.path.join(HER, '..', 'assets')

# ---------------- paletter: (grund, lys top, mørk bund) ----------------
# Skoven er godkendt 10. dec. De andre biomer er IKKE besluttet endnu – spørg ejerne, før du laver dem.
PALET = {
    'bark':  ('#7a4a26', '#94603a', '#5a3318'),
    'blad':  ('#4f9a2a', '#7cc43a', '#3a7520'),
    'gran':  ('#2f7a3a', '#4f9e4c', '#22592b'),
    'bregne': ('#5aa82e', '#86cc44', '#3f7f22'),
    'sten':  ('#8c8f96', '#b4b7bd', '#676a72'),
    'metal': ('#4a4d55', '#6b6f78', '#33353b'),
}
ACCENT = {'mos': '#5fa52e', 'baer': '#d8344a', 'svamp': '#d8352a', 'svamp_moerk': '#a8241c', 'prik': '#fff6e6',
          'fod': '#efe2c4', 'fod_moerk': '#cdbd9a', 'ved': '#d9b07a', 'ring': '#b98a52'}


def ny(bounds):
    """Ny prop. bounds = (x0, x1, y0, y1, z0, z1) i studs. Der lægges luft rundt om (også under jorden),
    så oprydningen ikke æder bunden af formerne."""
    x0, x1, y0, y1, z0, z1 = bounds
    return Figur((x0 - 2, x1 + 2, y0 - 3, y1 + 2, z0 - 2, z1 + 2), scale=1.0)


def voks(F, **kw):
    """Voxeliser. Klipper alt under jorden væk (y < 0). Tynde ting: kald F.beskyt(...) FØR voks, eller voks(F, oprydning=False)."""
    for s in F.seg: s['sdf'] = np.maximum(s['sdf'], -F.PY)
    if F.protect is not None: F.protect &= F.PY > 0
    F.union_sdf = np.minimum.reduce([s['sdf'] for s in F.seg])
    F.voxeliser(**kw)
    return F


def farver(F, **par):
    """farver(F, bark=PALET['bark'], blad=...) -> {'bark': (grund, lys, mørk) som farvekoder}. Kode 1, 2, 3 ... i rækkefølge."""
    k = len(F.pal) + 1; koder = {}
    for navn, (g, l, m) in par.items():
        F.farve(k, navn, g); F.farve(k + 1, navn + '_lys', l); F.farve(k + 2, navn + '_moerk', m)
        koder[navn] = (k, k + 1, k + 2); k += 3
    return koder


def accent(F, navn):
    """Én accent-farve (fra ACCENT eller hex). Returnerer koden."""
    k = len(F.pal) + 1; F.farve(k, navn, ACCENT.get(navn, navn)); return k


def gloed(F, navn, hexfarve):
    """Lysende farve (neon): flammer, lava, krystaller. Får ingen studs, lyser i viseren og bliver Neon i Roblox
    (til_parts.py giver propen et PointLight i samme farve)."""
    k = len(F.pal) + 1; F.farve(k, navn, hexfarve, neon=True); return k


def zoner(F, maske, grund, lys, moerk, top=0.55, bund=-0.3):
    """Stil B's farveregel: grundfarve, lys top (ny > top), mørk bund/underside (ny < bund). Ingen støj."""
    F.mal(maske, grund); F.mal(maske & (F.ny > top), lys); F.mal(maske & (F.ny < bund), moerk)


def prik(F, punkter, kode):
    """Små enkelt-blokke på overfladen (bær, blomster): punkter = [(x, y, side)], side = -1 (venstre) eller 1 (højre).
    Hold dem FÅ og spredte – mange prikker = støj."""
    for x, y, side in punkter:
        xi, yi, _ = F.gi(x, y); zi = F._sz(xi, yi, side)
        if zi is not None: F.V[xi, yi, zi] = kode


def statisk(F, navn, en, fast=None):
    """Saml propen til én statisk del og lav mesh. navn = dansk navn, en = engelsk Roblox-navn (PascalCase).
    fast = liste af kasser (x0, y0, z0, x1, y1, z1) i studs, som spilleren ikke kan gå igennem (stamme, sten).
    Uden fast går alt igennem. Dinoen går altid gennem pynt (besluttet 8. dec.)."""
    F.seg = [dict(name='Prop', parent=None, pivot=(0, 0, 0), sdf=F.union_sdf)]
    F.owner[:] = 0
    m = F.byg(en)
    m.update(navn=navn, en=en, fast=[list(map(float, b)) for b in (fast or [])])
    return m


# ---------------- eksport ----------------
def _meshes(model):
    return [g for s in model['segments'] for g in s['meshes']]


def eksporter_saet(props, ud, saet):
    """props = {nøgle: model fra statisk()}. Skriver i <ud>/:
       <saet>.json            alle modeller (til viseren og billeder.py)
       <saet>_props.glb       ALLE props i én GLB (én import i Studio), lagt på række langs x
       glb/<En>.glb           hver prop for sig
       klargoer.luau          gør importen klar i Studio (farver, pivot, kollision) -> ServerStorage.Props.<saet>.<En>
       <saet>.html            3D-viser (drej, zoom, spillerens øjne, klik på en prop)"""
    import trimesh
    from PIL import Image
    from trimesh.visual.material import PBRMaterial
    from trimesh.visual import TextureVisuals
    os.makedirs(os.path.join(ud, 'glb'), exist_ok=True)
    json.dump(props, open(os.path.join(ud, saet + '.json'), 'w'))
    col = Image.open(os.path.join(ASSETS, 'stud_1x1_color.png')).convert('RGB').resize((256, 256))
    nrm = Image.open(os.path.join(ASSETS, 'stud_1x1_normal_opengl.png')).convert('RGB').resize((256, 256))

    def mesh(g):
        rgb = [int(g['color'][i:i + 2], 16) / 255 for i in (1, 3, 5)]
        neon = bool(g.get('neon'))
        mat = PBRMaterial(name=g['key'], baseColorFactor=rgb + [1.0], roughnessFactor=0.62, metallicFactor=0.0,
                          baseColorTexture=None if neon else col, normalTexture=None if neon else nrm,
                          emissiveFactor=rgb if neon else None)
        return trimesh.Trimesh(vertices=np.array(g['pos']).reshape(-1, 3), faces=np.array(g['idx']).reshape(-1, 3),
                               vertex_normals=np.array(g['nrm']).reshape(-1, 3),
                               visual=TextureVisuals(uv=np.array(g['uv']).reshape(-1, 2), material=mat), process=False)

    samlet = trimesh.Scene(); data = {}; x = 0.0
    for key, m in props.items():
        en = m['en']; enkelt = trimesh.Scene()
        allp = np.concatenate([np.array(g['pos']).reshape(-1, 3) for g in _meshes(m)])
        lo, hi = allp.min(0), allp.max(0)
        ox = x - lo[0]; x = ox + hi[0] + 8            # 8 studs luft mellem props i den samlede GLB
        T = np.eye(4); T[0, 3] = ox
        samlet.graph.update(frame_to=en, frame_from=samlet.graph.base_frame, matrix=T)
        enkelt.graph.update(frame_to=en, frame_from=enkelt.graph.base_frame, matrix=np.eye(4))
        centre = {}
        for g in _meshes(m):
            nm = f"{en}_{g['key']}"; tm = mesh(g)
            samlet.add_geometry(tm, node_name=nm, geom_name=nm, parent_node_name=en)
            enkelt.add_geometry(mesh(g), node_name=nm, geom_name=nm, parent_node_name=en)
            p = np.array(g['pos']).reshape(-1, 3); c = (p.min(0) + p.max(0)) / 2 + [ox, 0, 0]
            centre[nm] = (c.round(4).tolist(), g['color'])
        enkelt.export(os.path.join(ud, 'glb', en + '.glb'))
        data[en] = dict(origin=[ox, 0.0, 0.0], meshes=centre, fast=m['fast'], navn=m['navn'], size=m['size'])
    samlet.export(os.path.join(ud, f'{saet}_props.glb'))
    open(os.path.join(ud, 'klargoer.luau'), 'w', encoding='utf-8').write(_klargoer(data, saet))
    viser(props, os.path.join(ud, saet + '.html'), saet)
    return data


def _v(p): return f"Vector3.new({p[0]:.4f}, {p[1]:.4f}, {p[2]:.4f})"


def _klargoer(data, saet):
    linjer = []
    for en, d in data.items():
        ms = ',\n'.join(f'\t\t\t["{nm}"] = {{ c = {_v(c)}, hex = "{hx}" }}' for nm, (c, hx) in d['meshes'].items())
        fs = ', '.join('{ ' + ', '.join(f'{v:g}' for v in b) + ' }' for b in d['fast'])
        linjer.append(f'\t{en} = {{\n\t\torigin = {_v(d["origin"])},\n\t\tmeshes = {{\n{ms}\n\t\t}},\n\t\tfast = {{ {fs} }},\n\t}},')
    props = '\n'.join(linjer)
    return f'''--!strict
-- Klargør importerede stud-voxel-props (skillen stud-voxel-props, stil B). Køres ÉN gang i Studio (MCP eller kommandolinjen).
-- Forudsætning: {saet}_props.glb er importeret med 3D Importer og ligger i ServerStorage som "{saet}_Props_Import".
-- Resultat: ServerStorage.Props.{saet}.<Navn> – én Model pr. prop med pivot midt på bunden (y = 0), rigtige farver,
-- ingen kollision på meshes (dinoen går gennem pynt) og usynlige "Solid"-kasser, hvor spilleren ikke må gå igennem.
-- Kopiér skabelonerne ud på kortet og drej dem i hele 90°-trin, så studs flugter med banen.
local SET = "{saet}"
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local SOURCE = ServerStorage:FindFirstChild(SET .. "_Props_Import")
assert(SOURCE, "Importen mangler: importer {saet}_props.glb og kald den " .. SET .. "_Props_Import")

-- Fra GLB-filen (studs): hver props origo (bund-midte) og midten af hver mesh
local PROPS: {{ [string]: any }} = {{
{props}
}}

-- Importeren drejer modellen 180° om lodret akse: GLB (x, y, z) -> Roblox (-x, y, -z) + forskydning
local ROT = CFrame.Angles(0, math.pi, 0)
local function toRoblox(p: Vector3, offset: Vector3): Vector3
	return ROT:VectorToWorldSpace(p) + offset
end

local root = ServerStorage:FindFirstChild("Props") or Instance.new("Folder")
root.Name = "Props"; root.Parent = ServerStorage
local folder = root:FindFirstChild(SET) or Instance.new("Folder")
folder.Name = SET; folder.Parent = root

local done = {{}}
for name, info in PROPS do
	if folder:FindFirstChild(name) then
		table.insert(done, name .. " (findes allerede – sprunget over, intet slettet)")
		continue
	end
	-- 1. Find forskydningen ud fra propens meshes, og tjek at de passer sammen
	local parts: {{ MeshPart }} = {{}}
	local sum, n = Vector3.zero, 0
	for _, d in SOURCE:GetDescendants() do
		if d:IsA("MeshPart") and info.meshes[d.Name] then
			table.insert(parts, d)
			sum += d.Position - ROT:VectorToWorldSpace(info.meshes[d.Name].c); n += 1
		end
	end
	assert(n > 0, "Ingen meshes fundet for " .. name)
	local offset = sum / n
	for _, d in parts do
		local afv = ((d.Position - ROT:VectorToWorldSpace(info.meshes[d.Name].c)) - offset).Magnitude
		assert(afv < 0.05, name .. ": meshes passer ikke sammen (" .. afv .. ")")
	end
	-- 2. Byg modellen
	local model = Instance.new("Model"); model.Name = name
	for _, d in parts do
		local mp = d:Clone() :: MeshPart
		for _, c in mp:GetChildren() do if not c:IsA("SurfaceAppearance") then c:Destroy() end end
		local col = Color3.fromHex(info.meshes[d.Name].hex)
		mp.Color = col
		local sa = mp:FindFirstChildOfClass("SurfaceAppearance")
		if sa then sa.Color = col end
		mp.Anchored = true; mp.CanCollide = false; mp.CanTouch = false; mp.CanQuery = false; mp.CastShadow = true
		mp.CollisionFidelity = Enum.CollisionFidelity.Box
		mp.CFrame = d.CFrame; mp.Parent = model
	end
	local base = CFrame.new(toRoblox(info.origin, offset)) * ROT
	for _, b in info.fast do -- usynlige kasser, som spilleren ikke kan gå igennem (dinoen ignorerer tagget "PropSolid")
		local c = Vector3.new((b[1] + b[4]) / 2, (b[2] + b[5]) / 2, (b[3] + b[6]) / 2)
		local s = Vector3.new(b[4] - b[1], b[5] - b[2], b[6] - b[3])
		local p = Instance.new("Part"); p.Name = "Solid"
		p.Size = s; p.CFrame = base * CFrame.new(c); p.Transparency = 1
		p.Anchored = true; p.CanCollide = true; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
		CollectionService:AddTag(p, "PropSolid"); p.Parent = model
	end
	model.WorldPivot = base
	model:SetAttribute("Prop", true)
	model:SetAttribute("Biome", SET)
	model.Parent = folder
	model:PivotTo(CFrame.new())
	local _, size = model:GetBoundingBox()
	model:SetAttribute("Height", size.Y)
	table.insert(done, name)
end
game:GetService("ChangeHistoryService"):SetWaypoint("Klargør props " .. SET)
return "ok: " .. table.concat(done, ", ")
'''


def viser(props, sti, saet):
    """3D-viser for et sæt props (three.js fra jsdelivr)."""
    from PIL import Image
    def b64(p):
        b = io.BytesIO(); Image.open(p).convert('RGB').resize((256, 256)).save(b, 'PNG', optimize=True)
        return base64.b64encode(b.getvalue()).decode()
    t = open(os.path.join(ASSETS, 'saet_skabelon.html'), encoding='utf-8').read()
    t = t.replace('__SAET__', saet).replace('__PROPS__', json.dumps(props))
    t = t.replace('__TEXC__', b64(os.path.join(ASSETS, 'stud_1x1_color.png'))).replace('__TEXN__', b64(os.path.join(ASSETS, 'stud_1x1_normal_opengl.png')))
    open(sti, 'w', encoding='utf-8').write(t)
