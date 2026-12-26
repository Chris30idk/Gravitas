-- One filter for body sweeps and line of sight. Only tagged solids accept snaps.
local World = {}

function World.params(arena, spawnPad)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = {arena, spawnPad}
	params.RespectCanCollide = true
	return params
end

function World.ray(params, origin, delta)
	return workspace:Raycast(origin, delta, params)
end

function World.sweep(params, origin, radius, delta)
	return workspace:Spherecast(origin, radius, delta, params)
end

function World.allowed(body, hit)
	if not hit or not hit.Instance:HasTag("GravitySurface") then return false end
	if body.grounded and hit.Normal:Dot(body.up) > 0.995 then return false end
	local delta = hit.Position - body.pos
	return -delta:Dot(hit.Normal) > body.height + body.rules.MinGap
end

function World.aim(body, ray)
	local hit = World.ray(body.params, ray.Origin, ray.Direction * body.rules.AimRange)
	if not World.allowed(body, hit) then return nil end
	if World.ray(body.params, body.pos, (hit.Position - body.pos) * 0.995) then return nil end
	return hit
end

-- Input points are hints. Recover the first solid and its face independently.
function World.validate(body, point)
	if typeof(point) ~= "Vector3" then return nil end
	local delta = point - body.pos
	local length = delta.Magnitude
	-- 18 stud zoom + shoulder boom. Positive comparison also rejects NaN.
	if not (length > 0 and length <= body.rules.AimRange + 22) then return nil end
	local hit = World.ray(body.params, body.pos, delta.Unit * (length + 0.1))
	if not World.allowed(body, hit) or (hit.Position - point).Magnitude > 0.1 then return nil end
	return hit
end

return table.freeze(World)
