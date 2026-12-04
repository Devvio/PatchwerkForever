-- Globe (Thread): showing it off.
--
--   photo mode   Take A Photo (Tools menu, or its key): the globe fills the screen, its buttons, numbers and
--                coordinates are put away, a whole globe eases to a good angle, a signature is written in
--                the corner (your name with Sign Photos With Your Name, your level, the date and how much of
--                the world you have discovered), and the screenshot is taken; then all is as it was. Not in
--                a fight.
--   the desk     in full screen (Desk In Full Screen), the globe stands on a wooden desk, with a pair of
--                dividers, a quill and inkpot and a letter on it while the whole globe is in view. The letter
--                shows or hides the quest log, the dividers start Measure, the quill opens the Explorer's
--                Ledger.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G = ns.G

local cos, sin, floor, min, max = math.cos, math.sin, math.floor, math.min, math.max
local FX = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Fx\\'
local SETTLE = 1.5                    -- seconds the globe is given to ease into place before the photo
local AFTER = 0.5                     -- and after it, before all is put back

local function On(key) return ns.Get(key) and true or false end

---------------------------------------------------------------------------
-- Photo mode
---------------------------------------------------------------------------
local photo                           -- { at, taken, was = { full, coords, stats }, hidden = { frames } }
local signature

local function Discovered()
	local found, total = 0, 0
	for map in pairs(G.continents) do
		local f, t = nil, nil
		if ns.ExploreCount then f, t = ns.ExploreCount(nil, map) end
		if t then found, total = found + f, total + t end
	end
	if total == 0 then return nil end
	return floor(found / total * 100 + 0.5)
end

local function Signed()
	local parts = {}
	if On('globePhotoName') then
		local ok, name = pcall(UnitName, 'player')
		if ok and type(name) == 'string' then parts[#parts + 1] = name end
	end
	local ok, level = pcall(UnitLevel, 'player')
	if ok and type(level) == 'number' and not (issecretvalue and issecretvalue(level)) then parts[#parts + 1] = ('level %d'):format(level) end
	local okD, day = pcall(rawget(_G, 'date') or function() end, '%d %B %Y')
	if okD and type(day) == 'string' then parts[#parts + 1] = day end
	local share = Discovered()
	if share then parts[#parts + 1] = ('%d%% of the world discovered'):format(share) end
	return table.concat(parts, ', ')
end

local function Chrome()
	local window, view = G.Frames()
	local out = {}
	for _, child in ipairs({ window:GetChildren() }) do
		if child ~= view and child:IsShown() then out[#out + 1] = child end
	end
	return out
end

local function Restore()
	if not photo then return end
	for _, f in ipairs(photo.hidden) do f:Show() end
	local _, title = G.Back()
	if title then title:Show() end
	if signature then signature:Hide() end
	ns.Set('globeCoords', photo.was.coords)
	ns.Set('globeStats', photo.was.stats)
	if not photo.was.full then ns.GlobeFull(false) end
	photo = nil
end

function ns.PhotoMode()
	if photo then return end
	if InCombatLockdown and InCombatLockdown() then
		ns.Print('A photo cannot be taken in a fight.')
		return
	end
	ns.Toggle(true)
	photo = { at = GetTime(), was = { full = G.Full(), coords = ns.Get('globeCoords'), stats = ns.Get('globeStats') } }
	ns.GlobeFull(true)
	ns.Set('globeCoords', false)
	ns.Set('globeStats', false)
	photo.hidden = Chrome()
	for _, f in ipairs(photo.hidden) do f:Hide() end
	local _, title = G.Back()
	if title then title:Hide() end
	-- (a whole globe tilted a little toward you, as a globe is photographed)
	local look = G.look
	if look.r <= G.Least() * 1.6 then
		G.GlideTo({ cos(0.32) * cos(look.lon), cos(0.32) * sin(look.lon), sin(0.32) }, G.Least())
	end
	local _, view = G.Frames()
	if not signature then
		signature = view:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
		ns.GlobeText(signature, 'Fonts\\MORPHEUS.TTF', 16, nil, 14)
		signature:SetTextColor(1, 0.9, 0.7)
		signature:SetPoint('BOTTOMRIGHT', view, 'BOTTOMRIGHT', -16, 14)
	end
	signature:SetText(Signed())
	signature:Show()
end

ns.GlobeOn('frame', function()
	if not photo then return end
	local now = GetTime()
	if not photo.taken and now - photo.at >= SETTLE then
		photo.taken = now
		local shot = rawget(_G, 'Screenshot')
		if type(shot) == 'function' then pcall(shot) end
	elseif photo.taken and now - photo.taken >= AFTER then
		Restore()
	end
end)
ns.GlobeOn('hide', Restore)

ns.GlobeOn('tools', function(root)
	root:CreateButton('Take A Photo', function() ns.PhotoMode() end)
end)

---------------------------------------------------------------------------
-- The desk
---------------------------------------------------------------------------
local props                           -- the things on the desk: buttons
local desked = false

local function Prop(name, size, click, words)
	local _, view = G.Frames()
	local b = CreateFrame('Button', nil, view)
	b:SetSize(size, size)
	b:SetFrameLevel(view:GetFrameLevel() + 4)
	local t = b:CreateTexture(nil, 'ARTWORK')
	t:SetAllPoints(b)
	t:SetTexture(FX .. name)
	local lit = b:CreateTexture(nil, 'HIGHLIGHT')
	lit:SetAllPoints(b)
	lit:SetTexture(FX .. name)
	if lit.SetBlendMode then lit:SetBlendMode('ADD') end
	lit:SetAlpha(0.35)
	b:SetScript('OnClick', function() ns.Try('the globe', click) end)
	b:SetScript('OnEnter', function(self)
		local tip = rawget(_G, 'GameTooltip')
		if type(tip) ~= 'table' then return end
		tip:SetOwner(self, 'ANCHOR_TOP')
		tip:SetText(words, 1, 0.82, 0)
		tip:Show()
	end)
	b:SetScript('OnLeave', function()
		local tip = rawget(_G, 'GameTooltip')
		if type(tip) == 'table' then tip:Hide() end
	end)
	b:Hide()
	return b
end

local function Props()
	if props then return props end
	local _, view = G.Frames()
	props = {
		letter = Prop('letter', 96, function() ns.Set('globeQuestLog', not ns.Get('globeQuestLog')) end, 'Quest Log'),
		dividers = Prop('dividers', 96, function()
			if ns.MeasureArmed then
				ns.Print('Drag on the globe from one place to another to measure the way between them.')
				ns.MeasureArm()
			end
		end, 'Measure'),
		quill = Prop('quill', 110, function() if ns.ShowLedger then ns.ShowLedger() end end, "Explorer's Ledger"),
	}
	props.letter:SetPoint('BOTTOMLEFT', view, 'BOTTOMLEFT', 40, 50)
	props.dividers:SetPoint('BOTTOMRIGHT', view, 'BOTTOMRIGHT', -40, 50)
	props.quill:SetPoint('TOPRIGHT', view, 'TOPRIGHT', -40, -90)
	return props
end

local function Desk()
	local back = G.Back()
	if not back then return end
	local on = On('globeDesk') and G.Full() and not (ns.FlatOn and ns.FlatOn())
	if on ~= desked then
		desked = on
		if on then
			back:SetTexture(FX .. 'wood', 'REPEAT', 'REPEAT')
			back:SetVertexColor(1, 1, 1, 1)
		else
			back:SetColorTexture(0.02, 0.02, 0.04, 0.92)
		end
	end
	if on then
		local window = G.Frames()
		back:SetTexCoord(0, max(1, window:GetWidth() / 512), 0, max(1, window:GetHeight() / 512))
	end
	-- (the things on the desk, while the whole globe is in view and nothing is being photographed)
	local things = on and not photo and G.look.r <= G.Least() * 1.3
	if things or props then
		for _, b in pairs(Props()) do b:SetShown(things and true or false) end
	end
end

ns.GlobeOn('place', Desk)
ns.GlobeOn('show', Desk)
ns.GlobeOn('paint', Desk)

-- For the checks outside the game.
-- Whether photo mode is on.
function ns.PhotoOn() return photo ~= nil end

function ns.PhotoState()
	local shown = {}
	for name, b in pairs(props or {}) do shown[name] = b:IsShown() end
	return { photo = photo ~= nil, taken = photo and photo.taken ~= nil or false, signature = signature and signature:IsShown() and signature:GetText() or nil,
		desk = desked, props = shown }
end
