local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.ArenaConfig)
local Space = require(Shared.ArenaSpace)
local SeabedMap = require(Shared.SeabedMap)
local Defense = require(Shared.PreyDefense)
local Attack = require(Shared.HunterAttack)
local Pack = require(script.Parent.HunterPack)

local Wildlife = {}
local PREY = 232
local HUNTERS = 27
local DIVISIONS_PER_RUN = 16
local STARTER_PREY = {
	Vector2.new(65, -12), Vector2.new(105, -55), Vector2.new(140, 50),
	Vector2.new(231, 15), Vector2.new(-92, -90), Vector2.new(-170, 45),
	Vector2.new(60, 148), Vector2.new(-20, -150),
}
local RIGHT = Vector2.new(1, 0)
local speeds = {
	swimmer = { calm = 58, alarm = 123 },
	glider = { calm = 43, alarm = 91 },
	twitcher = { calm = 29, alarm = 136 },
}

local function randomDirection(random)
	local angle = random:NextNumber(0, 2 * math.pi)
	return Vector2.new(math.cos(angle), math.sin(angle))
end

local function roamPoint(run, localSpawn)
	if localSpawn then
		local offset = randomDirection(run.random) * run.random:NextNumber(260, 505)
		local point = Space.inside(run.position + offset, 26)
		if (point - run.position).Magnitude < 205 then
			return Space.inside(run.position - offset, 26)
		end
		return point
	end
	return Vector2.new(run.random:NextNumber(35, Config.worldWidth - 35), run.random:NextNumber(35, Config.worldHeight - 35))
end

local function spawn(run, index, position, hunter, respawning)
	local heading = randomDirection(run.random)
	local radius = hunter and run.random:NextInteger(15, 23) or run.random:NextInteger(6, 10)
	local point = position or roamPoint(run, respawning)
	if hunter and (point - run.position).Magnitude < 185 then
		point = roamPoint(run, true)
	end
	local terrain = SeabedMap.material(point.X, point.Y)
	local species = terrain == "water" and "swimmer" or (index % 3 == 0 and "twitcher" or "glider")
	if hunter then species = Attack.order[(index - PREY - 1) % #Attack.order + 1] end
	run.food[index] = {
		position = point,
		velocity = heading * (hunter and 49 or speeds[species].calm),
		heading = heading,
		radius = radius,
		mass = hunter and 4 or (radius >= 8 and 2 or 1),
		hunter = hunter,
		species = species,
		state = "roam",
		untilTime = run.time + 0.62,
		turnAt = run.time + run.random:NextNumber(0.35, 1.65),
		rhythm = run.random:NextNumber(0, 5),
		divideAt = run.time + run.random:NextNumber(13, 30),
	}
end

function Wildlife.reset(run)
	run.food = {}
	run.hunters = {}
	run.nextHunter = 0
	run.divisions = 0
	run.nextDefense = 3
	for index = 1, PREY + HUNTERS do
		local offset = STARTER_PREY[index]
		spawn(run, index, offset and run.position + offset, index > PREY, false)
	end
	spawn(run, PREY + 1, run.position + Vector2.new(282, 89), true)
	spawn(run, PREY + 2, run.position + Vector2.new(-323, -134), true)
	Pack.collect(run)
end

local function drift(food, dt, staysOnBed)
	local delta = food.velocity * dt
	local nextPosition = Space.inside(food.position + delta, food.radius)
	local bouncedX = math.abs(nextPosition.X - food.position.X - delta.X) > 0.01
	local bouncedY = math.abs(nextPosition.Y - food.position.Y - delta.Y) > 0.01
	if bouncedX or bouncedY then
		food.velocity = Vector2.new(food.velocity.X * (bouncedX and -1 or 1), food.velocity.Y * (bouncedY and -1 or 1))
		food.heading = Space.unitOr(food.velocity, RIGHT)
	end
	if staysOnBed and SeabedMap.material(nextPosition.X, nextPosition.Y) == "water" then
		food.heading = Space.unitOr(Vector2.new(food.heading.X, math.max(0.55, math.abs(food.heading.Y))), RIGHT)
		return
	end
	food.position = nextPosition
end

local function defend(run, food, offset, distance)
	local kind = food.species
	if not food.defendingAt then
		if run.boss or run.time < run.nextDefense or run.time < (food.readyAt or 0)
			or run.time < run.dashUntil or distance <= run.radius + food.radius
			or distance > Defense.types[kind].reach + run.radius - 3 then
			return false
		end
		food.defendingAt = run.time
		food.aim = -offset.Unit
		food.frightened = false
		food.velocity = Vector2.zero
		food.dividingUntil = nil
		food.readyAt = run.time + 6
		-- One readable response at a time, even in a dense school.
		run.nextDefense = run.time + 2.6
	end
	local phase, progress = Defense.phase(kind, run.time - food.defendingAt)
	if phase == "rest" and progress >= 1 then
		food.state = "roam"
		food.defendingAt, food.aim = nil, nil
		return false
	end
	food.state = phase
	if phase == "strike" and Defense.hits(kind, progress, food.aim, -offset, run.radius) then
		run:damage()
	end
	return true
end

local function stepPrey(run, food, offset, distance, dt)
	-- A small fixture without a species is still valid as stationary food in the smoke test.
	if not food.species then
		drift(food, dt)
		return
	end
	if defend(run, food, offset, distance) then
		return
	end
	local speed = speeds[food.species]
	local frightened = distance < 99 + run.radius and distance >= run.radius
	if frightened then
		local escape = Space.unitOr(offset, food.heading)
		local current = Vector2.new(-escape.Y, escape.X) * math.sin(run.time * 6 + food.rhythm) * 0.33
		food.heading = Space.unitOr(food.heading:Lerp(escape + current, math.min(1, dt * 13)), escape)
	elseif run.time >= food.turnAt then
		local direction = randomDirection(run.random)
		food.heading = food.species == "glider" and Space.unitOr(food.heading:Lerp(direction, 0.56), direction) or direction
		food.turnAt = run.time + (food.species == "swimmer" and run.random:NextNumber(0.43, 1.1) or run.random:NextNumber(1.0, 2.4))
	end
	food.frightened = frightened
	local gait = 1
	if food.species == "twitcher" then
		food.beat = ((food.beat or food.rhythm) + dt * (frightened and 3.9 or 2.6)) % 1
		gait = food.beat < 0.42 and 1.24 or 0.05
	elseif food.species == "glider" then
		gait = 1 + math.sin(run.time * 3 + food.rhythm) * 0.14
	else
		gait = 0.87 + math.sin(run.time * 12 + food.rhythm) * 0.15
	end
	food.velocity = food.heading * (frightened and speed.alarm or speed.calm) * gait
	drift(food, dt, food.species ~= "swimmer")
end

local function maybeDivide(run, item, distance)
	if distance < 150 then
		item.dividingUntil = nil
	end
	if item.species ~= "glider" or item.divided or item.mass ~= 2 or run.divisions >= DIVISIONS_PER_RUN
		or run.time < item.divideAt or distance < 150 or distance > 310 then
		return
	end
	if not item.dividingUntil then
		item.dividingUntil = run.time + 0.58
		return
	end
	if run.time < item.dividingUntil then
		return
	end
	local spacing = Vector2.new(-item.heading.Y, item.heading.X) * 10
	local index = #run.food + 1
	spawn(run, index, Space.inside(item.position + spacing, item.radius), false)
	local daughter = run.food[index]
	daughter.species = "glider"
	daughter.divided = true
	daughter.radius = 6
	daughter.mass = 1
	item.divided = true
	item.radius = 6
	item.mass = 1
	item.position = Space.inside(item.position - spacing, item.radius)
	run.divisions += 1
	run:effect("divide", item.position)
end

function Wildlife.step(run, dt)
	Pack.collect(run)
	local count = #run.food
	for index = 1, count do
		local food = run.food[index]
		if food.hunter then
			Pack.step(run, food, dt, index)
			if run.mode == "dead" then
				return
			end
		else
			local offset = food.position - run.position
			stepPrey(run, food, offset, offset.Magnitude, dt)
			if run.mode == "dead" then return end
			local distance = (food.position - run.position).Magnitude
			local guarded = food.defendingAt and food.state ~= "rest" and run.time >= run.dashUntil
			if not guarded and food.radius < run.radius and distance <= run.radius + food.radius * 0.64 then
				run:gainMass(food.mass)
				run:effect("feed", food.position)
				spawn(run, index, nil, false, true)
			elseif not food.defendingAt then
				maybeDivide(run, food, distance)
			end
		end
	end
end

function Wildlife.canGrab(run, target, index, reach, continuing)
	local open = target.state == "recover" or (continuing and target.state == "roam")
	return run.food[index] == target and open and (target.position - run.position).Magnitude <= target.radius + run.radius + reach
end

function Wildlife.grabTarget(run)
	local closestIndex, closestFood
	local closestDistance = math.huge
	for index, food in ipairs(run.food) do
		if food.hunter and Wildlife.canGrab(run, food, index, Config.grabReach, false) then
			local distance = (food.position - run.position).Magnitude
			if distance < closestDistance then
				closestIndex, closestFood = index, food
				closestDistance = distance
			end
		end
	end
	return closestFood, closestIndex
end

function Wildlife.finishGrab(run, food, index)
	run:gainMass(food.mass)
	run:effect("feed", food.position)
	spawn(run, index, nil, true, true)
	Pack.collect(run)
end

function Wildlife.visible(run)
	local origin = Space.cameraOrigin(run.position)
	local food = {}
	for index, item in ipairs(run.food) do
		local point = item.position - origin
		if point.X >= -130 and point.X <= Config.width + 130 and point.Y >= -130 and point.Y <= Config.height + 130 then
			table.insert(food, {
				id = index, position = item.position, radius = item.radius,
				hunter = item.hunter, species = item.species, frightened = item.frightened,
				dividing = not item.divided and item.dividingUntil ~= nil,
				beat = item.beat, aim = item.aim, defendingAt = item.defendingAt,
				state = item.state, heading = item.heading, target = item.target,
				origin = item.origin, phaseAt = item.phaseAt, pursuing = item.pursuing,
			})
		end
	end
	return food
end

return Wildlife
