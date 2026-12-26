local Config = require(game:GetService("ReplicatedStorage").Shared.ArenaConfig)
local PixelArt = require(script.Parent.PixelArt)
local FluidMembrane = require(script.Parent.FluidMembrane)

local Bacterium = {}
Bacterium.__index = Bacterium

-- Coordinates are in the body's 33 × 27 pixel grid. The tail extends past its bounds.
local function point(x, y)
	return UDim2.fromScale(x / 33, y / 27)
end

local function pixel(parent, name, color, size, z)
	local part = Instance.new("Frame")
	part.Name = name
	part.AnchorPoint = Vector2.new(0.5, 0.5)
	part.BorderSizePixel = 0
	part.Size = point(size, size)
	part.BackgroundColor3 = Color3.fromHex(color)
	part.ZIndex = z
	part.Parent = parent
	return part
end

local function makeTail(parent, length)
	local tail = {}
	for index = 1, length do
		local size = index <= length / 2 and 2 or 1.5
		local rim = pixel(parent, "FlagellumEdge", "144855", size + 1.2, 1)
		local core = pixel(parent, "Flagellum", index == length and "e5ffbd" or "71f0bc", size, 2)
		tail[index] = { rim = rim, core = core }
	end
	return tail
end

local function wave(tail, extent, phase, spread, amplitude, membrane, stem)
	local count = math.round(#tail * extent)
	local normal = Vector2.new(-stem.Y, stem.X)
	local root = -stem * 0.87 + normal * (spread / 18)
	local base = membrane:offset(root.X, root.Y)
	for index, segment in ipairs(tail) do
		local visible = index <= count
		segment.rim.Visible = visible
		segment.core.Visible = visible
		if visible then
			local t = index / #tail
			local sway = math.sin(phase - t * 5.2) * amplitude * t
			local p = base - stem * (index * 1.13) + normal * (spread * t + sway)
			local position = point(16.5 + p.X, 13.5 + p.Y)
			segment.rim.Position = position
			segment.core.Position = position
		end
	end
end

local function detail(parent, name, x, y)
	local art = PixelArt.create(parent, name)
	art.Position = point(x, y)
	art.ZIndex = 4
	return art
end

function Bacterium:reset()
	self.stem = Vector2.new(1, 0)
	self.dashAxis = self.stem
	self.phase = 0
	self.motion = Vector2.zero
	self.current = Vector2.zero
end

function Bacterium.new(parent)
	local self = setmetatable({ parent = parent, rows = {} }, Bacterium)
	self:reset()
	self.tail = makeTail(parent, 16)
	self.upper = makeTail(parent, 11)
	self.lower = makeTail(parent, 12)
	self.body = PixelArt.create(parent, "bacterium", false, self.rows)
	self.membrane = FluidMembrane.new(self.rows)
	self.body.ZIndex = 3
	self.nucleoid = detail(self.body, "nucleoid", 16.5, 13)
	self.nucleoid.ZIndex = 2
	self.flecks = {
		pixel(self.body, "Fleck", "d2ffc5", 1.6, 3),
		pixel(self.body, "Fleck", "20988c", 1.5, 3),
		pixel(self.body, "Fleck", "a6ffb5", 1.4, 3),
	}
	self.granules = {
		detail(self.body, "nutrient", 25, 10),
		detail(self.body, "nutrient", 10, 19),
		detail(self.body, "nutrient", 18, 6),
	}
	self.glint = pixel(self.body, "Glint", "fffde4", 2, 5)
	return self
end

local function growth(mass, from, to)
	local t = math.clamp((mass - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end

function Bacterium:animateInterior(now, surge, drift)
	local cycle = now * 2.4
	local ripple = math.sin(cycle)
	local eddy = math.cos(cycle * 0.8)
	local skin = self.membrane
	local x = 16.5 + 0.76 * eddy + 1.65 * surge
	local y = 13 + 0.68 * ripple + 1.55 * drift
	self.nucleoid.Position = skin:point(x, y)
	local vertical = self.motion.Y ^ 2
	self.nucleoid.Size = point(15 + ripple * 0.65 - 2 * vertical, 10 - ripple * 0.45 + 1.6 * vertical)
	self.nucleoid.Rotation = 4 * math.sin(cycle * 0.7) + 10 * drift
	self.granules[1].Position = skin:point(25.5 + 0.8 * ripple + surge, 10.5 + 1.25 * eddy + 1.7 * drift)
	self.granules[2].Position = skin:point(10 - 1.1 * eddy + 1.5 * surge, 19.5 + 0.75 * ripple + drift)
	self.granules[3].Position = skin:point(18 + 1.4 * ripple + surge, 6 - 0.6 * eddy + drift * 0.6)
	self.flecks[1].Position = skin:point(8.5 + eddy + surge, 10 - 1.5 * ripple + drift)
	self.flecks[2].Position = skin:point(21 + 1.6 * eddy + surge, 19.5 + ripple + drift)
	self.flecks[3].Position = skin:point(15 + ripple + surge, 20.5 - 0.7 * eddy + drift)
	self.glint.Position = skin:point(10 + math.sin(now * 1.8) * 2, 4)
end

function Bacterium:render(dt, now, mass, facing, movement, dashAge)
	local dash = dashAge < Config.dashDuration
	-- The cytoplasm catches up more slowly than the membrane after a turn.
	self.motion = self.motion:Lerp(movement, 1 - math.exp(-15 * dt))
	self.current = self.current:Lerp(movement, 1 - math.exp(-4 * dt))
	local speed = self.motion.Magnitude
	self.phase += dt * (4 + 8 * speed + (dash and 8 or 0))
	-- Pass through the cell on a reversal instead of swinging in a semicircle.
	self.stem = self.stem:Lerp(facing, 1 - math.exp(-(dash and 30 or 9) * dt))
	if dash then self.dashAxis = facing end
	local lag = self.current - self.motion

	-- Overlapping growth windows let new details emerge between meals.
	local early = growth(mass, Config.startMass, Config.skillMass)
	local middle = growth(mass, 12, 32)
	local late = growth(mass, 26, Config.amoebaMass + 8)

	local breath = math.sin(now * 3.6)
	local stretch = 0
	if dashAge < 0.34 then
		-- Compress at launch, taper during the burst, then rebound.
		stretch += -0.19 + 0.57 * growth(dashAge, 0.025, 0.09)
			- 0.48 * growth(dashAge, 0.14, 0.235) + 0.10 * growth(dashAge, 0.235, 0.34)
	end
	self.membrane:update(now, self.motion, self.current, self.dashAxis, stretch)
	self:animateInterior(now, math.clamp(lag.X, -1, 1), math.clamp(lag.Y, -1, 1))
	local amplitude = dash and 1.2 or 2.6 + speed * 1.4
	wave(self.tail, 0.68 + early * 0.2 + late * 0.12, self.phase, 0, amplitude, self.membrane, self.stem)
	wave(self.upper, middle, self.phase + 0.9, -6, amplitude * 0.62, self.membrane, self.stem)
	wave(self.lower, late, self.phase - 0.9, 6, amplitude * 0.62, self.membrane, self.stem)
	self.granules[1].Size = point(3 + early, 3 + early)
	self.granules[2].Size = point(4 * early, 4 * early)
	self.granules[3].Size = point(3 * late, 3 * late)
	self.glint.BackgroundTransparency = 0.4 - 0.38 * breath
end

return Bacterium
