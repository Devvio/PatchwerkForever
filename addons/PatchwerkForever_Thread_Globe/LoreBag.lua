-- Globe (Thread): an item looked up from your bags. Dropped on the globe or on Find A Place's line, or Shift-clicked while
-- that line is open (as one puts an item into the chat), its page opens: where more of it is had (LorePage.lua).
--
-- The item stays where it was: what hangs on the pointer is let go of, which puts it back in its bag. An item on the pointer
-- over the globe does nothing else, and without QuestieDB nothing at all.
local _, ns = ...
function ns.LoreDrop() end
if not (ns.linked and ns.G and ns.LoreOpen and ns.FindBox) then return end
local G = ns.G
local db = ns.Base.QuestDB

local function Open(id)
	local name = ns.LoreKnown() and db.Get('Item', id, 'name')
	if not name then
		ns.Say('QuestieDB does not know that item.')
		return false
	end
	if ns.FindShown() then ns.FindBox():Hide() end
	ns.LoreOpen('Item', { id }, name, nil, true)
	return true
end

-- The item on the pointer, if there is one: looked up, and put back.
function ns.LoreDrop()
	if not ns.LoreKnown() then return false end
	local ok, what, id = pcall(GetCursorInfo)
	if not (ok and ns.Plain(what) and what == 'item' and ns.NumberOf(id)) then return false end
	ClearCursor()
	return Open(id)
end

-- A link put where the chat would have it, while Find A Place has the keyboard. (The game's own line for that is asked first
-- and finds no chat open: nothing is taken from it.)
local function Link(link)
	if not (ns.FindShown() and ns.FindBox().edit:HasFocus()) then return end
	local id = ns.TextOf(link) and tonumber(link:match('item:(%d+)'))
	if id then Open(id) end
end
if hooksecurefunc then
	if ChatFrameUtil and ChatFrameUtil.InsertLink then hooksecurefunc(ChatFrameUtil, 'InsertLink', Link)
	elseif ChatEdit_InsertLink then hooksecurefunc('ChatEdit_InsertLink', Link) end
end

ns.GlobeOn('show', function()
	local _, view = G.Frames()
	if view.loreDrop then return end
	view.loreDrop = true
	view:SetScript('OnReceiveDrag', function() ns.LoreDrop() end)
end)
ns.GlobeOn('press', function(button) return button == 'LeftButton' and ns.LoreDrop() end)
