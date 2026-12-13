-- Globe (Thread): a zone's quests.
--
-- With Routes (Thread) and QuestieDB installed, a Shift-click on a zone of the globe opens Routes'
-- window of that zone's quests, as a Shift-click on a continent's world map does. The zone is the
-- one outlined under the pointer. Without either, a Shift-click is a click as before.
--
-- Routes' Zone Quests key, pressed while the globe is open, asks here for the zone pointed at (by
-- key or gamepad, the one at the middle of the picture), so a gamepad reaches it too.
local ADDON, ns = ...
if not (ns.linked and ns.G) then return end
local G = ns.G

-- The world map's number of the zone outlined on the globe, or nil (none, or no QuestieDB to say).
local function Pointed()
	local hover = G.Hover()
	local area = hover and hover.zone and hover.zone.id
	local db = ns.Base.QuestDB
	if not (area and db and db.Ready and db:Ready() and db.MapOfArea) then return nil end
	return db.MapOfArea(area)
end

-- For Routes: the zone pointed at while the globe is open, else nil.
function PatchwerkForever_Thread_Globe_Zone()
	local window = ns.GlobeWindow()
	if not (window and window:IsShown()) then return nil end
	return Pointed()
end

ns.GlobeOn('press', function(button, x, y, byKey)
	if byKey or button ~= 'LeftButton' or not (IsShiftKeyDown and IsShiftKeyDown()) then return false end
	local open = rawget(_G, 'PatchwerkForever_Thread_Routes_ZoneOpen')
	local map = open and Pointed()
	if not map then return false end
	return ns.Try('the zone quests', open, map) and true or false
end)
