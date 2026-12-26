local Attack = require(game:GetService("ReplicatedStorage").Shared.HunterAttack)
local PixelArt = require(script.Parent.PixelArt)

local Hunter = {}
Hunter.__index = Hunter

local ink = Color3.fromHex("34162e")
local wine = Color3.fromHex("a92b48")
local scarlet = Color3.fromHex("ff584d")
local rose = Color3.fromHex("ff6796")
local amber = Color3.fromHex("ffb046")
local ivory = Color3.fromHex("fff8ce")

local function part(parent, name, z, color)
	local pixel = Instance.new("Frame")
	pixel.Name = name
	pixel.AnchorPoint = Vector2.new(0.5, 0.5)
	pixel.BorderSizePixel = 0
	pixel.BackgroundColor3 = color or ink
	pixel.BackgroundTransparency = color and 0 or 1
	pixel.Size = UDim2.fromOffset(1, 1)
	pixel.ZIndex = z
	pixel.Parent = parent
	return pixel
end

local function place(item, x, y, width, height, angle)
	item.Position = UDim2.fromOffset(x, y)
	item.Size = UDim2.fromOffset(width, height)
	item.Rotation = angle or 0
end

local function angle(axis)
	return math.deg(math.atan2(axis.Y, axis.X))
end

local function segment(parent)
	return {
		rim = part(parent, "Rim", 1, ink),
		skin = part(parent, "Skin", 2, scarlet),
		shine = part(parent, "Shine", 3, ivory),
	}
end

local function link(s, a, b, width, color, highlight)
	local mid, delta = (a + b) * 0.5, b - a
	local length, rotation = delta.Magnitude + 1.2, angle(delta)
	place(s.rim, mid.X, mid.Y, length + 1.8, width + 2.4, rotation)
	place(s.skin, mid.X, mid.Y, length, width, rotation)
	s.skin.BackgroundColor3 = color
	place(s.shine, mid.X, mid.Y - width * 0.15, length * 0.8, width * 0.34, rotation)
	s.shine.BackgroundColor3 = highlight
end

function Hunter.new(parent, kind)
	local root = part(parent, kind, 9)
	local self = setmetatable({ item = root, kind = kind, fins = {}, tails = {}, motes = {} }, Hunter)
	self.body = PixelArt.create(root, kind)
	self.body.ZIndex = 5
	self.core = PixelArt.create(root, "hunterCore")
	self.core.ZIndex = 6
	self.pupil = part(root, "Pupil", 7, ivory)
	self.open = PixelArt.create(root, "exposedCore")
	self.open.ZIndex = 7
	local count = kind == "lancer" and 2 or (kind == "reaper" and 6 or 8)
	for i = 1, count do
		local fin = PixelArt.create(root, kind == "vortex" and "spiralPetal" or "hunterFin",
			kind ~= "vortex" and i % 2 == 0)
		fin.ZIndex = 4
		self.fins[i] = fin
	end
	if kind == "lancer" then
		for i = 1, 16 do self.tails[i] = segment(root) end
		for i = 1, 10 do self.motes[i] = part(root, "Current", 1, amber) end
	elseif kind == "reaper" then
		self.hook = PixelArt.create(root, "scythe")
		self.hook.ZIndex = 4
	end
	return self
end

-- A narrowing pair of swimming filaments folds against the body on launch.
local function lance(self, size, state, p, coil)
	local strike = state == "lunge"
	local stretch = strike and math.sin(p * math.pi) or 0
	local width = size * (2.47 - 0.48 * coil + 0.56 * stretch)
	local height = size * (1.45 + 0.34 * coil - 0.26 * stretch)
	place(self.body, 0, 0, width, height, 2 * math.sin(self.phase))
	for i, fin in ipairs(self.fins) do
		local side = i == 1 and -1 or 1
		local beat = math.sin(self.phase) * 0.08
		place(fin, -width * 0.21, side * height * (0.32 + beat + 0.04 * coil),
			size * 1.18, size * 0.72, side * (25 * coil + 8 * beat))
		local last = Vector2.new(-width * 0.3, side * 0.12 * size)
		for j = 1, 8 do
			local t = j / 8
			local wave = math.sin(self.phase - t * 5 + side * 0.61) * (strike and 0.08 or 0.35)
			local point = Vector2.new(-width * 0.3 - size * 1.55 * t,
				size * (wave * t + side * (0.14 + t * (0.13 + coil * 0.45))))
			link(self.tails[(i - 1) * 8 + j], last, point, size * (0.24 - 0.15 * t),
				wine:Lerp(scarlet, t), scarlet:Lerp(amber, t))
			last = point
		end
	end
	return width * 0.1, 0, size * 0.55
end

local function scuttle(self, size, state, p, coil)
	local swing = state == "attack" and math.sin(p * math.pi) or 0
	local lean = -11 * coil + 13 * swing
	place(self.body, 0, 0, size * (2.1 + swing * 0.2), size * (1.85 + coil * 0.2), lean)
	for i, fin in ipairs(self.fins) do
		local side = i % 2 == 1 and -1 or 1
		local pair = math.floor((i - 1) / 2)
		local stroke = math.sin(self.phase - pair * 1.62 + side * 0.85)
		place(fin, size * (pair * 0.53 - 0.58 + 0.11 * stroke),
			side * size * (0.67 - math.abs(pair - 1) * 0.13 + 0.11 * stroke),
			size * 1.09, size * (0.63 + coil * 0.14), side * (16 * stroke - pair * 19))
	end
	local lift = 0.08 * math.sin(self.phase) + coil * 0.35
	place(self.hook, size * 0.81, -size * (0.62 + lift), size * 1.52, size, -14 - coil * 32)
	return size * 0.22, size * 0.08, size * 0.65
end

local function bloom(self, size, coil)
	local pulse = math.sin(self.phase) * 0.07
	local diameter = size * (1.93 + pulse - 0.35 * coil)
	place(self.body, 0, 0, diameter, diameter, math.deg(self.spin))
	for i, fin in ipairs(self.fins) do
		local theta = i * math.pi / 4 + self.spin
		local reach = diameter * (0.43 + 0.04 * math.sin(self.phase + i * 1.6))
		place(fin, math.cos(theta) * reach, math.sin(theta) * reach, size * 1.12,
			size * 0.8, math.deg(theta) + 6 - 24 * coil)
	end
	return 0, 0, diameter * 0.38
end

local function current(self, d, state, p)
	local launch = state == "windup"
	local distance = d.target and d.origin and (d.target - d.origin).Magnitude or 0
	for i, mote in ipairs(self.motes) do
		mote.Visible = launch or state == "lunge"
		if not mote.Visible then continue end
		local t = (i - 1) / #self.motes
		local side = i % 2 == 0 and 1 or -1
		local length = launch and distance * (0.24 + 0.76 * p) or -distance * Attack.travel(p)
		local spread = launch and (1 - p) * 8 or t * 12
		place(mote, length * t, side * (2 + spread), 3 + 7 * (1 - t), 2 + (1 - t), 0)
		mote.BackgroundColor3 = launch and amber:Lerp(ivory, p) or scarlet
		mote.BackgroundTransparency = launch and 0.15 + 0.62 * t or math.max(p, t)
	end
end

-- Build the long attack limbs only for hunters that have actually attacked.
local function unfold(self, state, p)
	local active = state == "windup" or state == "attack" or (state == "recover" and p < 0.17)
	if not active then
		if self.arms then self.arms.Visible = false end
		return
	end
	local kind = self.kind
	local spec = Attack.types[kind]
	if not self.arms then
		self.arms = part(self.item, "Strike", 3)
		self.links = {}
		for i = 1, spec.arms * spec.links do self.links[i] = segment(self.arms) end
	end
	self.arms.Visible = true
	local ready = state == "windup"
	local progress = ready and 0 or (state == "attack" and p or 1)
	local extension = ready and (0.23 + 0.77 * Attack.travel(p)) or 1
	if state == "recover" then extension = 1 - Attack.travel(p / 0.17) end
	local hue = ready and amber or (state == "attack" and scarlet or wine)
	for arm = 1, spec.arms do
		local last = Attack.point(kind, arm, 0, progress) * extension
		for j = 1, spec.links do
			local t = j / spec.links
			local point = Attack.point(kind, arm, t, progress) * extension
			local width = kind == "reaper" and (4 + 8 * math.sin(t * t * math.pi)) or (9 - 6 * t)
			local lit = math.max(0, 1 - math.abs(t - p) * 5)
			local color = (kind == "reaper" and wine or rose):Lerp(hue, 0.36 + t * 0.64)
			link(self.links[(arm - 1) * spec.links + j], last, point, width * extension,
				color, hue:Lerp(ivory, 0.26 + 0.74 * lit))
			last = point
		end
	end
end

function Hunter:render(d, position, dt, clock, reset)
	local state = d.state
	local p = Attack.progress(self.kind, state, clock - (d.phaseAt or clock))
	local goal = angle(d.heading)
	if reset or not self.heading then
		self.heading, self.phase, self.spin = goal, d.id * 2.49, 0
	end
	local delta = (goal - self.heading + 180) % 360 - 180
	self.heading += delta * (state == "roam" and (1 - math.exp(-12 * dt)) or 1)
	self.phase += dt * (state == "recover" and 3 or (d.pursuing and 13 or 7))
	self.spin += dt * (state == "windup" and 3 or (state == "attack" and 4.14 or 0.68))
	if state == "lunge" then position = d.origin:Lerp(d.target, Attack.travel(p)) end
	place(self.item, position.X, position.Y, 1, 1, self.heading)
	local coil = state == "windup" and Attack.travel(p) or 0
	local x, y, width
	if self.kind == "lancer" then
		x, y, width = lance(self, d.radius, state, p, coil)
		current(self, d, state, p)
	else
		unfold(self, state, p)
		if self.kind == "reaper" then
			x, y, width = scuttle(self, d.radius, state, p, coil)
		else
			x, y, width = bloom(self, d.radius, coil)
		end
	end
	y += math.sin(self.phase * 0.6) * 1.25
	width *= 1 + 0.1 * math.sin(self.phase) + coil * 0.37
	place(self.core, x, y, width, width * 0.86)
	place(self.pupil, x + width * 0.07, y, width * 0.16, width * 0.48, 10)
	self.pupil.BackgroundColor3 = ink:Lerp(ivory, coil)
	self.open.Visible = state == "recover"
	self.core.Visible, self.pupil.Visible = not self.open.Visible, not self.open.Visible
	if self.open.Visible then
		local extent = width * (1.38 + math.sin(p * 18) * 0.18)
		place(self.open, x, y, extent, extent)
	end
end

return Hunter
