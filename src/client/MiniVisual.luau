local Canvas = require(script.Parent.MiniCanvas)
local MiniVisual = {}
MiniVisual.__index = MiniVisual
local sin, cos, pi = math.sin, math.cos, math.pi

function MiniVisual.new(parent)
	local canvas = Canvas.new(parent, "MiniBoss", 11)
	local scale = Instance.new("UIScale")
	scale.Parent = canvas.item
	return setmetatable({ canvas = canvas, item = canvas.item, scale = scale }, MiniVisual)
end

local function spines(c, t, evolved, wind, hit, attack, face, spread)
	local saw = attack == "saw"
	local crush = attack == "crusher"
	local rotation = saw and (wind * 0.4 + hit * 2.4) or 0
	local n = evolved and 12 or 9
	for i = 1, n do
		local a = i * 2 * pi / n - pi / 2 + rotation + sin(t * 4) * 0.08
		local beat = sin(t * (evolved and 12 or 7) + i * 2.4)
		local size = 1 + 0.12 * beat + hit * 0.42 - wind * 0.32
		local r = (evolved and 32 or 25) + size * 5
		local length = (evolved and 30 or 23) * size * spread
		c:paint("thorn", cos(a)*r, sin(a)*r, length * 0.64, length, math.deg(a)+90 + beat*8, 2)
	end
	local pulse = sin(t * 7)
	if not evolved then
		local slam = attack == "fault" and hit or 0
		local thrust = attack == "fan" and (hit * 9 - wind * 5) or 0
		local x, y = face.X * thrust, face.Y * thrust + slam * 8
		c:paint("spiked", x, y, 61 + pulse*2 + slam*11, 59 - pulse*2 - slam*10, 0, 5)
		c:dot(x + face.X*6, y + face.Y*4, 8, 15 - wind*9, 0, 6, "240f2c")
		c:dot(x + face.X*6 - 2, y + face.Y*4 - 3, 4, 4, 0, 7, "ffffeb")
		return
	end

	local gape = 4 + pulse*2 + (crush and 12 or 5) * wind + hit * 6
	c:dot(0, 8, 48, 34 + gape, 0, 3, "140a20")
	c:dot(0, 11, 23 + pulse*5, 10 + gape, 0, 4, "952242")
	c:dot(0, 10, 11, 6 + gape, 0, 5, "ff582a")
	for _, side in ipairs({-1, 1}) do
		local hook = side == -1 and "hook" or "rightHook"
		local arc = (crush and 18 or 7) * (wind - hit)
		local x = (39 + sin(t*9)*3 + arc) * side
		if arc > 0 then
			c:dot(side*(31 + arc*0.52), 12 - arc*0.35, 14 + arc, 12, -side*28, 3, "653059")
		end
		c:paint(hook, side*27, -31*spread, 34, 41*spread, side*(21 + pulse*5), 3)
		c:paint(hook, x, 12 - arc * 0.65, 33*spread, 44*spread, side*(19 + pulse*9 + arc), 8)
	end
	c:paint("skull", 0, -10 - gape*0.48, 81, 60, 0, 6)
	c:paint("mandible", 0, 23 + gape*0.52, 75, 29, 0, 7)
end

local function tendrils(c, t, evolved, wind, hit, attack, face, spread)
	local pulse = sin(t * (evolved and 9 or 4))
	local lash = attack == "lash"
	local bloom = attack == "bloom"
	local count = evolved and 8 or 5
	for arm = 1, count do
		local lane = 2 * (arm - 1) / (count - 1) - 1
		local side = math.sign(lane)
		local outer = math.abs(lane)
		local seed = t * (evolved and 6 or 3) + arm * 2.14
		local steps = evolved and 14 or 9
		local lastX, lastY = lane * 19 * spread, 12 * spread
		for i = 1, steps do
			local p = i / steps
			local wave = sin(seed - p*5.2)
			local x = lane * (19 + p * (evolved and 49 or 21)) + wave * p * 13
			local y = 12 + p * (evolved and 62 or 36) - outer^2 * p^2 * (evolved and 100 or 24) + p*10*cos(seed-p*4)
			if lash then
				x += p * face.X * (hit * 28 - wind * 9)
				y += p * face.Y * (hit * 28 - wind * 9)
			elseif bloom then
				y -= p * (wind * 35 + hit * 19)
				x += side * p * hit * 11
			end
			x, y = x*spread, y*spread
			local w = (evolved and 17 or 11) - p * (evolved and 10 or 7)
			local dx, dy = x-lastX, y-lastY
			local a = math.deg(math.atan2(dy, dx))
			local length = math.sqrt(dx*dx+dy*dy) + w*0.68
			c:dot(x-dx/2, y-dy/2, length+3, w+3, a, 1, "14142e")
			c:dot(x-dx/2, y-dy/2, length, w, a, 2, evolved and "753873" or "238666")
			lastX, lastY = x, y
			if i % 2 == 0 or i == steps then
				c:dot(x-side*w*0.22, y, w*0.55, w*0.46, a, 3, i == steps and "edff96" or (evolved and "fa7392" or "a8ec57"))
			end
		end
	end
	if evolved then
		local open = lash and hit or wind
		c:paint("abomination", 0, -3 - pulse*3, 83 + pulse*3 - open*7, 81 + open*13 - pulse*3, 0, 5)
		c:dot(0, 6 - pulse*3, 6 + open*6, 8 + pulse*4, 0, 6, "ff5164")
		for i = 1, 6 do
			local a = i*pi/3 + t
			local r = 39 + (bloom and 16*wind or 0) + sin(i+t*5)*3
			c:dot(cos(a)*r, sin(a)*r, 5, 5, 45, 7, "c4ff63")
		end
	else
		local swell = attack == "wave" and hit or 0
		local pump = attack == "trail" and hit or 0
		local x, y = face.X*pump*9, face.Y*pump*9 - 5 - pulse*3
		c:paint("acidic", x, y, 64 - pulse*3 + swell*16, 55 + pulse*4 - swell*9, 0, 5)
		c:dot(x+face.X*5, y+face.Y*3+2, 9 + wind*5, 10 + wind*5, 0, 6, "12243a")
		c:dot(x+face.X*5-2, y+face.Y*3, 4, 4, 0, 7, "fffed2")
		for i = 1, 5 do
			local a = i*1.257 + t*0.75
			local dx, dy = x+cos(a)*21, y+sin(a)*16
			c:dot(dx, dy, 7, 7, 0, 6, "60cd70")
			c:dot(dx-1, dy-1, 4, 4, 0, 7, "efffa1")
		end
	end
end

function MiniVisual:render(boss, point, t, elapsed)
	local c = self.canvas
	local state = boss.state
	local spiked = boss.kind == "spiked"
	local p = math.clamp(1 - (boss.remaining - elapsed) / boss.duration, 0, 1)
	local morph = state == "transform"
	local breaking = state == "fracture"
	local evolved = boss.phase == 2 and (not morph or p >= 0.36)
	self.form = evolved and 2 or 1
	local wind = state == "windup" and p or (state == "attack" and math.max(0, 1 - p*4) or 0)
	local hit = state == "attack" and sin(p*pi) or 0
	local spread = 1
	local size = 1 - 0.12*wind + hit*0.09
	if morph then
		spread = math.clamp((p-0.34)*2.1, 0.12, 1)
		size = evolved and 0.47 + spread*0.53 + sin(spread*pi)*0.25 or 1 - p
	elseif breaking then
		size = 1 - p*0.55
	end
	local sway = sin(t*(evolved and 8 or 4))
	local tilt = sway*(spiked and 5 or 8) + boss.facing.X*(state == "chase" and 11 or 2)
	if morph or breaking then tilt += sin(t*44)*7 end
	if state == "attack" and boss.attack == "saw" then tilt += p*720 end
	c.item.Position = UDim2.fromOffset(point.X, point.Y)
	c.item.Rotation = tilt
	if state ~= "defeated" then
		local pose = spiked and spines or tendrils
		pose(c, t, evolved, wind, hit, boss.attack, boss.facing, spread)
	end
	if morph or breaking then
		local burst = math.clamp((p - 0.32)*1.6, 0, 1)
		for i = 1, 16 do
			local a = i*pi/8 + burst*0.7
			local r = 18 + burst*(54 + (i%4)*9)
			c:dot(cos(a)*r, sin(a)*r, 6, 16, math.deg(a)+90, 9, spiked and "ffc261" or "c9ff6c", burst)
		end
	end
	if state == "stagger" or state == "defeated" then
		local w = (state == "defeated" and 50 or 28) + sin(t*12)*3
		c:paint("exposedCore", 0, 0, w, w, 0, 10)
	end
	self.scale.Scale = size
	c:finish()
end

return MiniVisual
