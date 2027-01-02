-- Hand-me-down: its page in the game's options (Options > AddOns > Hand-me-down), made from ns.settings.
local ADDON, ns = ...

local category

local function Build()
	if not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterProxySetting) then return end
	local made, layout = Settings.RegisterVerticalLayoutCategory(ns.TITLE)
	for _, def in ipairs(ns.settings) do
		if def.header and layout and CreateSettingsListSectionHeaderInitializer then
			layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(def.header))
		end
		local number = type(def.default) == 'number'
		local setting = Settings.RegisterProxySetting(made, ADDON .. '_' .. def.key,
			number and Settings.VarType.Number or Settings.VarType.Boolean, def.name, def.default,
			function() return ns.Get(def.key) end, function(value) ns.Set(def.key, value) end)
		if number then
			local options = Settings.CreateSliderOptions(def.min, def.max, def.step)
			if options.SetLabelFormatter and MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Label then
				options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right)
			end
			Settings.CreateSlider(made, setting, options, def.desc)
		else
			Settings.CreateCheckbox(made, setting, def.desc)
		end
	end
	Settings.RegisterAddOnCategory(made)
	category = made
end

function ns.OpenSettings()
	if not (category and Settings and Settings.OpenToCategory) or InCombatLockdown() then return false end
	return (pcall(function() Settings.OpenToCategory(category:GetID()) end))
end

ns.On('PLAYER_LOGIN', function() ns.Try('the options page', Build) end)
ns.OnSetting(function(key)
	if key == 'enabled' and not ns.Get('enabled') then ns.PromptHide() end
	if ns.WindowRefresh then ns.WindowRefresh() end
end)
