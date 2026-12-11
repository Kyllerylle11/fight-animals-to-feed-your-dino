--!strict
-- Serverens eneste opstarts-script. Alt andet er ModuleScripts.

local PlayerState = require(script.Parent:WaitForChild("PlayerState"))
local DinoController = require(script.Parent:WaitForChild("DinoController"))
local HuntRound = require(script.Parent:WaitForChild("HuntRound"))
local AnimalStream = require(script.Parent:WaitForChild("AnimalStream"))
local TestCommands = require(script.Parent:WaitForChild("TestCommands"))
local PlotService = require(script.Parent:WaitForChild("PlotService"))

PlayerState.start()
DinoController.start()
HuntRound.init()
AnimalStream.start()
TestCommands.start()
PlotService.start()
