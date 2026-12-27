-- Mounted only by chase.project.json. No client-owned capture or rewards.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Storage = game:GetService("ReplicatedStorage")
assert(Run:IsStudio() and workspace:GetAttribute("GravitasChase"))
local Session = require(script.Parent.TagSession)
local Config = require(Storage.ChaseConfig)
local Geometry = require(script.Parent.TagGeometry)
local World = require(Storage.Shared.Movement.World)

local arena = workspace:WaitForChild("GravitySnapTestArena")
local spawnPad = workspace:WaitForChild("SpawnLocation")
local params = World.params(arena, spawnPad)
local session = Session.new(Config)
local seeker, hider
local lastRequest = {}

local state = Instance.new("Folder")
state.Name = "GravitasChaseState"
state:SetAttribute("Reach", Config.Reach)
state:SetAttribute("Cooldown", Config.Cooldown)
local request = Instance.new("RemoteEvent")
request.Name = "TagRequest"
request.Parent = state

local function assign(player)
	if player == seeker or player == hider then return end
	if not seeker then
		seeker = player
		player:SetAttribute("ChaseRole", "Seeker")
	elseif not hider then
		hider = player
		player:SetAttribute("ChaseRole", "Hider")
	else
		-- This is a two-player test place, not matchmaking or a spectator mode.
		player:Kick("Gravitas chase trial requires exactly two players.")
	end
end

local function readyRoot(player, expectedRole)
	if not player or player.Parent ~= Players then return nil end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or not root:IsDescendantOf(workspace) then return nil end
	if root:GetAttribute("TrialRole") ~= expectedRole or not root:GetAttribute("GravityUp") then return nil end
	return root
end

local function refresh(now)
	local a, b = readyRoot(seeker, "Seeker"), readyRoot(hider, "Hider")
	session:update(a, b, now)
	state:SetAttribute("Epoch", session.epoch)
	state:SetAttribute("Phase", session:phase(now))
	state:SetAttribute("Captures", session.captures)
	state:SetAttribute("Seeker", seeker and seeker.UserId or 0)
	state:SetAttribute("Hider", hider and hider.UserId or 0)
	return a, b
end

Players.PlayerAdded:Connect(assign)
Players.PlayerRemoving:Connect(function(player)
	if player == seeker then seeker = nil end
	if player == hider then hider = nil end
	lastRequest[player] = nil
	refresh(os.clock())
end)
for _, player in ipairs(Players:GetPlayers()) do assign(player) end
refresh(os.clock())
state.Parent = Storage

-- Read live server roots at receipt time. Refresh on the request as well as
-- Heartbeat, so a death/replacement between frames cannot credit an old life.
request.OnServerEvent:Connect(function(player, epoch, ...)
	if player ~= seeker or select("#", ...) ~= 0 then return end
	if type(epoch) ~= "number" or not (epoch >= 0 and epoch < math.huge and epoch % 1 == 0) then return end
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < Config.RequestInterval then return end
	lastRequest[player] = now
	local a, b = refresh(now)
	if not a or not b then return end
	local from, to = a.Position, b.Position
	local result = session:attempt(epoch, now, (to - from).Magnitude, function()
		return Geometry.clear(params, from, to)
	end)
	refresh(now)
	-- A successful outcome is already latched and replicated before feedback.
	-- No rewards, teleports or movement mutations are triggered by capture.
	request:FireClient(player, epoch, result)
end)
Run.Heartbeat:Connect(function() refresh(os.clock()) end)
