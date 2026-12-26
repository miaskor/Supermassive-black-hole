local Config = require(script.Parent.ArenaConfig)

local ArenaSpace = {}
local halfView = Vector2.new(Config.width / 2, Config.height / 2)

function ArenaSpace.swimVelocity(move, skill, contact)
	if move.Magnitude <= 0.02 then
		return Vector2.zero
	end
	local speed = Config.swimSpeed * (skill == "flagellum" and 1.13 or 1)
	return move * (contact and speed * 0.46 or speed)
end

function ArenaSpace.viewportPosition(point)
	return UDim2.fromScale(point.X / Config.width, point.Y / Config.height)
end

function ArenaSpace.inside(position, radius)
	local margin = radius + 5
	return Vector2.new(
		math.clamp(position.X, margin, Config.worldWidth - margin),
		math.clamp(position.Y, margin, Config.worldHeight - margin)
	)
end

function ArenaSpace.cameraOrigin(position)
	return Vector2.new(
		math.clamp(position.X - halfView.X, 0, Config.worldWidth - Config.width),
		math.clamp(position.Y - halfView.Y, 0, Config.worldHeight - Config.height)
	)
end

function ArenaSpace.unitOr(vector, fallback)
	return vector.Magnitude > 0.001 and vector.Unit or fallback
end

return ArenaSpace
