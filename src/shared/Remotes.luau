--!strict
-- Remotes: ALLE remotes i spillet ét sted (kodestandarden). Serveren laver dem, klienten venter på dem.
-- Klient → server (serveren validerer ALT og rate-limiter): StartRound, SelectTarget, BiteInput, FeedDino
-- Server → klient: RoundState (runde startet/sluttet + opsummering), BiteRing (timing-ring), Notify (korte beskeder)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = { "StartRound", "SelectTarget", "BiteInput", "FeedDino", "RoundState", "BiteRing", "Notify" }

local folder: Instance
if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in NAMES do
		if not folder:FindFirstChild(name) then
			local r = Instance.new("RemoteEvent")
			r.Name = name
			r.Parent = folder
		end
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes")
end

local Remotes = {
	StartRound = folder:WaitForChild("StartRound") :: RemoteEvent,
	SelectTarget = folder:WaitForChild("SelectTarget") :: RemoteEvent,
	BiteInput = folder:WaitForChild("BiteInput") :: RemoteEvent,
	FeedDino = folder:WaitForChild("FeedDino") :: RemoteEvent,
	RoundState = folder:WaitForChild("RoundState") :: RemoteEvent,
	BiteRing = folder:WaitForChild("BiteRing") :: RemoteEvent,
	Notify = folder:WaitForChild("Notify") :: RemoteEvent,
}

-- Enkel rate-limit til serveren: højst `perSecond` kald pr. spiller pr. remote (ekstra kald ignoreres)
local buckets: { [string]: { [Player]: { t: number, n: number } } } = {}
function Remotes.allow(player: Player, remote: string, perSecond: number): boolean
	local b = buckets[remote]
	if not b then
		b = {}
		buckets[remote] = b
	end
	local now = os.clock()
	local s = b[player]
	if not s or now - s.t >= 1 then
		b[player] = { t = now, n = 1 }
		return true
	end
	s.n += 1
	return s.n <= perSecond
end
function Remotes.forget(player: Player)
	for _, b in buckets do
		b[player] = nil
	end
end

return Remotes
