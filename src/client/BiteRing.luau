--!strict
-- BiteRing: timing-ringen. En gul ring krymper ind mod den hvide ring om det valgte dyr og rammer den, når dinoen bider.
-- Tryk i rette øjeblik: klik/tryk hvor som helst, F eller R2 → BiteInput(tid). Serveren dømmer og svarer med BiteRing.
-- Ringen er en bonus – dinoen bider også uden tryk.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Configs = require(Shared:WaitForChild("Configs"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local BiteRing = {}
local player = Players.LocalPlayer
local SIZE = 70

local TEXTS = {
	giant = { "GIANT BITE!", Color3.fromRGB(255, 150, 40) },
	perfect = { "PERFECT!", Color3.fromRGB(255, 225, 40) },
	combo = { "COMBO!", Color3.fromRGB(200, 90, 255) },
}

local gui = Instance.new("ScreenGui")
gui.Name = "BiteRing"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true

local function ring(color: Color3, thickness: number): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromOffset(SIZE, SIZE)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Parent = f
	f.Visible = false
	f.Parent = gui
	return f
end

local target = ring(Color3.new(1, 1, 1), 4)
local moving = ring(Color3.fromRGB(255, 210, 40), 5)
local movingStroke = moving:FindFirstChildOfClass("UIStroke") :: UIStroke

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

local function targetModel(): Model?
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

local function popText(kind: string, pos: UDim2)
	local t = TEXTS[kind]
	if not t then
		return
	end
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.BackgroundTransparency = 1
	label.Position = pos
	label.Size = UDim2.fromOffset(260, 50)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = t[1]
	label.TextColor3 = t[2]
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Parent = label
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = label
	label.Parent = gui
	TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.15 }):Play()
	local up = TweenService:Create(label, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Position = pos - UDim2.fromOffset(0, 60),
		TextTransparency = 1,
	})
	TweenService:Create(stroke, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	up:Play()
	up.Completed:Once(function()
		label:Destroy()
	end)
end

local function step()
	local dino = myDino()
	local animal = targetModel()
	local nextBite = dino and dino:GetAttribute("NextBite") :: number?
	local cam = workspace.CurrentCamera
	local show = false
	if dino and animal and animal.PrimaryPart and nextBite and cam then
		local left = nextBite - workspace:GetServerTimeNow()
		local every = Configs.Combat.BiteEvery
		if left <= every and left > -Configs.Timing.BiteWindow then
			local sp, onScreen = cam:WorldToViewportPoint(animal.PrimaryPart.Position)
			if onScreen then
				show = true
				local pos = UDim2.fromOffset(sp.X, sp.Y)
				target.Position = pos
				moving.Position = pos
				local k = 1 + (Configs.Timing.RingScale - 1) * math.clamp(left / every, 0, 1)
				moving.Size = UDim2.fromOffset(SIZE * k, SIZE * k)
				movingStroke.Color = if math.abs(left) <= Configs.Timing.BiteWindow
					then Color3.fromRGB(80, 230, 90)
					else Color3.fromRGB(255, 210, 40)
			end
		end
	end
	target.Visible = show
	moving.Visible = show
end

local function press()
	if player:GetAttribute("TargetId") then
		Remotes.BiteInput:FireServer(workspace:GetServerTimeNow())
	end
end

function BiteRing.start()
	gui.Parent = player:WaitForChild("PlayerGui")
	RunService.RenderStepped:Connect(step)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonR2 then
			press()
		end
	end)
	Remotes.BiteRing.OnClientEvent:Connect(function(info)
		if typeof(info) == "table" and info.kind ~= "normal" then
			popText(info.kind, if target.Visible then target.Position else UDim2.fromScale(0.5, 0.4))
		end
	end)
end

return BiteRing
