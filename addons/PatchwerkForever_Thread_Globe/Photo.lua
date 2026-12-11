-- Globe (Thread): showing it off.
--
--   photo mode   Take A Photo (Tools menu, or its key): the globe fills the screen, its buttons, numbers and
--                coordinates are put away, a whole globe eases to a good angle, a signature is written in
--                the corner (your name with Sign Photos With Your Name, your level, the date and how much of
--                the world you have discovered), and the screenshot is taken; then all is as it was. Not in
--                a fight.
-- (The table the globe sits on, and the things on it, are Table.lua's; a photo keeps the table and puts
-- the things away.)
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

-- For the checks outside the game.
-- Whether photo mode is on.
function ns.PhotoOn() return photo ~= nil end

function ns.PhotoState()
	return { photo = photo ~= nil, taken = photo and photo.taken ~= nil or false, signature = signature and signature:IsShown() and signature:GetText() or nil }
end
