--!strict
-- RoundHud: viser tiden i en runde (øverst i midten) og opsummeringen bagefter (coins, kød, level).
-- Husets stil (enkel version – fuld UI-pass i M8): mørkt panel med farvet top, sort kant, rund fed font.
-- Al tekst i spillet er på engelsk.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Configs = require(Shared:WaitForChild("Configs"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local RoundHud = {}

local FONT = Enum.Font.FredokaOne
local DARK = Color3.fromRGB(28, 42, 56)
local GREEN = Color3.fromRGB(63, 174, 58)

local function stroke(parent: Instance, thickness: number)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = Color3.fromRGB(16, 32, 46)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end
local function textStroke(label: TextLabel)
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Color = Color3.fromRGB(16, 32, 46)
	s.Parent = label
end
local function corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end
local function label(parent: Instance, text: string, size: number, y: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = FONT
	l.Text = text
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Size = UDim2.new(1, -24, 0, size)
	l.Position = UDim2.new(0, 12, 0, y)
	textStroke(l)
	l.Parent = parent
	return l
end

function RoundHud.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "RoundHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false

	-- tiden øverst i midten (ikke over joystick/hop-knap)
	local timer = Instance.new("Frame")
	timer.Name = "Timer"
	timer.AnchorPoint = Vector2.new(0.5, 0)
	timer.Position = UDim2.new(0.5, 0, 0, 8)
	timer.Size = UDim2.new(0, 190, 0, 52)
	timer.BackgroundColor3 = DARK
	timer.Visible = false
	stroke(timer, 3)
	corner(timer, 12)
	timer.Parent = gui
	local timerText = label(timer, "HUNT 3:00", 40, 6)

	-- opsummering i midten
	local summary = Instance.new("Frame")
	summary.Name = "Summary"
	summary.AnchorPoint = Vector2.new(0.5, 0.5)
	summary.Position = UDim2.new(0.5, 0, 0.42, 0)
	summary.Size = UDim2.new(0, 300, 0, 210)
	summary.BackgroundColor3 = DARK
	summary.Visible = false
	stroke(summary, 4)
	corner(summary, 16)
	summary.Parent = gui
	local top = Instance.new("Frame")
	top.BackgroundColor3 = GREEN
	top.Size = UDim2.new(1, 0, 0, 52)
	corner(top, 16)
	top.Parent = summary
	local title = label(top, "HUNT OVER", 40, 6)
	local line1 = label(summary, "", 34, 66)
	local line2 = label(summary, "", 34, 106)
	local line3 = label(summary, "", 34, 146)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local endsAt: number? = nil
	RunService.RenderStepped:Connect(function()
		if endsAt then
			local left = math.max(0, endsAt - workspace:GetServerTimeNow())
			timerText.Text = string.format("HUNT %d:%02d", left // 60, math.floor(left % 60))
		end
	end)

	local hideToken = 0
	Remotes.RoundState.OnClientEvent:Connect(function(info: any)
		if info.kind == "start" then
			endsAt = info.endsAt
			timer.Visible = true
			summary.Visible = false
		elseif info.kind == "end" then
			endsAt = nil
			timer.Visible = false
			local meat = 0
			for _, n in info.meat do
				meat += n
			end
			title.Text = if info.reason == "knockedOut" then "KNOCKED OUT!" else "HUNT OVER"
			line1.Text = string.format("+%d Coins", info.coins)
			line2.Text = string.format("+%d Meat", meat)
			line3.Text = if info.levels > 0 then string.format("+%d Level", info.levels) else "Feed your dino to grow!"
			summary.Visible = true
			hideToken += 1
			local mine = hideToken
			task.delay(Configs.Round.SummarySeconds, function()
				if hideToken == mine then
					summary.Visible = false
				end
			end)
		end
	end)
end

return RoundHud
