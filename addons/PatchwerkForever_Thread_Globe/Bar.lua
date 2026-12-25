-- Globe (Thread): the window's buttons, in one place.
--
-- Three groups, each with one purpose, laid by how much room there is:
--   go      Where I Am, Go To, Route, Quest Log     at the upper left: where you are and where you go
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
local ORDER = { go = { 'me', 'goto', 'route', 'questlog' }, set = { 'show', 'tools' }, window = { 'world', 'full' } }

local buttons = {}                    -- by id: { frame, words, tip, key }
local window
local laid = {}                       -- the width laid for, and where `set` lies

local function Key(action)
	local get = rawget(_G, 'GetBindingKey')
	local ok, key = pcall(get, 'PATCHWERKFOREVER_GLOBE_' .. action)
	if not (ok and type(key) == 'string') then return nil end
	local okT, text = pcall(rawget(_G, 'GetBindingText'), key)
	return okT and type(text) == 'string' and text ~= '' and text or key
end
-- The name of the key an action of the globe's is bound to (its name in Bindings.xml, without the head), or nil.
ns.GlobeKeyName = Key

local function Wide(id)
	local b = buttons[id]
	local fs = b.frame.GetFontString and b.frame:GetFontString()
	local w = fs and fs.GetStringWidth and fs:GetStringWidth() or 0
	if w <= 0 then w = 6.5 * #b.words end
	return max(54, floor(w + 24.5))
end

local function Lay()
	if not window then return end
	local room = window:GetWidth() or 0
	local wide = {}
	for group, ids in pairs(ORDER) do
		wide[group] = 0
		for _, id in ipairs(ids) do
			if buttons[id] then wide[group] = wide[group] + Wide(id) + GAP end
		end
	end
	local top = LEFT + wide.go + APART + wide.set + APART + wide.window + RIGHT <= room
	local world = top or LEFT + wide.go + APART + wide.window + RIGHT <= room
	laid.width, laid.top, laid.world = room, top, world
	local function Row(group, at, x, y, away)      -- (from a corner of the window: away -1 lays them leftward)
		local ids = ORDER[group]
		for i = 1, #ids do
			local id = ids[away < 0 and #ids + 1 - i or i]
			local b = buttons[id]
			if b then
				local on = id ~= 'world' or world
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
	local tip, b = rawget(_G, 'GameTooltip'), self.bar
	if type(tip) ~= 'table' then return end
	tip:SetOwner(self, 'ANCHOR_BOTTOM')
	tip:SetText(self:GetText() or b.words, 1, 0.82, 0)
	local words = b.tip
	if type(words) == 'function' then words = words() end
	tip:AddLine(words, 1, 1, 1, true)
	local key = b.key and Key(b.key)
	if key then tip:AddLine('Key: ' .. key, 0.7, 0.7, 0.7) end
	tip:Show()
end
local function Leave()
	local tip = rawget(_G, 'GameTooltip')
	if type(tip) == 'table' then tip:Hide() end
end

-- One of the window's buttons: its id (its place is by that: ORDER), its word, what a click does (told the
-- button), what is said of it when pointed at (words, or a function that gives them), and its action's name
-- in Bindings.xml, if it has one.
function ns.GlobeButton(into, id, words, click, tip, key)
	if not window then
		window = into
		ns.GlobeOn('place', Lay)
		ns.GlobeOn('show', Lay)
		ns.GlobeOn('frame', function() if window:GetWidth() ~= laid.width then Lay() end end)
	end
	local b = CreateFrame('Button', nil, into, 'UIPanelButtonTemplate')
	b.bar = { frame = b, words = words, tip = tip, key = key }
	buttons[id] = b.bar
	b:SetSize(64, HIGH)
	b:SetText(words)
	b:SetScript('OnClick', function(self)
		Leave()
		ns.Try('the globe', click, self)
	end)
	b:SetScript('OnEnter', Enter)
	b:SetScript('OnLeave', Leave)
	ns.GlobeFit(b, 'tab')
	Lay()
	return b
end

-- For the checks outside the game.
function ns.BarState() return { buttons = buttons, top = laid.top, world = laid.world } end
