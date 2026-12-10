--!strict
-- PropService: pynt (Models med tagget "SmashableProp") smadres, når en dino eller en spiller går ind i den,
-- og vokser frem igen efter Configs.Props.RegrowSeconds. Serveren bestemmer HVORNÅR; klienten (PropSmash) laver
-- effekten: stykkerne flyver med fysik, og propen vokser op igen.
-- Tilstanden ligger i attributter på propen, så den også virker for spillere, der kommer senere (streaming):
--   Smashed (bool) og SmashFrom (Vector3: hvor den blev ramt fra).
-- Mens propen er smadret, er dens Parts usynlige (Transparency 1) – den ligger stadig samme sted.

local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Configs = require(Shared:WaitForChild("Configs"))

type Prop = {
	model: Model,
	cf: CFrame, -- propens kasse (midten)
	half: Vector3, -- halvdelen af kassens størrelse
	parts: { BasePart },
	smashed: boolean,
}

local PropService = {}

local DEBRIS_GROUP = "PropDebris"
local props: { [Model]: Prop } = {}

local function add(inst: Instance)
	if not inst:IsA("Model") or props[inst] then
		return
	end
	local cf, size = inst:GetBoundingBox()
	local parts = {}
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	props[inst] = { model = inst, cf = cf, half = size / 2, parts = parts, smashed = false }
	inst:SetAttribute("Smashed", false)
end

local function setVisible(p: Prop, visible: boolean)
	for _, part in p.parts do
		part.Transparency = if visible then 0 else 1
	end
end

local function regrow(p: Prop)
	if not p.model.Parent then
		return
	end
	p.smashed = false
	setVisible(p, true)
	p.model:SetAttribute("Smashed", false)
end

local function smash(p: Prop, from: Vector3)
	p.smashed = true
	p.model:SetAttribute("SmashFrom", from)
	p.model:SetAttribute("Smashed", true)
	setVisible(p, false)
	task.delay(Configs.Props.RegrowSeconds, regrow, p)
end

-- er punktet (med radius r) inde i den inderste del af propens kasse?
local function inside(p: Prop, pos: Vector3, r: number, below: number): boolean
	local cfg = Configs.Props
	local l = p.cf:PointToObjectSpace(pos)
	return math.abs(l.X) < p.half.X * cfg.Inner + r
		and math.abs(l.Z) < p.half.Z * cfg.Inner + r
		and l.Y > -p.half.Y - below
		and l.Y < p.half.Y
end

-- hvem kan smadre: { position, radius, hvor langt under roden fødderne er }
local function actors(): { { pos: Vector3, r: number, below: number } }
	local cfg = Configs.Props
	local list = {}
	if cfg.SmashByDino then
		for _, dino in CollectionService:GetTagged("Dino") do
			if dino:IsA("Model") and dino:IsDescendantOf(workspace) then
				local cf, size = dino:GetBoundingBox()
				table.insert(list, { pos = cf.Position, r = math.min(size.X, size.Z) * 0.3, below = size.Y / 2 })
			end
		end
	end
	if cfg.SmashByPlayer then
		for _, player in Players:GetPlayers() do
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp then
				table.insert(list, { pos = hrp.Position, r = 1, below = 3 })
			end
		end
	end
	return list
end

local acc = 0
local function step(dt: number)
	acc += dt
	if acc < Configs.Props.CheckInterval then
		return
	end
	acc = 0
	if not Configs.Flags.PropSmash then
		return
	end
	local who = actors()
	if #who == 0 then
		return
	end
	for model, p in props do
		if p.smashed then
			continue
		end
		if not model.Parent then
			props[model] = nil
			continue
		end
		for _, a in who do
			-- hurtigt groft tjek først (afstand), så det præcise tjek kun køres tæt på
			local reach = math.max(p.half.X, p.half.Z) + a.r + 2
			local d = a.pos - p.cf.Position
			if d.X * d.X + d.Z * d.Z < reach * reach and inside(p, a.pos, a.r, a.below) then
				smash(p, a.pos)
				break
			end
		end
	end
end

function PropService.start()
	-- stykkerne fra en smadret prop rammer jorden, men ikke hinanden (billigere fysik)
	if not PhysicsService:IsCollisionGroupRegistered(DEBRIS_GROUP) then
		PhysicsService:RegisterCollisionGroup(DEBRIS_GROUP)
	end
	PhysicsService:CollisionGroupSetCollidable(DEBRIS_GROUP, DEBRIS_GROUP, false)

	local tag = Configs.Props.Tag
	for _, inst in CollectionService:GetTagged(tag) do
		add(inst)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(inst)
		props[inst :: Model] = nil
	end)
	RunService.Heartbeat:Connect(step)
end

return PropService
