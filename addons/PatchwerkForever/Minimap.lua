local addonName, ns = ...;
local P = ns.P;
---------------------------------------------------------------
-- The minimap button
---------------------------------------------------------------
-- A round button on the edge of the minimap, with the family's
-- icon: a click opens the options, a drag moves it round the
-- minimap's edge, and where it was left is kept. Minimap Button
-- (on as it comes) shows or hides it.
--
-- It is the standard kind of minimap button, which addons that
-- gather minimap buttons know: a LibDataBroker launcher named
-- "Patchwerk Forever", shown by LibDBIcon. Those two libraries
-- are not in this addon: they come with many others, and are
-- taken through LibStub once every addon has loaded. With no
-- addon bringing them, the base makes a button of its own, the
-- minimap's own child, so a click on the minimap does not cover it.
--
-- Kept in PatchwerkForeverDB.minimapIcon (LibDBIcon's: hide,
-- minimapPos) or PatchwerkForeverDB.minimap = { angle = degrees }.

local ICON = 'Interface\\AddOns\\' .. addonName .. '\\Media\\icon';
local NAME = 'Patchwerk Forever';     -- the launcher's name, which button gatherers show
local ANGLE = 200;                    -- where it first sits: degrees round from the right, counter-clockwise

P:AddSetting({
	key     = 'baseMinimapButton';
	default = true;
	section = 'Patchwerk Forever';
	name = 'Minimap Button';
	desc = 'Show a button on the edge of the minimap that opens the options. Drag it to move it round the minimap.';
})

local button;

local function Kept()
	local kept = P:GetSaved('minimap') or { angle = ANGLE };      -- (before the saved data is in: where it first sits)
	if ( type(kept.angle) ~= 'number' ) then kept.angle = ANGLE end;
	return kept;
end

-- Put the button at its angle on the minimap's edge: round, or along the sides of a square minimap.
local function Place()
	local minimap = rawget(_G, 'Minimap');
	if not ( button and minimap ) then return end;
	local angle = math.rad(Kept().angle);
	local x, y = math.cos(angle), math.sin(angle);
	local w, h = (minimap:GetWidth() or 140) / 2 + 5, (minimap:GetHeight() or 140) / 2 + 5;
	local shape = GetMinimapShape and GetMinimapShape() or 'ROUND';
	if ( shape == 'SQUARE' ) then
		-- (out to the square's side: the larger of the two reaches it)
		local most = math.max(math.abs(x), math.abs(y));
		x, y = x / most, y / most;
	end
	button:ClearAllPoints()
	button:SetPoint('CENTER', minimap, 'CENTER', x * w, y * h)
end

-- While it is dragged, its angle follows the pointer round the minimap's middle.
local function Follow()
	local minimap = rawget(_G, 'Minimap');
	local mx, my = minimap:GetCenter();
	if not mx then return end;
	local cx, cy = GetCursorPosition();
	local scale = minimap:GetEffectiveScale();
	Kept().angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx)) % 360;
	Place()
end

local function Build()
	local minimap = rawget(_G, 'Minimap');
	if ( button or not minimap ) then return end;
	button = CreateFrame('Button', 'PatchwerkForeverMinimapButton', minimap);
	button:SetSize(31, 31)
	button:SetFrameStrata('MEDIUM')
	button:SetFrameLevel((minimap:GetFrameLevel() or 1) + 8)
	button:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
	button:RegisterForDrag('LeftButton')
	button:SetHighlightTexture('Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight')
	local back = button:CreateTexture(nil, 'BACKGROUND');
	back:SetSize(20, 20)
	back:SetTexture('Interface\\Minimap\\UI-Minimap-Background')
	back:SetPoint('TOPLEFT', button, 'TOPLEFT', 7, -5)
	local icon = button:CreateTexture(nil, 'ARTWORK');
	icon:SetSize(18, 18)
	icon:SetTexture(ICON)
	icon:SetPoint('TOPLEFT', button, 'TOPLEFT', 7, -6)
	button.icon = icon;
	local ring = button:CreateTexture(nil, 'OVERLAY');
	ring:SetSize(53, 53)
	ring:SetTexture('Interface\\Minimap\\MiniMap-TrackingBorder')
	ring:SetPoint('TOPLEFT', button, 'TOPLEFT', 0, 0)
	button:SetScript('OnClick', function() ns.OpenOptions() end)
	button:SetScript('OnDragStart', function(self)
		self:SetScript('OnUpdate', Follow)
		local tip = rawget(_G, 'GameTooltip');
		if type(tip) == 'table' then tip:Hide() end;
	end)
	button:SetScript('OnDragStop', function(self)
		self:SetScript('OnUpdate', nil)
		Place()
	end)
	button:SetScript('OnEnter', function(self)
		local tip = rawget(_G, 'GameTooltip');
		if type(tip) ~= 'table' then return end;
		tip:SetOwner(self, 'ANCHOR_LEFT')
		tip:SetText('Patchwerk Forever', 1, 0.82, 0)
		tip:AddLine('Click: open the options', 1, 1, 1)
		tip:AddLine('Drag: move it round the minimap', 1, 1, 1)
		tip:Show()
	end)
	button:SetScript('OnLeave', function()
		local tip = rawget(_G, 'GameTooltip');
		if type(tip) == 'table' then tip:Hide() end;
	end)
	Place()
end

-- The standard libraries, where another addon has brought them.
local broker, icons;                  -- LibDataBroker-1.1 and LibDBIcon-1.0, once found
local function Libraries()
	local stub = rawget(_G, 'LibStub');
	if not ( type(stub) == 'table' or type(stub) == 'function' ) then return nil end;
	local okB, ldb = pcall(stub, 'LibDataBroker-1.1', true);
	local okI, dbi = pcall(stub, 'LibDBIcon-1.0', true);
	if ( okB and okI and type(ldb) == 'table' and type(dbi) == 'table' and ldb.NewDataObject and dbi.Register ) then
		return ldb, dbi;
	end
end

local function Standard()
	if icons then return true end;
	local ldb, dbi = Libraries();
	if not ldb then return false end;
	local object = ldb:GetDataObjectByName(NAME) or ldb:NewDataObject(NAME, {
		type = 'launcher', label = NAME, icon = ICON,
		OnClick = function() ns.OpenOptions() end,
		OnTooltipShow = function(tip)
			tip:AddLine(NAME, 1, 0.82, 0)
			tip:AddLine('Click: open the options', 1, 1, 1)
			tip:AddLine('Drag: move it round the minimap', 1, 1, 1)
		end,
	});
	if not object then return false end;
	local kept = P:GetSaved('minimapIcon') or {};
	kept.hide = not P:GetSetting('baseMinimapButton');
	local ok = pcall(dbi.Register, dbi, NAME, object, kept);
	if not ok then return false end;
	broker, icons = ldb, dbi;
	return true;
end

local function Shown(on)
	if ( icons or Standard() ) then
		local kept = P:GetSaved('minimapIcon');
		if kept then kept.hide = not on end;
		if on then pcall(icons.Show, icons, NAME) else pcall(icons.Hide, icons, NAME) end;
		if button then button:Hide() end;
		return;
	end
	if on then
		Build()
		if button then button:Show() end;
	elseif button then
		button:Hide()
	end
end

P:OnSetting('baseMinimapButton', function(on, initial)
	if not initial then Shown(on) end;
end)
-- (at login every addon has loaded, and with it the libraries, if any brings them)
ns.AtLogin(function() Shown(P:GetSetting('baseMinimapButton')) end)

-- For the checks outside the game.
function ns.MinimapButton() return button, Kept(), icons ~= nil end
