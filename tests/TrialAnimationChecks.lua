-- Offline tests of actual animation adapter (Lua 5.3+/texlua with fake rig).
-- Run from repository root; engine track replication/visual quality require Studio.
local Animation = dofile("tests/authority/TrialAnimation.luau")
local select = Animation.select
assert(select("", true, 0, 0, 20) == "")
local previous = ""
for _, speed in ipairs({2.58, 5.16, 7.75, 10.33, 12.92, 15.5, 20, 11.9, 10.1}) do
	previous = select(previous, true, 0, speed, 20)
	assert(previous == "run", "Full input must not start with walk")
end
for _, speed in ipairs({9, 4, 1}) do assert(select("run", true, 0, speed, 0) == "run") end
assert(select("run", true, 0, 0.8, 0) == "")
assert(select("", true, 0, 4, 6) == "walk")
assert(select("run", true, 0, 11, 8) == "run")
assert(select("run", true, 0, 9.9, 8) == "walk")
assert(select("walk", true, 0, 12, 8) == "walk")
assert(select("run", false, 4, 10, 20) == "jump")
assert(select("jump", false, 3, 10, 20) == "fall")

Enum = {AnimationPriority = {Movement = "Movement"}}
math.clamp = math.clamp or function(x, lo, hi) return math.max(lo, math.min(x, hi)) end
local mt = {}
local function vec(x,y,z)
	return setmetatable({x=x,y=y,z=z,Magnitude=math.sqrt(x*x+y*y+z*z),Dot=function(a,b) return a.x*b.x+a.y*b.y+a.z*b.z end}, mt)
end
mt.__sub = function(a,b) return vec(a.x-b.x,a.y-b.y,a.z-b.z) end
mt.__mul = function(a,b) return vec(a.x*b,a.y*b,a.z*b) end
local ids = {walk="w",run="r",jump="j",fall="f",sit="s"}
local clips = {FindFirstChild=function(_,name)
	if ids[name] then return {FindFirstChildOfClass=function() return {AnimationId=ids[name]} end} end
end}
local tracks, loads = {}, 0
local function newTrack()
	local track = {plays=0, stops=0, writes=0, Speed=1, IsPlaying=false, Looped=false, Priority="Core"}
	function track:Play(fade,_,rate) self.plays=self.plays+1; self.IsPlaying=true; self.Speed=rate; self.fade=fade end
	function track:Stop() self.stops=self.stops+1; self.IsPlaying=false end
	function track:AdjustSpeed(rate) self.writes=self.writes+1; self.Speed=rate end
	return track
end
local animator = {GetTrackByAnimationId=function(_,id) return tracks[id] end, LoadAnimation=function(_,clip)
	loads=loads+1; local t=newTrack(); tracks[clip.AnimationId]=t; return t
end}
local humanoid = {FindFirstChildOfClass=function() return animator end}
local root = {Parent={FindFirstChild=function() return clips end},GetAttribute=function(self) return self.state end,SetAttribute=function(self,_,state) self.state=state end}
local function step(speed,wish,grounded,vertical,low)
	Animation.step(root,humanoid,{vel=vec(speed,vertical or 0,0),up=vec(0,1,0),grounded=grounded ~= false,low=low,rules={Speed=20,SprintBonus=8}},vec(wish,0,0))
end
step(2.58,1)
local run=tracks.r
assert(root.state=="run" and loads==1 and not tracks.w and run.plays==1 and run.Looped and run.Priority=="Movement")
assert(run.fade==0.06 and run.Speed==0.875, "Run starts too slowly")
for _,speed in ipairs({5,8,12,14,20,20}) do
	step(speed,1)
	assert(run.Speed==math.max(0.875,math.floor(speed/2+0.5)/8))
end
assert(run.plays==1 and run.stops==0 and run.Speed==1.25 and loads==1)
-- A 60 Hz sprint ramp must not rewrite speed on every simulation step.
local before=run.writes
for tick=1,60 do
	local speed=math.min(28,20+14*tick/60)
	step(speed,1)
	assert(math.abs(run.Speed-speed/16)<=0.06251)
end
assert(run.writes-before==4 and run.Speed==1.75)
for _, speed in ipairs({28, 55}) do
	step(speed,1)
	assert(run.Speed==math.min(speed/16,1.75) and run.plays==1 and run.stops==0 and loads==1)
end
step(20,1)
-- Engine rollback can replace the active track. Resolve live handle, do not use stale one.
tracks.r=newTrack(); tracks.r.IsPlaying=true
step(20,1)
assert(tracks.r.plays==0 and tracks.r.Speed==1.25 and run.plays==1)
-- New live handles with the right cadence need no playback writes.
for _=1,19 do
	tracks.r=newTrack(); tracks.r.IsPlaying=true; tracks.r.Speed=1.25
	step(20,1)
	assert(tracks.r.plays==0 and tracks.r.writes==0)
end
tracks.r=nil; step(20,1); assert(loads==2 and tracks.r.plays==1)
run=tracks.r
-- Resume while braking, then start again after a complete stop.
for i=1,5 do
	step(3,0); assert(run.Speed==0.4)
	step(5,1); assert(run.Speed==0.875 and run.plays==i and run.stops==i-1)
	step(0,0); assert(root.state=="" and run.stops==i)
	step(2.58,1); assert(run.plays==i+1 and run.fade==0.06 and run.Speed==0.875)
end
step(0,0)
step(4,.3); assert(root.state=="walk" and tracks.w.plays==1 and tracks.w.Speed==0.5 and tracks.w.fade==0.12)
step(11,1); assert(root.state=="run" and tracks.w.stops==1)
step(20,1,false,12); assert(root.state=="jump" and tracks.j.IsPlaying)
step(20,1,false,-3); assert(root.state=="fall" and tracks.j.stops==1)
step(15,1); assert(root.state=="run" and tracks.f.stops==1)
step(0,0)
-- Shared walk/run animation asset must not be stopped/restarted at gait change.
ids.walk="r"; step(4,.3); local count=tracks.r.plays; local stops=tracks.r.stops
step(14,1); assert(root.state=="run" and tracks.r.plays==count and tracks.r.stops==stops)
step(0,0); assert(tracks.r.stops==stops+1)
step(28,1)
step(33,1,true,0,true)
assert(root.state=="slide" and tracks.s.IsPlaying and tracks.s.Looped and not tracks.r.IsPlaying)
step(30,1,true,0,true)
assert(tracks.s.plays==1 and tracks.s.Speed==1)
step(30,1,false,46,false)
assert(root.state=="jump" and tracks.j.IsPlaying and not tracks.s.IsPlaying)
step(28,1)
assert(root.state=="run" and tracks.r.IsPlaying and not tracks.j.IsPlaying)
print("PASS trial animation: slide, slide jump, onset, analog gait, hysteresis, speed, transitions, live handle replacement, shared asset")
