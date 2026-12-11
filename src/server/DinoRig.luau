--!strict
-- DinoRig: laver en levende dino ud fra skabelonen i ServerStorage.Dinos.<Art>.
-- Skabelonen har én Model pr. led med en usynlig "Joint"-del i ledets omdrejningspunkt (lavet med 3D-skillens GLB).
-- Her skaleres dinoen, og farve-meshes svejses til deres led. Leddene forbindes med Motor6D (navn = led-navnet),
-- så klienten kan dreje dem (kun rotation) i DinoAnimator.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DinoRigs = require(Shared:WaitForChild("DinoRigs"))

local DinoRig = {}

DinoRig.Tag = "Dino"
DinoRig.AnimalTag = "Animal"

local function getTemplate(species: string): Model
	local folder = ServerStorage:WaitForChild("Dinos")
	local template = folder:FindFirstChild(species)
	assert(template and template:IsA("Model"), "Ingen skabelon for arten " .. species)
	return template
end

-- Byg en dino med en given højde i studs. Returnerer modellen (ikke sat i workspace endnu)
function DinoRig.build(species: string, heightStuds: number): Model
	local template = getTemplate(species)
	local body = DinoRigs.SpeciesBody[species]
	assert(body, "Ingen krops-type for " .. species)
	local parents = (DinoRigs :: any)[body] :: { [string]: string? }

	local dino = template:Clone()
	local baseHeight = dino:GetAttribute("BaseHeight") :: number
	local rootHeight = dino:GetAttribute("RootHeight") :: number
	local scale = heightStuds / baseHeight
	dino:ScaleTo(scale) -- før svejsninger og led, så alt passer
	DinoRig.rig(dino, parents)
	dino:SetAttribute("HeightStuds", heightStuds)
	dino:SetAttribute("RootOffset", rootHeight * scale) -- roden over fødderne i studs
	CollectionService:AddTag(dino, DinoRig.Tag)
	return dino
end

-- Vildt dyr fra ServerStorage.Animals.<Art> (bygget af Parts med én stud pr. voxel). Skaleres IKKE, så studs passer.
function DinoRig.buildAnimal(species: string): Model
	local folder = ServerStorage:WaitForChild("Animals")
	local template = folder:FindFirstChild(species)
	assert(template and template:IsA("Model"), "Ingen skabelon for dyret " .. species)
	local parents = (DinoRigs :: any)[template:GetAttribute("Body")] :: { [string]: string? }
	assert(parents, "Ukendt krops-type for " .. species)
	local animal = template:Clone()
	DinoRig.rig(animal, parents)
	animal:SetAttribute("HeightStuds", animal:GetAttribute("BaseHeight"))
	animal:SetAttribute("RootOffset", animal:GetAttribute("RootHeight"))
	CollectionService:AddTag(animal, DinoRig.AnimalTag)
	return animal
end

-- Svejs hvert leds dele til leddets Joint-del og forbind leddene med Motor6D (navn = led-navnet).
-- Klienten drejer dem i DinoAnimator. Alt bliver uankret, uden kollision (går gennem pynt og spillere).
function DinoRig.rig(dino: Model, parents: { [string]: string? })
	local root = dino:FindFirstChild("Root") :: BasePart
	assert(root, "Skabelonen mangler Root")

	-- Svejs hvert leds farve-meshes til leddets Joint-del
	local anchors: { [string]: BasePart } = {}
	for _, jointModel in dino:GetChildren() do
		if jointModel:IsA("Model") then
			local anchor = jointModel:FindFirstChild("Joint") :: BasePart
			assert(anchor, "Leddet " .. jointModel.Name .. " mangler en Joint-del")
			anchors[jointModel.Name] = anchor
			for _, part in jointModel:GetChildren() do
				if part:IsA("BasePart") and part ~= anchor then
					local weld = Instance.new("Weld")
					weld.Part0 = anchor
					weld.Part1 = part
					weld.C0 = anchor.CFrame:ToObjectSpace(part.CFrame)
					weld.Parent = part
				end
			end
		end
	end

	-- Motor6D mellem leddene (roden "Krop" hænger på Root)
	for jointName, anchor in anchors do
		local parentName = parents[jointName]
		local part0 = if parentName then anchors[parentName] else root
		assert(part0, "Mangler forælder til " .. jointName)
		local motor = Instance.new("Motor6D")
		motor.Name = jointName
		motor.Part0 = part0
		motor.Part1 = anchor
		motor.C0 = part0.CFrame:ToObjectSpace(anchor.CFrame)
		motor.C1 = CFrame.identity
		motor.Parent = anchor
	end

	for _, d in dino:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false -- dinoen går gennem pynt og spillere
			d.CanTouch = false
			d.Massless = d ~= root
		end
	end
end

return DinoRig
