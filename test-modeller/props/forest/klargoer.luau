--!strict
-- Klargør importerede stud-voxel-props (skillen stud-voxel-props, stil B). Køres ÉN gang i Studio (MCP eller kommandolinjen).
-- Forudsætning: Forest_props.glb er importeret med 3D Importer og ligger i ServerStorage som "Forest_Props_Import".
-- Resultat: ServerStorage.Props.Forest.<Navn> – én Model pr. prop med pivot midt på bunden (y = 0), rigtige farver,
-- ingen kollision på meshes (dinoen går gennem pynt) og usynlige "Solid"-kasser, hvor spilleren ikke må gå igennem.
-- Kopiér skabelonerne ud på kortet og drej dem i hele 90°-trin, så studs flugter med banen.
local SET = "Forest"
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local SOURCE = ServerStorage:FindFirstChild(SET .. "_Props_Import")
assert(SOURCE, "Importen mangler: importer Forest_props.glb og kald den " .. SET .. "_Props_Import")

-- Fra GLB-filen (studs): hver props origo (bund-midte) og midten af hver mesh
local PROPS: { [string]: any } = {
	OakTree = {
		origin = Vector3.new(9.0000, 0.0000, 0.0000),
		meshes = {
			["OakTree_blad"] = { c = Vector3.new(9.0000, 19.5000, 0.0000), hex = "#4f9a2a" },
			["OakTree_blad_lys"] = { c = Vector3.new(9.0000, 22.0000, 0.0000), hex = "#7cc43a" },
			["OakTree_bark"] = { c = Vector3.new(9.5000, 7.0000, 0.0000), hex = "#7a4a26" },
			["OakTree_blad_moerk"] = { c = Vector3.new(9.5000, 16.0000, 0.0000), hex = "#3a7520" },
			["OakTree_bark_moerk"] = { c = Vector3.new(9.5000, 6.5000, 0.0000), hex = "#5a3318" }
		},
		fast = { { -2, 0, -2, 3, 14, 3 } },
	},
	PineTree = {
		origin = Vector3.new(34.0000, 0.0000, 0.0000),
		meshes = {
			["PineTree_bark_moerk"] = { c = Vector3.new(34.0000, 2.5000, 0.0000), hex = "#5a3318" },
			["PineTree_bark"] = { c = Vector3.new(34.0000, 2.5000, 0.0000), hex = "#7a4a26" },
			["PineTree_gran_moerk"] = { c = Vector3.new(34.0000, 14.5000, 0.0000), hex = "#22592b" },
			["PineTree_gran"] = { c = Vector3.new(34.0000, 19.0000, 0.0000), hex = "#2f7a3a" },
			["PineTree_gran_lys"] = { c = Vector3.new(34.0000, 19.5000, 0.0000), hex = "#4f9e4c" }
		},
		fast = { { -2, 0, -2, 2, 9, 2 } },
	},
	Boulder = {
		origin = Vector3.new(57.0000, 0.0000, 0.0000),
		meshes = {
			["Boulder_sten"] = { c = Vector3.new(57.0000, 4.0000, 0.0000), hex = "#8c8f96" },
			["Boulder_sten_lys"] = { c = Vector3.new(57.0000, 6.0000, 0.5000), hex = "#b4b7bd" },
			["Boulder_sten_moerk"] = { c = Vector3.new(57.0000, 0.5000, 0.0000), hex = "#676a72" },
			["Boulder_mos"] = { c = Vector3.new(54.0000, 6.0000, 0.0000), hex = "#5fa52e" }
		},
		fast = { { -6, 0, -4, 6, 6, 4 } },
	},
	Pebbles = {
		origin = Vector3.new(78.0000, 0.0000, 0.0000),
		meshes = {
			["Pebbles_sten_moerk"] = { c = Vector3.new(77.5000, 0.5000, 0.0000), hex = "#676a72" },
			["Pebbles_sten"] = { c = Vector3.new(77.5000, 1.5000, 0.0000), hex = "#8c8f96" },
			["Pebbles_sten_lys"] = { c = Vector3.new(77.5000, 3.0000, 0.0000), hex = "#b4b7bd" }
		},
		fast = {  },
	},
	Bush = {
		origin = Vector3.new(99.0000, 0.0000, 0.0000),
		meshes = {
			["Bush_blad"] = { c = Vector3.new(99.0000, 4.0000, 0.0000), hex = "#4f9a2a" },
			["Bush_blad_moerk"] = { c = Vector3.new(99.0000, 1.0000, 0.0000), hex = "#3a7520" },
			["Bush_blad_lys"] = { c = Vector3.new(99.0000, 6.0000, 0.0000), hex = "#7cc43a" },
			["Bush_baer"] = { c = Vector3.new(99.5000, 5.0000, -0.5000), hex = "#d8344a" }
		},
		fast = {  },
	},
	Fern = {
		origin = Vector3.new(124.0000, 0.0000, 0.0000),
		meshes = {
			["Fern_blad_moerk"] = { c = Vector3.new(123.5000, 4.0000, 0.5000), hex = "#3f7f22" },
			["Fern_blad"] = { c = Vector3.new(124.0000, 5.0000, 0.5000), hex = "#5aa82e" },
			["Fern_blad_lys"] = { c = Vector3.new(123.0000, 6.5000, 0.0000), hex = "#86cc44" }
		},
		fast = {  },
	},
	Mushroom = {
		origin = Vector3.new(146.0000, 0.0000, 0.0000),
		meshes = {
			["Mushroom_fod"] = { c = Vector3.new(146.0000, 2.5000, 0.0000), hex = "#efe2c4" },
			["Mushroom_svamp_moerk"] = { c = Vector3.new(146.0000, 6.0000, 0.0000), hex = "#a8241c" },
			["Mushroom_svamp"] = { c = Vector3.new(146.0000, 9.0000, 0.0000), hex = "#d8352a" },
			["Mushroom_fod_moerk"] = { c = Vector3.new(146.0000, 5.5000, 0.0000), hex = "#cdbd9a" },
			["Mushroom_prik"] = { c = Vector3.new(146.0000, 9.5000, -0.5000), hex = "#fff6e6" }
		},
		fast = {  },
	},
	Stump = {
		origin = Vector3.new(165.0000, 0.0000, 0.0000),
		meshes = {
			["Stump_bark_moerk"] = { c = Vector3.new(165.5000, 0.5000, 0.0000), hex = "#5a3318" },
			["Stump_bark"] = { c = Vector3.new(165.5000, 2.5000, 0.0000), hex = "#7a4a26" },
			["Stump_ring"] = { c = Vector3.new(165.0000, 4.5000, 0.0000), hex = "#b98a52" },
			["Stump_ved"] = { c = Vector3.new(165.0000, 5.0000, 0.0000), hex = "#d9b07a" }
		},
		fast = { { -3, 0, -3, 3, 5, 3 } },
	},
}

-- Importeren drejer modellen 180° om lodret akse: GLB (x, y, z) -> Roblox (-x, y, -z) + forskydning
local ROT = CFrame.Angles(0, math.pi, 0)
local function toRoblox(p: Vector3, offset: Vector3): Vector3
	return ROT:VectorToWorldSpace(p) + offset
end

local root = ServerStorage:FindFirstChild("Props") or Instance.new("Folder")
root.Name = "Props"; root.Parent = ServerStorage
local folder = root:FindFirstChild(SET) or Instance.new("Folder")
folder.Name = SET; folder.Parent = root

local done = {}
for name, info in PROPS do
	if folder:FindFirstChild(name) then
		table.insert(done, name .. " (findes allerede – sprunget over, intet slettet)")
		continue
	end
	-- 1. Find forskydningen ud fra propens meshes, og tjek at de passer sammen
	local parts: { MeshPart } = {}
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
