local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage.Modules

local SkillBuilder = require(Modules.Gameplay.Skills.SkillBuilder)

local skillBuilder = SkillBuilder.new(script.Name)
skillBuilder:SetEnableFunction(function(self)
	print("hello")
	task.delay(1, function()
		self:Destroy()
		print("Destroyed")
	end)
	return true
end)

local skill = skillBuilder:Build()

return skill
