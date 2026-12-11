--!strict
-- TargetInput: klik/tryk på et dyr → SelectTarget (dinoen løber hen og bider selv). Gamepad: ButtonX vælger nærmeste dyr.
-- Rammer man lidt ved siden af, vælges det nærmeste dyr på skærmen (inden for TapSlackPx).
-- Hvid outline: svag når musen er over et dyr, tydelig og fast på det valgte dyr. Har man kød valgt i rygsækken,
-- får ens egen dino outline (der skal man trykke for at fodre), og så vælges der ikke dyr.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Backpack = require(script.Parent:WaitForChild("Backpack"))

local TargetInput = {}
local player = Players.LocalPlayer
local TAP_SLACK_PX = 70
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
local function newHighlight(fill: number, outline: number): Highlight
	local h = Instance.new("Highlight")
	h.FillColor = Color3.new(1, 1, 1)
	h.FillTransparency = fill
	h.OutlineColor = Color3.new(1, 1, 1)
	h.OutlineTransparency = outline
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	return h
end
local highlight = newHighlight(0.85, 0) -- valgt dyr
local hover = newHighlight(1, 0.35) -- musen over et dyr / ens dino
local dinoHint = newHighlight(0.9, 0) -- kød valgt: tryk på dinoen

local function animalsFolder(): Instance?
	return workspace:FindFirstChild("Animals")
end

local function animalFrom(inst: Instance?): Model?
	while inst and inst ~= workspace do
		if inst:IsA("Model") and inst:GetAttribute("AnimalId") then
			return inst
		end
		inst = inst.Parent
	end
	return nil
end

local function select(m: Model?)
	if m then
		Remotes.SelectTarget:FireServer(m:GetAttribute("AnimalId"))
	end
end

local function pickAt(pos: Vector2)
	if Backpack.selected() then
		return -- med kød valgt trykker man på sin dino, ikke på dyr
	end
	local folder = animalsFolder()
	local cam = workspace.CurrentCamera
	if not folder or not cam then
		return
	end
	params.FilterDescendantsInstances = { folder }
	local ray = cam:ScreenPointToRay(pos.X, pos.Y)
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, params)
	local m = if hit then animalFrom(hit.Instance) else nil
	if not m then
		local best, bestD = nil, TAP_SLACK_PX
		for _, a in folder:GetChildren() do
			if a:IsA("Model") and a.PrimaryPart then
				local sp, onScreen = cam:WorldToScreenPoint(a.PrimaryPart.Position)
				local d = (Vector2.new(sp.X, sp.Y) - pos).Magnitude
				if onScreen and d < bestD then
					best, bestD = a, d
				end
			end
		end
		m = best
	end
	select(m)
end

local function nearest()
	local folder = animalsFolder()
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not folder or not hrp then
		return
	end
	local best, bestD = nil, math.huge
	for _, a in folder:GetChildren() do
		if a:IsA("Model") and a.PrimaryPart then
			local d = (a.PrimaryPart.Position - hrp.Position).Magnitude
			if d < bestD then
				best, bestD = a, d
			end
		end
	end
	select(best)
end

local function updateHighlight()
	local id = player:GetAttribute("TargetId")
	local folder = animalsFolder()
	highlight.Adornee = nil
	highlight.Parent = nil
	if id and folder then
		for _, a in folder:GetChildren() do
			if a:GetAttribute("AnimalId") == id then
				highlight.Adornee = a
				highlight.Parent = a
			end
		end
	end
end

local function myDino(): Model?
	local folder = workspace:FindFirstChild("Dinos")
	if folder then
		for _, d in folder:GetChildren() do
			if d:GetAttribute("OwnerUserId") == player.UserId then
				return d :: Model
			end
		end
	end
	return nil
end

local function setHighlight(h: Highlight, m: Instance?)
	if h.Adornee ~= m then
		h.Adornee = m
		h.Parent = m
	end
end

-- hver frame: hvid outline under musen + dino-outline, når kød er valgt
local function updateHover()
	local selectedMeat = Backpack.selected()
	local dino = myDino()
	setHighlight(dinoHint, if selectedMeat then dino else nil)
	local cam = workspace.CurrentCamera
	if not cam or UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		setHighlight(hover, nil)
		return
	end
	local mouse = UserInputService:GetMouseLocation()
	local ray = cam:ViewportPointToRay(mouse.X, mouse.Y)
	local list: { Instance } = {}
	local animals = animalsFolder()
	if animals and player:GetAttribute("RoundBiome") and not selectedMeat then
		table.insert(list, animals)
	end
	if dino and selectedMeat then
		table.insert(list, dino)
	end
	params.FilterDescendantsInstances = list
	local hit = if #list > 0 then workspace:Raycast(ray.Origin, ray.Direction * 400, params) else nil
	local m: Instance? = nil
	if hit then
		m = animalFrom(hit.Instance)
		if not m and dino and hit.Instance:IsDescendantOf(dino) then
			m = dino
		end
	end
	setHighlight(hover, if m and m ~= highlight.Adornee then m else nil)
end

function TargetInput.start()
	RunService.RenderStepped:Connect(updateHover)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not player:GetAttribute("RoundBiome") then
			return
		end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			pickAt(Vector2.new(input.Position.X, input.Position.Y))
		elseif input.KeyCode == Enum.KeyCode.ButtonX then
			nearest()
		end
	end)
	player:GetAttributeChangedSignal("TargetId"):Connect(updateHighlight)
end

return TargetInput
