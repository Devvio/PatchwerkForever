-- Sparkle (Thread): whole sets of looks (1.7.0): the colors for color blind eyes.
local _, ns = ...
if not ns.linked then return end

---------------------------------------------------------------------------
-- Color Blind Friendly Colors
---------------------------------------------------------------------------
-- Ten that lie as far from each other as ten bright colors can, for eyes that see every color and for the three
-- kinds that do not (worked out by trying; the check measures it), each near its kind's usual one where it could be.
local APART = { herb = 'ff99ff66', ore = 'ffff0000', loot = 'ff3366cc', quest = 'ffffcc00', questcorpse = 'ffff6633',
	corpse = 'ff990066', skin = 'ff6600ff', bobber = 'ff999999', other = 'ffffffff', waypoint = 'ff33ccff' }

-- Applies them; pressed while they are on, puts back what they replaced (kept in the saved file).
function ns.SparkleColours()
	local db = PatchwerkForever_Thread_SparkleDB
	local on = type(db.coloursWas) == 'table'
	for _, kind in ipairs(ns.KINDS) do
		if ns.Get('look.' .. kind[1] .. '.colour') ~= APART[kind[1]] then on = false end
	end
	if on then
		local was = db.coloursWas
		db.coloursWas = nil
		for _, kind in ipairs(ns.KINDS) do ns.Set('look.' .. kind[1] .. '.colour', was[kind[1]] or kind[3]) end
		ns.Print('Your own colors are back.')
		return
	end
	db.coloursWas = {}
	for _, kind in ipairs(ns.KINDS) do
		local key = 'look.' .. kind[1] .. '.colour'
		db.coloursWas[kind[1]] = ns.Get(key)
		ns.Set(key, APART[kind[1]])
	end
	ns.Print('Color blind friendly colors applied to every object type. Press the button again to put your own back.')
end

---------------------------------------------------------------------------
-- Saved looks
---------------------------------------------------------------------------
-- A whole set of looks: { ['herb.effect'] = 'star', ... }. Not in it: the sounds and the Show tick boxes.
local PARTS = { 'effect', 'colour', 'size', 'bright', 'height', 'speed' }

local function Now()
	local set = {}
	for _, kind in ipairs(ns.KINDS) do
		for _, part in ipairs(PARTS) do
			local key = kind[1] .. '.' .. part
			set[key] = ns.Get('look.' .. key)
		end
	end
	return set
end

-- Applies a set; what it does not name stays. How many settings it changed.
local function Wear(set)
	local changed = 0
	for _, kind in ipairs(ns.KINDS) do
		for _, part in ipairs(PARTS) do
			local key = kind[1] .. '.' .. part
			if set[key] ~= nil and ns.Get('look.' .. key) ~= set[key] then
				ns.Set('look.' .. key, set[key])
				changed = changed + 1
			end
		end
	end
	return changed
end

local function Kept()
	local db = PatchwerkForever_Thread_SparkleDB
	db.looks = type(db.looks) == 'table' and db.looks or {}
	return db.looks
end

function ns.LookSave(slot)
	Kept()[slot] = Now()
	ns.Print(('Every object type\'s look is saved as look %d.'):format(slot))
end

function ns.LookUse(slot)
	local set = Kept()[slot]
	if type(set) ~= 'table' then
		ns.Print(('Look %d is empty. Save Look %d on Sparkle: Saved Looks keeps the looks you have now.'):format(slot, slot))
		return
	end
	local changed = Wear(set)
	ns.Print(changed > 0 and ('Look %d applied.'):format(slot) or ('Look %d is what you have now.'):format(slot))
end

---------------------------------------------------------------------------
-- A look to give away
---------------------------------------------------------------------------
-- As text: "PFS1;herb=star,73ff73,110,100,-40,100;ore=..." (the parts in the order of PARTS).
local MARK = 'PFS1'
local function Entries()
	local out = {}
	for _, def in ipairs(ns.settings) do if def.key then out[def.key] = def end end
	return out
end

function ns.LookText()
	local out = { MARK }
	for _, kind in ipairs(ns.KINDS) do
		local parts = {}
		for i, part in ipairs(PARTS) do
			local value = ns.Get('look.' .. kind[1] .. '.' .. part)
			parts[i] = part == 'colour' and value:sub(-6) or tostring(value)
		end
		out[#out + 1] = kind[1] .. '=' .. table.concat(parts, ',')
	end
	return table.concat(out, ';')
end

-- A part as it came, made sure of: an effect there is, a color that is one, a number on its slider; else nothing.
local function Sound(def, part, text)
	if part == 'effect' then
		for _, choice in ipairs(def.choices) do if choice[1] == text then return text end end
	elseif part == 'colour' then
		return text:match('^%x%x%x%x%x%x$') and 'ff' .. text:lower() or nil
	else
		local n = tonumber(text)
		if not n or n ~= n then return nil end
		n = math.min(def.max, math.max(def.min, n))
		return def.min + math.floor((n - def.min) / def.step + 0.5) * def.step
	end
end

-- The set in a text, and how many kinds are in it; nothing when it is not one.
function ns.LookFrom(text)
	if type(text) ~= 'string' or #text > 4000 then return nil end
	text = text:gsub('%s', '')
	local body = text:match('^' .. MARK .. ';(.+)$')
	if not body then return nil end
	local defs, set, kinds = Entries(), {}, 0
	for kind, list in body:gmatch('(%a+)=([^;]+)') do
		if defs['look.' .. kind .. '.effect'] then
			local i = 0
			for value in list:gmatch('[^,]+') do
				i = i + 1
				local part = PARTS[i]
				if part then set[kind .. '.' .. part] = Sound(defs['look.' .. kind .. '.' .. part], part, value) end
			end
			kinds = kinds + 1
		end
	end
	if kinds == 0 then return nil end
	return set, kinds
end

-- The little window with the text in it: to copy from, or to paste into.
local box
local function Box()
	if box then return box end
	box = CreateFrame('Frame', 'PatchwerkForeverSparkleLooks', UIParent)
	box:SetSize(460, 96)
	box:SetPoint('CENTER', UIParent, 'CENTER', 0, 60)
	box:SetFrameStrata('FULLSCREEN_DIALOG')
	box:EnableMouse(true)
	box:Hide()
	local ground = box:CreateTexture(nil, 'BACKGROUND')
	ground:SetAllPoints(box)
	ground:SetColorTexture(0.05, 0.045, 0.04, 0.95)
	box.words = box:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	box.words:SetPoint('TOP', box, 'TOP', 0, -14)
	box.words:SetWidth(430)
	local ok, edit = pcall(CreateFrame, 'EditBox', nil, box, 'InputBoxTemplate')
	if not ok then
		edit = CreateFrame('EditBox', nil, box)
		pcall(edit.SetFontObject, edit, 'GameFontHighlight')
	end
	edit:SetSize(420, 24)
	edit:SetPoint('BOTTOM', box, 'BOTTOM', 2, 16)
	edit:SetAutoFocus(false)
	edit:SetScript('OnEscapePressed', function() box:Hide() end)
	-- (a button for who has no keyboard at hand)
	box.done = CreateFrame('Button', nil, box, 'UIPanelButtonTemplate')
	box.done:SetSize(80, 22)
	box.done:SetPoint('TOP', box, 'BOTTOM', 0, -4)
	box.done:SetText(rawget(_G, 'OKAY') or 'Okay')
	box.done:SetScript('OnClick', function() ns.Try('the shared look', box.Enter) end)
	edit:SetScript('OnEnterPressed', function() ns.Try('the shared look', box.Enter) end)
	box.edit = edit
	local special = rawget(_G, 'UISpecialFrames')
	if type(special) == 'table' then table.insert(special, 'PatchwerkForeverSparkleLooks') end
	return box
end

local function Open(words, text, enter)
	local b = Box()
	b.words:SetText(words)
	b.Enter = enter
	b.edit:SetText(text)
	b:Show()
	b.edit:SetFocus()
	b.edit:HighlightText()
end

function ns.LookShare()
	Open('Press Ctrl+C to copy your looks, then Escape.', ns.LookText(), function() box:Hide() end)
end

function ns.LookPaste()
	Open('Press Ctrl+V to paste the looks, then Enter.', '', function()
		local set, kinds = ns.LookFrom(box.edit:GetText())
		if not set then
			ns.Print('That is not a look from Sparkle. It begins with ' .. MARK .. '.')
			return
		end
		box:Hide()
		Wear(set)
		ns.Print(('Shared looks applied to %d object types.'):format(kinds))
	end)
end
