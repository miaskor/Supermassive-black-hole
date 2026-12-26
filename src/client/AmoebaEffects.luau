local Attack = require(game:GetService("ReplicatedStorage").Shared.AmoebaAttack)
local Effects = {}
local pi, sin = math.pi, math.sin

local function sweep(c, z, p, live, warm, t)
	local teeth, wheel = z.shape == "rift", z.shape == "wheel"
	local a, b = Attack.arm(z, live and p or (wheel and 0 or 0.6))
	local length = (b-a).Magnitude
	local axis = (b-a).Unit
	local normal = Vector2.new(-axis.Y, axis.X)
	local angle = math.deg(math.atan2(axis.Y,axis.X))
	local count = math.ceil(length/15)
	local hue = teeth and "ff573c" or (wheel and "ff698a" or "d184f3")
	for i = 1, count do
		local fraction = (i-0.5)/count
		local mid = a:Lerp(b, fraction)
		if live then
			local width = z.radius*(1.55+0.24*sin(t*24+i))
			c:dot(mid.X, mid.Y, 21, width+6, angle, 1, "351132")
			c:dot(mid.X, mid.Y, 18, width, angle, 2, hue)
			c:dot(mid.X, mid.Y, 17, width*0.33, angle, 3, teeth and "ffb947" or "ffe0eb")
			if teeth and i%2==0 then
				c:paint("fang",mid.X,mid.Y,15,width,angle+(i%4==0 and 0 or 180),4)
			elseif wheel and i%3==0 then
				c:paint("blade", mid.X,mid.Y,26,32,angle+90,4)
			end
		else
			local at = mid + normal*(sin(t*13-i)*4)
			c:dot(at.X,at.Y,6+6*warm,3+5*warm,angle,2,hue,0.54-0.4*warm)
			if i%3==0 then
				local edge = mid+normal*(wheel and 25 or z.radius*(i%2==0 and 1 or -1))
				c:dot(edge.X,edge.Y,5,5,45,2,"ffdb96",0.5-warm*0.38)
			end
		end
	end
	if wheel and not live then
		for i=1,7 do
			local at = z.position+Attack.rotate(axis, i*0.1)*196
			c:dot(at.X,at.Y,11-i,11-i,45,2,"ffbd7e")
		end
	elseif z.shape == "reach" and live then
		c:paint("iris",b.X,b.Y,48,48,angle,4)
	end
end

local function trap(c,z,p,live,warm,t)
	local slam = z.shape=="slam"
	local radius = slam and z.radius or Attack.gate(p)
	local arc = slam and 0 or Attack.gap
	local count = math.max(14,math.ceil(radius*(2*pi-2*arc)/15))
	for i=1,count do
		local a = arc+(2*pi-2*arc)*(i-0.5)/count
		local dir = Attack.rotate(z.axis,a)
		local at = z.target or z.position
		local tooth = at+dir*(radius+3*sin(i+t*13))
		local angle = math.deg(math.atan2(dir.Y,dir.X))
		if live then
			c:dot(tooth.X,tooth.Y,22,18,angle,1,slam and "c780ff" or "ed5281")
			if slam then
				local mid = at+dir*(radius*0.46)
				c:dot(mid.X,mid.Y,radius,15,angle,1,"e574ff",0.6)
			elseif i%2==0 then
				c:paint("fang",tooth.X,tooth.Y,14,30,angle-90,2)
			end
		else
			c:dot(tooth.X,tooth.Y,6+warm*6,5,angle+90,1,"ffad82",0.48-warm*0.39)
			if i%3==0 then
				local inward = at+dir*(radius-10-28*warm)
				c:dot(inward.X,inward.Y,10,5,angle,2,"f98ad2")
			end
		end
	end
end

local function rush(c,z,p,live)
	for i=1,32 do
		local u = i/32
		if u < p or (u>0.38 and u<0.62) then continue end
		local at = Attack.body(z,u)
		local hue = u<0.5 and "ffbe57" or "ff4262"
		c:dot(at.X,at.Y,9,9,45,2,hue,0.1)
		local offset = Vector2.new(-z.axis.Y,z.axis.X)*(u<0.5 and 1 or -1)*z.radius
		local edge = at + offset
		c:dot(edge.X,edge.Y,6,6,45,2,hue,0.4)
	end
	if live then
		for j=1,6 do
			local at = Attack.body(z,math.max(0,p-j*0.018))
			for i=1,5 do
				local dir = Attack.rotate(z.axis,i*2*pi/5+0.07*j)
				local spark = at + dir*(68-j*5)
				c:dot(spark.X,spark.Y,22-j*2,9-j,math.deg(math.atan2(z.axis.Y,z.axis.X)),1,"ff5360",0.08+j*0.12)
			end
		end
	end
end

function Effects.draw(c,z,clock,p,warm,live)
	if z.shape == "devour" then
		rush(c,z,p,live)
	elseif z.shape == "constrict" or z.shape == "slam" then
		trap(c,z,p,live,warm,clock)
	else
		sweep(c,z,p,live,warm,clock)
	end
	if not z.motion then return nil end
	if live then return Attack.body(z,p) end
	if z.shape == "slam" then
		return z.position:Lerp(z.target,warm*warm) - Vector2.new(0, sin(warm*pi)*58)
	end
	return z.position
end

return Effects
