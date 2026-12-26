-- Run in Studio's client Command Bar during Play. Uses a separate simulated
-- body so these tests never move the local character.
local Motion = require(game.Players.LocalPlayer.PlayerScripts.Client.SnapMotion)
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = {workspace.GravitySnapTestArena, workspace.SpawnLocation}
params.RespectCanCollide = true
local V = Vector3.new
local home = V(0, 4, 0)
local body = Motion.new(params, 2.887, home)
local function advance(ticks, wish)
	for _ = 1, ticks do body:step(1 / 120, wish or Vector3.zero) end
	assert(body.vel.Magnitude <= 106.01 and body.pos.Magnitude < 130, "Outside speed or arena limits")
end
local function shift(dir)
	local hit = assert(workspace:Raycast(body.pos, dir, params), "No target")
	body:request(hit)
	assert(body:consume(1 / 120), "Failed to launch at " .. hit.Instance.Name)
end
local function landed(normal)
	assert(body.grounded and body.up:Dot(normal) > 0.999, "Incorrect support normal")
end

advance(20)
landed(Vector3.yAxis)
shift(V(0, 16, -72))
advance(150)
landed(Vector3.zAxis)
assert(math.abs(body.pos.Z + 67.08) < 0.15, "Missed north wall")
local wallY = body.pos.Y
advance(55, Vector3.yAxis)
assert(body.pos.Y > wallY + 6, "Wall movement failed")
advance(30)
shift(V(0, 75, 32))
advance(135)
landed(-Vector3.yAxis)
local ceilingY = body.pos.Y
assert(math.abs(ceilingY - 67.33) < 0.15, "Missed ceiling")
body.jumpTime = 0.14
advance(30)
assert(not body.grounded and body.pos.Y < ceilingY - 5, "Ceiling jump failed")
advance(95)
landed(-Vector3.yAxis)
shift(V(15, -90, 0))
advance(145)
landed(Vector3.yAxis)
assert(body.pos.Y < 4, "Missed floor")

body:reset(home)
advance(20)
shift(V(0, 20, -75))
advance(10)
body:request(workspace:Raycast(body.pos, V(80, 0, 0), params))
assert(not body.queued, "Early input bypassed cooldown")
advance(55)
local speed = body.vel.Z
shift(V(85, 0, 0))
assert(math.abs(body.vel.Z - speed * 0.78) < 0.1, "Lost tangential momentum")
advance(160)
landed(-Vector3.xAxis)

body:reset(V(43, 38, 27))
shift(V(0, -32, 0))
advance(120)
landed(workspace.GravitySnapTestArena.CollisionGeometry.Inclined_Test_Surface.CFrame.UpVector)
body:reset(home)
advance(20)
advance(90, Vector3.xAxis)
advance(150, -Vector3.xAxis)
assert(body.pos.X < -5, "Could not cross spawn pad")

-- Check a complete inversion, including the pitch change that used to
-- happen instantly, and interrupt a second turn before it can settle.
local SnapView = require(game.Players.LocalPlayer.PlayerScripts.Client.SnapView)
local up = Vector3.yAxis
local right = Vector3.xAxis
local goal = Motion.turn(up, -up, right) * CFrame.Angles(0.14, 0, 0)
local function degrees(a, b)
	local _, angle = (a:Inverse() * b):ToAxisAngle()
	return math.abs(math.deg(angle))
end
for _, hz in {30, 60, 120} do
	for _, pitch in {0, 0.08, 1.43} do
		local last = CFrame.Angles(pitch, 0, 0)
		local view = SnapView.new(last)
		view:begin(goal, up, -up)
		for _ = 1, hz do
			local frame = view:step(goal, 1 / hz)
			assert(degrees(last, frame) < 425 / hz, "Abrupt reversal")
			last = frame
		end
		assert(degrees(last, goal) < 0.01, "Camera missed inverted target")
		view:begin(CFrame.identity, -up, up)
		local midway = view:step(CFrame.identity, 0.24)
		view:begin(goal, up, -up)
		assert(degrees(midway, view:step(goal, 0)) < 0.01, "Camera jumped during redirect")
	end
end

body:reset(home)
advance(20)
shift(V(0, 75, 0))
advance(48)
assert(not body.grounded, "Crossed chamber too fast")
body:request(workspace:Raycast(body.pos, V(0, 0, -90), params))
assert(body.queued, "Late snap should buffer")
local redirected = false
for _ = 1, 20 do
	body:step(1/120, Vector3.zero)
	if body:consume(1/120) then redirected = true break end
end
assert(redirected and body.up == Vector3.zAxis, "Buffered redirect failed")
print("Gravity Snap movement checks passed")
return true
