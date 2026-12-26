local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.ArenaConfig)
local Space = require(ReplicatedStorage.Shared.ArenaSpace)
local PixelArt = require(script.Parent.PixelArt)
local Bacterium = require(script.Parent.Bacterium)
local PreyVisual = require(script.Parent.PreyVisual)
local ColonyVisual = require(script.Parent.ColonyVisual)
local MiniVisual = require(script.Parent.MiniVisual)
local MiniEffects = require(script.Parent.MiniEffects)
local HunterVisual = require(script.Parent.HunterVisual)
local MembraneEffects = require(script.Parent.MembraneEffects)
local WaterScape = require(script.Parent.WaterScape)

local ArenaView = {}
ArenaView.__index = ArenaView

local C = {
	background = Color3.fromHex("0a1019"),
	arena = Color3.fromHex("102027"),
	grid = Color3.fromHex("182a32"),
	border = Color3.fromHex("35515a"),
	panel = Color3.fromHex("14232f"),
	text = Color3.fromHex("e2f5ee"),
	muted = Color3.fromHex("9db8bb"),
	green = Color3.fromHex("8be4b3"),
	red = Color3.fromHex("ff887f"),
	pink = Color3.fromHex("e795c5"),
	acid = Color3.fromHex("b9e38f"),
}
local DESK_WIDTH = 948
local DESK_HEIGHT = 624
local HALF = Vector2.new(0.5, 0.5)

local function frame(parent, name, color, x, y, width, height)
	local item = Instance.new("Frame")
	item.Name = name
	item.BackgroundColor3 = color
	item.BorderSizePixel = 0
	item.Position = UDim2.fromOffset(x, y)
	item.Size = UDim2.fromOffset(width, height)
	item.Parent = parent
	return item
end

local function outlined(item, color, transparency)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Transparency = transparency or 0
	stroke.Thickness = 2
	stroke.Parent = item
	return stroke
end

local function rounded(item)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = item
end

local function label(parent, text, x, y, width, height, size, color, center, bold)
	local item = Instance.new("TextLabel")
	item.Name = text
	item.BackgroundTransparency = 1
	item.Position = UDim2.fromOffset(x, y)
	item.Size = UDim2.fromOffset(width, height)
	item.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
	item.TextColor3 = color
	item.TextSize = size
	item.Text = text
	item.TextXAlignment = center and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
	item.Parent = parent
	return item
end

local function button(parent, text, x, y, width, height)
	local item = Instance.new("TextButton")
	item.Name = text
	item.BackgroundColor3 = C.green
	item.BorderSizePixel = 0
	item.Position = UDim2.fromOffset(x, y)
	item.Size = UDim2.fromOffset(width, height)
	item.TextColor3 = C.background
	item.Font = Enum.Font.GothamBold
	item.TextSize = 17
	item.Text = text
	item.Parent = parent
	return item
end

local function sprite(parent, name, z)
	local item = frame(parent, name, C.arena, 0, 0, 20, 20)
	item.BackgroundTransparency = 1
	item.AnchorPoint = HALF
	item.ZIndex = z
	return item, PixelArt.create(item, name)
end

local function ring(parent, name, color)
	local item = frame(parent, name, color, 0, 0, 1, 1)
	item.AnchorPoint = HALF
	item.BackgroundTransparency = 0.88
	item.ZIndex = 5
	item.Visible = false
	rounded(item)
	return item, outlined(item, color, 0.25)
end

local function drawCircle(item, position, radius)
	item.Position = UDim2.fromOffset(position.X, position.Y)
	item.Size = UDim2.fromOffset(2 * radius, 2 * radius)
	item.Visible = true
end

local function drawSprite(item, point, width, height)
	item.Position = UDim2.fromOffset(math.round(point.X), math.round(point.Y))
	item.Size = UDim2.fromOffset(math.round(width), math.round(height))
end

local function card(parent, name, height)
	local item = frame(parent, name, C.panel, 0, 0, 578, height)
	item.Position = UDim2.fromScale(0.5, 0.5)
	item.AnchorPoint = HALF
	outlined(item, C.border)
	frame(item, "Accent", C.green, 0, 0, 578, 3)
	item.Visible = false
	return item
end

function ArenaView.new(playerGui, touchEnabled)
	local self = setmetatable({ food = {}, foodPool = {}, mode = "loading" }, ArenaView)
	local backdrop = Instance.new("ScreenGui")
	backdrop.Name = "MicrobeBackdrop"
	backdrop.ResetOnSpawn = false
	backdrop.IgnoreGuiInset = true
	backdrop.DisplayOrder = 19
	backdrop.Parent = playerGui
	frame(backdrop, "Backdrop", C.background, 0, 0, 0, 0).Size = UDim2.fromScale(1, 1)

	local gui = Instance.new("ScreenGui")
	gui.Name = "MicrobeArena"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui
	local root = frame(gui, "Screen", C.background, 0, 0, 0, 0)
	root.Size = UDim2.fromScale(1, 1)
	self.root = root
	local desk = frame(root, "PetriDish", C.background, 0, 0, DESK_WIDTH, DESK_HEIGHT)
	desk.AnchorPoint = Vector2.new(0.5, 0)
	local scale = Instance.new("UIScale")
	scale.Parent = desk
	local function resize()
		local size = root.AbsoluteSize
		local height = math.max(1, size.Y - (touchEnabled and 122 or 8))
		scale.Scale = math.max(0.05, math.min(size.X / DESK_WIDTH, height / DESK_HEIGHT, 1.65))
		desk.Position = UDim2.new(0.5, 0, 0, math.max(0, (height - DESK_HEIGHT * scale.Scale) / 2))
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()

	self.location = label(desk, "МИКРОМИР", 24, 13, 505, 37, 29, C.text, false, true)
	self.terrain = label(desk, "", 323, 20, 200, 24, 12, C.muted, false, true)
	self.objective = label(desk, "Подключение к арене…", 25, 50, 520, 20, 14, C.muted)
	self.mass = label(desk, "МАССА", 554, 20, 160, 23, 16, C.green, false, true)
	local massTrack = frame(desk, "MassTrack", C.border, 555, 49, 146, 5)
	self.massFill = frame(massTrack, "Mass", C.green, 0, 0, 0, 5)
	label(desk, "ЗДОРОВЬЕ", 747, 20, 177, 24, 15, C.text, false, true)
	self.hearts = {}
	for index = 1, 6 do
		self.hearts[index] = frame(desk, "Health", C.red, 749 + 30 * (index - 1), 49, 22, 6)
	end

	local arena = frame(desk, "Arena", C.arena, 24, 80, Config.width, Config.height)
	arena.ClipsDescendants = true
	outlined(arena, C.border)
	self.water = WaterScape.new(arena)
	local world = frame(arena, "World", C.arena, 0, 0, Config.worldWidth, Config.worldHeight)
	world.BackgroundTransparency = 1
	world.ZIndex = 5
	self.world = world
	self.effects = MembraneEffects.new(world)
	self.preyDefense = PreyVisual.newDefense(world)
	self.footer = label(desk, touchEnabled and "Стик · движение       Захват и рывок справа" or
		"WASD / стрелки  ·  движение         F / ЛКМ  ·  сцепление         ПРОБЕЛ  ·  рывок", 24, 590, 790, 26, 13, C.muted)
	self.dodge = label(desk, "РЫВОК ГОТОВ", 797, 590, 130, 26, 12, C.green, true, true)

	local bossHud = frame(arena, "BossHealth", C.background, 273, 15, 354, 53)
	bossHud.ZIndex = 21
	bossHud.BackgroundTransparency = 0.11
	outlined(bossHud, C.border)
	self.bossName = label(bossHud, "АМЁБА", 9, 3, 336, 22, 15, C.pink, true, true)
	self.bossFill = frame(bossHud, "Health", C.pink, 8, 29, 338, 5)
	self.bossCue = label(bossHud, "", 8, 34, 338, 16, 11, C.muted, true, true)
	self.bossHud = bossHud
	bossHud.Visible = false
	self.marker = label(arena, "▲", 0, 0, 28, 28, 19, C.pink, true, true)
	self.marker.AnchorPoint = HALF
	self.marker.ZIndex = 24
	self.marker.Visible = false

	self.bacterium = frame(arena, "bacterium", C.arena, 0, 0, 0, 0)
	self.bacterium.BackgroundTransparency = 1
	self.bacterium.AnchorPoint = HALF
	self.bacterium.ZIndex = 12
	self.swimmer = Bacterium.new(self.bacterium)
	self.bacterium.Visible = false
	self.cell = sprite(world, "cell", 12)
	self.cell.Visible = false
	self.mini = MiniVisual.new(world)
	self.miniEffects = MiniEffects.new(world)
	self.amoeba = ColonyVisual.new(world, "Amoeba")
	self.fragments = {}
	self.playerRing, self.playerRingStroke = ring(world, "PlayerOutline", C.green)
	self.contactBar = frame(world, "ContactTime", C.green, 0, 0, 0, 3)
	self.contactBar.AnchorPoint = HALF
	self.contactBar.Visible = false
	self.contactBar.ZIndex = 15

	local dim = frame(arena, "Dim", C.background, 0, 0, Config.width, Config.height)
	dim.BackgroundTransparency = 0.34
	dim.ZIndex = 30
	self.dim = dim
	self.result = card(dim, "RunState", 244)
	self.result.Visible = true
	self.resultBacterium = frame(self.result, "bacterium", C.panel, 0, 0, 0, 0)
	self.resultBacterium.BackgroundTransparency = 1
	self.resultBacterium.AnchorPoint = HALF
	self.resultBacterium.ZIndex = 2
	self.portrait = Bacterium.new(self.resultBacterium)
	self.resultCell = sprite(self.result, "cell", 2)
	self.resultCell.Visible = false
	drawSprite(self.resultBacterium, Vector2.new(300, 46), 80, 65)
	drawSprite(self.resultCell, Vector2.new(289, 49), 64, 56)
	self.resultTitle = label(self.result, "МИКРОМИР", 25, 81, 528, 46, 37, C.text, true, true)
	self.resultText = label(self.result, "Подключение к арене…", 26, 129, 526, 43, 16, C.muted, true)
	self.resultText.TextWrapped = true
	self.start = button(self.result, "НАЧАТЬ ЗАБЕГ", 166, 185, 246, 40)
	self.start.Visible = false
	self.skillCard = card(dim, "SkillChoice", 298)
	label(self.skillCard, "ВЫБЕРИ НАВЫК", 22, 18, 534, 37, 28, C.text, true, true)
	label(self.skillCard, "Навык действует до конца забега", 22, 60, 534, 22, 15, C.muted, true)
	self.skillButtons = {}
	for index, skill in ipairs(Config.skills) do
		local choice = button(self.skillCard, "", 33, 99 + 60 * (index - 1), 512, 49)
		choice.Name = skill.name
		choice.BackgroundColor3 = C.grid
		outlined(choice, C.border)
		label(choice, tostring(index), 15, 0, 31, 49, 16, C.green, true, true)
		label(choice, skill.name, 55, 1, 425, 25, 16, C.text, false, true)
		label(choice, skill.description, 55, 24, 425, 19, 13, C.muted)
		self.skillButtons[index] = choice
	end
	if touchEnabled then
		self:makeTouchControls()
	end
	return self
end

function ArenaView:makeTouchControls()
	local touch = frame(self.root, "Touch", C.background, 0, 0, 0, 0)
	touch.Size = UDim2.fromScale(1, 1)
	touch.BackgroundTransparency = 1
	touch.ZIndex = 40
	touch.Visible = false
	self.touch = touch
	local stick = frame(touch, "Thumbstick", C.panel, 0, 0, 100, 100)
	stick.Position = UDim2.new(0, 19, 1, -16)
	stick.AnchorPoint = Vector2.new(0, 1)
	stick.Active = true
	rounded(stick)
	outlined(stick, C.border)
	self.stick = stick
	self.thumb = frame(stick, "Thumb", C.green, 50, 50, 39, 39)
	self.thumb.AnchorPoint = HALF
	self.thumb.BackgroundTransparency = 0.17
	rounded(self.thumb)
	self.touchGrab = button(touch, "ЗАХВАТ", 0, 0, 78, 56)
	self.touchGrab.Position = UDim2.new(1, -18, 1, -27)
	self.touchGrab.AnchorPoint = Vector2.new(1, 1)
	self.touchGrab.TextSize = 14
	self.touchDodge = button(touch, "РЫВОК", 0, 0, 78, 56)
	self.touchDodge.Position = UDim2.new(1, -109, 1, -27)
	self.touchDodge.AnchorPoint = Vector2.new(1, 1)
	self.touchDodge.BackgroundColor3 = C.muted
end

local objectives = {
	intro = "Бактерия · капля воды",
	grow = "Лови зелёных. Сцепляйся с хищником, когда он выдохнется.",
	skill = "Масса накоплена · выбери навык",
	boss = "Уклоняйся. Сцепляйся с открытым ядром после атаки.",
	consume = "Амёба повержена. Подплыви к ядру и нажми захват.",
	dead = "Забег окончен",
	won = "Новая форма · клетка с ядром",
}

local bossCues = {
	arrive = "ПРИБЛИЖАЕТСЯ",
	chase = "СЛЕДИТ ЗА ТОБОЙ",
	transform = "МЕМБРАНА МЕНЯЕТ ФОРМУ",
	fracture = "ПАНЦИРЬ ЛОПАЕТСЯ · ДЕЛЕНИЕ",
	split = "ДОЧЕРНИЕ КЛЕТКИ · ЛОВИ ПО ОДНОЙ",
	stagger = "ЯДРО ОТКРЫТО · СЦЕПЛЕНИЕ",
	defeated = "ПОДПЛЫВИ И ПОГЛОТИ",
}

function ArenaView:applyFood(food, reset)
	-- Recycle by species so a slot never accumulates six hidden creatures.
	for _, visual in pairs(self.food) do visual.datum = nil end
	for _, datum in ipairs(food) do
		local skin = datum.species or "food"
		local visual = self.food[datum.id]
		if visual and visual.skin ~= skin then
			visual.current.item.Visible = false
			table.insert(self.foodPool[visual.skin], visual)
			visual = nil
		end
		if not visual then
			self.foodPool[skin] = self.foodPool[skin] or {}
			visual = table.remove(self.foodPool[skin])
			if not visual then
				local current
				if datum.hunter then
					current = HunterVisual.new(self.world, skin)
				elseif datum.species then
					current = PreyVisual.new(self.world, skin)
				else
					current = { item = sprite(self.world, skin, 8) }
				end
				visual = { current = current, skin = skin }
			end
			visual.point, visual.reset = datum.position, true
			self.food[datum.id] = visual
		end
		if reset or (datum.position - visual.point).Magnitude > 118 then
			visual.point, visual.reset = datum.position, true
		end
		visual.datum = datum
		visual.current.item.Visible = true
	end
	for id, visual in pairs(self.food) do
		if not visual.datum then
			visual.current.item.Visible = false
			self.food[id] = nil
			table.insert(self.foodPool[visual.skin], visual)
		end
	end
end

function ArenaView:applyFragments(fragments, reset)
	for index, fragment in ipairs(fragments) do
		local visual = self.fragments[index]
		if not visual then
			visual = ColonyVisual.new(self.world, "Daughter")
			self.fragments[index] = visual
		end
		if reset or visual.id ~= fragment.id then
			visual.point = fragment.position
			visual.id = fragment.id
		end
		visual.data = fragment
		visual.item.Visible = true
	end
	for index = #fragments + 1, #self.fragments do
		local visual = self.fragments[index]
		visual.data = nil
		visual.item.Visible = false
	end
end

local PREDICTION_LIMIT = 0.22

function ArenaView:samplePosition(state, reset)
	self.live = state.mode == "grow" or state.mode == "boss" or state.mode == "consume"
	self.sinceSample = 0
	if reset or not self.live or self.state.mode == "skill"
		or (state.position - self.playerPoint).Magnitude > 125 then
		self.playerPoint = state.position
		self.motionTime = state.time
		self.correction = Vector2.zero
		self.localFacing = state.facing
		return
	end

	-- Compare positions at the same simulation time, even if a packet arrives late.
	local age = self.motionTime - state.time
	if math.abs(age) > PREDICTION_LIMIT then
		self.motionTime = state.time
		age = 0
	end
	local velocity = Space.swimVelocity(state.move, state.skill, state.contact)
	if state.dash then
		velocity = state.facing * Config.dashSpeed
		age = math.min(age, state.dashRemaining)
	end
	local predicted = Space.inside(state.position + velocity * age, state.radius)
	self.correction = predicted - self.playerPoint
end

function ArenaView:moveCamera(dt, input)
	local state = self.state
	if self.live then
		local step = math.clamp(PREDICTION_LIMIT - self.sinceSample, 0, dt)
		local direction = input or state.move
		local velocity = Space.swimVelocity(direction, state.skill, state.contact)
		local dashTime = math.clamp(state.dashRemaining - self.sinceSample, 0, step)
		local delta = state.facing * (Config.dashSpeed * dashTime) + velocity * (step - dashTime)
		if dashTime > 0 then
			self.localFacing = state.facing
		elseif velocity ~= Vector2.zero then
			self.localFacing = velocity.Unit
		elseif not input then
			self.localFacing = state.facing
		end

		-- An old server direction must never pull against a fresh turn or stop.
		local adjust = Vector2.zero
		if state.dash or (direction - state.move).Magnitude < 0.05 then
			adjust = self.correction * (1 - math.exp(-10 * step))
			local limit = (state.dash and 180 or 40) * step
			if adjust.Magnitude > limit then
				adjust = adjust.Unit * limit
			end
			self.correction -= adjust
		end
		self.playerPoint = Space.inside(self.playerPoint + delta + adjust, state.radius)
		self.motionTime += step
		self.sinceSample += dt
	end
	self.camera = Space.cameraOrigin(self.playerPoint)
	self.world.Position = Space.viewportPosition(-self.camera)
end

function ArenaView:apply(state)
	local mode = state.mode
	local now = os.clock()
	local reset = not self.state or state.run ~= self.state.run
	if reset then
		self.lastHintId = nil
		self.releaseUntil = 0
		self.appearanceMass = state.mass
		self.swimmer:reset()
		self.fedAt = -math.huge
	elseif state.mass > self.state.mass then
		self.fedAt = now
	end
	if state.effect and state.effect.id ~= self.lastHintId then
		self.lastHintId = state.effect.id
		if state.effect.kind == "release" then
			self.releaseUntil = now + 0.68
		end
	end
	if self.mode ~= mode and mode == "won" then
		self.wonAt = now
	end
	self:samplePosition(state, reset)
	if state.boss and (reset or not self.state.boss or self.state.boss.id ~= state.boss.id) then
		self.bossPoint = state.boss.position
	end
	self.state = state
	self.mode = mode
	self.location.Text = mode == "intro" and "МИКРОМИР" or WaterScape.habitatName(state.position)
	self.terrain.Text = WaterScape.terrainName(state.position)
	self.objective.Text = objectives[mode]
	if mode == "grow" and state.skill then
		self.objective.Text = string.format("МИНИ-БОССЫ  %d/%d   ·   Нужно %d массы для амёбы", state.minibosses, Config.minibossGoal, Config.amoebaMass)
	end
	if mode == "grow" then
		for _, prey in ipairs(state.food) do
			if prey.defendingAt then
				self.objective.Text = prey.state == "rest" and "Защита спала. Подплыви и поглоти добычу."
					or "Янтарный замах! Уклоняйся или пройди рывком сквозь добычу."
				break
			end
		end
	end
	if now < self.releaseUntil then
		self.objective.Text = "Сцепление прервано атакой противника"
	end
	local massGoal = state.skill and Config.amoebaMass or Config.skillMass
	self.mass.Text = string.format("МАССА  %02d/%02d", state.mass, massGoal)
	self.massFill.Size = UDim2.new(math.min(state.mass / massGoal, 1), 0, 1, 0)
	for index, heart in ipairs(self.hearts) do
		heart.Visible = index <= state.maxHealth
		heart.BackgroundColor3 = index <= state.health and C.red or C.border
	end
	self.dodge.Text = state.dodgeReady and "РЫВОК ГОТОВ" or "РЫВОК · ПАУЗА"
	self.dodge.TextColor3 = state.dodgeReady and C.green or C.muted
	if self.touch then
		self.touch.Visible = mode == "grow" or mode == "boss" or mode == "consume"
		local consume = state.boss and state.boss.state == "defeated"
		self.touchGrab.Text = consume and "ПОГЛОТИТЬ" or "ЗАХВАТ"
		self.touchGrab.TextSize = consume and 12 or 14
		self.touchDodge.Visible = mode ~= "consume"
		self.touchDodge.BackgroundColor3 = state.dodgeReady and C.green or C.muted
	end
	local boss = state.boss
	self.bossHud.Visible = boss ~= nil and mode ~= "dead"
	if boss then
		self.bossName.Text = boss.name .. ({ "", " · II", " · III" })[boss.phase]
		self.bossFill.Size = UDim2.fromOffset(math.round(338 * boss.health / boss.maxHealth), 5)
		self.bossCue.Text = bossCues[boss.state] or boss.attackName or ""
		self.bossCue.TextColor3 = boss.state == "stagger" and C.green or C.muted
	end
	self.skillCard.Visible = mode == "skill"
	self.result.Visible = mode == "intro" or mode == "dead" or mode == "won"
	self.resultCell.Visible = mode == "won"
	self.resultBacterium.Visible = mode ~= "won"
	self.start.Visible = self.result.Visible
	if mode == "intro" then
		self.resultTitle.Text = "МИКРОМИР"
		self.resultText.Text = "Исследуй каплю, переживи охоту хищников и доберись до амёбы."
		self.start.Text = "НАЧАТЬ ЗАБЕГ"
	elseif mode == "dead" then
		self.resultTitle.Text = "КЛЕТКА РАЗРУШЕНА"
		self.resultText.Text = "Следующий забег начинается с бактерии."
		self.start.Text = "С НАЧАЛА"
	elseif mode == "won" then
		self.resultTitle.Text = "ЭВОЛЮЦИЯ"
		self.resultText.Text = "Ты поглотил амёбу и стал клеткой с ядром."
		self.start.Text = "НОВЫЙ ЗАБЕГ"
	end
	self.dim.Visible = self.skillCard.Visible or self.result.Visible
	self:applyFood(state.food, reset)
	self:applyFragments(boss and boss.fragments or {}, reset)
	self.effects:apply(state, reset, now, self.playerPoint)
end

function ArenaView:render(dt, now, input)
	local state = self.state
	if not state then
		return
	end
	local alpha = 1 - math.exp(-22 * dt)
	local previousPoint = self.playerPoint
	self:moveCamera(dt, input)
	self.water:render(self.camera, self.playerPoint, now)
	local evolved = state.mode == "won"
	self.bacterium.Visible = not evolved
	self.cell.Visible = evolved
	local diameter = state.radius * 2
	if evolved then
		local breathing = math.sin(now * 8) * 2.4
		drawSprite(self.cell, self.playerPoint, diameter + 9 + breathing, diameter + 6 - breathing)
	else
		self.appearanceMass += (state.mass - self.appearanceMass) * (1 - math.exp(-6 * dt))
		local pulse = math.sin(math.pi * math.clamp((now - self.fedAt) / 0.32, 0, 1))
		local width = diameter + 12 + pulse * 3
		self.bacterium.Position = Space.viewportPosition(self.playerPoint - self.camera)
		self.bacterium.Size = UDim2.fromOffset(math.round(width), math.round(width * 27 / 33))
		local facing = self.effects:attackDirection(self.playerPoint, self.localFacing, now)
		local movement = self.playerPoint - previousPoint
		local direction = movement / math.max(movement.Magnitude, Config.swimSpeed * dt, 0.001)
		self.swimmer:render(dt, now, self.appearanceMass, facing, direction, now - self.effects.dashAt)
		if self.result.Visible then
			self.portrait:render(dt, now, self.appearanceMass, Vector2.new(1, 0), Vector2.zero, math.huge)
		end
	end
	self.playerRingStroke.Color = state.damage and C.red or C.green
	self.playerRingStroke.Transparency = evolved and 0.04 or 0.48
	if evolved and now - self.wonAt < 1.05 then
		self.dim.Visible = false
		drawCircle(self.playerRing, self.playerPoint, state.radius + 3 + (now - self.wonAt) * 52)
	else
		self.dim.Visible = self.result.Visible or self.skillCard.Visible
		drawCircle(self.playerRing, self.playerPoint, state.radius + 3)
	end
	self.playerRing.BackgroundTransparency = state.damage and 0.43 or 0.92
	self.playerRing.Visible = state.damage or evolved
	self.contactBar.Visible = state.contact ~= nil
	if state.contact then
		self.contactBar.Position = UDim2.fromOffset(self.playerPoint.X, self.playerPoint.Y - state.radius - 10)
		self.contactBar.Size = UDim2.fromOffset(36 * state.contact.progress, 3)
	end
	local elapsed = self.live and math.min(self.sinceSample, PREDICTION_LIMIT) or 0
	local clock = state.time + elapsed
	self.preyDefense.root.Visible = false
	for _, visual in pairs(self.food) do
		local datum = visual.datum
		visual.point = visual.point:Lerp(datum.position, alpha)
		if datum.hunter then
			if datum.state ~= "roam" then visual.point = datum.position end
			visual.current:render(datum, visual.point, dt, clock, visual.reset)
		elseif datum.species then
			if datum.defendingAt then
				visual.point = datum.position
				PreyVisual.drawDefense(self.preyDefense, datum, clock)
			end
			visual.current:render(datum, visual.point, dt, elapsed, clock, visual.reset)
		else
			drawSprite(visual.current.item, visual.point, datum.radius * 2.7, datum.radius * 2.18)
		end
		visual.reset = false
	end
	self.amoeba.item.Visible = false
	self.marker.Visible = false
	local boss = state.boss
	self.mini.item.Visible = false
	local bodyPoint = self.miniEffects:render(state.hazards, clock)
	for _, visual in ipairs(self.fragments) do
		local fragment = visual.data
		if fragment then
			visual.point = fragment.state == "chase" and visual.point:Lerp(fragment.position, alpha) or fragment.position
			visual:child(fragment, visual.point, clock, elapsed)
		end
	end
	if boss then
		self.bossPoint = self.bossPoint:Lerp(boss.position, alpha)
		if boss.state ~= "split" then
			if boss.state ~= "chase" then self.bossPoint = bodyPoint or boss.position end
			if boss.kind == "amoeba" then
				self.amoeba:boss(boss, self.bossPoint, clock, elapsed)
			else
				self.mini:render(boss, self.bossPoint, clock, elapsed)
			end
		end
		local screen = self.bossPoint - self.camera
		local target = Vector2.new(math.clamp(screen.X, 19, Config.width - 19), math.clamp(screen.Y, 19, Config.height - 19))
		if target ~= screen then
			local bearing = screen - target
			drawSprite(self.marker, target, 26, 26)
			self.marker.Rotation = math.deg(math.atan2(bearing.Y, bearing.X)) + 90
			self.marker.Visible = true
		end
	end
	self.effects:render(self.playerPoint, state, now)
end

return ArenaView
