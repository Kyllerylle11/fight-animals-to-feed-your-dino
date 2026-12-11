--!strict
-- Backpack (HUD): hotbar nederst (1 2 3 … med kødet som 3D-model og antal), rygsæk- og indstillinger-knap øverst ved
-- siden af Roblox' egne knapper, rygsæk-vindue (alt kød), indstillinger og penge nederst til venstre (seddelbundt + tal).
-- Fodring: vælg kød i hotbaren (klik, tast 1-9 eller gamepad DPad) → tryk på din dino → FeedDino (serveren validerer).
-- Stil: referencerne fra ejerne 11. dec. (mørkegrønne gennemsigtige felter, hvidt tal i hjørnet, hvid kant på valgt felt,
-- Fredoka One med tyk sort kant). Al tekst i spillet er på engelsk.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Configs = require(Shared:WaitForChild("Configs"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local MeatModel = require(Shared:WaitForChild("MeatModel"))

local Backpack = {}
local player = Players.LocalPlayer
local KINDS = { "Common", "Rare", "Epic", "Legendary" }
local selected: string? = nil
local FONT = Enum.Font.FredokaOne
local SLOT_BG = Color3.fromRGB(38, 70, 30)
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine }

local function ui(class: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(class)
	for k, v in props do
		(inst :: any)[k] = v
	end
	inst.Parent = parent
	return inst
end

local function corner(p: Instance, r: number)
	ui("UICorner", { CornerRadius = UDim.new(0, r) }, p)
end

local function text(parent: Instance, t: string, color: Color3, size: UDim2, pos: UDim2?, stroke: number?): TextLabel
	local l = ui("TextLabel", { BackgroundTransparency = 1, Size = size, Position = pos or UDim2.new(), Font = FONT, TextScaled = true, Text = t, TextColor3 = color }, parent)
	ui("UIStroke", { Thickness = stroke or 2.5, Color = Color3.new(0, 0, 0) }, l)
	return l
end

-- Kort tal: 1.2K, 3.4M, 5.6B
local function short(n: number): string
	local units = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
	for _, u in units do
		if n >= u[1] then
			local v = n / u[1]
			return (if v < 100 then string.format("%.1f", v):gsub("%.0$", "") else tostring(math.floor(v))) .. u[2]
		end
	end
	return tostring(math.floor(n))
end

-- 3D-billede af kødet i et felt
local function meatView(parent: Instance, glow: Color3?): ViewportFrame
	local vp = ui("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.86, 0.86), Position = UDim2.fromScale(0.07, 0.1), Ambient = Color3.fromRGB(200, 200, 200), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-1, -1, -0.5) }, parent)
	local meat = MeatModel.build(1)
	meat:PivotTo(CFrame.Angles(0, math.rad(-30), math.rad(20)))
	meat.Parent = vp
	local cam = ui("Camera", { FieldOfView = 30 }, vp)
	cam.CFrame = CFrame.lookAt(Vector3.new(-0.2, 0.9, 3.5), Vector3.new(-0.2, 0, 0))
	vp.CurrentCamera = cam
	if glow then
		vp.ImageColor3 = Color3.new(1, 1, 1)
	end
	return vp
end

-- ikoner tegnet med UI (ingen billeder/emoji): rygsæk og tandhjul i hvid streg som Roblox' egne
local function backpackIcon(parent: Instance)
	local body = ui("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromScale(0.46, 0.5) }, parent)
	corner(body, 7)
	ui("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2.5 }, body)
	local handle = ui("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.33), Size = UDim2.fromScale(0.22, 0.14) }, parent)
	corner(handle, 5)
	ui("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2.5 }, handle)
	local pocket = ui("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromScale(0.26, 0.16) }, parent)
	corner(pocket, 3)
	ui("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }, pocket)
end

local function gearIcon(parent: Instance)
	for i = 0, 3 do
		local tooth = ui("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.16, 0.62), Rotation = i * 45, BorderSizePixel = 0 }, parent)
		corner(tooth, 2)
	end
	local ring = ui("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.44, 0.44) }, parent)
	corner(ring, 100)
	local hole = ui("Frame", { BackgroundColor3 = Color3.fromRGB(25, 25, 27), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.2, 0.2) }, parent)
	corner(hole, 100)
end

-- seddelbundt (penge-ikon)
local function cashIcon(parent: Instance)
	for i = 2, 0, -1 do
		local bill = ui("Frame", { BackgroundColor3 = Color3.fromRGB(96, 196, 70), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + i * 0.05, 0.5 - i * 0.08), Size = UDim2.fromScale(0.82, 0.46), Rotation = -12 }, parent)
		corner(bill, 4)
		ui("UIStroke", { Thickness = 2.5, Color = Color3.fromRGB(20, 40, 16) }, bill)
		if i == 0 then
			local band = ui("Frame", { BackgroundColor3 = Color3.fromRGB(250, 200, 50), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.2, 1), BorderSizePixel = 0 }, bill)
			ui("UIStroke", { Thickness = 1.5, Color = Color3.fromRGB(120, 80, 10) }, band)
			local coin = ui("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.3, 0.8), Position = UDim2.fromScale(0.08, 0.1), Font = FONT, TextScaled = true, Text = "$", TextColor3 = Color3.fromRGB(30, 90, 30) }, bill)
			_ = coin
		end
	end
end

-- Fodret: hvidt blink på dinoen, "YUM! +2 XP", hjerter, "LEVEL 2!" og kameraet zoomer ud, når dinoen vokser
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

local function floatText(pos: Vector3, t: string, color: Color3, rise: number)
	local anchor = ui("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(pos) }, workspace)
	local bb = ui("BillboardGui", { Size = UDim2.fromOffset(240, 50), AlwaysOnTop = true, LightInfluence = 0 }, anchor)
	local l = text(bb, t, color, UDim2.fromScale(1, 1), nil, 3)
	TweenService:Create(anchor, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(pos + Vector3.new(0, rise, 0)) }):Play()
	TweenService:Create(l, TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.6), { TextTransparency = 1 }):Play()
	Debris:AddItem(anchor, 1.2)
end

local function fed(info: any)
	local dino = myDino()
	local root = dino and dino.PrimaryPart
	if not dino or not root then
		return
	end
	local h = (dino:GetAttribute("HeightStuds") :: number?) or 4
	floatText(root.Position + Vector3.new(0, h * 0.7, 0), "YUM! +" .. info.xp .. " XP", Color3.fromRGB(110, 235, 110), 2)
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
	local pg = player:WaitForChild("PlayerGui")
	local gui = ui("ScreenGui", { Name = "Hud", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, pg)

	-- PENGE nederst til venstre: seddelbundt + stort grønt tal med tyk sort kant
	local money = ui("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -12), Size = UDim2.fromOffset(260, 64) }, gui)
	local icon = ui("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(72, 64) }, money)
	cashIcon(icon)
	local moneyText = text(money, "0", Color3.fromRGB(120, 230, 80), UDim2.new(1, -80, 1, -4), UDim2.fromOffset(80, 2), 4)
	moneyText.TextXAlignment = Enum.TextXAlignment.Left
	local function updateCoins()
		moneyText.Text = short((player:GetAttribute("Coins") :: number?) or 0)
	end
	player:GetAttributeChangedSignal("Coins"):Connect(updateCoins)
	updateCoins()

	-- HOTBAR nederst i midten
	local bar = ui("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(0, 84), AutomaticSize = Enum.AutomaticSize.X }, gui)
	ui("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, bar)
	local hint = text(gui, "Tap your dino to feed it!", Color3.new(1, 1, 1), UDim2.fromOffset(340, 30), UDim2.new(0.5, -170, 1, -132), 3)
	hint.Visible = false
	local slots: { [string]: { frame: TextButton, count: TextLabel, num: TextLabel, stroke: UIStroke } } = {}
	local order: { string } = {}
	for i, kind in KINDS do
		local f = ui("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = SLOT_BG, BackgroundTransparency = 0.25, Size = UDim2.fromOffset(84, 84), LayoutOrder = i, Visible = false }, bar)
		corner(f, 12)
		local st = ui("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
		local tint = ui("Frame", { BackgroundColor3 = Configs.Rarity[kind].Color, BackgroundTransparency = 0.8, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, f)
		corner(tint, 12)
		meatView(f)
		local num = text(f, "1", Color3.new(1, 1, 1), UDim2.fromOffset(22, 22), UDim2.fromOffset(6, 3), 2)
		num.TextXAlignment = Enum.TextXAlignment.Left
		local count = text(f, "x0", Color3.new(1, 1, 1), UDim2.new(0.8, 0, 0.36, 0), UDim2.fromScale(0.1, 0.6), 3)
		local rar = text(f, kind, Configs.Rarity[kind].Color, UDim2.new(0.6, 0, 0, 16), UDim2.new(0.38, 0, 0, 4), 2)
		rar.TextXAlignment = Enum.TextXAlignment.Right
		slots[kind] = { frame = f, count = count, num = num, stroke = st }
		f.Activated:Connect(function()
			selected = if selected == kind then nil else kind
			Backpack.refresh()
		end)
	end

	-- RYGSÆK-VINDUE (alt kødet i et gitter) og INDSTILLINGER
	local window = ui("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(560, 330), BackgroundColor3 = Color3.fromRGB(56, 92, 40), BackgroundTransparency = 0.15, Visible = false }, gui)
	corner(window, 18)
	text(window, "Backpack", Color3.new(1, 1, 1), UDim2.fromOffset(260, 44), UDim2.fromOffset(22, 12), 3).TextXAlignment = Enum.TextXAlignment.Left
	local close = ui("TextButton", { Text = "X", Font = FONT, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = Color3.fromRGB(220, 60, 60), Size = UDim2.fromOffset(40, 40), Position = UDim2.new(1, -52, 0, 12) }, window)
	corner(close, 10)
	ui("UIStroke", { Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, close)
	local grid = ui("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(22, 70), Size = UDim2.new(1, -44, 1, -90) }, window)
	ui("UIGridLayout", { CellSize = UDim2.fromOffset(120, 140), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	local cards: { [string]: TextLabel } = {}
	for i, kind in KINDS do
		local c = ui("TextButton", { Text = "", AutoButtonColor = true, BackgroundColor3 = Color3.fromRGB(30, 54, 24), BackgroundTransparency = 0.2, LayoutOrder = i }, grid)
		corner(c, 12)
		local vp = meatView(c)
		vp.Size = UDim2.fromScale(0.86, 0.66)
		text(c, kind .. " Meat", Configs.Rarity[kind].Color, UDim2.new(0.9, 0, 0, 20), UDim2.new(0.05, 0, 0.7, 0), 2)
		cards[kind] = text(c, "x0", Color3.new(1, 1, 1), UDim2.new(0.9, 0, 0, 20), UDim2.new(0.05, 0, 0.84, 0), 2)
		c.Activated:Connect(function()
			selected = kind
			window.Visible = false
			Backpack.refresh()
		end)
	end
	local settings = ui("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(380, 230), BackgroundColor3 = Color3.fromRGB(44, 46, 56), BackgroundTransparency = 0.1, Visible = false }, gui)
	corner(settings, 18)
	text(settings, "Settings", Color3.new(1, 1, 1), UDim2.fromOffset(240, 44), UDim2.fromOffset(22, 12), 3).TextXAlignment = Enum.TextXAlignment.Left
	local close2 = close:Clone()
	close2.Parent = settings
	local function toggle(label: string, attr: string, y: number)
		text(settings, label, Color3.new(1, 1, 1), UDim2.fromOffset(200, 34), UDim2.fromOffset(24, y), 2).TextXAlignment = Enum.TextXAlignment.Left
		local b = ui("TextButton", { Font = FONT, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(100, 40), Position = UDim2.new(1, -124, 0, y - 3) }, settings)
		corner(b, 10)
		ui("UIStroke", { Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		local function show()
			local off = player:GetAttribute(attr) == true
			b.Text = if off then "OFF" else "ON"
			b.BackgroundColor3 = if off then Color3.fromRGB(200, 60, 60) else Color3.fromRGB(80, 190, 70)
		end
		b.Activated:Connect(function()
			player:SetAttribute(attr, not (player:GetAttribute(attr) == true))
			show()
		end)
		show()
	end
	toggle("Sound effects", "SfxOff", 80)
	toggle("Camera shake", "ShakeOff", 140)

	-- KNAPPER ØVERST ved siden af Roblox' egne (rygsæk og indstillinger), samme mørke runde stil
	local top = ui("ScreenGui", { Name = "TopButtons", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets }, pg)
	local row = ui("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, top)
	ui("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), VerticalAlignment = Enum.VerticalAlignment.Center }, row)
	ui("UIPadding", { PaddingLeft = UDim.new(0, 6) }, row)
	local function topButton(name: string, draw: (Instance) -> (), onClick: () -> ())
		local b = ui("TextButton", { Name = name, Text = "", AutoButtonColor = true, BackgroundColor3 = Color3.fromRGB(18, 18, 21), BackgroundTransparency = 0.3, Size = UDim2.new(1, -8, 1, -8), SizeConstraint = Enum.SizeConstraint.RelativeYY }, row)
		ui("UIAspectRatioConstraint", { AspectRatio = 1 }, b)
		corner(b, 100)
		draw(b)
		b.Activated:Connect(onClick)
	end
	local function openWindow(w: Frame)
		local open = not w.Visible
		window.Visible = false
		settings.Visible = false
		w.Visible = open
	end
	topButton("BackpackButton", backpackIcon, function()
		openWindow(window)
	end)
	topButton("SettingsButton", gearIcon, function()
		openWindow(settings)
	end)
	close.Activated:Connect(function()
		window.Visible = false
	end)
	close2.Activated:Connect(function()
		settings.Visible = false
	end)

	function Backpack.refresh()
		order = {}
		for _, kind in KINDS do
			local n = (player:GetAttribute("Meat_" .. kind) :: number?) or 0
			local s = slots[kind]
			s.frame.Visible = n > 0
			if n > 0 then
				table.insert(order, kind)
				s.num.Text = tostring(#order)
			end
			s.count.Text = if n > 1 then "x" .. n else ""
			cards[kind].Text = "x" .. n
			if selected == kind and n <= 0 then
				selected = nil
			end
		end
		for kind, s in slots do
			s.stroke.Thickness = if selected == kind then 4 else 0
		end
		hint.Visible = selected ~= nil
	end
	for _, kind in KINDS do
		player:GetAttributeChangedSignal("Meat_" .. kind):Connect(Backpack.refresh)
	end
	Backpack.refresh()

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local k = table.find(KEYS, input.KeyCode)
		if k and order[k] then
			selected = if selected == order[k] then nil else order[k]
			Backpack.refresh()
		elseif input.KeyCode == Enum.KeyCode.G or input.KeyCode == Enum.KeyCode.ButtonY then
			openWindow(window)
		elseif input.KeyCode == Enum.KeyCode.DPadRight or input.KeyCode == Enum.KeyCode.DPadLeft then
			if #order > 0 then
				local i = (selected and table.find(order, selected)) or 0
				i = (i + (if input.KeyCode == Enum.KeyCode.DPadRight then 1 else -1) - 1) % #order + 1
				selected = order[i]
				Backpack.refresh()
			end
		elseif selected and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonA) then
			-- valgt kød + tryk på egen dino → fodr (gamepad: A fodrer direkte)
			local dino = myDino()
			if input.KeyCode == Enum.KeyCode.ButtonA then
				if dino then
					Remotes.FeedDino:FireServer(selected)
				end
				return
			end
			local cam = workspace.CurrentCamera
			if cam and dino then
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Include
				params.FilterDescendantsInstances = { dino }
				local ray = cam:ScreenPointToRay(input.Position.X, input.Position.Y)
				if workspace:Raycast(ray.Origin, ray.Direction * 400, params) then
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
	_ = GuiService
end

-- (sættes i start)
function Backpack.refresh() end

return Backpack
