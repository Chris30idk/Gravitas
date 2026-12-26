-- Interpolate the full view, including pitch. Re-target from the currently
-- visible orientation so a second shift cannot jump to a stale endpoint.
local SnapView = {}
SnapView.__index = SnapView

function SnapView.new(orientation)
	return setmetatable({ frame = orientation, remaining = 0 }, SnapView)
end

function SnapView:begin(goal, oldUp, newUp)
	local axis, angle = (self.frame * goal:Inverse()):ToAxisAngle()
	if angle > math.pi then axis, angle = -axis, 2 * math.pi - angle end
	-- Make the ambiguous exactly-180-degree path deterministic.
	if math.abs(angle - math.pi) < 0.0001 and axis:Dot(self.frame.RightVector) > 0 then
		axis, angle = -axis, 2 * math.pi - angle
	end
	local reversal = math.clamp(-oldUp:Dot(newUp), 0, 1)
	self.duration = math.max(0.32 + reversal * 0.32, angle / math.rad(280))
	self.remaining = self.duration
	self.angle, self.axis = angle, axis
end

function SnapView:step(goal, dt)
	self.remaining = math.max(0, self.remaining - dt)
	if self.remaining > 0 and self.angle > 1e-5 then
		local t = self.remaining / self.duration
		local weight = t * t * (3 - 2 * t)
		self.frame = CFrame.fromAxisAngle(self.axis, self.angle * weight) * goal
	else
		self.frame = goal
	end
	return self.frame
end

return SnapView
