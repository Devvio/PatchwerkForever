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

-- What can be open: { whether it is (by a function that makes nothing), how it is closed, when it was opened }. Of two
-- opened at once the first here is closed first.
local things = {
	{ function() return ns.FindShown() end, function() ns.FindBox():Hide() end },
	{ function() return ns.LedgerShown() end, function() ns.LedgerClose() end },
	{ function() return ns.HereShowing() or ns.HereLine() end, function() if ns.HereShowing() then ns.ListStep('back') else ns.HereLetGo() end end },
	{ function() return ns.CardShown() end, function() ns.CardClose() end },
	{ function() return ns.GlobeCovered() end, function() ns.QuestLogClose() end },
	{ function() return ns.NextPressWaits() end, function() ns.GlobeNextPress(nil) end },
	{ function() return ns.MeasureOn() end, function() ns.MeasureClear() end },
}
local count = 0
local catch                           -- the frame the game hides

-- Closes what was opened last; true where there was something.
function ns.GlobeCloseLast()
	local last
	for _, one in ipairs(things) do
		if one[1]() and (not last or (one[3] or count + 1) > (last[3] or count + 1)) then last = one end
	end
	if not last then return false end
	last[2]()
	return true
end

local function Hidden(self)
	-- (still meant to be shown: what it lies in was hidden, with the whole of the game's interface)
	if self:IsShown() or self.ours then return end
	ns.TipOff()
	if not ns.Try('the globe', ns.GlobeCloseLast) then ns.Toggle(false, true) end
end

ns.GlobeOn('frame', function()
	for _, one in ipairs(things) do
		if not one[1]() then
			one[3] = nil
		elseif not one[3] then
			count = count + 1
			one[3] = count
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
	local window = ns.GlobeWindow()
	if not (window and window:IsShown() and window:IsMouseOver()) then return end
	ns.TipOff()
	ns.GlobeByMouse()
	if not ns.GlobeCloseLast() then ns.GlobeBack() end
end)
