-- Gravity-relative trial stance. All mutable state lives on the motion snapshot.
local Dash = require(script.Parent.Dash)

local Slide = {}

function Slide.restoreHeight(body, low)
	body.low = low
	body.height = low and body.rules.SlideHeight or body.standHeight
end

function Slide.request(body)
	local rules = body.rules
	if rules.SlideDuration > 0 and not body.low and (body.flight or body.slideLock <= rules.SlideBuffer) then
		body.slideBuffer = rules.SlideBuffer
	end
end

-- The compact capsule ends at the root sphere. Sweep the full space its
-- upper sphere needs before expanding, including the standing head offset.
function Slide.canStand(body, world)
	if not body.low then return true end
	local rise = body.standHeight - body.height + body.rules.HeadOffset + body.rules.Skin
	return not world.sweep(body.params, body.pos, body.rules.Radius, body.up * rise)
end

function Slide.standingOrigin(body)
	if not body.low then return body.pos end
	return body.pos + body.up * (body.standHeight - body.height)
end

function Slide.stand(body)
	body.pos = Slide.standingOrigin(body)
	Slide.restoreHeight(body, false)
	body.slideTime = 0
end

-- Only a buffered slide on first Snap contact can redirect closing speed.
-- Take the best available speed once. A hard landing never stacks with boost.
function Slide.enter(body, incoming, wish)
	local rules = body.rules
	if not body.grounded or body.low or body.slideBuffer <= 0 or body.jumpTime > 0 then
		return false
	end
	local up = body.up
	local tangent = body.vel - up * body.vel:Dot(up)
	local speed = tangent.Magnitude
	-- Apply the burst ceiling to ground entry only when committing the slide.
	if not incoming and Dash.active(body) then speed = math.min(speed, rules.DashCarry) end
	local redirect = math.min((incoming or 0) * rules.SlideRedirect, rules.SlideCarryCap)
	-- A fresh, timed Snap catch can use impact energy during slide recovery.
	-- It never grants another ground push while the ordinary slide is locked.
	local locked = body.slideLock > 0
	if locked and not (body.flight and redirect >= rules.SlideEntry) then return false end
	local heading = tangent
	local entry = speed
	if speed >= rules.SlideEntry then
		if not locked then entry = speed + math.clamp(rules.SlideCap - speed, 0, rules.SlideBoost) end
	elseif redirect >= rules.SlideEntry and wish then
		-- Head-on Snap. Require steering input to choose the exit direction.
		heading = wish - up * wish:Dot(up)
		if heading.Magnitude < 0.05 then return false end
	else
		return false
	end
	body.vel = heading.Unit * math.max(entry, redirect) + up * body.vel:Dot(up)
	body.slideBuffer = 0
	body.slideTime, body.slideLock = rules.SlideDuration, rules.SlideLock
	body.pos = body.pos - up * (body.standHeight - rules.SlideHeight)
	Slide.restoreHeight(body, true)
	return true
end

function Slide.prepare(body, dt, world)
	local rules = body.rules
	body.slideLock = math.max(0, body.slideLock - dt)
	if body.slideLock < 1e-6 then body.slideLock = 0 end
	if body.jumpTime > 0 then body.slideBuffer = 0 end
	if body.low then
		body.slideTime = math.max(0, body.slideTime - dt)
		local tangent = body.vel - body.up * body.vel:Dot(body.up)
		if not body.grounded or tangent.Magnitude < rules.SlideExit then body.slideTime = 0 end
		if (body.slideTime <= 0 or body.jumpTime > 0) and Slide.canStand(body, world) then
			Slide.stand(body)
		end
	elseif body.slideBuffer > 0 and not Slide.enter(body) then
		body.slideBuffer = math.max(0, body.slideBuffer - dt)
	end
end

function Slide.advance(body, lateral, wish, dt)
	local rules = body.rules
	if body.slideTime <= 0 then
		-- Stuck under cover after the timed slide. Allow a slow exit.
		local delta = wish * rules.CrawlSpeed - lateral
		local step = rules.StopBrake * dt
		if delta.Magnitude <= step then return wish * rules.CrawlSpeed end
		return lateral + delta.Unit * step
	end
	-- Carve toward input, easing off inside the last 30 degrees. Straight
	-- back has no side component, so it brakes instead of flipping direction.
	local speed = lateral.Magnitude
	local direction = lateral.Unit
	local side = direction:Cross(body.up)
	local strength = math.min(1, wish.Magnitude)
	local steer = math.clamp(2 * side:Dot(wish), -strength, strength)
	-- Faster entries take a wider line. Gentle corrections cost less than
	-- hard cuts, and releasing the stick preserves the new heading.
	local rate = rules.SlideSteer * math.min(1, rules.SlideCap / speed)
	local drag = rules.SlideDrag * (1 + steer * steer)
	if speed > rules.SlideCarryCap + 1e-4 then drag = math.max(drag, rules.LandingBrake) end
	drag = drag + math.max(0, -direction:Dot(wish)) * rules.StopBrake
	local heading = (direction + side * (steer * rate * dt)).Unit
	return heading * math.max(0, speed - drag * dt)
end

return Slide
