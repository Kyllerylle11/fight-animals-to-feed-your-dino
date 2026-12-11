--!strict
-- Sfx: spiller spillets egne lyde (fra sfx/ i kodemappen, uploadet til Roblox – ID'erne står i Configs.Sfx).
-- Sfx.play(navn, position?) – med position lyder den fra stedet, ellers som UI-lyd. "hit" vælger en tilfældig af
-- slag-varianterne og aldrig den samme to gange i træk. Mangler et ID (0), sker der ingenting.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local Configs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Configs"))

local Sfx = {}
local lastHit = 0

local function idFor(name: string): number
	local v = Configs.Sfx[name]
	if typeof(v) == "table" then
		local i = math.random(1, #v)
		if name == "hit" and #v > 1 and i == lastHit then
			i = i % #v + 1
		end
		lastHit = i
		return v[i]
	end
	return (v :: number?) or 0
end

function Sfx.play(name: string, pos: Vector3?, volume: number?)
	if game:GetService("Players").LocalPlayer:GetAttribute("SfxOff") then
		return -- slået fra i Settings
	end
	local id = idFor(name)
	if id == 0 then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. id
	s.Volume = volume or Configs.SfxVolume[name] or 0.6
	s.PlaybackSpeed = 0.95 + math.random() * 0.1
	if pos then
		local a = Instance.new("Attachment")
		a.WorldPosition = pos
		a.Parent = workspace.Terrain
		s.RollOffMaxDistance = 150
		s.Parent = a
		Debris:AddItem(a, 6)
	else
		s.Parent = SoundService
		Debris:AddItem(s, 6)
	end
	s:Play()
end

return Sfx
