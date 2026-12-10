--!strict
-- Serverens eneste opstarts-script. Alt andet er ModuleScripts.

local DinoController = require(script.Parent:WaitForChild("DinoController"))
local PropService = require(script.Parent:WaitForChild("PropService"))

DinoController.start()
PropService.start()
