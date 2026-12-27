-- One grounded impulse. Normal braking and capsule sweeps handle the entire path.
local function dash(body, direction)
	local rules = body.rules
	if rules.DashSpeed <= 0 or body.dashLock > 0 or not body.grounded or body.low then return false end
	if body.jumpTime > 0 or body.slideBuffer > 0 then return false end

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

return dash
