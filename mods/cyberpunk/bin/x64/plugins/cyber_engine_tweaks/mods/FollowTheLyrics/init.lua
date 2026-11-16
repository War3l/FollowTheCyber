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

local LETTER_GLOW = {}
for i = 0, 5 do
    local a = i * math.pi / 3
    LETTER_GLOW[#LETTER_GLOW + 1] = { math.cos(a) * 2.2, math.sin(a) * 2.2, 1.0 }
end
for i = 0, 3 do
    local a = (i + 0.5) * math.pi / 2
    LETTER_GLOW[#LETTER_GLOW + 1] = { math.cos(a) * 5, math.sin(a) * 5, 0.55 }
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
local SCAN_FRESH = 1.2
local OCCLUDERS = { "Static", "Dynamic", "Vehicle", "Terrain", "Destructible", "Foliage" }
local OCCLUDE_EVERY = 0.12
local OCCLUDE_FADE = 10
local CAR_SKIP = 4.5
local AHEAD_TIME = 1.0

local SURF_NEAR = 2.5
local SURF_FAR = 30
local SURF_IDEAL = 9
local LETTER_PER_M = 0.045
local LETTER_MIN = 0.16
local LETTER_MAX = 2.0
local CHORUS_BOOST = 1.5
local PLANE_TOL = 0.05
local SPOT_TOL = 0.3
local NORMAL_TOL = 0.97
local SAMPLE_STEP = 0.35
local PAINT_OFFSET = 0.02
local ROW_GAP = 1.25
local MAX_ROWS = 3
local CHAR_EM = 0.5
local SPACE_EM = 0.3
local TAG_POP = 0.3
local SCREEN_EDGE = 0.04
local SCREEN_START = 0.1
local DIFF_STEP = 0.1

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

local function clamp(x, lo, hi)
    return math.max(lo, math.min(hi, x))
end

local function utf8chars(s)
    local out = {}
    for ch in string.gmatch(s, "[%z\1-\127\194-\244][\128-\191]*") do
        out[#out + 1] = ch
    end
    return out
end

local function splitWords(text)
    local words = {}
    for w in string.gmatch(text, "%S+") do
        words[#words + 1] = w
    end
    return words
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
    return { x = pos.x, y = pos.y, z = pos.z + EYE, fx = fx, fy = fy, pitch = fz, rx = fy, ry = -fx }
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

local function shift(o, dx, dy, dz, k)
    o.x, o.y, o.z = o.x + dx * k, o.y + dy * k, o.z + dz * k
end

local function carry(dx, dy, dz)
    local s = Mod.speed or 0
    local k = clamp((s - FOLLOW_FROM) / (FOLLOW_FULL - FOLLOW_FROM), 0, 1)
    if k <= 0 then
        return
    end
    for _, t in ipairs(Mod.texts) do
        if not t.wordMode then
            shift(t, dx, dy, dz, k)
        elseif t.wordBoxes then
            local kv = k * VIRTUAL_CARRY
            for _, wb in ipairs(t.wordBoxes) do
                if wb.p and wb.p.virtual then
                    shift(wb.p, dx, dy, dz, kv)
                end
            end
            local seg = t.seg
            if seg and seg.virtual then
                shift(seg.cur, dx, dy, dz, kv)
                shift(seg.row, dx, dy, dz, kv)
                shift(seg.f, dx, dy, dz, kv)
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
    local nl = math.sqrt(n.x * n.x + n.y * n.y + n.z * n.z)
    if nl < 0.001 then
        return nil
    end
    return { x = p.x, y = p.y, z = p.z, nx = n.x / nl, ny = n.y / nl, nz = n.z / nl }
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

local function hiddenFrom(cam, px, py, pz, f)
    local ox, oy, oz = px, py, pz
    if f and not f.virtual then
        ox, oy, oz = px + f.nx * 0.3, py + f.ny * 0.3, pz + f.nz * 0.3
    end
    local dx, dy, dz = ox - cam.x, oy - cam.y, oz - cam.z
    local len = math.sqrt(dx * dx + dy * dy + dz * dz)
    if len < 0.5 then
        return false
    end
    local sx, sy, sz = rayStart(cam, dx, dy, dz, len)
    if sx == cam.x and sy == cam.y and sz == cam.z then
        local k = math.min(0.5, len * 0.5) / len
        sx, sy, sz = cam.x + dx * k, cam.y + dy * k, cam.z + dz * k
    end
    return blocked(ox, oy, oz, sx, sy, sz)
end

local function surfaceAt(cam, px, py, pz, f)
    local dx, dy, dz = px - cam.x, py - cam.y, pz - cam.z
    local len = math.sqrt(dx * dx + dy * dy + dz * dz)
    if len < 0.3 then
        return false
    end
    local reach = (len + 0.6) / len
    local ax, ay, az = rayStart(cam, dx, dy, dz, len)
    local r = raycast(ax, ay, az, cam.x + dx * reach, cam.y + dy * reach, cam.z + dz * reach)
    if not r then
        return false
    end
    local plane = (r.x - f.ox) * f.nx + (r.y - f.oy) * f.ny + (r.z - f.oz) * f.nz
    if math.abs(plane) > PLANE_TOL then
        return false
    end
    local ex, ey, ez = r.x - px, r.y - py, r.z - pz
    if ex * ex + ey * ey + ez * ez > SPOT_TOL * SPOT_TOL then
        return false
    end
    return r.nx * f.nx + r.ny * f.ny + r.nz * f.nz >= NORMAL_TOL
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
        local hit = raycast(
            cam.x + dx * skip,
            cam.y + dy * skip,
            cam.z + dz * skip,
            cam.x + dx * range,
            cam.y + dy * range,
            cam.z + dz * range
        )
        local keep = nil
        if hit and math.abs(hit.nz) < 0.35 then
            local facing = -(dx * hit.nx + dy * hit.ny + dz * hit.nz)
            if facing > 0.2 then
                keep = { x = hit.x, y = hit.y, z = hit.z, nx = hit.nx, ny = hit.ny, nz = hit.nz, at = Mod.clock }
            end
        end
        Mod.hits[Mod.scanIdx] = keep
    end
end

local function fontSizeOf(t)
    return t.chorus and CHORUS_FONT or BASE_FONT
end

local function makeText(content, size)
    local font = FONTS[Mod.font] or FONTS[1]
    local w = inkText.new()
    w:SetAnchor(inkEAnchor.Centered)
    w:SetAnchorPoint(vec2(0.5, 0.5))
    w:SetFontFamily(font.path, font.style)
    w:SetFontSize(size)
    w:SetLetterCase(textLetterCase.OriginalCase)
    w:SetTintColor(color(1))
    w:SetText(content)
    pcall(function()
        w:SetFitToContent(true)
    end)
    w:SetOpacity(0)
    return w
end

local function makeLayer(words, size)
    local panel = inkHorizontalPanel.new()
    panel:SetAnchor(inkEAnchor.Centered)
    panel:SetAnchorPoint(vec2(0.5, 0.5))
    local cells = {}
    for i, w in ipairs(words) do
        local cell = makeText(i < #words and (w .. " ") or w, size)
        cell:SetAnchor(inkEAnchor.TopLeft)
        cell:Reparent(panel, -1)
        cells[i] = cell
    end
    return panel, cells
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

local function buildWordInk(t)
    local root = hudRoot()
    if not root then
        return false
    end
    local size = fontSizeOf(t)
    t.wordBoxes = {}
    for i, word in ipairs(t.words) do
        local letters = {}
        for j, ch in ipairs(utf8chars(word)) do
            local box = inkCanvas.new()
            box:SetAnchor(inkEAnchor.Centered)
            box:SetAnchorPoint(vec2(0.5, 0.5))
            box:SetVisible(false)
            local glows = {}
            for gi = 1, #LETTER_GLOW do
                local g = makeText(ch, size)
                g:Reparent(box, -1)
                glows[gi] = g
            end
            local main = makeText(ch, size)
            main:Reparent(box, -1)
            box:Reparent(root, -1)
            letters[j] = { box = box, main = main, glows = glows, ch = ch }
        end
        t.wordBoxes[i] = { letters = letters }
    end
    t.box, t.root = true, root
    return true
end

local function dropInk(t)
    if t.root and t.wordBoxes then
        for _, wb in ipairs(t.wordBoxes) do
            for _, l in ipairs(wb.letters or {}) do
                pcall(function()
                    t.root:RemoveChild(l.box)
                end)
            end
        end
    elseif t.box and t.root then
        pcall(function()
            t.root:RemoveChild(t.box)
        end)
    end
    t.box = nil
end

local function letterPx(t, l)
    if not l.px then
        local ok, size = pcall(function()
            return l.main:GetDesiredSize()
        end)
        if ok and size and size.X and size.X >= 1 then
            l.px = size.X
        end
    end
    return l.px or fontSizeOf(t) * CHAR_EM
end

local function wordPx(t, i)
    local total = 0
    for _, l in ipairs(t.wordBoxes[i].letters) do
        total = total + letterPx(t, l)
    end
    return total
end

local function wordMeters(t, i, letter)
    return wordPx(t, i) * letter / fontSizeOf(t)
end

local function frameFrom(h, cam)
    local nx, ny, nz = h.nx, h.ny, h.nz or 0
    local ux, uy, uz = -nx * nz, -ny * nz, 1 - nz * nz
    local ul = math.sqrt(ux * ux + uy * uy + uz * uz)
    if ul < 0.2 then
        return nil
    end
    ux, uy, uz = ux / ul, uy / ul, uz / ul
    local tx, ty, tz = uy * nz - uz * ny, uz * nx - ux * nz, ux * ny - uy * nx
    local u0 = projectPoint(h.x, h.y, h.z)
    local u1 = projectPoint(h.x + tx * 0.5, h.y + ty * 0.5, h.z + tz * 0.5)
    if u0 and u1 and pointInFront(h.x + tx * 0.5, h.y + ty * 0.5, cam) then
        if u1 < u0 then
            tx, ty, tz = -tx, -ty, -tz
        end
    elseif tx * cam.rx + ty * cam.ry < 0 then
        tx, ty, tz = -tx, -ty, -tz
    end
    return {
        x = h.x + nx * PAINT_OFFSET,
        y = h.y + ny * PAINT_OFFSET,
        z = h.z + nz * PAINT_OFFSET,
        ox = h.x,
        oy = h.y,
        oz = h.z,
        nx = nx,
        ny = ny,
        nz = nz,
        tx = tx,
        ty = ty,
        tz = tz,
        ux = ux,
        uy = uy,
        uz = uz,
    }
end

local function along(f, o, s, h)
    return o.x + f.tx * s + f.ux * h, o.y + f.ty * s + f.uy * h, o.z + f.tz * s + f.uz * h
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

local function samePlane(a, b)
    if not a or not b or a.virtual or b.virtual then
        return false
    end
    local d = (b.x - a.x) * a.nx + (b.y - a.y) * a.ny + (b.z - a.z) * (a.nz or 0)
    return a.nx * b.nx + a.ny * b.ny + (a.nz or 0) * (b.nz or 0) > 0.95 and math.abs(d) < 0.6
end

local function wordFits(seg, cam, cx, cy, cz, half)
    local f = seg.f
    if not visibleAt(cx, cy, cz, cam, SCREEN_EDGE) then
        return false
    end
    if seg.virtual then
        return true
    end
    local toCam = (cam.x - cx) * f.nx + (cam.y - cy) * f.ny + (cam.z - cz) * f.nz
    if toCam < 0.3 then
        return false
    end
    local ahead = (cx - cam.x) * cam.fx + (cy - cam.y) * cam.fy
    if ahead < (Mod.speed or 0) * AHEAD_TIME * 0.6 then
        return false
    end
    if occupied(cx, cy, cz, half, seg) then
        return false
    end
    local o = { x = cx, y = cy, z = cz }
    local steps = math.max(1, math.ceil(half * 2 / SAMPLE_STEP))
    for _, h in ipairs({ -0.32 * seg.letter, 0.42 * seg.letter }) do
        for k = 0, steps do
            local s = -half + (2 * half) * k / steps
            local x, y, z = along(f, o, s, h)
            if not surfaceAt(cam, x, y, z, f) then
                return false
            end
        end
    end
    return not hiddenFrom(cam, cx, cy, cz, f)
end

local function surfaceCandidates(cam, t)
    local list = {}
    local last = t.seg and t.seg.f or Mod.lastSurface
    local speed = Mod.speed or 0
    local near = math.max(SURF_NEAR, (Mod.skip or 0) + 0.5, speed * AHEAD_TIME)
    local far = SURF_FAR + speed * 2
    local ideal = SURF_IDEAL + speed * AHEAD_TIME * 1.5
    for _, h in pairs(Mod.hits) do
        if Mod.clock - h.at <= SCAN_FRESH then
            local dx, dy, dz = h.x - cam.x, h.y - cam.y, h.z - cam.z
            local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
            local toCam = -(dx * h.nx + dy * h.ny + dz * h.nz)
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
                        if Mod.lastU then
                            score = score + math.abs(u - Mod.lastU) * 3.5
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

local function newSegment(f, letter, virtual)
    return {
        f = f,
        letter = letter,
        virtual = virtual,
        rows = 1,
        count = 0,
        width = 0,
        cur = { x = f.x, y = f.y, z = f.z },
        row = { x = f.x, y = f.y, z = f.z },
    }
end

local function startSegment(t, i, cam)
    local tries = 0
    for _, c in ipairs(surfaceCandidates(cam, t)) do
        tries = tries + 1
        if tries > 5 then
            break
        end
        local f = frameFrom(c.h, cam)
        if f then
            local letter = clamp(c.dist * LETTER_PER_M, LETTER_MIN, LETTER_MAX) * Mod.size
            if t.chorus then
                letter = math.min(LETTER_MAX * 1.4, letter * CHORUS_BOOST)
            end
            local seg = newSegment(f, letter, false)
            local w = wordMeters(t, i, letter)
            for _, k in ipairs({ 0, -0.6, 0.6, -1.2, 1.2, -2 }) do
                local cx, cy, cz = along(f, f, w * k, 0)
                if wordFits(seg, cam, cx, cy, cz, w * 0.5) then
                    seg.cur.x, seg.cur.y, seg.cur.z = along(f, { x = cx, y = cy, z = cz }, -w * 0.5, 0)
                    seg.row.x, seg.row.y, seg.row.z = seg.cur.x, seg.cur.y, seg.cur.z
                    Mod.wallInfo = string.format("mur à %.0f m, lettres %.2f m", c.dist, letter)
                    return seg
                end
            end
        end
    end
    return nil
end

local function virtualSegment(t, i, cam)
    local pitch = clamp(cam.pitch, -0.25, 0.5)
    local d = math.min(VIRTUAL_FAR, math.max(VIRTUAL_D, (Mod.skip or 0) + 3) + (Mod.speed or 0) * AHEAD_TIME)
    local letter = VIRTUAL_LETTER * Mod.size * (t.chorus and CHORUS_BOOST or 1) * d / VIRTUAL_D
    local f = {
        virtual = true,
        x = cam.x + cam.fx * d,
        y = cam.y + cam.fy * d,
        z = cam.z + pitch * d,
        nx = -cam.fx,
        ny = -cam.fy,
        nz = 0,
        tx = cam.rx,
        ty = cam.ry,
        tz = 0,
        ux = 0,
        uy = 0,
        uz = 1,
    }
    f.ox, f.oy, f.oz = f.x, f.y, f.z
    local seg = newSegment(f, letter, true)
    seg.maxRow = VIRTUAL_ROW * d / VIRTUAL_D
    local remaining = 0
    for k = i, #t.words do
        remaining = remaining + wordMeters(t, k, letter) + letter * SPACE_EM
    end
    local half = math.min(remaining, seg.maxRow) * 0.5
    seg.cur.x, seg.cur.y, seg.cur.z = along(f, f, -half, 0)
    seg.row.x, seg.row.y, seg.row.z = seg.cur.x, seg.cur.y, seg.cur.z
    Mod.wallInfo = "aucun mur visible, texte devant toi"
    return seg
end

local function tryOnSegment(t, i, cam, seg)
    local w = wordMeters(t, i, seg.letter)
    local gap = seg.count > 0 and seg.letter * SPACE_EM or 0
    if seg.virtual and seg.count > 0 and seg.width + gap + w > seg.maxRow then
        return nil
    end
    local cx, cy, cz = along(seg.f, seg.cur, gap + w * 0.5, 0)
    if wordFits(seg, cam, cx, cy, cz, w * 0.5) then
        return cx, cy, cz, w, gap
    end
    return nil
end

local function snapshot(seg)
    return { seg.cur.x, seg.cur.y, seg.cur.z, seg.row.x, seg.row.y, seg.row.z, seg.rows, seg.count, seg.width }
end

local function restore(seg, s)
    seg.cur.x, seg.cur.y, seg.cur.z, seg.row.x, seg.row.y, seg.row.z, seg.rows, seg.count, seg.width = unpackList(s)
end

local function newRow(seg)
    if seg.rows >= MAX_ROWS then
        return false
    end
    seg.row.x, seg.row.y, seg.row.z = along(seg.f, seg.row, 0, -ROW_GAP * seg.letter)
    seg.cur.x, seg.cur.y, seg.cur.z = seg.row.x, seg.row.y, seg.row.z
    seg.rows = seg.rows + 1
    seg.count = 0
    seg.width = 0
    return true
end

local function placeWord(t, i, cam)
    local seg = t.seg
    local cx, cy, cz, w, gap
    if seg then
        cx, cy, cz, w, gap = tryOnSegment(t, i, cam, seg)
        if not cx then
            local saved = snapshot(seg)
            if newRow(seg) then
                cx, cy, cz, w, gap = tryOnSegment(t, i, cam, seg)
            end
            if not cx then
                restore(seg, saved)
            end
        end
    end
    if not cx then
        seg = Mod.walls and startSegment(t, i, cam) or nil
        if not seg then
            seg = virtualSegment(t, i, cam)
        end
        t.seg = seg
        cx, cy, cz, w, gap = tryOnSegment(t, i, cam, seg)
        if not cx then
            w, gap = wordMeters(t, i, seg.letter), 0
            cx, cy, cz = along(seg.f, seg.cur, w * 0.5, 0)
        end
    end
    seg.cur.x, seg.cur.y, seg.cur.z = along(seg.f, seg.cur, gap + w, 0)
    seg.count = seg.count + 1
    seg.width = seg.width + gap + w
    local u = projectPoint(cx, cy, cz)
    if u and not seg.virtual then
        Mod.lastU = u
        Mod.lastSurface = { x = cx, y = cy, z = cz, nx = seg.f.nx, ny = seg.f.ny, nz = seg.f.nz }
    end
    t.wordBoxes[i].p = {
        x = cx,
        y = cy,
        z = cz,
        f = seg.f,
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
    local f = p.f
    if not pointInFront(p.x, p.y, cam) then
        return nil
    end
    if not f.virtual then
        local toCam = (cam.x - p.x) * f.nx + (cam.y - p.y) * f.ny + (cam.z - p.z) * f.nz
        if toCam <= 0.05 then
            return nil
        end
    end
    local d = DIFF_STEP
    local a1, b1 = projectPoint(p.x + f.tx * d, p.y + f.ty * d, p.z + f.tz * d)
    local a0, b0 = projectPoint(p.x - f.tx * d, p.y - f.ty * d, p.z - f.tz * d)
    local c1, e1 = projectPoint(p.x + f.ux * d, p.y + f.uy * d, p.z + f.uz * d)
    local c0, e0 = projectPoint(p.x - f.ux * d, p.y - f.uy * d, p.z - f.uz * d)
    if not a1 or not a0 or not c1 or not c0 then
        return nil
    end
    local ax, ay = (a1 - a0) * vw / (2 * d), (b1 - b0) * vh / (2 * d)
    local cx, cy = (c1 - c0) * vw / (2 * d), (e1 - e0) * vh / (2 * d)
    local lc = math.sqrt(cx * cx + cy * cy)
    if lc < 0.001 then
        return nil
    end
    local across = ax * -cy + ay * cx
    if across <= 0 then
        return nil
    end
    local sx = across / lc * m
    local sy = lc * m
    local angle = math.deg(atan2(cx, -cy)) * (Mod.rotFlip and -1 or 1)
    return sx, sy, angle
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
        local sx, sy, angle
        if p and a > 0.01 then
            sx, sy, angle = wordFrame(p, cam, vw, vh, p.letter / fs)
        end
        if sx and Mod.clock >= (wb.nextOcc or 0) then
            wb.nextOcc = Mod.clock + OCCLUDE_EVERY + math.random() * 0.05
            wb.occluded = hiddenFrom(cam, p.x, p.y, p.z, p.f)
        end
        local target = (sx and not wb.occluded) and 1 or 0
        wb.seen = (wb.seen or target) + (target - (wb.seen or target)) * math.min(1, Mod.dt * OCCLUDE_FADE)
        if not sx or sx < 0.03 or wb.seen < 0.02 then
            for _, l in ipairs(wb.letters) do
                l.box:SetVisible(false)
            end
        else
            local k = math.min(1, (Mod.clock - p.at) / WORD_FADE)
            local e = 1 - (1 - k) ^ 3
            local pop = 1 + TAG_POP * (1 - e)
            local s = math.max(0.05, (sx + sy) * 0.5 * pop)
            local glowMove = not wb.glowS or math.abs(wb.glowS - s) / s > 0.06
            if glowMove then
                wb.glowS = s
            end
            local flash = 1 + 1.5 * (1 - e)
            local total = 0
            local widths = {}
            for j, l in ipairs(wb.letters) do
                widths[j] = letterPx(t, l)
                total = total + widths[j]
            end
            local m = p.letter / fs
            local cursor = -total * 0.5
            for j, l in ipairs(wb.letters) do
                local off = (cursor + widths[j] * 0.5) * m
                cursor = cursor + widths[j]
                local lx, ly, lz = along(p.f, p, off, 0)
                local u, v = projectPoint(lx, ly, lz)
                if not u then
                    l.box:SetVisible(false)
                else
                    l.box:SetVisible(true)
                    l.box:SetOpacity(a * wb.seen)
                    l.box:SetTranslation(vec2((u - 0.5) * vw * Mod.posScale, (v - 0.5) * vh * Mod.posScale))
                    l.box:SetRotation(angle)
                    l.box:SetScale(vec2(sx * pop, sy * pop))
                    if l.e ~= e or l.g ~= Mod.glow then
                        l.e, l.g = e, Mod.glow
                        l.main:SetOpacity(e)
                        for gi, g in ipairs(l.glows) do
                            g:SetOpacity(math.min(1, e * Mod.glow * LETTER_GLOW[gi][3] * flash))
                        end
                    end
                    if glowMove then
                        for gi, g in ipairs(l.glows) do
                            local o = LETTER_GLOW[gi]
                            g:SetTranslation(vec2(o[1] / s, o[2] / s))
                        end
                    end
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
