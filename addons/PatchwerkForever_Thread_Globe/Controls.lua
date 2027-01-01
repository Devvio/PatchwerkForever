-- Globe (Thread): all controls on one page
--
-- A list at the side of everything the globe can be told, for what is in your hands: the gamepad's buttons by the
-- names printed on them, the keys as they are now (your own marked as yours), or the mouse. Take up another and the
-- page is that one's; its last lines show the others'. A line that can be done from here is done by a press on it.
-- F1, the ? at the window's foot, a gamepad's Back button where the game has no use for it, or the last line of the
-- globe's menu.
local ADDON, ns = ...
if not (ns.linked and ns.ListOpen) then return end

local HEAD = 'PATCHWERKFOREVER_GLOBE_'
local HANDS = { { 'mouse', 'Mouse' }, { 'keys', 'Keys' }, { 'pad', 'Gamepad' } }
-- What a line here can do: the rest only means something on the globe (turning, choosing), or with the page away.
local CAN = {}
for _, action in ipairs({ 'ME', 'WHOLE', 'QUESTLOG', 'HERE', 'FIND', 'UNDO', 'ALOUD', 'NEXT', 'MARKLEFT', 'MARKRIGHT', 'MARKBACK', 'FLOORUP', 'FLOORDOWN', 'ZONELEFT', 'ZONERIGHT', 'PIN', 'MENU',
	'GOTO', 'FULL', 'LEVELS', 'ROUTE', 'SHOW', 'TOOLS', 'PHOTO', 'NEXTQUEST', 'VIEW1', 'VIEW2', 'VIEW3', 'VIEW4' }) do CAN[action] = true end
-- The actions that have no key of the globe's own: told only where you bound one.
local ONLY = { 'TOGGLE', 'PEEK', 'FULL', 'GOTO', 'PIN', 'ROUTE', 'SHOW', 'TOOLS', 'LEVELS', 'NEXTQUEST', 'PHOTO', 'VIEW1', 'VIEW2', 'VIEW3', 'VIEW4', 'SAVE1', 'SAVE2', 'SAVE3', 'SAVE4' }

local MOUSE = {
	{ 'On The Globe' },
	{ 'Turn it', 'Drag' }, { 'Closer, further away', 'Wheel' }, { 'Go to a zone, or see how to get to a place', 'Click' }, { 'Go to the zone next to this one', 'Click its arrow' },
	{ 'Step out, or close what is open', 'Right-click' }, { 'The same', 'Back button of the mouse' },
	{ 'Set your map pin, or clear it', 'Ctrl-click' }, { 'Link the map pin in chat', 'Shift-click it' },
	{ 'Floor by floor, on the map of a dungeon', 'Ctrl-wheel' }, { 'Ping a place for your group', 'Alt-click' }, { 'Measure from one place to another', 'Alt-drag' },
	{ 'With One Button' },
	{ 'Back, closer, further away, turning', 'The knobs at the foot' }, { 'What a mark is', 'Point at it' }, { 'Move a panel', 'Drag its title' },
}
local KEYS = {
	{ 'On The Globe' },
	{ 'Turn it', 'LEFT', 'RIGHT', 'UP', 'DOWN' }, { 'Closer, further away', 'IN', 'OUT' }, { 'Step out, or close what is open', 'BACK' },
	{ 'Where I am', 'ME' }, { 'The whole globe', 'WHOLE' }, { 'The mark to the left', 'MARKLEFT' }, { 'The mark to the right', 'MARKRIGHT' },
	{ 'The zone to the north; in a dungeon the floor above', 'FLOORUP' }, { 'The zone to the south; in a dungeon the floor below', 'FLOORDOWN' },
	{ 'The zone to the west', 'ZONELEFT' }, { 'The zone to the east', 'ZONERIGHT' },
	{ 'Quest log', 'QUESTLOG' }, { 'What is here', 'HERE' }, { 'Find a place', 'FIND' }, { 'Undo', 'UNDO' }, { 'Read aloud', 'ALOUD' }, { 'This page', 'CONTROLS' },
	{ 'Once You Use Keys' },
	{ 'Press what is at the middle, or the lit line', 'FIT' }, { 'The next mark', 'NEXT' }, { 'The mark before', 'MARKBACK' }, { "The globe's menu", 'MENU' },
	{ 'In A List Or The Quest Log' },
	{ 'Up and down, and along the buttons', 'LEFT', 'RIGHT', 'UP', 'DOWN' }, { 'A page back or on', 'IN', 'OUT' }, { 'A chapter of the log back or on', 'ZONELEFT', 'ZONERIGHT' },
}
local PAD = {
	{ 'On The Globe' },
	{ 'Turn it', '', 'Left stick' }, { 'Closer, further away', '', 'Right stick, or the triggers' }, { 'Press what is at the middle', '', 'PAD1' },
	{ 'Step out, or close what is open', '', 'PAD2' }, { 'The next mark', 'NEXT', 'PAD3' }, { 'Set your map pin, or clear it', 'PIN', 'PAD4' },
	{ 'The mark to the left', 'MARKLEFT', 'PADLSHOULDER' }, { 'The mark to the right', 'MARKRIGHT', 'PADRSHOULDER' },
	{ "The globe's menu", 'MENU', 'D-pad down' }, { 'Quest log', 'QUESTLOG', 'D-pad left' }, { 'What is here', 'HERE', 'D-pad right' },
	{ 'The zones around; in a dungeon the next floor', '', 'D-pad up' },
	{ 'Where I am', 'ME', 'PADLSTICK' }, { 'The whole globe', 'WHOLE', 'PADRSTICK' }, { 'This page', '', 'PADBACK' },
	{ 'In A List' },
	{ 'Up and down', '', 'D-pad' }, { 'Choose', '', 'PAD1' }, { 'Back', '', 'PAD2' }, { 'A page back or on', '', 'PADLSHOULDER', 'PADRSHOULDER' },
	{ 'In The Quest Log' },
	{ 'From quest to quest, and along the page', '', 'D-pad' }, { 'Scroll the page', '', 'Right stick' }, { 'A chapter back or on', '', 'PADLSHOULDER', 'PADRSHOULDER' },
}

local shown                           -- whose page is asked for: 'mouse', 'keys' or 'pad'; nil: what is in your hands
local laid                            -- whose it is

-- The keys (or the gamepad's buttons) bound to something of the game's or an addon's, in words; nil with none.
function ns.BoundKeys(what, pad)
	local got = { pcall(rawget(_G, 'GetBindingKey') or error, what) }
	local out
	for i = 2, got[1] and #got or 1 do
		local key = got[i]
		if type(key) == 'string' and (key:find('PAD') ~= nil and not key:find('NUMPAD')) == pad then
			local text = pad and ns.PadName(key) or ns.KeyText(key)
			out = out and out .. ', ' .. text or text
		end
	end
	return out
end
-- Those you bound to an action of the globe's yourself.
local function Yours(action, pad) return ns.BoundKeys(HEAD .. action, pad) end
ns.OwnKey = Yours

-- Whether a gamepad's Back button is the globe's to take: the game has nothing on it.
function ns.PadSpare()
	local ok, action = pcall(rawget(_G, 'GetBindingAction') or error, 'PADBACK', true)
	return ok and (action == nil or action == '')
end

local function Line(root, words, key, action)
	local can = action and CAN[action]
	local line = root:CreateButton(words, can and function() PatchwerkForever_Thread_Globe_Key(action:lower()) end or function() end)
	line.key, line.does = key, can and 'do it' or 'close this page'
	return line
end

local function Build(root)
	local how = shown or ns.Using()
	laid = how
	local name
	for _, hand in ipairs(HANDS) do if hand[1] == how then name = hand[2] end end
	root:CreateTitle('Controls: ' .. name)
	for _, one in ipairs(how == 'mouse' and MOUSE or how == 'keys' and KEYS or PAD) do
		if not one[2] then
			root:CreateTitle(one[1])
		elseif how == 'mouse' then
			Line(root, one[1], one[2])
		elseif how == 'pad' then
			local key = ns.PadName(one[3]) .. (one[4] and ', ' .. ns.PadName(one[4]) or '')
			if one[3] ~= 'PADBACK' or ns.PadSpare() then Line(root, one[1], key, one[2]) end
		elseif one[3] and ns.KeysPlain('LEFT', 'RIGHT', 'UP', 'DOWN') and one[2] == 'LEFT' then
			Line(root, one[1], 'Arrows')
		else
			local key, mine
			for i = 2, #one do
				local own = Yours(one[i], false)
				local text = own or ns.KeyOwn(one[i])
				mine = mine or own
				key = text and (key and key .. ', ' .. text or text) or key
			end
			Line(root, one[1], (key or 'No key') .. (mine and ' (yours)' or ''), not one[3] and one[2] or nil)
		end
	end
	if how ~= 'mouse' then
		-- (what you bound yourself, that is not above)
		local head = false
		local function Own(action)
			local key = Yours(action, how == 'pad')
			if not key then return end
			if not head then root:CreateTitle(how == 'pad' and 'Buttons You Bound Yourself' or 'Keys You Bound Yourself') end
			head = true
			Line(root, rawget(_G, 'BINDING_NAME_' .. HEAD .. action) or action, key .. (how == 'keys' and ' (yours)' or ''), action)
		end
		for _, action in ipairs(ONLY) do Own(action) end
		if how == 'pad' then for _, one in ipairs(KEYS) do if one[2] and not one[3] then Own(one[2]) end end end
	end
	root:CreateDivider()
	for _, hand in ipairs(HANDS) do
		if hand[1] ~= how then
			root:CreateButton('Controls: ' .. hand[2], function()
				shown = hand[1]
				ns.ListAgain(true)
			end).stays = true
		end
	end
end

function ns.ControlsOpen()
	shown = nil
	ns.QuestLogClose()
	ns.FindBox():Hide()
	ns.ListOpen(Build)
end
function ns.ControlsOn() return ns.ListBuild() == Build end
function ns.ControlsToggle() if ns.ControlsOn() then ns.ListStep('menu') else ns.ControlsOpen() end end

ns.GlobeOn('key', function(what)
	if what ~= 'controls' then return false end
	ns.ControlsToggle()
	return true
end)
ns.GlobeOn('tools', function(root) root:CreateButton('Controls', ns.ControlsOpen) end)
-- (another thing taken up: its page)
ns.GlobeOn('frame', function()
	if ns.ControlsOn() and not shown and ns.Using() ~= laid then ns.ListAgain(false) end
end)
