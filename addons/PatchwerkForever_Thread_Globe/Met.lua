-- Globe (Thread): those you have dealt with, and where: who offers what, without QuestieDB.
--
-- Open a bank, an auction house, a mailbox, a trainer's list or a shop, and the place is kept, for all your characters.
-- It is there from then on in What Is Here of a city (City.lua) and on a town's page (TownPage.lua), beside those
-- QuestieDB knows of.
--
-- met[land] = { { trade, name, x, y }, ... }: yards north and west; name is not there for a mailbox. The trade is the
-- game's own words for it ("Warrior Trainer", in your language) where it has some.
local _, ns = ...
if not (ns.linked and ns.Marks and ns.UnitGround and ns.WorkersNew) then return end
local Plain = ns.Plain

local MOST = 400                      -- kept for a land: the oldest go
local SAME = 12                       -- yards: the same mailbox is met from another side
-- By the game's kind of talk (Enum.PlayerInteractionType; its number, should the game not tell): what one is called where the game has no words for it, and
-- whether that says more than the game's words would.
local KINDS = { MailInfo = { 'Mailbox', true, 17 }, Banker = { 'Banker', true, 8 }, Auctioneer = { 'Auctioneer', true, 21 },
	StableMaster = { 'Stable Master', true, 22 }, Binder = { 'Innkeeper', true, 20 }, BattleMaster = { 'Battlemaster', false, 23 }, Trainer = { 'Trainer', false, 7 },
	Merchant = { 'Shop', false, 5 }, Vendor = { 'Shop', false, 12 } }
local kinds = {}
local types = type(Enum) == 'table' and Enum.PlayerInteractionType
for name, kind in pairs(KINDS) do
	kinds[type(types) == 'table' and types[name] or kind[3]] = kind
end

function ns.Met(land) return ns.KeptFor('met', land) end

-- What is written under the name of the one you talk to; nil for nothing.
local function Trade()
	local tips = rawget(_G, 'C_TooltipInfo')
	local ok, data = pcall(tips and tips.GetUnit or error, 'npc')
	local line = ok and type(data) == 'table' and type(data.lines) == 'table' and data.lines[2]
	local words = type(line) == 'table' and line.leftText
	-- (with nothing written there, the second line is the level: it has a number in it)
	return Plain(words) and type(words) == 'string' and words ~= '' and not words:find('%d') and words or nil
end

local function Meet(kind)
	kind = Plain(kind) and kinds[kind]
	if not kind or IsInInstance and IsInInstance() then return end
	local land, x, y = ns.UnitGround('player')
	if not (land and ns.G.continents[land]) then return end
	local mailbox = kind[1] == 'Mailbox'
	local ok, name = pcall(UnitName, 'npc')
	name = not mailbox and ok and Plain(name) and type(name) == 'string' and name ~= '' and name or nil
	if not (name or mailbox) then return end
	local trade = kind[2] and kind[1] or Trade() or kind[1]
	local list = ns.KeptFor('met', land, true)
	for i, one in ipairs(list) do
		if one.name == name and one.trade == trade and (name or (one.x - x) ^ 2 + (one.y - y) ^ 2 < SAME * SAME) then
			-- (known, and still there: nothing is new)
			if (one.x - x) ^ 2 + (one.y - y) ^ 2 < SAME * SAME then return end
			table.remove(list, i)
			break
		end
	end
	list[#list + 1] = { trade = trade, name = name, x = x, y = y }
	if #list > MOST then table.remove(list, 1) end
	ns.WorkersNew()
end
ns.Marks.On('PLAYER_INTERACTION_MANAGER_FRAME_SHOW', Meet)
