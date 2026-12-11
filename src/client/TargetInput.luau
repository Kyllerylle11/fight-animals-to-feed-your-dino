--!strict
-- TargetInput: klik/tryk på et dyr → SelectTarget (dinoen løber hen og bider selv). Gamepad: ButtonX vælger nærmeste dyr.
-- Rammer man lidt ved siden af, vælges det nærmeste dyr på skærmen (inden for TapSlackPx). Det valgte dyr får en hvid kant.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local TargetInput = {}
local player = Players.LocalPlayer
local TAP_SLACK_PX = 70
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
local highlight = Instance.new("Highlight")
highlight.FillTransparency = 1
highlight.OutlineColor = Color3.new(1, 1, 1)
highlight.DepthMode = Enum.HighlightDepthMode.Occluded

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

function TargetInput.start()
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
