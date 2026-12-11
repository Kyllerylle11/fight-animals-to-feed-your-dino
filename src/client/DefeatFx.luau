--!strict
-- DefeatFx: Besejr-forløbet som i 3D-skillen. Serveren sætter DefeatedAt på dyret og fjerner det efter
-- Configs.Defeat.RemoveAfter. Klienten: dyret vakler og vælter (DinoPoses.defeated i animatoren) → POOF: dyret springer i
-- blokke i sine EGNE farver + røg + chokbølge + kamera-ryst → mønter ligger lidt og flyver i bue til spilleren →
-- kødet rejser sig med en lyssøjle i sjældenhedens farve og flyver til spilleren ("+1 Rare Meat").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Configs = require(Shared:WaitForChild("Configs"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local MeatModel = require(Shared:WaitForChild("MeatModel"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))

local DefeatFx = {}
local player = Players.LocalPlayer
local shakeUntil, shakePower = 0, 0

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = workspace
	return p
end

local function floatText(pos: Vector3, text: string, color: Color3, size: number)
	local anchor = part({ Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(pos) })
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(240 * size, 50 * size)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = color
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Parent = l
	l.Parent = bb
	bb.Parent = anchor
	TweenService:Create(anchor, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) }):Play()
	TweenService:Create(l, TweenInfo.new(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.8), { TextTransparency = 1 }):Play()
	TweenService:Create(st, TweenInfo.new(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.8), { Transparency = 1 }):Play()
	Debris:AddItem(anchor, 1.3)
end

-- Flyv i en bue hen til spilleren (følger spilleren, hvis den løber)
local function flyTo(obj: Model | BasePart, duration: number, done: () -> ())
	local startCf = if obj:IsA("Model") then obj:GetPivot() else obj.CFrame
	local t = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local to = if hrp then hrp.Position else startCf.Position
		local a = math.clamp(t / duration, 0, 1)
		local e = a * a
		local mid = (startCf.Position + to) / 2 + Vector3.new(0, 6, 0)
		local p = startCf.Position:Lerp(mid, e):Lerp(mid:Lerp(to, e), e)
		local cf = CFrame.new(p) * CFrame.Angles(0, t * 10, 0)
		if obj:IsA("Model") then
			obj:PivotTo(cf)
		else
			obj.CFrame = cf
		end
		if a >= 1 then
			conn:Disconnect()
			done()
		end
	end)
end

local function findAnimal(id: number): Model?
	local folder = workspace:FindFirstChild("Animals")
	if folder then
		for _, m in folder:GetChildren() do
			if m:GetAttribute("AnimalId") == id then
				return m :: Model
			end
		end
	end
	return nil
end

local function poof(info: any, model: Model?)
	local pos: Vector3 = info.pos
	local h: number = info.height or 2
	local mine = info.userId == player.UserId
	local cfg = Configs.Defeat
	-- 1. dyret springer i blokke i sine egne farver
	local blocks: { BasePart } = {}
	if model then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				if d.Name == "Block" then
					table.insert(blocks, d)
				end
				d.LocalTransparencyModifier = 1
			end
		end
		local bar = model:FindFirstChild("AnimalBar", true)
		if bar then
			bar:Destroy()
		end
	end
	local vox = (model and model:GetAttribute("Vox") :: number?) or 0.15
	local n = math.min(cfg.MaxBlocks, #blocks * 3)
	for i = 1, n do
		local src = blocks[math.random(1, #blocks)]
		local s = vox * math.random(2, 4)
		local off = (Vector3.new(math.random(), math.random(), math.random()) - Vector3.one * 0.5) * src.Size
		local p = part({ Size = Vector3.one * s, Color = src.Color, CFrame = src.CFrame * CFrame.new(off), Anchored = false, CanCollide = true, Material = Enum.Material.Plastic })
		p.CollisionGroup = "Default"
		local dir = (p.Position - pos + Vector3.new(0, h * 0.5, 0)).Unit
		p.AssemblyLinearVelocity = dir * (12 + math.random() * 18) + Vector3.new(0, 10 + math.random() * 12, 0)
		p.AssemblyAngularVelocity = Vector3.new(math.random() * 20 - 10, math.random() * 20 - 10, math.random() * 20 - 10)
		TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.9 + math.random() * 0.4), { Transparency = 1 }):Play()
		Debris:AddItem(p, 1.9)
	end
	-- 2. røg og chokbølge
	for _ = 1, 6 do
		local ball = part({ Shape = Enum.PartType.Ball, Color = Color3.new(1, 1, 1), Transparency = 0.25, Material = Enum.Material.SmoothPlastic, Size = Vector3.one * h * 0.5, CFrame = CFrame.new(pos + Vector3.new(math.random() - 0.5, math.random() * 0.5, math.random() - 0.5) * h) })
		TweenService:Create(ball, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * h * (1.6 + math.random()), Transparency = 1, CFrame = ball.CFrame + Vector3.new(0, h * 0.6, 0) }):Play()
		Debris:AddItem(ball, 0.55)
	end
	local ring = part({ Shape = Enum.PartType.Cylinder, Color = Color3.new(1, 1, 1), Material = Enum.Material.Neon, Transparency = 0.2, Size = Vector3.new(0.2, h, h), CFrame = CFrame.new(pos.X, pos.Y - h * 0.3, pos.Z) * CFrame.Angles(0, 0, math.pi / 2) })
	TweenService:Create(ring, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.2, h * 7, h * 7), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.4)
	floatText(pos + Vector3.new(0, h, 0), "POOF!", Color3.new(1, 1, 1), 1)
	Sfx.play("poof", pos)
	if not mine then
		return
	end
	shakeUntil, shakePower = os.clock() + 0.25, 0.35
	-- 3. mønter: springer ud, ligger lidt, flyver i bue til spilleren
	local coins = info.coins or 0
	local nCoins = math.clamp(math.ceil(coins / 4), 3, 10)
	Sfx.play("coins_spill", pos)
	for i = 1, nCoins do
		local c = part({ Shape = Enum.PartType.Cylinder, Color = Color3.fromRGB(255, 200, 40), Material = Enum.Material.SmoothPlastic, Size = Vector3.new(0.25, 0.9, 0.9), CFrame = CFrame.new(pos), Anchored = false, CanCollide = true })
		local a = math.random() * math.pi * 2
		c.AssemblyLinearVelocity = Vector3.new(math.cos(a) * 9, 16 + math.random() * 6, math.sin(a) * 9)
		task.delay(cfg.CoinsLie + i * 0.04, function()
			if not c.Parent then
				return
			end
			c.Anchored = true
			c.CanCollide = false
			flyTo(c, 0.45, function()
				c:Destroy()
				Sfx.play("coin_pickup")
				if i == nCoins then
					local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
					floatText((if hrp then hrp.Position else pos) + Vector3.new(0, 3, 0), "+" .. coins, Color3.fromRGB(255, 210, 40), 1)
				end
			end)
		end)
	end
	-- 4. kødet rejser sig med en lyssøjle i sjældenhedens farve og flyver til spilleren
	local color = Configs.Rarity[info.rarity] and Configs.Rarity[info.rarity].Color or Color3.new(1, 1, 1)
	local meat = MeatModel.build(1)
	meat:PivotTo(CFrame.new(pos))
	meat.Parent = workspace
	local pillar = part({ Shape = Enum.PartType.Cylinder, Color = color, Material = Enum.Material.Neon, Transparency = 0.55, Size = Vector3.new(0.1, 1.6, 1.6), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2) })
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 10
	light.Brightness = 3
	light.Parent = pillar
	TweenService:Create(pillar, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(9, 1.6, 1.6), CFrame = CFrame.new(pos + Vector3.new(0, 4.5, 0)) * CFrame.Angles(0, 0, math.pi / 2) }):Play()
	Sfx.play("meat_reveal", pos)
	local t0 = os.clock()
	local rise
	rise = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local up = math.min(1, t / 0.5)
		meat:PivotTo(CFrame.new(pos + Vector3.new(0, 0.5 + 2.5 * (1 - (1 - up) ^ 2) + math.sin(t * 4) * 0.15, 0)) * CFrame.Angles(0, t * 3, 0.3))
		if t >= cfg.MeatShow then
			rise:Disconnect()
			TweenService:Create(pillar, TweenInfo.new(0.3), { Transparency = 1 }):Play()
			Debris:AddItem(pillar, 0.35)
			Sfx.play("pickup_whoosh")
			flyTo(meat, 0.45, function()
				meat:Destroy()
				local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				floatText((if hrp then hrp.Position else pos) + Vector3.new(0, 4, 0), "+1 " .. info.rarity .. " Meat", color, 0.9)
			end)
		end
	end)
end

function DefeatFx.start()
	-- kamera-ryst lige efter kameraet er sat
	RunService:BindToRenderStep("DefeatShake", Enum.RenderPriority.Camera.Value + 1, function()
		if os.clock() < shakeUntil and not player:GetAttribute("ShakeOff") then
			local cam = workspace.CurrentCamera
			local s = shakePower * (shakeUntil - os.clock()) / 0.25
			cam.CFrame *= CFrame.new((math.random() - 0.5) * s, (math.random() - 0.5) * s, 0)
		end
	end)
	-- slag-lyd på hvert af ens dinos bid (tilfældig variant, aldrig samme to gange i træk)
	Remotes.BiteRing.OnClientEvent:Connect(function()
		Sfx.play("hit")
	end)
	Remotes.Notify.OnClientEvent:Connect(function(info)
		if typeof(info) ~= "table" or info.kind ~= "poof" then
			return
		end
		local model = findAnimal(info.id)
		Sfx.play("death_roar", info.pos)
		task.delay(0.6, Sfx.play, "body_fall", info.pos)
		-- vent til dyret har vaklet og er væltet (PoofAt efter DefeatedAt)
		local at = (model and model:GetAttribute("DefeatedAt") :: number?) or workspace:GetServerTimeNow()
		task.delay(math.max(0, at + Configs.Defeat.PoofAt - workspace:GetServerTimeNow()), function()
			poof(info, model)
		end)
	end)
end

return DefeatFx
