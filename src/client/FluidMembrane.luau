-- Deform the outside of the cell in screen space. The same contour drives
-- the painted strips, the attachments and the movement of the cytoplasm.
local FluidMembrane = {}
FluidMembrane.__index = FluidMembrane

local COUNT = 64
local RADIUS = 14.85
local normals = {}
for i = 1, COUNT do
	local angle = (i - 1) * (2 * math.pi / COUNT)
	normals[i] = Vector2.new(math.cos(angle), math.sin(angle))
end

function FluidMembrane.new(rows)
	return setmetatable({
		rows = rows, contour = {}, left = {}, right = {},
	}, FluidMembrane)
end

-- A turn changes the pressure on each side independently. The advancing
-- edge responds first. The previous course still shapes the trailing edge.
function FluidMembrane:update(now, motion, current, dashAxis, stretch)
	local speed = motion.Magnitude
	local phase = now * 7.6
	local idle = 1 - math.max(speed, current.Magnitude)
	local contour = self.contour
	local area = 0
	for i, n in ipairs(normals) do
		local along = n:Dot(motion)
		local across = n.Y * motion.X - n.X * motion.Y
		local previous = n:Dot(current)
		local front = math.max(0, along)
		local rear = math.max(0, -previous)
		local radius = RADIUS + idle * 1.35 * (n.X * n.X - n.Y * n.Y)
		radius += 0.42 * math.sin(now * 2.4 - n.Y * 3.5 + n.X * 1.6)
		radius += 5.2 * front ^ 3 + 3.2 * rear ^ 2 + 6.5 * front * math.max(0, along - previous)
		-- A travelling crest transfers volume from the back to the front.
		radius += 2.8 * along * across ^ 2 + 1.55 * speed * math.sin(phase - 3.8 * along)
		radius += 0.85 * across * math.cos(phase - 2.7 * along)
		local p = n * radius
		contour[i] = p
		if i > 1 then
			local last = contour[i - 1]
			area += last.X * p.Y - last.Y * p.X
		end
	end
	area += contour[COUNT].X * contour[1].Y - contour[COUNT].Y * contour[1].X
	-- Compensate for bulges. Only idle breathing and the dash change area.
	local scale = RADIUS * math.sqrt(2 * math.pi / area) * (1 + idle * 0.017 * math.sin(now * 3.6))
	local top, bottom = math.huge, -math.huge
	for i, p in ipairs(contour) do
		p *= scale
		if stretch ~= 0 then
			p = p * (1 - 0.62 * stretch) + dashAxis * (p:Dot(dashAxis) * stretch * 1.62)
		end
		contour[i] = p
		top, bottom = math.min(top, p.Y), math.max(bottom, p.Y)
	end
	self:drawRows(top, bottom)
end

-- Intersect each edge only with the rows it crosses. Keep one continuous
-- painted strip even where the ripple makes the outline slightly concave.
function FluidMembrane:drawRows(top, bottom)
	local count = #self.rows
	local height = (bottom - top) / count
	local left, right = self.left, self.right
	for i = 1, count do
		left[i], right[i] = math.huge, -math.huge
	end
	local last = self.contour[COUNT]
	for _, p in ipairs(self.contour) do
		local a, b = last, p
		if a.Y > b.Y then a, b = b, a end
		local first = math.ceil((a.Y - top) / height + 0.5)
		local stop = math.ceil((b.Y - top) / height + 0.5) - 1
		for i = first, stop do
			local t = (top + (i - 0.5) * height - a.Y) / (b.Y - a.Y)
			local x = a.X + (b.X - a.X) * t
			left[i], right[i] = math.min(left[i], x), math.max(right[i], x)
		end
		last = p
	end
	for i, row in ipairs(self.rows) do
		row.Position = UDim2.fromScale(0.5 + left[i] / 33, 0.5 + (top + (i - 1) * height) / 27)
		row.Size = UDim2.fromScale((right[i] - left[i]) / 33, height / 27)
	end
end

-- Material coordinates on the original unit disc. Using the same angle
-- before and after the dash transform keeps attachments on the skin.
function FluidMembrane:offset(x, y)
	local index = math.atan2(y, x) * (COUNT / (2 * math.pi))
	local start = math.floor(index)
	local a, b = self.contour[start % COUNT + 1], self.contour[(start + 1) % COUNT + 1]
	return a:Lerp(b, index - start) * math.sqrt(x * x + y * y)
end

function FluidMembrane:point(x, y)
	local p = self:offset((x - 16.5) / 16.5, (y - 13.5) / 13.5)
	return UDim2.fromScale(0.5 + p.X / 33, 0.5 + p.Y / 27)
end

return FluidMembrane
