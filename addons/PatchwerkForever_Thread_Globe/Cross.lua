-- Globe (Thread): the cross at the middle of the picture, which is the pointer of a gamepad and of the keys.
--
-- Four arms round an open middle, pale with a dark edge, so it is seen on snow, on sea and at night alike. On
-- something that can be pressed the arms turn gold and stand round it. As large as your text is (Text Size).
-- (Turning slows over a mark, and comes to rest on the one it was all but on: Marks.lua.)
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks

local abs, max, min, floor = math.abs, math.max, math.min, math.floor
local ARM, WIDE, EDGE = 11, 3, 1.5    -- points: an arm's length and width, and the dark edge round it
local OPEN = 6                        -- the arms begin this far from the middle; on a mark, clear of it
local QUICK = 16                      -- how fast they go there (a second)
local PALE, GOLD, DARK = { 1, 0.97, 0.88 }, { 1, 0.80, 0.22 }, { 0.05, 0.03, 0.02, 0.92 }
local WAYS = { { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } }

local arms
local open = OPEN
local laid = {}

local function Make(cross)
	arms = {}
	for i = 1, #WAYS do
		local arm = { edge = cross:CreateTexture(nil, 'ARTWORK'), bar = cross:CreateTexture(nil, 'OVERLAY') }
		arm.edge:SetColorTexture(DARK[1], DARK[2], DARK[3], DARK[4])
		arms[i] = arm
	end
end

-- The arms laid from `from` points of the middle on, in a colour.
local function Lay(cross, from, on, s)
	if laid.from == from and laid.on == on and laid.s == s then return end
	laid.from, laid.on, laid.s = from, on, s
	local long, wide, edge = ARM * s, WIDE * s, EDGE * s
	local colour = on and GOLD or PALE
	for i, way in ipairs(WAYS) do
		local arm, x, y = arms[i], way[1], way[2]
		local mid = from + long / 2
		arm.bar:SetColorTexture(colour[1], colour[2], colour[3], 1)
		arm.bar:SetSize(x ~= 0 and long or wide, y ~= 0 and long or wide)
		arm.edge:SetSize((x ~= 0 and long or wide) + 2 * edge, (y ~= 0 and long or wide) + 2 * edge)
		for _, part in pairs(arm) do
			part:ClearAllPoints()
			part:SetPoint('CENTER', cross, 'CENTER', x * mid, y * mid)
		end
	end
	local side = 2 * (from + long + edge)
	cross:SetSize(side, side)             -- (what is said of what it is on stands beside it: Tip.lua)
end

ns.GlobeOn('frame', function(elapsed)
	local _, _, _, cross = G.Frames()
	if not cross:IsShown() then return end
	if not arms then Make(cross) end
	local s = ns.TextScale()
	local m = Marks.Hot()
	local to = m and max(OPEN * s, (m.shown or m.size or 16) / 2 + 3) or OPEN * s
	open = (ns.Still() or abs(to - open) < 0.3) and to or open + (to - open) * min(1, (elapsed or 0) * QUICK)
	-- (in a fight it points at nothing you can press)
	local faint = ns.Fighting() and 0.4 or 1
	if laid.faint ~= faint then
		laid.faint = faint
		cross:SetAlpha(faint)
	end
	Lay(cross, floor(open * 10 + 0.5) / 10, faint == 1 and (m ~= nil or ns.TipDoes() ~= nil), s)
end)

-- For the checks outside the game.
function ns.CrossState() return { arms = arms, open = laid.from, on = laid.on } end
