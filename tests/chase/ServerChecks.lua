-- Offline integration test of the actual server entry, using small fake Roblox
-- services. It verifies server handler logic, not replication or engine raycasts.
-- Run from repository root: texlua tests/chase/ServerChecks.lua
local nativeRequire, nativeClock = require, os.clock
local now = 100
os.clock = function() return now end
local function event()
	local e = {listeners = {}}
	function e:Connect(f) table.insert(self.listeners, f) end
	function e:fire(...) for _, f in ipairs(self.listeners) do f(...) end end
	return e
end
local function instance()
	local x = {attributes = {}}
	function x:SetAttribute(k, v) self.attributes[k] = v end
	function x:GetAttribute(k) return self.attributes[k] end
	return x
end
local state, request
Instance = {new = function(class)
	local x = instance()
	if class == "Folder" then state = x
	elseif class == "RemoteEvent" then
		request = x; x.OnServerEvent = event(); x.replies = {}
		function x:FireClient(p, epoch, result) table.insert(self.replies, {p, epoch, result}) end
	else error(class) end
	return x
end}
local function vec(x, y, z)
	return setmetatable({X=x,Y=y,Z=z,Magnitude=math.sqrt(x*x+y*y+z*z)}, {
		__sub = function(a,b) return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end,
	})
end
local players = {PlayerAdded=event(), PlayerRemoving=event(), list={}}
function players:GetPlayers() return self.list end
local function makePlayer(id, x)
	local p = instance(); p.UserId = id; p.Parent = players
	function p:Kick() self.kicked = true end
	local r = instance(); r.Position = vec(x, 4, 0)
	function r:IsDescendantOf() return true end
	local hum = {Health=100}
	local char = {root=r, humanoid=hum}
	function char:FindFirstChild() return self.root end
	function char:FindFirstChildOfClass() return self.humanoid end
	p.Character = char
	return p
end
local function join(p)
	table.insert(players.list,p); players.PlayerAdded:fire(p)
end
local function ready(p)
	p.Character.root:SetAttribute("TrialRole",p:GetAttribute("ChaseRole"))
	p.Character.root:SetAttribute("GravityUp",true)
end
local Run = {Heartbeat=event(),IsStudio=function() return true end}
local world = {params=function() return {} end}
local occluded, rays = false, 0
function world.ray(_, origin, delta)
	assert(origin and delta); rays = rays + 1
	return occluded and {} or nil
end
local config = {Reach=5,Cooldown=0.6,SpawnProtection=1,RequestInterval=0.1,SpawnOffset=12}
local storage = {Shared={Movement={World="World"}},ChaseConfig="Config"}
workspace = instance(); workspace:SetAttribute("GravitasChase",true)
function workspace:WaitForChild(name) return {Name=name} end
game = {ReplicatedStorage=storage}
function game:GetService(name) return ({Players=players,RunService=Run,ReplicatedStorage=storage})[name] end
script = {Parent={TagSession="Session",TagGeometry="Geometry"}}
require = function(mod)
	if mod == "Session" then return dofile("tests/chase/TagSession.luau") end
	if mod == "Geometry" then return dofile("tests/chase/TagGeometry.luau") end
	if mod == "Config" then return config end
	if mod == "World" then return world end
	error(tostring(mod))
end
local a,b,c = makePlayer(1,-12),makePlayer(2,12),makePlayer(3,0)
players.list = {a,b}
dofile("tests/chase/StartChase.server.luau")
assert(a:GetAttribute("ChaseRole")=="Seeker" and b:GetAttribute("ChaseRole")=="Hider")
assert(state:GetAttribute("Phase")=="Waiting")
join(c); assert(c.kicked)
ready(a); ready(b); Run.Heartbeat:fire()
assert(state:GetAttribute("Phase")=="Protected")
local epoch = state:GetAttribute("Epoch")
local function advance(dt) now=now+dt; Run.Heartbeat:fire() end
local function send(player, ...)
	local n = #request.replies
	request.OnServerEvent:fire(player,...)
	return #request.replies > n and request.replies[#request.replies][3] or nil
end
assert(send(a,epoch)=="Inactive")
advance(1.1); assert(state:GetAttribute("Phase")=="Active")
assert(send(a,epoch)=="TooFar")
assert(rays==0)
b.Character.root.Position=vec(-8,4,0)
assert(send(a,epoch)==nil) -- rate limit even before cooldown check
advance(0.15); assert(send(a,epoch)=="Cooldown")
advance(0.65)
assert(send(b,epoch)==nil and send(c,epoch)==nil) -- role/membership
assert(send(a,epoch,{position=vec(0,0,0)})==nil) -- extra spoofed payload
assert(send(a,0/0)==nil and send(a,math.huge)==nil and send(a,"1")==nil)
assert(send(a,epoch-1)=="Stale")
advance(0.11); occluded=true
assert(send(a,epoch)=="Blocked" and rays==1)
advance(0.61); occluded=false
assert(send(a,epoch)=="Tagged" and rays==2)
assert(state:GetAttribute("Phase")=="Captured" and state:GetAttribute("Captures")==1)
advance(1); assert(send(a,epoch)=="Inactive" and state:GetAttribute("Captures")==1)
-- Death before Heartbeat: receipt refresh must invalidate the old epoch.
b.Character.humanoid.Health=0
now=now+0.11 -- deliberately no Heartbeat
assert(send(a,epoch)==nil and state:GetAttribute("Phase")=="Waiting")
local replacement = makePlayer(2,-8).Character
b.Character=replacement; ready(b)
now=now+0.11 -- deliberately no Heartbeat
assert(send(a,epoch)=="Stale") -- new root detected in request handler
assert(state:GetAttribute("Phase")=="Protected")
advance(1.1); assert(send(a,state:GetAttribute("Epoch"))=="Tagged")
assert(state:GetAttribute("Captures")==2)
-- Departure opens only the vacated role. Existing opponent remains Hider.
players.PlayerRemoving:fire(a); a.Parent=nil
assert(state:GetAttribute("Phase")=="Waiting")
local d=makePlayer(4,-12); join(d); ready(d)
assert(d:GetAttribute("ChaseRole")=="Seeker" and b:GetAttribute("ChaseRole")=="Hider")
advance(1.1); advance(1.1)
assert(send(a,state:GetAttribute("Epoch"))==nil)
assert(send(d,state:GetAttribute("Epoch"))=="Tagged")
assert(state:GetAttribute("Captures")==3)
require,os.clock=nativeRequire,nativeClock
print("PASS StartChase: role assignment, request validation/rate, server geometry callback, protected/active/captured, life/leave handling")
