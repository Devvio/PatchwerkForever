-- Globe (Thread): how rested you are and where to rest; and what a town's people think of you.
--
--     Where To Rest
--     Rested for 60% of a level
--     Innkeeper Boorand Plainswind                       90 yards west
--
-- Where To Rest is found by name in Find A Place. A town's page (TownPage.lua) says your standing with its people.
local _, ns = ...
if not (ns.linked and ns.HereShow and ns.ServicesThat and ns.FindPage) then return end
local G = ns.G
local Ask, NumberOf = ns.Ask, ns.NumberOf
local GREY = ns.SOFT
local INNS = 5

---------------------------------------------------------------------------
-- Rest
---------------------------------------------------------------------------
-- How much of a level your rest doubles, in percent (0: none); nil where you gain no more levels, or the game does not say.
function ns.Rested()
	local whole = NumberOf(Ask(UnitXPMax, 'player'))
	local most = NumberOf(Ask(GetMaxPlayerLevel))
	if not whole or whole <= 0 or type(GetXPExhaustion) ~= 'function' or most and (ns.MyLevel() or 0) >= most then return nil end
	return math.floor((NumberOf(Ask(GetXPExhaustion)) or 0) / whole * 100 + 0.5)
end
local PAGE = { title = 'Where To Rest' }
function PAGE.Lines()
	local out = {}
	local function add(line) out[#out + 1] = line end
	local rested = ns.Rested()
	if rested then
		add({ icon = 'inn', text = rested > 0 and ('Rested for %d%% of a level'):format(rested) or 'Not rested', tip = { 'While you are rested, what you slay gives twice the experience.', 'It grows while you are in an inn or a city, or logged out there.' } })
	end
	if Ask(IsResting) then add({ icon = 'done', text = 'You are resting here' }) end
	local near, whole = ns.ServicesThat('inn', INNS)
	for i, one in ipairs(near) do
		if i == 1 then add({ head = true, text = 'Inns Near You' }) end
		local area, _, zone = ns.AreaAt(one.p)
		add({ icon = 'inn', key = one.id, text = (area or zone and G.ZoneName(zone) or one.name) .. GREY:format(', ' .. one.name), far = (ns.AwayFrom(one.p)), does = 'show it on the globe', click = function() ns.GoToPlace(one, true) end })
	end
	if not whole then add({ text = GREY:format('Looking for inns ...') }) end
	return out
end
ns.FindPage('Where To Rest', 'inn rested sleep xp bonus', function() return ns.WorkersKnown() and '' end, function() ns.HereShow(PAGE, ns.Using() ~= 'mouse' or nil) end)
local function Stale() if ns.HereShowing() == PAGE then ns.HereStale() end end
ns.WorkersFor(function() return ns.HereShowing() == PAGE end, Stale)
for _, event in ipairs({ 'PLAYER_UPDATE_RESTING', 'UPDATE_EXHAUSTION' }) do ns.Marks.On(event, Stale) end
