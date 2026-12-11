--!strict
-- Wildwood Forest v3, trin 1: jorden, stien, søen og spawn bygges forfra (ejernes liste 10. dec. aften).
-- Køres ÉN gang i Studio (MCP execute_luau). Den gamle jord, sti og sø flyttes til ServerStorage.Backup_WildwoodForest_v2.
--  * Jorden er et gitter af 4x4-felter i hele studs (top i y = 1), samlet til få store Parts pr. farve.
--  * Stien er en del af jorden (samme højde) – ikke tynde plader ovenpå, der overlapper og flimrer.
--  * Ingen to Parts fylder det samme sted: felter, hvor noget andet har sin top i y = 1 (fx hulens gulv), springes over.
--  * Lave græsbakker (1 stud) væk fra stien, søen, hulen og spawn.
--  * Søen er gravet ned i jorden: bund + vand uden flader i samme plan, og en kant af sten i hele studs.
--  * Jorden går helt frem til spawn, så den grå plade ikke ses; SpawnLocation løftes op på græsset.
--  * Ceratosaurus_Test (gammel test-dino fra Studio, usynlige meshes = de "små firkanter" ved spawn) flyttes til ServerStorage.

local ServerStorage = game:GetService("ServerStorage")
local forest = workspace.Map.WildwoodForest
assert(not forest:FindFirstChild("GroundV3"), "Jord v3 findes allerede")

local XW, Z0, Z1 = 120, 32, 296
local ZSPAWN = -24 -- jorden starter her (spawn er i 0, 0)
local CELL = 4
local GROUND = 1
local POND = Vector2.new(76, 150)
local POND_R = 17
local rng = Random.new(20261211)

local C = {
	grass = { Color3.fromRGB(84, 168, 60), Color3.fromRGB(96, 182, 68), Color3.fromRGB(108, 194, 76) },
	hill = Color3.fromRGB(116, 200, 82),
	dirt = Color3.fromRGB(132, 94, 60),
	dirtDark = Color3.fromRGB(112, 78, 50),
	stone = { Color3.fromRGB(120, 124, 116), Color3.fromRGB(100, 104, 98) },
	moss = Color3.fromRGB(86, 150, 60),
	bed = Color3.fromRGB(40, 96, 110),
	water = Color3.fromRGB(64, 150, 220),
}

local function pathX(z: number): number -- samme sti som før (fra byg_wildwood_forest.luau)
	local fade = math.clamp((Z1 - 24 - z) / 60, 0, 1)
	return math.floor(18 * math.sin((z - Z0) / 55) * fade + 0.5)
end

local function part(parent: Instance, name: string, x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, color: Color3, studs: boolean?): Part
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

-- 0. Backup ------------------------------------------------------------------------------------
local backup = ServerStorage:FindFirstChild("Backup_WildwoodForest_v2") or Instance.new("Folder")
backup.Name = "Backup_WildwoodForest_v2"
backup.Parent = ServerStorage
for _, name in { "Ground", "Path", "Pond" } do
	local m = forest:FindFirstChild(name)
	if m then
		m.Parent = backup
	end
end
local cera = workspace:FindFirstChild("Ceratosaurus_Test")
if cera then
	cera.Parent = backup
end
task.wait()

-- 1. Hvad er hvert felt? ----------------------------------------------------------------------
local IX0, IX1 = (-XW - 8) // CELL, (XW + 8) // CELL - 1
local IZ0, IZ1 = ZSPAWN // CELL, Z1 // CELL - 1
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include
overlap.FilterDescendantsInstances = { forest }

-- felter, hvor en anden Part har sin top i y = 1 (ville flimre med jordens top)
local function blocked(x: number, z: number): boolean
	for _, p in workspace:GetPartBoundsInBox(CFrame.new(x + CELL / 2, 0.5, z + CELL / 2), Vector3.new(CELL - 0.2, 0.6, CELL - 0.2), overlap) do
		local top = p.Position.Y + p.Size.Y / 2
		if math.abs(top - GROUND) < 0.05 and p.Size.Y < 4 then
			return true
		end
	end
	return false
end

local kind: { [number]: { [number]: string } } = {} -- "g1".."g3", "d1", "d2", "pond", "skip"
local hill: { [number]: { [number]: boolean } } = {}
local stoneRing: { { x: number, z: number } } = {}
for ix = IX0, IX1 do
	kind[ix] = {}
	hill[ix] = {}
	for iz = IZ0, IZ1 do
		local x, z = ix * CELL, iz * CELL
		local cx, cz = x + CELL / 2, z + CELL / 2
		local d = (Vector2.new(cx, cz) - POND).Magnitude
		local k: string
		if d < POND_R then
			k = "pond"
		elseif blocked(x, z) then
			k = "skip"
		else
			local px = pathX(cz)
			local wob = if math.noise(cz / 18, 1.7) > 0.2 then CELL else 0 -- stien er lidt bredere nogle steder
			if cz < Z1 - 20 and cx > px - 6 - wob and cx < px + 6 then
				k = if math.noise(cx / 20, cz / 20, 5.5) > 0.2 then "d2" else "d1"
			else
				local n = math.noise(cx / 56, cz / 56, 0.37)
				k = if n > 0.25 then "g3" elseif n < -0.2 then "g1" else "g2"
				if d < POND_R + 3.5 then
					table.insert(stoneRing, { x = x, z = z })
				end
				local h = math.noise(cx / 40, cz / 40, 3.3)
				local farFromPath = math.abs(cx - px) > 14
				if h > 0.42 and farFromPath and d > POND_R + 8 and cz > Z0 + 12 and cz < Z1 - 40 and math.abs(cx) < XW - 40 then
					hill[ix][iz] = true
				end
			end
		end
		kind[ix][iz] = k
	end
end
task.wait()

-- 2. Saml ens felter til store rektangler (færre Parts) ------------------------------------------
local function rects(test: (number, number) -> boolean): { { ix0: number, iz0: number, ix1: number, iz1: number } }
	local used: { [number]: { [number]: boolean } } = {}
	local out = {}
	for iz = IZ0, IZ1 do
		for ix = IX0, IX1 do
			used[ix] = used[ix] or {}
			if test(ix, iz) and not used[ix][iz] then
				local ex = ix
				while ex + 1 <= IX1 and test(ex + 1, iz) and not (used[ex + 1] and used[ex + 1][iz]) do
					ex += 1
				end
				local ez = iz
				local ok = true
				while ok and ez + 1 <= IZ1 do
					for xx = ix, ex do
						if not test(xx, ez + 1) or (used[xx] and used[xx][ez + 1]) then
							ok = false
							break
						end
					end
					if ok then
						ez += 1
					end
				end
				for xx = ix, ex do
					used[xx] = used[xx] or {}
					for zz = iz, ez do
						used[xx][zz] = true
					end
				end
				table.insert(out, { ix0 = ix, iz0 = iz, ix1 = ex, iz1 = ez })
			end
		end
	end
	return out
end

local ground = Instance.new("Model")
ground.Name = "GroundV3"
local path = Instance.new("Model")
path.Name = "Path"
local colors = { g1 = C.grass[1], g2 = C.grass[2], g3 = C.grass[3], d1 = C.dirt, d2 = C.dirtDark }
for key, color in colors do
	local parent = if key:sub(1, 1) == "d" then path else ground
	for _, r in rects(function(ix, iz) return kind[ix][iz] == key end) do
		part(parent, if parent == path then "Dirt" else "Grass", r.ix0 * CELL, 0, r.iz0 * CELL, (r.ix1 + 1) * CELL, GROUND, (r.iz1 + 1) * CELL, color)
	end
	task.wait()
end
-- bakker: ét lag på 1 stud
for _, r in rects(function(ix, iz) return hill[ix][iz] == true end) do
	part(ground, "Hill", r.ix0 * CELL, GROUND, r.iz0 * CELL, (r.ix1 + 1) * CELL, GROUND + 1, (r.iz1 + 1) * CELL, C.hill)
end
ground.Name = "Ground"
ground.Parent = forest
path.Parent = forest
task.wait()

-- 3. Søen: bund og vand gravet ned i jorden + stenkant ----------------------------------------
local pond = Instance.new("Model")
pond.Name = "Pond"
for _, r in rects(function(ix, iz) return kind[ix][iz] == "pond" end) do
	local x0, z0, x1, z1 = r.ix0 * CELL, r.iz0 * CELL, (r.ix1 + 1) * CELL, (r.iz1 + 1) * CELL
	part(pond, "Bed", x0, 0, z0, x1, 0.5, z1, C.bed)
	-- vandet starter inde i bunden (0.4) og slutter under græsset (0.9): ingen flader i samme plan
	local w = part(pond, "Water", x0, 0.4, z0, x1, 0.9, z1, C.water, false)
	w.Material = Enum.Material.Glass
	w.Transparency = 0.3
	w.CanCollide = false
	w.CastShadow = false
end
-- stenkant: sten på 1-2 studs i hele felter rundt om vandet (nogle med mos på toppen), med små huller
local stoneOverlap = OverlapParams.new()
stoneOverlap.FilterType = Enum.RaycastFilterType.Include
stoneOverlap.FilterDescendantsInstances = { forest.Cliffs }
for i, s in stoneRing do
	local free = #workspace:GetPartBoundsInBox(CFrame.new(s.x + 2, 2, s.z + 2), Vector3.new(3.8, 1.6, 3.8), stoneOverlap) == 0
	if free and math.noise(s.x / 9, s.z / 9, 2.2) > -0.35 then
		local h = if math.noise(s.x / 7, s.z / 7, 9.1) > 0.1 then 2 else 1
		local col = C.stone[(i % 2) + 1]
		part(pond, "Stone", s.x, GROUND, s.z, s.x + CELL, GROUND + h, s.z + CELL, col)
		if h == 1 and math.noise(s.x / 11, s.z / 11, 4.4) > 0.25 then
			part(pond, "Moss", s.x, GROUND + 1, s.z, s.x + CELL, GROUND + 2, s.z + CELL, C.moss)
		end
	end
end
pond.Parent = forest
task.wait()

-- 4. Spawn op på græsset ------------------------------------------------------------------------
local spawnLoc = workspace:FindFirstChild("SpawnLocation") :: BasePart?
if spawnLoc then
	spawnLoc.Position = Vector3.new(spawnLoc.Position.X, GROUND + spawnLoc.Size.Y / 2, spawnLoc.Position.Z)
end

game:GetService("ChangeHistoryService"):SetWaypoint("Wildwood Forest v3: ny jord, sti og sø")
local function count(m: Instance): number
	local n = 0
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end
return ("ok: jord %d Parts, sti %d, sø %d (stenkant %d felter)"):format(count(ground), count(path), count(pond), #stoneRing)
