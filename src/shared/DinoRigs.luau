--!strict
-- Ledenes forældre for hver krops-type (samme navne som 3D-skillen stud-voxel-figurer og led.json).
-- Omdrejningspunkterne ligger i selve modellen (hver dels Model.WorldPivot), så de følger med, når modellen skaleres.

export type ParentMap = { [string]: string? }

local DinoRigs = {}

-- Tobenede dinoer (theropoder): Velociraptor, Ceratosaurus, T. rex ...
DinoRigs.Theropod = {
	Krop = nil, -- roden
	Hals = "Krop",
	Hoved = "Hals",
	Kaebe = "Hoved",
	Hale1 = "Krop",
	Hale2 = "Hale1",
	Hale3 = "Hale2",
	Hale4 = "Hale3",
	LaarV = "Krop",
	SkinnebenV = "LaarV",
	FodV = "SkinnebenV",
	LaarH = "Krop",
	SkinnebenH = "LaarH",
	FodH = "SkinnebenH",
	OverarmV = "Krop",
	UnderarmV = "OverarmV",
	OverarmH = "Krop",
	UnderarmH = "OverarmH",
} :: ParentMap

DinoRigs.TheropodJoints = {
	"Krop", "Hals", "Hoved", "Kaebe", "Hale1", "Hale2", "Hale3", "Hale4",
	"LaarV", "SkinnebenV", "FodV", "LaarH", "SkinnebenH", "FodH",
	"OverarmV", "UnderarmV", "OverarmH", "UnderarmH",
}

-- Firbenede: skovens dyr (Rabbit, Squirrel, Fox, Wolf, Bear) og senere firbenede dinoer. Samme navne som 3D-skillens firbenede skabelon
DinoRigs.Quadruped = {
	Krop = nil,
	Hals = "Krop",
	Hoved = "Hals",
	Kaebe = "Hoved",
	Hale1 = "Krop",
	Hale2 = "Hale1",
	Hale3 = "Hale2",
	ForbenV = "Krop",
	ForskinnebenV = "ForbenV",
	ForpoteV = "ForskinnebenV",
	ForbenH = "Krop",
	ForskinnebenH = "ForbenH",
	ForpoteH = "ForskinnebenH",
	BagbenV = "Krop",
	BagskinnebenV = "BagbenV",
	BagpoteV = "BagskinnebenV",
	BagbenH = "Krop",
	BagskinnebenH = "BagbenH",
	BagpoteH = "BagskinnebenH",
} :: ParentMap

-- Hvilken krops-type hver art har
DinoRigs.SpeciesBody = {
	Velociraptor = "Theropod",
} :: { [string]: string }

return DinoRigs
