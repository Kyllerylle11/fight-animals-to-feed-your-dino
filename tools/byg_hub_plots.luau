--!strict
-- Bygger en simpel hub med 8 plots syd for spawn (M1.11 – flyttet frem fra M4). Køres ÉN gang i Studio (Edit).
-- Workspace.Map.Hub: græs (top y = 1 som skoven), en sti i midten og 8 plots (2 rækker á 4) med hegn, dino-plads og skilt.
-- Hvert plot: Model "Plot<n>" med tagget "Plot", attributten Index og delene Base, DinoSpot og Sign (SurfaceGui "SignGui").
-- Alt i hele studs med stud-materialet "Studs". Findes Hub allerede, gøres intet (intet slettes).
local CollectionService = game:GetService("CollectionService")
local map = workspace:WaitForChild("Map")
assert(not map:FindFirstChild("Hub"), "Hub findes allerede")

local function part(parent: Instance, name: string, size: Vector3, pos: Vector3, color: Color3, studs: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Position = pos
	p.Color = color
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if studs ~= false then
		p.MaterialVariant = "Studs"
	end
	p.Parent = parent
	return p
end

local GRASS = Color3.fromRGB(110, 190, 70)
local GRASS2 = Color3.fromRGB(96, 172, 60)
local DIRT = Color3.fromRGB(150, 105, 70)
local WOOD = Color3.fromRGB(120, 80, 48)
local hub = Instance.new("Folder")
hub.Name = "Hub"
part(hub, "Ground", Vector3.new(180, 1, 150), Vector3.new(0, 0.5, -100), GRASS)
part(hub, "Path", Vector3.new(180, 1, 14), Vector3.new(0, 0.6, -105), DIRT) -- 0.1 højere end græsset: ingen flimmer
part(hub, "PathToSpawn", Vector3.new(14, 1, 32), Vector3.new(0, 0.6, -40), DIRT)

local plots = Instance.new("Folder")
plots.Name = "Plots"
plots.Parent = hub
local index = 0
for row = 0, 1 do
	local zc = if row == 0 then -78 else -132 -- plottets midte
	local face = if row == 0 then -1 else 1 -- retning mod stien (z)
	for col = 0, 3 do
		index += 1
		local xc = -63 + col * 42
		local m = Instance.new("Model")
		m.Name = "Plot" .. index
		local base = part(m, "Base", Vector3.new(36, 1, 36), Vector3.new(xc, 1.5, zc), if index % 2 == 0 then GRASS else GRASS2)
		part(m, "DinoSpot", Vector3.new(14, 1, 14), Vector3.new(xc, 1.6, zc), Color3.fromRGB(200, 180, 120))
		-- hegn på tre sider (åbent mod stien)
		local back = zc - face * 17.5
		part(m, "FenceBack", Vector3.new(36, 2, 1), Vector3.new(xc, 3, back), WOOD)
		part(m, "FenceLeft", Vector3.new(1, 2, 35), Vector3.new(xc - 17.5, 3, zc - face * 0.5), WOOD)
		part(m, "FenceRight", Vector3.new(1, 2, 35), Vector3.new(xc + 17.5, 3, zc - face * 0.5), WOOD)
		-- skilt ved indgangen, vendt mod stien
		local signZ = zc + face * 16
		part(m, "SignPostL", Vector3.new(1, 6, 1), Vector3.new(xc - 9, 5, signZ), WOOD)
		part(m, "SignPostR", Vector3.new(1, 6, 1), Vector3.new(xc + 9, 5, signZ), WOOD)
		local sign = part(m, "Sign", Vector3.new(20, 4, 1), Vector3.new(xc, 8, signZ), Color3.fromRGB(150, 100, 60))
		local gui = Instance.new("SurfaceGui")
		gui.Name = "SignGui"
		gui.Face = if face < 0 then Enum.NormalId.Front else Enum.NormalId.Back
		gui.PixelsPerStud = 40
		local label = Instance.new("TextLabel")
		label.Name = "Text"
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Text = "Empty Plot"
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 4
		stroke.Parent = label
		label.Parent = gui
		gui.Parent = sign
		m.PrimaryPart = base
		m:SetAttribute("Index", index)
		CollectionService:AddTag(m, "Plot")
		m.Parent = plots
	end
end
hub.Parent = map
game:GetService("ChangeHistoryService"):SetWaypoint("Hub med 8 plots")
return "ok: hub med " .. index .. " plots"
