local Config = require(script.Parent.ArenaConfig)

local SeabedMap = {}

function SeabedMap.shoreline(x)
	return Config.worldHeight * 0.47 + math.sin(x / 312) * 112 + math.sin(x / 119) * 41
end

function SeabedMap.clayDepth(x)
	return 271 + math.sin(x / 178) * 64 + math.cos(x / 77) * 19
end

function SeabedMap.material(x, y)
	local depth = y - SeabedMap.shoreline(x)
	if depth < 0 then
		return "water"
	end
	return depth < SeabedMap.clayDepth(x) and "sand" or "clay"
end

return SeabedMap
