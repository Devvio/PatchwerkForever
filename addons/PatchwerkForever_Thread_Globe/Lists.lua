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

local BOX = 'Interface\\Buttons\\UI-CheckBox-'
local stack = {}                      -- the lists gone through: { build, entries, title, sel }
local LIST = { flat = true, menu = true }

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
	one.apart, self.apart = self.apart, nil
	self.kids[#self.kids + 1] = one
	return one
end
-- (what comes after it stands apart from what is before)
function Node:CreateDivider() self.apart = true end
function Node:CreateTitle(text) return Add(self, New({ kind = 'title', text = text })) end
function Node:CreateButton(text, fn) return Add(self, New({ kind = 'button', text = text, fn = fn })) end
function Node:CreateCheckbox(text, is, fn) return Add(self, New({ kind = 'check', text = text, is = is, fn = fn })) end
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

local function Close(light)
	stack = {}
	if ns.HereShowing() == LIST then ns.HereShow(nil, light) end
end

local function Push(level)
	local last = stack[#stack]
	if last then last.sel = ns.HereSel() end
	stack[#stack + 1] = level
	Build(level)
	ns.HereShow(LIST, true)
end

local function Back()
	stack[#stack] = nil
	local level = stack[#stack]
	if not level then return Close() end
	Build(level)
	ns.HereShow(LIST, level.sel or true)
end

local function Click(one)
	if #one.kids > 0 then return Push({ entries = one.kids, title = one.text:gsub('|c%x%x%x%x%x%x%x%x.*$', '') }) end
	if one.kind == 'check' then
		one.fn()
		Build(stack[#stack])
		return ns.HereFresh()
	end
	if one.stays then return one.fn() end
	if stack[#stack].alone then          -- (a page to be read goes first: what is pressed is the globe's, or a list of its own)
		Close(one.light)
		return one.fn()
	end
	local top = stack[#stack]
	one.fn()
	if stack[#stack] and stack[#stack] ~= top then return end              -- (it opened a list of its own)
	-- (or another list in the panel: that one is stepped through then)
	if ns.HereShowing() ~= LIST and ns.HereShowing() then ns.HereLight(true) end
	Close(one.light)
end

-- (as high as the window lets it be: a page to be read, and no menu)
function LIST.tall() return stack[1] and stack[1].alone end
function LIST.title() return stack[#stack] and stack[#stack].title or 'Globe' end
function LIST.Lines()
	local out = {}
	local level = stack[#stack]
	if not level then return out end
	local checks = false
	for _, one in ipairs(level.entries) do checks = checks or one.kind == 'check' end
	for i, one in ipairs(level.entries) do
		if one.kind == 'title' then
			if i > 1 then out[#out + 1] = { text = one.text, head = true } end
		else
			local on = one.kind == 'check' and one.is()
			local can = not one.off and (one.fn or #one.kids > 0)
			out[#out + 1] = { text = one.text, inset = checks and one.kind ~= 'check', far = one.key or (#one.kids > 0 or one.more) and '>' or '',
				icon = one.kind == 'check' and 'box' or nil, file = one.kind == 'check' and (on and BOX .. 'Check' or BOX .. 'Up') or nil,
				click = can and function() Click(one) end or nil, does = one.does or one.kind == 'check' and (on and 'turn it off' or 'turn it on') or 'choose it',
				more = #one.kids > 0 or one.more, apart = one.apart, tip = one.tip, by = can and one.by, slides = one.slides,
				state = one.kind == 'check' and (on and 'on' or 'off') or one.by and one.key or nil }
		end
	end
	if #stack > 1 then out[#out + 1] = { text = 'Back', inset = checks, apart = true, far = '<', click = Back, does = 'go back' } end
	return out
end

-- A menu asked for (Globe.lua's Menu): true where it is a list in the panel.
function ns.MenuAsList(build)
	if ns.GlobeCovered and ns.GlobeCovered() then return false end
	local open = ns.HereShowing() == LIST
	if ns.Using() == 'mouse' and (not open or stack[1].alone) then return false end
	if not open then stack = {} end
	Push({ build = build })
	return true
end

-- A list that is one with the mouse too (Controls.lua): opened alone; its lines asked for again (top: from the
-- first one on); and what builds the list that is open.
function ns.ListOpen(build)
	stack = { { build = build, alone = true } }
	Build(stack[1])
	ns.HereShow(LIST, ns.Using() ~= 'mouse' or nil)
end
function ns.ListAgain(top)
	local level = stack[#stack]
	if not level then return end
	level.title = nil
	Build(level)
	if top then ns.HereShow(LIST, ns.Using() ~= 'mouse' or nil) else ns.HereFresh() end
end
function ns.ListBuild() return ns.HereShowing() == LIST and stack[#stack] and stack[#stack].build or nil end

---------------------------------------------------------------------------
-- The first list
---------------------------------------------------------------------------
local function Nearest(root)
	root:CreateTitle('Nearest')
	local all = ns.ServicesUsual()
	for _, one in ipairs(all) do
		root:CreateButton(ns.With(one.name, ns.PlaceAbout(one)), function() ns.GoToPlace(one) end)
	end
	if #all == 0 then root:CreateButton('None is known here'):SetEnabled(false) end
end
-- (made again when it is known who offers what: Services.lua)
local function Asked() return stack[#stack] and stack[#stack].build == Nearest end
if ns.WorkersFor then
	ns.WorkersFor(Asked, function()
		if not Asked() then return end
		Build(stack[#stack])
		ns.HereFresh()
	end)
end

local function First(root)
	root:CreateTitle('Globe')
	local undo = ns.UndoSays(true)
	if undo then root:CreateButton(undo, function() ns.Undo() end) end
	local _, view = G.Frames()
	local function More(text, fn) root:CreateButton(text, fn).more = true end
	if ns.CardLines then ns.CardLines(root) end
	More('Go To', function() ns.GoToMenu(view) end)
	root:CreateButton('Find A Place', ns.FindAPlace)
	if ns.GlobeGroupMenu and ns.PingSeen and ns.PingSeen() then More('Your Group', function() ns.GlobeGroupMenu(view) end) end
	root:CreateButton(ns.ZoneInView(G.look.r) and 'What Is Here' or 'Zones For Your Level', function()
		if not ns.HereOn() then ns.Kept().here = true end
	end).light = true
	if ns.ServicesUsual then More('Nearest Innkeeper, Repairs And Trainer', function() G.Menu(view, Nearest) end) end
	if ns.WaysFromHere then root:CreateButton('Ways From Here', function() ns.WaysFromHere() end) end
	root:CreateButton('Quest Log', function() ns.Set('globeQuestLog', true) end)
	if ns.GlobeRouteMenu then More('Route', function() ns.GlobeRouteMenu(view) end) end
	if ns.GlobeShowMenu then More('Show', function() ns.GlobeShowMenu(view) end) end
	More('Tools', function() ns.GlobeTools(view) end)
	More('Settings', ns.SettingsOpen)
	More('Controls', ns.ControlsOpen)
end

-- What Is Here by one press: open, with its first line lit, or away; and into another list that is there and not stepped
-- through.
ns.GlobeOn('key', function(what)
	if what ~= 'here' then return false end
	ns.QuestLogClose()
	if ns.HereShowing() and not ns.ListOn() and ns.HereUp() and not ns.HereLine() and ns.HereStep(1) then return true end
	stack = {}
	ns.HereToggle(true)
	return true
end)

---------------------------------------------------------------------------
-- Stepping
---------------------------------------------------------------------------
local function Open()
	stack = {}
	Push({ build = First })
end

local FAR = { pageup = { -1, 'page' }, pagedown = { 1, 'page' }, first = { -1, 'end' }, last = { 1, 'end' } }

-- The lit line, where left and right change it (a setting: Settings.lua); nil where they do not.
local function Slides()
	local line = ns.HereShowing() == LIST and ns.HereLine()
	return line and line.by and line or nil
end
ns.ListSlides = Slides

-- One press: 'up', 'down', 'left', 'right', 'pageup', 'pagedown', 'first', 'last', 'press', 'back', or 'menu' (the
-- first list, or away with it). held: it is held down, and does not go round from the last line to the first. True
-- where there was something to do with it.
function ns.ListStep(what, held)
	if ns.QuestStep and ns.GlobeCovered and ns.GlobeCovered() then
		if what == 'menu' then
			ns.QuestLogClose()
			Open()
			return true
		end
		return ns.QuestStep(what, held, FAR[what])
	end
	if ns.LettersOn() then
		ns.LettersStep(what)
		return true
	end
	local mine = ns.HereShowing() == LIST
	if not mine and not ns.HereLine() and ns.CardStep(what) then return true end
	if what == 'menu' then
		if mine then Close() else Open() end
	elseif what == 'up' or what == 'down' then
		-- (a list that is there and not stepped through is not what they open: it is always the menu, and What Is Here's own
		-- button steps into it)
		if not (mine or ns.HereLine()) or not ns.HereStep(what == 'down' and 1 or -1, held) then Open() end
	elseif FAR[what] then
		return ns.HereStep(FAR[what][1], held, FAR[what][2])
	elseif (what == 'left' or what == 'right') and Slides() then
		Slides().by(what == 'right' and 1 or -1)
	elseif what == 'right' then
		local line = ns.HereLine()
		if line and line.more then ns.HerePress() end
	elseif what == 'left' or what == 'back' then
		if mine then Back() return true end
		if what == 'left' then return ns.HereBack() or ns.HereLetGo() end
		return false
	elseif what == 'press' then
		return ns.HerePress()
	end
	return true
end

-- A key or button held goes on stepping: after a moment, then faster the longer it is held, to the end and no
-- further. what: which step it is, or nil as it is let go of.
local FIRST, THEN, FAST, SOON, PAGES = 0.36, 0.11, 0.05, 8, 0.32      -- seconds; and after so many steps it is fast
local GOES = { up = THEN, down = THEN, pageup = PAGES, pagedown = PAGES }
local hold                            -- { what, left (seconds to the next step), n }
function ns.ListHold(what)
	local every = what and (GOES[what] or Slides() and Slides().slides and THEN) or nil
	hold = every and { what = what, left = FIRST, n = 0, every = every } or nil
	return what and ns.ListStep(what)
end
ns.GlobeOn('frame', function(elapsed)
	if not hold then return end
	if not ns.ListHeld() then hold = nil return end
	hold.left = hold.left - (elapsed or 0)
	if hold.left > 0 then return end
	hold.n = hold.n + 1
	hold.left = hold.every == THEN and hold.n > SOON and FAST or hold.every
	ns.ListStep(hold.what, true)
end)

-- Whether the keys that turn the globe step through a list now (left and right: or along a card's buttons).
function ns.ListHeld(what)
	if ns.LettersOn() or (what == 'left' or what == 'right') and ns.CardPress() then return true end
	return ns.GlobeCovered and ns.GlobeCovered() or ns.HereLine() ~= nil or ns.HereShowing() == LIST
end

ns.GlobeOn('hide', function() Close() end)

-- What going back does while a list is stepped through, in words.
function ns.ListOn() return ns.HereShowing() == LIST end
function ns.ListBack()
	return ns.HereShowing() == LIST and (#stack > 1 and 'Back' or 'Close the menu') or 'Leave the list'
end

-- For the checks outside the game.
function ns.ListState()
	return { deep = #stack, open = ns.HereShowing() == LIST, line = ns.HereLine(), title = #stack > 0 and LIST.title() or nil }
end
