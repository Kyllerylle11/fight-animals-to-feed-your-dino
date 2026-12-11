--!strict
-- DinoAnimator: drejer dinoernes led på klienten (kun rotation, plus et lille hop i roden).
-- Farten læses fra dinoens Root, og Stå/Gå/Løb blandes blødt. Stillingerne står i Shared/DinoPoses.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Configs = require(Shared:WaitForChild("Configs"))
local DinoPoses = require(Shared:WaitForChild("DinoPoses"))

type Animated = {
	model: Model,
	root: BasePart,
	motors: { [string]: Motor6D },
	moveWeight: number,
	runWeight: number,
	phase: number,
	time: number,
	quad: boolean, -- firbenet (dyr) eller tobenet (dino)
}

local DinoAnimator = {}

local TAGS = { "Dino", "Animal" } -- dinoer og vilde dyr
local animated: { [Model]: Animated } = {}
local rad = math.rad

local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

local function approach(current: number, target: number, rate: number, dt: number): number
	return current + (target - current) * math.min(1, rate * dt)
end

local function track(model: Instance)
	if not model:IsA("Model") or animated[model] then
		return
	end
	local root = model:WaitForChild("Root", 10) :: BasePart?
	if not root then
		return
	end
	local motors: { [string]: Motor6D } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			motors[d.Name] = d
		end
	end
	animated[model] = {
		model = model,
		root = root,
		motors = motors,
		moveWeight = 0,
		runWeight = 0,
		phase = 0,
		time = math.random() * 10,
		quad = model:GetAttribute("Body") == "Quadruped",
	}
end

local function untrack(model: Instance)
	if model:IsA("Model") then
		animated[model] = nil
	end
end

local function step(dt: number)
	local cfg = Configs.Animation
	for model, a in animated do
		if not model.Parent then
			animated[model] = nil
			continue
		end
		local height = (model:GetAttribute("HeightStuds") :: number?) or 4
		local k = height / 4
		local v = a.root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude / k -- fart målt som ved højde 4

		a.moveWeight = approach(a.moveWeight, clamp01((speed - 0.5) / 2), cfg.BlendSpeed, dt)
		a.runWeight = approach(a.runWeight, clamp01((speed - cfg.WalkRefSpeed) / (cfg.RunRefSpeed - cfg.WalkRefSpeed)), cfg.BlendSpeed, dt)
		local refSpeed = cfg.WalkRefSpeed + (cfg.RunRefSpeed - cfg.WalkRefSpeed) * a.runWeight
		local cycle = cfg.WalkCycle + (cfg.RunCycle - cfg.WalkCycle) * a.runWeight
		a.phase += dt * cycle * math.clamp(speed / refSpeed, 0.6, 1.4) * a.moveWeight
		a.time += dt

		local idle = if a.quad then DinoPoses.quadIdle(a.time) else DinoPoses.idle(a.time)
		local walk = if a.quad then DinoPoses.quadLocomotion(a.phase, false) else DinoPoses.locomotion(a.phase, false)
		local run = if a.quad then DinoPoses.quadLocomotion(a.phase, true) else DinoPoses.locomotion(a.phase, true)
		local pose = DinoPoses.blend(idle, DinoPoses.blend(walk, run, a.runWeight), a.moveWeight)

		-- handlinger fra serveren (attributter med servertid): bid, æde, slået ud, dyrenes angreb
		local now = workspace:GetServerTimeNow()
		local function since(attr: string): number
			local v = model:GetAttribute(attr)
			return if typeof(v) == "number" then now - v else math.huge
		end
		local kind = model:GetAttribute("BiteKind")
		local act, w = DinoPoses.bite(since("LastBite"), kind ~= nil and kind ~= "normal", a.quad)
		if not act then
			act, w = DinoPoses.bite(since("LastAttack"), false, a.quad)
		end
		if act then
			pose = DinoPoses.overlay(pose, act, w)
		end
		local eat, we = DinoPoses.eat(since("LastFed"))
		if eat then
			pose = DinoPoses.overlay(pose, eat, we)
		end
		local ko, wk = DinoPoses.knockedOut(since("KnockedOutAt"))
		if ko then
			pose = DinoPoses.overlay(pose, ko, wk)
		end
		local dead = DinoPoses.defeated(since("DefeatedAt"))
		if dead then
			pose = DinoPoses.overlay(pose, dead, 1)
		end

		for name, motor in a.motors do
			local ang = pose.joints[name]
			local rot = if ang then CFrame.fromEulerAnglesXYZ(rad(ang[3]), rad(ang[2]), rad(ang[1])) else CFrame.identity
			if name == "Krop" then
				motor.Transform = CFrame.new(0, pose.rootLift * height, 0) * rot
			else
				motor.Transform = rot
			end
		end
	end
end

function DinoAnimator.start()
	for _, tag in TAGS do
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(m)
			task.spawn(track, m)
		end)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(untrack)
		for _, m in CollectionService:GetTagged(tag) do
			task.spawn(track, m)
		end
	end
	RunService.PreSimulation:Connect(step)
end

return DinoAnimator
