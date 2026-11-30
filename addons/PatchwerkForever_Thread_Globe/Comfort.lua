-- Globe (Thread): keeping the globe up while you play.
--
--   Fade While Moving   (off as it comes) while your character moves, the globe's window fades to let the
--                       world show through it, as the game's map can; it comes back when you stop. It still
--                       takes the mouse while faded.
--   Show The Globe While Held   a key binding: the globe is open while the key is held, and closes when it is
--                       let go (Core.lua)
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks

local FADED = 0.35                    -- how much of the window shows while you move
local EASE = 6                        -- how fast it fades and comes back (a second's share)

local moving = false
local shown = 1                       -- how much of the window shows now (by this file)

Marks.On('PLAYER_STARTED_MOVING', function() moving = true end)
Marks.On('PLAYER_STOPPED_MOVING', function() moving = false end)

ns.GlobeOn('frame', function(elapsed)
	-- (the opening's fade and the closing are Effects.lua's: left to them)
	if (ns.Closing and ns.Closing()) or (ns.EffectsState and ns.EffectsState().fading) then return end
	local want = (ns.Get('globeFade') and moving) and FADED or 1
	if math.abs(want - shown) < 0.005 and shown == want then return end
	local k = math.min(1, (elapsed or 0) * EASE)
	shown = shown + (want - shown) * k
	if math.abs(want - shown) < 0.01 then shown = want end
	local window = G.Frames()
	if window then window:SetAlpha(shown) end
end)

ns.GlobeOn('show', function() shown = 1 end)

-- For the checks outside the game.
function ns.ComfortState() return { moving = moving, shown = shown } end
