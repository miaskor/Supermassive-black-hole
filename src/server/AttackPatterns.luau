local Shared = game:GetService("ReplicatedStorage").Shared
local Space = require(Shared.ArenaSpace)

local AttackPatterns = {}

local function rotate(direction, angle)
	local c, s = math.cos(angle), math.sin(angle)
	return Vector2.new(direction.X * c - direction.Y * s, direction.X * s + direction.Y * c)
end

local function lane(position, direction, length, radius, delay)
	return { shape = "lane", position = position, target = Space.inside(position + direction * length, 2), radius = radius, delay = delay, duration = 0.21 }
end

local function pool(position, radius, delay)
	return { shape = "pool", position = Space.inside(position, radius), radius = radius, delay = delay, duration = 1.28 }
end

AttackPatterns.fan = {
	name = "ВЕЕР ИГЛ", windup = 0.85, span = 0.24, recovery = 1.53,
	build = function(origin, direction)
		local zones = {}
		for i = -1, 1 do
			table.insert(zones, lane(origin, rotate(direction, i * 0.45), 172, 12, 0))
		end
		return zones
	end,
}

AttackPatterns.crown = {
	name = "КОЛЮЧИЙ ВЕНЕЦ", windup = 0.69, span = 0.32, recovery = 1.31,
	build = function(origin, direction)
		local zones = {}
		for i = 0, 6 do
			table.insert(zones, lane(origin, rotate(direction, i * math.pi * 2 / 7), 194, 11, i % 2 * 0.10))
		end
		return zones
	end,
}

AttackPatterns.needle = {
	name = "ИГЛЫ ДОЧЕРНЕЙ КЛЕТКИ", windup = 0.47, span = 0.35, recovery = 0.83,
	build = function(origin, direction)
		local side = Vector2.new(-direction.Y, direction.X)
		return {
			lane(origin - side*12, rotate(direction, 0.14), 168, 9, 0),
			lane(origin + side*12, rotate(direction, -0.14), 168, 9, 0.13),
		}
	end,
}

AttackPatterns.trail = {
	name = "КИСЛОТНАЯ ДОРОЖКА", windup = 0.83, span = 0.56, recovery = 1.58,
	build = function(origin, direction)
		local zones = {}
		for i = 1, 4 do
			table.insert(zones, pool(origin + direction * (36 + 51 * i), 33, (i - 1) * 0.16))
		end
		return zones
	end,
}

AttackPatterns.fault = {
	name = "РАЗЛОМ ПАНЦИРЯ", windup = 0.82, span = 0.74, recovery = 1.46,
	build = function(_, direction, target)
		local zones = {}
		local side = Vector2.new(-direction.Y, direction.X)
		for i = -2, 2 do
			local zone = pool(target + side * (i * 52), 30, math.abs(i) * 0.17)
			zone.duration = 0.37
			table.insert(zones, zone)
		end
		return zones
	end,
}

local function moving(shape, origin, axis, duration, radius, side)
	return { shape = shape, position = origin, axis = axis, side = side, moving = true,
		delay = 0, duration = duration, radius = radius, links = 17 }
end

AttackPatterns.crusher = {
	name = "СМЫКАНИЕ КЛЫКОВ", windup = 0.56, span = 0.49, recovery = 1.02,
	build = function(origin, direction)
		return {
			moving("crusher", origin, direction, 0.49, 18, -1),
			moving("crusher", origin, direction, 0.49, 18, 1),
		}
	end,
}

AttackPatterns.saw = {
	name = "РЫВОК ПИЛЫ", windup = 0.51, span = 0.47, recovery = 1.09,
	build = function(origin, direction, target)
		local zone = moving("saw", origin, direction, 0.47, 48)
		zone.target = Space.inside(target + direction * 46, zone.radius)
		return { zone }
	end,
}

AttackPatterns.wave = {
	name = "ЯДОВИТЫЙ ПРИЛИВ", windup = 0.87, span = 0.82, recovery = 1.49,
	build = function(origin, direction)
		return { moving("wave", origin, direction, 0.82, 15) }
	end,
}

AttackPatterns.lash = {
	name = "ЗМЕИНЫЕ ПЛЕТИ", windup = 0.57, span = 0.59, recovery = 1.04,
	build = function(origin, direction)
		local zones = {}
		for arm = -1, 1 do
			table.insert(zones, moving("lash", origin, direction, 0.59, 14, arm))
		end
		return zones
	end,
}

AttackPatterns.bloom = {
	name = "ЦВЕТЕНИЕ МОРА", windup = 0.53, span = 0.91, recovery = 1.10,
	build = function(_, direction, target)
		local center = pool(target, 48, 0)
		center.duration = 0.34
		local zones = { center }
		for i = 0, 5 do
			local petal = pool(target + rotate(direction, i * math.pi / 3) * 89, 40, 0.39 + 0.12 * (i % 2))
			petal.duration = 0.38
			table.insert(zones, petal)
		end
		return zones
	end,
}

local function strike(shape, position, axis, radius, duration, delay)
	return { amoeba = true, shape = shape, position = position, axis = axis,
		radius = radius, duration = duration, delay = delay or 0 }
end

AttackPatterns.reach = {
	name = "ХВАТКА ЛОЖНОНОЖКИ", windup = 0.93, span = 0.52, recovery = 1.52,
	build = function(origin, direction)
		return { strike("reach", origin, direction, 28, 0.52) }
	end,
}

AttackPatterns.slam = {
	name = "ПАДЕНИЕ КАПЛИ", windup = 0.87, span = 0.34, recovery = 1.48,
	build = function(origin, direction, target)
		local zone = strike("slam", origin, direction, 83, 0.34)
		zone.target = Space.inside(target, 47)
		zone.motion = true
		return { zone }
	end,
}

AttackPatterns.wheel = {
	name = "ТРИ КОСЫ", windup = 0.71, span = 0.99, recovery = 1.18,
	build = function(origin, direction)
		local arms = {}
		for i = 0, 2 do
			table.insert(arms, strike("wheel", origin, rotate(direction, i*math.pi*2/3), 18, 0.99))
		end
		return arms
	end,
}

AttackPatterns.constrict = {
	name = "ЖИВАЯ ЛОВУШКА", windup = 0.66, span = 0.92, recovery = 1.15,
	build = function(_, direction, target)
		return { strike("constrict", target, -direction, 16, 0.92) }
	end,
}

AttackPatterns.rift = {
	name = "РАЗРЫВ ТКАНИ", windup = 0.52, span = 0.82, recovery = 0.94,
	build = function(_, direction, target)
		local side = Vector2.new(-direction.Y, direction.X)
		return {
			strike("rift", target, side, 22, 0.32),
			strike("rift", target, direction, 22, 0.32, 0.24),
			strike("rift", target + side*96, direction, 18, 0.32, 0.50),
			strike("rift", target - side*96, direction, 18, 0.32, 0.50),
		}
	end,
}

AttackPatterns.devour = {
	name = "ДВОЙНОЙ БРОСОК", windup = 0.48, span = 1.12, recovery = 0.98,
	build = function(origin, direction, target)
		local zone = strike("devour", origin, direction, 70, 1.12)
		zone.target = Space.inside(target + direction*80, 70)
		zone.motion = true
		return { zone }
	end,
}

return AttackPatterns
