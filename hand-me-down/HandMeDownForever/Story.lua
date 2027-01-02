-- Hand-me-down: the note that goes with a gift, and the lines an item carries from owner to owner.
--
-- The note is an ordinary whisper, so anyone can read it. It is made from what is known of the piece:
--     spare   "Found in Wailing Caverns, never worn."
--     worn    "Worn from level 14 to 19, it served me well."
-- or it is your own words, if you gave it some (/hmd). It is sent from your press only (Give.lua).
--
-- If the other person has Hand-me-down as well, the lines of every owner so far go along unseen, by
-- addon message, and are kept with the piece in their bags. When they hand it on, their line is added.
-- What comes in is somebody else's words: it is cleaned, cut short, shown with their name in front, and
-- only kept when a trade with that same person really put that item in your bags. Words of others are
-- never put in a whisper sent in your name.
local ADDON, ns = ...
local Plain = ns.Plain

local PREFIX = 'HMDForever'
local OWNERS = 5              -- the most lines an item carries; the first owner's is always kept
local LINE = 110              -- characters of a line
local NAME = 24
local WHISPER = 255           -- the most a whisper holds

ns.LINE = LINE

local function Levels(rec)
	if rec.early then return 'until level ' .. rec.to end
	if rec.from == rec.to then return 'at level ' .. rec.to end
	return ('from level %d to %d'):format(rec.from, rec.to)
end

-- What you would say of this piece.
function ns.OwnLine(rec)
	if rec.words and rec.words ~= '' then return rec.words end
	if rec.to then return ('Worn %s, it served me well.'):format(Levels(rec)) end
	local there = rec.zone and ' in ' .. rec.zone or ''
	if rec.how == 'found' then return ('Found%s, never worn.'):format(there) end
	if rec.how == 'bought' then return ('Bought%s, never worn.'):format(there) end
	if rec.how == 'made' then return 'Made by me, never worn.' end
	if rec.how == 'quest' then return ('A reward for a quest%s, never worn.'):format(there) end
	if rec.how == 'mail' then return 'It came to me by mail, and I never wore it.' end
	if rec.how == 'gift' and rec.by then return ('A gift to me from %s, never worn by me.'):format(rec.by) end
	return 'It has been in my bags long enough.'
end

local NTH = { 'first', 'second', 'third', 'fourth', 'fifth', 'sixth' }

-- The whisper. The longer forms are tried first, and the first that fits is used.
function ns.Note(item)
	local rec = item.rec
	local line = ns.Clean(ns.OwnLine(rec), LINE)
	local owners = rec.chain and #rec.chain or 0
	local so = owners > 0 and NTH[owners + 2] and (' You would be its %s owner.'):format(NTH[owners + 2]) or ''
	for _, text in ipairs({
		('A gift, if you would like it: %s. %s%s No need to give anything back.'):format(item.link, line, so),
		('A gift, if you would like it: %s. %s'):format(item.link, line),
		('A gift, if you would like it: %s.'):format(item.link),
	}) do
		if #text <= WHISPER then return text end
	end
	return ('A gift, if you would like it: %s.'):format(ns.Clean(item.name, 80))
end

-- The lines that go along: those of the owners before you, then yours.
function ns.Chain(rec)
	local lines = {}
	for _, line in ipairs(rec.chain or {}) do lines[#lines + 1] = line end
	lines[#lines + 1] = { by = ns.Clean(ns.Me(), NAME), text = ns.Clean(ns.OwnLine(rec), LINE) }
	while #lines > OWNERS do table.remove(lines, 2) end
	return lines
end

-- To the person you are trading with. Returns how many lines were sent.
function ns.SendStory(whole, item)
	if not (ns.Get('story') and C_ChatInfo and C_ChatInfo.SendAddonMessage) then return 0 end
	local lines = ns.Chain(item.rec)
	for i, line in ipairs(lines) do
		C_ChatInfo.SendAddonMessage(PREFIX, ('1;%d;%d;%d;%s;%s'):format(item.id, i, #lines, line.by, line.text), 'WHISPER', whole)
	end
	return #lines
end

---------------------------------------------------------------------------
-- What others send
---------------------------------------------------------------------------
local heard = {}              -- [first name] = { at =, [itemID] = { count =, lines = {} } }

local function Heard(prefix, text, channel, sender)
	if not (Plain(prefix) and prefix == PREFIX and Plain(channel) and channel == 'WHISPER') then return end
	if not (Plain(text) and type(text) == 'string' and Plain(sender) and type(sender) == 'string') then return end
	local id, i, count, by, words = text:match('^1;(%d+);(%d);(%d);([^;]*);([^;]*)$')
	id, i, count = tonumber(id), tonumber(i), tonumber(count)
	if not id or i < 1 or count < 1 or count > OWNERS or i > count then return end
	-- only from the person you are trading with just now
	local trade, from = ns.Trading(), ns.First(sender)
	if not (trade and from and from == trade.first) then return end
	local now = GetTime()
	local all = heard[from]
	if not all or now - all.at > 120 then all = { at = now } heard[from] = all end
	all.at = now
	local story = all[id]
	if not story or story.count ~= count then story = { count = count, lines = {} } all[id] = story end
	by, words = ns.Clean(by, NAME), ns.Clean(words, LINE)
	if by ~= '' and words ~= '' then story.lines[i] = { by = by, text = words } end
end
if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
ns.On('CHAT_MSG_ADDON', Heard)

-- A piece has come into your bags from a trade (Items.lua): who gave it, and its story if one came.
function ns.Received(rec, item)
	local trade = ns.LastTrade()
	if not trade then return end
	rec.by = trade.first
	local all = heard[trade.first]
	local story = all and all[item.id]
	if not story then return end
	all[item.id] = nil
	local lines = {}
	for i = 1, story.count do
		if story.lines[i] then lines[#lines + 1] = story.lines[i] end
	end
	if #lines == 0 then return end
	rec.chain = lines
	ns.Print(('%s comes with a story:'):format(item.link))
	for _, line in ipairs(lines) do ns.Print(('  %s: "%s"'):format(line.by, line.text)) end
	ns.Print('  it gets your line when you hand it on.')
end

---------------------------------------------------------------------------
-- On the item's tooltip
---------------------------------------------------------------------------
local function Tooltip(tooltip, data)
	if tooltip ~= GameTooltip or type(data) ~= 'table' then return end
	local guid = data.guid
	if not (Plain(guid) and guid) then return end
	local rec = ns.Char().items[guid]
	if not (rec and rec.chain and #rec.chain > 0) then return end
	tooltip:AddLine(' ')
	tooltip:AddLine('Handed down', 0.91, 0.69, 0.29)
	for _, line in ipairs(rec.chain) do
		tooltip:AddLine(('%s: "%s"'):format(line.by, line.text), 0.9, 0.85, 0.7, true)
	end
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
	pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Item, function(...) ns.Try('the tooltip', Tooltip, ...) end)
end
