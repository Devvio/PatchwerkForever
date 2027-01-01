-- Globe (Thread): the globe read out, by the game's own voice (its Text to Speech)
--
-- Read To Me: what you step to in a list, what the middle's cross or the pointer is on, the quest you turn to, and
-- what the globe answers, each a moment after it is there, and cut off by the next. It is on by itself for who has
-- the game's Text to Speech on; the line in Tools turns it on or off for the globe alone.
-- Read Aloud: for everyone. On a quest's page, its whole page; and by its key, whatever is told of now.
--
-- The voice, its speed and how loud it is are those of the game's Text to Speech options. Where the game has no voice
-- for this computer nothing of it is seen.
local ADDON, ns = ...
if not (ns.linked and ns.G) then return end
local G = ns.G

local REST = 0.30                     -- seconds a thing is told of before it is read: what is stepped past is not
local LOOK = 0.10                     -- seconds between two looks at what that is
local PIECE = 220                     -- letters read at a time, by whole sentences: a long page is no one breath
local LATE = 2.5                      -- seconds longer than a piece can take, after which the next is read anyway

---------------------------------------------------------------------------
-- The voice
---------------------------------------------------------------------------
local pieces = {}                     -- what is still to be read
local speaking                        -- when the piece being read must have ended, at the latest; nil in silence
local current                         -- the game's number for that piece, once it has begun
local reading                         -- the quest whose page is read by the button

local function Ask(where, name, ...)
	local api = rawget(_G, where)
	local ok, out = pcall(type(api) == 'table' and api[name] or error, ...)
	return ok and out or nil
end
local function Voice()
	local id = Ask('C_TTSSettings', 'GetVoiceOptionID', 0)
	local all = Ask('C_VoiceChat', 'GetTtsVoices')
	local first
	for _, one in ipairs(type(all) == 'table' and all or {}) do
		if one.voiceID == id then return id end
		first = first or one.voiceID
	end
	return first
end
local can                             -- whether there is one; asked for as the globe opens
function ns.CanRead()
	if can == nil then can = Voice() ~= nil end
	return can
end
ns.GlobeOn('show', function() can = nil end)
ns.Marks.On('VOICE_CHAT_TTS_VOICES_UPDATE', function() can = nil end)

-- Words as they are said: no colours or pictures, '4/12' and '10-25' in words, no marks a voice would trip on.
local function Plain(words)
	return (words:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', ''):gsub('|[TA].-|[ta]', ''):gsub('|n', '. ')
		:gsub('%[(%d+)%]', 'level %1'):gsub('(%d+)%s*/%s*(%d+)', '%1 of %2'):gsub('(%d),(%d%d%d)', '%1%2')
		:gsub('(%d)%-(%d)', '%1 to %2'):gsub('< (.-) >', '%1'):gsub('[<>&]', ' '):gsub('^%s*%- ', ''):gsub('  +', ', '):gsub('^%s+', ''))
end

local function Next()
	local piece = table.remove(pieces, 1)
	current = nil
	if not piece then
		speaking, reading = nil, nil
		return ns.QuestReadSays()
	end
	speaking = GetTime() + #piece * 0.12 + LATE
	Ask('C_VoiceChat', 'SpeakText', Voice() or 0, piece, Ask('C_TTSSettings', 'GetSpeechRate') or 0, Ask('C_TTSSettings', 'GetSpeechVolume') or 100, false)
end
local function Hush()
	pieces, reading = {}, nil
	-- (only what the globe is saying: the game may be reading the chat)
	if speaking then Ask('C_VoiceChat', 'StopSpeakingText') end
	speaking, current = nil, nil
	ns.QuestReadSays()
end
-- Reads it now, in place of what the globe was reading.
local function Read(words)
	Hush()
	words = Plain(words)
	while #words > PIECE do
		local cut
		for at in words:sub(1, PIECE):gmatch('[%.!%?]+()%s') do cut = at end
		cut = cut or words:sub(1, PIECE):match('^.*()%s') or PIECE
		-- (never through the middle of a letter of more than one byte)
		while cut > 1 and (words:byte(cut) or 0) >= 128 and words:byte(cut) < 192 do cut = cut - 1 end
		pieces[#pieces + 1] = words:sub(1, cut - 1)
		words = words:sub(cut):gsub('^%s+', '')
	end
	if words ~= '' then pieces[#pieces + 1] = words end
	Next()
end
-- (by its number: a piece that was cut off tells that it ended only after the next has begun)
local function Ended(id) if speaking and current and id == current then Next() end end
ns.Marks.On('VOICE_CHAT_TTS_PLAYBACK_STARTED', function(id) if speaking and not current then current = id end end)
ns.Marks.On('VOICE_CHAT_TTS_PLAYBACK_FINISHED', Ended)
ns.Marks.On('VOICE_CHAT_TTS_PLAYBACK_FAILED', Ended)

---------------------------------------------------------------------------
-- What is told of now
---------------------------------------------------------------------------
local paged                           -- the title of the page read last in which nothing can be pressed
local stood                           -- the number of the line read last
local last, under                     -- what was read last, and the list or card it stood in
-- What it is (so that a distance that changes as you walk is not news), and the words. Nil with nothing.
local function Told()
	local covered = ns.GlobeCovered()
	if not covered and ns.LettersOn() then
		local write = ns.LettersSay()
		return write, write
	end
	local line = not covered and ns.HereLine()
	if line then
		local title, state = ns.HereTitle(), line.state
		local key = title .. line.text
		-- (a setting changed: only what it is now)
		if state and last and last ~= key .. state and last:sub(1, #key) == key then return key .. state, state, title end
		local far = state or line.far ~= '' and line.far or line.p and ns.AwayFrom(line.p)
		local tip = type(line.tip) == 'table' and ns.Sentences(line.tip) or line.tip
		return key .. (state or ''), line.text .. (far and ', ' .. far or '') .. (tip and tip ~= '' and '. ' .. tip or ''), title
	end
	local press = not covered and ns.CardPress()
	if press then
		local title = ns.CardWords()
		return title .. press, press, title
	end
	-- (a page that only tells something: once, before what the cross is on)
	local page = not covered and ns.HereShowing() and not ns.ListOn() and ns.HereRead()
	if not page then paged = nil end
	if page and (paged ~= ns.HereTitle() or speaking) then return ns.HereTitle() .. ' page', page, ns.HereTitle() end
	local name, words = ns.TipWords()
	if name then return name, words end
	if covered then return ns.QuestWords(false) end
	-- (nothing under the cross: the zone it is over)
	local over = G.ByKeys() and G.Hover()
	name = over and over.zone and G.ZoneName(over.zone) or nil
	return name, name
end

---------------------------------------------------------------------------
-- Read To Me
---------------------------------------------------------------------------
local function On()
	local mine = ns.Kept().aloud
	if mine == nil then
		local ok, on = pcall(rawget(_G, 'GetCVarBool') or error, 'textToSpeech')
		mine = ok and on and true or false
	end
	return mine and ns.CanRead()
end
local wait, since, seen = 0, 0, nil   -- until the next look; how long what is told has been the same
ns.GlobeOn('frame', function(elapsed)
	elapsed = elapsed or 0
	if speaking and GetTime() > speaking then Next() end
	if reading and reading ~= ns.QuestPageId() then Hush() end
	wait = wait - elapsed
	since = since + elapsed
	if wait > 0 then return end
	wait = LOOK
	if not On() then last = nil return end
	local key, words, title = Told()
	if key ~= seen then seen, since = key, 0 end
	if not key then last = nil return end
	if key == last or since < REST or reading or G.Turning() then return end
	last = key
	-- (which list it is, once, as it is come to)
	local sel = not ns.ListOn() and ns.HereLine() and not ns.GlobeCovered() and ns.HereSel()
	if sel then words = ns.HereRead(title ~= under or sel > (stood or 0), words) or words end
	stood = sel or nil
	if title and key == title .. ' page' then paged = title end
	if title and title ~= under then words = title .. '. ' .. words end
	under = title
	Read(words)
end)
ns.GlobeOn('hide', function()
	Hush()
	last, under, seen = nil, nil, nil
end)

-- What the globe answers (Say.lua) is read at once.
function ns.AloudSay(words)
	if On() then Read(words) end
end

-- Read Aloud: the page of the quest in the open book, or what is told of now; pressed again, it stops.
function ns.ReadAloud()
	if not ns.CanRead() then return ns.Say('The game has no voice to read with. Its options have Text to Speech under Accessibility.') end
	if speaking then return Hush() end
	local page = ns.GlobeCovered() and ns.QuestPageId()
	if page then
		local _, words = ns.QuestWords(true)
		Read(words)
		reading = page
		return ns.QuestReadSays()
	end
	local _, words, title = Told()
	if not words then return ns.Say('Nothing is pointed at.') end
	Read(title and title .. '. ' .. words or words)
end
function ns.Reading() return reading end

ns.GlobeOn('key', function(what)
	if what ~= 'aloud' then return false end
	ns.ReadAloud()
	return true
end)
local function Flip()
	local on = not On()
	ns.Kept().aloud = on
	if on then Read('The globe is read to you.') else Hush() end
end
ns.GlobeOn('tools', function(root)
	if not ns.CanRead() then return end
	if root.CreateCheckbox then root:CreateCheckbox('Read To Me', On, Flip) else root:CreateButton('Read To Me', Flip) end
end)

-- For the checks outside the game.
function ns.AloudState() return { on = On(), pieces = pieces, speaking = speaking ~= nil, last = last } end
