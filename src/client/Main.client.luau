--!strict
-- Klientens eneste opstarts-script. Alt andet er ModuleScripts.

local DinoAnimator = require(script.Parent:WaitForChild("DinoAnimator"))
local RoundHud = require(script.Parent:WaitForChild("RoundHud"))
local TargetInput = require(script.Parent:WaitForChild("TargetInput"))
local BiteRing = require(script.Parent:WaitForChild("BiteRing"))

DinoAnimator.start()
RoundHud.start()
TargetInput.start()
BiteRing.start()
