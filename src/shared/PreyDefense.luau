-- Positions along each attached limb are shared by the hit test and the art.
-- Local +X is the direction locked when the counterattack begins.
local Defense = {}

Defense.types = {
	swimmer = { windup = 0.48, strike = 0.27, reach = 63, arms = 1, links = 13, thickness = 3 },
	glider = { windup = 0.60, strike = 0.32, reach = 51, arms = 2, links = 10, thickness = 4 },
	twitcher = { windup = 0.54, strike = 0.24, reach = 36, arms = 8, links = 5, thickness = 2.5 },
}
Defense.rest = 0.9

function Defense.phase(kind, age)
	local spec = Defense.types[kind]
	if age < spec.windup then
		return "windup", age / spec.windup
	elseif age < spec.windup + spec.strike then
		return "strike", (age - spec.windup) / spec.strike
	end
	return "rest", math.clamp((age - spec.windup - spec.strike) / Defense.rest, 0, 1)
end

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- A coiling whip sweeps across the course, two fins fold inward, or eight
-- spines extend from the shell. A recovering limb retracts without damage.
function Defense.point(kind, phase, progress, arm, t)
	local reach = Defense.types[kind].reach
	local ready = phase == "windup"
	local p = ready and 0 or (phase == "rest" and 1 or progress)
	local retract = phase == "rest" and 1 - smooth(progress * 4) or 1
	local charge = ready and smooth(progress) or 1
	if kind == "swimmer" then
		local coil = (1 - smooth(p * 3)) * charge
		local angle = -0.74 + 1.48 * smooth(p) + coil * (2.7 * t - 0.8)
			+ 0.36 * math.sin(5 * t - p * 6) * (1 - t) * (1 - coil)
		local length = 11 + 16 * charge + (reach - 27) * smooth(p * 3)
		return Vector2.new(math.cos(angle), math.sin(angle)) * (length * t * retract)
	elseif kind == "glider" then
		local side = arm == 1 and -1 or 1
		local length = 9 + 25 * charge + (reach - 34) * smooth(p * 3)
		local gap = (4 + 20 * charge) * (1 - smooth((p - 0.18) * 1.65))
		local bow = (4 + 7 * charge) * math.sin(math.pi * t)
		return Vector2.new(length * t, side * (gap * t + bow)) * retract
	end
	local angle = (arm - 1) * math.pi / 4 + (arm % 2 == 0 and 1 or -1) * (1 - t) * 0.31
	local length = 9 + 7 * charge + (reach - 16) * smooth(p * 3)
	return Vector2.new(math.cos(angle), math.sin(angle)) * (length * t * retract)
end

function Defense.hits(kind, progress, aim, offset, radius)
	local spec = Defense.types[kind]
	local center = Vector2.new(offset:Dot(aim), offset.Y * aim.X - offset.X * aim.Y)
	for arm = 1, spec.arms do
		local a = Vector2.zero
		for i = 1, spec.links do
			local b = Defense.point(kind, "strike", progress, arm, i / spec.links)
			local line = b - a
			local t = math.clamp((center - a):Dot(line) / line:Dot(line), 0, 1)
			if (center - a - line * t).Magnitude <= radius + spec.thickness then
				return true
			end
			a = b
		end
	end
	return false
end

return Defense
