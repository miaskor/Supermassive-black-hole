local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.ArenaConfig)
local Space = require(Shared.ArenaSpace)
local Encounters = require(script.Parent.Encounters)
local Wildlife = require(script.Parent.Wildlife)

local Simulation = {}
Simulation.__index = Simulation

local START = Vector2.new(Config.worldWidth / 2, Config.worldHeight / 2)
local RIGHT = Vector2.new(1, 0)

function Simulation.new(seed)
	local self = setmetatable({ random = Random.new(seed) }, Simulation)
	self:reset("intro")
	return self
end

function Simulation:reset(mode)
	self.mode = mode
	self.run = (self.run or 0) + 1
	self.time = 0
	self.position = START
	self.move = Vector2.zero
	self.facing = RIGHT
	self.mass = Config.startMass
	self.radius = 9 + math.sqrt(self.mass - 1) * 2.15
	self.health = Config.startHealth
	self.maxHealth = Config.startHealth
	self.skill = nil
	self.grabReady = 0
	self.grabId = 0
	self.contact = nil
	self.dodgeReady = 0
	self.dashUntil = 0
	self.dashDirection = RIGHT
	self.immuneUntil = 0
	self.damageFlash = 0
	self.boss = nil
	self.hazards = {}
	self.minibosses = 0
	self.nextEncounter = self.random:NextNumber(14, 23)
	self.firstEncounter = self.random:NextInteger(1, 2)
	self.encounterId = 0
	self.effectId = 0
	self.lastEffect = nil
	Wildlife.reset(self)
end

function Simulation:effect(kind, position)
	self.effectId += 1
	self.lastEffect = { id = self.effectId, kind = kind, position = position }
end

function Simulation:gainMass(amount)
	self.mass = math.min(self.mass + amount, 99)
	self.radius = 9 + math.sqrt(self.mass - 1) * 2.15
end

function Simulation:start()
	if self.mode == "intro" or self.mode == "dead" or self.mode == "won" then
		self:reset("grow")
	end
end

function Simulation:chooseSkill(choice)
	if self.mode ~= "skill" then
		return
	end
	local skill = Config.skills[choice]
	if not skill then
		return
	end
	self.skill = skill.id
	if skill.id == "membrane" then
		self.maxHealth += 2
		self.health += 2
	end
	self.move = Vector2.zero
	self.mode = "grow"
end

function Simulation:damage()
	if self.time < self.immuneUntil then
		return
	end
	self.health = math.max(0, self.health - 1)
	self.contact = nil
	self.damageFlash = self.time + 0.27
	self.immuneUntil = self.time + 0.73
	self:effect("hit", self.position)
	if self.health == 0 then
		self.mode = "dead"
		self.move = Vector2.zero
	end
end

function Simulation:dodge()
	if (self.mode ~= "grow" and self.mode ~= "boss") or self.time < self.dodgeReady then
		return
	end
	self.dashDirection = Space.unitOr(self.move, self.facing)
	self.contact = nil
	self.facing = self.dashDirection
	self.dashUntil = self.time + Config.dashDuration
	self.dodgeReady = self.time + (self.skill == "flagellum" and 0.9 or 1.28)
	self.immuneUntil = math.max(self.immuneUntil, self.dashUntil)
end

function Simulation:grab()
	if (self.mode ~= "grow" and self.mode ~= "boss" and self.mode ~= "consume")
		or self.time < self.grabReady or self.time < self.dashUntil or self.contact then
		return
	end
	local target, index = Encounters.grabTarget(self)
	if not target and self.mode == "grow" then
		target, index = Wildlife.grabTarget(self)
	end
	self.grabId += 1
	if target then
		self.contact = { target = target, index = index, ends = self.time + Config.grabHold }
		self.grabReady = self.time + Config.grabHold + 0.17
	else
		self.grabReady = self.time + 0.16
	end
end

function Simulation:stepContact()
	local contact = self.contact
	if not contact then
		return
	end
	local target, index = contact.target, contact.index
	local reach = Config.grabReach + 6
	local valid = if index then Wildlife.canGrab(self, target, index, reach, true) else Encounters.canGrab(self, target, reach, true)
	if not valid then
		self.contact = nil
		if target.state == "windup" or target.state == "attack" or target.state == "lunge" then
			self:effect("release", target.position)
		end
	elseif self.time >= contact.ends then
		self.contact = nil
		if index then
			Wildlife.finishGrab(self, target, index)
		else
			Encounters.finishGrab(self, target)
		end
	end
end

function Simulation:movePlayer(dt)
	if self.time < self.dashUntil then
		self.position = Space.inside(self.position + self.dashDirection * Config.dashSpeed * dt, self.radius)
		return
	end
	local velocity = Space.swimVelocity(self.move, self.skill, self.contact)
	if velocity ~= Vector2.zero then
		self.facing = self.move.Unit
		self.position = Space.inside(self.position + velocity * dt, self.radius)
	end
end

function Simulation:updateProgression()
	if self.boss then
		return
	end
	if self.mass >= Config.skillMass and not self.skill then
		self.mode = "skill"
		self.contact = nil
		self.move = Vector2.zero
		self.dashUntil = 0
		return
	end
	if self.time < self.nextEncounter then
		return
	end
	if self.minibosses < Config.minibossGoal and self.mass >= Config.ambushMass then
		local kinds = { "spiked", "acidic" }
		local kind = self.minibosses == 0 and self.firstEncounter or 3 - self.firstEncounter
		Encounters.spawn(self, kinds[kind])
	elseif self.minibosses >= Config.minibossGoal and self.mass >= Config.amoebaMass then
		self.mode = "boss"
		Encounters.spawn(self, "amoeba")
	end
end

function Simulation:step(dt)
	if self.mode ~= "grow" and self.mode ~= "boss" and self.mode ~= "consume" then
		return
	end
	self.time += dt
	self:movePlayer(dt)
	if self.mode == "grow" then
		Wildlife.step(self, dt)
		if self.mode == "dead" then
			return
		end
		self:updateProgression()
	end
	if self.boss and self.boss.state ~= "defeated" then
		Encounters.step(self, dt)
	end
	self:stepContact()
end

function Simulation:snapshot()
	local showWildlife = self.mode == "intro" or self.mode == "grow" or self.mode == "skill"
		or (self.mode == "dead" and (not self.boss or self.boss.kind ~= "amoeba"))
	return {
		mode = self.mode,
		run = self.run,
		time = self.time,
		position = self.position,
		move = self.move,
		facing = self.facing,
		radius = self.radius,
		mass = self.mass,
		health = self.health,
		maxHealth = self.maxHealth,
		skill = self.skill,
		damage = self.time < self.damageFlash,
		grabId = self.grabId,
		contact = self.contact and {
			position = self.contact.target.position,
			radius = self.contact.target.radius,
			progress = math.clamp(1 - (self.contact.ends - self.time) / Config.grabHold, 0, 1),
		},
		dash = self.time < self.dashUntil,
		dashRemaining = math.max(0, self.dashUntil - self.time),
		dodgeReady = self.time >= self.dodgeReady,
		food = showWildlife and Wildlife.visible(self) or {},
		boss = Encounters.snapshot(self),
		hazards = self.hazards,
		minibosses = self.minibosses,
		effect = self.lastEffect,
	}
end

return Simulation
