--!strict
-- Bygger hub v2 + vægge rundt om hele kortet (feedback 11. dec., punkt 7 og 8). Køres fra Studio (Edit):
--   require(game.ServerScriptService.Server.Tools.BuildHubV2)()
-- Den gamle Workspace.Map.Hub flyttes til ServerStorage.Backup_Hub_v1 (slettes ikke).
-- Hub: skaktern-græs (16×16), sti, 8 plots (48×48) med kryds-hegn, åbning mod stien, skilt på pæle, dino-plads.
-- Vægge: brune skaktern-vægge (40 høje) med græskant på toppen rundt om skov + hub = kortets barriere.
-- Plots får tagget "Plot" + attributten Index og delene Base, DinoSpot og Sign (SurfaceGui "SignGui" > TextLabel "Text").

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local X0, X1 = -172, 140 -- kortets kanter (hele studs)
local Z0, Z1 = -184, 576
local HUB_Z1 = -24 -- hubben går fra Z0 til skovens start
local WALL_H, WALL_T = 40, 4

local GRASS_A = Color3.fromRGB(122, 204, 72)
local GRASS_B = Color3.fromRGB(108, 188, 62)
local DIRT_A = Color3.fromRGB(196, 132, 82)
local DIRT_B = Color3.fromRGB(176, 114, 68)
local WOOD = Color3.fromRGB(176, 96, 46)
local WOOD_DARK = Color3.fromRGB(84, 62, 52)
local PATH = Color3.fromRGB(170, 120, 78)

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, collide: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Anchored = true
	p.CanCollide = collide ~= false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.MaterialVariant = "Studs"
	p.Parent = parent
	return p
end

-- Kryds-hegn langs en linje fra a til b (y = jordens top). Stolper hver SEG studs, 2 skrå bjælker + top- og bundrække
local function fence(parent: Instance, a: Vector3, b: Vector3)
	local SEG, H = 8, 4
	local len = (b - a).Magnitude
	local dir = (b - a).Unit
	local n = math.max(1, math.floor(len / SEG + 0.5))
	local step = len / n
	local look = CFrame.lookAt(Vector3.zero, dir)
	for i = 0, n do
		local p = a + dir * step * i
		part(parent, "Post", Vector3.new(1.4, H + 1, 1.4), CFrame.new(p + Vector3.new(0, (H + 1) / 2, 0)) * look, WOOD_DARK)
	end
	for i = 0, n - 1 do
		local c = a + dir * step * (i + 0.5)
		local base = CFrame.new(c) * look
		part(parent, "Rail", Vector3.new(0.6, 0.8, step), base * CFrame.new(0, H - 0.2, 0), WOOD)
		part(parent, "Rail", Vector3.new(0.6, 0.8, step), base * CFrame.new(0, 0.8, 0), WOOD)
		local diag = math.sqrt(step * step + (H - 1) ^ 2)
		local ang = math.atan2(H - 1, step)
		part(parent, "Brace", Vector3.new(0.5, 0.7, diag), base * CFrame.new(0, H / 2 + 0.3, 0) * CFrame.Angles(ang, 0, 0), WOOD, false)
		part(parent, "Brace", Vector3.new(0.5, 0.7, diag), base * CFrame.new(0, H / 2 + 0.3, 0) * CFrame.Angles(-ang, 0, 0), WOOD, false)
	end
end

local function checker(parent: Instance, name: string, x0: number, x1: number, z0: number, z1: number, y: number, a: Color3, b: Color3, cell: number)
	local folder = Instance.new("Folder")
	folder.Name = name
	for x = x0, x1 - 1, cell do
		for z = z0, z1 - 1, cell do
			local w, d = math.min(cell, x1 - x), math.min(cell, z1 - z)
			local odd = (math.floor((x - x0) / cell) + math.floor((z - z0) / cell)) % 2 == 1
			part(folder, "Tile", Vector3.new(w, 1, d), CFrame.new(x + w / 2, y - 0.5, z + d / 2), if odd then b else a)
		end
	end
	folder.Parent = parent
end

-- Væg langs x (z fast) eller z (x fast): skaktern 20×20 i to brune nuancer + græskant der stikker 1 stud ud
local function wall(parent: Instance, alongX: boolean, fixed: number, from: number, to: number, inward: number)
	local CELL = 20
	for s = from, to - 1, CELL do
		local l = math.min(CELL, to - s)
		for row = 0, WALL_H / CELL - 1 do
			local odd = (math.floor((s - from) / CELL) + row) % 2 == 1
			local y = row * CELL + CELL / 2
			local size = if alongX then Vector3.new(l, CELL, WALL_T) else Vector3.new(WALL_T, CELL, l)
			local pos = if alongX then Vector3.new(s + l / 2, y, fixed) else Vector3.new(fixed, y, s + l / 2)
			part(parent, "Wall", size, CFrame.new(pos), if odd then DIRT_B else DIRT_A)
		end
	end
	local len = to - from
	local lipSize = if alongX then Vector3.new(len + 2, 2, WALL_T + 2) else Vector3.new(WALL_T + 2, 2, len + 2)
	local lipPos = if alongX then Vector3.new(from + len / 2, WALL_H + 1, fixed) else Vector3.new(fixed, WALL_H + 1, from + len / 2)
	part(parent, "GrassLip", lipSize, CFrame.new(lipPos), GRASS_A)
end

return function()
	local map = workspace:WaitForChild("Map")
	local old = map:FindFirstChild("Hub")
	if old then
		local backup = ServerStorage:FindFirstChild("Backup_Hub_v1") or Instance.new("Folder")
		backup.Name = "Backup_Hub_v1"
		backup.Parent = ServerStorage
		old.Parent = backup
	end
	assert(not map:FindFirstChild("Hub"), "Hub findes allerede")
	local hub = Instance.new("Folder")
	hub.Name = "Hub"

	-- jorden: skaktern-græs i hele hubbens bredde, sti i midten og op mod spawn
	checker(hub, "Ground", X0, X1, Z0, HUB_Z1, 1, GRASS_A, GRASS_B, 16)
	local pathZ = -103
	part(hub, "Path", Vector3.new(X1 - X0 - 8, 1, 16), CFrame.new((X0 + X1) / 2, 0.6, pathZ), PATH)
	part(hub, "PathToSpawn", Vector3.new(16, 1, HUB_Z1 - pathZ + 8), CFrame.new(-16, 0.6, (HUB_Z1 + pathZ) / 2 + 4), PATH)

	-- 8 plots, 2 rækker á 4, åbning mod stien
	local plots = Instance.new("Folder")
	plots.Name = "Plots"
	plots.Parent = hub
	local index = 0
	for row = 0, 1 do
		local zc = if row == 0 then -61 else -145
		local face = if row == 0 then -1 else 1 -- retning mod stien (z)
		for col = 0, 3 do
			index += 1
			local xc = -106 + col * 60
			local m = Instance.new("Model")
			m.Name = "Plot" .. index
			local base = part(m, "Base", Vector3.new(48, 0.2, 48), CFrame.new(xc, 1.1, zc), GRASS_A)
			base.Transparency = 1 -- usynlig: græsset under viser skakternet
			part(m, "DinoSpot", Vector3.new(16, 0.4, 16), CFrame.new(xc, 1.2, zc), Color3.fromRGB(226, 206, 150))
			local y = 1
			local back = zc - face * 24
			local front = zc + face * 24
			fence(m, Vector3.new(xc - 24, y, back), Vector3.new(xc + 24, y, back))
			fence(m, Vector3.new(xc - 24, y, back), Vector3.new(xc - 24, y, front))
			fence(m, Vector3.new(xc + 24, y, back), Vector3.new(xc + 24, y, front))
			fence(m, Vector3.new(xc - 24, y, front), Vector3.new(xc - 8, y, front)) -- åbning på 16 studs mod stien
			fence(m, Vector3.new(xc + 8, y, front), Vector3.new(xc + 24, y, front))
			-- skilt på to pæle ved indgangen
			local signZ = front + face * 3
			part(m, "SignPostL", Vector3.new(1.4, 8, 1.4), CFrame.new(xc - 7, 5, signZ), WOOD_DARK)
			part(m, "SignPostR", Vector3.new(1.4, 8, 1.4), CFrame.new(xc + 7, 5, signZ), WOOD_DARK)
			local sign = part(m, "Sign", Vector3.new(16, 5, 1), CFrame.new(xc, 8, signZ), Color3.fromRGB(150, 98, 56))
			part(m, "SignFrame", Vector3.new(17, 6, 0.8), CFrame.new(xc, 8, signZ - face * 0.2), WOOD_DARK)
			local gui = Instance.new("SurfaceGui")
			gui.Name = "SignGui"
			gui.Face = if face < 0 then Enum.NormalId.Front else Enum.NormalId.Back
			gui.PixelsPerStud = 40
			local label = Instance.new("TextLabel")
			label.Name = "Text"
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromScale(0.92, 0.8)
			label.Position = UDim2.fromScale(0.04, 0.1)
			label.Font = Enum.Font.FredokaOne
			label.TextScaled = true
			label.TextColor3 = Color3.new(1, 1, 1)
			label.Text = "Empty Plot"
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = 5
			stroke.Parent = label
			label.Parent = gui
			gui.Parent = sign
			m.PrimaryPart = base
			m:SetAttribute("Index", index)
			CollectionService:AddTag(m, "Plot")
			m.Parent = plots
			task.wait()
		end
	end

	-- vægge rundt om hele kortet (barriere)
	local walls = Instance.new("Folder")
	walls.Name = "BoundaryWalls"
	walls.Parent = map
	wall(walls, true, Z0 - WALL_T / 2, X0 - WALL_T, X1 + WALL_T, 1)
	wall(walls, true, Z1 + WALL_T / 2, X0 - WALL_T, X1 + WALL_T, -1)
	wall(walls, false, X0 - WALL_T / 2, Z0, Z1, 1)
	wall(walls, false, X1 + WALL_T / 2, Z0, Z1, -1)

	hub.Parent = map
	game:GetService("ChangeHistoryService"):SetWaypoint("Hub v2 + vægge")
	local n = 0
	for _, d in hub:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return "ok: hub v2 med " .. index .. " plots (" .. n .. " parts) + vægge"
end
