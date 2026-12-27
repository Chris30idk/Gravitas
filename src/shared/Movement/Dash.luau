-- One grounded impulse. Replay derives the burst from velocity and DashLock.
local Dash = {}

function Dash.start(body, direction, canExitSlide)
	local rules = body.rules
	if rules.DashSpeed <= 0 or body.dashLock > 0 or not body.grounded or body.jumpTime > 0 then return false end
	-- Only Motion can authorize standing after checking the overhead sweep.
	if body.low and canExitSlide ~= true then return false end

	-- The client chooses a heading only. Reject nonfinite and oversized vectors
	-- before projecting onto the server's current support plane.
	if not (direction.Magnitude <= 1.001) then return false end
	local up = body.up
	local tangent = direction - up * direction:Dot(up)
	if tangent.Magnitude < 0.05 then return false end
	body.vel = tangent.Unit * rules.DashSpeed + up * body.vel:Dot(up)
	body.dashLock = rules.DashCooldown
	return true
end

function Dash.active(body)
	return body.dashLock > body.rules.DashCooldown - body.rules.DashCoast + 1e-6
end

-- The peak belongs to the grounded burst. Hand off only the carry portion
-- when jumping, snapping, starting a slide or leaving a ledge.
function Dash.release(body)
	if not Dash.active(body) or not body.grounded or body.low then return end
	local normal = body.up * body.vel:Dot(body.up)
	local tangent = body.vel - normal
	if tangent.Magnitude > body.rules.DashCarry then
		body.vel = normal + tangent.Unit * body.rules.DashCarry
	end
end

-- Call on standing ground before decrementing DashLock. Both inputs are
-- tangent to personal up. Returning nil hands control back to ground running.
function Dash.advance(body, lateral, wish, dt)
	if not Dash.active(body) then return nil end
	local rules = body.rules
	local elapsed = rules.DashCooldown - body.dashLock
	local speed = lateral.Magnitude
	if speed <= rules.Speed + rules.SprintBonus then return nil end

	-- Ease down to carry speed. This is a ceiling, so a glancing collision
	-- or braking input can spend the burst without refilling it next tick.
	local t = math.min(1, (elapsed + dt) / rules.DashCoast)
	local ceiling = rules.DashSpeed - (rules.DashSpeed - rules.DashCarry) * t * t * (3 - 2 * t)
	local forward = lateral.Unit
	local steeringTime = math.clamp(elapsed + dt - rules.DashCommit, 0, dt)
	if steeringTime > 0 then
		local along = forward:Dot(wish)
		local side = wish - forward * along
		forward = (forward + side * (rules.DashSteer * steeringTime)).Unit
		speed = speed - math.max(0, -along) * rules.StopBrake * steeringTime
	end
	return forward * math.min(speed, ceiling)
end

return Dash
