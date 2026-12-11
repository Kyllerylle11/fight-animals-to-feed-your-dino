--!strict
-- PlayerState: spillerens coins, kød (rygsækken), level og XP. Serveren ejer tallene; klienten læser dem som
-- attributter på Player (Coins, Level, XP, Meat_Common, Meat_Rare, ...). M1: gemmes ikke (nulstilles ved rejoin).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Configs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Configs"))

export type State = { coins: number, level: number, xp: number, meat: { [string]: number } }

local PlayerState = {}
local states: { [Player]: State } = {}

local function publish(player: Player, s: State)
	player:SetAttribute("Coins", s.coins)
	player:SetAttribute("Level", s.level)
	player:SetAttribute("XP", s.xp)
	for kind in Configs.Rarity do
		player:SetAttribute("Meat_" .. kind, s.meat[kind] or 0)
	end
end

function PlayerState.get(player: Player): State?
	return states[player]
end

function PlayerState.addCoins(player: Player, amount: number)
	local s = states[player]
	if s then
		s.coins += amount
		publish(player, s)
	end
end

function PlayerState.addMeat(player: Player, kind: string, amount: number)
	local s = states[player]
	if s and Configs.Rarity[kind] then
		s.meat[kind] = (s.meat[kind] or 0) + amount
		publish(player, s)
	end
end

-- tager kød fra rygsækken; true hvis der var nok
function PlayerState.takeMeat(player: Player, kind: string, amount: number): boolean
	local s = states[player]
	if not s or (s.meat[kind] or 0) < amount then
		return false
	end
	s.meat[kind] -= amount
	publish(player, s)
	return true
end

-- XP lægges til; returnerer hvor mange level der blev nået
function PlayerState.addXP(player: Player, amount: number): number
	local s = states[player]
	if not s then
		return 0
	end
	local cfg = Configs.Growth
	s.xp += amount
	local ups = 0
	while s.level < cfg.MaxLevel and s.xp >= cfg.xpForLevel(s.level + 1) do
		s.xp -= cfg.xpForLevel(s.level + 1)
		s.level += 1
		ups += 1
	end
	publish(player, s)
	return ups
end

function PlayerState.setLevel(player: Player, level: number)
	local s = states[player]
	if s then
		s.level = math.clamp(math.floor(level), 1, Configs.Growth.MaxLevel)
		s.xp = 0
		publish(player, s)
	end
end

function PlayerState.start()
	local function add(player: Player)
		local s: State = { coins = 0, level = 1, xp = 0, meat = {} }
		states[player] = s
		publish(player, s)
	end
	Players.PlayerAdded:Connect(add)
	for _, p in Players:GetPlayers() do
		add(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		states[p] = nil
	end)
end

return PlayerState
