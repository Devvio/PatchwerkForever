-- Sparkle (Thread): the moments of a sparkle (1.7.0): how it leaves.
--
-- The sparkle hangs from the object's nameplate, and is gone with it at once. What is seen in these moments is
-- drawn by marks of their own, standing where the object was last seen on screen (ns.spot, in pixels).
-- Where the game keeps that place to itself, they are left out.
local _, ns = ...
if not ns.linked then return end

local LEAVE = 0.25            -- seconds a sparkle takes to fade out
local FRESH = 1               -- seconds: a place seen longer ago than this is not where the object is

local marks = {}              -- { ghost = }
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
