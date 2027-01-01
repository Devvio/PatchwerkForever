-- Globe (Thread): all the lists there are, by what they are about, so that none has to be known by name.
--
--     All Pages
--     Quests ------------------------
--     Quests To Pick Up                         The Barrens
--     Worth A Detour
--     You ---------------------------
--     Your Last Days
--
-- Opened from Go To. The lists are those Find A Place knows (ns.FindPage in Find.lua); one that has nothing to say now
-- (no group, no QuestieDB) is not there. One with no group of its own here stands under More.
local _, ns = ...
if not (ns.linked and ns.FindPages and ns.HereShow) then return end

local GROUPS = {
	{ 'Quests', 'Quests To Pick Up', 'Quests That Open Soon', 'Worth A Detour', 'Quests Of Your Class', 'Zones By Quests Done' },
	{ 'Creatures And Things', 'Who Lives Here', 'Where To Fight', 'Rares', 'World Bosses', 'What Grows Here', 'Leather' },
	{ 'On The Road', 'Who Sells It', 'Where To Rest', 'Graveyards', 'Flight Points To Find', 'Meet In The Middle' },
	{ 'You', 'Your Places', 'Your Trades', 'Your Last Days', 'Milestones' },
	{ 'The World', 'Today In The World', 'What Is New' },
}
local PAGE = { title = 'All Pages', flat = false }
function PAGE.Lines()
	local out, by = {}, {}
	for _, page in ipairs(ns.FindPages()) do by[page.name] = page end
	local function Group(name, pages)
		if #pages > 0 then out[#out + 1] = { head = true, text = name } end
		for _, page in ipairs(pages) do
			by[page.name] = nil
			out[#out + 1] = { icon = 'note', text = page.name, far = page.about, does = 'open it', click = page.Open }
		end
	end
	for _, group in ipairs(GROUPS) do
		local pages = {}
		for i = 2, #group do pages[#pages + 1] = by[group[i]] end
		Group(group[1], pages)
	end
	local rest = {}
	for _, page in pairs(by) do rest[#rest + 1] = page end
	table.sort(rest, function(a, b) return a.name < b.name end)
	Group('More', rest)
	if not ns.LoreKnown() then out[#out + 1] = { apart = true, text = ns.SOFT:format('With QuestieDB installed there are many more.') } end
	return out
end
function ns.PagesOpen() ns.HereShow(PAGE, ns.Using() ~= 'mouse' or nil) end
