-- Globe (Thread): the window's buttons, in one place.
--
-- Three groups, each with one purpose, laid by how much room there is:
--   go      Where I Am, Go To, Route, Quest Log     at the upper left: where you are and where you go (and Group,
--                                                   while you are in one)
--   set     Show, Tools                             what is on the globe, and what can be done with it
--   window  World Map, Full Screen                  at the upper right, by the close button: the window itself
-- `set` lies left of `window`; in a window too narrow for that, at the lower right. Narrower still, World Map gives
-- way (Go To has the same entry), and then the last of `go` go to the lower left.
--
-- Each button says what it does when pointed at, and its key, where one is bound. A button is as wide as its
-- word. The files that own them make them with ns.GlobeButton.
local ADDON, ns = ...
if not ns.linked then return end

local max, floor = math.max, math.floor
local HIGH, GAP, APART = 24, 4, 16    -- a button's height, between two, and between two groups (points)
local LEFT, RIGHT, TOP = 8, 30, 3     -- from the window's edges (the close button is at the right)
local FOOT_RIGHT = 24                 -- (the corner the window is sized by)
local ORDER = { go = { 'me', 'goto', 'route', 'questlog', 'group' }, set = { 'show', 'tools' }, window = { 'world', 'full' } }

local buttons = {}                    -- by id: { frame, words, tip, key }
local window
local laid = {}                       -- the room and the text size it was laid for; whether `set` is at the top, and World Map there

-- A key or a gamepad button as the game writes it.
function ns.KeyText(key)
	local ok, text = pcall(rawget(_G, 'GetBindingText'), key)
	return ok and type(text) == 'string' and text ~= '' and text or key
end
-- The key a binding has, as the game writes it, or nil.
function ns.BindingName(binding)
	local ok, key = pcall(rawget(_G, 'GetBindingKey'), binding)
	return ok and type(key) == 'string' and ns.KeyText(key) or nil
end
-- The same for an action of the globe's (its name in Bindings.xml, without the head): the key you bound, or the
-- globe's own (Keys.lua).
function ns.GlobeKeyName(action) return ns.BindingName('PATCHWERKFOREVER_GLOBE_' .. action) or ns.KeyOwn and ns.KeyOwn(action) or nil end

-- How wide a button is to be for its words: `pad` more than they are, and `least` at least.
function ns.ButtonWide(b, least, pad)
	local fs = b.GetFontString and b:GetFontString()
	return max(least, floor((fs and ns.TextWide(fs) or 6.5 * #(b:GetText() or '')) + pad + 0.5))
end

local function Wide(id)
	local b = buttons[id]
	return ns.ButtonWide(b.frame, 54, 24)
end

-- How the groups lie in so much room: whether `set` is at the top, and World Map there; how many of `go` there is
-- room for at the top (the rest at the foot); and whether the foot has room for what is there.
local function Room(room)
	local wide = {}
	for group, ids in pairs(ORDER) do
		wide[group] = 0
		for _, id in ipairs(ids) do
			if buttons[id] and not buttons[id].off then wide[group] = wide[group] + Wide(id) + GAP end
		end
	end
	local need = LEFT + wide.go + APART + wide.window + RIGHT
	local top, world = room >= need + wide.set + APART, room >= need
	if not world and buttons.world then need = need - Wide('world') - GAP end
	local first, foot = #ORDER.go, LEFT + wide.set + APART + FOOT_RIGHT
	while first > 1 and need > room do
		local b = buttons[ORDER.go[first]]
		if b and not b.off then
			local w = Wide(ORDER.go[first]) + GAP
			need, foot = need - w, foot + w
		end
		first = first - 1
	end
	return top, world, first, need <= room and (top or foot <= room)
end

local function Lay()
	if not window then return end
	local room = window:GetWidth() or 0
	-- (the words as large as Text Size says, or smaller where the window has no room for all the buttons)
	local k, top, world, first, fits
	repeat
		local size = k and k - 0.1
		for _, b in pairs(buttons) do k = ns.ButtonWords and ns.ButtonWords(b.frame, size) end
		top, world, first, fits = Room(room)
	until fits or not k or k < 0.75
	laid.room, laid.scale, laid.top = room, ns.TextScale(), top
	local function Row(group, at, x, y, away, from, to)      -- (from a corner of the window: away -1 lays them leftward)
		local ids = ORDER[group]
		for i = from or 1, to or #ids do
			local id = ids[away < 0 and #ids + 1 - i or i]
			local b = buttons[id]
			if b then
				local on = not b.off and (id ~= 'world' or world)
				if on then
					local w = Wide(id)
					b.frame:SetSize(w, HIGH)
					b.frame:ClearAllPoints()
					b.frame:SetPoint(at, window, at, x, y)
					x = x + away * (w + GAP)
					b.frame:Show()
				else
					b.frame:Hide()
				end
			end
		end
		return x
	end
	Row('go', 'TOPLEFT', LEFT, -TOP, 1, 1, first)
	laid.left = Row('go', 'BOTTOMLEFT', LEFT, 5, 1, first + 1)
	local x = Row('window', 'TOPRIGHT', -RIGHT, -TOP, -1)
	laid.right = FOOT_RIGHT
	if top then Row('set', 'TOPRIGHT', x - APART, -TOP, -1) else laid.right = -Row('set', 'BOTTOMRIGHT', -FOOT_RIGHT, 5, -1) end
end

-- (the words are in another font now: Fittings.lua)
ns.BarLay = Lay

local function Enter(self)
	local b = self.bar
	local key = b.key and ns.GlobeKeyName(b.key)
	ns.Tip(self, 'ANCHOR_BOTTOM', { name = self:GetText() or b.words, lines = b.tip, far = key and ('Key: ' .. key) or nil })
end

-- Whether a button is there at all just now.
function ns.GlobeButtonOn(id, on)
	local b = buttons[id]
	if not b or (not b.off) == (on and true or false) then return end
	b.off = not on
	Lay()
end

-- Whether a button is lit: what it began goes on.
function ns.GlobeButtonLit(id, on)
	local b = buttons[id]
	if not b or (b.lit or false) == on then return end
	b.lit = on
	if b.LockHighlight then b[on and 'LockHighlight' or 'UnlockHighlight'](b) end
end

-- One of the window's buttons: its id (its place is by that: ORDER), its word, what a click does (told the
-- button), what is said of it when pointed at (words, or a function that gives them), and its action's name
-- in Bindings.xml, if it has one.
function ns.GlobeButton(id, words, click, tip, key)
	if not window then
		window = ns.GlobeWindow()
		ns.GlobeOn('place', Lay)
		ns.GlobeOn('show', Lay)
		-- (each group hangs from a corner of the window)
		ns.GlobeOn('frame', function()
			if window:GetWidth() ~= laid.room or ns.TextScale() ~= laid.scale then Lay() end
		end)
	end
	local b = CreateFrame('Button', nil, window, 'UIPanelButtonTemplate')
	b.bar = { frame = b, words = words, tip = tip, key = key }
	buttons[id] = b.bar
	b:SetSize(64, HIGH)
	b:SetText(words)
	b:SetScript('OnClick', function(self)
		ns.TipOff()
		ns.GlobeByMouse()                       -- (only the mouse presses these)
		ns.Try('the globe', click, self)
	end)
	b:SetScript('OnEnter', Enter)
	b:SetScript('OnLeave', ns.TipOff)
	ns.GlobeFit(b, 'tab')
	Lay()
	return b
end

-- How much of the window's foot the buttons take at the left and at the right (points).
ns.FOOT = 34                          -- (how high that foot is: Globe.lua's window)
function ns.BarFoot() return laid.left or 0, laid.right or 0 end

-- For the checks outside the game.
function ns.BarState() return { buttons = buttons, top = laid.top } end
