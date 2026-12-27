-- Offline using texlua from repo root. Extract actual numeric tuning so these
-- tests exercise the same acceleration values and function as the trial.
local advance = dofile("src/shared/Movement/GroundRun.luau")
local file = assert(io.open("src/shared/Movement/Rules.luau"))
local source = file:read("*a")
file:close()
local rules = {}
for k, v in source:gmatch("(%w+) = ([%d.]+)") do rules[k] = tonumber(v) end
rules.Speed = tonumber(source:match("local hider = competitive%((%d+)"))
assert(rules.Speed == 20 and rules.SprintBonus == 8)
math.clamp = math.clamp or function(v, lo, hi) return math.max(lo, math.min(hi, v)) end

local mt = {}
local function vec(x,y,z)
	return setmetatable({x=x,y=y,z=z,Magnitude=math.sqrt(x*x+y*y+z*z)},mt)
end
mt.__mul = function(v,k) return vec(v.x*k,v.y*k,v.z*k) end
mt.__add = function(a,b) return vec(a.x+b.x,a.y+b.y,a.z+b.z) end
mt.__sub = function(a,b) return vec(a.x-b.x,a.y-b.y,a.z-b.z) end
mt.__index = function(v, key)
	if key=="Unit" then assert(v.Magnitude>0); return v*(1/v.Magnitude) end
	if key=="Dot" then return function(a,b) return a.x*b.x+a.y*b.y+a.z*b.z end end
	if key=="Cross" then return function(a,b)
		return vec(a.y*b.z-a.z*b.y, a.z*b.x-a.x*b.z, a.x*b.y-a.y*b.x)
	end end
	error(key)
end
local zero,x,y,z = vec(0,0,0),vec(1,0,0),vec(0,1,0),vec(0,0,1)
local function near(a,b) assert(math.abs(a-b)<1e-6, tostring(a).." ~= "..tostring(b)) end
local function run(initial,input,seconds,hz,sprint)
	local v=initial
	for _=1,math.floor(hz*seconds+0.5) do
		local slices=math.ceil(120/hz)
		for _=1,slices do v=advance(v,input,1/(hz*slices),rules,sprint) end
	end
	return v
end
for _, hz in ipairs({30,60,120}) do
	for _, axis in ipairs({x,y,z,x*(-1),y*(-1),z*(-1),vec(0.6,0.8,0)}) do
		local base = run(zero,axis,1,hz,false)
		near(base:Dot(axis),20)
		local v = run(base,axis,1,hz,true)
		local released = advance(v,axis,1/120,rules,false)
		assert(released.Magnitude>20 and released.Magnitude<28)
		near(run(released,axis,0.2,hz,false):Dot(axis),20)
		near(run(v,axis,0.2,hz):Dot(axis),20)
		near(v:Dot(axis),28)
		near(run(zero,axis*0.5,1,hz,true).Magnitude,10)
		near(run(zero,axis*0.85,1,hz,true).Magnitude,17)
		near(run(v,zero,0.2,hz).Magnitude,0)
		assert(run(v,axis*(-1),0.17,hz):Dot(axis)<0)
	end
end
local v, fullTime, stopDistance = zero,nil,0
for i=1,120 do
	local nextV = advance(v,x,1/120,rules,true)
	assert(nextV.x>=v.x and nextV.x<=28)
	if nextV.x>=27.999 and not fullTime then fullTime=i/120 end
	if i==12 then near(nextV.x,15.5) end
	if i==24 then assert(nextV.x>20 and nextV.x<22) end
	v=nextV
end
assert(fullTime>0.68 and fullTime<0.72)
for i=1,24 do v=advance(v,zero,1/120,rules); stopDistance=stopDistance+v.x/120 end
assert(stopDistance>1.9 and stopDistance<2.3)
local gentle = run(x*28,vec(math.cos(0.1),math.sin(0.1),0),0.1,60,true)
local sharp = run(x*28,y,0.1,60,true)
assert(gentle.Magnitude>27 and sharp.Magnitude<22 and sharp.y>0)
near(advance(x*55,zero,1/120,rules).x,55-rules.LandingBrake/120)
near(advance(zero,x*12,1/120,rules).x,rules.GroundAcceleration/120)
local snapshot=run(zero,z,0.4,60,true)
local replay=run(snapshot,z,0.2,60,true)
near((replay-run(zero,z,0.6,60,true)).Magnitude,0)
-- A wall can zero actual velocity for any number of ticks. No banked sprint.
for _=1,120 do near(advance(zero,x,1/120,rules,true).x,155/120) end
for i=1,5000 do
	local angle=i*0.03
	local wish=vec(math.cos(angle),math.sin(angle),0)*(i%7==0 and 0.4 or 1)
	v=advance(v,wish,1/120,rules,i%5~=0)
	assert(v.Magnitude<=28.00001)
end
print(string.format("PASS ground running: %.3fs to full sprint, %.2f studs to stop; gentle/sharp %.2f/%.2f",fullTime,stopDistance,gentle.Magnitude,sharp.Magnitude))

local turnFacing = dofile("tests/authority/TurnFacing.luau")
math.atan2 = math.atan2 or math.atan
for _,up in ipairs({y,y*(-1),x,z,vec(0.6,0.8,0)}) do
	local forward = (up==z and y or z*(-1))
	local right = forward:Cross(up)
	for _,hz in ipairs({30,60,120}) do
		for _,target in ipairs({(forward+right).Unit,(forward-right).Unit,right,forward*(-1)}) do
			local current=forward
			for i=1,hz do
				local nextFacing=turnFacing(current,target,up,1/hz)
				near(nextFacing.Magnitude,1)
				near(nextFacing:Dot(up),0)
				assert(nextFacing:Dot(current)>=math.cos(math.rad(1080)/hz)-1e-6)
				assert(nextFacing:Dot(target)>=current:Dot(target)-1e-6)
				if i==1 then assert(nextFacing:Dot(target)<0.999 and nextFacing:Dot(current)<0.999) end
				if i==hz/2 then near((nextFacing-target).Magnitude,0) end
				current=nextFacing
			end
			local back=turnFacing(current,forward,up,1/hz)
			assert(back:Dot(forward)<0.999 and back:Dot(current)<0.999)
		end
	end
end
print("PASS gravity-relative facing: diagonals, release, strafes and reversals at 30/60/120 Hz")

-- Slide module, using the same vector helpers and tuning read above.
local Dash = dofile("src/shared/Movement/Dash.luau")
local Slide = assert(loadfile("src/shared/Movement/Slide.luau", "t", setmetatable({
	script = {Parent = {Dash = Dash}},
	require = function(module) return module end,
}, {__index = _G})))()
local blocked = false
local world = {sweep=function(_,origin,radius,delta)
	near(radius,rules.Radius)
	near(delta.Magnitude, 3-rules.SlideHeight+rules.HeadOffset+rules.Skin)
	if blocked then return {} end
end}
local function runner(up,forward,speed)
	return {rules=rules,standHeight=3,height=3,up=up,grounded=true,pos=up*3,
		vel=forward*speed,dashLock=0,jumpTime=0,slideTime=0,slideLock=0,slideBuffer=0,low=false}
end
-- Hold a 90-degree exit heading. Measure at the solver's 1/120 s substep.
for _,up in ipairs({x,y,z,x*(-1),y*(-1),z*(-1),vec(0.6,0.8,0)}) do
	local forward=math.abs(up:Dot(z))<0.9 and z or x
	local side=forward:Cross(up)
	local body=runner(up,forward,37)
	body.slideTime=rules.SlideDuration
	local function carve(speed,wish,ticks)
		local v=forward*speed
		for _=1,ticks do
			local nextV=Slide.advance(body,v,wish,1/120)
			near(nextV:Dot(up),0)
			assert(nextV.Magnitude<v.Magnitude)
			assert(nextV.Unit:Dot(v.Unit)>=math.cos(rules.SlideSteer/120)-1e-6)
			v=nextV
		end
		return v
	end
	local corner=carve(37,side,48)
	assert(corner.Unit:Dot(side)>math.cos(math.rad(10)) and corner:Dot(forward)>=0)
	assert(corner.Magnitude>25 and corner.Magnitude<carve(37,(forward+side).Unit,48).Magnitude)
	near(carve(37,side*(-1),48):Dot(side),-corner:Dot(side))
	local full=carve(37,side,24)
	assert(carve(37,side*0.5,24).Unit:Dot(side)<full.Unit:Dot(side))
	assert(carve(44,side,24).Unit:Dot(side)<full.Unit:Dot(side))
	near(Slide.advance(body,corner,zero,1/120).Unit:Dot(corner.Unit),1)
	local brake=carve(37,forward*(-1),18)
	assert(brake:Dot(forward)>0 and brake.Magnitude<rules.SlideExit)
	near(brake:Dot(side),0)
end
print("PASS slide carving, steering cost, analog input, fast entries, release and braking")
for _,up in ipairs({y,y*(-1),x,z,vec(0.6,0.8,0)}) do
	local forward=up==z and y or z
	local b=runner(up,forward,28)
	b.grounded=false
	Slide.request(b)
	Slide.prepare(b,0.08,world)
	assert(not b.low and b.slideBuffer>0)
	b.grounded=true
	Slide.prepare(b,1/120,world)
	assert(b.low and b.slideTime>0 and b.slideBuffer==0)
	near(b.pos:Dot(up),rules.SlideHeight)
	near(b.vel.Magnitude,37)
	local turned=Slide.advance(b,b.vel,forward:Cross(up),1/60)
	assert(turned.Magnitude<37 and turned:Dot(forward)>36)
	near(turned:Dot(up),0)
	blocked=true
	b.jumpTime=0.1
	Slide.prepare(b,0.01,world)
	assert(b.low and not Slide.canStand(b,world))
	b.jumpTime=0
	Slide.prepare(b,0.61,world)
	assert(b.low and b.slideTime==0)
	near(Slide.advance(b,zero,forward,0.1).Magnitude,rules.CrawlSpeed)
	blocked=false
	Slide.prepare(b,1/120,world)
	assert(not b.low and b.slideLock>0)
	near(b.pos:Dot(up),3)
	Slide.request(b)
	assert(b.slideBuffer==0)
end
for _,speed in ipairs({0,17,18,28,32,55}) do
	local b=runner(y,x,speed)
	Slide.request(b)
	Slide.prepare(b,1/120,world)
	assert(b.low==(speed>=18))
	near(b.vel.Magnitude,speed<18 and speed or math.max(speed,math.min(speed+9,37)))
end
local b=runner(y,x,28)
b.grounded=false
Slide.request(b)
for _=1,20 do Slide.prepare(b,1/120,world) end
b.grounded=true
Slide.prepare(b,1/120,world)
assert(not b.low and b.slideBuffer==0)
Slide.request(b)
b.jumpTime=0.14
Slide.prepare(b,1/120,world)
assert(not b.low and b.slideBuffer==0)
-- A slide should save distance against sprint and carry a dash through a jump.
local function coast(speed)
	local b=runner(y,x,speed)
	Slide.request(b)
	local distance=0
	for i=1,72 do
		Slide.prepare(b,1/120,world)
		assert(b.low)
		b.vel=Slide.advance(b,b.vel,x,1/120)
		distance=distance+b.vel.x/120
	end
	return distance,b.vel.x
end
local distance,exit=coast(28)
assert(distance>28*0.6+2.5 and exit>=28)
local fastDistance,fastExit=coast(44)
assert(fastDistance>distance+4 and fastExit>35 and fastExit<44)
for _,case in ipairs({
	-- speed, incoming, input, expected exit along x
	{0,100,x,44}, {0,60,x,30}, {0,32,x,0}, {0,100,zero,0},
	{0,100,y,0}, {28,60,z,37}, {28,80,z,40}, {55,100,z,55},
}) do
	local b=runner(y,x,case[1])
	Slide.request(b)
	assert(Slide.enter(b,case[2],case[3])==(case[4]>0))
	near(b.vel.x,case[4])
	near(b.vel.y,0)
	near(b.vel.z,0)
	assert(not Slide.enter(b,case[2],case[3]))
end
print("PASS slide range, dash carry and bounded landing redirects")
print("PASS slide entry, early/expired buffers, steering, lockout, momentum, blocked clearance and jump priority")

-- Buffered C preserves the dash burst until the ground lock expires.
local buffered=runner(y,x,28)
buffered.slideLock=0.09
Slide.request(buffered)
assert(buffered.slideBuffer>0 and Dash.start(buffered,x))
local dt=1/120
for _=1,10 do
	local before=buffered.vel.Magnitude
	Slide.prepare(buffered,dt,world)
	assert(not buffered.low and buffered.slideBuffer>0 and before>rules.DashCarry)
	near(buffered.vel.Magnitude,before)
	buffered.vel=assert(Dash.advance(buffered,buffered.vel,x,dt))
	buffered.dashLock=buffered.dashLock-dt
end
Slide.prepare(buffered,dt,world)
assert(buffered.low and buffered.slideLock>1 and buffered.slideBuffer==0)
near(buffered.vel.Magnitude,rules.DashCarry)

-- An ordinary fall cannot refresh the slide lock. Snap must be fast enough.
local blockedLanding=runner(y,x,0)
blockedLanding.grounded=false
blockedLanding.slideLock=0.7
Slide.request(blockedLanding)
assert(blockedLanding.slideBuffer==0)
blockedLanding.flight=true
Slide.request(blockedLanding)
blockedLanding.grounded=true
assert(not Slide.enter(blockedLanding,30,x) and not blockedLanding.low)
assert(Slide.enter(blockedLanding,80,x) and blockedLanding.low)
near(blockedLanding.vel.x,40)
print("PASS late slide buffer and Snap-only recovery catch")

local dash = Dash.start
assert(rules.DashSpeed==56 and rules.DashCooldown==1.25)
for _,up in ipairs({x,y,z,x*(-1),y*(-1),z*(-1),vec(0.6,0.8,0)}) do
	local forward = math.abs(up:Dot(z))<0.9 and z or x
	local b = runner(up,forward,28)
	for _,bad in ipairs({zero,up,forward*2,vec(0/0,0,0),vec(math.huge,0,0)}) do
		assert(not dash(b,bad) and b.dashLock==0)
		near(b.vel:Dot(forward),28)
	end
	for key,value in pairs({low=true,grounded=false,jumpTime=0.1}) do
		local old = b[key]
		b[key]=value
		assert(not dash(b,forward) and b.dashLock==0)
		b[key]=old
	end
	local diagonal = (forward+forward:Cross(up)).Unit
	assert(dash(b,(diagonal+up).Unit))
	near(b.vel:Dot(up),0)
	near(b.vel:Dot(diagonal),56)
	assert(b.dashLock==1.25 and not dash(b,forward))
	near(run(b.vel,diagonal,0.6,60,true).Magnitude,28)
end
print("PASS dash heading, projection, cooldown, invalid vectors, action conflicts and sprint recovery")
