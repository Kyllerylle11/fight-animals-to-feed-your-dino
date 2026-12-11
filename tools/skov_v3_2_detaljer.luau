--!strict
-- Wildwood Forest v3, trin 2 (efter skov_v3_1_jord.luau). Køres ÉN gang i Studio.
--  * Vandfaldet kommer ud af en kilde (mørk åbning med stenramme) højt oppe i højre klippe og løber ned ad
--    klippetrinnene til søen: lodret vand foran hver klippeside, et tyndt lag vand hen over hvert trin.
--    Formen findes med stråler (raycasts), så den passer til klippen.
--  * De to gamle fakler ved hulen (TorchPole/TorchFlame) skiftes ud med Torch-prop'en (stil B).
--  * Hulens indgang: lag af sort, halvgennemsigtigt "mørke", der bliver tættere indad, så det ser ud,
--    som om det bliver mørkere og mørkere inde i hulen.
-- Det gamle flyttes til ServerStorage.Backup_WildwoodForest_v2 (intet slettes).

local ServerStorage = game:GetService("ServerStorage")
local forest = workspace.Map.WildwoodForest
local backup = ServerStorage:WaitForChild("Backup_WildwoodForest_v2")
assert(not forest:FindFirstChild("Waterfall"), "Vandfaldet v3 findes allerede")

local WATER = Color3.fromRGB(64, 150, 220)
local DARK = Color3.fromRGB(26, 20, 16)
local STONE = Color3.fromRGB(100, 104, 98)
local STONE_LIGHT = Color3.fromRGB(128, 132, 124)

local function box(parent: Instance, name: string, x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, color: Color3, studs: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = Vector3.new(x1 - x0, y1 - y0, z1 - z0)
	p.CFrame = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	p.Color = color
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Plastic
	if studs ~= false then
		p.MaterialVariant = "Studs"
	end
	p.Parent = parent
	return p
end
local function water(parent: Instance, name: string, x0: number, y0: number, z0: number, x1: number, y1: number, z1: number): Part
	local w = box(parent, name, x0, y0, z0, x1, y1, z1, WATER, false)
	w.Material = Enum.Material.Glass
	w.Transparency = 0.25
	w.CanCollide = false
	w.CanQuery = false
	w.CanTouch = false
	w.CastShadow = false
	return w
end

-- 1. Vandfaldet ----------------------------------------------------------------------------------
local fall = Instance.new("Model")
fall.Name = "Waterfall"
local Z, ZW = 150, 3 -- midten og halv bredde (6 studs bredt)
local rocks = RaycastParams.new()
rocks.FilterType = Enum.RaycastFilterType.Include
rocks.FilterDescendantsInstances = { forest.Cliffs }
local landing = RaycastParams.new()
landing.FilterType = Enum.RaycastFilterType.Include
landing.FilterDescendantsInstances = { forest.Cliffs, forest.Ground, forest.Pond }

-- kilden: find klippesiden højt oppe og byg en mørk åbning med stenramme og en sten-tud
local SPRING_Y = 33
local faceHit = workspace:Raycast(Vector3.new(40, SPRING_Y + 2, Z), Vector3.new(120, 0, 0), rocks)
assert(faceHit, "Fandt ikke højre klippe ved vandfaldet")
local fx = math.floor(faceHit.Position.X + 0.5)
box(fall, "SpringDark", fx - 0.5, SPRING_Y, Z - ZW, fx + 2, SPRING_Y + 5, Z + ZW, DARK)
box(fall, "SpringFrame", fx - 1.5, SPRING_Y + 5, Z - ZW - 1, fx + 1, SPRING_Y + 7, Z + ZW + 1, STONE)
box(fall, "SpringFrame", fx - 1.5, SPRING_Y, Z - ZW - 1, fx + 1, SPRING_Y + 5, Z - ZW, STONE_LIGHT)
box(fall, "SpringFrame", fx - 1.5, SPRING_Y, Z + ZW, fx + 1, SPRING_Y + 5, Z + ZW + 1, STONE_LIGHT)
box(fall, "SpringLip", fx - 3, SPRING_Y - 1, Z - ZW - 1, fx + 1, SPRING_Y, Z + ZW + 1, STONE)
water(fall, "Flow", fx - 3, SPRING_Y, Z - ZW, fx - 0.5, SPRING_Y + 0.6, Z + ZW)

-- løb ned ad trinnene: fald lodret, løb hen over trinnet til kanten, fald igen ... til søen
local x, top = fx - 3, SPRING_Y + 0.6
local steps = 0
local bottomY = 0.9
while steps < 8 do
	steps += 1
	local hit = workspace:Raycast(Vector3.new(x - 0.6, top - 0.1, Z), Vector3.new(0, -200, 0), landing)
	if not hit then
		break
	end
	local land = hit.Position.Y
	local onRock = hit.Instance:IsDescendantOf(forest.Cliffs)
	if not onRock then
		-- søen (eller jorden): vandet ender lige under vandoverfladen
		bottomY = if hit.Instance:IsDescendantOf(forest.Pond) then 0.6 else land
		water(fall, "Fall", x - 1.2, bottomY, Z - ZW, x, top, Z + ZW)
		break
	end
	water(fall, "Fall", x - 1.2, land, Z - ZW, x, top, Z + ZW)
	-- find trinnets kant (hvor strålen ned ikke længere rammer trinnet)
	local ex = x - 1.2
	while ex > x - 40 do
		local h = workspace:Raycast(Vector3.new(ex - 0.5, land + 0.5, Z), Vector3.new(0, -2, 0), rocks)
		if not h then
			break
		end
		ex -= 1
	end
	water(fall, "Flow", ex, land, Z - ZW, x - 1.2, land + 0.6, Z + ZW)
	x, top = ex, land + 0.6
end
-- tåge, hvor vandet rammer søen
local mistPart = water(fall, "Splash", x - 2, bottomY, Z - ZW, x, bottomY + 0.3, Z + ZW)
mistPart.Transparency = 0.6
local mistAt = Instance.new("Attachment")
mistAt.Parent = mistPart
local mist = Instance.new("ParticleEmitter")
mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
mist.Color = ColorSequence.new(Color3.fromRGB(230, 245, 255))
mist.Size = NumberSequence.new(3, 8)
mist.Transparency = NumberSequence.new(0.6, 1)
mist.Lifetime = NumberRange.new(1.5, 2.5)
mist.Rate = 12
mist.Speed = NumberRange.new(2, 4)
mist.SpreadAngle = Vector2.new(60, 60)
mist.Parent = mistAt
fall.Parent = forest
task.wait()

-- 2. Faklerne ved hulen ---------------------------------------------------------------------------
local gate = forest.CaveGate
local torches = ServerStorage:WaitForChild("Props"):WaitForChild("Forest"):WaitForChild("Torch")
local oldTorches = backup:FindFirstChild("CaveGateTorches") or Instance.new("Folder")
oldTorches.Name = "CaveGateTorches"
oldTorches.Parent = backup
local torchSpots: { Vector3 } = {}
for _, c in gate:GetChildren() do
	if c.Name == "TorchPole" and c:IsA("BasePart") then
		table.insert(torchSpots, c.Position)
	end
	if c.Name == "TorchPole" or c.Name == "TorchFlame" then
		c.Parent = oldTorches
	end
end
local groundOnly = RaycastParams.new()
groundOnly.FilterType = Enum.RaycastFilterType.Include
groundOnly.FilterDescendantsInstances = { forest.Ground, forest.Path, gate }
for _, p in torchSpots do
	local hit = workspace:Raycast(Vector3.new(p.X, 60, p.Z), Vector3.new(0, -100, 0), groundOnly)
	local y = if hit then math.floor(hit.Position.Y + 0.5) else 1
	local t = torches:Clone()
	t:PivotTo(CFrame.new(math.round(p.X), y, math.round(p.Z)))
	t.Parent = gate
end
task.wait()

-- 3. Mørke i hulens indgang -------------------------------------------------------------------------
-- åbningen findes ud fra hulens sider, loft og gulv; lagene står mellem åbningen og hulens bagvæg
local sides, roof, floor, back = {}, nil :: BasePart?, nil :: BasePart?, nil :: BasePart?
for _, c in gate:GetChildren() do
	if c:IsA("BasePart") then
		if c.Name == "CaveSide" then
			table.insert(sides, c)
		elseif c.Name == "CaveRoof" then
			roof = c
		elseif c.Name == "CaveFloor" then
			floor = c
		elseif c.Name == "CaveBack" then
			back = c
		end
	end
end
assert(#sides == 2 and roof and floor and back, "Fandt ikke hulens sider/loft/gulv/bagvæg")
local innerX = math.min(math.abs(sides[1].Position.X), math.abs(sides[2].Position.X)) - sides[1].Size.X / 2
local y0 = floor.Position.Y + floor.Size.Y / 2
local y1 = roof.Position.Y - roof.Size.Y / 2
local zFront = math.min(sides[1].Position.Z - sides[1].Size.Z / 2, roof.Position.Z - roof.Size.Z / 2)
local zBack = back.Position.Z - back.Size.Z / 2
local dark = Instance.new("Model")
dark.Name = "CaveDarkness"
local layers = { { 0.06, 0.8 }, { 0.14, 0.68 }, { 0.24, 0.55 }, { 0.38, 0.4 }, { 0.55, 0.25 }, { 0.75, 0.1 } }
for i, l in layers do
	local z = zFront + (zBack - zFront) * l[1]
	local d = box(dark, "Dark" .. i, -innerX + 0.05, y0 + 0.05, z - 0.1, innerX - 0.05, y1 - 0.05, z + 0.1, Color3.new(0, 0, 0), false)
	d.Material = Enum.Material.SmoothPlastic
	d.Transparency = l[2]
	d.CanCollide = false
	d.CanQuery = false
	d.CanTouch = false
	d.CastShadow = false
end
dark.Parent = gate

game:GetService("ChangeHistoryService"):SetWaypoint("Wildwood Forest v3: vandfald, fakler, hule-mørke")
return ("ok: vandfald fra x=%d y=%d ned i %d trin; %d fakler; mørke-lag %d (z %.1f-%.1f, bredde %.1f, højde %.1f-%.1f)"):format(
	fx, SPRING_Y, steps, #torchSpots, #layers, zFront, zBack, innerX * 2, y0, y1)
