-- Run in Studio Play on either side. Never moves a live character.
local movement = game.ReplicatedStorage.Shared.Movement
local Rules, Motion, World = require(movement.Rules), require(movement.Motion), require(movement.World)
local Slide = require(movement.Slide)
local params = World.params(workspace.GravitySnapTestArena, workspace.SpawnLocation)
local home = Vector3.new(0, 4, 0)
local north = Vector3.new(0, 20, -70)
local lab = Rules.resolve("Playground")
assert(table.isfrozen(lab) and lab.Cooldown == 0.52 and lab.AllowReset)
assert(not pcall(Rules.resolve, "Competitive", "Unknown"))
local original = Motion.new(params, 2.887, home)
Slide.request(original)
assert(original.slideBuffer == 0 and lab.SlideDuration == 0 and lab.DashSpeed == 0)
assert(not pcall(Rules.resolve, "Practice", "Seeker"))
local practice = Rules.resolve("Practice", "Hider")
assert(table.isfrozen(practice))
for key, value in Rules.resolve("Competitive", "Hider") do
	if key ~= "Cooldown" then assert(practice[key] == value, key) end
end
for _, case in {
	{"Competitive", "Hider", 5},
	{"Competitive", "Seeker", 4},
	{"Practice", "Hider", 0.52},
} do
	local rules = Rules.resolve(case[1], case[2])
	assert(not rules.AllowReset and rules.Cooldown == case[3])
	local body = Motion.new(params, 2.887, home, rules)
	assert(not World.validate(body, Vector3.new(0/0, 0, 0)))
	assert(not World.validate(body, Vector3.new(0, math.huge, 0)))
	assert(not World.validate(body, Vector3.new(0, 5, 70)), "Through slab")
	assert(not World.validate(body, Vector3.new(0, 1, 0)), "Untagged spawn")
	local hit = assert(World.validate(body, north))
	body.cooldown = rules.SnapBuffer + 0.001
	body:request(hit)
	assert(not body.queued)
	body.cooldown = rules.SnapBuffer
	body:request(hit)
	assert(body.queued and not body:consume(0.01, true))
	body.cooldown = 0
	body.jumpTime = rules.JumpBuffer
	body.grace = rules.Grace
	assert(body:consume(body.queued.life, true), "Ready on expiry")
	assert(body.jumpTime == 0 and body.grace == 0 and body:charge() == 0)
	body:request(hit)
	assert(not body.queued and body.cooldown == rules.Cooldown)
	body:reset(home)
	body:request(hit)
	body.pos = Vector3.new(0, 5, 60)
	assert(not body:consume(1/60, true), "Blocked after queue")
	assert(not body.queued and body.cooldown == 0)
end
for _, hz in {30, 60, 120} do
	local body = Motion.new(params, 2.887, home)
	local function run(seconds)
		for _ = 1, hz * seconds do
			body:advance(1/hz, Vector3.zero)
			assert(body.vel.Magnitude <= lab.MaxSpeed + 0.01)
		end
	end
	run(1)
	body:request(assert(World.validate(body, north)))
	assert(body:consume(1/hz, true))
	run(2)
	assert(body.grounded and math.abs(body.pos.Z + 67.08) < 0.15)
end
-- Isolated lanes on the generated floor, east wall and ceiling.
local x, y = Vector3.xAxis, Vector3.yAxis
local runner = Rules.resolve("Competitive", "Hider")
for _, lane in ipairs({
	{Vector3.new(0, 0.25, -10), y, x},
	{Vector3.new(70, 16, -20), -x, y},
	{Vector3.new(0, 70.25, 0), -y, x},
}) do
	local origin, up, wish = lane[1], lane[2], lane[3]
	local body = Motion.new(params, 2.887, origin + up * (2.887 + runner.Skin), runner)
	body.up = up
	body:advance(1/60, Vector3.zero)
	assert(body.grounded, "Missing lane support")
	for _ = 1, 15 do body:advance(1/60, wish) end
	assert(math.abs(body.vel:Dot(wish) - 20) < 0.05, "Base run on " .. tostring(up))
	for _ = 1, 45 do body:advance(1/60, wish, true) end
	assert(body.grounded and math.abs(body.vel:Dot(wish) - 28) < 0.05, "Sprint on " .. tostring(up))
	body.jumpTime = runner.JumpBuffer
	body:advance(1/60, wish)
	assert(not body.grounded and body.vel:Dot(up) > 44 and math.abs(body.vel:Dot(wish) - 28) < 0.05, "Sprint jump")
	body:reset(origin + up * (2.887 + runner.Skin))
	body.up, body.grounded, body.vel = up, true, wish * 28
	Slide.request(body)
	body:advance(1/60, wish)
	assert(body.low and body.slideTime > 0 and body.vel:Dot(wish) > 36, "Slide entry")
	assert(math.abs((body.pos-origin):Dot(up) - runner.SlideHeight - runner.Skin) < 0.05, "Feet moved")
	body.jumpTime = runner.JumpBuffer
	body:advance(1/60, wish)
	assert(not body.low and not body.grounded and body.vel:Dot(up) > 44 and body.vel:Dot(wish) > 36, "Slide jump")
	Slide.request(body)
	assert(body.slideBuffer == 0 and body.slideLock > 0, "Slide re-entry")
	assert(not body:dash(wish), "Air dash")
	body:reset(origin + up * (2.887 + runner.Skin))
	body.up, body.grounded = up, true
	assert(body:dash(wish) and body.vel:Dot(wish) == runner.DashSpeed, "Dash heading")
	for _ = 1, 10 do body:advance(1/60, Vector3.zero) end
	assert(math.abs(body.vel:Dot(wish) - 44) < 0.05, "Dash lost speed during burst")
	for _ = 1, 2 do body:advance(1/60, wish, true) end
	local speed = body.vel:Dot(wish)
	assert(body.grounded and speed > 40 and speed < 44 and not body:dash(wish), "Dash recovery")
	for _ = 1, 63 do body:advance(1/60, Vector3.zero) end
	assert(body:dash(-wish), "Dash recharge")
	body:advance(1/60, -wish)
	Slide.request(body)
	for _ = 1, 12 do body:advance(1/60, -wish) end
	assert(body.low and body.vel:Dot(-wish) > 41 and body.vel.Magnitude < 44, "Dash slide carry")
	-- Catch an incoming Snap in the last few ticks. An ordinary fall gives no redirect.
	for _, flight in ipairs({false, true}) do
		body:reset(origin + up * (2.887 + runner.Skin + 2))
		body.up, body.vel, body.flight = up, -up * 92, flight
		Slide.request(body)
		for _ = 1, 3 do body:advance(1/60, wish) end
		assert(body.grounded and body.low == flight, "Snap slide eligibility")
		if flight then
			assert(body.vel:Dot(wish) > 43 and body.vel.Magnitude <= 44.01, "Snap slide speed")
			body.jumpTime = runner.JumpBuffer
			body:advance(1/60, wish)
			assert(not body.low and body.vel:Dot(wish) > 43 and body.vel:Dot(up) > 44, "Redirect jump")
		end
	end
	-- A simultaneous Q+C should flow into a bounded slide from a standstill.
	body:reset(origin + up * (2.887 + runner.Skin))
	body.up, body.grounded = up, true
	Slide.request(body)
	assert(body:dash(wish), "Simultaneous dash rejected")
	body:advance(1/60, wish, true)
	assert(body.low and body.vel:Dot(wish) > 43 and body.vel.Magnitude <= 44.01, "Q+C carry")
	-- A C queued during recovery leaves the burst intact until slide entry.
	body:reset(origin + up * (2.887 + runner.Skin))
	body.up, body.grounded, body.slideLock = up, true, 0.08
	Slide.request(body)
	assert(body:dash(wish), "Dash during slide recovery rejected")
	body:advance(1/60, wish, true)
	assert(not body.low and body.slideBuffer > 0 and body.vel:Dot(wish) > 55, "Queued C cut dash burst")
	for _ = 1, 4 do body:advance(1/60, wish, true) end
	assert(body.low and body.slideBuffer == 0 and body.vel:Dot(wish) > 43
		and body.vel.Magnitude <= 44.01, "Buffered Q+C carry")
	-- Q can exit a slide after clearance and immediately chain to jump.
	body.dashLock = 0
	assert(body:dash(wish) and not body.low, "Slide to dash")
	body.jumpTime = runner.JumpBuffer
	body:advance(1/60, wish, true)
	assert(not body.grounded and body.vel:Dot(up) > 44 and body.vel:Dot(wish) <= 44.01, "Dash to jump")
	-- A last-moment C catches a fast Snap despite an earlier slide lock.
	body:reset(origin + up * (2.887 + runner.Skin + 2))
	body.up, body.vel, body.flight, body.slideLock = up, -up * 92, true, 0.7
	Slide.request(body)
	for _ = 1, 3 do body:advance(1/60, wish) end
	assert(body.grounded and body.low and body.vel:Dot(wish) > 43, "Snap landing during slide recovery")
	-- At carry speed even a 45-degree input used to have zero air authority.
	local side = wish:Cross(up)
	local function steer(input, hz)
		body:reset(origin + up * (2.887 + runner.Skin))
		body.up, body.grounded, body.vel = up, true, wish * runner.DashCarry
		body.jumpTime = runner.JumpBuffer
		for _ = 1, hz / 5 do body:advance(1/hz, input, true) end
		assert(not body.grounded and body.vel:Dot(up) > 22, "Jump interrupted")
		return body.vel - up * body.vel:Dot(up)
	end
	for _, hz in {30, 60, 120} do
		local diagonal = (wish + side).Unit
		local curved = steer(diagonal, hz)
		assert(curved:Dot(side) > 8 and curved:Dot(wish) > 41, "Diagonal air steering")
		assert(math.abs(curved.Magnitude - runner.DashCarry) < 0.01, "Air turn lost carry")
		local analog = steer(diagonal * 0.5, hz)
		assert(analog:Dot(side) > 0 and analog:Dot(side) < curved:Dot(side), "Analog air steering")
		assert(steer(side, hz).Magnitude <= runner.DashCarry + 0.01, "Strafing created speed")
		assert(steer(-wish, hz):Dot(wish) < 35, "Air brake")
		assert((steer(Vector3.zero, hz) - wish * runner.DashCarry).Magnitude < 0.01, "Air coast")
	end
	body:reset(origin)
	assert(body.dashLock == 0 and body.vel == Vector3.zero and body.slideLock == 0 and not body.low, "Movement persisted through reset")
end
local transfer = Motion.new(params, 2.887, home, runner)
transfer.vel = x * 28
assert(transfer:launch({point = north, normal = Vector3.zAxis}))
assert(math.abs(transfer.vel.X - 28 * runner.Carry) < 0.01 and transfer.cooldown == runner.Cooldown, "Sprint snap carry")
transfer:reset(home)
transfer.grounded = true
assert(transfer:dash(x) and transfer:launch({point = north, normal = Vector3.zAxis}))
assert(math.abs(transfer.vel.X - runner.DashCarry * runner.Carry) < 0.01, "Dash snap carry")
assert(transfer.dashLock == runner.DashCooldown and transfer.cooldown == runner.Cooldown, "Separate recharges")
-- Run along the left side of Low_Block, clear of the inclined platform.
local forward = Vector3.zAxis
for _, hz in {30, 60, 120} do
	local rules = Rules.resolve("Practice", "Hider")
	local function approach(z, speed, wish)
		local b = Motion.new(params, 2.887, Vector3.new(28, 0.25 + 2.887 + rules.Skin, z), rules)
		b.grounded, b.vel, b.jumpTime = true, forward * speed, rules.JumpBuffer
		b:advance(1/hz, wish, true)
		return b
	end
	local vault = approach(23, 28, forward)
	assert(vault.vel.Y + rules.Gravity/hz > rules.Jump and vault.vel.Z > 27.99, "Missing vault lift or carry")
	for _ = 2, math.floor(hz * 0.70) do vault:advance(1/hz, forward, true) end
	assert(vault.grounded and vault.pos.Z > 39 and vault.pos.Y > 11, "Failed to clear Low_Block")
	for _, gap in {0, 2, 4, 6} do
		local close = Motion.new(params, 2.887, Vector3.new(28, 0.25 + 2.887 + rules.Skin, 1), rules)
		for _ = 1, hz * 2 do
			close:advance(1/hz, forward, true)
			if 31 - close.pos.Z <= gap then break end
		end
		close.jumpTime = rules.JumpBuffer
		for _ = 1, hz / 2 do close:advance(1/hz, forward, true) end
		assert(close.grounded and close.pos.Y > 11 and close.pos.Z > 34
			and close.vaultExit == Vector3.zero, "Close vault missed the top")
		if gap > 0 then assert(close.vel.Z > 27, "Close vault lost carry") end
	end
	for _, b in {approach(23, 12, forward), approach(23, 28, Vector3.zero)} do
		assert(math.abs(b.vel.Y + rules.Gravity/hz - rules.Jump) < 0.01, "Expected ordinary jump")
	end
end
return "Shared motion, sprint, slide, dash and vault checks passed"
