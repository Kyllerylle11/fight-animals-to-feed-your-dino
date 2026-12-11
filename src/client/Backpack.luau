--!strict
-- Backpack: POOF-effekten, coins og kød der flyver til spilleren, coin-tæller og rygsækken.
-- Rygsækken åbnes med knappen, G eller ButtonY. Vælg et stykke kød og klik/tryk på din dino → FeedDino (M1.9).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Configs = require(Shared:WaitForChild("Configs"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Backpack = {}
local player = Players.LocalPlayer
local KINDS = { "Common", "Rare", "Epic", "Legendary" }
local selected: string? = nil
local MEAT_COLOR = Color3.fromRGB(196, 74, 52)

local function ui(class: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(class)
	for k, v in props do
		(inst :: any)[k] = v
	end
	inst.Parent = parent
	return inst
end

local function deco(f: GuiObject, color: Color3)
	f.BackgroundColor3 = color
	ui("UICorner", { CornerRadius = UDim.new(0, 10) }, f)
	ui("UIStroke", { Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
end

local function text(parent: Instance, t: string, color: Color3, size: UDim2, pos: UDim2?): TextLabel
	local l = ui("TextLabel", {
		BackgroundTransparency = 1,
		Size = size,
		Position = pos or UDim2.new(),
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		Text = t,
		TextColor3 = color,
	}, parent)
	ui("UIStroke", { Thickness = 2 }, l)
	return l
end

-- Flydende tekst over et punkt i verden
local function floatText(pos: Vector3, t: string, color: Color3, rise: number)
	local anchor = ui("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(pos) }, workspace)
	local bb = ui("BillboardGui", { Size = UDim2.fromOffset(200, 44), AlwaysOnTop = true, LightInfluence = 0 }, anchor)
	local l = text(bb, t, color, UDim2.fromScale(1, 1))
	TweenService:Create(anchor, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(pos + Vector3.new(0, rise, 0)) }):Play()
	TweenService:Create(l, TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.6), { TextTransparency = 1 }):Play()
	Debris:AddItem(anchor, 1.2)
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

-- Fodret: "+2 XP" over dinoen, "LEVEL UP!" ved nyt level, og kameraet zoomer ud, når dinoen vokser
local function fed(info: any)
	local dino = myDino()
	local root = dino and dino.PrimaryPart
	if not dino or not root then
		return
	end
	local h = (dino:GetAttribute("HeightStuds") :: number?) or 4
	floatText(root.Position + Vector3.new(0, h * 0.7, 0), "YUM! +" .. info.xp .. " XP", Color3.fromRGB(110, 235, 110), 2)
	-- hvidt blink på dinoen, så man kan se, at den er fodret
	local flash = ui("Highlight", { FillColor = Color3.new(1, 1, 1), FillTransparency = 0.2, OutlineColor = Color3.new(1, 1, 1), DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, dino)
	TweenService:Create(flash, TweenInfo.new(0.5), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
	Debris:AddItem(flash, 0.55)
	for _ = 1, 6 do
		local p = ui("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Size = Vector3.one * 0.35, Color = Color3.fromRGB(255, 120, 150), Material = Enum.Material.Neon, CFrame = CFrame.new(root.Position) }, workspace)
		TweenService:Create(p, TweenInfo.new(0.7), { CFrame = CFrame.new(root.Position + Vector3.new(math.random() * 4 - 2, h * 0.6 + math.random() * 2, math.random() * 4 - 2)), Transparency = 1 }):Play()
		Debris:AddItem(p, 0.75)
	end
	if info.ups > 0 then
		floatText(root.Position + Vector3.new(0, h + 1, 0), "LEVEL " .. info.level .. "!", Color3.fromRGB(255, 210, 40), 4)
		task.delay(0.1, function()
			local nh = (dino:GetAttribute("HeightStuds") :: number?) or h
			player.CameraMinZoomDistance = math.clamp(nh * 1.3, 0.5, 70)
			player.CameraMaxZoomDistance = math.max(60, nh * 5)
		end)
	end
end

function Backpack.selected(): string?
	return selected
end

function Backpack.start()
	local gui = ui("ScreenGui", { Name = "Backpack", ResetOnSpawn = false }, player:WaitForChild("PlayerGui"))
	-- coins nederst til venstre
	local coinBox = ui("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -12), Size = UDim2.fromOffset(170, 48) }, gui)
	deco(coinBox, Color3.fromRGB(40, 40, 52))
	local coinText = text(coinBox, "0", Color3.fromRGB(255, 210, 40), UDim2.new(1, -16, 1, -10), UDim2.fromOffset(8, 5))
	local function updateCoins()
		coinText.Text = "$ " .. tostring(player:GetAttribute("Coins") or 0)
	end
	player:GetAttributeChangedSignal("Coins"):Connect(updateCoins)
	updateCoins()
	-- rygsæk-knap og panel
	local button = ui("TextButton", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -70), Size = UDim2.fromOffset(170, 56), Text = "", AutoButtonColor = true }, gui)
	deco(button, Color3.fromRGB(70, 170, 70))
	text(button, "BACKPACK", Color3.new(1, 1, 1), UDim2.new(1, -16, 1, -14), UDim2.fromOffset(8, 7))
	local panel = ui("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 190, 1, -12), Size = UDim2.fromOffset(250, 250), Visible = false }, gui)
	deco(panel, Color3.fromRGB(40, 40, 52))
	text(panel, "BACKPACK", Color3.new(1, 1, 1), UDim2.new(1, -20, 0, 30), UDim2.fromOffset(10, 6))
	local hint = text(panel, "Pick meat, then tap your dino", Color3.fromRGB(200, 200, 200), UDim2.new(1, -20, 0, 18), UDim2.fromOffset(10, 222))
	hint.TextScaled = true
	local rows: { [string]: TextButton } = {}
	local function refresh()
		for _, kind in KINDS do
			local n = player:GetAttribute("Meat_" .. kind) or 0
			local row = rows[kind]
			local label = row:FindFirstChild("Label") :: TextLabel
			label.Text = string.format("%s Meat  x%d", kind, n)
			local stroke = row:FindFirstChildOfClass("UIStroke") :: UIStroke
			stroke.Color = if selected == kind then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
			row.BackgroundTransparency = if n > 0 then 0 else 0.5
		end
		if selected and (player:GetAttribute("Meat_" .. selected) or 0) <= 0 then
			selected = nil
		end
	end
	for i, kind in KINDS do
		local row = ui("TextButton", { Position = UDim2.fromOffset(10, 40 + (i - 1) * 45), Size = UDim2.new(1, -20, 0, 38), Text = "" }, panel)
		deco(row, Color3.fromRGB(60, 60, 76))
		local l = text(row, "", Configs.Rarity[kind].Color, UDim2.new(1, -16, 1, -10), UDim2.fromOffset(8, 5))
		l.Name = "Label"
		rows[kind] = row
		row.Activated:Connect(function()
			selected = if selected == kind or (player:GetAttribute("Meat_" .. kind) or 0) <= 0 then nil else kind
			refresh()
		end)
		player:GetAttributeChangedSignal("Meat_" .. kind):Connect(refresh)
	end
	refresh()
	local function toggle()
		panel.Visible = not panel.Visible
	end
	button.Activated:Connect(toggle)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.G or input.KeyCode == Enum.KeyCode.ButtonY then
			toggle()
		elseif selected and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			-- valgt kød + tryk på egen dino → fodr
			local cam = workspace.CurrentCamera
			local folder = workspace:FindFirstChild("Dinos")
			if cam and folder then
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Include
				params.FilterDescendantsInstances = { folder }
				local ray = cam:ScreenPointToRay(input.Position.X, input.Position.Y)
				local hit = workspace:Raycast(ray.Origin, ray.Direction * 300, params)
				local inst: Instance? = hit and hit.Instance
				while inst and inst.Parent ~= folder do
					inst = inst.Parent
				end
				if inst and inst:GetAttribute("OwnerUserId") == player.UserId then
					Remotes.FeedDino:FireServer(selected)
				end
			end
		end
	end)
	Remotes.Notify.OnClientEvent:Connect(function(info)
		if typeof(info) == "table" and info.kind == "feed" then
			fed(info)
		end
	end)
end

return Backpack
