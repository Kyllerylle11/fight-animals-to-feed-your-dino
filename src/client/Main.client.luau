--!strict
-- Klientens eneste opstarts-script. Alt andet er ModuleScripts.

local DinoAnimator = require(script.Parent:WaitForChild("DinoAnimator"))
local RoundHud = require(script.Parent:WaitForChild("RoundHud"))

DinoAnimator.start()
RoundHud.start()
