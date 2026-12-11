--!strict
-- Configs: ALLE tal og til/fra-flag i spillet samles her – ingen tal direkte i koden.
-- Startværdierne er Claudes forslag til M1 (10. dec. 2026) og justeres efter test (M2).

local Configs = {}

-- Til/fra-flag, så noget kan slås fra i en nødsituation
Configs.Flags = {
	DinoFollow = true,
	AnimalStream = true,
	TestCommands = true, -- virker kun i Studio og test-placen (TestPlaceId), aldrig i live
}

-- Test-placen (Theodors, fra Studio 11. dec.). Live-placen får et andet ID (M10)
Configs.TestPlaceId = 92069986328136

-- Dinoen, der følger spilleren (DinoController)
Configs.Dino = {
	StarterSpecies = "Velociraptor",
	StartHeightStuds = 4, -- dinoens højde ved level 1 (baby). Velociraptor er ca. 2 m, og vi regner ca. 2 studs pr. m
	FollowSide = 7, -- studs til siden af spilleren (ved højde 4; vokser med dinoen). 11. dec.: mere ved siden af
	FollowBack = 1, -- studs bag spilleren (ved højde 4; vokser med dinoen). 11. dec.: næsten på linje med spilleren
	StopDistance = 1, -- inden for denne afstand til målet står den stille
	WalkSpeed = 18, -- studs pr. sekund, når den er tæt på (lidt hurtigere end spilleren, 16, så den ikke hænger bagud)
	RunSpeed = 30, -- studs pr. sekund, når den skal indhente spilleren
	RunDistance = 6, -- længere væk end dette fra målet: løb
	TeleportDistance = 90, -- længere væk end dette: hop hen til spilleren (fx efter respawn)
	MoveResponsiveness = 60, -- hvor hurtigt kroppen følger målet (fysik)
	TurnResponsiveness = 24, -- hvor hurtigt den drejer
	StepUp = 3, -- hvor højt den kan træde op (ved højde 4)
	StepUpMaxK = 3, -- trin-højden vokser med dinoen, men højst 3× (11. dec.: stor dino kravlede op på klipper)
	MaxGroundDiff = 8, -- er jorden mere end dette fra spillerens fødder, går dinoen i spillerens højde
	FollowSideBase = 5, -- loft over sideafstand: 5 + 0,45 × dinoens højde (50 studs høj → 27 studs i stedet for 88)
	FollowSidePerStud = 0.45,
	TeleportMax = 160, -- længere væk end dette (uanset størrelse): hop hen til spilleren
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

-- Kamp (DinoController). Startværdier 11. dec. (Claudes forslag, justeres i M2)
Configs.Combat = {
	BiteEvery = 1.0, -- sekunder mellem dinoens bid
	BiteDamage = 10, -- skade pr. normalt bid (dyr har AnimalHP)
	SelectRange = 90, -- hvor langt fra spilleren man kan vælge et dyr
	DinoBaseHP = 100, -- dinoens liv ved level 1
	DinoHPPerLevel = 10, -- ekstra liv pr. level
}

-- Timing-ringen (BiteTiming). Vinduer i sekunder omkring bidet. Startværdier 11. dec. (justeres i M2)
Configs.Timing = {
	BiteWindow = 0.18, -- inden for dette: kæmpebid
	PerfectWindow = 0.07, -- inden for dette: perfekt
	ComboCount = 3, -- perfekte i træk = combo
	Multiplier = { normal = 1, giant = 2, perfect = 3, combo = 5 },
	MaxLatency = 0.35, -- ping-tolerance: trykket må være højst så meget før det når serveren
	LateSlack = 0.15, -- så længe venter serveren på et sent tryk efter vinduet
	WindUp = 0.7, -- tid før første bid, når dinoen når dyret
	RingScale = 3, -- ringen starter så mange gange større end mål-ringen
}

-- Runder ved porten (HuntRound). Startværdier 11. dec. (Claudes forslag, justeres i M2)
Configs.Round = {
	DurationSeconds = 180, -- ca. 3 min.
	PromptDistance = 22, -- hvor tæt man skal stå på porten for at starte en runde
	SummarySeconds = 6, -- hvor længe opsummeringen vises
}

-- Sjældenheder: chance i en runde (%), kødets level-værdi (XP) og coins pr. dyr
Configs.Rarity = {
	Common = { Chance = 60, Meat = 1, Coins = 5, Color = Color3.fromRGB(170, 170, 170) },
	Rare = { Chance = 28, Meat = 2, Coins = 12, Color = Color3.fromRGB(70, 150, 255) },
	Epic = { Chance = 9, Meat = 4, Coins = 30, Color = Color3.fromRGB(170, 80, 255) },
	Legendary = { Chance = 3, Meat = 8, Coins = 75, Color = Color3.fromRGB(255, 190, 40) },
}

-- Biomer: dyr, der strømmer ud af porten. Alle dyr i et biom har samme styrke (sjældenhed = bedre kød)
Configs.Biomes = {
	Forest = {
		DisplayName = "Wildwood Forest",
		Animals = { Common = { "Rabbit", "Squirrel" }, Rare = { "Fox" }, Epic = { "Wolf" }, Legendary = { "Bear" } },
		MaxAnimals = 10, -- højst så mange dyr ude ad gangen (pr. biom)
		SpawnEvery = 1.5, -- sekunder mellem nye dyr
		AnimalHP = 60, -- 11. dec.: længere kamp (zoom-kampen) – ca. 6 normale bid, færre med timing
		AnimalDamage = 3, -- skade pr. slag på dinoen
		AnimalAttackEvery = 1.1, -- sekunder mellem dyrets slag (11. dec.: kæmper mere imod)
		AnimalSpeed = 10, -- studs/sek
		WanderRadius = 120, -- hvor langt fra porten dyrene løber ud (11. dec.: større, så de spreder sig over engen)
		BurstCount = 6, -- så mange stormer ud af hulen på én gang, når runden starter
		FleeRadius = 14, -- små dyr flygter, når en dino kommer så tæt på
		AggroRadius = 12, -- ulv og bjørn går selv til angreb inden for denne afstand
	},
}

-- De vilde dyrs bevægelse (AnimalStream). Speed i studs/sek. Gait: hop (kanin), dart (egern), trav (resten)
Configs.Animals = {
	Default = { Speed = 10, Gait = "trot", Pause = 1.0, Flee = true, Aggro = false },
	Rabbit = { Speed = 11, Gait = "hop", HopHeight = 1.2, HopRate = 9, Pause = 0.8, Flee = true, Aggro = false },
	Squirrel = { Speed = 10, Gait = "dart", Pause = 0.6, Flee = true, Aggro = false },
	Fox = { Speed = 13, Gait = "trot", Pause = 0.8, Flee = true, Aggro = false },
	Wolf = { Speed = 13, Gait = "trot", Pause = 1.0, Flee = false, Aggro = true },
	Bear = { Speed = 9, Gait = "trot", Pause = 1.5, Flee = false, Aggro = true },
}

-- Besejr-forløbet (AnimalStream + klientens DefeatFx), sekunder efter dyret er besejret
Configs.Defeat = {
	PoofAt = 0.85, -- dyret har vaklet og er væltet: POOF
	RemoveAfter = 1.3, -- serveren fjerner modellen
	CoinsLie = 0.9, -- mønterne ligger så længe, før de flyver til spilleren
	MeatShow = 1.1, -- kødet svæver i lyssøjlen så længe
	MaxBlocks = 120, -- højst så mange blokke i POOF
}

-- Lyde (egne, fra sfx/ i kodemappen – uploadet af Claude 11. dec. til Theodors konto). 0 = ikke uploadet
Configs.Sfx = {
	hit = { 104779094420713, 71736702069954, 89359553123835, 76760536683708, 134301818160318 }, -- sfx/combat/hit_01-05
	poof = 114381880995852, -- sfx/defeat/poof.wav
	body_fall = 121393968317346, -- sfx/defeat/body_fall.wav
	death_roar = 74851742458640, -- sfx/roars/standard/death_roar.wav (dyrene)
	coins_spill = 95441814243433,
	coin_pickup = 130566761745558,
	meat_reveal = 133001012451181,
	pickup_whoosh = 86150699767995,
	roar = 72429213948985, -- sfx/roars/velociraptor/roar_01.wav
}
Configs.SfxVolume = { hit = 0.7, poof = 0.8, death_roar = 0.6, coin_pickup = 0.4 }

-- Zoom-kampen (klient). EngageRange × dinoens højde = hvornår kampen "starter"
Configs.FightCam = {
	EngageRange = 1.2,
	MinDistance = 9, -- kameraets afstand til kampen (mindst)
	DistancePerHeight = 1.3, -- + så meget pr. stud dino-højde
	BlendTime = 0.35, -- sekunder om at glide ind/ud
	Vignette = 0.55, -- hvor mørke kanterne bliver (0-1)
}

-- Vækst: XP (fra kød) → level → højde i studs (Idé og design: Baby 1-9, Teen 10-24, Mega 25-44, Titan 45-100)
Configs.Growth = {
	MaxLevel = 100,
	StudsPerMeter = 2, -- ca. 2 studs pr. meter (til "Lv. 5 · 2.3 m" over hovedet)
	xpForLevel = function(level: number): number -- XP for at nå dette level fra det forrige
		return math.floor(2 + level * (1 + level / 20))
	end,
	-- højde i studs ved level (lineært mellem punkterne)
	HeightPoints = { { 1, 4 }, { 10, 5 }, { 24, 16 }, { 44, 40 }, { 100, 60 } },
}

return Configs
