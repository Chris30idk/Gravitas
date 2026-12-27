-- Gravity-relative trial stance. All mutable state lives on the motion snapshot.
local Slide = {}

function Slide.restoreHeight(body, low)
	body.low = low
	body.height = low and body.rules.SlideHeight or body.standHeight
end

function Slide.request(body)
	local rules = body.rules
	if rules.SlideDuration > 0 and not body.low and body.slideLock <= 0 then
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

function Slide.prepare(body, dt, world)
	local rules = body.rules
	body.slideLock = math.max(0, body.slideLock - dt)
	if body.jumpTime > 0 then body.slideBuffer = 0 end
	if body.low then
		body.slideTime = math.max(0, body.slideTime - dt)
		local tangent = body.vel - body.up * body.vel:Dot(body.up)
		if not body.grounded or tangent.Magnitude < rules.SlideExit then body.slideTime = 0 end
		if (body.slideTime <= 0 or body.jumpTime > 0) and Slide.canStand(body, world) then
			Slide.stand(body)
		end
	elseif body.slideBuffer > 0 then
		local tangent = body.vel - body.up * body.vel:Dot(body.up)
		local speed = tangent.Magnitude
		if body.grounded and body.slideLock <= 0 and speed >= rules.SlideEntry then
			body.slideBuffer = 0
			body.slideTime, body.slideLock = rules.SlideDuration, rules.SlideLock
			body.pos = body.pos - body.up * (body.standHeight - rules.SlideHeight)
			Slide.restoreHeight(body, true)
			-- Never stack the entry impulse above the cap or erase snap carry.
			local bonus = math.clamp(rules.SlideCap - speed, 0, rules.SlideBoost)
			body.vel = body.vel + tangent.Unit * bonus
		else
			body.slideBuffer = math.max(0, body.slideBuffer - dt)
		end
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
	local direction = lateral.Unit
	local along = direction:Dot(wish)
	local steer = wish - direction * along
	local drag = rules.SlideDrag + math.max(0, -along) * rules.StopBrake
	if lateral.Magnitude > rules.SlideCap then drag = math.max(drag, rules.LandingBrake) end
	local speed = math.max(0, lateral.Magnitude - drag * dt)
	return (direction + steer * (rules.SlideSteer * dt)).Unit * speed
end

return Slide
