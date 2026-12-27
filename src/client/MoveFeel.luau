-- Local presentation only. Derive cues from the predicted body, never key presses.
local Feel = {}
Feel.__index = Feel

function Feel.new()
	return setmetatable({bank=0, dip=0, lens=0, accent=0, age=1, quiet={}}, Feel)
end

local function approach(value, target, rate, dt)
	return value + (target - value) * (1 - math.exp(-rate * dt))
end

function Feel:step(body, travel, right, launched, dt, paused, reduced, locked)
	local speed, up = travel.Magnitude, body.up
	local dir = speed > 1 and travel.Unit or nil
	local sliding = body.low and body.slideTime > 0
	local dash = body.dashLock > body.rules.DashCooldown - body.rules.DashCoast
	local samePlane = self.up and self.up:Dot(up) > 0.999
	local event
	if launched then
		event = "SNAP"
	elseif self.flying and body.grounded and body.impact > 18 then
		event = sliding and "REDIRECT" or "IMPACT"
	elseif sliding and not self.sliding then
		event = "SLIDE"
	elseif dash and not self.dash and speed > 30 then
		event = "DASH"
	elseif self.grounded and not body.grounded and not body.flight and body.vel:Dot(up) > 20 then
		event = self.sliding and "SLIDE JUMP" or "JUMP"
	end
	-- A correction can briefly remove and restore a predicted action.
	for key, remaining in pairs(self.quiet) do
		self.quiet[key] = math.max(0, remaining - dt)
	end
	if paused or (event and (self.quiet[event] or 0) > 0) then event = nil end
	self.age = self.age + dt
	if event then
		self.quiet[event] = event == "DASH" and 0.55 or 0.28
		self.action, self.age = event, 0
	end

	-- Bank into a carve using signed change of travel in the personal plane.
	-- Sample once per render. Suppress roll in free aim and across inversions.
	local turn, side = 0, 0
	if samePlane and self.dir and dir and body.grounded and speed > 18 and dt > 0 then
		turn = math.clamp(self.dir:Cross(dir):Dot(up) / (dt * 5), -1, 1)
		side = dir:Dot(right)
	end
	self.grounded, self.flying, self.sliding, self.dash = body.grounded, body.flight, sliding, dash
	self.dir, self.up = dir, up
	self.speed = speed
	local bank = turn * 2.6 - side * (dash and 2.8 or sliding and 1.8 or 0.65)
	if not samePlane or not locked or reduced or paused or body.flight then
		self.bank = 0
	else
		self.bank = approach(self.bank, math.clamp(bank, -3.5, 3.5), 14, dt)
	end
	local pace = math.clamp((speed - 20) / 20, 0, 1)
	local rush = dash and speed > 30
	local widening = pace * 5 + (rush and 4 or sliding and 1.5 or 0)
	if body.flight then widening = math.clamp(body.vel.Magnitude / 14, 0, 6) end
	local accent = (event == "DASH" or event == "REDIRECT" or event == "SLIDE JUMP")
	self.accent = accent and 1 or self.accent * math.exp(-11 * dt)
	if reduced or paused then
		self.lens, self.dip, self.accent = 0, 0, 0
	else
		self.lens = approach(self.lens, widening, rush and 26 or 10, dt)
		local target = sliding and 0.38 or 0
		self.dip = approach(self.dip, target, 16, dt)
	end
	return event
end

return Feel
