--!strict
-- M1, trin 2: et lille greybox-stykke af Wildwood Forest med porten/hulen i bjerget, hvor dyrene strømmer ud.
-- Kortet ejes af placen (Team Create), ikke af Git – dette script ligger her, så det kan bygges igen ens.
-- Køres én gang i Studio (kommandolinjen eller MCP). Det endelige kort planlægges i M4.
-- Stil: "Studs på banen" i Stil og referencer – store Parts med studs (StudsPerTile 1), hele studs i størrelse og position,
-- græs i skaktern 8×8, brune terrasser med græskant, træer = stamme + 2 forskudte kronekasser, hegn hver 6. stud.

local MaterialService = game:GetService("MaterialService")
local CollectionService = game:GetService("CollectionService")

-- Stud-teksturen (MIT, fra 3D-skillen) – samme billeder som dinoens SurfaceAppearance
local STUD_COLOR = "rbxassetid://77058607977776"
local STUD_NORMAL = "rbxassetid://78731707412206"

local ORIGIN = Vector3.new(0, 0, 30) -- forreste kant midt for (spawn ligger ved z = 0)
local WIDTH, DEPTH = 160, 200 -- grønt område i studs (x, z)
local TILE = 8

local C = {
	grassA = Color3.fromRGB(108, 194, 74),
	grassB = Color3.fromRGB(91, 176, 60),
	dirt = Color3.fromRGB(150, 104, 64),
	cliff = Color3.fromRGB(122, 84, 52),
	cliffDark = Color3.fromRGB(92, 62, 38),
	grassEdge = Color3.fromRGB(84, 166, 52),
	caveDark = Color3.fromRGB(28, 20, 16),
	trunk = Color3.fromRGB(110, 72, 40),
	leaves = Color3.fromRGB(60, 140, 48),
	leavesLight = Color3.fromRGB(80, 168, 60),
	fence = Color3.fromRGB(140, 96, 56),
	sign = Color3.fromRGB(176, 124, 72),
}

local workspaceMap = workspace:FindFirstChild("Map") or Instance.new("Folder")
workspaceMap.Name = "Map"
workspaceMap.Parent = workspace
assert(not workspaceMap:FindFirstChild("WildwoodForest"), "Skoven findes allerede – byg den ikke to gange")

local studs = MaterialService:FindFirstChild("Studs") :: MaterialVariant?
if not studs then
	local v = Instance.new("MaterialVariant")
	v.Name = "Studs"
	v.BaseMaterial = Enum.Material.Plastic
	v.ColorMap = STUD_COLOR
	v.NormalMap = STUD_NORMAL
	v.StudsPerTile = 1
	v.Parent = MaterialService
end

local forest = Instance.new("Model")
forest.Name = "WildwoodForest"

local function part(parent: Instance, name: string, size: Vector3, pos: Vector3, color: Color3, useStuds: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.Position = pos
	p.Color = color
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Plastic
	if useStuds ~= false then
		p.MaterialVariant = "Studs"
	end
	p.Parent = parent
	return p
end

local function group(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	return m
end

-- 1. Græs i skaktern (1 stud tykt, toppen i y = 1)
local x0, z0 = ORIGIN.X - WIDTH / 2, ORIGIN.Z
local rowsPerChunk = 5
local nx, nz = WIDTH // TILE, DEPTH // TILE
for chunkStart = 0, nz - 1, rowsPerChunk do
	local chunk = group("Grass")
	for iz = chunkStart, math.min(chunkStart + rowsPerChunk, nz) - 1 do
		for ix = 0, nx - 1 do
			local color = if (ix + iz) % 2 == 0 then C.grassA else C.grassB
			part(chunk, "Tile", Vector3.new(TILE, 1, TILE), Vector3.new(x0 + ix * TILE + TILE / 2, 0.5, z0 + iz * TILE + TILE / 2), color)
		end
	end
	chunk.Parent = forest
	if not forest.Parent then
		forest.Parent = workspaceMap
	end
	task.wait()
end

-- 2. Sti fra spawn til porten (jord, 12 studs bred, lige over græsset)
local path = group("Path")
part(path, "Path", Vector3.new(12, 1, DEPTH - 8), Vector3.new(ORIGIN.X, 0.6, z0 + (DEPTH - 8) / 2), C.dirt)
path.Parent = forest

-- 3. Bjerget i terrasser bagerst med hulen (porten) i midten
local mountain = group("Mountain")
local backZ = z0 + DEPTH -- bjergets forkant
local tiers = { { h = 20, d = 24 }, { h = 32, d = 18 }, { h = 44, d = 14 } }
local zFront = backZ
for i, t in tiers do
	local zc = zFront + t.d / 2
	if i == 1 then
		-- forreste terrasse har hulen: bygget af venstre, højre og en bjælke over åbningen
		local gateW, gateH = 24, 16
		local sideW = (WIDTH - gateW) / 2
		part(mountain, "CliffLeft", Vector3.new(sideW, t.h, t.d), Vector3.new(ORIGIN.X - gateW / 2 - sideW / 2, 1 + t.h / 2, zc), C.cliff)
		part(mountain, "CliffRight", Vector3.new(sideW, t.h, t.d), Vector3.new(ORIGIN.X + gateW / 2 + sideW / 2, 1 + t.h / 2, zc), C.cliff)
		part(mountain, "CliffOverGate", Vector3.new(gateW, t.h - gateH, t.d), Vector3.new(ORIGIN.X, 1 + gateH + (t.h - gateH) / 2, zc), C.cliff)
		-- mørk hule bag åbningen (bagvæg og loft), så den ser dyb ud
		part(mountain, "CaveBack", Vector3.new(gateW, gateH, 2), Vector3.new(ORIGIN.X, 1 + gateH / 2, zFront + t.d - 1), C.caveDark, false)
		part(mountain, "CaveFloor", Vector3.new(gateW, 1, t.d), Vector3.new(ORIGIN.X, 0.5, zc), C.cliffDark)
		-- ramme om åbningen i mørk sten
		part(mountain, "GateFrameLeft", Vector3.new(2, gateH + 2, 2), Vector3.new(ORIGIN.X - gateW / 2 - 1, 1 + (gateH + 2) / 2, zFront - 1), C.cliffDark)
		part(mountain, "GateFrameRight", Vector3.new(2, gateH + 2, 2), Vector3.new(ORIGIN.X + gateW / 2 + 1, 1 + (gateH + 2) / 2, zFront - 1), C.cliffDark)
		part(mountain, "GateFrameTop", Vector3.new(gateW + 4, 2, 2), Vector3.new(ORIGIN.X, 1 + gateH + 1, zFront - 1), C.cliffDark)
		-- usynligt punkt, hvor dyrene kommer ud (AnimalStream bruger det)
		local gate = part(mountain, "AnimalGate", Vector3.new(gateW - 4, gateH - 2, 2), Vector3.new(ORIGIN.X, 1 + (gateH - 2) / 2, zFront + 4), C.caveDark, false)
		gate.Transparency = 1
		gate.CanCollide = false
		gate.CanQuery = false
		gate.CanTouch = false
		gate:SetAttribute("Biome", "Forest")
		CollectionService:AddTag(gate, "AnimalGate")
	else
		part(mountain, "Cliff" .. i, Vector3.new(WIDTH, t.h, t.d), Vector3.new(ORIGIN.X, 1 + t.h / 2, zc), C.cliff)
	end
	-- græskant på toppen, 1 stud tyk og 1 stud ud over kanten
	part(mountain, "GrassEdge" .. i, Vector3.new(WIDTH, 1, t.d + 1), Vector3.new(ORIGIN.X, 1 + t.h + 0.5, zc - 0.5), C.grassEdge)
	zFront += t.d
end
mountain.Parent = forest
task.wait()

-- 4. Skilt over porten (tekst i spillet er på engelsk)
local sign = group("GateSign")
local board = part(sign, "Board", Vector3.new(26, 5, 1), Vector3.new(ORIGIN.X, 1 + 16 + 4.5, backZ - 2.5), C.sign)
local gui = Instance.new("SurfaceGui")
gui.Face = Enum.NormalId.Front
gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
gui.PixelsPerStud = 40
gui.Parent = board
local label = Instance.new("TextLabel")
label.Size = UDim2.fromScale(1, 1)
label.BackgroundTransparency = 1
label.Text = "WILDWOOD FOREST"
label.TextScaled = true
label.Font = Enum.Font.FredokaOne
label.TextColor3 = Color3.new(1, 1, 1)
local stroke = Instance.new("UIStroke")
stroke.Thickness = 4
stroke.Color = Color3.new(0, 0, 0)
stroke.Parent = label
label.Parent = gui
-- skiltet vender mod spilleren (forsiden mod -z)
board.CFrame = CFrame.lookAt(board.Position, board.Position - Vector3.zAxis)
sign.Parent = forest

-- 5. Træer langs siderne (stamme + 2 forskudte kronekasser), ikke på stien
local trees = group("Trees")
local treeSpots = {
	Vector2.new(-60, 50), Vector2.new(-40, 90), Vector2.new(-64, 130), Vector2.new(-36, 170),
	Vector2.new(60, 60), Vector2.new(42, 104), Vector2.new(64, 144), Vector2.new(38, 182),
}
for i, s in treeSpots do
	local t = group("Tree" .. i)
	local base = Vector3.new(ORIGIN.X + s.X, 1, s.Y)
	part(t, "Trunk", Vector3.new(4, 12, 4), base + Vector3.new(0, 6, 0), C.trunk)
	part(t, "Crown1", Vector3.new(14, 8, 14), base + Vector3.new(0, 15, 0), C.leaves)
	part(t, "Crown2", Vector3.new(10, 6, 10), base + Vector3.new(2, 22, -2), C.leavesLight)
	t.Parent = trees
end
trees.Parent = forest
task.wait()

-- 6. Hegn i begge sider (stolper hver 6. stud + 2 rækværk)
local fences = group("Fences")
for _, side in { -1, 1 } do
	local x = ORIGIN.X + side * (WIDTH / 2 - 2)
	local fence = group(if side < 0 then "FenceLeft" else "FenceRight")
	for z = z0 + 3, backZ - 3, 6 do
		part(fence, "Post", Vector3.new(2, 6, 2), Vector3.new(x, 1 + 3, z), C.fence)
	end
	local len = (backZ - 3) - (z0 + 3)
	part(fence, "RailLow", Vector3.new(1, 1, len), Vector3.new(x, 1 + 2.5, z0 + 3 + len / 2), C.fence)
	part(fence, "RailHigh", Vector3.new(1, 1, len), Vector3.new(x, 1 + 4.5, z0 + 3 + len / 2), C.fence)
	fence.Parent = fences
end
fences.Parent = forest

game:GetService("ChangeHistoryService"):SetWaypoint("M1: greybox af Wildwood Forest med porten")
local n = 0
for _, d in forest:GetDescendants() do
	if d:IsA("BasePart") then
		n += 1
	end
end
return ("Wildwood Forest bygget: %d dele"):format(n)
