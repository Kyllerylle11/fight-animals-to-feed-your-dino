"""Skovens dyr -> Luau-script, der bygger dyrene af Parts (1 stud pr. voxel) i ServerStorage.Animals.<Navn>.
Brug: python3 til_parts_dyr.py <ud.luau>"""
import sys, os
import numpy as np
from scipy.ndimage import binary_erosion, generate_binary_structure, distance_transform_edt
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import skov_dyr, voxlib
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'src/skills/stud-voxel-props/scripts'))
from til_parts import bedste_kasser

FANG = {}
_orig = voxlib.Figur.byg
def _byg(self, navn):
    FANG['F'] = self
    return _orig(self, navn)
voxlib.Figur.byg = _byg

def segment_grids(F):
    vis = F.V != 0; edt = distance_transform_edt(vis); out = []
    for k, s in enumerate(F.seg):
        own = vis & (F.owner == k)
        fyld = (s['sdf'] <= 0) & vis & (F.owner != k)
        if s['parent'] is not None:
            piv_v = np.array(s['pivot'], float) * F.s - F.i0
            c = np.clip(np.floor(piv_v).astype(int), 0, np.array(F.shape) - 1)
            if vis[tuple(c)]:
                r = edt[tuple(c)]
                gx, gy, gz = np.ogrid[:F.shape[0], :F.shape[1], :F.shape[2]]
                fyld |= ((gx + .5 - piv_v[0]) ** 2 + (gy + .5 - piv_v[1]) ** 2 + (gz + .5 - piv_v[2]) ** 2 <= (r - .5) ** 2) & vis & ~own
        Vs = np.zeros_like(F.V); m = own | fyld; Vs[m] = F.V[m]
        if Vs.any(): out.append((s, Vs))
    return out

def main(ud):
    blokke = []; total = 0
    for navn, fn in skov_dyr.DYR.items():
        fn(); F = FANG['F']; vox = skov_dyr.VOX[navn]
        nz = np.argwhere(F.V != 0); cx = (nz.min(0)[0] + nz.max(0)[0] + 1) / 2 + F.i0[0]
        brugte = sorted(int(c) for c in np.unique(F.V) if c); idx = {c: i + 1 for i, c in enumerate(brugte)}
        pal = ', '.join(f'"{F.pal[c][1]}"' for c in brugte)
        led = []; n = 0
        for s, Vs in segment_grids(F):
            bx = bedste_kasser(Vs); n += len(bx)
            vals = [v for x0, y0, z0, x1, y1, z1, c in bx for v in (x0, y0, z0, x1, y1, z1, idx[int(c)])]
            assert max(vals) + 35 < 92
            b = '"' + ''.join(chr(35 + v) for v in vals) + '"'
            p = s['pivot']; par = f'"{s["parent"]}"' if s['parent'] else 'nil'
            led.append(f'\t\t\t{{ name = "{s["name"]}", parent = {par}, pivot = Vector3.new({round((p[0]-cx)*vox,4)}, {round(p[1]*vox,4)}, {round(p[2]*vox,4)}), b = {b} }},')
        total += n; print(f'{navn:9s} {n:4d} Parts')
        blokke.append(f'\t{navn} = {{ vox = {vox}, off = Vector3.new({float(F.i0[0]-cx)}, {int(F.i0[1])}, {int(F.i0[2])}), pal = {{ {pal} }}, joints = {{\n' + '\n'.join(led) + '\n\t\t} },')
    data = '\n'.join(blokke)
    open(ud, 'w').write(LUAU.replace('__DATA__', data))
    print('i alt', total, 'Parts ->', ud)

LUAU = '''--!strict
-- Bygger skovens dyr (Rabbit, Squirrel, Fox, Wolf, Bear) af Parts i ServerStorage.Animals.<Navn>. Køres ÉN gang i Studio.
-- Lavet af til_parts_dyr.py (skov_dyr.py med 3D-skillen stud-voxel-figurer) – ret ikke tallene i hånden.
-- Samme opbygning som dinoernes skabelon: én Model pr. led med en usynlig "Joint"-del i omdrejningspunktet + "Root".
-- Leddenes ramme: X = frem (hovedet), Y = op, Z = bredde. Hver blok har én stud pr. voxel: MaterialVariant "Studs_<vox>"
-- (kopi af "Studs" med StudsPerTile = voxelstørrelsen). Findes et dyr allerede, springes det over (intet slettes).
local ServerStorage = game:GetService("ServerStorage")
local MaterialService = game:GetService("MaterialService")
local base = MaterialService:FindFirstChild("Studs") :: MaterialVariant
assert(base, "MaterialVariant 'Studs' mangler")

-- b = tekst med 7 tegn pr. blok: x0, y0, z0, x1, y1, z1, farve (voxel-indeks; tegn = 35 + tal).
-- Studs = (indeks + off) * vox. Fødderne står på y = 0, og dyrets midte er x = 0.
local ANIMALS: { [string]: any } = {
__DATA__
}

local function variant(vox: number): string
	local name = string.format("Studs_%03d", math.floor(vox * 100 + 0.5))
	if not MaterialService:FindFirstChild(name) then
		local v = base:Clone()
		v.Name = name
		v.StudsPerTile = vox
		v.Parent = MaterialService
	end
	return name
end

local folder = ServerStorage:FindFirstChild("Animals") or Instance.new("Folder")
folder.Name = "Animals"
folder.Parent = ServerStorage
local made = {}
for name, info in ANIMALS do
	if folder:FindFirstChild(name) then
		table.insert(made, name .. " (findes)")
		continue
	end
	local mv = variant(info.vox)
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local minY, maxY, count = math.huge, -math.huge, 0
	for _, j in info.joints do
		local jm = Instance.new("Model")
		jm.Name = j.name
		local anchor = Instance.new("Part")
		anchor.Name = "Joint"
		anchor.Size = Vector3.new(0.2, 0.2, 0.2)
		anchor.Transparency = 1
		anchor.CanCollide = false; anchor.CanQuery = false; anchor.CanTouch = false; anchor.Massless = true; anchor.Anchored = true
		anchor.CFrame = CFrame.new(j.pivot)
		anchor.Parent = jm
		local s = j.b
		local b = table.create(#s)
		for i = 1, #s do
			local v = string.byte(s, i) - 35
			local axis = (i - 1) % 7
			b[i] = if axis == 6 then v else (v + (if axis % 3 == 0 then info.off.X elseif axis % 3 == 1 then info.off.Y else info.off.Z)) * info.vox
		end
		for i = 1, #b, 7 do
			local p = Instance.new("Part")
			p.Name = "Block"
			p.Size = Vector3.new(b[i + 3] - b[i], b[i + 4] - b[i + 1], b[i + 5] - b[i + 2])
			p.CFrame = CFrame.new((b[i] + b[i + 3]) / 2, (b[i + 1] + b[i + 4]) / 2, (b[i + 2] + b[i + 5]) / 2)
			p.Color = Color3.fromHex(info.pal[b[i + 6]])
			p.Material = Enum.Material.Plastic
			p.MaterialVariant = mv
			p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
			p.Anchored = true; p.CanCollide = false; p.CanTouch = false; p.CanQuery = true; p.Massless = true
			p.Parent = jm
			minY = math.min(minY, b[i + 1]); maxY = math.max(maxY, b[i + 4]); count += 1
		end
		jm.PrimaryPart = anchor
		jm.WorldPivot = anchor.CFrame
		jm.Parent = model
	end
	local krop = (model:FindFirstChild("Krop") :: Model).PrimaryPart :: BasePart
	local root = Instance.new("Part")
	root.Name = "Root"; root.Size = Vector3.new(1, 1, 1); root.Transparency = 1
	root.CanCollide = false; root.CanQuery = false; root.CanTouch = false; root.Anchored = true
	root.CFrame = CFrame.lookAt(krop.Position, krop.Position + Vector3.xAxis)
	root.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("Species", name)
	model:SetAttribute("Body", "Quadruped")
	model:SetAttribute("BaseHeight", maxY - minY)
	model:SetAttribute("RootHeight", krop.Position.Y - minY)
	model:SetAttribute("Vox", info.vox)
	model.Parent = folder
	table.insert(made, name .. " (" .. count .. " Parts)")
	task.wait()
end
game:GetService("ChangeHistoryService"):SetWaypoint("Skovens dyr")
return "ok: " .. table.concat(made, ", ")
'''
if __name__ == '__main__': main(sys.argv[1])
