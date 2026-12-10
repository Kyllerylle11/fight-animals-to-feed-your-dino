--!strict
-- Klientens eneste opstarts-script. Alt andet er ModuleScripts.

local DinoAnimator = require(script.Parent:WaitForChild("DinoAnimator"))
local PropSmash = require(script.Parent:WaitForChild("PropSmash"))

DinoAnimator.start()
PropSmash.start()
