-- Globe (Thread): everything on the globe by keys or a gamepad alone.
--
-- The game's menus need a mouse. So with a gamepad, or by the key The Globe's Menu, a menu of the globe's is a
-- list in the stone panel instead (Here.lua), and a line of it is lit:
--
--     the directions        up and down light the next line, right opens what is under it, left goes back
--     (the D-pad, or the    (keys: only while a line is lit; the gamepad's stick turns the globe all the while,
--     keys that turn)       and puts the light out)
--     the first button      presses the line that is lit (keys: Fit)
--     the second            back, one list at a time (keys: Step Out)
--
-- The first list is The Globe's Menu: what is to be done with the place whose card is open, Go To, What Is Here,
-- Ways From Here, the quest log, your group, Route, Show and Tools. What Is Here and Ways From Here are stepped
-- through in the same way; and in the quest log the directions go from quest to quest and change its order, and the
-- first button shows the quest on the globe.
--
-- A menu is not written twice: it is built by the function that builds the game's (G.Menu), told a root of ours.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.HereShow and ns.HereStep) then return end
local G = ns.G

local GOLD = '|cffffdb7a%s|r'
local BOX = 'Interface\\Buttons\\UI-CheckBox-'
local stack = {}                      -- the lists gone through: { build, entries, title, sel }
local waiting                         -- the line to light once the panel is laid: its number, or true for the first
local LIST = { flat = true }

---------------------------------------------------------------------------
-- A menu's lines
---------------------------------------------------------------------------
-- What a menu's builder is told in place of the game's own root. What it asks for that is not here does nothing
-- (methods have capitals; what a line holds has not).
local Node = {}
local function Nothing() end
local meta = { __index = function(_, key) return Node[key] or key:find('^%u') and Nothing or nil end }
local function New(one)
	one.kids = {}
	return setmetatable(one, meta)
end
local function Add(self, one)
	self.kids[#self.kids + 1] = one
	return one
end
function Node:CreateTitle(text) return Add(self, New({ kind = 'title', text = text })) end
function Node:CreateButton(text, fn, data) return Add(self, New({ kind = 'button', text = text, fn = fn, data = data })) end
function Node:CreateCheckbox(text, is, fn, data) return Add(self, New({ kind = 'check', text = text, is = is, fn = fn, data = data })) end
Node.CreateRadio = Node.CreateCheckbox
function Node:SetEnabled(on) self.off = not on end

local function Build(level)
	if level.build then
		local root = New({})
		ns.Try('the globe', level.build, root)
		level.entries = root.kids
	end
	local first = level.entries[1]
	level.title = level.title or first and first.kind == 'title' and first.text or 'Globe'
end

local function Close()
	stack = {}
	if ns.HereShowing() == LIST then ns.HereShow(nil) end
end

local function Push(level)
	local last = stack[#stack]
	if last then last.sel = ns.HereSel() end
	stack[#stack + 1] = level
	Build(level)
	waiting = true
	ns.HereShow(LIST)
end

local function Back()
	stack[#stack] = nil
	local level = stack[#stack]
	if not level then return Close() end
	Build(level)
	waiting = level.sel or true
	ns.HereShow(LIST)
end

local function Click(one)
	if #one.kids > 0 then return Push({ entries = one.kids, title = one.text:gsub('|c%x%x%x%x%x%x%x%x.*$', '') }) end
	if one.kind == 'check' then
		one.fn(one.data)
		Build(stack[#stack])
		return ns.HereFresh()
	end
	local deep = #stack
	one.fn(one.data)
	if #stack > deep then return end              -- (it opened a list of its own)
	-- (or another list in the panel: that one is stepped through then)
	if ns.HereShowing() ~= LIST and ns.HereShowing() then waiting = true end
	Close()
end

function LIST.title() return stack[#stack] and stack[#stack].title or 'Globe' end
function LIST.Lines()
	local out = {}
	local level = stack[#stack]
	if not level then return out end
	local checks = false
	for _, one in ipairs(level.entries) do checks = checks or one.kind == 'check' end
	for i, one in ipairs(level.entries) do
		if one.kind == 'title' then
			if i > 1 then out[#out + 1] = { text = GOLD:format(one.text) } end
		else
			local on = one.kind == 'check' and one.is and one.is(one.data)
			local can = not one.off and (one.fn or #one.kids > 0)
			out[#out + 1] = { text = one.text, inset = checks and one.kind ~= 'check', far = (#one.kids > 0 or one.more) and '>' or '',
				icon = one.kind == 'check' and 'box' or nil, file = one.kind == 'check' and (on and BOX .. 'Check' or BOX .. 'Up') or nil,
				click = can and function() Click(one) end or nil, does = one.kind == 'check' and (on and 'turn it off' or 'turn it on') or 'choose it',
				more = #one.kids > 0 or one.more }
		end
	end
	if #stack > 1 then out[#out + 1] = { text = 'Back', inset = checks, far = '<', click = Back, does = 'go back' } end
	return out
end

-- A menu asked for (Globe.lua's Menu): true where it is a list in the panel.
function ns.MenuAsList(build)
	if ns.GlobeCovered and ns.GlobeCovered() then return false end
	local open = ns.HereShowing() == LIST
	if not open and ns.Using() ~= 'pad' then return false end
	if not open then stack = {} end
	Push({ build = build })
	return true
end

---------------------------------------------------------------------------
-- The first list
---------------------------------------------------------------------------
local reading = false                 -- who offers what is being read (Services.lua), a little each frame
local function Nearest(root)
	root:CreateTitle('Nearest')
	reading = true
	local all = ns.ServicesUsual()
	for _, one in ipairs(all) do
		root:CreateButton(('%s  |cffa0a0a0%s, %s|r'):format(one.name, one.kind, (ns.AwayFrom(one.p))), function() ns.GoToPlace(one) end)
	end
	if #all == 0 then root:CreateButton('None is known here'):SetEnabled(false) end
end
ns.GlobeOn('frame', function()
	if not reading then return end
	local level = stack[#stack]
	if not (level and level.build == Nearest) then
		reading = false
	elseif ns.ServicesRead() then
		Build(level)
		ns.HereFresh()
	end
end)

local function First(root)
	root:CreateTitle('Globe')
	local _, view = G.Frames()
	local function More(text, fn) root:CreateButton(text, fn).more = true end
	if ns.CardLines then ns.CardLines(root) end
	More('Go To', function() ns.GoToMenu(view) end)
	root:CreateButton(ns.ZoneInView(G.look.r) and 'What Is Here' or 'Zones For Your Level', function()
		if not ns.HereOn() then ns.HereToggle() end
		waiting = true
	end)
	if ns.ServicesUsual then More('Nearest Innkeeper, Repairs And Trainer', function() G.Menu(view, Nearest) end) end
	if ns.WaysFromHere then root:CreateButton('Ways From Here', function() ns.WaysFromHere() end) end
	root:CreateButton('Quest Log', function() ns.Set('globeQuestLog', true) end)
	if ns.GlobeGroupMenu and ns.PingSeen and ns.PingSeen() then More('Your Group', function() ns.GlobeGroupMenu(view) end) end
	if ns.GlobeRouteMenu then More('Route', function() ns.GlobeRouteMenu(view) end) end
	if ns.GlobeShowMenu then More('Show', function() ns.GlobeShowMenu(view) end) end
	More('Tools', function() ns.GlobeTools(view) end)
end

---------------------------------------------------------------------------
-- Stepping
---------------------------------------------------------------------------
local function Open()
	stack = {}
	Push({ build = First })
end

-- One press: 'up', 'down', 'left', 'right', 'press', 'back', or 'menu' (the first list, or away with it). True where
-- there was something to do with it.
function ns.ListStep(what)
	if ns.QuestStep and ns.GlobeCovered and ns.GlobeCovered() then
		if what == 'menu' then
			ns.QuestLogClose()
			Open()
			return true
		end
		return ns.QuestStep(what)
	end
	local mine = ns.HereShowing() == LIST
	if what == 'menu' then
		if mine then Close() else Open() end
	elseif what == 'up' or what == 'down' then
		if waiting then return true end
		if not ns.HereStep(what == 'down' and 1 or -1) then Open() end
	elseif what == 'right' then
		local line = ns.HereLine()
		if line and line.more then ns.HerePress() end
	elseif what == 'left' or what == 'back' then
		if mine then Back() return true end
		if what == 'left' then return ns.HereLetGo() end
		return false
	elseif what == 'press' then
		return ns.HerePress()
	end
	return true
end

-- Whether the keys that turn the globe step through a list now.
function ns.ListHeld()
	return ns.GlobeCovered and ns.GlobeCovered() or ns.HereLine() ~= nil or ns.HereShowing() == LIST
end

-- (the panel is laid by now: Here.lua's own hook comes first)
ns.GlobeOn('paint', function()
	if not waiting or not ns.HereLaid() then return end
	local at = waiting
	waiting = nil
	if at == true then ns.HereStep(1) else ns.HereAt(at) end
end)
ns.GlobeOn('hide', function()
	waiting = nil
	Close()
end)

-- For the checks outside the game.
function ns.ListState()
	return { deep = #stack, open = ns.HereShowing() == LIST, line = ns.HereLine(), title = #stack > 0 and LIST.title() or nil }
end
