--!strict
-- AnimalStream: vilde dyr strømmer ud af biomets port (hulen), mens mindst én spiller har en runde i biomet.
-- Arten vælges efter sjældenhed (Configs.Rarity), dyrene vandrer foran porten og slår igen, når en dino angriber dem.
-- Andre systemer: AnimalStream.get(id), AnimalStream.damage(id, amount, player) -> besejret?, AnimalStream.onDefeated(fn),
-- AnimalStream.onHitDino(fn) og AnimalStream.dinoOf (sættes af DinoController, så dyret kan finde angriberens dino).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Configs = require(Shared:WaitForChild("Configs"))
local DinoRig = require(script.Parent:WaitForChild("DinoRig"))
local HuntRound = require(script.Parent:WaitForChild("HuntRound"))

export type Animal = {
	id: number,
	model: Model,
	root: BasePart,
	align: AlignPosition,
	orient: AlignOrientation,
	biome: string,
	species: string,
	rarity: string,
	hp: number,
	maxHp: number,
	position: Vector3,
	facing: Vector3,
	goal: Vector3,
	pauseUntil: number,
	mode: string, -- "burst" (stormer ud af hulen), "wander", "flee"
	hop: number, -- fase til hop (kaniner)
	rootOffset: number,
	height: number,
	attacker: Player?,
	nextAttack: number,
	bar: Frame,
}

local AnimalStream = {}
AnimalStream.dinoOf = function(_player: Player): Model? return nil end

local RARITIES = { "Common", "Rare", "Epic", "Legendary" }
local animals: { [number]: Animal } = {}
local spawnTimers: { [string]: number } = {}
local nextId = 0
local folder: Folder
local defeatedHandlers: { (Animal, Player?) -> () } = {}
local hitHandlers: { (Player, number, Animal) -> () } = {}

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true

local function updateRayFilter()
	local list: { Instance } = { folder }
	local dinos = workspace:FindFirstChild("Dinos")
	if dinos then
		table.insert(list, dinos)
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	rayParams.FilterDescendantsInstances = list
end

local function groundY(x: number, z: number, fromY: number, fallback: number): number
	local hit = workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -60, 0), rayParams)
	return if hit then hit.Position.Y else fallback
end

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.new(0, 0, -1)
end

local function pickRarity(): string
	local total = 0
	for _, r in RARITIES do
		total += Configs.Rarity[r].Chance
	end
	local x = math.random() * total
	for _, r in RARITIES do
		x -= Configs.Rarity[r].Chance
		if x <= 0 then
			return r
		end
	end
	return "Common"
end

-- Et tilfældigt sted i "engen" foran porten (far = langt ude, når dyret stormer ud af hulen)
local function wanderPoint(gate: BasePart, cfg: any, far: boolean?): Vector3
	local look = flat(gate.CFrame.LookVector)
	local side = look:Cross(Vector3.yAxis)
	local fwd = cfg.WanderRadius * (if far then 0.45 + math.random() * 0.55 else 0.15 + math.random() * 0.85)
	local lat = (math.random() * 2 - 1) * cfg.WanderRadius * (if far then 0.6 else 0.5)
	return gate.Position + look * fwd + side * lat
end

local function speciesCfg(species: string): any
	return Configs.Animals[species] or Configs.Animals.Default
end

-- Nærmeste dino inden for radius: (afstand, model) – bruges til at flygte og til aggressive dyr
local function nearestDino(pos: Vector3, radius: number): (number, Model?)
	local best, bestModel = radius, nil
	local dinos = workspace:FindFirstChild("Dinos")
	if dinos then
		for _, d in dinos:GetChildren() do
			local root = d:IsA("Model") and d.PrimaryPart
			if root then
				local dist = ((root.Position - pos) * Vector3.new(1, 0, 1)).Magnitude
				if dist < best then
					best, bestModel = dist, d :: Model
				end
			end
		end
	end
	return best, bestModel
end

local function makeBar(a: Animal)
	local gui = Instance.new("BillboardGui")
	gui.Name = "AnimalBar"
	gui.Size = UDim2.fromOffset(110, 34)
	gui.StudsOffsetWorldSpace = Vector3.new(0, a.height - a.rootOffset + 1.2, 0)
	gui.MaxDistance = 90
	gui.AlwaysOnTop = false
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Size = UDim2.new(1, 0, 0, 18)
	name.Font = Enum.Font.FredokaOne
	name.TextScaled = true
	name.Text = a.species
	name.TextColor3 = Configs.Rarity[a.rarity].Color
	name.TextStrokeTransparency = 0
	name.Parent = gui
	local back = Instance.new("Frame")
	back.Position = UDim2.fromOffset(10, 21)
	back.Size = UDim2.new(1, -20, 0, 9)
	back.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	back.BorderSizePixel = 0
	back.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Parent = back
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(90, 220, 90)
	fill.BorderSizePixel = 0
	fill.Parent = back
	gui.Parent = a.root
	a.bar = fill
end

local function spawnAnimal(biome: string, gate: BasePart)
	local cfg = Configs.Biomes[biome]
	local rarity = pickRarity()
	local list = cfg.Animals[rarity]
	local species = list[math.random(1, #list)]
	local model = DinoRig.buildAnimal(species)
	nextId += 1
	local root = model.PrimaryPart :: BasePart
	local look = flat(gate.CFrame.LookVector)
	local start = gate.Position + look * 3
	local rootOffset = model:GetAttribute("RootOffset") :: number
	local position = Vector3.new(start.X, groundY(start.X, start.Z, gate.Position.Y, start.Y - 8) + rootOffset, start.Z)

	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local align = Instance.new("AlignPosition")
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	align.MaxForce = math.huge
	align.MaxVelocity = math.huge
	align.Responsiveness = 60
	align.Parent = root
	local orient = Instance.new("AlignOrientation")
	orient.Mode = Enum.OrientationAlignmentMode.OneAttachment
	orient.Attachment0 = attachment
	orient.MaxTorque = math.huge
	orient.MaxAngularVelocity = math.huge
	orient.Responsiveness = 20
	orient.Parent = root

	local a: Animal = {
		id = nextId,
		model = model,
		root = root,
		align = align,
		orient = orient,
		biome = biome,
		species = species,
		rarity = rarity,
		hp = cfg.AnimalHP,
		maxHp = cfg.AnimalHP,
		position = position,
		facing = look,
		goal = wanderPoint(gate, cfg, true),
		pauseUntil = 0,
		mode = "burst",
		hop = math.random() * 3,
		rootOffset = rootOffset,
		height = model:GetAttribute("HeightStuds") :: number,
		attacker = nil,
		nextAttack = 0,
		bar = nil :: any,
	}
	model.Name = species .. "_" .. a.id
	model:SetAttribute("AnimalId", a.id)
	model:SetAttribute("Rarity", rarity)
	model:SetAttribute("Biome", biome)
	model:SetAttribute("HP", a.hp)
	model:SetAttribute("MaxHP", a.maxHp)
	makeBar(a)
	model:PivotTo(CFrame.lookAt(position, position + look))
	align.Position = position
	orient.CFrame = CFrame.lookAt(Vector3.zero, look)
	model.Parent = folder
	root:SetNetworkOwner(nil)
	animals[a.id] = a
end

local function remove(a: Animal)
	animals[a.id] = nil
	a.model:Destroy()
end

local function countIn(biome: string): number
	local n = 0
	for _, a in animals do
		if a.biome == biome then
			n += 1
		end
	end
	return n
end

local function moveAnimal(a: Animal, dt: number, now: number)
	local cfg = Configs.Biomes[a.biome]
	local gate = HuntRound.gate(a.biome)
	local sp = speciesCfg(a.species)
	local target = a.goal
	local speed = sp.Speed * (if a.mode == "burst" then 1.5 else 0.75)
	if sp.Gait == "dart" and math.sin(now * 3 + a.id) > 0.5 then
		speed *= 1.8 -- egern piler af sted i små ryk
	end
	local stopAt = 0.5
	local dino: Model? = nil
	-- vilde dyr reagerer på dinoer: små dyr flygter, store (ulv, bjørn) går til angreb
	if not a.attacker and a.mode ~= "burst" then
		local dist, near = nearestDino(a.position, if sp.Aggro then cfg.AggroRadius else cfg.FleeRadius)
		local owner = near and Players:GetPlayerByUserId((near:GetAttribute("OwnerUserId") :: number?) or 0)
		if near and near.PrimaryPart and sp.Aggro and owner and HuntRound.biomeOf(owner) == a.biome then
			a.attacker = owner
		elseif near and near.PrimaryPart and sp.Flee and dist < cfg.FleeRadius then
			a.mode = "flee"
			a.pauseUntil = 0
			a.goal = a.position + flat(a.position - near.PrimaryPart.Position) * cfg.FleeRadius * 1.5
		end
	end
	if a.mode == "flee" then
		speed = sp.Speed * 1.3
	end
	-- angrebet: løb hen til angriberens dino og slå igen
	if a.attacker then
		if not a.attacker.Parent or not HuntRound.isActive(a.attacker) then
			a.attacker = nil
		else
			dino = AnimalStream.dinoOf(a.attacker)
			if not dino then
				a.attacker = nil
			end
		end
	end
	if dino and dino.PrimaryPart then
		local dpos = dino.PrimaryPart.Position
		local dh = (dino:GetAttribute("HeightStuds") :: number?) or 4
		-- i kamp: dyret cirkler lidt rundt om dinoen og springer frem og tilbage (kæmper imod)
		local away = flat(a.position - dpos)
		local around = away:Cross(Vector3.yAxis) * math.sin(now * 1.6 + a.id) * (dh * 0.6 + 2)
		target = dpos + around
		speed = sp.Speed
		stopAt = dh * 0.45 + a.height * 0.5 + math.max(0, math.sin(now * 3 + a.id)) * 1.5
		local d = (Vector3.new(dpos.X, 0, dpos.Z) - Vector3.new(a.position.X, 0, a.position.Z)).Magnitude
		if d <= stopAt + 1 and now >= a.nextAttack and a.attacker then
			a.nextAttack = now + cfg.AnimalAttackEvery
			a.model:SetAttribute("LastAttack", now) -- klienten kan vise et slag
			for _, fn in hitHandlers do
				task.spawn(fn, a.attacker, cfg.AnimalDamage, a)
			end
		end
	elseif now < a.pauseUntil then
		target = a.position
	end
	local here = Vector3.new(a.position.X, 0, a.position.Z)
	local offset = Vector3.new(target.X, 0, target.Z) - here
	local dist = offset.Magnitude
	local moved = Vector3.zero
	if dist > stopAt then
		moved = offset.Unit * math.min(dist - stopAt, speed * dt)
	elseif not dino and gate then
		-- nået målet: stå lidt og find så et nyt sted
		a.pauseUntil = now + (if a.mode == "burst" then 0 else math.random() * sp.Pause)
		a.mode = "wander"
		a.goal = wanderPoint(gate, cfg)
	end
	local nextFlat = here + moved
	local feetY = a.position.Y - a.rootOffset
	local y = groundY(nextFlat.X, nextFlat.Z, feetY + 3, feetY) + a.rootOffset
	a.position = Vector3.new(nextFlat.X, y, nextFlat.Z)
	-- kaniner hopper, når de bevæger sig (kun det synlige – a.position er altid på jorden)
	local lift = 0
	if sp.Gait == "hop" and moved.Magnitude > 1e-3 then
		a.hop += dt * sp.HopRate
		lift = math.abs(math.sin(a.hop)) * sp.HopHeight
	end
	if moved.Magnitude > 1e-3 then
		a.facing = flat(moved)
	elseif dino and dino.PrimaryPart then
		a.facing = flat(dino.PrimaryPart.Position - a.position)
	end
	a.align.Position = a.position + Vector3.new(0, lift, 0)
	a.orient.CFrame = CFrame.lookAt(Vector3.zero, a.facing)
end

local function step(dt: number)
	if not Configs.Flags.AnimalStream then
		return
	end
	local now = workspace:GetServerTimeNow()
	for biome, cfg in Configs.Biomes do
		local active = #HuntRound.playersIn(biome) > 0
		local gate = HuntRound.gate(biome)
		if not active or not gate then
			-- ingen runde i biomet: dyrene går tilbage i hulen (fjernes)
			for _, a in animals do
				if a.biome == biome then
					remove(a)
				end
			end
			spawnTimers[biome] = 0
			continue
		end
		spawnTimers[biome] = (spawnTimers[biome] or 0) - dt
		if spawnTimers[biome] <= 0 and countIn(biome) < cfg.MaxAnimals then
			spawnTimers[biome] = cfg.SpawnEvery
			-- runden starter med en flok, der stormer ud af hulen (stampede)
			local n = if countIn(biome) == 0 then cfg.BurstCount else 1
			for _ = 1, n do
				spawnAnimal(biome, gate)
			end
		end
	end
	for _, a in animals do
		moveAnimal(a, dt, now)
	end
end

function AnimalStream.get(id: number): Animal?
	return animals[id]
end

-- Skade på et dyr (kun serveren). Dyret slår igen mod angriberens dino. Returnerer true, hvis dyret blev besejret
function AnimalStream.damage(id: number, amount: number, player: Player?): boolean
	local a = animals[id]
	if not a or a.hp <= 0 then
		return false
	end
	a.hp = math.max(0, a.hp - amount)
	a.model:SetAttribute("HP", a.hp)
	a.bar.Size = UDim2.fromScale(a.hp / a.maxHp, 1)
	if player then
		a.attacker = player
	end
	if a.hp <= 0 then
		-- besejret: dyret står stille, klienten viser vaklen → fald → POOF (DefeatFx), og så fjernes det
		animals[a.id] = nil
		a.model:SetAttribute("DefeatedAt", workspace:GetServerTimeNow())
		a.align.Enabled = false
		a.orient.Enabled = false
		a.root.Anchored = true
		for _, fn in defeatedHandlers do
			fn(a, player)
		end
		local model = a.model
		task.delay(Configs.Defeat.RemoveAfter, function()
			model:Destroy()
		end)
		return true
	end
	return false
end

function AnimalStream.onDefeated(fn: (Animal, Player?) -> ())
	table.insert(defeatedHandlers, fn)
end

function AnimalStream.onHitDino(fn: (Player, number, Animal) -> ())
	table.insert(hitHandlers, fn)
end

function AnimalStream.start()
	folder = Instance.new("Folder")
	folder.Name = "Animals"
	folder.Parent = workspace
	updateRayFilter()
	Players.PlayerAdded:Connect(function(p)
		p.CharacterAdded:Connect(updateRayFilter)
	end)
	for _, p in Players:GetPlayers() do
		p.CharacterAdded:Connect(updateRayFilter)
	end
	RunService.Heartbeat:Connect(step)
end

return AnimalStream
