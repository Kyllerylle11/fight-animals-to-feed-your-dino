"""Props som Roblox-PARTS (ingen mesh-upload): hver prop bliver til få kasser i hele studs med stud-materialet,
så studs flugter med banen. Kasserne kan flyve fra hinanden med fysik (smadre-effekt).

Brug:  python3 til_parts.py <sæt-script.py> <Sæt> <ud.luau>
       fx  python3 til_parts.py eksempel_skov.py Forest byg_forest_props.luau
Kør derefter <ud.luau> én gang i Studio (MCP execute_luau): den bygger skabeloner i ServerStorage.Props.<Sæt>.<Navn>.

Kasse-tricket: synlige blokke skal have deres egen farve, men blokke INDE i propen kan ikke ses – de må bruges af
alle farver. Så kan kasserne vokse sig store: skov-sættet bruger 551 Parts for ét af hver (i stedet for 1.200+)."""
import sys, os, json, itertools, importlib.util
HER = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HER)
import numpy as np
from scipy.ndimage import binary_erosion, generate_binary_structure
import proplib


def kasser(V, order=(0, 2, 1)):
    """Greedy 3D: synlige celler dækkes med deres egen farve; indre celler er 'jokere'."""
    solid = V != 0
    inner = binary_erosion(solid, generate_binary_structure(3, 1), border_value=0)
    vis = solid & ~inner
    done = np.zeros_like(solid); out = []; S = V.shape

    def ok(c, lo, hi):
        sl = tuple(slice(lo[i], hi[i]) for i in range(3))
        return np.all((V[sl] == c) | inner[sl])
    for idx in np.argwhere(vis):
        p = tuple(int(v) for v in idx)
        if done[p]: continue
        c = int(V[p]); lo = list(p); hi = [p[0] + 1, p[1] + 1, p[2] + 1]
        for ax in order:
            while hi[ax] < S[ax]:
                nlo = lo.copy(); nhi = hi.copy(); nlo[ax] = hi[ax]; nhi[ax] = hi[ax] + 1
                if ok(c, nlo, nhi): hi[ax] += 1
                else: break
        done[tuple(slice(lo[i], hi[i]) for i in range(3))] = True
        out.append((*lo, *hi, c))
    return out


def bedste_kasser(V):
    return min((kasser(V, o) for o in itertools.permutations((0, 1, 2))), key=len)


def fang_props(saet_script):
    """Kør sæt-scriptets prop-funktioner og fang voxel-gitteret (F) i stedet for meshen."""
    spec = importlib.util.spec_from_file_location('saet', saet_script); mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    ud = {}
    for key, fn in mod.PROPS.items():
        cap = {}
        def fang(F, navn, en, fast=None):
            cap.update(F=F, navn=navn, en=en); return {'en': en}
        mod.statisk = fang
        fn(); F = cap['F']; i0 = [int(v) for v in F.i0]
        blok = int(round(1 / F.s))  # store props (fx vulkanen) bygges med blokke på 2-4 studs: Figur(..., scale=1/blok)
        bx = [tuple(v * blok for v in (a + i0[0], b + i0[1], c + i0[2], d + i0[0], e + i0[1], f + i0[2])) + (col,) for a, b, c, d, e, f, col in bedste_kasser(F.V)]
        brugte = sorted({b[6] for b in bx}); ny = {c: i + 1 for i, c in enumerate(brugte)}
        ud[cap['en']] = dict(navn=cap['navn'], pal=[F.pal[c][1] for c in brugte], neon=[ny[c] for c in brugte if F.pal[c][2]],
                            boxes=[(*b[:6], ny[b[6]]) for b in bx])
    return ud


def luau(props, saet):
    linjer = []
    for en, d in props.items():
        pal = ', '.join(f'"{h}"' for h in d['pal'])
        b = ', '.join(str(v) for box in d['boxes'] for v in box)
        neon = ', '.join(str(i) for i in d.get('neon', []))
        linjer.append(f'\t{en} = {{ pal = {{ {pal} }}, neon = {{ {neon} }}, b = {{ {b} }} }}, -- {d["navn"]}: {len(d["boxes"])} Parts')
    data = '\n'.join(linjer)
    return f'''--!strict
-- Bygger props-skabeloner af Parts (skillen stud-voxel-props, stil B). Køres ÉN gang i Studio (MCP execute_luau).
-- Lavet af til_parts.py – ret ikke tallene i hånden, kør generatoren igen.
-- Resultat: ServerStorage.Props.{saet}.<Navn> – Model af Parts i hele studs med stud-materialet "Studs" (StudsPerTile 1),
-- pivot midt på bunden (0, 0, 0). Alle Parts: Anchored, ingen kollision/query/touch (dinoen og spilleren går igennem;
-- smadring styres af PropService ud fra modellens kasse). Findes en skabelon allerede, springes den over (intet slettes).
local SET = "{saet}"
local ServerStorage = game:GetService("ServerStorage")
local MaterialService = game:GetService("MaterialService")
assert(MaterialService:FindFirstChild("Studs"), "MaterialVariant 'Studs' mangler i MaterialService (se tools/byg_wildwood_forest.luau)")

-- b = x0, y0, z0, x1, y1, z1, farve (7 tal pr. kasse, studs)
-- neon = farver, der lyser (Material Neon, ingen studs). Har en prop neon, får den et PointLight i den farve.
local PROPS: {{ [string]: {{ pal: {{ string }}, neon: {{ number }}, b: {{ number }} }} }} = {{
{data}
}}

local root = ServerStorage:FindFirstChild("Props") or Instance.new("Folder")
root.Name = "Props"; root.Parent = ServerStorage
local folder = root:FindFirstChild(SET) or Instance.new("Folder")
folder.Name = SET; folder.Parent = root

local made = {{}}
for name, info in PROPS do
	if folder:FindFirstChild(name) then
		table.insert(made, name .. " (findes)")
		continue
	end
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- hele propen streames på én gang (smadre-effekten kloner den)
	local b = info.b
	local lightPart: BasePart? = nil
	for i = 1, #b, 7 do
		local x0, y0, z0, x1, y1, z1 = b[i], b[i + 1], b[i + 2], b[i + 3], b[i + 4], b[i + 5]
		local p = Instance.new("Part")
		p.Name = "Block"
		p.Size = Vector3.new(x1 - x0, y1 - y0, z1 - z0)
		p.CFrame = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
		p.Color = Color3.fromHex(info.pal[b[i + 6]])
		if table.find(info.neon, b[i + 6]) then
			p.Material = Enum.Material.Neon -- lyser, ingen studs
			p.CastShadow = false
			if not lightPart or p.Size.Magnitude > lightPart.Size.Magnitude then
				lightPart = p
			end
		else
			p.Material = Enum.Material.Plastic
			p.MaterialVariant = "Studs"
		end
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Parent = model
	end
	if lightPart then
		local light = Instance.new("PointLight")
		light.Color = lightPart.Color
		light.Range = 18
		light.Brightness = 1.6
		light.Shadows = false
		light.Parent = lightPart
	end
	model.WorldPivot = CFrame.new()
	model:SetAttribute("Prop", name)
	model:SetAttribute("Biome", SET)
	model.Parent = folder
	table.insert(made, name .. " (" .. (#b // 7) .. " Parts)")
	task.wait()
end
game:GetService("ChangeHistoryService"):SetWaypoint("Props-skabeloner " .. SET)
return "ok: " .. table.concat(made, ", ")
'''


if __name__ == '__main__':
    script, saet, ud = sys.argv[1:4]
    P = fang_props(script)
    for en, d in P.items(): print(f"{en:10s} {len(d['boxes']):4d} Parts  {len(d['pal'])} farver")
    print('i alt', sum(len(d['boxes']) for d in P.values()), 'Parts for ét af hver')
    open(ud, 'w', encoding='utf-8').write(luau(P, saet)); print('skrev', ud)
