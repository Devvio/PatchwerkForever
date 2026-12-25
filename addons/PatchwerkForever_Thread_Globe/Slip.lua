-- Globe (Thread): the slip: the way from a quest on the globe to its page in the quest log, and back.
--
--     The Slip        at the picture's foot, while a quest is picked out on the globe:
--                     Back To Its Page: Raptor Thieves      (Show On Globe brought you here)
--                     Open Its Page: Raptor Thieves         (you clicked its mark, or Next Quest)
--
-- A click on it opens the book at that page. Come from the book, Step Out (a right-click, its key or button) does
-- the same, and the globe turns back to where it was before. It goes once the quest is out of view.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks and ns.QuestDetails) then return end
local G = ns.G

local slip                            -- the button
local at                              -- what it is for: { id, name, p, back = { p, r } (the view before), there (it has been in view) }

local function Put(what)
	at = what
	if not at and slip then slip:Hide() end
	G.Changed()
end

-- To the page; the globe goes back to where it was, if the book brought you.
local function Open()
	local was = at
	Put(nil)
	if not was then return end
	if was.back then G.GlideTo(was.back.p, was.back.r) end
	ns.QuestDetails(was.id)
end

-- A quest is picked out on the globe: its number, name and place on the sphere; view: the globe's before (from
-- the book). With no number the slip goes.
-- One from the book stays while its own quest is chosen, or none is.
function ns.QuestSlip(id, name, p, view)
	if at and at.back and not view and (not id or id == at.id) then return end
	Put(id and p and { id = id, name = name or 'Quest', p = p, back = view } or nil)
end

-- The view of the globe now, to be gone back to.
function ns.ViewNow()
	local mid = G.Basis()
	return { p = { mid[1], mid[2], mid[3] }, r = G.look.r }
end

local function Slip()
	if slip then return slip end
	local _, view = G.Frames()
	slip = CreateFrame('Button', nil, view, 'UIPanelButtonTemplate')
	slip:SetFrameLevel(view:GetFrameLevel() + 10)
	slip:SetSize(120, 24)               -- (its plate's ends are laid by its height)
	slip:SetPoint('BOTTOM', view, 'BOTTOM', 0, 34)
	slip:SetScript('OnClick', function() ns.Try('the quest log', Open) end)
	slip:SetScript('OnEnter', function(self)
		if not at then return end
		ns.Tip(self, 'ANCHOR_TOP', { name = at.name, what = 'Quest', does = { at.back and 'back to its page' or 'read its page' },
			lines = at.back and 'Step Out goes back as well.' or nil })
	end)
	slip:SetScript('OnLeave', ns.TipOff)
	ns.GlobeFit(slip, 'tab')
	return slip
end

ns.GlobeOn('paint', function()
	if not at then return end
	if ns.GlobeCovered and ns.GlobeCovered() or ns.FlatOn and ns.FlatOn() or ns.PhotoOn and ns.PhotoOn() then
		if slip then slip:Hide() end
		return
	end
	if ns.InPicture(at.p) then at.there = true elseif at.there and not G.Gliding() then return Put(nil) end
	local b = Slip()
	local key = at.back and ns.Using() ~= 'mouse' and ns.GlobeKeyName('BACK') or nil
	local scale = ns.TextScale()
	if b.at ~= at or b.key ~= key or b.scale ~= scale then
		b.at, b.key, b.scale = at, key, scale
		b.words = (at.back and 'Back To Its Page: ' or 'Open Its Page: ') .. at.name .. (key and ('  (' .. key .. ')') or '')
		b:SetText(b.words)
		b:SetSize(ns.ButtonWide(b, 120, 28), 24)
	end
	b:Show()
end)

-- Step Out goes back to the page the book was left at.
ns.GlobeOn('back', function()
	if not ns.SlipBack() then return false end
	Open()
	return true
end)
ns.GlobeOn('hide', function() Put(nil) end)

-- Whether Step Out goes back to the page now.
function ns.SlipBack() return at and at.back and slip and slip:IsShown() or false end

-- For the checks outside the game.
function ns.SlipState()
	return at and { id = at.id, back = at.back ~= nil, shown = slip and slip:IsShown() or false, frame = slip, words = slip and slip.words } or nil
end
