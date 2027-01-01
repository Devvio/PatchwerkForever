-- Globe (Thread): a few words of your own on a page of the book, beside a quest or on one of your days.
--
--     Write A Note                                   (pressed, you write on the page itself, in blue ink)
--     Ask Torben, he knows where the hides are.      (pressed, written anew; empty, it is gone)
--
-- Enter or Escape is the end of it, and so is another page. Kept by character.
local _, ns = ...
if not ns.Book then return end
local B = ns.Book
local Font, Ink, RUBRIC = B.Font, B.Ink, B.RUBRIC
local max = math.max
local PEN = { 0.09, 0.16, 0.42 }      -- blue ink
B.PEN = PEN
local LONGEST = 300                   -- letters
local SIZE = 1.05

-- The notes kept of one kind: 'quests' { [id] = words }, 'days' { [day] = words }.
local function Kept(kind)
	local mine = ns.Mine()
	if type(mine.notes) ~= 'table' then mine.notes = {} end
	if type(mine.notes[kind]) ~= 'table' then mine.notes[kind] = {} end
	return mine.notes[kind]
end
function ns.NoteOf(kind, id) return Kept(kind)[id] end

-- A place on a page for a note. child: what the page is written on; again(): the page laid anew, as the note needs more lines.
function B.Note(child, again)
	local n = {}
	local b = CreateFrame('Button', nil, child)
	b.text = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
	b.text:SetPoint('TOPLEFT', b, 'TOPLEFT', 0, 0)
	b.text:SetJustifyH('LEFT')
	b.text:SetWordWrap(true)
	b.lit = b:CreateTexture(nil, 'HIGHLIGHT')
	b.lit:SetAllPoints(b)
	b.lit:SetColorTexture(PEN[1], PEN[2], PEN[3], 0.08)
	local edit = CreateFrame('EditBox', nil, child)
	edit:SetMultiLine(true)
	edit:SetAutoFocus(false)
	edit:SetFontObject('GameFontHighlight')
	edit:SetMaxLetters(LONGEST)
	edit.ground = edit:CreateTexture(nil, 'BACKGROUND')
	edit.ground:SetPoint('TOPLEFT', edit, 'TOPLEFT', -3, 3)
	edit.ground:SetPoint('BOTTOMRIGHT', edit, 'BOTTOMRIGHT', 3, -3)
	edit.ground:SetColorTexture(1, 0.97, 0.86, 0.55)
	edit:Hide()
	local measure = child:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
	measure:SetWordWrap(true)
	measure:Hide()
	n.button, n.edit = b, edit

	local function High(words)
		Font(measure, 'GameFontHighlight', 'GameFontHighlight', SIZE)
		measure:SetWidth(n.width)
		measure:SetText(words ~= '' and words or 'x')
		return ns.TextHigh(measure, words, n.width)
	end
	-- (written down and put away)
	local function Done()
		if not n.writing then return end
		n.writing = false
		local words = (edit:GetText() or ''):gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', '')
		Kept(n.kind)[n.id] = words ~= '' and words or nil
		edit:Hide()
		if edit:HasFocus() then edit:ClearFocus() end
		again()
	end
	n.End = Done
	-- (while the page is being laid already)
	local function Quietly()
		local was = again
		again = function() end
		Done()
		again = was
	end
	edit:SetScript('OnEnterPressed', Done)
	edit:SetScript('OnEscapePressed', Done)
	edit:SetScript('OnEditFocusLost', Done)
	edit:SetScript('OnTextChanged', function()
		if n.writing and n.high and math.abs(High(edit:GetText() or '') - n.high) > 1 then again() end
	end)
	b:SetScript('OnClick', function()
		n.writing = true
		edit:SetText(Kept(n.kind)[n.id] or '')
		again()
		edit:SetFocus()
	end)
	b:SetScript('OnEnter', function(self)
		ns.Tip(self, 'ANCHOR_LEFT', { name = 'Your Note', does = { Kept(n.kind)[n.id] and 'write it anew' or 'write a few words of your own' }, lines = { 'Only you see it.' } })
	end)
	b:SetScript('OnLeave', ns.TipOff)

	-- The note of a page, its top at y; how high it is.
	function n.Lay(kind, id, width, y)
		if n.writing and (n.kind ~= kind or n.id ~= id) then Quietly() end
		n.kind, n.id, n.width = kind, id, width
		b:SetShown(not n.writing)
		edit:SetShown(n.writing and true or false)
		local words = n.writing and (edit:GetText() or '') or Kept(kind)[id]
		local f = n.writing and edit or b
		f:ClearAllPoints()
		f:SetPoint('TOPLEFT', child, 'TOPLEFT', 0, -y)
		if n.writing then
			Font(edit, 'GameFontHighlight', 'GameFontHighlight', SIZE)
			edit:SetTextColor(PEN[1], PEN[2], PEN[3])
			if edit.SetShadowOffset then edit:SetShadowOffset(0, 0) end
			n.high = max(20, High(words))
			edit:SetSize(width, n.high)
			return n.high + 4
		end
		Font(b.text, words and 'GameFontHighlight' or 'GameFontHighlightSmall', 'GameFontHighlight', SIZE)
		Ink(b.text, words and PEN or RUBRIC)
		b.text:SetText(words or 'Write A Note')
		b.text:SetWidth(width)
		local high = ns.TextHigh(b.text, nil, width)
		b:SetSize(words and width or ns.TextWide(b.text) + 2, max(22, high))
		return max(22, high)
	end
	function n.Hide()
		Quietly()
		b:Hide()
		edit:Hide()
	end
	return n
end
