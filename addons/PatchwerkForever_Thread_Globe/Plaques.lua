-- Globe (Thread): words on a flat map.
--
-- A mark there with `words` has them written under it, on a small dark plate, so they are read on parchment, on a room's
-- picture and on a city's alike. A plate is laid where there is room: under its mark, else over it, else beside it; one
-- with no room at all is left out while its mark is there (pointed at, the mark says it). A mark that is only words
-- (`bare`) has them at its place.
local _, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks

local PLATE = { 0.07, 0.045, 0.025, 0.86 }
local EDGE = { 0.93, 0.76, 0.38, 0.9 }
local PAD, HIGH = 6, 5                -- points round the words, across and (both together) up and down
local plates, used = {}, 0

local function Plate(i, canvas)
	local p = plates[i]
	if p then return p end
	p = { edge = canvas:CreateTexture(nil, 'ARTWORK', nil, 5), back = canvas:CreateTexture(nil, 'ARTWORK', nil, 6), fs = canvas:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall') }
	p.edge:SetColorTexture(EDGE[1], EDGE[2], EDGE[3], EDGE[4])
	p.back:SetColorTexture(PLATE[1], PLATE[2], PLATE[3], PLATE[4])
	p.back:SetPoint('TOPLEFT', p.edge, 'TOPLEFT', 1, -1)
	p.back:SetPoint('BOTTOMRIGHT', p.edge, 'BOTTOMRIGHT', -1, 1)
	p.fs:SetPoint('CENTER', p.edge, 'CENTER', 0, 0)
	ns.PanelWords(p.fs, 'line', 'stone')
	plates[i] = p
	return p
end

-- The words written on a plate, and measured only when they are others (or written larger or bolder).
local function Write(p, words)
	local scale = ns.TextScale()
	if p.text ~= words or p.scale ~= scale then
		p.fs:SetText(words)
		p.text, p.scale = words, scale
		p.across, p.down = ns.TextWide(p.fs) / 2 + PAD, ns.TextHigh(p.fs) / 2 + HIGH / 2 + 1
	end
	return p.across, p.down
end
ns.OnSetting(function(key)
	if key == 'globeNameEdge' or key == 'globeBold' then for _, p in ipairs(plates) do p.text = nil end end
end)

local function Higher(a, b)
	if (a.rank or 1) ~= (b.rank or 1) then return (a.rank or 1) > (b.rank or 1) end
	return (a.sx or 0) < (b.sx or 0)
end
local list = {}
ns.GlobeOn('paint', function()
	local before = used
	used = 0
	if ns.FlatOn and ns.FlatOn() then
		for i = #list, 1, -1 do list[i] = nil end
		-- (on the whole of a dungeon in parts the parts' names have the room)
		local d = ns.FlatNow()
		local whole = d and d.parts and not d.part
		for _, m in ipairs(Marks.Shown()) do if m.words and (m.keepWords or not whole) then list[#list + 1] = m end end
		table.sort(list, Higher)
		local _, _, canvas = G.Frames()
		local Room, right, low, top = Marks.Room, G.Edges()
		for _, m in ipairs(list) do
			local p = Plate(used + 1, canvas)
			local w, h = Write(p, m.words)
			local far = (m.shown or 0) / 2 + 1
			local bx, by, least
			for i = m.bare and 5 or 1, m.bare and 5 or 4 do
				local x = m.sx + (i == 3 and far + w or i == 4 and -far - w or 0)
				local y = m.sy + (i == 1 and -far - h or i == 2 and far + h or 0)
				if x - w > -right and x + w < right and y - h > low and y + h < top then
					local under = Room.Under(x - w, x + w, y - h, y + h, least)
					if not least or under < least - 1 then bx, by, least = x, y, under end
					if least == 0 then break end
				end
			end
			-- (a mark's own words may lie on another's picture a little, never on other words)
			if least and least < w * h * (m.keepWords and 4 or 0.5) then
				used = used + 1
				Room.Take(bx - w, bx + w, by - h, by + h)
				p.edge:ClearAllPoints()
				p.edge:SetPoint('CENTER', canvas, 'CENTER', bx, by)
				p.edge:SetSize(2 * w, 2 * h)
				p.edge:Show()
				p.back:Show()
				p.fs:Show()
				p.x, p.y, p.w, p.h, p.words = bx, by, w, h, m.words
			end
		end
	end
	for i = used + 1, #plates do
		if i <= before or plates[i].fs:IsShown() then
			plates[i].edge:Hide()
			plates[i].back:Hide()
			plates[i].fs:Hide()
		end
	end
end)

-- For the checks outside the game.
function ns.PlaquesState()
	local out = {}
	for i = 1, used do out[i] = plates[i] end
	return out
end
