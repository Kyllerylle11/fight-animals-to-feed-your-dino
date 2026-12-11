--!strict
-- Serverens eneste opstarts-script. Alt andet er ModuleScripts.

local PlayerState = require(script.Parent:WaitForChild("PlayerState"))
local DinoController = require(script.Parent:WaitForChild("DinoController"))
local HuntRound = require(script.Parent:WaitForChild("HuntRound"))

PlayerState.start()
DinoController.start()
HuntRound.init()
