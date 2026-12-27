-- Both vectors are tangent to personal up. The existing velocity snapshot is
-- the entire sprint state, so prediction and replay need no new input or timer.
local function advance(lateral, wish, dt, rules)
	local speed = lateral.Magnitude
	local strength = math.min(1, wish.Magnitude)
	local extra = math.clamp((strength - rules.SprintInput) / (1 - rules.SprintInput), 0, 1)
	local targetSpeed = rules.Speed * strength + rules.SprintBonus * extra
	local goal = wish * 0
	if strength > 0 then goal = wish.Unit * targetSpeed end

	-- Approach a velocity vector, so wide turns retain momentum and tight
	-- turns shed speed. Keep the existing braking window after fast landings.
	local accel = rules.GroundAcceleration
	if speed > rules.Speed + rules.SprintBonus + 1 then
		accel = rules.LandingBrake
	elseif strength == 0 then
		accel = rules.StopBrake
	elseif lateral:Dot(wish) < 0 then
		accel = rules.ReverseBrake
	end
	local delta = goal - lateral
	local step = accel * dt
	local nextVelocity = goal
	if delta.Magnitude > step then nextVelocity = lateral + delta.Unit * step end

	-- Limit speed gain independently of steering. Never clamp incoming
	-- momentum to the sprint cap or turn it into a fresh speed boost.
	local ceiling = math.max(rules.Speed, speed) + rules.SprintAcceleration * dt
	if nextVelocity.Magnitude > ceiling then return nextVelocity.Unit * ceiling end
	return nextVelocity
end

return advance
