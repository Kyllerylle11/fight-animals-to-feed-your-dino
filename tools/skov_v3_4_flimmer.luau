--!strict
-- Wildwood Forest v3, trin 4: find og ret flimmer (z-fighting) – køres efter trin 1-3 og efter større ændringer.
-- Flimmer = to Parts med forskellig farve/materiale har en flade i PRÆCIS samme plan, der overlapper.
-- Retning: den mindste af de to dele skrumpes 0,04 stud ind på den flade (studs flytter sig ikke synligt).
-- Props og vulkanen springes over: deres kasser overlapper kun inde i propen (skjult) eller med samme farve.
-- Ingen dele slettes. Returnerer, hvor mange der blev rettet, og hvor mange der er tilbage (bør være 0).

local forest = workspace.Map.WildwoodForest
local axes = { "X", "Y", "Z" }

local function aabb(d: BasePart): (Vector3, Vector3)
	local cf = d.CFrame
	local half = (cf.RightVector * d.Size.X + cf.UpVector * d.Size.Y + cf.LookVector * d.Size.Z) / 2
	half = Vector3.new(math.abs(half.X), math.abs(half.Y), math.abs(half.Z))
	return cf.Position - half, cf.Position + half
end

type Entry = { p: BasePart, lo: Vector3, hi: Vector3 }
type Conflict = { A: Entry, B: Entry, axis: string, side: string }

local function scan(): { Conflict }
	local parts: { Entry } = {}
	for _, d in forest:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 and (not d:IsA("Part") or (d :: Part).Shape == Enum.PartType.Block)
			and not (forest:FindFirstChild("Props") and d:IsDescendantOf(forest.Props))
			and not (forest:FindFirstChild("Volcano") and d:IsDescendantOf(forest.Volcano)) then
			local lo, hi = aabb(d)
			table.insert(parts, { p = d, lo = lo, hi = hi })
		end
	end
	local buckets: { [string]: { number } } = {}
	for i, e in parts do
		for ai, a in axes do
			for _, side in { "lo", "hi" } do
				local v = if side == "lo" then (e.lo :: any)[a] else (e.hi :: any)[a]
				local key = ai .. side .. string.format("%.2f", v)
				buckets[key] = buckets[key] or {}
				table.insert(buckets[key], i)
			end
		end
	end
	local out: { Conflict } = {}
	for key, list in buckets do
		local ai = tonumber(key:sub(1, 1)) :: number
		local o1, o2 = axes[(ai % 3) + 1], axes[((ai + 1) % 3) + 1]
		for i = 1, #list do
			for j = i + 1, #list do
				local A, B = parts[list[i]], parts[list[j]]
				local w1 = math.min((A.hi :: any)[o1], (B.hi :: any)[o1]) - math.max((A.lo :: any)[o1], (B.lo :: any)[o1])
				local w2 = math.min((A.hi :: any)[o2], (B.hi :: any)[o2]) - math.max((A.lo :: any)[o2], (B.lo :: any)[o2])
				if w1 > 0.05 and w2 > 0.05 and (A.p.Color ~= B.p.Color or A.p.Material ~= B.p.Material or A.p.Transparency ~= B.p.Transparency) then
					table.insert(out, { A = A, B = B, axis = axes[ai], side = key:sub(2, 3) })
				end
			end
		end
	end
	return out
end

local fixed = 0
for _ = 1, 3 do -- et par runder: en rettet flade kan ramme en ny nabo
	local list = scan()
	if #list == 0 then
		break
	end
	local done: { [string]: boolean } = {}
	for _, c in list do
		local small = if c.A.p.Size.Magnitude <= c.B.p.Size.Magnitude then c.A else c.B
		local d = small.p
		local k = d:GetDebugId() .. c.axis .. c.side
		if not done[k] then
			done[k] = true
			local axisVec = Vector3.new(if c.axis == "X" then 1 else 0, if c.axis == "Y" then 1 else 0, if c.axis == "Z" then 1 else 0)
			local cf = d.CFrame
			local la = "X"
			for _, pr in { { cf.RightVector, "X" }, { cf.UpVector, "Y" }, { cf.LookVector, "Z" } } do
				if math.abs((pr[1] :: Vector3):Dot(axisVec)) > 0.99 then
					la = pr[2] :: string
				end
			end
			d.Size -= Vector3.new(if la == "X" then 0.04 else 0, if la == "Y" then 0.04 else 0, if la == "Z" then 0.04 else 0)
			d.CFrame += axisVec * (if c.side == "lo" then 0.02 else -0.02)
			fixed += 1
		end
	end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Wildwood Forest: flimmer rettet")
return ("rettet %d flader, tilbage %d"):format(fixed, #scan())
