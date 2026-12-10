--!strict
-- Wildwood Forest: skift den gamle pynt ud med props i stil B (skillen stud-voxel-props). Køres ÉN gang i Studio.
-- Ejernes ønske 10. dec.: behold banens form, fjern alle de gamle props, brug de nye, og FÆRRE props på kortet.
-- Kræver: ServerStorage.Props.Forest (bygget af test-modeller/props/forest/byg_forest_props.luau).
--
-- 1. Den gamle pynt flyttes (ikke slettes) til ServerStorage.Backup_WildwoodForest_Props:
--    Plants (træer, bregner, cykas, padderokker, blomster, sten, stammer, buske, rede, skelet, små blokke),
--    buske og lianer på klipperne og bjerget, og sten + buske ved hulen. Hulens lianer, skilt og fakler bliver.
-- 2. Nye props stilles på steder, hvor den gamle pynt stod (så stien, søen og hulen stadig er fri), med afstand
--    imellem, i hele studs og drejet i 90°-trin, så studs flugter med banen.
-- 3. Hver prop får tagget "SmashableProp" – PropService (server) og PropSmash (klient) smadrer og genskaber dem.

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local TAG = "SmashableProp"
local forest = workspace.Map.WildwoodForest
local templates = ServerStorage:WaitForChild("Props"):WaitForChild("Forest")
assert(not forest:FindFirstChild("Props"), "Props findes allerede – kør ikke scriptet to gange")
local rng = Random.new(20261210)

-- 1. Backup af den gamle pynt ------------------------------------------------------------------
local backup = ServerStorage:FindFirstChild("Backup_WildwoodForest_Props") or Instance.new("Folder")
backup.Name = "Backup_WildwoodForest_Props"
backup.Parent = ServerStorage

-- gem de gamle props' steder, før de flyttes: { type, x, z }
local spots: { { kind: string, x: number, z: number } } = {}
local plants = forest:FindFirstChild("Plants")
if plants then
	for _, m in plants:GetChildren() do
		if m:IsA("Model") and m.Name ~= "Bits" then
			local cf = m:GetBoundingBox()
			table.insert(spots, { kind = m.Name, x = cf.Position.X, z = cf.Position.Z })
		end
	end
	plants.Parent = backup
end

local moved = 0
local function stash(inst: Instance, from: string)
	local f = backup:FindFirstChild(from) or Instance.new("Folder")
	f.Name = from
	f.Parent = backup
	inst.Parent = f
	moved += 1
end
-- buske (Leaves/Berry) og lianer (Vine/Leaf) på klipperne og bjerget
for _, side in { "CliffLeft", "CliffRight", "Mountain" } do
	local cliff = forest.Cliffs:FindFirstChild(side)
	if cliff then
		for _, d in cliff:GetDescendants() do
			if d:IsA("BasePart") and (d.Name == "Leaves" or d.Name == "Berry" or d.Name == "Vine" or d.Name == "Leaf") then
				stash(d, side)
			end
		end
	end
end
-- sten og buske ved hulen (hulens lianer, skilt, fakler og AnimalGate bliver)
local gateSpots: { Vector3 } = {}
for _, c in forest.CaveGate:GetChildren() do
	if c.Name == "Boulder" or c.Name == "Bush" then
		if c.Name == "Boulder" and c:IsA("BasePart") then
			table.insert(gateSpots, c.Position)
		end
		stash(c, "CaveGate")
	end
end
task.wait()

-- 2. Nye props ---------------------------------------------------------------------------------
local props = Instance.new("Model")
props.Name = "Props"
props.Parent = forest

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { forest.Ground, forest.Cliffs, forest.Path }
local function groundY(x: number, z: number): number?
	local hit = workspace:Raycast(Vector3.new(x, 250, z), Vector3.new(0, -400, 0), rayParams)
	return if hit then math.floor(hit.Position.Y + 0.5) else nil
end

-- ikke på stien: tjek midten og fire punkter ud mod kanten
local pathParams = RaycastParams.new()
pathParams.FilterType = Enum.RaycastFilterType.Include
pathParams.FilterDescendantsInstances = { forest.Path }
local function onPath(x: number, z: number, r: number): boolean
	for _, o in { Vector2.zero, Vector2.new(r, 0), Vector2.new(-r, 0), Vector2.new(0, r), Vector2.new(0, -r) } do
		if workspace:Raycast(Vector3.new(x + o.X, 250, z + o.Y), Vector3.new(0, -400, 0), pathParams) then
			return true
		end
	end
	return false
end

local chosen: { { x: number, z: number, r: number } } = {}
local function free(x: number, z: number, r: number): boolean
	for _, c in chosen do
		if (Vector2.new(c.x, c.z) - Vector2.new(x, z)).Magnitude < r + c.r + 4 then
			return false
		end
	end
	return true
end

local counts: { [string]: number } = {}
local function place(name: string, x: number, z: number, r: number): boolean
	x, z = math.round(x), math.round(z)
	if not free(x, z, r) or onPath(x, z, r * 0.7) then
		return false
	end
	local y = groundY(x, z)
	if not y then
		return false
	end
	local m = templates[name]:Clone()
	m:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, rng:NextInteger(0, 3) * math.pi / 2, 0))
	CollectionService:AddTag(m, TAG)
	m.Parent = props
	table.insert(chosen, { x = x, z = z, r = r })
	counts[name] = (counts[name] or 0) + 1
	return true
end

-- sten ved hulen: to kampesten, én på hver side af åbningen
for _, side in { -1, 1 } do
	local best: Vector3? = nil
	for _, p in gateSpots do
		if math.sign(p.X) == side and (not best or p.Z < best.Z) then
			best = p
		end
	end
	if best then
		place("Boulder", best.X + side * 2, best.Z, 6)
	end
end

-- hvilke gamle props der giver plads til hvilke nye, hvor mange (færre end før) og hvor stor plads de skal have
local plan: { { name: string, from: { string }, n: number, r: number } } = {
	{ name = "OakTree", from = { "JungleTree", "Araucaria" }, n = 7, r = 9 },
	{ name = "PineTree", from = { "Araucaria", "JungleTree" }, n = 7, r = 8 },
	{ name = "Boulder", from = { "Boulder", "Log" }, n = 5, r = 7 },
	{ name = "Bush", from = { "Bush", "Cycad" }, n = 8, r = 8 },
	{ name = "Fern", from = { "TreeFern", "Cycad", "Fern" }, n = 5, r = 8 },
	{ name = "Mushroom", from = { "Flowers", "Horsetail", "Fern" }, n = 3, r = 6 },
	{ name = "Stump", from = { "Log", "Horsetail", "Flowers" }, n = 3, r = 5 },
	{ name = "Pebbles", from = { "Flowers", "Fern", "Horsetail" }, n = 4, r = 5 },
}
for _, p in plan do
	local cands = {}
	for _, s in spots do
		if table.find(p.from, s.kind) then
			table.insert(cands, s)
		end
	end
	for i = #cands, 2, -1 do -- bland (samme resultat hver gang)
		local j = rng:NextInteger(1, i)
		cands[i], cands[j] = cands[j], cands[i]
	end
	local n = 0
	for _, s in cands do
		if n >= p.n then
			break
		end
		if place(p.name, s.x, s.z, p.r) then
			n += 1
		end
	end
	task.wait()
end

game:GetService("ChangeHistoryService"):SetWaypoint("Wildwood Forest: nye props (stil B)")
local parts, total = 0, 0
for _, d in props:GetDescendants() do
	if d:IsA("BasePart") then
		parts += 1
	end
end
local list = {}
for k, v in counts do
	table.insert(list, k .. "=" .. v)
	total += v
end
table.sort(list)
return ("ok: %d props (%d Parts): %s | gamle props i backup: Plants + %d dele fra klipper/hule"):format(total, parts, table.concat(list, ", "), moved)
