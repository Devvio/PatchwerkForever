-- Globe (Thread): what is new in this version, for those who had the globe before it.
--
--     What Is New
--     Find any creature, item or quest          opens Find A Place
--     All Pages                                 opens it
--     ...
--
-- Said in one line at the first opening after an update, and first in Tools until it has been opened; then it is found in
-- Find A Place alone. One who sees the globe for the first time gets How To Use The Globe and none of this (Welcome.lua).
local _, ns = ...
if not (ns.linked and ns.HereShow) then return end

local OF = '1.18'
ns.NewsOf = OF                         -- (to a newcomer nothing is news: Welcome.lua)
-- What can be done now: words, a word more, what a press opens (nil: nothing to open), whether it can be used now.
local NEWS = {
	{ 'Find any creature, item or quest', 'type its name', function() ns.FindAPlace() end, function() return ns.LoreKnown() end },
	{ 'All Pages', 'every list, by subject', function() ns.PagesOpen() end },
	{ 'To Pick Up', 'in your quest log: what you can take now', function() ns.Book.OpenChapter('offers') end, function() return ns.LoreKnown() end },
	{ 'Done', 'in your quest log: all you have handed in', function() ns.Book.OpenChapter('done') end, function() return ns.LoreKnown() end },
	{ 'Your Days', 'in your quest log: a page for each day', function() ns.DiaryOpen() end },
	{ 'The quickest way', 'on every card: The Way There' },
	{ 'Your Places', 'marks of your own on the map', function() ns.PlacesOpen() end },
	{ 'Today In The World', 'holidays and resets', function() ns.DaysOpen() end },
}
local PAGE = { title = 'What Is New', flat = true }
function PAGE.Lines()
	local out = {}
	for _, one in ipairs(NEWS) do
		if not one[4] or one[4]() then out[#out + 1] = { icon = 'star', text = one[1], far = one[2], does = one[3] and 'open it' or nil, click = one[3] } end
	end
	if not ns.LoreKnown() then out[#out + 1] = { inset = true, text = ns.SOFT:format('With QuestieDB installed there is much more.') } end
	return out
end
function ns.NewsOpen()
	ns.Kept().news = OF
	ns.HereShow(PAGE, ns.Using() ~= 'mouse' or nil)
end
ns.FindPage(PAGE.title, 'news changes update version', function() return '' end, ns.NewsOpen)

ns.GlobeOn('show', function()
	local kept = ns.Kept()
	if kept.news == OF or kept.news == 'told' or InCombatLockdown() then return end
	-- (said once after each such update; it is first in Tools until it is opened)
	kept.news = 'told'
	ns.Say('The globe can do more now: Tools, What Is New.')
end)
ns.GlobeOn('tools', function(root)
	if ns.Kept().news == 'told' then root:CreateButton('What Is New', ns.NewsOpen) end
end)
