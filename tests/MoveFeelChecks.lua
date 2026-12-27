-- Run with texlua from the project root. No Roblox instances or clock required.
local Feel = dofile("src/client/MoveFeel.luau")
math.clamp = math.clamp or function(v, lo, hi) return math.max(lo, math.min(hi, v)) end
local mt = {}
local function vec(x,y,z)
	return setmetatable({x=x, y=y, z=z, Magnitude=math.sqrt(x*x+y*y+z*z)}, mt)
end
mt.__index = function(a, key)
	if key=="Unit" then
		local n=a.Magnitude
		assert(n>0)
		return vec(a.x/n,a.y/n,a.z/n)
	end
	if key=="Dot" then return function(v,w) return v.x*w.x+v.y*w.y+v.z*w.z end end
	if key=="Cross" then return function(v,w)
		return vec(v.y*w.z-v.z*w.y,v.z*w.x-v.x*w.z,v.x*w.y-v.y*w.x)
	end end
	error(key)
end
local right,up,zero=vec(1,0,0),vec(0,1,0),vec(0,0,0)
for _,hz in ipairs({30,60,120}) do
	local dt=1/hz
	local feel=Feel.new()
	local b={up=up,grounded=true,low=false,slideTime=0,flight=false,impact=0,dashLock=0,
		rules={DashCooldown=1.25,DashCoast=0.15}}
	local function step(travel,launch,paused,reduced,free,velocity)
		b.vel=velocity or travel
		local event=feel:step(b,travel,right,launch,dt,paused,reduced,not free)
		assert(math.abs(feel.bank)<=3.5 and feel.lens>=0 and feel.lens<=9.001)
		return event
	end
	assert(not step(zero) and feel.lens==0)
	for _=1,hz do assert(not step(vec(0,0,-28))) end
	assert(math.abs(feel.lens-2)<0.001)
	b.dashLock=1.24
	assert(step(vec(44,0,0))=="DASH")
	assert(feel.bank<0 and feel.accent==1)
	b.dashLock=0
	assert(not step(zero))
	b.dashLock=1.23
	assert(not step(vec(44,0,0)), "Replayed dash cue")
	b.low,b.slideTime=true,0.6
	assert(step(vec(40,0,0))=="SLIDE")
	for _=1,math.floor(0.2*hz) do assert(not step(vec(38,0,0))) end
	assert(feel.dip>0.35 and feel.dip<=0.38)
	b.low,b.grounded,b.slideTime,b.dashLock=false,false,0,0
	assert(step(vec(36,0,0),false,false,false,false,vec(36,48,0))=="SLIDE JUMP")
	b.up,b.flight=vec(0,-1,0),true
	assert(step(vec(0,0,40),true)=="SNAP" and feel.bank==0)
	b.flight,b.grounded,b.low,b.slideTime,b.impact=false,true,true,0.59,96
	assert(step(vec(0,0,44))=="REDIRECT")
	assert(not step(vec(44,0,0),false,false,false,true) and feel.bank==0)
	step(vec(40,0,0),false,false,true)
	assert(feel.bank==0 and feel.dip==0 and feel.lens==0 and feel.accent==0)
	assert(not step(zero,true,true))
	b.low,b.slideTime,b.impact=false,0,0
	for _=1,hz do step(zero) end
	assert(feel.bank==0 and feel.lens<0.001 and feel.dip<0.001)
	b.grounded, b.flight = false, true
	assert(step(zero,true)=="SNAP")
	b.grounded, b.flight, b.impact = true, false, 80
	assert(step(zero)=="IMPACT", "Landing without a slide must not claim a redirect")
	assert(Feel.new().accent == 0)
end
print("PASS motion cues, replay suppression, bank bounds, inversion, free aim, reduced motion and pause at 30/60/120 Hz")
