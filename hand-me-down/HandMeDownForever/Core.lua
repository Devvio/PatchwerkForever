-- Hand-me-down: what every other file here stands on.
--
-- The idea: gear you no longer need is worth more to the player walking past than to a vendor. This
-- notices when something in your bags would suit someone near you and shows a small prompt. One press
-- waves at them, whispers the item's story and opens a trade with the item in it. You press the game's
-- own Trade button yourself: nothing here ever accepts a trade, and nothing is sent without your press.
--
-- Match.lua    would this item suit that player? (plain reckoning, no game calls)
-- Items.lua    what is in your bags, where each piece came from and how long you wore it
-- Story.lua    the note, and the lines an item carries from owner to owner
-- Watch.lua    looks at the players near you, one at a time
-- Give.lua     the press: the wave, the note, the trade
-- Prompt.lua   the small prompt
-- Window.lua   /hmd: your spare gear, what to keep, your own words for a piece
-- Settings.lua the options page
local ADDON, ns = ...

ns.ADDON = ADDON
ns.TITLE = 'Hand-me-down'
ns.VERSION = '0.1.0'

ns.settings = {
	{ key = 'enabled', default = true, name = 'Look For People To Give To',
		desc = 'Look at the players near you and show a prompt when something in your bags would suit one of them. Disabled, nobody is looked at; /hmd still opens your list.' },
	{ key = 'spare', default = true, name = 'Offer Spare Gear',
		desc = 'Offer gear you have never worn.' },
	{ key = 'worn', default = true, name = 'Offer Gear You Have Worn',
		desc = 'Offer gear you wore that never bound to you. Most green gear binds when worn, so these are mostly plain white pieces.' },
	{ key = 'blues', default = false, name = 'Offer Blue Gear Too',
		desc = 'Also offer rare (blue) items. Disabled, only white and green items are ever offered. Epics never are.' },
	{ key = 'mine', default = true, name = 'Hold Back What Would Suit You',
		desc = 'Do not offer a piece that is better than what you are wearing, now or once you reach its level.' },
	{ key = 'margin', default = 4, min = 1, max = 20, step = 1, name = 'How Much Better It Must Be',
		desc = 'How many item levels better than what they wear a piece must be before it is worth a prompt.' },
	{ key = 'gap', default = 2, min = 0, max = 30, step = 1, name = 'Minutes Between Prompts',
		desc = 'The least time between two prompts. Someone you target yourself does not wait for it.' },
	{ key = 'cities', default = true, name = 'In Cities And Inns Too',
		desc = 'Also look at people while you are resting.' },
	{ key = 'sound', default = false, name = 'Play A Sound',
		desc = 'Play a soft sound with the prompt.' },

	{ key = 'wave', default = true, name = 'Wave With The Offer', header = 'What they get',
		desc = 'Wave at the person when you press Offer.' },
	{ key = 'note', default = true, name = 'Whisper The Note',
		desc = 'Whisper them a short note about the item when you press Offer. Disabled, no whisper is ever sent.' },
	{ key = 'story', default = true, name = 'Pass The Story On',
		desc = 'If they have Hand-me-down too, give them the lines of everyone who owned the item before. People without it see nothing.' },
}

---------------------------------------------------------------------------
-- Small helpers
---------------------------------------------------------------------------
-- A value the game lets an addon read. (In some places it hands out "secret" values, and testing or
-- joining one is an error.)
function ns.Plain(value)
	if issecretvalue and issecretvalue(value) then return false end
	return value ~= nil
end
local Plain = ns.Plain

-- True only for a readable yes.
function ns.Yes(value)
	return Plain(value) and value and true or false
end

function ns.Print(text)
	local chat = DEFAULT_CHAT_FRAME
	if chat then chat:AddMessage('|cffe8b04bHand-me-down|r: ' .. text) end
end

local function Keep(list, line)
	list[#list + 1] = line
	while #list > 10 do table.remove(list, 1) end
end

local reported = {}
function ns.Try(label, fn, ...)
	local ok, a, b, c = pcall(fn, ...)
	if ok then return a, b, c end
	if not reported[label] then
		reported[label] = true
		ns.Print('a problem in ' .. label .. ' (said once): ' .. tostring(a))
		if ns.DB then
			local db = ns.DB()
			db.problems = db.problems or {}
			Keep(db.problems, label .. ': ' .. tostring(a))
		end
	end
	return nil
end

-- "Mira Oakheart", "Mira-Oakheart" or "Mira" gives "Mira".
function ns.First(name)
	return type(name) == 'string' and name:match('^([^%s%-]+)') or nil
end

-- A player's first name, and the name a whisper needs. On Forever a character has a surname, which
-- UnitName gives second, where other versions of the game give the realm; a whisper wants both names
-- with a space between. Should only the first come back, the game's other name function is asked.
function ns.Names(unit)
	local first, second = UnitName(unit)
	if not (Plain(first) and type(first) == 'string' and first ~= '') then return nil end
	if Plain(second) and type(second) == 'string' and second ~= '' then
		return first, first .. ' ' .. second
	end
	if GetUnitName then
		local ok, whole = pcall(GetUnitName, unit, true)
		if ok and Plain(whole) and type(whole) == 'string' and whole ~= '' then
			whole = whole:gsub('%s*%(%*%)$', '')
			if whole:find(' ', 1, true) then
				whole = whole:gsub('%-.*$', '')
			else
				whole = whole:gsub('%-', ' ')
			end
			return first:match('^(%S+)') or first, whole
		end
	end
	return first:match('^(%S+)') or first, first
end

function ns.Me()
	return (ns.Names('player')) or 'Someone'
end

-- Words that are safe to show or send: no colour codes or links, no line breaks, not too long.
function ns.Clean(text, most)
	text = tostring(text or ''):gsub('[%c|;]', ' '):gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', '')
	if most and #text > most then
		text = text:sub(1, most)
		-- (not ending in half a letter: cut back to where the last whole one ends)
		while #text > 0 and text:byte(-1) >= 128 and text:byte(-1) < 192 do text = text:sub(1, -2) end
		if #text > 0 and text:byte(-1) >= 192 then text = text:sub(1, -2) end
	end
	return text
end

---------------------------------------------------------------------------
-- Saved data
---------------------------------------------------------------------------
-- For the account: settings, kept = { [itemID] = true }, given = { ... }, met = { [player GUID] = time }.
function ns.DB()
	if type(HandMeDownForeverDB) ~= 'table' then HandMeDownForeverDB = {} end
	local db = HandMeDownForeverDB
	db.settings = db.settings or {}
	db.kept = db.kept or {}
	db.given = db.given or {}
	db.met = db.met or {}
	return db
end

-- For this character: items = { [item GUID] = where it came from and how it was worn }.
function ns.Char()
	if type(HandMeDownForeverCharDB) ~= 'table' then HandMeDownForeverCharDB = {} end
	local db = HandMeDownForeverCharDB
	db.items = db.items or {}
	return db
end

local byKey = {}
for _, def in ipairs(ns.settings) do byKey[def.key] = def end

function ns.Get(key)
	local value = ns.DB().settings[key]
	if value == nil then return byKey[key] and byKey[key].default end
	return value
end

local watchers = {}
function ns.OnSetting(fn) watchers[#watchers + 1] = fn end

function ns.Set(key, value)
	if not byKey[key] then return end
	ns.DB().settings[key] = value
	for _, fn in ipairs(watchers) do ns.Try('a setting', fn, key, value) end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local frame = CreateFrame('Frame')
local handlers = {}

-- (an event this version of the game does not know is simply not listened for)
function ns.On(event, fn)
	if not handlers[event] then
		if not pcall(frame.RegisterEvent, frame, event) then return false end
		handlers[event] = {}
	end
	table.insert(handlers[event], fn)
	return true
end

frame:SetScript('OnEvent', function(_, event, ...)
	for _, fn in ipairs(handlers[event] or {}) do ns.Try(event, fn, ...) end
end)

function ns.After(seconds, label, fn)
	C_Timer.After(seconds, function() ns.Try(label, fn) end)
end

-- The game says when it has stopped an addon from doing something. Said out loud, because otherwise a
-- press would seem to do nothing, and kept for /hmd check.
local function Stopped(addon, what)
	if addon ~= ADDON then return end
	what = Plain(what) and tostring(what) or 'something'
	local db = ns.DB()
	db.blocked = db.blocked or {}
	local seen = db.blocked[what]
	db.blocked[what] = (seen or 0) + 1
	if not seen then
		ns.Print('the game does not let an addon do this: ' .. what .. '. Please note it down; /hmd check shows it again.')
	end
end
ns.On('ADDON_ACTION_FORBIDDEN', Stopped)
ns.On('ADDON_ACTION_BLOCKED', Stopped)

---------------------------------------------------------------------------
-- /hmd
---------------------------------------------------------------------------
local function Help()
	ns.Print('commands:')
	ns.Print('  /hmd: your spare gear, what to keep, your own words for a piece')
	ns.Print('  /hmd look: look at your target now and say what would suit them')
	ns.Print('  /hmd on, /hmd off: start or stop looking for people')
	ns.Print('  /hmd note: whisper the note, or stop whispering it')
	ns.Print('  /hmd test: show the prompt as an example;  /hmd reset: put it back in its place')
	ns.Print('  /hmd given: what you have handed on;  /hmd again: forget who has been asked')
	ns.Print('  /hmd options;  /hmd check: what to tell me when something does not work')
end

local function Given()
	local given = ns.DB().given
	if #given == 0 then ns.Print('nothing handed on yet.') return end
	ns.Print(#given == 1 and 'one thing handed on:' or #given .. ' things handed on, the latest last:')
	for i = math.max(1, #given - 9), #given do
		local g = given[i]
		ns.Print(('  %s to %s, %s'):format(g.item or '?', g.to or '?', g.date or ''))
	end
end

-- What to read out when something does not work.
local function Check()
	local db = ns.DB()
	ns.Print(('version %s. Looking for people: %s.'):format(ns.VERSION, ns.Get('enabled') and 'on' or 'off'))
	local why = ns.Quiet and ns.Quiet()
	if why then ns.Print('  not looking just now: ' .. why .. '.') end
	local plates = ns.PlatesOn()
	ns.Print('  friendly name plates: ' .. (plates == nil and 'could not be read' or plates and 'on' or
		'off, so passers-by are only noticed when you target them or point at them'))
	local spare, all = ns.Spare(), ns.Bag()
	ns.Print(('  gear in your bags: %d tradeable, %d of them to offer.'):format(#all, #spare))
	ns.Print(('  people looked at since you logged in: %d; gear read: %d; no answer: %d.')
		:format(ns.counts.asked, ns.counts.read, ns.counts.silent))
	for what, times in pairs(db.blocked or {}) do ns.Print(('  the game refused: %s (%d)'):format(what, times)) end
	for _, line in ipairs(db.problems or {}) do ns.Print('  problem: ' .. line) end
end

SLASH_HANDMEDOWNFOREVER1 = '/hmd'
SLASH_HANDMEDOWNFOREVER2 = '/handmedown'
SlashCmdList.HANDMEDOWNFOREVER = function(text)
	local word = (text or ''):match('^%s*(%S*)'):lower()
	if word == '' then
		ns.Try('the list', ns.WindowToggle)
	elseif word == 'look' then
		ns.Try('looking at your target', ns.LookAtTarget)
	elseif word == 'on' or word == 'off' then
		ns.Set('enabled', word == 'on')
		ns.Print(word == 'on' and 'looking for people your spare gear would suit.' or 'no longer looking for people.')
	elseif word == 'note' then
		ns.Set('note', not ns.Get('note'))
		ns.Print(ns.Get('note') and 'the note is whispered when you press Offer.' or 'no note is whispered any more.')
	elseif word == 'test' then
		ns.Try('the prompt', ns.PromptTest)
	elseif word == 'reset' then
		ns.Try('the prompt', ns.PromptReset)
	elseif word == 'given' then
		ns.Try('what you gave', Given)
	elseif word == 'again' then
		ns.DB().met = {}
		ns.Try('who was asked', ns.Forget)
		ns.Print('everyone can be offered something again.')
	elseif word == 'options' or word == 'config' or word == 'settings' then
		if not ns.OpenSettings() then ns.Print('the options are under Options > AddOns > Hand-me-down.') end
	elseif word == 'check' then
		ns.Try('the check', Check)
	else
		Help()
	end
end

BINDING_HEADER_HANDMEDOWNFOREVER = ns.TITLE
_G['BINDING_NAME_CLICK HandMeDownForeverOffer:LeftButton'] = 'Offer The Item In The Prompt'
