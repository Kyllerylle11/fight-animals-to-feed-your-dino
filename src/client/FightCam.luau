--!strict
-- FightCam: zoom-kampen (ejernes idé 11. dec.). Når ens dino er i kamp med det valgte dyr, glider kameraet ind fra siden,
-- så man ser dino og dyr tæt på, kanterne bliver mørke, og der popper "FIGHT!" op. Når kampen slutter, glider det tilbage.
-- Tal i Configs.FightCam. Kameraet lægges oven på Roblox' eget kamera (efter kamera-scriptet hver frame).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Configs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Configs"))

local FightCam = {}
local player = Players.LocalPlayer
local weight = 0
local fighting = false
local side = 1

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

local function target(): Model?
	local id = player:GetAttribute("TargetId")
	local folder = workspace:FindFirstChild("Animals")
	if id and folder then
		for _, a in folder:GetChildren() do
			if a:GetAttribute("AnimalId") == id then
				return a :: Model
			end
		end
	end
	return nil
end

function FightCam.start()
	local cfg = Configs.FightCam
	local gui = Instance.new("ScreenGui")
	gui.Name = "FightCam"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = -1
	-- mørke kanter (vignet): fire kanter med en gradient ind mod midten
	local edges: { Frame } = {}
	for i, rot in { 0, 90, 180, 270 } do
		local f = Instance.new("Frame")
		f.BackgroundColor3 = Color3.new(0, 0, 0)
		f.BorderSizePixel = 0
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		local horizontal = i % 2 == 1
		f.Size = if horizontal then UDim2.fromScale(1.2, 0.32) else UDim2.fromScale(0.32, 1.2)
		f.Position = if i == 1 then UDim2.fromScale(0.5, 0.16) elseif i == 2 then UDim2.fromScale(0.84, 0.5) elseif i == 3 then UDim2.fromScale(0.5, 0.84) else UDim2.fromScale(0.16, 0.5)
		local g = Instance.new("UIGradient")
		g.Rotation = rot + 90
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = f
		f.BackgroundTransparency = 1
		f.Parent = gui
		table.insert(edges, f)
	end
	local banner = Instance.new("TextLabel")
	banner.BackgroundTransparency = 1
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.2)
	banner.Size = UDim2.fromOffset(360, 80)
	banner.Font = Enum.Font.FredokaOne
	banner.TextScaled = true
	banner.Text = "FIGHT!"
	banner.TextColor3 = Color3.fromRGB(255, 90, 60)
	banner.TextTransparency = 1
	local st = Instance.new("UIStroke")
	st.Thickness = 4
	st.Transparency = 1
	st.Parent = banner
	local scale = Instance.new("UIScale")
	scale.Parent = banner
	banner.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")

	RunService:BindToRenderStep("FightCam", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local cam = workspace.CurrentCamera
		local dino = myDino()
		local animal = target()
		local inFight = false
		local fightCf: CFrame? = nil
		if cam and dino and animal and dino.PrimaryPart and animal.PrimaryPart and not player:GetAttribute("FightCamOff") then
			local dp, ap = dino.PrimaryPart.Position, animal.PrimaryPart.Position
			local sep = ((ap - dp) * Vector3.new(1, 0, 1)).Magnitude
			local dh = (dino:GetAttribute("HeightStuds") :: number?) or 4
			if sep < dh * cfg.EngageRange + 6 then
				inFight = true
				local mid = (dp + ap) / 2
				local line = ((ap - dp) * Vector3.new(1, 0, 1))
				line = if line.Magnitude > 0.01 then line.Unit else Vector3.zAxis
				local perp = line:Cross(Vector3.yAxis)
				-- vælg den side, kameraet allerede er på, så det ikke flipper
				if not fighting then
					side = if (cam.CFrame.Position - mid):Dot(perp) >= 0 then 1 else -1
				end
				local dist = math.max(cfg.MinDistance, sep * 1.3 + dh * cfg.DistancePerHeight)
				local pos = mid + perp * side * dist + Vector3.new(0, dh * 0.5 + dist * 0.35, 0) - line * dist * 0.25
				fightCf = CFrame.lookAt(pos, mid + Vector3.new(0, dh * 0.25, 0))
			end
		end
		if inFight and not fighting then
			banner.TextTransparency = 0
			st.Transparency = 0
			scale.Scale = 0.3
			TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			TweenService:Create(banner, TweenInfo.new(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.7), { TextTransparency = 1 }):Play()
			TweenService:Create(st, TweenInfo.new(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.7), { Transparency = 1 }):Play()
		end
		fighting = inFight
		weight = math.clamp(weight + (if inFight then dt else -dt) / cfg.BlendTime, 0, 1)
		local w = weight * weight * (3 - 2 * weight)
		for _, f in edges do
			f.BackgroundTransparency = 1 - cfg.Vignette * w
		end
		if cam and fightCf and w > 0 then
			cam.CFrame = cam.CFrame:Lerp(fightCf, w)
		end
	end)
end

return FightCam
