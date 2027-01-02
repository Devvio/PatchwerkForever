-- Hand-me-down: what is in your bags, where each piece came from, and how long you wore it.
--
-- Every piece of gear has an id of its own in the game (its GUID), so two Bard's Tunics are told apart.
-- Kept for each, in HandMeDownForeverCharDB.items[GUID]:
--     { id =, link =, how = 'found', 'bought', 'made', 'mail', 'quest', 'gift' or 'old', zone =, level =,
--       from =, to = the levels it was worn from and to, early = worn since before this addon,
--       by = who gave it, chain = { { by =, text = }, ... } the lines of its owners before you,
--       words = your own words for it, seen = when it was last seen }
-- 'old' is what was there before the addon, or came in a way that was not seen; nothing is claimed of it.
local ADDON, ns = ...
local Plain, Yes, M = ns.Plain, ns.Yes, ns.Match

local BAGS = 4
local AGE = 60 * 24 * 3600    -- seconds after which a piece not seen any more is forgotten
local RECENT = 4              -- seconds after a window closes that an item still came from it

local bag = {}                -- the tradeable gear in your bags
local open, closed = {}, {}   -- windows that put things in your bags: open now, and when they closed
local told = {}               -- what the chat said of an item: { how =, at = }
local fresh = true            -- the first look at the bags since logging in

local function Fits(how)
	return open[how] or (closed[how] and GetTime() - closed[how] <= RECENT)
end

---------------------------------------------------------------------------
-- Reading one item
---------------------------------------------------------------------------
local function Pattern(text)
	if type(text) ~= 'string' then return nil end
	return '^' .. text:gsub('[%(%)%.%+%-%*%?%[%]%^%$]', '%%%0'):gsub('%%%%?s', '(.+)'):gsub('%%s', '(.+)'):gsub('%%d', '%%d+')
end

-- The "Classes: ..." words of an item in your bags; 'no' when only some races may wear it.
local function Classes(b, slot)
	if not (C_TooltipInfo and C_TooltipInfo.GetBagItem) then return nil end
	local ok, data = pcall(C_TooltipInfo.GetBagItem, b, slot)
	if not (ok and type(data) == 'table' and type(data.lines) == 'table') then return nil end
	local classes, races = Pattern(ITEM_CLASSES_ALLOWED or 'Classes: %s'), Pattern(ITEM_RACES_ALLOWED or 'Races: %s')
	for _, line in ipairs(data.lines) do
		local text = line.leftText
		if Plain(text) and type(text) == 'string' then
			if races and text:match(races) then return 'no' end
			local words = classes and text:match(classes)
			if words then return words end
		end
	end
	return nil
end

-- What is known of an item from its link; nil while the game is still fetching it.
function ns.ReadLink(link)
	if not (Plain(link) and link) then return nil end
	local id, _, _, slot, icon, class, sub = C_Item.GetItemInfoInstant(link)
	if not (id and M.SLOTS[slot]) then return nil, true end    -- (true: not gear, no use asking again)
	local name, _, quality, level, need, _, _, _, _, _, _, _, _, bind = C_Item.GetItemInfo(link)
	if not name then return nil end
	local real = C_Item.GetDetailedItemLevelInfo and C_Item.GetDetailedItemLevelInfo(link)
	return { id = id, link = link, name = name, quality = quality or 0, level = real or level or 0, need = need or 0,
		slot = slot, icon = icon, class = class, sub = sub, bind = bind or 0,
		stats = C_Item.GetItemStats and C_Item.GetItemStats(link) or {} }
end

local function GUID(where)
	if not (where and C_Item.DoesItemExist(where)) then return nil end
	local guid = C_Item.GetItemGUID(where)
	return Plain(guid) and guid or nil
end

---------------------------------------------------------------------------
-- Where a new piece came from
---------------------------------------------------------------------------
local function Zone()
	local zone = GetRealZoneText and GetRealZoneText()
	return Plain(zone) and type(zone) == 'string' and zone ~= '' and zone or nil
end

local function Origin(id)
	local said = told[id]
	if said and GetTime() - said.at > RECENT * 2 then said = nil end
	if said and said.how == 'made' then return 'made' end
	if Fits('trade') then return 'gift' end
	if Fits('merchant') then return 'bought' end
	if Fits('mail') then return 'mail' end
	if Fits('bank') then return 'old' end
	if Fits('quest') then return 'quest' end
	if Fits('loot') or said then return 'found' end
	return 'old'
end

-- (the item's numbers without the parts that change with who holds it)
local function Same(a, b)
	local x, y = tostring(a):match('item:([%-%d:]+)'), tostring(b):match('item:([%-%d:]+)')
	if not (x and y) then return false end
	local function Key(s)
		local parts = {}
		for piece in (s .. ':'):gmatch('([^:]*):') do parts[#parts + 1] = piece end
		return (parts[1] or '') .. ':' .. (parts[7] or '') -- the item and its "of the Bear"
	end
	return Key(x) == Key(y)
end

-- The record of a piece, made when it is first seen. here: every GUID seen in this look.
local function Record(item, guid, here)
	local items = ns.Char().items
	local rec = items[guid]
	if not rec and fresh then
		-- Should an item's id change between two sessions, its story is found again by what it is.
		for old, other in pairs(items) do
			if not here[old] and other.id == item.id and Same(other.link, item.link) then
				rec, items[old] = other, nil
				items[guid] = rec
				break
			end
		end
	end
	if not rec then
		local how = fresh and 'old' or Origin(item.id)
		rec = { id = item.id, link = item.link, how = how, zone = how ~= 'old' and Zone() or nil, level = UnitLevel('player') }
		items[guid] = rec
		if how == 'gift' then ns.Try('a gift\'s story', ns.Received, rec, item) end
	end
	rec.seen = time()
	return rec
end

---------------------------------------------------------------------------
-- Looking through the bags
---------------------------------------------------------------------------
local again = 0

local function Scan()
	local found, waiting, here, list = {}, false, {}, {}
	for slot = 1, 18 do
		local where = ItemLocation:CreateFromEquipmentSlot(slot)
		local guid = GUID(where)
		if guid then here[guid] = true end
	end
	for b = 0, BAGS do
		for slot = 1, C_Container.GetContainerNumSlots(b) or 0 do
			local info = C_Container.GetContainerItemInfo(b, slot)
			if info and Plain(info.hyperlink) and info.hyperlink then
				local item, never = ns.ReadLink(info.hyperlink)
				if item then
					local guid = GUID(ItemLocation:CreateFromBagAndSlot(b, slot))
					if guid then
						here[guid] = true
						list[#list + 1] = { item, guid, b, slot, info }
					end
				elseif not never then
					waiting = true
				end
			end
		end
	end
	for _, one in ipairs(list) do
		local item, guid, b, slot, info = unpack(one)
		local rec = Record(item, guid, here)
		-- tradeable: not bound, and of a kind that is not bound from the start, to a quest or to an account
		if not Yes(info.isBound) and item.bind <= 3 and item.bind ~= 1 then
			item.guid, item.bag, item.at, item.rec = guid, b, slot, rec
			item.classes = Classes(b, slot)
			if item.classes ~= 'no' then found[#found + 1] = item end
		end
	end
	bag = found
	if waiting and again < 10 then
		again = again + 1
		ns.After(1, 'looking through your bags', Scan)
	else
		again, fresh = 0, false
	end
	if ns.WindowRefresh then ns.WindowRefresh() end
end

local due = false
function ns.ScanSoon(wait)
	if due then return end
	due = true
	ns.After(wait or 0.3, 'looking through your bags', function() due = false Scan() end)
end
ns.Scan = Scan

-- Everything in your bags that could be traded.
function ns.Bag() return bag end

-- Where a piece is now: bag and slot, or nil when you no longer have it in your bags.
function ns.Find(guid)
	for b = 0, BAGS do
		for slot = 1, C_Container.GetContainerNumSlots(b) or 0 do
			if GUID(ItemLocation:CreateFromBagAndSlot(b, slot)) == guid then return b, slot end
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- What you wear
---------------------------------------------------------------------------
-- What someone wears in the slots asked for. Second: true when the game has not answered for all of it.
function ns.Worn(unit, slots)
	local worn, waiting, any = {}, false, 0
	for slot in pairs(slots) do
		local id, link = GetInventoryItemID(unit, slot), GetInventoryItemLink(unit, slot)
		if not Plain(id) then id = nil end
		if not Plain(link) then link = nil end
		if link then
			any = any + 1
			local name, _, quality, level = C_Item.GetItemInfo(link)
			local _, _, _, _, _, class, sub = C_Item.GetItemInfoInstant(link)
			if name then
				local real = C_Item.GetDetailedItemLevelInfo and C_Item.GetDetailedItemLevelInfo(link)
				worn[slot] = { level = real or level or 0, quality = quality or 0, class = class, sub = sub }
			else
				waiting = true
			end
		elseif id then
			any, waiting = any + 1, true
		else
			worn[slot] = false
		end
	end
	return worn, waiting, any
end

local function ClassNames(token)
	local names = {}
	for _, list in ipairs({ LOCALIZED_CLASS_NAMES_MALE or {}, LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
		if list[token] then names[#names + 1] = list[token] end
	end
	return names
end
ns.ClassNames = ClassNames

local ALL = {}
for slot = 1, 18 do if slot ~= 4 then ALL[slot] = true end end
ns.ALL = ALL

-- What may be offered: not kept, of a kind you offer, and nothing you would want yourself.
function ns.Spare()
	local out, kept = {}, ns.DB().kept
	local most = ns.Get('blues') and 3 or 2
	local me
	if ns.Get('mine') then
		local _, token = UnitClass('player')
		me = { class = token, level = UnitLevel('player'), names = ClassNames(token), worn = (ns.Worn('player', ALL)) }
	end
	for _, item in ipairs(bag) do
		local worn = item.rec.to ~= nil
		if not kept[item.id] and item.quality >= 1 and item.quality <= most
			and ns.Get(worn and 'worn' or 'spare')
			and not (me and M.Gain(item, me, 1, true)) then
			out[#out + 1] = item
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Wearing it
---------------------------------------------------------------------------
local on = {}                 -- [slot] = the GUID of what you wear there

local function Wear(slot, early)
	local guid = GUID(ItemLocation:CreateFromEquipmentSlot(slot))
	local items, level = ns.Char().items, UnitLevel('player')
	local was = on[slot]
	if was and was ~= guid and items[was] then items[was].to = level end
	on[slot] = guid
	if not guid then return end
	local rec = items[guid]
	if not rec then
		local link = GetInventoryItemLink('player', slot)
		if not (Plain(link) and link) then return end
		rec = { id = C_Item.GetItemInfoInstant(link), link = link, how = 'old' }
		items[guid] = rec
	end
	if not rec.from then
		rec.from = level
		-- (worn already when the addon first saw it: when you first put it on is not known)
		rec.early = early or nil
	end
	rec.to, rec.seen = level, time()
end

ns.On('PLAYER_EQUIPMENT_CHANGED', function(slot)
	if type(slot) == 'number' and ALL[slot] then Wear(slot) end
	ns.ScanSoon()
end)

ns.On('PLAYER_LEVEL_UP', function(level)
	local items = ns.Char().items
	for _, guid in pairs(on) do
		if items[guid] then items[guid].to = level end
	end
end)

---------------------------------------------------------------------------
-- Listening
---------------------------------------------------------------------------
local started = false
ns.On('PLAYER_ENTERING_WORLD', function()
	open = {}
	if started then return end
	started = true
	local items, now = ns.Char().items, time()
	for guid, rec in pairs(items) do
		if now - (rec.seen or 0) > AGE then items[guid] = nil end
	end
	ns.After(2, 'what you wear', function()
		for slot in pairs(ALL) do Wear(slot, true) end
		ns.ScanSoon(0)
	end)
end)
ns.On('BAG_UPDATE_DELAYED', function() if started then ns.ScanSoon() end end)

for how, pair in pairs({
	merchant = { 'MERCHANT_SHOW', 'MERCHANT_CLOSED' },
	mail = { 'MAIL_SHOW', 'MAIL_CLOSED' },
	bank = { 'BANKFRAME_OPENED', 'BANKFRAME_CLOSED' },
	auction = { 'AUCTION_HOUSE_SHOW', 'AUCTION_HOUSE_CLOSED' },
	trade = { 'TRADE_SHOW', 'TRADE_CLOSED' },
	loot = { 'LOOT_OPENED', 'LOOT_CLOSED' },
}) do
	ns.On(pair[1], function() open[how] = true end)
	ns.On(pair[2], function()
		if open[how] then closed[how] = GetTime() end
		open[how] = nil
	end)
end
ns.On('LOOT_READY', function() closed.loot = GetTime() end)
ns.On('QUEST_TURNED_IN', function() closed.quest = GetTime() end)

-- A window of the game's is open that you are busy with.
function ns.Busy()
	return next(open) ~= nil
end

local MADE = Pattern(LOOT_ITEM_CREATED_SELF or 'You create: %s.')
local LOOTED = Pattern(LOOT_ITEM_SELF or 'You receive loot: %s.')
ns.On('CHAT_MSG_LOOT', function(text)
	if not (Plain(text) and type(text) == 'string') then return end
	local id = tonumber(text:match('|Hitem:(%d+)'))
	if not id then return end
	if text:match(MADE) then
		told[id] = { how = 'made', at = GetTime() }
	elseif text:match(LOOTED) then
		told[id] = { how = 'found', at = GetTime() }
	end
end)
