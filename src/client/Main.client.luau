--!strict
-- Klientens eneste opstarts-script. Alt andet er ModuleScripts.

local DinoAnimator = require(script.Parent:WaitForChild("DinoAnimator"))
local RoundHud = require(script.Parent:WaitForChild("RoundHud"))
local TargetInput = require(script.Parent:WaitForChild("TargetInput"))
local BiteRing = require(script.Parent:WaitForChild("BiteRing"))
local Backpack = require(script.Parent:WaitForChild("Backpack"))
local DefeatFx = require(script.Parent:WaitForChild("DefeatFx"))
local FightCam = require(script.Parent:WaitForChild("FightCam"))

DinoAnimator.start()
RoundHud.start()
TargetInput.start()
BiteRing.start()
Backpack.start()
DefeatFx.start()
FightCam.start()
