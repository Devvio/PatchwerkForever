-- Globe (Thread): a gamepad.
--
-- While the globe is open (and Use It By Gamepad And Keys is on, and you are not in combat), a frame the
-- size of the window takes the gamepad: the left stick turns the globe, the right stick (up and down)
-- and the triggers zoom, the first button fits the zone at the middle of the picture (or presses the
-- mark there), the second steps out, and closes the window from the whole globe, the third turns the
-- globe to the next mark, the fourth sets or clears the map pin at the middle. The D-pad steps through the
-- lists: the globe's menu, or the one that is open, and the shoulder buttons go a page of it at a time
-- (Lists.lua); held, they go on. With no list they go to the mark on the left and on
-- the right, left and right of the D-pad open the quest log and What Is Here, and the sticks pressed are Where I Am
-- and the whole globe. Every other button is passed on to whatever it is bound to. In combat the frame is
-- hidden and the gamepad is the game's again: taking and passing on buttons are things the game lets an addon do only out of combat.
--
-- The sticks and the buttons are taken by two frames. The sticks' frame stands over everything and never
-- passes them on, so your character neither walks nor turns the camera while you turn the globe (as Console
-- Port's own rings hold the sticks). The buttons' frame passes on, one press at a time, those the globe has no
-- use for: were it one frame, passing a button on would let the sticks through to the game as well.
--
-- The globe's key bindings (Bindings.xml) are also listed with Console Port's own, so its settings can
-- give any of them to a button.
local ADDON, ns = ...
if not (ns.linked and ns.G) then return end
local G = ns.G

local abs, sqrt, min = math.abs, math.sqrt, math.min
local DEAD = 0.16                     -- a stick this near its rest is at rest
local BEND = 1.8                      -- how it quickens toward the rim: half way out is a quarter of the way there
local FAST, ZOOMS_BY = 1.9, 1.4       -- at the rim, in the speeds of a key held (Globe.lua)
-- (a stick that wears does not come back to its middle: held as still as only a stick alone is, near its rest, that
-- is its rest)
local STILL, ALONE, WORN = 0.02, 4, 0.32      -- how still, for how long (seconds), and how far from the middle at most
local PRESS = { PAD1 = 'fit', PAD2 = 'back', PAD3 = 'next', PAD4 = 'pin' }
local STEP = { PADDUP = 'up', PADDDOWN = 'down', PADDLEFT = 'left', PADDRIGHT = 'right',      -- (through a list: Lists.lua)
	PADLSHOULDER = 'pageup', PADRSHOULDER = 'pagedown' }
-- (with no list and no card to step through)
local PART = { PADDLEFT = 'questlog', PADDRIGHT = 'here', PADLSTICK = 'me', PADRSTICK = 'whole', PADLSHOULDER = 'markleft', PADRSHOULDER = 'markright' }
local HOLD = { PADLTRIGGER = 'out', PADRTRIGGER = 'in' }
local TURNS = { Movement = true, Left = true }
local ZOOMS = { Camera = true, Right = true }

local catcher                         -- the buttons
local holder                          -- the sticks
local state = { taken = false, why = 'closed' }      -- (by: 'pad' or 'keys', whichever turned the globe last)

local sticks = {}                     -- each by its name: { x, y (as told last), at (since when so), rx, ry (its rest) }

-- How fast a stick at x, y goes, and which way: { across, up }, by how far out it is, whatever its way.
local function Live(stick, x, y)
	local one = sticks[stick]
	if not one then
		one = { x = 0, y = 0, at = 0, rx = 0, ry = 0 }
		sticks[stick] = one
	end
	x, y = type(x) == 'number' and x or 0, type(y) == 'number' and y or 0
	if abs(x - one.x) + abs(y - one.y) > STILL then one.x, one.y, one.at = x, y, GetTime() end
	if x * x + y * y < 0.0025 then one.rx, one.ry = 0, 0 end      -- (back at its middle after all)
	x, y = x - one.rx, y - one.ry
	local far = sqrt(x * x + y * y)
	if far < DEAD then return 0, 0 end
	local k = min(1, (far - DEAD) / (1 - DEAD)) ^ BEND / far
	return x * k, y * k
end

local function Wanted()
	if not ns.GlobeShown() then return false, 'closed' end
	if not ns.Get('globePad') then return false, 'off' end
	if InCombatLockdown() then return false, 'combat' end
	return true
end

ns.InputWanted = Wanted
-- Whether what is in your hands is your character's, for a fight.
function ns.Fighting()
	local _, why = Wanted()
	return why == 'combat' and ns.Using() ~= 'mouse'
end
function ns.PadTaken() return state.taken end

local function Stick(_, stick, x, y)
	if TURNS[stick] then
		x, y = Live(stick, x, y)
		if x ~= 0 or y ~= 0 then state.by = 'pad' end
		ns.GlobePad(x * FAST, y * FAST, nil)
		return false
	elseif ZOOMS[stick] then
		-- (straight up and down: pushed aside it does nothing)
		x, y = Live(stick, 0, y)
		if y ~= 0 then state.by = 'pad' end
		ns.GlobePad(nil, nil, y * ZOOMS_BY)
		return false
	end
	return true
end
ns.GlobeOn('frame', function()
	if not state.taken then return end
	for name, one in pairs(sticks) do
		local far = sqrt((one.x - one.rx) ^ 2 + (one.y - one.ry) ^ 2)
		if far >= DEAD and one.x * one.x + one.y * one.y < WORN * WORN and GetTime() - one.at > ALONE then
			one.rx, one.ry = one.x, one.y
			Stick(nil, name, one.x, one.y)
		end
	end
end)

-- (a key of the globe's, pressed on a keyboard: the words that name keys go by what is used)
local Press = ns.GlobeKey
function ns.GlobeKey(...)
	state.by = 'keys'
	return Press(...)
end

-- A button the globe has no use for goes on to its binding. (Setting that is refused in combat; the
-- frame is hidden there.)
local function Pass(self, on)
	if self.SetPropagateKeyboardInput then pcall(self.SetPropagateKeyboardInput, self, on) end
end

local function ButtonDown(self, button)
	state.by = 'pad'
	-- (Back: the page of all controls, where the game has nothing on it)
	local help = button == 'PADBACK' and ns.PadSpare()
	Pass(self, not (help or PRESS[button] or STEP[button] or PART[button] or HOLD[button]))
	if help then return Press('controls') end
	if PRESS[button] then
		-- (the second closes the globe where there is nothing to go back from)
		local whole = G.Whole()
		if Press(PRESS[button]) and button == 'PAD2' and whole then ns.Toggle(false) end
	elseif button == 'PADDUP' and not ns.ListHeld('up') and ns.FloorsHere and ns.FloorsHere() then
		Press('floorup')
	elseif button == 'PADDUP' and not ns.ListHeld('up') and ns.AroundHere and ns.AroundHere() then
		Press('around')
	elseif STEP[button] and (not PART[button] or ns.ListHeld(STEP[button])) then
		Press('step', STEP[button])
	elseif PART[button] then
		Press(PART[button])
	elseif HOLD[button] then
		Press(HOLD[button], true)
	end
end

local function ButtonUp(self, button)
	if HOLD[button] then Press(HOLD[button], false) end
	if STEP[button] then ns.ListHold(nil) end
	Pass(self, false)
end

local function Make()
	local window = ns.GlobeWindow()
	catcher = CreateFrame('Frame', nil, window)
	catcher:SetAllPoints(window)
	catcher:Hide()
	catcher:SetScript('OnGamePadButtonDown', ButtonDown)
	catcher:SetScript('OnGamePadButtonUp', ButtonUp)
	catcher:SetScript('OnHide', function()
		ns.GlobePad(0, 0, 0)
		Press('in', false)
		Press('out', false)
		ns.ListHold(nil)
	end)
	-- (over everything, taking the sticks and passing none of them on)
	holder = CreateFrame('Frame', nil, window)
	holder:SetAllPoints(window)
	holder:SetFrameStrata('TOOLTIP')
	holder:Hide()
	holder:SetScript('OnGamePadStick', Stick)
	if holder.SetPropagateKeyboardInput then pcall(holder.SetPropagateKeyboardInput, holder, false) end
end

-- Take the gamepad, or give it back, as things stand now.
local function Set()
	local want, why = Wanted()
	if not catcher then
		if not want then
			state.taken, state.why = false, why
			return
		end
		Make()
	end
	if want and not catcher.taking then
		-- (the game may refuse: then nothing is taken, and the keys under Key Bindings still work)
		local a = not holder.EnableGamePadStick or pcall(holder.EnableGamePadStick, holder, true)
		local b = not catcher.EnableGamePadButton or pcall(catcher.EnableGamePadButton, catcher, true)
		catcher.taking = a and b
		if not catcher.taking then want, why = false, 'refused' end
	end
	if want then
		Pass(catcher, false)
		if holder.SetPropagateKeyboardInput then pcall(holder.SetPropagateKeyboardInput, holder, false) end
	end
	catcher:SetShown(want)
	holder:SetShown(want)
	state.taken, state.why = want, want and nil or why
end

ns.GlobeOn('show', Set)
ns.GlobeOn('hide', Set)
ns.On('PLAYER_REGEN_DISABLED', function()
	if catcher then
		catcher:Hide()
		holder:Hide()
		state.taken, state.why = false, 'combat'
	end
end)
ns.On('PLAYER_REGEN_ENABLED', Set)
ns.OnSetting(function(key)
	if key == 'globePad' then Set() end
end)

-- Console Port's binding list, when Console Port is here. (Its LinkEnv hands back its database; the
-- table given is not kept.)
local LISTED = { 'TOGGLE', 'MENU', 'ME', 'FULL', 'GOTO', 'FIT', 'BACK', 'LEFT', 'RIGHT', 'UP', 'DOWN', 'IN', 'OUT', 'PIN', 'UNDO', 'ALOUD', 'CONTROLS', 'NEXT', 'MARKLEFT', 'MARKRIGHT', 'MARKBACK', 'FLOORUP', 'FLOORDOWN', 'ZONELEFT', 'ZONERIGHT', 'ROUTE', 'LEVELS', 'WHOLE', 'HERE', 'QUESTLOG', 'NEXTQUEST' }
local listed = false
ns.On('PLAYER_LOGIN', function()
	local api = rawget(_G, 'CPAPI')
	if listed or not (type(api) == 'table' and api.LinkEnv and rawget(_G, 'ConsolePort')) then return end
	local ok, _, _, _, db = pcall(api.LinkEnv, ADDON, {})
	local special = ok and type(db) == 'table' and type(db.Bindings) == 'table' and db.Bindings.Special
	if type(special) ~= 'table' then return end
	listed = true
	for _, action in ipairs(LISTED) do
		local name = rawget(_G, 'BINDING_NAME_PATCHWERKFOREVER_GLOBE_' .. action)
		if name then
			special[#special + 1] = { binding = 'PATCHWERKFOREVER_GLOBE_' .. action, name = 'Globe: ' .. name,
				desc = 'Globe (Thread). ' .. name .. '.' }
		end
	end
end)

-- 'pad' or 'keys': whichever was used last.
function ns.PadBy() return state.by end

-- For the checks outside the game.
function ns.PadState()
	return { taken = state.taken, why = state.why, by = state.by, catcher = catcher, holder = holder, listed = listed }
end
