-- Server-only chase state machine. Life identities are authoritative root instances.
-- Keep state and side effects outside rollback simulation.
local TagSession = {}
TagSession.__index = TagSession

function TagSession.new(config)
	return setmetatable({
		config = config, epoch = 0, captures = 0,
		seekerLife = nil, hiderLife = nil, readyAt = 0,
		nextAttempt = 0, captured = false,
	}, TagSession)
end

function TagSession:update(seekerLife, hiderLife, now)
	if self.seekerLife == seekerLife and self.hiderLife == hiderLife then return end
	self.seekerLife, self.hiderLife = seekerLife, hiderLife
	self.epoch = self.epoch + 1
	self.readyAt = now + self.config.SpawnProtection
	self.nextAttempt = self.readyAt
	self.captured = false
end

function TagSession:phase(now)
	if not self.seekerLife or not self.hiderLife then return "Waiting" end
	if self.captured then return "Captured" end
	if now < self.readyAt then return "Protected" end
	return "Active"
end

-- No client-provided position, role, reach or timestamp participates here.
-- Check the epoch before spending the attack cooldown; delayed old-life input
-- cannot tag a newly spawned pair. Consume the cooldown on every legal attempt.
function TagSession:attempt(epoch, now, distance, unobstructed)
	if epoch ~= self.epoch then return "Stale" end
	if self:phase(now) ~= "Active" then return "Inactive" end
	if now < self.nextAttempt then return "Cooldown" end
	self.nextAttempt = now + self.config.Cooldown
	if not (distance >= 0 and distance <= self.config.Reach) then return "TooFar" end
	if not unobstructed() then return "Blocked" end
	self.captured = true
	self.captures = self.captures + 1
	return "Tagged"
end

return TagSession
