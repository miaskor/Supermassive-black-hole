-- Local +X is the course locked at the start of the tell. Each link has the
-- same endpoints on the client and in the server's capsule test.
local Attack = {}

Attack.order = { "lancer", "reaper", "vortex" }
Attack.types = {
	lancer = { speed = 149, range = 155, windup = 0.46, strike = 0.27, rest = 1.16, travel = 141 },
	reaper = { speed = 128, range = 101, windup = 0.60, strike = 0.39, rest = 1.25, arms = 1, links = 15, edge = 5 },
	vortex = { speed = 111, range = 108, windup = 0.75, strike = 0.64, rest = 1.36, arms = 3, links = 13, edge = 4 },
}

function Attack.progress(kind, state, age)
	local s = Attack.types[kind]
	local duration = state == "windup" and s.windup or (state == "recover" and s.rest or s.strike)
	return math.clamp(age / duration, 0, 1)
end

function Attack.travel(t)
	return t * t * (3 - 2 * t)
end

-- The blade pivots across the front. The spiral leaves an open eye.
function Attack.point(kind, arm, t, p)
	local angle, length
	if kind == "reaper" then
		angle = -1.32 + 2.64 * p + 0.67 * (t - 0.46) ^ 2 - 0.18
		length = 9 + 88 * t
	else
		angle = (arm - 1) * (2 * math.pi / 3) + p * 2.65 - t * 1.12
		length = 42 + 60 * t
	end
	return Vector2.new(math.cos(angle), math.sin(angle)) * length
end

function Attack.distance(point, a, b)
	local delta = b - a
	local length2 = delta:Dot(delta)
	local t = length2 > 0 and math.clamp((point - a):Dot(delta) / length2, 0, 1) or 0
	return (point - a - delta * t).Magnitude
end

function Attack.hits(kind, p, heading, offset, radius)
	local spec = Attack.types[kind]
	local point = Vector2.new(offset:Dot(heading), offset.Y * heading.X - offset.X * heading.Y)
	if point.Magnitude > spec.range + radius + spec.edge then return false end
	for arm = 1, spec.arms do
		local a = Attack.point(kind, arm, 0, p)
		for i = 1, spec.links do
			local b = Attack.point(kind, arm, i / spec.links, p)
			if Attack.distance(point, a, b) <= radius + spec.edge then return true end
			a = b
		end
	end
	return false
end

return Attack
