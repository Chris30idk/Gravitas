-- Chase-only UI/input. The movement camera and input bindings remain independent.
local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local Input = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer
local state = Storage:WaitForChild("GravitasChaseState")
local request = state:WaitForChild("TagRequest")
local gui = Instance.new("ScreenGui")
gui.Name = "ChaseHUD"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")
local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 10)
label.Size = UDim2.new(0, 360, 0, 66)
label.BackgroundColor3 = Color3.fromRGB(22, 32, 42)
label.BackgroundTransparency = 0.15
label.TextColor3 = Color3.new(1, 1, 1)
label.TextSize = 16
label.Font = Enum.Font.GothamMedium
label.TextWrapped = true
label.Parent = gui

local messages = {TooFar = "Out of reach", Blocked = "Blocked by geometry", Cooldown = "Recharging", Stale = "New chase started", Inactive = "Chase not active", Tagged = "Tag confirmed"}
local feedback, feedbackUntil = "", 0
local focused = true
local function render()
	local role = player:GetAttribute("ChaseRole")
	local phase = state:GetAttribute("Phase")
	local title = role or "Waiting for role"
	local detail = "Waiting for two ready players"
	if phase == "Protected" then detail = "Spawn protection"
	elseif phase == "Active" then
		detail = if role == "Seeker" then string.format("E · Tag within %g studs", state:GetAttribute("Reach")) else "Evade the seeker"
	elseif phase == "Captured" then
		detail = if role == "Seeker" then "Capture confirmed · Reset character to retry" else "Captured · Reset character to retry"
	end
	if phase == "Active" and os.clock() < feedbackUntil then detail = feedback end
	label.Text = title:upper() .. "  |  Captures: " .. tostring(state:GetAttribute("Captures") or 0) .. "\n" .. detail
end
local function show(message)
	feedback, feedbackUntil = message, os.clock() + 0.9
	render()
	task.delay(0.95, render)
end
state.AttributeChanged:Connect(render)
state:GetAttributeChangedSignal("Epoch"):Connect(function()
	feedbackUntil = 0
	render()
end)
player:GetAttributeChangedSignal("ChaseRole"):Connect(render)
Input.WindowFocusReleased:Connect(function() focused = false end)
Input.WindowFocused:Connect(function() focused = true end)
local nextPress = 0
Input.InputBegan:Connect(function(input, processed)
	if processed or not focused or GuiService.MenuIsOpen or Input:GetFocusedTextBox() then return end
	if input.KeyCode ~= Enum.KeyCode.E or player:GetAttribute("ChaseRole") ~= "Seeker" or state:GetAttribute("Phase") ~= "Active" then return end
	if os.clock() < nextPress then return end
	nextPress = os.clock() + state:GetAttribute("Cooldown")
	show("Tag attempt…")
	request:FireServer(state:GetAttribute("Epoch"))
end)
request.OnClientEvent:Connect(function(epoch, result)
	if state:GetAttribute("Epoch") == epoch and messages[result] then show(messages[result]) end
end)
render()
