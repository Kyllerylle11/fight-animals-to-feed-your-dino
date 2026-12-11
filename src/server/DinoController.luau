--!strict
-- DinoController: hver spiller får sin starter-dino, som følger efter spilleren (Follow).
-- Serveren bestemmer, hvor dinoen er (fysik med AlignPosition/AlignOrientation, ejet af serveren),
-- så alle ser det samme. Chase → Attack → Return kommer, når dyrene er bygget (M1, trin 3–4).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Configs = require(Shared:WaitForChild("Configs"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local DinoRig = require(script.Parent:WaitForChild("DinoRig"))
local AnimalStream = require(script.Parent:WaitForChild("AnimalStream"))
local HuntRound = require(script.Parent:WaitForChild("HuntRound"))
local PlayerState = require(script.Parent:WaitForChild("PlayerState"))

type DinoState = {
	player: Player,
	model: Model,
	root: BasePart,
	align: AlignPosition,
	orient: AlignOrientation,
	position: Vector3, -- hvor roden skal være lige nu
	facing: Vector3, -- retning dinoen kigger (vandret)
	height: number,
	rootOffset: number,
	target: number?, -- dyret, dinoen jager (AnimalId)
	nextBite: number,
	pending: number?, -- et bid, der venter på et sent tryk (tidspunkt for bidet)
	press: number?, -- et tidligt tryk til næste bid
	perfects: number, -- perfekte i træk (combo)
	hp: number,
	maxHp: number,
}

local DinoController = {}

local dinos: { [Player]: DinoState } = {}
local folder: Folder

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true -- kun ting man kan stå på

local function updateRayFilter()
	local list: { Instance } = { folder }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	rayParams.FilterDescendantsInstances = list
end

-- Find jorden under (x, z). Strålen starter lidt over fødderne, så dinoen ikke hopper op på høje ting
local function groundY(x: number, z: number, fromY: number, fallback: number): number
	local cfg = Configs.Dino
	local hit = workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -cfg.GroundRayLength, 0), rayParams)
	return if hit then hit.Position.Y else fallback
end

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.new(0, 0, -1)
end

local function followTarget(state: DinoState, hrp: BasePart): Vector3
	local cfg = Configs.Dino
	local k = state.height / 4 -- afstanden vokser med dinoen, men med loft, så en stor dino ikke går langt væk
	local side = math.max(cfg.FollowSide, math.min(cfg.FollowSide * k, cfg.FollowSideBase + state.height * cfg.FollowSidePerStud))
	local back = math.max(cfg.FollowBack, math.min(cfg.FollowBack * k, state.height * 0.15))
	return (hrp.CFrame * CFrame.new(side, 0, back)).Position
end

-- Højde i studs for spillerens level (lineært mellem Configs.Growth.HeightPoints)
local function heightForLevel(player: Player): number
	local s = PlayerState.get(player)
	local level = if s then s.level else 1
	local pts = Configs.Growth.HeightPoints
	for i = 2, #pts do
		local a, b = pts[i - 1], pts[i]
		if level <= b[1] then
			return a[2] + (b[2] - a[2]) * (level - a[1]) / (b[1] - a[1])
		end
	end
	return pts[#pts][2]
end

-- Level og størrelse over dinoens hoved ("Lv. 5 · 2.3 m")
local function updateLevelTag(state: DinoState)
	local gui = state.root:FindFirstChild("LevelTag") :: BillboardGui?
	if not gui then
		gui = Instance.new("BillboardGui")
		gui.Name = "LevelTag"
		gui.Size = UDim2.fromOffset(150, 30)
		gui.MaxDistance = 150
		local l = Instance.new("TextLabel")
		l.Name = "Text"
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.TextColor3 = Color3.new(1, 1, 1)
		local s = Instance.new("UIStroke")
		s.Thickness = 2
		s.Parent = l
		l.Parent = gui
		gui.Parent = state.root
	end
	local tag = gui :: BillboardGui
	local s = PlayerState.get(state.player)
	tag.StudsOffsetWorldSpace = Vector3.new(0, state.height - state.rootOffset + 1, 0)
	local label = tag:FindFirstChild("Text") :: TextLabel
	label.Text = string.format("Lv. %d  ·  %.1f m", if s then s.level else 1, state.height / Configs.Growth.StudsPerMeter)
end

local function spawnDino(player: Player, hrp: BasePart)
	local cfg = Configs.Dino
	local height = heightForLevel(player)
	local model = DinoRig.build(cfg.StarterSpecies, height)
	model.Name = player.Name .. "_Dino"
	model:SetAttribute("OwnerUserId", player.UserId)
	local root = model.PrimaryPart :: BasePart

	local attachment = Instance.new("Attachment")
	attachment.Name = "MoveAttachment"
	attachment.Parent = root
	local align = Instance.new("AlignPosition")
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	align.MaxForce = math.huge
	align.MaxVelocity = math.huge
	align.Responsiveness = cfg.MoveResponsiveness
	align.Parent = root
	local orient = Instance.new("AlignOrientation")
	orient.Mode = Enum.OrientationAlignmentMode.OneAttachment
	orient.Attachment0 = attachment
	orient.MaxTorque = math.huge
	orient.MaxAngularVelocity = math.huge
	orient.Responsiveness = cfg.TurnResponsiveness
	orient.Parent = root

	local rootOffset = model:GetAttribute("RootOffset") :: number
	local state: DinoState = {
		player = player,
		model = model,
		root = root,
		align = align,
		orient = orient,
		position = Vector3.zero,
		facing = flat(hrp.CFrame.LookVector),
		height = height,
		rootOffset = rootOffset,
		target = nil,
		nextBite = 0,
		pending = nil,
		press = nil,
		perfects = 0,
		hp = 0,
		maxHp = 0,
	}
	local start = followTarget(state, hrp)
	local fromY = hrp.Position.Y + cfg.StepUp * height / 4
	state.position = Vector3.new(start.X, groundY(start.X, start.Z, fromY, hrp.Position.Y - 3) + rootOffset, start.Z)
	model:PivotTo(CFrame.lookAt(state.position, state.position + state.facing))
	align.Position = state.position
	orient.CFrame = CFrame.lookAt(Vector3.zero, state.facing)
	model.Parent = folder
	root:SetNetworkOwner(nil) -- serveren styrer dinoen
	dinos[player] = state
	DinoController.heal(player)
	updateLevelTag(state)
	updateRayFilter()
end

local function setTarget(state: DinoState, id: number?)
	state.target = id
	state.player:SetAttribute("TargetId", id)
end

local function maxHpFor(player: Player): number
	local s = PlayerState.get(player)
	local level = if s then s.level else 1
	return Configs.Combat.DinoBaseHP + (level - 1) * Configs.Combat.DinoHPPerLevel
end

local function setHp(state: DinoState, hp: number)
	state.hp = hp
	state.model:SetAttribute("HP", hp)
	state.model:SetAttribute("MaxHP", state.maxHp)
end

-- Fuldt liv (ved spawn, uden for runder og efter at være slået ud). Bruges også af fodring/test-kommandoer
function DinoController.heal(player: Player)
	local state = dinos[player]
	if state then
		state.maxHp = maxHpFor(player)
		setHp(state, state.maxHp)
	end
end

-- Vækst: sæt dinoens størrelse efter spillerens level (Model:ScaleTo om roden; fødderne bliver på jorden)
function DinoController.applyLevel(player: Player, forceHeight: number?)
	local state = dinos[player]
	if not state then
		return
	end
	local h = forceHeight or heightForLevel(player) -- forceHeight: kun test-kommandoen /size
	if math.abs(h - state.height) > 1e-3 then
		local scale = h / (state.model:GetAttribute("BaseHeight") :: number)
		local feetY = state.position.Y - state.rootOffset
		state.model:ScaleTo(scale)
		state.height = h
		state.rootOffset = (state.model:GetAttribute("RootHeight") :: number) * scale
		state.position = Vector3.new(state.position.X, feetY + state.rootOffset, state.position.Z)
		state.model:SetAttribute("HeightStuds", h)
		state.model:SetAttribute("RootOffset", state.rootOffset)
		state.model:PivotTo(CFrame.lookAt(state.position, state.position + state.facing))
		state.align.Position = state.position
	end
	updateLevelTag(state)
	DinoController.heal(player)
end

-- BiteTiming: dinoen bider selv hvert BiteEvery sek. Trykker spilleren tæt på bidet (timing-ringen), bliver det et
-- kæmpebid (2×), perfekt (3×) eller combo (3 perfekte i træk). Serveren dømmer ud fra trykkets tid (ping-tolerance).
local function resolve(player: Player, state: DinoState, kind: string)
	local now = workspace:GetServerTimeNow()
	state.pending = nil
	state.model:SetAttribute("LastBite", now) -- klienten viser bid-animationen
	state.model:SetAttribute("BiteKind", kind)
	if state.target then
		AnimalStream.damage(state.target, Configs.Combat.BiteDamage * Configs.Timing.Multiplier[kind], player)
	end
	Remotes.BiteRing:FireClient(player, { kind = kind, perfects = state.perfects })
end

local function judge(player: Player, state: DinoState, press: number, biteAt: number)
	local cfg = Configs.Timing
	local kind = "giant"
	if math.abs(press - biteAt) <= cfg.PerfectWindow then
		state.perfects += 1
		kind = "perfect"
		if state.perfects >= cfg.ComboCount then
			kind = "combo"
			state.perfects = 0
		end
	else
		state.perfects = 0
	end
	resolve(player, state, kind)
end

local function scheduleBite(state: DinoState, at: number)
	state.nextBite = at
	state.model:SetAttribute("NextBite", at) -- klienten tegner timing-ringen hen mod dette tidspunkt
end

local function step(dt: number)
	local cfg = Configs.Dino
	local now = workspace:GetServerTimeNow()
	for player, state in dinos do
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hrp then
			continue
		end
		local k = state.height / 4
		-- Chase → Attack: har dinoen et mål, løber den hen og bider selv. Ellers Return/Follow ved spilleren
		local animal = if state.target then AnimalStream.get(state.target) else nil
		if state.target and (not animal or not HuntRound.isActive(player)) then
			setTarget(state, nil)
			animal = nil
		end
		if not HuntRound.isActive(player) and state.hp < state.maxHp then
			DinoController.heal(player)
		end
		local target: Vector3
		local stopDist: number
		if animal then
			target = animal.position
			stopDist = state.height * 0.45 + animal.height * 0.5
		else
			target = followTarget(state, hrp)
			stopDist = cfg.StopDistance * k
		end
		local here = Vector3.new(state.position.X, 0, state.position.Z)
		local there = Vector3.new(target.X, 0, target.Z)
		local offset = there - here
		local dist = offset.Magnitude
		local moved = Vector3.zero
		if not animal and dist > math.min(cfg.TeleportDistance * k, cfg.TeleportMax) then
			moved = offset -- for langt væk (fx efter respawn): hop hen til spilleren
		elseif dist > stopDist then
			local speed = if animal or dist > cfg.RunDistance * k then cfg.RunSpeed * k else cfg.WalkSpeed * k
			moved = offset.Unit * math.min(dist - stopDist, speed * dt)
		end
		local nextFlat = here + moved
		local feetY = state.position.Y - state.rootOffset
		local fromY = math.max(feetY, hrp.Position.Y) + cfg.StepUp * math.min(k, cfg.StepUpMaxK)
		local ground = groundY(nextFlat.X, nextFlat.Z, fromY, feetY)
		-- en stor dino må ikke kravle op på klipper/vægge: er jorden langt fra spillerens fødder, går den i spillerens højde
		local playerFeet = hrp.Position.Y - 3
		if math.abs(ground - playerFeet) > cfg.MaxGroundDiff and math.abs(ground - feetY) > cfg.MaxGroundDiff then
			ground = playerFeet
		end
		local y = ground + state.rootOffset
		state.position = Vector3.new(nextFlat.X, y, nextFlat.Z)
		if moved.Magnitude > 0.02 * k then
			state.facing = flat(moved)
		elseif animal then
			state.facing = flat(offset)
		elseif dist <= stopDist then
			-- står stille: kig samme vej som spilleren, langsomt
			state.facing = flat(state.facing:Lerp(flat(hrp.CFrame.LookVector), math.min(1, dt * 2)))
		end
		if animal and dist <= stopDist + 0.75 * k then
			if now > state.nextBite + 1 then
				scheduleBite(state, now + Configs.Timing.WindUp) -- første bid: lidt tid til at se ringen
			elseif not state.pending and now >= state.nextBite then
				local biteAt = state.nextBite
				scheduleBite(state, biteAt + Configs.Combat.BiteEvery)
				local press = state.press
				state.press = nil
				state.pending = biteAt
				if press and math.abs(press - biteAt) <= Configs.Timing.BiteWindow then
					judge(player, state, press, biteAt)
				end
			end
		end
		if state.pending and now >= state.pending + Configs.Timing.BiteWindow + Configs.Timing.LateSlack then
			state.perfects = 0
			resolve(player, state, "normal") -- intet tryk: almindeligt bid
		end
		if not animal and dist > math.min(cfg.TeleportDistance * k, cfg.TeleportMax) then
			state.model:PivotTo(CFrame.lookAt(state.position, state.position + state.facing))
		end
		state.align.Position = state.position
		state.orient.CFrame = CFrame.lookAt(Vector3.zero, state.facing)
	end
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		local hrp = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
		if hrp and not dinos[player] and Configs.Flags.DinoFollow then
			spawnDino(player, hrp)
		end
		updateRayFilter()
	end)
end

function DinoController.start()
	folder = Instance.new("Folder")
	folder.Name = "Dinos"
	folder.Parent = workspace
	updateRayFilter()
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
		if p.Character then
			task.spawn(function()
				local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if hrp and not dinos[p] and Configs.Flags.DinoFollow then
					spawnDino(p, hrp)
				end
			end)
		end
	end
	Players.PlayerRemoving:Connect(function(player)
		local state = dinos[player]
		if state then
			state.model:Destroy()
			dinos[player] = nil
		end
		updateRayFilter()
	end)
	RunService.Heartbeat:Connect(step)

	-- dyrene finder angriberens dino, og deres slag rammer dinoens liv (DinoHealth)
	AnimalStream.dinoOf = DinoController.getDino
	AnimalStream.onHitDino(function(player, damage)
		local state = dinos[player]
		if not state or not HuntRound.isActive(player) then
			return
		end
		setHp(state, math.max(0, state.hp - damage))
		state.model:SetAttribute("LastHit", workspace:GetServerTimeNow())
		if state.hp <= 0 then
			state.model:SetAttribute("KnockedOutAt", workspace:GetServerTimeNow()) -- klienten viser "slået ud"
			setTarget(state, nil)
			HuntRound.finish(player, "knockedOut") -- man beholder det tjente
			DinoController.heal(player)
		end
	end)

	-- Besejret dyr: POOF hos alle + coins og kød (dyrets sjældenhed) i rygsækken hos angriberen
	AnimalStream.onDefeated(function(a, player)
		local r = Configs.Rarity[a.rarity]
		if player then
			HuntRound.addReward(player, r.Coins, a.rarity)
		end
		Remotes.Notify:FireAllClients({
			kind = "poof",
			id = a.id,
			pos = a.position,
			height = a.height,
			rarity = a.rarity,
			coins = r.Coins,
			userId = if player then player.UserId else 0,
		})
	end)

	-- FeedDino(meatKind): valider type, kendt kød, rate-limit og at spilleren har kødet → XP → level → vækst
	Remotes.FeedDino.OnServerEvent:Connect(function(player, kind)
		if typeof(kind) ~= "string" or not Configs.Rarity[kind] or not Remotes.allow(player, "FeedDino", 4) then
			return
		end
		local state = dinos[player]
		if not state or not PlayerState.takeMeat(player, kind, 1) then
			return
		end
		local xp = Configs.Rarity[kind].Meat
		local ups = PlayerState.addXP(player, xp)
		if ups > 0 then
			DinoController.applyLevel(player)
		end
		state.model:SetAttribute("LastFed", workspace:GetServerTimeNow()) -- klienten viser æde-animationen
		local s = PlayerState.get(player)
		Remotes.Notify:FireClient(player, { kind = "feed", xp = xp, ups = ups, level = if s then s.level else 1 })
	end)

	-- BiteInput(pressTime): valider rate-limit og at dinoen har et mål. Trykkets tid må højst være MaxLatency
	-- før ankomst (ping) og aldrig efter. Tæt på et bid → dømmes; ellers bryder det combo'en
	Remotes.BiteInput.OnServerEvent:Connect(function(player, t)
		if not Remotes.allow(player, "BiteInput", 5) then
			return
		end
		local state = dinos[player]
		if not state or not state.target then
			return
		end
		local cfg = Configs.Timing
		local arrival = workspace:GetServerTimeNow()
		local press = if typeof(t) == "number" and t == t then math.clamp(t, arrival - cfg.MaxLatency, arrival) else arrival
		if state.pending and math.abs(press - state.pending) <= cfg.BiteWindow then
			judge(player, state, press, state.pending)
		elseif math.abs(press - state.nextBite) <= cfg.BiteWindow then
			state.press = press
		else
			state.perfects = 0
		end
	end)

	-- SelectTarget(animalId): valider type, rate-limit, runde i gang, dyret findes i spillerens biom og er inden for rækkevidde
	Remotes.SelectTarget.OnServerEvent:Connect(function(player, id)
		if typeof(id) ~= "number" or not Remotes.allow(player, "SelectTarget", 6) then
			return
		end
		local state = dinos[player]
		local biome = HuntRound.biomeOf(player)
		local a = AnimalStream.get(id)
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not state or not biome or not a or a.biome ~= biome or not hrp then
			return
		end
		if (hrp.Position - a.position).Magnitude > Configs.Combat.SelectRange then
			return
		end
		setTarget(state, id)
	end)
end

-- Bruges senere af fodring/vækst og test-kommandoer
function DinoController.getDino(player: Player): Model?
	local state = dinos[player]
	return if state then state.model else nil
end

return DinoController
