--!strict
-- Wildwood Forest v3, trin 3b: stil props (stil B, skillen stud-voxel-props) ud på jorden. Kan køres igen:
-- de props, der står der, fjernes (de er kun kopier af skabelonerne i ServerStorage.Props.Forest) og stilles ud igen.
-- Steder: hvor den oprindelige pynt stod (backup i ServerStorage.Backup_WildwoodForest_Props.Plants), så stien,
-- søen og hulen er fri. FÆRRE props end før (ejernes ønske). Regler:
--  * hele studs og drejet i 90°-trin, så studs flugter med banen
--  * aldrig på stien, i søen eller ved vandfaldet
--  * hele propen på flad jord (ikke halvt oppe på en bakke)
--  * afstand imellem; to kampesten ved hulens indgang
-- Bagefter: kør tools/skov_v3_4_flimmer.luau (den fjerner ikke props – se Status, hvis en prop rammer noget).

local ServerStorage = game:GetService("ServerStorage")
local forest = workspace.Map.WildwoodForest
local templates = ServerStorage:WaitForChild("Props"):WaitForChild("Forest")
local rng = Random.new(20261211)

local oldProps = forest:FindFirstChild("Props")
if oldProps then
	oldProps:Destroy()
end
local plants = ServerStorage:WaitForChild("Backup_WildwoodForest_Props"):WaitForChild("Plants")
local spots: { { kind: string, x: number, z: number } } = {}
for _, m in plants:GetChildren() do
	if m:IsA("Model") and m.Name ~= "Bits" then
		local cf = m:GetBoundingBox()
		table.insert(spots, { kind = m.Name, x = cf.Position.X, z = cf.Position.Z })
	end
end
local props = Instance.new("Model")
props.Name = "Props"
props.Parent = forest

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { forest.Ground, forest.Cliffs, forest.Path, forest.Pond }
local blockParams = RaycastParams.new()
blockParams.FilterType = Enum.RaycastFilterType.Include
blockParams.FilterDescendantsInstances = { forest.Path, forest.Pond, forest.Waterfall }
local POND = Vector2.new(76, 150)
local OFFSETS = { Vector2.zero, Vector2.new(1, 0), Vector2.new(-1, 0), Vector2.new(0, 1), Vector2.new(0, -1) }

local function bad(x: number, z: number, r: number): boolean
	if (Vector2.new(x, z) - POND).Magnitude < 17 + r + 3 then
		return true
	end
	for _, o in OFFSETS do
		if workspace:Raycast(Vector3.new(x + o.X * r, 250, z + o.Y * r), Vector3.new(0, -400, 0), blockParams) then
			return true
		end
	end
	return false
end

local function groundY(x: number, z: number, r: number): number?
	local first: number? = nil
	for _, o in OFFSETS do
		local hit = workspace:Raycast(Vector3.new(x + o.X * r, 250, z + o.Y * r), Vector3.new(0, -400, 0), rayParams)
		if not hit or not hit.Instance:IsDescendantOf(forest.Ground) then
			return nil
		end
		local y = math.floor(hit.Position.Y + 0.5)
		if first and y ~= first then
			return nil
		end
		first = y
	end
	return first
end

local chosen: { { x: number, z: number, r: number } } = {}
local counts: { [string]: number } = {}
local function place(name: string, x: number, z: number, r: number): boolean
	x, z = math.round(x), math.round(z)
	for _, c in chosen do
		if (Vector2.new(c.x, c.z) - Vector2.new(x, z)).Magnitude < r + c.r + 4 then
			return false
		end
	end
	if bad(x, z, r * 0.7) then
		return false
	end
	local y = groundY(x, z, r * 0.6)
	if not y then
		return false
	end
	local m = (templates:FindFirstChild(name) :: Model):Clone()
	m:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, rng:NextInteger(0, 3) * math.pi / 2, 0))
	m.Parent = props
	table.insert(chosen, { x = x, z = z, r = r })
	counts[name] = (counts[name] or 0) + 1
	return true
end

place("Boulder", -31, 275, 6)
place("Boulder", 31, 275, 6)
local plan = {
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
	for i = #cands, 2, -1 do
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
game:GetService("ChangeHistoryService"):SetWaypoint("Wildwood Forest v3: props stillet ud")
local list, total = {}, 0
for k, v in counts do
	table.insert(list, k .. "=" .. v)
	total += v
end
table.sort(list)
return ("ok: %d props: %s"):format(total, table.concat(list, ", "))
