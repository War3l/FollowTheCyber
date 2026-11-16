local FEED = "live.txt"
local POLL = 0.04
local DEAD_AFTER = 3.0
local FADE_IN = 0.35
local FADE_OUT = 0.9
local MAX_TEXTS = 4
local WORD_PACE = 0.28
local WORD_FADE = 0.32
local WORD_RISE = 16
local BASE_FONT = 64
local CHORUS_FONT = 104

local FONTS = {
    { name = "Rajdhani", path = "base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily", style = "Semi-Bold" },
    { name = "Orbitron", path = "base\\gameplay\\gui\\fonts\\orbitron\\orbitron.inkfontfamily", style = "Bold" },
}

local GLOW = {}
for i = 0, 7 do
    local a = i * math.pi / 4
    GLOW[#GLOW + 1] = { math.cos(a) * 2.5, math.sin(a) * 2.5, 1.0 }
end
for i = 0, 7 do
    local a = (i + 0.5) * math.pi / 4
    GLOW[#GLOW + 1] = { math.cos(a) * 6, math.sin(a) * 6, 0.5 }
end

local SCAN = {}
for _, el in ipairs({ -10, 2, 16, 34, 55 }) do
    for yaw = -70, 70, 10 do
        SCAN[#SCAN + 1] = { yaw, el }
    end
end
for _, el in ipairs({ 2, 10, 20 }) do
    for _, yaw in ipairs({ -7, -4, -2, 2, 4, 7 }) do
        SCAN[#SCAN + 1] = { yaw, el }
    end
end
local SCAN_PER_FRAME = 10
local SCAN_RANGE = 32
local SCAN_MAX = 90
local OCCLUDERS = { "Static", "Dynamic", "Vehicle", "Terrain", "Destructible", "Foliage" }
local OCCLUDE_EVERY = 0.12
local OCCLUDE_FADE = 10
local CAR_SKIP = 4.5
local AHEAD_TIME = 1.0
local SCAN_FRESH = 1.2

local SURF_NEAR = 2.5
local SURF_FAR = 30
local SURF_IDEAL = 9
local LETTER_PER_M = 0.045
local LETTER_MIN = 0.16
local LETTER_MAX = 2.0
local CHORUS_BOOST = 1.5
local WALL_TOLERANCE = 0.35
local ROW_GAP = 1.25
local MAX_ROWS = 3
local CHAR_EM = 0.5
local SPACE_EM = 0.3
local TAG_POP = 0.35
local SCREEN_EDGE = 0.04
local SCREEN_START = 0.1
local CLEARANCE = 1.0

local VIRTUAL_D = 7
local VIRTUAL_LETTER = 0.42
local VIRTUAL_ROW = 4.5
local VIRTUAL_CARRY = 0.85
local VIRTUAL_FAR = 40

local MAX_WIDTH = 0.75
local MAX_HEIGHT = 0.16

local EYE = 1.7
local LOOK_UP = 0.3
local LOOK_DOWN = -0.3
local FOLLOW_FROM = 1.5
local FOLLOW_FULL = 4.5
local LEAD = 0.75
local LEAD_MAX = 35
local TELEPORT = 60

local SPOTS = {
    { d = 7, r = 0, h = 0.5 },
    { d = 5.5, r = 3.2, h = 0 },
    { d = 5.5, r = -3.2, h = 0 },
    { d = 9, r = 2.2, h = 1.6 },
    { d = 9, r = -2.2, h = 1.6 },
}

local Mod = {
    enabled = true,
    size = 1.0,
    glow = 0.1,
    posScale = 1.0,
    walls = true,
    rotFlip = false,
    wallInfo = "pas encore cherché",
    hud = "?",
    font = 1,
    flipY = false,
    texts = {},
    hits = {},
    scanIdx = 0,
    badGroups = {},
    skip = 0,
    inCar = false,
    dt = 0.016,
    lastBeat = nil,
    lastId = nil,
    beatAt = 0,
    clock = 0,
    pollIn = 0,
    alive = false,
    status = "en attente de FollowTheLyrics",
    renderer = "?",
    spot = 0,
    overlay = false,
    lastSurface = nil,
}

local atan2 = math.atan2 or function(y, x)
    return math.atan(y, x)
end

local unpackList = table.unpack or unpack

local function vec2(x, y)
    return Vector2.new({ X = x, Y = y })
end

local function color(a)
    return HDRColor.new({ Red = 1, Green = 1, Blue = 1, Alpha = a or 1 })
end

local function utf8len(s)
    local n = 0
    for i = 1, #s do
        local b = s:byte(i)
        if b < 128 or b >= 192 then
            n = n + 1
        end
    end
    return n
end

local function splitWords(text)
    local words = {}
    for w in string.gmatch(text, "%S+") do
        words[#words + 1] = w
    end
    return words
end

local function clamp(x, lo, hi)
    return math.max(lo, math.min(hi, x))
end

local function hudRoot()
    local root
    local ok = pcall(function()
        local system = GameInstance.GetInkSystem and GameInstance.GetInkSystem() or Game.GetInkSystem()
        root = system:GetLayer("inkHUDLayer"):GetVirtualWindow()
    end)
    if ok and root then
        return root
    end
    return nil
end

local function readFeed()
    local f = io.open(FEED, "r")
    if not f then
        return nil
    end
    local rows = {}
    for row in f:lines() do
        rows[#rows + 1] = row
    end
    f:close()
    return rows
end

local function cameraBasis()
    local player = Game.GetPlayer()
    if not player then
        return nil
    end
    local pos = player:GetWorldPosition()
    local fwd
    local ok = pcall(function()
        fwd = Game.GetCameraSystem():GetActiveCameraForward()
    end)
    if not ok or not fwd then
        fwd = player:GetWorldForward()
    end
    local fx, fy, fz = fwd.x, fwd.y, fwd.z or 0
    local len3 = math.sqrt(fx * fx + fy * fy + fz * fz)
    if len3 > 0.001 then
        fz = fz / len3
    end
    local len = math.sqrt(fx * fx + fy * fy)
    if len < 0.001 then
        fx, fy, len = 0, 1, 1
    end
    fx, fy = fx / len, fy / len
    return {
        x = pos.x,
        y = pos.y,
        z = pos.z + EYE,
        fx = fx,
        fy = fy,
        pitch = fz,
        rx = fy,
        ry = -fx,
    }
end

local function trackMotion(dt)
    local player = Game.GetPlayer()
    if not player then
        Mod.lastPos = nil
        return 0, 0, 0
    end
    local p = player:GetWorldPosition()
    local last = Mod.lastPos
    Mod.lastPos = { x = p.x, y = p.y, z = p.z }
    if not last or dt <= 0 then
        return 0, 0, 0
    end
    local dx, dy, dz = p.x - last.x, p.y - last.y, p.z - last.z
    if dx * dx + dy * dy + dz * dz > TELEPORT * TELEPORT then
        for _, t in ipairs(Mod.texts) do
            t.dying = t.dying or (Mod.clock - FADE_OUT)
        end
        Mod.hits = {}
        Mod.speed = 0
        return 0, 0, 0
    end
    local v = math.sqrt(dx * dx + dy * dy) / dt
    Mod.speed = (Mod.speed or 0) + (v - (Mod.speed or 0)) * math.min(1, dt * 4)
    return dx, dy, dz
end

local function carry(dx, dy, dz)
    local s = Mod.speed or 0
    local k = clamp((s - FOLLOW_FROM) / (FOLLOW_FULL - FOLLOW_FROM), 0, 1)
    if k <= 0 then
        return
    end
    for _, t in ipairs(Mod.texts) do
        if not t.wordMode then
            t.x, t.y, t.z = t.x + dx * k, t.y + dy * k, t.z + dz * k
        elseif t.wordBoxes then
            local kv = k * VIRTUAL_CARRY
            for _, wb in ipairs(t.wordBoxes) do
                if wb.p and wb.p.virtual then
                    wb.p.x, wb.p.y, wb.p.z = wb.p.x + dx * kv, wb.p.y + dy * kv, wb.p.z + dz * kv
                end
            end
            if t.seg and t.seg.virtual then
                local s2 = t.seg
                s2.cx, s2.cy, s2.cz = s2.cx + dx * kv, s2.cy + dy * kv, s2.cz + dz * kv
                s2.rx0, s2.ry0, s2.rz0 = s2.rx0 + dx * kv, s2.ry0 + dy * kv, s2.rz0 + dz * kv
            end
        end
    end
end

local function projectPoint(x, y, z)
    local p
    local ok = pcall(function()
        p = Game.GetCameraSystem():ProjectPoint(Vector4.new(x, y, z, 1))
    end)
    if not ok or not p then
        return nil
    end
    local sy = Mod.flipY and p.y or -p.y
    return (p.x + 1) * 0.5, (sy + 1) * 0.5
end

local function pointInFront(x, y, cam)
    local dx, dy = x - cam.x, y - cam.y
    local flat = math.sqrt(dx * dx + dy * dy)
    return flat > 0.3 and (dx * cam.fx + dy * cam.fy) / flat > 0.1
end

local function visibleAt(x, y, z, cam, margin)
    if not pointInFront(x, y, cam) then
        return nil
    end
    local u, v = projectPoint(x, y, z)
    if not u or u < margin or u > 1 - margin or v < margin or v > 1 - margin then
        return nil
    end
    return u, v
end

local function raycast(ax, ay, az, bx, by, bz, group)
    local ok, hit, res = pcall(function()
        return Game.GetSpatialQueriesSystem():SyncRaycastByCollisionGroup(
            Vector4.new(ax, ay, az, 1),
            Vector4.new(bx, by, bz, 1),
            group or "Static",
            false,
            false
        )
    end)
    if not ok then
        if not group or group == "Static" then
            Mod.wallInfo = "rayons indisponibles : " .. tostring(hit)
        else
            Mod.badGroups[group] = true
        end
        return nil
    end
    if not hit or not res or not res.position or not res.normal then
        return nil
    end
    local p, n = res.position, res.normal
    return { x = p.x, y = p.y, z = p.z, nx = n.x, ny = n.y, nz = n.z }
end

local function blocked(ax, ay, az, bx, by, bz)
    for _, group in ipairs(OCCLUDERS) do
        if not Mod.badGroups[group] and raycast(ax, ay, az, bx, by, bz, group) then
            return true
        end
    end
    return false
end

local function rayStart(cam, dx, dy, dz, len)
    local skip = Mod.skip or 0
    if skip <= 0 or len <= skip + 0.5 then
        return cam.x, cam.y, cam.z
    end
    local k = skip / len
    return cam.x + dx * k, cam.y + dy * k, cam.z + dz * k
end

local function hiddenFrom(cam, px, py, pz, nx, ny)
    local ox, oy = px + (nx or 0) * 0.3, py + (ny or 0) * 0.3
    local dx, dy, dz = ox - cam.x, oy - cam.y, pz - cam.z
    local len = math.sqrt(dx * dx + dy * dy + dz * dz)
    if len < 0.5 then
        return false
    end
    local sx, sy, sz = rayStart(cam, dx, dy, dz, len)
    if sx == cam.x and sy == cam.y and sz == cam.z then
        local k = math.min(0.5, len * 0.5) / len
        sx, sy, sz = cam.x + dx * k, cam.y + dy * k, cam.z + dz * k
    end
    return blocked(ox, oy, pz, sx, sy, sz)
end

local function onWall(cam, px, py, pz, nx, ny)
    local dx, dy, dz = px - cam.x, py - cam.y, pz - cam.z
    local len = math.sqrt(dx * dx + dy * dy + dz * dz)
    if len < 0.3 then
        return false
    end
    local reach = (len + 0.8) / len
    local ax, ay, az = rayStart(cam, dx, dy, dz, len)
    local r = raycast(ax, ay, az, cam.x + dx * reach, cam.y + dy * reach, cam.z + dz * reach)
    if not r then
        return false
    end
    local ex, ey, ez = r.x - px, r.y - py, r.z - pz
    if ex * ex + ey * ey + ez * ez > WALL_TOLERANCE * WALL_TOLERANCE then
        return false
    end
    return r.nx * nx + r.ny * ny > 0.85 and math.abs(r.nz) < 0.35
end

local function scanStep(cam, count)
    for _ = 1, count do
        Mod.scanIdx = Mod.scanIdx % #SCAN + 1
        local yaw, el = SCAN[Mod.scanIdx][1], SCAN[Mod.scanIdx][2]
        local a, e = math.rad(yaw), math.rad(el)
        local c, s = math.cos(a), math.sin(a)
        local ce = math.cos(e)
        local dx = (cam.fx * c - cam.fy * s) * ce
        local dy = (cam.fx * s + cam.fy * c) * ce
        local dz = math.sin(e)
        local range = math.min(SCAN_MAX, SCAN_RANGE + (Mod.speed or 0) * 2)
        local skip = Mod.skip or 0
        local ax, ay, az = cam.x + dx * skip, cam.y + dy * skip, cam.z + dz * skip
        local hit = raycast(ax, ay, az, cam.x + dx * range, cam.y + dy * range, cam.z + dz * range)
        local keep = nil
        if hit and math.abs(hit.nz) < 0.35 then
            local nf = math.sqrt(hit.nx * hit.nx + hit.ny * hit.ny)
            if nf > 0.01 then
                local nx, ny = hit.nx / nf, hit.ny / nf
                if -(dx * nx + dy * ny) / math.max(ce, 0.05) > 0.2 then
                    keep = { x = hit.x, y = hit.y, z = hit.z, nx = nx, ny = ny, at = Mod.clock }
                end
            end
        end
        Mod.hits[Mod.scanIdx] = keep
    end
end

local function makeLayer(words, size)
    local panel = inkHorizontalPanel.new()
    panel:SetAnchor(inkEAnchor.Centered)
    panel:SetAnchorPoint(vec2(0.5, 0.5))
    local font = FONTS[Mod.font] or FONTS[1]
    local cells = {}
    for i, w in ipairs(words) do
        local t = inkText.new()
        t:SetFontFamily(font.path, font.style)
        t:SetFontSize(size)
        t:SetLetterCase(textLetterCase.OriginalCase)
        t:SetTintColor(color(1))
        t:SetText(i < #words and (w .. " ") or w)
        pcall(function()
            t:SetFitToContent(true)
        end)
        t:SetOpacity(0)
        t:Reparent(panel, -1)
        cells[i] = t
    end
    return panel, cells
end

local function fontSizeOf(t)
    return t.chorus and CHORUS_FONT or BASE_FONT
end

local function buildFloatInk(t)
    local root = hudRoot()
    if not root then
        return false
    end
    local box = inkCanvas.new()
    box:SetAnchor(inkEAnchor.Centered)
    box:SetAnchorPoint(vec2(0.5, 0.5))
    box:SetOpacity(0)
    local size = fontSizeOf(t)
    t.glowLayers = {}
    for _, o in ipairs(GLOW) do
        local panel, cells = makeLayer(t.words, size)
        panel:SetTranslation(vec2(o[1], o[2]))
        panel:Reparent(box, -1)
        t.glowLayers[#t.glowLayers + 1] = { cells = cells, weight = o[3], panel = panel }
    end
    local panel, cells = makeLayer(t.words, size)
    panel:Reparent(box, -1)
    t.cells = cells
    t.revealAt, t.wordK = {}, {}
    box:Reparent(root, -1)
    t.box, t.root = box, root
    return true
end

local function makeWord(word, size)
    local font = FONTS[Mod.font] or FONTS[1]
    local t = inkText.new()
    t:SetAnchor(inkEAnchor.Centered)
    t:SetAnchorPoint(vec2(0.5, 0.5))
    t:SetFontFamily(font.path, font.style)
    t:SetFontSize(size)
    t:SetLetterCase(textLetterCase.OriginalCase)
    t:SetTintColor(color(1))
    t:SetText(word)
    pcall(function()
        t:SetFitToContent(true)
    end)
    t:SetOpacity(0)
    return t
end

local function buildWordInk(t)
    local root = hudRoot()
    if not root then
        return false
    end
    local size = fontSizeOf(t)
    t.wordBoxes = {}
    for i, word in ipairs(t.words) do
        local box = inkCanvas.new()
        box:SetAnchor(inkEAnchor.Centered)
        box:SetAnchorPoint(vec2(0.5, 0.5))
        box:SetVisible(false)
        local glows = {}
        for gi = 1, #GLOW do
            local g = makeWord(word, size)
            g:Reparent(box, -1)
            glows[gi] = g
        end
        local main = makeWord(word, size)
        main:Reparent(box, -1)
        box:Reparent(root, -1)
        t.wordBoxes[i] = { box = box, main = main, glows = glows }
    end
    t.box, t.root = true, root
    return true
end

local function dropInk(t)
    if t.root and t.wordBoxes then
        for _, wb in ipairs(t.wordBoxes) do
            pcall(function()
                t.root:RemoveChild(wb.box)
            end)
        end
    elseif t.box and t.root then
        pcall(function()
            t.root:RemoveChild(t.box)
        end)
    end
    t.box = nil
end

local function wordPx(t, i)
    local wb = t.wordBoxes and t.wordBoxes[i]
    if wb and not wb.px then
        local ok, size = pcall(function()
            return wb.main:GetDesiredSize()
        end)
        if ok and size and size.X and size.X >= 1 then
            wb.px = size.X
        end
    end
    if wb and wb.px then
        return wb.px
    end
    return utf8len(t.words[i]) * fontSizeOf(t) * CHAR_EM
end

local function wordMeters(t, i, letter)
    return wordPx(t, i) * letter / fontSizeOf(t)
end

local function occupied(x, y, z, radius, skip)
    for _, t in ipairs(Mod.texts) do
        if t.wordBoxes and not (t.dying and Mod.clock - t.dying > FADE_OUT * 0.5) then
            for _, wb in ipairs(t.wordBoxes) do
                local p = wb.p
                if p and not p.virtual and p.seg ~= skip then
                    local dx, dy, dz = p.x - x, p.y - y, p.z - z
                    local r = radius + p.half
                    if dx * dx + dy * dy + dz * dz < r * r then
                        return true
                    end
                end
            end
        end
    end
    return false
end

local function tangentFor(h, cam)
    local tx, ty = -h.ny, h.nx
    local u0 = projectPoint(h.x, h.y, h.z)
    local u1 = projectPoint(h.x + tx * 0.5, h.y + ty * 0.5, h.z)
    if u0 and u1 and pointInFront(h.x + tx * 0.5, h.y + ty * 0.5, cam) then
        if u1 < u0 then
            tx, ty = -tx, -ty
        end
    elseif tx * cam.rx + ty * cam.ry < 0 then
        tx, ty = -tx, -ty
    end
    return tx, ty
end

local function samePlane(a, b)
    if not a or not b or a.virtual or b.virtual then
        return false
    end
    local d = (b.x - a.x) * a.nx + (b.y - a.y) * a.ny
    return a.nx * b.nx + a.ny * b.ny > 0.95 and math.abs(d) < 0.6
end

local function wordFits(seg, cam, px, py, pz, half)
    if not visibleAt(px, py, pz, cam, SCREEN_EDGE) then
        return false
    end
    if seg.virtual then
        return true
    end
    local toCam = (cam.x - px) * seg.nx + (cam.y - py) * seg.ny
    if toCam < 0.3 then
        return false
    end
    local ahead = (px - cam.x) * cam.fx + (py - cam.y) * cam.fy
    if ahead < (Mod.speed or 0) * AHEAD_TIME * 0.6 then
        return false
    end
    if occupied(px, py, pz, half, seg) then
        return false
    end
    local ex, ey = seg.tx * half, seg.ty * half
    return onWall(cam, px - ex, py - ey, pz, seg.nx, seg.ny)
        and onWall(cam, px + ex, py + ey, pz, seg.nx, seg.ny)
        and onWall(cam, px, py, pz + seg.letter * 0.6, seg.nx, seg.ny)
        and not hiddenFrom(cam, px, py, pz, seg.nx, seg.ny)
end

local function surfaceCandidates(cam, t, wordIndex)
    local list = {}
    local last = t.seg or Mod.lastSurface
    local speed = Mod.speed or 0
    local near = math.max(SURF_NEAR, (Mod.skip or 0) + 0.5, speed * AHEAD_TIME)
    local far = SURF_FAR + speed * 2
    local ideal = SURF_IDEAL + speed * AHEAD_TIME * 1.5
    for _, h in pairs(Mod.hits) do
        if Mod.clock - h.at <= SCAN_FRESH then
            local dx, dy, dz = h.x - cam.x, h.y - cam.y, h.z - cam.z
            local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
            local toCam = -(dx * h.nx + dy * h.ny)
            local ahead = dx * cam.fx + dy * cam.fy
            if dist >= near and dist <= far and toCam > 0.5 and ahead >= speed * AHEAD_TIME then
                local u, v = visibleAt(h.x, h.y, h.z, cam, SCREEN_START)
                if u then
                    local score = -math.abs(dist - ideal) * 0.12 - math.abs(v - 0.45) * 1.2
                    local rel = h.z - cam.z
                    if rel < -1.1 then
                        score = score - 2 + rel * 0.5
                    elseif rel > 4 then
                        score = score - (rel - 4) * 0.15
                    end
                    if last and not last.virtual then
                        if samePlane(last, h) then
                            score = score - 4
                        end
                        if last.u then
                            score = score + math.abs(u - last.u) * 3.5
                        end
                    end
                    score = score + math.random() * 0.8
                    list[#list + 1] = { h = h, u = u, v = v, dist = dist, score = score }
                end
            end
        end
    end
    table.sort(list, function(a, b)
        return a.score > b.score
    end)
    return list
end

local function startSegment(t, i, cam)
    local tries = 0
    for _, c in ipairs(surfaceCandidates(cam, t, i)) do
        tries = tries + 1
        if tries > 5 then
            break
        end
        local h = c.h
        local tx, ty = tangentFor(h, cam)
        local letter = clamp(c.dist * LETTER_PER_M, LETTER_MIN, LETTER_MAX) * Mod.size
        if t.chorus then
            letter = math.min(LETTER_MAX * 1.4, letter * CHORUS_BOOST)
        end
        local seg = {
            nx = h.nx,
            ny = h.ny,
            tx = tx,
            ty = ty,
            letter = letter,
            x = h.x + h.nx * 0.05,
            y = h.y + h.ny * 0.05,
            z = h.z,
            u = c.u,
            rows = 1,
        }
        local w = wordMeters(t, i, letter)
        for _, shift in ipairs({ 0, -0.6, 0.6, -1.2, 1.2, -2 }) do
            local ox = seg.x + tx * w * shift
            local oy = seg.y + ty * w * shift
            if wordFits(seg, cam, ox, oy, seg.z, w * 0.5) then
                seg.cx = ox - tx * w * 0.5
                seg.cy = oy - ty * w * 0.5
                seg.cz = seg.z
                seg.rx0, seg.ry0, seg.rz0 = seg.cx, seg.cy, seg.cz
                seg.count = 0
                Mod.wallInfo = string.format("mur à %.0f m, lettres %.2f m", c.dist, letter)
                return seg
            end
        end
    end
    return nil
end

local function virtualSegment(t, i, cam)
    local pitch = clamp(cam.pitch, -0.25, 0.5)
    local d = math.min(VIRTUAL_FAR, math.max(VIRTUAL_D, (Mod.skip or 0) + 3) + (Mod.speed or 0) * AHEAD_TIME)
    local cx = cam.x + cam.fx * d
    local cy = cam.y + cam.fy * d
    local cz = cam.z + pitch * d
    local letter = VIRTUAL_LETTER * Mod.size * (t.chorus and CHORUS_BOOST or 1) * d / VIRTUAL_D
    local remaining = 0
    for k = i, #t.words do
        remaining = remaining + wordMeters(t, k, letter) + letter * SPACE_EM
    end
    local half = math.min(remaining, VIRTUAL_ROW * d / VIRTUAL_D) * 0.5
    local seg = {
        virtual = true,
        nx = -cam.fx,
        ny = -cam.fy,
        tx = cam.rx,
        ty = cam.ry,
        letter = letter,
        rows = 1,
        count = 0,
        cx = cx - cam.rx * half,
        cy = cy - cam.ry * half,
        cz = cz,
    }
    seg.rx0, seg.ry0, seg.rz0 = seg.cx, seg.cy, seg.cz
    seg.width = 0
    seg.maxRow = VIRTUAL_ROW * d / VIRTUAL_D
    Mod.wallInfo = "aucun mur visible, texte devant toi"
    return seg
end

local function tryOnSegment(t, i, cam, seg)
    local w = wordMeters(t, i, seg.letter)
    local gap = seg.count > 0 and seg.letter * SPACE_EM or 0
    if seg.virtual and seg.width + gap + w > (seg.maxRow or VIRTUAL_ROW) and seg.count > 0 then
        return nil
    end
    local ox = seg.cx + seg.tx * (gap + w * 0.5)
    local oy = seg.cy + seg.ty * (gap + w * 0.5)
    if wordFits(seg, cam, ox, oy, seg.cz, w * 0.5) then
        return ox, oy, seg.cz, w, gap
    end
    return nil
end

local function newRow(seg)
    if seg.rows >= MAX_ROWS then
        return false
    end
    local drop = ROW_GAP * seg.letter
    seg.rx0, seg.ry0, seg.rz0 = seg.rx0, seg.ry0, seg.rz0 - drop
    seg.cx, seg.cy, seg.cz = seg.rx0, seg.ry0, seg.rz0
    seg.rows = seg.rows + 1
    seg.count = 0
    seg.width = 0
    return true
end

local function placeWord(t, i, cam)
    local seg = t.seg
    local px, py, pz, w, gap
    if seg then
        px, py, pz, w, gap = tryOnSegment(t, i, cam, seg)
        if not px then
            local saved = { seg.cx, seg.cy, seg.cz, seg.rx0, seg.ry0, seg.rz0, seg.rows, seg.count, seg.width }
            if newRow(seg) then
                px, py, pz, w, gap = tryOnSegment(t, i, cam, seg)
            end
            if not px then
                seg.cx, seg.cy, seg.cz, seg.rx0, seg.ry0, seg.rz0, seg.rows, seg.count, seg.width = unpackList(saved)
            end
        end
    end
    if not px then
        seg = Mod.walls and startSegment(t, i, cam) or nil
        if not seg then
            seg = virtualSegment(t, i, cam)
        end
        t.seg = seg
        px, py, pz, w, gap = tryOnSegment(t, i, cam, seg)
        if not px then
            local ox = seg.cx + seg.tx * wordMeters(t, i, seg.letter) * 0.5
            local oy = seg.cy + seg.ty * wordMeters(t, i, seg.letter) * 0.5
            px, py, pz, w, gap = ox, oy, seg.cz, wordMeters(t, i, seg.letter), 0
        end
    end
    seg.cx = seg.cx + seg.tx * (gap + w)
    seg.cy = seg.cy + seg.ty * (gap + w)
    seg.count = seg.count + 1
    seg.width = (seg.width or 0) + gap + w
    local u = projectPoint(px, py, pz)
    seg.u = u or seg.u
    if not seg.virtual then
        Mod.lastSurface = { x = px, y = py, z = pz, nx = seg.nx, ny = seg.ny, u = seg.u }
    end
    t.wordBoxes[i].p = {
        x = px,
        y = py,
        z = pz,
        tx = seg.tx,
        ty = seg.ty,
        nx = seg.nx,
        ny = seg.ny,
        letter = seg.letter,
        half = w * 0.5,
        virtual = seg.virtual,
        seg = seg,
        at = Mod.clock,
    }
end

local function placementFloat(cam, chorus)
    local pitch = cam.pitch
    local lead = math.min(LEAD_MAX, (Mod.speed or 0) * LEAD)
    local jitter = (math.random() - 0.5) * 1.2
    if pitch < LOOK_DOWN then
        local d = clamp(EYE / -pitch, 2.5, 9)
        local r = (math.random() - 0.5) * 2.4
        return {
            x = cam.x + cam.fx * (d + lead) + cam.rx * r,
            y = cam.y + cam.fy * (d + lead) + cam.ry * r,
            z = cam.z - EYE + 0.25,
            world = chorus and 0.6 or 0.3,
        }
    end
    if chorus or pitch > LOOK_UP then
        local d = 22 + 25 * math.max(0, pitch) + lead
        local flat = math.sqrt(math.max(0.05, 1 - pitch * pitch))
        local up = math.max(pitch, 0.35) / flat
        return {
            x = cam.x + cam.fx * d + cam.rx * jitter * 4,
            y = cam.y + cam.fy * d + cam.ry * jitter * 4,
            z = cam.z + d * math.min(up, 2.5),
            world = chorus and 3 or 2.2,
        }
    end
    Mod.spot = Mod.spot % #SPOTS + 1
    local spot = SPOTS[Mod.spot]
    local d = spot.d + lead
    return {
        x = cam.x + cam.fx * d + cam.rx * (spot.r + jitter),
        y = cam.y + cam.fy * d + cam.ry * (spot.r + jitter),
        z = cam.z + pitch * d + spot.h,
        world = 1,
    }
end

local function clearAll()
    for _, t in ipairs(Mod.texts) do
        if not t.dying then
            t.dying = Mod.clock
        end
    end
end

local function spawn(text, chorus)
    local cam = cameraBasis()
    if not cam then
        return
    end
    local where = placementFloat(cam, chorus)
    clearAll()
    local t = {
        text = text,
        words = splitWords(text),
        chorus = chorus,
        born = Mod.clock,
        sung = -1,
        x = where.x,
        y = where.y,
        z = where.z,
        world = where.world,
        revealAt = {},
        wordK = {},
    }
    local builder = buildWordInk
    t.wordMode = true
    if not Mod.walls then
        builder = buildFloatInk
        t.wordMode = false
    end
    local ok, built = pcall(builder, t)
    t.ink = ok and built
    if not ok then
        Mod.status = "texte du jeu indisponible : " .. tostring(built)
        t.wordBoxes = nil
    end
    if not t.ink then
        t.wordMode = false
    end
    Mod.renderer = t.ink and "textes du jeu" or "ImGui (secours)"
    table.insert(Mod.texts, t)
    while #Mod.texts > MAX_TEXTS do
        dropInk(table.remove(Mod.texts, 1))
    end
end

local function current()
    for i = #Mod.texts, 1, -1 do
        if not Mod.texts[i].dying then
            return Mod.texts[i]
        end
    end
end

local function poll()
    local rows = readFeed()
    if not rows or #rows == 0 then
        Mod.status = "pas de lien avec FollowTheLyrics"
        return
    end
    if rows[1] == "off" then
        if Mod.alive then
            clearAll()
        end
        Mod.alive = false
        Mod.status = "FollowTheLyrics est fermé"
        return
    end
    if rows[1] ~= Mod.lastBeat then
        Mod.lastBeat = rows[1]
        Mod.beatAt = Mod.clock
        Mod.alive = true
        Mod.status = "connecté à FollowTheLyrics"
    elseif Mod.clock - Mod.beatAt > DEAD_AFTER then
        if Mod.alive then
            clearAll()
        end
        Mod.alive = false
        Mod.status = "FollowTheLyrics ne répond plus"
        return
    end
    local id, chorus = rows[2] or "", rows[3] == "1"
    local sung, text = tonumber(rows[4]) or -1, rows[5] or ""
    if id ~= Mod.lastId then
        Mod.lastId = id
        if text ~= "" and Mod.enabled then
            spawn(text, chorus)
        else
            clearAll()
        end
    end
    local t = current()
    if t then
        t.sung = sung
    end
end

local function inFront(t, cam)
    local dx, dy, dz = t.x - cam.x, t.y - cam.y, t.z - cam.z
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
    local flat = math.sqrt(dx * dx + dy * dy)
    if dist < 0.5 or flat < 0.01 then
        return false, dist
    end
    return (dx * cam.fx + dy * cam.fy) / flat > 0.25, dist
end

local function alphaOf(t)
    local a = math.min(1, (Mod.clock - t.born) / FADE_IN)
    if t.dying then
        a = a * math.max(0, 1 - (Mod.clock - t.dying) / FADE_OUT)
    end
    return a
end

local function litWords(t)
    if t.dying then
        return #t.words
    end
    if t.sung >= 0 then
        return t.sung
    end
    return math.floor((Mod.clock - t.born) / WORD_PACE) + 1
end

local function scaleOf(t, dist)
    return clamp(Mod.size * (t.world or 1) * 7 / math.max(dist, 1), 0.2, 2.5)
end

local function hudSize(root)
    local w, h
    pcall(function()
        local s = root:GetSize()
        if s and s.X and s.Y and s.X > 100 and s.Y > 100 then
            w, h = s.X, s.Y
        end
    end)
    if w then
        return w, h, "mesurée"
    end
    local dw, dh = GetDisplayResolution()
    return 1080 * dw / dh, 1080, "supposée"
end

local function fitScreen(t, sx, sy, vw, vh)
    local fs = fontSizeOf(t)
    local width = #t.text * fs * 0.5 * sx
    local height = fs * sy
    local k = math.min(1, MAX_WIDTH * vw / math.max(width, 1), MAX_HEIGHT * vh / math.max(height, 1))
    return sx * k, sy * k
end

local function revealFloat(t)
    local lit = litWords(t)
    for i, cell in ipairs(t.cells) do
        if i <= lit and not t.revealAt[i] then
            t.revealAt[i] = Mod.clock
        end
        local r = t.revealAt[i]
        local k = r and math.min(1, (Mod.clock - r) / WORD_FADE) or 0
        local e = 1 - (1 - k) ^ 3
        local key = math.floor(e * 100) + Mod.glow * 1000
        if key ~= t.wordK[i] then
            t.wordK[i] = key
            local lift = vec2(0, (1 - e) * WORD_RISE)
            cell:SetOpacity(e)
            cell:SetTranslation(lift)
            for _, layer in ipairs(t.glowLayers) do
                local g = layer.cells[i]
                g:SetOpacity(e * Mod.glow * layer.weight)
                g:SetTranslation(lift)
            end
        end
    end
end

local function setGlowSpread(t, s)
    if t.glowScale and math.abs(t.glowScale - s) / s < 0.06 then
        return
    end
    t.glowScale = s
    for i, layer in ipairs(t.glowLayers) do
        local o = GLOW[i]
        layer.panel:SetTranslation(vec2(o[1] / s, o[2] / s))
    end
end

local function wordFrame(p, cam, vw, vh, m)
    if not pointInFront(p.x, p.y, cam) then
        return nil
    end
    if not p.virtual then
        local toCam = (cam.x - p.x) * p.nx + (cam.y - p.y) * p.ny
        if toCam <= 0.2 then
            return nil
        end
    end
    local step = 0.25
    local u0, v0 = projectPoint(p.x, p.y, p.z)
    local u1, v1 = projectPoint(p.x + p.tx * step, p.y + p.ty * step, p.z)
    local u2, v2 = projectPoint(p.x, p.y, p.z + step)
    if not u0 or not u1 or not u2 then
        return nil
    end
    local ax, ay = (u1 - u0) * vw / step, (v1 - v0) * vh / step
    local cx, cy = -(u2 - u0) * vw / step, -(v2 - v0) * vh / step
    local la = math.sqrt(ax * ax + ay * ay)
    if la < 0.001 or ax <= 0 then
        return nil
    end
    local sx = la * m
    local sy = math.abs(ax * cy - ay * cx) / la * m
    local angle = math.deg(atan2(ay, ax)) * (Mod.rotFlip and -1 or 1)
    return u0, v0, sx, sy, angle
end

local function updateWords(t, cam)
    local a = alphaOf(t)
    local vw, vh, how = hudSize(t.root)
    Mod.hud = string.format("%d x %d (%s)", vw, vh, how)
    local lit = litWords(t)
    local fs = fontSizeOf(t)
    for i, wb in ipairs(t.wordBoxes) do
        if i <= lit and not wb.p and not t.dying then
            placeWord(t, i, cam)
        end
        local p = wb.p
        if not p or a <= 0.01 then
            wb.box:SetVisible(false)
        else
            local k = math.min(1, (Mod.clock - p.at) / WORD_FADE)
            local e = 1 - (1 - k) ^ 3
            local u, v, sx, sy, angle = wordFrame(p, cam, vw, vh, p.letter / fs)
            if u and Mod.clock >= (wb.nextOcc or 0) then
                wb.nextOcc = Mod.clock + OCCLUDE_EVERY + math.random() * 0.05
                wb.occluded = hiddenFrom(cam, p.x, p.y, p.z, not p.virtual and p.nx or nil, not p.virtual and p.ny or nil)
            end
            local target = (u and not wb.occluded) and 1 or 0
            wb.seen = (wb.seen or target) + (target - (wb.seen or target)) * math.min(1, Mod.dt * OCCLUDE_FADE)
            if not u or sx < 0.04 or wb.seen < 0.02 then
                wb.box:SetVisible(false)
            else
                local pop = 1 + TAG_POP * (1 - e)
                wb.box:SetVisible(true)
                wb.box:SetOpacity(a * wb.seen)
                wb.box:SetTranslation(vec2((u - 0.5) * vw * Mod.posScale, (v - 0.5) * vh * Mod.posScale))
                wb.box:SetRotation(angle)
                wb.box:SetScale(vec2(sx * pop, sy * pop))
                wb.main:SetOpacity(e)
                local s = math.max(0.05, (sx + sy) * 0.5 * pop)
                local flash = 1 + 1.5 * (1 - e)
                for gi, g in ipairs(wb.glows) do
                    local o = GLOW[gi]
                    g:SetTranslation(vec2(o[1] / s, o[2] / s))
                    g:SetOpacity(math.min(1, e * Mod.glow * o[3] * flash))
                end
            end
        end
    end
end

local function updateFloat(t, cam)
    local a = alphaOf(t)
    if a <= 0.01 then
        t.box:SetVisible(false)
        return
    end
    local vw, vh, how = hudSize(t.root)
    Mod.hud = string.format("%d x %d (%s)", vw, vh, how)
    local u, v, sx, sy
    local front, dist = inFront(t, cam)
    if front then
        u, v = projectPoint(t.x, t.y, t.z)
        sx = scaleOf(t, dist)
        sy = sx
    end
    if not u or sx < 0.06 then
        t.box:SetVisible(false)
        return
    end
    sx, sy = fitScreen(t, sx, sy, vw, vh)
    t.box:SetVisible(true)
    t.box:SetOpacity(a)
    t.box:SetTranslation(vec2((u - 0.5) * vw * Mod.posScale, (v - 0.5) * vh * Mod.posScale))
    t.box:SetRotation(0)
    t.box:SetScale(vec2(sx, sy))
    setGlowSpread(t, math.max(0.05, (sx + sy) * 0.5))
    revealFloat(t)
end

local function updateInk(t, cam)
    if t.wordBoxes then
        updateWords(t, cam)
    else
        updateFloat(t, cam)
    end
end

local FLAGS = 0

local function drawImGui(i, t, cam)
    local a = alphaOf(t)
    if a <= 0.01 then
        return
    end
    local front, dist = inFront(t, cam)
    if not front then
        return
    end
    local u, v = projectPoint(t.x, t.y, t.z)
    if not u then
        return
    end
    local w, h = GetDisplayResolution()
    local scale = scaleOf(t, dist) * (t.chorus and 3.5 or 2.4)
    ImGui.SetNextWindowPos(u * w, v * h, ImGuiCond.Always, 0.5, 0.5)
    if ImGui.Begin("##ftl" .. i, FLAGS) then
        ImGui.SetWindowFontScale(scale)
        ImGui.TextColored(1, 1, 1, a, t.text)
    end
    ImGui.End()
end

registerForEvent("onInit", function()
    math.randomseed(os.time())
    FLAGS = ImGuiWindowFlags.NoTitleBar
        + ImGuiWindowFlags.NoResize
        + ImGuiWindowFlags.NoMove
        + ImGuiWindowFlags.NoScrollbar
        + ImGuiWindowFlags.NoBackground
        + ImGuiWindowFlags.NoInputs
        + ImGuiWindowFlags.AlwaysAutoResize
        + ImGuiWindowFlags.NoSavedSettings
        + ImGuiWindowFlags.NoFocusOnAppearing
        + ImGuiWindowFlags.NoNav
    print("[FollowTheLyrics] mod chargé")
end)

registerForEvent("onShutdown", function()
    for _, t in ipairs(Mod.texts) do
        dropInk(t)
    end
end)

registerForEvent("onOverlayOpen", function()
    Mod.overlay = true
end)

registerForEvent("onOverlayClose", function()
    Mod.overlay = false
end)

registerForEvent("onUpdate", function(dt)
    Mod.clock = Mod.clock + dt
    Mod.dt = dt
    local okCar, car = pcall(function()
        return Game.GetMountedVehicle(Game.GetPlayer())
    end)
    Mod.inCar = okCar and car ~= nil
    Mod.skip = Mod.inCar and CAR_SKIP or 0
    local okMove, dx, dy, dz = pcall(trackMotion, dt)
    if okMove then
        carry(dx, dy, dz)
    end
    Mod.pollIn = Mod.pollIn - dt
    if Mod.pollIn <= 0 then
        Mod.pollIn = POLL
        local ok, err = pcall(poll)
        if not ok then
            Mod.status = "erreur : " .. tostring(err)
        end
    end
    local kept = {}
    for _, t in ipairs(Mod.texts) do
        if not t.dying or Mod.clock - t.dying < FADE_OUT then
            if not t.wordMode then
                t.z = t.z + 0.15 * dt
            end
            kept[#kept + 1] = t
        else
            dropInk(t)
        end
    end
    Mod.texts = kept
    if not Mod.enabled then
        return
    end
    local cam = cameraBasis()
    if not cam then
        return
    end
    if Mod.walls then
        pcall(scanStep, cam, SCAN_PER_FRAME)
    end
    for _, t in ipairs(Mod.texts) do
        if t.ink and t.box then
            local ok, err = pcall(updateInk, t, cam)
            if not ok then
                Mod.status = "erreur d'affichage : " .. tostring(err)
                dropInk(t)
                t.ink = false
                t.wordMode = false
            end
        end
    end
end)

registerForEvent("onDraw", function()
    if Mod.overlay then
        if ImGui.Begin("FollowTheLyrics") then
            ImGui.Text(Mod.status)
            ImGui.Text("Rendu : " .. Mod.renderer)
            ImGui.Text("HUD : " .. Mod.hud)
            local fresh = 0
            for _, h in pairs(Mod.hits) do
                if Mod.clock - h.at <= SCAN_FRESH then
                    fresh = fresh + 1
                end
            end
            ImGui.Text("Murs : " .. Mod.wallInfo .. " (" .. fresh .. " surfaces autour)")
            local bad = {}
            for g in pairs(Mod.badGroups) do
                bad[#bad + 1] = g
            end
            ImGui.Text(string.format(
                "Vitesse : %.0f km/h%s | obstacles ignorés : %s",
                (Mod.speed or 0) * 3.6,
                Mod.inCar and " (voiture)" or "",
                #bad > 0 and table.concat(bad, ", ") or "aucun"
            ))
            Mod.enabled = ImGui.Checkbox("Paroles dans le jeu", Mod.enabled)
            Mod.walls = ImGui.Checkbox("Taguer sur les murs", Mod.walls)
            Mod.size = ImGui.SliderFloat("Taille", Mod.size, 0.4, 2.5)
            Mod.glow = ImGui.SliderFloat("Glow", Mod.glow, 0, 0.35)
            Mod.posScale = ImGui.SliderFloat("Correction position", Mod.posScale, 0.25, 2.5)
            if ImGui.BeginCombo("Police", FONTS[Mod.font].name) then
                for i, f in ipairs(FONTS) do
                    if ImGui.Selectable(f.name, i == Mod.font) then
                        Mod.font = i
                    end
                end
                ImGui.EndCombo()
            end
            Mod.rotFlip = ImGui.Checkbox("Inverser l'inclinaison sur les murs", Mod.rotFlip)
            Mod.flipY = ImGui.Checkbox("Inverser la hauteur", Mod.flipY)
            if ImGui.Button("Tester une ligne") then
                spawn("Monte le son encore une fois ce soir", false)
            end
            ImGui.SameLine()
            if ImGui.Button("Tester un refrain") then
                spawn("Encore une fois", true)
            end
        end
        ImGui.End()
    end
    if not Mod.enabled then
        return
    end
    local cam
    for i, t in ipairs(Mod.texts) do
        if not t.ink then
            cam = cam or cameraBasis()
            if cam then
                pcall(drawImGui, i, t, cam)
            end
        end
    end
end)

return Mod
