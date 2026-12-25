-- Globe (Thread): when a place of a battleground turns: how long until one that is being taken is held.
--
-- From the moment it was seen to be assaulted (whether the globe is open or not), it takes the time such a place takes
-- there: as the game says it, where it does; else as long as it took the last time you saw one through; else a minute in
-- Arathi Basin and five in Alterac Valley. One that was being taken when you came in has no time.
--
-- turns[the battleground's map] = { secs }
local _, ns = ...
if not (ns.linked and ns.FieldRead and ns.FieldMine) then return end
local G, Marks = ns.G, ns.Marks
local Plain = ns.Plain

local TAKES = { [1459] = 300, [1461] = 60 }
local LEAST, MOST = 20, 900           -- seconds between which one seen through is believed

local poi = rawget(_G, 'C_AreaPoiInfo') or {}
local seen = {}                       -- by place: { side, taking, at (when it was assaulted, where that was seen), told }
local of                              -- the battleground they are of

local function Watch()
	local ui = ns.FieldMine()
	if ui ~= of then seen, of = {}, ui end
	if not ui then return end
	local now = GetTime()
	for _, one in ipairs(ns.FieldRead(ui)) do
		local was = seen[one.id]
		if not was then
			seen[one.id] = { side = one.side, taking = one.taking }
		elseif was.side ~= one.side or was.taking ~= one.taking then
			if was.at and was.side == one.side and not one.taking then
				local took = now - was.at
				if took >= LEAST and took <= MOST then ns.KeptFor('turns', ui, true).secs = math.floor(took + 0.5) end
			end
			was.at = one.taking and now or nil
			was.side, was.taking = one.side, one.taking
		end
	end
end
Marks.On('AREA_POIS_UPDATED', Watch)
Marks.On('PLAYER_ENTERING_WORLD', Watch)

-- In how many seconds a place of the battleground you are in is held by who takes it; nil where that is not known.
function ns.TurnsIn(one)
	if not one.taking then return nil end
	local ok, left = pcall(poi.GetAreaPOISecondsLeft or error, one.id)
	if ok and Plain(left) and type(left) == 'number' and left > 0 then return left end
	local is = seen[one.id]
	local kept = of and ns.KeptFor('turns', of)
	local takes = kept and kept.secs or TAKES[of or 0]
	left = is and is.at and takes and takes - (GetTime() - is.at)
	return left and left > 0 and left or nil
end
-- The same as a clock has it: '0:42'.
function ns.TurnsWords(one)
	local left = ns.TurnsIn(one)
	if not left then return nil end
	left = math.ceil(left)
	return ('%d:%02d'):format(math.floor(left / 60), left % 60)
end

-- While the map is up it counts down by itself, once a second.
local since = 0
ns.GlobeOn('frame', function(elapsed)
	since = since + (elapsed or 0)
	if since < 1 then return end
	since = 0
	if not ns.FieldUp() then return end
	Watch()
	for _, is in pairs(seen) do
		if is.taking then
			Marks.Changed('held')
			return ns.HereStale()
		end
	end
end)
