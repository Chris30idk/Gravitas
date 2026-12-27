-- Shared kinematic solver. The runtime adapter owns the clock and presentation.
local Rules = require(script.Parent.Rules)
local World = require(script.Parent.World)
local groundRun = require(script.Parent.GroundRun)
local Slide = require(script.Parent.Slide)
local Dash = require(script.Parent.Dash)
local vaultLift = require(script.Parent.Vault)
local Motion = {}
Motion.__index = Motion
local Y, ZERO = Vector3.yAxis, Vector3.zero

local function flat(v, up)
	return v - up * v:Dot(up)
end

local function limit(v, max)
	return if v.Magnitude > max then v.Unit * max else v
end

-- Steer ordinary trial jumps even when carry exceeds run speed. Side input
-- redirects momentum, opposing input brakes and neutral input coasts.
local function airMove(lateral, wish, dt, rules)
	local speed = lateral.Magnitude
	local acceleration = wish * rules.AirAcceleration
	if speed > 0.01 then
		local forward = lateral.Unit
		local side = wish - forward * wish:Dot(forward)
		acceleration += side * (rules.AirSteer * math.min(1, speed / rules.Speed))
	end
	return limit(lateral + acceleration * dt, math.max(speed, rules.Speed))
end

-- Shortest rotation between support normals. A half-turn has no unique axis.
function Motion.turn(from, to, right)
	-- Tiny changes to a nearly opposite normal must not reverse the flip.
	if from:Dot(to) < -0.985 then
		local flip = CFrame.fromAxisAngle(right, math.pi)
		return Motion.turn(-from, to, right) * flip
	end
	local axis = from:Cross(to)
	if axis.Magnitude < 0.00001 then return CFrame.identity end
	return CFrame.fromAxisAngle(axis.Unit, math.atan2(axis.Magnitude, from:Dot(to)))
end

function Motion.new(params, height, position, rules)
	local self = setmetatable({params = params, standHeight = math.max(height, 2.45)}, Motion)
	self.rules = rules or Rules.resolve("Playground")
	self:reset(position)
	return self
end

function Motion:reset(position)
	self.vaulting = false
	Slide.restoreHeight(self, false)
	self.dashLock = 0
	self.vaultExit, self.vaultHeight = ZERO, 0
	self.slideTime, self.slideBuffer, self.slideLock = 0, 0, 0
	self.pos, self.vel, self.up = position, ZERO, Y
	self.grounded, self.cooldown, self.grace = false, 0, 0
	self.queued, self.jumpTime = nil, 0
	self.flight, self.impact = false, 0
end

function Motion:request(hit)
	if hit and self.cooldown <= self.rules.SnapBuffer then
		self.queued = {point = hit.Position, normal = hit.Normal, life = self.rules.SnapBuffer}
	end
end

function Motion:charge()
	return 1 - self.cooldown / self.rules.Cooldown
end

function Motion:consume(dt, revalidate)
	local target = self.queued
	if not target then return false end
	target.life -= dt
	if self.cooldown <= 0 then
		self.queued = nil
		if revalidate then
			local hit = World.validate(self, target.point)
			if not hit or hit.Normal:Dot(target.normal) < 0.999 then return false end
			target = {point = hit.Position, normal = hit.Normal}
		end
		return self:launch(target)
	end
	if target.life <= 0 then self.queued = nil end
	return false
end

-- Validate the entire exit before spending a dash or expanding under a roof.
function Motion:dash(direction)
	local canExit = self.low and self.slideTime > 0 and Slide.canStand(self, World)
	if not Dash.start(self, direction, canExit) then return false end
	if self.low then Slide.stand(self) end
	return true
end

function Motion:launch(target)
	local up = target.normal
	if not Slide.canStand(self, World) then return false end
	local delta = target.point - Slide.standingOrigin(self)
	local gap = -delta:Dot(up) - self.standHeight
	if gap < self.rules.MinGap or (self.grounded and up:Dot(self.up) > 0.995) then return false end
	Dash.release(self)
	if self.low then Slide.stand(self) end
	self.slideBuffer = 0
	self.vaulting = false
	self.vaultExit, self.vaultHeight = ZERO, 0
	-- Estimate flight time along the surface normal. Off-axis aim adds a
	-- limited lateral impulse, so existing momentum can still carry you past.
	local speed = self.rules.Boost + math.max(0, -self.vel:Dot(up)) * self.rules.Carry
	local time = 2 * gap / (math.sqrt(speed * speed + 2 * self.rules.SnapGravity * gap) + speed)
	local tangent = flat(self.vel, up) * self.rules.Carry
	local assist = limit(flat(delta, up) / math.max(time, 0.2), self.rules.AssistLimit)
	self.vel = limit(tangent + assist - up * speed, self.rules.MaxSpeed)
	self.up, self.grounded, self.flight = up, false, true
	self.cooldown, self.grace, self.jumpTime = self.rules.Cooldown, 0, 0
	return true
end

function Motion:step(dt, wish, sprint)
	local up = self.up
	self.cooldown = math.max(0, self.cooldown - dt)
	if self.jumpTime > 0 then Dash.release(self) end
	self.grace = if self.grounded then self.rules.Grace else math.max(0, self.grace - dt)
	local wasLow = self.low
	if self.rules.SlideDuration > 0 then Slide.prepare(self, dt, World) end
	if not self.low and self.jumpTime > 0 and self.grace > 0 then
		local travel = flat(self.vel, up)
		local lift = self.grounded and not wasLow and vaultLift(self, travel, wish, World, sprint)
		self.vaulting = type(lift) == "number"
		self.vel = travel + up * (lift or self.rules.Jump)
		self.grounded, self.grace, self.jumpTime = false, 0, 0
	end
	self.jumpTime = math.max(0, self.jumpTime - dt)
	if self.vaultExit ~= ZERO then
		if self.grounded or self.vel:Dot(up) <= 0 or wish:Dot(self.vaultExit.Unit) < 0.2 then
			self.vaultExit, self.vaultHeight = ZERO, 0
		elseif self.pos:Dot(up) >= self.vaultHeight then
			self.vel = self.vaultExit + up * 10
			self.vaultExit, self.vaultHeight = ZERO, 0
		end
	end
	local lateral = flat(self.vel, up)
	if self.grounded and self.low then
		lateral = Slide.advance(self, lateral, wish, dt)
	elseif self.grounded and self.rules.SprintBonus > 0 then
		lateral = Dash.advance(self, lateral, wish, dt) or groundRun(lateral, wish, dt, self.rules, sprint)
	elseif self.grounded then
		-- Preserve the playground response for comparison.
		local accel = if lateral.Magnitude > self.rules.Speed + 1 then self.rules.LandingBrake else self.rules.GroundAcceleration
		lateral += limit(wish * self.rules.Speed - lateral, accel * dt)
	elseif not self.flight and self.rules.AirSteer > 0 and wish.Magnitude > 0.01 then
		lateral = airMove(lateral, wish, dt, self.rules)
	elseif wish.Magnitude > 0.01 then
		local headroom = math.max(0, self.rules.Speed - lateral:Dot(wish.Unit))
		lateral += wish * math.min(headroom, self.rules.AirAcceleration * dt)
	end
	local gravity = if self.flight then self.rules.SnapGravity else self.rules.Gravity
	self.vel = limit(lateral + up * (self.vel:Dot(up) - gravity * dt), self.rules.MaxSpeed)
	local incoming = -self.vel:Dot(up)
	local supported = false
	-- Let the foot sphere step onto small lips such as the 0.75-stud spawn pad.
	local head = self.low and 0 or self.rules.HeadOffset
	if self.grounded and lateral.Magnitude > 0.1 then
		local probe = self.pos + lateral.Unit * (self.rules.Radius + 0.12) + lateral * dt
		local step = World.ray(self.params, probe, -up * self.height)
		if step and step.Normal:Dot(up) > 0.995 then
			local rise = self.height + self.rules.Skin - step.Distance
			if rise > 0.05 and rise <= 0.9 and not World.sweep(self.params, self.pos + up * head, self.rules.Radius, up * rise) then
				self.pos += up * rise
			end
		end
	end
	-- Sweep a capsule along the path and slide against each contact plane.
	-- Short substeps also handle landing on the thinner floating platforms.
	local remaining = dt
	for _ = 1, 3 do
		local move = self.vel * remaining
		if move.Magnitude < 0.00001 then break end
		local nearest
		local offsets = {0, self.rules.Radius - self.height}
		if not self.low then offsets[3] = head end
		for _, offset in offsets do
			local hit = World.sweep(self.params, self.pos + up * offset, self.rules.Radius, move + move.Unit * self.rules.Skin)
			if hit and move:Dot(hit.Normal) < -0.000001 and (not nearest or hit.Distance < nearest.Distance) then
				nearest = hit
			end
		end
		if not nearest then self.pos += move break end
		local travel = math.clamp(nearest.Distance - self.rules.Skin, 0, move.Magnitude)
		self.pos += move.Unit * travel
		remaining *= 1 - travel / move.Magnitude
		local n = nearest.Normal
		if n:Dot(up) > 0.72 then supported = true end
		self.vel = flat(self.vel, n)
	end
	-- A short probe stabilizes the feet on seams and recovers shallow
	-- penetration when a shift changes the capsule's orientation.
	if incoming >= 0 then
		local floor = World.ray(self.params, self.pos, -up * (self.height + 0.12))
		if floor and floor.Normal:Dot(up) > 0.9 then
			local correction = self.height + self.rules.Skin - floor.Distance
			if correction > -0.08 or self.grounded then
				self.pos += up * correction
				self.vel = flat(self.vel, floor.Normal)
				supported = true
			end
		end
	end
	if self.grounded and not supported then Dash.release(self) end
	if self.dashLock > 0 then
		self.dashLock -= dt
		if self.dashLock < 1e-6 then self.dashLock = 0 end
	end
	local landed = supported and not self.grounded
	self.grounded = supported
	if landed then
		self.vaulting = false
		self.impact = math.max(self.impact, incoming)
		if self.flight and self.slideBuffer > 0 then Slide.enter(self, incoming, wish) end
		self.flight = false
	end
end

function Motion:advance(dt, wish, sprint)
	local count = math.max(1, math.ceil(dt * 120))
	for _ = 1, count do self:step(dt / count, wish, sprint) end
end

return Motion
