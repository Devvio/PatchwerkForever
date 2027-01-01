-- Sparkle (Thread): a wisp that carries what you pick up into your bag.
--
-- Asked for on 2026-11-16: a wisp that floats into the bag when you pick an item up. The game says when an item goes into a bag, and which bag, and the item's picture (ITEM_PUSH). A
-- small light then leaves the place the thing was and flies in a curve to that bag's button, with a
-- short tail and, if wanted, the item's picture riding along, and the bag glows as it lands.
--
-- Where it starts: the loot window, while it is open; else the place on screen of the herb, vein,
-- chest, quest object or corpse the sparkle was last on, if that was only a moment ago (Sparkle.lua
-- keeps it in ns.spot, with its kind, whose color the wisp then takes); else a little below the middle
-- of the screen, where your character stands.
-- Where it lands: the bag's own button on the bag bar; else the open bags; else the backpack's button;
-- else the lower right corner (a UI that hides the bag bar, such as Console Port's).
--
-- Only what you loot or gather is carried, unless the setting says everything: an item bought, taken
-- from the mail, the bank or a trade is not, since the window for it is open. Nothing here is a
-- protected frame: these are plain pictures, so it works in a fight as well.
--
-- 1.5.0: what the loot window says of each item (GetLootSlotInfo: its quality, whether it is for a quest)
-- is kept by its icon, so the wisp can take the item's quality color, fly bigger for a Rare one, and
-- carry a quest item to its quest in the tracker (Tracker (Thread)'s PatchwerkForever_Thread_Tracker_QuestBlock,
-- else the game's ObjectiveTrackerFrame). Looted money flies to the backpack as a gold wisp.
--
-- 1.7.0: several of one thing are one wisp that says how many; as it lands the bag can say the item's name, and how
-- many free slots are left when they are few; the tail, the flight and the place it lands can be chosen.
local ADDON, ns = ...
if not ns.linked then return end

local MEDIA = 'Interface\\AddOns\\' .. ADDON .. '\\Media\\'
local TAIL = 5                -- specks in the tail
local MOST = 8                -- wisps in the air at once; more items at once wait their turn
local STAGGER = 0.12          -- seconds between two wisps that leave together
local FLIGHT = 0.9            -- seconds a wisp flies at Wisp Speed 100
local GLOW = 0.45             -- seconds the bag glows
local LOOTED = 2.5            -- seconds after the loot window closes that an item still counts as looted
local FRESH = 5               -- seconds the place of a sparkle counts as where a thing was
local FALLBACK = 'ffffe680'   -- the wisp's color when the thing it came from is not known
local RARE = 3                -- the item quality from which loot is celebrated (Rare)
local GRAND = 1.5             -- how much bigger a celebrated wisp is, and its bag's flare
local GOLD = 'ffffd24d'       -- the coins' wisp
local COIN = 'Interface\\Icons\\INV_Misc_Coin_01'    -- the game's own coin icon, shown riding on it
-- The quality colors, where the game cannot be asked for them (C_Item.GetItemQualityColor).
local QUALITY = { [0] = { 0.62, 0.62, 0.62 }, { 1, 1, 1 }, { 0.12, 1, 0 }, { 0, 0.44, 0.87 }, { 0.64, 0.21, 0.93 },
	{ 1, 0.5, 0 }, { 0.9, 0.8, 0.5 } }

local sin, random = math.sin, math.random
local Fade, Plain = ns.Fade, ns.Plain           -- (Sparkle.lua's)

---------------------------------------------------------------------------
-- What counts as picked up
---------------------------------------------------------------------------
local looting, closed = false, -100
local busy = {}               -- the windows open that put things in your bags without looting: [name] = true

local function Busy()
	return next(busy) ~= nil
end

local function Looted()
	return looting or GetTime() - closed <= LOOTED
end

local function Fresh()
	local spot = ns.spot
	return spot and GetTime() - spot.time <= FRESH and spot or nil
end

-- Why no wisp flies just now, or nil.
local function Barred()
	if not ns.Get('wisp') then return 'Show Loot Wisps is disabled' end
	if ns.Get('wispCombat') and InCombatLockdown and InCombatLockdown() then
		return 'you are in combat and Hide In Combat is enabled'
	end
	return nil
end

-- Whether an item that has just gone into a bag is one to carry.
local function Wanted()
	if Barred() then return false end
	if ns.Get('wispWhen') == 'all' then return true end
	if Busy() then return false end
	return Looted() or Fresh() ~= nil
end

---------------------------------------------------------------------------
-- Where a wisp starts and lands, in the units of UIParent from its lower left corner
---------------------------------------------------------------------------
local function Middle(frame)
	if not (frame and frame.IsVisible and frame:IsVisible()) then return nil end
	local x, y = frame:GetCenter()
	if not (Plain(x) and Plain(y)) then return nil end
	local scale = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
	return x * scale, y * scale
end

local function Start()
	local x, y = Middle(rawget(_G, 'LootFrame'))
	if x and looting then return x, y end
	local spot = Fresh()
	if spot then
		local scale = UIParent:GetEffectiveScale()
		return spot.x / scale, spot.y / scale, spot.kind
	end
	return UIParent:GetWidth() / 2, UIParent:GetHeight() * 0.42
end

-- The bag bar's buttons: the backpack, the four bags, the reagent bag.
local BUTTONS = { [0] = 'MainMenuBarBackpackButton', 'CharacterBag0Slot', 'CharacterBag1Slot', 'CharacterBag2Slot',
	'CharacterBag3Slot', 'CharacterReagentBag0Slot' }
local OPEN = { 'ContainerFrameCombinedBags', 'ContainerFrame1' }

-- Where a quest item lands (Quest Items Fly To The Tracker): its quest in Tracker (Thread)'s list, else
-- the game's own tracker; nothing when neither shows.
local function Tracker(questID)
	local block = rawget(_G, 'PatchwerkForever_Thread_Tracker_QuestBlock')
	if type(block) == 'function' then
		local ok, frame = pcall(block, questID)
		if ok and frame then
			local x, y = Middle(frame)
			if x then return x, y end
		end
	end
	return Middle(rawget(_G, 'ObjectiveTrackerFrame'))
end

local PLACES = { right = function(w) return w - 60, 60 end, middle = function(w) return w / 2, 60 end, left = function() return 60, 60 end }
local function Land(bag)
	local place = PLACES[ns.Get('wispTo')]
	if place then return place(UIParent:GetWidth()) end
	local x, y = Middle(rawget(_G, BUTTONS[tonumber(bag) or 0] or ''))
	if x then return x, y end
	for _, name in ipairs(OPEN) do
		x, y = Middle(rawget(_G, name))
		if x then return x, y end
	end
	x, y = Middle(rawget(_G, BUTTONS[0]))
	if x then return x, y end
	return UIParent:GetWidth() - 60, 60
end

---------------------------------------------------------------------------
-- The wisps
---------------------------------------------------------------------------
local sky                     -- the frame they fly over: the whole screen
local wisps, waiting = {}, {}

local function Piece(file, layer)
	local t = sky:CreateTexture(nil, layer or 'ARTWORK')
	t:SetTexture(MEDIA .. file)
	t:SetBlendMode('ADD')
	t:Hide()
	return t
end

local function Put(t, x, y, size, alpha)
	if size < 1 then size = 1 end
	t:ClearAllPoints()
	t:SetPoint('CENTER', sky, 'BOTTOMLEFT', x, y)
	t:SetSize(size, size)
	t:SetAlpha(Fade(alpha))
end

local function NewWisp()
	local w = { glow = Piece('glow'), core = Piece('mote', 'OVERLAY'), land = Piece('glow'), tail = {} }
	for i = 1, TAIL do w.tail[i] = Piece('mote') end
	w.icon = sky:CreateTexture(nil, 'OVERLAY')
	w.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	w.icon:Hide()
	w.words = sky:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')     -- (said over the bag as it lands)
	w.words:Hide()
	w.count = sky:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')     -- (how many, on the icon)
	w.count:SetTextColor(1, 1, 1)
	w.count:SetPoint('BOTTOMRIGHT', w.icon, 'BOTTOMRIGHT', 3, -3)
	w.count:Hide()
	return w
end

-- Slow at both ends, quick in the middle.
local function Ease(u)
	return u < 0.5 and 2 * u * u or 1 - (2 - 2 * u) * (2 - 2 * u) / 2
end

-- A point on the curve from a to b, bent by c.
local function Curve(w, u)
	local v = 1 - u
	return v * v * w.ax + 2 * v * u * w.cx + u * u * w.bx, v * v * w.ay + 2 * v * u * w.cy + u * u * w.by
end

local function Hide(w)
	w.glow:Hide(); w.core:Hide(); w.land:Hide(); w.icon:Hide(); w.count:Hide(); w.words:Hide()
	for _, t in ipairs(w.tail) do t:Hide() end
	w.flying = false
end

-- An item quality's color: the game's, else this file's.
local function QualityColour(quality)
	local items = rawget(_G, 'C_Item')
	local get = type(items) == 'table' and items.GetItemQualityColor
	if type(get) == 'function' then
		local ok, r, g, b = pcall(get, quality)
		if ok and type(r) == 'number' and type(g) == 'number' and type(b) == 'number' then return r, g, b end
	end
	local c = QUALITY[quality]
	if c then return c[1], c[2], c[3] end
	return nil
end

-- What is said over the bag as a wisp lands, if anything: put in its words, and true.
local SAID = 1.6              -- seconds
local FEW = 3                 -- free slots or fewer are worth a word
local roomSaid                -- the number said last, so that it is said once
local function Landed(w)
	local parts = {}
	if w.name and ns.Get('wispName') then
		local r, g, b = QualityColour(w.quality or 1)
		parts[1] = ('|cff%02x%02x%02x%s%s|r'):format((r or 1) * 255, (g or 1) * 255, (b or 1) * 255, w.name, w.n > 1 and ' x' .. w.n or '')
	end
	local free = not w.coins and ns.Get('wispRoom') and ns.FreeSlots()
	if free and free <= FEW and roomSaid ~= free then
		parts[#parts + 1] = free == 0 and '|cffff6a5cBags full|r' or ('|cffffb84d%d free|r'):format(free)
	end
	roomSaid = free and free <= FEW and free or nil
	if #parts == 0 then return false end
	w.words:SetText(table.concat(parts, '  '))
	-- (above the words of others that landed just before)
	local taken = {}
	for _, one in ipairs(wisps) do if one ~= w and one.flying and one.saying then taken[one.row or 0] = true end end
	w.row = 0
	while taken[w.row] do w.row = w.row + 1 end
	return true
end

-- One frame of one wisp. Returns false once it has landed and its glow has gone.
local function Fly(w, now)
	local t = now - w.start
	if t < 0 then return true end                              -- waiting for its turn to leave
	local size = w.size
	if t < w.long then
		local u = t / w.long
		local x, y = Curve(w, Ease(u))
		local arrive = u < 0.12 and u / 0.12 or 1
		local shrink = 1 - 0.45 * u
		w.glow:Show(); w.core:Show()
		Put(w.glow, x, y, size * shrink * (0.95 + 0.08 * sin(t * 14)), 0.7 * arrive)
		Put(w.core, x, y, size * 0.32 * shrink, arrive)
		for i, speck in ipairs(w.tail) do
			local back = u - i * (w.stars and 0.055 or 0.035)
			if back > 0 and not w.bare then
				local tx, ty = Curve(w, Ease(back))
				local sway = sin(t * 9 + i * 1.7) * size * 0.04
				speck:Show()
				if w.stars then
					-- (wider, sinking a little, each twinkling in its own time)
					Put(speck, tx + sway * 4, ty + sway * 2 - i * size * 0.05, size * 0.34 * (1 - 0.1 * i) * shrink,
						(0.5 + 0.5 * sin(t * 17 + i * 2.3)) * (1 - 0.12 * i) * arrive)
				else
					Put(speck, tx + sway, ty + sway * 0.5, size * 0.28 * (1 - i / (TAIL + 1)) * shrink,
						0.75 * (1 - i / (TAIL + 1)) * arrive)
				end
			else
				speck:Hide()
			end
		end
		if w.showIcon then
			w.icon:Show()
			Put(w.icon, x, y, size * 0.42 * shrink, Fade((0.85 - u) / 0.25) * arrive)
			if w.n > 1 then
				w.count:SetAlpha(Fade((0.85 - u) / 0.25) * arrive)
				w.count:Show()
			end
		end
		w.land:Hide()
		return true
	end
	-- landed: the bag glows a moment (a celebrated one flares wider, for longer)
	w.glow:Hide(); w.core:Hide(); w.icon:Hide(); w.count:Hide()
	for _, speck in ipairs(w.tail) do speck:Hide() end
	local g = (t - w.long) / (GLOW * (w.grand and GRAND or 1))
	if not w.landed then
		w.landed = true
		w.saying = Landed(w)
	end
	local said = w.saying and (t - w.long) / SAID or 1
	if g >= 1 and said >= 1 then Hide(w) return false end
	if g < 1 then
		w.land:Show()
		Put(w.land, w.bx, w.by, size * (0.8 + (w.grand and 1.6 or 0.9) * g), 0.9 * (1 - g))
	else
		w.land:Hide()
	end
	if said < 1 then
		w.words:ClearAllPoints()
		w.words:SetPoint('BOTTOM', sky, 'BOTTOMLEFT', math.min(w.bx, UIParent:GetWidth() - 90), w.by + 24 + 18 * (w.row or 0) + 16 * said)
		w.words:SetAlpha(Fade(said * 8) * Fade((1 - said) * 3))
		w.words:Show()
	end
	return true
end

local function Tint(w, r, g, b)
	w.glow:SetVertexColor(r, g, b)
	w.land:SetVertexColor(r, g, b)
	w.core:SetVertexColor(1, 1, 1)
	for _, speck in ipairs(w.tail) do speck:SetVertexColor(r, g, b) end
end

local function Tick()
	local now, any = GetTime(), false
	for _, w in ipairs(wisps) do
		if w.flying then
			if Fly(w, now) then any = true end
		end
	end
	-- (a wisp that had to wait for a free one leaves now)
	while #waiting > 0 do
		local free
		for _, w in ipairs(wisps) do
			if not w.flying then free = w break end
		end
		if not free then break end
		local job = table.remove(waiting, 1)
		job(free)
		any = true
	end
	if not any then sky:Hide() end
end

local function Sky()
	if sky then return sky end
	sky = CreateFrame('Frame', nil, UIParent)
	sky:SetAllPoints(UIParent)
	sky:SetFrameStrata('TOOLTIP')
	sky:EnableMouse(false)
	sky:Hide()
	sky:SetScript('OnUpdate', function() ns.Try('the loot wisp', Tick) end)
	return sky
end

local last = 0                -- when the last wisp was sent off, to space out several at once

-- The wisp's color by Color Mode. kind: the kind of thing it came from; item: what is known of the item
-- ({ quality =, quest = }), or nothing; colour: one given outright (the coins).
local function Colour(kind, item, colour)
	if colour then return ns.RGB(colour) end
	local mode = ns.Get('wispColour')
	if mode == 'kind' and kind then
		return ns.RGB(ns.Get('look.' .. kind .. '.colour') or FALLBACK)
	end
	if mode == 'quality' and item then
		if item.quest then return ns.RGB(ns.Get('look.quest.colour') or FALLBACK) end
		if type(item.quality) == 'number' then
			local r, g, b = QualityColour(item.quality)
			if r then return r, g, b end
		end
	end
	return ns.RGB(ns.Get('wispFixed') or FALLBACK)
end

-- Sends a wisp from (ax, ay) to (bx, by). kind: the kind of thing it came from, for its color; icon:
-- the item's picture; item: what the loot window said of it ({ quality =, quest = }); colour: a color
-- given outright.
local function Launch(ax, ay, bx, by, kind, icon, item, colour)
	Sky()
	local now = GetTime()
	local leave = now > last + STAGGER and now or last + STAGGER
	last = leave
	local grand = item and type(item.quality) == 'number' and item.quality >= RARE and ns.Get('wispRare') and true or false
	local size = (ns.Get('wispSize') or 70) * (grand and GRAND or 1)
	local long = FLIGHT * 100 / (ns.Get('wispSpeed') or 100)
	local r, g, b = Colour(kind, item, colour)
	ns.lastWisp = { bx = bx, by = by, size = size, grand = grand, r = r, g = g, b = b, icon = icon }   -- (for the checks)
	-- the curve bends up and to one side, a little differently each time
	local dx, dy = bx - ax, by - ay
	local far = (dx * dx + dy * dy) ^ 0.5
	local side = (random() < 0.5 and -1 or 1) * (0.18 + 0.12 * random())
	local mx, my = (ax + bx) / 2, (ay + by) / 2
	local nx, ny = 0, 1
	if far > 1 then nx, ny = -dy / far, dx / far end
	if ny < 0 then nx, ny = -nx, -ny end                       -- always bowing upward
	local cx, cy = mx + nx * far * math.abs(side) + dx * side * 0.2, my + ny * far * math.abs(side) + far * 0.12
	if ns.Get('wispStraight') then cx, cy = mx, my end
	if ns.Get('sparkleStill') then long = 0.01 end      -- (Reduce Motion: it is at the bag at once)
	local function Go(w)
		w.ax, w.ay, w.bx, w.by, w.cx, w.cy = ax, ay, bx, by, cx, cy
		w.start, w.long, w.size, w.grand = leave > GetTime() and leave or GetTime(), long, size, grand
		w.showIcon = ns.Get('wispIcon') and icon ~= nil
		if w.showIcon then w.icon:SetTexture(icon) end
		w.n, w.what, w.quest = item and item.n or 1, icon, item and item.quest
		w.name, w.quality, w.landed, w.saying = item and item.name, item and item.quality, false, false
		w.coins = icon == COIN
		w.stars, w.bare = ns.Get('wispTail') == 'stardust', ns.Get('wispTail') == 'none'
		for _, speck in ipairs(w.tail) do speck:SetTexture(MEDIA .. (w.stars and 'glint' or 'mote')) end
		w.count:SetText('x' .. w.n)
		Tint(w, r, g, b)
		w.flying = true
	end
	local free
	for _, w in ipairs(wisps) do
		if not w.flying then free = w break end
	end
	if not free and #wisps < MOST then
		free = NewWisp()
		wisps[#wisps + 1] = free
	end
	if free then Go(free) else waiting[#waiting + 1] = Go end
	sky:Show()
end

-- What the loot window holds, by each item's icon: [icon] = { { quality =, quest =, questID = }, ... }.
-- The game says only the bag and the icon of an item that goes into a bag, so an item is known again by
-- its icon; two of one icon in one window may swap colors, which does no harm.
local slots = {}

local function Read()
	slots = {}
	local info, count = rawget(_G, 'GetLootSlotInfo'), rawget(_G, 'GetNumLootItems')
	if type(info) ~= 'function' or type(count) ~= 'function' then return end
	local ok, n = pcall(count)
	if not (ok and Plain(n) and type(n) == 'number') then return end
	for slot = 1, n do
		local got, texture, name, many, _, quality, _, quest, questID = pcall(info, slot)
		if got and Plain(texture) and texture ~= nil then
			local list = slots[texture] or {}
			list[#list + 1] = { quality = Plain(quality) and quality or nil, quest = Plain(quest) and quest == true or false,
				questID = Plain(questID) and questID or nil, n = Plain(many) and type(many) == 'number' and many > 0 and many or 1,
				name = Plain(name) and type(name) == 'string' and name or nil }
			slots[texture] = list
		end
	end
end

-- What the loot window said of an item with this icon, taken off the list (nothing when not known).
local function Took(icon)
	local list = icon ~= nil and slots[icon]
	if not list or #list == 0 then return nil end
	return table.remove(list, 1)
end

-- More of what has only just set off: it joins that wisp (several corpses looted at once).
local HEAP = 0.35             -- of its flight, in which a wisp can still be joined
local function Joined(icon, item)
	if icon == nil or item and item.quest then return false end
	for _, w in ipairs(wisps) do
		if w.flying and w.what == icon and not w.quest and GetTime() - w.start < w.long * HEAP then
			w.n = w.n + (item and item.n or 1)
			w.count:SetText('x' .. w.n)
			return true
		end
	end
	return false
end

-- An item has gone into a bag.
local function Pushed(bag, icon)
	if not Wanted() then return end
	if not Plain(icon) then icon = nil end
	local item = Took(icon)
	if item and item.quality == 0 and ns.Get('wispJunk') then return end
	if Joined(icon, item) then return end
	local ax, ay, kind = Start()
	-- (a few items from one loot window leave from about the same place, not one on top of another)
	ax, ay = ax + (random() - 0.5) * 24, ay + (random() - 0.5) * 16
	if item and type(item.quality) == 'number' and item.quality >= RARE then ns.CuePlay(ns.Get('wispRareSound')) end
	local bx, by
	-- (a quest item flies to its quest in the tracker, Quest Items Fly To The Tracker)
	if item and item.quest and ns.Get('wispQuest') then bx, by = Tracker(item.questID) end
	if not bx then bx, by = Land(bag) end
	Launch(ax, ay, bx, by, kind, icon, item)
end

-- Money has come in (Coins Fly To Your Bag): looted coins fly to the backpack.
local money
local function Money()
	local get = rawget(_G, 'GetMoney')
	if type(get) ~= 'function' then return end
	local ok, now = pcall(get)
	if not (ok and Plain(now) and type(now) == 'number') then return end
	local was = money
	money = now
	if not (was and now > was) or not ns.Get('wispMoney') or Barred() or Busy() or not Looted() then return end
	local ax, ay = Start()
	local bx, by = Land(0)
	Launch(ax, ay, bx, by, nil, COIN, nil, GOLD)
end

function ns.WispsAll() return wisps end                -- (for the checks)
-- How many wisps are in the air, and how many wait for a free one (for the checks in tools/lua_wisp.py).
function ns.WispsInAir()
	local flying = 0
	for _, w in ipairs(wisps) do
		if w.flying then flying = flying + 1 end
	end
	return flying, #waiting
end

-- The Test button: a wisp from the middle of the screen to your backpack.
function ns.WispTest()
	local bx, by = Land(0)
	Launch(UIParent:GetWidth() / 2, UIParent:GetHeight() * 0.6, bx, by, ns.spot and ns.spot.kind or 'herb')
	if not ns.Get('wisp') then
		ns.Print('Preview only: Show Loot Wisps is disabled, so no wisps fly when you loot.')
	end
end

-- /sparkle wisp: what it would do, and why.
function ns.WispSay()
	local barred = Barred()
	if barred then
		ns.Print(('No loot wisps fly right now: %s.'):format(barred))
	else
		ns.Print(('Loot wisps are enabled, for %s.'):format(
			ns.Get('wispWhen') == 'all' and 'every item that enters your bags' or 'what you loot or gather'))
	end
	if Busy() then
		local open = {}
		for name in pairs(busy) do open[#open + 1] = name end
		table.sort(open)
		ns.Print('No wisps for now: ' .. table.concat(open, ', ') .. ' open.')
	end
	ns.WispTest()
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
-- (a game that does not know an event refuses to listen for it: such a window is simply not watched)
local function Listen(event, fn)
	pcall(ns.On, event, fn)
end

ns.Try('listening for ITEM_PUSH', ns.On, 'ITEM_PUSH', function(bag, icon) ns.Try('the loot wisp', Pushed, bag, icon) end)
Listen('LOOT_READY', function() looting = true; ns.Try('the loot wisp', Read) end)
Listen('LOOT_OPENED', function() looting = true; ns.Try('the loot wisp', Read) end)
Listen('PLAYER_MONEY', function() ns.Try('the coins\' wisp', Money) end)
Listen('LOOT_CLOSED', function() looting, closed = false, GetTime() end)

-- the windows that put things in your bags without looting: opened, closed
local WINDOWS = {
	merchant = { 'MERCHANT_SHOW', 'MERCHANT_CLOSED' },
	mail = { 'MAIL_SHOW', 'MAIL_CLOSED' },
	trade = { 'TRADE_SHOW', 'TRADE_CLOSED' },
	bank = { 'BANKFRAME_OPENED', 'BANKFRAME_CLOSED' },
	['auction house'] = { 'AUCTION_HOUSE_SHOW', 'AUCTION_HOUSE_CLOSED' },
	['quest window'] = { 'QUEST_COMPLETE', 'QUEST_FINISHED' },
}
for name, pair in pairs(WINDOWS) do
	Listen(pair[1], function() busy[name] = true end)
	Listen(pair[2], function() busy[name] = nil end)
end
ns.On('PLAYER_ENTERING_WORLD', function()
	busy, looting = {}, false
	money = nil
	ns.Try('the coins\' wisp', Money)                  -- (what you have now, to tell what comes in)
end)
