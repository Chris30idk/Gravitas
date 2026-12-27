-- texlua tests/DashChecks.lua from repository root. Test the live module
-- with a minimal vector and the trial tuning, including interrupted bursts.
local Dash = dofile("src/shared/Movement/Dash.luau")
local file = assert(io.open("src/shared/Movement/Rules.luau"))
local rules = {}
for key,value in file:read("*a"):gmatch("(%w+) = ([%d.]+)") do rules[key] = tonumber(value) end
file:close()
math.clamp = math.clamp or function(x,lo,hi) return math.max(lo,math.min(x,hi)) end
local mt = {}
local function vec(x,y,z)
	return setmetatable({x=x, y=y, z=z, Magnitude=math.sqrt(x*x+y*y+z*z)},mt)
end
mt.__mul = function(v,k) return vec(v.x*k,v.y*k,v.z*k) end
mt.__add = function(v,w) return vec(v.x+w.x,v.y+w.y,v.z+w.z) end
mt.__sub = function(v,w) return vec(v.x-w.x,v.y-w.y,v.z-w.z) end
mt.__index = function(v,key)
	if key=="Unit" then assert(v.Magnitude>0); return v*(1/v.Magnitude) end
	if key=="Dot" then return function(a,b) return a.x*b.x+a.y*b.y+a.z*b.z end end
	error(key)
end
local zero,x,y,z = vec(0,0,0),vec(1,0,0),vec(0,1,0),vec(0,0,1)
local function near(a,b) assert(math.abs(a-b)<1e-5, tostring(a).." ~= "..tostring(b)) end
local function runner(up)
	local body = {rules=rules, up=up, grounded=true, vel=zero, dashLock=0, jumpTime=0, slideBuffer=0}
	assert(not Dash.active(body) and Dash.start(body,x) and Dash.active(body))
	near(body.vel.x,56)
	return body
end

local function burst(hz,wish)
	local b = runner(y)
	local dt, distance = 1/hz, 0
	for i=1,hz/6 do
		local v = assert(Dash.advance(b,b.vel,wish,dt))
		assert(v.Magnitude<=b.vel.Magnitude+1e-6 and v.x>0)
		if i*dt<=0.05 then near(v.z,0) end
		near(v.y,0)
		distance = distance + v.x*dt
		b.vel, b.dashLock = v, b.dashLock-dt
	end
	assert(not Dash.active(b) and not Dash.advance(b,b.vel,wish,dt))
	assert(not Dash.start(b,x))
	return b.vel,distance
end
for _,hz in ipairs({30,60,120}) do
	local coast,distance = burst(hz,zero)
	near(coast.x,44)
	assert(distance>8 and distance<8.4)
	local corner = burst(hz,z)
	local angle = math.deg(math.atan(corner.z/corner.x))
	assert(angle>25 and angle<27)
	near(corner.Magnitude,44)
	local analog = burst(hz,z*0.5)
	assert(analog.z>0 and analog.z<corner.z)
	local brake = burst(hz,x*(-1))
	assert(brake.x>0 and brake.x<36)
	print(string.format("PASS dash %d Hz: %.2f studs, %.1f deg steer, %.2f brake exit",hz,distance,angle,brake.x))
end

for _,up in ipairs({y,z,y*(-1),z*(-1),vec(0,0.6,0.8)}) do
	local b = runner(up)
	b.vel = b.vel + up*4
	Dash.release(b)
	near(b.vel:Dot(up),4)
	near(b.vel.x,44)
	b.vel = x*31
	Dash.release(b)
	near(b.vel.x,31)
	near(Dash.advance(b,b.vel,zero,1/120).Magnitude,31)
	assert(not Dash.advance(b,zero,x,1/120))
	assert(not Dash.advance(b,x*28,x,1/120))
	b.vel = x*70
	b.grounded = false
	Dash.release(b)
	near(b.vel.x,70)
	b.grounded,b.low = true,true
	Dash.release(b)
	near(b.vel.x,70)
	b.low,b.dashLock = false,0
	Dash.release(b)
	near(b.vel.x,70)
end
print("PASS dash carry, collision loss, unsupported and non-dash velocity")

local b = runner(y)
b.dashLock, b.slideBuffer = 0, 0.08
assert(Dash.start(b,z), "A pending slide should allow a dash")
b.low, b.dashLock = true, 0
assert(not Dash.start(b,x) and not Dash.start(b,x,false))
assert(b.dashLock==0 and b.vel.z==56)
b.jumpTime = 0.1
assert(not Dash.start(b,x,true), "Jump has priority even with clearance")
b.jumpTime = 0
assert(Dash.start(b,x,true) and b.vel.x==56)
print("PASS buffered slide, clearance-gated slide exit and jump priority")
