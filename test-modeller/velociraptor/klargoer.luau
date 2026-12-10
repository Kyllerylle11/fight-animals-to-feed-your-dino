--!strict
-- Klargør en importeret stud-voxel-dino til spillet (køres én gang i Studio, fx via MCP eller kommandolinjen).
-- Laver ServerStorage.Dinos.<Art>: én Model pr. led med en usynlig "Joint"-del i omdrejningspunktet (WorldPivot),
-- rigtige farver på SurfaceAppearance, og en usynlig "Root". Selve riggen (svejsninger og Motor6D) bygges af DinoRig i koden.
local SPECIES = "Velociraptor"
local SOURCE = game:GetService("ServerStorage"):FindFirstChild("Velociraptor_Import")
assert(SOURCE, "Importen mangler")
-- Fra GLB-filen (voxel-enheder): midten af hver mesh og hvert leds omdrejningspunkt
local MESH_CENTRES = {
	["Krop_bug"] = Vector3.new(3.5000, 17.5000, 0.0000),
	["Krop_oliven"] = Vector3.new(3.5000, 19.5000, 0.0000),
	["Krop_top"] = Vector3.new(3.0000, 25.0000, 0.0000),
	["Krop_striber"] = Vector3.new(2.5000, 22.0000, 0.0000),
	["Hals_bug"] = Vector3.new(14.5000, 21.5000, 0.0000),
	["Hals_oliven"] = Vector3.new(15.0000, 23.5000, 0.0000),
	["Hals_striber"] = Vector3.new(14.0000, 24.0000, 0.0000),
	["Hals_top"] = Vector3.new(13.5000, 25.5000, 0.0000),
	["Hoved_oliven"] = Vector3.new(27.0000, 27.5000, 0.0000),
	["Hoved_bug"] = Vector3.new(19.5000, 24.0000, 0.0000),
	["Hoved_tand"] = Vector3.new(25.5000, 25.5000, 0.0000),
	["Hoved_fjer"] = Vector3.new(23.5000, 33.5000, 0.0000),
	["Hoved_mund"] = Vector3.new(30.5000, 27.5000, 0.0000),
	["Hoved_glimt"] = Vector3.new(29.0000, 31.5000, 0.0000),
	["Hoved_top"] = Vector3.new(28.0000, 31.5000, 0.0000),
	["Hoved_striber"] = Vector3.new(26.5000, 29.0000, 0.0000),
	["Hoved_pupil"] = Vector3.new(27.5000, 30.0000, 0.0000),
	["Kaebe_oliven"] = Vector3.new(28.5000, 25.5000, 0.0000),
	["Kaebe_tand"] = Vector3.new(33.0000, 25.5000, 0.0000),
	["Kaebe_bug"] = Vector3.new(29.0000, 24.0000, 0.0000),
	["Kaebe_mund"] = Vector3.new(29.5000, 25.5000, 0.0000),
	["Hale1_bug"] = Vector3.new(-8.5000, 18.0000, 0.0000),
	["Hale1_oliven"] = Vector3.new(-8.5000, 21.0000, 0.0000),
	["Hale1_striber"] = Vector3.new(-8.0000, 23.0000, 0.0000),
	["Hale1_top"] = Vector3.new(-8.5000, 22.5000, 0.0000),
	["Hale2_bug"] = Vector3.new(-16.0000, 19.0000, 0.0000),
	["Hale2_striber"] = Vector3.new(-15.0000, 21.5000, 0.0000),
	["Hale2_oliven"] = Vector3.new(-15.5000, 21.0000, 0.0000),
	["Hale2_top"] = Vector3.new(-18.0000, 22.0000, 0.0000),
	["Hale3_oliven"] = Vector3.new(-24.0000, 21.0000, 0.0000),
	["Hale3_striber"] = Vector3.new(-22.5000, 22.0000, 0.0000),
	["Hale3_bug"] = Vector3.new(-24.0000, 20.0000, 0.0000),
	["Hale3_top"] = Vector3.new(-22.5000, 22.0000, 0.0000),
	["Hale4_oliven"] = Vector3.new(-33.0000, 21.5000, 0.0000),
	["Hale4_bug"] = Vector3.new(-31.0000, 20.5000, 0.0000),
	["Hale4_striber"] = Vector3.new(-33.5000, 21.5000, 0.0000),
	["LaarV_bug"] = Vector3.new(3.5000, 17.0000, -2.5000),
	["LaarV_oliven"] = Vector3.new(4.0000, 15.0000, -4.0000),
	["LaarV_striber"] = Vector3.new(4.0000, 20.5000, -3.5000),
	["SkinnebenV_oliven"] = Vector3.new(4.0000, 7.5000, -4.0000),
	["FodV_oliven"] = Vector3.new(4.5000, 2.5000, -4.0000),
	["FodV_klo"] = Vector3.new(8.0000, 1.0000, -5.5000),
	["OverarmV_bug"] = Vector3.new(10.5000, 17.0000, -2.0000),
	["OverarmV_oliven"] = Vector3.new(11.5000, 16.0000, -3.5000),
	["OverarmV_striber"] = Vector3.new(13.5000, 14.0000, -4.5000),
	["UnderarmV_oliven"] = Vector3.new(14.5000, 14.5000, -4.0000),
	["UnderarmV_striber"] = Vector3.new(14.5000, 13.5000, -4.5000),
	["UnderarmV_klo"] = Vector3.new(17.0000, 13.5000, -3.5000),
	["LaarH_bug"] = Vector3.new(3.5000, 17.0000, 2.5000),
	["LaarH_oliven"] = Vector3.new(4.0000, 15.0000, 4.0000),
	["LaarH_striber"] = Vector3.new(4.0000, 20.5000, 4.5000),
	["SkinnebenH_oliven"] = Vector3.new(4.0000, 7.5000, 4.0000),
	["FodH_oliven"] = Vector3.new(4.5000, 2.5000, 4.0000),
	["FodH_klo"] = Vector3.new(8.0000, 1.0000, 5.5000),
	["OverarmH_bug"] = Vector3.new(10.5000, 17.0000, 2.0000),
	["OverarmH_striber"] = Vector3.new(12.5000, 16.0000, 3.5000),
	["OverarmH_oliven"] = Vector3.new(11.5000, 15.5000, 3.5000),
	["UnderarmH_oliven"] = Vector3.new(14.5000, 14.5000, 4.0000),
	["UnderarmH_striber"] = Vector3.new(14.5000, 13.5000, 4.5000),
	["UnderarmH_klo"] = Vector3.new(17.0000, 13.5000, 3.5000),
}
local PIVOTS = {
	Krop = Vector3.new(3.6000, 18.9000, 0.0000),
	Hals = Vector3.new(12.1500, 21.6000, 0.0000),
	Hoved = Vector3.new(18.9000, 26.1000, 0.0000),
	Kaebe = Vector3.new(20.7000, 25.5600, 0.0000),
	Hale1 = Vector3.new(-5.4000, 20.3400, 0.0000),
	Hale2 = Vector3.new(-12.6000, 20.3400, 0.0000),
	Hale3 = Vector3.new(-20.2500, 20.6100, 0.0000),
	Hale4 = Vector3.new(-28.3500, 20.9700, 0.0000),
	LaarV = Vector3.new(3.6000, 18.0000, -4.1400),
	SkinnebenV = Vector3.new(5.0400, 10.8000, -4.1400),
	FodV = Vector3.new(2.5200, 3.9600, -4.1400),
	OverarmV = Vector3.new(10.8000, 17.4600, -2.7000),
	UnderarmV = Vector3.new(13.1400, 14.2200, -4.1400),
	LaarH = Vector3.new(3.6000, 18.0000, 4.1400),
	SkinnebenH = Vector3.new(5.0400, 10.8000, 4.1400),
	FodH = Vector3.new(2.5200, 3.9600, 4.1400),
	OverarmH = Vector3.new(10.8000, 17.4600, 2.7000),
	UnderarmH = Vector3.new(13.1400, 14.2200, 4.1400),
}
local PALETTE = {
	oliven = "#4f8a26",
	striber = "#2c4f15",
	bug = "#e6d6a0",
	top = "#62a52f",
	fjer = "#e08a2c",
	klo = "#4a3a33",
	mund = "#5a1620",
	tand = "#fff3d6",
	pupil = "#120a08",
	bryn = "#1e3510",
	glimt = "#ffffff",
	oje = "#ffd23a",
}
-- Importeren drejer modellen 180° om lodret akse (hovedet mod -X): GLB (x, y, z) -> Roblox (-x, y, -z) + forskydning
local ROT = CFrame.Angles(0, math.pi, 0)
local function toRoblox(p: Vector3, offset: Vector3): Vector3
	return ROT:VectorToWorldSpace(p) + offset
end

-- 1. Find forskydningen ud fra alle meshes, og tjek at de passer sammen
local sum, n, worst = Vector3.zero, 0, 0
local offsets = {}
for _, d in SOURCE:GetDescendants() do
	if d:IsA("MeshPart") then
		local c = MESH_CENTRES[d.Name]
		assert(c, "Ukendt mesh: " .. d.Name)
		local off = d.Position - ROT:VectorToWorldSpace(c)
		table.insert(offsets, off); sum += off; n += 1
	end
end
local offset = sum / n
for _, off in offsets do worst = math.max(worst, (off - offset).Magnitude) end
assert(worst < 0.05, "Meshes passer ikke sammen: " .. worst)

-- 2. Byg skabelonen
local ss = game:GetService("ServerStorage")
local dinos = ss:FindFirstChild("Dinos") or Instance.new("Folder")
dinos.Name = "Dinos"; dinos.Parent = ss
assert(not dinos:FindFirstChild(SPECIES), "Skabelonen findes allerede – slet ikke noget, spørg ejerne først")
local dino = Instance.new("Model")
dino.Name = SPECIES
local minY = math.huge
for joint, p in PIVOTS do
	local pivot = CFrame.new(toRoblox(p, offset)) * ROT -- ledets ramme: X = frem, Y = op, Z = højre
	local jm = Instance.new("Model"); jm.Name = joint
	local anchor = Instance.new("Part")
	anchor.Name = "Joint"; anchor.Size = Vector3.new(0.4, 0.4, 0.4); anchor.Transparency = 1
	anchor.CanCollide = false; anchor.CanQuery = false; anchor.CanTouch = false; anchor.Massless = true; anchor.Anchored = true
	anchor.CFrame = pivot; anchor.Parent = jm
	for _, d in SOURCE:GetDescendants() do
		if d:IsA("MeshPart") and d.Name:match("^(.-)_") == joint then
			local key = d.Name:sub(#joint + 2)
			local mp = d:Clone() :: MeshPart
			for _, c in mp:GetChildren() do if not c:IsA("SurfaceAppearance") then c:Destroy() end end
			local hex = PALETTE[key]; assert(hex, "Ingen farve for " .. key)
			local col = Color3.fromHex(hex)
			mp.Color = col
			local sa = mp:FindFirstChildOfClass("SurfaceAppearance")
			if sa then sa.Color = col end
			mp.CanCollide = false; mp.CanTouch = false; mp.CanQuery = true; mp.Massless = true; mp.Anchored = true
			mp.CFrame = d.CFrame; mp.Parent = jm
			minY = math.min(minY, mp.Position.Y - mp.Size.Y / 2)
		end
	end
	jm.PrimaryPart = anchor; jm.WorldPivot = pivot
	jm.Parent = dino
end
local kropPos = toRoblox(PIVOTS.Krop, offset)
local forward = ROT:VectorToWorldSpace(Vector3.xAxis)
local root = Instance.new("Part")
root.Name = "Root"; root.Size = Vector3.new(1, 1, 1); root.Transparency = 1
root.CanCollide = false; root.CanQuery = false; root.CanTouch = false; root.Anchored = true
root.CFrame = CFrame.lookAt(kropPos, kropPos + forward)
root.Parent = dino
dino.PrimaryPart = root
local _, size = dino:GetBoundingBox()
dino:SetAttribute("Species", SPECIES)
dino:SetAttribute("Body", "Theropod")
dino:SetAttribute("BaseHeight", size.Y) -- højde i studs før skalering
dino:SetAttribute("RootHeight", kropPos.Y - minY) -- roden over fødderne
dino:SetAttribute("SourceAsset", 97846712449239)
dino.Parent = dinos
-- stil den med fødderne på y = 0 og roden over origo
dino:PivotTo(CFrame.new(0, kropPos.Y - minY, 0) * root.CFrame.Rotation)
game:GetService("ChangeHistoryService"):SetWaypoint("Klargør " .. SPECIES)
return string.format("ok: %d meshes, offset %s, afvigelse %.4f, højde %.2f, rod-højde %.2f", n, tostring(offset), worst, size.Y, kropPos.Y - minY)
