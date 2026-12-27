-- Run from repository root: texlua tests/chase/TagSessionChecks.lua
local Session = dofile("tests/chase/TagSession.luau")
local config = {Reach = 5, Cooldown = 0.6, SpawnProtection = 1}
local s = Session.new(config)
local a, b, c = {}, {}, {}
local rays = 0
local function clear() rays = rays + 1; return true end
local function blocked() rays = rays + 1; return false end
local function expect(actual, wanted)
	assert(actual == wanted, tostring(actual) .. " ~= " .. tostring(wanted))
end
expect(s:phase(0), "Waiting")
s:update(a, nil, 1)
expect(s:phase(1), "Waiting")
s:update(a, b, 2)
local epoch = s.epoch
expect(s:phase(2.99), "Protected")
expect(s:attempt(epoch, 2.99, 0, clear), "Inactive")
s:update(a, b, 2.99)
expect(s.epoch, epoch)
expect(s:phase(3), "Active")
expect(s:attempt(epoch - 1, 3, 0, clear), "Stale")
expect(s:attempt(epoch, 3, 5.01, clear), "TooFar")
expect(s:attempt(epoch, 3.59, 1, clear), "Cooldown")
expect(rays, 0)
expect(s:attempt(epoch, 3.6, 4, blocked), "Blocked")
expect(rays, 1)
expect(s:attempt(epoch, 4.21, 0/0, clear), "TooFar")
expect(s:attempt(epoch, 4.82, math.huge, clear), "TooFar")
expect(s:attempt(epoch, 5.43, -1, clear), "TooFar")
expect(s:attempt(epoch, 6.04, 5, clear), "Tagged") -- exactly at reach
expect(s:phase(6.04), "Captured")
expect(s.captures, 1)
expect(s:attempt(epoch, 100, 0, clear), "Inactive") -- no duplicate capture
expect(rays, 2)
s:update(nil, b, 101)
expect(s:phase(102), "Waiting")
expect(s:attempt(epoch, 102, 0, clear), "Stale")
s:update(c, b, 103)
expect(s:phase(103.9), "Protected")
expect(s:attempt(s.epoch, 104, 0, clear), "Tagged") -- fresh life
expect(s.captures, 2)
expect(s:attempt(s.epoch, 105, 0, clear), "Inactive")
s:update(c, nil, 106)
expect(s:phase(110), "Waiting")
s:update(c, a, 111)
expect(s:attempt(s.epoch, 112, 4, clear), "Tagged")
expect(s.captures, 3)
print("PASS TagSession: reach boundary, protection, invalid distance, occlusion, cooldown, stale life, duplicate prevention, respawn/disconnect")
