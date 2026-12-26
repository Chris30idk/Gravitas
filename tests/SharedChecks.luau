-- Run in Studio Play on either side. Never moves a live character.
local movement = game.ReplicatedStorage.Shared.Movement
local Rules, Motion, World = require(movement.Rules), require(movement.Motion), require(movement.World)
local params = World.params(workspace.GravitySnapTestArena, workspace.SpawnLocation)
local home = Vector3.new(0, 4, 0)
local north = Vector3.new(0, 20, -70)
local lab = Rules.resolve("Playground")
assert(table.isfrozen(lab) and lab.Cooldown == 0.52 and lab.AllowReset)
assert(not pcall(Rules.resolve, "Competitive", "Unknown"))
for _, role in {"Hider", "Seeker"} do
	local rules = Rules.resolve("Competitive", role)
	assert(not rules.AllowReset and rules.Cooldown == (if role == "Hider" then 5 else 4))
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
return "Shared motion checks passed"
