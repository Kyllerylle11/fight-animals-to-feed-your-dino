--!strict
-- PlotService: hver spiller får et ledigt plot i hubben, når de joiner (navneskilt), og plottet frigives, når de går.
-- Plots er Models med tagget "Plot" (tools/byg_hub_plots.luau). Ejeren står i plottets attribut OwnerUserId og
-- spillerens attribut PlotIndex. M4 bygger videre: plot-pladser, udstillings-dinoer og coins offline.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local PlotService = {}

local function setSign(plot: Model, text: string)
	local sign = plot:FindFirstChild("Sign")
	local gui = sign and sign:FindFirstChild("SignGui")
	local label = gui and gui:FindFirstChild("Text") :: TextLabel?
	if label then
		label.Text = text
	end
end

local function plotOf(player: Player): Model?
	for _, plot in CollectionService:GetTagged("Plot") do
		if plot:GetAttribute("OwnerUserId") == player.UserId then
			return plot :: Model
		end
	end
	return nil
end

local function assign(player: Player)
	if plotOf(player) then
		return
	end
	local free: Model? = nil
	for _, plot in CollectionService:GetTagged("Plot") do
		if plot:IsA("Model") and plot:IsDescendantOf(workspace) and not plot:GetAttribute("OwnerUserId") then
			if not free or (plot:GetAttribute("Index") :: number) < (free:GetAttribute("Index") :: number) then
				free = plot
			end
		end
	end
	if free then
		free:SetAttribute("OwnerUserId", player.UserId)
		player:SetAttribute("PlotIndex", free:GetAttribute("Index"))
		setSign(free, player.DisplayName .. "'s Plot")
	end
end

local function release(player: Player)
	local plot = plotOf(player)
	if plot then
		plot:SetAttribute("OwnerUserId", nil)
		setSign(plot, "Empty Plot")
	end
end

function PlotService.getPlot(player: Player): Model?
	return plotOf(player)
end

function PlotService.start()
	Players.PlayerAdded:Connect(assign)
	Players.PlayerRemoving:Connect(release)
	for _, p in Players:GetPlayers() do
		assign(p)
	end
end

return PlotService
