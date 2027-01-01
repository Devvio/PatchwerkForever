-- Globe (Thread): Escape, and the mouse's back button.
--
-- Escape closes one thing: what was opened over the globe last, and the globe itself when nothing is. It leaves the
-- view and the panels that are always there (How To Use The Globe, Night Lights ...) alone. The mouse's back button
-- (the fourth) over the globe's window closes the same, and where nothing is open it steps out, as a right-click does.
--
-- How: the game's Escape hides every frame named in UISpecialFrames, all at once. The globe's window is not in it; a
-- frame with nothing in it is, shown while the globe is. Hidden by the game, it closes one thing, and is shown again
-- at the next frame if the globe is still there.
local ADDON, ns = ...
if not (ns.linked and ns.G) then return end

-- All that can be open over the globe, in one list: for Escape, for Back, and for the words that say what Back does.
--   is      whether it is open (a function that makes nothing)
--   close   closes it, whole
--   back    what a step back does with it, where that is less than closing it; false: Back leaves it alone
--   says    what Back does, in words
-- Back goes by the order here, Escape by what was opened last (`at`; of two at the same moment, the first here).
local things = {
	-- (the book asks whether to abandon a quest: to go back is to keep it)
	{ is = ns.AbandonAsked, close = ns.QuestKeep, says = 'Keep it' },
	{ is = ns.GlobeCovered, close = ns.QuestLogClose, back = ns.QuestLogBack, says = ns.QuestBackSays },
	{ is = ns.FindShown, close = function() ns.FindBox():Hide() end,
		back = function() if ns.LettersOn() then ns.LettersStep('back') else ns.FindBox():Hide() end end,
		says = function() return ns.LettersOn() and select(2, ns.LettersSay()) or 'Close' end },
	{ is = ns.NextPressWaits, close = function() ns.GlobeNextPress(nil) end, says = 'Never mind' },
	{ is = ns.PlacesWindowShown, close = ns.PlacesWindowClose, says = 'Close' },
	{ is = ns.LedgerShown, close = ns.LedgerClose, says = 'Close' },
	-- (a list of the globe's own, a menu for who has no mouse: its first list, or away with it)
	{ is = ns.ListOn, close = function() ns.ListStep('back') end, says = ns.ListBack },
	{ is = ns.CardShown, close = ns.CardClose, says = 'Close' },
	{ is = function() return ns.HereLine() ~= nil and ns.HereBack(true) end, close = false, back = ns.HereBack, says = 'Go back' },
	{ is = function() return ns.HereLine() ~= nil and not ns.ListOn() end, close = ns.HereLetGo, says = 'Leave the list' },
	{ is = ns.SlipBack, close = false, back = ns.SlipOpen, says = 'Back to its page' },
	-- (these are left by Back: it is for the globe under them)
	{ is = function() return ns.HereShowing() and not ns.ListOn() end, close = function() ns.HereShow(nil) end, back = false },
	{ is = ns.MeasureOn, close = ns.MeasureClear, back = false },
}
local count = 0                       -- frames
local catch                           -- the frame the game hides

-- Closes what was opened last; true where there was something.
function ns.GlobeCloseLast()
	local last
	for _, one in ipairs(things) do
		if one.close and one.is() and (not last or (one.at or count + 1) > (last.at or count + 1)) then last = one end
	end
	if not last then return false end
	last.close()
	return true
end

local function First()
	for _, one in ipairs(things) do
		if one.back ~= false and one.is() then return one end
	end
end
-- One step back with what is open over the globe; true where there was something.
function ns.GlobeBackOver()
	local one = First()
	if not one then return false end
	local back = one.back or one.close
	back()
	return true
end
-- What going back does now, in words; nil where there is nothing to go back from.
function ns.BackSays(pad)
	local one = First()
	if one then return type(one.says) == 'function' and one.says() or one.says end
	if ns.FlatOn and ns.FlatOn() then return ns.FlatNow().part and 'The whole dungeon' or 'Back to the globe' end
	if ns.G.Whole() then return pad and 'Close the globe' or nil end
	return 'Step out'
end

local function Hidden(self)
	-- (still meant to be shown: what it lies in was hidden, with the whole of the game's interface)
	if self:IsShown() or self.ours then return end
	ns.TipOff()
	if not ns.Try('the globe', ns.GlobeCloseLast) then ns.Toggle(false, true) end
end

ns.GlobeOn('frame', function()
	count = count + 1
	for _, one in ipairs(things) do
		if not one.is() then
			one.at = nil
		elseif not one.at then
			one.at = count
		end
	end
	if not catch then
		catch = CreateFrame('Frame', 'PatchwerkForeverGlobeEscape', UIParent)
		catch:SetSize(1, 1)
		catch:SetPoint('CENTER', UIParent, 'CENTER', 0, 0)
		catch:Hide()
		catch:SetScript('OnHide', Hidden)
		tinsert(UISpecialFrames, 'PatchwerkForeverGlobeEscape')
	end
	local closing = ns.Closing and ns.Closing() and true or false
	if catch:IsShown() == closing then
		catch.ours = closing
		catch:SetShown(not closing)
	end
end)
ns.GlobeOn('hide', function()
	if not catch then return end
	catch.ours = true
	catch:Hide()
end)

ns.On('GLOBAL_MOUSE_DOWN', function(button)
	if button ~= 'Button4' then return end
	if not (ns.GlobeShown() and ns.GlobeWindow():IsMouseOver()) then return end
	ns.TipOff()
	ns.GlobeByMouse()
	-- (in the quest log one page back, as a browser does)
	if ns.GlobeCovered() and ns.GlobeBackOver() then return end
	if not ns.GlobeCloseLast() then ns.GlobeBack() end
end)
