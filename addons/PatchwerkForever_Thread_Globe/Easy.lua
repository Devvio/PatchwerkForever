-- Globe (Thread): Easy To Read, in one click.
--
-- What makes the globe easier to read lies on four pages of options. Easy To Read sets all of it together: words and
-- marks larger, a dark plate behind every name, straight names, nothing that moves, and the ground without stains,
-- chart lines, candle shadows and night. It is no setting of its own: it is on while the settings are at least so. What
-- they were is kept, and one click puts back each that you have not changed since.
--
-- In the Show menu, on the first page of options, in How To Use The Globe, and by /globe easy.
local ADDON, ns = ...
if not ns.linked then return end

local max = math.max
local EASY = { globeTextSize = 135, globeMarkSize = 130, globeBold = true, globeNameEdge = 'plate', globeCurved = false, globeStill = true, globeFade = false,
	globeAge = false, globeChart = false, globeFxLight = false, globeNight = false, globeWeatherMove = false }

local function Wide(key, now) return type(now) == 'number' and max(now, EASY[key]) or EASY[key] end      -- (larger already: left so)

function ns.EasyOn()
	for key in pairs(EASY) do
		local now = ns.Get(key)
		if now ~= Wide(key, now) then return false end
	end
	return true
end

function ns.EasySet(on)
	local kept = ns.Kept()
	if on == ns.EasyOn() then return end
	if on then
		-- (as they were before it was first set: some of them changed since, it is set again over the rest)
		local was = {}
		for key in pairs(EASY) do
			local now = ns.Get(key)
			was[key] = now
			if now ~= Wide(key, now) then ns.Set(key, Wide(key, now)) end
		end
		kept.easy = was
		ns.Did('Easy To Read is on: larger words and marks, a dark plate behind names, a plain ground, and nothing moving.', 'the globe as it looked before',
			function() ns.EasySet(false) end)
	else
		local was = type(kept.easy) == 'table' and kept.easy or {}
		for key in pairs(EASY) do
			local now = ns.Get(key)
			if was[key] ~= nil and now ~= was[key] and now == Wide(key, was[key]) then ns.Set(key, was[key]) end
		end
		kept.easy = nil
		ns.Say('Easy To Read is off: the globe looks as it did before.')
	end
end
function ns.EasyFlip() ns.EasySet(not ns.EasyOn()) end
-- For its buttons: what a click does now.
function ns.EasyWords() return ns.EasyOn() and 'As It Was Before' or 'Easy To Read' end
ns.EASY = 'Larger words and marks, a dark plate behind names, a plain ground and nothing moving: set together with one click, and put back with another.'
