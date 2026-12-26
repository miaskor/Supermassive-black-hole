local Canvas = require(script.Parent.MiniCanvas)
local Visual = {}
Visual.__index = Visual
local pi, sin, cos = math.pi, math.sin, math.cos
local function unit(a)
	return Vector2.new(cos(a), sin(a))
end

function Visual.new(parent, name)
	local c = Canvas.new(parent, name, 11)
	local scale = Instance.new("UIScale")
	scale.Parent = c.item
	return setmetatable({ item = c.item, c = c, scale = scale }, Visual)
end

local function progress(d, elapsed)
	return math.clamp(1 - (d.remaining-elapsed)/d.duration, 0, 1)
end

local function link(c, a, b, width, dark, color, glint)
	local mid, v = (a+b)/2, b-a
	local angle = math.deg(math.atan2(v.Y, v.X))
	local length = v.Magnitude + width*0.52
	c:dot(mid.X, mid.Y, length+4, width+4, angle, 1, dark)
	c:dot(mid.X, mid.Y, length, width, angle, 2, color)
	if glint then
		c:dot(mid.X, mid.Y - width*0.2, length*0.75, width*0.26, angle, 3, glint)
	end
end

local function openCore(c, size, t)
	local diameter = size*(1+sin(t*10)*0.07)
	c:paint("exposedCore", 0, 0, diameter, diameter, 0, 15)
	for i = 1, 4 do
		local at = unit(t*2+i*pi/2)*diameter*0.64
		c:dot(at.X, at.Y, 4, 4, 45, 16, "9dffbb")
	end
end

function Visual:child(d, point, t, elapsed)
	local c = self.c
	local p = progress(d, elapsed)
	local large = d.level == 1
	local wind = d.state == "windup" and p or 0
	local hit = d.state == "attack" and sin(p*pi) or 0
	local pulse = sin(t*(large and 5 or 10)+d.id)
	if d.state == "arrive" then
		point = d.origin:Lerp(point, 1-(1-p)^3)
		local thread = d.origin-point
		if p < 0.74 then
			link(c, thread, Vector2.zero, 8*(1-p), "351431", "bc476e", "ffa457")
		end
		self.scale.Scale = 0.38 + 0.62*p + sin(pi*p)*0.33
	else
		self.scale.Scale = 1
	end
	self.item.Position = UDim2.fromOffset(point.X, point.Y)
	self.item.Rotation = large and pulse*6 or math.deg(math.atan2(d.facing.Y, d.facing.X))
	self.form = d.level
	if large then
		for i = 1, 7 do
			local a = i*2*pi/7 + sin(t*3)*0.23 + wind*0.58
			local at = unit(a)*(20+sin(t*7+i)*2+hit*6-wind*4)
			c:paint("thorn", at.X, at.Y, 10+wind*3, 16+hit*9, math.deg(a)+90, 4)
		end
		c:paint("cyst", 0, 0, 40+2*pulse-wind*6, 37-2*pulse+wind*4, 0, 6)
		c:dot(d.facing.X*3, d.facing.Y*3, 5, 6, 0, 7, "fff6c1")
	else
		for side = -1, 1, 2 do
			local prev = Vector2.new(-6, side*4)
			for j = 1, 5 do
				local tip = Vector2.new(-7-j*3, side*(4+j+wind*5) + sin(11*t-j*0.84+d.id)*j)
				link(c, prev, tip, 6-j*0.75, "321631", "c5465d", "ffa659")
				prev = tip
			end
			c:paint("thorn", 9+hit*7, side*(6+wind*5), 6, 16+hit*8, 90-side*wind*21, 4)
		end
		c:paint("splinter", 0, 0, 30+pulse*2+hit*6, 24-pulse*2+wind*5, 0, 6)
	end
	if d.state == "stagger" then openCore(c, large and 20 or 14, t) end
	c:finish()
end

local function gel(c, t, face, attack, wind, hit, spread)
	local breathe = sin(4*t)
	local reach = attack == "reach" and hit*13 or 0
	local splash = attack == "slam" and hit or 0
	for i = 1, 9 do
		local a = i*2*pi/9 + sin(t*2+i)*0.12
		local dir = unit(a)
		local side = Vector2.new(-dir.Y, dir.X)
		local flow = sin(i*4+t*4)
		local extension = 25 + flow*13 + math.max(0,dir:Dot(face))*13 + splash*15
		local prev = dir*27
		for j = 1, 4 do
			local tip = dir*(27 + spread*extension*j/4) + side*sin(t*4-j*0.7+i)*j*1.5
			link(c, prev, tip, 26-j*2.7, "261638", "935aba", j%2==0 and "ce88e0")
			prev = tip
		end
		c:paint("lobe",prev.X,prev.Y,22+flow*4,21+flow*6,math.deg(a)+90,4)
	end
	local x,y = face.X*reach, face.Y*reach
	c:paint("gel", x, y, 92+4*breathe+34*splash, 87-4*breathe-12*splash, 0, 6)
	local at = Vector2.new(x,y) + face*6
	c:paint("iris", at.X, at.Y+3, 36, 36-wind*12, 0, 7)
	c:dot(at.X+face.X*3, at.Y+3+face.Y*3, 12, 23-wind*10, 0, 8, "290e37")
	c:dot(at.X-3, at.Y-4, 6, 6, 0, 9, "fffbea")
	for i = 1, 6 do
		local v = unit(t*0.54+i*pi/3)*(33+sin(t*3+i)*3)
		c:dot(x+v.X,y+v.Y,8,8,45,7,"8b62db")
		c:dot(x+v.X-2,y+v.Y-1,4,4,45,8,"b1f5ff")
	end
end

local function reaper(c, t, face, attack, wind, hit, spread, spin)
	local pulse = sin(t*7)
	local trap = attack == "constrict" and (wind*0.6+hit) or 0
	for i = 1, 5 do
		local lane = i-3
		local prev = Vector2.new(lane*13, 30)
		for j = 1, 8 do
			local x = lane*(13+j*2) + sin(t*6-j*0.74+i)*j*1.6
			local tip = Vector2.new(x, 30+spread*j*(7-math.abs(lane)*2.9) - trap*j*5)
			link(c, prev, tip, 21-j*1.65, "1a0e30", "5a3177", "e25c9d")
			prev = tip
		end
		c:paint("fang", prev.X, prev.Y, 11, 19, 180+lane*24, 4)
	end
	for i = 0, 2 do
		local a = math.atan2(face.Y,face.X)+i*2*pi/3+spin
		local elbow = unit(a-0.44)*(52+spread*10)
		local endPoint = unit(a)*(49+spread*(26+pulse*5+12*wind-13*trap))
		link(c, unit(a)*27, elbow, 25, "190c2d", "883073", "ff7596")
		link(c, elbow, endPoint, 17, "190c2d", "cc426d", "ffa981")
		c:paint("blade", endPoint.X, endPoint.Y, 45*spread, 46*spread, math.deg(a)+108, 4)
	end
	for side = -1,1,2 do
		c:paint(side == 1 and "leftBlade" or "blade", side*37, -37, 45, 62*spread, side*(19+8*pulse), 5)
	end
	c:paint("reaperMask",0,-1,108+5*pulse+trap*9,104-4*pulse+hit*12,0,6)
	c:dot(face.X*3,-28+face.Y*3,7,13-wind*7,0,7,"190a26")
	c:dot(-2,-31,4,4,0,8,"fff9b8")
end

local function abyss(c, t, face, attack, wind, hit, spread)
	local feeding = attack == "devour" and hit or 0
	local quake = attack == "rift" and hit or 0
	local pulse = sin(t*10)
	for i = 1, 12 do
		local a = i*pi/6 + sin(t*3+i)*0.09
		local prev = unit(a)*39
		local long = i%2 == 0
		for j = 1, 7 do
			local f = j/7
			local turn = f*(0.39*sin(t*6+i-j*0.39)+0.23) + quake*0.28
			local size = (long and 67 or 42) + sin(t*5+i)*9 + wind*13
			local tip = unit(a+turn)*(39+f*size*spread) - face*(feeding*f*25)
			link(c, prev, tip, 26-2.6*j, "150a24", j%3==0 and "a72753" or "66214c", "ff604f")
			prev = tip
		end
		if long then
			c:paint("eyelet", prev.X, prev.Y, 24, 20-wind*7, 0, 5)
		else
			c:paint("fang", prev.X, prev.Y, 18, 30, math.deg(a)+110, 5)
		end
	end
	c:paint("void",0,0,142+5*pulse,139-4*pulse,0,6)
	local gape = wind*5 + feeding*10 + quake*4
	for i = 1, 16 do
		local a = i*pi/8+t*0.47+quake*0.32
		local pos = unit(a)*(34+gape+2*sin(t*8+i))
		c:paint("fang",pos.X,pos.Y,16, i%2==0 and 30 or 20,math.deg(a)-90,7)
	end
	for i = 1, 10 do
		local pos = unit(i*pi/5-t*1.4)*(16+gape)
		c:dot(pos.X,pos.Y,7,6,36*i-math.deg(t*1.4),8,"d12e50")
	end
	local eye = face*4
	c:paint("eyelet",eye.X,eye.Y,26+gape,22+pulse*4,0,9)
end

function Visual:boss(d, point, t, elapsed)
	local p = progress(d, elapsed)
	local c = self.c
	local morph = d.state == "transform"
	local form = morph and p < 0.38 and d.phase-1 or d.phase
	local charge = d.state == "windup" and p or 0
	local attack = d.state == "attack"
	local hit = attack and sin(p*pi) or 0
	local wind = attack and math.max(0,1-p*5) or charge
	local spread, scale = 1, 1-wind*0.11+hit*0.06
	if morph then
		spread = math.clamp((p-0.37)/0.54, 0.1, 1)
		scale = p < 0.38 and 1-p*1.5 or 0.42+spread*0.58+sin(spread*pi)*0.24
	elseif d.state == "arrive" then
		scale = 0.36+0.64*math.min(p*2,1)
	elseif d.attack == "slam" and d.state == "windup" then
		scale = 1 - 0.54*p
	elseif d.state == "stagger" then
		scale = 1 - 0.12*sin(pi*p)
	end
	self.form = form
	self.scale.Scale = scale
	self.item.Position = UDim2.fromOffset(point.X,point.Y)
	self.item.Rotation = sin(t*(2+form))*4 + (morph and sin(t*28)*8 or 0)
	if d.state == "defeated" then
		openCore(c, 64, t)
		c:finish()
		return
	end
	if form == 1 then
		gel(c,t,d.facing,d.attack,wind,hit,spread)
	elseif form == 2 then
		local spin = d.attack == "wheel" and attack and p*pi*0.68 or 0
		reaper(c,t,d.facing,d.attack,wind,hit,spread,spin)
	else
		abyss(c,t,d.facing,d.attack,wind,hit,spread)
	end
	if morph then
		local u = math.clamp((p-0.33)/0.63, 0, 1)
		for i = 1, 24 do
			local a = i*pi/12 + u*0.5
			local pos = unit(a)*(26+u*(92+(i%3)*13))
			c:dot(pos.X,pos.Y,6,19,math.deg(a)+90,12,d.phase==2 and "ffc5fc" or "ff693f",u)
		end
	elseif d.state == "stagger" then
		openCore(c, 36+form*4, t)
	end
	c:finish()
end

return Visual
