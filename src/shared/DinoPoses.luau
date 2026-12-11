--!strict
-- Stillinger for tobenede dinoer: Stå, Gå og Løb – samme bevægelser som 3D-skillens viser (animationer_tobenet.py).
-- En stilling er: led-navn -> {z, y, x} i grader (z = op/ned, y = til siden) + RootLift (andel af dinoens højde).
-- Ren matematik uden Roblox-objekter, så den kan testes for sig selv.

export type Pose = {
	joints: { [string]: { number } },
	rootLift: number,
}

local DinoPoses = {}

local sin, cos, max, abs = math.sin, math.cos, math.max, math.abs

local function newPose(): Pose
	return { joints = {}, rootLift = 0 }
end

local function set(p: Pose, name: string, z: number, y: number?, x: number?)
	p.joints[name] = { z, y or 0, x or 0 }
end

-- Halen svinger som en bølge, mest ude i spidsen
local function tail(p: Pose, lift: number, swing: number, t: number, speed: number)
	set(p, "Hale1", lift, sin(t * speed) * swing)
	set(p, "Hale2", lift * 0.6, sin(t * speed - 0.6) * swing * 1.3)
	set(p, "Hale3", lift * 0.4, sin(t * speed - 1.2) * swing * 1.6)
	set(p, "Hale4", lift * 0.3, sin(t * speed - 1.8) * swing * 2)
end

-- Benene skiftes: lår frem og tilbage, knæet bøjer, når benet svinger frem
local function legs(p: Pose, phase: number, swing: number, knee: number)
	for _, side in { { "V", 0 }, { "H", math.pi } } do
		local name, offset = side[1] :: string, side[2] :: number
		local s = sin(phase + offset)
		local lift = max(0, cos(phase + offset))
		set(p, "Laar" .. name, swing * s)
		set(p, "Skinneben" .. name, -knee * lift)
		set(p, "Fod" .. name, -swing * 0.6 * s + knee * 0.4 * lift)
	end
end

-- Stå: langsom vejrtrækning, hovedet kigger lidt rundt, halen svajer
function DinoPoses.idle(t: number): Pose
	local p = newPose()
	local breath = sin(t * 1.6)
	p.rootLift = breath * 0.006
	set(p, "Hals", breath * 2)
	set(p, "Hoved", sin(t * 0.8) * 3, sin(t * 0.5) * 7)
	set(p, "OverarmV", breath * 4)
	set(p, "OverarmH", -breath * 4)
	tail(p, 0, 5, t, 1.1)
	return p
end

-- Gå (run = false) eller løb (run = true). phase = benenes fase i radianer
function DinoPoses.locomotion(phase: number, run: boolean): Pose
	local p = newPose()
	local f = phase
	legs(p, f, if run then 38 else 24, if run then 55 else 30)
	p.rootLift = abs(cos(f)) * (if run then 0.04 else 0.015) - (if run then 0.03 else 0)
	set(p, "Krop", (if run then -8 else -2) + sin(f * 2) * (if run then 2 else 1))
	set(p, "Hals", (if run then 6 else 0) + sin(f * 2 + 0.5) * (if run then 4 else 2))
	set(p, "Hoved", (if run then 2 else 0) + sin(f * 2 + 1) * (if run then 3 else 2), sin(f) * 3)
	local arm = sin(f) * (if run then 15 else 8)
	set(p, "OverarmV", arm)
	set(p, "OverarmH", -arm)
	set(p, "UnderarmV", if run then -25 else -10)
	set(p, "UnderarmH", if run then -25 else -10)
	tail(p, if run then 8 else 2, if run then 6 else 9, f, 1)
	return p
end

-- Firbenede (Quadruped): diagonal gang – ForV + BagH sammen, ForH + BagV sammen (som skillens animationer_firbenet.py)
local function quadLegs(p: Pose, phase: number, swing: number, knee: number)
	for _, side in { "V", "H" } do
		for i, pre in { "For", "Bag" } do
			local f = phase + (if i == 2 then math.pi else 0) + (if side == "H" then math.pi else 0)
			local s, lift = sin(f), max(0, cos(f))
			set(p, (if i == 1 then "Forben" else "Bagben") .. side, swing * s)
			set(p, pre .. "skinneben" .. side, -knee * lift * (if i == 1 then 1 else -1))
			set(p, pre .. "pote" .. side, -swing * 0.5 * s)
		end
	end
end

function DinoPoses.quadIdle(t: number): Pose
	local p = newPose()
	local b = sin(t * 1.6)
	p.rootLift = b * 0.006
	set(p, "Hals", b * 2)
	set(p, "Hoved", sin(t * 0.8) * 3, sin(t * 0.5) * 6)
	set(p, "Hale1", 0, sin(t * 1.1) * 6)
	set(p, "Hale2", 0, sin(t * 1.1 - 0.6) * 8)
	set(p, "Hale3", 0, sin(t * 1.1 - 1.2) * 10)
	return p
end

function DinoPoses.quadLocomotion(phase: number, run: boolean): Pose
	local p = newPose()
	local f = phase
	quadLegs(p, f, if run then 32 else 20, if run then 45 else 28)
	p.rootLift = abs(cos(f)) * (if run then 0.035 else 0.012)
	set(p, "Krop", sin(f * 2) * (if run then 3 else 1.2))
	set(p, "Hals", sin(f * 2 + 0.5) * (if run then 5 else 2))
	set(p, "Hoved", (if run then -6 else 0) + sin(f * 2 + 1) * (if run then 4 else 2), sin(f) * (if run then 2 else 4))
	set(p, "Hale1", if run then 6 else 0, sin(f) * (if run then 6 else 8))
	set(p, "Hale2", if run then 4 else 0, sin(f - 0.6) * (if run then 8 else 10))
	set(p, "Hale3", if run then 4 else 0, sin(f - 1.2) * (if run then 10 else 12))
	return p
end

-- Handlinger (M1.10), lagt oven på stå/gå/løb med DinoPoses.overlay. t = sekunder siden handlingen startede.
-- Returnerer nil, når handlingen er slut. big = kæmpebid/perfekt/combo (større bevægelse og et lille hop)
local function env(t: number, len: number): number
	return math.clamp(math.min(t / 0.08, (len - t) / 0.12), 0, 1)
end

function DinoPoses.bite(t: number, big: boolean, quad: boolean): (Pose?, number)
	local len = if big then 0.45 else 0.35
	if t < 0 or t > len then
		return nil, 0
	end
	local p = newPose()
	local a = if big then 1.5 else 1
	local open = if t < 0.12 then t / 0.12 elseif t < 0.2 then 1 - (t - 0.12) / 0.08 else 0
	local lunge = math.sin(math.clamp(t / len, 0, 1) * math.pi)
	set(p, "Kaebe", -35 * open * a)
	set(p, "Hoved", (-8 + 12 * open - 14 * lunge) * a)
	set(p, "Hals", -10 * lunge * a)
	set(p, "Krop", -4 * lunge * a)
	if not quad then
		set(p, "OverarmV", 25 * lunge * a)
		set(p, "OverarmH", 25 * lunge * a)
	end
	p.rootLift = if big then 0.05 * lunge else 0
	return p, env(t, len)
end

function DinoPoses.eat(t: number): (Pose?, number)
	local len = 0.9
	if t < 0 or t > len then
		return nil, 0
	end
	local p = newPose()
	local chew = math.abs(math.sin(t * 22))
	set(p, "Hals", -22)
	set(p, "Hoved", -25)
	set(p, "Kaebe", -18 * chew)
	set(p, "Krop", -6)
	return p, env(t, len)
end

function DinoPoses.knockedOut(t: number): (Pose?, number)
	local len = 2.2
	if t < 0 or t > len then
		return nil, 0
	end
	local p = newPose()
	set(p, "Krop", -5, 0, 75) -- vælter om på siden
	set(p, "Hals", -10)
	set(p, "Hoved", -10, 0, 10)
	set(p, "Kaebe", -20)
	set(p, "LaarV", 20)
	set(p, "LaarH", -10)
	p.rootLift = -0.3
	return p, env(t, len)
end

-- Besejret (dyr): vakler, vælter om på siden og lander med et lille hop (som skillens Besejr-forløb)
function DinoPoses.defeated(t: number): Pose?
	if t < 0 or t > 2 then
		return nil
	end
	local p = newPose()
	local f = math.clamp((t - 0.25) / 0.35, 0, 1)
	f = 1 - (1 - f) ^ 2
	local bounce = if t > 0.6 then math.sin((t - 0.6) * 22) * math.exp(-(t - 0.6) * 9) * 8 else 0
	local wobble = if t < 0.25 then math.sin(t * 45) * 8 * (1 - t / 0.25) else 0
	set(p, "Krop", -4 * f, wobble, 85 * f + bounce)
	set(p, "Hals", -14 * f)
	set(p, "Hoved", -18 * f, 0, 8 * f)
	set(p, "Kaebe", -25 * math.min(1, t / 0.15))
	for _, n in { "ForbenV", "BagbenV", "LaarV" } do
		set(p, n, 22 * f)
	end
	for _, n in { "ForbenH", "BagbenH", "LaarH" } do
		set(p, n, -18 * f)
	end
	p.rootLift = -0.28 * f
	return p
end

-- Læg en handling oven på en stilling: kun handlingens led ændres (vægt w), rootLift lægges til
function DinoPoses.overlay(base: Pose, act: Pose, w: number): Pose
	local out = newPose()
	out.rootLift = base.rootLift + act.rootLift * w
	for name, v in base.joints do
		out.joints[name] = v
	end
	local zero = { 0, 0, 0 }
	for name, va in act.joints do
		local vb = base.joints[name] or zero
		out.joints[name] = { vb[1] + (va[1] - vb[1]) * w, vb[2] + (va[2] - vb[2]) * w, vb[3] + (va[3] - vb[3]) * w }
	end
	return out
end

-- Bland to stillinger: w = 0 giver a, w = 1 giver b. Led, der mangler i en stilling, står på 0
function DinoPoses.blend(a: Pose, b: Pose, w: number): Pose
	local out = newPose()
	out.rootLift = a.rootLift + (b.rootLift - a.rootLift) * w
	local zero = { 0, 0, 0 }
	for name, va in a.joints do
		local vb = b.joints[name] or zero
		out.joints[name] = { va[1] + (vb[1] - va[1]) * w, va[2] + (vb[2] - va[2]) * w, va[3] + (vb[3] - va[3]) * w }
	end
	for name, vb in b.joints do
		if not a.joints[name] then
			out.joints[name] = { vb[1] * w, vb[2] * w, vb[3] * w }
		end
	end
	return out
end

return DinoPoses
