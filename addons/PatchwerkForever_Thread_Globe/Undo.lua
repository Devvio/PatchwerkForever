-- Globe (Thread): what was done, taken back with one press.
--
-- The map pin set, moved or removed; a stop added to My Route, removed or moved; a view kept over another; a jump
-- (Where I Am, Go To, a place found): each is remembered with how it is taken back, the last twelve. The message that
-- says what was done has an Undo button (Say.lua); Ctrl-Z, a key of its own, Tools and the globe's menu take back the
-- last. Jumps are remembered without a word: they would be said all the time.
local ADDON, ns = ...
if not (ns.linked and ns.G) then return end
local G = ns.G
local MyRoute = ns.Base and ns.Base.MyRoute

local MOST, SOON = 12, 60             -- so many are remembered; so long (seconds) the last is first in the globe's menu
local done = {}                       -- the last ones, the newest last: { words (what taking it back does), back, at }

local function Add(words, back)
	local one = { words = words, back = back, at = GetTime() }
	done[#done + 1] = one
	if #done > MOST then table.remove(done, 1) end
	return one
end

-- Something was done: it is said, with an Undo. words: what was done; what: what taking it back does; back: does so.
function ns.Did(words, what, back) ns.Say(words, Add(what, back)) end

-- Takes it back: this one, or the last. False where there is nothing to take back, or it was taken back already.
function ns.Undo(one)
	for i = #done, 1, -1 do
		if not one or done[i] == one then
			one = table.remove(done, i)
			ns.SayDone(one)
			ns.Try('the globe', one.back)
			if one.words ~= 'the view before' then ns.Say('Taken back: ' .. one.words .. '.') end
			return true
		end
	end
	if not one then ns.Say('There is nothing to take back.') end
	return false
end

-- What Undo would take back, in words; soon: only while it is fresh.
function ns.UndoSays(soon)
	local last = done[#done]
	return last and not (soon and GetTime() - last.at > SOON) and 'Undo: ' .. last.words or nil
end

---------------------------------------------------------------------------
-- What can be taken back
---------------------------------------------------------------------------
-- The globe is about to jump somewhere.
function ns.UndoLook()
	if not ns.GlobeShown() then return end
	local was = ns.ViewNow()
	Add('the view before', function() G.GlideTo(was.p, was.r) end)
end

local function Where(key)
	for _, e in ipairs(MyRoute:Entries()) do if e.key == key then return e.index end end
end

-- Stops put at the end of My Route, together: how many were not in it. words: a function told that number; nil says
-- nothing.
function ns.RouteAdd(stops, words)
	local keys = {}
	for _, stop in ipairs(stops) do
		if MyRoute:Add(stop) then
			local all = MyRoute:Entries()
			keys[#keys + 1] = all[#all].key
		end
	end
	if #keys > 0 then
		ns.Did(words(#keys), #keys == 1 and 'out of My Route again' or ('the %d stops out of My Route again'):format(#keys), function()
			for _, key in ipairs(keys) do MyRoute:Remove(Where(key)) end
		end)
	end
	return #keys
end
function ns.RouteRemove(index)
	local e = MyRoute:Entries()[index]
	local mine = ns.Base:Character()
	local stop = {}
	for k, v in pairs(mine and mine.route and mine.route[index] or {}) do stop[k] = v end
	if not e or not MyRoute:Remove(index) then return end
	local name = e.name or 'The stop'
	ns.Did(('%s is out of My Route.'):format(name), ('%s in My Route again'):format(name), function() MyRoute:Add(stop, index) end)
end
function ns.RouteMove(from, to)
	local e = MyRoute:Entries()[from]
	if not e or not MyRoute:Move(from, to) then return end
	local name = e.name or 'The stop'
	ns.Did(('%s is stop %d now.'):format(name, to), ('%s is stop %d again'):format(name, from), function()
		local at = Where(e.key)
		if at then MyRoute:Move(at, from) end
	end)
end

---------------------------------------------------------------------------
-- Where it is taken back from
---------------------------------------------------------------------------
ns.GlobeOn('key', function(what)
	if what ~= 'undo' then return false end
	ns.Undo()
	return true
end)
ns.GlobeOn('tools', function(root)
	local words = ns.UndoSays()
	if words then root:CreateButton(words, function() ns.Undo() end) end
end)

-- For the checks outside the game.
function ns.UndoState() return done end
