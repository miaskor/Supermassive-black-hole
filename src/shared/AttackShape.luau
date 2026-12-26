local Mini = require(script.Parent.MiniAttack)
local Amoeba = require(script.Parent.AmoebaAttack)
local AttackShape = {}

function AttackShape.contains(zone, point, clock)
	if zone.amoeba then return Amoeba.contains(zone, point, clock) end
	if zone.moving then return Mini.contains(zone, point, clock) end
	if zone.shape == "lane" then
		local line = zone.target - zone.position
		local lengthSquared = line:Dot(line)
		local fraction = lengthSquared > 0 and math.clamp((point - zone.position):Dot(line) / lengthSquared, 0, 1) or 0
		return (point - (zone.position + line * fraction)).Magnitude < zone.radius
	end
	local distance = (point - zone.position).Magnitude
	return distance < zone.radius and (not zone.inner or distance > zone.inner)
end

return AttackShape
