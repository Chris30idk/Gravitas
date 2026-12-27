--!strict
-- All times are in seconds. Distances are in studs.
local playground = table.freeze({
	Speed = 20, Jump = 48, Gravity = 122, MaxSpeed = 106,
	GroundAcceleration = 155, LandingBrake = 68, AirAcceleration = 53, AirSteer = 0,
	SprintBonus = 0, SprintAcceleration = 14, SprintInput = 0.85,
	StopBrake = 180, ReverseBrake = 210,
	VaultHeight = 0, VaultLift = 56, VaultReachTime = 0.36,
	DashSpeed = 0, DashCooldown = 1.25, DashCoast = 0.166667,
	DashCommit = 0.05, DashSteer = 4, DashCarry = 44,
	HeadOffset = 0.9, SlideHeight = 1.6, SlideEntry = 18, SlideExit = 9,
	SlideDuration = 0, SlideLock = 1.15, SlideBuffer = 0.12,
	SlideBoost = 9, SlideCap = 37, SlideCarryCap = 44, SlideRedirect = 0.5,
	SlideDrag = 14, SlideSteer = 4.8, CrawlSpeed = 9,
	Boost = 34, Carry = 0.78, SnapGravity = 98, AssistLimit = 56,
	Cooldown = 0.52, SnapBuffer = 0.13, JumpBuffer = 0.14, Grace = 0.10,
	Radius = 1.38, Skin = 0.035, MinGap = 0.15, AimRange = 230,
	AllowReset = true,
})
export type Rules = typeof(playground)

local function competitive(speed: number, maxSpeed: number, cooldown: number): Rules
	local rules = table.clone(playground)
	rules.Speed, rules.MaxSpeed, rules.Cooldown = speed, maxSpeed, cooldown
	rules.SprintBonus = 8
	rules.AirSteer = 37
	rules.VaultHeight = 8.25
	rules.DashSpeed = 56
	rules.SlideDuration = 0.60
	rules.AllowReset = false
	return table.freeze(rules)
end

local hider = competitive(20, 106, 5)
local seeker = competitive(22, 112, 4)
-- Manual Studio trial only. Keep competitive movement and reset restrictions.
local practice = competitive(hider.Speed, hider.MaxSpeed, playground.Cooldown)

local function resolve(preset: string, role: string?): Rules
	if preset == "Playground" and role == nil then return playground end
	if preset == "Practice" and role == "Hider" then return practice end
	if preset == "Competitive" then
		if role == "Hider" then return hider end
		if role == "Seeker" then return seeker end
	end
	error("Invalid movement preset or role")
end

-- Bit above the four held buttons on the predicted root.
return table.freeze({resolve = resolve, VaultFlag = 16})
