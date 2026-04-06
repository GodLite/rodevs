export type SkillType = "Active" | "Toggle" | "Passive"

export type NumberSkillProperty = number
export type StringSkillProperty = string
export type BoolSkillProperty = boolean

export type SkillProperties = {
	range : NumberSkillProperty?,
	damage : NumberSkillProperty?,
	duration : NumberSkillProperty?,
	heal : NumberSkillProperty?,
	speed : NumberSkillProperty?,
}

export type SkillSettings = {
	id : string,
	name : string,
	type : SkillType,
	times : {[string] : number},
	cooldown : NumberSkillProperty,
	properties : SkillProperties,
}

export type ActiveSkill = {
	Enable : (self : ActiveSkill, ...any) -> boolean,
	Disable : (self : ActiveSkill) -> boolean,
	Method : (self : ActiveSkill, ...any) -> (),
	Fire : (self : ActiveSkill, ...any) -> (),

	GetDataField : (self : ActiveSkill, field : string) -> any,
	SetDataField : (self : ActiveSkill, field : string, data : any) -> (),

	activateTime : number,
	deactivateTime : number,

	enabled : boolean,

	character : Model,
	skill : Skill,

	Destroy : (self : ActiveSkill) -> (),
}

export type Skill = {
	Initiate : (self : Skill, character : Model, stateData : string, ...any) -> (),
	RemoveActiveSkill : (self : Skill, activeSkill : ActiveSkill) -> (),
	RemoveCharacter : (self : Skill, character : Model) -> (),

	id : string,
	name : string,
	type : SkillType,
	cooldown : number,
	times : {[string] : number},
	properties : SkillProperties,

	enableFunction : ((...any) -> boolean)?,
	disableFunction : (() -> boolean)?,
	methodFunction : ((...any) -> ())?,
	fireFunction : ((...any) -> ())?,
	
	activeSkills : {[Model] : ActiveSkill},
}

local SkillBuilder = {}

local Skill = {} :: Skill
local ActiveSkill = {} :: ActiveSkill

function SkillBuilder.new(id : string)
	local self = setmetatable({}, {__index = SkillBuilder})

	self.id = id
	self.name = ""
	self.type = "Active" :: SkillType
	self.cooldown = 0
	self.constants = {}
	self.times = {}
	self.properties = {} :: SkillProperties
	self.activeSkills = {} :: {[Model] : ActiveSkill}

	return self
end

function SkillBuilder.fromSettings(settings : SkillSettings)
	local self = setmetatable(settings, {__index = SkillBuilder})

	self.activeSkills = {} :: {[Model] : ActiveSkill}

	return self
end

function SkillBuilder:SetEnableFunction(func : (self : ActiveSkill, ...any) -> boolean)
	self.enableFunction = func
	return self
end

function SkillBuilder:SetDisableFunction(func : (self : ActiveSkill) -> boolean)
	self.disableFunction = func
	return self
end

function SkillBuilder:SetMethodFunction(func : (self : ActiveSkill, ...any) -> ())
	self.methodFunction = func
	return self
end

function SkillBuilder:SetFireFunction(func : (self : ActiveSkill, ...any) -> ())
	self.fireFunction = func
	return self
end

function SkillBuilder:SetName(name : string)
	self.name = name
	return self
end

function SkillBuilder:SetType(type : SkillType)
	self.type = type
	return self
end

function SkillBuilder:SetCooldown(cooldown : number)
	self.cooldown = cooldown
	return self
end

function SkillBuilder:SetProperty(key : string, value : any)
	self.properties[key] = value
	return self
end

function SkillBuilder:Build() : Skill
	setmetatable(self, nil)
	
	local skill = setmetatable(self, {__index = Skill}) :: Skill

	skill.activeSkills = self.activeSkills or {}

	return skill
end

function Skill:Initiate(character : Model, stateData : string, ...)
	local activeSkill = self.activeSkills[character]
	if not activeSkill then
		activeSkill = ActiveSkill.new(character, self :: Skill)
		self.activeSkills[character] = activeSkill
	end

	local skillType = self.type

	if stateData == "Enable" then
		activeSkill:Enable(...)
	elseif stateData == "Disable" then
		if skillType ~= "Active" then
			activeSkill:Disable()
		end
	elseif stateData == "Method" then
		activeSkill:Method(...)
	end
end

function Skill:RemoveActiveSkill(activeSkill : ActiveSkill)
	for character, as in pairs(self.activeSkills) do
		if activeSkill == as then
			self.activeSkills[character] = nil
			break
		end
	end
end

function Skill:RemoveCharacter(character : Model)
	local activeSkill = self.activeSkills[character]
	self.activeSkills[character] = nil
end

function ActiveSkill.new(character : Model, skill : Skill) : ActiveSkill
	local self = setmetatable({
		enabled = false,
		activateTime = 0,
		deactivateTime = 0,
		character = character,
		skill = skill,
		data = {},
	}, {__index = ActiveSkill})

	self.connection = character.Destroying:Connect(function()
		self:Destroy()
	end)

	return self
end

function ActiveSkill:Enable(...)
	if self.enabled then return false end

	local result = true
	if self.skill.enableFunction then
		result = self.skill.enableFunction(self, ...)
	end
	
	self.enabled = result
	if result then
		self.activateTime = os.clock()
	end

	return result
end

function ActiveSkill:Disable()
	if not self.enabled then return false end

	local result = true
	if self.skill.disableFunction then
		result = self.skill.disableFunction(self)
	end

	self.enabled = not result
	if result then
		self.deactivateTime = os.clock()
	end

	return result
end

function ActiveSkill:Method(...)
	if not self.enabled then return end

	if self.skill.methodFunction then
		self.skill.methodFunction(self, ...)
	end
end

function ActiveSkill:Fire(...)
	if not self.enabled then return end
	
	if self.skill.fireFunction then
		self.skill.fireFunction(self, ...)
	end
end

function ActiveSkill:GetDataField(field : string)
	return self.data[field]
end

function ActiveSkill:SetDataField(field : string, data : any)
	self.data[field] = data
end

function ActiveSkill:Destroy()
	self:Disable()

	if self.connection then
		self.connection:Disconnect()
	end

	self.skill:RemoveCharacter(self.character)

	for key in pairs(self) do
		self[key] = nil
	end

	setmetatable(self, nil)
end

return SkillBuilder
