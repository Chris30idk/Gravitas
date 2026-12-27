-- Run from the repository root with texlua. Only the clock and engine feeds are fake.
local path = "tests/authority/Presentation.luau"
local file = assert(io.open(path))
local source = assert(file:read("*a"):match("local Bridge = .*"))
file:close()
-- Translate the one Luau conditional expression for Lua 5.3.
source = source:gsub("if (not paused and now < self%.snapUntil) then self%.point else Vector3%.zero",
	"(%1) and self.point or Vector3.zero")
local now = 0
local zero, direction, point, travel = {}, {}, {}, {}
local Bridge = assert(load(source, "@" .. path, "t", {
	setmetatable = setmetatable, os = {clock = function() return now end},
	Vector3 = {zero = zero}, Run = {SetPredictionMode = function() end},
	Enum = {PredictionMode = {On = true}},
}))()

for _, hz in ipairs({30, 60, 120}) do
	local context, sent = {}, {}
	for _, name in ipairs({"Travel", "Sprint", "Dash", "Slide", "Leap", "Target"}) do
		context[name] = {Feed = {Parent = true, Fire = function(_, value) sent[name] = value end}}
	end
	local bridge = Bridge.new({WaitForChild = function() return context end}, {})
	local function press()
		local hit = {Position = point}
		bridge:snap(hit)
		hit.Position = travel -- moving the cursor after pressing must not retarget
		bridge:dash(direction)
		bridge:slide()
		bridge:jump()
	end
	local function check(active)
		assert(sent.Dash == (active and direction or zero), "Q")
		assert(sent.Slide == active, "C")
		assert(sent.Leap == active, "Space")
		assert(sent.Target == (active and point or zero), "Snap point")
	end

	now = 0
	bridge:send(zero, false, false)
	check(false)
	now = 0.91
	press()
	-- A 90 ms hitch before the first render must not eat any action.
	for frame = 0, hz / 10 do
		now = 1 + frame / hz
		bridge:send(travel, false, true)
		check(frame / hz < 0.05)
		assert(sent.Travel == travel and sent.Sprint)
	end

	-- Opening a menu cancels both pending and already transmitted pulses.
	for _, started in ipairs({false, true}) do
		press()
		if started then bridge:send(travel, false, true); check(true) end
		now = now + 0.005
		bridge:send(zero, true, true)
		check(false)
		assert(not sent.Sprint)
		now = now + 0.005
		bridge:send(zero, false, false)
		check(false)
	end
	press()
	bridge:send(travel, false, true)
	check(true)
	bridge:destroy()
	check(false)
	assert(sent.Travel == zero and not sent.Sprint)
end
print("PASS input bridge: idle, delayed render, pulse expiry, captured aim, pause and cleanup at 30/60/120 Hz")
