-- Globe (Thread): its settings without a mouse
--
-- The game's options need a mouse, and lie over the globe or put it away. So with a gamepad or keys, All Settings (in
-- Show) and Settings (in the globe's menu) are lists of the globe's own at the side: the same settings, page by page,
-- from the same table (Core.lua). A press turns one on or off; left and right change a size or a choice, held they go
-- on, and a press puts it back as it came. The globe beside it shows each change at once. What a setting does is told
-- beside the line.
local ADDON, ns = ...
if not (ns.linked and ns.MenuAsList) then return end

local max, min = math.max, math.min

local function Off(def) return def.parent and not ns.Get(def.parent) end

-- A size, or a choice of a few: its value in words, the next one on or back, and as it came.
local function Value(def)
	local now = ns.Get(def.key)
	if not def.choices then return now .. (def.percent and '%' or '') end
	for _, one in ipairs(def.choices) do if one[1] == now then return one[2] end end
	return tostring(now)
end
local function Change(def, by)
	local now = ns.Get(def.key)
	if def.choices then
		local at = 1
		for i, one in ipairs(def.choices) do if one[1] == now then at = i end end
		ns.Set(def.key, def.choices[(at - 1 + by) % #def.choices + 1][1])
	else
		ns.Set(def.key, max(def.min, min(def.max, (tonumber(now) or def.default) + by * def.step)))
	end
	ns.ListAgain(false)
end

local function Line(root, def)
	local line
	if def.key and (def.choices or def.min) then
		line = root:CreateButton(def.name, function()
			ns.Set(def.key, def.default)
			ns.ListAgain(false)
		end)
		line.key, line.stays, line.slides = '< ' .. Value(def) .. ' >', true, def.min ~= nil
		line.by = function(by) Change(def, by) end
		local came = def.default
		for _, one in ipairs(def.choices or {}) do if one[1] == came then came = one[2] end end
		line.does = 'back to ' .. came .. (def.percent and '%' or '')
	elseif def.key then
		line = root:CreateCheckbox(def.name, function() return ns.Get(def.key) and true or false end, function() ns.Set(def.key, not ns.Get(def.key)) end)
	else
		line = root:CreateCheckbox(def.name, ns.EasyOn, ns.EasyFlip)
	end
	line.tip = def.desc
	if Off(def) then line:SetEnabled(false) end
end

local function Page(page, title)
	return function(root)
		root:CreateTitle(title)
		local rest, seen = {}, {}
		for _, def in ipairs(ns.settings) do
			if def.page == page then
				if def.header then
					root:CreateTitle(def.name)
				elseif def.key or def.name == 'Easy To Read' then
					Line(root, def)
				end
			elseif def.page and not page and not seen[def.page] then
				seen[def.page] = true
				rest[#rest + 1] = def.page
			end
		end
		if #rest > 0 then root:CreateTitle('More') end
		for _, name in ipairs(rest) do
			local short = name:gsub('^Globe: ', '')
			root:CreateButton(short, function() ns.MenuAsList(Page(name, short)) end).more = true
		end
	end
end
local First = Page(nil, 'Settings')

-- The settings, for what is in your hands: this list, or the game's options.
function ns.SettingsOpen()
	if ns.Using() == 'mouse' or not ns.GlobeShown() or not ns.MenuAsList(First) then ns.GlobeOptions() end
end
