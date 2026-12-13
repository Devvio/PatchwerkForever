-- Routes (Thread): the order to do a zone's quests in.
--
-- Uses no game function, so the tools run it outside the game (lua_zone.py).
--
-- Each quest becomes steps: accept it, each of its objectives, hand it in. The order never breaks
-- these rules: a quest is accepted before its objectives and its objectives done before it is handed
-- in; a quest that follows another is accepted after that one is handed in; and you never carry more
-- quests than the log holds. Within the rules it is built by going to the nearest step next, then
-- improved by moving runs of steps to where they cost less walking. Distances are straight lines.
--
--     ns.ZonePlan.Clusters(spots)            the places a step can be done, at most six of them
--     ns.ZonePlan.Order(quests, start, room) -> steps, out
--         quests  { { id =, accept = spots (none: in your log already), turnin = spots,
--                     objectives = { { spots =, obj =, words = }, ... },
--                     before = { quests handed in first }, during = a quest accepted first }, ... }
--         start   { map, x, y }
--         room    how many more quests the log holds now
--         steps   { quest =, kind = 'accept' | 'complete' | 'turnin', obj =, words =, map =, x =, y = }
--         out     [quest] = true for those the order could not take in
-- A spot is { map, x, y }.
local ADDON, ns = ...

local sqrt, huge = math.sqrt, math.huge

local NEAR = 150              -- yards within which spots are one place
local PLACES = 6              -- places kept for one step
local ELSEWHERE = 30000       -- what going to another continent counts as, in yards
local PASSES = 8              -- times over the order, at most, looking for better
local RUN = 3                 -- steps moved together, at most

local Plan = {}
ns.ZonePlan = Plan

local function Far(am, ax, ay, bm, bx, by)
	if am ~= bm then return ELSEWHERE end
	return sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by))
end

function Plan.Clusters(spots)
	local found = {}
	for _, s in ipairs(spots or {}) do
		local into
		for _, c in ipairs(found) do
			if Far(c.map, c.x, c.y, s[1], s[2], s[3]) <= NEAR then into = c break end
		end
		if into then into.count = into.count + 1
		else found[#found + 1] = { map = s[1], x = s[2], y = s[3], count = 1, first = #found } end
	end
	table.sort(found, function(a, b)
		if a.count ~= b.count then return a.count > b.count end
		return a.first < b.first
	end)
	local out = {}
	for i = 1, math.min(#found, PLACES) do out[i] = { found[i].map, found[i].x, found[i].y } end
	return out
end

-- The steps of the quests, each knowing which steps must come before it (need).
local function Steps(quests)
	local all, accepts, turnins, out = {}, {}, {}, {}
	local byId = {}
	for _, q in ipairs(quests) do byId[q.id] = q end
	-- a quest with nowhere to go for one of its steps is left out
	for _, q in ipairs(quests) do
		local ok = q.turnin and #q.turnin > 0 and (not q.accept or #q.accept > 0)
		for _, o in ipairs(q.objectives or {}) do
			if not (o.spots and #o.spots > 0) then ok = false end
		end
		if not ok then out[q.id] = true end
	end
	-- and so is one that waits on a quest left out
	local changed = true
	while changed do
		changed = false
		for _, q in ipairs(quests) do
			if not out[q.id] then
				local lost = q.during and (not byId[q.during] or out[q.during])
				for _, b in ipairs(q.before or {}) do
					if not byId[b] or out[b] then lost = true end
				end
				if lost then out[q.id], changed = true, true end
			end
		end
	end
	local function Step(q, kind, spots, extra)
		local s = { quest = q.id, kind = kind, spots = spots, need = {}, load = 0 }
		if extra then s.obj, s.words = extra.obj, extra.words end
		all[#all + 1] = s
		return s
	end
	for _, q in ipairs(quests) do
		if not out[q.id] then
			local accept
			if q.accept then
				accept = Step(q, 'accept', q.accept)
				accept.load = 1
				accepts[q.id] = accept
			end
			local done = {}
			for _, o in ipairs(q.objectives or {}) do
				local s = Step(q, 'complete', o.spots, o)
				if accept then s.need[accept] = true end
				done[#done + 1] = s
			end
			local turnin = Step(q, 'turnin', q.turnin)
			turnin.load = -1
			if accept then turnin.need[accept] = true end
			for _, s in ipairs(done) do turnin.need[s] = true end
			turnins[q.id] = turnin
		end
	end
	for _, q in ipairs(quests) do
		local accept = accepts[q.id]
		if accept then
			for _, b in ipairs(q.before or {}) do
				if turnins[b] then accept.need[turnins[b]] = true end
			end
			if q.during and accepts[q.during] then accept.need[accepts[q.during]] = true end
		end
	end
	return all, out
end

-- The nearest step that can be done next, again and again.
local function Nearest(all, start, room)
	local order, done = {}, {}
	local map, x, y = start[1], start[2], start[3]
	local load = 0
	while #order < #all do
		local best, spot, far = nil, nil, huge
		for _, s in ipairs(all) do
			if not done[s] and (s.load <= 0 or load + s.load <= room) then
				local ready = true
				for other in pairs(s.need) do
					if not done[other] then ready = false break end
				end
				if ready then
					for _, p in ipairs(s.spots) do
						local d = Far(map, x, y, p[1], p[2], p[3])
						if d < far then best, spot, far = s, p, d end
					end
				end
			end
		end
		if not best then break end
		done[best] = true
		load = load + best.load
		map, x, y = spot[1], spot[2], spot[3]
		best.map, best.x, best.y = map, x, y
		order[#order + 1] = best
	end
	return order
end

local function Fits(order, room)
	local load = 0
	for _, s in ipairs(order) do
		load = load + s.load
		if s.load > 0 and load > room then return false end
	end
	return true
end

-- Moves runs of up to RUN steps to where they cost less, while the rules are kept.
local function Improve(order, start, room)
	local n = #order
	local from = { map = start[1], x = start[2], y = start[3] }
	local function D(a, b)
		if not b then return 0 end
		return Far(a.map, a.x, a.y, b.map, b.x, b.y)
	end
	for _ = 1, PASSES do
		local better = false
		for run = 1, RUN do
			local i = 1
			while i + run - 1 <= n do
				local j = i + run - 1
				local first, last = order[i], order[j]
				local before, after = order[i - 1] or from, order[j + 1]
				local saved = D(before, first) + D(last, after) - D(before, after)
				local target, gain = nil, 1
				if saved > 1 then
					-- earlier: between order[k - 1] and order[k]
					for k = i - 1, 1, -1 do
						local passed, blocked = order[k], false
						for m = i, j do
							if order[m].need[passed] then blocked = true break end
						end
						if blocked then break end
						local a = order[k - 1] or from
						local cost = D(a, first) + D(last, passed) - D(a, passed)
						if saved - cost > gain then target, gain = k, saved - cost end
					end
					-- later: between order[k] and order[k + 1]
					for k = j + 1, n do
						local passed, blocked = order[k], false
						for m = i, j do
							if passed.need[order[m]] then blocked = true break end
						end
						if blocked then break end
						local b = order[k + 1]
						local cost = D(passed, first) + D(last, b) - D(passed, b)
						if saved - cost > gain then target, gain = k + 1, saved - cost end
					end
				end
				if target then
					local try = {}
					for k = 1, n + 1 do
						if k == target then
							for m = i, j do try[#try + 1] = order[m] end
						end
						if order[k] and (k < i or k > j) then try[#try + 1] = order[k] end
					end
					if Fits(try, room) then
						for k = 1, n do order[k] = try[k] end
						better = true
					end
				end
				i = i + 1
			end
		end
		if not better then break end
	end
end

-- Each step's place chosen again, now that what comes before and after it is known.
local function Places(order, start)
	local map, x, y = start[1], start[2], start[3]
	for i, s in ipairs(order) do
		local after, far = order[i + 1], huge
		for _, p in ipairs(s.spots) do
			local d = Far(map, x, y, p[1], p[2], p[3])
			if after then d = d + Far(p[1], p[2], p[3], after.map, after.x, after.y) end
			if d < far then far, s.map, s.x, s.y = d, p[1], p[2], p[3] end
		end
		map, x, y = s.map, s.x, s.y
	end
end

function Plan.Order(quests, start, room)
	local all, out = Steps(quests)
	-- (the quests carried already have their place in the log: room is for the ones to accept)
	local free = math.max(0, room or 0)
	local order = Nearest(all, start, free)
	local taken = {}
	for _, s in ipairs(order) do taken[s] = true end
	for _, s in ipairs(all) do
		if not taken[s] then out[s.quest] = true end
	end
	Improve(order, start, free)
	Places(order, start)
	Improve(order, start, free)
	return order, out
end

-- The walking of an order, in yards (for the checks).
function Plan.Length(order, start)
	local map, x, y, total = start[1], start[2], start[3], 0
	for _, s in ipairs(order) do
		total = total + Far(map, x, y, s.map, s.x, s.y)
		map, x, y = s.map, s.x, s.y
	end
	return total
end
