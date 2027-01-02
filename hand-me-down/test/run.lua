package.path = (arg[0]:match('^(.*)/') or '.') .. '/?.lua;' .. package.path
local W = require('world')
local passed, failed = 0, 0
local function Is(what, ok, extra)
	if ok then passed = passed + 1 else failed = failed + 1 print('FAILED: ' .. what .. (extra and (' [' .. tostring(extra) .. ']') or '')) end
end
local function Said(p, words) for _, s in ipairs(p.chat) do if s:find(words, 1, true) then return true end end return false end
local function Sent(p, kind) local out = {} for _, s in ipairs(p.sent) do if s[1] == kind then out[#out + 1] = s end end return out end
local function Problems(p) for _, s in ipairs(p.chat) do if s:find('a problem in', 1, true) then return s end end end
local function Up(p) return p.ns.PromptUp() and p.env.HandMeDownForeverPrompt.shown end
local function Title(p) return p.env.HandMeDownForeverPrompt.title.text end

local STR, AGI, INT, SPI = 'ITEM_MOD_STRENGTH_SHORT', 'ITEM_MOD_AGILITY_SHORT', 'ITEM_MOD_INTELLECT_SHORT', 'ITEM_MOD_SPIRIT_SHORT'
local L = {
	robe = W.Item(1, { name = 'Seer\'s Robe', quality = 2, ilvl = 20, need = 15, slot = 'INVTYPE_ROBE', class = 4, sub = 1, bind = 2, stats = { [INT] = 4, [SPI] = 3 } }),
	rags = W.Item(2, { name = 'Old Robe', quality = 1, ilvl = 8, need = 3, slot = 'INVTYPE_ROBE', class = 4, sub = 1, bind = 0, slow = true }),
	tunic = W.Item(3, { name = 'Bard\'s Tunic', quality = 2, ilvl = 21, need = 16, slot = 'INVTYPE_CHEST', class = 4, sub = 2, bind = 2, stats = { [AGI] = 4 } }),
	sword = W.Item(4, { name = 'Sharp Sword', quality = 2, ilvl = 22, need = 17, slot = 'INVTYPE_WEAPON', class = 2, sub = 7, bind = 2, stats = { [STR] = 2 } }),
	blade = W.Item(5, { name = 'Dull Sword', quality = 1, ilvl = 10, need = 5, slot = 'INVTYPE_WEAPON', class = 2, sub = 7, bind = 0 }),
	staff = W.Item(6, { name = 'Walking Stick', quality = 1, ilvl = 10, need = 5, slot = 'INVTYPE_2HWEAPON', class = 2, sub = 10, bind = 0 }),
	dungeon = W.Item(7, { name = 'Boss Robe', quality = 2, ilvl = 24, need = 18, slot = 'INVTYPE_ROBE', class = 4, sub = 1, bind = 1, stats = { [INT] = 9 } }),
	blue = W.Item(8, { name = 'Fine Robe', quality = 3, ilvl = 28, need = 18, slot = 'INVTYPE_ROBE', class = 4, sub = 1, bind = 2, stats = { [INT] = 9 } }),
	boots = W.Item(9, { name = 'Plain Boots', quality = 1, ilvl = 18, need = 13, slot = 'INVTYPE_FEET', class = 4, sub = 1, bind = 0 }),
	bolt = W.Item(10, { name = 'Linen Cloth', quality = 1, ilvl = 5, need = 0, slot = '', class = 7, sub = 5, bind = 0 }),
	mail = W.Item(11, { name = 'Warrior Mail', quality = 2, ilvl = 30, need = 15, slot = 'INVTYPE_CHEST', class = 4, sub = 3, bind = 2, stats = { [STR] = 5 }, tooltip = 'Classes: Warrior' }),
	mine = W.Item(12, { name = 'Chain Vest', quality = 2, ilvl = 25, need = 20, slot = 'INVTYPE_CHEST', class = 4, sub = 3, bind = 2, stats = { [STR] = 5 } }),
	ring = W.Item(13, { name = 'Loop of Might', quality = 2, ilvl = 20, need = 15, slot = 'INVTYPE_FINGER', class = 4, sub = 0, bind = 2, stats = { [STR] = 3 } }),
}
local T = W.Thing

-- A plain reckoning of who wants what ------------------------------------------------------------
do
	local ns = {}
	local chunk = assert(loadfile(arg[1] .. '/Match.lua')) chunk('x', ns)
	local M = ns.Match
	local function item(t) t.class = t.class or 4 t.quality = t.quality or 2 t.need = t.need or 1 return t end
	local who = { class = 'WARRIOR', level = 39, worn = { [5] = { level = 30, quality = 2 } } }
	local plate = item({ slot = 'INVTYPE_CHEST', sub = 4, level = 45, need = 40, stats = { [STR] = 5 } })
	local mail = item({ slot = 'INVTYPE_CHEST', sub = 3, level = 40, stats = { [STR] = 5 } })
	Is('plate waits for 40', not M.Gain(plate, who, 4) and M.Gain(mail, who, 4) == 10)
	Is('plate at 39 counts for later', M.Gain(plate, who, 1, true) == 15)
	who.level = 40
	Is('plate at 40, mail no more', M.Gain(plate, who, 4) == 15 and not M.Gain(mail, who, 4))
	local wand = item({ slot = 'INVTYPE_RANGEDRIGHT', class = 2, sub = 19, level = 30 })
	Is('a weapon only of the kind they hold', not M.Gain(wand, { class = 'MAGE', level = 20, worn = { [18] = { level = 10, class = 2, sub = 18 } } }, 4)
		and M.Gain(wand, { class = 'MAGE', level = 20, worn = { [18] = { level = 10, class = 2, sub = 19 } } }, 4) == 20)
	Is('no weapon into an empty hand', not M.Gain(wand, { class = 'MAGE', level = 20, worn = { [18] = false } }, 4))
	local ring = item({ slot = 'INVTYPE_FINGER', sub = 0, level = 20, stats = { [AGI] = 3 } })
	Is('a ring beats the worse of two', M.Gain(ring, { class = 'ROGUE', level = 20, worn = { [11] = { level = 19, quality = 2 }, [12] = { level = 10, quality = 2 } } }, 4) == 10)
	Is('an empty finger', M.Gain(ring, { class = 'ROGUE', level = 20, worn = { [11] = { level = 19, quality = 2 }, [12] = false } }, 4) == 20)
	Is('no agility for a mage', not M.Gain(ring, { class = 'MAGE', level = 20, worn = { [11] = false } }, 4))
	Is('a slot that was not read gives no opinion', not M.Gain(ring, { class = 'ROGUE', level = 20, worn = {} }, 4))
	Is('better quality needs more', not M.Gain(ring, { class = 'ROGUE', level = 20, worn = { [11] = { level = 14, quality = 3 }, [12] = { level = 14, quality = 3 } } }, 4))
	Is('never to someone in epics', not M.Gain(ring, { class = 'ROGUE', level = 20, worn = { [11] = { level = 1, quality = 4 }, [12] = { level = 1, quality = 4 } } }, 4))
	Is('an unknown class is left alone', not M.Gain(ring, { class = 'MONK', level = 20, worn = { [11] = false } }, 4))
	Is('spell power is not for a warrior', not M.Could(item({ slot = 'INVTYPE_CLOAK', sub = 1, level = 20, stats = { ITEM_MOD_SPELL_POWER_SHORT = 5 } }), who))
end

-- Tobin, a warrior, with things in his bags; people to meet -------------------------------------
local ty = W.Person({ first = 'Tobin', surname = 'Ashford', class = 'WARRIOR', level = 19, zone = 'Wailing Caverns',
	worn = { [5] = T(L.mine and W.Item(20, { name = 'Mail Vest', quality = 2, ilvl = 19, need = 14, slot = 'INVTYPE_CHEST', class = 4, sub = 3, bind = 2 }), { bound = true }), [16] = T(L.blade) } })
local mira = W.Person({ first = 'Mira', surname = 'Oakheart', class = 'MAGE', level = 18, worn = { [5] = T(L.rags), [16] = T(L.staff), [8] = T(L.boots) } })
local brok = W.Person({ first = 'Brok', surname = 'Stone', class = 'WARRIOR', level = 18, worn = { [5] = T(L.rags), [16] = T(L.staff) } })
local horde = W.Person({ first = 'Zug', surname = 'Zug', class = 'MAGE', level = 18, side = 'Horde', worn = { [5] = T(L.rags) } })
ty.bags[1] = T(L.bolt)
ty.bags[2] = T(L.dungeon, { bound = true })
ty.bags[3] = T(L.boots)
W.Login(ty)
Is('logs in with no problem', not Problems(ty), Problems(ty))
Is('only tradeable gear is listed', #ty.ns.Bag() == 1, #ty.ns.Bag())
Is('nothing is claimed of what was there before', ty.ns.OwnLine(ty.ns.Bag()[1].rec) == 'It has been in my bags long enough.')

local robe = W.Gets(ty, T(L.robe), 'LOOT_OPENED', 'LOOT_CLOSED')
local items = ty.env.HandMeDownForeverCharDB.items
Is('looted gear remembers where', ty.ns.OwnLine(items[robe.guid]) == 'Found in Wailing Caverns, never worn.', ty.ns.OwnLine(items[robe.guid]))
ty.zone = 'Stormwind'
W.Run(10)
local bought = W.Gets(ty, T(L.sword), 'MERCHANT_SHOW', 'MERCHANT_CLOSED')
Is('bought gear says so', ty.ns.OwnLine(items[bought.guid]) == 'Bought in Stormwind, never worn.')
W.Run(10)
local vest = W.Gets(ty, T(L.mine), 'LOOT_OPENED', 'LOOT_CLOSED')
local function OfferedKind(p, id) for _, i in ipairs(p.ns.Spare()) do if i.id == id then return true end end return false end
local function Offered(p, guid) for _, i in ipairs(p.ns.Spare()) do if i.guid == guid then return true end end return false end
Is('what would suit you later is held back', not Offered(ty, vest.guid))
Is('a better sword than yours is held back', not Offered(ty, bought.guid))
Is('the robe is to offer', Offered(ty, robe.guid))

-- a passer-by of the wrong kind
W.Run(10)
W.See(ty, 'nameplate1', horde) W.Run(6)
Is('nobody of the other faction is looked at', ty.inspects == 0)
W.See(ty, 'nameplate1', nil)
W.See(ty, 'nameplate2', brok) W.Run(6)
Is('a warrior is not looked at for a cloth robe', ty.inspects == 0, ty.inspects)

-- Mira walks by, too far to trade
mira.near = 20
W.See(ty, 'nameplate3', mira) W.Run(4)
Is('Mira is looked at once', ty.inspects == 1, ty.inspects)
Is('the prompt is up', Up(ty)) 
Is('it says what and whom', Title(ty):find('Seer\'s Robe') and Title(ty):find('Mira'), Title(ty))
Is('nothing was sent by itself', #ty.sent == 0)
Is('too far: the button waits', not ty.env.HandMeDownForeverOffer.enabled and ty.env.HandMeDownForeverOffer.text == 'Step closer')
mira.near = 5 W.Run(1)
Is('near: the button is ready', ty.env.HandMeDownForeverOffer.enabled)

-- Mira has the addon as well
W.Login(mira)
Is('Mira logs in with no problem', not Problems(mira), Problems(mira))
Is('the button can be pressed', W.Press(ty))
Is('one wave, at Mira', #Sent(ty, 'emote') == 1 and Sent(ty, 'emote')[1][3] == 'Mira')
local note = Sent(ty, 'whisper')[1]
Is('one note, to her whole name', #Sent(ty, 'whisper') == 1 and note[2] == 'Mira Oakheart')
Is('the note tells the story', note and note[3]:find('Found in Wailing Caverns, never worn.', 1, true) and note[3]:find('Seer\'s Robe', 1, true), note and note[3])
print('  the note: ' .. note[3])
W.Run(2)
Is('the robe is in the trade window', ty.trade and ty.trade.slots[1] and ty.bags[ty.trade.slots[1]].guid == robe.guid)
Is('told to press Trade', Said(ty, 'Press Trade to hand it to Mira'))
Is('the story went along', #Sent(ty, 'addon') == 1)
W.EndTrade(ty, true, true)           -- (and the item's id changes on the way, to be on the safe side)
Is('the gift is counted', #ty.env.HandMeDownForeverDB.given == 1 and Said(ty, 'the first thing you have handed on'))
Is('a thank-you shows', ty.env.HandMeDownForeverPrompt.shown and Title(ty):find('Mira has your'))
W.Run(8)
Is('and goes', not ty.env.HandMeDownForeverPrompt.shown)
local hers = mira.env.HandMeDownForeverCharDB.items[robe.guid]
Is('Mira has the robe with its story', hers and hers.chain and #hers.chain == 1 and hers.chain[1].by == 'Tobin' and hers.how == 'gift')
mira.env.GameTooltip.lines = nil
mira.tooltipCalls[1](mira.env.GameTooltip, { guid = robe.guid })
Is('the story is on its tooltip', mira.env.GameTooltip.lines and table.concat(mira.env.GameTooltip.lines, ' '):find('Tobin: "Found in Wailing Caverns', 1, true))
Is('a secret tooltip id does no harm', pcall(mira.tooltipCalls[1], mira.env.GameTooltip, { guid = W.SECRET }))
Is('she is not offered anything again', (function() W.Gets(ty, T(L.robe), 'LOOT_OPENED', 'LOOT_CLOSED') W.Run(700) return not Up(ty) end)())

-- Mira wears it... then a logout, with the item's id changed by the game between sessions
W.Logout(mira)
for _, t in pairs(mira.bags) do if t.id == 1 then t.guid = 'Item-9-9-9' end end
W.Login(mira)
local moved = mira.env.HandMeDownForeverCharDB.items['Item-9-9-9']
Is('a story survives a changed id', moved and moved.chain and moved.chain[1].by == 'Tobin')

-- Mira hands it on to a third player, with her own words, seen by mouse only
local ann = W.Person({ first = 'Ann', surname = 'Reed', class = 'PRIEST', level = 17, worn = { [5] = T(L.rags), [16] = T(L.staff) } })
W.Login(ann)
mira.ns.Set('mine', false)
W.Slash(mira, '')
Is('the list opens', mira.env.HandMeDownForeverWindow.shown and not Problems(mira), Problems(mira))
W.Run(1)
for _, f in ipairs(mira.frames) do if f.item and f.item.guid == 'Item-9-9-9' and f.scripts.OnClick then f.scripts.OnClick(f) end end
local win = mira.env.HandMeDownForeverWindow
win.words:SetText('It saw me|cff through; my first dragon')
win.save.scripts.OnClick(win.save)
Is('own words are kept, cleaned', moved.words == 'It saw me cff through my first dragon', moved.words)
win:Hide()
W.See(mira, 'mouseover', ann) W.Run(1.3)
mira.units.mouseover = ann W.Run(2)
Is('pointing at Ann is enough', Up(mira))
mira.units.mouseover = nil W.Run(3)
Is('the prompt stays when the mouse leaves', Up(mira) and mira.env.HandMeDownForeverOffer.attr.type == 'macro')
Is('pressed', W.Press(mira)) W.Run(2)
W.EndTrade(mira, true, false)
Is('a word about being third', Sent(mira, 'whisper')[1] and Sent(mira, 'whisper')[1][3]:find('third owner', 1, true), Sent(mira, 'whisper')[1] and Sent(mira, 'whisper')[1][3])
Is('nobody else\'s words in the whisper', not Sent(mira, 'whisper')[1][3]:find('Wailing', 1, true))
local anns = ann.env.HandMeDownForeverCharDB.items['Item-9-9-9']
Is('Ann has both lines, in order', anns and #anns.chain == 2 and anns.chain[1].by == 'Tobin' and anns.chain[2].by == 'Mira', anns and #(anns.chain or {}))

-- What a stranger may not do ---------------------------------------------------------------------
local before = #ann.chat
W.Fire(ann, 'CHAT_MSG_ADDON', 'HMDForever', '1;1;1;1;Bad;words', 'WHISPER', 'Zug Zug')
W.Fire(ann, 'CHAT_MSG_ADDON', 'HMDForever', W.SECRET, 'WHISPER', 'Zug Zug')
W.Fire(ann, 'CHAT_MSG_ADDON', 'HMDForever', '1;1;9;9;Bad;words', 'WHISPER', 'Mira Oakheart')
W.Run(2)
Is('a story from nowhere is ignored', #ann.chat == before and #anns.chain == 2)

-- When things go wrong ---------------------------------------------------------------------------
W.Slash(ty, 'again')
W.See(ty, 'nameplate3', nil) W.Run(5)
mira.worn[5] = T(L.rags)
mira.busy = true
W.See(ty, 'nameplate3', mira) ty.units.target = nil W.Run(6)
Is('a second prompt, for the second robe', Up(ty))
W.Press(ty) W.Run(14)
Is('a busy person: said, and the item is still yours', Said(ty, 'no trade opened with Mira') and #ty.env.HandMeDownForeverDB.given == 1)
mira.busy = nil
W.Slash(ty, 'again') W.Run(6)
ty.forbid.pickup = true
W.Press(ty) W.Run(2)
Is('the game refuses to lift the item: said so', Said(ty, 'the game does not let an addon do this: PickupContainerItem()') and Said(ty, 'in the trade window yourself'))
W.EndTrade(ty, false)
Is('a closed trade leaves it yours', Said(ty, 'is still yours.') and #ty.env.HandMeDownForeverDB.given == 1)
ty.forbid.pickup = nil
W.Slash(ty, 'again') W.Run(6)
Is('prompt again', Up(ty))
W.Fire(ty, 'PLAYER_REGEN_DISABLED') ty.combat = true
Is('gone before a fight', not Up(ty) and not ty.env.HandMeDownForeverPrompt.shown)
W.Run(700)
Is('quiet in a fight', not Up(ty) and not Problems(ty), Problems(ty))
ty.combat = false W.Fire(ty, 'PLAYER_REGEN_ENABLED')
for what, set in pairs({ instance = 'instance', taxi = 'taxi', dead = 'dead', afk = 'afk' }) do
	ty[set] = true W.Slash(ty, 'again') local n = ty.inspects W.Run(130)
	Is('nobody is looked at while ' .. what, ty.inspects == n)
	ty[set] = nil
end
W.Run(5) if Up(ty) then ty.ns.PromptHide() end

-- the other person changes under the prompt
ty.units.target = nil
W.Slash(ty, 'again') W.Run(5)
Is('prompt for the wrong-person check', Up(ty))
ty.units.nameplate3 = brok
local sent = #ty.sent
W.Press(ty)
Is('a press never reaches someone else', #ty.sent == sent)
ty.units.nameplate3 = mira
ty.ns.PromptHide()

-- settings
ty.ns.Set('note', false) ty.ns.Set('wave', false) ty.ns.Set('story', false)
W.Slash(ty, 'again') W.Run(5)
sent = #ty.sent
W.Press(ty) W.Run(2)
Is('everything switched off: only the trade', #ty.sent == sent + 1 and ty.sent[#ty.sent][1] == 'trade')
W.EndTrade(ty, false)
ty.ns.Set('note', true) ty.ns.Set('wave', true)
W.Slash(ty, 'again') W.Run(5)
Is('prompt to keep', Up(ty))
ty.env.HandMeDownForeverPrompt.keep.scripts.OnClick()
W.Slash(ty, 'again') W.Run(700)
Is('a kept item is never offered', not Up(ty) and not OfferedKind(ty, 1))
W.Slash(ty, 'off') local n = ty.inspects ty.env.HandMeDownForeverDB.kept = {} W.Slash(ty, 'again') W.Run(200)
Is('off is off', ty.inspects == n) W.Slash(ty, 'on')

-- /hmd look, and a server that does not answer
W.Run(10) if Up(ty) then ty.ns.PromptHide() end W.See(ty, 'nameplate3', nil) W.See(ty, 'nameplate2', nil)
ty.units.target = brok W.Slash(ty, 'look') W.Run(3)
Is('look answers when nothing suits', Said(ty, 'nothing in your bags would suit Brok'))
ty.deaf = true W.Run(70) W.Slash(ty, 'look') W.Run(8)
Is('a silent server is said', Said(ty, 'the game did not answer')) ty.deaf = nil
ty.units.target = mira mira.hidden = true W.Slash(ty, 'look') W.Run(3)
Is('a hidden player is left alone', not Problems(ty), Problems(ty)) mira.hidden = nil

-- wearing something that does not bind, and the levels it was worn
local boots for s, t in pairs(ty.bags) do if t.guid and t.id == 9 then boots = s end end
W.Equip(ty, boots, 8)
local wornboots = ty.worn[8]
ty.level = 22 W.Fire(ty, 'PLAYER_LEVEL_UP', 22)
ty.bags[9] = ty.worn[8] ty.worn[8] = nil
W.Fire(ty, 'PLAYER_EQUIPMENT_CHANGED', 8, true) W.Fire(ty, 'BAG_UPDATE_DELAYED') W.Run(2)
items = ty.env.HandMeDownForeverCharDB.items
Is('worn gear tells its levels', ty.ns.OwnLine(items[wornboots.guid]) == 'Worn from level 19 to 22, it served me well.', ty.ns.OwnLine(items[wornboots.guid]))
local bound = W.Gets(ty, T(L.robe, { bound = true }), 'LOOT_OPENED', 'LOOT_CLOSED')
Is('a piece that bound is never offered', not Offered(ty, bound.guid))
local only = W.Gets(ty, T(L.mail), 'LOOT_OPENED', 'LOOT_CLOSED')
local function Listed(g) for _, i in ipairs(ty.ns.Bag()) do if i.guid == g then return i end end end
Is('a piece for one class is known as such', Listed(only.guid).classes == 'Warrior' and not ty.ns.Match.Could(Listed(only.guid), { class = 'PALADIN', level = 20, names = { 'Paladin' } }))
ty.ns.Set('mine', false)
Is('worn boots are to offer', Offered(ty, wornboots.guid))
ty.ns.Set('worn', false) Is('unless worn gear is off', not Offered(ty, wornboots.guid)) ty.ns.Set('worn', true)
local fine = W.Gets(ty, T(L.blue), 'LOOT_OPENED', 'LOOT_CLOSED')
Is('blue gear only when asked', not Offered(ty, fine.guid)) ty.ns.Set('blues', true) Is('and then it is', Offered(ty, fine.guid))

-- the /hmd window's own offer
ty.units.target = mira mira.near = 5
W.Slash(ty, '') W.Run(1)
win = ty.env.HandMeDownForeverWindow
for _, f in ipairs(ty.frames) do if f.item and f.item.guid == wornboots.guid and f.scripts.OnClick then f.scripts.OnClick(f) end end
ty.pressing = true win.offer.scripts.OnClick(win.offer) ty.pressing = false
W.Run(2) Is('offered from the list', ty.trade and ty.trade.slots[1] and ty.bags[ty.trade.slots[1]].guid == wornboots.guid)
W.EndTrade(ty, true, false)
Is('handed over from the list', #ty.env.HandMeDownForeverDB.given == 2)

-- a client whose name function gives the first name only
mira.names = 'given' mira.units.target = ann
local f, whole = mira.env.UnitName('target'), nil
local first, all = mira.ns.Names('target')
Is('a whole name by the other way', first == 'Ann' and all == 'Ann Reed', all)

-- every command, and the longest note there can be
Is('the options page has every setting', #ty.env.Settings.made == #ty.ns.settings, #ty.env.Settings.made)
ty.env.Settings.made[1].set(false) Is('an option switches it off', ty.ns.Get('enabled') == false) ty.env.Settings.made[1].set(true)
for _, c in ipairs({ 'given', 'check', 'test', 'reset', 'options', 'help', 'note', 'note' }) do W.Slash(ty, c) W.Run(0.5) end
local long = ty.ns.Bag()[1]
long.rec.words = ('é'):rep(200)
Is('a long note still fits', #ty.ns.Note(long) <= 255, #ty.ns.Note(long))
long.rec.words = nil
long.rec.chain = {} for i = 1, 5 do long.rec.chain[i] = { by = 'P' .. i, text = 't' } end
local chain = ty.ns.Chain(long.rec)
Is('five lines at most, the first owner kept', #chain == 5 and chain[1].by == 'P1' and chain[5].by == 'Tobin')
W.Logout(ty) W.Login(ty)
for _, p in ipairs(W.people) do Is('no problems for ' .. p.first, not Problems(p), Problems(p)) end

print(('%d passed, %d failed'):format(passed, failed))
local names = {}
for _, p in ipairs(W.people) do for k in pairs(p.missing) do names[k] = true end end
local list = {} for k in pairs(names) do list[#list + 1] = tostring(k) end table.sort(list)
print('asked of the game but not in the stand-in: ' .. table.concat(list, ', '))
os.exit(failed == 0 and 0 or 1)
