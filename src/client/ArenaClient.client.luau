local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local ArenaView = require(script.Parent.ArenaView)
local remote = ReplicatedStorage:WaitForChild("ArenaRemote")
local view = ArenaView.new(Players.LocalPlayer:WaitForChild("PlayerGui"), UserInputService.TouchEnabled)

for _, item in ipairs({ Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.PlayerList }) do
	pcall(function()
		StarterGui:SetCoreGuiEnabled(item, false)
	end)
end

local touchInput
local touchMove = Vector2.zero
local lastSent = Vector2.zero
local previousSend = 0

local function playMode()
	return view.mode == "grow" or view.mode == "boss" or view.mode == "consume"
end

local function resetTouch()
	touchInput = nil
	touchMove = Vector2.zero
	if view.stick then
		view.thumb.Position = UDim2.fromOffset(50, 50)
	end
end

local function updateStick(input)
	local position = Vector2.new(input.Position.X, input.Position.Y)
	local center = view.stick.AbsolutePosition + view.stick.AbsoluteSize / 2
	local offset = (position - center) / 38
	touchMove = offset.Magnitude > 1 and offset.Unit or offset
	view.thumb.Position = UDim2.fromOffset(50 + touchMove.X * 33, 50 + touchMove.Y * 33)
end

local function movement()
	if not playMode() or UserInputService:GetFocusedTextBox() then
		return Vector2.zero
	end
	local function held(key, alternate)
		return (UserInputService:IsKeyDown(key) or UserInputService:IsKeyDown(alternate)) and 1 or 0
	end
	local direction = touchMove + Vector2.new(
		held(Enum.KeyCode.D, Enum.KeyCode.Right) - held(Enum.KeyCode.A, Enum.KeyCode.Left),
		held(Enum.KeyCode.S, Enum.KeyCode.Down) - held(Enum.KeyCode.W, Enum.KeyCode.Up)
	)
	return direction.Magnitude > 1 and direction.Unit or direction
end

local function sendMove(direction, now)
	remote:FireServer("move", direction)
	lastSent = direction
	previousSend = now
end

local function action(name)
	if playMode() then
		local direction = movement()
		if (direction - lastSent).Magnitude > 0.05 then
			sendMove(direction, os.clock())
		end
		remote:FireServer(name)
	end
end

view.start.Activated:Connect(function()
	remote:FireServer("start")
end)
for index, option in ipairs(view.skillButtons) do
	option.Activated:Connect(function()
		remote:FireServer("skill", index)
	end)
end

if view.stick then
	view.stick.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and not touchInput then
			touchInput = input
			updateStick(input)
		end
	end)
	view.touchGrab.Activated:Connect(function()
		action("grab")
	end)
	view.touchDodge.Activated:Connect(function()
		action("dodge")
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input == touchInput then
			updateStick(input)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == touchInput then
			resetTouch()
		end
	end)
end

local numberKeys = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3 }
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or UserInputService:GetFocusedTextBox() then
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.F or input.UserInputType == Enum.UserInputType.MouseButton1 then
		action("grab")
	elseif key == Enum.KeyCode.Space then
		if view.mode == "grow" or view.mode == "boss" then
			action("dodge")
		end
	elseif key == Enum.KeyCode.Return and (view.mode == "intro" or view.mode == "dead" or view.mode == "won") then
		remote:FireServer("start")
	elseif view.mode == "skill" and numberKeys[key] then
		remote:FireServer("skill", numberKeys[key])
	end
end)

UserInputService.WindowFocusReleased:Connect(function()
	resetTouch()
	sendMove(Vector2.zero, os.clock())
end)

remote.OnClientEvent:Connect(function(state)
	if view.mode ~= state.mode and touchInput then
		resetTouch()
	end
	view:apply(state)
end)

RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	local direction = movement()
	local started = direction.Magnitude > 0 and lastSent == Vector2.zero
	local stopped = direction == Vector2.zero and lastSent.Magnitude > 0
	local turned = (direction - lastSent).Magnitude > 0.25
	if started or stopped or turned or (now - previousSend >= 1 / 17 and direction.Magnitude > 0) then
		sendMove(direction, now)
	end
	view:render(dt, now, direction)
end)

remote:FireServer("ready")
