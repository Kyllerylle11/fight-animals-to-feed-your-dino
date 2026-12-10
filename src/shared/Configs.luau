--!strict
-- Configs: ALLE tal og til/fra-flag i spillet samles her – ingen tal direkte i koden.
-- Startværdierne er Claudes forslag til M1 (10. dec. 2026) og justeres efter test (M2).

local Configs = {}

-- Til/fra-flag, så noget kan slås fra i en nødsituation
Configs.Flags = {
	DinoFollow = true,
}

-- Dinoen, der følger spilleren (DinoController)
Configs.Dino = {
	StarterSpecies = "Velociraptor",
	StartHeightStuds = 4, -- dinoens højde ved level 1 (baby). Velociraptor er ca. 2 m, og vi regner ca. 2 studs pr. m
	FollowSide = 4, -- studs til siden af spilleren (ved højde 4; vokser med dinoen)
	FollowBack = 5, -- studs bag spilleren (ved højde 4; vokser med dinoen)
	StopDistance = 1.5, -- inden for denne afstand til målet står den stille
	WalkSpeed = 10, -- studs pr. sekund, når den er tæt på
	RunSpeed = 24, -- studs pr. sekund, når den skal indhente spilleren
	RunDistance = 10, -- længere væk end dette fra målet: løb
	TeleportDistance = 90, -- længere væk end dette: hop hen til spilleren (fx efter respawn)
	MoveResponsiveness = 35, -- hvor hurtigt kroppen følger målet (fysik)
	TurnResponsiveness = 14, -- hvor hurtigt den drejer
	StepUp = 3, -- hvor højt den kan træde op (ved højde 4)
	GroundRayLength = 60,
}

-- Animationerne (DinoAnimator på klienten)
Configs.Animation = {
	BlendSpeed = 6, -- hvor hurtigt stå/gå/løb blander (pr. sekund)
	WalkRefSpeed = 10, -- fart (ved højde 4), hvor gå-animationen passer
	RunRefSpeed = 24, -- fart (ved højde 4), hvor løbe-animationen passer
	WalkCycle = 4, -- benenes takt i radianer pr. sekund ved gang
	RunCycle = 8, -- benenes takt ved løb
}

return Configs
