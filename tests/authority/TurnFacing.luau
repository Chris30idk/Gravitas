-- Ease only the avatar's heading in its current gravity plane.
local response = 16 -- Match the playground's turn response.
local maxTurn = math.rad(1080)

local function turnFacing(current, target, up, dt)
	local side = up:Cross(current).Unit
	local forward = side:Cross(up)
	local cosine = forward:Dot(target)
	if cosine > 0.99999 then return target end -- Settle within 0.26 degrees.
	-- Pick the same side on both peers for an exact reversal.
	local angle = math.pi
	if cosine > -0.999999 then angle = math.atan2(side:Dot(target), cosine) end
	local limit = maxTurn * dt
	local step = math.clamp(angle * (1 - math.exp(-response * dt)), -limit, limit)
	return forward * math.cos(step) + side * math.sin(step)
end

return turnFacing
