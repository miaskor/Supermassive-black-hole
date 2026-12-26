local Space = require(script.Parent.ArenaSpace)
local Attack = {}
local pi = math.pi

function Attack.rotate(dir, a)
	local c, s = math.cos(a), math.sin(a)
	return Vector2.new(dir.X*c - dir.Y*s, dir.X*s + dir.Y*c)
end

function Attack.progress(zone, clock)
	return math.clamp((clock-zone.begins)/zone.duration, 0, 1)
end

-- The body lands on a fixed point during slam. Devour has two passes
-- with a pause at the far end, then stops at the original position.
function Attack.body(z, p)
	if z.shape == "slam" then return z.target end
	local f = math.clamp(math.min(p, 1-p)/0.38, 0, 1)
	local bend = math.sin(f*pi) * (p < 0.5 and 55 or -55)
	return Space.inside(z.position:Lerp(z.target, f) + Vector2.new(-z.axis.Y, z.axis.X)*bend, z.radius)
end

function Attack.arm(z, p)
	if z.shape == "reach" then
		local stretch = math.min(1, p*3, (1-p)*4)
		return z.position, z.position + z.axis*(48+232*stretch)
	elseif z.shape == "wheel" then
		local dir = Attack.rotate(z.axis, p*pi*0.68)
		return z.position + dir*53, z.position + dir*244
	end
	-- Each row of teeth erupts outwards from the intersection.
	local half = z.axis * (24 + 165*math.min(1, p*2.7))
	return z.position-half, z.position+half
end

function Attack.gate(p)
	return 206 - 174*p
end

Attack.gap = math.pi/5

function Attack.contains(z, point, clock)
	local p = Attack.progress(z, clock)
	if z.motion then
		return (point-Attack.body(z, p)).Magnitude <= z.radius
	elseif z.shape == "constrict" then
		local d = point-z.position
		return math.abs(d.Magnitude-Attack.gate(p)) <= z.radius
			and d:Dot(z.axis) < math.cos(Attack.gap)*d.Magnitude
	end
	local a, b = Attack.arm(z, p)
	local line = b-a
	local projection = math.clamp((point-a):Dot(line)/line:Dot(line), 0, 1)
	return (point-a-line*projection).Magnitude <= z.radius
end

return Attack
