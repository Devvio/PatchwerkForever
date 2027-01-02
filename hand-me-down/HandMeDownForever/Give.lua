-- Hand-me-down: the gift itself.
--
-- ns.Offer is only ever called from a press of yours (the prompt's button, its key, or the button in
-- the /hmd window). In that press: a wave, the note, and the request to trade. When the trade window
-- opens, and it is with that person, the item is put in its first place. The rest is the game's own
-- window: you press Trade, they press Trade, or either of you closes it and the item stays yours.
local ADDON, ns = ...
local Plain = ns.Plain

local OPENS = 12              -- seconds for the trade window to open
local TRADE = 2               -- CheckInteractDistance: 8 yards

local offer                   -- what you offered: { who =, item =, at =, sent = }
local trading, lastTrade      -- { first =, whole =, at = }: the trade window that is open, and the last one

function ns.Trading() return trading end

-- The trade that has just been, for what came into your bags from it.
function ns.LastTrade()
	if trading then return trading end
	return lastTrade and GetTime() - lastTrade.at <= 6 and lastTrade or nil
end

-- (with no name given, an emote is aimed at your target)
local function Wave()
	if not ns.Get('wave') then return end
	local wave = C_ChatInfo and C_ChatInfo.PerformEmote or DoEmote
	if wave then ns.Try('the wave', wave, 'WAVE') end
end

local function Whisper(whole, text)
	if not ns.Get('note') then return end
	if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown then
		local ok, locked = pcall(C_ChatInfo.InChatMessagingLockdown)
		if ok and ns.Yes(locked) then ns.Print('the game does not let addons whisper just now, so no note was sent.') return end
	end
	local send = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
	if send then ns.Try('the note', send, text, 'WHISPER', nil, whole) end
end

-- who must be your target by now. Returns true when the trade was asked for.
function ns.Offer(who, item)
	if InCombatLockdown() then ns.Print('not during a fight.') return false end
	if trading then ns.Print('you are trading already.') return false end
	if offer and GetTime() - offer.at <= OPENS then ns.Print('the trade has been asked for; give it a moment.') return false end
	local guid = UnitGUID('target')
	if not (Plain(guid) and guid == who.guid) then
		ns.Print(('%s could not be made your target. Target them yourself and press again.'):format(who.first))
		return false
	end
	if CursorHasItem() then ns.Print('put down what you are holding first.') return false end
	if not ns.Find(item.guid) then ns.Print(item.link .. ' is no longer in your bags.') return false end
	if not ns.Near('target', TRADE) then ns.Print(('%s is too far away to trade. Step closer and press again.'):format(who.first)) return false end
	offer = { who = who, item = item, at = GetTime() }
	local mine = offer
	Wave()
	Whisper(who.whole, ns.Note(item))
	InitiateTrade('target')
	ns.Met(who.guid)
	ns.After(OPENS, 'the trade', function()
		if offer == mine and not mine.opened then
			offer = nil
			ns.Print(('no trade opened with %s; they may be busy. %s is still yours.'):format(who.first, item.link))
		end
	end)
	return true
end

---------------------------------------------------------------------------
-- The trade window
---------------------------------------------------------------------------
local function Put(mine)
	if offer ~= mine or not trading then return end
	local item = mine.item
	local b, slot = ns.Find(item.guid)
	if not b then return end
	if GetTradePlayerItemLink(1) then return end
	if not CursorHasItem() then
		C_Container.PickupContainerItem(b, slot)
		if CursorHasItem() then ClickTradeButton(1) end
	end
	ns.After(0.7, 'the trade', function()
		if offer ~= mine or not trading then return end
		local link = GetTradePlayerItemLink(1)
		if Plain(link) and link then
			ns.Print(('%s is in the trade window. Press Trade to hand it to %s.'):format(item.link, mine.who.first))
		else
			if CursorHasItem() then ClearCursor() end
			ns.Print(('put %s in the trade window yourself; it did not go in by itself.'):format(item.link))
		end
	end)
end

ns.On('TRADE_SHOW', function()
	local first, whole = ns.Names('NPC')             -- (so the game calls the person in the trade window)
	if not first and TradeFrameRecipientNameText then
		local shown = TradeFrameRecipientNameText:GetText()
		if Plain(shown) then first, whole = ns.First(shown), shown end
	end
	trading = { first = first, whole = whole, at = GetTime() }
	local mine = offer
	if not mine or mine.opened or GetTime() - mine.at > OPENS then return end
	if first and ns.First(first) ~= ns.First(mine.who.first) then
		ns.Print(('this trade is with %s, not %s, so nothing was put in it.'):format(first, mine.who.first))
		offer = nil
		return
	end
	if not first then trading.first, trading.whole = mine.who.first, mine.who.whole end
	mine.opened = true
	ns.After(0.3, 'the trade', function() Put(mine) end)
	ns.After(0.6, 'the story', function()
		if offer == mine and trading then ns.SendStory(mine.who.whole, mine.item) end
	end)
end)

local closing                 -- the offer whose trade window has just closed

local function Gone(mine, tries)
	local item, who = mine.item, mine.who
	if ns.Find(item.guid) then
		-- (the game has said the trade went through, but the bags have not caught up)
		if mine.complete and tries < 4 then
			return ns.After(1, 'the gift', function() Gone(mine, tries + 1) end)
		end
		ns.Print(('%s is still yours.'):format(item.link))
		return
	end
	local db, where = ns.DB(), GetRealZoneText and GetRealZoneText()
	db.given[#db.given + 1] = { item = item.name, id = item.id, to = who.first, class = who.class,
		date = date('%Y-%m-%d'), zone = Plain(where) and where or nil }
	while #db.given > 500 do table.remove(db.given, 1) end
	ns.Char().items[item.guid] = nil
	local count = #db.given
	ns.Print(('%s has your %s now. %s'):format(who.first, item.link,
		count == 1 and 'That is the first thing you have handed on.' or ('That makes %d things handed on.'):format(count)))
	ns.PromptThanks(who, item, count)
end

ns.On('TRADE_CLOSED', function()
	if trading then
		lastTrade = trading
		lastTrade.at = GetTime()
	end
	trading = nil
	local mine = offer
	offer = nil
	if mine and mine.opened then
		closing = mine
		ns.After(1.2, 'the gift', function() Gone(mine, 1) end)
	end
	ns.ScanSoon(1)
end)

ns.On('UI_INFO_MESSAGE', function(_, text)
	if Plain(text) and text == (ERR_TRADE_COMPLETE or 'Trade complete.') then
		local mine = offer or closing
		if mine then mine.complete = true end
	end
end)

ns.On('PLAYER_ENTERING_WORLD', function() offer, trading = nil, nil end)
