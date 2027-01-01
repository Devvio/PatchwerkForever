-- Globe (Thread): long readings done a part at a time, so that the picture never stands still for one.
--
--     ns.Slowly(fn, Done)    fn is run over as many frames as it takes, while the globe is open; Done once it has ended
--     ns.Breathe(n)          said within fn for each thing read (n: for that many): a rest until the next frame after enough
--                            of them. Outside of fn it does nothing, so what is shared with the rest may say it too
--
-- One after the other, in the order they were asked for. What needs the answer says meanwhile that it is being read.
local _, ns = ...
if not (ns.linked and ns.G) then return end

local PART = 900                      -- things read in one frame (an answer of QuestieDB's each)
local jobs = {}
local running, read = false, 0
local ended = 0                       -- how many there were (for the checks)

function ns.Breathe(n)
	if not running then return end
	read = read + (n or 1)
	if read >= PART then coroutine.yield() end
end
function ns.Slowly(fn, Done) jobs[#jobs + 1] = { co = coroutine.create(fn), Done = Done } end

ns.GlobeOn('frame', function()
	local job = jobs[1]
	if not job then return end
	running, read = true, 0
	local ok, why = coroutine.resume(job.co)
	running = false
	if ok and coroutine.status(job.co) ~= 'dead' then return end
	table.remove(jobs, 1)
	ended = ended + 1
	if not ok then ns.Try('the globe', error, why, 0) end
	if job.Done then job.Done() end
	if ns.HereNow then ns.HereNow() end
end)

-- For the checks outside the game.
function ns.SlowlyLeft() return #jobs, ended end
