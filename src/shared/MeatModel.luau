--!strict
-- MeatModel: kød-stykket (kølle med knogle) bygget af små blokke i stud-stil. Bruges af døds-effekten (flyver til
-- spilleren) og af hotbaren (3D-billede). Sjældenheden vises med glød, ikke en ny model (som skillens koed.py).

local MeatModel = {}

local MEAT = Color3.fromRGB(176, 66, 44)
local MEAT_DARK = Color3.fromRGB(128, 44, 30)
local MEAT_TOP = Color3.fromRGB(206, 96, 62)
local FAT = Color3.fromRGB(240, 196, 160)
local BONE = Color3.fromRGB(244, 236, 214)

-- { x, y, z, sx, sy, sz, farve } i enheder af 0.2 studs; kødet peger mod +x, knoglen mod -x
local BLOCKS = {
	{ 0, 0, 0, 5, 4, 4, MEAT },
	{ 1, 0.5, 0, 5, 4, 3.5, MEAT },
	{ 0.5, 2, 0, 4, 1, 3, MEAT_TOP },
	{ 2.5, -1.5, 0, 3, 1, 3, MEAT_DARK },
	{ -1.5, 1, 1.5, 2, 2, 1, MEAT_DARK },
	{ 3, 1, -1.5, 1, 1, 1, FAT },
	{ -4, 0, 0, 4, 1.5, 1.5, BONE },
	{ -6.5, 0.8, 0, 1.5, 1.5, 1.5, BONE },
	{ -6.5, -0.8, 0, 1.5, 1.5, 1.5, BONE },
}

-- Byg kødet. scale 1 ≈ 2 studs langt. Returnerer en Model med PrimaryPart "Core" (usynlig, i midten)
function MeatModel.build(scale: number?): Model
	local s = 0.2 * (scale or 1)
	local m = Instance.new("Model")
	m.Name = "Meat"
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Size = Vector3.one * s
	core.Transparency = 1
	core.Anchored = true
	core.CanCollide = false
	core.CanQuery = false
	core.CanTouch = false
	core.Parent = m
	for _, b in BLOCKS do
		local p = Instance.new("Part")
		p.Name = "Block"
		p.Size = Vector3.new(b[4], b[5], b[6]) * s
		p.CFrame = CFrame.new(b[1] * s, b[2] * s, b[3] * s)
		p.Color = b[7] :: Color3
		p.Material = Enum.Material.Plastic
		p.MaterialVariant = "Studs_010"
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Parent = m
	end
	m.PrimaryPart = core
	return m
end

return MeatModel
