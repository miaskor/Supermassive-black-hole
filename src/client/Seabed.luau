local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.ArenaConfig)
local Map = require(Shared.SeabedMap)
local Space = require(Shared.ArenaSpace)

local Seabed = {}
Seabed.__index = Seabed

local STRIP = 4
local STRIPS = math.ceil(Config.width / STRIP) + 2
local TILE = 32
local COLUMNS = math.ceil(Config.width / TILE) + 2
local ROWS = math.ceil(Config.height / TILE) + 2
local SAND = Color3.fromHex("8e7c5e")
local WET_SAND = Color3.fromHex("5d6656")
local LOWER_SAND = Color3.fromHex("776a56")
local CLAY = Color3.fromHex("554b48")
local DARK_CLAY = Color3.fromHex("484348")
local SAND_GRAIN = Color3.fromHex("c5ad82")
local CLAY_GRAIN = Color3.fromHex("8d7770")
local SAND_RIPPLE = Color3.fromHex("554e3e")
local CLAY_STRIATION = Color3.fromHex("77645e")

local function tile(parent, name, size)
	local item = Instance.new("Frame")
	item.Name = name
	item.Size = size
	item.BorderSizePixel = 0
	item.Parent = parent
	return item
end

local function placeStrip(strip, column)
	local left = column * STRIP
	local x = left + STRIP / 2
	local shore = Map.shoreline(x)
	local clay = shore + Map.clayDepth(x)
	local top = math.floor(shore - 18)
	local height = Config.worldHeight + 2 - top
	local variation = math.noise(x / 175, 0.19) * 0.16 + 0.05
	local sand = SAND:Lerp(LOWER_SAND, math.clamp(variation, 0, 1))
	local function at(y)
		return (y - top) / height
	end
	strip.column = column
	strip.surface.Position = UDim2.fromOffset(left, top)
	strip.surface.Size = UDim2.fromOffset(STRIP, height)
	strip.gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, WET_SAND),
		ColorSequenceKeypoint.new(at(shore + 43), sand),
		ColorSequenceKeypoint.new(at(clay - 48), LOWER_SAND:Lerp(sand, 0.65)),
		ColorSequenceKeypoint.new(at(clay + 42), CLAY),
		ColorSequenceKeypoint.new(1, DARK_CLAY),
	})
	strip.gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(at(shore - 2), 0.62),
		NumberSequenceKeypoint.new(at(shore + 22), 0),
		NumberSequenceKeypoint.new(1, 0),
	})
end

function Seabed.new(parent)
	local self = setmetatable({ strips = {}, details = {} }, Seabed)
	self.root = tile(parent, "SeabedSurface", UDim2.fromOffset(Config.worldWidth, Config.worldHeight))
	self.root.BackgroundTransparency = 1
	self.root.ZIndex = 1
	for index = 1, STRIPS do
		local surface = tile(self.root, "SedimentStrip", UDim2.fromOffset(STRIP, 0))
		surface.BackgroundColor3 = Color3.new(1, 1, 1)
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		gradient.Parent = surface
		self.strips[index] = { surface = surface, gradient = gradient }
	end
	for row = 0, ROWS - 1 do
		for column = 0, COLUMNS - 1 do
			local grain = tile(self.root, "Grain", UDim2.fromOffset(2, 1))
			local ripple = tile(self.root, "SedimentStriation", UDim2.fromOffset(9, 1))
			grain.ZIndex = 2
			ripple.ZIndex = 2
			table.insert(self.details, { grain = grain, ripple = ripple })
		end
	end
	return self
end

function Seabed:render(camera)
	local cameraX, cameraY = camera.X, camera.Y
	self.root.Position = Space.viewportPosition(-camera)

	local firstStrip = math.floor(cameraX / STRIP)
	if firstStrip ~= self.firstStrip then
		self.firstStrip = firstStrip
		for column = firstStrip, firstStrip + STRIPS - 1 do
			local strip = self.strips[column % STRIPS + 1]
			if strip.column ~= column then
				placeStrip(strip, column)
			end
		end
	end

	local column = math.floor(cameraX / TILE)
	local row = math.floor(cameraY / TILE)
	if column == self.column and row == self.row then
		return
	end
	self.column, self.row = column, row
	-- Keep existing grains in world space. Only recycle the newly exposed edges.
	for index, detail in ipairs(self.details) do
		local gx = column + (index - 1 - column) % COLUMNS
		local gy = row + (math.floor((index - 1) / COLUMNS) - row) % ROWS
		if detail.gx == gx and detail.gy == gy then
			continue
		end
		detail.gx, detail.gy = gx, gy
		local hash = (gx * 173 + gy * 97 + gx * gy * 31) % 521
		local x, y = gx * TILE + 3 + hash % 25, gy * TILE + 4 + math.floor(hash / 7) % 24
		local depth = y - Map.shoreline(x)
		local clayDepth = Map.clayDepth(x)
		local sand = depth < clayDepth
		local shoreFade = math.clamp((depth - 16) / 30, 0, 1)
		local soilFade = 0.45 + 0.55 * math.clamp(math.abs(depth - clayDepth) / 30, 0, 1)
		local opacity = shoreFade * soilFade
		detail.grain.Visible = opacity > 0 and hash % 4 ~= 0
		detail.ripple.Visible = opacity > 0 and hash % 3 == 0
		detail.grain.Position = UDim2.fromOffset(x, y)
		detail.grain.BackgroundColor3 = sand and SAND_GRAIN or CLAY_GRAIN
		detail.grain.BackgroundTransparency = 1 - opacity * 0.44
		detail.ripple.Position = UDim2.fromOffset(x - 5, y + 3)
		detail.ripple.Size = UDim2.fromOffset(sand and 8 + hash % 15 or 5 + hash % 10, 1)
		detail.ripple.BackgroundColor3 = sand and SAND_RIPPLE or CLAY_STRIATION
		detail.ripple.BackgroundTransparency = 1 - opacity * 0.30
	end
end

return Seabed
