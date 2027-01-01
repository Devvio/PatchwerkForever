-- Globe (Thread): what the quest log's pages have beside their words
--
--   a line done     a tick before it, drawn, and not only a paler ink
--   a line begun    how far it is, as a bar: where it says so many of so many
--   how hard        a quest's level against yours, in a word (and in the game's colour for it)
--   more below      said at a page's foot while there is more of it than is seen; a click turns to it, and at the
--                   end back to the top: there may be no wheel
local ADDON, ns = ...
if not (ns.linked and ns.G) then return end

local INK, GREEN = { 0.20, 0.12, 0.05 }, { 0.08, 0.32, 0.05 }
local PLAIN = 'Interface\\Buttons\\WHITE8x8'
local WIDE, HIGH = 46, 7               -- a bar (points, at Text Size 100)
local pi, max, min, floor = math.pi, math.max, math.min, math.floor

-- An objective in words that need no colour: 'Plainstrider Beak: 7/7, done' (in tooltips, and to be read out).
function ns.LineSays(line)
	return (line.done or line.finished) and ns.SOFT:format(line.text .. ', done') or line.text
end

-- How hard a quest of this level is for you, in a word; how it differs from right for you, or nil.
local HARD = { 'too hard', 'hard', nil, 'easy', 'far below you' }
function ns.HowHard(level)
	local color = rawget(_G, 'GetQuestDifficultyColor')
	local ok, c = pcall(color or error, level)
	if not (level and ok and type(c) == 'table' and c.r) then return nil end
	return HARD[ns.LevelBand(c.r, c.g, c.b)]
end

local function Bar(parent, c, layer)
	local t = parent:CreateTexture(nil, layer or 'ARTWORK')
	t:SetTexture(PLAIN)
	t:SetVertexColor(c[1], c[2], c[3], 1)
	return t
end

-- What a line has beside its words (fs, on frame): its tick or its bar, or neither (line: { text, done }, or nil).
-- right: how far left of the frame's right edge the bar ends. True where there is a bar.
function ns.LineMarks(fs, frame, line, right)
	local m = fs.marks
	if not m then
		if not line then return false end
		-- (the tick is two strokes, a short one and a long one)
		m = { short = Bar(frame, GREEN), long = Bar(frame, GREEN), rim = Bar(frame, INK), groove = Bar(frame, { 0.86, 0.72, 0.45 }, 'OVERLAY'), full = Bar(frame, GREEN, 'OVERLAY') }
		if m.full.SetDrawLayer then m.full:SetDrawLayer('OVERLAY', 2) end
		m.short:SetRotation(pi / 4)
		m.long:SetRotation(-pi / 5)
		fs.marks = m
	end
	local s = ns.TextScale()
	local done = line and line.done or false
	m.short:SetShown(done)
	m.long:SetShown(done)
	if done then
		m.short:SetSize(2.4 * s, 5.5 * s)
		m.long:SetSize(2.4 * s, 10.5 * s)
		m.short:SetPoint('CENTER', fs, 'TOPLEFT', -10.6 * s, -8.6 * s)
		m.long:SetPoint('CENTER', fs, 'TOPLEFT', -5.8 * s, -6.8 * s)
	end
	local have, need
	if line and not done then have, need = line.text:match('(%d+)%s*/%s*(%d+)') end
	have, need = tonumber(have), tonumber(need)
	local on = need ~= nil and need > 1
	m.rim:SetShown(on)
	m.groove:SetShown(on)
	m.full:SetShown(on and have > 0)
	if on then
		local w, h = floor(WIDE * s + 0.5), floor(HIGH * s + 0.5)
		m.rim:SetSize(w, h)
		m.rim:ClearAllPoints()
		m.rim:SetPoint('RIGHT', frame, 'TOPRIGHT', -right, -(line.middle or 8 * s))
		m.groove:SetPoint('TOPLEFT', m.rim, 'TOPLEFT', 1, -1)
		m.groove:SetPoint('BOTTOMRIGHT', m.rim, 'BOTTOMRIGHT', -1, 1)
		m.full:SetPoint('TOPLEFT', m.groove, 'TOPLEFT', 0, 0)
		m.part = min(1, have / need)
		m.full:SetSize(max(1, (w - 2) * m.part), h - 2)
	end
	return on
end
function ns.LineRoom() return floor((WIDE + 8) * ns.TextScale()) end
function ns.TickRoom() return 16 * ns.TextScale() end

-- The words at a page's foot. count: a function told where the page ends (points from its top), that says what is
-- below in words. Gives the button; Cut(top, foot), put on it, is told what part of the page is in view, as that changes.
local feet = {}
function ns.PageFoot(scroll, count)
	local b = CreateFrame('Button', nil, scroll:GetParent())
	b:SetPoint('TOPLEFT', scroll, 'BOTTOMLEFT', 0, -1)
	b:SetPoint('TOPRIGHT', scroll, 'BOTTOMRIGHT', 0, -1)
	b.words = b:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	ns.PanelWords(b.words, 'small', 'paper')
	b.words:SetPoint('CENTER', b, 'CENTER', 0, 0)
	local line = b:CreateTexture(nil, 'ARTWORK')
	line:SetColorTexture(INK[1], INK[2], INK[3], 0.45)
	line:SetHeight(1)
	line:SetPoint('TOPLEFT', b, 'TOPLEFT', 0, 0)
	line:SetPoint('TOPRIGHT', b, 'TOPRIGHT', 0, 0)
	-- (an arrow each side of the words, down or up)
	b.arrows = {}
	for side = -1, 1, 2 do
		for leg = -1, 1, 2 do
			local t = Bar(b, INK)
			t:SetSize(2, 7)
			t.side, t.leg = side, leg
			b.arrows[#b.arrows + 1] = t
		end
	end
	function b:Look()
		local at, range, high = scroll:GetVerticalScroll(), scroll:GetVerticalScrollRange(), scroll:GetHeight()
		local s = ns.TextScale()
		if at == self.at and range == self.range and high == self.high and s == self.s then return end
		self.at, self.range, self.high, self.s = at, range, high, s
		self:SetHeight(ns.PageFootHigh())
		if self.Cut then self.Cut(at, at + high) end
		if range < 2 then return self:Hide() end
		self.up = at > range - 2
		self.words:SetText(self.up and 'Back to the top' or count(at + high) or 'More below')
		local half = ns.TextWide(self.words) / 2 + 12
		for _, t in ipairs(self.arrows) do
			t:SetRotation((self.up and 1 or -1) * t.leg * pi / 4)
			t:SetPoint('CENTER', self, 'CENTER', t.side * half + t.leg * 2.2, 0)
		end
		self:Show()
	end
	-- (the page is drawn anew)
	function b:Anew()
		self.at = nil
		self:Look()
	end
	b:SetScript('OnClick', function(self)
		local at, range = scroll:GetVerticalScroll(), scroll:GetVerticalScrollRange()
		scroll:SetVerticalScroll(self.up and 0 or min(range, at + max(40, scroll:GetHeight() - 30)))
		self:Look()
	end)
	b:Hide()
	feet[#feet + 1] = b
	return b
end
function ns.PageFootHigh() return floor(max(22, 18 * ns.TextScale())) end
ns.GlobeOn('frame', function()
	for _, b in ipairs(feet) do
		if b:GetParent():IsVisible() then b:Look() end
	end
end)
