--!strict
-- Serverens eneste opstarts-script. Alt andet er ModuleScripts.

local PlayerState = require(script.Parent:WaitForChild("PlayerState"))
local DinoController = require(script.Parent:WaitForChild("DinoController"))
local HuntRound = require(script.Parent:WaitForChild("HuntRound"))
local AnimalStream = require(script.Parent:WaitForChild("AnimalStream"))

PlayerState.start()
DinoController.start()
HuntRound.init()
AnimalStream.start()
