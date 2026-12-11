--!strict
-- TestCommands: chat-kommandoer til ejernes test. KUN i Studio og test-placen (Configs.TestPlaceId) – aldrig i live.
-- /level 10 · /coins 500 · /meat Rare 10 · /size 50 (højde i studs) · /heal · /hunt (teleport til porten + start runde)
-- Mangler (kommer med deres milepæl): klæk æg (M5), start boss (M5), spawn secret (M5).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Configs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Configs"))
local PlayerState = require(script.Parent:WaitForChild("PlayerState"))
local DinoController = require(script.Parent:WaitForChild("DinoController"))
local HuntRound = require(script.Parent:WaitForChild("HuntRound"))

local TestCommands = {}

local function allowed(): boolean
	return Configs.Flags.TestCommands and (RunService:IsStudio() or game.PlaceId == Configs.TestPlaceId)
end

-- Kommandoerne læses fra chatten med Player.Chatted (TextChatCommand lukkede Studio-playtesten 11. dec.)
local commands: { [string]: (Player, { string }) -> () } = {}
local function command(_name: string, alias: string, fn: (Player, { string }) -> ())
	commands[alias] = fn
end

local function onChat(player: Player, message: string)
	local args = string.split(message, " ")
	local fn = commands[string.lower(args[1] or "")]
	if fn and allowed() then
		fn(player, args)
	end
end

local function num(s: string?, default: number): number
	local n = tonumber(s or "")
	return if n and n == n then n else default
end

function TestCommands.start()
	if not allowed() then
		return
	end
	command("TestLevel", "/level", function(p, a)
		PlayerState.setLevel(p, num(a[2], 10))
		DinoController.applyLevel(p)
	end)
	command("TestCoins", "/coins", function(p, a)
		PlayerState.addCoins(p, math.floor(num(a[2], 500)))
	end)
	command("TestMeat", "/meat", function(p, a)
		local kind = if a[2] and Configs.Rarity[a[2]] then a[2] else "Common"
		PlayerState.addMeat(p, kind, math.floor(num(a[3], 10)))
	end)
	command("TestSize", "/size", function(p, a)
		DinoController.applyLevel(p, math.clamp(num(a[2], 50), 1, 60))
	end)
	command("TestHeal", "/heal", function(p)
		DinoController.heal(p)
	end)
	command("TestHunt", "/hunt", function(p)
		local gate = HuntRound.gate("Forest")
		local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if gate and hrp then
			hrp.CFrame = CFrame.new(gate.Position + gate.CFrame.LookVector * 14 - Vector3.new(0, gate.Size.Y / 2 - 4, 0))
			task.wait(0.2)
			HuntRound.start(p, "Forest")
		end
	end)
	Players.PlayerAdded:Connect(function(p)
		p.Chatted:Connect(function(m)
			onChat(p, m)
		end)
	end)
	for _, p in Players:GetPlayers() do
		p.Chatted:Connect(function(m)
			onChat(p, m)
		end)
	end
end

return TestCommands
