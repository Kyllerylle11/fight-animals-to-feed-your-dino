--!strict
-- M1, trin 2 (version 2): Wildwood Forest som en forhistorisk dal fra dinosaurernes tid.
-- Erstatter den første greybox (10. dec.: "det ser ikke særligt godt ud" – Frederik gav referencebilleder).
-- Mønstre fra referencerne (ikke kopieret): en dal omgivet af høje, takkede klippeterrasser med græs på toppen,
-- jord i studs med naturlige pletter, mange slags blok-planter, store sten, små blokke på jorden.
-- Dinosaur-tiden: araukarier (kæmpe nåletræer), træbregner, cykas-palmer, bregner, padderokker, en sø med vandfald,
-- en rygende vulkan i baggrunden og en rede med æg. Hulen/porten i bjerget bagerst, hvor dyrene kommer ud.
-- Kortet ejes af placen (Team Create) – scriptet ligger i Git, så det kan bygges igen ens. Køres én gang i Studio.

local MaterialService = game:GetService("MaterialService")
local CollectionService = game:GetService("CollectionService")

local STUD_COLOR = "rbxassetid://77058607977776"
local STUD_NORMAL = "rbxassetid://78731707412206"

-- Dalen: x fra -XW til XW, z fra Z0 til Z1. Spawn ligger syd for dalen (z = 0). Jorden er 1 stud tyk (top i y = 1)
local XW, Z0, Z1 = 120, 32, 296
local TILE = 8
local GROUND = 1
local rng = Random.new(20261210)

local C = {
	grass = { Color3.fromRGB(84, 168, 60), Color3.fromRGB(96, 182, 68), Color3.fromRGB(108, 194, 76), Color3.fromRGB(74, 150, 52) },
	dirt = Color3.fromRGB(132, 94, 60),
	dirtDark = Color3.fromRGB(112, 78, 50),
	stone = { Color3.fromRGB(120, 124, 110), Color3.fromRGB(104, 110, 98), Color3.fromRGB(128, 120, 106), Color3.fromRGB(96, 102, 92), Color3.fromRGB(138, 122, 100), Color3.fromRGB(116, 102, 86) },
	stoneDark = Color3.fromRGB(78, 74, 68),
	bone = Color3.fromRGB(232, 222, 196),
	berry = { Color3.fromRGB(200, 40, 60), Color3.fromRGB(120, 60, 170) },
	moss = { Color3.fromRGB(86, 150, 60), Color3.fromRGB(72, 132, 52) },
	caveDark = Color3.fromRGB(26, 20, 16),
	bark = Color3.fromRGB(98, 66, 44),
	barkDark = Color3.fromRGB(78, 52, 36),
	needle = { Color3.fromRGB(46, 108, 52), Color3.fromRGB(58, 126, 60) },
	leaf = { Color3.fromRGB(62, 140, 50), Color3.fromRGB(80, 160, 58), Color3.fromRGB(52, 122, 46) },
	frond = Color3.fromRGB(92, 172, 64),
	fern = Color3.fromRGB(110, 190, 72),
	horsetail = Color3.fromRGB(120, 160, 70),
	water = Color3.fromRGB(64, 150, 220),
	waterBed = Color3.fromRGB(40, 96, 110),
	lava = Color3.fromRGB(255, 112, 32),
	volcano = { Color3.fromRGB(74, 60, 52), Color3.fromRGB(88, 70, 58), Color3.fromRGB(64, 52, 46) },
	flowers = { Color3.fromRGB(236, 110, 170), Color3.fromRGB(250, 214, 70), Color3.fromRGB(245, 245, 235), Color3.fromRGB(190, 120, 230) },
	egg = Color3.fromRGB(238, 226, 196),
	eggSpot = Color3.fromRGB(150, 120, 90),
	sign = Color3.fromRGB(176, 124, 72),
}

-- ---------------------------------------------------------------------------------------------
-- Hjælpere
-- ---------------------------------------------------------------------------------------------
if not MaterialService:FindFirstChild("Studs") then
	local v = Instance.new("MaterialVariant")
	v.Name = "Studs"
	v.BaseMaterial = Enum.Material.Plastic
	v.ColorMap = STUD_COLOR
	v.NormalMap = STUD_NORMAL
	v.StudsPerTile = 1
	v.Parent = MaterialService
end

local map = workspace:FindFirstChild("Map") or Instance.new("Folder")
map.Name = "Map"
map.Parent = workspace
assert(not map:FindFirstChild("WildwoodForest"), "Wildwood Forest findes allerede")
local forest = Instance.new("Model")
forest.Name = "WildwoodForest"
forest.Parent = map

local function pick<T>(list: { T }): T
	return list[rng:NextInteger(1, #list)]
end

-- solid = kan man stå på (stammer, sten, klipper, jord). Pynt (blade, blomster) går man igennem
local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, solid: boolean?, studs: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Plastic
	if studs ~= false then
		p.MaterialVariant = "Studs"
	end
	if solid == false then
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
	end
	p.Parent = parent
	return p
end

-- kasse ud fra hjørner (hele studs)
local function box(parent: Instance, name: string, x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, color: Color3, solid: boolean?): Part
	local size = Vector3.new(x1 - x0, y1 - y0, z1 - z0)
	return part(parent, name, size, CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), color, solid)
end

local function group(name: string, parent: Instance?): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local function pathX(z: number): number -- stien slynger sig fra spawn og ender midt for hulen
	local fade = math.clamp((Z1 - 24 - z) / 60, 0, 1)
	return math.floor(18 * math.sin((z - Z0) / 55) * fade + 0.5)
end

local FOSSIL_Z = 120 -- skelettet ligger på flad jord ved siden af stien
local FOSSIL_X = pathX(FOSSIL_Z) - 20
local POND = Vector3.new(76, 0, 150)
local POND_R = 17
local CAVE_W, CAVE_H = 28, 22

local function nearPath(x: number, z: number, margin: number): boolean
	return math.abs(x - pathX(z)) < margin
end
local function inPond(x: number, z: number, margin: number): boolean
	return (Vector2.new(x, z) - Vector2.new(POND.X, POND.Z)).Magnitude < POND_R + margin
end

-- ---------------------------------------------------------------------------------------------
-- 1. Jorden: studs med naturlige grønne pletter (ikke skaktern), lave græs-terrasser og jordpletter
-- ---------------------------------------------------------------------------------------------
local ground = group("Ground", forest)
for tz = Z0, Z1 - TILE, TILE do
	local row = group("Row", nil)
	for tx = -XW - 8, XW + 8 - TILE, TILE do
		local cx, cz = tx + TILE / 2, tz + TILE / 2
		local n = math.noise(cx / 60, cz / 60, 0.37)
		local shade = C.grass[math.clamp(math.floor((n + 0.6) * 3) + 1, 1, 4)]
		local dirtNoise = math.noise(cx / 35, cz / 35, 7.1)
		local color = if dirtNoise > 0.42 then C.dirt else shade
		box(row, "Tile", tx, 0, tz, tx + TILE, GROUND, tz + TILE, color)
		-- lave terrasser (1-2 studs), ikke på stien, i søen eller ved hulen
		local hill = math.noise(cx / 45, cz / 45, 3.3)
		local nearFossil = (Vector2.new(cx, cz) - Vector2.new(FOSSIL_X, FOSSIL_Z)).Magnitude < 18
		if hill > 0.38 and not nearPath(cx, cz, 14) and not inPond(cx, cz, 8) and not nearFossil and cz < Z1 - 30 then
			box(row, "Hill", tx, GROUND, tz, tx + TILE, GROUND + 1, tz + TILE, C.grass[if hill > 0.5 then 1 else 4])
			if hill > 0.55 then
				box(row, "Hill", tx + 2, GROUND + 1, tz + 2, tx + TILE - 2, GROUND + 2, tz + TILE - 2, C.grass[2])
			end
		end
	end
	row.Parent = ground
	task.wait()
end

-- takket kant mod spawn-pladen, så dalen ikke starter med en lige linje
local edge = group("Edge", ground)
local depth = 1
for x = -XW - 8, XW + 4, 4 do
	depth = math.clamp(depth + rng:NextInteger(-1, 1), 0, 3)
	for d = 1, depth do
		local n = math.noise((x + 2) / 60, (Z0 - 4 * d + 2) / 60, 0.37)
		box(edge, "Tile", x, 0, Z0 - 4 * d, x + 4, GROUND, Z0 - 4 * (d - 1), C.grass[math.clamp(math.floor((n + 0.6) * 3) + 1, 1, 4)])
	end
end
task.wait()

-- jordens højde ét sted (bruges til at stille planter præcist på terrasserne)
local groundRay = RaycastParams.new()
groundRay.FilterType = Enum.RaycastFilterType.Include
groundRay.FilterDescendantsInstances = { ground }
local function groundAt(x: number, z: number): number
	local hit = workspace:Raycast(Vector3.new(x, 40, z), Vector3.new(0, -60, 0), groundRay)
	return if hit then hit.Position.Y else GROUND
end

-- stien: jordfliser på 4×4, lidt uregelmæssig
local path = group("Path", forest)
for z = Z0 - 12, Z1 - 20, 4 do
	local x = pathX(z)
	for dx = -6, 2, 4 do
		local jitter = if rng:NextNumber() < 0.25 then 4 else 0
		-- foran dalen ligger stien direkte på spawn-pladen, så den går helt ned
		box(path, "Dirt", x + dx - (if rng:NextNumber() < 0.5 then jitter else 0), if z < Z0 then 0 else GROUND, z, x + dx + 4, GROUND + 0.2, z + 4, if rng:NextNumber() < 0.3 then C.dirtDark else C.dirt)
	end
end
task.wait()

-- slyngplanter og buske (bruges på klipper, bjerget og i dalen)
local function vines(parent: Instance, x: number, z: number, topY: number, maxLen: number, axis: string)
	-- hænger lodret ned fra topY langs en klippeside. axis = "x" (siden vender i x) eller "z"
	for _ = 1, rng:NextInteger(1, 3) do
		local len = rng:NextInteger(3, math.max(3, maxLen))
		local off = rng:NextInteger(-2, 2)
		local px = if axis == "z" then x + off else x
		local pz = if axis == "z" then z else z + off
		part(parent, "Vine", Vector3.new(1, len, 1), CFrame.new(px, topY - len / 2, pz), pick(C.leaf), false)
		if rng:NextNumber() < 0.5 then -- et blad ud fra slyngplanten
			part(parent, "Leaf", Vector3.new(2, 1, 2), CFrame.new(px, topY - len + 1, pz), pick(C.leaf), false)
		end
	end
end

local function bush(parent: Instance, at: Vector3, big: boolean?)
	local m = group("Bush", nil)
	local s = if big then rng:NextInteger(5, 7) else rng:NextInteger(3, 5)
	for i = 1, rng:NextInteger(2, 4) do
		local size = Vector3.new(s + rng:NextInteger(-1, 1), s - 1, s + rng:NextInteger(-1, 1))
		local off = Vector3.new(rng:NextInteger(-2, 2), size.Y / 2 + (if i > 2 then 1 else 0), rng:NextInteger(-2, 2))
		part(m, "Leaves", size, CFrame.new(at + off), pick(C.leaf), false)
	end
	if rng:NextNumber() < 0.4 then -- bær
		local color = pick(C.berry)
		for _ = 1, rng:NextInteger(3, 5) do
			part(m, "Berry", Vector3.new(1, 1, 1), CFrame.new(at + Vector3.new(rng:NextInteger(-s // 2, s // 2), s - 0.5, rng:NextInteger(-s // 2, s // 2))), color, false)
		end
	end
	m.Parent = parent
end

-- ---------------------------------------------------------------------------------------------
-- 2. Klippevæggene: takkede terrasser i sten med græs på hvert trin (venstre, højre og bagved)
-- ---------------------------------------------------------------------------------------------
local walls = group("Cliffs", forest)
local function cliffColumn(parent: Instance, side: number, z0: number, z1: number)
	-- side = -1 (venstre, x < 0) eller 1 (højre). Indersiden vender mod dalen
	local inner = XW - 32 + rng:NextInteger(0, 6)
	local outer = XW + 12
	local y = GROUND
	local tiers = rng:NextInteger(3, 5)
	for i = 1, tiers do
		local h = rng:NextInteger(8, 14)
		local xa, xb = inner, outer
		local stone = pick(C.stone)
		local face = side * xa -- klippesiden, der vender mod dalen
		if side < 0 then
			box(parent, "Rock", -xb, y, z0, -xa, y + h, z1, stone)
			box(parent, "Moss", -xb, y + h, z0, -xa + 1, y + h + 1, z1, pick(C.moss))
		else
			box(parent, "Rock", xa, y, z0, xb, y + h, z1, stone)
			box(parent, "Moss", xa - 1, y + h, z0, xb, y + h + 1, z1, pick(C.moss))
		end
		if rng:NextNumber() < 0.55 then
			vines(parent, face - side * 0.5, rng:NextInteger(z0 + 2, z1 - 2), y + h, h - 1, "x")
		end
		if rng:NextNumber() < 0.4 then
			bush(parent, Vector3.new(face + side * rng:NextInteger(2, 4), y + h + 1, rng:NextInteger(z0 + 3, z1 - 3)))
		end
		y += h + 1
		inner += rng:NextInteger(4, 8)
	end
end
for _, side in { -1, 1 } do
	local wall = group(if side < 0 then "CliffLeft" else "CliffRight", nil)
	for z = Z0 + 4, Z1 - 12, 12 do
		cliffColumn(wall, side, z, z + 12)
	end
	wall.Parent = walls
	task.wait()
end
-- bagvæggen (bjerget) med hulen i midten
local back = group("Mountain", walls)
local zBack = Z1 - 12
for x = -XW - 12, XW, 12 do
	if x > -48 and x < 36 then -- her står bjerget med hulen
		continue
	end
	local y, inner = GROUND, zBack + rng:NextInteger(0, 4)
	for _ = 1, rng:NextInteger(4, 6) do
		local h = rng:NextInteger(9, 15)
		box(back, "Rock", x, y, inner, x + 12, y + h, zBack + 40, pick(C.stone))
		box(back, "Moss", x, y + h, inner - 1, x + 12, y + h + 1, zBack + 40, pick(C.moss))
		if rng:NextNumber() < 0.5 then
			vines(back, rng:NextInteger(x + 2, x + 10), inner - 0.5, y + h, h - 1, "z")
		end
		y += h + 1
		inner += rng:NextInteger(3, 7)
	end
end
task.wait()

-- ---------------------------------------------------------------------------------------------
-- 3. Hulen (porten), hvor dyrene strømmer ud: stor, mørk åbning med sten, slyngplanter og fakler
-- ---------------------------------------------------------------------------------------------
local cave = group("CaveGate", forest)
local cx0, cx1 = -CAVE_W / 2, CAVE_W / 2
local cz = zBack
local caveTop = GROUND + CAVE_H
-- bjerget om hulen: første trin har åbningen; de næste trin går tilbage og bliver smallere (som klipperne)
local tier0 = caveTop + 6
box(cave, "Rock", cx0 - 22, GROUND, cz - 2, cx0, tier0, cz + 40, pick(C.stone))
box(cave, "Rock", cx1, GROUND, cz - 2, cx1 + 22, tier0, cz + 40, pick(C.stone))
box(cave, "Rock", cx0, caveTop, cz - 2, cx1, tier0, cz + 40, pick(C.stone))
box(cave, "Moss", cx0 - 22, tier0, cz - 3, cx1 + 22, tier0 + 1, cz + 40, pick(C.moss))
vines(cave, rng:NextInteger(cx0 - 20, cx0 - 4), cz - 2.5, tier0, 12, "z")
vines(cave, rng:NextInteger(cx1 + 4, cx1 + 20), cz - 2.5, tier0, 12, "z")
local ty, tz, half = tier0 + 1, cz + 3, 34
for _ = 1, 4 do
	local h = rng:NextInteger(9, 13)
	local l, r = -half + rng:NextInteger(0, 4), half - rng:NextInteger(0, 4)
	box(cave, "Rock", l, ty, tz, r, ty + h, cz + 40, pick(C.stone))
	box(cave, "Moss", l, ty + h, tz - 1, r, ty + h + 1, cz + 40, pick(C.moss))
	vines(cave, rng:NextInteger(l + 3, r - 3), tz - 0.5, ty + h, h - 1, "z")
	if rng:NextNumber() < 0.6 then
		bush(cave, Vector3.new(rng:NextInteger(l + 4, r - 4), ty + h + 1, tz + 3))
	end
	ty += h + 1
	tz += rng:NextInteger(4, 6)
	half -= rng:NextInteger(5, 8)
end
-- mørk stenramme om åbningen
box(cave, "Frame", cx0 - 2, GROUND, cz - 3, cx0, caveTop + 2, cz - 2, C.stoneDark)
box(cave, "Frame", cx1, GROUND, cz - 3, cx1 + 2, caveTop + 2, cz - 2, C.stoneDark)
box(cave, "Frame", cx0, caveTop, cz - 3, cx1, caveTop + 2, cz - 2, C.stoneDark)
-- indersiden: mørkt loft, gulv og bagvæg
box(cave, "CaveFloor", cx0, 0, cz, cx1, GROUND, cz + 40, C.caveDark)
box(cave, "CaveBack", cx0, GROUND, cz + 30, cx1, caveTop, cz + 32, C.caveDark)
box(cave, "CaveRoof", cx0, caveTop - 1, cz + 2, cx1, caveTop, cz + 30, C.caveDark)
box(cave, "CaveSide", cx0, GROUND, cz + 2, cx0 + 1, caveTop - 1, cz + 30, C.caveDark)
box(cave, "CaveSide", cx1 - 1, GROUND, cz + 2, cx1, caveTop - 1, cz + 30, C.caveDark)
-- store sten på jorden ved siden af åbningen (tre i hver side, så åbningen er fri)
for i = 0, 5 do
	local side = if i % 2 == 0 then 1 else -1
	local k = i // 2
	local s = rng:NextInteger(5, 8)
	local rx = side * (CAVE_W / 2 + 7 + s / 2 + k * 3)
	part(cave, "Boulder", Vector3.new(s, s, s), CFrame.new(rx, GROUND + s / 2 - 0.5, cz - 3 - k * 4) * CFrame.Angles(0, math.rad(rng:NextInteger(-12, 12)), 0), pick(C.stone))
end
-- slyngplanter, der hænger ned over åbningen (går man igennem)
for x = cx0 + 2, cx1 - 2, 3 do
	local len = rng:NextInteger(3, 9)
	part(cave, "Vine", Vector3.new(1, len, 1), CFrame.new(x + 0.5, caveTop - len / 2, cz - 3.5), pick(C.leaf), false)
end
-- fakler i hver side (neon uden studs + lys + ild)
for _, side in { -1, 1 } do
	local x = side * (CAVE_W / 2 + 4)
	part(cave, "TorchPole", Vector3.new(1, 8, 1), CFrame.new(x, GROUND + 4, cz - 4), C.bark)
	local flame = part(cave, "TorchFlame", Vector3.new(2, 2, 2), CFrame.new(x, GROUND + 9, cz - 4), C.lava, false, false)
	flame.Material = Enum.Material.Neon
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 170, 90)
	light.Range = 18
	light.Brightness = 2
	light.Parent = flame
	local fire = Instance.new("Fire")
	fire.Size = 3
	fire.Heat = 6
	fire.Parent = flame
end
-- usynligt punkt, hvor dyrene kommer ud (AnimalStream bruger tagget "AnimalGate")
local gate = part(cave, "AnimalGate", Vector3.new(CAVE_W - 6, CAVE_H - 4, 2), CFrame.new(0, GROUND + (CAVE_H - 4) / 2, cz + 6), C.caveDark, false, false)
gate.Transparency = 1
gate:SetAttribute("Biome", "Forest")
CollectionService:AddTag(gate, "AnimalGate")
-- skilt på pæle ved siden af hulen (tekst i spillet er på engelsk)
local signModel = group("GateSign", cave)
local sx, sz = -CAVE_W / 2 - 16, cz - 18
part(signModel, "Post", Vector3.new(1, 10, 1), CFrame.new(sx - 6, GROUND + 5, sz), C.bark)
part(signModel, "Post", Vector3.new(1, 10, 1), CFrame.new(sx + 6, GROUND + 5, sz), C.bark)
local board = part(signModel, "Board", Vector3.new(16, 5, 1), CFrame.lookAt(Vector3.new(sx, GROUND + 8, sz - 1), Vector3.new(sx, GROUND + 8, sz - 10)), C.sign)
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
stroke.Parent = label
label.Parent = gui
task.wait()

-- ---------------------------------------------------------------------------------------------
-- 4. Søen med vandfald fra højre klippe
-- ---------------------------------------------------------------------------------------------
local pond = group("Pond", forest)
local flat = CFrame.Angles(0, 0, math.rad(90)) -- cylinderens akse lodret
local bed = part(pond, "Bed", Vector3.new(0.2, POND_R * 2, POND_R * 2), CFrame.new(POND.X, GROUND + 0.1, POND.Z) * flat, C.waterBed, true, false)
bed.Shape = Enum.PartType.Cylinder
local water = part(pond, "Water", Vector3.new(0.6, POND_R * 2, POND_R * 2), CFrame.new(POND.X, GROUND + 0.5, POND.Z) * flat, C.water, false, false)
water.Shape = Enum.PartType.Cylinder
water.Material = Enum.Material.SmoothPlastic
water.Transparency = 0.35
for i = 0, 15 do -- sten langs kanten
	local a = i / 16 * math.pi * 2
	local r = POND_R + 1
	local s = rng:NextInteger(2, 4)
	part(pond, "Stone", Vector3.new(s, rng:NextInteger(1, 2), s), CFrame.new(POND.X + math.cos(a) * r, GROUND + 0.5, POND.Z + math.sin(a) * r) * CFrame.Angles(0, a, 0), pick(C.stone))
end
local fall = part(pond, "Waterfall", Vector3.new(6, 36, 2), CFrame.new(XW - 34, GROUND + 18, POND.Z), C.water, false, false)
fall.Material = Enum.Material.SmoothPlastic
fall.Transparency = 0.3
local mist = Instance.new("ParticleEmitter")
mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
mist.Color = ColorSequence.new(Color3.fromRGB(230, 245, 255))
mist.Size = NumberSequence.new(3, 8)
mist.Transparency = NumberSequence.new(0.6, 1)
mist.Lifetime = NumberRange.new(1.5, 2.5)
mist.Rate = 12
mist.Speed = NumberRange.new(2, 4)
mist.SpreadAngle = Vector2.new(60, 60)
local mistAt = Instance.new("Attachment")
mistAt.Position = Vector3.new(0, -17, 0)
mistAt.Parent = fall
mist.Parent = mistAt
task.wait()

-- ---------------------------------------------------------------------------------------------
-- 5. Vulkanen i baggrunden (ryger, lava i krateret og ned ad siden)
-- ---------------------------------------------------------------------------------------------
local volcano = group("Volcano", forest)
local VX, VZ = -70, 470
local vy = 0
local tiers = 11
for i = 0, tiers - 1 do
	local w = 200 - i * 16
	local h = 14
	local rot = if i % 2 == 0 then 0 else math.rad(45)
	part(volcano, "Slope", Vector3.new(w, h, w), CFrame.new(VX, vy + h / 2, VZ) * CFrame.Angles(0, rot, 0), C.volcano[i % 3 + 1])
	vy += h
end
local crater = part(volcano, "Lava", Vector3.new(30, 2, 30), CFrame.new(VX, vy - 0.5, VZ), C.lava, false, false)
crater.Material = Enum.Material.Neon
local glow = Instance.new("PointLight")
glow.Color = C.lava
glow.Range = 60
glow.Brightness = 3
glow.Parent = crater
local smoke = Instance.new("ParticleEmitter")
smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
smoke.Color = ColorSequence.new(Color3.fromRGB(70, 66, 64), Color3.fromRGB(150, 146, 140))
smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 12), NumberSequenceKeypoint.new(1, 40) })
smoke.Transparency = NumberSequence.new(0.2, 1)
smoke.Lifetime = NumberRange.new(8, 12)
smoke.Rate = 4
smoke.Speed = NumberRange.new(8, 12)
smoke.SpreadAngle = Vector2.new(15, 15)
smoke.Parent = crater
-- lavastriber som trapper ned ad den forreste side: på hvert trin, lige foran det næste trin
local function frontExtent(i: number, d: number): number
	local w = 200 - i * 16
	return if i % 2 == 0 then w / 2 else w / math.sqrt(2) - math.abs(d)
end
for _, d in { -14, 12 } do
	for i = 2, tiers - 2 do
		local here, nextOne = frontExtent(i, d), frontExtent(i + 1, d)
		if here - nextOne > 4 then
			local z = VZ - (here + nextOne) / 2
			local streak = part(volcano, "LavaStreak", Vector3.new(4, 1, here - nextOne - 1), CFrame.new(VX + d, (i + 1) * 14 + 0.4, z), C.lava, false, false)
			streak.Material = Enum.Material.Neon
		end
	end
end
task.wait()

-- ---------------------------------------------------------------------------------------------
-- 6. Planter og sten fra dinosaurernes tid
-- ---------------------------------------------------------------------------------------------
local plants = group("Plants", forest)

local function araucaria(at: Vector3) -- kæmpe nåletræ med vandrette lag
	local m = group("Araucaria", nil)
	local h = rng:NextInteger(28, 40)
	part(m, "Trunk", Vector3.new(3, h, 3), CFrame.new(at + Vector3.new(0, h / 2, 0)), C.bark)
	local layers = rng:NextInteger(4, 6)
	for i = 1, layers do
		local y = h - (layers - i) * 5
		local w = 6 + (layers - i) * 4
		local rot = if i % 2 == 0 then math.rad(45) else 0
		part(m, "Needles", Vector3.new(w, 2, w), CFrame.new(at + Vector3.new(0, y, 0)) * CFrame.Angles(0, rot, 0), pick(C.needle), false)
	end
	part(m, "Top", Vector3.new(3, 3, 3), CFrame.new(at + Vector3.new(0, h + 2, 0)), pick(C.needle), false)
	m.Parent = plants
end

local function jungleTree(at: Vector3) -- bredt løvtræ med flere kroner og lianer
	local m = group("JungleTree", nil)
	local h = rng:NextInteger(14, 20)
	part(m, "Trunk", Vector3.new(4, h, 4), CFrame.new(at + Vector3.new(0, h / 2, 0)), C.barkDark)
	part(m, "Root", Vector3.new(7, 2, 7), CFrame.new(at + Vector3.new(0, 1, 0)), C.barkDark)
	for _ = 1, rng:NextInteger(4, 6) do
		local off = Vector3.new(rng:NextInteger(-7, 7), h + rng:NextInteger(-2, 5), rng:NextInteger(-7, 7))
		local s = rng:NextInteger(9, 15)
		part(m, "Crown", Vector3.new(s, rng:NextInteger(5, 8), s), CFrame.new(at + off), pick(C.leaf), false)
	end
	for _ = 1, 3 do
		local off = Vector3.new(rng:NextInteger(-8, 8), 0, rng:NextInteger(-8, 8))
		local len = rng:NextInteger(4, 9)
		part(m, "Liana", Vector3.new(1, len, 1), CFrame.new(at + off + Vector3.new(0, h - 3 - len / 2, 0)), C.leaf[3], false)
	end
	m.Parent = plants
end

local function frondCrown(m: Model, top: Vector3, count: number, len: number, tilt: number, color: Color3)
	for i = 0, count - 1 do
		local yaw = i / count * math.pi * 2 + rng:NextNumber() * 0.3
		local cf = CFrame.new(top) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(tilt), 0, 0) * CFrame.new(0, 0, -len / 2)
		part(m, "Frond", Vector3.new(1.4, 0.6, len), cf, color, false)
	end
end

local function treeFern(at: Vector3) -- træbregne: tynd stamme og en paraply af blade
	local m = group("TreeFern", nil)
	local h = rng:NextInteger(8, 13)
	part(m, "Trunk", Vector3.new(2, h, 2), CFrame.new(at + Vector3.new(0, h / 2, 0)), C.barkDark)
	frondCrown(m, at + Vector3.new(0, h, 0), 8, rng:NextInteger(7, 10), -25, C.frond)
	m.Parent = plants
end

local function cycad(at: Vector3) -- cykas: tyk, kort stamme med stive blade
	local m = group("Cycad", nil)
	part(m, "Trunk", Vector3.new(3, 3, 3), CFrame.new(at + Vector3.new(0, 1.5, 0)), C.bark)
	part(m, "Trunk", Vector3.new(3, 2, 3), CFrame.new(at + Vector3.new(0, 4, 0)) * CFrame.Angles(0, math.rad(45), 0), C.barkDark)
	frondCrown(m, at + Vector3.new(0, 5, 0), 10, rng:NextInteger(5, 7), 30, C.leaf[2])
	m.Parent = plants
end

local function fern(at: Vector3) -- bregne på jorden
	local m = group("Fern", nil)
	frondCrown(m, at + Vector3.new(0, 0.5, 0), rng:NextInteger(5, 7), rng:NextInteger(3, 5), 30, C.fern)
	m.Parent = plants
end

local function horsetails(at: Vector3) -- padderokker: lodrette stængler med mørke ringe
	local m = group("Horsetail", nil)
	for _ = 1, rng:NextInteger(4, 6) do
		local p = at + Vector3.new(rng:NextInteger(-2, 2), 0, rng:NextInteger(-2, 2))
		local h = rng:NextInteger(4, 9)
		part(m, "Stalk", Vector3.new(1, h, 1), CFrame.new(p + Vector3.new(0, h / 2, 0)), C.horsetail, false)
		for y = 2, h - 1, 2 do
			part(m, "Ring", Vector3.new(1.4, 0.4, 1.4), CFrame.new(p + Vector3.new(0, y, 0)), C.leaf[3], false)
		end
	end
	m.Parent = plants
end

local function flowers(at: Vector3)
	local m = group("Flowers", nil)
	local color = pick(C.flowers)
	for _ = 1, rng:NextInteger(5, 8) do
		part(m, "Petal", Vector3.new(1, 0.4, 1), CFrame.new(at + Vector3.new(rng:NextInteger(-3, 3), 0.2, rng:NextInteger(-3, 3))), color, false)
	end
	m.Parent = plants
end

local function boulder(at: Vector3)
	local m = group("Boulder", nil)
	local s = rng:NextInteger(5, 10)
	for i = 1, rng:NextInteger(2, 4) do
		local size = Vector3.new(s - i, s - i - rng:NextInteger(0, 2), s - i + rng:NextInteger(-1, 1))
		local off = Vector3.new(rng:NextInteger(-2, 2), size.Y / 2 + (i - 1) * 1.5, rng:NextInteger(-2, 2))
		part(m, "Rock", size, CFrame.new(at + off) * CFrame.Angles(0, math.rad(rng:NextInteger(0, 45)), 0), pick(C.stone))
	end
	part(m, "Moss", Vector3.new(s - 2, 0.5, s - 2), CFrame.new(at + Vector3.new(0, s - 1, 0)), pick(C.moss), false)
	m.Parent = plants
end

local function log(at: Vector3)
	local m = group("Log", nil)
	local yaw = math.rad(rng:NextInteger(0, 179))
	part(m, "Log", Vector3.new(3, 3, 12), CFrame.new(at + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, yaw, 0), C.barkDark)
	part(m, "Moss", Vector3.new(3.2, 0.6, 7), CFrame.new(at + Vector3.new(0, 3.2, 0)) * CFrame.Angles(0, yaw, 0), pick(C.moss), false)
	m.Parent = plants
end

local function nest(at: Vector3) -- dinosaur-rede med æg (passer til spillets æg)
	local m = group("Nest", nil)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		part(m, "Twigs", Vector3.new(4, 1.5, 2), CFrame.new(at + Vector3.new(math.cos(a) * 4, 0.75, math.sin(a) * 4)) * CFrame.Angles(0, -a, 0), C.bark)
	end
	for i = 1, 3 do
		local off = Vector3.new((i - 2) * 2.2, 2, rng:NextNumber() - 0.5)
		part(m, "Egg", Vector3.new(2, 3, 2), CFrame.new(at + off), C.egg)
		part(m, "Spot", Vector3.new(0.8, 0.8, 2.1), CFrame.new(at + off + Vector3.new(0.3, 0.4, 0)), C.eggSpot, false)
	end
	m.Parent = plants
end

local function fossil(at: Vector3, yaw: number) -- et stort skelet halvt begravet i jorden
	local m = group("Fossil", nil)
	local base = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	local function bone(size: Vector3, x: number, y: number, z: number)
		part(m, "Bone", size, base * CFrame.new(x, y, z), C.bone, false)
	end
	part(m, "Dirt", Vector3.new(22, 0.3, 12), base * CFrame.new(0, 0.15, 0), C.dirtDark, false)
	-- rygsøjle: høj over brystkassen, ned mod halen og nakken
	local spine = { 0.5, 1.5, 3, 4.5, 5.5, 6, 6, 6, 5.5, 4.5, 3.5, 2.5 }
	for i, y in spine do
		bone(Vector3.new(1.6, 1.2, 1.2), -9 + (i - 1) * 1.6, y, 0)
	end
	-- ribben: buer fra rygsøjlen ned til jorden på begge sider
	for xi = -2, 3 do
		local x = xi * 1.6
		local topY = 5.2
		for _, sz in { -1, 1 } do
			bone(Vector3.new(0.8, 1, 1.2), x, topY - 0.5, sz * 1.4)
			bone(Vector3.new(0.8, 1.4, 1), x, topY - 2, sz * 2.8)
			bone(Vector3.new(0.8, 1.6, 1), x, topY - 3.8, sz * 3.4)
			bone(Vector3.new(0.8, 1, 1), x, 0.5, sz * 3.2)
		end
	end
	-- kraniet ved nakken, med mørke øjenhuller og tænder
	bone(Vector3.new(5, 3, 3.4), 9.5, 2, 0)
	bone(Vector3.new(3, 1.6, 2.6), 13, 1.3, 0)
	part(m, "EyeHole", Vector3.new(1.2, 1.2, 3.6), base * CFrame.new(10.2, 2.6, 0), C.caveDark, false, false)
	for t = 0, 2 do
		bone(Vector3.new(0.6, 0.8, 0.6), 11.6 + t * 1, 0.4, 1)
		bone(Vector3.new(0.6, 0.8, 0.6), 11.6 + t * 1, 0.4, -1)
	end
	m.Parent = plants
end

-- placering: tilfældigt, men ikke på stien, i søen, ved hulens åbning, eller oven i hinanden
local placed: { Vector3 } = {}
local function freeSpot(minDist: number, pathMargin: number, big: boolean?): Vector3?
	for _ = 1, 60 do
		local x = rng:NextInteger(-XW + 36, XW - 36)
		local z = rng:NextInteger(Z0 + 8, Z1 - 26)
		local ok = not nearPath(x, z, pathMargin) and not inPond(x, z, 4) and not (z > Z1 - 50 and math.abs(x) < 30)
			and not (big and z > Z1 - 95 and math.abs(x) < 46)
		if ok then
			for _, p in placed do
				if (Vector2.new(p.X, p.Z) - Vector2.new(x, z)).Magnitude < minDist then
					ok = false
					break
				end
			end
		end
		if ok then
			local v = Vector3.new(x, groundAt(x, z), z)
			table.insert(placed, v)
			return v
		end
	end
	return nil
end

-- skelettet først (det fylder), ved siden af stien halvvejs inde
fossil(Vector3.new(FOSSIL_X, groundAt(FOSSIL_X, FOSSIL_Z), FOSSIL_Z), math.rad(70))
table.insert(placed, Vector3.new(FOSSIL_X, 0, FOSSIL_Z))

local recipe: { { fn: (Vector3) -> (), n: number, dist: number, margin: number, big: boolean? } } = {
	{ fn = araucaria, n = 10, dist = 22, margin = 14, big = true },
	{ fn = jungleTree, n = 12, dist = 18, margin = 14, big = true },
	{ fn = treeFern, n = 16, dist = 11, margin = 10 },
	{ fn = cycad, n = 14, dist = 10, margin = 10 },
	{ fn = function(at: Vector3) bush(plants, at, rng:NextNumber() < 0.4) end, n = 26, dist = 7, margin = 8 },
	{ fn = boulder, n = 14, dist = 12, margin = 10 },
	{ fn = log, n = 5, dist = 12, margin = 10 },
	{ fn = horsetails, n = 10, dist = 8, margin = 8 },
	{ fn = fern, n = 30, dist = 6, margin = 7 },
	{ fn = flowers, n = 22, dist = 5, margin = 6 },
}
local counts = {}
for _, r in recipe do
	local c = 0
	for _ = 1, r.n do
		local at = freeSpot(r.dist, r.margin, r.big)
		if at then
			r.fn(at)
			c += 1
		end
	end
	table.insert(counts, c)
	task.wait()
end
local nx, nz = pathX(Z1 - 60) + 16, Z1 - 60
nest(Vector3.new(nx, groundAt(nx, nz), nz))

for _, side in { -1, 1 } do
	for z = Z0 + 10, Z1 - 30, 9 do
		if rng:NextNumber() < 0.6 then
			local x = side * (XW - 34 + rng:NextInteger(-1, 2))
			bush(plants, Vector3.new(x, groundAt(x, z), z + rng:NextInteger(-3, 3)), rng:NextNumber() < 0.5)
		end
	end
end
task.wait()

-- små blokke på jorden (jordklumper og sten), som i referencerne
local bits = group("Bits", plants)
for _ = 1, 60 do
	local x = rng:NextInteger(-XW + 34, XW - 34)
	local z = rng:NextInteger(Z0 + 4, Z1 - 24)
	if not inPond(x, z, 2) then
		local s = rng:NextInteger(1, 2)
		part(bits, "Bit", Vector3.new(s, s, s), CFrame.new(x, groundAt(x, z) + s / 2, z) * CFrame.Angles(0, math.rad(rng:NextInteger(0, 89)), 0), if rng:NextNumber() < 0.6 then C.dirtDark else pick(C.stone), false)
	end
end

-- ---------------------------------------------------------------------------------------------
-- 7. Indgangen fra spawn: to høje sten-søjler, der rammer dalen ind
-- ---------------------------------------------------------------------------------------------
local entrance = group("Entrance", forest)
for _, side in { -1, 1 } do
	local x = side * (XW - 34)
	local y = GROUND
	for i = 1, 4 do
		local s = 12 - i * 2
		local h = rng:NextInteger(7, 11)
		box(entrance, "Pillar", x - s / 2, y, Z0 - 2, x + s / 2, y + h, Z0 + s - 2, pick(C.stone))
		y += h
	end
	box(entrance, "Moss", x - 3, y, Z0 - 2, x + 3, y + 1, Z0 + 2, pick(C.moss))
end

game:GetService("ChangeHistoryService"):SetWaypoint("M1: Wildwood Forest v2 (dinosaur-tid)")
local n = 0
for _, d in forest:GetDescendants() do
	if d:IsA("BasePart") then
		n += 1
	end
end
return ("Wildwood Forest v2 bygget: %d dele, planter %s"):format(n, table.concat(counts, ","))
