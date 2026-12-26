-- A fresh Rojo build has no Studio-only instances. Restore the same test
-- chamber for Studio playtests only. Leave an existing arena and spawn alone.
if not game:GetService("RunService"):IsStudio() then return end
if workspace:FindFirstChild("GravitySnapTestArena") then return end

local arena = Instance.new("Model")
arena.Name = "GravitySnapTestArena"
arena.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
local solids = Instance.new("Folder")
solids.Name = "CollisionGeometry"
solids.Parent = arena
local guides = Instance.new("Folder")
guides.Name = "NonCollidingMarkers"
guides.Parent = arena
local V, rgb = Vector3.new, Color3.fromRGB
local blue, teal, amber = rgb(58,94,124), rgb(60,109,111), rgb(162,112,62)
local function part(name, size, position, color, angle, marker)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Anchored = true
	p.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(angle or 0))
	p.Color = color or rgb(112,121,134)
	p.Material = Enum.Material.SmoothPlastic
	if marker then
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		p.Parent = guides
	else
		p:AddTag("GravitySurface")
		p:SetAttribute("GravityTarget", true)
		p.Parent = solids
	end
	return p
end
part("Floor_Y_Positive", V(140,2,140), V(0,-0.75,0), rgb(76,85,101))
part("Ceiling_Y_Negative", V(140,2,140), V(0,71.25,0), rgb(91,97,121))
part("EastWall_X_Negative", V(2,70,144), V(71,35.25,0), blue)
part("WestWall_X_Positive", V(2,70,144), V(-71,35.25,0), teal)
part("NorthWall_Z_Positive", V(140,70,2), V(0,35.25,-71), amber)
part("SouthWall_Z_Negative", V(140,70,2), V(0,35.25,71), rgb(102,83,126))
part("Step_1", V(22,3,18), V(-23,9,-23))
part("Step_2", V(18,3,18), V(-43,20,-23))
part("Step_3", V(16,3,18), V(-43,34,-43))
part("Precision_Island_A", V(12,3,12), V(28,17,-25))
part("Precision_Island_B", V(9,3,9), V(43,30,-10))
part("Precision_Island_C", V(12,3,12), V(23,44,5))
part("Ceiling_Approach", V(22,3,18), V(-18,55,22))
part("Freestanding_Slab", V(4,24,24), V(0,12,40), teal)
part("Low_Block", V(18,8,12), V(33,4.25,37), blue)
part("High_Crossbar", V(36,4,12), V(-27,49,-7))
part("Inclined_Test_Surface", V(20,3,17), V(43,12,27), amber, 25)
for i = -6, 6 do
	if i == 0 then continue end
	local grid = rgb(103,114,128)
	part("FloorGrid", V(0.2,0.035,138), V(i*10,0.3,0), grid, 0, true)
	part("FloorGrid", V(138,0.035,0.2), V(0,0.3,i*10), grid, 0, true)
end
for _, x in {-45,45} do
	for _, z in {-45,45} do
		local panel = part("Panel", V(12,0.15,12), V(x,70.12,z), rgb(245,218,174), 0, true)
		panel.Material = Enum.Material.Neon
		local down = Instance.new("SurfaceLight")
		down.Face, down.Range, down.Angle, down.Brightness = Enum.NormalId.Bottom, 60, 135, 1.45
		down.Parent = panel
		local source = part("Fill", V(1,1,1), V(x,20,z), blue, 0, true)
		source.Transparency = 1
		local fill = Instance.new("PointLight")
		fill.Range, fill.Brightness, fill.Color = 60, 2.7, rgb(219,231,255)
		fill.Parent = source
	end
end
if not workspace:FindFirstChild("SpawnLocation") then
	local pad = Instance.new("SpawnLocation")
	pad.Anchored, pad.Neutral = true, true
	pad.Size, pad.Position = V(12,1,12), V(0,0.5,0)
	pad.Parent = workspace
end
arena.Parent = workspace
