"""Pictures of the globe's window from outside the game: what a change looks like before the game sees it.

    python globe_shot.py                 every shot, into tools/world/shots/<name>.png
    python globe_shot.py whole book      only those (names: globe_shot.py list)
    python globe_shot.py --to before     into tools/world/shots/before/, to hold against a later run

The addon runs on the same stand-in as lua_globe.py. Over it a recorder keeps what the stand-in throws away:
where every frame, picture and word is anchored, its size, layer, color and corners. The picture is then put
together here from the addon's own BLPs, in the order the game draws in (strata, level, layer, sublevel).

What it is good for: layout, crowding, contrast, size, what covers what. What it is not:
    - the game's own pictures (the minimap's ground, a zone's map, item icons) are not here: a named grey box
      with a thin line round it stands for an icon, and the ground is left out;
    - the game's fonts are not here either: the nearest free ones stand in, near in width, not in looks;
    - animations stand still, and menus are listed, not drawn as the game draws them.
A screen of 1920 x 1080 is 1365 x 768 points, as the game has it at its usual scale.
"""
import math
import multiprocessing
import os
import re
import sys
import time

import numpy as np
from PIL import Image, ImageDraw, ImageFont

import lua_globe as rig
from blp import read_blp

try:
    from lupa.lua51 import LuaRuntime
except ImportError:
    from lupa import LuaRuntime

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "world", "shots")

RECORD = r"""
-- Every region is given a record: how it is anchored, how large, how drawn. SHOT.Rect(region) is where it lies:
-- left, bottom, right, top, in points from the screen's lower left corner.
SHOT = { all = {}, n = 0, W = 1365.33, H = 768, open = {} }
local COLOURS = { GameFontNormal = { 1, 0.82, 0 }, GameFontNormalSmall = { 1, 0.82, 0 }, GameFontNormalLarge = { 1, 0.82, 0 },
    GameFontNormalHuge = { 1, 0.82, 0 }, GameFontDisable = { 0.5, 0.5, 0.5 }, GameFontDisableSmall = { 0.5, 0.5, 0.5 } }
local X = { LEFT = 0, TOPLEFT = 0, BOTTOMLEFT = 0, RIGHT = 1, TOPRIGHT = 1, BOTTOMRIGHT = 1 }
local Y = { BOTTOM = 0, BOTTOMLEFT = 0, BOTTOMRIGHT = 0, TOP = 1, TOPLEFT = 1, TOPRIGHT = 1 }
local AcrossOnly, DownOnly = { TOP = true, BOTTOM = true }, { LEFT = true, RIGHT = true }
local function New(o, kind, parent, layer, sub)
    SHOT.n = SHOT.n + 1
    local r = { kind = kind, order = SHOT.n, pts = {}, vis = true, parent = parent, layer = layer or 'ARTWORK', sub = sub or 0 }
    o.rec = r
    SHOT.all[SHOT.n] = o
    return r
end
local Rect
local function Words(o)                -- (how wide the words are, and how high at a width)
    local r = o.rec
    local text = o.text
    if not text or text == '' then return 0, 0 end
    local w, h = SHOT_measure(text, r.font or 'Fonts\\FRIZQT__.TTF', r.size or 12, r.w or r.across or 0, r.nowrap and true or false, r.most or 0)
    return w, h
end
function Rect(o, deep)
    deep = (deep or 0) + 1
    if deep > 60 then error('anchored in a ring') end
    local r = o.rec
    if o == UIParent or not r then return 0, 0, SHOT.W, SHOT.H end
    if r.all then return Rect(r.all, deep) end
    local l, rt, b, t, cx, cy
    for _, p in ipairs(r.pts) do
        local L, B, R, T = Rect(p.rel or r.parent or UIParent, deep)
        if not L then return nil end                     -- (anchored to what lies nowhere)
        local x = L + (R - L) * (X[p.to] or 0.5) + p.x
        local y = B + (T - B) * (Y[p.to] or 0.5) + p.y
        local px, py = X[p.at], Y[p.at]
        if px == 0 then l = x elseif px == 1 then rt = x else cx = x end
        if py == 0 then b = y elseif py == 1 then t = y else cy = y end
    end
    if #r.pts == 0 then
        if r.scrollOf then
            local L, B, R, T = Rect(r.scrollOf, deep)
            l, t = L, T + (r.scrollOf.scroll or 0)
        else return nil end
    end
    local w, h = r.w, r.h
    if l and rt then w = rt - l end
    if b and t then h = t - b end
    if r.kind == 'text' then
        if l and rt then r.across = w else r.across = nil end
        local tw, th = Words(o)
        w = w or tw
        h = h or th
    end
    w, h = w or 0, h or 0
    if not l then l = rt and rt - w or (cx or 0) - w / 2 end
    if not b then b = t and t - h or (cy or 0) - h / 2 end
    return l, b, l + w, b + h
end
SHOT.Rect = Rect

local function Anchors(o)
    local r = o.rec
    o.ClearAllPoints = function() r.pts, r.all = {}, nil end
    o.SetAllPoints = function(_, other) r.pts, r.all = {}, other or r.parent or UIParent end
    o.SetPoint = function(_, at, a, b, c, d)
        local rel, to, x, y = nil, at, 0, 0
        if type(a) == 'table' then
            rel = a
            if type(b) == 'string' then to, x, y = b, c or 0, d or 0 else x, y = b or 0, c or 0 end
        elseif type(a) == 'number' then x, y = a, b or 0 end
        assert(x == x and y == y, 'not a number')
        r.all = nil
        local p = { at = at, rel = rel, to = to, x = x, y = y }
        for i, q in ipairs(r.pts) do if q.at == at then r.pts[i] = p return end end
        r.pts[#r.pts + 1] = p
    end
    o.SetSize = function(_, w, h)
        assert(w >= 0 and h >= 0, 'a region of less than no size')
        r.w, r.h = w > 0 and w or nil, h > 0 and h or nil
        if o.scripts and o.scripts.OnSizeChanged then o.scripts.OnSizeChanged(o, w, h) end
    end
    o.SetWidth = function(_, w) assert(w >= 0) r.w = w > 0 and w or nil end
    o.SetHeight = function(_, h) assert(h >= 0) r.h = h > 0 and h or nil end
    o.GetWidth = function() local L, _, R = Rect(o) return L and R - L or o.rec.w or 0 end
    o.GetHeight = function() local L, B, _, T = Rect(o) return L and T - B or o.rec.h or 0 end
    o.GetSize = function() return o:GetWidth(), o:GetHeight() end
    o.GetLeft = function() return (Rect(o)) end
    o.GetBottom = function() local _, B = Rect(o) return B end
    o.GetRight = function() local _, _, R = Rect(o) return R end
    o.GetTop = function() local _, _, _, T = Rect(o) return T end
    o.GetCenter = function() local L, B, R, T = Rect(o) if L then return (L + R) / 2, (B + T) / 2 end end
end
local function Alpha(o)
    local r, set = o.rec, o.SetAlpha
    o.SetAlpha = function(self, a) if set then set(self, a) end r.alpha = a end
end
local function Seen(o)
    local r, show, hide = o.rec, o.Show, o.Hide
    o.Show = function(self) r.vis = true if show then show(self) end end
    o.Hide = function(self) r.vis = false if hide then hide(self) end end
    o.IsShown = function() return r.vis end
    o.SetShown = function(self, on) if on then self:Show() else self:Hide() end end
end

local function Texture(t, parent, layer, sub)
    local r = New(t, 'texture', parent, layer, sub)
    Anchors(t) Alpha(t) Seen(t)
    r.corner = {}
    t.SetVertexOffset = function(_, i, x, y) r.corner[i] = { x, y } end
    t.GetVertexOffset = function(_, i) local at = r.corner[i] return at and at[1] or 0, at and at[2] or 0 end
    local coord, tex, ctex, vert, grad, rot, blend, lay, desat, atlas =
        t.SetTexCoord, t.SetTexture, t.SetColorTexture, t.SetVertexColor, t.SetGradient, t.SetRotation, t.SetBlendMode, t.SetDrawLayer, t.SetDesaturated, t.SetAtlas
    t.SetTexCoord = function(self, a, b, c, d, e, f, g, h)
        if coord then coord(self, a, b, c, d, e, f, g, h) end
        if e then r.uv = { a, b, c, d, e, f, g, h } else r.uv = { a, c, a, d, b, c, b, d } end      -- (ul, ll, ur, lr)
    end
    t.SetTexture = function(self, file, wrap, wrap2) if tex and file ~= nil then tex(self, file, wrap, wrap2) end r.file, r.wrap, r.flat, r.atlas = file, wrap, nil, nil end
    t.SetAtlas = function(self, name, ...) if atlas then atlas(self, name, ...) end r.file, r.atlas = nil, name end
    t.SetColorTexture = function(self, a, b, c, d) if ctex then ctex(self, a, b, c, d) end r.flat, r.file = { a, b, c, d or 1 }, nil end
    t.SetVertexColor = function(self, a, b, c, d) if vert then vert(self, a, b, c, d) end r.tint, r.grad = { a, b, c }, nil if d then r.alpha = d end end
    t.SetGradient = function(self, how, from, to) if grad then grad(self, how, from, to) end
        r.grad = { how == 'VERTICAL', from.r, from.g, from.b, from.a, to.r, to.g, to.b, to.a } end
    t.SetRotation = function(self, a) if rot then rot(self, a) end r.turn = a end
    t.SetBlendMode = function(self, m) if blend then blend(self, m) end r.add = m == 'ADD' end
    t.SetDrawLayer = function(self, l, s) if lay then lay(self, l, s or 0) end r.layer, r.sub = l, s or 0 end
    t.SetDesaturated = function(self, on) if desat then desat(self, on) end r.grey = on end
    return t
end
local function Mask(m, parent)
    local r = New(m, 'mask', parent)
    Anchors(m)
    m.SetTexture = function(_, file) r.file = file end
    m.Show, m.Hide = function() end, function() end
    return m
end
local function FontOf(r, font)
    if type(font) == 'string' then font = _G[font] or GameFontNormal end
    r.base, r.font, r.size, r.flags = font.colour or { 1, 1, 1 }, font.file, font.size, ''
    r.shadow, r.shadowColour = { font.shadow[1], font.shadow[2] }, font.shadowColour
end
local function Text(fs, parent, layer, font, sub)
    local r = New(fs, 'text', parent, layer, sub)
    Anchors(fs) Alpha(fs) Seen(fs)
    r.just = 'CENTER'
    FontOf(r, font)
    local setFont, colour, sc, so, just, wrap, max, fo, rot = fs.SetFont, fs.SetTextColor, fs.SetShadowColor, fs.SetShadowOffset, fs.SetJustifyH, fs.SetWordWrap, fs.SetMaxLines, fs.SetFontObject, fs.SetRotation
    fs.SetFont = function(self, path, size, flags) setFont(self, path, size, flags) r.font, r.size, r.flags = path, size, flags return true end
    fs.GetFont = function() return r.font, r.size, r.flags or '' end
    fs.SetTextColor = function(self, a, b, c, d) colour(self, a, b, c) r.colour = { a, b, c } if d then r.calpha = d end end
    fs.GetTextColor = function() local c = r.colour or r.base return c[1], c[2], c[3], 1 end
    fs.SetShadowColor = function(self, a, b, c, d) sc(self, a, b, c, d) r.shadowColour = { a, b, c, d or 1 } end
    fs.SetShadowOffset = function(self, x, y) so(self, x, y) r.shadow = { x, y } end
    fs.SetJustifyH = function(self, how) just(self, how) r.just = how end
    fs.SetJustifyV = function(self, how) r.justV = how end
    fs.SetWordWrap = function(self, on) wrap(self, on) r.nowrap = not on end
    fs.SetMaxLines = function(self, n) r.most = n end
    fs.SetFontObject = function(self, font) r.colour = nil FontOf(r, font) end
    fs.SetRotation = function(self, a) r.turn = a end
    fs.GetStringWidth = function() local w = r.w r.w = nil local across = r.across r.across = nil local out = Words(fs) r.w, r.across = w, across return out end
    fs.GetUnboundedStringWidth = fs.GetStringWidth
    fs.GetStringHeight = function() Rect(fs) local _, h = Words(fs) return h end
    return fs
end
local function StrokeOf(line, parent)
    local r = New(line, 'line', parent, 'ARTWORK')
    Alpha(line) Seen(line)
    r.thick = 1
    line.SetDrawLayer = function(_, l, s) r.layer, r.sub = l, s or 0 end
    local a, b, c, d = line.SetStartPoint, line.SetEndPoint, line.SetThickness, line.SetColorTexture
    line.SetStartPoint = function(self, at, rel, x, y) a(self, at, rel, x, y) r.from = { at, rel, x, y } end
    line.SetEndPoint = function(self, at, rel, x, y) b(self, at, rel, x, y) r.to = { at, rel, x, y } end
    line.SetThickness = function(self, t) c(self, t) r.thick = t end
    line.SetColorTexture = function(self, x, y, z, w) d(self, x, y, z, w) r.flat = { x, y, z, w or 1 } end
    line.SetVertexColor = function(_, x, y, z, w) r.tint = { x, y, z } if w then r.alpha = w end end
    line.SetTexture = function(_, file) r.file = file end
    return line
end
function SHOT.End(e)
    local L, B, R, T = Rect(e[2])
    return L + (R - L) * (X[e[1]] or 0.5) + e[3], B + (T - B) * (Y[e[1]] or 0.5) + e[4]
end

local function Dress(f, kind, parent, template)
    local r = New(f, 'frame', parent)
    r.frame, r.template = kind, template
    Anchors(f) Alpha(f)
    local show, hide = f.Show, f.Hide
    r.vis = true
    f.Show = function(self) r.vis = true show(self) end
    f.Hide = function(self) r.vis = false hide(self) end
    f.SetShown = function(self, on) if on then self:Show() else self:Hide() end end
    f.IsVisible = function() local g = f while g do if g.rec and not g.rec.vis then return false end g = g.rec and g.rec.parent end return true end
    f.SetFrameStrata = function(_, s) r.strata = s end
    f.GetFrameStrata = function() local g = f while g and g.rec do if g.rec.strata then return g.rec.strata end g = g.rec.parent end return 'MEDIUM' end
    f.SetFrameLevel = function(_, n) r.level = n end
    f.GetFrameLevel = function() if r.level then return r.level end return parent and parent.GetFrameLevel and parent ~= UIParent and parent:GetFrameLevel() + 1 or 1 end
    f.SetClipsChildren = function(_, on) r.clips = on end
    f.SetScale = function(_, s) r.scale = s end
    local ct, cf, cm, cl = f.CreateTexture, f.CreateFontString, f.CreateMaskTexture, f.CreateLine
    f.CreateTexture = function(self, name, layer, inherits, sub) return Texture(ct(self, name, layer, inherits, sub), f, layer, sub) end
    f.CreateFontString = function(self, name, layer, font, sub) return Text(cf(self, name, layer, font or 'GameFontNormal', sub), f, layer, font or 'GameFontNormal', sub) end
    f.CreateMaskTexture = function(self) return Mask(cm(self), f) end
    f.CreateLine = function(self) return StrokeOf(cl(self), f) end
end
-- (what the game's templates would lay over again: done once they are)
local function Dressed(f, kind)
    local r = f.rec
    local child = f.SetScrollChild
    if kind == 'ScrollFrame' then
        r.clips = true
        f.scroll = f.scroll or 0
        f.SetScrollChild = function(self, c) if child then child(self, c) end self.child = c c.rec.scrollOf = f c.rec.parent = f end
        f.GetVerticalScrollRange = function(self) return self.child and math.max(0, self.child:GetHeight() - self:GetHeight()) or 0 end
        f.GetVerticalScroll = function(self) return self.scroll end
        f.SetVerticalScroll = function(self, y) self.scroll = math.max(0, y) end
    end
    for _, what in ipairs({ 'Normal', 'Pushed', 'Highlight' }) do
        f['Set' .. what .. 'Texture'] = function(self, file)
            local t = f['the' .. what] or f:CreateTexture(nil, what == 'Highlight' and 'HIGHLIGHT' or 'ARTWORK')
            f['the' .. what] = t
            t:SetAllPoints(f) t:SetTexture(file)
            if what ~= 'Normal' then t:Hide() end
        end
        local was = f['Get' .. what .. 'Texture']
        f['Get' .. what .. 'Texture'] = function(self) return was and was(self) or f['the' .. what] end
    end
    local setText = f.SetText
    f.SetText = function(self, text) self.text = text if setText then setText(self, text) end
        if kind == 'Button' or kind == 'EditBox' then
            if not f.label then
                f.label = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
                f.label:SetPoint(kind == 'EditBox' and 'LEFT' or 'CENTER', f, kind == 'EditBox' and 'LEFT' or 'CENTER', 0, 0)
            end
            f.label:SetText(text)
        end end
    f.GetFontString = function() return f.label end
    f.GetTextWidth = function() return f.label and f.label:GetStringWidth() or 0 end
    f.SetNormalFontObject = function(_, font) if not f.label then f:SetText(f.text or '') end f.label:SetFontObject(font) r.fitted = true end
    f.SetHighlightFontObject, f.SetDisabledFontObject = function() end, function() end
    f.SetCreature = function(_, id) r.model = id end
    f.GetModelFileID = function() return r.model and 1 or nil end
    for _, fn in ipairs({ 'SetUnit', 'SetFacing', 'SetCamDistanceScale', 'SetPortraitZoom', 'SetPosition', 'ClearModel', 'SetModelAlpha' }) do f[fn] = f[fn] or function() end end
end
local before = CreateFrame
function CreateFrame(kind, name, parent, template)
    local early = SHOT.dress
    local kept = STUB.templates[template or '']
    -- (the template's own pictures are made once the frame has its record)
    if kept then STUB.templates[template] = nil end
    local f = before(kind, name, parent, template)
    if kept then STUB.templates[template] = kept end
    Dress(f, kind, parent, template)
    if kept then kept(f) end
    Dressed(f, kind)
    if template == 'UIPanelButtonTemplate' then f.rec.red = true end
    return f
end
-- the game's fonts, as things that can be asked and copied
local function Font(name, file, size, colour)
    local f = { name = name, file = file, size = size, colour = colour, shadow = { 1, -1 }, shadowColour = { 0, 0, 0, 1 } }
    f.GetFont = function() return f.file, f.size, '' end
    f.SetFont = function(_, file, size) assert(file and size) f.file, f.size = file, size return true end
    f.CopyFontObject = function(_, other) f.file, f.size, f.shadow, f.shadowColour = other.file, other.size, other.shadow, other.shadowColour end
    f.SetTextColor = function(_, a, b, c) f.colour = { a, b, c } end
    f.SetShadowColor = function(_, a, b, c, d) f.shadowColour = { a, b, c, d or 1 } end
    f.SetShadowOffset = function(_, x, y) f.shadow = { x, y } end
    _G[name] = f
    return f
end
for name, size in pairs({ GameFontNormal = 12, GameFontHighlight = 12, GameFontDisable = 12, GameFontNormalSmall = 10, GameFontHighlightSmall = 10,
    GameFontDisableSmall = 10, GameFontNormalLarge = 16, GameFontHighlightLarge = 16, GameFontNormalHuge = 20, NumberFontNormal = 14 }) do
    Font(name, 'Fonts\\FRIZQT__.TTF', size, COLOURS[name] or { 1, 1, 1 })
end
Font('QuestTitleFont', 'Fonts\\MORPHEUS.TTF', 18, { 0, 0, 0 }).shadow = { 0, 0 }
Font('QuestFont', 'Fonts\\FRIZQT__.TTF', 13, { 0, 0, 0 }).shadow = { 0, 0 }
function CreateFont(name) return Font(name, 'Fonts\\FRIZQT__.TTF', 12, { 1, 1, 1 }) end
UIParent.GetWidth, UIParent.GetHeight = function() return SHOT.W end, function() return SHOT.H end
UIParent.GetCenter = function() return SHOT.W / 2, SHOT.H / 2 end
UIParent.GetEffectiveScale = function() return 1 end
do local ct = UIParent.CreateTexture function UIParent:CreateTexture(n, l, i, s) return Texture(ct(self, n, l, i, s), UIParent, l, s) end end
GetScreenWidth, GetScreenHeight = function() return SHOT.W end, function() return SHOT.H end

local STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
local LAYER = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4, HIGHLIGHT = 5 }
-- Everything on the screen now, as a list for the drawing: each with its key to sort by.
function SHOT.Scene()
    local out = {}
    for i = 1, SHOT.n do
        local o = SHOT.all[i]
        local r = o.rec
        local frame = r.kind == 'frame' and o or r.parent
        if r.vis and r.kind ~= 'mask' and frame and (r.kind ~= 'frame' or r.model or r.red or r.frame == 'EditBox') and r.layer ~= 'HIGHLIGHT' then
            local alpha, shown, g = r.kind == 'frame' and 1 or (r.alpha or 1), true, frame
            local cl, cb, cr, ct = 0, 0, SHOT.W, SHOT.H
            while g and g ~= UIParent do
                local q = g.rec
                if not q then break end
                if not q.vis then shown = false break end
                alpha = alpha * (q.alpha or 1)
                if q.clips and g ~= o then
                    local L, B, R, T = Rect(g)
                    if L then cl, cb, cr, ct = math.max(cl, L), math.max(cb, B), math.min(cr, R), math.min(ct, T) end
                end
                g = q.parent
            end
            if shown and alpha > 0.002 and cr > cl and ct > cb then
                local L, B, R, T
                if r.kind ~= 'line' then L, B, R, T = Rect(o) else L, B, R, T = 0, 0, 1, 1 end
                if L then
                    local e = { o = r, kind = r.kind, alpha = alpha, L = L, B = B, R = R, T = T, cl = cl, cb = cb, cr = cr, ct = ct,
                        key = (STRATA[frame:GetFrameStrata()] or 3) * 1e9 + frame:GetFrameLevel() * 1e6
                            + (r.kind == 'frame' and 0 or (LAYER[r.layer] or 3) * 1e3 + (r.sub + 8) * 10 + (r.kind == 'text' and 5 or 0)),
                        order = r.order, text = o.text, enabled = o.enabled }
                    if r.kind == 'line' and r.from and r.to then
                        e.x1, e.y1 = SHOT.End(r.from)
                        e.x2, e.y2 = SHOT.End(r.to)
                    end
                    if o.masks then
                        e.masks = {}
                        for m in pairs(o.masks) do
                            local a, b, c, d = Rect(m)
                            if a then e.masks[#e.masks + 1] = { a, b, c, d, m.rec.file } end
                        end
                    end
                    out[#out + 1] = e
                end
            end
        end
    end
    return out
end
"""

# ---------------------------------------------------------------- words
FONTS = {"morpheus": ["/usr/share/fonts/truetype/crosextra/Caladea-BoldItalic.ttf", "DejaVuSerif-Bold.ttf"],
         "frizqt": ["/usr/share/fonts/truetype/crosextra/Caladea-Bold.ttf", "georgiab.ttf", "DejaVuSerif-Bold.ttf"],
         "arialn": ["/usr/share/fonts/truetype/liberation/LiberationSansNarrow-Bold.ttf", "arialnb.ttf", "DejaVuSans-Bold.ttf"]}
_fonts = {}


def font_of(path, px):
    name = os.path.basename(str(path).replace("\\", "/")).lower().split(".")[0].strip("_")
    kind = next((k for k in FONTS if name.startswith(k)), "frizqt")
    key = (kind, max(4, round(px * 4) / 4))
    if key not in _fonts:
        for one in FONTS[kind]:
            try:
                _fonts[key] = ImageFont.truetype(one, key[1])
                break
            except OSError:
                continue
        else:
            _fonts[key] = ImageFont.load_default(key[1])
    return _fonts[key]


def runs(text, base):
    """A text with the game's color marks: lines, each a list of (words, color)."""
    text = re.sub(r"\|T.*?\|t|\|A.*?\|a", "#", text).replace("|n", "\n")
    text = re.sub(r"\|H.*?\|h(.*?)\|h", r"\1", text)
    lines, colour = [[]], base
    for part in re.split(r"(\|c[0-9a-fA-F]{8}|\|r|\n)", text):
        if part == "\n":
            lines.append([])
        elif part == "|r":
            colour = base
        elif part.startswith("|c") and len(part) == 10:
            colour = tuple(int(part[4 + i:6 + i], 16) / 255 for i in (0, 2, 4))
        elif part:
            lines[-1].append((part, colour))
    return lines


def wrapped(text, base, font, wide, nowrap, most):
    """Its lines as they are broken at `wide` pixels (0: not broken), and each line's width."""
    out = []
    for line in runs(text, base):
        if not wide or nowrap:
            w = sum(font.getlength(s) for s, _ in line)
            if wide and w > wide + 0.5:             # (cut short with dots, as the game does)
                cut, used = [], font.getlength("...")
                for s, c in line:
                    keep = ""
                    for ch in s:
                        if used + font.getlength(keep + ch) > wide:
                            break
                        keep += ch
                    used += font.getlength(keep)
                    cut.append((keep, c))
                    if keep != s:
                        cut.append(("...", c))
                        break
                line, w = cut, wide
            out.append((line, w))
            continue
        now, used = [], 0.0
        for s, c in line:
            for word in re.findall(r"\s*\S+|\s+", s):
                w = font.getlength(word)
                if now and used + w > wide + 0.5:
                    out.append((now, used))
                    word = word.lstrip()
                    now, used, w = [], 0.0, font.getlength(word)
                now.append((word, c))
                used += w
        out.append((now, used))
    if most and len(out) > most:
        out = out[:most]
    return out


def measure(text, path, size, wide, nowrap, most):
    font = font_of(path, size * 4)                  # (measured large: fractions of a point count)
    lines = wrapped(text, (1, 1, 1), font, (wide or 0) * 4, nowrap, int(most or 0))
    return max((w for _, w in lines), default=0) / 4, len(lines) * size * 1.12


# ---------------------------------------------------------------- pictures
_pics = {}
_flat = np.ones((1, 1, 4), np.float32)


def picture(file):
    """One of the addon's own pictures as its row of smaller and smaller copies, or None where it is the game's."""
    if file in _pics:
        return _pics[file]
    out = None
    name = str(file).replace("/", "\\")
    if name.lower().endswith("white8x8"):
        out = [_flat]
    elif name.lower().startswith("interface\\addons\\"):
        path = os.path.join(rig.ADDONS, *name.split("\\")[2:])
        for ending in ("", ".blp", ".tga"):
            if os.path.isfile(path + ending):
                a = read_blp(path + ending) if (path + ending).endswith(".blp") else np.asarray(Image.open(path + ending).convert("RGBA"))
                if isinstance(a, tuple):
                    a = a[0]
                a = np.asarray(a, np.float32) / 255
                out = [a]
                while min(a.shape[:2]) > 1:
                    a = (a[0::2, 0::2] + a[1::2, 0::2] + a[0::2, 1::2] + a[1::2, 1::2]) / 4
                    out.append(a)
                break
        else:
            raise FileNotFoundError(path)
    _pics[file] = out
    return out


# The game's own pictures that a city's, a dungeon's or a building's map is made of are not here. So that such
# a map can be looked at, each has a stand-in: a room is a patch of floor with a dark edge, see-through round
# it, as the game's pictures of rooms are; a piece of ground or of a city's map is a plain mottled square.
_stood = {}


def stood(file, kind):
    if (file, kind) in _stood:
        return _stood[(file, kind)]
    n = 64
    rng = np.random.default_rng(int(file))
    y, x = np.mgrid[0:n, 0:n] / (n - 1.0) * 2 - 1
    grain = rng.normal(0, 0.05, (n // 8, n // 8)).repeat(8, 0).repeat(8, 1) + rng.normal(0, 0.02, (n, n))
    a = np.ones((n, n, 4), np.float32)
    if kind == "room":
        base = np.array([[0.46, 0.41, 0.35], [0.40, 0.40, 0.42], [0.50, 0.40, 0.29], [0.38, 0.42, 0.36]][int(rng.integers(4))])
        power = float(rng.uniform(4, 9))                   # (from a rounded room to a square one)
        edge = (np.abs(x) ** power + np.abs(y) ** power) ** (1 / power)
        a[..., :3] = base + grain[..., None]
        a[..., :3][edge > 0.80] *= 0.45
        a[..., 3] = np.clip((0.94 - edge) * n / 4, 0, 1)
    else:
        base = np.array([0.30, 0.33, 0.20]) if kind == "ground" else np.array([0.72, 0.63, 0.46])
        a[..., :3] = base + grain[..., None]
    a = np.clip(a, 0, 1)
    out = [a]
    while a.shape[0] > 1:
        a = (a[0::2, 0::2] + a[1::2, 0::2] + a[0::2, 1::2] + a[1::2, 1::2]) / 4
        out.append(a)
    _stood[(file, kind)] = out
    return out


def sample(mips, u, v, texels, wrap):
    level = min(len(mips) - 1, max(0, int(round(math.log2(max(1.0, texels))))))
    a = mips[level]
    h, w = a.shape[:2]
    if h == 1 and w == 1:
        return np.broadcast_to(a[0, 0], u.shape + (4,)).copy()
    x, y = u * w - 0.5, v * h - 0.5
    x0, y0 = np.floor(x).astype(np.int32), np.floor(y).astype(np.int32)
    fx, fy = (x - x0)[..., None], (y - y0)[..., None]
    if wrap:
        xa, xb, ya, yb = x0 % w, (x0 + 1) % w, y0 % h, (y0 + 1) % h
    else:
        xa, xb, ya, yb = np.clip(x0, 0, w - 1), np.clip(x0 + 1, 0, w - 1), np.clip(y0, 0, h - 1), np.clip(y0 + 1, 0, h - 1)
    return (a[ya, xa] * (1 - fx) + a[ya, xb] * fx) * (1 - fy) + (a[yb, xa] * (1 - fx) + a[yb, xb] * fx) * fy


class Canvas:
    def __init__(self, w, h, scale):
        self.w, self.h, self.k = w, h, scale
        self.a = np.zeros((h, w, 3), np.float32)
        y = np.linspace(0, 1, h)[:, None, None]
        self.a[:] = np.array([0.30, 0.36, 0.30]) * (1 - y) + np.array([0.16, 0.20, 0.14]) * y      # (a dim out-of-doors behind it)
        self.missing = {}
        self.flat = {}                     # (while a flat map is up: the game's pictures it is made of, and of what kind)

    def lay(self, x0, y0, rgb, alpha, add):
        h, w = alpha.shape
        part = self.a[y0:y0 + h, x0:x0 + w]
        a = alpha[..., None]
        part[:] = np.minimum(1, part + rgb * a) if add else part * (1 - a) + rgb * a

    def quad(self, pts, uv, colour, alpha, clip, mips, wrap, add, grey, grad, masks):
        """pts: ul, ll, ur, lr in pixels (y down); uv the same; drawn as two triangles, as the game does."""
        k = self.k
        p = np.array(pts, np.float64)
        x0, y0 = max(int(math.floor(p[:, 0].min())), int(round(clip[0]))), max(int(math.floor(p[:, 1].min())), int(round(clip[1])))
        x1, y1 = min(int(math.ceil(p[:, 0].max())), int(round(clip[2]))), min(int(math.ceil(p[:, 1].max())), int(round(clip[3])))
        x0, y0, x1, y1 = max(0, x0), max(0, y0), min(self.w, x1), min(self.h, y1)
        if x1 <= x0 or y1 <= y0:
            return
        X, Y = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
        T = np.array([[0, 0], [0, 1], [1, 0], [1, 1]], np.float64)
        hit = np.zeros(X.shape, bool)
        S, R = np.zeros(X.shape), np.zeros(X.shape)       # (across and down the picture, 0 to 1)
        U, V = np.zeros(X.shape), np.zeros(X.shape)
        uvs = np.array(uv, np.float64).reshape(4, 2)
        area = 0.0
        for tri in ((0, 1, 2), (3, 2, 1)):
            (ax, ay), (bx, by), (cx, cy) = p[list(tri)]
            d = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
            if abs(d) < 1e-9:
                continue
            area += abs(d) / 2
            l1 = ((by - cy) * (X - cx) + (cx - bx) * (Y - cy)) / d
            l2 = ((cy - ay) * (X - cx) + (ax - cx) * (Y - cy)) / d
            l3 = 1 - l1 - l2
            m = (l1 >= -1e-9) & (l2 >= -1e-9) & (l3 >= -1e-9) & ~hit
            hit |= m
            for A, src in ((S, T[:, 0]), (R, T[:, 1]), (U, uvs[:, 0]), (V, uvs[:, 1])):
                A[m] = l1[m] * src[tri[0]] + l2[m] * src[tri[1]] + l3[m] * src[tri[2]]
        if not hit.any():
            return
        if mips is None:
            px = np.ones(X.shape + (4,), np.float32)
        else:
            mh, mw = mips[0].shape[:2]
            e, f = uvs[2] - uvs[0], uvs[1] - uvs[0]
            tex = abs((e[0] * mw) * (f[1] * mh) - (e[1] * mh) * (f[0] * mw))
            px = sample(mips, U, V, math.sqrt(max(tex, 1e-9) / max(area, 1e-9)), wrap)
        rgb, a = px[..., :3], px[..., 3] * alpha * hit
        if grey:
            rgb = np.repeat((rgb @ np.array([0.30, 0.59, 0.11], np.float32))[..., None], 3, -1)
        if grad:
            t = (1 - R) if grad[0] else S
            lo, hi = np.array(grad[1:5]), np.array(grad[5:9])
            g = lo + (hi - lo) * t[..., None]
            rgb, a = rgb * g[..., :3], a * g[..., 3]
        else:
            rgb = rgb * np.array(colour, np.float32)
        for (ml, mt, mr, mb, file) in masks or ():
            u, v = (X - ml) / max(1e-6, mr - ml), (Y - mt) / max(1e-6, mb - mt)
            if str(file).lower().endswith("temporaryportraitalphamask") or "portraitalphamask" in str(file).lower():
                d = np.hypot(u - 0.5, v - 0.5)
                a = a * np.clip((0.5 - d) * (mr - ml) + 0.5, 0, 1)
            else:
                pic = picture(file)
                if pic is not None:
                    a = a * sample(pic, u, v, pic[0].shape[1] / max(1, mr - ml), False)[..., 3] * ((u >= 0) & (u <= 1) & (v >= 0) & (v <= 1))
        self.lay(x0, y0, rgb.astype(np.float32), a.astype(np.float32), add)

    def image(self, im, cx, cy, clip, alpha):
        """A small RGBA image laid with its middle at cx, cy."""
        x, y = int(round(cx - im.width / 2)), int(round(cy - im.height / 2))
        L, T = max(0, int(round(clip[0])), x), max(0, int(round(clip[1])), y)
        R, B = min(self.w, int(round(clip[2])), x + im.width), min(self.h, int(round(clip[3])), y + im.height)
        if R <= L or B <= T:
            return
        a = np.asarray(im, np.float32)[T - y:B - y, L - x:R - x] / 255
        self.lay(L, T, a[..., :3], a[..., 3] * alpha, False)

    def words(self, e, rect, clip, alpha):
        r = e.o
        text = e.text
        if not text:
            return
        k = self.k
        L, T, R, B = rect
        font = font_of(r.font, (r.size or 12) * k)
        base = tuple((r.colour or r.base).values())
        lines = wrapped(text, base, font, (r.w or r.across or 0) * k, bool(r.nowrap), int(r.most or 0))
        high = (r.size or 12) * 1.12 * k
        wide = max(R - L, max(w for _, w in lines), 1)
        pad = 6
        im = Image.new("RGBA", (int(wide) + 2 * pad + 2, int(high * len(lines)) + 2 * pad + 2), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        flags = str(r.flags or "")
        shadow = list(r.shadow.values())
        sc = list(r.shadowColour.values())
        stroke = 2 if "THICK" in flags else 1 if "OUTLINE" in flags else 0

        def at(dx, dy, one=None):
            for i, (line, w) in enumerate(lines):
                x = pad + (0 if r.just == "LEFT" else wide - w if r.just == "RIGHT" else (wide - w) / 2) + dx
                y = pad + i * high + dy
                for s, c in line:
                    c = one or c
                    d.text((x, y), s, font=font, fill=tuple(int(round(255 * max(0, min(1, q)))) for q in c[:3]) + (255,),
                           stroke_width=int(round(stroke * k)) if one is None else 0, stroke_fill=(0, 0, 0, 255))
                    x += font.getlength(s)
        if shadow[0] or shadow[1]:
            at(shadow[0] * k, -shadow[1] * k, sc[:3])
        at(0, 0)
        if r.turn:
            im = im.rotate(math.degrees(r.turn), expand=True, resample=Image.BICUBIC)
        free = (B - T) - high * len(lines)
        cy = (T + B) / 2 if r.justV != "TOP" or free <= 0 else T + high * len(lines) / 2
        cx = (L + R) / 2 if (R - L) >= wide - 1 else (L + wide / 2 if r.just == "LEFT" else R - wide / 2 if r.just == "RIGHT" else (L + R) / 2)
        self.image(im, cx, cy, clip, alpha * (r.calpha or 1))

    def stand_in(self, name, rect, clip, alpha, round_one=False):
        """Something of the game's: a grey box (or disc) with a line round it."""
        L, T, R, B = rect
        w, h = max(1, int(round(R - L))), max(1, int(round(B - T)))
        if w > 4000 or h > 4000:
            return
        im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        (d.ellipse if round_one else d.rectangle)((0, 0, w - 1, h - 1), fill=(120, 116, 108, 235), outline=(30, 28, 26, 255))
        self.image(im, (L + R) / 2, (T + B) / 2, clip, alpha)
        self.missing[name] = self.missing.get(name, 0) + 1

    def draw(self, scene):
        k, H = self.k, self.h
        todo = sorted(scene.values(), key=lambda e: (e.key, e.order))
        for e in todo:
            r = e.o
            rect = (e.L * k, H - e.T * k, e.R * k, H - e.B * k)
            clip = (e.cl * k, H - e.ct * k, e.cr * k, H - e.cb * k)
            if e.kind == "text":
                self.words(e, rect, clip, e.alpha)
                continue
            if e.kind == "frame":
                if r.red and not r.fitted:
                    self.quad([(rect[0], rect[1]), (rect[0], rect[3]), (rect[2], rect[1]), (rect[2], rect[3])], (0, 0, 0, 1, 1, 0, 1, 1),
                              (0.45, 0.08, 0.05) if e.enabled else (0.25, 0.25, 0.25), e.alpha, clip, None, False, False, False, None, None)
                elif r.model:
                    self.stand_in("a creature's model", rect, clip, e.alpha, True)
                elif r.frame == "EditBox":
                    self.quad([(rect[0], rect[1]), (rect[0], rect[3]), (rect[2], rect[1]), (rect[2], rect[3])], (0, 0, 0, 1, 1, 0, 1, 1),
                              (0.05, 0.05, 0.06), e.alpha, clip, None, False, False, False, None, None)
                continue
            tint = tuple(r.tint.values()) if r.tint else (1, 1, 1)
            alpha = e.alpha
            if e.kind == "line":
                if e.x1 is None:
                    continue
                x1, y1, x2, y2 = e.x1 * k, H - e.y1 * k, e.x2 * k, H - e.y2 * k
                n = math.hypot(x2 - x1, y2 - y1)
                if n < 1e-6:
                    continue
                t = max(1.0, r.thick * k) / 2
                nx, ny = -(y2 - y1) / n * t, (x2 - x1) / n * t
                f = list(r.flat.values()) if r.flat else [1, 1, 1, 1]
                self.quad([(x1 + nx, y1 + ny), (x1 - nx, y1 - ny), (x2 + nx, y2 + ny), (x2 - nx, y2 - ny)], (0, 0, 0, 1, 1, 0, 1, 1),
                          [a * b for a, b in zip(f, tint)], alpha * f[3], clip, None, False, False, False, None, None)
                continue
            pts = [[rect[0], rect[1]], [rect[0], rect[3]], [rect[2], rect[1]], [rect[2], rect[3]]]
            if r.turn:
                cx, cy, c, s = (rect[0] + rect[2]) / 2, (rect[1] + rect[3]) / 2, math.cos(r.turn), math.sin(r.turn)
                pts = [[cx + (x - cx) * c + (y - cy) * s, cy - (x - cx) * s + (y - cy) * c] for x, y in pts]
            for i, off in r.corner.items():
                pts[i - 1][0] += off[1] * k
                pts[i - 1][1] -= off[2] * k
            colour, mips = tint, None
            if r.flat:
                f = list(r.flat.values())
                colour, alpha = [a * b for a, b in zip(f, tint)], alpha * f[3]
            elif r.atlas or r.file is None or isinstance(r.file, (int, float)):
                if r.atlas:
                    self.stand_in("atlas " + str(r.atlas), rect, clip, alpha)
                elif r.file is not None:
                    self.missing["the game's picture by number"] = self.missing.get("the game's picture by number", 0) + 1
                    if r.file in self.flat:
                        mips = stood(r.file, self.flat[r.file])
                if mips is None:
                    continue
            else:
                mips = picture(r.file)
                if mips is None:
                    if "minimaparrow" in r.file.lower():
                        cx, cy, n = (rect[0] + rect[2]) / 2, (rect[1] + rect[3]) / 2, (rect[2] - rect[0]) / 2 * 0.62
                        a = r.turn or 0
                        spot = lambda ang, d: (cx - math.sin(a + ang) * d, cy - math.cos(a + ang) * d)
                        im = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
                        ImageDraw.Draw(im).polygon([spot(0, n), spot(2.5, n), spot(math.pi, n * 0.4), spot(-2.5, n)], fill=(255, 226, 60, 255), outline=(60, 40, 0, 255))
                        self.image(im, self.w / 2, self.h / 2, clip, alpha)
                    else:
                        self.stand_in(r.file, rect, clip, alpha)
                    continue
            uv = list(r.uv.values()) if r.uv else [0, 0, 0, 1, 1, 0, 1, 1]
            masks = [(m[1] * k, H - m[4] * k, m[3] * k, H - m[2] * k, m[5]) for m in e.masks.values()] if e.masks else None
            self.quad(pts, uv, colour, alpha, clip, mips, bool(r.wrap), bool(r.add), bool(r.grey), list(r.grad.values()) if r.grad else None, masks)


# ---------------------------------------------------------------- the game, and the player in it
WORLD = r"""
WorldMapFrame.BorderFrame:Hide()          -- (the game's map is shut)
local function Entity(rows)
    return setmetatable({}, { __index = function(_, field) return function(id) local row = rows[id]; return row and row[field] end end })
end
SHOT.quests, SHOT.npcs, SHOT.items = {}, {}, {}
local Quest = Entity(SHOT.quests)
Quest.GetAllIds = function() local ids = {} for id in pairs(SHOT.quests) do ids[#ids + 1] = id end table.sort(ids) return ids end
LibQuestieDB = { RequireContract = function() return true end, Quest = Quest, Npc = Entity(SHOT.npcs), Item = Entity(SHOT.items), Object = Entity({}),
    Support = { Get = function() return { private = { areaIdToUiMapId = { [17] = 1413 } } } end } }
STUB.hour, STUB.level = 12, 16
STUB.mapLevels = { [1411] = { 1, 10 }, [1412] = { 1, 10 }, [1413] = { 10, 25 }, [1438] = { 1, 10 }, [1439] = { 10, 20 }, [1440] = { 18, 30 }, [1442] = { 15, 27 },
    [1443] = { 30, 40 }, [1441] = { 25, 35 }, [1445] = { 35, 45 }, [1446] = { 40, 50 }, [1444] = { 40, 50 }, [1447] = { 45, 55 }, [1448] = { 48, 55 }, [1449] = { 48, 55 },
    [1450] = { 55, 60 }, [1451] = { 55, 60 }, [1452] = { 53, 60 }, [1420] = { 1, 10 }, [1421] = { 10, 20 }, [1424] = { 20, 30 }, [1417] = { 30, 40 }, [1426] = { 1, 10 },
    [1429] = { 1, 10 }, [1432] = { 10, 20 }, [1433] = { 15, 25 }, [1434] = { 30, 45 }, [1436] = { 10, 20 }, [1437] = { 20, 30 } }
do
    local names = { [1411] = 'Durotar', [1412] = 'Mulgore', [1438] = 'Teldrassil', [1439] = 'Darkshore', [1440] = 'Ashenvale', [1441] = 'Thousand Needles',
        [1442] = 'Stonetalon Mountains', [1443] = 'Desolace', [1444] = 'Feralas', [1445] = 'Dustwallow Marsh', [1446] = 'Tanaris', [1447] = 'Azshara', [1448] = 'Felwood',
        [1449] = "Un'Goro Crater", [1450] = 'Moonglade', [1451] = 'Silithus', [1452] = 'Winterspring', [1420] = 'Tirisfal Glades', [1421] = 'Silverpine Forest',
        [1424] = 'Hillsbrad Foothills', [1417] = 'Arathi Highlands', [1426] = 'Dun Morogh', [1429] = 'Elwynn Forest', [1432] = 'Loch Modan', [1433] = 'Redridge Mountains',
        [1434] = 'Stranglethorn Vale', [1436] = 'Westfall', [1437] = 'Wetlands' }
    local info = C_Map.GetMapInfo
    C_Map.GetMapInfo = function(id) local i = info(id) if type(i) == 'table' and not i.name then i.name = names[id] end return i end
end
C_QuestLog.GetSelectedQuest = function() return STUB.selected or 0 end
C_QuestLog.SetSelectedQuest = function(id) STUB.selected = id end
C_QuestLog.CanAbandonQuest = function() return true end
C_QuestLog.IsPushableQuest = function() return true end
C_QuestLog.GetSuggestedGroupSize = function() return 0 end
C_QuestLog.SetAbandonQuest, C_QuestLog.AbandonQuest = function() end, function() end
C_QuestLog.GetAbandonQuestItems = function() return {} end
GetQuestLogQuestText = function()
    return 'The raptors that prowl the hills south of the Crossroads have grown bold. Three caravans were stripped to the axles this month, and the drivers will not go out again until something is done.\n\nThin their numbers, and bring back what you can of the stolen goods.',
        'Slay the raptors south of the Crossroads and return to Gazrog.'
end
GetNumQuestLogChoices, GetNumQuestLogRewards = function() return 2 end, function() return 1 end
GetQuestLogChoiceInfo = function(i) return ({ 'Raptor Hide Belt', 'Raptor Hide Harness' })[i], 'Interface\\Icons\\INV_Misc_QuestionMark', 1, 2, true, 6000 + i end
GetQuestLogRewardInfo = function() return 'Healing Potion', 'Interface\\Icons\\INV_Misc_QuestionMark', 5, 1, true, 929 end
GetQuestLogRewardMoney, GetQuestLogRewardXP = function() return 1200 end, function() return 1450 end
-- a full quest log of the Barrens: { name, level, places (a share of the zone's map), what is asked }
local LOG = {
    { 'Raptor Thieves', 13, { { 47, 40 }, { 49, 41 }, { 51, 43 }, { 53, 40 }, { 50, 38 } }, 'Raptor Head: 4/12' },
    { 'Plainstrider Menace', 11, { { 50, 33 }, { 52, 32 }, { 48, 34 }, { 46, 33 } }, 'Plainstrider Beak: 7/7', true },
    { 'The Zhevra', 14, { { 56, 36 }, { 58, 37 }, { 57, 33 }, { 60, 35 } }, 'Zhevra Hooves: 1/4' },
    { 'Prowlers of the Barrens', 15, { { 40, 35 }, { 42, 37 }, { 39, 38 }, { 41, 33 } }, 'Prowler Claws: 0/7' },
    { 'Centaur Bracers', 16, { { 44, 24 }, { 46, 23 }, { 45, 21 } }, 'Centaur Bracers: 3/15' },
    { 'Kolkar Leaders', 17, { { 43, 23 }, { 42, 26 } }, 'Kolkar Leader slain: 0/1' },
    { 'Stolen Booty', 15, { { 62, 48 }, { 64, 49 }, { 63, 46 } }, 'Shipment of Boots: 1/1', true },
    { 'Southsea Freebooters', 14, { { 63, 45 }, { 65, 47 }, { 61, 47 } }, 'Southsea Brigand slain: 6/12' },
    { 'Harpy Raiders', 18, { { 39, 14 }, { 41, 13 }, { 38, 16 } }, 'Witchwing Talon: 2/8' },
    { 'Echeyakee', 16, { { 55, 18 } }, 'Echeyakee\'s Hide: 0/1' },
    { 'Lost in Battle', 14, { { 49, 50 } }, 'Find Mankrik\'s wife' },
    { 'Tribes at War', 19, { { 51, 54 }, { 53, 55 }, { 52, 52 } }, 'Bristleback Quilboar Tusk: 11/60' },
}
STUB.questOrder = {}
for i, q in ipairs(LOG) do
    local id = STUB.questIds and STUB.questIds[q[1]] or 800 + i      -- (their real numbers with the real QuestieDB: globe_world.py)
    local spots = {}
    for j, s in ipairs(q[3]) do for a = 0, 2 do spots[#spots + 1] = { s[1] + 0.5 * a, s[2] + 0.4 * (a % 2) } end end
    SHOT.npcs[2000 + i] = { name = q[1], spawns = { [17] = spots }, minLevel = q[2], maxLevel = q[2] + 1 }
    SHOT.quests[id] = { name = q[1], objectives = { { { 2000 + i } } }, startedBy = { { 3000 } }, finishedBy = { { 3000 } } }
    local wx, wy = 1612.49 - q[3][1][2] / 100 * 6756.24, 2622.92 - q[3][1][1] / 100 * 10133.33
    STUB.QuestAt(id, q[1], 1, wx, wy)
    STUB.quests[id].objectives = { { text = q[4], type = 'monster', finished = q[5] or false } }
    STUB.quests[id].done = q[5] or false
    STUB.quests[id].level = q[2]
    STUB.questOrder[i] = id
end
SHOT.npcs[3000] = { name = 'Gazrog', spawns = { [17] = { { 51.9, 30.3 } } } }
local info = C_QuestLog.GetInfo
C_QuestLog.GetInfo = function(i) local q = info(i) if q and q.questID then q.level = STUB.quests[q.questID].level q.difficultyLevel = q.level end return q end
STUB.watched = { STUB.questOrder[1], STUB.questOrder[3], STUB.questOrder[5] }
"""
# what Routes (Thread) leads to: the first quest, along a trail
FOLLOWED = """
STUB.trailList = { { follow = true, alpha = 0.95, last = { map = 1, x = -1300, y = -2560 }, pieces = {
    { map = 1, how = 'walk', r = 1, g = 0.8, b = 0.2, alpha = 0.95, points = { { -442, -2598 }, { -700, -2700 }, { -980, -2620 }, { -1300, -2560 } } } } } }
do
    local map, x, y = PatchwerkForever.Guides.QuestPlace(STUB.questOrder[1])
    local last = STUB.trailList[1].pieces[1].points
    last[#last] = { x, y }
end
PatchwerkForever.Trails:Changed()
PatchwerkForever.Following:Set({ kind = 'quest', quest = STUB.questOrder[1], key = 'quest::' .. STUB.questOrder[1] })
PatchwerkForever.Following:SetTravel('Walk (2 min)')
"""
STANDS = (1, -442.0, -2598.0)          # the Crossroads, where the player stands


class Game:
    """The base and the globe, running, with the recorder under them."""

    def __init__(self, w=1920, h=1080, before=""):
        lua = self.lua = LuaRuntime(unpack_returned_tuples=True)
        lua.globals().SHOT_measure = measure
        lua.execute(open(os.path.join(HERE, "wowstub.lua"), encoding="utf-8").read())
        for part in (rig.MORE, rig.MENUS, rig.KNOWN, rig.NEWER, RECORD):
            lua.execute(part)
        self.k = h / 768
        self.w, self.h = w, h
        lua.globals().SHOT.W, lua.globals().SHOT.H = w / self.k, 768
        meta = {}
        for addon in (rig.BASE, rig.GLOBE):
            meta[addon] = {}
            for line in open(os.path.join(rig.ADDONS, addon, addon + ".toc"), encoding="utf-8"):
                if line.startswith("## ") and ":" in line:
                    key, value = line[3:].split(":", 1)
                    meta[addon][key.strip()] = value.strip()
        lua.globals().C_AddOns.GetAddOnMetadata = lambda name, field: meta.get(name, {}).get(field)
        lua.execute("tinsert = table.insert; print = function(...) STUB.messages[#STUB.messages + 1] = tostring((...)) end")
        # (a voice for the game's Text to Speech, as Windows and macOS have; it says nothing here)
        lua.execute("C_VoiceChat = { GetTtsVoices = function() return { { voiceID = 0 } } end, SpeakText = function() end, StopSpeakingText = function() end }")
        load = lua.eval("function(code, name, addon, ns) return assert(loadstring(code, name))(addon, ns) end")
        self.stub, self.G = lua.globals().STUB, lua.globals()
        lua.execute(before or "")
        self.early(lua)
        tables = {}
        for addon in (rig.BASE, rig.GLOBE):
            tables[addon] = lua.table()
            for path in rig.toc_files(os.path.join(rig.ADDONS, addon), addon):
                load(open(path, encoding="utf-8").read(), "@" + addon + "/" + os.path.basename(path), addon, tables[addon])
            self.stub.Fire("ADDON_LOADED", addon)
        self.ns = tables[rig.GLOBE]
        lua.execute(rig.TIP, self.ns)
        lua.execute(WORLD)
        lua.execute(rig.TRAILS)
        lua.execute(FOLLOWED)
        self.database()
        p = self.stub.player
        p.map, p.x, p.y, p.facing = STANDS[0], STANDS[1], STANDS[2], 0.6
        self.stub.facing = 0.6
        self.stub.over = False
        lua.eval("function(ns) ns.Base.QuestDB:SetEnabled(true) end")(self.ns)
        for id, node, name, wx, wy, side, unknown in (
                (1414, 25, "The Crossroads, The Barrens", -441.8, -2596.1, 1, False), (1414, 23, "Orgrimmar, Durotar", 1677.6, -4315.7, 1, False),
                (1414, 22, "Thunder Bluff, Mulgore", -1196.8, 26.1, 1, False), (1414, 77, "Camp Taurajo, The Barrens", -2384.1, -1880.9, 1, False),
                (1414, 80, "Ratchet, The Barrens", -898.2, -3769.7, 0, True), (1414, 29, "Sun Rock Retreat, Stonetalon Mountains", 968.1, 1042.3, 1, True)):
            self.stub.TaxiAt(id, node, name, wx, wy, side, unknown, None)
        for i, (name, wx, wy, index) in enumerate((("The Crossroads", -442, -2598, 6), ("Camp Taurajo", -2350, -1900, 6), ("Ratchet", -950, -3700, 6),
                                                   ("Honor's Stand", -300, -1500, 4), ("Northwatch Hold", -2100, -3600, 5), ("Fort Triumph", -4000, -2300, 4))):
            self.stub.PoiAt(1413, 50 + i, name, wx, wy, index, None, None)
        self.stub.EntranceAt(1413, 240, "Wailing Caverns", -740, -2214, "Dungeon")
        self.stub.EntranceAt(1413, 234, "Razorfen Kraul", -4460, -1660, "Dungeon")
        self.stub.Fire("PLAYER_LOGIN")
        self.stub.Fire("PLAYER_ENTERING_WORLD")
        self.stub.Fire("QUEST_LOG_UPDATE")
        self.set("globeFxOpen", False)

    def early(self, lua):
        """(before the addons are read: globe_world.py loads the real QuestieDB here)"""

    def database(self):
        """(the made-up QuestieDB of WORLD; globe_world.py puts the real one here)"""

    def set(self, key, value):
        self.ns.Set(key, value)

    def frames(self, n=30, step=0.05):
        for _ in range(n):
            self.stub.time += step
            self.stub.Frame()
        self.stub.RunAfters()

    def open(self, first=False):
        """first: as a new player sees it, with the panel that says how to use it."""
        self.ns.Kept().welcomed = None if first else True
        self.ns.Kept().news = None if first else '1.18'
        self.ns.Toggle(True)
        self.frames()
        view = [f for f in self.stub.frames.values() if f.scripts["OnMouseWheel"]][0]
        self.view = view

    def go(self, wx, wy, r, land=1):
        """The globe turned to a place of the world at a zoom (the globe's radius, in points)."""
        c = self.ns.G.continents[land]
        x, y, z = self.lua.eval("function(ns, c, x, y) local p = ns.G.WorldOnGlobe(c, x, y) return p[1], p[2], p[3] end")(self.ns, c, wx, wy)
        look = self.ns.G.look
        look.lat, look.lon, look.r = math.asin(z), math.atan2(y, x), r
        self.lua.eval("function(ns, x, y, z, r) ns.G.GlideTo({ x, y, z }, r) end")(self.ns, x, y, z, r)
        self.frames(60)

    def point(self, wx, wy, land=1):
        """The pointer put on a place of the world."""
        x, y, _ = self.ns.GlobeWhere(land, wx, wy)
        L, B, R, T = self.lua.globals().SHOT.Rect(self.view)
        self.stub.cursor[1], self.stub.cursor[2] = (L + R) / 2 + x, (B + T) / 2 + y + self.ns.GlobeState().lift
        self.stub.over = True
        self.frames(20)

    def stack(self):
        """The pointer put on the mark with the most others under it; that mark."""
        most = max(self.ns.Marks.Shown().values(), key=lambda m: len(m.more) if m.more else 0)
        L, B, R, T = self.lua.globals().SHOT.Rect(self.view)
        self.stub.cursor[1], self.stub.cursor[2] = (L + R) / 2 + most.sx, (B + T) / 2 + most.sy + self.ns.GlobeState().lift
        self.stub.over = True
        self.frames(20)
        return most

    def problems(self):
        return [m for m in self.stub.messages.values() if "a problem" in m.lower() or "error" in m.lower()]

    def flat_pictures(self):
        """{the game's number for a picture a flat map may be made of: its kind} (stood)"""
        out = {n: "paper" for n in range(9200, 9400)}
        for m in self.ns.ROOMS.models.values():
            out.update({m[i]: "room" for i in range(1, len(m) + 1, 7)})
        for tiles in [c.tiles for c in self.ns.TILES.values()] + [m.tiles for m in self.ns.ROOMS.maps.values() if m.tiles]:
            out.update({f: "ground" for f in tiles.values()})
        return out

    def shot(self, path):
        c = Canvas(self.w, self.h, self.k)
        if self.ns.FlatOn and self.ns.FlatOn():
            c.flat = self.flat_pictures()
        elif self.ns.HousesState and self.ns.HousesState().used:
            c.flat = {n: kind for n, kind in self.flat_pictures().items() if kind == "room"}
        c.draw(self.lua.globals().SHOT.Scene())
        im = Image.fromarray((np.clip(c.a, 0, 1) * 255 + 0.5).astype(np.uint8))
        im.save(path)
        return im, c.missing


# ---------------------------------------------------------------- the shots
def whole(g):
    g.open()
    g.ns.GlobeFull(True)
    g.frames()


def night(g):
    g.stub.hour = 23
    whole(g)


def window(g):
    g.open()


def zone(g):
    g.open()
    g.ns.GlobeFull(True)
    g.go(-1100, -2600, 1900)


def continent(g):
    g.open()
    g.ns.GlobeFull(True)
    g.go(-500, -1500, 700)


def close(g):
    g.open()
    g.go(*STANDS[1:], 2600)


def crowd(g):
    """Marks on each other, the largest stack pointed at."""
    whole(g)
    g.go(-900, -2400, 900)
    g.stack()


def hints(g):
    zone(g)
    g.go(-2384.1, -1880.9, 2600)
    g.ns.PadState().catcher.scripts["OnGamePadButtonDown"](g.ns.PadState().catcher, "PAD3")
    g.frames(60)


def cardkeys(g):
    hints(g)
    g.ns.PadState().catcher.scripts["OnGamePadButtonDown"](g.ns.PadState().catcher, "PAD1")
    g.frames(10)


def folk(g):
    """Who offers what, from QuestieDB."""
    g.lua.execute("""
        local folk = { { 'Boorand Plainswind', 'Innkeeper', 52, 30 }, { 'Traugh', 'Weaponsmith', 51, 29 }, { 'Uzzek', 'Warrior Trainer', 55, 40 }, { 'Jahan Hawkwing', 'Mage Trainer', 53, 31 } }
        for i, f in ipairs(folk) do SHOT.npcs[4000 + i] = { name = f[1], subName = f[2], friendlyToFaction = 'H', spawns = { [17] = { { f[3], f[4] } } } } end
        rawset(LibQuestieDB.Npc, 'GetAllIds', function() local out = {} for id in pairs(SHOT.npcs) do out[#out + 1] = id end return out end)
        UnitFactionGroup = function() return 'Horde' end
    """)


def find(g):
    """Find A Place, with who offers what and nothing typed yet."""
    folk(g)
    zone(g)
    g.ns.Mine().found = g.lua.table_from([g.lua.table_from({"name": "Ratchet", "kind": "Place", "p": g.ns.Marks.Where(1, -977, -3788), "reach": 0.012})])
    g.ns.FindAPlace()
    g.frames(5)


def said(g):
    """Two answers on the globe, one of them long."""
    zone(g)
    g.ns.Say("The Crossroads is in My Route.")
    g.ns.Say("Drag on the globe from one place to another to measure the way between them. Alt-drag does it at any time.")
    g.ns.PinAt(1, -900.0, -2590.0)
    g.frames(5)


def easy(g):
    """Easy To Read, with the welcome and its button."""
    zone(g)
    g.ns.Welcome()
    g.ns.EasySet(True)
    g.frames(60)


def letters(g):
    """The same by gamepad, two letters written."""
    find(g)
    g.ns.FindBox().Hide(g.ns.FindBox())
    pad = lambda b: (g.ns.PadState().catcher.scripts["OnGamePadButtonDown"](g.ns.PadState().catcher, b), g.frames(5))
    pad("PADLTRIGGER")
    g.ns.PadState().catcher.scripts["OnGamePadButtonUp"](g.ns.PadState().catcher, "PADLTRIGGER")
    g.ns.FindAPlace()
    for want in "ra":
        while g.ns.LettersState().at != want:
            pad("PADDRIGHT")
        pad("PAD1")
    g.frames(10)


def card(g):
    """The card of a flight point, clicked."""
    zone(g)
    view = g.ns.G.Frames()[1]
    m = [m for m in g.ns.Marks.Shown().values() if m.source == "flights" and m.sx and "Taurajo" in m.name][0]
    g.stub.cursor[1], g.stub.cursor[2] = 682.67 + m.sx, 386 + m.sy + g.ns.G.Lift()
    g.frames(2)
    view.scripts["OnMouseDown"](view, "LeftButton")
    view.scripts["OnMouseUp"](view, "LeftButton")
    g.frames(5)


def here(g):
    """What is here, for the Barrens."""
    zone(g)
    g.ns.HereToggle()
    g.frames(120)


def slip(g):
    """A quest shown from the book, with the way back to its page."""
    zone(g)
    g.ns.Set("globeQuestLog", True)
    g.frames(90)
    b = g.ns.QuestLogState().buttons.show
    b.scripts["OnClick"](b)
    g.frames(200)


def ways(g):
    """Ways From Here: flights, docks, the hearthstone."""
    g.lua.execute("""
        STUB.flightLinks = { [1] = { { 25, 23, 110 }, { 25, 22, 95 }, { 25, 77, 62 }, { 77, 22, 80 } } }
        PatchwerkForever.Trails:Changed()
        GetBindLocation = function() return 'Orgrimmar' end
        C_Container = C_Container or {}
        C_Container.GetItemCooldown = function() return GetTime() - 1, 3001 end
    """)
    zone(g)
    g.ns.WaysFromHere()
    g.frames(120)


def group(g):
    """In a party: one member in view, two out of it, together."""
    g.lua.execute("""
        STUB.group = { party1 = { name = 'Kargal', x = -900, y = -2300, map = 1 }, party2 = { name = 'Mira', x = 1600, y = -4300, map = 1 },
            party3 = { name = 'Tovek', x = 1650, y = -4350, map = 1 }, party4 = { name = 'Dessa' } }
    """)
    g.stub.Fire("GROUP_ROSTER_UPDATE")
    zone(g)
    g.go(-1300, -2600, 3200)
    g.frames(90)


def lists(g):
    """Go To as a gamepad has it: a list in the panel, a line of it lit."""
    group(g)
    catcher = g.ns.PadState().catcher
    for button in ("PADDDOWN", "PAD1") + ("PADDDOWN",) * 6:
        catcher.scripts["OnGamePadButtonDown"](catcher, button)
        g.frames(5)


def board(g):
    """What the board tells: quests to hand in, the hearthstone ready."""
    g.lua.execute("GetBindLocation = function() return 'Ratchet' end C_Container = C_Container or {} C_Container.GetItemCooldown = function() return 0, 0 end")
    whole(g)
    g.frames(60)


def wherenext(g):
    """The zones for your level, a continent in view."""
    continent(g)
    g.go(-1100, -2600, 640)
    g.ns.HereToggle()
    g.frames(120)


def long(g):
    """A list longer than its panel, by gamepad: the zones of Kalimdor, larger words."""
    g.set("globeTextSize", 135)
    lists(g)
    g.ns.PadState().catcher.scripts["OnGamePadButtonDown"](g.ns.PadState().catcher, "PAD1")
    g.frames(10)
    for _ in range(9):
        g.ns.PadState().catcher.scripts["OnGamePadButtonDown"](g.ns.PadState().catcher, "PADDDOWN")
        g.frames(2)


def controls(g):
    """All controls on one page, by gamepad."""
    zone(g)
    c = g.ns.PadState().catcher
    g.lua.execute("function GetBindingAction() return '' end")
    c.scripts["OnGamePadButtonDown"](c, "PADBACK")
    g.frames(20)


def fight(g):
    """A fight, with a gamepad in hand."""
    hints(g)
    g.stub.Fire("PLAYER_REGEN_DISABLED")
    g.stub.combat = True
    g.frames(20)


def settings(g):
    """The settings by gamepad, on a size."""
    zone(g)
    c = g.ns.PadState().catcher
    for button in ("PADDDOWN", "PADDUP", "PADDUP", "PAD1"):
        c.scripts["OnGamePadButtonDown"](c, button)
        g.frames(5)
    for _ in range(40):
        if g.ns.HereLine().text == "Text Size":
            break
        c.scripts["OnGamePadButtonDown"](c, "PADDDOWN")
        c.scripts["OnGamePadButtonUp"](c, "PADDDOWN")
        g.frames(2)
    g.frames(20)


def city(g):
    """Orgrimmar's own map, with you in it."""
    g.open()
    g.ns.GlobeFull(True)
    p = g.stub.player
    p.map, p.x, p.y = 1, 1677.6, -4315.7
    for i, (name, wx, wy) in enumerate((("Bank", 1627.0, -4376.0), ("Auction House", 1687.0, -4464.0), ("Orgrimmar, Flight Master", 1677.6, -4315.7), ("Zeppelin Tower", 1840.0, -4390.0))):
        x, y = g.stub.ToMap(1454, wx, wy)
        g.stub.PoiAt(1454, 90 + i, name, wx, wy, 6, None, None)
    g.ns.FlatOpen(1454)
    g.frames(20)


def cityclose(g):
    """a city, closer in"""
    city(g)
    for _ in range(4):
        g.ns.FlatWheel(1, 0, 0)
        g.frames(30)


def quarters(g):
    """a city's quarters"""
    g.lua.execute("""function STUB.Quarters(ns)
        local names, at = { 'Valley of Strength', 'The Drag', 'Valley of Honor', 'Valley of Wisdom', 'Valley of Spirits' }, {}
        for i, one in ipairs({ { 1580, -4400 }, { 1800, -4400 }, { 1900, -4600 }, { 1920, -4180 }, { 1500, -4200 } }) do
            for a = -3, 3 do for b = -3, 3 do at[math.floor(one[1] / 20 + a) * 10000 + math.floor(one[2] / 20 + b)] = i end end
        end
        ns.Kept().quarters = { [1454] = { names = names, at = at } }
    end function GetSubZoneText() return 'Valley of Strength' end""")
    g.stub.Quarters(g.ns)
    city(g)
    for _ in range(2):
        g.ns.FlatWheel(1, 0, 0)
        g.frames(30)


def cityhere(g):
    """what is here, in a city"""
    from globe_maps import WORKS
    rows = (("Karus", "Banker", 1627.0, -4376.0), ("Wabang", "Auctioneer", 1687.0, -4464.0), ("Innkeeper Gryshka", "Innkeeper", 1640.0, -4440.0),
            ("Grezz", "Warrior Trainer", 1970.0, -4800.0), ("Pephredo", "Mage Trainer", 1470.0, -4220.0), ("Saru", "Blacksmithing Trainer", 2050.0, -4740.0),
            ("Xar", "Hunter Trainer", 2090.0, -4630.0), ("Horthus", "Reagent Vendor", 1660.0, -4360.0), ("Sumi", "Blacksmith", 2060.0, -4830.0), ("Zol", "Food & Drink", 1590.0, -4460.0),
            ("Xon", "Stable Master", 2135.0, -4620.0), ("Borstan", "Meat Vendor", 1790.0, -4480.0))
    g.lua.execute(WORKS % ", ".join("{ '%s', '%s', 'H', 1, %.1f, %.1f }" % row for row in rows))
    g.ns.Kept().here = True
    g.lua.execute("function STUB.Mail(ns) ns.Kept().met = { [1] = { { trade = 'Mailbox', x = 1615, y = -4392 }, { trade = 'Mailbox', x = 1910, y = -4660 } } } end")
    g.stub.Mail(g.ns)
    quarters(g)
    g.frames(60)


def cityabove(g):
    """a city from above"""
    g.set("globeStyle", "minimap")
    quarters(g)


def field(g):
    """Warsong Gulch, with your group on it."""
    g.lua.execute("STUB.bestMap = 1460; STUB.player.map, STUB.player.x, STUB.player.y = 489, 1500, 1700")
    g.open()
    g.ns.GlobeFull(True)
    g.ns.FlatOpen(1460)
    g.frames(20)


def battle(g):
    """A battleground with places that are held and taken, and What Is Here beside it."""
    from globe_maps import basin
    field(g)
    basin(g, Stables=2, Blacksmith=3, Farm=4, Gold_Mine=0, Watch=4, Lumber_Mill=1)
    g.ns.HereToggle()
    g.frames(10)


battle.before = "BOARD"


def before(g):
    """A battleground looked at from outside, one you were in before."""
    battle(g)
    g.lua.execute("STUB.pois[1460] = nil; STUB.bestMap = nil; STUB.player.map, STUB.player.x, STUB.player.y = 1, 1300, -4400")
    g.stub.Fire("PLAYER_ENTERING_WORLD", False, False)
    g.frames(20)
    g.ns.FlatOpen(1460)
    g.frames(80)


def allmaps(g):
    """Every map in one list, a few looked at before."""
    g.open()
    g.ns.GlobeFull(True)
    for i in (36, 189):
        g.ns.InsideOpen(i)
        g.frames(5)
    g.ns.FlatOpen(1454)
    g.frames(5)
    g.ns.FlatClose()
    g.frames(60)
    g.ns.AllMaps()
    g.frames(10)


def signs(g):
    """What the marks mean, on a battleground, one kind ringed."""
    battle(g)
    g.ns.MarksMean()
    g.frames(10)
    [l for l in g.ns.HereState().all.values() if l.text == "Held by the Horde"][0].click()
    g.frames(10)


signs.before = "BOARD"


def signszone(g):
    """What the marks mean, over a zone."""
    zone(g)
    g.ns.MarksMean()
    g.frames(60)


def _in(g, dungeon, north=None, west=None, style="parchment", full=True):
    """In a dungeon, by the game's number for it; with a place, the game says where you are in it."""
    g.set("globeStyle", style)
    g.lua.execute("STUB.instance, STUB.instanceId, STUB.noPlace, STUB.bestMap = true, %d, %s, nil" % (dungeon, "false" if north else "true"))
    if north:
        p = g.stub.player
        p.map, p.x, p.y = dungeon, north, west
    g.open()
    if full:
        g.ns.GlobeFull(True)
    g.frames(20)


def dungeon(g):
    """The Deadmines on parchment, the game not saying where you are."""
    _in(g, 36)


def dungeonwindow(g):
    _in(g, 36, full=False)


def floors(g):
    """One floor of the Deadmines picked, on parchment."""
    _in(g, 36)
    g.ns.InsideFloorTo(3)
    g.frames(3)


def floorsmini(g):
    """One floor of the Blackrock Depths, in the minimap's colours, in the window, with What Is Here open."""
    _in(g, 230, style="minimap", full=False)
    g.ns.InsideFloorTo(4)
    g.frames(3)


def dungeonmini(g):
    """The Deadmines in the minimap's colours, with you in them."""
    _in(g, 36, -100, -480, "minimap")


def monastery(g):
    """A dungeon of four wings."""
    _in(g, 189)


def wing(g):
    """One of those wings."""
    _in(g, 189)
    g.ns.InsidePart(g.ns.FlatNow().parts[3])
    g.frames(60)


def maul(g):
    """Three wings in one model, in the window, in the minimap's colours."""
    _in(g, 429, style="minimap", full=False)


def lair(g):
    """A map that holds more than its own rooms."""
    _in(g, 469)


def depths(g):
    """The largest of the old dungeons, with you in it."""
    _in(g, 230, 830, -349)


def farrak(g):
    """A dungeon under the open sky."""
    _in(g, 209)


def core(g):
    _in(g, 409)


def _inside(g, land, wx, wy, name):
    g.lua.execute("STUB.indoors, STUB.minimapZone = true, %r" % name)
    p = g.stub.player
    p.map, p.x, p.y = land, wx, wy
    g.open()
    g.ns.GlobeFull(True)
    g.frames(20)


def innfolk(g, smith=False):
    """who works in the inn, listed and on its map"""
    n, w = -9465.0, 24.0
    g.lua.execute("""
        SHOT.folk = { { 'Innkeeper Farley', 'Innkeeper', %f, %f }, { 'Tomas', 'Cook', %f, %f }, { 'Brog Hamfist', 'General Supplies', %f, %f } }
        rawset(LibQuestieDB.Npc, 'GetAllIds', function() return { 1, 2, 3 } end)
        LibQuestieDB.Npc = setmetatable({ GetAllIds = function() return { 1, 2, 3 } end }, { __index = function(_, f) return function(id) return SHOT.folk[id] and SHOT.folk[id][({ name = 1, subName = 2 })[f]] end end })
        PatchwerkForever.QuestDB.NpcSpots = function(id) return SHOT.folk[id] and { { 0, SHOT.folk[id][3], SHOT.folk[id][4] } } or {} end
        PatchwerkForever.QuestDB.Friendly = function() return true end
    """ % (n - 3, w + 8, n + 2, w - 10, n + 5, w + 18))
    if smith:
        # (one more of them, in a house near by)
        g.lua.eval("""function(ns, n, w)
            local best
            for i, one in ipairs(ns.InsideMapOf(0).list) do
                local far = (one.mn - n) ^ 2 + (one.mw - w) ^ 2
                if one.reach < 60 and far > 1600 and far < (best and best[3] or 1e9) and select(2, ns.InsideRoomAt(ns.InsideMapOf(0), one.mn, one.mw, 3)) == i then best = { one.mn, one.mw, far } end
            end
            SHOT.folk[2] = { 'Smith Argus', 'Blacksmithing Trainer', best[1], best[2] }
        end""")(g.ns, n, w)
    inn(g)
    g.ns.HereToggle()
    g.frames(30)


def nextdoor(g):
    """the houses round the inn, some known by who works there, one pointed at"""
    innfolk(g, True)
    g.ns.HereToggle()
    d = g.ns.FlatNow()
    d.k = 2.2
    g.ns.FlatDrag(1, 0)
    g.frames(30)


def waysin(g, r=600 * 9, n=-9600.0, w=200.0):
    """the caves and mines of a zone, by their mouths"""
    g.open()
    g.ns.GlobeFull(True)
    g.go(n, w, r, 0)
    g.frames(30)


def waysnear(g):
    """a mine from close by"""
    waysin(g, 24000, -10010.0, 1450.0)


def missed(g):
    """a zone half discovered, its missing parts by name"""
    from globe_maps import explored
    g.set("globeDiscover", True)
    g.set("globeExplore", True)
    g.open()
    g.ns.GlobeFull(True)
    g.event = getattr(g, "event", None) or (lambda *a: g.stub.Fire(*a))
    explored(g, 1429, lambda k: k % 3 != 0)
    waysin(g)
    g.frames(120)


def townpage(g):
    """a town's own page"""
    from globe_maps import WORKS, INN
    g.stub.player.map = 0
    g.lua.execute(WORKS % f"""{{ 'Innkeeper Farley', 'Innkeeper', 'H', 0, {INN[1]}, {INN[2]} }}, {{ 'Tomas', 'Cook', 'H', 0, {INN[1] + 2}, {INN[2] - 10} }},
        {{ 'Smith Argus', 'Blacksmithing Trainer', 'H', 0, -9466, 88 }}, {{ 'Erma', 'Stable Master', 'H', 0, -9460, 46 }}""")
    waysin(g, 600 * 9, -9440.0, 60.0)
    g.ns.TownPage("Goldshire")
    g.frames(60)


def around(g):
    """the zones around one, listed"""
    waysin(g, 600 * 5)
    g.ns.ZonesAround()
    g.frames(5)


def jangolode(g):
    """a mine's own map, with the way in"""
    g.open()
    g.ns.GlobeFull(True)
    g.frames(3)
    g.lua.eval("""function(ns)
        for i, one in ipairs(ns.InsideMapOf(0).list) do if one.id == 84 and ns.HouseName(0, i) == 'Jangolode Mine' then ns.InsideShow(0, i) end end
    end""")(g.ns)
    g.frames(30)


def _working(g):
    """Goldshire as a few of its own work there"""
    g.lua.eval("""function(ns)
        local houses = {}
        for i, one in ipairs(ns.InsideMapOf(0).list) do
            local far = (one.mn + 9465) ^ 2 + (one.mw - 24) ^ 2
            if one.reach < 60 and select(2, ns.InsideRoomAt(ns.InsideMapOf(0), one.mn, one.mw, 3)) == i then houses[#houses + 1] = { one.mn, one.mw, far } end
        end
        table.sort(houses, function(a, b) return a[3] < b[3] end)
        SHOT.folk = { { 'Innkeeper Farley', 'Innkeeper', -9465, 24 }, { 'Tomas', 'Cook', -9463, 14 } }
        for i, trade in ipairs({ 'Stable Master', 'Blacksmithing Trainer', 'Mage Trainer', 'Banker', 'Auctioneer' }) do
            local h = houses[i + 1]
            if h then SHOT.folk[#SHOT.folk + 1] = { trade, trade, h[1], h[2] } end
        end
        SHOT.folk[#SHOT.folk + 1] = { 'Bernie', 'Trade Supplies', -9400, 100 }
        LibQuestieDB.Npc = setmetatable({ GetAllIds = function() local out = {} for i in ipairs(SHOT.folk) do out[i] = i end return out end },
            { __index = function(_, f) return function(id) return SHOT.folk[id] and SHOT.folk[id][({ name = 1, subName = 2 })[f]] end end })
        PatchwerkForever.QuestDB.NpcSpots = function(id) return SHOT.folk[id] and { { 0, SHOT.folk[id][3], SHOT.folk[id][4] } } or {} end
        PatchwerkForever.QuestDB.Friendly = function() return true end
    end""")(g.ns)


def _ground(g, n, w, style="parchment"):
    g.set("globeStyle", style)
    g.open()
    g.ns.GlobeFull(True)
    g.go(n, w, 40000, 0)
    g.frames(30)
    g.ns.GlobeZoom(1.3)
    g.frames(40)


def townwork(g):
    """who works where, on the globe"""
    _working(g)
    town(g, 24000)
    g.frames(60)


def groundwork(g):
    """who works where, on the ground's own map"""
    _working(g)
    ground(g)
    g.frames(60)


def town(g, r=36000):
    """a town on the globe as close as it goes"""
    g.open()
    g.ns.GlobeFull(True)
    g.go(-9440.0, 60.0, r, 0)
    g.frames(30)


def townfar(g):
    """the same from further out"""
    town(g, 16000)


def ground(g):
    """past the globe's closest: the ground itself, Goldshire"""
    _ground(g, -9440.0, 60.0)


def groundmini(g):
    """the same in the minimap's pictures"""
    _ground(g, -9440.0, 60.0, "minimap")


def inn(g):
    """An inn out in the world."""
    _inside(g, 0, -9465.0, 24.0, "Lion's Pride Inn")


def cave(g):
    """A mine under a hill."""
    _inside(g, 0, -9796.0, 158.0, "Fargodeep Mine")


def zonemini(g):
    """A zone in the minimap's pictures."""
    g.set("globeStyle", "minimap")
    zone(g)


def zoneclose(g):
    """As close as the globe goes, full screen."""
    g.open()
    g.ns.GlobeFull(True)
    g.go(*STANDS[1:], 4200)


def tip(g):
    """What is said of a mark, beside it, with Text Size at 135."""
    g.set("globeTextSize", 135)
    zone(g)
    g.go(-2384.1, -1880.9, 2600)
    g.ns.PadState().catcher.scripts["OnGamePadButtonDown"](g.ns.PadState().catcher, "PAD3")
    g.frames(60)


def book(g):
    g.open()
    g.ns.GlobeFull(True)
    g.set("globeQuestLog", True)
    g.frames(60)
    if g.ns.QuestDetails:
        g.ns.QuestDetails(801)
    g.frames(60)


def first(g):
    g.open(True)
    g.frames(10)
    g.ns.GlobeFull(True)
    g.frames(20)


def firstwindow(g):
    g.open(True)
    g.frames(30)
    g.ns.WelcomeDone()
    g.frames(5)


def guzzler(g):
    """a large dungeon whose place is not given: the room you showed the map"""
    g.lua.execute("PatchwerkForever_Thread_GlobeDB.rooms = { [230] = { ['The Grim Guzzler'] = { 865.0, -200.0, 0 }, ['Shadowforge City'] = { 700, -120, 0 }, ['The Lyceum'] = { 1020, -190, 14 }, ['Detention Block'] = { 440, 40, 3 }, ['Halls of the Law'] = { 560, 60, 3 } } } STUB.minimapZone = 'The Grim Guzzler'")
    _in(g, 230)


def roomnames(g):
    """a dungeon looked at from outside, with the rooms the map has learned"""
    guzzler(g)
    g.lua.execute("STUB.instance = false STUB.minimapZone = nil")
    g.ns.FlatClose()
    g.ns.InsideOpen(230)
    g.frames(20)


def been(g):
    """the rooms you have been in, and those you have not"""
    _in(g, 36, -14.6, -385.5)
    g.stub.Fire("PLAYER_ENTERING_WORLD")
    for at in ((-14.6, -385.5), (-60, -385), (-100, -400), (-140, -440), (-190, -480)):
        g.stub.player.x, g.stub.player.y = at
        g.frames(30)
    g.ns.InsideOut()
    g.ns.InsideGo(-190, -560, 700)
    g.frames(40)


def beenmini(g):
    been(g)
    g.set("globeStyle", "minimap")
    g.frames(5)


def ownmarks(g):
    """your own marks on a dungeon's map"""
    g.lua.execute("PatchwerkForever_Thread_GlobeDB.marks = { [230] = { { kind = 'boss', name = 'Plugger Spazzring', north = 865, west = -200 }, { kind = 'chest', name = 'The Vault', north = 700, west = -120 }, { kind = 'note', name = 'Pull These One By One', north = 1020, west = -190 }, { kind = 'meet', name = 'Meet Here', north = 560, west = 60 } } }")
    _in(g, 230)


# quests for the Wailing Caverns: three in the log under its own heading (one done), one more by what it asks for, three to pick up
CAVERNS = """
SHOT.npcs[3636] = { name = 'Deviate Ravager', spawns = { [718] = { { -1, -1 } } } }
SHOT.npcs[3630] = { name = 'Deviate Coiler', spawns = { [718] = { { -1, -1 } } } }
SHOT.npcs[3400] = { name = 'Nalpak', spawns = { [17] = { { 47, 36 } } } }
SHOT.items[6443] = { name = 'Deviate Hide', npcDrops = { 3636, 3630 } }
SHOT.quests[1486] = { name = 'Deviate Hides', objectives = { nil, nil, { { 6443 } } }, startedBy = { { 3400 } } }
SHOT.quests[1487] = { name = 'Deviate Eradication', zoneOrSort = 718, startedBy = { { 3400 } } }
SHOT.quests[914] = { name = 'Leaders of the Fang', zoneOrSort = 718, startedBy = { { 3400 } } }
SHOT.quests[1491] = { name = 'Smart Drinks', zoneOrSort = 718, startedBy = { { 3400 } }, requiredLevel = 13 }
SHOT.quests[959] = { name = 'Trouble at the Docks', zoneOrSort = 718, startedBy = { { 3400 } }, requiredLevel = 14 }
SHOT.quests[962] = { name = 'Serpentbloom', zoneOrSort = 718, startedBy = { { 3400 } }, requiredLevel = 18 }
LibQuestieDB.Support.Get = function() return { private = { areaIdToUiMapId = { [17] = 1413 }, dungeons = { [718] = { 'Wailing Caverns', nil, 17, { { 17, 46, 36.5 } } } } } } end
local log = { { 'Deviate Eradication', 1487, { { text = 'Deviate Ravager slain: 7/7', numFulfilled = 7, numRequired = 7, finished = true }, { text = 'Deviate Dreadfang slain: 2/7', numFulfilled = 2, numRequired = 7 } } },
    { 'Leaders of the Fang', 914, { { text = 'Gems of the Fang: 4/4', finished = true } }, true }, { 'Deviate Hides', 1486, { { text = 'Deviate Hide: 5/20', numFulfilled = 5, numRequired = 20 } } } }
for _, q in ipairs(log) do STUB.quests[q[2]] = { title = q[1], objectives = q[3], done = q[4] or false, level = 18 } end
local many, get = C_QuestLog.GetNumQuestLogEntries, C_QuestLog.GetInfo
C_QuestLog.GetNumQuestLogEntries = function() return many() + 4 end
C_QuestLog.GetInfo = function(i)
    local n = i - many()
    if n <= 0 then return get(i) end
    if n == 1 then return { isHeader = true, title = 'Wailing Caverns' } end
    if n == 4 then return { questID = 1486, title = 'Deviate Hides', isHeader = false, isHidden = false, level = 17 } end
    return { questID = log[n - 1][2], title = log[n - 1][1], isHeader = false, isHidden = false, level = 18 }
end
"""


# the game's own journal for the Deadmines, two of its bosses with a place; and a raid you are saved to
JOURNAL = """
local bosses = { { "Rhahk'Zor", 501 }, { "Sneed", 502 }, { "Gilnid", 503 }, { "Edwin VanCleef", 504 } }
C_EncounterJournal = C_EncounterJournal or {}
C_EncounterJournal.GetInstanceForGameMap = function(id) return id == 36 and 63 or nil end
EJ_GetEncounterInfoByIndex = function(i, instance) local b = instance == 63 and bosses[i] if b then return b[1], '', b[2] end end
EJ_GetInstanceInfo = function(id) if id == 63 then return 'Deadmines', '', 1, 2, 3, 4, 291 end end
C_EncounterJournal.GetEncountersOnMap = function(ui) return ui == 291 and { { encounterID = 501, mapX = 0.3, mapY = 0.3 }, { encounterID = 504, mapX = 0.6, mapY = 0.6 } } or {} end
local of = PatchwerkForever.Guides.WorldOf
PatchwerkForever.Guides.WorldOf = function(ui, x, y) if ui == 291 then return 36, x < 0.5 and -190 or -110, x < 0.5 and -480 or -400 end return of(ui, x, y) end
GetNumSavedInstances = function() return 2 end
GetSavedInstanceInfo = function(i)
    if i == 1 then return "Onyxia's Lair", 7, 0, 1, false, false, 0, true, 40, '40 Player', 1, 0, false, 249 end
    return 'Molten Core', 8, 200000, 1, true, false, 0, true, 40, '40 Player', 3, 1, false, 409
end
GetSavedInstanceEncounterInfo = function(i, n) if i == 2 then return ({ 'Lucifron', 'Magmadar', 'Gehennas' })[n], nil, n == 1 end end
RequestRaidInfo = function() STUB.askedRaid = (STUB.askedRaid or 0) + 1 end
"""


def itsdoor(g):
    """a dungeon's door in the world, with its card"""
    g.lua.execute(CAVERNS)
    zone(g)
    g.frames(60)
    g.ns.InsideOpen(43)
    g.frames(10)
    g.ns.ToDungeonDoor(43)
    g.frames(200)


GROUP_HERE = """STUB.group = { party1 = { name = 'Kargal', class = 'WARRIOR', className = 'Warrior', x = %d, y = %d, map = %d },
    party2 = { name = 'Mira', class = 'MAGE', className = 'Mage', x = %d, y = %d, map = %d },
    party3 = { name = 'Tovek', class = 'MAGE', className = 'Mage', x = %d, y = %d, map = %d, dead = true }, party4 = { name = 'Dessa', class = 'WARRIOR', className = 'Warrior' } }"""


def grouphere(g):
    """your group by name in a dungeon, and What Is Here"""
    g.lua.execute(GROUP_HERE % (-75, 135, 43, -78, 128, 43, 60, 260, 43))
    _in(g, 43, -60.0, 120.0)
    g.stub.Fire("GROUP_ROSTER_UPDATE")
    g.ns.CenterOnMe()
    g.ns.HereToggle()
    g.frames(200)


def pinghere(g):
    """a ping of one of your group's on a dungeon's map"""
    grouphere(g)
    g.ns.HereToggle()
    g.stub.Fire("CHAT_MSG_ADDON", "PWFGlobe", "P:43:20:60", "PARTY", "Mira-Realm")
    g.frames(60)


def given(g):
    """marks of one of your group's on a dungeon's map"""
    grouphere(g)
    for m in ("M:1:3:43:-150:20:boss:Lord Cobrahn", "M:2:3:43:-60:240:note:the jump is here", "M:3:3:43:10:20:meet:Meet Here"):
        g.stub.Fire("CHAT_MSG_ADDON", "PWFGlobe", m, "PARTY", "Mira-Realm")
    g.frames(60)


def measurein(g):
    """the dividers in a dungeon"""
    _in(g, 43, -60.0, 120.0)
    g.ns.InsideGo(-40, 100, 160)
    g.frames(60)
    d = g.ns.FlatNow()
    at = lambda n, w: ((d.cw - w) * d.k, (n - d.cn) * d.k)
    a, b = at(-60, 120), at(10, 20)
    L, B, R, T = g.lua.globals().SHOT.Rect(g.view)

    def mouse(x, y):
        g.stub.cursor[1], g.stub.cursor[2], g.stub.over = (L + R) / 2 + x, (B + T) / 2 + y, True
    g.lua.execute("function IsAltKeyDown() return true end")
    mouse(*a)
    g.view.scripts["OnMouseDown"](g.view, "LeftButton")
    for i in range(1, 6):
        mouse(a[0] + (b[0] - a[0]) * i / 5, a[1] + (b[1] - a[1]) * i / 5)
        g.frames(2)
    g.view.scripts["OnMouseUp"](g.view, "LeftButton")
    mouse(-300, -200)
    g.frames(30)


def thatway(g):
    """the way to a boss, with What Is Here, and an arrow to one of the group"""
    given(g)
    g.ns.WalkTo(g.lua.table(map=43, x=-150, y=20, name="Lord Cobrahn"))
    g.frames(400)


def thatwayout(g):
    """the same out of the picture"""
    given(g)
    g.ns.HereToggle()
    g.ns.WalkTo(g.lua.table(map=43, x=-150, y=20, name="Lord Cobrahn"))
    g.ns.InsideGo(0, 180, 60)
    g.frames(400)


def groupfield(g):
    """the same on a battleground"""
    field(g)
    g.lua.execute(GROUP_HERE % (1500, 1600, 489, 1460, 1640, 489, 1300, 1500, 489))
    g.stub.Fire("GROUP_ROSTER_UPDATE")
    g.frames(100)


def whichdungeon(g):
    """the dungeons as a list, those for you first"""
    g.lua.execute(CAVERNS)
    g.lua.execute(JOURNAL)
    g.stub.level = 26
    zone(g)
    g.frames(120)
    g.ns.WhichDungeon()
    g.frames(120)


def fallen(g):
    """a dungeon's bosses, one of them fallen"""
    g.lua.execute(JOURNAL)
    _in(g, 36)
    g.stub.Fire("BOSS_KILL", 501, "Rhahk'Zor")
    g.ns.HereToggle()
    g.frames(60)


def dungeonhere(g):
    """What Is Here in a dungeon: your quests for it, those to pick up, and what is on its map"""
    g.lua.execute(CAVERNS)
    g.lua.execute("PatchwerkForever_Thread_GlobeDB.marks = { [43] = { { kind = 'boss', name = 'Lord Cobrahn', north = -90, west = 20 }, { kind = 'note', name = 'the ledge is here', north = -60, west = 220 } } }")
    _in(g, 43)
    g.ns.HereToggle()
    g.frames(200)


def dungeonherewindow(g):
    g.lua.execute(CAVERNS)
    _in(g, 43, full=False)
    g.ns.HereToggle()
    g.frames(200)


def showing(g):
    """showing it the room you are in"""
    g.lua.execute("STUB.minimapZone = 'Shadowforge City'")
    _in(g, 230)
    g.ns.IAmHere()
    g.frames(5)


SHOTS = {"thatway": (thatway, "the way to a boss"), "thatwayout": (thatwayout, "the same, out of the picture"), "measurein": (measurein, "the dividers in a dungeon"), "given": (given, "marks of your group's"), "pinghere": (pinghere, "a ping in a dungeon"), "grouphere": (grouphere, "your group in a dungeon"), "groupfield": (groupfield, "your group on a battleground"), "itsdoor": (itsdoor, "a dungeon's door"), "whichdungeon": (whichdungeon, "which dungeon now"), "fallen": (fallen, "a dungeon's bosses"), "dungeonhere": (dungeonhere, "what is here, in a dungeon"), "dungeonherewindow": (dungeonherewindow, "the same in the window"), "ownmarks": (ownmarks, "your own marks"), "been": (been, "rooms been in"), "beenmini": (beenmini, "the same in the minimap's colours"), "roomnames": (roomnames, "the rooms by name"), "guzzler": (guzzler, "a dungeon opened round the room you showed it"), "showing": (showing, "showing the map the room you are in"),
         "city": (city, "a city's own map"), "field": (field, "a battleground"), "dungeon": (dungeon, "a small dungeon, on parchment, your place not known"),
         "wing": (wing, "one part of a dungeon in parts"), "maul": (maul, "another in parts, in the window"), "lair": (lair, "a raid whose map has other halls too"),
         "floors": (floors, "one floor of it picked"), "floorsmini": (floorsmini, "one floor of a large one, in the minimap's colours, in the window"),
         "dungeonwindow": (dungeonwindow, "the same in the window"), "dungeonmini": (dungeonmini, "the same in the minimap's colours, with you in it"),
         "monastery": (monastery, "a dungeon in four parts"), "depths": (depths, "a large dungeon, opened round you"), "farrak": (farrak, "a dungeon under the open sky"),
         "core": (core, "a raid"), "inn": (inn, "inside a building"), "innfolk": (innfolk, "who works in an inn"), "ground": (ground, "the ground itself"), "town": (town, "a town on the globe"), "waysin": (waysin, "the ways in"), "waysnear": (waysnear, "a mine from close by"), "missed": (missed, "the places you miss"), "around": (around, "the zones around"), "townpage": (townpage, "a town's own page"), "cityhere": (cityhere, "what is here, in a city"), "cityabove": (cityabove, "a city from above"), "before": (before, "a battleground from outside"), "signs": (signs, "what the marks mean"), "signszone": (signszone, "what the marks mean, over a zone"), "allmaps": (allmaps, "every map in one list"), "battle": (battle, "whose it is, on a battleground"), "quarters": (quarters, "a city's quarters"), "cityclose": (cityclose, "a city, closer in"), "jangolode": (jangolode, "a mine's own map"), "townwork": (townwork, "who works where"), "groundwork": (groundwork, "the same, closer"), "townfar": (townfar, "the same from further out"), "groundmini": (groundmini, "the same in the minimap's pictures"), "nextdoor": (nextdoor, "the houses round it"), "cave": (cave, "inside a mine"), "zonemini": (zonemini, "a zone in the minimap's pictures"),
         "zoneclose": (zoneclose, "as close as the globe goes"),
         "first": (first, "the first opening, full screen"), "firstwindow": (firstwindow, "the first opening, in its window"),
         "whole": (whole, "the whole globe, full screen, by day"), "night": (night, "the same by night"),
         "window": (window, "as it first opens, in its window"), "continent": (continent, "a continent, full screen"),
         "zone": (zone, "a zone with a full quest log, full screen"), "close": (close, "close in on where you stand, in the window"),
         "crowd": (crowd, "marks on each other, one stack open"), "find": (find, "Find A Place, nothing typed yet"), "card": (card, "the card of a place"), "here": (here, "what is here, in a zone"), "slip": (slip, "a quest shown from the book"), "ways": (ways, "every way to get about from here"), "group": (group, "your group, in the picture and out of it"), "lists": (lists, "Go To as a gamepad has it"), "board": (board, "the board telling of quests to hand in and the hearthstone"), "easy": (easy, "Easy To Read"), "said": (said, "what the globe answers, on it"), "letters": (letters, "Find A Place by gamepad"), "cardkeys": (cardkeys, "a card by gamepad, its first button lit"), "hints": (hints, "what each button does, on a mark"), "wherenext": (wherenext, "the zones for your level"), "long": (long, "a long list by gamepad"), "controls": (controls, "all controls, for a gamepad"), "fight": (fight, "a fight, with a gamepad in hand"), "settings": (settings, "the settings by gamepad"), "tip": (tip, "what is said of a mark, with larger words"), "book": (book, "the quest log's book, full screen")}


def _before(scene):
    """What a scene has in the game before the addon is read."""
    if getattr(scene, "before", "") != "BOARD":
        return getattr(scene, "before", "")
    from globe_maps import SCORE
    return SCORE % "[7] = { text = 'Bases: 3  Resources: 1,340/2000', order = 2 }, [8] = { text = 'Bases: 2  Resources: 600/2000', order = 1 }" + "STUB.runs = 750000"


def take(job):
    name, folder, (w, h) = job
    began = time.time()
    g = Game(w, h, _before(SHOTS[name][0]))
    SHOTS[name][0](g)
    _, missing = g.shot(os.path.join(folder, name + ".png"))
    return name, time.time() - began, missing, g.problems()


def main():
    args = sys.argv[1:]
    if args == ["list"]:
        for name, (_, what) in SHOTS.items():
            print("  %-10s %s" % (name, what))
        return
    folder, size = OUT, (1920, 1080)
    if "--to" in args:
        i = args.index("--to")
        folder = os.path.join(OUT, args[i + 1])
        del args[i:i + 2]
    if "--size" in args:
        i = args.index("--size")
        size = tuple(int(n) for n in args[i + 1].split("x"))
        del args[i:i + 2]
    os.makedirs(folder, exist_ok=True)
    jobs = [(name, folder, size) for name in (args or SHOTS)]
    with multiprocessing.Pool(min(len(jobs), max(1, (os.cpu_count() or 2) - 1))) as pool:
        for name, secs, missing, problems in pool.imap_unordered(take, jobs):
            print("  %-10s %5.1f s   the game's, not drawn: %s" % (name, secs, ", ".join("%s x%d" % m for m in sorted(missing.items())) or "none"))
            for p in problems:
                print("      PROBLEM", p)
    print("in", os.path.relpath(folder, os.path.dirname(HERE)))


if __name__ == "__main__":
    main()
