local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.ArenaConfig)
local Space = require(Shared.ArenaSpace)
local AttackShape = require(Shared.AttackShape)
local Amoeba = require(Shared.AmoebaAttack)
local Mini = require(Shared.MiniAttack)
local Patterns = require(script.Parent.AttackPatterns)

local Encounters = {}
local RIGHT = Vector2.new(1, 0)
local WORLD_CENTER = Vector2.new(Config.worldWidth / 2, Config.worldHeight / 2)

local enemies = {
	spiked = { title = "ШИПОНОС", evolved = "КОСТЯНАЯ ПАСТЬ", radius = 32, hp = 52,
		speed = 126, range = 174, stages = { { "fan", "fault" }, { "crusher", "saw" } } },
	acidic = { title = "ЖЕЛЧНИК", evolved = "МОР", radius = 31, hp = 52,
		speed = 118, range = 192, stages = { { "trail", "wave" }, { "lash", "bloom" } } },
	amoeba = { title = "АМЁБА", radius = 47, hp = Config.bossHealth, speed = 125, range = 252,
		stages = { { "reach", "slam" }, { "wheel", "constrict" }, { "rift", "devour" } } },
}
local forms = {
	{ title = "АМЁБА", radius = 47, speed = 125, chase = 0.78 },
	{ title = "ЖНЕЦ ГЛУБИН", radius = 58, speed = 181, chase = 0.46 },
	{ title = "ПАСТЬ БЕЗДНЫ", radius = 70, speed = 244, chase = 0.22 },
}

local function chaseTime(boss)
	if boss.kind == "amoeba" then return forms[boss.phase].chase end
	return boss.phase == 2 and 0.31 or 0.71
end

local TOTAL_FRAGMENTS = 6
local daughters = {
	{ speed = 108, range = 177, stages = { {}, { "crown" } } },
	{ speed = 121, range = 147, stages = { {}, { "needle" } } },
}

local function enter(boss, state, seconds)
	boss.state = state
	boss.duration = seconds
	boss.remaining = seconds
end

function Encounters.spawn(run, kind)
	local traits = enemies[kind]
	local angle = run.random:NextNumber(0, 2 * math.pi)
	local offset = Vector2.new(math.cos(angle), math.sin(angle)) * run.random:NextNumber(304, 382)
	local position = Space.inside(run.position + offset, traits.radius)
	if (position - run.position).Magnitude < 245 then
		position = Space.inside(run.position - offset, traits.radius)
		if (position - run.position).Magnitude < 245 then
			position = Space.inside(run.position + Space.unitOr(WORLD_CENTER - run.position, RIGHT) * 304, traits.radius)
		end
	end
	run.encounterId += 1
	run.boss = {
		id = run.encounterId,
		kind = kind,
		traits = traits,
		position = position,
		radius = traits.radius,
		health = traits.hp,
		phase = 1,
		state = "arrive",
		duration = 1.55,
		remaining = 1.55,
		nextAttack = 1,
		facing = Space.unitOr(run.position - position, RIGHT),
	}
end

local function telegraph(run, boss)
	local choices = boss.traits.stages[boss.phase]
	boss.attack = choices[boss.nextAttack]
	boss.nextAttack = boss.nextAttack % #choices + 1
	local pattern = Patterns[boss.attack]
	for _, zone in ipairs(pattern.build(boss.position, boss.facing, run.position)) do
		zone.attack = boss.attack
		zone.started = run.time
		if zone.shape == "saw" or zone.motion then boss.motion = zone end
		zone.begins = run.time + pattern.windup + zone.delay
		zone.ends = zone.begins + zone.duration
		zone.active = false
		table.insert(run.hazards, zone)
	end
	enter(boss, "windup", pattern.windup)
end

local function updateHazards(run)
	for index = #run.hazards, 1, -1 do
		local zone = run.hazards[index]
		if run.time >= zone.ends then
			table.remove(run.hazards, index)
		elseif run.time >= zone.begins then
			zone.active = true
			if AttackShape.contains(zone, run.position, run.time) then
				run:damage()
				if run.mode == "dead" then
					return
				end
			end
		end
	end
end

local function stalk(run, boss, distance, dt)
	local direction = boss.facing
	local speed = boss.traits.speed + (boss.phase == 2 and 43 or 0)
	local side = Vector2.new(-direction.Y, direction.X)
	local t = run.time
	if boss.level then
		local sign = boss.id % 2 == 0 and 1 or -1
		if boss.level == 1 then
			speed = 116 + 34*math.sin(5*t + boss.id)
			direction = (direction + side*sign*0.52).Unit
		else
			speed = 165 + 85*math.cos(10*t + boss.id)
			direction = (direction + side*sign*math.sin(t*7)*0.84).Unit
		end
	elseif boss.kind == "amoeba" then
		local phase = boss.phase
		speed = forms[phase].speed * (1 + 0.12*math.sin(t*(3+phase*2)))
		local drift = phase == 1 and 0.23*math.sin(t*3) or (phase == 2 and 0.7 or 0.49*math.sin(t*9))
		direction = (direction + side*drift).Unit
	elseif boss.kind == "spiked" then
		if boss.phase == 1 then
			speed *= 0.94 + 0.18 * math.sin(t * 7)
		else
			speed = 211 + 45 * math.sin(t * 12)
			direction = (direction + side * (0.50 * math.sin(t * 6))).Unit
		end
	elseif boss.kind == "acidic" then
		if boss.phase == 1 then
			direction = (direction + side * (0.66 * math.sin(t * 3))).Unit
			speed *= 0.94 + 0.26 * math.cos(t * 4)
		else
			direction = (direction + side * (0.82 * math.sin(t * 5))).Unit
			speed = 220 + 56 * math.cos(t * 9)
		end
	end
	if distance > 310 then speed = math.max(speed, 186) end
	if distance > boss.radius + run.radius + 22 then
		boss.position = Space.inside(boss.position + direction * speed * dt, boss.radius)
	end
end

-- Keep children apart without shifting an already telegraphed strike.
local function separateChild(run, child)
	for _, other in ipairs(run.boss.fragments) do
		if other == child then continue end
		local delta = child.position - other.position
		local gap = child.radius + other.radius + 9
		if delta.Magnitude < gap then
			local normal = Space.unitOr(delta, child.id < other.id and RIGHT or -RIGHT)
			child.position = Space.inside(other.position + normal*gap, child.radius)
		end
	end
end

local function stepBody(run, boss, dt, mayAttack)
	boss.remaining -= dt
	local finished = boss.remaining <= 0
	if boss.state == "arrive" or boss.state == "stagger" or boss.state == "transform" then
		if finished then
			enter(boss, "chase", chaseTime(boss))
		end
	elseif boss.state == "chase" then
		local offset = run.position - boss.position
		local distance = offset.Magnitude
		boss.facing = Space.unitOr(offset, boss.facing)
		stalk(run, boss, distance, dt)
		if boss.level then
			separateChild(run, boss)
			offset = run.position - boss.position
			distance = offset.Magnitude
			boss.facing = Space.unitOr(offset, boss.facing)
		end
		if mayAttack and finished and distance <= boss.traits.range then
			telegraph(run, boss)
		end
	elseif boss.state == "windup" and finished then
		enter(boss, "attack", Patterns[boss.attack].span + boss.remaining)
	elseif boss.state == "attack" and finished then
		enter(boss, "stagger", Patterns[boss.attack].recovery)
	end
	local zone = boss.motion
	if zone and run.time >= zone.begins then
		local p = zone.amoeba and Amoeba.progress(zone, run.time) or Mini.progress(zone, run.time)
		boss.position = zone.amoeba and Amoeba.body(zone, p) or Mini.saw(zone, p)
		if p >= 1 then boss.motion = nil end
	end
end

local function addFragment(run, boss, position, level, origin)
	local radius = level == 1 and 21 or 13
	boss.fragmentId += 1
	table.insert(boss.fragments, {
		id = boss.fragmentId, level = level, phase = 2, traits = daughters[level], radius = radius,
		health = level == 1 and 9 or 6, position = Space.inside(position, radius),
		state = "arrive", origin = origin, duration = 0.57, remaining = 0.57, facing = Space.unitOr(run.position - position, RIGHT), nextAttack = 1,
	})
end

local function split(run, boss, position, direction, level)
	local side = Vector2.new(-direction.Y, direction.X) * (level == 1 and 46 or 32)
	addFragment(run, boss, position + side, level, position)
	addFragment(run, boss, position - side, level, position)
	run:effect("divide", position)
end

function Encounters.step(run, dt)
	local boss = run.boss
	if boss.state == "fracture" then
		boss.remaining -= dt
		if boss.remaining <= 0 then
			boss.state = "split"
			boss.fragments = {}
			boss.fragmentId = 0
			boss.fragmentsLeft = TOTAL_FRAGMENTS
			boss.splitHealth = boss.health
			split(run, boss, boss.position, boss.facing, 1)
		end
	elseif boss.state == "split" then
		local attacking = false
		for _, fragment in ipairs(boss.fragments) do
			if fragment.state == "windup" or fragment.state == "attack" then
				attacking = true
				break
			end
		end
		for _, fragment in ipairs(boss.fragments) do
			stepBody(run, fragment, dt, not attacking)
			attacking = attacking or fragment.state == "windup" or fragment.state == "attack"
		end
	else
		stepBody(run, boss, dt, true)
	end
	updateHazards(run)
end

function Encounters.canGrab(run, target, reach, continuing)
	local boss = run.boss
	local activeTarget = boss and (boss == target or (boss.fragments and table.find(boss.fragments, target)))
	local open = target.state == "stagger" or target.state == "defeated" or (continuing and target.state == "chase")
	local distance = (target.position - run.position).Magnitude
	local allowedReach = target.state == "defeated" and math.min(reach, Config.coreReach + (continuing and 6 or 0)) or reach
	return activeTarget and open and distance <= target.radius + run.radius + allowedReach
end

function Encounters.grabTarget(run)
	local boss = run.boss
	if not boss then
		return nil
	end
	if not boss.fragments then
		return Encounters.canGrab(run, boss, Config.grabReach, false) and boss or nil
	end
	local closest, distance = nil, math.huge
	for _, target in ipairs(boss.fragments) do
		local candidate = (target.position - run.position).Magnitude
		if candidate < distance and Encounters.canGrab(run, target, Config.grabReach, false) then
			closest, distance = target, candidate
		end
	end
	return closest
end

local function drainFragment(run, boss, fragment)
	fragment.health = math.max(0, fragment.health - (run.skill == "enzymes" and 14 or 9))
	run:effect("drain", fragment.position)
	if fragment.health > 0 then
		return
	end
	table.remove(boss.fragments, table.find(boss.fragments, fragment))
	boss.fragmentsLeft -= 1
	boss.health = math.ceil(boss.splitHealth * boss.fragmentsLeft / TOTAL_FRAGMENTS)
	if fragment.level == 1 then
		split(run, boss, fragment.position, fragment.facing, 2)
	elseif #boss.fragments == 0 then
		boss.position = fragment.position
		boss.fragments = nil
		boss.state = "defeated"
		run.hazards = {}
	end
end

function Encounters.finishGrab(run, target)
	local boss = run.boss
	if target ~= boss then
		drainFragment(run, boss, target)
		return
	end
	if boss.state == "defeated" then
		run.boss = nil
		run.hazards = {}
		if boss.kind == "amoeba" then
			run:effect("molt", boss.position)
			run.radius = 34
			run.mode = "won"
			run.move = Vector2.zero
		else
			run:effect("feed", boss.position)
			run.minibosses += 1
			run:gainMass(7)
			run.health = math.min(run.health + 1, run.maxHealth)
			run.nextEncounter = run.time + run.random:NextNumber(16, 25)
		end
		return
	end
	-- The last six points belong to the two generations of daughter cells.
	local reserve = boss.kind == "spiked" and TOTAL_FRAGMENTS or 0
	boss.health = math.max(reserve, boss.health - (run.skill == "enzymes" and 14 or 9))
	run:effect("drain", boss.position)
	if boss.kind == "spiked" and boss.health == reserve then
		boss.attack = nil
		run.hazards = {}
		enter(boss, "fracture", 0.76)
	elseif boss.health == 0 then
		boss.state = "defeated"
		run.hazards = {}
		if boss.kind == "amoeba" then
			run.mode = "consume"
		end
	elseif boss.phase < #boss.traits.stages
		and boss.health <= boss.traits.hp * (#boss.traits.stages - boss.phase) / #boss.traits.stages then
		boss.phase += 1
		boss.radius = boss.kind == "amoeba" and forms[boss.phase].radius or math.round(boss.traits.radius * 1.38)
		boss.position = Space.inside(boss.position, boss.radius)
		boss.nextAttack = 1
		boss.attack = nil
		run.hazards = {}
		run:effect("molt", boss.position)
		enter(boss, "transform", boss.kind == "amoeba" and 1.35 or 1.22)
	else
		-- One successful feed closes the core until the next attack.
		enter(boss, "chase", chaseTime(boss))
	end
end

function Encounters.snapshot(run)
	local boss = run.boss
	if not boss then
		return nil
	end
	local fragments
	local tracked = boss.position
	local closest = math.huge
	if boss.fragments then
		fragments = {}
		for index, fragment in ipairs(boss.fragments) do
			local distance = (fragment.position - run.position).Magnitude
			if distance < closest then
				tracked, closest = fragment.position, distance
			end
			fragments[index] = {
				id = fragment.id, position = fragment.position, radius = fragment.radius,
				state = fragment.state, level = fragment.level, facing = fragment.facing,
				remaining = fragment.remaining, duration = fragment.duration, origin = fragment.origin,
			}
		end
	end
	return {
		id = boss.id,
		kind = boss.kind,
		name = boss.kind == "amoeba" and forms[boss.phase].title or (boss.phase == 2 and boss.traits.evolved or boss.traits.title),
		position = tracked,
		health = boss.health,
		maxHealth = boss.traits.hp,
		state = boss.state,
		remaining = boss.remaining,
		duration = boss.duration,
		phase = boss.phase,
		radius = boss.radius,
		facing = boss.facing,
		attack = boss.attack,
		attackName = boss.attack and Patterns[boss.attack].name or nil,
		fragments = fragments,
	}
end

return Encounters
