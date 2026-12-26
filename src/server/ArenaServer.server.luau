local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Simulation = require(script.Parent.Simulation)
local remote = ReplicatedStorage:WaitForChild("ArenaRemote")
local runs = {}
local STEP = 1 / 30
local SNAPSHOT_INTERVAL = 1 / 18

Players.CharacterAutoLoads = false

local function addPlayer(player)
	runs[player] = {
		sim = Simulation.new(),
		lastMove = 0,
		inputWindow = 0,
		eventCount = 0,
		sentAt = 0,
		previousMode = nil,
		ready = false,
	}
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(function(player)
	runs[player] = nil
end)
for _, player in ipairs(Players:GetPlayers()) do
	addPlayer(player)
end

remote.OnServerEvent:Connect(function(player, action, value)
	local run = runs[player]
	if not run or type(action) ~= "string" then
		return
	end
	local now = os.clock()
	if now - run.inputWindow >= 1 then
		run.inputWindow = now
		run.eventCount = 0
	end
	if run.eventCount >= 55 then
		return
	end
	run.eventCount += 1
	local sim = run.sim
	if action == "ready" then
		run.ready = true
		run.previousMode = nil
	elseif not run.ready then
		return
	elseif action == "move" and typeof(value) == "Vector2" then
		if math.abs(value.X) <= 1 and math.abs(value.Y) <= 1 then
			sim.move = value.Magnitude > 1 and value.Unit or value
			run.lastMove = now
		end
	elseif action == "start" then
		sim:start()
	elseif action == "dodge" then
		sim:dodge()
	elseif action == "grab" then
		sim:grab()
	elseif action == "skill" and (value == 1 or value == 2 or value == 3) then
		sim:chooseSkill(value)
	end
end)

local accumulator = 0
RunService.Heartbeat:Connect(function(dt)
	accumulator += math.min(dt, 0.15)
	local now = os.clock()
	while accumulator >= STEP do
		accumulator -= STEP
		for _, run in pairs(runs) do
			if now - run.lastMove > 0.45 then
				run.sim.move = Vector2.zero
			end
			run.sim:step(STEP)
		end
	end
	for player, run in pairs(runs) do
		local mode = run.sim.mode
		local live = mode == "grow" or mode == "boss" or mode == "consume"
		if run.ready and (mode ~= run.previousMode or (live and now - run.sentAt >= SNAPSHOT_INTERVAL)) then
			run.sentAt = now
			run.previousMode = mode
			remote:FireClient(player, run.sim:snapshot())
		end
	end
end)
