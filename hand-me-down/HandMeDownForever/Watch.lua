-- Hand-me-down: looking at the players near you.
--
-- An addon is told of a player only through a name plate, your target, what the mouse is on, or your
-- party; so passers-by are noticed while friendly name plates are shown, and anyone you target or point
-- at is noticed without them. What someone wears has to be asked of the server (an inspect), which takes
-- a moment and may be turned down if asked too often. So: one person at a time, never twice in a short
-- while, and only when something in your bags could suit their class and level at all.
--
-- It looks at nobody in a fight, in a dungeon or battleground, on a flight, or while you are busy with a
-- shop, the mail, a trade or someone's inspect window.
local ADDON, ns = ...
local Plain, Yes, M = ns.Plain, ns.Yes, ns.Match

local TICK = 1
local PAUSE = 2.5             -- seconds between two inspects
local ANSWER = 5              -- seconds to wait for the server's answer
local AGAIN = 600             -- seconds before the same person is looked at again
local MET = 24 * 3600         -- seconds before someone you offered something to is offered anything again
local SHOWN = 1800            -- seconds before someone whose prompt you let pass is shown again
local NEAR = 4                -- CheckInteractDistance: 28 yards

ns.counts = { asked = 0, read = 0, silent = 0 }

local plates = {}             -- [unit] = true, the name plates on screen
local looked, shown = {}, {}  -- [GUID] = when
local asked                   -- the inspect being waited for: { guid =, unit =, at =, who =, loud = }
local last, prompted = -100, -1000

ns.On('NAME_PLATE_UNIT_ADDED', function(unit) if Plain(unit) then plates[unit] = true end end)
ns.On('NAME_PLATE_UNIT_REMOVED', function(unit) if Plain(unit) then plates[unit] = nil end end)

-- Are the name plates of friendly players shown? nil when that cannot be read.
function ns.PlatesOn()
	local get = C_CVar and C_CVar.GetCVar or GetCVar
	if not get then return nil end
	for _, name in ipairs({ 'nameplateShowFriendlyPlayers', 'nameplateShowFriends' }) do
		local ok, value = pcall(get, name)
		if ok and Plain(value) then return tostring(value) == '1' end
	end
	return nil
end

-- Why nobody is being looked at just now, or nil.
function ns.Quiet()
	if not ns.Get('enabled') then return 'it is switched off' end
	if InCombatLockdown() then return 'you are in a fight' end
	if Yes((IsInInstance())) then return 'you are in a dungeon or battleground' end
	if Yes(UnitIsDeadOrGhost('player')) then return 'you are dead' end
	if Yes(UnitOnTaxi('player')) then return 'you are on a flight' end
	if Yes(UnitIsAFK('player')) then return 'you are away' end
	if not ns.Get('cities') and Yes(IsResting()) then return 'you are resting' end
	if ns.Busy() then return 'you are busy with a window' end
	if InspectFrame and InspectFrame:IsShown() then return 'you are inspecting someone' end
	return nil
end

local function GUID(unit)
	local guid = UnitGUID(unit)
	return Plain(guid) and guid or nil
end

-- A way to name this player to the game, as long as they are about. Second: whether it stays theirs (a
-- name plate, your target or party) or only holds while the mouse is on them.
function ns.UnitOf(guid)
	if GUID('target') == guid then return 'target', true end
	for unit in pairs(plates) do
		if GUID(unit) == guid then return unit, true end
	end
	for i = 1, 4 do
		if GUID('party' .. i) == guid then return 'party' .. i, true end
	end
	if GUID('mouseover') == guid then return 'mouseover', false end
	return nil
end

-- Who someone is, or nil and why they are left alone.
local function Who(unit)
	if not Yes(UnitExists(unit)) then return nil, 'nobody is there' end
	if not Yes(UnitIsPlayer(unit)) then return nil, 'not a player' end
	if Yes(UnitIsUnit(unit, 'player')) then return nil, 'that is you' end
	local guid, _, class = GUID(unit), UnitClass(unit)
	local level, side, mine = UnitLevel(unit), UnitFactionGroup(unit), UnitFactionGroup('player')
	if not (guid and Plain(class) and Plain(level) and level > 0) then return nil, 'the game does not say who they are' end
	if not Plain(side) or side ~= mine then return nil, 'you cannot trade with the other faction' end
	if Yes(UnitIsDeadOrGhost(unit)) then return nil, 'they are dead' end
	if Yes(UnitAffectingCombat(unit)) then return nil, 'they are in a fight' end
	if Yes(UnitIsAFK(unit)) or Yes(UnitIsDND(unit)) then return nil, 'they do not want to be disturbed' end
	if C_FriendList and C_FriendList.IsIgnoredByGuid and Yes(C_FriendList.IsIgnoredByGuid(guid)) then return nil, 'you ignore them' end
	local first, whole = ns.Names(unit)
	if not first then return nil, 'the game does not say who they are' end
	return { guid = guid, class = class, level = level, names = ns.ClassNames(class), first = first, whole = whole }
end
ns.Who = Who

local function Near(unit, which)
	local ok, near = pcall(CheckInteractDistance, unit, which)
	return ok and Yes(near)
end
ns.Near = Near

-- Does anything to offer fit this person at all, before their gear is known?
local function Any(items, who)
	for _, item in ipairs(items) do
		if M.Could(item, who) then return true end
	end
	return false
end

local function Ask(unit, who, loud)
	asked = { guid = who.guid, unit = unit, at = GetTime(), who = who, loud = loud }
	last = GetTime()
	looked[who.guid] = last
	ns.counts.asked = ns.counts.asked + 1
	NotifyInspect(unit)
end

local function Done()
	asked = nil
	if ClearInspectPlayer and not (InspectFrame and InspectFrame:IsShown()) then ClearInspectPlayer() end
end

local function Judge(job, tries)
	if asked ~= job then return end
	if InCombatLockdown() then return Done() end
	local unit = ns.UnitOf(job.guid)
	if not unit then
		if job.loud then ns.Print(job.who.first .. ' is no longer there.') end
		return Done()
	end
	local items, slots = ns.Spare(), {}
	for _, item in ipairs(items) do
		for _, slot in ipairs(M.SLOTS[item.slot]) do slots[slot] = true end
	end
	-- the gear itself may still be on its way from the server; nothing at all worn is taken for that
	local worn, waiting, any = ns.Worn(unit, ns.ALL)
	if (waiting or any == 0) and tries < 6 then
		return ns.After(0.5, 'reading gear', function() Judge(job, tries + 1) end)
	end
	Done()
	if any == 0 then
		ns.counts.silent = ns.counts.silent + 1
		if job.loud then ns.Print(('the game did not say what %s is wearing. Try again in a moment.'):format(job.who.first)) end
		return
	end
	ns.counts.read = ns.counts.read + 1
	job.who.worn = worn
	local item, gain = M.Best(items, job.who, ns.Get('margin'))
	if not item then
		if job.loud then
			ns.Print(('nothing in your bags would suit %s (level %d, %d pieces of gear read, %d of yours to offer).')
				:format(job.who.first, job.who.level, any, #items))
		end
		return
	end
	shown[job.guid] = GetTime()
	if GUID('target') ~= job.guid then prompted = GetTime() end
	ns.PromptShow(job.who, item, gain)
end

ns.On('INSPECT_READY', function(guid)
	local job = asked
	if not (job and Plain(guid) and guid == job.guid) or job.ready then return end
	job.ready = true
	ns.After(0.1, 'reading gear', function() Judge(job, 1) end)
end)

local function MayAsk(unit, items, chosen)
	local who = Who(unit)
	if not who then return nil end
	local now, met = GetTime(), ns.DB().met[who.guid]
	if met and time() - met < MET then return nil end
	if looked[who.guid] and now - looked[who.guid] < (chosen and 60 or AGAIN) then return nil end
	if shown[who.guid] and now - shown[who.guid] < SHOWN then return nil end
	if not Any(items, who) or not Near(unit, NEAR) or not Yes(CanInspect(unit)) then return nil end
	return who
end

local function Tick()
	local now = GetTime()
	if asked then
		if now - asked.at > ANSWER and not asked.ready then
			ns.counts.silent = ns.counts.silent + 1
			if asked.loud then ns.Print('the game did not answer. Try again in a moment.') end
			Done()
		end
		return
	end
	if now - last < PAUSE or #ns.Bag() == 0 or ns.PromptUp() or ns.Trading() or ns.Quiet() then return end
	local items = ns.Spare()
	if #items == 0 then return end
	-- someone you chose yourself comes first, and does not wait for the time between prompts
	local who = MayAsk('target', items, true)
	if who then return Ask('target', who) end
	if now - prompted < ns.Get('gap') * 60 then return end
	who = MayAsk('mouseover', items)
	if who then return Ask('mouseover', who) end
	for unit in pairs(plates) do
		who = MayAsk(unit, items)
		if who then return Ask(unit, who) end
	end
end

C_Timer.NewTicker(TICK, function() ns.Try('looking for people', Tick) end)

-- /hmd look: your target, now, with an answer either way.
function ns.LookAtTarget()
	if InCombatLockdown() then ns.Print('not during a fight.') return end
	local who, why = Who('target')
	if not who then ns.Print(why == 'nobody is there' and 'target a player first.' or why .. '.') return end
	local items = ns.Spare()
	if #items == 0 then
		ns.Print(('you have nothing to offer: %d tradeable pieces of gear in your bags, all kept, of a kind you do not offer, or better than your own.'):format(#ns.Bag()))
		return
	end
	if not Near('target', NEAR) or not Yes(CanInspect('target')) then ns.Print(who.first .. ' is too far away.') return end
	if asked then ns.Print('still looking at someone; try again in a moment.') return end
	Ask('target', who, true)
end

function ns.Met(guid) ns.DB().met[guid] = time() end

function ns.Forget() looked, shown, prompted = {}, {}, -1000 end

ns.On('PLAYER_ENTERING_WORLD', function()
	asked = nil
	local met, now = ns.DB().met, time()
	for guid, at in pairs(met) do
		if now - at > MET then met[guid] = nil end
	end
end)
