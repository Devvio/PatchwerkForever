-- Globe (Thread): the keyboard, with nothing bound.
--
-- While the globe is open these keys work it, as its own bindings do (Key Bindings, Patchwerk Forever); a key
-- bound there to an action of the globe's does that instead.
--
--     arrows                    turn the globe, or step through a list or the quest log
--     Page Up, Page Down        closer, further away (and + and - of the number pad; Shift with up and down)
--     Home                      Where I Am
--     Backspace                 step back out
--     Ctrl-F                    Find A Place
--   and once you are using keys (the cross is in the middle of the picture):
--     Enter                     choose what the cross is on, or the line that is lit
--     Tab                       the next mark
--     Space                     The Globe's Menu
--     + and -                   closer, further away
--
-- They are the game's keys first. The globe has them only while it is plain that it is meant: in full screen, or
-- with the pointer over its window; never in a fight, never while you type, and never a key that casts, uses an
-- item or runs a macro. Letters are never taken. Everything else goes on to whatever it is bound to.
--
-- How: a frame that hears every key and says of each whether the game may have it too. Saying so is refused in a
-- fight, so then the frame is hidden and hears nothing.
local ADDON, ns = ...
if not (ns.linked and ns.G) then return end
local G = ns.G

-- key = { what it does (Globe.lua's GlobeKey), only while keys are used }
local KEYS = {
	LEFT = { 'left' }, RIGHT = { 'right' }, UP = { 'up' }, DOWN = { 'down' },
	PAGEUP = { 'in' }, PAGEDOWN = { 'out' }, NUMPADPLUS = { 'in' }, NUMPADMINUS = { 'out' }, ['SHIFT-UP'] = { 'in' }, ['SHIFT-DOWN'] = { 'out' },
	['='] = { 'in', true }, ['-'] = { 'out', true },
	HOME = { 'me' }, END = { 'whole' }, ['CTRL-L'] = { 'questlog' }, ['CTRL-H'] = { 'here' }, BACKSPACE = { 'back' }, ['CTRL-F'] = { 'find' },
	['SHIFT-LEFT'] = { 'markleft' }, ['SHIFT-RIGHT'] = { 'markright' }, ['SHIFT-TAB'] = { 'markback', true },
	ENTER = { 'fit', true }, NUMPADENTER = { 'fit', true }, TAB = { 'next', true }, SPACE = { 'menu', true },
}
-- (while a list is stepped through; in the quest log, Page Up and Down scroll its page as they would zoom)
local LISTED = { HOME = 'first', END = 'last', PAGEUP = 'pageup', PAGEDOWN = 'pagedown' }
-- The key an action is told by, where none is bound to it (its name in Bindings.xml).
local SAID = { LEFT = 'LEFT', RIGHT = 'RIGHT', UP = 'UP', DOWN = 'DOWN', IN = 'PAGEUP', OUT = 'PAGEDOWN', ME = 'HOME', BACK = 'BACKSPACE',
	WHOLE = 'END', QUESTLOG = 'CTRL-L', HERE = 'CTRL-H', FIND = 'CTRL-F', MARKLEFT = 'SHIFT-LEFT', MARKRIGHT = 'SHIFT-RIGHT', MARKBACK = 'SHIFT-TAB', FIT = 'ENTER', NEXT = 'TAB', MENU = 'SPACE' }
local HELD = { left = true, right = true, up = true, down = true, ['in'] = true, out = true }
local CASTS = { '^SPELL ', '^ITEM ', '^MACRO ', '^CLICK ', 'ACTIONBUTTON', 'MULTICAST', '^MULTIACTIONBAR', '^SHAPESHIFT', '^BONUSACTION' }

local catcher
local down = {}                       -- the keys held that the globe took: key = what it does
local passing = true                  -- what the game was last told: it may have the key too

local function Wanted()
	local window = ns.GlobeWindow()
	return window and window:IsShown() and ns.Get('globePad') and not InCombatLockdown() and true or false
end

local function Chord(key)
	if IsAltKeyDown and IsAltKeyDown() then return 'ALT-' .. key end
	if IsControlKeyDown and IsControlKeyDown() then return 'CTRL-' .. key end
	if IsShiftKeyDown and IsShiftKeyDown() then return 'SHIFT-' .. key end
	return key
end

-- What the globe does with a key now; nil where it is the game's.
local function Mine(chord)
	local one, step = KEYS[chord], nil
	if LISTED[chord] and ns.ListHeld() and (chord == 'HOME' or chord == 'END' or not ns.GlobeCovered()) then one, step = LISTED, LISTED[chord] end
	if not one then return nil end
	if one[2] and ns.Using() ~= 'keys' then return nil end
	local window = ns.GlobeWindow()
	if not (G.Full() or window:IsMouseOver() or ns.Using() == 'keys') then return nil end
	local ask = rawget(_G, 'GetBindingAction')
	local ok, action = pcall(ask or error, chord, true)
	if ok and type(action) == 'string' then
		if action:find('^PATCHWERKFOREVER_') then return nil end       -- (the binding does it)
		for _, cast in ipairs(CASTS) do
			if action:find(cast) then return nil end
		end
	end
	return step and 'step' or one[1], step
end

local function Pass(on)
	if on ~= passing and catcher.SetPropagateKeyboardInput and pcall(catcher.SetPropagateKeyboardInput, catcher, on) then passing = on end
end

local function Up(key)
	local what = down[key]
	if not what then return false end
	down[key] = nil
	if what == 'step' then ns.ListHold(nil) elseif HELD[what] then ns.GlobeKey(what, false) end
	return true
end

local function KeyDown(_, key)
	local what, step
	if not InCombatLockdown() then what, step = Mine(Chord(key)) end
	Pass(not what)
	if not what then return end
	Up(key)
	down[key] = what
	ns.Try('the globe', ns.GlobeKey, what, step or HELD[what] and true or nil)
end
-- (a key let go of goes to the game where its press did: you do not run on)
local function KeyUp(_, key) Pass(not Up(key)) end

local function Release()
	for key in pairs(down) do Up(key) end
end

local function Set()
	local want = Wanted()
	if not catcher then
		if not want then return end
		catcher = CreateFrame('Frame', nil, (ns.GlobeWindow()))
		catcher:Hide()
		catcher:SetScript('OnKeyDown', KeyDown)
		catcher:SetScript('OnKeyUp', KeyUp)
		catcher:SetScript('OnHide', Release)
		if catcher.SetPropagateKeyboardInput then pcall(catcher.SetPropagateKeyboardInput, catcher, true) end
		if catcher.EnableKeyboard then pcall(catcher.EnableKeyboard, catcher, true) end
	end
	if want then Pass(true) elseif catcher:IsShown() then Release() end
	catcher:SetShown(want)
end

ns.GlobeOn('show', Set)
ns.GlobeOn('hide', Set)
ns.On('PLAYER_REGEN_DISABLED', function()
	if not catcher then return end
	Pass(true)
	Release()
	catcher:Hide()
end)
ns.On('PLAYER_REGEN_ENABLED', Set)
ns.OnSetting(function(key) if key == 'globePad' then Set() end end)

-- The key of the globe's own that does an action, as the game writes it; nil while they are off.
function ns.KeyOwn(action)
	return SAID[action] and ns.Get('globePad') and ns.KeyText(SAID[action]) or nil
end

-- Whether all of these actions are the globe's own keys: none of them bound by you.
function ns.KeysPlain(...)
	if not ns.Get('globePad') then return false end
	for i = 1, select('#', ...) do
		if ns.BindingName('PATCHWERKFOREVER_GLOBE_' .. select(i, ...)) then return false end
	end
	return true
end

-- For the checks outside the game.
function ns.KeysState()
	local n = 0
	for _ in pairs(down) do n = n + 1 end
	return { catcher = catcher, held = n, on = catcher and catcher:IsShown() or false, keys = KEYS }
end
