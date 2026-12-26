local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")
local Config = require(ReplicatedStorage.Shared.ArenaConfig)
local Space = require(ReplicatedStorage.Shared.ArenaSpace)
local Map = require(ReplicatedStorage.Shared.SeabedMap)
local Amoeba = require(ReplicatedStorage.Shared.AmoebaAttack)
local Mini = require(ReplicatedStorage.Shared.MiniAttack)
local Shape = require(ReplicatedStorage.Shared.AttackShape)
local Defense = require(ReplicatedStorage.Shared.PreyDefense)
local Attack = require(ReplicatedStorage.Shared.HunterAttack)
local Simulation = require(ServerScriptService.Server.Simulation)
local Encounters = require(ServerScriptService.Server.Encounters)
local ArenaView = require(StarterPlayer.StarterPlayerScripts.Client.ArenaView)

local STEP = 1 / 30
local RIGHT = Vector2.new(1, 0)
local sim = Simulation.new(81)
local testGui = Instance.new("Folder")
local view = ArenaView.new(testGui, true)

local function advance(seconds)
	for _ = 1, math.ceil(seconds / STEP) do
		sim:step(STEP)
	end
end

local function render()
	view:apply(sim:snapshot())
	view:render(0.1, os.clock())
end

local function fillToSkill()
	sim:start()
	sim.move = Vector2.zero
	for _ = 1, 15 do
		if sim.mode == "skill" then return end
		local before = sim.mass
		sim.food = { { position = sim.position, velocity = Vector2.zero, radius = 6, mass = 2 } }
		sim:step(STEP)
		assert(sim.mass > before, "Small microbes must add mass")
	end
	error("Feeding never opened the skill choice")
end

local function summon()
	sim.food = {}
	sim.time = sim.nextEncounter
	sim:step(STEP)
	assert(sim.boss, "Director did not spawn the scheduled encounter")
end

local function reachState(state)
	for _ = 1, 210 do
		if sim.boss.state == state then return end
		assert(sim.mode == "grow" or sim.mode == "boss", "Lost encounter before " .. state)
		sim:step(STEP)
	end
	error("Encounter never entered " .. state)
end

local function reachFragmentAttack(attack)
	for _ = 1, 160 do
		for _, fragment in ipairs(sim.boss.fragments) do
			if fragment.state == "windup" and fragment.attack == attack then
				return
			end
		end
		sim:step(STEP)
	end
	error("Fragment did not warn before " .. attack)
end

local function grabInOpening(enemy)
	enemy.remaining = 1.55
	sim.position = Space.inside(enemy.position - RIGHT * (enemy.radius + sim.radius + 60), sim.radius)
	local before = enemy.health
	sim:grab()
	assert(sim.contact and sim.contact.target == enemy and enemy.health == before, "A distant target should latch without taking instant damage")
	render()
	assert(view.effects.bond[1].Visible and view.contactBar.Visible)
	advance(0.54)
	assert(enemy.health < before, "A completed contact must drain the enemy")
end

local function checkAttackDamage(zone, point, clock)
	-- Exercise the server's damage path without other enemies or progression.
	local run = Simulation.new(81)
	run:start()
	Encounters.spawn(run, "spiked")
	run.boss.remaining = 5
	run.hazards = { table.clone(zone) }
	run.position = point
	run.time = zone.begins - STEP
	Encounters.step(run, STEP)
	assert(run.health == Config.startHealth and not run.hazards[1].active, zone.attack)
	run.time = clock
	run.position = point + RIGHT * 600
	Encounters.step(run, STEP)
	assert(run.health == Config.startHealth and run.hazards[1].active, zone.attack)
	run.position = point
	Encounters.step(run, STEP)
	assert(run.health == Config.startHealth - 1, "Missing damage for " .. zone.attack)
	run.time = zone.ends
	Encounters.step(run, STEP)
	assert(#run.hazards == 0)
end

local function checkPhase(boss, phase, attacks)
	assert(boss.phase == phase)
	for _, attack in ipairs(attacks) do
		sim.position = Space.inside(boss.position + Vector2.new(0, -129), sim.radius)
		reachState("windup")
		assert(boss.attack == attack and #sim.hazards > 0, "Incorrect attack for " .. boss.kind .. " phase " .. phase)
		assert(not sim.hazards[1].active, "Warnings must precede damage")
		render()
		local visual = boss.kind == "amoeba" and view.amoeba or view.mini
		assert(view.miniEffects.canvas.item.Visible and visual.item.Visible and visual.form == phase)
		for _, zone in ipairs(sim.hazards) do
			local clock = zone.begins + zone.duration * 0.5
			local hit = zone.position
			if zone.motion then
				hit = Amoeba.body(zone, 0.5)
			elseif attack == "constrict" then
				hit -= zone.axis * Amoeba.gate(0.5)
				assert(not Shape.contains(zone, zone.position + zone.axis*Amoeba.gate(0.5), clock), "Gap must be safe")
			elseif zone.amoeba then
				local a, b = Amoeba.arm(zone, 0.5)
				hit = a:Lerp(b, 0.77)
			elseif attack == "wave" then
				hit += RIGHT * Mini.wave(0.5)
				assert(not Shape.contains(zone, zone.position, clock))
			elseif attack == "saw" then
				hit = Mini.saw(zone, 0.5)
			elseif zone.moving then
				hit = Mini.path(zone, 0.5, 0.6)
			end
			assert(Shape.contains(zone, hit, clock) and not Shape.contains(zone, hit + RIGHT * 600, clock), attack)
			checkAttackDamage(zone, hit, clock)
		end
		reachState("attack")
		render()
		assert(view.miniEffects.canvas.item.Visible, attack)
		if boss.motion and boss.kind == "amoeba" then
			advance(0.13)
			assert((boss.position - Amoeba.body(boss.motion, Amoeba.progress(boss.motion, sim.time))).Magnitude < 0.01)
		end
		sim.position = Space.inside(boss.position + Vector2.new(127, 141), sim.radius)
		reachState("stagger")
	end
end

assert(testGui.MicrobeArena.ZIndexBehavior == Enum.ZIndexBehavior.Sibling, "Keep modals above the world")
render()
assert(sim.mode == "intro" and view.start.Visible and view.dim.Visible)
assert(view.portrait.tail[1].core.Visible and not view.portrait.upper[1].core.Visible)
assert(#sim:snapshot().food >= 8 and #sim:snapshot().food < #sim.food)
assert(Config.worldWidth > 3000 and Config.worldHeight > 1900)
local middleX = Config.worldWidth / 2
local floorY = Map.shoreline(middleX)
assert(Map.material(middleX, floorY - 180) == "water")
assert(Map.material(middleX, floorY + 110) == "sand")
assert(Map.material(middleX, floorY + 530) == "clay")

local seabed = view.water.seabed
local initialCamera = view.camera
for _, x in ipairs({ 1413, Config.worldWidth - Config.width, 1413 }) do
	seabed:render(Vector2.new(x, initialCamera.Y))
	local width = seabed.strips[1].surface.Size.X.Offset
	local first = math.floor(x / width)
	for column = first, math.floor((x + Config.width - 1) / width) do
		local strip = seabed.strips[column % #seabed.strips + 1]
		local left = column * width
		assert(strip.surface.Position.X.Offset == left, "Sediment must cover the viewport when strips are recycled")
		assert(strip.surface.Position.Y.Offset == math.floor(Map.shoreline(left + width / 2) - 18))
		assert(strip.gradient.Transparency.Keypoints[1].Value == 1, "The sand should fade into the water")
	end
end
seabed:render(initialCamera)

sim:start()
render()
local beforeCamera = view.camera.X
sim.food = {}
sim.move = RIGHT
local start = sim.position
advance(0.3)
render()
assert(view.camera.X > beforeCamera and sim.position.X > start.X, "Swimming must scroll the viewport")
assert(view.touch.Visible and view.touchGrab.Visible)
sim.move = Vector2.zero
for _, landmark in ipairs({ { 440, "КОРАЛЛОВЫЙ РИФ" }, { 1850, "ЗАРОСЛИ" }, { 3010, "БЕЗДНА" } }) do
	sim.position = Vector2.new(landmark[1], Map.shoreline(landmark[1]) - 190)
	render()
	assert(view.location.Text == landmark[2] and view.terrain.Text == "ОТКРЫТАЯ ВОДА", "Biome and depth must follow the player")
end

local fleeing = {
	position = sim.position + RIGHT * 67, velocity = Vector2.zero, heading = RIGHT,
	radius = 8, mass = 2, species = "swimmer", state = "roam", rhythm = 1, turnAt = math.huge,
}
sim.food = { fleeing }
local distance = (fleeing.position - sim.position).Magnitude
advance(0.17)
render()
assert(fleeing.frightened and (fleeing.position - sim.position).Magnitude > distance)
assert(view.food[1].current.kind == "swimmer", "Use a recognizably living prey sprite")

sim.position = Vector2.new(middleX, floorY + 170)
local dividing = {
	position = sim.position + RIGHT * 206, velocity = Vector2.zero, heading = RIGHT,
	radius = 9, mass = 2, species = "glider", state = "roam", rhythm = 1, turnAt = math.huge, divideAt = 0,
}
sim.food = { dividing }
sim:step(STEP)
render()
assert(dividing.dividingUntil and view.food[1].datum.dividing)
advance(0.66)
assert(#sim.food == 2 and sim.food[1].mass + sim.food[2].mass == 2 and sim.food[2].species == "glider", "Binary fission should create two cells without creating extra food mass")

local hunter = {
	position = sim.position + Vector2.new(75, 0), velocity = Vector2.zero, heading = -RIGHT,
	radius = 24, mass = 4, hunter = true, state = "roam", untilTime = 0,
}
sim.food = { hunter }
sim:step(STEP)
assert(hunter.state == "windup" and hunter.target)
render()
assert(view.food[1].current.motes[2].Visible, "A winding-up lancer shows its course")
sim:grab()
assert(sim.contact == nil, "An alert hunter cannot be grabbed")
render()
local effects = view.effects
view:render(1 / 60, effects.lash.started + 0.09)
assert(effects.lobes[1].Visible and not view.contactBar.Visible, "A miss must extend a probing tendril")
view:render(1 / 60, effects.lash.started + 0.21)
assert(not effects.bond[1].Visible and not effects.lobes[1].Visible, "A miss must retract")
advance(0.80)
assert(sim.health < Config.startHealth and hunter.state == "recover", "A hunting bacterium must inflict damage")
sim.position = hunter.position - RIGHT * (hunter.radius + sim.radius + 66)
hunter.untilTime = sim.time + 0.9
local before = sim.mass
sim:grab()
assert(sim.contact and sim.mass == before)
render()
view:render(1 / 60, effects.lash.started + 0.17)
assert(effects.lobes[2].Visible and view.contactBar.Visible)
hunter.state, hunter.untilTime = "windup", sim.time + 0.5
sim:step(STEP)
assert(sim.contact == nil and sim.mass == before and sim.lastEffect.kind == "release", "An attack must break the tether before damage or consumption")
render()
assert(effects.lash.broken and not effects.lobes[1].Visible and not view.contactBar.Visible)
view:render(1 / 60, effects.lash.ended + 0.15)
assert(not effects.bond[1].Visible)
hunter.state, hunter.untilTime = "recover", sim.time + 2.0
advance(0.52)
sim:grab()
advance(Config.grabHold + STEP)
assert(sim.mass == before + 4 and sim.food[1] ~= hunter, "Recovery must let a smaller player grab a larger hunter at range")

fillToSkill()
render()
assert(view.skillCard.Visible and not view.touch.Visible)
sim:chooseSkill(1)
assert(sim.mode == "grow" and sim.skill == "enzymes" and sim.boss == nil, "Skill choice must not summon the main boss")
sim:gainMass(48)
-- Keep the director test independent of incidental damage from passing wildlife.
sim.immuneUntil = math.huge

local defeated = {}
for encounter = 1, Config.minibossGoal + 1 do
	summon()
	local boss = sim.boss
	assert((boss.position - sim.position).Magnitude >= 245)
	assert(not defeated[boss.kind], "Each miniboss must be different")
	assert((boss.kind == "amoeba") == (encounter > Config.minibossGoal))
	local first = { spiked = { "fan", "fault" }, acidic = { "trail", "wave" }, amoeba = { "reach", "slam" } }
	checkPhase(boss, 1, first[boss.kind])
	while boss.phase == 1 do
		reachState("stagger")
		grabInOpening(boss)
	end
	assert(boss.state == "transform" and #sim.hazards == 0, "Phase two must transform the boss and clear the previous attack")
	render()
	if boss.kind == "amoeba" then
		for phase = 2, 3 do
			render()
			assert(boss.state == "transform" and view.amoeba.form == phase-1 and boss.phase == phase)
			assert(boss.health == Config.bossHealth * (4-phase)/3 and #sim.hazards == 0)
			assert(not Encounters.canGrab(sim,boss,math.huge,false))
			advance(0.58)
			render()
			assert(view.amoeba.form == phase and boss.state == "transform" and #sim.hazards == 0)
			checkPhase(boss, phase, phase==2 and {"wheel", "constrict"} or {"rift", "devour"})
			while boss.phase == phase and boss.health > 0 do
				reachState("stagger")
				grabInOpening(boss)
				assert(boss.state ~= "stagger", "Only one drain per opening")
			end
		end
	else
		assert(view.mini.form == 1 and not view.miniEffects.canvas.item.Visible)
		advance(0.55)
		render()
		assert(view.mini.form == 2 and boss.state == "transform" and #sim.hazards == 0)
		checkPhase(boss, 2, boss.kind == "spiked" and { "crusher", "saw" } or { "lash", "bloom" })
		while boss.health > (boss.kind == "spiked" and 6 or 0) do
			reachState("stagger")
			grabInOpening(boss)
		end
	end
	if boss.kind == "spiked" then
		assert(boss.state == "fracture")
		reachState("split")
		render()
		assert(#boss.fragments == 2 and view.fragments[1].item.Visible and not view.mini.item.Visible)
		sim.position = boss.fragments[1].position + Vector2.new(0, -125)
		reachFragmentAttack("crown")
		render()
		assert(view.fragments[1].form==1 and #sim.hazards == 7 and view.miniEffects.canvas.item.Visible)
		for _, z in ipairs(sim.hazards) do checkAttackDamage(z,z.position:Lerp(z.target,0.6),z.begins+0.1) end
		for _ = 1, 2 do
			local large
			for _, fragment in ipairs(boss.fragments) do
				fragment.state, fragment.remaining = "arrive", 1.9
				if fragment.level == 1 then large = fragment end
			end
			sim.hazards = {}
			assert(large)
			large.state = "stagger"
			grabInOpening(large)
		end
		render()
		assert(#boss.fragments == 4 and view.fragments[4].item.Visible)
		assert(sim.minibosses == encounter - 1, "Division is not a victory")
		sim.position = boss.fragments[1].position + Vector2.new(0, -110)
		reachFragmentAttack("needle")
		render()
		assert(view.fragments[1].form==2 and #sim.hazards == 2 and view.miniEffects.canvas.item.Visible)
		assert(sim.hazards[2].begins > sim.hazards[1].begins)
		for _, z in ipairs(sim.hazards) do checkAttackDamage(z,z.position:Lerp(z.target,0.6),z.begins+0.1) end
		for _ = 1, 4 do
			local target = boss.fragments[1]
			for _, fragment in ipairs(boss.fragments) do
				fragment.state, fragment.remaining = "arrive", 1.9
			end
			sim.hazards = {}
			target.state = "stagger"
			grabInOpening(target)
		end
		assert(boss.fragments == nil and boss.state == "defeated", "Only the last daughter cell reveals the core")
	end
	assert(boss.state == "defeated")
	if boss.kind == "amoeba" then
		assert(sim.mode == "consume" and sim.radius < 34, "Winning the fight must expose the core before evolution")
	end
	sim.position = Space.inside(boss.position + Vector2.new(0, 245), sim.radius)
	sim:grab()
	assert(sim.contact == nil, "Consuming the defeated boss requires contact")
	advance(0.21)
	sim.position = boss.position - RIGHT * 12
	sim:step(STEP)
	assert(sim.boss == boss, "Approaching the boss alone must not trigger evolution")
	sim:grab()
	advance(Config.grabHold + 2 * STEP)
	assert(sim.boss == nil)
	if boss.kind ~= "amoeba" then
		assert(sim.minibosses == encounter and sim.mode == "grow")
	end
	defeated[boss.kind] = true
end
render()
assert(sim.mode == "won" and sim.radius == 34, "Consuming the amoeba must evolve the player")
assert(view.cell.Visible and not view.bacterium.Visible, "Evolution replaces all swimming appendages")

-- Fight through real recovery timers without enzymes. Reposition the
-- player between attacks to isolate timing from the steering controls.
local function checkNormalDrain()
	local run = Simulation.new(38)
	run:start()
	run.mode = "boss"
	run.skill = "flagellum"
	Encounters.spawn(run, "amoeba")
	local enemy = run.boss
	local hits = {0, 0, 0}
	local last = enemy.health
	local function place(distance)
		run.position = enemy.position + RIGHT*distance
	end
	for _ = 1, 1800 do
		if enemy.state == "defeated" then break end
		if enemy.state == "stagger" then
			place(enemy.radius + run.radius + 22)
			run:grab()
		elseif enemy.state == "windup" or enemy.state == "attack" then
			place(530)
		else
			place(144)
		end
		local phase = enemy.phase
		run:step(STEP)
		if last ~= enemy.health then
			hits[phase] += 1
			last = enemy.health
		end
	end
	assert(hits[1]==4 and hits[2]==3 and hits[3]==3 and run.mode=="consume")
	assert(run.health==Config.startHealth and #run.hazards==0)
end
checkNormalDrain()

local line = { shape = "lane", position = Vector2.zero, target = Vector2.new(100, 0), radius = 10 }
assert(Shape.contains(line, Vector2.new(50, 5)) and not Shape.contains(line, Vector2.new(50, 12)))
local band = { shape = "band", position = Vector2.zero, radius = 50, inner = 30 }
assert(Shape.contains(band, Vector2.new(0, 42)) and not Shape.contains(band, Vector2.new(0, 21)))

sim:start()
fillToSkill()
sim:chooseSkill(3)
assert(sim.health == Config.startHealth + 2)
sim:dodge()
local health = sim.health
sim:damage()
assert(sim.health == health, "Dodge must grant brief immunity")
advance(0.24)
while sim.health > 0 do
	sim.immuneUntil = 0
	sim:damage()
end
render()
assert(sim.mode == "dead" and view.result.Visible)
sim:start()
render()
assert(sim.mode == "grow" and sim.mass == Config.startMass and sim.health == Config.startHealth)
assert(sim.contact == nil and sim.skill == nil and sim.boss == nil and #sim.hazards == 0 and sim.minibosses == 0 and sim.divisions == 0)
local swimmer = view.swimmer
local tailTip = swimmer.tail[9].core
local idlePosition = tailTip.Position
assert(tailTip.Visible and not swimmer.upper[1].core.Visible and not swimmer.lower[1].core.Visible)
sim:gainMass(19)
sim.facing = Vector2.new(0, -1)
render()
assert(view.appearanceMass > Config.startMass and view.appearanceMass < sim.mass, "Ease the skin into the new mass")
view:render(0.5, os.clock())
assert(swimmer.upper[1].core.Visible and not swimmer.lower[1].core.Visible)
assert(tailTip.Position ~= idlePosition and tailTip.Position.Y.Scale > 1, "The flagellum trails the upward course")
assert(view.bacterium.Rotation == 0, "The cell changes shape without rotating the sprite")
sim:gainMass(77)
render()
view:render(0.5, os.clock())
assert(swimmer.lower[12].core.Visible and swimmer.tail[16].core.Visible)
assert(swimmer.granules[3].Size.X.Scale > 0)
assert(not swimmer.body:FindFirstChild("membraneRidge"), "No corner ornaments on the mature cell")
sim:reset("grow")
render()
assert(view.appearanceMass == Config.startMass and not swimmer.lower[1].core.Visible and not swimmer.upper[1].core.Visible)
assert(swimmer.granules[3].Size.X.Scale == 0)

-- Deliver samples at uneven intervals while rendering at three different frame rates.
local intervals = { 2, 2, 4, 1, 1, 3, 2, 2, 5, 1, 1, 2 }
for _, fps in ipairs({ 30, 60, 120 }) do
	sim:reset("grow")
	sim.food = {}
	sim.move = RIGHT
	view:apply(sim:snapshot())
	for _, ticks in ipairs(intervals) do
		for _ = 1, ticks * fps / 30 do
			local lastX = view.playerPoint.X
			view:render(1 / fps, os.clock(), RIGHT)
			local speed = (view.playerPoint.X - lastX) * fps
			assert(math.abs(speed - Config.swimSpeed) < 1, "Uneven packets must not interrupt a steady swim")
			assert(view.bacterium.Position == UDim2.fromScale(0.5, 0.5), "Keep the swimmer centered in screen space")
			assert(view.world.Position == seabed.root.Position, "Terrain and world need one camera transform")
			assert(math.abs(view.bacterium.Rotation) < 0.01)
		end
		advance(ticks * STEP)
		view:apply(sim:snapshot())
	end
end

local beforeTurn = view.playerPoint
view:render(1 / 60, os.clock(), -RIGHT)
assert(view.playerPoint.X < beforeTurn.X, "Turn on the input frame even while the server is moving right")
local beforeStop = view.playerPoint
view:render(1 / 60, os.clock(), Vector2.zero)
assert(view.playerPoint == beforeStop, "An old packet must not keep pushing a stopped player")
view:render(0.3, os.clock(), RIGHT)
local limited = view.playerPoint
view:render(0.1, os.clock(), RIGHT)
assert(view.playerPoint == limited, "Bound prediction while disconnected")
sim:reset("grow")
sim.food = {}
sim.skill = "flagellum"
sim.move = Vector2.new(0.6, -0.8)
view:apply(sim:snapshot())
local diagonalStart = view.playerPoint
local frameTimes = { 0.009, 0.035, 0.012, 0.017, 0.026, 0.001 }
for _ = 1, 5 do
	for _, dt in ipairs(frameTimes) do
		local last = view.playerPoint
		view:render(dt, os.clock(), sim.move)
		local expected = sim.move * (Config.swimSpeed * 1.13 * dt)
		assert((view.playerPoint - last - expected).Magnitude < 0.01, "Uneven frames must scale diagonal movement by dt")
	end
	advance(3 * STEP)
	view:apply(sim:snapshot())
end
assert((view.playerPoint - sim.position).Magnitude < 0.02 and view.playerPoint ~= diagonalStart)
sim.position = Space.inside(Vector2.new(Config.worldWidth, 0), sim.radius)
view:apply(sim:snapshot())
view:render(1 / 60, os.clock(), sim.move)
assert(view.playerPoint == sim.position and view.camera == Space.cameraOrigin(sim.position))
assert(view.bacterium.Position == Space.viewportPosition(sim.position - view.camera))
sim.move = Vector2.zero
sim.position -= RIGHT * 8
view:apply(sim:snapshot())
local beforeCorrection = view.playerPoint
view:render(1 / 60, os.clock(), Vector2.zero)
assert(view.playerPoint.X < beforeCorrection.X and view.playerPoint.X > beforeCorrection.X - 1, "Reconcile server corrections gradually")
for _ = 1, 15 do
	advance(2 * STEP)
	view:apply(sim:snapshot())
	view:render(2 * STEP, os.clock(), Vector2.zero)
end
assert((view.playerPoint - sim.position).Magnitude < 0.01, "Prediction must converge to the server position")
sim:reset("grow")
sim.food = {}
view:apply(sim:snapshot())
assert(view.playerPoint == sim.position and view.correction == Vector2.zero)
sim.move = RIGHT
sim:dodge()
view:apply(sim:snapshot())
local dashAt = effects.dashAt
view:render(1 / 60, dashAt)
local function membraneWidth()
	return swimmer.membrane:offset(1, 0).X - swimmer.membrane:offset(-1, 0).X
end
assert(membraneWidth() < 30 and effects.wake[1].Visible, "Compress the membrane on launch")
advance(0.1)
view:apply(sim:snapshot())
view:render(0.1, dashAt + 0.11)
assert(membraneWidth() > 41 and effects.travel > 0, "Stretch the membrane during the dash")
advance(0.15)
view:apply(sim:snapshot())
view:render(0.15, dashAt + 0.26)
assert(effects.wake[1].Visible and not view.state.dash, "The wake outlives the dash")
view:render(0.16, dashAt + 0.42)
assert(not effects.wake[1].Visible and not effects.sparks[1].Visible)

-- Compare the interior at identical animation times with opposite steering inputs.
local function steer(direction, fps)
	swimmer:reset()
	for frame = 1, fps do
		swimmer:render(1 / fps, frame / fps, 24, RIGHT, RIGHT, math.huge)
	end
	for frame = 1, fps / 10 do
		swimmer:render(1 / fps, 1 + frame / fps, 24, direction, direction, math.huge)
	end
	return swimmer.nucleoid.Position
end
local up = steer(Vector2.new(0, -1), 60)
local down = steer(Vector2.new(0, 1), 60)
assert(up.Y.Scale > down.Y.Scale + 0.03, "The interior should trail turns on opposite sides")
local slower = steer(Vector2.new(0, 1), 30)
assert(math.abs(slower.Y.Scale - down.Y.Scale) < 0.003, "Inertia should be consistent across frame rates")
local forward = steer(RIGHT, 60)
local reverse = steer(-RIGHT, 60)
assert(reverse.X.Scale > forward.X.Scale + 0.025, "The contents must lag behind a reversal in screen coordinates")

-- Check the painted surface, including diagonal turns, at every growth stage.
local function surfaceArea()
	local area = 0
	for _, row in ipairs(swimmer.rows) do
		local size = row.Size
		assert(size.X.Scale > 0 and size.X.Scale < 2 and size.Y.Scale > 0, "Every strip must be filled")
		area += size.X.Scale * size.Y.Scale * 33 * 27
	end
	return area
end
local downAxis = Vector2.new(0, 1)
for _, mass in ipairs({ Config.startMass, Config.skillMass, Config.amoebaMass + 8 }) do
	swimmer:reset()
	local t = 0
	for _, dir in ipairs({ RIGHT, -RIGHT, downAxis, -downAxis, Vector2.new(0.6, 0.8) }) do
		local side = Vector2.new(-dir.Y, dir.X)
		local low, high = math.huge, -math.huge
		for i = 1, 60 do
			t += 1 / 60
			swimmer:render(1 / 60, t, mass, dir, dir, math.huge)
			local area = surfaceArea()
			assert(math.abs(area - math.pi * 14.85 ^ 2) < 40, "Flow should conserve visible area")
			assert(view.bacterium.Rotation == 0 and swimmer.body.Rotation == 0)
			local lead = swimmer.membrane:offset(dir.X, dir.Y).Magnitude
			if i == 10 then
				local rear = swimmer.membrane:offset(-dir.X, -dir.Y).Magnitude
				assert(lead > rear + 2, "The new leading edge must emerge before the bulk catches up")
			elseif i > 24 then
				local flank = swimmer.membrane:offset(side.X, side.Y).Magnitude
				low, high = math.min(low, flank), math.max(high, flank)
			end
		end
		assert(high - low > 0.7, "The surface must keep flowing on a steady course")
	end
end
swimmer:reset()
swimmer:render(1 / 60, 0, 3, RIGHT, Vector2.zero, math.huge)
local resting = swimmer.nucleoid.Position
local membrane = swimmer.rows[8].Position
swimmer:render(1 / 60, 0.7, 3, RIGHT, Vector2.zero, math.huge)
assert(swimmer.nucleoid.Position ~= resting and swimmer.rows[8].Position ~= membrane)
assert(swimmer.motion == Vector2.zero and swimmer.current == Vector2.zero and view.bacterium.Rotation == 0)

-- A small prey keeps its original aim. Compare waiting in front, escaping
-- along a safe path, and dashing through the warning for the same reward.
local function preparePrey(kind)
	sim:reset("grow")
	sim.position = Vector2.new(middleX, floorY + 195)
	sim.time = sim.nextDefense
	local spec = Defense.types[kind]
	local item = {
		position = sim.position + RIGHT * (spec.reach - 2), velocity = Vector2.zero, heading = RIGHT,
		radius = 8, mass = 2, species = kind, state = "roam", rhythm = 1, turnAt = math.huge, divideAt = math.huge,
	}
	sim.food = { item }
	sim:step(STEP)
	assert(item.state == "windup" and item.aim:Dot(-RIGHT) > 0.999, kind .. " failed to aim: " .. item.state)
	return item
end
for _, kind in ipairs({ "swimmer", "glider", "twitcher" }) do
	local spec = Defense.types[kind]
	local prey = preparePrey(kind)
	render()
	local art = view.food[1].current
	assert(art.kind == kind and view.preyDefense.root.Visible and not art.motes)
	local endLink = view.preyDefense.links[spec.links * spec.arms].core
	local tip = endLink.Position
	local fringe = art.limbs[1].core.Position
	advance(spec.windup - 0.09)
	render()
	assert(endLink.Visible and endLink.Position ~= tip and art.limbs[1].core.Position ~= fringe)
	assert(sim.health == Config.startHealth and prey.state == "windup", "A warning cannot inflict damage")
	advance(0.14)
	render()
	assert(prey.state == "strike" and view.preyDefense.root.Visible)
	advance(spec.strike + 0.24)
	render()
	assert(sim.health == Config.startHealth - 1 and prey.state == "rest", kind .. " must hit once")
	assert(not view.preyDefense.root.Visible and not art.open)
	sim.position = prey.position
	sim:step(STEP)
	assert(sim.mass == Config.startMass + 2 and sim.food[1] ~= prey, "Absorb a tired prey on contact")

	prey = preparePrey(kind)
	sim.move = kind == "twitcher" and -RIGHT or Vector2.new(0, 1)
	advance(spec.windup + spec.strike + STEP)
	assert(prey.aim:Dot(-RIGHT) > 0.999 and sim.health == Config.startHealth, kind .. " must be avoidable")

	prey = preparePrey(kind)
	sim.move = RIGHT
	sim:dodge()
	advance(Config.dashDuration)
	assert(sim.food[1] ~= prey and sim.mass == Config.startMass + 2 and sim.health == Config.startHealth)
end
local firstPrey = preparePrey("twitcher")
local neighbor = table.clone(firstPrey)
neighbor.defendingAt, neighbor.aim, neighbor.readyAt = nil, nil, nil
neighbor.state = "roam"
sim.food[2] = neighbor
sim:step(STEP)
assert(neighbor.frightened and not neighbor.defendingAt, "Only one prey defends at a time")
sim.position = firstPrey.position
sim:step(STEP)
assert(sim.food[1] == firstPrey and sim.health == Config.startHealth, "A guarded prey cannot be eaten by walking into it")
sim:reset("grow")
render()
assert(not view.preyDefense.root.Visible and sim.nextDefense > sim.time, "Reset clears all defensive limbs")

local function makeHunter(kind, position, delay)
	return {
		position = position, heading = -RIGHT, hunter = true, species = kind, mass = 4,
		state = "roam", radius = 15, untilTime = delay, velocity = Vector2.zero,
	}
end

for _, kind in ipairs(Attack.order) do
	local spec = Attack.types[kind]
	for _, dodge in ipairs({ false, true }) do
		sim:reset("grow")
		local h = makeHunter(kind, sim.position + RIGHT * 75, 0)
		sim.food = { h }
		sim:step(STEP)
		assert(h.state == "windup" and h.heading:Dot(-RIGHT) > 0.999)
		local locked = h.heading
		render()
		local skin = view.food[1].current
		assert(skin.kind == kind and not skin.open.Visible)
		local beat = skin.fins[1].Position
		advance(spec.windup * 0.6)
		render()
		assert(skin.fins[1].Position ~= beat and sim.health == Config.startHealth)
		if dodge then
			if kind == "lancer" then
				sim.position += Vector2.new(0, 90)
			elseif kind == "reaper" then
				sim.position = h.position + RIGHT * 65
			else
				sim.position = h.position
			end
		end
		while h.state == "windup" do sim:step(STEP) end
		render()
		assert(h.heading == locked and h.state == (spec.travel and "lunge" or "attack"))
		if not spec.travel then
			assert(skin.arms.Visible and #skin.links == spec.links * spec.arms)
		end
		advance(spec.strike + STEP)
		render()
		assert(sim.health == Config.startHealth - (dodge and 0 or 1), kind .. " wrong hit or dodge")
		assert(h.state == "recover" and skin.open.Visible)
		sim.position = h.position + RIGHT * 52
		sim:grab()
		advance(Config.grabHold + STEP)
		assert(sim.mass == Config.startMass + 4 and sim.food[1] ~= h, kind .. " should be edible after the attack")
	end
end

-- BUG-006. The original chase put both centers within 0.14 units.
sim:reset("grow")
sim.food = {
	makeHunter("lancer", sim.position + RIGHT * 81, 0.62),
	makeHunter("lancer", sim.position + RIGHT * 119, 0.62),
}
advance(20 * STEP)
local separation = (sim.food[1].position - sim.food[2].position).Magnitude
print("HUNTER_PAIR", separation, sim.food[1].state, sim.food[2].state)
assert(separation >= 36.99 and sim.food[1].state ~= sim.food[2].state)

for _, origin in ipairs({ sim.position, Vector2.new(18, 18), Vector2.new(3660, 2140) }) do
	sim:reset("grow")
	sim.position, sim.immuneUntil = origin, 100
	sim.food = {}
	for index = 1, 10 do
		local h = makeHunter(Attack.order[(index - 1) % 3 + 1], origin, 0.62)
		h.radius = 15 + index % 9
		h.position = Space.inside(origin + RIGHT * 90, h.radius)
		sim.food[index] = h
	end
	local gap, attacks = math.huge, 0
	for tick = 1, 240 do
		sim.move = tick < 90 and RIGHT or (tick < 170 and -RIGHT or Vector2.zero)
		sim:step(STEP)
		for i, h in ipairs(sim.food) do
			if h.state == "windup" then
				assert(h.position == h.origin, "The pack may not displace a telegraphed attack")
				if h.phaseAt == sim.time then attacks += 1 end
			end
			for j = 1, i - 1 do
				local other = sim.food[j]
				gap = math.min(gap, (h.position - other.position).Magnitude - h.radius - other.radius)
			end
		end
	end
	print("HUNTER_PACK", origin, gap, attacks)
	assert(gap >= 6.99 and attacks > 0, "Keep distinct bodies while chasing, turning and attacking")
end
testGui:Destroy()
print("MICROBE_SMOKE_OK — three amoeba forms, six attacks, two daughter generations, both miniboss transformations, eight attacks and damage windows, hunter attacks, separation and recovery, three prey defenses, dodges, feeding, uneven frames and snapshots, turns, edge, reconciliation, membrane, dash, tendril, growth, seabed, fission, attack interruption, bosses, evolution and reset")
