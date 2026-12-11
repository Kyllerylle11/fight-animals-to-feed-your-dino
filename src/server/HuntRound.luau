--!strict
-- HuntRound: runder ved biomets port. Spilleren starter en runde ved porten ("Start Hunt"), den varer
-- Configs.Round.DurationSeconds, eller til dinoen er slået ud. Bagefter får klienten en opsummering
-- (coins, kød, level). Det tjente beholder man altid. Porten er Parts med tagget "AnimalGate" og attributten Biome.
-- Andre systemer: HuntRound.addReward (kamp), HuntRound.finish (dinoen slået ud), HuntRound.playersIn(biome).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Configs = require(Shared:WaitForChild("Configs"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local PlayerState = require(script.Parent:WaitForChild("PlayerState"))

type Round = { biome: string, endsAt: number, coins: number, meat: { [string]: number }, levelStart: number }

local HuntRound = {}
local rounds: { [Player]: Round } = {}
local gates: { [string]: BasePart } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function unlocked(_player: Player, biome: string): boolean
	return biome == "Forest" -- M1: kun skoven. Biomes-systemet (M3) låser resten op
end

function HuntRound.isActive(player: Player): boolean
	return rounds[player] ~= nil
end

function HuntRound.biomeOf(player: Player): string?
	local r = rounds[player]
	return if r then r.biome else nil
end

function HuntRound.gate(biome: string): BasePart?
	return gates[biome]
end

function HuntRound.playersIn(biome: string): { Player }
	local list = {}
	for p, r in rounds do
		if r.biome == biome then
			table.insert(list, p)
		end
	end
	return list
end

function HuntRound.addReward(player: Player, coins: number, meatKind: string?)
	local r = rounds[player]
	PlayerState.addCoins(player, coins)
	if meatKind then
		PlayerState.addMeat(player, meatKind, 1)
	end
	if r then
		r.coins += coins
		if meatKind then
			r.meat[meatKind] = (r.meat[meatKind] or 0) + 1
		end
	end
end

function HuntRound.start(player: Player, biome: string): boolean
	local gate = gates[biome]
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if rounds[player] or not gate or not hrp or not unlocked(player, biome) then
		return false
	end
	if (hrp.Position - gate.Position).Magnitude > Configs.Round.PromptDistance + 8 then
		return false
	end
	local s = PlayerState.get(player)
	local r: Round = { biome = biome, endsAt = now() + Configs.Round.DurationSeconds, coins = 0, meat = {}, levelStart = if s then s.level else 1 }
	rounds[player] = r
	player:SetAttribute("RoundBiome", biome)
	player:SetAttribute("RoundEndsAt", r.endsAt)
	Remotes.RoundState:FireClient(player, { kind = "start", biome = biome, endsAt = r.endsAt })
	return true
end

function HuntRound.finish(player: Player, reason: string)
	local r = rounds[player]
	if not r then
		return
	end
	rounds[player] = nil
	player:SetAttribute("RoundBiome", nil)
	player:SetAttribute("RoundEndsAt", nil)
	local s = PlayerState.get(player)
	Remotes.RoundState:FireClient(player, {
		kind = "end",
		reason = reason, -- "time" | "knockedOut" | "left"
		coins = r.coins,
		meat = r.meat,
		levels = (if s then s.level else r.levelStart) - r.levelStart,
	})
end

function HuntRound.init()
	-- "Start Hunt" ved hver port (virker med mus, touch og gamepad)
	for _, gate in CollectionService:GetTagged("AnimalGate") do
		if gate:IsA("BasePart") then
			local biome = gate:GetAttribute("Biome")
			if typeof(biome) == "string" and Configs.Biomes[biome] then
				gates[biome] = gate
				local prompt = Instance.new("ProximityPrompt")
				prompt.Name = "StartHunt"
				prompt.ActionText = "Start Hunt"
				prompt.ObjectText = Configs.Biomes[biome].DisplayName
				prompt.KeyboardKeyCode = Enum.KeyCode.E
				prompt.HoldDuration = 0.3
				prompt.MaxActivationDistance = Configs.Round.PromptDistance
				prompt.RequiresLineOfSight = false
				prompt.Parent = gate
				prompt.Triggered:Connect(function(player)
					HuntRound.start(player, biome)
				end)
			end
		end
	end
	-- samme vej via remote (fx en knap i UI senere) – valideres som alt andet
	Remotes.StartRound.OnServerEvent:Connect(function(player, biome)
		if typeof(biome) ~= "string" or not Remotes.allow(player, "StartRound", 2) then
			return
		end
		HuntRound.start(player, biome)
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 then
			return
		end
		acc = 0
		local t = now()
		for p, r in rounds do
			if t >= r.endsAt then
				HuntRound.finish(p, "time")
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		rounds[p] = nil
		Remotes.forget(p)
	end)
end

return HuntRound
