-- Globe (Thread): the window's buttons, in one place.
--
-- Three groups, each with one purpose, laid by how much room there is:
--   go      Where I Am, Go To, Route, Quest Log     at the upper left: where you are and where you go (and Group,
--                                                   while you are in one)
--   set     Show, Tools                             what is on the globe, and what can be done with it
--   window  World Map, Full Screen                  at the upper right, by the close button: the window itself
-- `set` lies left of `window`; in a window too narrow for that, at the lower right. World Map gives way first
-- where there is no room at all (Go To has the same entry).
--
-- Each button says what it does when pointed at, and its key, where one is bound. A button is as wide as its
-- word. The files that own them make them with ns.GlobeButton.
local ADDON, ns = ...
if not ns.linked then return end

local max, floor = math.max, math.floor
local HIGH, GAP, APART = 22, 4, 16    -- a button's height, between two, and between two groups (points)
local LEFT, RIGHT, TOP = 8, 30, 4     -- from the window's edges (the close button is at the right)
local ORDER = { go = { 'me', 'goto', 'route', 'questlog', 'group' }, set = { 'show', 'tools' }, window = { 'world', 'full' } }

local buttons = {}                    -- by id: { frame, words, tip, key }
local window
local laid = {}                       -- the widths needed (forTop, forWorld), and what there was room for (top, world)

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
-- The same for an action of the globe's (its name in Bindings.xml, without the head).
function ns.GlobeKeyName(action) return ns.BindingName('PATCHWERKFOREVER_GLOBE_' .. action) end

-- How wide a button is to be for its words: `pad` more than they are, and `least` at least.
function ns.ButtonWide(b, least, pad)
	local fs = b.GetFontString and b:GetFontString()
	return max(least, floor((fs and ns.TextWide(fs) or 6.5 * #(b:GetText() or '')) + pad + 0.5))
end

local function Wide(id)
	local b = buttons[id]
	return ns.ButtonWide(b.frame, 54, 24)
end

local function Lay()
	if not window then return end
	local room = window:GetWidth() or 0
	local wide = {}
	for group, ids in pairs(ORDER) do
		wide[group] = 0
		for _, id in ipairs(ids) do
			if buttons[id] and not buttons[id].off then wide[group] = wide[group] + Wide(id) + GAP end
		end
	end
	laid.forWorld = LEFT + wide.go + APART + wide.window + RIGHT
	laid.forTop = laid.forWorld + wide.set + APART
	local top, world = room >= laid.forTop, room >= laid.forWorld
	laid.top, laid.world = top, world
	local function Row(group, at, x, y, away)      -- (from a corner of the window: away -1 lays them leftward)
		local ids = ORDER[group]
		for i = 1, #ids do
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
	Row('go', 'TOPLEFT', LEFT, -TOP, 1)
	local x = Row('window', 'TOPRIGHT', -RIGHT, -TOP, -1)
	if top then Row('set', 'TOPRIGHT', x - APART, -TOP, -1) else Row('set', 'BOTTOMRIGHT', -24, 7, -1) end
end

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

-- One of the window's buttons: its id (its place is by that: ORDER), its word, what a click does (told the
-- button), what is said of it when pointed at (words, or a function that gives them), and its action's name
-- in Bindings.xml, if it has one.
function ns.GlobeButton(id, words, click, tip, key)
	if not window then
		window = ns.GlobeWindow()
		ns.GlobeOn('place', Lay)
		ns.GlobeOn('show', Lay)
		-- (each group hangs from a corner of the window: laid again only where the room lets in more, or less)
		ns.GlobeOn('frame', function()
			local room = window:GetWidth() or 0
			if (room >= laid.forTop) ~= laid.top or (room >= laid.forWorld) ~= laid.world then Lay() end
		end)
	end
	local b = CreateFrame('Button', nil, window, 'UIPanelButtonTemplate')
	b.bar = { frame = b, words = words, tip = tip, key = key }
	buttons[id] = b.bar
	b:SetSize(64, HIGH)
	b:SetText(words)
	b:SetScript('OnClick', function(self)
		ns.TipOff()
		ns.Try('the globe', click, self)
	end)
	b:SetScript('OnEnter', Enter)
	b:SetScript('OnLeave', ns.TipOff)
	ns.GlobeFit(b, 'tab')
	Lay()
	return b
end

-- For the checks outside the game.
function ns.BarState() return { buttons = buttons, top = laid.top, world = laid.world } end
