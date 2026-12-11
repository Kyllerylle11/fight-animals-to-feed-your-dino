--!strict
-- Wildwood Forest v3, trin 3a: den nye vulkan (lavet med skillen stud-voxel-props). Køres ÉN gang i Studio.
-- Kræver: ServerStorage.Props.Forest.Volcano – bygges af test-modeller/props/forest/byg_vulkan.luau
-- (genereret med: python3 til_parts.py eksempel_vulkan.py Forest byg_vulkan.luau).
-- Den gamle vulkan flyttes til ServerStorage.Backup_WildwoodForest_v2. Krateret får stærkere lys og røg.

local ServerStorage = game:GetService("ServerStorage")
local forest = workspace.Map.WildwoodForest
local template = ServerStorage.Props.Forest:WaitForChild("Volcano") :: Model

-- krater-lys og røg på skabelonen (generatoren giver kun et lille lys)
local light = template:FindFirstChildWhichIsA("PointLight", true)
if light then
	light.Range = 60
	light.Brightness = 3
	local crater = light.Parent :: BasePart
	if not crater:FindFirstChildOfClass("ParticleEmitter") then
		local smoke = Instance.new("ParticleEmitter")
		smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smoke.Color = ColorSequence.new(Color3.fromRGB(70, 66, 64), Color3.fromRGB(150, 146, 140))
		smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 12), NumberSequenceKeypoint.new(1, 40) })
		smoke.Transparency = NumberSequence.new(0.2, 1)
		smoke.Lifetime = NumberRange.new(8, 12)
		smoke.Rate = 4
		smoke.Speed = NumberRange.new(8, 12)
		smoke.SpreadAngle = Vector2.new(15, 15)
		smoke.Parent = crater
	end
end

local old = forest:FindFirstChild("Volcano")
if old then
	old.Parent = ServerStorage:WaitForChild("Backup_WildwoodForest_v2")
end
local v = template:Clone()
v:PivotTo(CFrame.new(-70, 0, 470)) -- samme sted som før, lavastrømmene vender mod dalen (-z)
v.Parent = forest
game:GetService("ChangeHistoryService"):SetWaypoint("Wildwood Forest v3: ny vulkan")
return "ok"
