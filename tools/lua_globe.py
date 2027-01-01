"""Globe (Thread), run outside the game: Patchwerk Forever and Globe (Thread) loaded into a stand-in for
the game (wowstub.lua), with what the globe needs added to it.

    python lua_globe.py

It reads what the globe drew through ns.GlobeState(): the pieces (their pictures, the part of them, where
their corners are seen) and the names. It checks the continent maps on parchment with their edges fading,
pieces cut where they cross the globe's edge (none folded), the names fading by zoom, Where I Am gliding
to a character at the Crossroads with the arrow turned the way they face, the ground fading in over the map
with the Crossroads' tile under the arrow (east to the right, south below), zooming toward the pointer,
a drag that carries on, a double-click zoom, the zones (the one under the pointer outlined and named, a
click fitting it in the picture, a right-click stepping back out), the ground (drawn where there is land,
fading out to sea, only the tiles in the picture looked at), the window (sized by its corner, full screen and
back, both remembered), Go To, keys and a gamepad's sticks (the middle of the picture their pointer), the
marks (a gamepad taken and given back; boats and zeppelins, the trail, flight points, herb and ore nodes, My
Route's stops and the map pin, with what Routes (Thread) offers made up here; quests, quests on offer, a guide's
steps, Next Mark, the Route button, Tracker (Thread)'s list left where it is kept), the quest log, a book that opens over the
globe (your quests under their heading and Dungeon Journal (Stitch)'s stops, a quest's page with its overview and
portrait, its menus, its keys, Reduce Motion), guild members and friends (counted by the
zone each is in, from the guild's club and the friends lists; the roster asked for no more often than the game
allows), the hand-made pieces (the ink pieces on the
sea, the whole brass ring (and its stand, when the ring's picture has one) in the picture when zoomed right
out, the globe lifted as far as that picture asks and the pointer still true), rares and treasures, the Show menu, other addons' pins (through the pin library, a
newer copy of it, and Questie's own), unexplored land (fog, clearing as it is discovered), the zones colored by level (a wash over each as
its levels become known, a key to the colors, what it costs), light and movement (candlelight by the game clock, the Maelstrom turning, cloud shadows, the ring from your place, the
opening and its sounds), aged paper (stains, and nearer the cracks and seams, gone by the ground), a city's and a battleground's own flat map with the marks on them, a guard's
directions, the map key (laid over the game's keys out of combat, a button on each map to the other, the game's
map asked for at a place), quest areas (each objective's area from QuestieDB's spots, shaded with a line round
it, turning and zooming with the map), and Minimap Pictures. How it looks, and how fast, only the game can say.
"""
import math
import os
import re

try:
    from lupa.lua51 import LuaRuntime, lua_type
except ImportError:
    from lupa import LuaRuntime, lua_type

HERE = os.path.dirname(os.path.abspath(__file__))
ADDONS = os.path.normpath(os.path.join(HERE, "..", "addons"))
BASE = "PatchwerkForever"
GLOBE = "PatchwerkForever_Thread_Globe"
TILE = 1600 / 3
EDGE = 32 * TILE
EYE = 4
LIMB = EYE / math.sqrt(EYE * EYE - 1)

# what the stand-in lacks for the globe: pictures whose corners move, masks, the mouse, world maps and names
MENUS = """
-- the game's menus: what was last opened is kept as a tree (STUB.menu), each entry { text, click, kids }
local function MenuNode(text, click)
    local node = { text = text, click = click, kids = {} }
    function node:CreateTitle(title) assert(type(title) == 'string') self.title = title end
    function node:CreateButton(label, fn)
        assert(type(label) == 'string' and (fn == nil or type(fn) == 'function'))
        local kid = MenuNode(label, fn)
        self.kids[#self.kids + 1] = kid
        return kid
    end
    function node:SetScrollMode(extent) assert(extent > 0) end
    function node:CreateRadio(label, isSelected, setSelected)
        assert(type(isSelected) == 'function' and type(setSelected) == 'function')
        local kid = self:CreateButton(label, setSelected)
        kid.selected = isSelected
        return kid
    end
    node.CreateCheckbox = node.CreateRadio
    return node
end
MenuUtil = { CreateContextMenu = function(owner, build)
    assert(owner and type(build) == 'function')
    STUB.menu = MenuNode('root')
    build(owner, STUB.menu)
end }
"""

MORE = r"""
STUB.cursor = { 0, 0 }
STUB.facing = 0
STUB.over = true                       -- (the pointer is over the globe's picture)
C_Map.GetAreaInfo = function(id) if id == 17 then return 'The Barrens' end end     -- (the game names this one only)
function GetCursorPosition() return STUB.cursor[1], STUB.cursor[2] end
function GetFramerate() return 60 end
function GetPlayerFacing() return STUB.facing end
-- (indoors or out, the dungeon you are in, the minimap's words; STUB.noPlace: the game does not say where you are)
function IsIndoors() return STUB.indoors == true end
function GetInstanceInfo() return 'A Dungeon', 'party', 1, 'Normal', 5, 0, false, STUB.instanceId end
function GetMinimapZoneText() return STUB.minimapZone or '' end
local placeOf = UnitPosition
function UnitPosition(unit) if STUB.noPlace then return nil end return placeOf(unit) end
UISpecialFrames = {}
local function Bendable(t)
    function t:SetVertexOffset(i, x, y)
        assert(i == 1 or i == 2 or i == 3 or i == 4, 'a corner out of range')
        assert(x == x and y == y and math.abs(x) < 1e7 and math.abs(y) < 1e7, 'a corner not a number')
    end
    function t:SetSize(w, h) assert(w > 0 and h > 0, 'a picture of no size') end
    function t:SetShown(on) if on then self:Show() else self:Hide() end end
    function t:SetSnapToPixelGrid(on) assert(on == false) end
    function t:SetTexelSnappingBias(b) assert(b == 0) end
    function t:AddMaskTexture(m)
        assert(m and m.mask and not (self.masks and self.masks[m]), 'a mask added twice')
        self.masks = self.masks or {}
        self.masks[m] = true
    end
    function t:RemoveMaskTexture(m)
        assert(m and m.mask and self.masks and self.masks[m], 'a mask taken off that was not on')
        self.masks[m] = nil
    end
    function t:SetDrawLayer(layer, sub)
        assert((layer == 'BACKGROUND' or layer == 'BORDER' or layer == 'ARTWORK' or layer == 'OVERLAY') and sub >= -8 and sub <= 7)
        self.layer, self.sub = layer, sub
    end
    function t:SetAtlas(name) assert(type(name) == 'string') self.atlas, self.icon = name, nil end
    function t:SetTexCoord(a, b, c, d, e, f, g, h)
        STUB.coords = (STUB.coords or 0) + 1
        if e ~= nil then
            -- (eight figures: each corner's own place in the picture, as a turned picture has)
            assert(a == a and b == b and c == c and d == d and e == e and f == f and g == g and h == h, 'a corner not a number')
            self.corners = { a, b, c, d, e, f, g, h }
        else
            -- (left and right may be the other way round: the picture turned to face the other way)
            assert(a and b and c and d and a ~= b and c < d, 'a part of no size')
            self.corners, self.part = nil, { a, b, c, d }
        end
    end
    local setTexture = t.SetTexture
    function t:SetTexture(file, wrapH, wrapV)
        assert(wrapH == nil or (wrapH == 'REPEAT' and wrapV == 'REPEAT'), 'a wrap this game lacks')
        self.wrap = wrapH
        setTexture(self, file)
    end
    -- (own: what SetAlpha itself was last given, whatever the colour's alpha has made of the picture's since)
    function t:SetAlpha(alpha) assert(alpha >= 0 and alpha <= 1, 'alpha out of range') self.alpha, self.own = alpha, alpha end
    function t:GetAlpha() return self.alpha or 1 end
    function t:SetRotation(angle) assert(angle == angle) self.rotation = angle end
    function t:SetDesaturated(on) assert(type(on) == 'boolean', 'desaturated or not, not said') self.desaturated = on end
    function t:SetVertexColor(r, g, b, a)
        assert(r and g and b and (a == nil or (a >= 0 and a <= 1)), 'a colour out of range') self.gradient = nil
        self.vertex = { r, g, b }
        -- (the alpha given with the colour: its own figure, times the picture's alpha; or, on a client that
        -- keeps one alpha for a picture (STUB.oneAlpha), the same figure as SetAlpha's, the later call winning)
        if a ~= nil then
            self.valpha = a
            if STUB.oneAlpha then self.alpha = a end
        end
    end
    function t:GetVertexColor()
        local v = self.vertex or { 1, 1, 1 }
        return v[1], v[2], v[3], 1
    end
    function t:SetGradient(how, from, to)
        assert((how == 'HORIZONTAL' or how == 'VERTICAL') and from.a and to.a, 'a gradient without its ends')
        assert(from.a >= 0 and from.a <= 1 and to.a >= 0 and to.a <= 1)
        self.gradient = { how, from.a, to.a }
    end
    return t
end
-- The game's own button, close button and scroll bar, as far as the fittings look at them (Fittings.lua).
local function Seen(t)
    function t:SetAlpha(alpha) assert(alpha >= 0 and alpha <= 1, 'alpha out of range') self.alpha = alpha end
    return t
end
STUB.templates.UIPanelButtonTemplate = function(b)
    b.Left, b.Middle, b.Right = Seen(b:CreateTexture()), Seen(b:CreateTexture()), Seen(b:CreateTexture())
    local lit = Seen(b:CreateTexture())
    function b:GetHighlightTexture() return lit end
    b.fonts = {}
    for _, how in ipairs({ 'SetNormalFontObject', 'SetHighlightFontObject', 'SetDisabledFontObject' }) do
        b[how] = function(self, font) assert(type(font) == 'table', 'not a font') self.fonts[how] = font end
    end
end
STUB.templates.UIPanelCloseButton = function(b)
    local normal, pushed, lit = Seen(b:CreateTexture()), Seen(b:CreateTexture()), Seen(b:CreateTexture())
    function b:GetNormalTexture() return normal end
    function b:GetPushedTexture() return pushed end
    function b:GetHighlightTexture() return lit end
end
do
    local scrolls = STUB.templates.UIPanelScrollFrameTemplate
    STUB.templates.UIPanelScrollFrameTemplate = function(frame)
        scrolls(frame)
        local bar = CreateFrame('Slider', nil, frame)
        local thumb, track = Seen(bar:CreateTexture()), Seen(bar:CreateTexture())
        local own = bar.CreateTexture
        bar.made = { thumb, track }
        function bar:CreateTexture(...) local t = own(self, ...) table.insert(self.made, t) return t end
        function bar:GetThumbTexture() return thumb end
        function bar:GetRegions() return unpack(self.made) end
        bar.ScrollUpButton, bar.ScrollDownButton = CreateFrame('Button', nil, bar), CreateFrame('Button', nil, bar)
        frame.ScrollBar = bar
    end
end
GameFontHighlight, GameFontDisable = GameFontHighlight or {}, GameFontDisable or {}
function CreateFont(name)
    local font = { name = name }
    function font:CopyFontObject(other) assert(type(other) == 'table') self.copied = other end
    function font:GetFont() return 'Fonts\\FRIZQT__.TTF', self.size or 12, '' end
    function font:SetFont(file, size) assert(file and size) self.size = size return true end
    function font:SetTextColor(r, g, b) assert(r and g and b) self.colour = { r, g, b } end
    function font:SetShadowColor(r, g, b, a) assert(r and g and b) end
    function font:SetShadowOffset(x, y) assert(x and y) end
    _G[name] = font
    return font
end
local made = CreateFrame
function CreateFrame(kind, name, parent, template)
    local f = made(kind, name, parent, template)
    if name then _G[name] = f end
    local create = f.CreateTexture
    function f:CreateTexture(...) return Bendable(create(self, ...)) end
    local fontString = f.CreateFontString
    function f:CreateFontString(...)
        local fs = fontString(self, ...)
        function fs:SetFontObject(font) assert(type(font) == 'string' or type(font) == 'table') self.fontObject = font end
        fs.SetShown = fs.SetShown or function(self, on) if on then self:Show() else self:Hide() end end
        return fs
    end
    function f:CreateMaskTexture()
        return { mask = true, SetTexture = function(_, path) assert(type(path) == 'string') end, SetAllPoints = function() end, SetPoint = function() end, SetSize = function() end }
    end
    for _, fn in ipairs({ 'SetClipsChildren', 'EnableMouseWheel', 'SetMovable', 'SetClampedToScreen', 'RegisterForDrag',
        'StartMoving', 'StopMovingOrSizing', 'SetResizable', 'SetResizeBounds', 'StartSizing', 'SetNormalTexture',
        'SetHighlightTexture', 'SetPushedTexture', 'EnableGamePadStick', 'EnableGamePadButton' }) do
        f[fn] = f[fn] or function() end
    end
    if kind == 'EditBox' then
        for _, fn in ipairs({ 'SetMultiLine', 'SetFontObject', 'HighlightText', 'SetFocus', 'ClearFocus', 'SetMaxLetters', 'SetFont', 'SetTextColor', 'SetShadowColor', 'SetShadowOffset' }) do
            f[fn] = f[fn] or function() end
        end
    end
    -- (as the game does: a frame hidden or shown runs its OnHide or OnShow)
    local hide, show = f.Hide, f.Show
    function f:Hide()
        local was = self.shown
        hide(self)
        if was and self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    function f:Show()
        local was = self.shown
        show(self)
        if not was and self.scripts.OnShow then self.scripts.OnShow(self) end
    end
    f.SetShown = function(self, on) if on then self:Show() else self:Hide() end end
    function f:SetHitRectInsets(l, r, t, b) assert(l and r and t and b) self.insets = { l, r, t, b } end
    function f:SetPropagateKeyboardInput(on) assert(type(on) == 'boolean') self.passes = on end
    function f:GetName() return name end
    function f:IsMouseOver() return STUB.over end
    return f
end
local uiCreate = UIParent.CreateTexture
function UIParent:CreateTexture(...) return Bendable(uiCreate(self, ...)) end
Enum = Enum or {}
Enum.UIMapType = Enum.UIMapType or { Continent = 2, Zone = 3 }
-- the two continents' world maps, as 12 pictures each (4 x 3, 256 square, 1002 x 668 used)
C_Map.GetMapArtLayers = function(id)
    if id == 1414 or id == 1415 then return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 } } end
    return {}
end
C_Map.GetMapArtLayerTextures = function(id, layer)
    assert(layer == 1)
    local out = {}
    for i = 1, 12 do out[i] = (id == 1414 and 9000 or 9100) + i end
    return out
end
local NAMES = { [1414] = 'Kalimdor', [1415] = 'Eastern Kingdoms', [1413] = 'The Barrens' }
local info = C_Map.GetMapInfo
C_Map.GetMapInfo = function(id) local i = info(id); i.name = NAMES[id]; return i end
C_Map.GetMapChildrenInfo = function(id, kind)
    if id == 947 then return { { mapID = 1414, name = 'Kalimdor' }, { mapID = 1415, name = 'Eastern Kingdoms' } } end
    if id == 1414 then assert(kind == Enum.UIMapType.Zone) return { { mapID = 1413, name = 'The Barrens' } } end
    return {}
end
-- marks: tooltips, the keys held, the map pin, flight points, who you are
STUB.tip = { lines = {} }
GameTooltip = {
    SetOwner = function(self, owner, anchor) assert(owner and type(anchor) == 'string') STUB.tip = { lines = {}, anchor = anchor } end,
    SetText = function(self, text) assert(type(text) == 'string') STUB.tip.title = text end,
    AddLine = function(self, text) assert(type(text) == 'string') table.insert(STUB.tip.lines, text) end,
    AddDoubleLine = function(self, a, b) assert(type(a) == 'string' and type(b) == 'string') table.insert(STUB.tip.lines, a .. ' | ' .. b) end,
    Show = function() STUB.tip.shown = true end,
    Hide = function() STUB.tip = { lines = {} } end,
}
STUB.ctrl, STUB.shift = false, false
function IsControlKeyDown() return STUB.ctrl end
function IsShiftKeyDown() return STUB.shift end
function IsModifiedClick(what) assert(what == 'CHATLINK' or what == 'QUESTWATCHTOGGLE') return STUB.shift end
ChatFrameUtil = { InsertLink = function(link) STUB.linked = link end }
function PlaySound(kit) assert(kit) end
SOUNDKIT = setmetatable({}, { __index = function() return 1 end })
local guid = UnitGUID
function UnitGUID(unit) if unit == 'player' then return 'Player-1-000A' end return guid(unit) end
local WORLD_MAPS = { [1414] = { 1, 17066.6, -19733.21, 12799.9, -11733.3 }, [1415] = { 0, 18171.97, -22569.21, 11176.34, -15973.34 },
    [1413] = { 1, 2622.92, -7510.41, 1612.49, -5143.75 } }
STUB.worldMaps = WORLD_MAPS
function STUB.ToMap(id, wx, wy)
    local m = WORLD_MAPS[id]
    return (m[2] - wy) / (m[2] - m[3]), (m[4] - wx) / (m[4] - m[5])
end
C_Map.GetMapPosFromWorldPos = function(continent, world, override)
    local id = override or (continent == 1 and 1414 or 1415)
    local x, y = STUB.ToMap(id, world:GetXY())
    return id, CreateVector2D(x, y)
end
C_Map.GetMapInfoAtPosition = function(id, x, y)
    assert(type(x) == 'number' and type(y) == 'number')
    if id == 1414 then
        local m = WORLD_MAPS[1414]
        local bx, by = STUB.ToMap(1413, m[4] - y * (m[4] - m[5]), m[2] - x * (m[2] - m[3]))
        if bx >= 0 and bx <= 1 and by >= 0 and by <= 1 then return { mapID = 1413, name = 'The Barrens' } end
    end
    return { mapID = id }
end
C_Map.CanSetUserWaypointOnMap = function(id) return STUB.noPinOn ~= id end
C_Map.SetUserWaypoint = function(point)
    assert(type(point.uiMapID) == 'number' and point.position.GetXY, 'not a map point')
    STUB.pin = point
    STUB.Fire('USER_WAYPOINT_UPDATED')
end
C_Map.ClearUserWaypoint = function() STUB.pin = nil; STUB.Fire('USER_WAYPOINT_UPDATED') end
C_Map.GetUserWaypointHyperlink = function() return STUB.pin and '|Hworldmap:1413:5000:5000|h[Map Pin Location]|h' or nil end
C_SuperTrack.IsSuperTrackingUserWaypoint = function() return STUB.tracked == true end
C_SuperTrack.SetSuperTrackedUserWaypoint = function(on)
    assert(type(on) == 'boolean')
    STUB.tracked = on
    STUB.Fire('SUPER_TRACKING_CHANGED')
end
-- the quest log (one heading, then the quests of STUB.questOrder), quests on offer, a guide and a side list
STUB.questOrder, STUB.offers = {}, {}
C_QuestLog.GetNumQuestLogEntries = function() return #STUB.questOrder + 1 end
C_QuestLog.GetInfo = function(i)
    if i == 1 then return { isHeader = true, title = 'The Barrens' } end
    local id = STUB.questOrder[i - 1]
    local q = id and STUB.quests[id]
    if q then return { questID = id, title = q.title, isHeader = false, isHidden = false } end
end
C_QuestLog.IsComplete = function(id) return STUB.quests[id] and STUB.quests[id].done or false end
C_QuestLog.GetQuestObjectives = function(id) return STUB.quests[id] and STUB.quests[id].objectives or {} end
C_SuperTrack.SetSuperTrackedQuestID = function(id) STUB.focus = id end
C_QuestLine = {
    RequestQuestLinesForMap = function(id) STUB.offersAsked = id end,
    GetAvailableQuestLines = function(id) return STUB.offers[id] or {} end,
}
function STUB.OfferAt(zone, id, name, wx, wy, held)
    local x, y = STUB.ToMap(zone, wx, wy)
    STUB.offers[zone] = STUB.offers[zone] or {}
    table.insert(STUB.offers[zone], { questID = id, questName = name, x = x, y = y, startMapID = zone, inProgress = held or false })
end
STUB.taxi = {}
C_TaxiMap = { GetTaxiNodesForMap = function(id) assert(type(id) == 'number') return STUB.taxi[id] or {} end }
function STUB.TaxiAt(id, nodeID, name, wx, wy, faction, unknown, atlas)
    local x, y = STUB.ToMap(id, wx, wy)
    STUB.taxi[id] = STUB.taxi[id] or {}
    table.insert(STUB.taxi[id], { nodeID = nodeID, name = name, position = CreateVector2D(x, y), faction = faction,
        isUndiscovered = unknown, atlasName = atlas, textureKit = '' })
end
C_Texture = { GetAtlasInfo = function(name) if STUB.atlases and STUB.atlases[name] then return { width = 16, height = 16 } end end }
STUB.atlases = { TaxiNode_Known = true }
function CreateColor(r, g, b, a)
    return { r = r, g = g, b = b, a = a, SetRGBA = function(self, r, g, b, a) self.r, self.g, self.b, self.a = r, g, b, a end }
end
-- places, your death, your group, a zone's levels, coordinates
STUB.pois, STUB.entrances, STUB.group, STUB.dead, STUB.raid, STUB.level = {}, {}, {}, false, false, 20
C_AreaPoiInfo = {
    GetAreaPOIForMap = function(id)
        local out = {}
        for poi in pairs(STUB.pois[id] or {}) do out[#out + 1] = poi end
        table.sort(out)
        return out
    end,
    GetAreaPOIInfo = function(id, poi) return STUB.pois[id] and STUB.pois[id][poi] end,
}
-- a guard's directions, and a battleground's flags and vehicles
STUB.gossip, STUB.flags, STUB.vehicles = {}, {}, {}
C_GossipInfo = {
    GetPoiForUiMapID = function(id) return STUB.gossip[id] and 7 or nil end,
    GetPoiInfo = function(id, poi) return poi == 7 and STUB.gossip[id] or nil end,
}
function GetNumBattlefieldFlagPositions() return #STUB.flags end
C_PvP = {
    GetBattlefieldFlagPosition = function(i, id)
        local f = STUB.flags[i]
        if f and f[1] == id then return f[2], f[3], f[4] end
        return nil, nil, 0
    end,
    GetBattlefieldVehicles = function(id) return STUB.vehicles[id] or {} end,
}
function STUB.PoiAt(zone, id, name, wx, wy, textureIndex, atlas, description)
    local x, y = STUB.ToMap(zone, wx, wy)
    STUB.pois[zone] = STUB.pois[zone] or {}
    STUB.pois[zone][id] = { areaPoiID = id, name = name, position = CreateVector2D(x, y), textureIndex = textureIndex,
        atlasName = atlas, description = description }
end
function STUB.EntranceAt(zone, id, name, wx, wy, atlas)
    local x, y = STUB.ToMap(zone, wx, wy)
    STUB.entrances[zone] = STUB.entrances[zone] or {}
    table.insert(STUB.entrances[zone], { areaPoiID = id, name = name, position = CreateVector2D(x, y), atlasName = atlas,
        journalInstanceID = id })
end
C_Minimap = { GetPOITextureCoords = function(i)
    assert(type(i) == 'number')
    return (i % 16) / 16, (i % 16 + 1) / 16, 0.25, 0.3125
end }
C_EncounterJournal = { GetDungeonEntrancesForMap = function(id) return STUB.entrances[id] or {} end }
local function Lies(what)
    return function(id)
        local c = STUB[what]
        if c and c.ui == id then return CreateVector2D(STUB.ToMap(id, c.x, c.y)) end
    end
end
C_DeathInfo = { GetCorpseMapPosition = Lies('corpse'), GetDeathReleasePosition = Lies('release') }
STUB.secret = {}
function issecretvalue(v) return v == STUB.secret end
function UnitIsDeadOrGhost(unit)
    if unit == 'player' then return STUB.dead end
    return STUB.group[unit] and STUB.group[unit].dead or false
end
function IsInGroup() return next(STUB.group) ~= nil end
function IsInRaid() return STUB.raid end
function GetNumGroupMembers() local n = 0 for _ in pairs(STUB.group) do n = n + 1 end return n end
local exists, isUnit, position, unitName = UnitExists, UnitIsUnit, UnitPosition, UnitName
function UnitExists(unit) if STUB.group[unit] then return true end return exists(unit) end
function UnitIsUnit(a, b) if STUB.group[a] then return STUB.group[a].me == true and b == 'player' end return isUnit(a, b) end
function UnitPosition(unit)
    local m = STUB.group[unit]
    if m then return m.x, m.y, 0, m.map end
    if unit ~= 'player' then return nil end
    return position(unit)
end
function UnitName(unit) if STUB.group[unit] then return STUB.group[unit].name end return unitName(unit) end
function UnitClass(unit) local m = STUB.group[unit] if m then return m.className, m.class end return 'Warrior', 'WARRIOR' end
RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 }, WARRIOR = { r = 0.78, g = 0.61, b = 0.43 } }
function UnitLevel(unit) assert(unit == 'player') return STUB.level end
function GetQuestDifficultyColor(level)
    local d = level - STUB.level
    if d >= 5 then return { r = 1, g = 0.1, b = 0.1 } end
    if d >= 3 then return { r = 1, g = 0.5, b = 0.25 } end
    if d >= -2 then return { r = 1, g = 0.82, b = 0 } end
    if d >= -8 then return { r = 0.25, g = 0.75, b = 0.25 } end
    return { r = 0.5, g = 0.5, b = 0.5 }
end
C_Map.GetMapLevels = function(id) if id == 1413 then return 10, 25, 0, 0 end return 0, 0, 0, 0 end
C_Map.GetPlayerMapPosition = function(id, unit)
    local who = unit == 'player' and STUB.player or STUB.group[unit]
    assert(who, 'no such unit')
    if not (who.x and WORLD_MAPS[id] and WORLD_MAPS[id][1] == who.map) then return nil end
    return CreateVector2D(STUB.ToMap(id, who.x, who.y))
end
-- a city's own map (Orgrimmar) and a battleground's (Warsong Gulch, a world of its own), 12 pictures each
WORLD_MAPS[1454] = { 1, -3680.6, -5083.2, 2273.3, 1338.5 }
WORLD_MAPS[1460] = { 489, 2041.7, 895.8, 2087.5, 1323.6 }
NAMES[1454], NAMES[1460] = 'Orgrimmar', 'Warsong Gulch'
NAMES[1426], NAMES[1429], NAMES[1436] = 'Dun Morogh', 'Elwynn Forest', 'Westfall'      -- (three zones' own maps)
local layers, pictures = C_Map.GetMapArtLayers, C_Map.GetMapArtLayerTextures
C_Map.GetMapArtLayers = function(id)
    if id == 1454 or id == 1460 then return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 } } end
    return layers(id)
end
C_Map.GetMapArtLayerTextures = function(id, layer)
    if id == 1454 or id == 1460 then
        local out = {}
        for i = 1, 12 do out[i] = (id == 1454 and 9200 or 9300) + i end
        return out
    end
    if id ~= 1414 and id ~= 1415 then return {} end
    return pictures(id, layer)
end
C_Map.GetWorldPosFromMapPos = function(id, pos)
    local m = WORLD_MAPS[id]
    if not m then error('no such map ' .. tostring(id)) end
    return m[1], CreateVector2D(m[4] - pos.y * (m[4] - m[5]), m[2] - pos.x * (m[2] - m[3]))
end
local best = C_Map.GetBestMapForUnit
C_Map.GetBestMapForUnit = function(unit) return STUB.bestMap or best(unit) end
C_Map.IsCityMap = function(id) return id == 1454 end
-- what you have discovered: by a zone's map, the pieces of its picture (where each lies on it)
STUB.explored, STUB.artOf = nil, {}
C_Map.GetMapArtID = function(id) return STUB.artOf[id] end
C_MapExplorationInfo = { GetExploredMapTextures = function(id)
    assert(type(id) == 'number')
    -- (as the game: no list at all for a zone with nothing discovered in it, one you have never entered)
    if not STUB.explored or not STUB.explored[id] or #STUB.explored[id] == 0 then return nil end
    local out = {}
    for _, at in ipairs(STUB.explored[id] or {}) do out[#out + 1] = { offsetX = at[1], offsetY = at[2], fileDataIDs = {} } end
    return out
end }
-- what the game marks only while it is near (rare creatures, treasures)
STUB.vignettes = {}
C_VignetteInfo = {
    GetVignettes = function()
        local out = {}
        for guid in pairs(STUB.vignettes) do out[#out + 1] = guid end
        table.sort(out)
        return out
    end,
    GetVignetteInfo = function(guid) return STUB.vignettes[guid] and STUB.vignettes[guid].info end,
    GetVignettePosition = function(guid, id)
        local v = STUB.vignettes[guid]
        if not (v and WORLD_MAPS[id] and WORLD_MAPS[id][1] == v.map) then return nil end
        return CreateVector2D(STUB.ToMap(id, v.x, v.y))
    end,
}
-- the game's clock, sounds counted, another addon's tooltip
STUB.hour, STUB.sounds = 12, 0
function GetGameTime() return STUB.hour, 0 end
function PlaySound(kit) assert(kit) STUB.sounds = STUB.sounds + 1 end
local setOwner = GameTooltip.SetOwner
GameTooltip.SetOwner = function(self, owner, anchor) setOwner(self, owner, anchor) STUB.tip.owner = owner end
GameTooltip.IsOwned = function(self, owner) return STUB.tip.owner == owner end
GameTooltip.SetAnchorType = function(self, anchor) assert(type(anchor) == 'string') STUB.tip.anchor = anchor end
GameTooltip.ClearAllPoints = function() end
GameTooltip.SetPoint = function(self, point, to) assert(to) STUB.tip.at = to end
-- following a function that is someone else's
hooksecurefunc = hooksecurefunc or function(a, b, c)
    local t, name, fn = _G, a, b
    if type(a) == 'table' then t, name, fn = a, b, c end
    local was = t[name]
    assert(type(was) == 'function' and type(fn) == 'function', 'nothing to follow: ' .. tostring(name))
    t[name] = function(...)
        local out = { was(...) }
        fn(...)
        return unpack(out)
    end
end
-- the game's own world map, and the keys bound to it
STUB.overrides, STUB.bound = {}, { 'M', 'PADBACK' }
function GetBindingKey(what) assert(what == 'TOGGLEWORLDMAP') return unpack(STUB.bound) end
function SetOverrideBindingClick(owner, priority, key, button)
    assert(owner and priority == true and type(key) == 'string' and _G[button], 'not a binding the game would take')
    assert(not InCombatLockdown(), 'a binding set in combat')
    STUB.overrides[key] = button
end
function ClearOverrideBindings(owner) assert(owner and not InCombatLockdown(), 'bindings cleared in combat') STUB.overrides = {} end
WorldMapFrame:Hide()
WorldMapFrame.BorderFrame = CreateFrame('Frame')
function WorldMapFrame:GetObjectType() return 'Frame' end
function ToggleWorldMap() if WorldMapFrame.shown then WorldMapFrame:Hide() else WorldMapFrame:Show() end end
function OpenWorldMap(id) WorldMapFrame.mapID = id; WorldMapFrame:Show() end
function HideUIPanel(frame) frame:Hide() end
"""

# what the stand-in lacks for the zones' levels by map, the guild's members and the friends lists
KNOWN = r"""
-- a zone map's levels: STUB.mapLevels[id] = { least, most } (else as before); STUB.levelsMute: the game
-- answers nothing ('secret': with numbers an addon may not read)
local mapLevels = C_Map.GetMapLevels
STUB.mapLevels, STUB.levelAsks, STUB.levelsMute = {}, 0, false
C_Map.GetMapLevels = function(id)
    assert(type(id) == 'number', 'levels asked of no map')
    STUB.levelAsks = STUB.levelAsks + 1
    if STUB.levelsMute == 'secret' then return STUB.secret, STUB.secret, 0, 0 end
    if STUB.levelsMute then return nil end
    local l = STUB.mapLevels[id]
    if l then return l[1], l[2], 0, 0 end
    return mapLevels(id)
end
QuestDifficultyColors = { impossible = { r = 1, g = 0.1, b = 0.1 }, verydifficult = { r = 1, g = 0.5, b = 0.25 },
    difficult = { r = 1, g = 0.82, b = 0 }, standard = { r = 0.25, g = 0.75, b = 0.25 }, trivial = { r = 0.5, g = 0.5, b = 0.5 } }
-- the guild (a club, as the game keeps it), the friends list and the Battle.net friends
STUB.inGuild, STUB.guild, STUB.friends, STUB.bnet, STUB.rosterAsks, STUB.friendAsks = true, {}, {}, {}, {}, 0
Enum.ClubMemberPresence = { Unknown = 0, Online = 1, OnlineMobile = 2, Offline = 3, Away = 4, Busy = 5 }
C_Club = {
    GetGuildClubId = function() return STUB.inGuild and 'club-7' or nil end,
    GetClubMembers = function(id)
        assert(id == 'club-7', 'members asked of no club')
        local out = {}
        for i in ipairs(STUB.guild) do out[i] = 100 + i end
        return out
    end,
    GetMemberInfo = function(id, member) assert(id == 'club-7' and type(member) == 'number') return STUB.guild[member - 100] end,
}
C_GuildInfo = { GuildRoster = function()
    assert(PatchwerkForever_Thread_GlobeWindow and PatchwerkForever_Thread_GlobeWindow.shown, 'the roster asked for with the globe closed')
    table.insert(STUB.rosterAsks, STUB.time)
end }
function IsInGuild() return STUB.inGuild end
C_FriendList = {
    GetNumFriends = function() return #STUB.friends end,
    GetFriendInfoByIndex = function(i) return STUB.friends[i] end,
    ShowFriends = function() STUB.friendAsks = STUB.friendAsks + 1 end,
}
function BNGetNumFriends() return #STUB.bnet, 0 end
C_BattleNet = { GetFriendAccountInfo = function(i) return STUB.bnet[i] end }
BNET_CLIENT_WOW, WOW_PROJECT_ID = 'WoW', 99
C_CreatureInfo = { GetClassInfo = function(id)
    local file = ({ [1] = 'WARRIOR', [8] = 'MAGE' })[id]
    return file and { classID = id, classFile = file, className = file } or nil
end }
LOCALIZED_CLASS_NAMES_MALE = { MAGE = 'Mage', WARRIOR = 'Warrior' }
"""

# what the stand-in lacks for Globe 1.3.0: frames' children, letters that turn, Alt, the hearthstone, the date and the
# calendar, addon messages, screenshots, a flight master's map and flying
NEWER = r"""
STUB.fontStrings, STUB.alt, STUB.sent, STUB.shots, STUB.chatOpened = {}, false, {}, 0, nil
STUB.prefixes, STUB.told, STUB.refused = {}, {}, 0       -- (the prefixes registered; each message sent with its channel)
local made2 = CreateFrame
function CreateFrame(kind, name, parent, template)
    local f = made2(kind, name, parent, template)
    if parent then
        parent.kids = parent.kids or {}
        table.insert(parent.kids, f)
    end
    function f:GetChildren() return unpack(self.kids or {}) end
    -- (one box is written in at a time; it is told when it begins and when it ends)
    function f:HasFocus() return STUB.writes == self end
    function f:ClearFocus()
        if STUB.writes ~= self then return end
        STUB.writes = nil
        if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end
    end
    function f:SetFocus()
        if STUB.writes == self then return end
        if STUB.writes then STUB.writes:ClearFocus() end
        STUB.writes = self
        if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end
    end
    f.SetScale = f.SetScale or function(self, s) assert(s > 0) self.scale = s end
    f.SetText = f.SetText or function(self, text) self.text = text end
    local fsMake = f.CreateFontString
    function f:CreateFontString(...)
        local fs = fsMake(self, ...)
        function fs:SetRotation(a) assert(a == a, 'a turn not a number') self.rotation = a end
        function fs:GetStringWidth() return 8 * #(self.text or '') end
        STUB.fontStrings[#STUB.fontStrings + 1] = fs
        return fs
    end
    return f
end
function IsAltKeyDown() return STUB.alt end
STUB.bind, STUB.hearth = nil, { 0, 0 }
function GetBindLocation() return STUB.bind end
C_Container = { GetItemCooldown = function(id) assert(id == 6948) return STUB.hearth[1], STUB.hearth[2], 1 end }
STUB.date, STUB.holiday = nil, nil
C_DateAndTime = { GetCurrentCalendarTime = function() return STUB.date end,
    IsDayTime = function() return STUB.day end }           -- (nil: a game client that does not say)
C_Weather = { GetCurrentWeather = function() return STUB.weather end }
C_Calendar = {
    OpenCalendar = function() STUB.calendarOpened = true end,
    GetNumDayEvents = function(offset, day) assert(offset == 0 and type(day) == 'number') return STUB.holiday and 1 or 0 end,
    GetDayEvent = function(offset, day, i) return STUB.holiday and { title = STUB.holiday } or nil end,
}
C_ChatInfo = {
    RegisterAddonMessagePrefix = function(prefix) assert(#prefix <= 16) STUB.prefixes[prefix] = true end,
    SendAddonMessage = function(prefix, text, channel)
        local can = channel == 'PARTY' or channel == 'RAID' or channel == 'INSTANCE_CHAT' or (channel == 'GUILD' and text:sub(1, 2) == 'W:')
        if not (STUB.prefixes[prefix] and prefix ~= 'WTRF' and #text <= 255 and can) then
            STUB.refused = STUB.refused + 1          -- (the addon sends under pcall: counted, and looked at by the checks)
            error('a message the game would not send')
        end
        if STUB.takes then
            if STUB.takes == 0 then return 3 end                 -- (too many at once: held back)
            STUB.takes = STUB.takes - 1
        end
        table.insert(STUB.sent, text)
        table.insert(STUB.told, channel .. ' ' .. text)
        return 0
    end,
}
function Screenshot() STUB.shots = STUB.shots + 1 end
function GetServerTime() return math.floor(STUB.time) end
date = os.date
time = function() return math.floor(STUB.time) end
function ChatFrame_OpenChat(text) STUB.chatOpened = text end
STUB.master, STUB.taxiMap, STUB.taken = {}, nil, nil
function GetTaxiMapID() return STUB.taxiMap end
C_TaxiMap.GetAllTaxiNodes = function(id) assert(id == STUB.taxiMap) return STUB.master end
function TaxiNodeCost(slot) return 120 end
function GetCoinTextureString(cost) return cost .. 'c' end
function TakeTaxiNode(slot) STUB.taken = slot end
"""

TRAILS = r"""
STUB.crossings = {
    { id = 241, kind = 'boat', sides = 'AH', wait = 172,
        stops = { { map = 1, name = 'Ratchet', x = -1005.6, y = -3841.6 }, { map = 0, name = 'Booty Bay', x = -14277.7, y = 582.9 } },
        rides = {
            { from = 1, to = 2, secs = 108, legs = {
                { map = 1, points = { { -1006, -3842 }, { -1209, -4534 }, { -1867, -5197 } } },
                { map = 0, points = { { -14336, 1558 }, { -14278, 583 } } } } },
            { from = 2, to = 1, secs = 116, legs = {} } } },
    { id = 292, kind = 'boat', sides = 'A', wait = 158,
        stops = { { map = 0, name = 'Menethil Harbor', x = -3905.2, y = -585.8 }, { map = 1, name = 'Theramore', x = -4016.4, y = -4740.6 } },
        rides = { { from = 1, to = 2, secs = 96, legs = { { map = 1, points = { { -4301, -5732 }, { -4016, -4741 } } } } },
            { from = 2, to = 1, secs = 100, legs = {} } } },
    { id = 285, kind = 'zeppelin', sides = 'H', wait = 142,
        stops = { { map = 0, name = "Grom'gol", x = -12464, y = 231.6 }, { map = 1, name = 'Orgrimmar', x = 1360.9, y = -4631.3 } },
        rides = { { from = 1, to = 2, secs = 96, legs = { { map = 0, points = { { -12464, 232 }, { -12603, 1010 } } },
                { map = 1, points = { { 1132, -5493 }, { 1361, -4631 } } } } },
            { from = 2, to = 1, secs = 69, legs = {} } } },
    { id = 11616, kind = 'boat', sides = 'A', wait = 150,
        stops = { { map = 1, name = 'Auberdine', x = 6548, y = 942 }, { map = 0, name = 'Stormwind', x = -8654, y = 1344 } },
        rides = { { from = 1, to = 2, secs = 200, legs = {} }, { from = 2, to = 1, secs = 200, legs = {} } } },
    { id = 369, kind = 'tram', sides = 'A', wait = 30,
        stops = { { map = 0, name = 'Stormwind', x = -8346.5, y = 514 }, { map = 0, name = 'Ironforge', x = -4840.3, y = -1330.5 } },
        rides = { { from = 1, to = 2, secs = 90, legs = { { map = 0, points = { { -8346, 514 }, { -6593, -408 }, { -4840, -1330 } } } } },
            { from = 2, to = 1, secs = 90, legs = {} } } },
}
STUB.lifts = { { map = 1, x = -4652, y = -1846, name = 'The Great Lift' }, { map = 1, x = -1308, y = 167 } }
STUB.trailList = {}
STUB.nodes = { { 1, -600, -2750, 'Peacebloom', 133939, 'h' }, { 1, -470, -2500, 'Copper Vein', 134566, 'o' },
    { 1, -3000, -3000, 'Far Herb', 133939, 'h' } }
STUB.nodeAsks = 0
PatchwerkForever.Trails:Offer({
    List = function() return STUB.trailList end,
    Crossings = function() return STUB.crossings end,
    Lifts = function() return STUB.lifts end,
    Flights = function() return STUB.flightLinks or {} end,
    NodesAround = function(map, x, y, reach, fn)
        STUB.nodeAsks = STUB.nodeAsks + 1
        for _, n in ipairs(STUB.nodes) do
            if n[1] == map and (n[2] - x) ^ 2 + (n[3] - y) ^ 2 <= reach * reach then fn(n[2], n[3], n[4], n[5], n[6]) end
        end
    end,
})
"""
GUIDES = r"""
PatchwerkForever.Guides:Register('fake', { name = 'Fake Guide', Read = function(count)
    if not STUB.guideOn then return nil end
    return { source = 'fake', reader = 'Fake Guide', index = 4, total = 9, kind = 'complete', key = 'k',
        lines = { { text = 'Kill 8 Plainstriders', done = false }, { text = 'Loot their beaks', done = true } }, map = 1, x = -700, y = -2700,
        ahead = { { index = 5, kind = 'turnin', lines = { { text = 'Turn in Plainstrider Menace' } }, map = 1, x = -1500, y = -2400 } },
        after = {} }
end })
PatchwerkForever.Guides:Register('side', { name = 'Dungeon Journal', Side = function() return true end, Read = function(count)
    if not STUB.sideOn then return nil end
    return { source = 'side', reader = 'Dungeon Journal', side = true, index = 1, total = 2, kind = 'accept', key = 's',
        lines = { { text = 'Pick up Leaders of the Fang' } }, map = 1, x = -1700, y = -3500, ahead = {}, after = {} }
end })
"""
ROUTE = r"""
STUB.trailList = {
    { follow = true, alpha = 0.95, last = { map = 0, x = -14278, y = 583 }, pieces = {
        { map = 1, how = 'walk', r = 1, g = 0.8, b = 0.2, alpha = 0.95, points = { { -442, -2598 }, { -700, -3200 }, { -1006, -3842 } } },
        { map = 1, how = 'ride', r = 0.3, g = 0.6, b = 1, alpha = 0.95, points = { { -1006, -3842 }, { -1867, -5197 } } },
        { map = 0, how = 'ride', r = 0.3, g = 0.6, b = 1, alpha = 0.95, points = { { -14336, 1558 }, { -14278, 583 } } },
    } },
    { follow = false, alpha = 0.45, last = { map = 1, x = 1677, y = -4315 }, pieces = {
        { map = 1, how = 'fly', r = 0.6, g = 1, b = 0.6, alpha = 0.45, points = { { -442, -2598 }, { 1677, -4315 } } },
    } },
}
PatchwerkForever.Trails:Changed()
"""


# the globe's own tooltip (Tip.lua), told to the same record as the game's
TIP = """
    local ns = ...
    local tip = ns.TipState().frame
    local text, add, show, hide = tip.SetText, tip.AddLine, tip.Show, tip.Hide
    function tip:SetText(words, ...) assert(type(words) == 'string') STUB.tip = { title = words, lines = {} } return text(self, words, ...) end
    function tip:AddLine(words, ...) assert(type(words) == 'string') table.insert(STUB.tip.lines, words) return add(self, words, ...) end
    function tip:Show() STUB.tip.shown, STUB.tip.at = true, ns.TipState().at return show(self) end
    function tip:Hide() STUB.tip = { lines = {} } return hide(self) end
"""


def toc_files(folder, name):
    for line in open(os.path.join(folder, name + ".toc"), encoding="utf-8"):
        line = line.strip()
        if line.endswith(".lua"):
            yield os.path.join(folder, *line.split("\\"))


def tip_says(m, does=True):
    """What a mark's tooltip says of it: what it is, its lines, what a click does."""
    out = [m.what] if m.what else []
    for part in (m.lines, m.does) if does else (m.lines,):
        part = part(m) if lua_type(part) == "function" else part
        out += [part[k] for k in sorted(part, key=str)] if part else []
    return out


def main():
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(open(os.path.join(HERE, "wowstub.lua"), encoding="utf-8").read())
    lua.execute(MORE)
    lua.execute(MENUS)
    lua.execute(KNOWN)
    lua.execute(NEWER)
    meta = {}
    for addon in (BASE, GLOBE):
        meta[addon] = {}
        for line in open(os.path.join(ADDONS, addon, addon + ".toc"), encoding="utf-8"):
            if line.startswith("## ") and ":" in line:
                key, value = line[3:].split(":", 1)
                meta[addon][key.strip()] = value.strip()
    lua.globals().C_AddOns.GetAddOnMetadata = lambda name, field: meta.get(name, {}).get(field)
    lua.execute("""
        function print(...)
            local out = {}
            for i = 1, select('#', ...) do out[#out + 1] = tostring((select(i, ...))) end
            STUB.messages[#STUB.messages + 1] = table.concat(out, ' ')
        end
        tinsert = table.insert
    """)
    load = lua.eval("function(code, name, addon, ns) return assert(loadstring(code, name))(addon, ns) end")
    stub = lua.globals().STUB
    G = lua.globals()
    tables = {}
    for addon in (BASE, GLOBE):
        tables[addon] = lua.table()
        for path in toc_files(os.path.join(ADDONS, addon), addon):
            load(open(path, encoding="utf-8").read(), "@" + addon + "/" + os.path.basename(path), addon, tables[addon])
        stub.Fire("ADDON_LOADED", addon)
    ns = tables[GLOBE]
    lua.execute(TIP, ns)
    assert ns.linked, "the globe did not join the base"
    said = [0]

    def chat():
        new = list(stub.messages.values())[said[0]:]
        said[0] += len(new)
        for text in new:
            print("      chat: " + text)
        problems = [t for t in new if "a problem" in t.lower() or "error" in t.lower()]
        assert not problems, problems
        return " / ".join(new)

    def frames(n=3, step=0.016):
        for _ in range(n):
            stub.time += step
            stub.Frame()

    def step(label):
        print("  " + label)

    seen_places = set()

    def panel_placed(pid, side, corner):
        """A small panel of the picture (Panels.lua) lies where it belongs: wholly in the picture; at home in
        its side's field on the board, between that side's two scenes, when it says so; else in its old
        corner (`corner` gives its middle there from its size and the picture's)."""
        p = ns.GlobePanelState(pid)
        assert p is not None and p.shown and p.x is not None, ("this panel is not shown, or was never placed", pid)
        vw, vh = ns.G.Size()
        assert p.wide / 2 - 0.01 <= p.x <= vw - p.wide / 2 + 0.01 and p.high / 2 - 0.01 <= p.y <= vh - p.high / 2 + 0.01, (
            "a panel is not wholly in the picture", pid, p.x, p.y, p.wide, p.high, vw, vh)
        assert not p.moved, ("a panel nobody moved says it was moved", pid)
        field = ns.GlobePanelField(side)
        if p.home:
            x, top, foot, wide = field
            assert abs(p.x - x) < 0.01 and p.wide <= wide and top + 8 - 0.01 <= p.y - p.high / 2 and p.y + p.high / 2 <= foot - 8 + 0.01, (
                "a panel at home is not in its side's field", pid, p.x, p.y, p.wide, p.high, tuple(field))
        else:
            cx, cy = corner(p.wide, p.high, vw, vh)
            cx, cy = max(p.wide / 2, min(vw - p.wide / 2, cx)), max(p.high / 2, min(vh - p.high / 2, cy))
            assert abs(p.x - cx) < 0.01 and abs(p.y - cy) < 0.01, ("a panel with no home is not in its old corner", pid, (p.x, p.y), (cx, cy))
        seen_places.add((pid, bool(p.home)))
        return p

    def state():
        st = ns.GlobeState()
        drawn = []
        for d in st.drawn.values():
            drawn.append({"fdid": d.fdid, "layer": d.layer, "depth": d.depth, "fu0": d.fu0, "fv0": d.fv0,
                          "fu1": d.fu1, "fv1": d.fv1,
                          # (how much of it shows: None for all of it, else the way it fades and its two ends)
                          "fade": (d.fade[1], d.fade[2], d.fade[3]) if d.fade else None,
                          "tint": tuple(d.tint.values()) if d.tint else None,     # (the colour it is drawn in, if any)
                          # (across the globe's edge: laid past it, and cut off there by the round mask)
                          "masked": bool(d.masked), "cut": bool(d.cut),
                          "pts": list(zip(list(d.x.values()), list(d.y.values())))})   # ul, ll, ur, lr
        labels = {l.text: l for l in st.labels.values()}
        return st.look, drawn, labels

    def zone_state():
        st = ns.GlobeState()
        lines = [tuple(l.values()) for l in st.lines.values()]
        return st.zone, lines

    def point_at(wx, wy, map_id=1):
        x, y, z = ns.GlobeWhere(map_id, wx, wy)
        assert z > 0.3 and abs(x) < 295 and abs(y) < 295, ("the place is not in the picture", x, y, z)
        # (the pointer is measured from the picture's middle; the globe's is `lift` above that)
        stub.cursor[1], stub.cursor[2] = x, y + ns.GlobeState().lift
        return x, y

    def inside(lines, x, y):
        # (a line going right from x, y crosses an outline round it an odd number of times; each stretch is
        # drawn a point past its two ends, so they are taken back first: a join is then counted once)
        crossings = 0
        for x1, y1, x2, y2 in lines:
            length = math.hypot(x2 - x1, y2 - y1)
            dx, dy = (x2 - x1) / length, (y2 - y1) / length
            x1, y1, x2, y2 = x1 + dx, y1 + dy, x2 - dx, y2 - dy
            if (y1 > y) != (y2 > y) and x1 + (y - y1) / (y2 - y1) * (x2 - x1) > x:
                crossings += 1
        return crossings % 2 == 1

    def fit_radius(reach):
        t = max(0.004, min(1.2, reach))
        return max(ns.GlobeState().rmin, 0.82 * 300 * (EYE - math.cos(t)) / (EYE * math.sin(t)))

    def click(button="LeftButton"):
        stub.time += 1
        if button == "LeftButton":
            view.scripts["OnMouseDown"](view, button)
        view.scripts["OnMouseUp"](view, button)
        frames(90)

    def holding(drawn, x, y, layer=None, fdid=None):
        out = []
        for d in drawn:
            if (layer and d["layer"] != layer) or (fdid and d["fdid"] != fdid):
                continue
            xs, ys = [p[0] for p in d["pts"]], [p[1] for p in d["pts"]]
            if min(xs) <= x <= max(xs) and min(ys) <= y <= max(ys):
                out.append(d)
        return out

    def within_globe(look, drawn):
        for d in drawn:
            # (only a piece cut off at the edge by the round mask reaches past it, and part of it is inside)
            assert d["masked"] == d["cut"], ("a piece's mask is not as it is drawn", d)
            reach = [math.hypot(x, y) for x, y in d["pts"]]
            if d["masked"]:
                # (a corner within the edge, or at least a side that cuts across the round of it)
                def near(a, b):
                    (ax, ay), (bx, by) = a, b
                    dx, dy = bx - ax, by - ay
                    t = max(0, min(1, -(ax * dx + ay * dy) / max(1e-9, dx * dx + dy * dy)))
                    return math.hypot(ax + t * dx, ay + t * dy)
                ul, ll, ur, lr = d["pts"]
                inner = min(near(ul, ll), near(ll, lr), near(lr, ur), near(ur, ul))
                assert inner < look.r * LIMB < max(reach) * 1.0001, ("a masked piece does not cross the globe's edge", d)
            else:
                assert max(reach) <= look.r * LIMB * 1.0001, ("a piece drawn past the globe's edge", d)
            # (a folded piece's corners wind the other way: down from its upper left, then across)
            (x1, y1), (x2, y2), (x3, y3), _ = d["pts"]
            # (one seen edge-on at the very rim may wind a hair either way: a hair for its size is let pass)
            hair = 0.02 * math.hypot(x2 - x1, y2 - y1) * math.hypot(x3 - x1, y3 - y1) + 1e-6
            assert (x2 - x1) * (y3 - y1) - (y2 - y1) * (x3 - x1) >= -hair, ("a piece folded", d)

    stub.player.x, stub.player.y, stub.player.map = -442.0, -2598.0, 1      # the Crossroads
    stub.Fire("PLAYER_LOGIN")
    stub.Fire("PLAYER_ENTERING_WORLD", True, False)
    chat()
    on = [s for s in stub.settings.values() if s.page == "Globe (Thread)"]
    assert len(on) >= 5, len(on)                  # (its settings are on its page; the button is not one)
    slash = G.SlashCmdList.PATCHWERKFOREVER_GLOBE
    # (the checks look at the globe cut finely, whether it has just moved or not: the step for a moving
    # globe, cut more coarsely, sets this aside for itself)
    ns.GlobeCoarse(1)
    LATER = ("globeFxOpen", "globeFxMove", "globeFxPing", "globeFxLight", "globeFxSound", "globeExplore", "globeFlat",
             "globeAge", "globeFloat")
    for key in LATER:
        assert ns.Get(key) is True, (key, "is not on as it comes")
        ns.Set(key, False)
    assert ns.Get("globeMapKey") is False, "the map key is taken as it comes"

    ns.Kept().news = '1.18'
    ns.Kept().welcomed = True        # (the first opening's panel has checks of its own: newer)
    step("/globe opens it: our own world picture (no game maps, no ground yet), continents' and seas' names")
    slash("")
    frames()
    window = G.PatchwerkForever_Thread_GlobeWindow
    assert window and window.shown, "the window did not open"
    view = [f for f in stub.frames.values() if f.scripts["OnMouseWheel"]][0]
    view.cx, view.cy = 0, 0                        # (the picture's middle, where the pointer is measured from)
    # (1.14.0: the first time, the whole globe faces you; afterwards it is as you left it)
    me = ns.G.MyPlace()[1]
    assert abs(math.cos(ns.G.look.lon) * me[2] - math.sin(ns.G.look.lon) * me[1]) < 1e-6 and math.cos(ns.G.look.lon) * me[1] > 0 \
        and abs(ns.G.look.lat) <= 0.35, ("the first opening does not face you", ns.G.look.lon)
    slash("")
    ns.G.look.lat, ns.G.look.lon = 0.05, 0
    slash("")
    frames()
    assert ns.G.look.lon == 0, "the second opening did not leave the globe as it was"
    # (and the ball, not its ring, is what the picture is given to)
    assert ns.RING.inner * 2 > 0.75 * (ns.RING.bottom - ns.RING.top), "the ring takes more of the picture than it should"
    look, drawn, labels = state()
    world = [a for a in ns.ART.values() if a.kind == "world"]
    assert len(world) == 8, "not the whole world in eight pictures"
    for a in world:
        assert os.path.exists(os.path.join(ADDONS, GLOBE, "Art", a.file.split("\\")[-1] + ".blp")), a.file
    ours = [d for d in drawn if d["layer"] == "ours"]
    assert len(ours) >= 8 and not [d for d in drawn if d["layer"] == "art"], "the game's maps drawn under ours"
    assert not [d for d in drawn if d["layer"] == "ground"], "the ground showed before zooming in"
    assert labels["Kalimdor"].shown and labels["Eastern Kingdoms"].shown and not labels["The Barrens"].shown
    assert labels["The Great Sea"].shown, "the sea between the continents is not named"
    # (a name has an outline or a shadow, never both: both together are too heavy to read. The seas' names as the lands')
    assert ns.Get("globeNameEdge") == "outline"
    for name in ("Kalimdor", "The Barrens", "The Great Sea"):
        assert labels[name].flags == "OUTLINE" and labels[name].shadow == 0, (name, labels[name].flags, labels[name].shadow)
    ns.Set("globeNameEdge", "shadow")
    again = state()[2]
    assert again["The Barrens"].flags == "" and again["The Barrens"].shadow == 1, "Name Outline: Shadow is not followed"
    assert again["The Great Sea"].flags == "" and again["The Great Sea"].shadow == 1
    ns.Set("globeNameEdge", "outline")
    assert state()[2]["The Barrens"].flags == "OUTLINE" and state()[2]["The Barrens"].shadow == 0
    within_globe(look, drawn)
    slash("stats")
    assert "Parchment:" in chat()

    step("the whole globe in view: the ripples off the coasts lie on the coasts right out to the globe's edge, turning or not")
    # (cut as coarsely as the paper's stains, the tide's picture lay up to a tenth of the globe's radius off
    # its place by the edge, more while the globe turned: a shadow of the land beside the land. Each piece's
    # picture is looked at between its corners: where it is drawn against where the sphere has it)
    seen = lua.eval("function(G, x, y, z, r) local a, b, c = G.Seen({ x, y, z }, r) return a, b, c end")
    turned = ns.GlobeState().look
    was = (turned.lat, turned.lon, turned.r)
    worst, pieces, tides = 0, 0, []
    for coarse in (1, 2):
        for lon in (-2.25, -2.45, 0.3):            # (Kalimdor at the right edge, further round, and the Eastern Kingdoms)
            turned["lat"], turned["lon"], turned["r"] = 0.05, lon, ns.G.Least()
            ns.GlobeCoarse(coarse)
            frames(3)
            look2, drawn2, _labels = state()
            tides.append((len([d for d in drawn2 if d["layer"] == "tide"]), len(drawn2)))
            for d in drawn2:
                if d["layer"] != "tide":
                    continue
                best = None                        # (which of the sphere's eight parts it is of: the one whose corners are seen at the piece's)
                for j in range(2):
                    for i in range(4):
                        def at(fu, fv, l0=-math.pi + math.pi / 2 * i, a0=math.pi / 2 - math.pi / 2 * j):
                            lo, la = l0 + math.pi / 2 * fu, a0 - math.pi / 2 * fv
                            return (math.cos(la) * math.cos(lo), math.cos(la) * math.sin(lo), math.sin(la))
                        off, n = 0, 0
                        for (fu, fv), (px, py) in zip(((d["fu0"], d["fv0"]), (d["fu0"], d["fv1"]), (d["fu1"], d["fv0"]), (d["fu1"], d["fv1"])), d["pts"]):
                            x, y, z = seen(ns.G, *at(fu, fv), look2.r)
                            if z > ns.G.SEEN:
                                off, n = off + math.hypot(x - px, y - py), n + 1
                        if n and (best is None or off / n < best[0]):
                            best = (off / n, at)
                if not best or best[0] > 0.5:
                    continue
                pieces += 1
                (x1, y1), (x2, y2), (x3, y3), (x4, y4) = d["pts"]      # ul, ll, ur, lr
                for a in (0.25, 0.5, 0.75):
                    for b in (0.25, 0.5, 0.75):
                        x, y, z = seen(ns.G, *best[1](d["fu0"] + (d["fu1"] - d["fu0"]) * a, d["fv0"] + (d["fv1"] - d["fv0"]) * b), look2.r)
                        if z > ns.G.SEEN + 0.02:
                            bx = (x1 * (1 - a) + x3 * a) * (1 - b) + (x2 * (1 - a) + x4 * a) * b
                            by = (y1 * (1 - a) + y3 * a) * (1 - b) + (y2 * (1 - a) + y4 * a) * b
                            worst = max(worst, math.hypot(bx - x, by - y) / look2.r)
    assert pieces > 100, ("the tide's pieces were not found", pieces)
    assert worst < 0.04, ("the ripples off the coasts lie this far (in radii of the globe) from their place", worst)
    print("      the tide's picture lies at most %.1f points from its place (%.3f of the globe's radius)" % (worst * ns.G.Least(), worst))
    # (only its pieces with a ripple in them are drawn: most of the picture is open sea, and is not)
    assert max(t[0] for t in tides) < 110 and tides[0] == tides[3], ("the tide is drawn in this many pieces of all", tides)
    print("      in %s pieces of %s" % ([t[0] for t in tides[:3]], [t[1] for t in tides[:3]]))
    turned["lat"], turned["lon"], turned["r"] = was
    ns.GlobeCoarse(1)
    frames(3)

    step("while the globe moves the soft pictures over the map are cut more coarsely; the map itself is not (it would warp)")
    fine = state()[1]
    was = ns.GlobeState().look
    was = (was.lat, was.lon, was.r)
    ns.GlobeCoarse(None)
    frames(30)
    st = ns.GlobeState()
    assert st.coarse == 1 and len(state()[1]) == len(fine), ("at rest it is not cut finely", st.coarse, len(state()[1]), len(fine))
    # (turned a little at every frame, as a drag or a key would: by its view alone, so that nothing of the
    # keys or the pointer is left changed for the steps after)
    turned = ns.GlobeState().look
    for _ in range(20):
        turned["lon"] = turned["lon"] + 0.01
        ns.GlobeCoarse(None)                       # (asks for a drawing, as a turn does)
        frames(1)
    st = ns.GlobeState()
    look2, moving, _labels = state()                # (look, drawn and labels are the first step's still: the next step reads them)
    assert st.coarse == 2, ("turning, it is not cut more coarsely", st.coarse)
    within_globe(look2, moving)
    ns.Set("globeAge", True)                       # (the paper's stains and wear: the pictures that are cut coarsely)
    frames(40)                                     # (more than a moment at rest: drawn again by itself)
    st = ns.GlobeState()
    assert st.coarse == 1, ("at rest again, it stayed coarse", st.coarse)
    still = state()[1]
    rested = len(still)
    ns.GlobeCoarse(2)                              # (the same view, cut as if moving)
    frames(3)
    look2, coarse, _labels = state()
    within_globe(look2, coarse)
    # (the paper's stains and wear are cut coarsely; the land, the chart's lines, the coasts' ripples, the
    # ink pieces and all else lie piece for piece as at rest, so nothing of them shifts as the globe turns)
    LOOSE = ("age", "wear")
    cut = lambda ds, loose: sorted((d["fdid"], d["fu0"], d["fv0"], d["fu1"], d["fv1"]) for d in ds if (d["layer"] in LOOSE) == loose)
    assert cut(coarse, False) == cut(still, False), "moving, the map's own pieces are not as at rest: it would warp"
    assert cut(still, True) and len(cut(coarse, True)) < len(cut(still, True)),         ("cut coarsely, the soft pictures have no fewer pieces", len(cut(coarse, True)), len(cut(still, True)))
    assert len(coarse) < rested
    print("      %d pieces at rest, %d while it moves (the soft pictures %d and %d)"
          % (rested, len(coarse), len(cut(still, True)), len(cut(coarse, True))))
    ns.Set("globeAge", False)
    now = ns.GlobeState().look                     # (the view put back as it was: the steps after start from there)
    now["lat"], now["lon"], now["r"] = was
    ns.GlobeCoarse(1)
    frames(3)
    assert len(state()[1]) == len(fine), ("the view was not put back", len(state()[1]), len(fine))

    step("a piece across the globe's edge is cut off there by the sea's round mask, not cut small; the old way is still there")
    look2, masked, _labels = state()
    across = [d for d in masked if d["masked"]]
    assert across and all(d["cut"] for d in across), ("no piece across the edge is cut off by the mask", len(across))
    within_globe(look2, masked)                    # (and only those reach past the edge, each with part of it inside)
    cuts = ns.GlobeState().cuts
    assert ns.GlobeEdge(True) is False             # (the old way: cut small, the corners behind the edge slid onto it)
    frames(3)
    look2, slid, _labels = state()
    assert not [d for d in slid if d["masked"] or d["cut"]], "the old way, a piece is still cut off by the mask"
    within_globe(look2, slid)
    old_cuts = ns.GlobeState().cuts - cuts
    # (less than it did: the tide's picture, which gained most, is now drawn only where it has ripples)
    assert len(slid) > len(masked) * 1.03, ("the mask saves hardly a piece", len(slid), len(masked))
    assert ns.GlobeEdge(False) is True
    frames(3)
    look2, again, _labels = state()
    assert len(again) == len(masked) and len([d for d in again if d["masked"]]) == len(across), (len(again), len(masked))
    within_globe(look2, again)
    # (turning, the map is cut into the same pieces at every drawing: none is split or joined to its
    # neighbours as it goes round, which made the map on it jump and the coasts warp. Only at the very edge,
    # where a piece is seen edge-on or a slope of raised land turns away, may one be. The land's own
    # pictures are looked at: each has a file of its own, so a piece is known by its file and its part)
    def nested(a, b):
        return a[0] == b[0] and a != b and ((a[1] <= b[1] and a[2] <= b[2] and a[3] >= b[3] and a[4] >= b[4])
                                            or (b[1] <= a[1] and b[2] <= a[2] and b[3] >= a[3] and b[4] >= a[4]))
    turned, before, recut, seen_pieces = ns.GlobeState().look, None, 0, 0
    for _ in range(12):
        turned["lon"] = turned["lon"] + 0.03
        ns.GlobeCoarse(1)
        frames(1)
        now_cut = [(d["fdid"], d["fu0"], d["fv0"], d["fu1"], d["fv1"]) for d in state()[1] if d["layer"] in ("ours", "decor")]
        if before:
            seen_pieces += len(now_cut)
            recut += sum(1 for a in now_cut if any(nested(a, b) for b in before if b[0] == a[0]))
        before = now_cut
    turned["lon"] = was[1]
    ns.GlobeCoarse(1)
    frames(3)
    assert seen_pieces > 1000 and recut <= seen_pieces * 0.03, ("turning, the map is cut anew", recut, seen_pieces)
    print("      turning, %d of %d pieces of the land were cut anew" % (recut, seen_pieces))
    # (turning: the mask leaves far less to be cut for the first time, which was what the first drawing of
    # new ground cost; each way over ground of its own, the globe put back after)
    turned, new_cuts = ns.GlobeState().look, []
    for old in (False, True):
        ns.GlobeEdge(old)
        frames(2)
        cuts = ns.GlobeState().cuts
        for _ in range(25):
            turned["lon"] = turned["lon"] + (0.02 if old else -0.02)
            ns.GlobeCoarse(1)
            frames(1)
        within_globe(*state()[:2])
        new_cuts.append(ns.GlobeState().cuts - cuts)
        turned["lon"] = was[1]
    ns.GlobeEdge(False)
    ns.GlobeCoarse(1)
    frames(3)
    assert new_cuts[0] * 4 < new_cuts[1], ("turning, the mask saves little cutting", new_cuts)
    print("      %d pieces with the mask (%d across the edge), %d the old way; turning, %d and %d cut for the first time"
          % (len(masked), len(across), len(slid), new_cuts[0] * 4, new_cuts[1] * 4))
    assert len(state()[1]) == len(fine), ("the view was not put back", len(state()[1]), len(fine))

    step("zoomed right out: the whole ring (and a stand, if it has one) in the picture, the ball in its hole, ink on the sea")
    st = ns.GlobeState()
    assert ns.RING and st.ring, "the ring is not shown"
    assert 280 < st.ring.top <= 300 and -300 <= st.ring.bottom < -280, ("the ring does not fill the picture", st.ring.top, st.ring.bottom)
    assert look.r * LIMB < st.ring.hole < look.r * LIMB * 1.06, ("the ball does not sit in the ring's hole", st.ring.hole)
    # The ring's own numbers (Art.lua) say what is drawn over and under the middle of its hole. A ring on a
    # stand has far more under it than over it, and the ball is lifted to make room; a ring alone has about
    # as much each way, and the ball stays near the middle. Either way what is drawn sits evenly in the picture.
    over, under = ns.RING.cy - ns.RING.top, ns.RING.bottom - ns.RING.cy
    STAND = under - over > 0.1                     # (in parts of the picture's side)

    def lifted(w, h):
        # (how far the ball is lifted with the whole globe in a picture this size)
        return (under - over) * min((h - 16) / (ns.RING.bottom - ns.RING.top), w) / 2

    assert abs(st.lift - lifted(600, 600)) < 0.01, ("the ball is not lifted as the ring's picture asks", st.lift, lifted(600, 600))
    assert abs(st.ring.top + st.ring.bottom) < 0.01, ("the ring is not in the middle of the picture", st.ring.top, st.ring.bottom)
    if STAND:
        assert st.lift > 40, ("the ball is not lifted clear of the stand", st.lift)
    else:
        assert abs(st.lift) < 40, ("a ring with no stand, and the ball is lifted as if it had one", st.lift)
    assert st.lift + look.r * LIMB < 300 and st.lift - look.r * LIMB > -300, ("the ball is not wholly in the picture", st.lift)
    inked = [d for d in drawn if d["layer"] == "decor"]
    assert inked and "decor_compass" in inked[0]["fdid"], "the compass rose is not on the sea"
    # the Maelstrom at the middle of the Great Sea: its picture, its name under it, the sea's name under that
    swirl = [pt for d in inked if "decor_maelstrom" in d["fdid"] for pt in d["pts"]]
    assert swirl, "the Maelstrom is not on the sea"
    mx = (min(x for x, _y in swirl) + max(x for x, _y in swirl)) / 2
    top, bottom = max(y for _x, y in swirl), min(y for _x, y in swirl)
    name, sea = labels["The Maelstrom"], labels["The Great Sea"]
    assert name.shown and abs(name.x - mx) < 6 and bottom - 14 < name.y < (top + bottom) / 2, ("the Maelstrom's name is not under it", name.y, top, bottom)
    assert sea.y < name.y - 12, "the sea's name is written over the Maelstrom's"
    west, _y, _z = ns.GlobeWhere(1, 0, -6000)      # (off Kalimdor's east coast, and off the Eastern Kingdoms' west)
    east, _y, _z = ns.GlobeWhere(0, 0, 4500)
    assert west < min(x for x, _y in swirl) and max(x for x, _y in swirl) < east, "the Maelstrom lies over land"

    step("a continent at the globe's edge: cut into smaller pieces, none folded over the edge")
    look.lon = -1.05 + math.pi / 2 - 0.15          # (Kalimdor's middle near the globe's left edge)
    look.r = look.r * 3                            # (closer, so the pieces at the edge need cutting)
    ns.Toggle(True)
    frames()
    look, drawn, labels = state()
    ours = [d for d in drawn if d["layer"] == "ours"]
    assert ours and max(d["depth"] for d in ours) >= 3, "pieces crossing the edge were not cut"
    within_globe(look, drawn)

    step("Where I Am glides to the Crossroads: the arrow there, turned the way you face; the zone's name")
    slash("me")
    frames(20)
    arrows = [t for t in stub.allTextures.values() if (t.icon or "").endswith("mark_you")]
    assert arrows and not (arrows[0].shown and abs(arrows[0].x) < 2 and abs(arrows[0].y) < 2), "it jumped there"
    frames(70)
    a = arrows[0]
    assert a.shown and abs(a.x) < 2 and abs(a.y) < 2, ("the arrow is not in the middle", a.shown, a.x, a.y)
    assert abs(a.rotation) < 0.05, ("facing north, the arrow does not point up", a.rotation)
    stub.facing = math.pi / 2                      # (facing west)
    frames(20)
    assert abs(a.rotation - math.pi / 2) < 0.05, ("facing west, the arrow does not point left", a.rotation)
    look, drawn, labels = state()
    assert labels["The Barrens"].shown and not labels["Kalimdor"].shown, "the names did not change with the zoom"
    within_globe(look, drawn)
    st = ns.GlobeState()
    assert st.ring is None and st.lift == 0, ("zoomed in, the ring stayed or the globe is off the middle", st.lift)

    # our detail picture of Kalimdor (8 yards a pixel) under the arrow, the world picture under it
    detail = holding(drawn, 0, 0, "detail")
    assert detail and detail[0]["fdid"].split("\\")[-1].startswith("1_"), "Kalimdor's detail is not under the arrow"
    assert holding(drawn, 0, 0, "ours"), "the world picture is not under the detail"
    assert not [d for d in drawn if d["layer"] == "ground"], "the ground came in too soon"

    step("zoomed in, the ground fades in over the detail: the Crossroads' tile under the arrow, east right, south below")
    for _ in range(3):
        view.scripts["OnMouseWheel"](view, 1)
    frames(60)
    look, drawn, labels = state()
    kalimdor = [c for c in ns.TILES.values() if c.map == 1][0]
    tx, ty = int((EDGE - stub.player.y) // TILE), int((EDGE - stub.player.x) // TILE)
    assert holding(drawn, 0, 0, "ground", kalimdor.tiles[ty * 64 + tx]), "the Crossroads' tile is not under the arrow"
    assert holding(drawn, 0, 0, "detail"), "the detail is not under the ground"

    def upper_left(fdid):
        found = [d for d in drawn if d["fdid"] == fdid and d["fu0"] == 0 and d["fv0"] == 0]
        assert found, "tile %d not drawn" % fdid
        return found[0]["pts"][0]

    ul = upper_left(kalimdor.tiles[ty * 64 + tx])
    east, south = upper_left(kalimdor.tiles[ty * 64 + tx + 1]), upper_left(kalimdor.tiles[(ty + 1) * 64 + tx])
    assert east[0] > ul[0] + 1 and abs(east[1] - ul[1]) < 2, ("east is not to the right", ul, east)
    assert south[1] < ul[1] - 1 and abs(south[0] - ul[0]) < 2, ("south is not below", ul, south)

    step("the wheel zooms toward the pointer: the ground under it stays under it")
    stub.cursor[1], stub.cursor[2] = 120, 60      # (a Lua table: x is at 1, y at 2)
    before = holding(drawn, 120, 60, "ground")
    assert before, "no ground under the pointer"
    target = before[0]["fdid"]
    r0 = look.r
    view.scripts["OnMouseWheel"](view, 1)
    frames(60)
    look, drawn, labels = state()
    assert look.r > r0 * 1.25, ("it did not zoom in", r0, look.r)
    assert holding(drawn, 120, 60, "ground", target), "the ground under the pointer moved away"

    step("a drag turns it under the pointer and carries on a little after you let go")
    stub.cursor[1], stub.cursor[2] = 0, 0
    view.scripts["OnMouseDown"](view, "LeftButton")
    for _ in range(5):
        stub.cursor[1] = stub.cursor[1] + 12
        frames(1)
    view.scripts["OnMouseUp"](view, "LeftButton")
    lon = look.lon
    frames(5)
    assert look.lon != lon, "it stopped at once when let go"
    frames(300)
    lon = look.lon
    frames(5)
    assert look.lon == lon, "it never came to rest"

    step("a double-click zooms in on the spot")
    stub.time += 1
    r0 = look.r
    view.scripts["OnMouseDown"](view, "LeftButton")
    view.scripts["OnMouseUp"](view, "LeftButton")
    stub.time += 0.1
    view.scripts["OnMouseDown"](view, "LeftButton")
    view.scripts["OnMouseUp"](view, "LeftButton")
    frames(60)
    assert look.r > r0 * 1.8, ("a double-click did not zoom in", r0, look.r)

    step("a right-click steps back out: the whole of Kalimdor in the picture")
    CROSSROADS, RAZOR_HILL = (-442.0, -2598.0), (300.0, -4700.0)
    kalimdor_zones = ns.ZONES[1]
    assert len(list(kalimdor_zones.zones.values())) >= 20, "Kalimdor's zones are not there"
    was = look.r
    click("RightButton")
    assert ns.CardState() is None and look.r == was, "a right-click did not close the open card first, and it alone"
    click("RightButton")
    whole = fit_radius(kalimdor_zones.reach * TILE / 19000)
    assert abs(look.r / whole - 1) < 0.01, ("not the whole continent", look.r, whole)

    step("pointing at a zone outlines and names it; the open sea is no zone")
    x, y = point_at(*CROSSROADS)
    frames(2)
    zone, lines = zone_state()
    assert zone and zone.id == 17 and zone.name == "The Barrens", ("the Barrens not found under the pointer", zone and zone.id)
    assert len(lines) > 20, ("no outline to speak of", len(lines))
    assert inside(lines, x, y), "the outline does not go round the place pointed at"
    joined = sum(1 for a, b in zip(lines, lines[1:]) if math.hypot(a[2] - b[0], a[3] - b[1]) < 2.5)
    assert joined >= len(lines) * 0.8, ("the outline is in loose pieces", joined, len(lines))
    assert max(math.hypot(a[2] - a[0], a[3] - a[1]) for a in lines) < 60, "a stretch of outline right across the zone"
    point_at(*RAZOR_HILL)
    frames(2)
    zone, lines = zone_state()
    assert zone and zone.id == 14 and zone.name == "Durotar", ("Durotar not found, or not named from its outline's file", zone and zone.id)
    stub.cursor[1], stub.cursor[2] = -250, 250     # (the picture's corner: past the globe's edge)
    frames(2)
    zone, lines = zone_state()
    assert zone is None and not lines, "a zone found off the globe"
    stub.over = False
    point_at(*CROSSROADS)
    frames(2)
    assert zone_state()[0] is None, "a zone outlined with the pointer off the globe's picture"
    stub.over = True

    step("a click on a zone turns and zooms the globe to fit it")
    point_at(*CROSSROADS)
    click()
    point_at(*CROSSROADS)
    frames(2)
    zone, lines = zone_state()
    assert zone.id == 17 and abs(look.r / fit_radius(zone.reach) - 1) < 0.01, ("the Barrens not fitted", look.r, zone.reach)
    far = max(max(math.hypot(a[0], a[1]), math.hypot(a[2], a[3])) for a in lines)
    # (raised land is seen a little larger than it would be on the bare ball: a few points more are let pass)
    assert 0.82 * 300 * 0.85 < far < 0.82 * 300 + 12, ("the zone does not fill the picture", far)
    point_at(*RAZOR_HILL)
    click()
    point_at(*RAZOR_HILL)
    frames(2)
    zone, lines = zone_state()
    assert zone.id == 14 and abs(look.r / fit_radius(zone.reach) - 1) < 0.01, ("a click on the next zone did not fit it", look.r)

    step("Shift-click on a zone opens Routes' zone quests window; the Zone Quests key is told the zone pointed at")
    lua.execute("""
        OPENED = {}
        local db = PatchwerkForever.QuestDB
        SAVED_DB = { db.Ready, db.MapOfArea, db.Ids }
        db.Ids = function() return {} end
        db.Ready = function() return true end
        db.MapOfArea = function(area) return area == 17 and 1413 or area == 14 and 1411 or nil end
        PatchwerkForever_Thread_Routes_ZoneOpen = function(map) table.insert(OPENED, map); return true end
        STUB.shift = true
    """)
    point_at(*CROSSROADS)
    frames(2)
    assert G.PatchwerkForever_Thread_Globe_Zone() == 1413
    r0, lat0 = look.r, look.lat
    click()
    assert list(G.OPENED.values()) == [1413] and look.r == r0 and look.lat == lat0, "the zone's quests did not open, or the globe moved"
    lua.execute("STUB.shift = false; PatchwerkForever_Thread_Routes_ZoneOpen = nil; "
                "PatchwerkForever.QuestDB.Ready, PatchwerkForever.QuestDB.MapOfArea, PatchwerkForever.QuestDB.Ids = unpack(SAVED_DB)")
    point_at(*RAZOR_HILL)
    frames(2)

    step("closer in than the zone, a click leaves the globe as it is")
    for _ in range(3):
        view.scripts["OnMouseWheel"](view, 1)
    frames(60)
    r0, lat0 = look.r, look.lat
    click()
    assert look.r == r0 and look.lat == lat0, "a click closer in moved the globe"

    step("right-clicks step out: the open card, the continent, then the whole globe")
    click("RightButton")
    click("RightButton")
    assert abs(look.r / whole - 1) < 0.01, ("not the whole continent", look.r, whole)
    click("RightButton")
    assert abs(look.r / ns.GlobeState().rmin - 1) < 0.01, ("not the whole globe", look.r)
    within_globe(*state()[:2])
    assert ns.GlobeState().ring and abs(ns.GlobeState().lift - lifted(600, 600)) < 0.01, "the ring did not come back"
    x, y = point_at(*CROSSROADS)
    frames(2)
    zone, lines = zone_state()
    assert zone and zone.id == 17, ("with the globe lifted, the pointer is off", zone and zone.id)
    # (this small, the outline's stretches overlap at their ends, so its bounds are asked, not a count of crossings)
    assert min(l[0] for l in lines) < x < max(l[0] for l in lines) and min(l[1] for l in lines) < y < max(l[1] for l in lines),         "the outline is not round the place pointed at"

    step("zooming from there keeps the place under the pointer, as the globe comes back to the middle")
    cursor = (stub.cursor[1], stub.cursor[2])
    for _ in range(4):
        view.scripts["OnMouseWheel"](view, 1)
    frames(90)
    st = ns.GlobeState()
    x, y, _z = ns.GlobeWhere(1, *CROSSROADS)
    assert st.lift == 0 and look.r > st.rmin * 2.5, ("it did not zoom in to the middle", st.lift, look.r)
    assert abs(x - cursor[0]) < 3 and abs(y - cursor[1]) < 3, ("the place slid from under the pointer", x, y, cursor)

    step("the ground ends softly at sea: a tile of sea beside land fades out, the open sea is left to the parchment")
    VIEW = 600
    tiles = {int(k): v for k, v in kalimdor.tiles.items()}
    landed = {int(n) for n in ns.ZONES[1].land.split(",")}
    assert landed and landed <= set(tiles), "the tiles with land are not among the tiles"

    def corner(x, y):
        around = [(y + dy) * 64 + x + dx for dy in (-1, 0) for dx in (-1, 0)]
        if x < 1 or x > 63 or y < 1 or any(i not in tiles for i in around):
            return 0
        return 1 if any(i in landed for i in around) else 0

    def corners(i):
        x, y = i % 64, i // 64
        return corner(x, y), corner(x + 1, y), corner(x, y + 1), corner(x + 1, y + 1)     # ul, ur, ll, lr

    shown = {i for i in tiles if sum(corners(i)) > 0}
    # (a tile of sea with land to its west and open sea to its east, itself among the tiles)
    east = [i for i in sorted(tiles) if corners(i) == (1, 0, 1, 0) and i + 1 in tiles and sum(corners(i + 1)) == 0]
    assert east, "no tile of sea east of land to try"
    tile = east[len(east) // 2]

    def go(i, r):
        ns.GlobeGo(1, i % 64 + 0.5, i // 64 + 0.5, r)
        frames(90)
        return ns.GlobeState(), state()[1]

    def in_picture(i):
        # (a tile's corners, in points from the middle of the picture; well inside it, not just touching)
        pts = [ns.GlobeWhere(1, EDGE - (i // 64 + dy) * TILE, EDGE - (i % 64 + dx) * TILE) for dx in (0, 1) for dy in (0, 1)]
        xs, ys = [p[0] for p in pts], [p[1] for p in pts]
        return max(xs) > -290 and min(xs) < 290 and max(ys) > -290 and min(ys) < 290

    st, drawn = go(tile, VIEW * 9)
    assert st.ground == 1, ("the ground is not all in", st.ground)
    ground = [d for d in drawn if d["layer"] == "ground"]
    mine = [d for d in ground if d["fdid"] == tiles[tile]]
    assert mine, "the tile of sea beside land is not drawn"
    for d in mine:
        way, left, right = d["fade"] or (None, 1, 1)
        assert way == "HORIZONTAL" and abs(left - (1 - d["fu0"])) < 0.01 and abs(right - (1 - d["fu1"])) < 0.01, \
            ("it does not fade out to the east", d["fade"], d["fu0"], d["fu1"])
    beside = [d for d in ground if d["fdid"] == tiles[tile - 1]]
    assert beside and all(d["fade"] is None for d in beside), "the land beside it is not shown whole"
    assert in_picture(tile + 1) and not [d for d in ground if d["fdid"] == tiles[tile + 1]], \
        "the open sea beyond it is drawn"
    assert holding(drawn, 250, 0, "detail"), "no parchment under the open sea"
    # (only the tiles round the middle are looked at, and none in the picture is missed)
    assert 0 < st.asked <= 81, ("too many tiles looked at", st.asked)
    seen = {d["fdid"] for d in ground}
    missed = [i for i in shown if in_picture(i) and tiles[i] not in seen]
    assert not missed, ("tiles in the picture are not drawn", missed)
    within_globe(st.look, drawn)

    step("a tile fading toward a corner is cut smaller, each piece fading the way it changes most")
    uneven = [i for i in sorted(shown) if sum(corners(i)) < 4 and corners(i)[0] + corners(i)[3] != corners(i)[1] + corners(i)[2]]
    assert uneven, "no tile fading toward a corner to try"
    tile = uneven[len(uneven) // 2]
    st, drawn = go(tile, VIEW * 9)
    mine = [d for d in drawn if d["layer"] == "ground" and d["fdid"] == tiles[tile]]
    assert len(mine) >= 16 and max(d["depth"] for d in mine) >= 3, ("it was not cut smaller", len(mine))
    ul, ur, ll, lr = corners(tile)
    for d in mine:
        assert d["fade"], "a piece of it does not fade"
        way, a, b = d["fade"]
        # (what the fade is at the middle of the piece, against what the corners say there)
        fu, fv = (d["fu0"] + d["fu1"]) / 2, (d["fv0"] + d["fv1"]) / 2
        want = (ul + (ur - ul) * fu) * (1 - fv) + (ll + (lr - ll) * fu) * fv
        got = a if way == "FLAT" else (a + b) / 2
        assert 0 <= min(a, b) and max(a, b) <= 1 and abs(got - want) < 0.02, ("a piece fades wrongly", d["fade"], want)
    st, drawn = go(tile, VIEW * 5.5)
    assert 0.2 < st.ground < 0.8, ("the ground is not part way in", st.ground)
    missed = [i for i in shown if in_picture(i) and tiles[i] not in {d["fdid"] for d in drawn if d["layer"] == "ground"}]
    assert not missed, ("part way in, tiles in the picture are not drawn", missed)

    step("the window sized by its corner: the picture follows, wider than tall, and is filled to its edges")
    window, _view = ns.GlobeWindow()
    grip = [f for f in stub.frames.values() if f.scripts["OnMouseUp"] and not f.scripts["OnMouseWheel"] and f.north is None and f.one is None]
    assert len(grip) == 1, "no corner to size the window by"

    def size(w, h):
        window.SetSize(window, w, h)
        window.scripts["OnSizeChanged"](window, w, h)
        grip[0].scripts["OnMouseUp"](grip[0])          # (let go of the corner: the size is kept)
        frames(3)
        return ns.GlobeState()

    def in_box(st, drawn):
        for d in drawn:
            xs, ys = [p[0] for p in d["pts"]], [p[1] + st.lift for p in d["pts"]]
            assert max(xs) >= -st.w / 2 and min(xs) <= st.w / 2 and max(ys) >= -st.h / 2 and min(ys) <= st.h / 2, \
                ("a piece drawn outside the picture", d["layer"], xs, ys)

    r0 = ns.GlobeState().look.r
    st = size(820, 564)
    assert (st.w, st.h) == (800, 500), ("the picture did not follow the window", st.w, st.h)
    assert abs(st.look.r - r0) < 1e-6, "sizing the window changed the zoom"
    drawn = state()[1]
    in_box(st, drawn)
    assert [d for d in drawn if max(p[0] for p in d["pts"]) > 330] and [d for d in drawn if min(p[0] for p in d["pts"]) < -330], \
        "the wider picture is not filled to its sides"
    for _ in range(40):
        view.scripts["OnMouseWheel"](view, -1)
    frames(90)
    st = ns.GlobeState()
    assert st.ring and st.ring.top <= 250 and st.ring.bottom >= -250, ("zoomed right out, the ring does not fit", st.ring.top, st.ring.bottom)
    assert st.ring.top > 230 and abs(st.look.r - st.rmin) < 1e-6, "the ring does not fill the picture's height"
    assert abs(st.lift - lifted(800, 500)) < 0.01, ("in a wider picture, the ball is not lifted as the ring's picture asks", st.lift)
    in_box(st, state()[1])

    step("full screen and back: the picture fills the screen, then the window is as it was left")
    ns.GlobeFull(True)
    frames(3)
    st = ns.GlobeState()
    assert (st.w, st.h) == (1002 - 20, 668 - 64), ("the picture does not fill the screen", st.w, st.h)
    assert G.PatchwerkForever_Thread_GlobeDB.window.full, "full screen is not remembered"
    assert abs(st.look.r - st.rmin) < 1e-6 and st.ring.top <= st.h / 2, "zoomed right out, it did not stay so"
    assert not grip[0].shown, "the corner is still there to size a full screen by"
    slash("full")
    frames(3)
    st = ns.GlobeState()
    assert (st.w, st.h) == (800, 500) and not G.PatchwerkForever_Thread_GlobeDB.window.full, ("not as it was left", st.w, st.h)

    step("Go To lists the continents and their zones: picking one turns the globe to it")
    menu_key(ns, "goto")
    kalimdor_menu = [k for k in stub.menu.kids.values() if k.text == "Kalimdor"]
    assert kalimdor_menu and [k.text for k in stub.menu.kids.values()][0] == "Where I Am", "the list is not there"
    entries = [k.text for k in kalimdor_menu[0].kids.values()]
    assert entries[0] == "All Of Kalimdor" and entries[1:] == sorted(entries[1:]) and len(entries) == 25, entries
    [k for k in kalimdor_menu[0].kids.values() if k.text == "Durotar"][0].click()
    frames(90)
    st = ns.GlobeState()
    zone, lines = zone_state()
    assert st.byKeys and st.cross, "the middle of the picture is not marked"
    assert zone and zone.name == "Durotar" and lines, ("the zone at the middle is not Durotar", zone and zone.name)
    assert abs(st.look.r / max(st.rmin, 0.82 * 250 * (EYE - math.cos(zone.reach)) / (EYE * math.sin(zone.reach))) - 1) < 0.01, \
        "Durotar is not fitted in the picture"

    step("keys: held ones turn and zoom, Step Out and Fit do as the mouse does; the mouse takes the pointer back")
    lon, lat, r = st.look.lon, st.look.lat, st.look.r
    ns.GlobeKey("right", True)
    ns.GlobeKey("up", True)
    frames(30)
    assert st.look.lon > lon + 0.01 and st.look.lat > lat + 0.01, "the held keys did not turn the globe east and north"
    ns.GlobeKey("right", False)
    ns.GlobeKey("up", False)
    lon, lat = st.look.lon, st.look.lat
    frames(10)
    assert st.look.lon == lon and st.look.lat == lat, "it went on turning after the keys were let go"
    ns.GlobeKey("left", True)
    ns.GlobeKey("right", True)
    ns.GlobeKey("left", False)              # (letting go of the other of a pair does not stop this one)
    frames(10)
    assert st.look.lon > lon, "letting go of Left stopped Right"
    ns.GlobeKey("right", False)
    ns.GlobeKey("in", True)
    frames(40)
    ns.GlobeKey("in", False)
    frames(40)
    assert st.look.r > r * 1.5, ("the held key did not zoom in", r, st.look.r)
    r = st.look.r
    frames(10)
    assert st.look.r == r, "it went on zooming"
    ns.GlobeKey("back")
    frames(90)
    assert st.look.r < r, "Step Out did not step out"
    ns.GlobeGo(1, 38.5, 33.5, 600)            # (the Barrens in the middle, from far enough out)
    frames(90)
    zone, _lines = zone_state()
    assert zone and zone.id == 17, ("the zone at the middle is not the Barrens", zone and zone.name)
    r = st.look.r
    ns.GlobeKey("fit")
    frames(90)
    assert st.look.r > r * 1.2 and zone_state()[0].id == 17, "Fit did not fit the zone at the middle"
    r = st.look.r
    ns.GlobeKey("fit")
    frames(60)
    assert st.look.r > r * 1.3, "Fit on a zone already fitted did not go closer"
    stub.cursor[1], stub.cursor[2] = 0, 0
    view.scripts["OnMouseWheel"](view, -1)
    frames(5)
    assert not ns.GlobeState().byKeys and not ns.GlobeState().cross, "the mouse did not take the pointer back"

    step("a gamepad's sticks turn and zoom; closing the window lets everything go")
    lat, r = st.look.lat, st.look.r
    ns.GlobePad(0, -1, 0)
    frames(20)
    ns.GlobePad(0, 0, -1)
    frames(20)
    assert st.look.lat < lat - 0.005 and st.look.r < r, "the sticks did not turn it south and zoom out"
    assert ns.GlobeState().byKeys, "the sticks did not take the pointer"
    ns.GlobePad(0, 0, 0)
    frames(60)                                # (the zoom comes to rest)
    ns.GlobePad(-1, 0, 0)
    ns.GlobeKey("in", True)
    ns.Toggle()
    ns.Toggle(True)
    lon, r = st.look.lon, st.look.r
    frames(20)
    assert st.look.lon == lon and abs(st.look.r / r - 1) < 0.05 and not ns.GlobeState().byKeys, ("it went on after the window was closed", st.look.lon - lon, st.look.r / r, ns.GlobeState().byKeys)
    size(620, 664)
    assert (ns.GlobeState().w, ns.GlobeState().h) == (600, 600)

    step("a gamepad: its sticks and buttons are taken while the globe is open, and given back in combat")
    pad = ns.PadState()
    catcher, holder = pad.catcher, pad.holder
    assert pad.taken and catcher and catcher.shown and holder.shown, ("the gamepad is not taken", pad.why)
    # (the sticks are held by a frame of their own over everything, which never passes them on to the game)
    assert holder.strata == "TOOLTIP" and holder.passes is False, "the sticks reach the game: your character would move"
    stick = lambda _frame, *a: holder.scripts["OnGamePadStick"](holder, *a)
    down, up = catcher.scripts["OnGamePadButtonDown"], catcher.scripts["OnGamePadButtonUp"]
    st = ns.GlobeState()
    lon, r = st.look.lon, st.look.r
    assert stick(catcher, "Left", 1, 0) is False, "the left stick was passed on"
    frames(20)
    assert st.look.lon > lon + 0.005, "the left stick did not turn the globe"
    stick(catcher, "Left", 0.1, -0.05)                    # (at rest, near enough)
    lon = st.look.lon
    frames(10)
    assert st.look.lon == lon, "a stick at rest turns the globe"
    assert stick(catcher, "Camera", 0, 1) is False
    frames(20)
    stick(catcher, "Camera", 0, 0)
    frames(40)
    assert st.look.r > r * 1.2, "the right stick did not zoom in"
    assert stick(catcher, "Other", 1, 1) is True, "a stick the globe does not know was kept"
    r = st.look.r
    down(catcher, "PADLTRIGGER")
    frames(20)
    up(catcher, "PADLTRIGGER")
    frames(40)
    assert st.look.r < r and catcher.passes is False, "the left trigger did not zoom out"
    r = st.look.r
    frames(10)
    assert st.look.r == r, "it went on zooming after the trigger was let go"
    down(catcher, "PADPADDLE1")
    assert catcher.passes is True, "a button the globe has no use for was kept from its binding"
    assert holder.passes is False, "passing a button on let the sticks through to the game"
    up(catcher, "PADPADDLE1")
    assert catcher.passes is False
    stick(catcher, "Left", 1, 0)
    stub.combat = True
    stub.Fire("PLAYER_REGEN_DISABLED")
    assert not catcher.shown and not holder.shown and ns.PadState().why == "combat", "the gamepad was kept in combat"
    lon = st.look.lon
    frames(10)
    assert st.look.lon == lon, "the stick went on turning the globe in combat"
    stub.combat = False
    stub.Fire("PLAYER_REGEN_ENABLED")
    assert catcher.shown and ns.PadState().taken, "the gamepad was not taken again after combat"
    ns.Set("globePad", False)
    assert not catcher.shown and ns.PadState().why == "off"
    ns.Set("globePad", True)
    assert catcher.shown
    for _ in range(40):
        view.scripts["OnMouseWheel"](view, -1)
    frames(90)
    down(catcher, "PAD2")
    assert not window.shown and not catcher.shown, "from the whole globe, the second button did not close the window"
    ns.Toggle(True)
    frames(3)

    def tile(wx, wy):
        return (EDGE - wy) / TILE, (EDGE - wx) / TILE

    def go(wx, wy, r, map_id=1):
        gx, gy = tile(wx, wy)
        ns.GlobeGo(map_id, gx, gy, r)
        frames(90)

    def marks(source=None):
        frames(3)
        ms = ns.Marks.State()
        return [m for m in ms.marks.values() if source is None or m.source == source]

    def strokes(source):
        frames(3)
        return [tuple(t.values())[:4] for t in ns.Marks.State().strokes.values() if t[5] == source]

    def named(ms, name):
        found = [m for m in ms if m.name == name]
        assert len(found) == 1, (name, [m.name for m in ms])
        return found[0]

    def at(m, wx, wy, dy=0, map_id=1):
        x, y, _z = ns.GlobeWhere(map_id, wx, wy)
        me = ns.GlobeWhere(stub.player.map, stub.player.x, stub.player.y)
        if math.dist((x, y + dy), me[:2]) < 26 and math.dist((m.x, m.y), me[:2]) > 25.9:
            return                                 # (it would lie under your own arrow: it stands beside it)
        assert abs(m.x - x) < 0.01 and abs(m.y - y - dy) < 0.01, ("a mark out of place", m.name, m.x - x, m.y - y)

    step("boats and zeppelins: where your side's put in, what they go to, and the way they sail")
    assert not marks(), "marks with nothing to mark"
    stub.player.side = "Horde"
    lua.execute(TRAILS)
    go(-1005.6, -3841.6, 700)                    # Ratchet in the middle, Orgrimmar and Theramore in the picture
    ms = marks("crossings")
    assert sorted(m.name for m in ms) == ["Orgrimmar", "Ratchet"], [m.name for m in ms]
    ratchet = named(ms, "Ratchet")
    at(ratchet, -1005.6, -3841.6)
    assert ratchet.icon.endswith("mark_boat") and named(ms, "Orgrimmar").icon.endswith("mark_zeppelin")
    assert tip_says(ratchet.mark) == ["Dock", "Boat to Booty Bay", "Wait: about 3 min"], tip_says(ratchet.mark)
    sea = strokes("crossings")
    assert sea and max(math.hypot(x2 - x1, y2 - y1) for x1, y1, x2, y2 in sea) < 12.5, "the way a boat sails is not dashed"
    # (the boat's way leaves Kalimdor's map and goes on over the sea toward the Eastern Kingdoms, to the east)
    ex, ey, _z = ns.GlobeWhere(1, -1867, -5197)
    assert [t for t in sea if t[0] > ex + 30], "the two halves of the boat's way are not joined over the sea"
    stub.player.side = "Alliance"
    ns.Marks.Changed("crossings")
    assert sorted(m.name for m in marks("crossings")) == ["Ratchet", "Theramore"], "the other side's zeppelin, or not your own boat"
    stub.player.side = "Horde"
    ns.Marks.Changed("crossings")
    # the lifts, for either side, from zone level in: the named one by its name, another as "Lift"
    go(-4652, -1846, 700 * 1.5, 1)
    lifts = [m for m in marks("crossings") if m.icon.endswith("mark_lift")]
    assert sorted(m.name for m in lifts) == ["Lift", "The Great Lift"], [(m.name, m.icon) for m in marks("crossings")]
    great, plain = named(lifts, "The Great Lift"), named(lifts, "Lift")
    at(great, -4652, -1846)
    assert tip_says(great.mark) == ["Lift"], tip_says(great.mark)
    assert not tip_says(plain.mark), "a lift with no name says Lift twice"
    go(-4652, -1846, 700, 1)
    assert not [m for m in marks("crossings") if m.icon.endswith("mark_lift")], "lifts shown from far out"
    # the tram, for the Alliance: a station at each end, apart from Stormwind's dock, and a dashed line between
    stub.player.side = "Alliance"
    ns.Marks.Changed("crossings")
    go(-6600, -400, 700, 0)
    ms = marks("crossings")
    trams = [m for m in ms if m.icon.endswith("mark_tram")]
    assert sorted(m.name for m in trams) == ["Ironforge", "Stormwind"], [(m.name, m.icon) for m in ms]
    station = [m for m in trams if m.name == "Stormwind"][0]
    at(station, -8346.5, 514, 0, 0)
    assert tip_says(station.mark) == ["Tram Station", "Tram to Ironforge", "Wait: about 1 min"], tip_says(station.mark)
    docks = [m for m in ms if m.name == "Stormwind" and m.icon.endswith("mark_boat")]
    assert len(docks) == 1 and tip_says(docks[0].mark)[1] == "Boat to Auberdine", "Stormwind's dock and its tram station were made one stop"
    sx, sy, _z = ns.GlobeWhere(0, -8346, 514)
    ix, iy, _z = ns.GlobeWhere(0, -4840, -1330)
    rail = [t for t in strokes("crossings") if min(sx, ix) - 2 <= t[0] <= max(sx, ix) + 2 and min(sy, iy) - 2 <= t[1] <= max(sy, iy) + 2]
    assert len(rail) > 4 and max(math.hypot(t[2] - t[0], t[3] - t[1]) for t in rail) < 12.5, "no dashed line where the tram runs"
    stub.player.side = "Horde"
    ns.Marks.Changed("crossings")
    assert not [m for m in marks("crossings") if m.icon.endswith("mark_tram")], "the tram shown to the Horde"
    go(-1005.6, -3841.6, 700)
    ns.Set("globeCrossings", False)
    assert not marks("crossings") and not strokes("crossings"), "switched off, they stayed"
    ns.Set("globeCrossings", True)

    step("pointing at a mark names it; with keys, the one at the middle of the picture")
    stub.cursor[1], stub.cursor[2] = ratchet.x, ratchet.y + ns.GlobeState().lift
    frames(2)
    assert stub.tip.title == "Ratchet" and stub.tip.shown and list(stub.tip.lines.values())[1] == "Boat to Booty Bay", stub.tip.title
    stub.cursor[1], stub.cursor[2] = ratchet.x + 60, ratchet.y + ns.GlobeState().lift
    frames(2)
    assert stub.tip.title is None, "the tooltip stayed after the pointer left the mark"
    ns.GlobeKey("up", True)
    ns.GlobeKey("up", False)
    frames(2)
    assert ns.GlobeState().byKeys and stub.tip.title == "Ratchet", ("the mark at the cross is not named", stub.tip.title)
    view.scripts["OnMouseWheel"](view, 1)        # (the mouse takes the pointer back)
    frames(60)
    go(-1005.6, -3841.6, 700)

    step("your route: Routes (Thread)'s trail in its colours, a flight a dashed arc, a boat joined over the sea")
    lua.execute(ROUTE)
    frames(40)                                   # (a new trail is drawn along its length: inked in)
    trail = strokes("trail")
    cx, cy, _z = ns.GlobeWhere(1, -442, -2598)
    rx, ry, _z = ns.GlobeWhere(1, -1006, -3842)
    ox, oy, _z = ns.GlobeWhere(1, 1677, -4315)
    walked = [t for t in trail if math.hypot(t[2] - t[0], t[3] - t[1]) > 12]
    assert walked and abs(walked[0][0] - cx) < 0.01 and abs(walked[0][1] - cy) < 0.01, "the walk does not start where the route does"
    assert all(min(t[1], t[3]) >= ry - 1 for t in walked), "a long stroke where the trail is dashed"

    def off_chord(x, y):
        return abs((ox - cx) * (y - cy) - (oy - cy) * (x - cx)) / math.hypot(ox - cx, oy - cy)

    north = [t for t in trail if t[1] > cy + 5 and t[3] > cy + 5]
    assert len(north) > 4 and max(math.hypot(t[2] - t[0], t[3] - t[1]) for t in north) < 9.5, "the flight is not dashed"
    assert 8 < max(off_chord(t[0], t[1]) for t in north) < 40, "the flight does not bow out"
    near_end = min(north, key=lambda t: math.hypot(t[2] - ox, t[3] - oy))
    assert math.hypot(near_end[2] - ox, near_end[3] - oy) < 16 and off_chord(near_end[2], near_end[3]) < 6,         ("the flight does not come down where it should", near_end)
    ex, ey, _z = ns.GlobeWhere(1, -1867, -5197)
    assert [t for t in trail if t[0] > ex + 30], "the boat's two halves are not joined over the sea"
    dots = [m for m in marks("trail") if m.icon.endswith("mark_dot")]
    assert len(dots) == 1, "no dot where the step after ends"
    at(dots[0], 1677, -4315)
    ns.Set("globeRoute", False)
    assert not strokes("trail") and not marks("trail"), "switched off, the trail stayed"
    ns.Set("globeRoute", True)
    lua.execute("STUB.trailList = {} PatchwerkForever.Trails:Changed()")
    assert not strokes("trail"), "the trail stayed after the route was gone"

    step("flight points: yours and the neutral ones, from zone level in; where marks crowd, one is kept")
    lua.execute('''
        STUB.TaxiAt(1414, 25, 'The Crossroads', -437, -2596, 1, false, 'TaxiNode_Known')
        STUB.TaxiAt(1414, 80, 'Ratchet', -894, -3773, 0, true, 'TaxiNode_NotInThisGame')
        STUB.TaxiAt(1414, 32, 'Theramore', -3828, -4517, 2, false, 'TaxiNode_Known')
    ''')
    ns.Marks.Changed("flights")
    assert not marks("flights"), "flight points with the whole continent in view"
    go(-1005.6, -3841.6, 900)
    ms = marks("flights")
    assert [m.name for m in ms] == ["The Crossroads"], ("the Alliance's, or the one crowded by the boat", [m.name for m in ms])
    assert ms[0].atlas and ms[0].icon == "TaxiNode_Known", "the game's own picture for it is not used"
    at(ms[0], -437, -2596)
    go(-1005.6, -3841.6, 4000)
    ms = marks()
    port = [m for m in ms if m.name == "Ratchet"]
    assert sorted(m.source for m in port if m.source != "towns") == ["crossings", "flights"], "closer in, the two marks at Ratchet are not both shown"
    flight = [m for m in port if m.source == "flights"][0]
    assert not flight.atlas and flight.icon.endswith("mark_flightoff"), flight.icon
    assert tip_says(flight.mark) == ["Flight Point", "Not discovered yet: speak to the flight master there."]
    ns.Set("globeFlights", False)
    assert not marks("flights")
    ns.Set("globeFlights", True)

    step("herb and ore nodes, close in: those round the middle of the picture, asked for again only when it moves")
    go(-442, -2598, 2000)
    assert not marks("nodes"), "nodes shown from too far out"
    go(-442, -2598, 3500)
    ms = marks("nodes")
    assert sorted(m.name for m in ms) == ["Copper Vein", "Peacebloom"], [m.name for m in ms]
    at(named(ms, "Peacebloom"), -600, -2750)
    assert named(ms, "Peacebloom").icon == 133939 and list(named(ms, "Copper Vein").mark.lines.values()) == ["Ore"]
    asks = stub.nodeAsks
    frames(30)
    stub.cursor[1], stub.cursor[2] = 40, 40
    frames(5)
    assert stub.nodeAsks == asks, "the nodes are asked for again though nothing moved"
    go(-3000, -3000, 3500)
    assert stub.nodeAsks > asks and [m.name for m in marks("nodes")] == ["Far Herb"], "the nodes did not follow the picture"

    step("My Route's stops, numbered: a click lists what can be done with one")
    R = G.PatchwerkForever.MyRoute
    for label, wx, wy in (("First", -600.0, -3000.0), ("Second", -800.0, -3400.0), ("Third", -300.0, -2900.0)):
        assert R.Add(R, lua.table_from({"kind": "spot", "map": 1, "x": wx, "y": wy, "label": label})), "the stop was not added"
    go(-600, -3000, 900)
    ms = marks("stops")
    assert sorted(m.text for m in ms) == ["1", "2", "3"], [m.text for m in ms]
    second = [m for m in ms if m.text == "2"][0]
    at(second, -800, -3400)
    assert second.icon.endswith("mark_badge") and "My Route: Stop 2 of 3" in tip_says(second.mark)
    r = ns.GlobeState().look.r
    point_at(-800.0, -3400.0)
    click()
    assert abs(ns.GlobeState().look.r - r) < 1e-6, "the click on a stop also zoomed to the zone under it"
    options = [k.text for k in stub.menu.kids.values()]
    assert options == ["Go Here First", "Move Earlier", "Move Later", "Remove From My Route"], options
    [k for k in stub.menu.kids.values() if k.text == "Move Earlier"][0].click()
    ms = marks("stops")
    first = [m for m in ms if m.text == "1"][0]
    at(first, -800, -3400)
    point_at(-800.0, -3400.0)
    click()
    options = [k.text for k in stub.menu.kids.values()]
    assert options == ["Go Here First", "Move Later", "Remove From My Route"], options
    [k for k in stub.menu.kids.values() if k.text == "Remove From My Route"][0].click()
    ms = marks("stops")
    assert sorted(m.text for m in ms) == ["1", "2"] and len(R.Entries(R)) == 2, "the stop was not removed"
    point_at(-300.0, -2900.0)
    click()
    [k for k in stub.menu.kids.values() if k.text == "Go Here First"][0].click()
    assert R.State(R)[1], "Go Here First did not lead the route there"
    R.Clear(R)
    assert not marks("stops"), "the stops stayed after the list was emptied"

    step("the map pin: Ctrl-click sets it on the zone's own map; a click tracks it, Shift-click links it, Ctrl-click clears it")
    x, y = point_at(-1500.0, -3000.0)
    r = ns.GlobeState().look.r
    stub.ctrl = True
    click()
    stub.ctrl = False
    pin = stub.pin
    assert pin and pin.uiMapID == 1413, ("the pin is not on the Barrens' own map", pin and pin.uiMapID)
    wantx, wanty = lua.eval("STUB.ToMap(1413, -1500, -3000)")
    assert abs(pin.position.x - wantx) < 1e-3 and abs(pin.position.y - wanty) < 1e-3, (pin.position.x, wantx, pin.position.y, wanty)
    assert abs(ns.GlobeState().look.r - r) < 1e-6 and not stub.tracked, "setting the pin also zoomed, or tracked it"
    pins = marks("pin")
    assert len(pins) == 1 and pins[0].icon.endswith("mark_pinoff"), "the pin is not shown"
    at(pins[0], -1500, -3000, dy=10)
    stub.cursor[1], stub.cursor[2] = pins[0].x, pins[0].y + ns.GlobeState().lift
    frames(2)
    assert stub.tip.title == "Map Pin" and "Click: how to get there" in list(stub.tip.lines.values()) and "Ctrl-click: remove it" in list(stub.tip.lines.values())
    click()
    lead = ns.CardState().buttons.lead
    assert lead.text == "Take Me There" and ns.CardState().buttons.clear, "a click on the pin did not open its card"
    lead.scripts["OnClick"](lead)
    assert lead.text == "Stop Leading Me"
    ns.CardClose()
    frames(2)
    assert stub.tracked is True and marks("pin")[0].icon.endswith("mark_pin"), "a click on the pin did not track it"
    stub.shift = True
    click()
    stub.shift = False
    assert stub.linked and "worldmap" in stub.linked, "Shift-click did not link the pin"
    stub.ctrl = True
    click()
    assert stub.pin is None and not marks("pin") and stub.tracked is False, "Ctrl-click on the pin did not clear it"
    stub.noPinOn = 1413                          # (where the zone's map takes no pin, the continent's does)
    point_at(-1500.0, -3000.0)
    click()
    assert stub.pin and stub.pin.uiMapID == 1414, "the pin did not fall back to the continent's map"
    wantx, wanty = lua.eval("STUB.ToMap(1414, -1500, -3000)")
    assert abs(stub.pin.position.x - wantx) < 1e-4 and abs(stub.pin.position.y - wanty) < 1e-4
    stub.noPinOn = None
    stub.ctrl = False
    assert chat() == "", "something was said"
    ns.GlobeKey("pin")                           # (by key: at the middle of the picture, which the pin is not at)
    frames(3)
    wantx, wanty = lua.eval("STUB.ToMap(1413, -600, -3000)")
    assert stub.pin.uiMapID == 1413 and abs(stub.pin.position.x - wantx) < 1e-3 and abs(stub.pin.position.y - wanty) < 1e-3, \
        "Set Or Clear The Map Pin did not set it at the middle of the picture"
    ns.GlobeKey("pin")
    frames(3)
    assert stub.pin is None, "pressed again with the pin at the middle, it did not clear it"
    view.scripts["OnMouseWheel"](view, -1)
    frames(60)

    step("your quests: numbered where each is done, a ? where one is handed in")
    lua.execute('''
        STUB.QuestAt(870, 'The Forgotten Pools', 1, -1100, -2900)
        STUB.QuestAt(871, 'Disrupt the Attacks', 1, -500, -3300)
        STUB.QuestAt(872, 'Plainstrider Menace', 1, -437, -2596)
        STUB.QuestAt(873, 'A Quest With No Place', 1, 0, 0)
        STUB.quests[873].uiMap = 0
        STUB.quests[870].objectives = { { text = 'Explore the pools', finished = false }, { text = 'Find the fissure', finished = true } }
        STUB.quests[872].done = true
        STUB.questOrder = { 870, 873, 871, 872 }
        STUB.focus = 0
    ''')
    stub.Fire("QUEST_LOG_UPDATE")
    go(-600, -3000, 900)
    ms = marks("quests")
    assert sorted(m.name for m in ms) == ["Disrupt the Attacks", "Plainstrider Menace", "The Forgotten Pools"], [m.name for m in ms]
    pools, attacks, menace = named(ms, "The Forgotten Pools"), named(ms, "Disrupt the Attacks"), named(ms, "Plainstrider Menace")
    at(pools, -1100, -2900)
    assert (pools.text, attacks.text, menace.text) == ("1", "2", None), (pools.text, attacks.text, menace.text)
    assert pools.icon.endswith("mark_badge") and menace.icon.endswith("mark_ask") and pools.size == 18
    assert not [m for m in marks() if m.name == "The Crossroads"], "the flight point was kept over the quest handed in beside it"
    stub.cursor[1], stub.cursor[2] = pools.x, pools.y + ns.GlobeState().lift
    frames(2)
    tip = list(stub.tip.lines.values())
    assert stub.tip.title == "The Forgotten Pools" and tip[0] == "Quest" and tip[1] == "Explore the pools" and "Find the fissure" in tip[2], tip
    assert tip[-1] == "Click: route to this quest", tip

    step("a click chooses the quest: it is picked out, ringed, and turned to; a click on it again goes back")
    Ch = G.PatchwerkForever.Choice
    click()
    assert Ch.Get(Ch) and Ch.Get(Ch).id == 870 and stub.focus == 870, "the click did not choose the quest"
    x, y, _z = ns.GlobeWhere(1, -1100, -2900)
    assert abs(x) < 1 and abs(y) < 1 and abs(ns.GlobeState().look.r - 1440) < 2, ("the globe did not turn to the quest", x, y, ns.GlobeState().look.r)
    ms = marks("quests")
    pools = named([m for m in ms if m.name], "The Forgotten Pools")
    assert pools.size == 26 and pools.mark.picked, "the chosen quest is not picked out"
    rings = [m for m in ms if m.icon.endswith("mark_ring")]
    assert len(rings) == 1 and rings[0].size >= 34, "no ring round where the chosen quest is done"
    at(rings[0], -1100, -2900)
    stub.cursor[1], stub.cursor[2] = pools.x, pools.y + ns.GlobeState().lift
    frames(2)
    assert "Click: go back to your main route" == list(stub.tip.lines.values())[-1]
    click()
    assert Ch.Get(Ch) is None and not [m for m in marks("quests") if m.icon.endswith("mark_ring")], "the second click did not go back"
    lua.execute("PatchwerkForever.Following:Set({ kind = 'quest', quest = 871, key = 'q871' })")
    assert named([m for m in marks("quests") if m.name], "Disrupt the Attacks").size == 26, "the quest the route follows is not picked out"
    lua.execute("PatchwerkForever.Following:Set(nil)")
    lua.execute("PatchwerkForever.Choice:Set('quest', 871)")       # (as a click on it in the tracker does)
    frames(90)
    x, y, _z = ns.GlobeWhere(1, -500, -3300)
    assert abs(x) < 1 and abs(y) < 1, "a quest chosen in the tracker did not turn the globe to it"
    Ch.Clear(Ch)
    ns.Set("globeQuests", False)
    assert not marks("quests"), "switched off, the quests stayed"
    ns.Set("globeQuests", True)

    step("quests on offer in the zone at the middle of the picture, from zone level in")
    lua.execute('''
        STUB.OfferAt(1413, 900, "Sergra's Task", -100, -3000, false)
        STUB.OfferAt(1413, 901, 'One You Hold', -700, -3100, true)
    ''')
    stub.Fire("QUESTLINE_UPDATE")
    go(-600, -3000, 900)
    under = [u.name for m in ns.Marks.Shown().values() if m.more for u in m.more.values()]
    assert marks("offers") or "Sergra's Task" in under, "a quest on offer is gone without a word"
    go(-100, -3000, 3000)                        # (close in, nothing lies on it)
    offers = marks("offers")
    assert stub.offersAsked == 1413 and [m.name for m in offers] == ["Sergra's Task"], [m.name for m in offers]
    at(offers[0], -100, -3000)
    assert offers[0].icon.endswith("mark_bang") and tip_says(offers[0].mark) == ["Available Quest"]
    go(-600, -3000, 500)
    assert not marks("offers"), "offers shown with the whole continent in view"

    step("a guide's steps, numbered from the one you are on; a side list's quests, and a click follows that list")
    lua.execute(GUIDES)
    stub.guideOn, stub.sideOn = True, True
    go(-600, -3000, 900)
    frames(200)                                  # (the steps are read again every few seconds)
    steps = marks("steps")
    now = named(steps, "Kill 8 Plainstriders")
    at(now, -700, -2700)
    assert now.text == "1" and now.size == 24 and tip_says(now.mark)[0] == "Fake Guide: The Step You Are On", tip_says(now.mark)
    after = named(steps, "Turn in Plainstrider Menace")
    assert after.text == "2" and tip_says(after.mark)[0] == "Fake Guide: Step 5"
    side = named(steps, "Pick up Leaders of the Fang")
    assert side.icon.endswith("mark_bang") and "Dungeon Journal" in tip_says(side.mark)
    point_at(-1700.0, -3500.0)
    click()
    choice = Ch.Get(Ch)
    assert choice and choice.kind == "guide" and choice.id == "side", "the click did not follow the side list"
    Ch.Clear(Ch)
    stub.guideOn, stub.sideOn = False, False
    frames(200)
    assert not marks("steps"), "the steps stayed after the guide stopped"

    step("Next Mark, by key: the globe turns to each mark in turn, and Fit presses the one at the middle")
    go(-600, -3000, 900)
    ms = [m for m in marks() if m.name]
    assert len(ms) >= 4
    first = min(ms, key=lambda m: math.hypot(m.x, m.y))
    ns.GlobeKey("next")
    frames(90)
    middle = [m for m in marks() if m.name and math.hypot(m.x, m.y) < 1.5]
    assert [m.name for m in middle] == [first.name] and stub.tip.title == first.name, ([m.name for m in middle], first.name, stub.tip.title)
    seen = {first.name}
    for _ in range(2):
        ns.GlobeKey("next")
        frames(90)
        # (the one meant: at the middle, or a little aside where it stands beside your arrow or out of a stack)
        meant = ns.Marks.State().hot
        assert meant and meant not in seen and stub.tip.title == meant, ("Next Mark went back to one it had been to", meant, seen)
        seen.add(meant)
    while ns.Marks.State().hot != "The Forgotten Pools":
        ns.GlobeKey("next")
        frames(90)
        assert len(seen) < 30
        seen.add(len(seen))
    ns.GlobeKey("fit")
    frames(90)
    assert Ch.Get(Ch) and Ch.Get(Ch).id == 870, "Fit did not press the mark at the middle"
    Ch.Clear(Ch)
    view.scripts["OnMouseWheel"](view, 1)
    frames(60)

    step("the Route button: what the route follows, the map pin added to My Route, My Route's editor beside the globe")
    button = ns.QuestsState().button
    assert button and button.text == "Route", "no Route button"
    button.scripts["OnClick"](button)
    assert stub.menu.title == "Route" and [k.text for k in stub.menu.kids.values()] == ["Follow"], [k.text for k in stub.menu.kids.values()]
    follow = list(stub.menu.kids[1].kids.values())
    assert [k.text for k in follow][0] == "Auto" and "My Route" in [k.text for k in follow], [k.text for k in follow]
    assert follow[0].selected() is True
    [k for k in follow if k.text == "My Route"][0].click()
    F = G.PatchwerkForever.Focus
    assert F.Get(F) == "route", "picking My Route did not make it the focus"
    F.Set(F, "auto")
    lua.execute('''
        STUB.PinAt(1, -1500, -3000)
        function PatchwerkForever_Thread_Tracker_OpenMyRoute(anchor) STUB.editorBeside = anchor return true end
    ''')
    menu_key(ns, "route")                         # (the Route Menu key opens the same list)
    names = [k.text for k in stub.menu.kids.values()]
    assert names == ["Follow", "Add Map Pin To My Route", "Edit My Route"], names
    stub.menu.kids[2].click()
    stops = list(R.Entries(R).values())
    assert len(stops) == 1 and stops[0].kind == "spot" and abs(stops[0].x + 1500) < 1 and abs(stops[0].y + 3000) < 1, "the pin was not added to My Route"
    stub.menu.kids[2].click()
    assert "already in My Route" in chat() and len(R.Entries(R)) == 1
    stub.menu.kids[3].click()
    assert lua.eval("STUB.editorBeside == PatchwerkForever_Thread_GlobeWindow"), "My Route's editor was not opened beside the globe"
    R.Clear(R)
    stub.pin = None
    stub.Fire("USER_WAYPOINT_UPDATED")

    step("Tracker (Thread)'s list stays where it is kept, behind the globe's window: it is never moved beside the globe")
    lua.execute('''
        STUB.docks = 0
        function PatchwerkForever_Thread_Tracker_Dock(anchor) STUB.docks = STUB.docks + 1 return anchor ~= nil end
    ''')
    ns.Toggle()
    ns.Toggle(True)
    frames(3)
    ns.GlobeFull(True)
    frames(3)
    ns.GlobeFull(False)
    frames(3)
    assert stub.docks == 0, "the tracker was moved beside the globe"
    assert window.strata == "HIGH", ("the globe's window is not drawn over the tracker (which is LOW)", window.strata)
    menu_key(ns, "route")
    names = [k.text for k in stub.menu.kids.values()]
    assert "Tracker Beside The Globe" not in names, names
    assert ns.Get("globeTracker") is None, "the setting Tracker Beside The Globe is still there"
    ns.Toggle()
    ns.Toggle(True)
    frames(3)
    assert stub.docks == 0, "the tracker was moved when the globe closed or opened"
    ns.Kept().questsByZone = True                  # (under the zones' headings, as the game's log: the other order in what is new)
    step("the quest log: a book over the globe, off as it comes; its cover swings open; your quests under their heading, a click "
         "turns the page to one")
    lua.execute("""
        local info = C_QuestLog.GetInfo
        C_QuestLog.GetInfo = function(i)
            local out = info(i)
            if out and out.questID then out.level = STUB.quests[out.questID].level end
            return out
        end
        C_QuestLog.GetMaxNumQuestsCanAccept = function() return 25 end
        C_QuestLog.GetQuestWatchType = function(id)
            for _, w in ipairs(STUB.watched) do if w == id then return 0 end end
            return nil
        end
        C_QuestLog.AddQuestWatch = function(id) table.insert(STUB.watched, id) end
        C_QuestLog.RemoveQuestWatch = function(id)
            for i = #STUB.watched, 1, -1 do if STUB.watched[i] == id then table.remove(STUB.watched, i) end end
        end
        QuestUtil = { OpenQuestDetails = function(id) STUB.details = id end }
        STUB.quests[870].level = 12
    """)
    stub.Fire("QUEST_LOG_UPDATE")
    before = (window.width, window.height)
    st = size(840, 660)
    assert st.w == 820 and not ns.Get("globeQuestLog"), "the quest log is not off as it comes"
    ql = ns.QuestLogState()
    assert ql.button and ql.button.text == "Quest Log" and not ql.shown, "no Quest Log button, or the book shown while off"
    assert not ns.GlobeCovered(), "the globe is covered with the book shut"
    look_was = (ns.GlobeState().look.lat, ns.GlobeState().look.lon, ns.GlobeState().look.r)
    ql.button.scripts["OnClick"](ql.button)
    frames(3)
    ql, st = ns.QuestLogState(), ns.GlobeState()
    same = lua.eval("function(a, b) return rawequal(a, b) end")
    # (the book comes up over the picture, shut, and its cover swings open; the picture keeps its size)
    assert ns.Get("globeQuestLog") and ql.shown and ql.open and ns.GlobeCovered(), "the button did not open the book"
    assert st.w == 820 and window.width == 840 and ns.GlobeSideWidth() == 0, ("the picture made room for the book", st.w, window.width)
    assert ql.size[1] <= st.w * 0.95 + 1 and ql.size[2] <= st.h * 0.95 + 1, ("the book is not over the picture", ql.size[1], ql.size[2])
    assert abs(ql.size[1] / ql.size[2] - 1.5) < 0.02, "the open book is not three wide for two high"
    assert 0 < ql.phase < 0.2 and ql.cover.shown and ql.cover.icon.endswith("cover") and not ql.buttons.close.shown, "the book is not shut as it comes"
    widths = []
    for _ in range(60):
        frames(1)
        widths.append((ns.QuestLogState().phase, ns.QuestLogState().cover.shown and ns.QuestLogState().cover.icon))
    assert [w for w in widths if w[1] and w[1].endswith("cover_in")], "the cover's inside never showed as it swung over"
    ql = ns.QuestLogState()
    assert ql.phase == 1 and not ql.cover.shown and ql.buttons.close.shown and ql.left.alpha == 1 and ql.right.alpha == 1, "the book did not open"
    rows = [(r.kind, r.text, r.right) for r in ql.rows.values()]
    assert rows == [("heading", "The Barrens", "4"), ("quest", "The Forgotten Pools", ""), ("line", "- Explore the pools", ""),
                    ("line", "Find the fissure", ""), ("quest", "A Quest With No Place", ""), ("quest", "Disrupt the Attacks", ""),
                    ("quest", "Plainstrider Menace", "Complete")], rows
    assert ql.count == "4/25", ql.count
    # (a quest's name in ink, its level apart in the colour of its difficulty; a zone's heading with the game's
    # collapse button and a double rule under it)
    levels = [r.level for r in ql.rows.values()]
    assert levels[1].endswith("[12]|r") and levels[1].startswith("|cff") and levels[4] == "", levels
    # (the words keep their size through the redrawing every few seconds: they once grew at each)
    size_before = ql.rows[2].frame.text.size
    assert size_before and abs(size_before - 12 * 1.06) < 1e-6, size_before
    frames(500)
    assert ns.QuestLogState().rows[2].frame.text.size == size_before, "the list's words grow at each redrawing"
    head_row = ql.rows[1].frame
    assert head_row.fold[1].shown and head_row.fold[2].shown and all(t.shown for t in head_row.rules.values()), \
        "a zone's heading has no sign or rule"
    assert not ql.rows[2].frame.fold[1].shown and not any(t.shown for t in ql.rows[2].frame.rules.values()), "a quest has a heading's rule"
    # (opened, the first quest is selected: its details on the right page)
    assert ql.picked == 870 and ql.detail == 870 and ql.title == "The Forgotten Pools", "the book opened with no quest selected"
    # (room at a line's right is kept only where the line has a word there)
    assert [r.frame.roomy for r in ql.rows.values()] == [False] + [True] * 5 + [False], "a line with no word at its right keeps room for one"
    # (ink: the words are dark, with no shadow under them)
    assert all(max(r.frame.text.colour.values()) < 0.6 and r.frame.text.shadow in (0, 0.75) for r in ql.rows.values()), (
        "the list is not in ink", [(tuple(r.frame.text.colour.values()), r.frame.text.shadow) for r in ql.rows.values()])

    def row(text):
        return [r for r in ns.QuestLogState().rows.values() if r.text.endswith(text)][0]

    pools = row("The Forgotten Pools")
    pools.frame.scripts["OnEnter"](pools.frame)
    tip = list(stub.tip.lines.values())
    assert stub.tip.title == "The Forgotten Pools" and tip[1] == "Explore the pools" and tip[-1].startswith("Right-click:"), tip
    pools.frame.scripts["OnLeave"](pools.frame)
    attacks = row("Disrupt the Attacks")
    attacks.frame.scripts["OnClick"](attacks.frame, "LeftButton")
    ql = ns.QuestLogState()
    # (a click selects it: the page turns to it, and the globe stays where it was)
    assert ql.detail == 871 and ql.title == "Disrupt the Attacks" and ql.turn == 0, "a click in the list did not turn the page to the quest"
    frames(12)
    ql = ns.QuestLogState()
    assert 0 < ql.turn < 1 and ql.sheet.shown and ql.right.alpha < 1, "the page does not turn"
    # (depth: the turning leaf throws its shadow on the page under it; the fold at the spine, the ribbon's shadow,
    # the overview's and the buttons' are there all the while)
    dp = ql.depth
    assert dp.castSheet.shown and dp.castSheet.icon.endswith("gutter"), "the turning page throws no shadow"
    assert dp.ribbon.shown and dp.ribbon.icon.endswith("ribbon") and dp.foldR.icon.endswith("gutter") and dp.well.icon.endswith("well"), \
        "the book's shadows are missing"
    assert len(dp.buttons) == 4 and all(len(nine) == 9 and all(t.icon.endswith("soft") and t.shown for t in nine.values())
                                        for nine in dp.buttons.values()), "the buttons have no shadows"
    assert len(dp.overview) == 9 and dp.press.icon.endswith("press"), "the overview lies flat on the page"
    frames(30)
    ql = ns.QuestLogState()
    assert ql.turn == 1 and not ql.sheet.shown and ql.right.alpha == 1, "the page did not come to rest"
    assert not ql.depth.castSheet.shown and not ql.depth.castCover.shown, "a leaf's shadow stays when the leaves are at rest"
    look = ns.GlobeState().look
    assert (look.lat, look.lon, look.r) == look_was, "a click in the list turned the globe"
    assert Ch.Get(Ch) is None, "a click in the list routed to the quest"
    assert ql.picked == 871 and row("Disrupt the Attacks").picked, "the quest clicked is not picked out in the list"
    mark = named([m for m in marks("quests") if m.name], "Disrupt the Attacks")
    assert mark.size == 26 and [m for m in marks("quests") if m.icon.endswith("mark_ring")], "the quest clicked is not picked out on the globe"
    # (a quest with no place: no map on its page; Show On Globe shuts the book and says so)
    nowhere = row("A Quest With No Place")
    nowhere.frame.scripts["OnClick"](nowhere.frame, "LeftButton")
    ql = ns.QuestLogState()
    assert ql.title == "A Quest With No Place", ql.title
    assert ql.overview.none and ql.overview.region is None, "a quest with no place has a map"
    ql.buttons.show.scripts["OnClick"](ql.buttons.show)
    assert "no place on the map" in chat(), "a quest with no place said nothing"
    ql = ns.QuestLogState()
    assert not ql.open and not ns.Get("globeQuestLog") and ql.shown, "Show On Globe did not shut the book"
    frames(40)
    ql = ns.QuestLogState()
    assert not ql.shown and ql.phase == 0 and not ns.GlobeCovered(), "the book did not shut"
    ns.Set("globeQuestLog", True)
    frames(70)
    assert ns.QuestLogState().picked == ns.QuestLogState().detail, "the book did not open again at the quest selected"

    step("the quest log: a right-click routes to a quest, opens its details, tracks it, adds it to My Route; a heading folds")
    pools = row("The Forgotten Pools")
    pools.frame.scripts["OnClick"](pools.frame, "RightButton")
    names = [k.text for k in stub.menu.kids.values()]
    assert stub.menu.title == "The Forgotten Pools" and names == ["Quest Details", "Show On Globe", "Route To Quest", "Add To My Route", "Track Quest", "Abandon Quest"], names
    stub.menu.kids[3].click()
    frames(90)
    assert Ch.Get(Ch) and Ch.Get(Ch).id == 870, "Route To Quest did not route to it"
    assert row("The Forgotten Pools").routed and not row("Disrupt the Attacks").routed, "the quest routed to is not marked in the list"
    pools.frame.scripts["OnClick"](pools.frame, "RightButton")
    assert stub.menu.kids[3].text == "Stop Routing To Quest"
    stub.menu.kids[3].click()
    assert Ch.Get(Ch) is None, "Stop Routing To Quest did not go back"
    pools.frame.scripts["OnClick"](pools.frame, "RightButton")
    stub.menu.kids[1].click()
    ql = ns.QuestLogState()
    assert ql.detail == 870 and ql.open and stub.details is None, "Quest Details did not turn the book's page to it"
    stub.menu.kids[5].click()
    assert 870 in list(stub.watched.values()), "Track Quest did not track it"
    pools.frame.scripts["OnClick"](pools.frame, "RightButton")
    assert stub.menu.kids[5].text == "Untrack Quest"
    stub.menu.kids[5].click()
    assert 870 not in list(stub.watched.values()), "Untrack Quest did not untrack it"
    pools.frame.scripts["OnClick"](pools.frame, "RightButton")
    stub.menu.kids[4].click()
    stops = list(R.Entries(R).values())
    assert len(stops) == 1 and stops[0].kind == "quest" and stops[0].id == 870, "Add To My Route did not add it"
    pools.frame.scripts["OnClick"](pools.frame, "RightButton")
    assert "Add To My Route" not in [k.text for k in stub.menu.kids.values()], "Add To My Route offered for a quest in it"
    R.Clear(R)
    heading = ns.QuestLogState().rows[1]
    heading.frame.scripts["OnClick"](heading.frame, "LeftButton")
    rows = [(r.kind, r.text) for r in ns.QuestLogState().rows.values()]
    assert rows == [("heading", "The Barrens")] and ns.QuestLogState().count == "4/25", rows
    folded_row = ns.QuestLogState().rows[1]
    assert folded_row.right == "4", "a folded zone does not say how many are in it"
    heading.frame.scripts["OnEnter"](heading.frame)
    assert stub.tip.title == "The Barrens" and list(stub.tip.lines.values()) == ["4 quests", "Click: unfold it"], list(stub.tip.lines.values())
    heading.frame.scripts["OnLeave"](heading.frame)
    heading.frame.scripts["OnClick"](heading.frame, "LeftButton")
    assert len(ns.QuestLogState().rows) == 7, "the heading did not unfold"

    step("the quest log: Dungeon Journal (Stitch)'s stops under your quests; a click turns the globe, a right-click follows the list")
    lua.execute("""
        PatchwerkForever.Guides:Register('fdj', { name = 'Dungeon Journal', Side = function() return true end, Read = function(count)
            if not STUB.journalOn then return nil end
            return { source = 'fdj', reader = 'Dungeon Journal', side = true, guide = 'Dungeon Journal: Wailing Caverns', index = 1,
                total = 2, quest = 914, kind = 'accept', key = 'j', lines = { { text = 'Accept: Leaders of the Fang' } },
                map = 1, x = -1700, y = -3500, after = {},
                ahead = { { index = 2, quest = 959, kind = 'turnin', lines = { { text = 'Turn in: Trouble at the Docks' } },
                    map = 1, x = -950, y = -3780 } } }
        end })
    """)
    stub.journalOn = True
    frames(200)                                  # (the journal's list is read again every few seconds)
    rows = [(r.kind, r.text, r.right) for r in ns.QuestLogState().rows.values()][7:]
    assert rows == [("heading", "Dungeon Journal: Wailing Caverns", "2"), ("stop", "Accept: Leaders of the Fang", "Next"),
                    ("stop", "Turn in: Trouble at the Docks", "")], rows
    docks = row("Trouble at the Docks")
    docks.frame.scripts["OnClick"](docks.frame, "LeftButton")
    frames(90)
    x, y, _z = ns.GlobeWhere(1, -950, -3780)
    assert abs(x) < 1 and abs(y) < 1 and row("Trouble at the Docks").picked, ("a click on a stop did not turn the globe to it", x, y)
    assert not ns.QuestLogState().shown, "a click on a stop did not shut the book"
    assert not [m for m in marks("quests") if m.icon.endswith("mark_ring")], "a quest is still picked out with a stop picked"
    ns.Set("globeQuestLog", True)
    frames(70)
    ql = ns.QuestLogState()
    assert row("Trouble at the Docks").picked and ql.empty and ql.title is None, "opened again, the stop is not still selected"
    docks.frame.scripts["OnClick"](docks.frame, "RightButton")
    names = [k.text for k in stub.menu.kids.values()]
    assert names == ["Show On Globe", "Follow This List"], names
    stub.menu.kids[2].click()
    assert Ch.Get(Ch) and Ch.Get(Ch).kind == "guide" and Ch.Get(Ch).id == "fdj", "Follow This List did not follow it"
    frames(3)
    assert row("Leaders of the Fang").routed, "the stop the list leads to is not marked"
    docks.frame.scripts["OnClick"](docks.frame, "RightButton")
    assert [k.text for k in stub.menu.kids.values()][1] == "Back To Your Main Route"
    stub.menu.kids[2].click()
    assert Ch.Get(Ch) is None
    stub.journalOn = False
    frames(200)
    assert len(ns.QuestLogState().rows) == 7 and ns.QuestLogState().picked is None, "the journal's stops stayed after it stopped"

    step("the quest log by keys, in the Show menu, full screen and in a small window; Step Out, a click beside the book and the "
         "window closing shut it; with Reduce Motion it does not move")
    ns.GlobeKey("nextquest")
    assert ns.QuestLogState().picked == 870 and ns.QuestLogState().open, "Next Quest did not select the first quest in the book"
    ns.GlobeKey("nextquest")
    ns.GlobeKey("nextquest")
    chat()
    assert ns.QuestLogState().picked == 871 and ns.QuestLogState().detail == 871, "Next Quest did not go on down the list"
    menu_key(ns, "show")
    boxes = [k for k in stub.menu.kids.values() if k.text == "Quest Log"]
    assert boxes and boxes[0].selected() is True, "the Show menu has no Quest Log"
    ns.GlobeFull(True)
    frames(3)
    ql = ns.QuestLogState()
    assert ns.GlobeState().w == 1002 - 20 and ql.size[1] > 800, ("full screen, the book did not grow with the picture", ns.GlobeState().w, ql.size[1])
    ns.GlobeFull(False)
    frames(3)
    ns.GlobeKey("questlog")
    assert not ns.Get("globeQuestLog") and ns.QuestLogState().shown and not ns.QuestLogState().open, "the key did not shut the book"
    frames(40)
    assert not ns.QuestLogState().shown and ns.GlobeState().w == 820, "the book did not go"
    assert named([m for m in marks("quests") if m.name], "Disrupt the Attacks").size == 18, "shut, the book's pick stayed on the globe"
    st = size(400, 500)
    assert st.w == 380
    slash("quests")
    frames(70)
    st, ql = ns.GlobeState(), ns.QuestLogState()
    assert ql.shown and st.w == 380 and window.width == 400, ("a small window was widened for the book", st.w, window.width)
    assert ql.size[1] <= 380 * 0.95 + 1 and ql.size[2] <= st.h * 0.95 + 1, "the book is larger than a small picture"
    slash("quests")
    frames(40)
    assert not ns.QuestLogState().shown and ns.GlobeState().w == 380, "shut, the window is not as it was left"
    size(*before)
    # (the wheel over the book zooms nothing; Step Out shuts the book before it steps out; so does a click beside it)
    ns.Set("globeQuestLog", True)
    frames(70)
    ql, r_was = ns.QuestLogState(), ns.GlobeState().look.r
    ql.dim.scripts["OnMouseWheel"](ql.dim, 1)
    frames(10)
    assert ns.GlobeState().look.r == r_was, "the wheel over the book zoomed the globe"
    ns.GlobeKey("back")
    frames(10)
    assert not ns.Get("globeQuestLog") and ns.GlobeState().look.r == r_was, "Step Out did not shut the book first"
    frames(40)
    ns.Set("globeQuestLog", True)
    frames(70)
    ql.dim.scripts["OnMouseUp"](ql.dim, "LeftButton")
    assert not ns.Get("globeQuestLog"), "a click beside the book did not shut it"
    frames(40)
    # (with Reduce Motion the book is simply there, and gone; its pages do not turn)
    ns.Set("globeStill", True)
    ns.Set("globeQuestLog", True)
    ql = ns.QuestLogState()
    assert ql.shown and ql.phase == 1 and not ql.cover.shown, "with Reduce Motion the book still opens slowly"
    pools = row("The Forgotten Pools")
    pools.frame.scripts["OnClick"](pools.frame, "LeftButton")
    assert ns.QuestLogState().turn == 1 and ns.QuestLogState().detail == 870, "with Reduce Motion the page still turns"
    ns.Set("globeQuestLog", False)
    assert not ns.QuestLogState().shown, "with Reduce Motion the book still shuts slowly"
    ns.Set("globeStill", False)
    # (the globe's window closing shuts the book: it is shut when the window opens again)
    ns.Set("globeQuestLog", True)
    frames(70)
    ns.Toggle()
    assert not ns.Get("globeQuestLog") and not ns.QuestLogState().shown, "closing the window did not shut the book"
    ns.Toggle(True)
    frames(3)
    assert not ns.QuestLogState().shown, "the book opened again with the window"
    view.scripts["OnMouseWheel"](view, 1)        # (the mouse again, not keys)
    frames(60)
    lua.execute("STUB.quests, STUB.questOrder, STUB.offers = {}, {}, {}")
    stub.Fire("QUEST_LOG_UPDATE")
    stub.Fire("QUESTLINE_UPDATE")

    step("places: the zone's towns and entrances with the game's icons and names, from zone level in")
    for key in ("globeFlights", "globeCrossings", "globeNodes"):
        ns.Set(key, False)                       # (so that nothing of theirs stands where a place does)
    lua.execute("""
        STUB.atlases['poi-town'], STUB.atlases.Raid = true, true
        STUB.PoiAt(1413, 501, 'The Crossroads', -442, -2598, 5, nil, 'Horde town')
        STUB.PoiAt(1413, 502, 'Northwatch Hold', -2100, -3600, nil, 'poi-town')
        STUB.PoiAt(1413, 503, 'Camp Taurajo', -2380, -1880, nil, 'a-picture-this-game-lacks')
        STUB.PoiAt(1413, 504, '', -1000, -3000, 6)
        STUB.EntranceAt(1413, 900, 'Wailing Caverns', -740, -2214, 'Dungeon')
        STUB.EntranceAt(1413, 901, 'Razorfen Downs', -1900, -2700, 'Raid')
    """)
    stub.Fire("AREA_POIS_UPDATED")
    go(-1200, -2800, 900)
    ms = marks("places")
    assert sorted(m.name for m in ms) == ["Camp Taurajo", "Northwatch Hold", "Razorfen Downs", "The Crossroads", "Wailing Caverns"],         [m.name for m in ms]
    town = named(ms, "The Crossroads")
    at(town, -442, -2598)
    assert town.icon == "Interface\\Minimap\\POIIcons" and not town.atlas, town.icon
    assert list(town.mark.coords.values()) == [5 / 16, 6 / 16, 0.25, 0.3125], "not the town's piece of the game's sheet of icons"
    assert tip_says(town.mark)[:2] == ["Place", "Horde town"]
    hold = named(ms, "Northwatch Hold")
    assert hold.atlas and hold.icon == "poi-town", "the game's own named picture was not used"
    assert named(ms, "Camp Taurajo").icon.endswith("mark_place"), "a picture this game lacks was not replaced by ours"
    cave, raid = named(ms, "Wailing Caverns"), named(ms, "Razorfen Downs")
    at(cave, -740, -2214)
    assert tip_says(cave.mark) == ["Dungeon", "open its map"] and cave.icon.endswith("mark_place")
    assert tip_says(raid.mark) == ["Raid", "open its map"] and raid.icon == "Raid"
    stub.cursor[1], stub.cursor[2] = cave.x, cave.y + ns.GlobeState().lift
    frames(2)
    assert stub.tip.title == "Wailing Caverns" and list(stub.tip.lines.values())[0] == "Dungeon" and list(stub.tip.lines.values())[-1] == "Click: open its map", stub.tip.title
    # (a click on a dungeon's entrance opens the dungeon's own map; a right-click goes back to the globe as it was)
    before = (ns.G.look.lat, ns.G.look.lon)
    click()
    opened = ns.FlatState()
    assert opened and opened.ui == "inside:43" and opened.name == "Wailing Caverns" and opened.inside.rooms >= 20, "no map of the dungeon"
    click("RightButton")
    assert ns.FlatState() is None and (ns.G.look.lat, ns.G.look.lon) == before
    go(-1200, -2800, 600)
    assert not marks("places"), "places shown from further out than a zone"
    go(-1200, -2800, 900)
    assert len(marks("places")) == 5
    ns.Set("globePlaces", False)
    assert not marks("places"), "switched off, the places stayed"
    ns.Set("globePlaces", True)

    step("your group: each member in their class's colour, grey when dead; none whose place the game keeps to itself")
    assert not marks("people")
    lua.execute("""
        STUB.group = {
            party1 = { name = 'Tessa', class = 'MAGE', className = 'Mage', x = -500, y = -2700, map = 1 },
            party2 = { name = 'Brom', class = 'WARRIOR', className = 'Warrior', x = STUB.secret, y = STUB.secret, map = 1 },
            party3 = { name = 'Ilse', class = 'WARRIOR', className = 'Warrior', x = -900, y = -3300, map = 1, dead = true },
            party4 = { name = 'Odo', class = 'MAGE', className = 'Mage' },
        }
    """)
    stub.Fire("GROUP_ROSTER_UPDATE")
    ms = marks("people")
    assert sorted(m.name for m in ms) == ["Ilse", "Tessa"], [m.name for m in ms]
    tessa, ilse = named(ms, "Tessa"), named(ms, "Ilse")
    at(tessa, -500, -2700)
    assert tessa.icon.endswith("mark_person") and [round(v, 2) for v in tessa.mark.tint.values()] == [0.25, 0.78, 0.92], "not in her class's colour"
    assert tip_says(tessa.mark) == ["Mage, In Your Group"]
    assert [round(v, 2) for v in ilse.mark.tint.values()] == [0.6, 0.6, 0.6] and tip_says(ilse.mark) == ["Warrior, In Your Group", "Dead"]
    town = [m for m in marks("places") if m.name == "The Crossroads"]
    assert not town or min(math.dist((town[0].x, town[0].y), (m.x, m.y)) for m in marks() if m.source != "places") >= 18, "a town kept over the friend standing in it"
    lua.execute("STUB.group.party1.x = -650")
    # (they are looked for again once a second has passed, which is seen within the half second after)
    frames(100)
    at(named(marks("people"), "Tessa"), -650, -2700)
    lua.execute("""
        STUB.raid = true
        STUB.group = {
            raid1 = { name = 'Walker', me = true, class = 'WARRIOR', className = 'Warrior', x = -442, y = -2598, map = 1 },
            raid2 = { name = 'Tessa', class = 'MAGE', className = 'Mage', x = -500, y = -2700, map = 1 },
        }
    """)
    stub.Fire("GROUP_ROSTER_UPDATE")
    assert [m.name for m in marks("people")] == ["Tessa"], "in a raid: not its members, or yourself among them"
    ns.Set("globePeople", False)
    assert not marks("people"), "switched off, they stayed"
    ns.Set("globePeople", True)
    assert len(marks("people")) == 1
    lua.execute("STUB.group, STUB.raid = {}, false")
    stub.Fire("GROUP_ROSTER_UPDATE")
    assert not marks("people"), "marks of a group you have left"

    step("guild members and friends: one mark a zone by its name, with how many are there and who; a click fits the zone")
    assert ns.Get("globeGuild") is False and ns.Get("globeFriends") is False, "the people you know are shown as it comes"
    lua.execute("""
        STUB.guild = {
            { isSelf = true, name = 'Walker', presence = 1, zone = 'The Barrens', level = 20, classID = 1, guid = 'Player-1-000A' },
            { isSelf = false, name = 'Tessa-Stormrage', presence = 1, zone = 'The Barrens', level = 23, classID = 8, guid = 'Player-1-0T' },
            { isSelf = false, name = 'Brom', presence = 4, zone = 'Durotar', level = 12, classID = 1, guid = 'Player-1-0B' },
            { isSelf = false, name = 'Ilse', presence = 3, zone = 'The Barrens', level = 60, classID = 8, guid = 'Player-1-0I' },
            { isSelf = false, name = 'Odo', presence = 2, zone = 'The Barrens', level = 60, classID = 8, guid = 'Player-1-0O' },
            { isSelf = false, name = 'Pim', presence = 1, zone = 'the crossroads', level = 18, classID = 99, guid = 'Player-1-0P' },
            { isSelf = false, name = 'Quill', presence = 1, zone = 'Somewhere Else Entirely', level = 18, classID = 1, guid = 'Player-1-0Q' },
            { isSelf = false, name = STUB.secret, presence = 1, zone = 'Durotar', level = 18, classID = 1 },
            { isSelf = false, name = 'Rook', presence = 1, zone = STUB.secret, level = 18, classID = 1 },
            { isSelf = false, name = 'Sly', presence = STUB.secret, zone = 'Durotar', level = 18, classID = 1 },
        }
        STUB.friends = {
            { connected = true, name = 'Tessa', area = 'The Barrens', level = 23, className = 'Mage', guid = 'Player-1-0T' },
            { connected = true, name = 'Sam', area = 'The Barrens', level = 30, className = 'Warrior', guid = 'Player-1-0S' },
            { connected = false, name = 'Una', area = 'Durotar', level = 9, className = 'Mage', guid = 'Player-1-0U' },
            { connected = true, name = 'Vex', area = 'Durotar', level = 0, guid = 'Player-1-0V' },
        }
        local function Playing(program, project, name, area, level, class, guid, online)
            return { accountName = 'someone', gameAccountInfo = { isOnline = online ~= false, clientProgram = program, wowProjectID = project,
                characterName = name, areaName = area, characterLevel = level, classFilename = class, playerGuid = guid } }
        end
        STUB.bnet = {
            Playing('WoW', 99, 'Wren', 'Durotar', 14, 'MAGE', 'Player-1-0W'),
            Playing('WoW', 1, 'Xan', 'Durotar', 70, 'MAGE', 'Player-9-0X'),           -- (in another of the games)
            Playing('App', nil, nil, nil, nil, nil, nil),
            Playing('WoW', 99, 'Sam', 'The Barrens', 30, 'WARRIOR', 'Player-1-0S'),    -- (a friend twice over: once)
            Playing('WoW', 99, 'Yule', 'Durotar', 14, 'MAGE', 'Player-1-0Y', false),
        }
    """)
    asks = lambda: list(stub.rosterAsks.values())
    NAME_AT = (-1765.63, -2443.745)              # (where the Barrens' name is written: the middle of the game's map of it)
    go(NAME_AT[0], NAME_AT[1], 700)
    frames(100)
    assert not marks("social") and not asks() and stub.friendAsks == 0, "switched off, people are shown or their lists asked for"
    ns.Set("globeGuild", True)
    ms = marks("social")
    assert sorted(m.name for m in ms) == ["Durotar", "The Barrens"], [m.name for m in ms]
    barrens, durotar = named(ms, "The Barrens"), named(ms, "Durotar")
    # (online and away; not yourself, the one offline, the one on the phone, the one nowhere on the globe, nor
    # those whose name, zone or presence the game keeps to itself; a town counts as its zone)
    assert barrens.text == "2" and durotar.text == "1", (barrens.text, durotar.text)
    at(barrens, NAME_AT[0], NAME_AT[1], 13)
    assert barrens.icon.endswith("mark_badge") and [round(v, 2) for v in barrens.mark.tint.values()] == [0.35, 1, 0.35]
    assert tip_says(barrens.mark) == ["|cffffd100Guild (2)|r", "Pim, Level 18, near your level", "|cff40c7ebTessa|r, Level 23, near your level", "zoom to this zone", "whisper someone here"], tip_says(barrens.mark)
    assert ns.SocialState().areasRead, "a town's name was matched without reading which zone it lies in"
    # (Durotar's name is not written on this stand-in's globe: its mark is over the middle of the zone)
    assert ns.G.NameAt("Durotar") is None and ns.G.NameAt("The Barrens") is not None
    x, y, _z = ns.G.Seen(durotar.mark.zone.mid, ns.GlobeState().look.r)
    assert abs(durotar.x - x) < 0.01 and abs(durotar.y - y - 13) < 0.01, "Durotar's mark is not over the middle of the zone"
    frames(40)
    assert len(asks()) == 1 and stub.friendAsks == 0, ("the roster was not asked for once", asks(), stub.friendAsks)
    frames(1000)                                 # (16 seconds)
    assert len(asks()) == 2 and asks()[1] - asks()[0] >= 15, ("the roster asked for more often than the game allows", asks())
    ns.Set("globeFriends", True)
    ms = marks("social")
    barrens, durotar = named(ms, "The Barrens"), named(ms, "Durotar")
    assert barrens.text == "3" and durotar.text == "3", (barrens.text, durotar.text)
    assert [round(v, 2) for v in barrens.mark.tint.values()] == [1, 0.86, 0.45]
    assert tip_says(barrens.mark) == ["|cffffd100Guild (2)|r", "Pim, Level 18, near your level",
                                                 "|cff40c7ebTessa|r, Level 23, near your level",
                                                 "|cffffd100Friends (1)|r", "|cffc79c6eSam|r, Level 30", "zoom to this zone", "whisper someone here"], tip_says(barrens.mark)
    assert tip_says(durotar.mark) == ["|cffffd100Guild (1)|r", "|cffc79c6eBrom|r, Level 12",
                                                 "|cffffd100Friends (2)|r", "Vex", "|cff40c7ebWren|r, Level 14", "zoom to this zone", "whisper someone here"], tip_says(durotar.mark)
    frames(1000)
    assert stub.friendAsks >= 1, "the friends list was not asked for"
    ns.Set("globeGuild", False)
    ms = marks("social")
    barrens = named(ms, "The Barrens")
    assert barrens.text == "2" and [round(v, 2) for v in barrens.mark.tint.values()] == [0.51, 0.77, 1]
    assert tip_says(barrens.mark)[:3] == ["|cffffd100Friends (2)|r", "|cffc79c6eSam|r, Level 30", "|cff40c7ebTessa|r, Level 23, near your level"], \
        tip_says(barrens.mark)
    n = len(asks())
    frames(1000)
    assert len(asks()) == n, "the roster asked for though guild members are not shown"
    # both off: nobody is named in What Is Here either
    zone = named(marks("social"), "The Barrens").mark.zone
    assert len(list(ns.PeopleIn(zone).values())) > 0
    ns.Set("globeFriends", False)
    marks("social")
    assert len(list(ns.PeopleIn(zone).values())) == 0, "people are still named with both settings off"
    ns.Set("globeFriends", True)
    ns.Set("globeGuild", True)

    # pointing at one lists them; a click turns and fits the globe to its zone
    durotar = named(marks("social"), "Durotar")
    stub.cursor[1], stub.cursor[2] = durotar.x, durotar.y + ns.GlobeState().lift
    frames(2)
    assert stub.tip.title == "Durotar" and list(stub.tip.lines.values())[1] == "|cffc79c6eBrom|r, Level 12", stub.tip.title
    reach = durotar.mark.zone.reach
    click()
    frames(90)
    st = ns.GlobeState()
    assert abs(st.look.r / fit_radius(reach) - 1) < 0.01, ("a click did not fit Durotar", st.look.r, fit_radius(reach))
    point_at(*RAZOR_HILL)
    frames(2)
    assert zone_state()[0].name == "Durotar", "the globe was not turned to Durotar"

    # the game says a list changed: the marks follow
    go(NAME_AT[0], NAME_AT[1], 700)
    lua.execute("STUB.guild[3].zone = 'The Barrens'")
    stub.Fire("GUILD_ROSTER_UPDATE", True)
    frames(200)
    ms = marks("social")
    assert named(ms, "The Barrens").text == "4" and named(ms, "Durotar").text == "2", [(m.name, m.text) for m in ms]
    lua.execute("STUB.friends[4].area = 'Razor Hill'")       # (still Durotar: nothing changes)
    lua.execute("STUB.friends[2].connected = false STUB.bnet[4].gameAccountInfo.isOnline = false")
    stub.Fire("FRIENDLIST_UPDATE")
    frames(200)
    ms = marks("social")
    assert named(ms, "The Barrens").text == "3" and named(ms, "Durotar").text == "2", [(m.name, m.text) for m in ms]

    # on the far side of the globe they are hidden; Next Mark turns to one, and Fit presses it
    go(-9000, -500, 700, 0)
    assert not marks("social"), "marks seen through the globe"
    go(NAME_AT[0], NAME_AT[1], 700)
    for _ in range(30):
        ns.GlobeKey("next")
        frames(90)
        middle = [m for m in marks("social") if abs(m.x) < 1.5 and abs(m.y - 13) < 1.5]
        if middle:
            break
    assert middle and middle[0].name == "The Barrens" and stub.tip.title == "The Barrens", ("Next Mark did not come to it", stub.tip.title)
    reach = middle[0].mark.zone.reach
    ns.GlobeKey("fit")
    frames(90)
    st = ns.GlobeState()
    assert abs(st.look.r / fit_radius(reach) - 1) < 0.01, ("Fit did not press the mark", st.look.r, fit_radius(reach))
    view.scripts["OnMouseWheel"](view, 1)        # (the mouse takes the pointer back)
    frames(60)
    go(NAME_AT[0], NAME_AT[1], 700)

    # closed, nothing is asked for; out of a guild, nothing of one is shown or asked for
    n = len(asks())
    ns.Toggle()
    frames(1200)
    assert len(asks()) == n, "the roster asked for with the globe closed"
    ns.Toggle()
    frames(60)
    assert len(asks()) == n + 1 and all(b - a >= 15 for a, b in zip(asks(), asks()[1:])), asks()
    lua.execute("STUB.inGuild = false")
    stub.Fire("PLAYER_GUILD_UPDATE")
    frames(200)
    ms = marks("social")
    assert named(ms, "The Barrens").text == "1" and named(ms, "Durotar").text == "2", [(m.name, m.text) for m in ms]
    n = len(asks())
    frames(1000)
    assert len(asks()) == n, "the roster asked for out of a guild"
    lua.execute("STUB.inGuild = true")
    # what this game client may not have: each missing piece shows less, and nothing breaks
    lua.execute("STUB.kept = { C_Club.GetClubMembers, C_FriendList.GetFriendInfoByIndex, WOW_PROJECT_ID, C_GuildInfo.GuildRoster }")
    lua.execute("C_Club.GetClubMembers, C_GuildInfo.GuildRoster = nil, nil")
    ns.Marks.Changed("social")
    ms = marks("social")
    assert named(ms, "The Barrens").text == "1" and named(ms, "Durotar").text == "2", "guild members without their list"
    lua.execute("WOW_PROJECT_ID = nil")
    ns.Marks.Changed("social")
    ms = marks("social")
    assert named(ms, "The Barrens").text == "1" and named(ms, "Durotar").text == "1", "Battle.net friends shown with no way to tell their game"
    lua.execute("C_FriendList.GetFriendInfoByIndex = nil")
    ns.Marks.Changed("social")
    frames(1000)
    assert not marks("social"), "people shown with every list gone"
    lua.execute("C_Club.GetClubMembers, C_FriendList.GetFriendInfoByIndex, WOW_PROJECT_ID, C_GuildInfo.GuildRoster = unpack(STUB.kept, 1, 4)")
    ns.Marks.Changed("social")
    assert len(marks("social")) == 2
    ns.Set("globeGuild", False)
    ns.Set("globeFriends", False)
    assert not marks("social"), "switched off, they stayed"
    lua.execute("STUB.guild, STUB.friends, STUB.bnet = {}, {}, {}")
    go(-1200, -2800, 900)                        # (as the picture was)
    chat()

    step("while you are dead: your corpse and the spirit healer")
    assert not marks("death")
    lua.execute("STUB.dead = true STUB.corpse = { ui = 1414, x = -1500, y = -2900 } STUB.release = { ui = 1414, x = -430, y = -2400 }")
    stub.Fire("PLAYER_DEAD")
    ms = marks("death")
    assert sorted(m.name for m in ms) == ["Corpse", "Spirit Healer"], [m.name for m in ms]
    at(named(ms, "Corpse"), -1500, -2900)
    at(named(ms, "Spirit Healer"), -430, -2400)
    assert named(ms, "Corpse").icon.endswith("mark_grave")
    lua.execute("STUB.dead = false")
    stub.Fire("PLAYER_UNGHOST")
    assert not marks("death"), "alive again, the corpse stayed"
    lua.execute("STUB.pois, STUB.entrances, STUB.corpse, STUB.release = {}, {}, nil, nil")
    stub.Fire("AREA_POIS_UPDATED")
    assert not marks("places")

    step("words: the zone's levels by its name, the smaller place under the pointer, coordinates")
    import re
    zone_text = ns.G.ZoneText()
    words = lambda: (frames(40), zone_text.text)[1]
    point_at(-1400, -3300)                       # (open land of the Barrens, of no smaller place)
    assert words() == "The Barrens |cffffd100(10-25)|r", zone_text.text
    assert ns.PlacesState().area is None, ("a smaller place named in the open Barrens", ns.PlacesState().area)
    stub.level = 5
    stub.Fire("PLAYER_LEVEL_UP")
    assert words() == "The Barrens |cffff8585(10-25)|r", zone_text.text
    stub.level = 40
    stub.Fire("PLAYER_LEVEL_UP")
    assert words() == "The Barrens |cffababab(10-25)|r", zone_text.text
    stub.level = 20
    stub.Fire("PLAYER_LEVEL_UP")
    point_at(*CROSSROADS)
    assert words() == "The Barrens |cffffd100(10-25)|r"
    st = ns.PlacesState()
    assert st.area == "The Crossroads" and st.areaText.shown and st.areaText.text == "The Crossroads", st.area
    to_map = lua.eval("function(id, wx, wy) return STUB.ToMap(id, wx, wy) end")

    def coords():
        frames(12)
        text = ns.PlacesState().coords
        return text, [float(n) for n in re.findall(r"-?\d+\.\d", text)]

    px, py = to_map(1414, stub.player.x, stub.player.y)
    cx, cy = to_map(1413, *CROSSROADS)
    text, numbers = coords()
    assert re.fullmatch(r"Player: [\d.]+, [\d.]+    Cursor: [\d.]+, [\d.]+", text), text
    assert all(abs(a - b * 100) < 0.11 for a, b in zip(numbers, (px, py, cx, cy))), (numbers, px, py, cx, cy)
    assert st.coordsText.shown and st.coordsText.text == text
    point_at(*RAZOR_HILL)                        # (the game's map there is the Barrens': not Durotar's levels)
    assert words() == "Durotar", zone_text.text
    point_at(1700, -4400)                        # (no zone's map there: the continent's coordinates)
    dx, dy = to_map(1414, 1700, -4400)
    text, numbers = coords()
    assert all(abs(a - b * 100) < 0.11 for a, b in zip(numbers, (px, py, dx, dy))), (numbers, dx, dy)
    stub.over = False                            # (the pointer off the picture: yours alone)
    text, numbers = coords()
    assert re.fullmatch(r"Player: [\d.]+, [\d.]+", text), text
    stub.over = True
    ns.GlobeKey("up", True)                      # (with keys, the place at the middle of the picture)
    ns.GlobeKey("up", False)
    text, numbers = coords()
    assert ns.GlobeState().byKeys and re.fullmatch(r"Player: [\d.]+, [\d.]+    Middle: [\d.]+, [\d.]+", text), text
    view.scripts["OnMouseWheel"](view, 1)        # (the mouse takes the pointer back)
    frames(60)
    ns.Set("globeCoords", False)
    assert coords()[0] == "" and not ns.PlacesState().coordsText.shown, "switched off, the coordinates stayed"
    ns.Set("globeCoords", True)
    go(-1200, -2800, 600)
    point_at(*CROSSROADS)
    assert words().startswith("The Barrens") and ns.PlacesState().area is None, "a smaller place named from further out than a zone"
    step("rares and treasures: what the game marks near you, with its icon and name; a dead one grey")
    assert not marks("rares")
    lua.execute("""
        STUB.atlases.VignetteKill = true
        STUB.vignettes = {
            a = { map = 1, x = -600, y = -2900, info = { name = 'Dishu', atlasName = 'VignetteKill', onMinimap = true, onWorldMap = false, isDead = false } },
            b = { map = 1, x = -900, y = -2500, info = { name = 'Battered Chest', atlasName = 'a-picture-this-game-lacks', onMinimap = true, isDead = false } },
            c = { map = 1, x = -1100, y = -3100, info = { name = 'Sister Rathtalon', atlasName = 'VignetteKill', onWorldMap = true, isDead = true } },
            d = { map = 1, x = -700, y = -2600, info = { name = 'Hidden Thing', atlasName = 'VignetteKill', onMinimap = false, onWorldMap = false } },
            e = { map = 0, x = -9000, y = -100, info = { name = 'Far Rare', atlasName = 'VignetteKill', onMinimap = true } },
        }
    """)
    stub.Fire("VIGNETTES_UPDATED")
    go(-800, -2800, 900)
    ms = marks("rares")
    assert sorted(m.name for m in ms) == ["Battered Chest", "Dishu", "Sister Rathtalon"], [m.name for m in ms]
    rare, chest, gone = named(ms, "Dishu"), named(ms, "Battered Chest"), named(ms, "Sister Rathtalon")
    at(rare, -600, -2900)
    assert rare.atlas and rare.icon == "VignetteKill" and rare.mark.tint is None, "not the game's own picture, untinted"
    assert chest.icon.endswith("mark_place") and chest.mark.tint is not None, "a picture this game lacks was not replaced by ours"
    assert tip_says(gone.mark) == ["Rare Or Treasure", "Dead"] and [round(v, 2) for v in gone.mark.tint.values()] == [0.6, 0.6, 0.6]
    go(-9000, -100, 900, 0)
    assert [m.name for m in marks("rares")] == ["Far Rare"], "one on the other continent is not where it is"
    go(-800, -2800, 900)
    ns.Set("globeRares", False)
    assert not marks("rares"), "switched off, the rares stayed"
    ns.Set("globeRares", True)
    lua.execute("STUB.vignettes = {}")
    stub.Fire("VIGNETTES_UPDATED")
    assert not marks("rares"), "a rare that is gone stayed"

    step("the Show menu, by its button or its key: every kind of mark, and the light and movement, ticked on and off")
    menu_key(ns, "show")
    assert stub.menu.title == "Show"
    boxes = {k.text: k for m in [stub.menu, *stub.menu.kids.values()] for k in m.kids.values()}
    for text in ("Your Route", "Quests", "Quest Areas", "Places", "Your Group", "Guild Members", "Friends", "Flight Points", "Boats And Zeppelins",
                 "Herb And Ore Nodes", "Rares And Treasures", "Other Addons' Pins", "Names", "Coordinates",
                 "Fog Of War", "Zones Colored By Level"):
        assert text in boxes and boxes[text].selected, (text, "is not in the menu as a tick box")
    assert boxes["Rares And Treasures"].selected() is True and boxes["Fog Of War"].selected() is False
    boxes["Rares And Treasures"].click()
    assert ns.Get("globeRares") is False and boxes["Rares And Treasures"].selected() is False, "a tick did not turn the setting off"
    boxes["Rares And Treasures"].click()
    assert ns.Get("globeRares") is True
    for text in ("Candlelight", "Moving Sea, Sky And Candle", "Animate Opening And Closing", "Pulse Where You Are", "Map Sounds",
                 "Shade The Globe", "Raised Land", "Floating Clouds And Marks", "Night Side", "Quest Lights At Night", "Key To The Quest Lights",
                 "Seasons And Holidays", "Clock On The Ring", "Table", "Board And Scenes", "Gold Buttons",
                 "Turn When Left Alone", "Reduce Motion", "Dock Board"):
        assert text in boxes and boxes[text].selected, (text, "is not in the menu as a tick box")
    for text in ("The Flight Network", "Ships Under Way", "Your Hearthstone", "Places To Discover", "Deaths And Levels",
                 "Where You Have Walked", "Pings From Your Group", "Curved Names", "Chart Lines", "Zone Scroll", "Scale Bar"):
        assert text in boxes and boxes[text].selected, (text, "is not in the menu as a tick box")
    show_button = [f for f in stub.frames.values() if f.text == "Show"]
    assert len(show_button) == 1 and show_button[0].scripts["OnClick"], "no Show button on the window"
    lua.execute("STUB.menu = nil")
    show_button[0].scripts["OnClick"](show_button[0])
    assert stub.menu and stub.menu.title == "Show", "the button did not open the menu"

    step("other addons' pins: followed through the pin library, drawn with their own picture, tooltip and click")
    view.scripts["OnMouseDown"](view, "RightButton")     # (the mouse takes the pointer back from the Show key)
    assert not marks("pins") and not ns.PinsState().library
    lua.execute("""
        local lib = { AddWorldMapIconWorld = function() end, AddWorldMapIconMap = function() end,
            RemoveWorldMapIcon = function() end, RemoveAllWorldMapIcons = function() end }
        STUB.hbd = lib
        LibStub = setmetatable({}, { __call = function(_, name, silent)
            assert(silent == true, 'asked for loudly: an error where the library is missing')
            if name == 'HereBeDragons-Pins-2.0' then return lib end
        end })
        local function Pin(file, r, g, b, a)
            local pin = { scripts = {}, alpha = 1 }
            function pin:GetScript(name) return self.scripts[name] end
            function pin:GetAlpha() return self.alpha end
            function pin:GetWidth() return 20 end
            pin.texture = { GetTexture = function() return file end, GetAtlas = function() return nil end,
                GetVertexColor = function() return r, g, b, a end,
                GetTexCoord = function() return 0.1, 0.2, 0.1, 0.8, 0.9, 0.2, 0.9, 0.8 end }
            pin.scripts.OnEnter = function(self)
                GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
                GameTooltip:SetText('A Quest Giver')
                GameTooltip:Show()
            end
            pin.scripts.OnLeave = function() GameTooltip:Hide() end
            pin.scripts.OnClick = function(self, button) STUB.pinClicked = button end
            return pin
        end
        STUB.pinA, STUB.pinB, STUB.pinC = Pin('a-quest-picture', 1, 0.5, 0.25, 1), Pin(134400, 1, 1, 1, 1), Pin('hidden', 1, 1, 1, 0)
    """)
    stub.Fire("ADDON_LOADED", "Questie")
    assert ns.PinsState().library, "the library was not found once its addon had loaded"
    ax, ay = to_map(1413, -800, -2900)
    lua.execute("""
        local ax, ay = ...
        STUB.hbd:AddWorldMapIconMap('Questie', STUB.pinA, 1413, ax, ay)
        STUB.hbd:AddWorldMapIconWorld('Rares', STUB.pinB, 1, -2700, -1400)      -- (the library's x is the game's y)
        STUB.hbd:AddWorldMapIconWorld('Rares', STUB.pinC, 1, -3300, -700)
        STUB.hbd:AddWorldMapIconWorld('Rares', {}, 489, 1000, 1000)             -- (a world the globe does not have)
    """, ax, ay)
    assert ns.PinsState().count == 4
    ms = marks("pins")
    assert len(ms) == 2, ("a pin missing, or one shown that its addon hides", len(ms))
    quest = [m for m in ms if m.icon == "a-quest-picture"][0]
    other = [m for m in ms if m.icon == 134400][0]
    at(quest, -800, -2900)
    at(other, -1400, -2700)
    assert quest.size == 20 and [round(v, 2) for v in quest.mark.tint.values()] == [1, 0.5, 0.25], "not as its own frame shows it"
    assert [round(v, 2) for v in quest.mark.coords.values()] == [0.1, 0.9, 0.2, 0.8], list(quest.mark.coords.values())
    stub.cursor[1], stub.cursor[2] = quest.x, quest.y + ns.GlobeState().lift
    frames(2)
    assert stub.tip.title == "A Quest Giver" and stub.tip.anchor == "ANCHOR_CURSOR", "not its own tooltip, moved to the pointer"
    click()
    assert stub.pinClicked == "LeftButton", "the click did not reach the pin's own addon"
    stub.cursor[1], stub.cursor[2] = quest.x + 120, quest.y + ns.GlobeState().lift + 90
    frames(2)
    assert stub.tip.title is None, "its tooltip stayed after the pointer left"
    go(-800, -2800, 600)
    assert not marks("pins"), "pins shown from further out than a zone"
    go(-800, -2800, 900)
    ns.Set("globePins", False)
    assert not marks("pins"), "switched off, the pins stayed"
    ns.Set("globePins", True)
    lua.execute("STUB.hbd:RemoveWorldMapIcon('Questie', STUB.pinA)")
    assert len(marks("pins")) == 1, "a pin its addon took off stayed"
    lua.execute("STUB.hbd:RemoveAllWorldMapIcons('Rares')")
    assert not marks("pins") and ns.PinsState().count == 0
    # (a newer copy of the library replaces its calls: they are followed again)
    lua.execute("STUB.hbd.AddWorldMapIconWorld = function() end")
    stub.Fire("ADDON_LOADED", "RareScanner")
    lua.execute("STUB.hbd:AddWorldMapIconWorld('Rares', STUB.pinB, 1, -2700, -1000)")
    assert len(marks("pins")) == 1, "a newer library's pins are not followed"
    lua.execute("STUB.hbd:RemoveAllWorldMapIcons('Rares')")
    # (Questie keeps a copy of the library to itself, as a part under its own loader)
    lua.execute("""
        local own = { AddWorldMapIconWorld = function() end, AddWorldMapIconMap = function() end,
            RemoveWorldMapIcon = function() end, RemoveAllWorldMapIcons = function() end }
        STUB.questie = own
        QuestieLoader = { ImportModule = function(self, name) assert(self == QuestieLoader) if name == 'HBDPins' then return own end return {} end }
    """)
    stub.Fire("ADDON_LOADED", "Questie")
    lua.execute("STUB.questie:AddWorldMapIconMap('Questie', STUB.pinA, 1413, ...)", ax, ay)
    ms = marks("pins")
    assert len(ms) == 1 and ms[0].icon == "a-quest-picture", "Questie's own copy of the library is not followed"
    at(ms[0], -800, -2900)
    lua.execute("STUB.questie:RemoveAllWorldMapIcons('Questie')")
    assert not marks("pins")

    step("fog of war: fog over what you have not discovered, clearing as you discover it")
    assert not [d for d in state()[1] if d["layer"] == "cover"]
    ns.Set("globeExplore", True)
    frames(80)
    assert not [d for d in state()[1] if d["layer"] == "cover"], "land covered though the game says nothing of what is discovered"
    lua.eval("function(ns) for art, e in pairs(ns.COVERS) do STUB.artOf[e.ui] = art end end")(ns)
    covers = {e.ui: (art, e) for art, e in ns.COVERS.items()}
    barrens_art, barrens = covers[1413]
    keys = sorted(barrens.pieces.keys())
    lua.execute("STUB.explored = {}")
    stub.Fire("MAP_EXPLORATION_UPDATED")
    go(-1500, -3000, 700)
    frames(80)
    assert ns.ExploreState().known == 0 and not [d for d in state()[1] if d["layer"] == "cover"], \
        "land covered though the game has given no list for any zone yet"
    # one piece of Durotar discovered, as at a new character's start: the game is telling, and gives no list at all
    # for the zones never entered. They are covered, each under one sheet; Durotar piece by piece
    durotar = sorted(covers[1411][1].pieces.keys())
    lua.execute("STUB.explored = { [1411] = { { ... } } }", durotar[0] // 4096, durotar[0] % 4096)
    rest = len(durotar) - 1
    stub.Fire("MAP_EXPLORATION_UPDATED")
    frames(80)
    look, drawn, labels = state()
    es = ns.ExploreState()
    assert es.zones == len(covers) and es.known == es.zones, (es.zones, es.known)
    assert es.shown == es.zones - 1 + rest, ("a zone never entered is not under one sheet", es.shown)
    assert holding(drawn, 0, 0, layer="cover", fdid="Interface\\AddOns\\" + GLOBE + "\\Art\\Covers\\cover_1413"), "no paper over the Barrens"
    within_globe(look, [d for d in drawn if d["layer"] == "cover"])
    go(-1500, -3000, 2400)                       # (closer in too, a zone never entered is under its one sheet)
    assert ns.ExploreState().shown == es.shown, "zoomed in, a zone never entered is no longer under one sheet"
    assert holding(state()[1], 0, 0, layer="cover", fdid="Interface\\AddOns\\" + GLOBE + "\\Art\\Covers\\cover_1413")
    # the fog is thin (Fog Opacity, 30% as it comes)
    assert ns.Get("globeFog") == 30 and abs(ns.ExploreState().fog - 0.3) < 1e-9, ns.ExploreState().fog
    ns.Set("globeFog", 55)
    frames(3)
    assert abs(ns.ExploreState().fog - 0.55) < 1e-9, "the fog does not follow Fog Opacity"
    ns.Set("globeFog", 30)
    # zoomed in to the ground: over land you have not discovered the painted map stays, under its fog
    go(-1500, -3000, 5000)
    drawn = state()[1]
    assert ns.ExploreState().veiled > 0, "no ground picture is kept off undiscovered land"
    assert not holding(drawn, 0, 0, layer="ground"), "the ground shows over land not discovered"
    assert holding(drawn, 0, 0, layer="detail"), "the painted map is not under the fog there"
    assert holding(drawn, 0, 0, layer="cover"), "zoomed in to the ground, the fog is gone"
    # (a piece of the Barrens discovered: the ground comes in over it, and fades out at its edge)
    one = barrens.pieces[keys[0]]
    px, py = EDGE - (one[6] + one[8] / 2) / 16 * TILE, EDGE - (one[5] + one[7] / 2) / 16 * TILE
    go(px, py, 5000)
    before = [d for d in state()[1] if d["layer"] == "ground"]
    lua.execute("STUB.explored[1413] = { { ... } }", keys[0] // 4096, keys[0] % 4096)
    stub.Fire("MAP_EXPLORATION_UPDATED")
    frames(200)
    after = [d for d in state()[1] if d["layer"] == "ground"]
    assert len(after) > len(before), ("the ground did not come in over a piece just discovered", len(before), len(after))
    edges = [d for d in after if d["fade"] and min(d["fade"][1], d["fade"][2]) < 0.99]
    assert edges, "the ground ends without fading at the edge of what is discovered"
    assert all(d["depth"] >= 2 for d in edges), "a ground piece that fades is larger than a quarter of its tile"
    print("      the ground over one piece discovered: %d pieces, %d of them fading out; %d tiles kept off in part or whole" % (
        len(after), len(edges), ns.ExploreState().veiled))
    ns.Set("globeStyle", "minimap")              # (the minimap's pictures alone: nothing is kept off)
    frames(5)
    assert ns.ExploreState().veiled == 0, "the ground is kept off in the minimap style"
    ns.Set("globeStyle", "parchment")
    frames(5)
    assert ns.ExploreState().veiled > 0
    lua.execute("STUB.explored[1413] = nil")
    stub.Fire("MAP_EXPLORATION_UPDATED")
    frames(200)
    go(-1500, -3000, 700)
    found = [(k // 4096, k % 4096) for k in keys[:3]]
    frames(120)                                  # (Durotar's first piece has cleared)
    lua.execute("STUB.explored[1413] = {}")
    for x, y in found:
        lua.execute("table.insert(STUB.explored[1413], { ... })", x, y)
    stub.Fire("MAP_EXPLORATION_UPDATED")
    frames(70)                                   # (read again at most once a second)
    es2 = ns.ExploreState()
    assert es2.clearing == 3, ("the pieces just discovered are not fading", es2.clearing)
    assert es2.shown == es.zones - 2 + rest + len(keys), es2.shown     # (the Barrens' pieces, three of them fading)
    fading = [d for d in state()[1] if d["layer"] == "cover" and d["fdid"].endswith("cover_1413")]
    assert len(fading) >= len(keys)
    frames(120)
    es3 = ns.ExploreState()
    assert es3.clearing == 0 and es3.shown == es.zones - 2 + rest + len(keys) - 3, (es3.clearing, es3.shown)
    lua.execute("STUB.artOf[1413] = 1")          # (another picture of the zone than the paper was cut for: left alone)
    stub.Fire("MAP_EXPLORATION_UPDATED")
    frames(70)
    assert ns.ExploreState().known == es.zones - 1
    assert not [d for d in state()[1] if d["layer"] == "cover" and d["fdid"].endswith("cover_1413")], "paper of the wrong picture"
    lua.execute("STUB.artOf[1413] = ...", barrens_art)
    ns.Set("globeExplore", False)
    frames(5)
    assert not [d for d in state()[1] if d["layer"] == "cover"], "switched off, the paper stayed"
    assert ns.ExploreState().veiled == 0, "switched off, the ground is still kept off"
    go(-1500, -3000, 5000)
    assert holding(state()[1], 0, 0, layer="ground"), "switched off, the ground does not show"
    go(-1500, -3000, 700)

    step("zones colored by level: a thin wash over each zone as its levels become known, in the color of the levels by its name")
    assert ns.Get("globeLevels") is False, "the zones are colored as it comes"
    COVER = "Interface\\AddOns\\" + GLOBE + "\\Art\\Covers\\cover_%d"
    PAPER = (214 / 255, 196 / 255, 152 / 255)
    GREY, GREEN, YELLOW, ORANGE, RED = (0.5, 0.5, 0.5), (0.25, 0.75, 0.25), (1, 0.82, 0), (1, 0.5, 0.25), (1, 0.1, 0.1)

    def washed():
        return [d for d in state()[1] if d["layer"] == "wash"]

    def wash_of(ui):
        return [d for d in washed() if d["fdid"] == COVER % ui]

    def near(a, b):
        return a is not None and len(a) == len(b) and all(abs(x - y) < 0.006 for x, y in zip(a, b))

    def tint_of(colour):
        return tuple(min(1, c / p) for c, p in zip(colour, PAPER))

    def known():
        return {ui: k for ui, k in ns.WashState().known.items()}

    ns.Set("globeCartouche", False)              # (it asks the levels of the zone in view too: counted apart, below)
    go(-1500, -3000, 700)
    n = stub.levelAsks
    frames(40)
    assert not washed() and not ns.WashState().key and stub.levelAsks == n, "switched off, zones are washed or their levels asked for"
    # the game answers nothing, or with numbers an addon may not read: asked again a few times, then left
    ns.LevelsForget()
    lua.execute("STUB.levelsMute = true")
    ns.Set("globeLevels", True)
    frames(7)                                    # (one tenth of a second: three zones)
    ws = ns.WashState()
    assert ws.zones == len(covers) and stub.levelAsks - n == 3 and ws.unknown == ws.zones, (ws.zones, stub.levelAsks - n, ws.unknown)
    lua.execute("STUB.levelsMute = 'secret'")
    frames(1300)
    ws = ns.WashState()
    assert ws.unknown == 0 and not known() and not washed() and not ws.key, ("zones washed with no levels", ws.unknown)
    assert stub.levelAsks - n == ws.zones * 12, ("each zone was not asked for twelve times and no more", stub.levelAsks - n)
    frames(60)
    assert stub.levelAsks - n == ws.zones * 12, "zones the game gives nothing for are still asked for"
    # this game client has no levels to give: nothing is washed, and nothing breaks
    ns.LevelsForget()
    lua.execute("STUB.levelsMute = false STUB.keptLevels = C_Map.GetMapLevels C_Map.GetMapLevels = nil")
    frames(120)
    assert ns.WashState().unknown == 0 and not washed() and not ns.WashState().key
    lua.execute("C_Map.GetMapLevels = STUB.keptLevels")
    # the levels as the game gives them: Durotar, Mulgore, the Barrens, Thousand Needles, Stonetalon, Dustwallow
    ns.LevelsForget()
    lua.execute("STUB.mapLevels = { [1411] = { 1, 10 }, [1412] = { 1, 10 }, [1413] = { 10, 25 }, [1441] = { 24, 35 }, "
                "[1442] = { 15, 18 }, [1445] = { 35, 45 } }")
    n = stub.levelAsks
    frames(7)                                    # (the first three, by the game's number: Durotar, Mulgore, the Barrens)
    ws = ns.WashState()
    assert stub.levelAsks - n == 3 and sorted(known()) == [1411, 1412, 1413] and ws.unknown == ws.zones - 3, (sorted(known()), ws.unknown)
    assert wash_of(1413) and not wash_of(1441), "a zone is not washed as soon as its levels are known, or one is before"
    frames(120)
    ws = ns.WashState()
    assert ws.unknown == 0 and sorted(known()) == [1411, 1412, 1413, 1441, 1442, 1445], sorted(known())
    assert stub.levelAsks - n == ws.zones, ("a zone's levels were asked for more than once", stub.levelAsks - n)
    # at level 20: the Barrens yellow (within), Durotar grey, Stonetalon green, Thousand Needles orange, Dustwallow red
    for ui, colour in ((1413, YELLOW), (1411, GREY), (1412, GREY), (1442, GREEN), (1441, ORANGE), (1445, RED)):
        assert near(tuple(known()[ui].colour.values()), colour), (ui, tuple(known()[ui].colour.values()))
    look, drawn, labels = state()
    wash = [d for d in drawn if d["layer"] == "wash"]
    assert {d["fdid"] for d in wash} <= {COVER % ui for ui in known()}, "a zone the game gives no levels for is washed"
    under = holding(drawn, 0, 0, layer="wash", fdid=COVER % 1413)
    assert under and all(near(d["tint"], tint_of(YELLOW)) for d in wash_of(1413)), "the Barrens are not washed yellow"
    assert all(near(d["tint"], tint_of(GREY)) for d in wash_of(1411)) and wash_of(1411), "Durotar is not washed grey"
    assert all(d["tint"] is None for d in drawn if d["layer"] != "wash"), "the map itself is tinted"
    within_globe(look, wash)
    assert ws.alpha == 0.42, ws.alpha
    # over the map, the ground and the fog; under the paper's age, the lines, the marks and the names
    shown = [t for t in stub.allTextures.values() if t.shown and t.sub is not None and (t.icon or "").startswith(COVER[:-2])]
    assert len(shown) == len(wash) and all(t.layer == "ARTWORK" and t.sub == 3 for t in shown), [(t.layer, t.sub) for t in shown]
    ns.Set("globeExplore", True)
    lua.execute("STUB.explored = { [1411] = { { ... } } }", durotar[0] // 4096, durotar[0] % 4096)
    stub.Fire("MAP_EXPLORATION_UPDATED")
    frames(80)
    drawn = state()[1]
    assert holding(drawn, 0, 0, layer="cover", fdid=COVER % 1413) and holding(drawn, 0, 0, layer="wash", fdid=COVER % 1413), \
        "over fog, the wash is gone (or the fog is)"
    subs = {t.sub for t in stub.allTextures.values() if t.shown and t.sub is not None and (t.icon or "").startswith(COVER[:-2])}
    assert subs == {2, 3}, ("the wash is not over the fog", subs)
    ns.Set("globeExplore", False)
    # the key to the colours, in the picture's corner
    ws = ns.WashState()
    assert ws.key, "no key to the colours"
    rows = [(r.word, tuple(r.colour.values())) for r in ws.rows.values()]
    assert rows == [("Far Above", RED), ("Above", ORANGE), ("Your Level", YELLOW), ("Below", GREEN), ("Far Below", GREY)], rows
    # a level gained (the game says so before UnitLevel does): every zone is coloured again
    stub.level = 44
    stub.Fire("PLAYER_LEVEL_UP", 45)
    frames(3)
    for ui, colour in ((1413, GREY), (1445, YELLOW), (1441, GREY)):
        assert near(tuple(known()[ui].colour.values()), colour), (ui, tuple(known()[ui].colour.values()))
    assert all(near(d["tint"], tint_of(GREY)) for d in wash_of(1413)), "a level gained, and the Barrens are washed as before"
    stub.level = 45                              # (UnitLevel catches up, and is believed again)
    ns.G.Changed()
    frames(3)
    stub.level = 20
    stub.Fire("PLAYER_LEVEL_UP")
    frames(3)
    assert all(near(d["tint"], tint_of(YELLOW)) for d in wash_of(1413))
    # it fades out toward the ground, and the key goes with it
    go(-1500, -3000, 600 * 4.5)
    ws = ns.WashState()
    assert 0.05 < ws.alpha < 0.4 and washed() and ws.key, ("it does not fade as you zoom in", ws.alpha)
    go(-1500, -3000, 600 * 6.5)
    ws = ns.WashState()
    assert ws.alpha == 0 and not washed() and not ws.key, "zoomed in to the ground, the wash or its key stayed"
    go(-1500, -3000, 700)
    # Minimap Pictures: washed the same
    ns.Set("globeStyle", "minimap")
    frames(5)
    assert wash_of(1413) and ns.WashState().key, "no wash over the minimap's pictures"
    # (the key: on the board's left side between its two scenes, or in the lower left corner over the scale bar)
    panel_placed("key", "left", lambda w, h, vw, vh: (8 + w / 2, vh - 26 - h / 2))
    ns.Set("globeStyle", "parchment")
    # a city's own flat map: no wash, no key; back on the globe, both again
    assert ns.FlatOpen(1454)
    frames(5)
    assert not state()[1] and not ns.WashState().key, "a wash, or its key, on a city's flat map"
    ns.FlatClose()
    frames(90)
    go(-1500, -3000, 700)
    assert wash_of(1413) and ns.WashState().key
    # by its key, by /globe levels, and in the Show menu
    ns.GlobeKey("levels")
    frames(3)
    assert ns.Get("globeLevels") is False and not washed() and not ns.WashState().key, "the key did not switch it off"
    view.scripts["OnMouseWheel"](view, 1)        # (the mouse takes the pointer back)
    frames(60)
    go(-1500, -3000, 700)
    slash("levels")
    assert ns.Get("globeLevels") is True and "Zones are colored by level." in chat()
    slash("levels")
    assert ns.Get("globeLevels") is False and "Zones are no longer colored by level." in chat()
    menu_key(ns, "show")
    box = [k for m in stub.menu.kids.values() for k in m.kids.values() if k.text == "Zones Colored By Level"][0]
    box.click()
    view.scripts["OnMouseWheel"](view, 1)
    frames(60)
    go(-1500, -3000, 700)
    assert ns.Get("globeLevels") is True and box.selected() is True and wash_of(1413)

    # what it costs, with every zone of the game's given levels: pieces and milliseconds, with and without
    ns.LevelsForget()
    lua.eval("function(ns) for _, e in pairs(ns.COVERS) do STUB.mapLevels[e.ui] = { e.ui % 50 + 1, e.ui % 50 + 9 } end end")(ns)
    frames(120)
    assert len(known()) == len(covers)

    def cost(wx, wy, r, map_id=1):
        go(wx, wy, r, map_id)
        out = []
        for on in (False, True):
            ns.Set("globeLevels", on)
            best = None
            for _ in range(6):
                ns.G.Changed()
                frames(1)
                ms = ns.GlobeState().ms
                best = ms if best is None else min(best, ms)
            out.append((len(state()[1]), len(washed()), best))
        return out

    for words, where in (("the whole globe", (-1500, -3000, ns.GlobeState().rmin)), ("a continent", (-1500, -3000, 330)),
                         ("a zone", (-1500, -3000, 700)), ("closer in", (-1500, -3000, 1800))):
        (pieces0, _none, ms0), (pieces1, wash1, ms1) = cost(*where)
        print("      %s: %d pieces in %.1f ms; with the wash %d pieces (%d of them the wash) in %.1f ms"
              % (words, pieces0, ms0, pieces1, wash1, ms1))
        assert pieces1 - pieces0 == wash1 and 0 < wash1 <= 120, ("the wash costs too many pieces", words, wash1)
    ns.Set("globeLevels", False)
    frames(3)
    assert not washed() and not ns.WashState().key, "switched off, the wash stayed"
    lua.execute("STUB.mapLevels = {}")
    ns.LevelsForget()
    chat()

    ns.Set("globeCartouche", True)
    step("light and movement: candlelight, more at night; the Maelstrom turning; cloud shadows; a ring from your place")
    fx = ns.EffectsState
    for _ in range(40):
        view.scripts["OnMouseWheel"](view, -1)
    frames(80)
    assert fx().light is None and not fx().sheen and not fx().ping and not fx().moving
    assert not [d for d in state()[1] if d["layer"] == "sky"]
    ns.Set("globeFxLight", True)
    frames(5)
    day = fx().light
    assert 0.25 < day < 0.45 and fx().sheen, ("no candlelight, or no shine on the whole ball", day)
    stub.hour = 1
    frames(5)
    assert fx().light > day + 0.2, "the night is no darker"
    stub.hour = 12
    ns.Set("globeFxMove", True)
    frames(30)
    sky = [d for d in state()[1] if d["layer"] == "sky"]
    assert sky and fx().sky == 12 and fx().drift > 0, "no cloud shadows over the whole globe"
    within_globe(state()[0], sky)
    # (the window's frame repeats along its sides too: Fittings.lua)
    cloud = [t for t in stub.allTextures.values() if t.shown and t.wrap == "REPEAT" and "frame_" not in str(t.icon)]
    assert cloud and all(str(t.icon).endswith("clouds") for t in cloud), "the clouds' picture does not repeat"
    before = [list(t.part.values()) for t in cloud]
    frames(30)
    assert [list(t.part.values()) for t in cloud] != before, "the clouds do not drift"
    assert fx().air > 0 and fx().layers == 2, "the air does not move"
    lua.eval("function(G) G.GlideTo({ 1, 0, 0 }, 900) end")(ns.G)     # (the Maelstrom)
    frames(90)
    assert fx().maelstrom and fx().moving and fx().turn > 0
    pool = [t for t in stub.allTextures.values() if t.shown and str(t.icon).endswith("decor_maelstrom")]
    assert pool and all(t.corners for t in pool), "the Maelstrom's pieces are not turned"
    was = [list(t.corners.values()) for t in pool]
    frames(20)
    assert [list(t.corners.values()) for t in pool] != was, "the Maelstrom does not turn"
    assert not fx().sheen, "the shine stayed, zoomed in"
    go(-1500, -3000, 3000)
    assert not [d for d in state()[1] if d["layer"] == "sky"], "clouds over the land, zoomed in"
    ns.Set("globeFxMove", False)
    lua.eval("function(G) G.GlideTo({ 1, 0, 0 }, 900) end")(ns.G)
    frames(90)
    pool = [t for t in stub.allTextures.values() if t.shown and str(t.icon).endswith("decor_maelstrom")]
    assert pool and not fx().moving, "switched off, the Maelstrom still turns"
    for t in pool:
        c = list(t.corners.values()) if t.corners else None
        p = list(t.part.values()) if t.part else None
        assert c is None or all(abs(a - b) < 1e-9 for a, b in zip(c, (p[0], p[2], p[0], p[3], p[1], p[2], p[1], p[3]))), "left turned"
    ns.Set("globeFxPing", True)
    ns.CenterOnMe()
    frames(90)
    seen = False
    for _ in range(200):
        frames(1)
        seen = seen or fx().ping
    assert seen, "no ring from your place"
    ns.Set("globeFxPing", False)
    frames(2)
    assert not fx().ping

    step("aged paper: stains over the whole globe and the small things nearer, gone by the ground; a drawing turned")
    for _ in range(40):
        view.scripts["OnMouseWheel"](view, -1)
    frames(80)
    assert fx().aged == 0 and not [d for d in state()[1] if d["layer"] in ("age", "wear")]
    ns.Set("globeAge", True)
    frames(5)
    drawn = state()[1]
    stains, small = [d for d in drawn if d["layer"] == "age"], [d for d in drawn if d["layer"] == "wear"]
    # (the small things repeat twelve times round: zoomed right out that would be seen, so they come in nearer)
    assert stains and not small and fx().aged == 1, "no stains over the whole globe, or the small things there"
    within_globe(state()[0], stains)
    go(-1500, -3000, 1200)
    drawn = state()[1]
    stains, small = [d for d in drawn if d["layer"] == "age"], [d for d in drawn if d["layer"] == "wear"]
    assert stains and small and fx().aged == 2, "no small things, zoomed in a little"
    within_globe(state()[0], stains + small)
    seams = [t for t in stub.allTextures.values() if t.shown and t.wrap == "REPEAT" and "frame_" not in str(t.icon)]
    assert seams and all(str(t.icon).endswith("wear") for t in seams), "the small things' picture does not repeat"
    assert not [t for t in stub.allTextures.values() if t.shown and str(t.icon).endswith("age") and t.wrap == "REPEAT"]
    go(-1500, -3000, 2400)
    assert fx().aged == 1 and not [d for d in state()[1] if d["layer"] == "wear"], "the cracks stayed, zoomed in"
    assert [d for d in state()[1] if d["layer"] == "age"], "the stains went too soon"
    go(-1500, -3000, 3700)
    assert fx().aged == 0 and not [d for d in state()[1] if d["layer"] in ("age", "wear")], "aging over the ground"
    ns.Set("globeAge", False)
    # (the second serpent is its own drawing, turned to face the other way; the first is as drawn)
    for name, lat, lon, turned in (("decor_serpent2", 0.35, 3.05, True), ("decor_serpent", -0.30, 2.45, False)):
        lua.eval("function(G, lat, lon) G.GlideTo({ math.cos(lat) * math.cos(lon), math.cos(lat) * math.sin(lon), math.sin(lat) }, 900) end")(ns.G, lat, lon)
        frames(90)
        ink = [list(t.part.values()) for t in stub.allTextures.values() if t.shown and str(t.icon).endswith(name)]
        assert ink, (name, "is not on the globe")
        assert all((p[0] > p[1]) == turned and p[2] < p[3] for p in ink), (name, "faces the wrong way")

    step("opening: the window fades in and the globe turns into place; the map's sounds")
    go(-1500, -3000, 900)
    lat, lon, r = look_now = (ns.G.look.lat, ns.G.look.lon, ns.G.look.r)
    ns.Set("globeFxOpen", True)
    ns.Set("globeFxSound", True)
    sounds = stub.sounds
    ns.Toggle()
    assert not window.shown and stub.sounds == sounds + 1, "no sound on closing"
    ns.Toggle()
    assert window.shown and stub.sounds == sounds + 2 and window.alpha == 0 and fx().fading, "the window did not start clear"
    assert abs(ns.G.look.lon - lon) > 0.2 and ns.G.look.r < r, "the globe does not start turned aside"
    frames(4)
    assert 0 < window.alpha < 1
    frames(120)
    assert window.alpha == 1 and not fx().fading
    assert abs(ns.G.look.lat - lat) < 1e-6 and abs(ns.G.look.lon - lon) < 1e-6 and abs(ns.G.look.r / r - 1) < 1e-6, "not back where it was left"
    ns.Set("globeFxOpen", False)
    ns.Set("globeFxSound", False)
    ns.Set("globeFxLight", False)
    ns.Toggle()
    ns.Toggle()
    assert stub.sounds == sounds + 2 and window.alpha == 1

    step("a city's own map: opened where you are in one, flat, with the marks on it; a right-click goes back to the globe")
    flat = ns.FlatState
    assert flat() is None
    ns.Set("globeFlights", True)
    lua.execute("""
        STUB.PoiAt(1454, 700, 'Valley of Strength', 1630, -4400, 5)
        STUB.PoiAt(1454, 701, 'The Drag', 1800, -4500, 6)
        STUB.TaxiAt(1414, 23, 'Orgrimmar, Durotar', 1677, -4315, 1)
        STUB.bestMap = 1454
    """)
    stub.Fire("AREA_POIS_UPDATED")
    stub.player.x, stub.player.y = 1600.0, -4400.0
    ns.Set("globeFlat", True)
    ns.Toggle()
    ns.Toggle()
    frames(5)
    st = flat()
    assert st and st.ui == 1454 and st.name == "Orgrimmar" and st.auto and st.map == 1, "the city's map did not open"
    assert st.tiles == 12 and abs(st.w / st.h - 1002 / 668) < 1e-6 and st.w <= 600 and st.h <= 600 and max(st.w / 600, st.h / 600) > 0.9
    assert st.back, "no button back to the globe"
    assert not state()[1], "the globe is still drawn under the flat map"
    assert ns.ChartState().scroll.name.text == "Orgrimmar" and not zone_text.shown

    def on_flat(wx, wy, ui=1454):
        u, v = to_map(ui, wx, wy)
        st = flat()
        return (u - 0.5) * st.w, (0.5 - v) * st.h

    mx, my = on_flat(1600, -4400)
    assert st.me and abs(st.me[1] - mx) < 0.01 and abs(st.me[2] - my) < 0.01, "you are not where you stand on the city's map"
    ms = marks("places")
    assert sorted(m.name for m in ms) == ["The Drag", "Valley of Strength"], [m.name for m in ms]
    valley = named(ms, "Valley of Strength")
    vx, vy = on_flat(1630, -4400)
    assert abs(valley.x - vx) < 0.01 and abs(valley.y - vy) < 0.01, "a place is not where it is on the city's map"
    fly = named(marks("flights"), "Orgrimmar, Durotar")
    fx_, fy_ = on_flat(1677, -4315)
    assert abs(fly.x - fx_) < 0.01 and abs(fly.y - fy_) < 0.01
    stub.cursor[1], stub.cursor[2] = valley.x, valley.y
    frames(2)
    assert stub.tip.title == "Valley of Strength"
    text, numbers = coords()
    u, v = to_map(1454, 1630, -4400)
    assert abs(numbers[2] - u * 100) < 0.11 and abs(numbers[3] - v * 100) < 0.11, ("not the city map's coordinates", text)
    # (the globe is not turned or zoomed under it)
    before = (ns.G.look.lat, ns.G.look.lon, ns.G.look.r)
    view.scripts["OnMouseWheel"](view, 1)
    ns.GlobeKey("left", True)
    frames(20)
    ns.GlobeKey("left", False)
    assert (ns.G.look.lat, ns.G.look.lon, ns.G.look.r) == before and flat(), "the globe moved under the flat map"
    # (with keys, Next Mark puts the cross on each mark in turn, and Fit presses it)
    ns.GlobeKey("next")
    frames(2)
    first = stub.tip.title
    ns.GlobeKey("next")
    frames(2)
    second = stub.tip.title
    ns.GlobeKey("next")
    frames(2)
    third = stub.tip.title
    assert {first, second, third} == {"Valley of Strength", "The Drag", "Orgrimmar, Durotar"}, (first, second, third)
    view.scripts["OnMouseDown"](view, "LeftButton")      # (the mouse takes the pointer back)
    view.scripts["OnMouseUp"](view, "LeftButton")
    stub.cursor[1], stub.cursor[2] = 250, -180
    frames(3)
    # (a pin set on it lands where the pointer is in the world)
    stub.ctrl = True
    stub.cursor[1], stub.cursor[2] = on_flat(1700, -4450)
    click()
    stub.ctrl = False
    assert stub.pin, "no pin set on the city's map"
    px_, py_ = stub.pin.position.GetXY(stub.pin.position)
    wantx, wanty = to_map(stub.pin.uiMapID, 1700, -4450)
    assert abs(px_ - wantx) < 1e-6 and abs(py_ - wanty) < 1e-6, "the pin is not under the pointer"
    lua.execute("C_Map.ClearUserWaypoint()")
    click("RightButton")
    assert flat() is None, "a right-click did not go back to the globe"
    frames(90)
    x, y, z = ns.GlobeWhere(1, 1600, -4400)
    assert z > 0.9 and abs(x) < 120 and abs(y) < 120 and state()[1], "the globe is not turned to the city"
    assert not [t for t in stub.allTextures.values() if t.shown and t.icon in range(9201, 9213)], "the city's pictures stayed"
    ns.Toggle(True)
    frames(3)
    assert flat() is None, "stepped out of, it came back by itself"
    ns.CenterOnMe()
    frames(3)
    assert flat() and flat().ui == 1454, "Where I Am did not open the map of the city you are in"
    # (walking out of the city closes it)
    lua.execute("STUB.bestMap = nil")
    stub.Fire("ZONE_CHANGED_NEW_AREA")
    frames(3)
    assert flat() is None, "out of the city, its map stayed"
    # (Go To lists it; Step Out, by key, leaves it)
    menu_key(ns, "goto")
    [k for k in stub.menu.kids.values() if k.text == "All Maps"][0].click()
    frames(3)
    listed = list(ns.HereState().all.values())
    words = [l.text for l in listed]
    i, j = words.index("Cities"), words.index("Battlegrounds")
    assert words[i + 1:j] == ["Orgrimmar"] and words[j + 1] == "Warsong Gulch", "the city is not in Go To"
    listed[i + 1].click()
    frames(3)
    assert flat() and not flat().auto
    stub.Fire("ZONE_CHANGED")
    assert flat(), "opened by hand, it closed because you are elsewhere"
    ns.GlobeKey("back")
    frames(3)
    assert flat() is None, "Step Out did not leave the city's map"
    # (a click on the city on the globe, once it fills the picture)
    frames(90)
    go(1600, -4400, 20000)
    point_at(1600, -4400)
    frames(3)
    zone, lines = zone_state()
    if zone and zone.name == "Orgrimmar":
        click()
        assert flat() and flat().ui == 1454, "a click on the city, close in, did not open its map"
        ns.GlobeKey("out", True)                 # (zooming out by key leaves it too)
        frames(3)
        ns.GlobeKey("out", False)
        assert flat() is None
    else:
        print("      (Orgrimmar is no zone of its own on the globe: the click was not tried)")
    ns.Set("globeFlat", False)
    lua.execute("STUB.bestMap = 1454")
    ns.Toggle()
    ns.Toggle()
    frames(3)
    assert flat() is None, "switched off, the city's map opened by itself"
    ns.Set("globeFlat", True)

    step("a battleground's own map: you, your group, its own places, flags and vehicles, and nothing of the world outside")
    lua.execute("""
        STUB.bestMap = 1460
        STUB.raid = true
        STUB.group = { raid1 = { name = 'Tessa', class = 'MAGE', className = 'Mage', x = 1500, y = 1450, map = 489 },
            raid2 = { name = 'Away', class = 'MAGE', className = 'Mage' } }
    """)
    stub.player.x, stub.player.y, stub.player.map = 1540.0, 1480.0, 489
    stub.Fire("GROUP_ROSTER_UPDATE")
    ns.CenterOnMe()
    frames(40)
    st = flat()
    assert st and st.ui == 1460 and st.map is None and st.tiles == 12 and st.auto, "the battleground's map did not open"
    mx, my = on_flat(1540, 1480, 1460)
    assert st.me and abs(st.me[1] - mx) < 0.01 and abs(st.me[2] - my) < 0.01
    people = marks("people")
    assert [m.name for m in people] == ["Tessa"], ("your group is not on the battleground's map", [m.name for m in people])
    mx, my = on_flat(1500, 1450, 1460)
    assert abs(people[0].x - mx) < 0.01 and abs(people[0].y - my) < 0.01
    assert len(marks()) == 1, "marks of the world outside on a battleground's map"
    assert chat() == "", "something was said"
    # (what the game says is on the battleground's map itself: a graveyard, a flag, a vehicle)
    lua.execute("""
        STUB.PoiAt(1460, 71, 'Silverwing Hold', 1520, 1470, 6)
        local fx, fy = STUB.ToMap(1460, 1700, 1300)
        STUB.flags = { { 1460, fx, fy, 4411 }, { 1459, 0.5, 0.5, 4412 } }
        local vx, vy = STUB.ToMap(1460, 1900, 1100)
        STUB.vehicles[1460] = { { x = vx, y = vy, name = 'Demolisher', atlas = 'no-such-atlas', isAlive = true } }
    """)
    stub.Fire("AREA_POIS_UPDATED")
    frames(80)
    ms = marks()
    assert sorted(m.name for m in ms) == ["Demolisher", "Flag", "Silverwing Hold", "Tessa"], [m.name for m in ms]
    for name, wx, wy in (("Silverwing Hold", 1520, 1470), ("Flag", 1700, 1300), ("Demolisher", 1900, 1100)):
        m = named(ms, name)
        mx, my = on_flat(wx, wy, 1460)
        assert abs(m.x - mx) < 0.01 and abs(m.y - my) < 0.01, (name, "is not at its place on the battleground's map")
    assert named(ms, "Flag").icon == 4411, "the flag has not the game's own picture"
    assert named(ms, "Silverwing Hold").icon.endswith("POIIcons")
    lua.execute("STUB.pois[1460], STUB.flags, STUB.vehicles = nil, {}, {}")
    assert chat() == "", "something was said"
    stub.player.x, stub.player.y, stub.player.map = -442.0, -2598.0, 1
    lua.execute("STUB.bestMap, STUB.group, STUB.raid = nil, {}, false")
    stub.Fire("GROUP_ROSTER_UPDATE")
    stub.Fire("PLAYER_ENTERING_WORLD", False, False)
    frames(3)
    assert flat() is None, "back in the world, the battleground's map stayed"
    stub.Fire("AREA_POIS_UPDATED")

    step("a guard's directions: the flag the game puts on the map, on the globe and on the city's own map")
    go(1700, -4450, 2400)
    assert not marks("directions")
    lua.execute("""
        local x, y = STUB.ToMap(1454, 1700, -4450)
        STUB.gossip[1454] = { name = 'Bank', textureIndex = 6, position = CreateVector2D(x, y), inBattleMap = false }
        STUB.bestMap = 1454
    """)
    stub.Fire("DYNAMIC_GOSSIP_POI_UPDATED")
    m = named(marks("directions"), "Bank")
    at(m, 1700, -4450)
    assert m.icon.endswith("POIIcons"), "the directions have not the game's own picture"
    ns.CenterOnMe()
    frames(3)
    assert flat() and flat().ui == 1454
    m = named(marks("directions"), "Bank")
    mx, my = on_flat(1700, -4450)
    assert abs(m.x - mx) < 0.01 and abs(m.y - my) < 0.01, "the directions are out of place on the city's map"
    lua.execute("STUB.gossip[1454], STUB.bestMap = nil, nil")
    stub.Fire("DYNAMIC_GOSSIP_POI_UPDATED")
    assert not marks("directions"), "the directions stayed once the game took them down"
    stub.Fire("ZONE_CHANGED_NEW_AREA")
    frames(3)
    assert flat() is None
    assert chat() == "", "something was said"

    step("the map key: by option, the keys of the game's map open the globe; a button on each goes to the other")
    mk = ns.MapKeyState
    key_button = G.PatchwerkForever_Thread_GlobeMapKey
    assert not list(stub.overrides.keys()) and mk().followed and mk().globe
    world = [f for f in stub.frames.values() if f.text == "World Map"]
    assert len(world) == 1
    size(900, 700)
    frames(2)
    assert mk().world, "no World Map button on a wide window"
    size(400, 500)
    frames(2)
    assert not mk().world, "the World Map button crowds a narrow window"
    size(900, 700)
    frames(2)
    world_map = G.WorldMapFrame
    world[0].scripts["OnClick"](world[0])
    assert world_map.shown and not window.shown, "the button did not swap the globe for the game's map"
    globe_button = [f for f in stub.frames.values() if f.text == "Globe" and f.height == 20]     # (the one on the game's map)
    assert len(globe_button) == 1
    world_map.mapID = 1413
    globe_button[0].scripts["OnClick"](globe_button[0])
    frames(90)
    assert window.shown and not world_map.shown, "the map's button did not swap it for the globe"
    x, y, z = ns.GlobeWhere(1, -1500, -3000)
    assert z > 0.95 and abs(x) < 150 and abs(y) < 150 and ns.G.look.r > 700, "the globe is not turned to the map that was up"
    menu_key(ns, "goto")
    [k for k in stub.menu.kids.values() if k.text == "The Game's World Map"][0].click()
    assert world_map.shown and not window.shown
    world_map.Hide(world_map)
    # (the game's map opened at a place: left alone while the option is off)
    G.OpenWorldMap(1413)
    assert world_map.shown and not window.shown, "without the option, the globe took the game's map"
    world_map.Hide(world_map)
    ns.Set("globeMapKey", True)
    assert dict(stub.overrides) == {"M": "PatchwerkForever_Thread_GlobeMapKey", "PADBACK": "PatchwerkForever_Thread_GlobeMapKey"}, dict(stub.overrides)
    # (opened by the map key, the globe is turned and zoomed to where you are, wherever it was left)
    ns.Toggle(True)
    go(-9000, -100, 700, 0)
    ns.Toggle(False)
    assert not window.shown
    key_button.scripts["OnClick"](key_button)
    assert window.shown, "the map key did not open the globe"
    frames(120)
    x, y, z = ns.GlobeWhere(1, stub.player.x, stub.player.y)
    assert z > 0.99 and abs(x) < 6 and abs(y) < 6 and ns.G.look.r >= 2400 - 1e-6, (
        "opened by the map key, the globe is not at your place", x, y, z, ns.G.look.r)
    key_button.scripts["OnClick"](key_button)
    assert not window.shown, "the map key did not close the globe"
    lua.execute("STUB.bound = { 'N' }")
    stub.Fire("UPDATE_BINDINGS")
    assert list(stub.overrides.keys()) == ["N"], "a changed binding was not followed"
    G.OpenWorldMap(1415)
    frames(90)
    assert window.shown and not world_map.shown, "with the option, the game's map was not swapped for the globe"
    x, y, z = ns.GlobeWhere(0, -9000, -100)
    assert z > 0.8, "the globe is not turned to the continent asked for"
    G.OpenWorldMap(1454)
    frames(3)
    assert flat() and flat().ui == 1454 and not world_map.shown, "a city asked for did not open flat"
    G.OpenWorldMap(947)
    frames(90)
    assert flat() is None and abs(ns.G.look.r / ns.GlobeState().rmin - 1) < 0.01, "the world's map asked for: not the whole globe"
    world[0].scripts["OnClick"](world[0])        # (asked for from the globe, the game's map is left alone)
    assert world_map.shown and not window.shown
    world_map.Hide(world_map)
    stub.combat = True
    ns.Set("globeMapKey", False)
    assert list(stub.overrides.keys()) == ["N"] and mk().waiting, "a binding was touched in combat"
    G.OpenWorldMap(1413)
    assert world_map.shown and not window.shown, "in combat the game's map is not left to do it"
    world_map.Hide(world_map)
    stub.combat = False
    stub.Fire("PLAYER_REGEN_ENABLED")
    assert not list(stub.overrides.keys()) and not mk().waiting, "after the fight the key was not given back"
    ns.Toggle(True)
    size(600 + 20, 600 + 64)
    frames(3)
    assert chat() == "", "something was said"
    for key in ("globeFlights", "globeCrossings", "globeNodes"):
        ns.Set(key, True)

    step("1.3.0, the look: chart lines and the tide, curved names, the cartouche, the scale bar, the hour circle")
    chart = ns.ChartState
    ns.Set("globeFxMove", True)
    ns.Set("globeFxLight", True)
    for _ in range(40):
        view.scripts["OnMouseWheel"](view, -1)
    frames(90)
    look, drawn, labels = state()
    assert chart().chart > 0.5 and [d for d in drawn if d["layer"] == "chart" and str(d["fdid"]).endswith("Fx\\chart")], "no chart lines on the whole globe"
    assert [d for d in drawn if d["layer"] == "tide"], "no tide on the whole globe"
    breaths = [chart().breath]                   # (in and out: looked at all the way, as two looks may fall alike)
    for _ in range(15):
        frames(10)
        breaths.append(chart().breath)
    assert max(breaths) - min(breaths) > 0.01, "the tide does not breathe"

    step("the dark band round the coasts (the tide) shows at rest as it does while the globe moves, also where a picture has one alpha")
    # (before 1.11.1 the breath was the texture's own alpha over its colour's. Where a picture has one alpha,
    # a piece coloured while the globe moved showed in full, and once the globe was at rest and the tide
    # breathed again, at the breath alone: the band, which reads as the land's shadow, was gone after every move)
    def tide_now():
        ts = [t for t in stub.allTextures.values() if t.shown and str(t.icon).endswith("Fx\\tide")]
        assert len(ts) > 20, ("the tide's pictures were not found", len(ts))
        for t in ts:
            assert t.own in (None, 1), ("a piece of the tide was given an alpha of its own besides its colour's", t.own, t.valpha)
        # (how much of each shows: the one alpha the picture has, or its own alpha times its colour's)
        if stub.oneAlpha:
            return [1 if t.alpha is None else t.alpha for t in ts]
        return [(1 if t.own is None else t.own) * (1 if t.valpha is None else t.valpha) for t in ts]
    resting = ns.GlobeState().look
    was = (resting.lat, resting.lon, resting.r)
    for one, (least, most) in ((True, (0.78, 1.0)), (False, (0.19, 0.51))):
        stub.oneAlpha = one
        assert bool(ns.TideAgain()) == one and ns.Kept().oneAlpha == one and chart().one == one, "the client was not asked how it keeps a picture's alpha"
        frames(30)
        moving = []
        view.scripts["OnMouseWheel"](view, 1)       # (zooming in: its pieces are cut and coloured afresh)
        for _ in range(4):
            frames(1)
            moving += tide_now()
        for _ in range(40):
            view.scripts["OnMouseWheel"](view, -1)
        frames(90)
        still = []
        for _ in range(30):                          # (at rest, half a breath and more: in and out, wherever it starts)
            frames(10)
            still += tide_now()
        assert least <= min(moving) and max(moving) <= most, ("moving, the tide shows this much", one, min(moving), max(moving))
        assert least <= min(still) and max(still) <= most, ("at rest, the tide shows this much", one, min(still), max(still))
        assert max(still) - min(still) > 0.05, ("at rest, the tide does not breathe", one, min(still), max(still))
        print("      one alpha %s: moving %.2f to %.2f, at rest %.2f to %.2f" % (one, min(moving), max(moving), min(still), max(still)))
    resting["lat"], resting["lon"], resting["r"] = was
    frames(3)
    assert chart().bar is None, "a scale bar over the whole globe"
    assert chart().dial is not None and abs(chart().dial.angle) < 1e-6, "no hour circle at noon on the ring"
    lua.execute("STUB.hour = 18")
    frames(10)
    assert abs(chart().dial.angle + math.pi / 2) < 1e-6, ("the hour circle's hand is not at six", chart().dial.angle)
    lua.execute("STUB.hour = 12")
    # (the continents' and seas' names written letter by letter, each letter turned along the globe)
    seen = [l for l in labels.values() if l.kind == "continent" and l.shown]
    turned = [fs for fs in stub.fontStrings.values() if fs.shown and fs.rotation is not None]
    assert seen and len(turned) >= len(seen[0].text.replace(" ", "")) // 2, "the continents' names are not curved along the globe"
    assert seen[0].text[0] in [fs.text for fs in turned], (seen[0].text, [fs.text for fs in turned])
    ns.Set("globeCurved", False)
    frames(3)
    look, drawn, labels = state()
    assert labels[seen[0].text].shown and not [fs for fs in stub.fontStrings.values() if fs.shown and fs.rotation is not None],         "curved names off, the letters stayed"
    ns.Set("globeCurved", True)
    go(-1500, -3000, 1400)
    bar = chart().bar
    assert bar and 0 < bar.length <= 130 and str(bar.yards)[0] in "125" and set(str(bar.yards)[1:]) <= {"0"}, bar and dict(bar)
    assert "yards" in bar.text and "on foot" in bar.text, bar.text
    go(-1500, -3000, fit_radius(0.15) * 2)
    c = chart().cartouche
    assert c and c.name == "The Barrens" and "Levels 10-25" in c.more and c.lore is None, c and (c.name, c.more)
    # (the frame is larger by as much as the text is, all of it, but takes no more than about half the picture's width)
    assert (c.wide, c.high) == (240, 120), ("the ink frame is not its own size at Text Size 100", c.wide, c.high)
    ns.Set("globeTextSize", 150)
    frames(3)
    c = chart().cartouche
    assert 240 < c.wide <= 0.48 * ns.G.Size()[0] + 1 and abs(c.wide / c.high - 2) < 0.02 and 1 < c.scale <= 1.5, ("with larger text the ink frame is no larger, or over the map", c.wide, c.high)
    ns.Set("globeTextSize", 100)
    frames(3)
    assert chart().cartouche.wide == 240, "the ink frame did not go back with the text's size"
    # (with Spoken Places installed, its lore for the zone, and Read Aloud where it has a voice)
    lua.execute("""
        SpokenPlaces = {
            GetLoreWithFallback = function(self, id) return { short = 'Dry plains.', full = 'Dry plains, wide and hot.' }, id end,
            IsVoiceEnabled = function() return true end, GetAudioClip = function() return 'clip' end,
            PlayLore = function(self, id) STUB.played = id end,
        }
    """)
    ns.G.Changed()
    frames(3)
    assert chart().cartouche.lore == "Dry plains.", chart().cartouche.lore
    assert (chart().cartouche.wide, chart().cartouche.high) == (380, 190)
    ns.Set("globeTextSize", 160)                   # (with its lore it would be over most of the map: two thirds of the picture's width then)
    frames(3)
    c = chart().cartouche
    assert c.wide <= 0.64 * ns.G.Size()[0] + 1 and abs(c.wide / c.high - 2) < 0.02 and 1 <= c.scale < 1.6, ("the ink frame is wider than the picture", c.wide, c.high, c.scale)
    ns.Set("globeTextSize", 100)
    frames(3)
    reader = [f for f in stub.frames.values() if f.kind == "Button" and lua.eval(
        "function(f) return type(f.text) == 'table' and f.text.text == 'Read Aloud' end")(f) and f.shown]
    assert reader and reader[0].shown, "no Read Aloud"
    reader[0].scripts.OnClick(reader[0])
    assert stub.played == 1413, stub.played
    lua.execute("SpokenPlaces = nil")
    ns.Set("globeChart", False)
    frames(3)
    assert chart().chart == 0
    ns.Set("globeChart", True)

    step("1.3.0, motion: far glides pull back; new marks are inked in; closing eased; turning when left alone; Reduce Motion")
    G_ = ns.G
    go(-1500, -3000, 2400)
    G_.GlideTo(ns.Marks.Where(0, -9000, -100), 2400)
    least = 1e9
    for _ in range(80):
        frames(1)
        least = min(least, G_.look.r)
    assert least < 2400 * 0.5, ("a long glide did not pull back", least)
    assert abs(G_.look.r - 2400) < 1, "the glide did not end at its zoom"
    go(-1500, -3000, 1400)
    stub.ctrl = True
    point_at(-1600, -3100)
    click()
    stub.ctrl = False
    pins = marks("pin")
    assert pins, "no pin to ink in"
    lua.execute("STUB.pin = nil; STUB.Fire('USER_WAYPOINT_UPDATED')")
    frames(3)
    x, y = point_at(-1700, -3150)
    stub.ctrl = True
    view.scripts["OnMouseDown"](view, "LeftButton")
    view.scripts["OnMouseUp"](view, "LeftButton")
    stub.ctrl = False
    frames(2)
    young = marks("pin")
    assert young and young[0].size < 26, ("a new pin is not inked in", [m.size for m in young])
    frames(40)
    assert marks("pin")[0].size == 26, "the pin did not settle at its size"
    ns.Set("globeMarkSize", 150)
    assert marks("pin")[0].size == 39, "Mark Size did not make the pin larger"
    ns.Set("globeMarkSize", 100)
    ns.Set("globeTextSize", 150)
    assert ns.G.ZoneText().size == 30, ns.G.ZoneText().size
    ns.Set("globeTextSize", 100)
    lua.execute("STUB.pin = nil; STUB.Fire('USER_WAYPOINT_UPDATED')")
    ns.Set("globeFxOpen", True)
    ns.Toggle(None, True)
    assert window.shown and ns.EffectsState().closing is not None, "closing by hand was not eased"
    frames(40)
    assert not window.shown and window.alpha == 1, "the eased close did not close"
    ns.Toggle(True)
    frames(60)
    ns.Toggle(None, True)
    view.scripts["OnMouseWheel"](view, 1)        # (anything done to it meanwhile closes it at once)
    assert not window.shown
    ns.Toggle(True)
    frames(60)
    ns.Set("globeTurntable", True)
    for _ in range(40):
        view.scripts["OnMouseWheel"](view, -1)
    frames(60)
    lon = ns.G.look.lon
    frames(30)
    assert ns.G.look.lon == lon, "it turned by itself before being left alone"
    stub.time += 25
    frames(30)
    assert ns.G.look.lon > lon and ns.G.TurningAlone(), "left alone, it did not turn by itself"
    view.scripts["OnMouseWheel"](view, -1)
    frames(5)
    assert not ns.G.TurningAlone(), "touched, it went on turning"
    ns.Set("globeTurntable", False)
    ns.Set("globeStill", True)
    G_.GlideTo(ns.Marks.Where(0, -9000, -100), ns.G.look.r)
    frames(25)
    assert not ns.G.Gliding(), "with Reduce Motion the glide was not short"
    stub.time += 25
    ns.Set("globeTurntable", True)
    frames(30)
    assert not ns.G.TurningAlone(), "with Reduce Motion it turned by itself"
    ns.Set("globeTurntable", False)
    ns.Set("globeStill", False)

    step("1.3.0, the sky: the night side and lamps in the towns; the seasons; the brass's glint")
    lua.execute("STUB.hour = 0")
    for _ in range(40):
        view.scripts["OnMouseWheel"](view, -1)
    ns.Set("globeNight", False)        # (on as it comes: turned on again, it is laid at the hour now)
    ns.Set("globeNight", True)
    frames(90)
    look, drawn, labels = state()
    assert ns.SkyState().night > 0.3 and ns.SkyState().discs and any(ns.SkyState().discs.values()), "no night side"
    assert not [d for d in drawn if d["layer"] == "night"], "the night is drawn flat now, not in pieces"
    mid = ns.SkyState().middle
    assert abs(mid[2]) < 0.01 and mid[1] > 0.9, ("at midnight the night is not over the Great Sea", list(mid.values()))
    assert marks("lamps"), "no lamps in the towns at night"
    # (the places with light of their own: each a glow added to the map, under the other marks, in its kind's
    # colour; a capital's the widest)
    lit = marks("lamps")
    kinds = {}
    for m in lit:
        kinds.setdefault(m.mark.light, []).append(m)
        assert m.glow and m.under and m.icon.endswith("lamp"), "a light is not a glow under the marks"
    assert {"city", "town", "fire", "fel"} <= set(kinds), ("not every kind of place is lit", sorted(kinds))
    # (toward the globe's edge a light is drawn smaller, as much as there is room for: none falls outside it)
    edge = LIMB * look.r
    room = lambda m: edge - math.hypot(m.x, m.y)
    for m in lit:
        assert m.size / 2 <= room(m) * 1.1 + 1e-6, ("a light reaches past the globe's edge", m.mark.light, m.size, room(m))
    inner = [m for m in kinds["city"] if room(m) > 20]
    assert inner and min(m.size for m in inner) >= 24 > max(m.size for m in kinds["town"]), "a capital glows no wider than a town"
    assert [m for m in lit if m.size / 2 < room(m)] and len(lit) > 20, "no lights well inside the globe"
    assert kinds["fire"][0].mark.tint[2] < 0.5 < kinds["city"][0].mark.tint[2], "lava glows no redder than a city"
    for _ in range(40):
        view.scripts["OnMouseWheel"](view, 1)
    frames(90)
    assert not marks("lamps"), "zoomed in, where the night is gone, the lights stayed"
    for _ in range(40):
        view.scripts["OnMouseWheel"](view, -1)
    frames(90)
    assert marks("lamps"), "zoomed out again, the lights did not come back"
    ns.Set("globeNight", False)
    frames(3)
    assert ns.SkyState().night == 0 and not marks("lamps")
    assert not any(ns.SkyState().discs.values()), "turned off, the night stayed"
    lua.execute("STUB.hour = 12")
    assert ns.EffectsState().glint, "no glint on the brass"
    lua.execute("STUB.date = { month = 12, monthDay = 5 }")
    ns.SeasonAgain()
    frames(3)
    assert ns.EffectsState().season == "winter" and ns.EffectsState().frost, "no frost in December"
    lua.execute("STUB.date = { month = 10, monthDay = 25 }; STUB.holiday = \"Hallow's End\"")
    ns.SeasonAgain()
    frames(3)
    assert ns.EffectsState().season == "hallow" and not ns.EffectsState().frost, ns.EffectsState().season
    lua.execute("STUB.date = nil; STUB.holiday = nil")
    ns.SeasonAgain()
    frames(3)
    assert ns.EffectsState().season == "none"

    step("1.3.0, travel: the flight network, ships under way, the dock board learning, a flight under way, the flight master")
    lua.execute("""
        STUB.TaxiAt(1414, 9001, 'Crossroads, The Barrens', -437, -2596, 1)
        STUB.TaxiAt(1414, 9002, 'Ratchet, The Barrens', -898, -3773, 1)
        STUB.TaxiAt(1414, 9003, 'Far Point', -2500, -1500, 1, true)
        STUB.flightLinks = { [1] = { { 9001, 9002, 70 }, { 9001, 9003, 90 } } }
        PatchwerkForever.Trails:Changed()
    """)
    ns.Marks.Changed("flights")
    go(-1500, -3000, 1400)
    assert len(strokes("network")) >= 2, "no flight network"
    ns.Set("globeNetwork", False)
    assert not strokes("network")
    ns.Set("globeNetwork", True)
    cycle = 2 * 172
    stub.time = cycle * 1000 + 8                 # (just out of Ratchet: in the picture)
    ns.Marks.Changed("ships")
    go(-1300, -4300, 900)
    ships = marks("ships")
    assert [m for m in ships if m.name == "Boat to Booty Bay"], [m.name for m in ships]
    # (standing at Ratchet's dock: the board, guessed; seeing the boat leave with you: learned)
    stub.player.map, stub.player.x, stub.player.y = 1, -1005.6, -3841.6
    frames(70)
    board = ns.SkyState().board
    assert board and board.title == "Boat to Booty Bay" and not board.learned and "guessed" in list(board.lines.values())[1], board and dict(board)
    # (the board is as large as its words: its longest line within it, and larger with larger text)
    longest = max(len(t) for t in list(board.lines.values()) + [board.title])
    assert board.wide >= max(200, longest * 8 + 40) and board.high >= 100, ("the dock board is smaller than its words", board.wide, board.high)
    small = (board.wide, board.high)
    # (the board: on the board's right side between its two scenes, over the night lights' legend when both
    # are there; else in the upper right corner)
    dock = panel_placed("dock", "right", lambda w, h, vw, vh: (vw - 8 - w / 2, 8 + h / 2))
    lg = ns.GlobePanelState("legend")
    if dock.home and lg and lg.shown and lg.home:
        assert dock.y + dock.high / 2 + 8 <= lg.y - lg.high / 2 + 0.01, ("the dock board and the legend overlap", dock.y, dock.high, lg.y, lg.high)
        seen_places.add(("both", True))
    ns.Set("globeTextSize", 160)
    frames(70)
    board = ns.SkyState().board
    assert board.high >= 160 and board.wide >= small[0] and board.wide <= max(200, ns.G.Size()[0] - 16), ("with larger text the dock board is no larger", small, board.wide, board.high)
    ns.Set("globeTextSize", 100)
    frames(70)
    assert (ns.SkyState().board.wide, ns.SkyState().board.high) == small, "the dock board did not go back with the text's size"
    stub.player.x, stub.player.y = -1209, -4534
    for _ in range(4):
        stub.time += 3
        frames(70)
    assert ns.SkyState().board is None and ns.Kept().departures, "the boat leaving was not seen"
    # (on the boat: its way drawn as an adventurer's map would, red behind, dashes marching ahead, the globe following)
    voyage = ns.Voyage()
    assert voyage and voyage.to.name == "Booty Bay" and len(voyage.ahead) >= 2, "the voyage was not followed"
    frames(10)
    assert strokes("underway") and [m for m in marks("underway") if m.icon.endswith("mark_boat")], "the voyage is not drawn"
    assert ns.FlightsState().banner.startswith("Sailing to Booty Bay"), ns.FlightsState().banner
    stub.player.x, stub.player.y = -1005.6, -3841.6
    frames(70)
    board = ns.SkyState().board
    assert board.learned and list(board.lines.values())[1].startswith("Next leaves in"), dict(board)
    # (a flight taken at the flight master's, flown, landed: its time kept)
    lua.execute("""
        STUB.taxiMap = 1414
        local function At(wx, wy) return CreateVector2D(STUB.ToMap(1414, wx, wy)) end
        STUB.master = {
            { nodeID = 9001, name = 'Crossroads, The Barrens', state = 0, slotIndex = 1, position = At(-437, -2596) },
            { nodeID = 9002, name = 'Ratchet, The Barrens', state = 1, slotIndex = 2, position = At(-898, -3773) },
        }
        STUB.player.x, STUB.player.y = -437, -2596
    """)
    G.TakeTaxiNode(2)
    fl = ns.FlightsState()
    assert fl.flying and fl.flying.name == "Ratchet, The Barrens" and abs(fl.left - 70) < 1, "the flight taken was not followed"
    stub.player.taxi = True
    frames(70)
    assert ns.FlightsState().banner.startswith("Flying to Ratchet"), ns.FlightsState().banner
    assert marks("underway") and strokes("underway"), "the flight is not on the globe"
    stub.time += 40
    stub.player.x, stub.player.y, stub.player.taxi = -898, -3773, False
    frames(70)
    assert ns.FlightsState().flying is None and ns.Kept().flightTimes["9001>9002"] > 0 and ns.Mine().flights == 1, "the flight's time was not kept"
    # (with Open At Flight Masters, the globe opens at the flight master's: a click shows the way, another flies)
    ns.Toggle(False)
    ns.Set("globeTaxi", True)
    lua.execute("STUB.taken = nil")
    stub.Fire("TAXIMAP_OPENED")
    frames(90)
    assert window.shown, "the globe did not open at the flight master's"
    taxi = marks("taxi")
    ratchet = named(taxi, "Ratchet, The Barrens")
    assert "120c" in tip_says(ratchet.mark)[1]
    ratchet.mark.click("LeftButton", ratchet.mark)
    frames(3)
    assert stub.taken is None and strokes("taxi"), "the first click flew, or showed no way"
    named(marks("taxi"), "Ratchet, The Barrens").mark.click("LeftButton", named(marks("taxi"), "Ratchet, The Barrens").mark)
    assert stub.taken == 2, "the second click did not fly"
    stub.Fire("TAXIMAP_CLOSED")
    assert not window.shown, "the globe opened at the flight master's stayed"
    ns.Set("globeTaxi", False)
    ns.Toggle(True)
    frames(60)

    step("1.3.0, useful: places to discover, your hearthstone, Measure, Find A Place, saved views")
    lua.eval("function(ns) for art, e in pairs(ns.COVERS) do STUB.artOf[e.ui] = art end end")(ns)
    lua.execute("STUB.explored = { [1413] = {} }")
    go(-1500, -3000, fit_radius(0.15) * 2)
    frames(120)
    found, total = ns.ExploreCount(1413)
    assert total and total > 5 and found == 0, (found, total)
    assert len(marks("discover")) > 5, "no places to discover"
    assert "0% found" in chart().cartouche.more, chart().cartouche.more
    lua.execute("STUB.bind = 'The Crossroads'; STUB.hearth = { STUB.time - 600, 3600 }")
    ns.Marks.Changed("hearth")
    hearth = marks("hearth")
    assert len(hearth) == 1 and hearth[0].name == "The Crossroads" and hearth[0].mark.what == "Your Hearthstone", [m.name for m in hearth]
    x, y, _z = ns.GlobeWhere(1, -442, -2598)
    assert math.hypot(hearth[0].x - x, hearth[0].y - y) < 60, "the hearthstone is not at the Crossroads"
    lines = hearth[0].mark.lines(hearth[0].mark)
    assert list(lines.values()) == ["Ready in 50 min"], list(lines.values())
    # (Alt-drag measures; an Alt-click pings)
    stub.alt = True
    point_at(-1500, -3000)
    view.scripts["OnMouseDown"](view, "LeftButton")
    point_at(-1000, -3500)
    frames(3)
    view.scripts["OnMouseUp"](view, "LeftButton")
    stub.alt = False
    frames(3)
    me = ns.MeasureState()
    assert me.first and re.fullmatch(r"[\d,]+ yards( [a-z-]+)?", me.first) and "on foot" in me.second, (me.first, me.second)
    assert int(me.first.split()[0].replace(",", "")) in range(690, 730), me.first
    assert strokes("measure"), "the dividers are not drawn"
    ns.MeasureClear()
    assert ns.MeasureState().first is None
    stub.alt = True
    point_at(-1500, -3000)
    stub.time += 2
    view.scripts["OnMouseDown"](view, "LeftButton")
    view.scripts["OnMouseUp"](view, "LeftButton")
    stub.alt = False
    assert ns.TogetherState().pings == 1 and not ns.MeasureState().measuring, "an Alt-click did not ping"
    ns.FindAPlace()
    box = ns.FindState()
    assert box.shown
    finder = [f for f in stub.frames.values() if f.kind == "EditBox"][-1]
    finder.text = "barr"
    finder.scripts["OnTextChanged"](finder)
    assert ns.FindState().list[1].name == "The Barrens", [o.name for o in ns.FindState().list.values()]
    finder.scripts["OnEnterPressed"](finder)
    frames(90)
    assert not ns.FindState().shown and ns.FindState().found.name == "The Barrens" and marks("found")
    ns.GlobeKey("save1")
    assert ns.Kept().views[1].zoom > 1
    go(-9000, -100, 700, 0)
    G.PatchwerkForever_Thread_Globe_Key("view1")
    frames(90)
    x, y, z = ns.GlobeWhere(1, -2000, -2500)
    assert z > 0.9, "Go To View 1 did not come back"

    step("1.3.0, your story: deaths and levels, the ground walked, the Explorer's Ledger")
    stub.player.map, stub.player.x, stub.player.y = 1, -2300, -2300
    d0, l0 = ns.StoryState().deaths, ns.StoryState().levels      # (the steps before died and gained levels too)
    stub.Fire("PLAYER_DEAD")
    stub.player.x = -2600
    stub.Fire("PLAYER_LEVEL_UP", 21)
    stub.player.x = -2300
    assert ns.StoryState().deaths == d0 + 1 and ns.StoryState().levels == l0 + 1
    ns.Set("globeStory", True)
    go(-2300, -2300, 1400)
    story = marks("story")
    assert "Died Here" in [m.name for m in story] and "Reached Level 21" in [m.name for m in story], [m.name for m in story]
    ns.Set("globeSteps", True)
    for _ in range(4):
        stub.time += 4
        frames(1)
    go(-2300, -2300, 3600)
    assert ns.StoryState().stipple >= 1, "the ground walked is not drawn"
    ns.Set("globeSteps", False)
    ns.Set("globeStory", False)
    ns.ShowLedger()
    text = ns.StoryState().ledger
    assert ("Deaths: %d" % (d0 + 1)) in text and "Flights taken: 1" in text and "Kalimdor" in text, text
    # (the ledger is as high as its lines, and wider and higher with larger text while it is open)
    small = list(ns.StoryState().ledgerSize.values())
    lines = text.count("\n") + 1
    assert small[0] == 340 and small[1] >= max(250, 46 + lines * 11), ("the ledger is lower than its lines", small, lines)
    ns.Set("globeTextSize", 160)
    large = list(ns.StoryState().ledgerSize.values())
    assert large[0] > small[0] and large[1] >= 46 + lines * 18 and large[1] > small[1], ("with larger text the ledger is no larger", small, large)
    ns.Set("globeTextSize", 100)
    assert list(ns.StoryState().ledgerSize.values()) == small, "the ledger did not go back with the text's size"

    step("1.3.0, with others: pings, a route and a view shared; guild members near your level")
    lua.execute("STUB.group = { party1 = { name = 'Ally', class = 'MAGE', className = 'Mage', x = -1500, y = -3000, map = 1 } }")
    stub.Fire("CHAT_MSG_ADDON", "PWFGlobe", "P:1:-1500:-2900", "PARTY", "Ally-Realm")
    assert "Ally pinged a place on the globe: The Barrens." in chat()
    assert ns.TogetherState().pings >= 1
    for text in ("R:0:2", "R:1:1:-1800:-2200:First", "R:2:1:-2100:-1900:Second"):
        stub.Fire("CHAT_MSG_ADDON", "PWFGlobe", text, "PARTY", "Ally-Realm")
    assert "Ally shared their route (2 stops)" in chat()
    go(-1950, -2050, 1400)
    assert sorted(m.name for m in marks("shared")) == ["First", "Second"], [(m.source, m.name) for m in marks()]
    stub.Fire("CHAT_MSG_ADDON", "PWFGlobe", "V:0.2000:-1.0000:3.000", "PARTY", "Ally-Realm")
    assert "Ally shared a view of" in chat()
    slash("shared")
    frames(90)
    assert abs(ns.G.look.lat - 0.2) < 1e-3 and abs(ns.G.look.lon + 1) < 1e-3
    ns.GlobeByMouse()
    ns.GlobeTools()
    tools = [k.text for k in stub.menu.kids.values()]
    group = [k for k in stub.menu.kids.values() if k.text == "Your Group"][0]
    assert "Share My Route" in [k.text for k in group.kids.values()] and "Take A Photo" in tools and "Explorer's Ledger" in tools, tools
    n = len(stub.sent)
    [k for k in group.kids.values() if k.text == "Share This View"][0].click()
    assert len(stub.sent) == n + 1 and list(stub.sent.values())[-1].startswith("V:")
    lua.execute("STUB.group = {}")
    stub.Fire("GROUP_ROSTER_UPDATE")
    frames(3)
    assert not marks("shared"), "the routes shared stayed after the group"

    step("1.3.0, showing it off: photo mode; comfort: fading while moving, level colors")
    ns.PhotoMode()
    ph = ns.PhotoState()
    assert ph.photo and "Walker" in ph.signature and ns.G.Full(), ph.signature
    frames(160)                                  # (a second and a half to settle, half a second after)
    assert stub.shots == 1 and not ns.PhotoState().photo and not ns.G.Full(), "the photo was not taken, or all was not put back"

    step("1.6.0, the table: a painting to the window's shape, the mat by the ring, the ring's shadow, room round the globe, "
         "the candle's shade to the window's edges, the things where the table shows")

    def out(turns=40):
        for _ in range(turns):
            view.scripts["OnMouseWheel"](view, -1)
        frames(90)
        return ns.GlobeState(), ns.TableState()

    was = (window.width, window.height)
    chat()                                       # (what the steps before this one said)
    ns.Set("globeFxLight", True)
    size(620, 664)
    st, ts = out()
    span = st.ring.top - st.ring.bottom
    assert ts.on and ts.painted and abs(ts.u - 620 / (2 * 664)) < 1e-6 and ts.v == 1, ("the table is not cut to a narrow window", ts.u, ts.v)
    assert ts.show == 1 and ts.shadow and abs(ts.mat - 1.03 * span) < 0.01, ("the mat is not laid by the ring", ts.mat, span)
    assert span <= 0.95 * 664 + 0.01 and abs(st.look.r - st.rmin) < 1e-6, ("the ring has more than its room", span)
    # (the mat's picture is wider than this window: only what lies within the window is drawn)
    assert ts.mat / 0.9 > 620 and abs(ts.box[1] - 620) < 1e-6 and ts.box[2] <= 664, ("the mat is drawn past the window", list(ts.box.values()))
    assert ts.wing < 150 and ns.ThingsState().n == 0, ("things with no table beside the mat", ts.wing)
    assert ts.rim == 8 and abs(ts.rimAlpha - ns.EffectsState().light) < 1e-6, ("the shade does not reach the window's edges", ts.rim)
    # (a taller window: the ring keeps to 95% of its height, and is still in the middle of the picture)
    st, ts = size(1000, 900), ns.TableState()
    st, ts = out()
    span = st.ring.top - st.ring.bottom
    assert abs(span - min(0.95 * 900, st.h - 16)) < 0.01 and abs(st.ring.top + st.ring.bottom) < 0.01, ("not 95% of a tall window", span)
    ring = ns.RING
    assert abs(st.lift - (ring.bottom + ring.top - 2 * ring.cy) * span / (ring.bottom - ring.top) / 2) < 0.01,         ("the ball is not lifted as the smaller ring asks", st.lift)
    # (a wide window: the table is cut above and below, and the things lie beside the mat, in a window too)
    size(1400, 664)
    st, ts = out()
    assert ts.u == 1 and abs(ts.v - 2 * 664 / 1400) < 1e-6, ("the table is not cut to a wide window", ts.u, ts.v)
    lying = ns.ThingsState().shown
    assert ts.wing > 150 and lying.letter and lying.ledger and lying.dividers, ("no things on a wide table", ts.wing)
    def panels_tried():
        # (Panels.lua, with the board there: a side's panels lie in its field between its two scenes, one under
        # the other in their order, the lot in the field's middle; one wider than the field, or one too many
        # for its height, lies in its old corner)
        field = ns.GlobePanelField("right")
        assert field is not None and ns.GlobePanelField("left") is not None, "with the scenes laid, the board's sides have no fields"
        fx, ftop, ffoot, fwide = field
        assert fwide > 60 and ffoot - ftop > 100, ("the right side's field is too small to try", fwide, ffoot - ftop)
        make = lua.eval("""function(ns, id, rank, w, h)
            local _, view = ns.G.Frames()
            local f = CreateFrame('Frame', nil, view)
            f:SetSize(w, h)
            f:Hide()
            ns.GlobePanel(f, id, { side = 'right', rank = rank, name = id,
                corner = function(pw, ph, vw, vh) return vw - 8 - pw / 2, 8 + ph / 2 end })
            return f
        end""")
        for other in ("dock", "legend"):
            there = ns.GlobePanelState(other)
            assert not (there and there.shown), ("a panel of the right side is shown where the checks want the field empty", other)
        high = (ffoot - ftop - 16 - 8) / 2 - 4
        one, two = make(ns, "try one", 0.1, fwide - 20, high), make(ns, "try two", 0.2, fwide - 30, high)
        one.Show(one)
        ns.GlobePanelsPlace()
        p1 = ns.GlobePanelState("try one")
        assert p1.home and abs(p1.x - fx) < 0.01 and abs(p1.y - (ftop + ffoot) / 2) < 0.01, ("one panel is not in the middle of its field", p1.x, p1.y, tuple(field))
        two.Show(two)
        ns.GlobePanelsPlace()
        p1, p2 = ns.GlobePanelState("try one"), ns.GlobePanelState("try two")
        assert p1.home and p2.home and abs(p1.x - fx) < 0.01 and abs(p2.x - fx) < 0.01, "two panels that fit are not both in the field"
        assert abs((p2.y - high / 2) - (p1.y + high / 2) - 8) < 0.01, ("two panels do not lie one under the other in their order", p1.y, p2.y, high)
        assert abs((p1.y - high / 2) - ftop - (ffoot - (p2.y + high / 2))) < 0.01, "two panels are not in the field's middle together"
        # (too many for the field's height: the last in order goes back to its corner)
        two.SetSize(two, fwide - 30, high + 40)
        ns.GlobePanelsPlace()
        p1, p2 = ns.GlobePanelState("try one"), ns.GlobePanelState("try two")
        vw_p, vh_p = ns.G.Size()
        assert p1.home and not p2.home and abs(p1.y - (ftop + ffoot) / 2) < 0.01, "a panel too many did not leave the field to the first"
        assert abs(p2.x - (vw_p - 8 - p2.wide / 2)) < 0.01 and abs(p2.y - (8 + p2.high / 2)) < 0.01, ("a panel too many is not in its old corner", p2.x, p2.y)
        # (wider than the field: its old corner)
        two.SetSize(two, fwide + 10, high)
        ns.GlobePanelsPlace()
        p2 = ns.GlobePanelState("try two")
        assert not p2.home and abs(p2.x - (vw_p - 8 - p2.wide / 2)) < 0.01, "a panel wider than the field lies in it"
        # (dragged and let go, it stays and the other has the field to itself; a right-click puts it back)
        two.SetSize(two, fwide - 30, high)
        ns.GlobePanelsPlace()
        was = ns.GlobePanelState("try two")
        cursor_p = (lua.eval("STUB.cursor[1]"), lua.eval("STUB.cursor[2]"))
        lua.execute("STUB.cursor = { 500, 300 }")
        two.scripts["OnMouseDown"](two, "LeftButton")
        lua.execute("STUB.cursor = { 300, 330 }")          # (200 to the left, 30 up)
        frames(2)
        two.scripts["OnMouseUp"](two, "LeftButton")
        frames(2)
        p1, p2 = ns.GlobePanelState("try one"), ns.GlobePanelState("try two")
        assert p2.moved and not p2.home and abs(p2.x - (was.x - 200)) < 0.01 and abs(p2.y - (was.y - 30)) < 0.01, ("dragged, a panel did not go with the pointer and stay", was.x, was.y, p2.x, p2.y)
        assert ns.Kept().panelAt["try two"] is not None and p1.home and abs(p1.y - (ftop + ffoot) / 2) < 0.01, "with one dragged away, the other is not in the field's middle"
        two.scripts["OnMouseUp"](two, "RightButton")
        p2 = ns.GlobePanelState("try two")
        assert ns.Kept().panelAt["try two"] is None and p2.home and abs(p2.x - was.x) < 0.01 and abs(p2.y - was.y) < 0.01, "a right-click did not put a panel back"
        lua.execute("STUB.cursor = { %s, %s }" % cursor_p)
        one.Hide(one)
        two.Hide(two)
        if one.scripts["OnHide"]:
            one.scripts["OnHide"](one)
            two.scripts["OnHide"](two)
    panels_tried()
    ns.Set("globeThings", False)
    frames(3)
    assert ns.ThingsState().n == 0, "the things stayed with Things On The Table off"
    ns.Set("globeThings", True)
    frames(3)
    assert ns.ThingsState().shown.letter
    # (zoomed in: the mat and the shadow go as the ring leaves the picture, the things with them; the table stays)
    for _ in range(14):
        view.scripts["OnMouseWheel"](view, 1)
    frames(90)
    ts = ns.TableState()
    assert ns.GlobeState().ring is None and ts.show == 0 and ts.mat is None and not ts.shadow, ("zoomed in, the mat stayed", ts.show)
    # (on the way in, the mat grown larger than the window: it is drawn to the window's edges and no further)
    out()
    for _ in range(4):
        view.scripts["OnMouseWheel"](view, 1)
    frames(90)
    ts = ns.TableState()
    assert ts.show > 0 and ts.mat > 1400 and abs(ts.box[1] - 1400) < 1e-6 and abs(ts.box[2] - 664) < 1e-6,         ("a mat larger than the window is not cut to it", ts.show, ts.mat, ts.box and list(ts.box.values()))
    for _ in range(10):
        view.scripts["OnMouseWheel"](view, 1)
    frames(90)
    ts = ns.TableState()
    assert ts.painted and ts.rim == 8 and ns.ThingsState().n == 0, "zoomed in, the table went or the things stayed"
    st, ts = out()
    assert ts.show == 1 and ts.shadow and ns.ThingsState().shown.letter, "zoomed out again, the mat or the things did not come back"
    # (a photo keeps the table and puts the things away)
    ns.PhotoMode()
    frames(3)
    ts = ns.TableState()
    assert ts.painted and ns.ThingsState().n == 0, "things in a photo"
    frames(160)
    assert not ns.PhotoState().photo
    # (under a city's map the table stays and the mat is put away)
    size(1000, 900)
    out()
    assert ns.FlatOpen(1454)
    frames(3)
    ts = ns.TableState()
    assert ts.painted and ts.show == 0 and not ts.shadow, "the mat lies under a flat map"
    ns.FlatClose()
    st, ts = out()
    assert ts.show == 1
    # (off: the plain background, the ring as large as the picture lets it be, the globe still zoomed right out)
    ns.Set("globeTable", False)
    frames(3)
    st, ts = ns.GlobeState(), ns.TableState()
    assert not ts.on and not ts.painted and ts.show == 0 and ts.rim == 0 and ts.room is None, "the table stayed when turned off"
    assert abs((st.ring.top - st.ring.bottom) - (836 - 16)) < 0.01 and abs(st.look.r - st.rmin) < 1e-6, "off, the ring did not take the picture"
    ns.Set("globeTable", True)
    frames(3)
    st, ts = ns.GlobeState(), ns.TableState()
    assert ts.painted and ts.show == 1 and abs((st.ring.top - st.ring.bottom) - min(0.95 * 900, st.h - 16)) < 0.01 and abs(st.look.r - st.rmin) < 1e-6
    # (who had the desk off keeps the table off)
    kept = G.PatchwerkForever_Thread_GlobeDB.settings
    kept.globeDesk, kept.globeTable = False, None
    ns.TableCarry()
    assert ns.Get("globeTable") is False and kept.globeDesk is None, "Desk In Full Screen off was not carried over to Table"
    kept.globeDesk, kept.globeTable = True, None
    ns.TableCarry()
    assert ns.Get("globeTable") is True and kept.globeDesk is None
    ns.Set("globeTable", True)
    size(*was)
    out()
    assert chat() == "", "something was said"

    step("1.10.0, the board: a side of it at each side of the mat, a scene set into each corner with its icons in it; "
         "pointed at and pressed; what each does; narrower sides; leaning in")
    # (a screen of 1920 x 1080 points, the globe filling it)
    screen = (G.UIParent.width, G.UIParent.height)

    def screen_of(w, h):
        ns.GlobeFull(False)
        G.UIParent.width, G.UIParent.height = w, h
        ns.GlobeFull(True)
        frames(3)
        return out()

    st, ts = screen_of(1920, 1080)
    assert (st.w, st.h) == (1900, 1016), (st.w, st.h)
    things = ns.ThingsState()
    ICONS = {"study": ("atlas", "folded_map", "candlestick"), "post": ("letter", "spool", "pins"),
             "lookout": ("spyglass", "pocket_compass", "ledger"), "workshop": ("toolroll", "dividers")}
    assert things.n == 11 and things.s == 4 and things.wings == 2, ("not every scene on a large board", things.n, things.s, things.wings)
    for scene_, names in ICONS.items():
        for name in names:
            assert things.shown[name] and things.at[name] == scene_, ("an icon is not in its scene", name)

    def scenes_of(th):
        return {name: list(v.values()) for name, v in th.scenes.items()}

    def apart(th):
        """A side of the board is as wide as the room beside the mat (0.40 of the picture's height at most) and
        its lip's lap over the mat. Each scene is a square set into its own corner of its side, where the
        tool says it sits: within its side, and in the picture."""
        side, slab, at = th.side, th.slab, scenes_of(th)
        told = ns.TABLE.side
        lap = slab - min(ts.wing, told.most * st.h)
        assert 0 < lap < 0.02 * st.h, ("a side of the board of the wrong width", slab, ts.wing, st.h)
        inx, iny, foot = told.scene[1] * slab, told.scene[2] * slab, told.scene[3] * slab
        assert abs(side - told.scene[4] * slab) < 1e-6 and iny + foot + 2 * side <= st.h, ("a scene of the wrong size", side, slab, st.h)
        outer = ts.wing + lap - slab                 # (the left side's outer edge)
        for name, (x, y, size_, _alpha, _tint, _glow) in at.items():
            assert abs(size_ - side) < 1e-6
            assert x >= -1e-6 and x + size_ <= st.w + 1e-6, ("a scene out of the picture", name, x)
            assert (x >= outer - 1e-6 and x + size_ <= outer + slab + 1e-6) or (x >= st.w - outer - slab - 1e-6 and x + size_ <= st.w - outer + 1e-6), \
                ("a scene not within its side of the board", name, x, outer, slab)
        assert abs(at["study"][0] - (outer + inx)) < 1e-6 and at["post"][0] == at["study"][0], ("the left scenes are not set into their side", at["study"][0], outer + inx)
        assert abs(at["lookout"][0] + side - (st.w - outer - inx)) < 1e-6 and at["workshop"][0] == at["lookout"][0]
        assert abs(at["study"][1] - iny) < 1e-6 and at["lookout"][1] == at["study"][1] and abs(at["post"][1] + side + foot - st.h) < 1e-6 and at["workshop"][1] == at["post"][1]

    apart(things)
    # (the pictures' own numbers: an icon's box for the mouse is inside its piece's, both inside the scene, and no two of a scene's take the same place)
    for scene_, names in ICONS.items():
        told = {a.name: (list(a.box.values()), list(a.hit.values())) for a in ns.TABLE.scenes[scene_].icons.values()}
        assert sorted(told) == sorted(names), (scene_, sorted(told))
        for name, (box, hit) in told.items():
            assert 0 <= box[0] <= hit[0] < hit[2] <= box[2] <= 1 and 0 <= box[1] <= hit[1] < hit[3] <= box[3] <= 1, ("an icon's boxes", name, box, hit)
        for one in names:
            for other in names:
                if one < other:
                    a, b = told[one][1], told[other][1]
                    assert a[2] <= b[0] or b[2] <= a[0] or a[3] <= b[1] or b[3] <= a[1], ("two icons take the mouse at one place", one, other)

    def piece(name, scene_):
        """An icon's piece of its scene as it is drawn now: how many of its two pictures show (the piece, and its light)."""
        return [t for t in stub.allTextures.values() if t.shown and str(t.icon).endswith("Table\\%s_%s" % (scene_, name))]

    # (at rest only the scene's own picture is drawn; pointed at, the icon says what it does, and its piece is
    # drawn over the scene, swollen, with its light; pressed, the piece alone, darker)
    assert not piece("atlas", "study"), "an icon's piece is drawn at rest"
    atlas = ns.ThingButton("atlas")
    atlas.scripts.OnEnter(atlas)
    assert stub.tip.title == "Go To" and stub.tip.shown and len(list(stub.tip.lines.values())) == 1, stub.tip.title
    frames(30)
    assert ns.ThingsState().swollen.atlas == 1 and len(piece("atlas", "study")) == 2, ("pointed at, an icon did not swell", ns.ThingsState().swollen.atlas)
    assert sorted(t.blend or "BLEND" for t in piece("atlas", "study")) == ["ADD", "BLEND"]
    atlas.scripts.OnMouseDown(atlas)
    frames(30)
    assert ns.ThingsState().swollen.atlas == -0.5 and len(piece("atlas", "study")) == 1, "pressed, an icon did not go down"
    atlas.scripts.OnMouseUp(atlas)
    atlas.scripts.OnLeave(atlas)
    frames(30)
    assert ns.ThingsState().swollen.atlas == 0 and stub.tip.title is None and not piece("atlas", "study"), "left, an icon stayed swollen or its tooltip stayed"
    ns.Set("globeStill", True)
    atlas.scripts.OnEnter(atlas)
    frames(1)
    assert ns.ThingsState().swollen.atlas == 1, "with Reduce Motion an icon does not swell at once"
    atlas.scripts.OnLeave(atlas)
    frames(1)
    ns.Set("globeStill", False)
    # (what each does: the letter opens the quest log, a book over the picture: the board and its scenes stay as they are)
    letter = ns.ThingButton("letter")
    letter.Click(letter)
    frames(30)
    st, ts = ns.GlobeState(), ns.TableState()
    same_board = ns.ThingsState()
    assert ns.Get("globeQuestLog") is True and ns.QuestLogState().open, "the letter did not open the quest log"
    assert same_board.n == 11 and same_board.side == things.side, ("the quest log took room from the board", same_board.n, same_board.side, ts.wing)
    apart(same_board)
    letter.Click(letter)
    frames(40)
    st, ts = ns.GlobeState(), ns.TableState()
    assert ns.Get("globeQuestLog") is False and ns.ThingsState().n == 11 and ns.ThingsState().side == things.side
    for name in ("pocket_compass", "pins", "spool", "toolroll", "atlas"):
        b = ns.ThingButton(name)
        b.Click(b)
        frames(3)
    assert chat() == "", "an icon's click said something or failed"
    b = ns.ThingButton("dividers")
    b.Click(b)
    assert ns.MeasureArmed() and "measure" in chat(), "the dividers did not start Measure"
    st, ts = out()                                  # (Where I Am zoomed in to your place, and the scenes went)
    assert ns.ThingsState().n == 11, ("zoomed out again, not every scene came back", ns.ThingsState().n, ts.lean)
    # (the board's sides: one picture at each side of the mat in three blocks, one above the other, the right
    # side's mirrored; each block is the picture's whole width, and the three are its whole height)
    # (each scene has its shadow under it: wider than the scene by the same at every side)
    shades = [t for t in stub.allTextures.values() if "Table\\shade_" in str(t.icon)]
    assert len(shades) == 4 and all(same(t.owner, ns.SceneOf(str(t.icon).split("shade_")[1]).frame) for t in shades), ("not every scene has a shadow", len(shades))
    for name in ("study", "post", "lookout", "workshop"):
        assert ns.TABLE.scenes[name].shade.size > 1.1, "a scene's shadow is no wider than the scene"
    wings = [t for t in stub.allTextures.values() if t.shown and str(t.icon).endswith("Table\\side")]
    assert len(wings) == 6 and all(same(t.owner, window) for t in wings), len(wings)
    parts = [list(t.part.values()) for t in wings]
    near = lambda a, b: abs(a - b) < 1e-6
    lefts, rights = sorted(q[2:4] for q in parts if near(q[0], 0) and near(q[1], 1)), sorted(q[2:4] for q in parts if near(q[0], 1) and near(q[1], 0))
    assert len(lefts) == 3 and len(rights) == 3, ("the board's two sides are not a pair, one mirrored", parts)
    cut = ns.TABLE.side.cut
    for blocks in (lefts, rights):
        assert near(blocks[0][0], 0) and near(blocks[0][1], cut) and near(blocks[1][0], cut) and near(blocks[1][1], 1 - cut) \
            and near(blocks[2][0], 1 - cut) and near(blocks[2][1], 1), ("a side's blocks do not join", blocks)
    # (leaning in: the wings slide toward their sides and fade, then are gone; the table grows and darkens)
    leant = False
    for _ in range(12):
        view.scripts["OnMouseWheel"](view, 1)
        frames(90)
        lean = ns.TableState().lean
        if 0.05 < lean < 0.9:
            leant = True
            th = ns.ThingsState()
            assert th.away > 0 and abs(scenes_of(th)["post"][3] - (1 - round(lean * 50) / 50)) < 1e-6, ("leaning in, the scenes do not fade", lean)
        if lean >= 0.98:
            break
    th = ns.ThingsState()
    assert ns.TableState().lean >= 0.98 and th.n == 0 and th.s == 0 and th.wings == 0, "leant right in, the scenes are still there"
    st, ts = out()
    th = ns.ThingsState()
    assert ts.lean == 0 and th.n == 11 and th.wings == 2 and th.away == 0 and scenes_of(th)["post"][3] == 1
    # (a screen 768 points high, as the game's is at its usual scale: the scenes are smaller, and all four are there)
    st, ts = screen_of(1365, 768)
    th = ns.ThingsState()
    assert th.n == 11 and th.s == 4 and th.side < things.side, ("on a 768-point screen not every scene has room", th.n, ts.wing)
    apart(th)
    ns.GlobeFull(False)
    G.UIParent.width, G.UIParent.height = screen
    frames(3)
    st, ts = out()
    assert chat() == "", "something was said"

    step("1.9.0, light and life: the candle in its corner, lit at night and by a click, burning down; its pool and the "
         "window's light; what moves, and what is still; opening; a thing's sound")
    life = ns.LifeState
    st, ts = screen_of(1920, 1080)
    ns.Set("globeFxMove", True)
    stub.hour = 12
    frames(80)
    th = ns.ThingsState()
    assert th.n == 11 and th.shown.candlestick, ("no candlestick on a large board", th.n)
    apart(th)
    assert all(abs(v[4] - 0.8) < 0.005 and not v[5] for v in scenes_of(th).values()), "a scene is not as light as the board is by day, or lit by the candle"
    # (by day: the candle is out, the window's light lies on the table, and the candlelight does not flicker)
    lf = life()
    assert lf.night is False and lf.lit == 0 and not lf.flame and not lf.poolShown, ("the candle burns by day", lf.lit)
    assert lf.day == 1 and abs(lf.daylight - 0.20) < 1e-6 and lf.dusk == 0, ("no window's light by day", lf.daylight)
    # (by day the window's gold and stone are their own colour)
    fit = ns.FitState()
    assert fit.night == 0 and list(fit.tone.values()) == [1, 1, 1] and list(fit.button.values())[:3] == [1, 1, 1], "the fittings are tinted by day"
    assert ns.CandleFlame() == 0 and ns.TableState().sway is None, "the ring's shadow sways with no flame"
    shade = ns.EffectsState().light
    frames(7)
    assert ns.EffectsState().light == shade, "the shade flickers while the candle is out"
    # (night falls: the candle lights itself with a flare, its pool spreads round it; the window's light takes twenty seconds to turn)
    stub.hour = 1
    for _ in range(200):                           # (the hour is looked at now and then: until it has been, and a moment more)
        frames(1)
        if life().want:
            break
    frames(5)
    lf = life()
    assert lf.night and lf.want and lf.flare > 0 and 0 < lf.day < 1, ("at dusk the candle did not catch", lf.want, lf.flare, lf.day)
    frames(1300)                                     # (a frame is 0.016 seconds here: a little over twenty seconds)
    lf = life()
    assert lf.lit == 1 and lf.flame and lf.poolShown and lf.flare == 0 and lf.day == 0, ("no candle at night", lf.lit, lf.day)
    assert abs(lf.daylight - 0.05) < 1e-6 and abs(lf.dusk - 0.30) < 1e-6, ("the moon's light is not faint, or the table no darker", lf.daylight, lf.dusk)
    # (by night the buttons, the panels and the frame take half of the scenes' tint: 0.68, 0.70, 0.74)
    fit = ns.FitState()
    want = [0.84, 0.85, 0.87]
    assert fit.night == 0.5 and all(abs(a - b) < 1e-6 for a, b in zip(fit.tone.values(), want)), ("the fittings do not follow the night", fit.night)
    for what in ("button", "slab", "edge"):
        assert fit[what] is not None and all(abs(a - b) < 1e-6 for a, b in zip(list(fit[what].values())[:3], want)), ("by night this is not tinted", what)
    px, py, psize, palpha = list(lf.pool.values())
    study = scenes_of(ns.ThingsState())["study"]
    assert 10 + study[0] < px < 10 + study[0] + study[2] and 30 + study[1] < py < 30 + study[1] + study[2], ("the flame is not in the study", px, py, study)
    assert abs(psize / study[2] - 2.4) < 0.1 and 0.5 < palpha < 0.7, ("the pool is not round the flame", psize, palpha)
    # (the scenes are darker by night, the study less so, and it alone is lit by its candle)
    sc = scenes_of(ns.ThingsState())
    assert abs(sc["post"][4] - 0.68) < 0.005 and not sc["post"][5] and sc["study"][5] and 0.72 < sc["study"][4] < 0.8, ("the scenes by night", sc["post"][4], sc["study"][4])
    # (only what of the pool lies within the window is drawn)
    big = [t for t in stub.allTextures.values() if t.shown and str(t.icon).endswith("Table\\pool") and same(t.owner, window)]
    assert len(big) == 1 and big[0].blend == "ADD" and big[0].part[1] > 0.05 and abs(big[0].part[2] - 1) < 1e-6, ("the pool is drawn past the window", len(big))
    # (what moves: the flame's frames, the flicker, the ring's shadow, the dust)
    seen = set()
    for _ in range(12):
        frames(6)
        seen.add(life().frame)
    lf = life()
    assert lf.moving and len(seen) > 6 and lf.flicker != 0, ("the flame does not move", sorted(seen))
    assert lf.dust > 0 and ns.TableState().sway is not None, ("no dust, or the ring's shadow is still", lf.dust)
    # (pointed at, it says what a click does; clicked, it goes out with a wisp of smoke and a sound)
    ns.Set("globeFxSound", True)
    candle = ns.ThingButton("candlestick")
    candle.scripts.OnEnter(candle)
    assert stub.tip.title == "Candle" and "put it out" in list(stub.tip.lines.values())[-1], stub.tip.title
    candle.scripts.OnLeave(candle)
    sounds = stub.sounds
    candle.Click(candle)
    frames(3)
    lf = life()
    assert lf.hand is False and lf.smoke and stub.sounds == sounds + 1, ("a click did not put the candle out", lf.hand, lf.smoke)
    frames(130)
    lf = life()
    assert lf.lit == 0 and not lf.flame and not lf.poolShown and not lf.smoke, ("put out, the candle still burns", lf.lit)
    candle.scripts.OnEnter(candle)
    assert "light it" in list(stub.tip.lines.values())[-1]
    candle.scripts.OnLeave(candle)
    # (it stays out until day breaks; by day a click lights it, until night falls and it burns on by itself)
    frames(140)
    assert life().lit == 0 and life().hand is False, "the candle lit itself again in the same night"
    stub.hour = 12
    frames(70)
    assert life().hand is None and life().night is False and life().lit == 0
    candle.Click(candle)
    frames(70)
    assert life().hand is True and life().lit == 1 and life().flame, "by day a click did not light the candle"
    stub.hour = 1
    frames(70)
    assert life().hand is None and life().lit == 1, "at dusk the candle you lit went out"
    # (pressed, a tool makes a sound of its own stuff; none with Map Sounds off)
    sounds = stub.sounds
    b = ns.ThingButton("pins")
    b.Click(b)
    assert stub.sounds == sounds + 1, "a thing pressed made no sound"
    ns.Set("globeFxSound", False)
    b.Click(b)
    assert stub.sounds == sounds + 1
    # (it burns down as you play today: its top and its foot kept, what is between pressed together)
    ns.Kept().candle.burnt = 0
    frames(70)
    top, mid, foot, wide = list(life().wax.values())
    assert life().height > 0.99 and abs(top / 0.30 - foot / 0.15) < 1e-6 and abs((top + mid + foot) / (top / 0.30) - life().height) < 1e-6
    whole = top / 0.30
    ns.Kept().candle.burnt = 1.5 * 3600
    frames(70)
    t2, m2, f2, w2 = list(life().wax.values())
    assert abs(life().height - 0.75) < 0.006 and t2 == top and f2 == foot and w2 == wide and abs((t2 + m2 + f2) - 0.75 * whole) < 0.01 * whole, ("the candle did not burn down", life().height)
    ns.Kept().candle.burnt = 10 * 3600
    frames(70)
    assert life().height == 0.5 and list(life().wax.values())[1] > 0, ("the candle burnt away", life().height)
    ns.Kept().candle.day = "another day"
    frames(70)
    assert life().height > 0.99 and ns.Kept().candle.day != "another day", "a new day, and the candle is not whole"
    # (Reduce Motion: a steady flame, no dust, the shadow still; lit and put out at once, with no smoke)
    ns.Set("globeStill", True)
    frames(12)
    lf = life()
    assert not lf.moving and lf.frame == 0 and lf.flicker == 0 and lf.dust == 0 and lf.flame, ("with Reduce Motion something moves", lf.frame, lf.dust)
    assert ns.TableState().sway is None
    candle.Click(candle)
    frames(1)
    assert life().lit == 0 and not life().smoke and not life().flame
    candle.Click(candle)
    frames(1)
    assert life().lit == 1 and life().flame
    ns.Set("globeStill", False)
    # (Moving Things off: the same stillness, but the candle still catches and goes out in its time)
    ns.Set("globeFxMove", False)
    frames(12)
    lf = life()
    assert not lf.moving and lf.frame == 0 and lf.dust == 0 and lf.lit == 1
    ns.Set("globeFxMove", True)
    frames(12)
    assert life().moving and life().dust > 0
    # (Candlelight off: no light on the table at all, though the candlestick stands there; a click turns it on again)
    ns.Set("globeFxLight", False)
    frames(70)
    lf = life()
    assert lf.lit == 0 and lf.daylight == 0 and not lf.poolShown and lf.dust == 0 and ns.ThingsState().shown.candlestick
    candle.Click(candle)
    frames(70)
    assert ns.Get("globeFxLight") is True and life().lit == 1 and life().poolShown
    # (Things On The Table off: no scenes and no border, but the candle's light is where it would stand)
    ns.Set("globeThings", False)
    frames(30)
    lf = life()
    assert ns.ThingsState().n == 0 and lf.poolShown and abs(list(lf.pool.values())[0] - px) < 1
    ns.Set("globeThings", True)
    # (the table off: nothing of it, and the candlelight is as it was before there was a table)
    ns.Set("globeTable", False)
    frames(30)
    lf = life()
    assert ns.CandleFlame() is None and not lf.poolShown and lf.daylight == 0 and lf.dust == 0 and lf.dusk == 0
    ns.Set("globeTable", True)
    st, ts = out()
    assert life().poolShown and ns.ThingsState().n == 11
    # (leant right in: nothing moves, and the lights on the table are fainter)
    for _ in range(12):
        view.scripts["OnMouseWheel"](view, 1)
        frames(90)
        if ns.TableState().lean >= 0.98:
            break
    lf = life()
    assert not lf.moving and lf.dust == 0 and abs(lf.daylight - 0.05 * 0.75) < 0.002, ("leant in, the table still moves", lf.dust, lf.daylight)
    st, ts = out()
    # (opening: the candle catches as the window opens, and the scenes settle)
    ns.Set("globeFxOpen", True)
    ns.Toggle()
    ns.Toggle()
    lf = life()
    assert lf.lit == 0 and lf.flare == 1 and ns.ThingsState().opening, ("opening, the candle is lit at once", lf.lit)
    frames(8)
    assert 0 < life().lit < 1
    frames(120)
    assert life().lit == 1 and life().flare == 0 and not ns.ThingsState().opening
    ns.Set("globeFxOpen", False)
    ns.Toggle()
    ns.Toggle()
    assert life().lit == 1 and not ns.ThingsState().opening, "without the opening's movement the candle is not lit at once"
    # (the drawing numbers have the table's cost)
    assert isinstance(ns.TableCost(), float) and ns.TableCost() < 1, ("the table costs too much a frame (ms)", ns.TableCost())
    stub.hour = 12
    ns.GlobeFull(False)
    G.UIParent.width, G.UIParent.height = screen
    frames(70)
    st, ts = out()
    assert life().lit == 0 and chat() == "", "something was said"

    step("1.7.0, the fittings: gold buttons with dark words, a knob to close by, panels of stone, a frame round a window, "
         "the coordinates on a plate; Brass Buttons off, and all is the game's own again")

    def brass_button(label):
        found = [f for f in stub.frames.values() if f.template == "UIPanelButtonTemplate" and f.text == label]
        assert len(found) == 1, ("not one button with these words", label, len(found))
        return found[0]

    fx_fit = ns.FitState()
    # (six knobs: the window's, the Explorer's Ledger's, which an earlier step opened, the legend's, a place's card's, the quest log's book's
    # and the list's of All Maps)
    assert fx_fit.on and fx_fit.dressed.knob == 6 and fx_fit.dressed.grip == 1, ("the close buttons or the corner are not gold", dict(fx_fit.dressed))
    ledger_close = [f for f in stub.frames.values() if f.template == "UIPanelCloseButton" and f.GetNormalTexture(f).alpha == 0
                    and not same(f.parent, window) and not same(f.parent, ns.LegendPanel())
                    and not same(f, ns.QuestLogState().buttons.close) and not same(f.parent, ns.HereState().panel) and f.parent.far is None]
    assert len(ledger_close) == 1, ("the ledger's close button is not a knob", len(ledger_close))
    the_ledger = ledger_close[0].parent
    assert [e for e in ns.fitted.values() if same(e.frame, the_ledger) and e.kind == "panel" and e.on], "the ledger has no rim of stone"
    for label in ("Go To", "Route", "Show", "Quest Log", "World Map", "Tools", "Where I Am"):
        b = brass_button(label)
        assert b.Left.alpha == 0 and b.Middle.alpha == 0 and b.Right.alpha == 0 and b.GetHighlightTexture(b).alpha == 0, \
            ("the game's own button shows through the brass", label)
        font = b.fonts.SetNormalFontObject
        assert font.name.startswith("PatchwerkForever_Thread_GlobeBrassFont") and same(b.fonts.SetHighlightFontObject, font), ("the word is not dark", label)
        assert list(font.colour.values())[0] < 0.3 and same(font.copied, G.GameFontNormal)
    assert fx_fit.dressed.tab >= 8 and fx_fit.tabs == fx_fit.dressed.tab, ("buttons left the game's own", fx_fit.dressed.tab, fx_fit.tabs)
    the_close = [f for f in stub.frames.values() if f.template == "UIPanelCloseButton" and same(f.parent, window)]
    assert len(the_close) == 1 and the_close[0].GetNormalTexture(the_close[0]).alpha == 0, "the game's close button shows through the knob"
    _back, the_title = ns.G.Back()
    assert the_title.alpha == 0, "the title is still there"
    # (a window has its frame; full screen has none)
    assert fx_fit.frame, "a window without its frame"
    ns.GlobeFull(True)
    frames(3)
    assert not ns.FitState().frame, "a frame in full screen"
    ns.GlobeFull(False)
    frames(3)
    assert ns.FitState().frame, "back in a window, the frame did not come back"
    # (the coordinates: on a plate, the globe's own text seen through)
    ns.Set("globeCoords", True)
    frames(12)
    the_theirs = ns.GlobeCoordsText()
    assert the_theirs is not None and the_theirs.shown and the_theirs.text, "no coordinates to put on a plate"
    assert ns.FitState().coords == the_theirs.text and the_theirs.alpha == 0, ("the coordinates are not on their plate", ns.FitState().coords)
    # (pointed at, a button is crossed by a glint; not with Reduce Motion)
    go_to = brass_button("Go To")
    go_to.Run(go_to, "OnEnter")
    assert ns.FitState().glint, "no glint on a button pointed at"
    frames(40)
    assert not ns.FitState().glint, "the glint never left"
    ns.Set("globeStill", True)
    go_to.Run(go_to, "OnEnter")
    assert not ns.FitState().glint, "a glint with Reduce Motion on"
    ns.Set("globeStill", False)
    # (the quest log: a book of its own, its scroll bars rails with a gold thumb)
    ns.Set("globeQuestLog", True)
    frames(70)
    fx_fit = ns.FitState()
    # (its list's scroll bar, and its quest details')
    assert fx_fit.dressed.scroll == 2, ("the quest log's scroll bars are not dressed", dict(fx_fit.dressed))
    # (the quest log's own bars, not another window's: only the globe's are told to the fittings)
    the_bars = [f for f in stub.frames.values() if f.kind == "Slider" and f.GetThumbTexture and f.GetThumbTexture(f).alpha == 0]
    assert len(the_bars) == 2 and all(bar.ScrollUpButton.alpha == 0 for bar in the_bars), ("the quest log's scroll bars are not brass", len(the_bars))
    ns.Set("globeQuestLog", False)
    frames(3)
    # (off: the game's own again, every one)
    ns.Set("globeBrass", False)
    frames(12)
    fx_fit = ns.FitState()
    assert not fx_fit.on and not fx_fit.frame and fx_fit.coords is None and not dict(fx_fit.dressed), ("brass left on", dict(fx_fit.dressed))
    assert go_to.Left.alpha == 1 and go_to.GetHighlightTexture(go_to).alpha == 1 and same(go_to.fonts.SetNormalFontObject, G.GameFontNormal) \
        and same(go_to.fonts.SetHighlightFontObject, G.GameFontHighlight), "Brass Buttons off, a button is not the game's own again"
    assert the_close[0].GetNormalTexture(the_close[0]).alpha == 1 and the_title.alpha == 1 and the_theirs.alpha == 1 and the_bars[0].ScrollUpButton.alpha == 1
    assert ledger_close[0].GetNormalTexture(ledger_close[0]).alpha == 1, "Brass Buttons off, the ledger's close button is not the game's own again"
    ns.Set("globeBrass", True)
    frames(12)
    fx_fit = ns.FitState()
    assert fx_fit.on and fx_fit.frame and fx_fit.coords == the_theirs.text and go_to.Left.alpha == 0 and the_title.alpha == 0
    assert chat() == "", "something was said"
    ns.Set("globeFade", True)
    stub.Fire("PLAYER_STARTED_MOVING")
    frames(90)
    assert abs(window.alpha - 0.35) < 0.02, window.alpha
    stub.Fire("PLAYER_STOPPED_MOVING")
    frames(90)
    assert window.alpha == 1
    ns.Set("globeFade", False)
    r1 = ns.LevelColour(10, 25)
    ns.Set("globeLevelColors", "clear")
    r2 = ns.LevelColour(10, 25)
    assert r1 != r2, "the colors for color blindness are the game's"
    ns.Set("globeLevelColors", "game")
    chat()

    step("depth: the land raised by its height; clouds, marks and names floating over it")
    go(-1500, -3000, 330)
    HYJAL, AT_SEA = (5400, -3300), (-1500, -7500)
    assert ns.Get("globeRaise") is True, "Raised Land is not on as it comes"
    up, sea_up = ns.GlobeWhere(1, *HYJAL), ns.GlobeWhere(1, *AT_SEA)
    within_globe(*state()[:2])
    ns.Set("globeRaise", False)
    frames(3)
    flat, sea_flat = ns.GlobeWhere(1, *HYJAL), ns.GlobeWhere(1, *AT_SEA)
    assert math.hypot(up[0], up[1]) > math.hypot(flat[0], flat[1]) + 4, ("Hyjal is not raised", up[:2], flat[:2])
    assert abs(sea_up[0] - sea_flat[0]) < 1e-6 and abs(sea_up[1] - sea_flat[1]) < 1e-6, "the sea is raised"
    ns.Set("globeRaise", True)
    frames(3)
    again = ns.GlobeWhere(1, *HYJAL)
    assert abs(again[0] - up[0]) < 1e-6 and abs(again[1] - up[1]) < 1e-6, "raised again, the land is elsewhere"
    # (the point under the pointer is the one seen there, raised as it is)
    under = lua.eval("function(G, x, y) local p = G.Under(x, y); local sx, sy = G.Seen(p, G.look.r); return sx, sy end")(ns.G, up[0], up[1])
    assert abs(under[0] - up[0]) < 0.5 and abs(under[1] - up[1]) < 0.5, ("the pointer finds another place on raised land", under, up[:2])
    low = [(m.name, m.x, m.y) for m in marks() if not m.under][:40]
    assert low, "no marks to float"
    ns.Set("globeFloat", True)
    ns.Set("globeFxMove", True)
    frames(5)
    high = {m.name: (m.x, m.y) for m in marks() if not m.under}
    moved = [math.hypot(high[n][0] - x, high[n][1] - y) for n, x, y in low if n in high]
    assert moved and max(moved) > 0.5 and max(moved) < 12, ("the marks do not float a little over the land", moved[:5])
    assert [m for m in marks() if m.shade], "no shadows under the floating marks"
    assert not [m for m in marks() if m.shade and m.under], "a mark on the land has a shadow"
    go(-1500, -3000, ns.GlobeState().rmin)
    frames(10)
    # (the clouds themselves are their shadows' picture, pale; and the high wisps, a layer of their own)
    tops = [d for d in state()[1] if d["layer"] == "sky" and d["tint"] and d["tint"][1] > 0.9]
    assert tops and fx().tops == 24 and fx().layers == 2, "no clouds over their shadows"
    assert {str(d["fdid"]).split("\\")[-1] for d in tops} == {"clouds", "cirrus"}, "not both layers of cloud are up"
    within_globe(state()[0], tops)
    # (what the clouds cost: their pieces, and the parts of pictures set anew as they drift)
    for r in (ns.GlobeState().rmin, 500, 760):
        go(-1500, -3000, r)
        frames(10)
        cloud = [d for d in state()[1] if d["layer"] == "sky"]
        lua.execute("STUB.coords = 0")
        frames(60)
        by_layer = {}
        for d in state()[1]:
            by_layer[d["layer"]] = by_layer.get(d["layer"], 0) + 1
        print("      clouds at radius %d: %d pieces of %d drawn, %d points worked out; %d parts of pictures set in 60 frames; %s"
              % (r, len(cloud), len(state()[1]), ns.GlobeState().points, lua.eval("STUB.coords"),
                 ", ".join("%s %d" % kv for kv in sorted(by_layer.items()))))
    go(-1500, -3000, ns.GlobeState().rmin)
    frames(10)
    ns.Set("globeFloat", False)
    frames(5)
    assert not [d for d in state()[1] if d["layer"] == "sky" and d["tint"] and d["tint"][1] > 0.9], "the clouds stayed up"
    assert not [m for m in marks() if m.shade], "the shadows stayed"
    ns.Set("globeFxMove", False)
    frames(3)

    step("quest lights: the night lit by the quests left for you, by how many and of what kind")
    lua.execute("""
    local quests = {
        [9001] = { name = 'One', startedBy = { { 1 } }, requiredLevel = 18, questLevel = 20 },
        [9002] = { name = 'Two', startedBy = { { 1 } }, requiredLevel = 15, questLevel = 18 },
        [9003] = { name = 'For later', startedBy = { { 1 } }, requiredLevel = 30, questLevel = 32 },
        [9004] = { name = 'A dungeon', startedBy = { { 3 } }, requiredLevel = 15, questLevel = 20 },
        [9005] = { name = 'A class', startedBy = { { 4 } }, requiredLevel = 10, questLevel = 20, requiredClasses = 1 },
        [9006] = { name = 'A battleground', startedBy = { { 5 } }, requiredLevel = 10, questLevel = 20, zoneOrSort = -25 },
        [9007] = { name = 'Done', startedBy = { { 6 } }, requiredLevel = 10, questLevel = 20 },
        [9008] = { name = 'Again and again', startedBy = { { 6 } }, requiredLevel = 10, questLevel = 20, specialFlags = 1 },
        [9009] = { name = 'Grey', startedBy = { { 6 } }, requiredLevel = 1, questLevel = 5 },
        [9010] = { name = 'The other side', startedBy = { { 7 } }, requiredLevel = 10, questLevel = 20 },
        [9011] = { name = 'A holiday', startedBy = { { 6 } }, requiredLevel = 10, questLevel = 20, zoneOrSort = -366 },
        [9012] = { name = 'After one not done', startedBy = { { 3 } }, requiredLevel = 10, questLevel = 20, preQuestSingle = { 9004 } },
        [9013] = { name = 'A dungeon the game has no tag for', startedBy = { { 3 } }, requiredLevel = 10, questLevel = 20, zoneOrSort = 1717 },
    }
    local npcs = {
        [1] = { name = 'A', spawns = { [17] = { { 50, 50 } } } }, [3] = { name = 'C', spawns = { [17] = { { 30, 30 } } } },
        [4] = { name = 'D', spawns = { [17] = { { 70, 40 } } } }, [5] = { name = 'E', spawns = { [17] = { { 40, 70 } } } },
        [6] = { name = 'F', spawns = { [17] = { { 80, 80 } } } },
        [7] = { name = 'G', spawns = { [17] = { { 20, 80 } } }, friendlyToFaction = 'A' },
    }
    local function Entity(rows)
        return setmetatable({}, { __index = function(_, field)
            return function(id) local row = rows[id]; return row and row[field] end
        end })
    end
    local Quest = Entity(quests)
    Quest.GetAllIds = function() local ids = {}; for id in pairs(quests) do ids[#ids + 1] = id end; table.sort(ids); return ids end
    LibQuestieDB = {
        Quest = Quest, Npc = Entity(npcs), Object = Entity({}), Item = Entity({}),
        RequireContract = function() return true end,
        Enum = { raceMaskById = {} },
        Support = { Get = function(name)
            if name == 'ZoneDB' then return { private = {
                areaIdToUiMapId = 'return { [17] = 1413 }', areaIdToUiMapIdOverride = 'return {}',
                subZoneToParentZone = 'return {}', subZoneToParentZoneOverride = 'return {}',
                dungeons = { [491] = { 'Razorfen Kraul', { 1717 }, 17, { { 17, 42.9, 90.2 } } } } } } end
        end },
    }
    bit = bit or { band = function(a, b)
        local r, p = 0, 1
        while a > 0 and b > 0 do
            if a % 2 == 1 and b % 2 == 1 then r = r + p end
            a, b, p = math.floor(a / 2), math.floor(b / 2), p * 2
        end
        return r
    end }
    STUB.done = { [9007] = true }
    C_QuestLog.IsQuestFlaggedCompleted = function(id) return STUB.done[id] == true end
    C_QuestLog.GetQuestTagInfo = function(id) if id == 9004 then return { tagID = 81, tagName = 'Dungeon' } end end
    STUB.hour, STUB.level = 0, 20
    """)
    ns.Set("globeNight", False)
    ns.Set("globeNight", True)
    assert ns.Get("globeQuestLights") is True, "Quest Lights At Night is not on as it comes"
    go(-1765, -2443, 700)
    frames(30)
    state_of = ns.QuestLightsState()
    assert not state_of.reading and state_of.lights, "the quests were not read"
    found = sorted((l.kind, round(l.count, 6), round(l.weight, 6)) for l in state_of.lights.values())
    # (two for now and one for later at one giver; two dungeons' quests, and beside them an ordinary one that
    # comes after it: for later; none for the quest done, the repeatable, the grey, the holiday's, the other side's)
    assert found == [("group", 2, 2), ("own", 1, 1), ("pvp", 1, 1), ("quest", 1, 0.35), ("quest", 3, 2.35)], (
        "the quests left are not counted as they should be", found)
    by_kind = {l.kind: l for l in state_of.lights.values() if l.count != 1 or l.kind != "quest"}
    assert by_kind["quest"].yards > by_kind["own"].yards and by_kind["quest"].bright > by_kind["own"].bright, "more quests glow no wider or brighter"
    later = [l for l in state_of.lights.values() if l.kind == "quest" and l.count == 1][0]
    assert later.bright < by_kind["own"].bright, "a quest for later glows as bright as one for now"
    lit = {}
    for m in marks("lamps"):
        lit.setdefault(m.mark.light, []).append(m)
    assert {"quest", "group", "pvp", "own"} <= set(lit), ("the quests' lights are not on the night side", sorted(lit))
    assert not {"city", "town", "lamp"} & set(lit), ("with the quests lit, the towns' lamplight stayed", sorted(lit))
    assert lit["group"][0].mark.tint[3] > 0.9 > lit["quest"][0].mark.tint[3], "a dungeon's quest is not lit blue"
    assert max(m.size for m in lit["quest"]) > lit["own"][0].size, "three quests are drawn no wider than one"
    # (the legend: the kinds lit this night by name, the quests' first, and what size and brightness mean)
    legend = ns.LegendState()
    rows = list(legend.rows.values())
    assert legend.shown and rows[:4] == ["Quests", "Group, dungeon and raid quests", "PvP quests", "Class and profession quests"], (
        "the legend does not list the quests' lights", rows)
    assert legend.hint and "Cities" not in rows and "Towns" not in rows, "the legend lists the towns while the quests are lit"
    # (the panel is as large as its text: with Text Size up, wider and higher, each row and the hint within it)
    def legend_fits(size):
        lg = ns.LegendState()
        longest = max(len(t) for t in lg.rows.values())
        font = math.floor(10 * size / 100 + 0.5)
        # (a letter is 8 points wide here, whatever its font's size; in the game a larger font is wider too)
        assert lg.wide >= 9 + 18 * max(1, size / 100) + longest * 8 + 9, ("the legend is narrower than its longest row", size, lg.wide)
        assert lg.row >= font + 4 and lg.high >= 9 + len(list(lg.rows.values())) * lg.row + 2 * math.floor(9 * size / 100 + 0.5), (
            "the legend is lower than its rows and its hint", size, lg.row, lg.high)
        assert lg.wide <= max(204, ns.G.Size()[0] - 20), ("the legend is wider than the picture", lg.wide)
        return lg.wide, lg.high
    assert ns.Get("globeTextSize") == 100
    small = legend_fits(100)
    ns.Set("globeTextSize", 160)
    frames(3)
    large = legend_fits(160)
    assert large[0] > small[0] and large[1] > small[1] * 1.3, ("with larger text the legend is no larger", small, large)
    ns.Set("globeTextSize", 100)
    frames(3)
    assert legend_fits(100) == small, "the legend did not go back with the text's size"
    assert ns.Get("globeLegend") is True, "Night Lights Legend is not on as it comes"
    ns.Set("globeLegend", False)
    frames(3)
    assert not ns.LegendState().shown, "turned off, the legend stayed"
    ns.Set("globeLegend", True)
    frames(3)
    assert ns.LegendState().shown, "turned on again, the legend did not come back"
    # (where it lies: wholly in the picture; between the right side's two scenes while the board is there and
    # it fits, else in the lower right corner. Dragged, it goes with the pointer and stays; a right-click
    # puts it back; its close button turns the setting off.)
    def legend_in():
        lg = ns.LegendState()
        vw, vh = ns.G.Size()
        assert lg.wide / 2 - 0.01 <= lg.x <= vw - lg.wide / 2 + 0.01 and lg.high / 2 - 0.01 <= lg.y <= vh - lg.high / 2 + 0.01, (
            "the legend is not wholly in the picture", lg.x, lg.y, lg.wide, lg.high, vw, vh)
        return lg.x, lg.y
    def legend_home():
        lg = ns.LegendState()
        vw, vh = ns.G.Size()
        # (Panels.lua: in the middle of the right side's field while the scenes are laid, the legend is no
        # wider than the field and no higher than it less a gap at each end; else in the lower right corner)
        up, low = ns.SceneSpot("lookout", 0.5, 1), ns.SceneSpot("workshop", 0.5, 0)
        if up[3] and low[3] and lg.wide <= up[2] and lg.high <= low[1] - up[1] - 16:
            return up[0], (up[1] + low[1]) / 2
        return vw - 10 - lg.wide / 2, vh - 10 - lg.high / 2
    lp = ns.LegendPanel()
    assert not ns.LegendState().moved and (ns.Kept().panelAt is None or ns.Kept().panelAt.legend is None), "the legend has been moved before anyone moved it"
    home = legend_in()
    want = legend_home()
    vw_l, vh_l = ns.G.Size()
    want = (max(ns.LegendState().wide / 2, min(vw_l - ns.LegendState().wide / 2, want[0])),
            max(ns.LegendState().high / 2, min(vh_l - ns.LegendState().high / 2, want[1])))
    assert abs(home[0] - want[0]) < 0.01 and abs(home[1] - want[1]) < 0.01, ("the legend is not at its place", home, want)
    cursor_was = (lua.eval("STUB.cursor[1]"), lua.eval("STUB.cursor[2]"))
    lua.execute("STUB.cursor = { 400, 300 }")
    lp.scripts["OnMouseDown"](lp, "LeftButton")
    lua.execute("STUB.cursor = { 340, 380 }")          # (60 to the left, 80 up)
    frames(2)
    dragged = legend_in()
    assert abs(dragged[0] - (home[0] - 60)) < 0.01 or dragged[0] == ns.LegendState().wide / 2, ("dragged, the legend did not go with the pointer", home, dragged)
    assert abs(dragged[1] - (home[1] - 80)) < 0.01 or dragged[1] == ns.LegendState().high / 2, ("dragged, the legend did not go with the pointer", home, dragged)
    lp.scripts["OnMouseUp"](lp, "LeftButton")
    lua.execute("STUB.cursor = { 0, 0 }")
    frames(3)
    kept_at = ns.Kept().panelAt.legend
    assert ns.LegendState().moved and kept_at is not None and abs(kept_at[1] * vw_l - dragged[0]) < 0.01 and abs(kept_at[2] * vh_l - dragged[1]) < 0.01, (
        "let go, the legend's place is not kept")
    assert legend_in() == dragged, ("let go, the legend did not stay", dragged, legend_in())
    # (a press with no move keeps nothing new)
    lp.scripts["OnMouseDown"](lp, "LeftButton")
    lp.scripts["OnMouseUp"](lp, "LeftButton")
    assert legend_in() == dragged
    lp.scripts["OnMouseUp"](lp, "RightButton")
    frames(2)
    assert ns.Kept().panelAt.legend is None and not ns.LegendState().moved and legend_in() == home, ("a right-click did not put the legend back", home, legend_in())
    lua.execute("STUB.cursor = { %s, %s }" % cursor_was)
    legend_close = [f for f in stub.frames.values() if f.template == "UIPanelCloseButton" and same(f.parent, lp)]
    assert len(legend_close) == 1, "the legend has no close button"
    chat()
    legend_close[0].scripts["OnClick"](legend_close[0])
    frames(3)
    assert ns.Get("globeLegend") is False and not ns.LegendState().shown, "closed, the legend stayed or its setting is still on"
    assert "Key To The Quest Lights" in chat(), "closed, the legend does not say how to get it back"
    ns.Set("globeLegend", True)
    frames(3)
    assert ns.LegendState().shown and legend_in() == home, "turned on again after its close button, the legend is not back at its place"
    # (Bolder Text, on as it comes: a word on a panel has its own shadow, in its own colour, to make it heavier;
    # off, it has none. A name on the map's paper has none either way: an earlier step saw that.)
    word = lp.rows[1].text
    assert ns.Get("globeBold") is True and word.shadow == 0.75 and list(word.shadowColour.values())[:3] == list(word.colour.values())[:3], (
        "a word on a panel is not made heavier", word.shadow)
    ns.Set("globeBold", False)
    assert word.shadow == 0, ("with Bolder Text off, a word on a panel kept its shadow", word.shadow)
    ns.Set("globeBold", True)
    assert word.shadow == 0.75
    # (a quest handed in: read again, and its light is fainter by it)
    lua.execute("STUB.done[9001] = true")
    stub.Fire("QUEST_TURNED_IN", 9001)
    frames(30)
    again = max(l.count for l in ns.QuestLightsState().lights.values() if l.kind == "quest")
    assert abs(again - 2) < 1e-6, ("a quest handed in is still lit", again)
    # (turned off, and without QuestieDB: the towns again)
    ns.Set("globeQuestLights", False)
    frames(5)
    kinds = {m.mark.light for m in marks("lamps")}
    assert not {"quest", "group", "pvp", "own"} & kinds, ("turned off, the quests stayed lit", sorted(kinds))
    ns.Set("globeQuestLights", True)
    lua.eval("function(ns) ns.Base.QuestDB:SetEnabled(false) end")(ns)
    frames(5)
    kinds = {m.mark.light for m in marks("lamps")}
    assert not {"quest", "group", "pvp", "own"} & kinds, ("without QuestieDB, the quests stayed lit", sorted(kinds))
    legend = ns.LegendState()
    rows = list(legend.rows.values())
    assert legend.shown and "Quests" not in rows and not legend.hint and ("Towns" in rows or "Cities" in rows), (
        "with the towns lit, the legend does not list them", rows)
    ns.Set("globeNight", False)
    frames(3)
    assert not ns.LegendState().shown, "with no night, the legend stayed"

    step("quest areas: each objective's area shaded on the map with a line round it, from QuestieDB's spots; turning and "
         "zooming with the map; the selected quest stronger; pointing names it; which quests, and off")
    lua.eval("function(ns) ns.Base.QuestDB:SetEnabled(true) end")(ns)
    assert ns.Get("globeQuestAreas") is True and ns.Get("globeQuestAreasOf") == "all", "Show Quest Areas is not on, for all quests, as it comes"
    LASH, SCREECH = "Sunscale Lashtail slain: 0/12", "Sunscale Screecher slain: 0/1"
    lua.execute("""
    local function Entity(rows)
        return setmetatable({}, { __index = function(_, field)
            return function(id) local row = rows[id]; return row and row[field] end
        end })
    end
    -- (a creature found in two places and one that stands alone; a quest that is done; two things the same
    -- creatures drop; and a quest QuestieDB does not know)
    local quests = {
        [9101] = { name = 'Raptor Thieves', objectives = { { { 201 }, { 202 } } } },
        [9102] = { name = 'Done Already', objectives = { { { 204 } } } },
        [9105] = { name = 'Claws And Feathers', objectives = { [3] = { { 301 }, { 302 } } } },
        [9106] = { name = 'Along The Road', objectives = { { { 205 } } } },       -- (taken later)
    }
    local npcs = {
        [201] = { name = 'Sunscale Lashtail', spawns = { [17] = { { 50, 50 }, { 50.5, 50.5 }, { 51, 50 }, { 50.6, 49.4 }, { 56, 50 }, { 56.5, 50.8 } } } },
        [202] = { name = 'Sunscale Screecher', spawns = { [17] = { { 48, 53 } } } },
        [203] = { name = 'Greater Plainstrider', spawns = { [17] = { { 44, 46 }, { 44.4, 46.3 } } } },
        [204] = { name = 'Kolkar Wrangler', spawns = { [17] = { { 60, 60 } } } },
        [205] = { name = 'Venture Co. Peon', spawns = { [17] = { { 60, 40 }, { 61, 40 }, { 62, 40 }, { 63, 40 }, { 64, 40 }, { 65, 40 },
            { 66, 40 }, { 67, 40 }, { 68, 40 }, { 69, 40 } } } },
    }
    local items = { [301] = { name = 'Raptor Claw', npcDrops = { 203 } }, [302] = { name = 'Plainstrider Feather', npcDrops = { 203 } } }
    local Quest = Entity(quests)
    Quest.GetAllIds = function() local ids = {}; for id in pairs(quests) do ids[#ids + 1] = id end; table.sort(ids); return ids end
    LibQuestieDB.Quest, LibQuestieDB.Npc, LibQuestieDB.Item = Quest, Entity(npcs), Entity(items)
    STUB.QuestAt(9101, 'Raptor Thieves', 1, -1765, -2443)
    STUB.QuestAt(9102, 'Done Already', 1, -2441, -3457)
    STUB.QuestAt(9104, 'Not In QuestieDB', 1, -1900, -2700)
    STUB.QuestAt(9105, 'Claws And Feathers', 1, -1495, -1835)
    STUB.quests[9101].objectives = { { text = 'Sunscale Lashtail slain: 0/12', type = 'monster', finished = false },
        { text = 'Sunscale Screecher slain: 0/1', type = 'monster', finished = false } }
    STUB.quests[9102].objectives = { { text = 'Kolkar Wrangler slain: 8/8', type = 'monster', finished = true } }
    STUB.quests[9102].done = true
    STUB.quests[9104].objectives = { { text = 'Find the lost caravan', type = 'event', finished = false } }
    STUB.quests[9105].objectives = { { text = 'Raptor Claw: 0/4', type = 'item', finished = false },
        { text = 'Plainstrider Feather: 0/4', type = 'item', finished = false } }
    STUB.questOrder = { 9101, 9102, 9104, 9105 }
    STUB.watched, STUB.focus = {}, 0
    """)
    stub.Fire("QUEST_LOG_UPDATE")

    def spot(u, v):
        # (a place of the Barrens' map, in hundredths across and down it, as QuestieDB gives a spot: world x, y)
        return 1612.49 - v / 100 * (1612.49 + 5143.75), 2622.92 - u / 100 * (2622.92 + 7510.41)

    def seen_at(u, v):
        x, y, _z = ns.GlobeWhere(1, *spot(u, v))
        return x, y

    def quest_areas():
        frames(3)
        qs = ns.QuestAreasState()
        out = []
        for a in qs.areas.values():
            out.append({"quest": a.quest, "title": a.title, "texts": list(a.texts.values()), "picked": bool(a.picked),
                        "hot": bool(a.hot), "spots": a.spots, "pts": list(zip(a.x.values(), a.y.values())),
                        "mid": (a.mx, a.my), "alpha": a.alpha, "world": (a.wx, a.wy), "fan": list(a.fan.values())})
        return qs, out

    def within(pts, x, y):
        crossings = 0
        for (x1, y1), (x2, y2) in zip(pts, pts[1:] + pts[:1]):
            if (y1 > y) != (y2 > y) and x1 + (y - y1) / (y2 - y1) * (x2 - x1) > x:
                crossings += 1
        return crossings % 2 == 1

    def in_book(t):
        # (the quest log's book draws plain pictures of its own: the shade behind it, its overview's areas and spots)
        f, book = t.owner, ns.QuestLogState().dim
        while f is not None:
            if same(f, book):
                return True
            f = f.parent
        return False

    def area_pictures(shown=True):
        return [t for t in stub.allTextures.values() if bool(t.shown) == shown and str(t.icon).endswith("WHITE8x8") and not in_book(t)]

    GROUPS = {(9101, 4): ((50, 50), (50.5, 50.5), (51, 50), (50.6, 49.4)), (9101, 2): ((56, 50), (56.5, 50.8)),
              (9101, 1): ((48, 53),), (9105, 2): ((44, 46), (44.4, 46.3))}
    FILL, FILL_PICKED, FILL_HOT = 13 / 64, 22 / 64, 27 / 64       # (0.20, 0.34 and 0.42, in the 64ths a colour is set by)

    def areas_lie(r):
        """Every area is drawn round its own spots, 45 yards outside the outermost, and none round another's."""
        qs, areas = quest_areas()
        yard = r * (EYE / (EYE - 1)) / ns.G.RW
        for a in areas:
            own = GROUPS[(a["quest"], a["spots"])]
            for key, spots in GROUPS.items():
                for u, v in spots:
                    assert within(a["pts"], *seen_at(u, v)) == (spots is own), ("an area is not round its own spots alone", a["quest"], a["spots"], key)
            for x, y in a["pts"]:
                near = min(math.hypot(x - sx, y - sy) for sx, sy in (seen_at(u, v) for u, v in own))
                assert 0.85 * 45 * yard < near < 1.15 * 45 * yard, ("an area's line is not 45 yards outside its spots", near / yard)
            wx, wy = a["world"]
            mx, my, _z = ns.GlobeWhere(1, wx, wy)
            assert abs(a["mid"][0] - mx) < 0.01 and abs(a["mid"][1] - my) < 0.01, "an area's middle is not where the land under it is seen"
            assert within(a["pts"], mx, my), "an area's middle is not inside it"
        return qs, areas

    cursor_was = (lua.eval("STUB.cursor[1]"), lua.eval("STUB.cursor[2]"))
    stub.cursor[1], stub.cursor[2] = 280, 280     # (the pointer out of the way: on no area)
    go(*spot(50.5, 50), 1400)
    qs, areas = areas_lie(1400)
    found = sorted((a["quest"], a["spots"], tuple(a["texts"])) for a in areas)
    # (the Lashtails' two places and the Screecher's one; one area for the two things the plainstriders drop;
    # none for the quest that is done, nor for the one QuestieDB does not know)
    assert found == [(9101, 1, (SCREECH,)), (9101, 2, (LASH,)), (9101, 4, (LASH,)),
                     (9105, 2, ("Raptor Claw: 0/4", "Plainstrider Feather: 0/4"))], found
    assert len([a for a in areas if a["spots"] == 1][0]["pts"]) == 12, "a single spot's area is not round"
    assert not [a for a in areas if a["picked"] or a["hot"]] and {round(a["alpha"], 4) for a in areas} == {0.2}
    # (its pictures: a plain one for each two points of an outline, from the area's middle, and the line's
    # stretches; over the map's pieces; how much each shows in its colour's alpha alone, never SetAlpha)
    pics = list(qs.pictures.values())
    assert qs.fills == sum(math.ceil(len(a["pts"]) / 2) for a in areas) and len(area_pictures()) == qs.fills, (qs.fills, len(area_pictures()))
    assert 3 * len(areas) <= qs.strokes <= sum(len(a["pts"]) for a in areas) and len(pics) == qs.fills + qs.strokes, qs.strokes
    for t in pics:
        assert t.shown and t.own is None and (t.layer, t.sub) == ("ARTWORK", 7), ("an area's picture is not laid as it should be", t.own, t.layer, t.sub)
        assert tuple(round(c, 2) for c in t.vertex.values()) == (0.3, 0.64, 1.0), "an area is not in the game's quest blue"
    assert {t.valpha for t in area_pictures()} == {FILL}, sorted({t.valpha for t in area_pictures()})
    assert {t.valpha for t in pics if not str(t.icon).endswith("WHITE8x8")} == {1}, "the line round an area is not stronger than its inside"
    for one in (True, False):                     # (where a picture has one alpha, the same: nothing else is set)
        stub.oneAlpha = one
        go(*spot(50.5, 50), 540)                  # (out and in again: each picture is coloured anew)
        go(*spot(50.5, 50), 1400)
        assert {(t.alpha if one else t.valpha) for t in area_pictures()} == {FILL}, ("one alpha", one)
        assert {t.own for t in area_pictures()} == {None}
    # (turned and zoomed, they lie on the same land)
    go(*spot(53, 51), 2400)
    qs, areas = areas_lie(2400)
    assert len(areas) == 4, len(areas)
    # (they come in as you zoom in to a zone: none with a continent in view, faint on the way)
    go(*spot(50.5, 50), 300)
    qs, areas = quest_areas()
    assert not areas and qs.fills == 0 and qs.strokes == 0 and not area_pictures(), "quest areas with the whole continent in view"
    go(*spot(50.5, 50), 540)
    qs, areas = quest_areas()
    assert len(areas) == 4 and all(0 < t.valpha < FILL for t in area_pictures()), "the areas do not come in gradually"

    # (the quest selected is shaded in gold, the others are a line round the land; its area stands in for the ring round where it is done)
    lua.execute("PatchwerkForever.Choice:Set('quest', 9105)")
    frames(90)
    qs, areas = quest_areas()
    assert {a["quest"]: (a["picked"], round(a["alpha"], 4)) for a in areas} == {9105: (True, 0.34), 9101: (False, 0)}, [
        (a["quest"], a["picked"], a["alpha"]) for a in areas]
    assert {t.valpha for t in area_pictures()} == {FILL_PICKED}
    assert ns.GlobeState().look.r >= 1440 and not [m for m in marks("quests") if m.icon.endswith("mark_ring")], "a ring round a quest that has its area"
    assert ns.Get("globeQuests") is True
    ns.Set("globeQuestAreas", False)
    qs, areas = quest_areas()
    assert not areas and not area_pictures() and qs.fills == 0, "turned off, the areas stayed"
    assert len([m for m in marks("quests") if m.icon.endswith("mark_ring")]) == 1, "with the areas off, no ring round where the selected quest is done"
    ns.Set("globeQuestAreas", True)
    assert len(quest_areas()[1]) == 4 and not [m for m in marks("quests") if m.icon.endswith("mark_ring")]
    ns.Set("globeQuests", False)                  # (they are part of the quests: gone with them)
    assert not quest_areas()[1], "with the quests hidden, their areas stayed"
    ns.Set("globeQuests", True)

    # (Quest Areas For: the selected quest only; the ones you track; and the selected one whichever)
    ns.Set("globeQuestAreasOf", "one")
    assert {a["quest"] for a in quest_areas()[1]} == {9105}, "Selected Quest shows other quests' areas"
    ns.Set("globeQuestAreasOf", "tracked")
    assert {a["quest"] for a in quest_areas()[1]} == {9105}
    lua.execute("STUB.watched = { 9101 }")
    stub.Fire("QUEST_WATCH_LIST_CHANGED")
    assert sorted(a["quest"] for a in quest_areas()[1]) == [9101, 9101, 9101, 9105], "a tracked quest has no areas"
    Ch.Clear(Ch)
    frames(5)
    assert {a["quest"] for a in quest_areas()[1]} == {9101}, "Tracked Quests shows a quest that is not tracked"
    ns.Set("globeQuestAreasOf", "one")
    assert not quest_areas()[1], "with no quest selected, Selected Quest shows areas"
    ns.Set("globeQuestAreasOf", "all")
    # (an objective done: its area goes)
    lua.execute("STUB.quests[9101].objectives[2].finished = true")
    stub.Fire("QUEST_LOG_UPDATE")
    assert sorted((a["quest"], a["spots"]) for a in quest_areas()[1]) == [(9101, 2), (9101, 4), (9105, 2)], "a finished objective kept its area"

    # (pointing at an area names its quest and objective and picks it out; pointing at a quest's mark picks
    # out that quest's areas; with keys, the middle of the picture is the pointer)
    go(*spot(56.25, 50.4), 1400)
    assert not ns.GlobeState().byKeys
    qs, areas = quest_areas()
    far = [a for a in areas if (a["quest"], a["spots"]) == (9101, 2)][0]
    stub.cursor[1], stub.cursor[2] = far["mid"][0], far["mid"][1] + ns.GlobeState().lift
    frames(3)
    qs, areas = quest_areas()
    hot = [a for a in areas if a["hot"]]
    assert qs.over == "Raptor Thieves" and len(hot) == 1 and hot[0]["spots"] == 2 and round(hot[0]["alpha"], 4) == 0.42, (qs.over, len(hot))
    assert stub.tip.title == "Raptor Thieves" and list(stub.tip.lines.values()) == ["Quest Area", LASH, "Click: open the quest's page"] and stub.tip.at.pointer, (
        stub.tip.title, list(stub.tip.lines.values()))
    assert FILL_HOT in {t.valpha for t in area_pictures()}
    stub.cursor[1], stub.cursor[2] = far["mid"][0], far["mid"][1] + ns.GlobeState().lift + 60
    frames(3)
    qs, areas = quest_areas()
    assert qs.over is None and stub.tip.title is None and not [a for a in areas if a["hot"]], "the pointer gone, the area stayed picked out"
    stub.cursor[1], stub.cursor[2] = 250, 250 + ns.GlobeState().lift
    ns.GlobeKey("in", True)
    frames(2)
    ns.GlobeKey("in", False)
    frames(40)
    qs, areas = quest_areas()
    assert ns.GlobeState().byKeys and qs.over == "Raptor Thieves" and stub.tip.title == "Raptor Thieves" and not stub.tip.at.pointer, (
        "with keys, the area at the middle of the picture is not named", qs.over)
    stub.cursor[1], stub.cursor[2] = 0, 0
    view.scripts["OnMouseWheel"](view, -1)
    frames(5)
    assert not ns.GlobeState().byKeys
    # (the quest's mark is at its spot nearest you: pointed at, the mark's own tooltip, and the quest's areas picked out)
    go(*spot(50.5, 50), 1400)
    badge = named([m for m in marks("quests") if m.name], "Raptor Thieves")
    stub.cursor[1], stub.cursor[2] = badge.x, badge.y + ns.GlobeState().lift
    frames(3)
    qs, areas = quest_areas()
    assert qs.over is None and "Click: route to this quest" == list(stub.tip.lines.values())[-1], "a mark on an area does not keep its own tooltip"
    assert {a["quest"]: a["hot"] or a["alpha"] > 0.4 for a in areas} == {9101: True, 9105: False}, "pointing at a quest's mark does not pick out its areas"
    stub.cursor[1], stub.cursor[2] = cursor_was
    frames(3)

    # (a long thin area, as creatures along a road make: its inside is in parts from its middle, each to two
    # stretches of the outline or, where two would span too much of a turn round the middle, to one. Every
    # stretch is in one part and no more, and no part with four corners is hollow at one of them: such a part
    # is drawn as two triangles, and which two is the game's choice)
    lua.execute('''
        STUB.QuestAt(9106, 'Along The Road', 1, -1090, -3913)
        STUB.quests[9106].objectives = { { text = 'Venture Co. Peon slain: 0/10', type = 'monster', finished = false } }
        STUB.questOrder = { 9101, 9102, 9104, 9105, 9106 }
    ''')
    stub.Fire("QUEST_LOG_UPDATE")
    GROUPS[(9106, 10)] = tuple((u, 40) for u in range(60, 70))
    go(*spot(64.5, 40), 1400)
    qs, areas = areas_lie(1400)
    road = [a for a in areas if a["quest"] == 9106]
    assert len(road) == 1 and road[0]["spots"] == 10, "ten creatures along a road are not one area"
    parts_in_all = 0
    for a in areas:
        pts, n = a["pts"], len(a["pts"])
        parts = [tuple(a["fan"][k:k + 3]) for k in range(0, len(a["fan"]), 3)]
        parts_in_all += len(parts)
        sides = []
        for i, j, l in parts:
            sides += [(i, j)] + ([(j, l)] if l != j else [])
            if l != j:
                ring = [a["mid"], pts[i - 1], pts[j - 1], pts[l - 1]]
                turns = [(q[0] - p[0]) * (s[1] - q[1]) - (q[1] - p[1]) * (s[0] - q[0])
                         for p, q, s in zip(ring, ring[1:] + ring[:1], ring[2:] + ring[:2])]
                assert all(t > 0 for t in turns) or all(t < 0 for t in turns), ("a part of an area's inside is hollow at a corner", a["quest"], (i, j, l))
        assert sorted(sides) == [(i, i % n + 1) for i in range(1, n + 1)], ("an area's inside is not its outline's stretches, each once", a["quest"])
        if a is road[0]:
            assert len([p for p in parts if p[1] == p[2]]) >= 2, "the long sides of a thin area are not parts of their own"
    assert qs.fills == parts_in_all, (qs.fills, parts_in_all)

    step("quest areas: a click on one opens its quest in the book, as the game's quest log has it, with an overview of where it "
         "is done and what to slay; Abandon asks first; Track, Share, Route To Quest, Add To My Route, Show On Globe; a mark on "
         "an area takes the click first")
    lua.execute('''
        STUB.selected, STUB.shift, STUB.linked = 0, false, nil
        C_QuestLog.GetSelectedQuest = function() return STUB.selected end
        C_QuestLog.SetSelectedQuest = function(id) STUB.selected = id end
        C_QuestLog.CanAbandonQuest = function() return true end
        C_QuestLog.IsPushableQuest = function(id) return id == 9101 end
        C_QuestLog.SetAbandonQuest = function() STUB.abandoning = STUB.selected end
        C_QuestLog.GetAbandonQuestItems = function() return STUB.abandoning == 9101 and { 5001 } or {} end
        C_QuestLog.AbandonQuest = function() STUB.abandoned = STUB.abandoning end
        C_QuestLog.GetSuggestedGroupSize = function(id) return id == 9101 and 3 or 0 end
        -- (the game reads these from the quest selected in its log)
        local function For(yes, no) return function() if STUB.selected == 9101 then return yes end return no end end
        GetQuestLogQuestText = function()
            if STUB.selected == 9101 then return 'The raptors have taken our supplies.', 'Slay the Sunscale raptors.' end
            return 'Other text.', 'Other aim.'
        end
        GetNumQuestLogChoices, GetNumQuestLogRewards = For(2, 0), For(1, 0)
        GetQuestLogChoiceInfo = function(i) return ({ 'Raptor Hide Belt', 'Raptor Hide Harness' })[i], 'icon' .. i, 1, 2, i == 1, 6000 + i end
        GetQuestLogRewardInfo = function() return 'Healing Potion', 'potion', 5, 1, true, 929 end
        GetQuestLogRewardMoney, GetQuestLogRewardXP = For(12345, 0), For(1450, 0)
        GetItemInfo = function(id) return 'Item ' .. id, '|Hitem:' .. id .. '|h[Item ' .. id .. ']|h' end
        HandleModifiedItemClick = function(link) STUB.linked = link end
        QuestLogPushQuest = function(i) STUB.pushed = i end
        GameTooltip.SetItemByID = function(self, id) STUB.tip.item = id end
    ''')
    ns.Set("globeQuestLog", False)
    stub.cursor[1], stub.cursor[2] = 280, 280
    go(*spot(56.25, 50.4), 1400)
    qs, areas = quest_areas()
    far = [a for a in areas if (a["quest"], a["spots"]) == (9101, 2)][0]
    stub.cursor[1], stub.cursor[2] = far["mid"][0], far["mid"][1] + ns.GlobeState().lift
    frames(3)
    assert list(stub.tip.lines.values())[-1] == "Click: open the quest's page", "pointing at an area does not say a click opens it"
    look_was = (ns.GlobeState().look.lat, ns.GlobeState().look.lon, ns.GlobeState().look.r)
    click()
    ql = ns.QuestLogState()
    assert ns.Get("globeQuestLog") and ql.shown and ql.open and ql.detail == 9101 and ql.picked == 9101, "a click on an area did not open its quest"
    look = ns.GlobeState().look
    assert abs(look.r - look_was[2]) < 1 and Ch.Get(Ch) is None, "a click on an area fitted the zone, or routed to the quest"
    assert {a["quest"]: a["picked"] for a in quest_areas()[1]}.get(9101) is True, "the quest opened is not picked out on the globe"
    ql = ns.QuestLogState()
    assert ql.title == "Raptor Thieves" and "Suggested Players: [3]" in ql.kinds, (ql.title, ql.kinds)
    texts = list(ql.texts.values())
    assert texts == ["Quest Objectives", "Slay the Sunscale raptors.", "- " + LASH, SCREECH, "Close by, worth doing with it: Not In QuestieDB",
                     "Description", "The raptors have taken our supplies.", "Rewards", "You will be able to choose one of these rewards:",
                     "You will also receive:", "12345c", "Experience: 1,450"], texts
    # (the overview: the zone's own map round the quest's areas, each shaded and outlined, with the spots in them; the
    # stand-in has no picture of the Barrens' map, so the continent's is shown, as for a zone the game has none of)
    ov = ql.overview
    counts = dict(ov.counts.items())
    print("      overview:", ov.zone, counts)
    assert ov.zone == "Kalimdor" and not ov.none, ("the overview has not the continent's map in place of the zone's", ov.zone)
    areas_now = [a for a in quest_areas()[1] if a["quest"] == 9101]
    assert counts["tiles"] >= 1 and counts["dots"] == sum(a["spots"] for a in areas_now), counts
    assert counts["fills"] > 0 and counts["lines"] >= 3 * len(areas_now), counts
    box = ov.box
    assert box.bw >= 500 and abs(box.bw / box.bh - ov.frame.width / ov.frame.height) < 0.01, "the overview's box is not to its shape"
    # (the portrait: the creature still to be slain, turning in its ring)
    pt = ql.portrait
    assert pt.shown and pt.name == "Sunscale Lashtail" and pt.target.npc == 201 and pt.model.shown, ("no portrait of what to slay", pt.name)
    prizes = list(ql.prizes.values())
    assert [(z.name, z.count) for z in prizes] == [("Raptor Hide Belt", ""), ("Raptor Hide Harness", ""), ("Healing Potion", "5")], [
        (z.name, z.count) for z in prizes]
    assert prizes[0].prize.usable and not prizes[1].prize.usable, "a reward you cannot use is not shown so"
    assert lua.eval("STUB.selected") == 0, "the quest selected in the game's own log was not given back"
    # (a reward pointed at says what it is; Shift-click links it)
    prizes[2].frame.scripts["OnEnter"](prizes[2].frame)
    assert stub.tip.item == 929, "a reward pointed at does not show the item"
    prizes[2].frame.scripts["OnLeave"](prizes[2].frame)
    prizes[2].frame.scripts["OnClick"](prizes[2].frame)
    assert stub.linked is None, "a plain click on a reward linked it"
    stub.shift = True
    prizes[2].frame.scripts["OnClick"](prizes[2].frame)
    stub.shift = False
    assert stub.linked == "|Hitem:929|h[Item 929]|h", "a Shift-click on a reward did not link it"
    b = ql.buttons
    # (the two buttons, and the rest as words under them, Share only in a group; each says what it does)
    assert lua.eval("function(a, b) return rawequal(a.anchor, b) end")(b.show, b.route) and b.abandon.text.text == "Abandon" and not b.share.shown
    for key, title in (("route", "Route To Quest"), ("show", "Show On Globe"), ("mine", "Add To My Route"), ("track", "Untrack Quest"),
                       ("share", "Share Quest"), ("abandon", "Abandon Quest")):
        but = b[key]
        but.scripts["OnEnter"](but)
        assert stub.tip.title == title and len(stub.tip.lines) == 1, (key, stub.tip.title)
        but.scripts["OnLeave"](but)
    # (the buttons, as the game's quest log has them, and the globe's)
    assert b.route.shown and b.route.text == "Route To Quest" and b.route.enabled and b.mine.enabled and b.abandon.enabled
    b.route.scripts["OnClick"](b.route)
    frames(5)
    assert Ch.Get(Ch) and Ch.Get(Ch).id == 9101 and ns.QuestLogState().buttons.route.text == "Stop Routing", "Route To Quest did not route to it"
    b.route.scripts["OnClick"](b.route)
    assert Ch.Get(Ch) is None, "Stop Routing did not go back"
    b.mine.scripts["OnClick"](b.mine)
    stops = list(R.Entries(R).values())
    assert len(stops) == 1 and stops[0].id == 9101 and not b.mine.enabled, "Add To My Route did not add it"
    R.Clear(R)
    assert b.track.text.text == "Untrack"
    b.track.scripts["OnClick"](b.track)
    assert 9101 not in list(stub.watched.values()) and b.track.text.text == "Track", "Untrack did not untrack it"
    b.track.scripts["OnClick"](b.track)
    assert 9101 in list(stub.watched.values()) and b.track.text.text == "Untrack", "Track did not track it"
    lua.execute("STUB.group = { party1 = { name = 'Kargal', x = -1765, y = -2443, map = 1 } }")
    stub.Fire("GROUP_ROSTER_UPDATE")
    stub.Fire("QUEST_LOG_UPDATE")
    frames(3)
    assert b.share.shown and b.share.enabled, "Share Quest not offered in a group"
    b.share.scripts["OnClick"](b.share)
    assert lua.eval("STUB.pushed") == 1, "Share did not share it"
    lua.execute("STUB.group = {}")
    # (Show On Globe shuts the book and turns the globe to where the quest is done)
    b.show.scripts["OnClick"](b.show)
    frames(90)
    place = lua.eval("function() return { PatchwerkForever.Guides.QuestPlace(9101) } end")()
    x, y, _z = ns.GlobeWhere(place[1], place[2], place[3])
    assert abs(x) < 300 and abs(y) < 200, ("Show On Globe did not turn the globe to where the quest is done", x, y)
    _qs, areas = quest_areas()
    assert all(abs(px) < 600 and abs(py) < 380 for a in areas if a["quest"] == 9101 for px, py in a["pts"]), "not all of its areas are in the picture"
    assert not ns.QuestLogState().shown and not ns.Get("globeQuestLog"), "Show On Globe did not shut the book"
    # (a click on the overview does the same, to the middle of what it shows)
    assert ns.QuestDetails(9101)
    frames(70)
    ql = ns.QuestLogState()
    ov = ql.overview
    ov.frame.scripts["OnEnter"](ov.frame)
    assert stub.tip.title == "Kalimdor" and "show it on the globe" in list(stub.tip.lines.values())[-1], "pointing at the overview says nothing"
    ov.frame.scripts["OnLeave"](ov.frame)
    box = ov.box
    middle = (-(box.Y0 + box.bh / 2), -(box.X0 + box.bw / 2))
    ov.frame.scripts["OnClick"](ov.frame)
    frames(90)
    x, y, _z = ns.GlobeWhere(ov.region.map, middle[0], middle[1])
    assert abs(x) < 1 and abs(y) < 1 and not ns.QuestLogState().shown, ("a click on the overview did not show it on the globe", x, y)
    assert ns.QuestDetails(9101)
    frames(70)
    ql = ns.QuestLogState()
    # (Abandon asks first, naming what the quest takes back; No keeps it, Yes abandons it and the page is left empty)
    b.abandon.scripts["OnClick"](b.abandon)
    ql = ns.QuestLogState()
    assert ql.asking and ql.ask.startswith('Abandon "Raptor Thieves"? The following items will be destroyed: Item 5001'), ql.ask
    assert b.yes.shown and b.no.shown and not b.abandon.shown and not b.route.shown and lua.eval("STUB.abandoned") is None
    b.no.scripts["OnClick"](b.no)
    ql = ns.QuestLogState()
    assert not ql.asking and ql.ask is None and b.abandon.shown and not b.yes.shown and ql.detail == 9101, "No did not keep the quest"
    b.abandon.scripts["OnClick"](b.abandon)
    b.yes.scripts["OnClick"](b.yes)
    ql = ns.QuestLogState()
    assert lua.eval("STUB.abandoned") == 9101 and lua.eval("STUB.selected") == 0, "Yes did not abandon the quest"
    assert ql.detail is None and ql.empty and ql.picked is None and not b.yes.shown, "after Abandon the page is not left empty"
    # (by key: Fit with an area at the middle of the picture opens it)
    ns.Set("globeQuestLog", False)
    go(far["world"][0], far["world"][1], 1400)
    assert not ns.QuestLogState().shown and not ns.GlobeCovered()
    assert ns.QuestAreaPress("LeftButton", 0, 0, True) and ns.QuestLogState().detail == 9101, "Fit by key on an area did not open it"
    ns.Set("globeQuestLog", False)
    frames(40)
    assert not ns.QuestAreaPress("RightButton", 0, 0, True), "a right-click on an area was taken"
    # (under the open book the globe names nothing pointed at)
    ns.Set("globeQuestLog", True)
    frames(70)
    stub.cursor[1], stub.cursor[2] = far["mid"][0], far["mid"][1] + ns.GlobeState().lift
    lua.execute("GameTooltip:Hide()")
    frames(5)
    assert not stub.tip.shown, ("under the book the globe still names what is pointed at", stub.tip.title)
    ns.Set("globeQuestLog", False)
    frames(40)
    # (a quest's mark on an area takes the click: it routes to the quest)
    go(*spot(50.5, 50), 1400)
    badge = named([m for m in marks("quests") if m.name], "Raptor Thieves")
    stub.cursor[1], stub.cursor[2] = badge.x, badge.y + ns.GlobeState().lift
    frames(3)
    click()
    assert Ch.Get(Ch) and Ch.Get(Ch).id == 9101 and ns.QuestLogState().detail is None, "the click on a mark on an area was not the mark's"
    Ch.Clear(Ch)
    stub.cursor[1], stub.cursor[2] = cursor_was
    ns.Set("globeQuestLog", False)
    frames(3)
    # (Show Quests and Show Quest Areas, switched off before, are switched on once; afterwards they stay as set)
    lua.execute("""
        local db = PatchwerkForever_Thread_GlobeDB
        db.questAreasOn, db.settings.globeQuests, db.settings.globeQuestAreas = nil, false, false
    """)
    stub.Fire("ADDON_LOADED", "PatchwerkForever_Thread_Globe")
    assert ns.Get("globeQuests") is True and ns.Get("globeQuestAreas") is True, "Show Quests and Show Quest Areas were not switched on"
    ns.Set("globeQuestAreas", False)
    stub.Fire("ADDON_LOADED", "PatchwerkForever_Thread_Globe")
    assert ns.Get("globeQuestAreas") is False, "Show Quest Areas was switched on again"
    ns.Set("globeQuestAreas", True)
    lua.execute("GetItemInfo, HandleModifiedItemClick, QuestLogPushQuest = nil, nil, nil")

    # (without QuestieDB there are no areas: the game gives no addon their shape)
    lua.eval("function(ns) ns.Base.QuestDB:SetEnabled(false) end")(ns)
    qs, areas = quest_areas()
    assert not areas and not area_pictures() and not ns.QuestHasArea(9101), "areas without QuestieDB"
    lua.execute("STUB.quests, STUB.questOrder, STUB.watched = {}, {}, {}")
    stub.Fire("QUEST_LOG_UPDATE")
    frames(3)
    assert chat() == "", "something was said"

    step("Minimap Pictures: no parchment, the ground at every zoom")
    ns.Set("globeStyle", "minimap")
    for _ in range(40):
        view.scripts["OnMouseWheel"](view, -1)
    frames(80)
    look, drawn, labels = state()
    assert not [d for d in drawn if d["layer"] in ("art", "ours", "detail", "decor")], "the parchment stayed"
    assert len(drawn) > 200, ("zoomed right out, the world is gone", len(drawn))
    within_globe(look, drawn)
    assert chat() == "", "something was said"
    step("dungeon and building maps: opened where you are in one, round you and following you, dragged and zoomed, floors taken off; from the globe")
    def reopen():
        if window.shown:
            ns.Toggle()
            frames(120)
        assert not window.shown
        ns.Toggle()
        frames(60)
        assert window.shown

    flat = ns.FlatState
    assert flat() is None
    assert ns.InsideNamed("The Deadmines") == 36 and ns.InsideNamed("The Stockade") == 34
    assert ns.InsideNamed("Zul'Farrak") == 209 and ns.InsideNamed("Nowhere At All") is None
    # (inside a dungeon, where the game says which it is but not where you are in it)
    lua.execute("STUB.instance, STUB.instanceId, STUB.noPlace, STUB.bestMap = true, 409, true, nil")
    reopen()
    st = flat()
    assert st and st.ui == "inside:409" and st.name == "Molten Core" and st.auto and st.map is None, "the dungeon's map did not open"
    ins = st.inside
    assert ins.id == 409 and ins.rooms >= 40 and ins.ground == 0, (ins.rooms, ins.ground)
    assert st.w == 600 and st.h == 600 and st.back and not st.me and ns.ChartState().scroll.name.text == "Molten Core"
    assert not state()[1], "the globe is still drawn under the dungeon's map"
    def whole():
        """All that the dungeon's map opens on is in the picture."""
        d = ns.FlatNow()
        f = d.inside.fit
        return (abs(d.cn - f[1]) + f[4]) * d.k <= d.h / 2 + 1 and (abs(d.cw - f[2]) + f[5]) * d.k <= d.w / 2 + 1
    # (it opens on the whole dungeon, says in words that the game gives no place, and keeps that it gave none)
    NO_PLACE = "The game does not give your position in this instance."
    kept = lambda: lua.eval("PatchwerkForever_Thread_GlobeDB.instancePlace")
    assert ins.note == NO_PLACE and not ins.follow and whole(), (ins.note, ins.north, ins.west)
    assert kept().map == 409 and kept().given is False and kept().north is None, "what the game gave in the dungeon was not kept"
    # (its look follows Map Style: the minimap's colours on a dark ground, or brown ink on paper)
    assert ns.Get("globeStyle") == "minimap" and not ins.ink and not ins.paper and ins.inked == 0
    ns.Set("globeStyle", "parchment")
    frames(3)
    inked = flat().inside
    assert inked.ink and inked.paper and inked.inked == inked.rooms == ins.rooms, ("on parchment the dungeon's map is not in ink", inked.inked, inked.rooms)
    assert inked.note == NO_PLACE
    ns.Set("globeStyle", "minimap")
    frames(3)
    assert flat().inside.inked == 0 and not flat().inside.paper, "back to Minimap Pictures, the ink stayed"
    # (the wheel zooms on what is under the pointer)
    stub.cursor[1], stub.cursor[2] = 100, 50
    under = (ins.north + 50 / ins.k, ins.west - 100 / ins.k)
    view.scripts["OnMouseWheel"](view, 1)
    frames(40)
    zoomed = flat().inside
    assert abs(zoomed.k / ins.k - 1.25) < 1e-9, "the wheel did not zoom the dungeon's map"
    assert abs(zoomed.north + 50 / zoomed.k - under[0]) < 1e-6 and abs(zoomed.west - 100 / zoomed.k - under[1]) < 1e-6, \
        "the place under the pointer moved as the map was zoomed"
    # (a drag takes the map with it, and is no click)
    view.scripts["OnMouseDown"](view, "LeftButton")
    stub.cursor[1], stub.cursor[2] = 160, 20
    frames(2)
    view.scripts["OnMouseUp"](view, "LeftButton")
    frames(2)
    dragged = flat().inside
    assert abs(dragged.west - zoomed.west - 60 / zoomed.k) < 1e-6 and abs(dragged.north - zoomed.north - 30 / zoomed.k) < 1e-6, \
        "the map did not go with the pointer"
    # (floors: all alike at first; one picked is drawn over the others, which are faint)
    if dragged.floors >= 2:
        assert dragged.floor is None and dragged.faint == 0 and ns.FloorsState().many == dragged.floors
        ns.InsideFloor(-1)
        frames(2)
        fewer = flat().inside
        assert fewer.floor == dragged.floors and fewer.rooms == dragged.rooms and fewer.faint > 0
        ns.InsideFloor(1)
        frames(2)
        assert flat().inside.floor is None and flat().inside.faint == 0
    else:
        assert ns.FloorsState() is None
    # (where the game does say where you are, you are drawn there)
    lua.execute("STUB.noPlace = false")
    stub.player.map, stub.player.x, stub.player.y = 409, dragged.north + 20, dragged.west - 30
    frames(8)
    st = flat()
    assert st.me and abs(st.me[1] - 30 * dragged.k) < 0.01 and abs(st.me[2] - 20 * dragged.k) < 0.01, "you are not where you stand in the dungeon"
    assert st.inside.note is None, "the game says where you are, and the words stayed"
    assert kept().map == 409 and kept().given is True and kept().north == round(dragged.north + 20), "the place the game gave was not kept"
    # (the map was moved by hand before the game said where you are: it stays where it was put)
    assert not st.inside.follow and abs(st.inside.north - dragged.north) < 1e-6
    # (zoomed out past all there is, it is left)
    stub.cursor[1], stub.cursor[2] = 0, 0
    for _ in range(40):
        if flat() is None:
            break
        view.scripts["OnMouseWheel"](view, -1)
        frames(2)
    assert flat() is None, "zooming out did not leave the dungeon's map"
    # (opened where the game says where you are: a large dungeon's map opens round you, with you in its middle)
    was = (stub.player.map, stub.player.x, stub.player.y)
    stub.player.x, stub.player.y = 971.0, -826.0
    reopen()
    st = flat()
    ins = st.inside
    assert st.ui == "inside:409" and st.auto and ins.follow, "the dungeon's map did not open on you"
    assert abs(ins.north - 971) < 1e-6 and abs(ins.west - -826) < 1e-6 and abs(ins.k - 600 * 0.9 / 420) < 1e-6, (ins.north, ins.west, ins.k)
    assert st.me and abs(st.me[1]) < 0.01 and abs(st.me[2]) < 0.01 and ins.note is None and kept().on is True
    # (it follows you as you walk, and a zoom does not stop that)
    stub.player.x, stub.player.y = 1001.0, -846.0
    frames(8)
    ins = flat().inside
    assert abs(ins.north - 1001) < 1e-6 and abs(ins.west - -846) < 1e-6 and abs(flat().me[1]) < 0.01, "the map did not follow you"
    stub.cursor[1], stub.cursor[2] = 120, -80
    view.scripts["OnMouseWheel"](view, 1)
    frames(8)
    ins = flat().inside
    assert ins.follow and abs(ins.north - 1001) < 1e-6 and abs(ins.west - -846) < 1e-6, "zoomed, the map left you"
    # (dragged, it stays where it is put while you walk on)
    stub.cursor[1], stub.cursor[2] = 0, 0
    view.scripts["OnMouseDown"](view, "LeftButton")
    stub.cursor[1], stub.cursor[2] = 40, 0
    frames(2)
    view.scripts["OnMouseUp"](view, "LeftButton")
    frames(2)
    put = flat().inside
    assert not put.follow and abs(put.west - (-846 + 40 / put.k)) < 1e-6
    stub.player.x = 1021.0
    frames(8)
    assert abs(flat().inside.north - put.north) < 1e-6 and abs(flat().me[2] - (1021 - put.north) * put.k) < 0.01, "dragged, the map still followed you"
    # (Where I Am takes it back to you)
    ns.CenterOnMe()
    frames(8)
    ins = flat().inside
    assert ins.follow and abs(ins.north - 1021) < 1e-6 and abs(ins.west - -846) < 1e-6 and abs(ins.k - put.k) < 1e-9, "Where I Am did not go back to you"
    # (the game stops saying where you are: the words, and Where I Am goes to the way in, and then to the whole)
    lua.execute("STUB.noPlace = true")
    frames(8)
    assert flat().inside.note == NO_PLACE and not flat().me
    ns.CenterOnMe()
    frames(60)
    ins = flat().inside
    assert not ins.follow and abs(ins.north - 1091.9) < 90 and abs(ins.west - -467) < 90, "with no place, Where I Am did not go to the way in"
    assert "This is the way in." in chat()
    ns.CenterOnMe()
    frames(60)
    assert whole() and not flat().inside.follow
    lua.execute("STUB.noPlace = false")
    # (a small dungeon is opened whole and lies still while you walk; zoomed in on, it follows you)
    lua.execute("STUB.instanceId = 34")
    stub.player.map, stub.player.x, stub.player.y = 34, 85.0, -5.0
    reopen()
    st = flat()
    ins = st.inside
    assert st.ui == "inside:34" and ins.follow and whole() and st.me, "the Stockade did not open whole"
    stub.player.x = 95.0
    frames(8)
    assert abs(flat().inside.north - ins.north) < 1e-6 and flat().me, "whole in the picture, the map moved with you"
    stub.cursor[1], stub.cursor[2] = 0, 0
    view.scripts["OnMouseWheel"](view, 1)
    frames(60)
    assert abs(flat().inside.north - 95) < 1e-6 and abs(flat().inside.west - -5) < 1e-6, "zoomed in on, the map did not follow you"
    # (a place the game gives that is nowhere near the dungeon's rooms: the map opens on its middle, and that is kept)
    stub.player.x, stub.player.y = 9000.0, 9000.0
    reopen()
    ins = flat().inside
    assert not ins.follow and abs(ins.north - 65) * ins.k < 100 and not flat().me and ins.note is None, (ins.follow, ins.north, flat().me, ins.note)
    assert kept().map == 34 and kept().given is True and kept().on is False, "a place off the map was not kept as one"
    click("RightButton")
    assert flat() is None
    lua.execute("STUB.instanceId = 409")
    stub.player.map, stub.player.x, stub.player.y = was
    # (one opened by its number, as Go To and a click on its entrance do: with its own ground; a right-click leaves it)
    assert ns.InsideOpen(209)
    frames(3)
    st = flat()
    assert st.ui == "inside:209" and st.name == "Zul'Farrak" and not st.auto and st.inside.ground >= 2, "no ground under Zul'Farrak"
    used = st.inside.rooms + st.inside.spare
    click("RightButton")
    assert flat() is None
    assert ns.InsideOpen(409)
    frames(3)
    assert flat().inside.rooms + flat().inside.spare <= max(used, flat().inside.rooms), "the pictures were not used again"
    click("RightButton")
    # (inside a building out in the world: its rooms over the ground, with you in it)
    lua.execute("STUB.instance, STUB.instanceId, STUB.indoors, STUB.minimapZone = false, nil, true, \"Lion's Pride Inn\"")
    stub.player.map, stub.player.x, stub.player.y = 0, -9465.0, 24.0
    reopen()
    st = flat()
    assert st and st.ui.startswith("inside:0:") and st.name == "Lion's Pride Inn" and st.auto and st.map == 0, "the inn's map did not open"
    assert st.inside.rooms >= 3 and st.inside.ground >= 1 and st.me, (st.inside.rooms, st.inside.ground, st.me)
    assert abs(st.me[1] - (st.inside.west - 24.0) * st.inside.k) < 0.01 and abs(st.me[2] - (-9465.0 - st.inside.north) * st.inside.k) < 0.01
    # (it is a place on the globe: the point at its middle is the world's there)
    got = ns.Marks.Place(ns.G.Under(0, 0))
    assert got[0] == 0 and abs(got[1] - st.inside.north) < 1 and abs(got[2] - st.inside.west) < 1, got
    # (walking out of the door it is the ground's map, with you still)
    lua.execute("STUB.indoors = false")
    stub.Fire("MINIMAP_UPDATE_ZOOM")
    frames(60)
    assert flat().ui == "ground:0" and flat().inside.follow, "out of the door, the inn's map stayed up"
    click("RightButton")
    frames(60)
    assert flat() is None
    # (switched off, it does not open by itself)
    lua.execute("STUB.indoors = true")
    ns.Set("globeInside", False)
    reopen()
    assert flat() is None, "switched off, the inn's map opened by itself"
    ns.Set("globeInside", True)
    # (from the globe: as close as it goes, the wheel once more over the inn opens its rooms)
    lua.execute("STUB.indoors = false")
    ns.CenterOnMe()
    frames(150)
    stub.cursor[1], stub.cursor[2] = 0, ns.GlobeState().lift
    for _ in range(60):
        if flat():
            break
        view.scripts["OnMouseWheel"](view, 1)
        frames(40)
        stub.cursor[1], stub.cursor[2] = 0, ns.GlobeState().lift
    st = flat()
    assert st and st.ui.startswith("inside:0:") and not st.auto and st.inside.rooms >= 3, "zooming in on the inn did not open its rooms"
    # (the keys move and zoom it; held out, they leave it, with the globe at the same place)
    west = st.inside.west
    ns.GlobeKey("left", True)
    frames(10)
    ns.GlobeKey("left", False)
    assert flat().inside.west > west, "the keys did not move the map"
    ns.GlobeKey("out", True)
    frames(400)
    ns.GlobeKey("out", False)
    assert flat() is None, "zooming out by key did not leave the inn's map"
    frames(120)
    got = ns.Marks.Place(ns.G.Under(0, 0))
    assert got[0] == 0 and abs(got[1] - -9465) < 200 and abs(got[2] - 24) < 200, ("the globe is not at the inn", list(got))
    assert chat() == "", "something was said"

    step("day and night as the game has it, the sun by its dawn and dusk; the weather where you are")
    weather = ns.WeatherState
    hour_was = lua.eval("STUB.hour")
    lua.execute("STUB.hour = 12")

    def over(m, wx, wy):               # (the weather's mark is over that place of the Eastern Kingdoms)
        x, y, _z = ns.GlobeWhere(0, wx, wy)
        assert abs(m.x - x) < 2 and abs(m.y - y - 30) < 2, ("the weather's mark is not over your place", m.x - x, m.y - y)

    # (a game client that says neither: day by the clock, the sun by the clock, no weather, nothing over you)
    assert weather().said is False and weather().words is None and not marks("weather")
    assert weather().day is True and abs(weather().sun - 12) < 1e-6 and weather().dawn is None
    for _ in range(40):
        view.scripts["OnMouseWheel"](view, -1)
    frames(90)
    dial = [f for f in stub.frames.values() if f.hand and f.face]
    assert len(dial) == 1 and dial[0].shown, "no hour circle"
    tip_of = lambda: (dial[0].scripts["OnEnter"](dial[0]), (stub.tip.title, list(stub.tip.lines.values())))[1]
    assert tip_of() == ("Game Time: 12:00", ["Day"]), tip_of()
    lua.execute("STUB.hour = 21")
    assert tip_of() == ("Game Time: 21:00", ["Night"]), tip_of()
    # (the game's own word, whatever the clock: night at noon; and the weather named, clear too)
    lua.execute("STUB.hour = 12; STUB.day = false; STUB.weather = { type = 0, intensity = 0 }")
    assert weather().day is False and weather().words == "Clear" and not marks("weather")
    assert tip_of() == ("Game Time: 12:00", ["Night", "Weather here: Clear"]), tip_of()
    # (a turn of the day told as you come into the world is not one seen; later ones are kept, by the clock)
    lua.execute("STUB.day = true")
    stub.Fire("PLAYER_ENTERING_WORLD", False, False)
    lua.execute("STUB.hour = 9; STUB.day = false")
    stub.Fire("DIEL_CYCLE_CHANGED", False)
    assert ns.Kept().sun is None, "a turn of the day was kept as you came in"
    frames(240, 0.05)
    lua.execute("STUB.hour = 5; STUB.day = true")
    stub.Fire("DIEL_CYCLE_CHANGED", True)
    assert weather().dawn is None and abs(weather().sun - 5) < 1e-6, "the sun went by a dawn alone"
    lua.execute("STUB.hour = 21; STUB.day = false")
    stub.Fire("DIEL_CYCLE_CHANGED", False)
    assert weather().dawn == 5 and weather().long == 16, (weather().dawn, weather().long)
    assert abs(weather().sun - 18) < 1e-6, weather().sun
    # (the sun at its highest half way through the game's day, and the night's middle half way through its night)
    lua.execute("STUB.hour = 13")
    assert abs(weather().sun - 12) < 1e-6, weather().sun
    lua.execute("STUB.hour = 1")
    assert abs(weather().sun % 24) < 1e-6, weather().sun
    was = ns.Get("globeNight"), ns.Get("globeFxLight")
    ns.Set("globeNight", False)
    ns.Set("globeNight", True)
    ns.Set("globeFxLight", True)
    frames(90)
    mid = ns.SkyState().middle
    assert abs(mid[2]) < 0.01 and mid[1] > 0.9, ("half way through the game's night, the night is not over the Great Sea", list(mid.values()))
    assert ns.EffectsState().light > 0.6, "the candle is not at its darkest half way through the game's night"
    ns.Set("globeNight", was[0])
    ns.Set("globeFxLight", was[1])
    # (a day learned wrong, far too short, is not gone by)
    ns.Kept().sun.dusk = 7
    assert weather().dawn is None and abs(weather().sun - 1) < 1e-6
    ns.Kept().sun = None
    lua.execute("STUB.hour = 12; STUB.day = true")
    # (rain where you are: its mark over your place, named by how hard it rains; it goes where you go)
    lua.execute("STUB.weather = { type = 1, intensity = 0.3 }")
    stub.Fire("WEATHER_CHANGED")
    ms = marks("weather")
    assert len(ms) == 1 and ms[0].name == "Light Rain" and ms[0].icon.endswith("Fx\weather"), [m.name for m in ms]
    over(ms[0], stub.player.x, stub.player.y)
    assert list(ms[0].mark.coords.values()) == [0, 0.25, 0, 1], list(ms[0].mark.coords.values())
    assert tip_of()[1] == ["Day", "Weather here: Light Rain"], tip_of()
    stub.player.x, stub.player.y = -11500.0, -1500.0
    stub.time += 2                    # (the marks are listed again a second after the last time)
    frames(80)
    over(named(marks("weather"), "Light Rain"), -11500.0, -1500.0)
    stub.player.x, stub.player.y = -9465.0, 24.0
    frames(80)
    ns.Kept().weather = None          # (the zone walked to: the weather last seen there is the next step's)
    for kind, much, words, cell in ((1, 0.5, "Rain", 0), (1, 0.9, "Heavy Rain", 0), (2, 0.2, "Light Snow", 1),
                                    (3, 0.9, "Sandstorm", 2), (4, 0.2, "Unusual Weather", 3)):
        lua.execute("STUB.weather = { type = %d, intensity = %s }" % (kind, much))
        stub.Fire("WEATHER_CHANGED")
        ms = marks("weather")
        assert len(ms) == 1 and ms[0].name == words, (words, [m.name for m in ms])
        assert abs(list(ms[0].mark.coords.values())[0] - cell / 4) < 1e-9, (words, list(ms[0].mark.coords.values()))
    # (a kind with no name here is unusual weather; turned off, or where the globe does not know your place: nothing)
    lua.execute("STUB.weather = { type = 9, intensity = 1 }")
    stub.Fire("WEATHER_CHANGED")
    assert marks("weather")[0].name == "Unusual Weather" and weather().words == "Unusual Weather"
    lua.execute("STUB.weather = { type = 2, intensity = 0.5 }")
    stub.Fire("WEATHER_CHANGED")
    assert marks("weather")
    ns.Set("globeWeather", False)
    assert not marks("weather"), "turned off, the weather's mark stayed"
    ns.Set("globeWeather", True)
    assert marks("weather")
    stub.player.map = 5555
    frames(100)                                     # (your place is looked at about once a second)
    assert [m.name for m in marks("weather")] == ["Elwynn Forest: Snow"], "weather marked over you where the globe does not know your place"
    stub.player.map = 0
    frames(80)

    step("the weather last seen in each zone: kept, told to your group and guild, taken from them; Forever Weather Forecast's reports")
    indoors_was = lua.eval("STUB.indoors")
    lua.execute("STUB.indoors = false")
    ns.Kept().weather = None
    told = lambda: list(stub.told.values())
    seen = lambda zone: ns.Kept().weather[zone]
    names = lambda: sorted(m.name for m in marks("weather"))
    storms = ns.StormsState             # (the weather moving over its zones: Storms.lua)
    lines = lambda name: tip_says(named(marks("weather"), name).mark)

    def sky(kind, much, wait=11):      # (the weather where you are changes, so long after the last time)
        stub.time += wait
        lua.execute("STUB.weather = { type = %d, intensity = %s }" % (kind, much))
        stub.Fire("WEATHER_CHANGED")

    # (rain in Elwynn Forest: kept for the zone, and told to the guild; not again while it stays as it is,
    # nor twice in a few seconds; again when it rains much harder, and now and then while it lasts)
    n = len(told())
    sky(1, 0.3, 400)
    assert told()[n:] == ["GUILD W:12:1:30"], told()[n:]
    assert weather().here == 12 and seen(12).kind == 1 and seen(12).by is None and names() == ["Light Rain"]
    sky(1, 0.3, 0)
    sky(1, 0.35, 20)
    assert len(told()) == n + 1, told()[n:]
    sky(1, 0.5, 5)
    assert told()[n + 1:] == ["GUILD W:12:1:50"], told()[n:]
    sky(1, 0.9, 5)
    assert len(told()) == n + 2, "told twice in a few seconds"
    sky(1, 0.9, 6)
    assert told()[n + 2:] == ["GUILD W:12:1:90"], told()[n:]
    # (a storm is over the zone, and rain this hard has lightning in it, now and then)
    flashed = 0
    for _ in range(640):
        frames(1)
        flashed += 1 if storms().flashes else 0
    st = storms()
    assert list(st.list.keys()) == [12] and st.list[12].kind == 1 and st.list[12].on and st.storms == 1, list(st.list.keys())
    assert 0 < flashed < 200, ("lightning in heavy rain", flashed)
    sky(1, 0.9, 200)
    assert len(told()) == n + 3
    sky(1, 0.9, 101)
    assert told()[n + 3:] == ["GUILD W:12:1:90"], told()[n:]
    # (in a party it is told there too; in a raid with no guild, to the raid alone)
    lua.execute("STUB.group = { party1 = { name = 'Ally', class = 'MAGE', className = 'Mage', x = -9400, y = 30, map = 0 } }")
    sky(2, 0.8)
    assert told()[n + 4:] == ["PARTY W:12:2:80", "GUILD W:12:2:80"], told()[n:]
    lua.execute("STUB.raid, STUB.inGuild = true, false")
    sky(2, 0.4)
    assert told()[n + 6:] == ["RAID W:12:2:40"], told()[n:]
    lua.execute("STUB.group, STUB.raid, STUB.inGuild = {}, false, true")
    sky(2, 0.8)
    assert told()[n + 7:] == ["GUILD W:12:2:80"], told()[n:]
    # (you walk to another zone: the snow goes with you, and Elwynn Forest keeps what was seen there, under its name)
    stub.player.x, stub.player.y = -11500.0, -1500.0
    stub.time += 2
    frames(80)
    far = weather().here
    assert far not in (None, 12) and seen(far).kind == 2 and len(told()) == n + 8, (far, told()[n:])
    assert names() == ["Elwynn Forest: Heavy Snow", "Heavy Snow"], names()
    zone = named(marks("weather"), "Elwynn Forest: Heavy Snow")
    assert tip_says(zone.mark) == ["Seen just now."] and zone.mark.alpha > 0.99 and zone.mark.zone == 12
    assert zone.mark.keep and list(zone.mark.coords.values())[0] == 0.25
    # (and each zone has its storm: a shadow and two heaps of cloud, and snow coming down; no lightning in snow)
    frames(80)
    st = storms()
    assert sorted(st.list.keys()) == sorted([12, far]) and st.storms == 2, (list(st.list.keys()), st.storms)
    for one in st.list.values():
        assert one.kind == 2 and one.on and one.a == 1 and 6 <= one.R <= 190, (one.kind, one.on, one.a, one.R)
    assert st.bits >= 6 and st.flashes == 0 and st.pics == 3 * st.storms + st.bits, (st.bits, st.flashes, st.pics)
    was = st.clock
    frames(10)
    assert storms().clock > was + 0.1, "the storms do not move"
    # (Reduce Motion: the clouds stand and nothing falls)
    ns.Set("globeStill", True)
    frames(5)
    st = storms()
    assert st.storms == 2 and st.bits == 0 and st.pics == 6, (st.storms, st.bits, st.pics)
    was = st.clock
    frames(5)
    assert storms().clock == was, "the storms move with Reduce Motion on"
    ns.Set("globeStill", False)
    # (Animate The Weather off: the storms fade away and the marks stay; on again, they come back)
    ns.Set("globeWeatherMove", False)
    frames(120)
    st = storms()
    assert st.pics == 0 and not list(st.list.keys()), (st.pics, list(st.list.keys()))
    assert names() == ["Elwynn Forest: Heavy Snow", "Heavy Snow"], names()
    ns.Set("globeWeatherMove", True)
    frames(120)
    st = storms()
    assert st.storms == 2 and st.list[12].a == 1 and st.pics > 6, (st.storms, st.list[12].a, st.pics)
    stub.time += 11
    frames(80)
    assert told()[n + 8:] == ["GUILD W:%d:2:80" % far], told()[n:]
    # (fainter as it gets older, and forgotten after half an hour)
    stub.time += 600
    frames(80)
    zone = named(marks("weather"), "Elwynn Forest: Heavy Snow")
    assert tip_says(zone.mark) == ["Seen 10 min ago."] and 0.8 < zone.mark.alpha < 0.86, (tip_says(zone.mark), zone.mark.alpha)
    assert 0.8 < storms().list[12].dim < 0.86, "an older storm is not fainter"
    stub.time += 1300
    frames(80)
    assert names() == ["Heavy Snow"] and seen(12) is None, names()
    # (what a player of your guild or group tells: marked with their name; not for the zone you are in,
    # not your own come back, not by a whisper, and nothing that is not a zone's weather)
    tell = lambda text, channel="GUILD", who="Ally-Realm": stub.Fire("CHAT_MSG_ADDON", "PWFGlobe", text, channel, who)
    tell("W:40:1:90")
    assert names() == ["Heavy Snow", "Westfall: Heavy Rain"] and lines("Westfall: Heavy Rain") == ["Seen by Ally just now."]
    tell("W:%d:3:50" % far)
    assert seen(far).kind == 2 and seen(far).by is None
    tell("W:1:2:50", who="Walker-Realm")
    tell("W:1:2:50", channel="WHISPER")
    for text in ("W:99999:1:50", "W:1:7:50", "W:1:1:500", "W:1:x:50", "W:1:1", "W:", "W:1:1:50:9"):
        tell(text)
    assert seen(1) is None and names() == ["Heavy Snow", "Westfall: Heavy Rain"], names()
    # (told that it cleared: the mark goes)
    tell("W:40:0:0", channel="PARTY")
    assert seen(40).kind == 0 and names() == ["Heavy Snow"]
    # (Share The Weather off: nothing is taken and nothing told; what you see yourself is still kept)
    ns.Set("globeWeatherShare", False)
    tell("W:1:2:50")
    k = len(told())
    sky(1, 0.5, 400)
    assert seen(1) is None and len(told()) == k and seen(far).kind == 1 and names() == ["Rain"]
    ns.Set("globeWeatherShare", True)
    sky(1, 0.5, 0)
    assert told()[k:] == ["GUILD W:%d:1:50" % far], told()[k:]
    # (clear weather is told where it puts something right: here, what you told of; then no more)
    sky(0, 0)
    assert told()[k + 1:] == ["GUILD W:%d:0:0" % far] and seen(far).kind == 0 and not names(), told()[k:]
    frames(120)
    assert storms().pics == 0 and not list(storms().list.keys()), "a storm stayed over a zone that cleared"
    sky(0, 0, 400)
    assert len(told()) == k + 2
    # (and what another told of: Ally says it rains in Elwynn Forest; you walk there and see that it does not)
    tell("W:12:1:50")
    assert names() == ["Elwynn Forest: Rain"]
    stub.player.x, stub.player.y = -9465.0, 24.0
    stub.time += 11
    frames(80)
    assert told()[k + 2:] == ["GUILD W:12:0:0"] and seen(12).kind == 0 and seen(12).by is None and not names(), told()[k:]

    # (Forever Weather Forecast's users tell each other the weather: what one sees, what one answers when
    # asked, and what one passes on, with how old it is. Read here; a zone by the name of its map)
    now = lua.eval("GetServerTime()")
    their = lambda text, channel="CHANNEL": stub.Fire("CHAT_MSG_ADDON", "WTRF", text, channel, "Someone-Realm")
    k = len(told())
    their("WF1:1436:1:80:%d:0:0:PVE:abc:h1" % (now - 1200))
    assert names() == ["Westfall: Heavy Rain"], names()
    assert lines("Westfall: Heavy Rain") == ["Reported just now (Forever Weather Forecast).", "It began about 20 min ago."], lines("Westfall: Heavy Rain")
    assert seen(40).by is None, "the sender of another addon's report was kept"
    their("WF1:1436:2:-1:0:0:0:PVE:abc:h1", "GUILD")          # (how hard not known; when it began not said)
    assert lines("Westfall: Snow") == ["Reported just now (Forever Weather Forecast)."]
    their("WFR:st_1:1426:3:60:0:0:0:PVE:A:600:n1")
    assert lines("Dun Morogh: Sandstorm") == ["Reported 10 min ago (Forever Weather Forecast)."]
    their("WFR:st_1:1436:1:60:0:0:0:PVE:A:900:n1")             # (older than what is known: not taken)
    assert seen(40).kind == 2
    their("WF_PONG:1426:1:30:0:1.5.4:0:0:PVE:abc:h1", "WHISPER")
    assert names() == ["Dun Morogh: Light Rain", "Westfall: Snow"], names()
    # (not the zone you are in, a map the globe has no zone for, a kind it does not know, a report too old,
    # its other messages, and nonsense)
    for text in ("WF1:1429:1:80:0:0:0:PVE:a:h", "WF1:9999:1:80:0:0:0:PVE:a:h", "WF1:1436:5:80:0:0:0:PVE:a:h",
                 "WF1:1436:-1:80:0:0:0:PVE:a:h", "WFR:st_1:1436:1:60:0:0:0:PVE:A:1800:n1", "WFR:st_1:1436:1:60:0:0:0:PVE:A:-5:n1",
                 "WF_PING", "WFH:PVE|1436,5,1;", "WFE:1436:end:5:5:0:PVE:n1", "", "WF1", "WF1:1436", "WF1:x:y:z", "W:1:1:50"):
        their(text)
    assert seen(12).kind == 0 and seen(40).kind == 2 and seen(1).kind == 1 and names() == ["Dun Morogh: Light Rain", "Westfall: Snow"]
    # (a realm of another kind has weather of its own: its reports are left, where the game says the realm's kind)
    assert weather().rules is None
    lua.execute("Enum.GameRule = { PvPRuleset = 1, RPRuleset = 2, HardcoreRuleset = 3 }; "
                "C_GameRules = { IsGameRuleActive = function(rule) return rule == 1 end }")
    assert weather().rules == "PVP"
    their("WF1:1436:3:50:0:0:0:PVE:a:h")
    assert seen(40).kind == 2, "a report of another kind of realm was taken"
    their("WF1:1436:3:50:0:0:0:pvp:a:h")
    assert seen(40).kind == 3
    their("WF1:1436:1:50:0:0:0::a:h")                          # (an old version of it, that does not say)
    assert seen(40).kind == 1
    lua.execute("Enum.GameRule, C_GameRules = nil, nil")
    ns.Set("globeWeatherShare", False)
    their("WF1:1436:2:50:0:0:0:PVP:a:h")
    assert seen(40).kind == 1, "another addon's report was taken with Share The Weather off"
    ns.Set("globeWeatherShare", True)
    assert len(told()) == k, "something was sent in answer to another addon's messages"

    # (on a flight a zone's weather is not believed until you have been over it a few seconds)
    ns.Kept().weather = None
    lua.execute("STUB.player.taxi = true; STUB.weather = { type = 1, intensity = 0.5 }")
    stub.player.x, stub.player.y = -11500.0, -1500.0
    stub.time += 2
    frames(80)
    assert weather().here == far and seen(far) is None and not names(), names()
    stub.time += 5
    frames(80)
    assert names() == ["Rain"] and seen(far).kind == 1
    lua.execute("STUB.player.taxi = nil")
    # (under a roof the game says clear while it rains: the rain seen outside stays over you for a while,
    # and is neither kept as seen now nor told to have cleared)
    sky(1, 0.5)
    seen_at, k = seen(far).at, len(told())
    lua.execute("STUB.indoors = true")
    sky(0, 0, 60)
    assert names() == ["Rain"] and lines("Rain") == ["The weather outside: you are under a roof."], names()
    assert weather().words == "Rain" and seen(far).kind == 1 and seen(far).at == seen_at and len(told()) == k
    stub.time += 900                  # (a quarter of an hour on, it is not known any more: nothing over you)
    frames(80)
    assert not names() and weather().words == "Clear" and seen(far).kind == 1 and len(told()) == k, names()
    lua.execute("STUB.indoors = false")       # (out of the door: it has cleared, and that is told)
    sky(0, 0)
    assert seen(far).kind == 0 and told()[k:] == ["GUILD W:%d:0:0" % far], told()[k:]

    # (other game clients: the weather from another of the game's functions, as two numbers or as a table;
    # and where no function says it, what the event itself told, for the zone it was told in)
    lua.execute("STUB.realWeather = C_Weather; C_Weather = { GetWeatherInfo = function() return 2, 0.5 end }")
    assert weather().words == "Snow"
    lua.execute("C_Weather = nil; GetWeatherInfo = function() return { type = 3, intensity = 1 } end")
    assert weather().words == "Sandstorm"
    lua.execute("GetWeatherInfo = nil")
    ns.Kept().weather = None
    stub.time += 11
    stub.Fire("WEATHER_CHANGED")
    assert weather().said is False and weather().words is None and not names() and seen(far) is None
    stub.Fire("WEATHER_CHANGED", 1, 0.2)
    assert weather().said is True and names() == ["Light Rain"] and seen(far).kind == 1
    stub.player.x, stub.player.y = -9465.0, 24.0
    stub.Fire("ZONE_CHANGED_NEW_AREA")
    frames(80)
    assert weather().said is False and seen(12) is None, "what the event told in one zone was kept for the next"
    assert len(names()) == 1 and names()[0].endswith(": Light Rain"), names()
    lua.execute("C_Weather = STUB.realWeather")

    # (a zone just entered is looked at once more a moment later: the game is behind with its weather)
    ns.Kept().weather = None
    lua.execute("STUB.weather = { type = 0, intensity = 0 }; STUB.waiting = #STUB.afters")
    stub.Fire("ZONE_CHANGED_NEW_AREA")
    assert seen(12).kind == 0 and lua.eval("#STUB.afters - STUB.waiting") >= 2
    lua.execute('''
        STUB.weather = { type = 2, intensity = 0.5 }
        local list, from = STUB.afters, STUB.waiting
        STUB.afters = {}
        for i, fn in ipairs(list) do
            if i > from then fn() else STUB.afters[#STUB.afters + 1] = fn end
        end
    ''')
    assert seen(12).kind == 2, "the zone's weather was not looked at again"
    assert stub.refused == 0, "a message the game would not send was sent"
    ns.Kept().weather = None
    lua.execute("STUB.indoors = %s" % ("true" if indoors_was else "false"))
    lua.execute("STUB.weather = nil; STUB.day = nil; STUB.hour = %d" % hour_was)
    stub.Fire("WEATHER_CHANGED")
    assert not marks("weather")
    frames(120)
    assert storms().pics == 0, "a storm's pictures stayed"
    # (/globe storm: a storm to look at with no weather about, each kind; off takes it away)
    slash = lua.eval("SlashCmdList.PATCHWERKFOREVER_GLOBE")
    assert chat() == "", "something was said"
    slash("storm rain")
    frames(120)
    st = storms()
    one = list(st.list.values())
    assert len(one) == 1 and one[0].kind == 1 and one[0].much == 0.9 and one[0].a == 1 and st.storms == 1 and st.bits > 3, (len(one), st.storms)
    said_now = chat()
    assert "A test storm is over " in said_now and said_now.endswith(": Heavy Rain. /globe storm off takes it away."), said_now
    assert not marks("weather"), "a test storm left a mark"
    slash("storm snow light")
    frames(10)
    one = list(storms().list.values())
    assert len(one) == 1 and one[0].kind == 2 and one[0].much == 0.3, len(one)
    assert chat().endswith(": Light Snow. /globe storm off takes it away.")
    ns.Set("globeWeatherMove", False)   # (asked for, it shows with Animate The Weather off too)
    slash("storm sand")
    frames(10)
    assert list(storms().list.values())[0].kind == 3 and storms().storms == 1 and "Sandstorm. /globe" in chat()
    ns.Set("globeWeatherMove", True)
    slash("storm hail")
    assert chat().startswith("|cff66c2ffGlobe|r: Type /globe storm rain, snow, sand or other")
    slash("storm off")
    frames(120)
    assert storms().pics == 0 and not list(storms().list.keys()) and "The test storm is gone." in chat()
    slash("storm off")
    assert "There is no test storm." in chat()
    for _ in range(40):
        view.scripts["OnMouseWheel"](view, 1)
    frames(90)
    assert chat() == "", "something was said"

    step("/globe probe: where almost none of what it tries is there, it says what is missing and keeps what it found")
    slash("probe")
    frames(80, 0.05)
    told = chat()
    kept = G.PatchwerkForever_Thread_GlobeDB.probe
    assert kept and len(list(kept.checks.values())) >= 5, "the probe kept nothing of its checks"
    assert "Weather in" in told and "Frames that can be made" in told, told
    assert len(list(kept.panel.values())) >= 5, "the probe's panel said nothing of its boxes"
    slash("probe fps")
    frames(450, 0.05)
    told = chat()
    assert "as it is, in between" in told and "times a second" in told, told
    assert "as it is, again" in told and "Done" in told, told
    slash("probe turn")
    frames(460, 0.05)
    told = chat()
    assert "turning, as it is, again" in told and "A drawing:" in told and "Done" in told, told
    assert "turning, with the edge the old way" in told and "cut for the first time" in told, told
    assert not ns.G.Turning(), "the probe left the globe turning"
    for way in ("buffer", "flat", "mask", "edge", "window", "snapshot", "off"):
        slash("probe " + way)
    frames(3)
    chat()
    assert ns.GlobeEdge(False) is True, "the probe left the edge drawn the old way"
    print("Globe (Thread): all passed.")


def eyes(b):
    """The marks that come in two states, and the night's lights, as someone without red or green cones sees them."""
    import itertools
    import globe_marks
    protan = ((0.152286, 1.052583, -0.204868), (0.114503, 0.786281, 0.099216), (-0.003882, -0.048116, 1.051998))
    deutan = ((0.367322, 0.860646, -0.227968), (0.280085, 0.672501, 0.047413), (-0.011820, 0.042940, 0.968881))
    line = lambda v: v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4

    def seen(c, eye):
        """A color as that eye has it, as lightness and two hues (CIE Lab)."""
        c = [line(v) for v in c]
        c = [min(1, max(0, sum(a * v for a, v in zip(row, c)))) for row in eye]
        x, y, z = (sum(a * v for a, v in zip(row, c)) for row in ((0.4339, 0.3762, 0.1899), (0.2126, 0.7152, 0.0722), (0.0177, 0.1095, 0.8729)))
        f = [v ** (1 / 3) if v > 0.008856 else 7.787 * v + 16 / 116 for v in (x, y, z)]
        return 116 * f[1] - 16, 500 * (f[0] - f[1]), 200 * (f[1] - f[2])

    # (the light and dark of the pictures alone, at the size they are drawn at)
    def grey(name):
        im = globe_marks.MARKS[name]().resize((18, 18), globe_marks.Image.LANCZOS)
        under = globe_marks.Image.new("RGBA", im.size, (120, 105, 75, 255))
        under.alpha_composite(im)
        return list(under.convert("L").tobytes())
    for one, other in (("flight", "flightoff"), ("pin", "pinoff"), ("person", "dead")):
        p, q = grey(one), grey(other)
        apart = sum(abs(a - c) > 45 for a, c in zip(p, q))
        assert apart >= 20, ("told apart by color only", one, other, apart)
    lights = b.ns.NightLights
    b.ns.Set("globeLevelColors", "clear")
    for eye in (protan, deutan):
        tints = {k: seen(tuple(lights.Tint(k).values()), eye) for k in ("quest", "group", "pvp", "own")}
        for one, other in itertools.combinations(tints, 2):
            assert math.dist(tints[one], tints[other]) > 50, ("two lights look the same", one, other, math.dist(tints[one], tints[other]))
    b.ns.Set("globeLevelColors", "game")
    assert tuple(lights.Tint("pvp").values()) == (1, 0.28, 0.40), "the colors changed for those who did not ask"


def unused():
    """What the addon's own files name and nothing reads: settings, functions of its table, marks' pictures."""
    folder = os.path.join(ADDONS, GLOBE)
    files = {f: open(os.path.join(folder, f), encoding="utf-8").read() for f in os.listdir(folder) if f.endswith(".lua")}
    everything = "\n".join(files.values())
    tools = "\n".join(open(os.path.join(HERE, f), encoding="utf-8").read() for f in ("lua_globe.py", "globe_shot.py", "globe_hands.py", "globe_maps.py", "globe_world.py", "globe_book.py"))
    keys = set(re.findall(r"key = '(globe\w+)'", files["Core.lua"]))
    readers = "\n".join(text for f, text in files.items() if f not in ("Core.lua", "Show.lua"))
    idle = sorted(k for k in keys if "'%s'" % k not in readers)
    assert len(keys) > 60 and not idle, ("settings nothing reads", idle)
    named = re.findall(r"\bns\.([A-Za-z]+)\b", re.sub(r"--[^\n]*", "", everything))
    # (only what is made here: the rest is the main addon's, by Link.lua)
    made = set(re.findall(r"function ns\.([A-Za-z]+)", everything)) | set(re.findall(r"\bns\.([A-Za-z]+)\s*=[^=]", everything))
    once = sorted({n for n in made if named.count(n) == 1 and not re.search(r"\b%s\b" % n, tools)})
    assert not once, ("made, and used by nothing", once)
    for f in os.listdir(os.path.join(folder, "Media")):
        name = f.split(".")[0].replace("mark_", "")
        assert re.search(r"'%s'|mark_%s|%s" % (name, name, "Media.." + name), everything) or name == "icon", ("a picture nothing shows", f)


def menu_key(ns, what):
    """a key that opens a menu, the menu as the mouse has it (by keys it is a list in the panel: globe_hands.py, cycle 31)"""
    as_list, ns.MenuAsList = ns.MenuAsList, lambda build: False
    ns.GlobeKey(what)
    ns.MenuAsList = as_list


def newer():
    """What the 25 cycles brought (GLOBE-CYCLES.md, 1.14.0), in a session of its own: a player at the Crossroads
    with twelve quests, as globe_shot.py draws it. Quick to run alone: python lua_globe.py new"""
    import globe_shot
    g = globe_shot.Game()
    ns, stub = g.ns, g.stub

    def step(label):
        print("  " + label)

    step("cycle 1, the globe is the hero: the ball takes the picture, and the first opening faces you")
    g.open()
    ns.GlobeFull(True)
    g.frames()
    st = ns.GlobeState()
    assert 2 * st.look.r > 0.62 * 768, ("in full screen the ball takes too little of the screen's height", 2 * st.look.r)
    assert abs(st.look.lon - math.atan2(ns.G.MyPlace()[1][2], ns.G.MyPlace()[1][1])) < 1e-6, "it does not face you"

    step("cycle 2, you and what is next: one ring, its name and how far; out of view, a pointer at the edge that turns the globe there")
    shown = lambda: list(ns.Marks.Shown().values())
    g.go(-442, -2598, 3200)
    st = ns.NextState()
    assert st.at and st.at.quest == 801 and st.seen and not st.pointing, "the quest followed is not the next place"
    assert st.label.startswith("Raptor Thieves\n") and "yards" in st.label, st.label
    assert len([m for m in shown() if m.source == "next"]) == 1, "not one ring"
    gold = [m for m in shown() if m.source == "quests" and not m.done and tuple(m.tint.values())[0] == 1]
    assert [m.quest for m in gold] == [801], ("gold is not kept for the quest that is next", [m.quest for m in gold])
    assert gold[0].size > 1.3 * max(m.size for m in shown() if m.source == "quests" and not m.done and m.quest != 801)
    g.go(6000, 600, 3200)
    st = ns.NextState()
    assert st.pointing and not st.seen and st.pointer.text.text.startswith("Next: Raptor Thieves"), "out of view, and not pointed to"
    st.pointer.scripts.OnClick(st.pointer)
    g.frames(60)
    assert ns.NextState().seen, "a click on the pointer did not turn the globe there"
    g.lua.execute("PatchwerkForever.Following:Set(nil) STUB.superQuest = nil STUB.time = STUB.time + 1")
    ns.Set("globeRoute", False)
    g.frames()
    assert not ns.NextState().at and not ns.NextState().pointer, "with the route off, the next place is still pointed to"
    ns.Set("globeRoute", True)
    assert not list(g.problems()), list(g.problems())

    step("cycle 3, marks on each other: a count of what lies under one, and pointed at it opens; your arrow hides nothing")
    g.go(-900, -2400, 900)
    before = shown()
    stacks = [m for m in before if m.more]
    assert stacks and all(len(m.more) == int(m.widget.more.text[1:]) and m.widget.more.shown for m in stacks), "no count on what lies under a mark"
    named = [m for m in before if m.source == "quests" and m.name]
    assert len(named) + sum(len([u for u in m.more.values() if u.source == "quests"]) for m in stacks) == 12, "a quest is gone without a word"
    top = g.stack()
    n = len(top.more)
    st = ns.Marks.State()
    assert st.fan == n and len(shown()) == len(before) + n, ("pointed at, the stack did not open", st.fan, len(shown()), len(before))
    apart = [(m.sx, m.sy) for m in [top] + list(top.more.values())]
    assert min(math.dist(a, b) for i, a in enumerate(apart) for b in apart[:i]) > 18, "opened, they still lie on each other"
    stub.cursor[1] = stub.cursor[1] + top.more[1].sx - top.sx
    stub.cursor[2] = stub.cursor[2] + top.more[1].sy - top.sy
    g.frames(10)
    assert ns.Marks.State().hot == top.more[1].name and ns.Marks.State().fan == n, "one of them cannot be pointed at"
    stub.cursor[1] = stub.cursor[1] + 200
    g.frames(10)
    assert ns.Marks.State().fan is None and len(shown()) == len(before), "with the pointer away, the stack stayed open"
    g.go(-442, -2598, 3200)
    me = ns.GlobeWhere(1, -442.0, -2598.0)
    near = [m for m in shown() if not m.under and not m.picked and math.dist((m.sx, m.sy), me[:2]) < 20]
    assert not near, ("a mark is hidden under your arrow", [m.name for m in near])
    assert not list(g.problems()), list(g.problems())

    step("cycle 4, names: none on a mark, on you or on each other; the continent's moved out of the way, and still where it was at the next look")
    g.go(-442, -2598, 2600)
    names = ns.NamesState()
    def on_marks(x, y, w, h):
        return [m.name for m in shown() if not (m.under or m.minor or m.glow)
                and abs(m.sx - x) < w + m.shown / 2 - 1 and abs(m.sy - y) < h + m.shown / 2 - 1]
    barrens = names["The Barrens"]
    assert not on_marks(barrens.x, barrens.y, barrens.w, barrens.h), "the zone's name lies on a mark"
    there = [(k, v) for k, v in names.items() if v.x is not None]
    for i, (a, u) in enumerate(there):
        for b, v in there[:i]:
            assert abs(u.x - v.x) > u.w + v.w - 1 or abs(u.y - v.y) > u.h + v.h - 1, ("two names lie on each other", a, b)
    g.lua.execute(globe_shot.FOLLOWED)
    g.go(-900, -2400, 900)
    box = list(ns.NextState().box.values())
    words = [m.name for m in shown() if not m.under and not m.picked and box[0] < m.sx < box[1] and box[2] < m.sy < box[3]]
    assert not words, ("the next stop's words lie on a mark", words)
    g.go(-442, -2598, float(ns.G.Least()))
    g.frames(20)
    names = ns.NamesState()
    under = [n for l in names["Kalimdor"].letters.values() if l.x is not None for n in on_marks(l.x, l.y, 4, 7)]
    assert not under, ("the continent's name lies on what is there", under)
    was = names["Kalimdor"].north
    g.frames(40)
    assert was != 0 and ns.NamesState()["Kalimdor"].north == was, "the name wanders"
    assert not list(g.problems()), list(g.problems())

    step("cycle 5, words on panels: no colour too weak for its ground, none too small, the quest book as large as Text Size says")
    def light(c):
        c = [v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4 for v in c]
        return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
    def stands(a, b):
        a, b = sorted((light(a), light(b)))
        return (b + 0.05) / (a + 0.05)
    words = ns.WORDS
    assert min(words.title, words.line, words.small) >= 11
    for ground, back in (("stone", (0.20, 0.15, 0.12)), ("paper", (0.80, 0.70, 0.50))):
        for kind, c in words[ground].items():
            assert stands(list(c.values()), back) >= 5, (ground, kind, stands(list(c.values()), back))
    g.go(-442, -2598, 2600)
    ns.Set("globeQuestLog", True)
    g.frames(60)
    row = next(r for r in ns.QuestLogState().rows.values() if r.kind == "quest")
    before, high = row.frame.text.GetFont(row.frame.text)[1], row.frame.GetHeight(row.frame)
    ns.Set("globeTextSize", 150)
    g.frames(10)
    after = row.frame.text.GetFont(row.frame.text)[1]
    assert abs(after - before * 1.5) < 0.01 and row.frame.GetHeight(row.frame) > high * 1.4, ("Text Size does not reach the quest log", before, after)
    ns.Set("globeTextSize", 100)
    g.frames(10)
    assert row.frame.text.GetFont(row.frame.text)[1] == before
    ns.Set("globeQuestLog", False)
    g.frames(60)
    assert not list(g.problems()), list(g.problems())
    step("cycle 6, the first opening: five things to do, each ticked as it is done, gone after the last; there once, and under Tools")
    w = globe_shot.Game()
    w.lua.execute("PatchwerkForever_Thread_GlobeDB.welcomed = nil")
    wn = w.ns
    wn.Toggle(False)
    wn.Toggle(True)
    w.frames(5)
    st = wn.WelcomeState()
    assert st.shown and st.left == 5 and "Drag" in st.panel.rows[1].text.GetText(st.panel.rows[1].text), "nothing welcomes a new player"
    wn.GlobeKey("left", True)
    w.frames(30)
    wn.GlobeKey("left", False)
    st = wn.WelcomeState()
    assert st.done.turn and not st.done.go and st.how != "mouse", (dict(st.done.items()), st.how)
    wn.GlobeKey("in", True)
    w.frames(30)
    wn.GlobeKey("in", False)
    w.go(-442, -2598, 900)
    wn.GlobeKey("fit")
    w.frames(60)
    wn.GlobeKey("back")
    wn.GlobeKey("next")
    w.frames(90)
    st = wn.WelcomeState()
    assert st.left == 0, ("not ticked", dict(st.done.items()))
    assert st.panel.offer and st.panel.key.IsShown(st.panel.key), "the map key is not offered"
    w.frames(1700)
    assert not wn.WelcomeState().shown, "it does not go by itself"
    wn.Toggle(False)
    wn.Toggle(True)
    w.frames(5)
    assert not wn.WelcomeState().shown, "it is there a second time"
    wn.Welcome()
    w.frames(5)
    assert wn.WelcomeState().shown and not list(w.problems()), list(w.problems())
    step("cycle 7, the buttons: in three groups by purpose, none over another at any width, each with its key and what it does")
    b = globe_shot.Game()
    b.open()
    rect = b.lua.globals().SHOT.Rect
    for wide in (420, 560, 624, 760, 1100):
        win = b.ns.GlobeWindow()[0]
        win.SetSize(win, wide, 680)
        b.frames(5)
        bar = b.ns.BarState()
        at = {k: rect(v.frame) for k, v in bar.buttons.items() if v.frame.IsShown(v.frame)}
        assert set(at) >= {"me", "goto", "route", "questlog", "show", "tools", "full"}, (wide, sorted(at))
        L, B, R, T = rect(win)
        for k, (l, bo, r, to) in at.items():
            assert l >= L and r <= R, (wide, k, "out of the window")
            for k2, (l2, b2, r2, t2) in at.items():
                assert k == k2 or r <= l2 or r2 <= l or to <= b2 or t2 <= bo, (wide, k, k2, "lie on each other")
        go = [(-at[k][1], at[k][0]) for k in ("me", "goto", "route", "questlog")]
        assert go == sorted(go), (wide, "out of order, along the top and then the foot", go)
        assert wide < 560 or len({y for y, _ in go}) == 1, (wide, "not in one row")
    assert bar.top and at["show"][1] == at["me"][1], "with room, not in one row"
    me = bar.buttons.me.frame
    b.lua.execute("GetBindingKey = function(name) return name == 'PATCHWERKFOREVER_GLOBE_ME' and 'N' or nil end")
    me.scripts["OnEnter"](me)
    assert b.stub.tip.title == "Where I Am" and "Key: N" in list(b.stub.tip.lines.values()), list(b.stub.tip.lines.values())
    assert not list(b.problems()), list(b.problems())
    step("cycle 8, the Show menu: four looks, what you chose yourself kept, and every box in a group of at most seven")
    b = globe_shot.Game()
    b.open()
    def show():
        menu_key(b.ns, "show")
        return {k.text: k for k in b.stub.menu.kids.values()}
    looked = ["globeQuests", "globeDiscover", "globeNetwork", "globeLevels", "globeStory", "globePlaces", "globeNames", "globeNight"]
    b.ns.Set("globeStory", True)
    before = [b.ns.Get(k) for k in looked]
    m = show()
    assert m["My Own Choice"].selected() and not m["Questing"].selected()
    assert len(m) <= 18 and max(len(k.kids) for k in m.values()) <= 7, "the menu is long again"
    want = {"Questing": [True, False, False, False, False, True], "Exploring": [False, True, False, False, False, True],
            "Traveling": [False, False, True, False, False, True], "Clean Map": [False] * 6}
    for look, on in want.items():
        m[look].click()
        assert [b.ns.Get(k) for k in looked[:6]] == on, (look, [b.ns.Get(k) for k in looked[:6]])
        assert [k for k in [*want, "My Own Choice"] if m[k].selected()] == [look], look
        assert [b.ns.Get(k) for k in looked[6:]] == before[6:], "a look changed what is not a mark"
        b.frames(3)
    m["My Own Choice"].click()
    assert [b.ns.Get(k) for k in looked] == before, "what the player chose was not given back"
    m["Questing"].click()
    b.ns.Set("globeGuild", True)
    assert m["My Own Choice"].selected(), "a box changed by hand left the look ticked"
    assert not list(b.problems()), list(b.problems())
    step("cycle 9, the options: everyday things first, four pages, one name for a thing; and what was set before 1.14 is kept")
    b = globe_shot.Game()
    b.open()
    ns = b.ns
    pages = {}
    for d in ns.settings.values():
        if not d.header:
            pages.setdefault(d.page or "first", []).append(d.name)
    assert len(pages) == 4 and len(pages["first"]) <= 13 and max(map(len, pages.values())) <= 28, {k: len(v) for k, v in pages.items()}
    flat = [n for v in pages.values() for n in v]
    assert len(flat) == len(set(flat)) and not [n for n in flat if n.startswith("Show ")], "two settings of one name, or a name that says Show"
    lua = b.lua
    def before(**saved):
        db = lua.globals().PatchwerkForever_Thread_GlobeDB
        db.folded, db.numbers, db.settings = None, None, lua.table_from(saved)
        ns.frame.scripts["OnEvent"](ns.frame, "ADDON_LOADED", "PatchwerkForever_Thread_Globe")
        b.frames(2)
    before(globeTide=False, globePlaque=True, globeStats=True)
    assert ns.Get("globeChart") and not ns.Get("globeTide"), "Tide Lines, turned off before, came back"
    assert ns.Get("globeNameEdge") == "plate" and ns.Kept().numbers, "Name Backing or the drawing numbers were lost"
    ns.Set("globeChart", False)
    ns.Set("globeChart", True)
    assert ns.Get("globeTide"), "Chart Lines does not bring the tide lines back"
    before(globeFxMove=False)
    assert ns.Get("globeTableMove") and not ns.Get("globeFxMove"), "the candle stopped for one who had only stilled the sea"
    before()
    assert ns.Get("globeTide") and ns.Get("globeNameEdge") == "outline" and not ns.Kept().numbers
    assert not list(b.problems()), list(b.problems())
    step("cycle 10, pointing at things: one shape for all of it, how far each is, and the key or button that does what a click does")
    b = globe_shot.Game()
    globe_shot.zone(b)
    for m in list(b.ns.Marks.Shown().values()):
        if m.name and not m.under and not m.tip:
            assert m.what or m.nofar or m.name == "Lift", (m.source, m.name, "does not say what it is")
            for text in tip_says(m):
                assert not re.search(r"\bclick\b", text, re.I), (m.source, text, "a click is told of in words of its own")
    b.lua.execute("GetBindingKey = function(name) return name == 'PATCHWERKFOREVER_GLOBE_FIT' and 'N' or nil end "
                  "GetBindingText = function(key) return key end")
    lines = lambda: list(b.stub.tip.lines.values())
    pools = [m for m in b.ns.Marks.Shown().values() if m.quest and not m.done and m.map][0]
    b.go(pools.x, pools.y, 2600)
    b.ns.GlobeKey("up", True), b.ns.GlobeKey("up", False)
    b.go(pools.x, pools.y, 2600)
    b.frames(30)
    if not b.stub.tip.title:
        b.ns.GlobeKey("next")
        b.frames(90)
    assert b.ns.Using() == "keys" and lines()[0] == "Quest" and lines()[-1].startswith("N: "), (b.stub.tip.title, lines())
    assert [t for t in lines() if re.fullmatch(r"([\d,]+ yards (north|south|east|west)(-east|-west)?|You are here)", t)], (lines(), "it does not say how far")
    b.ns.PadState().catcher.scripts["OnGamePadButtonDown"](b.ns.PadState().catcher, "PAD3")
    b.frames(90)
    assert b.ns.Using() == "pad", b.ns.Using()
    b.lua.execute("GetBindingKey = function() end")
    for name in sorted(os.listdir(os.path.join(ADDONS, GLOBE))):
        if name.endswith(".lua") and name not in ("Tip.lua", "Pins.lua", "Core.lua", "Show.lua"):
            text = open(os.path.join(ADDONS, GLOBE, name), encoding="utf-8").read()
            assert "tip:AddLine(" not in text, (name, "writes a tooltip of its own")
    assert not list(b.problems()), list(b.problems())
    step("cycle 11, find anything: quests, dungeons and who offers what, a slip forgiven, what was found last before a letter is typed")
    b = globe_shot.Game()
    b.open()
    b.lua.execute("""
        local npcs = { [1] = { 'Boorand Plainswind', 'Innkeeper', 'H', 52, 30 }, [2] = { 'Far Inn', 'Innkeeper', 'H', 60, 80 }, [3] = { 'Their Inn', 'Innkeeper', 'A', 52, 30.2 },
            [4] = { 'Uzzek', 'Warrior Trainer', 'H', 55, 40 }, [5] = { 'Jahan', 'Mage Trainer', 'H', 53, 31 }, [6] = { 'Traugh', 'Weaponsmith', 'H', 51, 29 } }
        for i = 7, 1500 do npcs[i] = { 'Beast ' .. i } end
        local fields = { name = 1, subName = 2, friendlyToFaction = 3 }
        LibQuestieDB.Npc = setmetatable({ GetAllIds = function() local out = {} for i in pairs(npcs) do out[#out + 1] = i end return out end },
            { __index = function(_, field) return function(id)
                local n = npcs[id]
                if n and field == 'spawns' and n[4] then return { [17] = { { n[4], n[5] } } } end
                return n and fields[field] and n[fields[field]] or nil
            end end })
        STUB.entrances[1413] = { { name = 'Wailing Caverns', position = { x = 0.46, y = 0.36 }, atlasName = 'Dungeon' } }
        C_Map.GetMapChildrenInfo = function(map) return map == 1414 and { { mapID = 1413, name = 'The Barrens' } } or {} end
        UnitClass = function() return 'Mage', 'MAGE', 8 end
        UnitFactionGroup = function() return 'Horde' end
    """)
    b.ns.FindAPlace()
    box = [f for f in b.stub.frames.values() if f.kind == "EditBox"][-1]
    b.frames(6)
    typed = lambda text: (setattr(box, "text", text), box.scripts["OnTextChanged"](box), [(o.name, o.kind) for o in b.ns.FindState().list.values()])[2]
    usual = typed("")
    assert ("Boorand Plainswind", "Innkeeper") in usual and ("Jahan", "Mage Trainer") in usual and ("Traugh", "Weaponsmith") in usual, usual
    assert [n for n, _ in typed("innkeeper")] == ["Boorand Plainswind", "Far Inn"], typed("innkeeper")
    assert typed("repair")[0][0] == "Traugh" and typed("trainer")[0][0] == "Jahan" and typed("warr tr")[0][0] == "Uzzek"
    assert typed("wailing")[0] == ("Wailing Caverns", "Dungeon"), typed("wailing")
    assert typed("raptor thi")[0] == ("Raptor Thieves", "Your Quest"), typed("raptor thi")
    assert typed("barens")[0][0] == "The Barrens" and typed("ashenvlae")[0][0] == "Ashenvale" and not typed("zzzzzz"), (typed("barens"), typed("ashenvlae"))
    typed("bar")
    first = [o.name for o in b.ns.FindState().list.values()]
    box.scripts["OnArrowPressed"](box, "DOWN")
    box.scripts["OnEnterPressed"](box)
    b.frames(60)
    assert b.ns.FindState().found.name == first[1], "Down and Enter did not go to the second"
    b.ns.FindAPlace()
    assert b.ns.FindState().list[1].name == first[1], "what was found last is not offered"
    assert not list(b.problems()), list(b.problems())
    step("cycle 12, Go To: your next stop, your inn, the last places and the views by name come first, zones with their levels")
    b = globe_shot.Game()
    b.open()
    b.lua.execute("STUB.bind = 'Ratchet'")
    def menu():
        menu_key(b.ns, "goto")
        return [(re.sub(r"[|]c\w{8}|[|]r", "", k.text), k) for k in b.stub.menu.kids.values()]
    top = [t for t, _ in menu()]
    assert top[0] == "Where I Am" and top[1].startswith("Next Stop: Raptor Thieves  ") and top[1].endswith(" yards south"), top
    assert top[2].startswith("Hearthstone: Ratchet  ") and top[3:7] == ["Ways From Here", "Find A Place", "Your Places", "Save This View"] and top[8] == "Kalimdor", top
    zones = [k for t, k in menu() if t == "Kalimdor"][0]
    levels = {re.sub(r"[|]c\w{8}|[|]r", "", k.text): k for k in zones.kids.values()}
    assert "Mulgore  1-10" in levels and "Tanaris  40-50" in levels, list(levels)
    levels["Tanaris  40-50"].click()
    b.frames(90)
    b.ns.GlobeKey("save2")
    dict(menu())[top[1]].click()
    b.frames(90)
    after = dict(menu())
    assert "Tanaris" in after and "2: Tanaris" in after, list(after)
    far = b.ns.G.look.lat
    after["Tanaris"].click()
    b.frames(90)
    assert abs(b.ns.G.look.lat - far) > 0.05, "the last place was not gone to"
    b.ns.GlobeKey("me")
    b.frames(90)
    after["2: Tanaris"].click()
    b.frames(90)
    assert b.ns.G.Hover() and b.ns.G.ZoneName(b.ns.G.Hover().zone) == "Tanaris", "the saved view was not gone to"
    assert not list(b.problems()), list(b.problems())
    step("cycle 13, from looking to going: one card for any place, with how far, how long, and what to do about it")
    b = globe_shot.Game()
    b.open()
    lead_at, view = lambda: b.ns.CardState(), b.ns.G.Frames()[1]
    def press():
        """A click a little beside the middle of the picture."""
        b.stub.cursor[1], b.stub.cursor[2] = 682.67 + 100, 386
        view.scripts["OnMouseDown"](view, "LeftButton")
        view.scripts["OnMouseUp"](view, "LeftButton")
    b.go(-1100, -2600, 700)
    press()
    assert not lead_at(), "a click that goes to a zone opened a card"
    b.frames(90)
    b.go(-1100, -2600, 1900)
    press()
    assert lead_at() and lead_at().shown, "a click on the ground of a zone in view opened none"
    c = lead_at()
    assert "The Barrens" in c.name + c.what and "yards south-east" in c.far and "on foot" in c.far and not c.lit, (c.name, c.what, c.far)
    assert set(c.buttons) == {"lead", "route", "keep", "share"}, list(c.buttons)
    c.buttons.lead.scripts["OnClick"](c.buttons.lead)
    c = lead_at()
    assert b.stub.pin and b.stub.tracked is True and c.buttons.lead.text == "Stop Leading Me" and c.buttons.clear, "it did not lead there"
    n = len(b.ns.Base.MyRoute.Entries(b.ns.Base.MyRoute))
    c.buttons.route.scripts["OnClick"](c.buttons.route)
    assert len(b.ns.Base.MyRoute.Entries(b.ns.Base.MyRoute)) == n + 1, "it did not go in the route"
    c.buttons.share.scripts["OnClick"](c.buttons.share)
    assert [k.text for k in b.stub.menu.kids.values()] == ["Link It In Chat"], "a ping is offered with no group"
    c.buttons.clear.scripts["OnClick"](c.buttons.clear)
    assert b.stub.pin is None and lead_at()
    # (it stays with its place, goes when that is out of view and comes back with it; and never leaves the picture)
    look = b.ns.G.look
    look.lat = look.lat + 0.9
    b.ns.G.Changed()
    b.frames(2)
    assert lead_at() and not lead_at().shown
    look.lat = look.lat - 0.9
    b.ns.G.Changed()
    b.frames(2)
    assert lead_at().shown
    b.ns.GlobeKey("back")
    assert not lead_at(), "Step Out did not put it away first"
    # (a mark that does nothing else; by keys the same press again leads there)
    m = [m for m in b.ns.Marks.Shown().values() if m.source == "flights" and m.sx is not None][0]
    b.go(m.x, m.y, 1900)
    b.lua.execute("GetBindingKey = function(a) return a == 'PATCHWERKFOREVER_GLOBE_FIT' and 'F' or nil end")
    b.ns.GlobeKey("fit")
    c = lead_at()
    assert c and c.name == m.name and c.what.startswith("Flight Point") and c.lit == "lead", (c and c.name, m.name)
    b.ns.GlobeKey("fit")
    assert b.stub.tracked is True and b.stub.pin, "the same press again did not lead there"
    b.ns.GlobeKey("back")
    b.ns.GoToPlace(b.lua.table_from({"name": "Ratchet", "kind": "Place", "p": b.ns.Marks.Where(1, -977, -3788), "reach": 0.012}))
    b.frames(90)
    assert lead_at().name == "Ratchet" and lead_at().shown, "a place gone to by name has no card"
    assert not list(b.problems()), list(b.problems())
    step("cycle 14, what is here: the zone's scroll opens one list of what the zone has for you, and it stays from zone to zone")
    b = globe_shot.Game()
    b.lua.execute("""
        SHOT.npcs[3001] = { name = 'Kargal Battlescar', spawns = { [17] = { { 51, 30 } } } }
        SHOT.quests[951] = { name = 'Counterattack', questLevel = 15, requiredLevel = 10, startedBy = { { 3001 } } }
        SHOT.quests[952] = { name = 'Much Later', questLevel = 24, requiredLevel = 22, startedBy = { { 3001 } } }
        STUB.entrances[1413] = { { name = 'Wailing Caverns', position = { x = 0.46, y = 0.36 }, atlasName = 'Dungeon' } }
        C_Map.GetMapChildrenInfo = function(map) return map == 1414 and { { mapID = 1413, name = 'The Barrens' } } or {} end
    """)
    b.open()
    b.go(-1100, -2600, 1900)
    here = lambda: b.ns.HereState()
    assert not here().shown
    scroll = [f for f in b.stub.frames.values() if f.here is not None and f.north is not None][0]
    assert scroll.here.text == "What Is Here"
    scroll.scripts["OnMouseUp"](scroll, "LeftButton")
    b.stub.time += 3
    b.frames(30)
    bare = lambda s: re.sub(r"[|]c\w{8}|[|]r", "", s)
    said = {bare(l.text): l for l in here().lines.values()}
    assert here().shown and scroll.here.text == "Hide What Is Here" and bare(here().levels) == "Levels 10-25, right for you", bare(here().levels)
    assert {"Plainstrider Menace, to hand in", "10 of your quests", "Camp Taurajo", "Ratchet, not yours yet", "Wailing Caverns, dungeon"} <= set(said), list(said)
    assert "1 quest to pick up, 1 later" in said, list(said)
    assert said["Camp Taurajo"].far.startswith("2,100 yards ")
    said["Camp Taurajo"].row.scripts["OnClick"](said["Camp Taurajo"].row)
    b.frames(90)
    assert b.ns.CardState().name == "Camp Taurajo", "a line does not go to its place"
    b.go(300, -4200, 2600)
    b.frames(60)
    assert here().shown and "10 of your quests" not in [bare(l.text) for l in here().lines.values()], "it did not follow to the next zone"
    b.ns.PhotoMode()
    b.frames(3)
    assert here().panel.alpha == 0, "the list is in the photo"
    b.frames(300)
    assert here().panel.alpha == 1, "the list did not come back after the photo"
    here().panel.close.scripts["OnClick"](here().panel.close)
    b.frames(2)
    assert not here().shown and not b.ns.Kept().here
    assert not list(b.problems()), list(b.problems())
    step("cycle 15, where next: zoomed out, the same list is the zones for your level, the best first, with why; Go To has them")
    b = globe_shot.Game()
    b.lua.execute("""
        SHOT.npcs[3001] = { name = 'Someone', spawns = { [17] = { { 51, 30 } } } }
        for i = 1, 9 do SHOT.quests[960 + i] = { name = 'Quest ' .. i, questLevel = 15, requiredLevel = 10, startedBy = { { 3001 } } } end
        UnitFactionGroup = function() return 'Horde' end
    """)
    b.open()
    b.ns.GlobeFull(True)
    b.go(-1100, -2600, 500)
    b.ns.HereToggle()
    b.stub.time += 3
    b.frames(30)
    first = here().lines[1]
    assert here().panel.title.text == "Zones For Level 16" and bare(first.text) == "1  The Barrens  10-25" and first.far == "9 quests", (here().title, bare(first.text), first.far)
    assert not any("Westfall" in l.text or "Winterspring" in l.text for l in here().lines.values()), "a zone of the other side, or far above you, is offered"
    zones = [k for t, k in menu() if t == "Zones For Your Level"][0]
    assert bare(zones.kids[1].text) == "The Barrens  10-25  9 quests", bare(zones.kids[1].text)
    first.row.scripts["OnClick"](first.row)
    b.frames(120)
    assert here().panel.title.text != "Zones For Level 16" and any("9 quests to pick up" in l.text for l in here().lines.values()), "it did not turn into what is there"
    # (without QuestieDB: by levels alone)
    b.lua.eval("function(ns) ns.Base.QuestDB:SetEnabled(false) ns.QuestsLeft = nil end")(b.ns)
    best = [bare(k.name) for k in b.ns.ZonesForMe().values()]
    assert "Stonetalon Mountains" in best and "Hillsbrad Foothills" not in best, best
    assert not list(b.problems()), list(b.problems())
    step("cycle 16, the quest book: by what to do, the nearest first; what to do now under the title; what to do with it")
    b = globe_shot.Game()
    b.open()
    b.go(-1100, -2600, 1900)
    b.ns.Set("globeQuestLog", True)
    b.frames(90)
    ql = b.ns.QuestLogState()
    rows = list(ql.rows.values())
    heads = [r.text for r in rows if r.kind == "heading"]
    assert heads == ["Ready To Hand In", "Near You", "Further Away"], heads
    named = [(r.text, r.right) for r in rows if r.kind == "quest"]
    assert {n for n, _ in named[:2]} == {"Plainstrider Menace", "Stolen Booty"} and all(re.fullmatch(r"[\d,]+ yards [NESW]{1,2}", far) for _, far in named), named
    yards = [int(far.split()[0].replace(",", "")) for _, far in named[2:]]
    assert yards == sorted(yards) and len(yards) == 10, yards
    b.ns.QuestDetails([r.id for r in rows if r.text == "Plainstrider Menace"][0])
    b.frames(60)
    ql = b.ns.QuestLogState()
    assert ql.now.startswith("Hand it in") and ql.now.endswith("40 yards east"), ql.now
    b.ns.QuestDetails([r.id for r in rows if r.text == "Raptor Thieves"][0])
    b.frames(60)
    ql = b.ns.QuestLogState()
    assert ql.now == "Raptor Head: 4/12, 520 yards south", ql.now
    ql.order.scripts["OnClick"](ql.order)
    b.frames(2)
    ql = b.ns.QuestLogState()
    assert [r.text for r in ql.rows.values() if r.kind == "heading"] == ["The Barrens"] and ql.order.text.text == "By Zone", "the game's order is gone"
    assert b.ns.Kept().questsBy == "zone", "the order is not kept"
    assert not list(b.problems()), list(b.problems())
    step("cycle 17, quest areas with a full log: yours in gold, the others a line and a number; where several lie, all are named")
    b = globe_shot.Game()
    b.open()
    b.go(-1100, -2600, 1900)
    seen = list(b.ns.QuestAreasState().areas.values())
    assert len(seen) > 12 and {a.title for a in seen if a.picked} == {"Raptor Thieves"}, len(seen)
    assert all((a.alpha > 0.3) == a.picked and a.quiet != a.picked for a in seen), "the others are shaded as strongly as yours"
    numbered = {a.title: a.number for a in seen if a.number}
    assert numbered["The Zhevra"] == 3 and "Raptor Thieves" not in numbered and [a for a in seen if a.title == "The Zhevra" and not a.number], numbered
    # (pointed at: all of that quest's areas light up)
    zhevra = [a for a in seen if a.title == "The Zhevra" and a.number][0]
    b.point(zhevra.wx, zhevra.wy)
    b.frames(4)
    lit = [a for a in b.ns.QuestAreasState().areas.values() if a.alpha > 0.4]
    assert {a.title for a in lit} == {"The Zhevra"} and len(lit) == len([a for a in seen if a.title == "The Zhevra"]), [(a.title, a.alpha) for a in lit]
    # (another quest's area over it: both are named, and a click asks which)
    b.lua.execute("""
        local was, harpies, zhevra = PatchwerkForever.QuestDB.Spots, nil, nil
        for i = 1, C_QuestLog.GetNumQuestLogEntries() do
            local o = C_QuestLog.GetInfo(i)
            if o.title == 'The Zhevra' then zhevra = o.questID elseif o.title == 'Harpy Raiders' then harpies = o.questID end
        end
        PatchwerkForever.QuestDB.Spots = function(id, ...) return was(id == harpies and zhevra or id, ...) end
    """)
    b.lua.eval("function(ns) ns.Set('globeQuestAreasOf', 'tracked') ns.Set('globeQuestAreasOf', 'all') end")(b.ns)
    b.frames(6)
    tip = [bare(l) for l in b.stub.tip.lines.values()]
    assert b.stub.tip.shown and len([l for l in tip if l.startswith("Also here: ")]) == 1 and any("choose which quest" in l for l in tip), tip
    x, y, _ = b.ns.GlobeWhere(1, zhevra.wx, zhevra.wy)
    assert b.ns.QuestAreaPress("LeftButton", x, y, False)
    asked = [k.text for k in b.stub.menu.kids.values()]
    assert sorted(asked) == ["Harpy Raiders", "The Zhevra"], asked
    assert not list(b.problems()), list(b.problems())
    step("cycle 18, between book and globe: Show On Globe and back again in one step, the view and the page kept")
    b = globe_shot.Game()
    b.open()
    b.go(-1100, -2600, 1900)
    was = b.ns.GlobeState().look
    was = (was.lat, was.lon, was.r)
    b.ns.Set("globeQuestLog", True)
    b.frames(90)
    b.ns.QuestDetails([a.quest for a in b.ns.QuestAreasState().areas.values() if a.title == "Harpy Raiders"][0])
    b.frames(5)
    page = b.ns.QuestLogState().detail
    for how in ("click", "key", "right"):
        show = b.ns.QuestLogState().buttons.show
        show.scripts["OnClick"](show)
        b.frames(120)
        s = b.ns.SlipState()
        assert s and s.shown and s.words.startswith("Back To Its Page: Harpy Raiders") and not b.ns.QuestLogState().open, (how, s and s.words)
        look = b.ns.GlobeState().look
        assert math.dist((look.lat, look.lon), was[:2]) > 0.005, "the globe did not go to the quest"
        if how == "click":
            s.frame.scripts["OnClick"](s.frame)
        elif how == "key":
            b.ns.GlobeKey("back")
        else:
            b.stub.over = True
            b.view.scripts["OnMouseDown"](b.view, "RightButton")
            b.view.scripts["OnMouseUp"](b.view, "RightButton")
        b.frames(150)
        look = b.ns.GlobeState().look
        assert b.ns.QuestLogState().open and b.ns.QuestLogState().detail == page, (how, "not back at the page")
        assert math.dist((look.lat, look.lon, look.r / 1e4), (was[0], was[1], was[2] / 1e4)) < 0.002, (how, look.lat, look.lon, look.r, was)
        assert b.ns.SlipState() is None
    # (turned away from the quest, the slip goes; so does it with the globe)
    show = b.ns.QuestLogState().buttons.show
    show.scripts["OnClick"](show)
    b.frames(120)
    b.go(-9000, 100, 1900)
    b.frames(60)
    assert b.ns.SlipState() is None, "the slip stayed after the quest was out of view"
    assert not list(b.problems()), list(b.problems())
    step("cycle 19, travel: every way to get about from here in one list; what is not yours yet; the panel goes back to What Is Here")
    b = globe_shot.Game()
    b.open()
    globe_shot.ways(b)
    here = b.ns.HereState()
    lines = [(bare(l.text), bare(l.far or "")) for l in here.lines.values()]
    assert here.title == "Ways From Here" and lines[0] == ("Hearthstone: Orgrimmar", "ready in 50 min"), lines[:2]
    assert lines[1][0] == "Fly from The Crossroads" and [l[0] for l in lines[2:5]] == ["Camp Taurajo", "Thunder Bluff", "Orgrimmar"], lines
    assert lines[4][1] == "2 min" and ("Ratchet, boat to Booty Bay", "1,400 yards south-east") in lines, lines
    assert not [l for l in lines if "Theramore" in l[0] or "Auberdine" in l[0]], ("the other side's boats are listed", lines)
    assert [l[0] for l in lines if "not yours yet" in l[0]] == ["Ratchet, not yours yet", "Sun Rock Retreat, not yours yet"], lines
    # (a click shows it on the globe; the list stays, and tells of a flight point found)
    row = [l.row for l in here.lines.values() if bare(l.text) == "Thunder Bluff"][0]
    row.scripts["OnClick"](row)
    b.frames(150)
    x, y, _ = b.ns.GlobeWhere(1, -1196.8, 26.1)
    assert abs(x) < 2 and abs(y) < 2 and b.ns.HereState().title == "Ways From Here", (x, y)
    # (closed, it is gone, and What Is Here was not switched on by it; from What Is Here, its last line opens it)
    cross = b.ns.HereState().panel.close
    cross.scripts["OnClick"](cross)
    b.frames(5)
    assert not b.ns.HereState().shown and not b.ns.HereOn()
    b.go(-1100, -2600, 1900)
    b.frames(60)
    b.ns.HereToggle()
    b.frames(60)
    last = list(b.ns.HereState().lines.values())[-1]
    assert bare(last.text) == "Ways From Here", last.text
    last.row.scripts["OnClick"](last.row)
    b.frames(5)
    assert b.ns.HereState().title == "Ways From Here"
    cross.scripts["OnClick"](cross)
    b.frames(5)
    assert b.ns.HereState().title == "What Is Here", "closing the ways did not go back to What Is Here"
    # (the zone's scroll, with the ways open, puts What Is Here in their place)
    b.ns.HereToggle()
    b.ns.WaysFromHere()
    b.frames(5)
    b.ns.HereToggle()
    b.frames(5)
    assert b.ns.HereState().title == "What Is Here", "the zone's scroll closed the panel instead of showing What Is Here"
    # (without Routes there are still the hearthstone and the game's own flight points)
    b.lua.execute("PatchwerkForever.Trails.Has = function() return false end PatchwerkForever.Trails:Changed()")
    b.ns.WaysFromHere()
    b.frames(5)
    lines = [bare(l.text) for l in b.ns.HereState().lines.values()]
    assert lines[:2] == ["Hearthstone: Orgrimmar", "Flight point: The Crossroads"] and not [l for l in lines if "boat" in l], lines
    assert not list(b.problems()), list(b.problems())
    step("cycle 20, your group: a button while you are in one, where each is, pings without Alt, pointers to those out of view")
    b = globe_shot.Game()
    b.open()
    globe_shot.group(b)
    point = b.ns.NextState().pointers
    assert not (point.group1 and point.group1.shown) and not point.group3 and point.group2.shown and point.group2.name == "Mira, Tovek", list(point)
    assert point.group2.words.endswith(" yards north-east"), point.group2.words
    point.group2.scripts["OnClick"](point.group2)
    b.frames(120)
    assert not point.group2.shown and point.group1.shown and point.group1.name == "Kargal", "the pointer stayed with them in view"
    b.ns.GlobeTools()
    menu = [k for k in b.stub.menu.kids.values() if k.text == "Your Group"][0]
    said = [bare(k.text) for k in menu.kids.values()]
    assert [w.split("  ")[0] for w in said[:4]] == ["Kargal", "Mira", "Tovek", "Dessa"], said
    assert said[0].endswith(" yards south-west, The Barrens") and said[3] == "Dessa  place not known", said
    assert said[4:9] == ["Meet In The Middle", "Ping A Place", "Ping Where I Am", "Share My Route", "Share This View"], said
    # (Ping A Place: the next click pings, and only that one)
    n = len(b.stub.sent)
    menu.kids[6].click()
    b.stub.over = True
    b.point(-900, -2300)
    for _ in range(2):
        b.stub.time += 2
        b.view.scripts["OnMouseDown"](b.view, "LeftButton")
        b.view.scripts["OnMouseUp"](b.view, "LeftButton")
    b.stub.over = False
    b.ns.CardClose()
    assert [m[:2] for m in list(b.stub.sent.values())[n:]] == ["P:"], list(b.stub.sent.values())[n:]
    # (on a mark too: it pings there, and the mark's own click is left for the next one)
    b.go(-700, -2600, 3200)
    b.frames(60)
    mark = [m for m in b.ns.Marks.Shown().values() if m.source == "quests" and not m.under and m.name][0]
    b.stub.sent = b.lua.table()
    menu.kids[6].click()
    L, B, R, T = b.lua.globals().SHOT.Rect(b.view)
    b.stub.cursor[1], b.stub.cursor[2] = (L + R) / 2 + mark.sx, (B + T) / 2 + mark.sy + b.ns.GlobeState().lift
    b.stub.time += 2
    b.stub.over = True
    b.view.scripts["OnMouseDown"](b.view, "LeftButton")
    b.view.scripts["OnMouseUp"](b.view, "LeftButton")
    b.stub.over = False
    assert [m[:2] for m in b.stub.sent.values()] == ["P:"] and b.ns.CardState() is None, "Ping A Place on a mark did not ping"
    # (someone's ping out of view has a pointer, for as long as it shows)
    b.go(-4000, -2300, 3200)
    b.stub.Fire("CHAT_MSG_ADDON", "PWFGlobe", "P:1:6500:500", "PARTY", "Kargal-Realm")
    b.frames(3)
    assert point.ping and point.ping.shown and point.ping.name == "Kargal pinged", point.ping and point.ping.name
    b.frames(260)
    assert not point.ping.shown, "the ping's pointer stayed"
    # (a raid: no ring of pointers; no group: no button, no pointers)
    b.lua.execute("STUB.raid = true")
    b.frames(30)
    assert not [k for k in ("group1", "group2", "group3", "group4") if point[k] and point[k].shown]
    b.lua.execute("STUB.raid, STUB.group = false, {}")
    b.stub.Fire("GROUP_ROSTER_UPDATE")
    b.frames(5)
    b.ns.GlobeTools()
    assert "Your Group" not in [k.text for k in b.stub.menu.kids.values()]
    assert not list(b.problems()), list(b.problems())
    step("cycle 21, the board tells you something: a letter for each quest to hand in, the hearthstone lit when it is ready")
    b = globe_shot.Game()
    b.open()
    globe_shot.board(b)
    told = b.ns.TelltalesState()
    ready = [q.name for q in b.ns.QuestPlaces().values() if q.done]
    assert len(ready) == 2 and told.letters.shown and told.letters.words == "2 quests to hand in", (ready, told.letters and told.letters.words)
    assert [bool(p.shown) for p in told.letters.pics.values()] == [True, True, False], "not one letter for each"
    assert told.hearthstone.shown and told.hearthstone.words == "Ratchet\nReady" and told.hearthstone.pics[2].shown, told.hearthstone.words
    # (in the board's own field: clear of the scenes above and below, and of the mat)
    scenes = b.ns.ThingsState().scenes
    for name, one in told.items():
        fx, fy = b.ns.BoardField("left" if name == "letters" else "right")[:2]
        L, B, R, T = b.lua.globals().SHOT.Rect(one.frame)
        vl, vb, vr, vt = b.lua.globals().SHOT.Rect(b.view)
        assert abs((L + R) / 2 - vl - fx) < 2 and vt - T > fy, (name, L, R, fx)
    # (pointed at, the quests by name; a click goes to the nearest)
    f = told.letters.frame
    f.scripts["OnEnter"](f)
    f.scripts["OnLeave"](f)
    r0 = b.ns.G.look.r
    f.scripts["OnClick"](f)
    b.frames(200)
    assert b.ns.G.look.r > r0 * 2, "a click on the letters did not go to a quest"
    assert not told.letters.frame.shown and not told.hearthstone.frame.shown, "they stayed over the map after leaning in"
    # (not ready: dull, with how long; and it comes round by itself, with the globe at rest)
    for _ in range(4):
        b.ns.GlobeKey("back")
        b.frames(150)
    b.lua.execute("C_Container.GetItemCooldown = function() return GetTime() - 1, 1501 end")
    b.frames(200)
    told = b.ns.TelltalesState()
    assert told.hearthstone.shown and told.hearthstone.words == "Ratchet\nReady in 25 min" and not told.hearthstone.pics[2].shown, told.hearthstone.words
    # (a panel with its home there has the field to itself; the letters come back when it is closed)
    b.ns.HereToggle()
    b.frames(30)
    assert not b.ns.TelltalesState().letters.shown and b.ns.TelltalesState().hearthstone.shown, "the letters lie under the panel"
    b.ns.HereToggle()
    b.frames(30)
    assert b.ns.TelltalesState().letters.shown, "the letters did not come back"
    # (nothing to hand in: no letter; the board off: neither)
    b.ns.Set("globeThings", False)
    b.frames(30)
    told = b.ns.TelltalesState()
    assert not told.letters.shown and not told.hearthstone.shown, "they stayed with the board off"
    assert not list(b.problems()), list(b.problems())
    step("cycle 22, motion: a glide as long as its way, one that goes on from the last; with Reduce Motion nothing turns; the book does not make you wait")
    b = globe_shot.Game()
    b.open()
    b.go(-1500, -2600, 3200)
    b.frames(60)
    G, look = b.ns.G, b.ns.G.look

    FRAME = 0.016                                # (what the stand-in says a frame took)

    def secs(wx, wy, r):
        """How long a glide to a place takes, and the look at each of its frames."""
        p = G.WorldOnGlobe(G.continents[1], wx, wy)
        G.GlideTo(p, r)
        at = [(look.lat, look.lon, look.r)]
        while G.Gliding():
            b.frames(1)
            at.append((look.lat, look.lon, look.r))
        return (len(at) - 1) * FRAME, at

    near, _ = secs(-1450, -2650, 3200)
    zone, _ = secs(-1000, -4500, 3200)
    far, _ = secs(9000, 1000, 3200)
    out, _ = secs(9000, 1000, 330)
    assert near <= 0.32 < zone < far <= 1.12 and out > 0.6, ("a glide does not take as long as its way", near, zone, far, out)
    # (another begun half way: it goes on at the speed it had, and still ends where it should)
    b.go(-1500, -2600, 3200)
    b.frames(60)
    G.GlideTo(G.WorldOnGlobe(G.continents[1], -1000, -4500), 3200)
    b.frames(12, 0.02)
    lon0 = look.lon
    b.frames(1, 0.02)
    speed = (look.lon - lon0) / FRAME
    _, at = secs(-1000, -5500, 3200)
    first = (at[1][1] - at[0][1]) / FRAME
    assert abs(speed) > 0.01 and 0.6 < first / speed < 1.4, ("the next glide began from a standstill", speed, first)
    end = G.WorldOnGlobe(G.continents[1], -1000, -5500)
    assert abs(look.lon - math.atan2(end[2], end[1])) < 1e-6 and abs(look.r - 3200) < 0.1
    # (Reduce Motion: there at once, coming up from faint; cut short, the picture is whole again; no coasting)
    b.ns.Set("globeStill", True)
    canvas = b.ns.G.Frames()[2]
    _, at = secs(-1500, -2600, 2000)
    assert at[1] == at[-1] and canvas.alpha in (None, 1), ("with Reduce Motion the globe still slides", at[:3], canvas.alpha)
    G.GlideTo(G.WorldOnGlobe(G.continents[1], -1000, -4500), 3200)
    b.frames(1, 0.05)
    assert canvas.alpha < 0.9
    b.view.scripts["OnMouseWheel"](b.view, 1)
    b.frames(1, 0.05)
    assert canvas.alpha == 1, "cut short, the picture stayed faint"
    b.frames(30)
    b.stub.cursor[1], b.stub.cursor[2] = 600, 400
    b.stub.over = True
    b.view.scripts["OnMouseDown"](b.view, "LeftButton")
    for n in range(6):
        b.stub.cursor[1] = 600 + 15 * n
        b.frames(1, 0.02)
    b.view.scripts["OnMouseUp"](b.view, "LeftButton")
    b.stub.over = False
    lon0 = look.lon
    b.frames(20)
    assert look.lon == lon0, "with Reduce Motion the globe turned on after a drag"
    # (opened: where it was left, with no turning into place)
    b.ns.Toggle(False)
    b.frames(30)
    b.ns.Toggle(True)
    b.frames(1, 0.02)
    assert look.lon == lon0, "with Reduce Motion the globe turned into place as it opened"
    b.ns.Set("globeStill", False)
    # (the book: open in well under a second, at once when it is touched; shutting, the globe is free again)
    b.frames(30)
    b.ns.Set("globeQuestLog", True)
    b.frames(1, 0.02)
    book = b.ns.QuestLogState()
    assert book.phase < 1
    book.book.scripts["OnMouseUp"](book.book, "LeftButton")
    assert b.ns.QuestLogState().phase == 1, "a click on the opening book did not hurry it"
    b.ns.Set("globeQuestLog", False)
    assert book.dim.shown and not b.ns.GlobeCovered() and book.dim.mouse is False, "the shutting book holds the globe"
    b.frames(30)
    b.ns.Set("globeQuestLog", True)
    b.frames(40)
    assert b.ns.QuestLogState().phase == 1, "the book takes longer than it should"
    assert not list(b.problems()), list(b.problems())
    step("cycle 23, every size of window: nothing on anything else and nothing cut off, from the smallest window to a wide screen, at three text sizes")
    for (sw, sh), size in (((1920, 1080), (340, 384)), ((1920, 1080), (500, 460)), ((1920, 1080), None), ((1280, 960), "full"), ((3440, 1440), "full")):
        for text in (70, 100, 160):
            b = globe_shot.Game(sw, sh)
            b.ns.Set("globeTextSize", text)
            b.open()
            window = b.ns.G.Frames()[0]
            if size == "full":
                b.ns.GlobeFull(True)
            elif size:
                window.SetSize(window, *size)
                window.scripts["OnSizeChanged"](window, *size)
            for zoom in (0, 1900):
                if zoom:
                    b.go(-700, -2600, zoom)
                b.frames(80)
                rect = b.lua.globals().SHOT.Rect
                boxes = {}
                # (the gold frame is as large as the window, sized by its corner too)
                sides = b.ns.FitState().sides
                assert not sides or all(rect(s)[2] <= rect(window)[2] + 1 and rect(s)[1] >= rect(window)[1] - 1 for s in sides.values()), "the frame stands out"
                for name, one in b.ns.BarState().buttons.items():
                    if one.frame.shown:
                        boxes[name] = one.frame
                        words = b.ns.TextWide(one.frame.GetFontString(one.frame))
                        assert words <= one.frame.width - 10, ("a button's word does not fit", name, words, one.frame.width)
                chart = b.ns.ChartState()
                boxes.update({name: one for name, one in (("scroll", chart.scroll), ("scale", chart.scale), ("coordinates", b.ns.FitState().plate)) if one})
                where = (sw, size, text, zoom)
                at = {name: tuple(rect(one)) for name, one in boxes.items()}
                L, B, R, T = rect(window)
                for name, (l, bo, r, t) in at.items():
                    assert l >= L and r <= R and bo >= B and t <= T, ("out of the window", where, name)
                names = sorted(at)
                for i, one in enumerate(names):
                    for other in names[i + 1:]:
                        p, q = at[one], at[other]
                        assert min(p[2], q[2]) <= max(p[0], q[0]) or min(p[3], q[3]) <= max(p[1], q[1]), ("one on the other", where, one, other)
                # (the scroll leaves the map at least half the picture's width)
                if "scroll" in at:
                    vl, _, vr, _ = rect(b.view)
                    assert at["scroll"][2] - at["scroll"][0] <= (vr - vl) * 0.65, ("the scroll covers the map", where)
                # (no letter of a name along the globe on another's)
                letters = [(n, l.x, l.y, l.w or 10) for n, s in b.ns.NamesState().items() if s.letters for l in s.letters.values() if l.x and l.ch != " "]
                on = {(a[0], c[0]) for i, a in enumerate(letters) for c in letters[i + 1:]
                      if a[0] != c[0] and abs(a[1] - c[1]) < (a[3] + c[3]) * 0.4 and abs(a[2] - c[2]) < 7 * text / 100}
                assert not on, ("names on each other", where, on)
            assert not list(b.problems()), list(b.problems())
    step("cycle 24, everyone's hands: each of the ten questions answered with a gamepad alone, then with keys alone, no menu of the game's opened")
    b = globe_shot.Game()
    b.lua.execute("STUB.group = { party1 = { name = 'Kargal', class = 'WARRIOR', x = -500, y = -2700, map = 1 } }")
    b.stub.Fire("GROUP_ROSTER_UPDATE")
    globe_shot.folk(b)
    b.open()
    G, look = b.ns.G, b.ns.G.look
    catcher = b.ns.PadState().catcher

    def pad(button, n=6):
        catcher.scripts["OnGamePadButtonDown"](catcher, button)
        catcher.scripts["OnGamePadButtonUp"](catcher, button)
        b.frames(n)

    def key(what):
        b.ns.GlobeKey(what)
        b.ns.GlobeKey(what, False)
        b.frames(6)

    def pick(words, down=lambda: pad("PADDDOWN"), press=lambda: pad("PAD1")):
        """Step to the line with these words, and press it: how many presses that took."""
        seen = []
        for n in range(60):
            line = b.ns.ListState().line
            if line and words in line.text:
                rows = [r for r in b.ns.HereState().panel.rows.values() if r.shown and r.light and r.light.shown]
                assert len(rows) == 1 and words in rows[0].text.text, "the line stepped to is not the one lit"
                press()
                return n + 1
            seen.append(line and line.text)
            down()
        raise AssertionError((words, "is not reached", seen))

    b.stub.menu = None
    at = lambda: (look.lat, look.lon)
    for hands in ("gamepad", "keys"):
        go = pick if hands == "gamepad" else lambda w: pick(w, lambda: key("down"), lambda: key("fit"))
        menu = (lambda: pad("PADDDOWN")) if hands == "gamepad" else (lambda: key("menu"))
        back = (lambda: pad("PAD2")) if hands == "gamepad" else (lambda: key("back"))
        away = lambda: (b.go(6000, 600, 3200), b.frames(10))
        # 1 where am I, 2 where next, 6 how to get there (its card, by the same list)
        away()
        menu()
        assert b.ns.ListState().title == "Globe" and b.ns.ListState().line, ("no list", hands)
        go("Go To")
        assert b.ns.ListState().deep == 2 and b.ns.ListState().title == "Go To"
        p = at()
        go("Where I Am")
        b.frames(120)
        assert at() != p and not b.ns.ListState().open, ("where I am", hands)
        assert b.ns.InPicture(G.MyPlace()[1])
        away()
        menu()
        go("Go To")
        go("Next Stop")
        b.frames(120)
        assert b.ns.NextState().seen, "the next stop"
        menu()
        go("Nearest Innkeeper")
        b.frames(60)
        go("Innkeeper")
        b.frames(120)
        assert b.ns.CardState() and b.ns.CardState().shown, "no card at the inn"
        menu()
        go("Take Me There" if hands == "gamepad" else "Stop Leading Me")
        # (the second button shuts the card, and goes back a list at a time)
        back()
        assert not b.ns.CardState() or not b.ns.CardState().shown
        menu()
        go("Go To")
        back()
        assert b.ns.ListState().deep == 1 and "Go To" in b.ns.ListState().line.text, "back did not return to the line left"
        back()
        assert not b.ns.ListState().open
        # 4 which zone, by its continent; 3 what is here
        menu()
        go("Go To")
        go("Kalimdor")
        go("Ashenvale")
        b.frames(120)
        assert G.ZoneName(b.ns.ZoneInView(look.r)) == "Ashenvale", hands
        # 5 the nearest innkeeper, 6 the ways from here
        menu()
        go("Nearest Innkeeper")
        b.frames(60)
        assert b.ns.ListState().title == "Nearest"
        back()
        back()
        menu()
        go("Ways From Here")
        assert b.ns.HereShowing() and not b.ns.ListState().open and b.ns.HereLine(), "the ways cannot be stepped through"
        b.ns.HereShow(None)
        b.frames(10)
        # 7 the quests: from one to the next, the page's buttons, and shown on the globe
        menu()
        go("Quest Log")
        b.frames(60)
        turn = (lambda w: pad("PADD" + w.upper())) if hands == "gamepad" else key
        one = b.ns.QuestLogState().picked
        turn("down")
        two = b.ns.QuestLogState().picked
        turn("up")
        assert two != one, "the book cannot be paged"
        p = at()
        if b.ns.QuestLogState().one:            # (a small window shows the list alone: a press opens the page)
            (lambda: pad("PAD1") if hands == "gamepad" else key("fit"))()
            b.frames(40)
        lit = []
        for _ in range(8):
            turn("right")
            lit.append(b.ns.QuestLogState().book.lit.text)
        assert len({t if isinstance(t, str) else t.text for t in lit}) == 8, ("not every button of the page is reached", lit)
        for _ in range(20):                     # (past the links of the page, and round)
            if b.ns.QuestLit() == "Show On Globe":
                break
            turn("right")
        assert b.ns.QuestLit() == "Show On Globe", "it does not go round"
        assert at() == p, "the globe turned behind the book"
        (lambda: pad("PAD1") if hands == "gamepad" else key("fit"))()
        b.frames(120)
        assert not b.ns.GlobeCovered() and b.ns.SlipState().back, "show on globe was not pressed"
        back()
        assert b.ns.GlobeCovered()
        back()
        b.frames(60)
        # 8 the group
        menu()
        go("Your Group")
        go("Kargal")
        b.frames(120)
        assert b.ns.InPicture(b.ns.GroupPeople()[1].p), "not turned to the group"
        back()
        # 9 and 10: what is shown
        menu()
        go("Show")
        go("Exploring")
        assert b.ns.Get("globeDiscover") and not b.ns.Get("globeQuests") and b.ns.ListState().open, "a look cannot be chosen, or shut the list"
        go("Questing")
        assert b.ns.Get("globeQuests")
        back()
        back()
        assert not b.ns.ListState().open
    assert b.stub.menu is None, "a menu of the game's was opened for one who has no pointer"
    # (the stick turns the globe all the while, and puts the light out)
    pad("PADDDOWN")
    b.ns.PadState().holder.scripts["OnGamePadStick"](b.ns.PadState().holder, "Left", 1, 0)
    b.frames(3)
    assert not b.ns.HereLine()
    b.ns.PadState().holder.scripts["OnGamePadStick"](b.ns.PadState().holder, "Left", 0, 0)
    # (the mouse has the game's menus as before)
    b.ns.HereShow(None)
    b.view.scripts["OnMouseWheel"](b.view, 1)
    b.frames(3)
    assert b.ns.Using() == "mouse"
    b.ns.GoToMenu(b.view)
    assert b.stub.menu and not b.ns.ListState().open, "the mouse lost its menu"
    # (in the smallest window the list is wholly in the picture, and stepping on brings the rest)
    b = globe_shot.Game()
    b.open()
    window, view = b.ns.G.Frames()[0], b.view
    window.SetSize(window, 340, 384)
    window.scripts["OnSizeChanged"](window, 340, 384)
    b.frames(30)
    b.ns.GlobeKey("menu")
    b.frames(6)
    pick("Go To", lambda: key("down"), lambda: key("fit"))
    pick("The Whole Globe", lambda: key("down"), lambda: None)
    panel, rect = b.ns.HereState().panel, b.lua.globals().SHOT.Rect
    p, v = rect(panel), rect(view)
    assert p[0] >= v[0] and p[1] >= v[1] and p[2] <= v[2] and p[3] <= v[3], ("the list stands out of the picture", tuple(p), tuple(v))
    assert panel.count.shown and " of " in panel.count.text, "it does not say there is more"
    assert not list(b.problems()), list(b.problems())

    step("cycle 24, everyone's eyes: what is told by color is told by shape or light too, for one who does not see red and green")
    eyes(b)
    step("cycle 25, finish: nothing kept that nothing uses, nothing drawn that did not change, and the nearest innkeeper is the nearest")
    unused()
    b = globe_shot.Game()
    b.open()
    b.go(-1500, -2600, 3200)
    b.frames(60)
    drawn = [0]
    b.ns.GlobeOn("paint", lambda *_: drawn.__setitem__(0, drawn[0] + 1))
    # (Reduce Motion: coming up from faint is no reason to draw the globe again each frame)
    b.ns.Set("globeStill", True)
    b.frames(5)
    drawn[0] = 0
    b.ns.G.GlideTo(b.ns.G.WorldOnGlobe(b.ns.G.continents[1], -1000, -4500), 3200)
    n = 0
    while b.ns.G.Gliding():
        b.frames(1)
        n += 1
    assert n > 8 and drawn[0] <= 3, ("drawn over and over while it only comes up", drawn[0], n)
    b.ns.Set("globeStill", False)
    b.frames(20)
    # (the nearest innkeeper asked for while who offers what is only half read: right once it is all read)
    b.lua.execute("""
        local npcs = { [1] = { 'Far Inn', 60, 80 }, [900] = { 'Near Inn', 52, 30 } }
        rawset(LibQuestieDB.Npc, 'GetAllIds', function() local out = {} for i = 1, 900 do out[i] = i end return out end)
        for i = 1, 900 do
            local n = npcs[i]
            SHOT.npcs[i] = n and { name = n[1], subName = 'Innkeeper', friendlyToFaction = 'H', spawns = { [17] = { { n[2], n[3] } } } } or { name = 'Beast' }
        end
        UnitFactionGroup = function() return 'Horde' end
    """)
    b.ns.ServicesRead()
    assert [o.name for o in b.ns.ServicesUsual().values()] == ["Far Inn"], "the half is read already"
    while not b.ns.ServicesRead():
        pass
    assert b.ns.ServicesUsual()[1].name == "Near Inn", "the first answer is kept, the nearest is not found"
    assert not list(b.problems()), list(b.problems())
    print("Globe (Thread), what is new: all passed.")


if __name__ == "__main__":
    import sys
    # (all its parts; or "new", "hands", "maps", "world", "book", "contrast" or "old" alone, to run them side by side)
    part = sys.argv[1] if len(sys.argv) > 1 else None
    if part in (None, "new"):
        newer()
    if part in (None, "hands"):
        import globe_hands
        globe_hands.main(sys.argv[2:] if part else ())
    if part in (None, "maps"):
        import globe_maps
        globe_maps.main(sys.argv[2:] if part else ())
    if part in (None, "world"):
        import globe_world
        globe_world.main(sys.argv[2:] if part else ())
    if part in (None, "book"):
        import globe_book
        globe_book.main(sys.argv[2:] if part else ())
    if part in (None, "contrast"):
        import globe_contrast
        if globe_contrast.main(sys.argv[2:]):
            sys.exit(1)
    if part in (None, "old"):
        main()
