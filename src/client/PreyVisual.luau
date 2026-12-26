local Defense = require(game:GetService("ReplicatedStorage").Shared.PreyDefense)
local PixelArt = require(script.Parent.PixelArt)

local PreyVisual = {}
PreyVisual.__index = PreyVisual

local half = Vector2.new(0.5, 0.5)
local ink = Color3.fromHex("102e39")
local mint = Color3.fromHex("75efb3")
local lime = Color3.fromHex("c9f47b")
local pearl = Color3.fromHex("f5ffca")
local amber = Color3.fromHex("ffc063")
local coral = Color3.fromHex("ff665a")
local accent = { swimmer = mint, glider = lime, twitcher = Color3.fromHex("84df78") }
local counts = { swimmer = 12, glider = 10, twitcher = 8 }

local function part(parent, name, z, color)
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = half
	f.BorderSizePixel = 0
	f.BackgroundTransparency = color and 0 or 1
	f.BackgroundColor3 = color or ink
	f.Size = UDim2.fromOffset(0, 0)
	f.ZIndex = z
	f.Parent = parent
	return f
end

local function place(f, x, y, w, h, angle)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.Rotation = angle or 0
end

local function degrees(direction)
	return math.deg(math.atan2(direction.Y, direction.X))
end

function PreyVisual.new(parent, kind)
	local root = part(parent, kind, 8)
	local self = setmetatable({ item = root, kind = kind, limbs = {} }, PreyVisual)
	self.art = PixelArt.create(root, kind)
	self.art.ZIndex = 3
	self.spark = part(root, "Glint", 4, pearl)
	for i = 1, counts[kind] do
		local edge = part(root, "Fringe", 1, ink)
		local core = part(root, "FringeLight", 2, accent[kind])
		self.limbs[i] = { edge = edge, core = core }
	end
	if kind == "glider" then
		self.seam = part(root, "Division", 4, ink)
	end
	return self
end

local function appendage(pair, x, y, w, h, angle, color)
	place(pair.edge, x, y, w + 1.6, h + 1.6, angle)
	place(pair.core, x, y, w, h, angle)
	pair.core.BackgroundColor3 = color
end

-- A sideways wave travels down the two unequal flagella.
local function swim(self, d, phase, size, charge, color)
	local width = size * (1.18 + 0.06 * math.sin(phase) - charge * 0.18)
	local height = size * (0.83 + charge * 0.11)
	place(self.art, 0, 0, width, height, math.sin(phase) * 5)
	for i, limb in ipairs(self.limbs) do
		local short = i > 7
		local t = short and (i - 7) / 5 or i / 7
		local reach = (short and 0.58 or 0.86) * (1 - 0.75 * charge)
		local sway = math.sin(phase - 4.7 * t + (short and 1.7 or 0)) * (d.frightened and 0.24 or 0.17)
		local y = size * (sway * t + (short and 0.11 or -0.07))
		appendage(limb, -width * 0.33 - size * reach * t, y, size * 0.15, 2.2 - t, 0, t == 1 and pearl or color)
	end
	place(self.spark, width * 0.17, -height * 0.04, 2.6, 2.1)
end

-- Alternating strokes on the two banks of cilia, with a central crease
-- that develops only during binary fission.
local function glide(self, d, phase, size, charge, color)
	local width = size * (1.38 + 0.05 * math.sin(phase) + (d.dividing and 0.46 or 0) - 0.24 * charge)
	local height = size * (0.69 + 0.12 * charge)
	place(self.art, 0, 0, width, height)
	for i, limb in ipairs(self.limbs) do
		local side = i <= 5 and -1 or 1
		local lane = (i - 1) % 5 - 2
		local stroke = math.sin(phase - lane * 1.2 + side * 0.9)
		local y = (0.47 - lane * lane * 0.034 + stroke * 0.05) * height
		appendage(limb, lane * width * 0.136, side * y, 2.2, 5 + stroke, side * (29 + 29 * stroke), color)
	end
	self.seam.Visible = d.dividing == true
	if d.dividing then place(self.seam, 0, 0, 2, height * (0.69 + 0.22 * math.sin(phase)), 8) end
	place(self.spark, width * 0.23 * math.sin(phase * 0.5), 0.6, 3.2, 1.9)
end

-- The rosette pulls its buds in with each jump, then unfolds on landing.
local function hop(self, phase, size, charge, color, beat)
	local jump = math.sin(math.pi * math.min(1, beat / 0.42))
	local width = size * (0.86 + jump * 0.2 - charge * 0.11)
	local height = size * (0.86 - jump * 0.12 - charge * 0.11)
	place(self.art, 0, 0, width, height, math.sin(phase) * 7)
	for i, limb in ipairs(self.limbs) do
		local angle = (i - 1) * math.pi / 4
		local extension = 0.52 + math.sin(phase + i * 1.4) * 0.06 - jump * 0.14 + charge * 0.11
		appendage(limb, math.cos(angle) * width * extension, math.sin(angle) * height * extension,
			5 + 2 * charge, 3.1, math.deg(angle), color)
	end
	place(self.spark, 0.8, -0.8, 2 + charge * 2, 2 + charge * 2)
end

function PreyVisual:render(d, position, dt, sinceSample, clock, reset)
	local kind = self.kind
	local state, progress = "roam", 0
	if d.defendingAt then state, progress = Defense.phase(kind, clock - d.defendingAt) end
	local charge = state == "windup" and progress or (state == "strike" and 1 or 0)
	local axis = d.heading
	if d.aim and state ~= "rest" then
		axis = kind == "swimmer" and -d.aim or d.aim
	end
	local goal = degrees(axis)
	if reset or not self.angle then
		self.angle = goal
		self.phase = d.id * 2.41
	end
	local delta = (goal - self.angle + 180) % 360 - 180
	self.angle += delta * (1 - math.exp(-dt * (d.aim and 18 or 10)))
	local rate = kind == "swimmer" and 11 or (kind == "glider" and 6 or 9)
	self.phase += dt * rate * (d.frightened and 1.55 or 1) * (state == "rest" and 0.35 or 1)
	local color = accent[kind]:Lerp(amber, charge)
	if state == "strike" then color = coral end
	self.spark.BackgroundColor3 = charge > 0 and color or pearl
	-- The origin remains at the server's contact point, even when the sprite bends.
	place(self.item, position.X, position.Y, 1, 1, self.angle)
	local size = d.radius * 1.7 + 7
	if kind == "swimmer" then
		swim(self, d, self.phase, size, charge, color)
	elseif kind == "glider" then
		glide(self, d, self.phase, size, charge, color)
	else
		local beat = d.beat and (d.beat + sinceSample * (d.frightened and 3.9 or 2.6)) % 1 or 0.5
		hop(self, self.phase, size, charge, color, d.aim and 0.5 or beat)
	end
end

-- Only one small prey can defend at a time. Share the articulated strike
-- across the entire school instead of allocating it for every creature.
function PreyVisual.newDefense(parent)
	return { root = part(parent, "PreyDefense", 7), links = {} }
end

function PreyVisual.drawDefense(rig, d, clock)
	local kind = d.species
	local spec = Defense.types[kind]
	local state, p = Defense.phase(kind, clock - d.defendingAt)
	if state == "rest" and p >= 0.25 then return end
	rig.root.Visible = true
	place(rig.root, d.position.X, d.position.Y, 1, 1, degrees(d.aim))
	local tint = state == "strike" and coral or (state == "rest" and mint or amber)
	local index = 0
	for arm = 1, spec.arms do
		local a = Vector2.zero
		for i = 1, spec.links do
			index += 1
			local link = rig.links[index]
			if not link then
				link = {
					edge = part(rig.root, "Outline", 1, ink),
					core = part(rig.root, "Filament", 2, tint),
					light = part(rig.root, "Ridge", 3, pearl),
				}
				rig.links[index] = link
			end
			link.edge.Visible, link.core.Visible = true, true
			local t = i / spec.links
			local b = Defense.point(kind, state, p, arm, t)
			local mid = (a + b) / 2
			local width = spec.thickness * (2.3 - 1.9 * t)
			local angle = degrees(b - a)
			local length = (b - a).Magnitude + 1
			local tip = i == spec.links
			if kind == "glider" then
				width += 1.9 * math.sin(t * math.pi)
			elseif kind == "swimmer" and tip then
				width = 4.5
			end
			local color = accent[kind]:Lerp(tint, math.min(1, t * 1.6))
			appendage(link, mid.X, mid.Y, length, width, angle, color)
			link.light.Visible = tip or width >= 2.4
			if link.light.Visible then
				local glow = math.clamp(1 - math.abs(p - t) * 4, 0, 1)
				link.light.BackgroundColor3 = color:Lerp(pearl, tip and 1 or 0.32 + glow * 0.64)
				place(link.light, mid.X, mid.Y - width * 0.14, length * 0.73, tip and 1.5 or width * 0.32, angle)
			end
			a = b
		end
	end
	for i = index + 1, #rig.links do
		rig.links[i].edge.Visible, rig.links[i].core.Visible, rig.links[i].light.Visible = false, false, false
	end
end

return PreyVisual
