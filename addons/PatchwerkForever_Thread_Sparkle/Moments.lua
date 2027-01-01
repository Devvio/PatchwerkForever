-- Sparkle (Thread): the moments of a sparkle (1.7.0): how it leaves, the burst when you have gathered a
-- thing, and the ring that closes while you gather.
--
-- The sparkle hangs from the object's nameplate, and is gone with it at once. What is seen in these moments is
-- drawn by marks of their own, standing where the object was last seen on screen (ns.spot, in pixels).
-- Where the game keeps that place to itself, they are left out.
local _, ns = ...
if not ns.linked then return end

local LEAVE = 0.25            -- seconds a sparkle takes to fade out
local FRESH = 1               -- seconds: a place seen longer ago than this is not where the object is

local marks = {}              -- { ghost =, burst =, ring = }
ns.Moments = marks            -- (for the checks)

-- A mark of its own by its name, standing at the object's last place; nothing where that is not known.
local function Mark(name)
	local spot = ns.spot
	if not spot or GetTime() - spot.time > FRESH then return nil end
	local m = marks[name]
	if not m then
		m = ns.NewMark()
		marks[name] = m
	end
	local scale = UIParent:GetEffectiveScale()
	m:SetParent(UIParent)
	m:ClearAllPoints()
	m:SetPoint('CENTER', UIParent, 'BOTTOMLEFT', spot.x / scale, spot.y / scale)
	m.since = 0
	return m
end

---------------------------------------------------------------------------
-- It leaves softly
---------------------------------------------------------------------------
local function Leaving(self, elapsed)
	self.since = self.since + elapsed
	if self.since >= LEAVE then return self:Hide() end
	self:SetAlpha(ns.Fade(self.full * (1 - self.since / LEAVE)))
end

-- The sparkle has just gone: another like it takes its place and fades out.
function ns.Leave(live)
	local m = live.look and live.thing and Mark('ghost')
	if not m then return end
	m.time, m.Every = live.time, Leaving
	m.full = live:GetAlpha() * (live.age < 0.35 and live.age / 0.35 or 1)
	ns.Dress(m, live.look)
	m:SetAlpha(ns.Fade(m.full))
	m:Show()
end

-- It is back at once after all.
function ns.Unleave()
	if marks.ghost then marks.ghost:Hide() end
end

---------------------------------------------------------------------------
-- Burst When Gathered
---------------------------------------------------------------------------
-- A ring going out, and six lights flying from the middle and falling a little.
local BURST = 0.7             -- seconds
local RAYS = { 'a', 'b', 'c', 'd', 'e', 'f' }
local burst = { pieces = { { 'g', 'glow' }, { 'r', 'ring' }, { 'a', 'glint' }, { 'b', 'glint' }, { 'c', 'glint' }, { 'd', 'glint' }, { 'e', 'glint' }, { 'f', 'glint' } },
	white = { g = true },
	tick = function(m, p, _, s, a)
		local u = ns.Fade((m.since or 0) / BURST)
		local out, left = u * (2 - u), (1 - u) * (1 - u)
		p.g:SetSize(s * (0.3 + 0.4 * out), s * (0.3 + 0.4 * out))
		p.g:SetAlpha(ns.Fade(a * left))
		p.r:SetSize(s * (0.2 + 1.0 * out), s * (0.2 + 1.0 * out))
		p.r:SetAlpha(ns.Fade(a * 0.8 * left))
		for i, key in ipairs(RAYS) do
			local way = i * math.pi / 3 + 0.4
			p[key]:SetSize(s * (0.06 + 0.16 * (1 - u)), s * (0.06 + 0.16 * (1 - u)))
			p[key]:SetAlpha(ns.Fade(a * (1 - u * u)))
			p[key]:ClearAllPoints()
			p[key]:SetPoint('CENTER', m, 'CENTER', math.cos(way) * out * s * 0.6, math.sin(way) * out * s * 0.6 - u * u * s * 0.15)
		end
	end }
local function Bursting(self, elapsed)
	self.since = self.since + elapsed
	if self.since >= BURST then self:Hide() end
end

-- It was gathered (Sparkle.lua).
function ns.Burst(was)
	if not (ns.Get('sparkleBurst') and was and was.shown) or ns.Get('sparkleStill') or ns.Barred() then return end
	local m = Mark('burst')
	if not m then return end
	local look = ns.Look(was.kind)
	look.effect, look.def, look.bright, m.Every = 'burst', burst, 1, Bursting
	if was.first then look.size = look.size * 1.8 end
	ns.Dress(m, look)
	m.age = 1
	m:Show()
end

---------------------------------------------------------------------------
-- Show Gathering Progress
---------------------------------------------------------------------------
-- The cast's times are the game's (UnitCastingInfo, in milliseconds); where it keeps them secret, no ring.
local OPEN, SHUT = 1.5, 0.35  -- how wide the ring is at the start and the end, in sizes of the sparkle
local ring = { pieces = { { 'r', 'ring' } },
	tick = function(m, p, _, s, a)
		local u = ns.Fade((GetTime() - (m.from or 0)) / math.max(0.1, (m.to or 1) - (m.from or 0)))
		local wide = s * (OPEN + (SHUT - OPEN) * u)
		p.r:SetSize(wide, wide)
		p.r:SetAlpha(ns.Fade(a * (0.35 + 0.6 * u)))
	end }

-- A cast has begun on the thing pointed at; and the cast has ended.
function ns.Ring(was)
	if not (ns.Get('sparkleRing') and was and was.shown) then return end
	local info = rawget(_G, 'UnitCastingInfo')
	local ok, _, _, _, from, to = pcall(info or error, 'player')
	if not (ok and ns.Plain(from) and ns.Plain(to) and type(from) == 'number' and type(to) == 'number') then return end
	local m = Mark('ring')
	if not m then return end
	m.from, m.to = from / 1000, to / 1000
	local look = ns.Look(was.kind)
	look.effect, look.def, look.bright = 'progress', ring, 1
	ns.Dress(m, look)
	m.age = 1
	m:Show()
end
function ns.RingStop()
	if marks.ring then marks.ring:Hide() end
end
