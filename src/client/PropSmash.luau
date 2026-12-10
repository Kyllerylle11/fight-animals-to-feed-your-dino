--!strict
-- PropSmash: klientens effekter for pynt, der smadres (PropService bestemmer hvornår).
-- Smadret: propen klones lokalt, blokkene svejses sammen i stykker (4x4x4 studs), og stykkerne flyver væk med
-- rigtig fysik fra den, der ramte den. Efter lidt tid fader de ud. Kun på klienten – serveren skal ikke regne fysik.
-- Genskabt: propen vokser op fra næsten ingenting med et lille hop.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Configs = require(Shared:WaitForChild("Configs"))

local PropSmash = {}

local DEBRIS_GROUP = "PropDebris"
local debrisFolder: Folder
local rng = Random.new()

local function parts(model: Model): { BasePart }
	local list = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(list, d)
		end
	end
	return list
end

local function explode(model: Model)
	local cfg = Configs.Props
	local from = model:GetAttribute("SmashFrom")
	local pivot = model:GetPivot()
	local copy = model:Clone()
	CollectionService:RemoveTag(copy, cfg.Tag) -- kopien er ikke en prop
	local props = PhysicalProperties.new(cfg.DebrisDensity, 0.5, 0.2)

	-- svejs blokkene sammen i stykker: én "rod" pr. 4x4x4-felt
	local roots: { [string]: BasePart } = {}
	local rootList: { BasePart } = {}
	local c = cfg.DebrisChunk
	for _, p in parts(copy) do
		p.Transparency = 0
		p.Anchored = false
		p.CanCollide = true
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.CollisionGroup = DEBRIS_GROUP
		p.CustomPhysicalProperties = props
		local lp = pivot:PointToObjectSpace(p.Position)
		local l = string.format("%d,%d,%d", lp.X // c, lp.Y // c, lp.Z // c)
		local root = roots[l]
		if root then
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = p
			w.Parent = p
		else
			roots[l] = p
			table.insert(rootList, p)
		end
	end
	copy.Parent = debrisFolder

	-- skub stykkerne væk fra den, der ramte, og lidt op
	local center = pivot.Position
	local hit = if typeof(from) == "Vector3" then from else center
	for _, root in rootList do
		local away = root.Position - Vector3.new(hit.X, root.Position.Y, hit.Z)
		away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit
		local k = rng:NextNumber(0.6, 1.2)
		root.AssemblyLinearVelocity = away * cfg.DebrisSpeed * k + Vector3.new(0, cfg.DebrisUp * rng:NextNumber(0.6, 1.2), 0)
		root.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) * cfg.DebrisSpin
	end

	task.delay(cfg.DebrisLife, function()
		local info = TweenInfo.new(cfg.DebrisFade)
		for _, p in parts(copy) do
			TweenService:Create(p, info, { Transparency = 1 }):Play()
		end
		task.wait(cfg.DebrisFade)
		copy:Destroy()
	end)
end

local function grow(model: Model)
	local cfg = Configs.Props
	local real = parts(model)
	for _, p in real do
		p.LocalTransparencyModifier = 1 -- skjul den rigtige, mens kopien vokser
	end
	local copy = model:Clone()
	CollectionService:RemoveTag(copy, cfg.Tag)
	copy:ScaleTo(0.05)
	copy:PivotTo(model:GetPivot())
	copy.Parent = debrisFolder
	local t = 0
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local a = math.clamp(t / cfg.GrowTime, 0, 1)
		local s = TweenService:GetValue(a, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		copy:ScaleTo(math.max(0.05, s))
		copy:PivotTo(model:GetPivot())
		if a >= 1 then
			conn:Disconnect()
			copy:Destroy()
			for _, p in real do
				p.LocalTransparencyModifier = 0
			end
		end
	end)
end

local watched: { [Instance]: boolean } = {}
local function watch(inst: Instance)
	if not inst:IsA("Model") or watched[inst] then
		return
	end
	watched[inst] = true
	local model = inst :: Model
	local was = model:GetAttribute("Smashed") == true
	model:GetAttributeChangedSignal("Smashed"):Connect(function()
		local now = model:GetAttribute("Smashed") == true
		if now and not was then
			explode(model)
		elseif was and not now then
			grow(model)
		end
		was = now
	end)
end

function PropSmash.start()
	debrisFolder = Instance.new("Folder")
	debrisFolder.Name = "PropDebris"
	debrisFolder.Parent = workspace
	local tag = Configs.Props.Tag
	for _, inst in CollectionService:GetTagged(tag) do
		watch(inst)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(watch)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(inst)
		watched[inst] = nil -- streamet ud; forbindelserne dør med instansen
	end)
end

return PropSmash
