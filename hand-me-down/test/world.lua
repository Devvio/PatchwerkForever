-- A stand-in for the game: two or more players' clients in one world, each running its own copy of the
-- addon. Only what the addon uses, behaving the way the game's pages describe it. What the real game
-- allows is not proved by any of this.
local W = { now = 1000, timers = {}, people = {} }
local ROOT = arg[1]

W.SECRET = setmetatable({}, { __eq = function() error('compared a secret') end, __concat = function() error('joined a secret') end,
	__lt = function() error('compared a secret') end, __le = function() error('compared a secret') end })

-- id = { name, quality, ilvl, need, slot, class, sub, bind, stats, tooltip }
W.ITEMS = {}
function W.Item(id, t) W.ITEMS[id] = t t.id = id return ('|cff1eff00|Hitem:%d::::::::20:::::|h[%s]|h|r'):format(id, t.name) end

function W.After(s, fn) W.timers[#W.timers + 1] = { at = W.now + s, fn = fn } end
function W.Run(seconds)
	local stop = W.now + seconds
	while W.now < stop - 1e-6 do
		W.now = W.now + 0.1
		local i = 1
		while i <= #W.timers do
			local t = W.timers[i]
			if t.at <= W.now + 1e-6 then
				table.remove(W.timers, i)
				t.fn()
			else i = i + 1 end
		end
		for _, p in ipairs(W.people) do
			if p.env then for _, f in ipairs(p.frames) do
				if f.scripts.OnUpdate and f:IsVisible() then f.scripts.OnUpdate(f, 0.1) end
			end end
		end
	end
end

local serial = 0
function W.Person(t)
	t.guid = t.guid or 'Player-1-' .. (#W.people + 1)
	t.bags, t.worn, t.units = t.bags or {}, t.worn or {}, {}
	t.chat, t.sent, t.forbid, t.missing = {}, {}, {}, {}
	t.near = t.near or 5
	W.people[#W.people + 1] = t
	return t
end
function W.Thing(link, more)
	serial = serial + 1
	local t = { link = link, id = tonumber(link:match('item:(%d+)')), guid = 'Item-1-0-' .. serial }
	for k, v in pairs(more or {}) do t[k] = v end
	return t
end
function W.Fire(p, event, ...)
	if not p.env then return end
	for _, f in ipairs(p.frames) do
		if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
	end
end

local function Frames(p, env)
	local F = {}
	local function Guarded(self) return self.secure and p.combat end
	local methods = {}
	function methods:RegisterEvent(e) if p.unknown and p.unknown[e] then error('unknown event ' .. e) end self.events[e] = true end
	function methods:SetScript(k, fn) self.scripts[k] = fn end
	function methods:GetScript(k) return self.scripts[k] end
	function methods:Show() if Guarded(self) then error('blocked in combat: Show') end
		if not self.shown then self.shown = true if self.scripts.OnShow then self.scripts.OnShow(self) end end end
	function methods:Hide() if Guarded(self) then error('blocked in combat: Hide') end self.shown = false end
	function methods:SetShown(on) if on then self:Show() else self:Hide() end end
	function methods:IsShown() return self.shown end
	function methods:IsVisible() local f = self while f do if not f.shown then return false end f = f.parent end return true end
	function methods:SetAttribute(k, v) if p.combat then error('blocked in combat: SetAttribute') end self.attr[k] = v end
	function methods:GetAttribute(k) return self.attr[k] end
	function methods:SetEnabled(on) if Guarded(self) then error('blocked in combat: SetEnabled') end self.enabled = on and true or false end
	function methods:SetText(s) self.text = s end
	function methods:GetText() return self.text end
	function methods:GetPoint() return 'CENTER', nil, 'CENTER', 10, 20 end
	function methods:AddMessage(s) p.chat[#p.chat + 1] = s if os.getenv('SAY') then print(p.first, s) end end
	function methods:AddLine(s) self.lines = self.lines or {} self.lines[#self.lines + 1] = s end
	local function New(kind, name, parent, template)
		local f = { events = {}, scripts = {}, attr = {}, shown = true, enabled = true, parent = parent, kind = kind, name = name }
		f.secure = template and template:find('Secure') and true or nil
		if f.secure then local up = parent while up and up ~= env.UIParent do up.secure = true up = up.parent end end
		setmetatable(f, { __index = function(_, k)
			if methods[k] then return methods[k] end
			if k == 'CreateTexture' or k == 'CreateFontString' then return function(self) return New(k, nil, self) end end
			if type(k) == 'string' and k:match('^%u') then return function() end end
		end })
		p.frames[#p.frames + 1] = f
		if name then env[name] = f end
		return f
	end
	return New
end

-- Logs in: a fresh copy of the addon in this player's own game, with their saved data.
function W.Login(p)
	p.frames = {}
	local env = {}
	p.env = env
	for _, k in ipairs({ 'string', 'table', 'math', 'pairs', 'ipairs', 'next', 'type', 'tostring', 'tonumber', 'pcall', 'error', 'select',
		'setmetatable', 'getmetatable', 'unpack', 'assert' }) do env[k] = _G[k] end
	env._G, env.time, env.date = env, function() return 1767300000 + math.floor(W.now) end, function(f) return os.date(f, 1767300000) end
	env.HandMeDownForeverDB, env.HandMeDownForeverCharDB = p.saved, p.savedChar
	env.SlashCmdList, env.UISpecialFrames = {}, {}
	local New = Frames(p, env)
	env.UIParent = New('Frame', 'UIParent')
	env.CreateFrame = function(kind, name, parent, template) return New(kind, name, parent, template) end
	env.GameTooltip, env.DEFAULT_CHAT_FRAME = New('GameTooltip'), New('Chat')
	env.GetTime = function() return W.now end
	env.C_Timer = { After = W.After, NewTicker = function(s, fn)
		local function again() if p.env == env then fn() W.After(s, again) end end
		W.After(s, again)
	end }
	env.issecretvalue = function(v) return rawequal(v, W.SECRET) end
	env.InCombatLockdown = function() return p.combat or false end
	env.IsInInstance = function() return p.instance or false end
	env.IsResting = function() return p.resting or false end

	-- units
	local function Of(unit)
		if unit == 'player' then return p end
		if unit == 'NPC' then return p.trade and p.trade.with end
		return p.units[unit]
	end
	env.UnitExists = function(u) return Of(u) ~= nil end
	env.UnitName = function(u) local o = Of(u) if not o then return nil end
		if o.hidden then return W.SECRET end
		if p.names == 'given' then return o.first end
		return o.first, o.surname end
	env.GetUnitName = function(u) local o = Of(u) return o and o.first .. ' ' .. o.surname .. (p.names == 'given' and '-SomeRealm' or '') end
	env.UnitGUID = function(u) local o = Of(u) if not o then return nil end if o.hidden then return W.SECRET end return o.guid end
	env.UnitClass = function(u) local o = Of(u) if o then return o.class, o.class end end
	env.UnitLevel = function(u) local o = Of(u) return o and o.level or 0 end
	env.UnitFactionGroup = function(u) local o = Of(u) return o and (o.side or 'Alliance') end
	env.UnitIsPlayer = function(u) local o = Of(u) return o and not o.npc or false end
	env.UnitIsUnit = function(a, b) return Of(a) ~= nil and Of(a) == Of(b) end
	env.UnitIsDeadOrGhost = function(u) local o = Of(u) return o and o.dead or false end
	env.UnitAffectingCombat = function(u) local o = Of(u) return o and o.combat or false end
	env.UnitIsAFK = function(u) local o = Of(u) return o and o.afk or false end
	env.UnitIsDND = function() return false end
	env.UnitOnTaxi = function() return p.taxi or false end
	env.CanInspect = function(u) return Of(u) ~= nil and not Of(u).npc end
	local REACH = { 28, 8, 7, 28, 7 }
	env.CheckInteractDistance = function(u, i) if p.combat then error('CheckInteractDistance in combat') end
		local o = Of(u) return o and o.near <= REACH[i] or false end
	p.inspects = 0
	env.NotifyInspect = function(u)
		local o = Of(u)
		p.inspects = p.inspects + 1
		if not p.deaf then W.After(0.4, function() p.reading = o W.Fire(p, 'INSPECT_READY', o.guid) end) end
	end
	env.ClearInspectPlayer = function() p.reading = nil end
	local asks = 0
	env.GetInventoryItemLink = function(u, s) local o = Of(u) if not o then return nil end
		if o ~= p and p.reading ~= o then return nil end
		return o.worn[s] and o.worn[s].link end
	env.GetInventoryItemID = function(u, s) local o = Of(u) if not o then return nil end
		if o ~= p and p.reading ~= o then return nil end
		return o.worn[s] and o.worn[s].id end
	env.LOCALIZED_CLASS_NAMES_MALE = { MAGE = 'Mage', WARRIOR = 'Warrior', ROGUE = 'Rogue', PRIEST = 'Priest', HUNTER = 'Hunter', DRUID = 'Druid' }

	-- items
	local function Info(link) return W.ITEMS[type(link) == 'number' and link or tonumber(link:match('item:(%d+)'))] end
	local loaded = {}
	env.C_Item = {
		GetItemInfoInstant = function(l) local i = Info(l) return i.id, '', '', i.slot, 12345, i.class, i.sub end,
		GetItemInfo = function(l) local i = Info(l)
			if i.slow and not loaded[i.id] then loaded[i.id] = true return nil end       -- the first ask only fetches it
			return i.name, l, i.quality, i.ilvl, i.need, '', '', 1, i.slot, 12345, 1, i.class, i.sub, i.bind end,
		GetDetailedItemLevelInfo = function(l) return Info(l).ilvl end,
		GetItemStats = function(l) return Info(l).stats or {} end,
		DoesItemExist = function(where) return where.thing() ~= nil end,
		GetItemGUID = function(where) return where.thing().guid end,
	}
	env.ItemLocation = {
		CreateFromBagAndSlot = function(_, b, s) return { thing = function() return b == 0 and p.bags[s] end } end,
		CreateFromEquipmentSlot = function(_, s) return { thing = function() return p.worn[s] end } end,
	}
	env.ItemLocation.CreateFromBagAndSlot = function(_, b, s) return { thing = function() if b == 0 then return p.bags[s] end end } end
	env.C_Container = {
		GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end,
		GetContainerItemInfo = function(b, s) local t = b == 0 and p.bags[s] or nil
			return t and { hyperlink = t.link, itemID = t.id, quality = Info(t.link).quality, isBound = t.bound or false, stackCount = 1 } end,
		PickupContainerItem = function(b, s)
			if p.forbid.pickup then W.Fire(p, 'ADDON_ACTION_FORBIDDEN', 'HandMeDownForever', 'PickupContainerItem()') return end
			p.cursor = s end,
	}
	env.C_TooltipInfo = { GetBagItem = function(_, s) local t = p.bags[s] local i = t and Info(t.link)
		return { lines = { { leftText = i.name }, { leftText = W.SECRET }, { leftText = i.tooltip or 'Binds when equipped' } } } end }
	env.CursorHasItem = function() return p.cursor ~= nil end
	env.ClearCursor = function() p.cursor = nil end
	env.GetRealZoneText = function() return p.zone or 'Westfall' end

	-- emotes, whispers, trade
	local function Log(kind, ...) p.sent[#p.sent + 1] = { kind, ... } end
	local function Named(name) for _, o in ipairs(W.people) do if o.first .. ' ' .. o.surname == name then return o end end end
	env.C_ChatInfo = {
		PerformEmote = function(e) assert(p.pressing, 'emote without a press') Log('emote', e, p.units.target and p.units.target.first) end,
		SendChatMessage = function(text, kind, _, to)
			assert(p.pressing, 'whisper without a press') assert(#text <= 255, 'whisper too long')
			assert(kind == 'WHISPER' and Named(to), 'No player named ' .. tostring(to)) Log('whisper', to, text) end,
		SendAddonMessage = function(prefix, text, kind, to)
			assert(#prefix <= 16 and #text <= 255 and kind == 'WHISPER', 'bad addon message')
			local o = assert(Named(to), 'No player named ' .. tostring(to))
			Log('addon', to, text)
			W.After(0.1, function() W.Fire(o, 'CHAT_MSG_ADDON', prefix, text, 'WHISPER', p.first .. ' ' .. p.surname) end)
			return 0 end,
		RegisterAddonMessagePrefix = function() return 0 end,
		InChatMessagingLockdown = function() return false end,
	}
	env.InitiateTrade = function(u)
		assert(p.pressing, 'trade without a press')
		local o = Of(u)
		Log('trade', o.first)
		if o.busy or o.trade or p.trade then return end
		W.After(0.2, function()
			p.trade, o.trade = { with = o, slots = {} }, { with = p, slots = {} }
			W.Fire(p, 'TRADE_SHOW') W.Fire(o, 'TRADE_SHOW')
		end)
	end
	env.ClickTradeButton = function(i) if p.trade and p.cursor then p.trade.slots[i] = p.cursor p.cursor = nil end end
	env.GetTradePlayerItemLink = function(i) local s = p.trade and p.trade.slots[i] return s and p.bags[s].link end
	env.AcceptTrade = function() error('the addon must never accept a trade') end
	p.tooltipCalls = {}
	env.TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) p.tooltipCalls[#p.tooltipCalls + 1] = fn end }
	env.Enum = { TooltipDataType = { Item = 0 } }
	env.C_CVar = { GetCVar = function(n) if n == 'nameplateShowFriendlyPlayers' then return '1' end end }
	local made = {}
	env.Settings = { made = made, VarType = { Number = 'number', Boolean = 'boolean' },
		RegisterVerticalLayoutCategory = function() return { GetID = function() return 7 end }, { AddInitializer = function() end } end,
		RegisterProxySetting = function(_, variable, kind, name, default, get, set)
			assert(variable and name and type(default) == kind and type(get()) == kind, 'a bad setting')
			made[#made + 1] = { get = get, set = set } return made[#made] end,
		CreateSliderOptions = function(a, b, c) assert(a and b and c) return {} end,
		CreateSlider = function(_, s, o) assert(s and o) end, CreateCheckbox = function(_, s) assert(s) end,
		RegisterAddOnCategory = function() end, OpenToCategory = function(id) assert(id == 7) end }
	env.ITEM_CLASSES_ALLOWED, env.ITEM_RACES_ALLOWED = 'Classes: %s', 'Races: %s'
	env.LOOT_ITEM_SELF, env.LOOT_ITEM_CREATED_SELF = 'You receive loot: %s.', 'You create: %s.'
	env.ERR_TRADE_COMPLETE = 'Trade complete.'
	setmetatable(env, { __index = function(_, k) p.missing[k] = true end })

	local ns = {}
	p.ns = ns
	for line in io.lines(ROOT .. '/HandMeDownForever.toc') do
		line = line:gsub('%s+$', '')
		if line ~= '' and line:sub(1, 1) ~= '#' then
			local chunk = assert(loadfile(ROOT .. '/' .. line))
			setfenv(chunk, env)
			chunk('HandMeDownForever', ns)
		end
	end
	W.Fire(p, 'PLAYER_LOGIN')
	W.Fire(p, 'PLAYER_ENTERING_WORLD')
	W.Fire(p, 'BAG_UPDATE_DELAYED')
	W.Run(5)
end
function W.Logout(p) p.saved, p.savedChar, p.env, p.units = p.env.HandMeDownForeverDB, p.env.HandMeDownForeverCharDB, nil, {} end

-- p loots / buys / ... something
function W.Gets(p, thing, open, close)
	if open then W.Fire(p, open) end
	for s = 1, 16 do if not p.bags[s] then p.bags[s] = thing break end end
	W.Fire(p, 'BAG_UPDATE_DELAYED')
	W.Run(0.2)
	if close then W.Fire(p, close) end
	W.Run(2)
	return thing
end
function W.Equip(p, s, slot)
	p.bags[s], p.worn[slot] = p.worn[slot], p.bags[s]
	W.Fire(p, 'PLAYER_EQUIPMENT_CHANGED', slot, false)
	W.Fire(p, 'BAG_UPDATE_DELAYED')
	W.Run(1)
end
function W.See(p, unit, other)
	p.units[unit] = other
	if unit:find('nameplate') then W.Fire(p, other and 'NAME_PLATE_UNIT_ADDED' or 'NAME_PLATE_UNIT_REMOVED', unit) end
end
-- a real press of the prompt's button: the game targets first, then the addon's part runs
function W.Press(p)
	local b = p.env.HandMeDownForeverOffer
	if not b.enabled then return false end
	local kind = b.attr.type
	if kind == 'target' then p.units.target = p.units[b.attr.unit]
	elseif kind == 'macro' then
		local name = b.attr.macrotext:match('^/targetexact (.+)$')
		for _, o in ipairs(W.people) do if o.first .. ' ' .. o.surname == name and not o.gone then p.units.target = o end end
	end
	p.pressing = true
	b.scripts.PostClick(b, 'LeftButton', false)
	p.pressing = false
	return true
end
function W.EndTrade(p, done, newid)
	local o = p.trade.with
	if done then
		for _, pair in ipairs({ { p, o }, { o, p } }) do
			local from, to = pair[1], pair[2]
			for _, s in pairs(from.trade.slots) do
				local thing = from.bags[s]
				from.bags[s] = nil
				if newid then serial = serial + 1 thing.guid = 'Item-1-0-' .. serial end
				for free = 1, 16 do if not to.bags[free] then to.bags[free] = thing break end end
			end
		end
	end
	p.trade, o.trade = nil, nil
	for _, one in ipairs({ p, o }) do
		if done then W.Fire(one, 'UI_INFO_MESSAGE', 1, 'Trade complete.') end
		W.Fire(one, 'TRADE_CLOSED')
		W.Fire(one, 'TRADE_CLOSED')
		if done then W.Fire(one, 'BAG_UPDATE_DELAYED') end
	end
	W.Run(4)
end
function W.Slash(p, text) p.env.SlashCmdList.HANDMEDOWNFOREVER(text) end
return W
