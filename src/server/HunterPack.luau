local Shared = game:GetService("ReplicatedStorage").Shared
local Space = require(Shared.ArenaSpace)
local Attack = require(Shared.HunterAttack)

local Pack = {}
local RIGHT = Vector2.new(1, 0)
local GAP = 7

local function charging(other)
	return other.species == "lancer" and (other.state == "windup" or other.state == "lunge")
end

-- Reserve the remaining path of a charge. An already advertised strike
-- must never be displaced by a later arrival.
local function free(pack, hunter, point, target)
	for _, other in ipairs(pack) do
		if hunter == other then continue end
		local gap = hunter.radius + other.radius + GAP
		local delta = other.position - point
		if delta:Dot(delta) < gap * gap then return false end
		if charging(other) and other.target then
			if target or Attack.distance(point, other.position, other.target) < gap then return false end
		end
		if target and Attack.distance(other.position, point, target) < gap then return false end
	end
	return true
end

-- Spawn points and imported scenarios can start with identical centers,
-- even against a wall. Find an unoccupied position before any telegraph.
function Pack.place(pack, hunter)
	if free(pack, hunter, hunter.position) then return end
	for ring = 1, #pack + 1 do
		local distance = ring * (hunter.radius + 31)
		for i = 1, 12 do
			local angle = i * math.pi / 6
			local point = Space.inside(hunter.position + Vector2.new(math.cos(angle), math.sin(angle)) * distance, hunter.radius)
			if free(pack, hunter, point) then
				hunter.position = point
				return
			end
		end
	end
end

function Pack.collect(run)
	local pack = run.hunters
	table.clear(pack)
	for _, food in ipairs(run.food) do
		if food.hunter then
			food.species = food.species or "lancer"
			table.insert(pack, food)
		end
	end
	for _, h in ipairs(pack) do
		if not h.placed then
			Pack.place(pack, h)
			h.placed = true
		end
	end
end

local function tryMove(run, h, direction, distance)
	local point = Space.inside(h.position + direction * distance, h.radius)
	if (point - h.position).Magnitude < distance * 0.25 or not free(run.hunters, h, point) then
		return false
	end
	h.position = point
	h.heading = direction
	return true
end

local function approach(run, h, forward, stride, flank)
	-- A stable preference for each side prevents oscillation in a queue.
	local side = Vector2.new(-forward.Y, forward.X) * h.side
	local pressure = 0
	for _, neighbor in ipairs(run.hunters) do
		if neighbor == h then continue end
		local offset = neighbor.position - h.position
		local gap = h.radius + neighbor.radius + GAP
		if offset:Dot(forward) > 0 and offset.Magnitude < gap + 33 then
			pressure = math.max(pressure, 1 - math.abs(offset:Dot(side)) / gap)
		end
	end
	local course = flank and side or (forward + side * pressure * 1.6).Unit
	if tryMove(run, h, course, stride) or tryMove(run, h, side, stride) then return end
	if tryMove(run, h, -side, stride) then h.side = -h.side end
end

local function begin(run, h, spec, axis)
	local target
	if spec.travel then
		target = Space.inside(h.position + axis * spec.travel, h.radius)
		if not free(run.hunters, h, h.position, target) then return false end
		axis = Space.unitOr(target - h.position, axis)
	end
	h.origin, h.target, h.heading = h.position, target, axis
	h.state, h.phaseAt, h.untilTime = "windup", run.time, run.time + spec.windup
	run.nextHunter = run.time + 0.34
	return true
end

function Pack.step(run, h, dt, index)
	local spec = Attack.types[h.species]
	local expired = run.time >= h.untilTime
	if h.state == "recover" then
		if expired then
			h.state, h.untilTime = "roam", run.time + 0.3
			h.origin, h.target, h.phaseAt = nil, nil, nil
		end
		return
	end
	if h.state == "windup" then
		if not expired then return end
		h.state = spec.travel and "lunge" or "attack"
		h.phaseAt = h.untilTime
		h.untilTime += spec.strike
	end
	if h.state == "lunge" or h.state == "attack" then
		local p = Attack.progress(h.species, h.state, run.time - h.phaseAt)
		if spec.travel then
			local last = h.position
			h.position = h.origin:Lerp(h.target, Attack.travel(p))
			if Attack.distance(run.position, last, h.position) <= h.radius + run.radius then
				run:damage()
			end
		elseif Attack.hits(h.species, p, h.heading, run.position - h.position, run.radius) then
			run:damage()
		end
		if p >= 1 then
			h.state, h.phaseAt, h.untilTime = "recover", run.time, run.time + spec.rest
		end
		return
	end

	h.side = h.side or (index % 2 == 0 and 1 or -1)
	local offset = run.position - h.position
	local distance = offset.Magnitude
	h.pursuing = distance < (h.pursuing and 360 or 282)
	if not h.pursuing then
		if not tryMove(run, h, h.heading, 49 * dt) then h.heading = -h.heading end
		return
	end
	local axis = Space.unitOr(offset, h.heading or RIGHT)
	local inRange = distance <= spec.range and (h.species ~= "vortex" or distance >= 44)
	local blocked = false
	if inRange and expired and run.time >= run.nextHunter then
		if begin(run, h, spec, axis) then return end
		blocked = true
	end
	local rhythm = h.rhythm or index
	local speed = spec.speed
	local hold = h.radius + run.radius + 12
	if h.species == "reaper" then
		-- Scuttle across the player's course before opening the blade.
		axis = (axis + Vector2.new(-axis.Y, axis.X) * (0.53 * math.sin(run.time * 4 + rhythm))).Unit
	elseif h.species == "vortex" then
		speed *= 0.84 + 0.50 * math.sin(run.time * 6 + rhythm)
		-- Hold a band of distances while waiting for the next opening.
		-- A single threshold would reverse the hunter every frame.
		hold = 64
		if distance < 44 then
			approach(run, h, -axis, speed * dt, false)
			return
		end
	end
	if blocked or distance > hold then
		approach(run, h, axis, speed * dt, blocked)
	else
		h.heading = axis
	end
end

return Pack
