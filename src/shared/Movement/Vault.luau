-- Select a ballistic jump impulse once. Normal movement owns the entire arc.
local function vaultLift(body, travel, wish, world)
	local rules, up = body.rules, body.up
	local speed = travel.Magnitude
	if rules.VaultHeight <= 0 or speed < rules.SlideEntry then return nil end
	local forward = travel.Unit
	if wish:Dot(forward) < 0.7 then return nil end

	local feet = body.pos - up * (body.height + rules.Skin)
	local reach = rules.Radius + speed * rules.VaultReachTime
	local face = world.ray(body.params, feet + up, forward * reach)
	if not face or face.Normal:Dot(forward) > -0.85 or math.abs(face.Normal:Dot(up)) > 0.1 then
		return nil
	end
	local near = (face.Distance - rules.Radius) / speed
	if near <= 0 then return nil end
	local depth = face.Distance + rules.Radius
	local probe = up * (rules.VaultHeight + 0.5)
	local top = world.ray(body.params, feet + forward * depth + probe, -probe)
	if not top or top.Instance ~= face.Instance or top.Normal:Dot(up) < 0.98 then return nil end
	local rise = (top.Position - feet):Dot(up)
	if rise < 1 or rise > rules.VaultHeight then return nil end

	-- Clear the lip from first capsule contact until the feet are over it.
	-- Include a margin for discrete gravity integration.
	local function requiredLift(time)
		return (rise + 0.3) / time + rules.Gravity * time * 0.5 + rules.Gravity / 240
	end
	local far = depth / speed
	local lift = math.max(requiredLift(near), requiredLift(far))
	if lift > rules.VaultLift then return nil end

	-- Check headroom along the approach and through the apex.
	local duration = math.max(far, lift / rules.Gravity)
	local start = body.pos + up * rules.HeadOffset
	local previous = start
	for i = 1, 6 do
		local t = duration * i / 6
		local point = start + travel * t + up * (t * (lift - rules.Gravity * t * 0.5))
		if world.sweep(body.params, previous, rules.Radius + 0.15, point - previous) then return nil end
		previous = point
	end
	return lift
end

return vaultLift
