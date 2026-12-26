local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.ArenaConfig)
local Space = require(Shared.ArenaSpace)
local PixelArt = require(script.Parent.PixelArt)

local MembraneEffects = {}
MembraneEffects.__index = MembraneEffects

local edge = Color3.fromHex("134552")
local teal = Color3.fromHex("45cbb2")
local highlight = Color3.fromHex("e3ffcd")
local palette = {
	feed = Color3.fromHex("9ce9bd"), drain = Color3.fromHex("ccfbd0"),
	hit = Color3.fromHex("ff829d"), molt = Color3.fromHex("eb87b5"),
	divide = Color3.fromHex("cde49e"), release = Color3.fromHex("f9aa90"),
}

local function makePixels(parent, name, count, z)
	local pixels = {}
	for i = 1, count do
		local item = Instance.new("Frame")
		item.Name = name
		item.BorderSizePixel = 0
		item.AnchorPoint = Vector2.new(0.5, 0.5)
		item.ZIndex = z
		item.Visible = false
		item.Parent = parent
		pixels[i] = item
	end
	return pixels
end

local function hide(pixels)
	for _, item in ipairs(pixels) do
		item.Visible = false
	end
end

local function draw(item, point, size, color, transparency)
	item.Position = UDim2.fromOffset(math.round(point.X), math.round(point.Y))
	item.Size = UDim2.fromOffset(size, size)
	item.BackgroundColor3 = color
	item.BackgroundTransparency = transparency
	item.Visible = true
end

function MembraneEffects.new(parent)
	local self = setmetatable({
		bond = makePixels(parent, "MembraneBond", 36, 11),
		lining = makePixels(parent, "MembraneLining", 36, 10),
		lobes = { PixelArt.create(parent, "graspLobe"), PixelArt.create(parent, "graspLobe", true) },
		wake = makePixels(parent, "DashWake", 66, 7),
		sparks = makePixels(parent, "DashSpark", 14, 8),
		dashAt = -math.huge,
		bursts = {},
	}, MembraneEffects)
	for _, lobe in ipairs(self.lobes) do
		lobe.Visible = false
		lobe.ZIndex = 13
	end
	for index = 1, 3 do
		self.bursts[index] = { pixels = makePixels(parent, "MembraneFragments", 13, 14) }
	end
	return self
end

function MembraneEffects:apply(state, reset, now, player)
	local event = state.effect
	if reset then
		self.dashAt = -math.huge
		self.dashing = false
		self.grabId = 0
		self.lash = nil
		self.lastEvent = nil
		for _, burst in ipairs(self.bursts) do
			burst.started = nil
			hide(burst.pixels)
		end
	end
	if state.dash and not self.dashing then
		self.dashAt = now
		self.origin = player
		self.direction = state.facing
		self.travel = 0
	end
	self.dashing = state.dash
	if state.dash or state.mode == "dead" or state.mode == "won" or state.mode == "skill" then
		self.lash = nil
	elseif state.grabId ~= self.grabId then
		self.lash = { started = now, direction = state.facing, contact = state.contact }
	elseif self.lash and self.lash.contact and not self.lash.ended then
		if state.contact then
			self.lash.contact = state.contact
		else
			self.lash.ended = now
			self.lash.broken = event and event.id ~= self.lastEvent and event.kind == "release"
		end
	end
	self.grabId = state.grabId
	if event and event.id ~= self.lastEvent then
		self.lastEvent = event.id
		local color = palette[event.kind]
		if color then
			local burst = self.bursts[(event.id - 1) % #self.bursts + 1]
			burst.started = now
			burst.position = event.position
			burst.color = color
			burst.radius = event.kind == "molt" and 95 or (event.kind == "divide" and 48 or 28)
			burst.duration = event.kind == "molt" and 0.87 or 0.32
		end
	end
end

function MembraneEffects:attackDirection(player, facing, now)
	local lash = self.lash
	if not lash then
		return facing
	end
	if (lash.ended and now - lash.ended >= 0.13) or (not lash.contact and now - lash.started >= 0.19) then
		self.lash = nil
		return facing
	end
	if lash.contact then
		lash.direction = Space.unitOr(lash.contact.position - player, lash.direction)
	end
	return lash.direction
end

function MembraneEffects:renderLash(player, state, now)
	local lash = self.lash
	if not lash then
		if self.bond[1].Visible then
			hide(self.bond)
			hide(self.lining)
			hide(self.lobes)
		end
		return
	end
	local age = now - lash.started
	local direction = lash.direction
	local normal = Vector2.new(-direction.Y, direction.X)
	local reach = state.mode == "consume" and Config.coreReach or Config.grabReach
	local origin = player + direction * (state.radius - 1)
	local contact = lash.contact
	if contact then
		reach = math.max(3, (contact.position - origin).Magnitude - contact.radius * 0.83)
	end
	local extension = 1 - (1 - math.clamp(age / 0.105, 0, 1)) ^ 2
	local retract = lash.ended and math.clamp((now - lash.ended) / 0.13, 0, 1) or 0
	if not contact then
		retract = math.clamp((age - 0.09) / 0.10, 0, 1)
	end
	local length = reach * extension * (1 - retract * retract)
	local tip = origin + direction * length
	local curl = math.min(length * 0.18, 12) * (1 - extension * 0.72)
	local pulse = 1 - math.clamp((age - 0.11) / 0.21, 0, 1)
	for index, item in ipairs(self.bond) do
		local t = (index - 1) / (#self.bond - 1)
		local bend = math.sin(math.pi * t) * math.sin(t * 5 - age * 23) * curl
		local point = origin:Lerp(tip, t) + normal * bend
		local swell = contact and math.max(0, 1 - math.abs(t - pulse) * 6) or 0
		local size = 4 + 5 * (1 - t) ^ 3 + 4 * swell
		local color = lash.broken and palette.release or teal:Lerp(highlight, 0.25 + 0.75 * swell)
		draw(self.lining[index], point, size + 2, edge, retract * 0.65)
		draw(item, point, size, color, retract * 0.5)
	end
	local angle = math.deg(math.atan2(direction.Y, direction.X))
	local grip = contact and math.clamp((age - 0.09) / 0.075, 0, 1) or 0
	for index, lobe in ipairs(self.lobes) do
		local side = index == 1 and -1 or 1
		local width = (9 + 12 * extension) * (1 - retract)
		local point = tip + direction * (width * 0.29) + normal * side * width * (0.32 - 0.15 * grip)
		lobe.Position = UDim2.fromOffset(point.X, point.Y)
		lobe.Size = UDim2.fromOffset(width, width / 2)
		lobe.Rotation = angle + side * (18 - 40 * grip)
		lobe.Visible = length > 2 and not lash.broken
	end
end

function MembraneEffects:renderDash(player, radius, now)
	local age = now - self.dashAt
	if age >= 0.4 then
		if self.wake[1].Visible then
			hide(self.wake)
			hide(self.sparks)
		end
		return
	end
	local direction = self.direction
	local normal = Vector2.new(-direction.Y, direction.X)
	local fade = math.clamp((age - 0.17) / 0.23, 0, 1)
	if age < 0.24 then
		self.travel = math.max(self.travel, (player - self.origin):Dot(direction))
	end
	-- Three tapering currents stay on the original course after a turn.
	for index, item in ipairs(self.wake) do
		local lane = math.floor((index - 1) / 22) - 1
		local t = ((index - 1) % 22) / 21
		local spread = lane * radius * (0.55 + 0.38 * math.sin(t * math.pi) + fade * 0.5)
		local distance = self.travel * (1 - t * (1 - fade) * (1 - 0.24 * math.abs(lane)))
		local point = self.origin + direction * distance + normal * spread
		local size = (lane == 0 and 11 or 6) * (1 - 0.74 * t)
		local color = lane == 0 and teal or highlight
		draw(item, point, size, color, 1 - (1 - fade) * (0.83 - 0.68 * t))
	end
	for index, item in ipairs(self.sparks) do
		local side = index % 2 == 0 and 1 or -1
		local spread = side * radius * (0.5 + age * (2 + index % 4))
		local point = self.origin + normal * spread + direction * (index * 4 - 75 * age)
		draw(item, point, index % 3 == 0 and 4 or 2, palette.feed, age / 0.4)
	end
end

function MembraneEffects:render(player, state, now)
	self:renderLash(player, state, now)
	self:renderDash(player, state.radius, now)
	for _, burst in ipairs(self.bursts) do
		if burst.started then
			local progress = (now - burst.started) / burst.duration
			if progress >= 1 then
				burst.started = nil
				hide(burst.pixels)
			else
				for index, item in ipairs(burst.pixels) do
					local angle = index * 2.4
					local radius = (0.25 + 0.75 * progress) * burst.radius * (0.46 + (index % 5) * 0.135)
					local point = burst.position + Vector2.new(math.cos(angle), math.sin(angle)) * radius
					draw(item, point, index % 4 == 0 and 5 or 3, burst.color, progress * 0.87)
				end
			end
		end
	end
end

return MembraneEffects
