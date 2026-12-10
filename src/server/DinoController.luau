--!strict
-- DinoController: hver spiller får sin starter-dino, som følger efter spilleren (Follow).
-- Serveren bestemmer, hvor dinoen er (fysik med AlignPosition/AlignOrientation, ejet af serveren),
-- så alle ser det samme. Chase → Attack → Return kommer, når dyrene er bygget (M1, trin 3–4).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Configs = require(Shared:WaitForChild("Configs"))
local DinoRig = require(script.Parent:WaitForChild("DinoRig"))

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
	local k = state.height / 4 -- afstanden vokser med dinoen
	return (hrp.CFrame * CFrame.new(cfg.FollowSide * k, 0, cfg.FollowBack * k)).Position
end

local function spawnDino(player: Player, hrp: BasePart)
	local cfg = Configs.Dino
	local height = cfg.StartHeightStuds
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
	updateRayFilter()
end

local function step(dt: number)
	local cfg = Configs.Dino
	for player, state in dinos do
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hrp then
			continue
		end
		local target = followTarget(state, hrp)
		local here = Vector3.new(state.position.X, 0, state.position.Z)
		local there = Vector3.new(target.X, 0, target.Z)
		local offset = there - here
		local dist = offset.Magnitude
		local k = state.height / 4
		local moved = Vector3.zero
		if dist > cfg.TeleportDistance * k then
			moved = offset -- for langt væk (fx efter respawn): hop hen til spilleren
		elseif dist > cfg.StopDistance * k then
			local speed = if dist > cfg.RunDistance * k then cfg.RunSpeed * k else cfg.WalkSpeed * k
			speed = math.min(speed, dist / math.max(dt, 1e-3))
			moved = offset.Unit * math.min(dist, speed * dt)
		end
		local nextFlat = here + moved
		local feetY = state.position.Y - state.rootOffset
		local fromY = math.max(feetY, hrp.Position.Y) + cfg.StepUp * k
		local y = groundY(nextFlat.X, nextFlat.Z, fromY, feetY) + state.rootOffset
		state.position = Vector3.new(nextFlat.X, y, nextFlat.Z)
		if moved.Magnitude > 0.02 * k then
			state.facing = flat(moved)
		elseif dist <= cfg.StopDistance * k then
			-- står stille: kig samme vej som spilleren, langsomt
			state.facing = flat(state.facing:Lerp(flat(hrp.CFrame.LookVector), math.min(1, dt * 2)))
		end
		if dist > cfg.TeleportDistance * k then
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
end

-- Bruges senere af fodring/vækst og test-kommandoer
function DinoController.getDino(player: Player): Model?
	local state = dinos[player]
	return if state then state.model else nil
end

return DinoController
