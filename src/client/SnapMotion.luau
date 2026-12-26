-- Single-player test controller. Only this module owns position and velocity.
local Motion = {}
Motion.__index = Motion

local SPEED, JUMP, GRAVITY = 20, 48, 122
local BOOST, CARRY, MAX_SPEED = 34, 0.78, 106
local SNAP_GRAVITY = 98
local COOLDOWN, BUFFER = 0.52, 0.13
local RADIUS, SKIN = 1.38, 0.035
local Y, ZERO = Vector3.yAxis, Vector3.zero

local function flat(v, up)
	return v - up * v:Dot(up)
end

local function limit(v, max)
	return if v.Magnitude > max then v.Unit * max else v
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

function Motion.new(params, height, position)
	local self = setmetatable({params = params, height = math.max(height, 2.45)}, Motion)
	self:reset(position)
	return self
end

function Motion:reset(position)
	self.pos, self.vel, self.up = position, ZERO, Y
	self.grounded, self.cooldown, self.grace = false, 0, 0
	self.queued, self.jumpTime = nil, 0
	self.flight, self.impact = false, 0
end

function Motion:request(hit)
	if hit and self.cooldown <= BUFFER then
		self.queued = {point = hit.Position, normal = hit.Normal, life = BUFFER}
	end
end

function Motion:charge()
	return 1 - self.cooldown / COOLDOWN
end

function Motion:consume(dt)
	local target = self.queued
	if not target then return false end
	target.life -= dt
	if self.cooldown <= 0 then
		self.queued = nil
		return self:launch(target)
	end
	if target.life <= 0 then self.queued = nil end
	return false
end

function Motion:launch(target)
	local up = target.normal
	local delta = target.point - self.pos
	local gap = -delta:Dot(up) - self.height
	if gap < 0.15 or (self.grounded and up:Dot(self.up) > 0.995) then return false end
	-- Estimate flight time along the surface normal. Off-axis aim adds a
	-- limited lateral impulse, so existing momentum can still carry you past.
	local speed = BOOST + math.max(0, -self.vel:Dot(up)) * CARRY
	local time = 2 * gap / (math.sqrt(speed * speed + 2 * SNAP_GRAVITY * gap) + speed)
	local tangent = flat(self.vel, up) * CARRY
	local assist = limit(flat(delta, up) / math.max(time, 0.2), 56)
	self.vel = limit(tangent + assist - up * speed, MAX_SPEED)
	self.up, self.grounded, self.flight = up, false, true
	self.cooldown, self.grace, self.jumpTime = COOLDOWN, 0, 0
	return true
end

function Motion:step(dt, wish)
	local up = self.up
	self.cooldown = math.max(0, self.cooldown - dt)
	self.grace = if self.grounded then 0.1 else math.max(0, self.grace - dt)
	if self.jumpTime > 0 and self.grace > 0 then
		self.vel = flat(self.vel, up) + up * JUMP
		self.grounded, self.grace, self.jumpTime = false, 0, 0
	end
	self.jumpTime = math.max(0, self.jumpTime - dt)
	local lateral = flat(self.vel, up)
	if self.grounded then
		-- Brief slide after fast landings gives a window to chain shifts.
		local accel = if lateral.Magnitude > SPEED + 1 then 68 else 155
		lateral += limit(wish * SPEED - lateral, accel * dt)
	elseif wish.Magnitude > 0.01 then
		local headroom = math.max(0, SPEED - lateral:Dot(wish.Unit))
		lateral += wish * math.min(headroom, 53 * dt)
	end
	local gravity = if self.flight then SNAP_GRAVITY else GRAVITY
	self.vel = limit(lateral + up * (self.vel:Dot(up) - gravity * dt), MAX_SPEED)
	local incoming = -self.vel:Dot(up)
	local supported = false
	-- Let the foot sphere step onto small lips such as the 0.75-stud spawn pad.
	if self.grounded and lateral.Magnitude > 0.1 then
		local probe = self.pos + lateral.Unit * (RADIUS + 0.12) + lateral * dt
		local step = workspace:Raycast(probe, -up * self.height, self.params)
		if step and step.Normal:Dot(up) > 0.995 then
			local rise = self.height + SKIN - step.Distance
			if rise > 0.05 and rise <= 0.9 and not workspace:Spherecast(self.pos + up * 0.9, RADIUS, up * rise, self.params) then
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
		for _, offset in {0, RADIUS - self.height, 0.9} do
			local hit = workspace:Spherecast(self.pos + up * offset, RADIUS, move + move.Unit * SKIN, self.params)
			if hit and move:Dot(hit.Normal) < -0.000001 and (not nearest or hit.Distance < nearest.Distance) then
				nearest = hit
			end
		end
		if not nearest then self.pos += move break end
		local travel = math.clamp(nearest.Distance - SKIN, 0, move.Magnitude)
		self.pos += move.Unit * travel
		remaining *= 1 - travel / move.Magnitude
		local n = nearest.Normal
		if n:Dot(up) > 0.72 then supported = true end
		self.vel = flat(self.vel, n)
	end
	-- A short probe stabilizes the feet on seams and recovers shallow
	-- penetration when a shift changes the capsule's orientation.
	if incoming >= 0 then
		local floor = workspace:Raycast(self.pos, -up * (self.height + 0.12), self.params)
		if floor and floor.Normal:Dot(up) > 0.9 then
			local correction = self.height + SKIN - floor.Distance
			if correction > -0.08 or self.grounded then
				self.pos += up * correction
				self.vel = flat(self.vel, floor.Normal)
				supported = true
			end
		end
	end
	if supported and not self.grounded then
		self.impact = math.max(self.impact, incoming)
		self.flight = false
	end
	self.grounded = supported
end

return Motion
