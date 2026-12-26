local PixelArt = require(script.Parent.PixelArt)
local Canvas = {}
Canvas.__index = Canvas

local colors = {}
local half = Vector2.new(0.5, 0.5)

function Canvas.new(parent, name, z)
	local item = Instance.new("Frame")
	item.Name = name
	item.BackgroundTransparency = 1
	item.Size = UDim2.fromOffset(1, 1)
	item.ZIndex = z
	item.Visible = false
	item.Parent = parent
	return setmetatable({ item = item, pools = {} }, Canvas)
end

-- A fixed pool per sprite, shared across every pose of both enemies.
function Canvas:paint(name, x, y, w, h, angle, z, tint, fade)
	local pool = self.pools[name]
	if not pool then
		pool = { n = 0, last = 0 }
		self.pools[name] = pool
	end
	pool.n += 1
	local frame = pool[pool.n]
	if not frame then
		if tint then
			frame = Instance.new("Frame")
			frame.AnchorPoint = half
			frame.BorderSizePixel = 0
			frame.Parent = self.item
		else
			frame = PixelArt.create(self.item, name)
		end
		pool[pool.n] = frame
	end
	frame.Position = UDim2.fromOffset(x, y)
	frame.Size = UDim2.fromOffset(w, h)
	frame.Rotation = angle
	frame.ZIndex = z
	frame.Visible = true
	if tint then
		colors[tint] = colors[tint] or Color3.fromHex(tint)
		frame.BackgroundColor3 = colors[tint]
		frame.BackgroundTransparency = fade or 0
	end
end

function Canvas:dot(x, y, w, h, angle, z, tint, fade)
	self:paint("pixel", x, y, w, h, angle, z, tint, fade)
end

function Canvas:finish()
	local visible = false
	for _, pool in pairs(self.pools) do
		for i = pool.n + 1, pool.last do pool[i].Visible = false end
		visible = visible or pool.n > 0
		pool.last, pool.n = pool.n, 0
	end
	self.item.Visible = visible
end

return Canvas
