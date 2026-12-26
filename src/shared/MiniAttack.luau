local Space = require(script.Parent.ArenaSpace)
local Mini = {}

-- Each moving attack uses the same geometry for damage and drawing.
function Mini.progress(zone, clock)
	return math.clamp((clock - zone.begins) / zone.duration, 0, 1)
end

function Mini.saw(zone, p)
	local normal = Vector2.new(-zone.axis.Y, zone.axis.X)
	local swing = math.sin(p * math.pi) * math.cos(p * math.pi) * 74
	return Space.inside(zone.position:Lerp(zone.target, p) + normal * swing, zone.radius)
end

function Mini.wave(p)
	return 38 + 158 * p
end

function Mini.path(zone, p, t)
	local normal = Vector2.new(-zone.axis.Y, zone.axis.X)
	local x, y
	if zone.shape == "crusher" then
		-- The hooked ends meet before the bases tear apart again.
		local gap = 1 - math.sin(math.pi * p)
		x = 23 + t * 168
		y = zone.side * (8 + 87 * gap + math.sin(t * math.pi) * 21 - t * t * 23) * math.min(1, t*3.5)
	else
		local bend = math.sin(t * 5.2 - p * 6.2) * 48
		x = 18 + t * 221
		y = (zone.side * (54 - 98 * p) + bend) * t
	end
	return zone.position + zone.axis * x + normal * y
end

function Mini.contains(zone, point, clock)
	local p = Mini.progress(zone, clock)
	if zone.shape == "saw" then
		return (point - Mini.saw(zone, p)).Magnitude <= zone.radius
	elseif zone.shape == "wave" then
		return math.abs((point - zone.position).Magnitude - Mini.wave(p)) <= zone.radius
	end
	local a = Mini.path(zone, p, 0)
	for i = 1, zone.links do
		local b = Mini.path(zone, p, i / zone.links)
		local line = b - a
		local t = math.clamp((point - a):Dot(line) / line:Dot(line), 0, 1)
		if (point - a - line * t).Magnitude <= zone.radius then return true end
		a = b
	end
	return false
end

return Mini
