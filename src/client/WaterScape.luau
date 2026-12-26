local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.ArenaConfig)
local Space = require(Shared.ArenaSpace)
local SeabedMap = require(Shared.SeabedMap)
local PixelArt = require(script.Parent.PixelArt)
local Seabed = require(script.Parent.Seabed)

local WaterScape = {}
WaterScape.__index = WaterScape

local zones = {
	{ title = "КОРАЛЛОВЫЙ РИФ", lo = 0, hi = Config.reefEnd, top = "393551", bottom = "181e38",
		plant = "coral", poses = 3, rock = "reef", motes = "b47d9e" },
	{ title = "ЗАРОСЛИ", lo = Config.reefEnd, hi = Config.abyssStart, top = "24505c", bottom = "142b37",
		plant = "kelp", poses = 4, rock = "reef", motes = "80b6a5" },
	{ title = "БЕЗДНА", lo = Config.abyssStart, hi = Config.worldWidth, top = "252b49", bottom = "0e152c",
		plant = "frond", poses = 1, rock = "crag", motes = "7c87bd" },
}

for _, zone in ipairs(zones) do
	zone.top = Color3.fromHex(zone.top)
	zone.bottom = Color3.fromHex(zone.bottom)
	zone.motes = Color3.fromHex(zone.motes)
end

local function getZone(x)
	if x < zones[1].hi then
		return zones[1]
	elseif x < zones[2].hi then
		return zones[2]
	end
	return zones[3]
end

function WaterScape.habitatName(position)
	return getZone(position.X).title
end

local terrainNames = { water = "ОТКРЫТАЯ ВОДА", sand = "ПЕСЧАНОЕ ДНО", clay = "ГЛИНИСТОЕ ДНО" }

function WaterScape.terrainName(position)
	return terrainNames[SeabedMap.material(position.X, position.Y)]
end

local function block(parent, name, color, position, size, transparency)
	local item = Instance.new("Frame")
	item.Name = name
	item.BackgroundColor3 = color
	item.BackgroundTransparency = transparency
	item.BorderSizePixel = 0
	item.Position = UDim2.fromOffset(position.X, position.Y)
	item.Size = UDim2.fromOffset(size.X, size.Y)
	item.Parent = parent
	return item
end

local function invisible(parent, name, size, z)
	local item = block(parent, name, Color3.new(), Vector2.zero, size, 1)
	item.ZIndex = z
	return item
end

local function place(item, position)
	item.Position = Space.viewportPosition(position)
end

function WaterScape.new(arena)
	local self = setmetatable({ scenery = {}, motes = {} }, WaterScape)
	local viewSize = Vector2.new(Config.width, Config.height)
	local base = block(arena, "WaterColor", Color3.new(1, 1, 1), Vector2.zero, viewSize, 0)
	base.ZIndex = 0
	self.light = Instance.new("UIGradient")
	self.light.Rotation = 69
	self.light.Parent = base
	self.seabed = Seabed.new(arena)
	self.far = invisible(arena, "SubstrateRocks", viewSize, 2)
	self.near = invisible(arena, "SeabedLife", viewSize, 3)
	self.drift = invisible(arena, "WaterParticles", viewSize, 4)
	local random = Random.new(238)
	for zoneIndex, zone in ipairs(zones) do
		for i = 1, 24 do
			local x = random:NextNumber(zone.lo + 22, zone.hi - 22)
			local y = random:NextNumber(SeabedMap.shoreline(x) + 80, Config.worldHeight)
			local width = random:NextInteger(66, zoneIndex == 3 and 190 or 135)
			local parent = invisible(self.far, "DistantRock", Vector2.new(width, width * 0.53), 1)
			table.insert(self.scenery, { parent = parent, point = Vector2.new(x, y), width = width, artName = zone.rock })
		end
		for i = 1, 29 do
			local x = random:NextNumber(zone.lo + 26, zone.hi - 26)
			local y = random:NextNumber(SeabedMap.shoreline(x) + 34, Config.worldHeight - 22)
			local plant = i % 4 ~= 0 and zoneIndex ~= 3
			local width = random:NextInteger(34, plant and 94 or 102)
			local name = plant and zone.plant or zone.rock
			local count = plant and i % 3 == 0 and zone.poses or 1
			local parent = invisible(self.near, plant and "MarinePlant" or "SeabedRock",
				Vector2.new(width, width * (plant and 0.96 or 0.54)), 2)
			local foot = width * (plant and 0.9 or 0.49)
			for step = 1, 3 do
				block(parent, "ContactShadow", Color3.fromHex("292b30"),
					Vector2.new(width * 0.13 + 4 * step, foot - 6 + step * 3), Vector2.new(width * 0.66 - step * 8, 3), 0.36)
			end
			table.insert(self.scenery, {
				parent = parent, point = Vector2.new(x, y), width = width,
				artName = plant and zone.poses > 1 and name .. "1" or name,
				basePose = plant and zone.poses > 1 and name or nil, count = count,
				phase = random:NextNumber(0, 7),
			})
		end
	end
	for index = 1, 63 do
		local size = index % 8 == 0 and 3 or 2
		local item = block(self.drift, "Sediment", zones[2].motes, Vector2.zero, Vector2.new(size, size), 0.65)
		self.motes[index] = {
			item = item,
			origin = Vector2.new(random:NextNumber(0, Config.width), random:NextNumber(0, Config.height)),
			phase = random:NextNumber(0, 7), depth = random:NextNumber(0.35, 0.7),
		}
	end
	return self
end

function WaterScape:render(camera, focus, now)
	self.seabed:render(camera)
	local lightStep = math.floor(focus.X / 14)
	if lightStep ~= self.lightStep then
		self.lightStep = lightStep
		local left, right = zones[1], zones[2]
		if focus.X > (Config.reefEnd + Config.abyssStart) / 2 then
			left, right = zones[2], zones[3]
		end
		local weight = math.clamp((focus.X - left.hi + 165) / 330, 0, 1)
		self.light.Color = ColorSequence.new(left.top:Lerp(right.top, weight), left.bottom:Lerp(right.bottom, weight))
		self.tint = left.motes:Lerp(right.motes, weight)
	end
	for _, detail in ipairs(self.scenery) do
		local point = detail.point - camera
		local visible = point.X > -detail.width and point.X < Config.width + detail.width
			and point.Y > -detail.width and point.Y < Config.height + detail.width
		detail.parent.Visible = visible
		if visible then
			place(detail.parent, point)
			if not detail.poses then
				detail.poses = { PixelArt.create(detail.parent, detail.artName) }
				detail.activePose = 1
			end
			if detail.basePose then
				local index = math.floor(now * 2.7 + detail.phase) % detail.count + 1
				if index ~= detail.activePose then
					detail.poses[detail.activePose].Visible = false
					if not detail.poses[index] then
						detail.poses[index] = PixelArt.create(detail.parent, detail.basePose .. index)
					end
					detail.poses[index].Visible = true
					detail.activePose = index
				end
				detail.poses[index].Rotation = math.sin(now * 0.82 + detail.phase) * 4
			end
		end
	end
	for _, mote in ipairs(self.motes) do
		local flow = math.sin(now * 0.42 + mote.phase) * 17
		local x = (mote.origin.X - camera.X * mote.depth + flow) % (Config.width + 10) - 5
		local y = (mote.origin.Y - camera.Y * mote.depth + now * mote.depth * 5) % (Config.height + 10) - 5
		place(mote.item, Vector2.new(x, y))
		mote.item.BackgroundColor3 = self.tint
	end
end

return WaterScape
