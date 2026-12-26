local AmoebaEffects = require(script.Parent.AmoebaEffects)
local Mini = require(game:GetService("ReplicatedStorage").Shared.MiniAttack)
local Canvas = require(script.Parent.MiniCanvas)
local Effects = {}
Effects.__index = Effects
local sin, cos, pi = math.sin, math.cos, math.pi

function Effects.new(parent)
	return setmetatable({ canvas = Canvas.new(parent, "MiniAttacks", 10) }, Effects)
end

local function limb(c, zone, p, warm, live)
	local blade = zone.shape == "crusher"
	local hue = blade and "ff633b" or "ec4b99"
	local edge = blade and "ffe399" or "ceff61"
	local prev = Mini.path(zone, p, 0)
	for i = 1, zone.links do
		local at = Mini.path(zone, p, i/zone.links)
		local line = at - prev
		local a = math.deg(math.atan2(line.Y, line.X))
		local mid = prev + line*0.5
		local w = zone.radius * (1.45 - 0.6*i/zone.links)
		if live then
			c:dot(mid.X, mid.Y, line.Magnitude+6, w+3, a, 1, "300f35")
			c:dot(mid.X, mid.Y, line.Magnitude+3, w, a, 2, hue)
			c:dot(mid.X, mid.Y, line.Magnitude, w*0.32, a, 3, edge)
			if blade and i%2 == 0 then
				c:paint("thorn", at.X, at.Y, 12, 31, a+(zone.side<0 and 180 or 0), 4)
			elseif i%2 == 1 then
				c:dot(at.X, at.Y, 7, 7, 45, 4, edge)
			end
		else
			c:dot(mid.X, mid.Y, 6+warm*4, 3+warm*4, a, 2, edge, 0.55-0.42*warm)
			-- Where the moving tip will be halfway through the strike.
			local sweep = Mini.path(zone, 0.5, i/zone.links)
			c:dot(sweep.X, sweep.Y, 4, 4, 45, 1, hue, 0.72-0.36*warm)
		end
		prev = at
	end
end

local function patch(c, zone, p, warm, live, t)
	local rock = zone.attack == "fault"
	local flower = zone.attack == "bloom"
	local hue = rock and "ff8447" or (flower and "ff6093" or "baff52")
	local r = zone.radius
	local center = zone.position
	local pulse = sin(pi*p)
	if live and not rock then
		for i = -3, 3 do
			local width = 2*r*math.sqrt(1-(i/3.6)^2)
			c:dot(center.X, center.Y+i*r*0.28, width, r*0.3, 0, 1, flower and "ac245c" or "6bbc37", 0.38)
		end
	end
	for i = 1, 12 do
		local a = i*pi/6 + (flower and t*0.8 or 0)
		local dir = Vector2.new(cos(a), sin(a))
		local at = center + dir*(r + 2*sin(i+t*9))
		c:dot(at.X, at.Y, live and 13 or 4+warm*5, live and 6 or 3, math.deg(a)+90, 2, hue, live and 0 or 0.6-0.39*warm)
		if rock and i%3 == 0 then
			local root = center + dir*r*0.39
			c:paint("thorn", root.X, root.Y, live and 18 or 6, live and 19+23*pulse or 6+9*warm, math.deg(a)+90, 3)
		elseif not rock and i%2 == 0 then
			local bud = center + dir*r*(live and 0.48 or 0.28)
			c:dot(bud.X, bud.Y, live and (flower and 29 or 12) or 6, live and 8 or 4, math.deg(a), 3, hue)
			if live then
				c:dot(bud.X, bud.Y-6*pulse, 5, 5, 45, 4, "fcffbd")
			end
		end
	end
end

local function surge(c, zone, p, warm, live, t)
	local radius = live and Mini.wave(p) or Mini.wave(0)+warm*12
	local count = math.ceil(radius*0.34)
	for i = 1, count do
		local a = 2*pi*i/count
		local dir = Vector2.new(cos(a),sin(a))
		local at = zone.position + dir*(radius+sin(i*4+t*19)*4)
		local tilt = math.deg(a)+90
		c:dot(at.X, at.Y, 21, live and 21 or 7, tilt, 1, "75d837", live and 0.26 or 0.54)
		c:dot(at.X, at.Y, 13, 5, tilt, 2, "f3ff98")
		local spray = at + dir*(live and 12 or 16+35*warm)
		c:dot(spray.X, spray.Y, 5, 5, tilt, 2, "a9ef54")
	end
end

local function trace(c, zone, p, warm, live)
	local saw = zone.shape == "saw"
	local function sample(s)
		if saw then return Mini.saw(zone, s) end
		return zone.position:Lerp(zone.target, s)
	end
	local from = sample(0)
	for i = 1, 16 do
		local at = sample(i/16)
		local line = at-from
		local angle = math.deg(math.atan2(line.Y, line.X))
		if saw then
			local normal = Vector2.new(-zone.axis.Y, zone.axis.X)
			for side = -1, 1, 2 do
				local edge = at + normal*(side*zone.radius*0.86)
				c:dot(edge.X, edge.Y, 6, 6, 45, 1, "ff8d51", 0.5)
			end
		end
		local mid = from + line/2
		if live and not saw then
			c:dot(mid.X, mid.Y, line.Magnitude+3, zone.radius*(2-i/10), angle, 1, "e33f43")
			c:dot(mid.X, mid.Y, line.Magnitude+2, 5, angle, 2, "ffe590")
		elseif i/16 >= p then
			c:dot(at.X, at.Y, 5+warm*4, 4, angle, 1, "ffbf61", 0.46-0.33*warm)
		end
		if i == 16 then c:paint("thorn", at.X, at.Y, 10, 20, angle+90, 3) end
		from = at
	end
end

function Effects:render(zones, clock)
	local c = self.canvas
	local bodyPoint
	for _, zone in ipairs(zones) do
		if not zone.attack or clock >= zone.ends then continue end
		local p = Mini.progress(zone, clock)
		local warm = math.clamp((clock-zone.started)/(zone.begins-zone.started), 0, 1)
		local live = clock >= zone.begins
		if zone.amoeba then
			bodyPoint = AmoebaEffects.draw(c, zone, clock, p, warm, live)
		elseif zone.shape == "wave" then
			surge(c, zone, p, warm, live, clock)
		elseif zone.shape == "pool" then
			patch(c, zone, p, warm, live, clock)
		elseif zone.shape == "crusher" or zone.shape == "lash" then
			limb(c, zone, p, warm, live)
		else
			trace(c, zone, p, warm, live)
			if zone.shape == "saw" then bodyPoint = Mini.saw(zone, p) end
		end
	end
	c:finish()
	return bodyPoint
end

return Effects
