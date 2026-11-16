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

local WALL_LETTER = 0.7
local WALL_CHORUS = 1.2
local WALL_SMALLEST = 0.22
local WALL_MIN = 2.5
local WALL_MAX = 24
local WALL_FAST = 12
local WALL_SPAN = 7
local WALL_STEP = 0.5
local WALL_TOLERANCE = 0.35
local WALL_FILL = 0.85
local ROW_GAP = 1.25
local CHAR_EM = 0.5
local SPACE_EM = 0.3
local TAG_POP = 0.35
local MAX_WIDTH = 0.75
local MAX_HEIGHT = 0.16

local Mod = {
    enabled = true,
    size = 1.0,
    glow = 0.1,
    posScale = 1.0,
    walls = true,
    rotFlip = false,
    side = 1,
    wallInfo = "pas encore cherché",
    hud = "?",
    font = 1,
    flipY = false,
    texts = {},
    lastBeat = nil,
    lastId = nil,
    sung = -1,
    beatAt = 0,
    clock = 0,
    pollIn = 0,
    alive = false,
    status = "en attente de FollowTheLyrics",
    renderer = "?",
    spot = 0,
    overlay = false,
}

local SPOTS = {
    { d = 7, r = 0, h = 0.5 },
    { d = 5.5, r = 3.2, h = 0 },
    { d = 5.5, r = -3.2, h = 0 },
    { d = 9, r = 2.2, h = 1.6 },
    { d = 9, r = -2.2, h = 1.6 },
}
local EYE = 1.7
local LOOK_UP = 0.3
local LOOK_DOWN = -0.3
local FOLLOW_FROM = 1.5
local FOLLOW_FULL = 4.5
local LEAD = 0.75
local LEAD_MAX = 35
local TELEPORT = 60

local atan2 = math.atan2 or function(y, x)
    return math.atan(y, x)
end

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

local function splitWords(text)
    local words = {}
    for w in string.gmatch(text, "%S+") do
        words[#words + 1] = w
    end
    return words
end

local function makeLayer(words, size, glowLayer)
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
        t:Reparent(panel, -1)
        cells[i] = t
    end
    return panel, cells
end

local function buildInk(t)
    local root = hudRoot()
    if not root then
        return false
    end
    local box = inkCanvas.new()
    box:SetAnchor(inkEAnchor.Centered)
    box:SetAnchorPoint(vec2(0.5, 0.5))
    box:SetOpacity(0)
    local size = t.chorus and CHORUS_FONT or BASE_FONT
    t.glowLayers = {}
    for _, o in ipairs(GLOW) do
        local panel, cells = makeLayer(t.words, size, true)
        panel:SetTranslation(vec2(o[1], o[2]))
        panel:Reparent(box, -1)
        for _, cell in ipairs(cells) do
            cell:SetOpacity(0)
        end
        t.glowLayers[#t.glowLayers + 1] = { cells = cells, weight = o[3], panel = panel }
    end
    local panel, cells = makeLayer(t.words, size, false)
    panel:Reparent(box, -1)
    for _, cell in ipairs(cells) do
        cell:SetOpacity(0)
    end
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

local function buildWallInk(t)
    local root = hudRoot()
    if not root then
        return false
    end
    local size = t.chorus and CHORUS_FONT or BASE_FONT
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
    t.revealAt = {}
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
        t.wordBoxes = nil
    elseif t.box and t.root then
        pcall(function()
            t.root:RemoveChild(t.box)
        end)
    end
    t.box = nil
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
        Mod.speed = 0
        return 0, 0, 0
    end
    local v = math.sqrt(dx * dx + dy * dy) / dt
    Mod.speed = (Mod.speed or 0) + (v - (Mod.speed or 0)) * math.min(1, dt * 4)
    return dx, dy, dz
end

local function carry(dx, dy, dz)
    local s = Mod.speed or 0
    local k = math.max(0, math.min(1, (s - FOLLOW_FROM) / (FOLLOW_FULL - FOLLOW_FROM)))
    if k <= 0 then
        return
    end
    for _, t in ipairs(Mod.texts) do
        if not t.wall then
            t.x = t.x + dx * k
            t.y = t.y + dy * k
            t.z = t.z + dz * k
        end
    end
end

local function raycast(ax, ay, az, bx, by, bz)
    local ok, hit, res = pcall(function()
        return Game.GetSpatialQueriesSystem():SyncRaycastByCollisionGroup(
            Vector4.new(ax, ay, az, 1),
            Vector4.new(bx, by, bz, 1),
            "Static",
            false,
            false
        )
    end)
    if not ok then
        Mod.wallInfo = "rayons indisponibles : " .. tostring(hit)
        return nil
    end
    if not hit or not res or not res.position or not res.normal then
        return nil
    end
    local p, n = res.position, res.normal
    return { x = p.x, y = p.y, z = p.z, nx = n.x, ny = n.y, nz = n.z }
end

local function onWall(cam, px, py, pz, w)
    local dx, dy, dz = px - cam.x, py - cam.y, pz - cam.z
    local len = math.sqrt(dx * dx + dy * dy + dz * dz)
    if len < 0.3 then
        return false
    end
    local reach = (len + 0.8) / len
    local r = raycast(cam.x, cam.y, cam.z, cam.x + dx * reach, cam.y + dy * reach, cam.z + dz * reach)
    if not r then
        return false
    end
    local ex, ey, ez = r.x - px, r.y - py, r.z - pz
    if ex * ex + ey * ey + ez * ez > WALL_TOLERANCE * WALL_TOLERANCE then
        return false
    end
    return r.nx * w.nx + r.ny * w.ny > 0.85 and math.abs(r.nz) < 0.35
end

local function extent(cam, w, ux, uy, uz, limit, step)
    local reach = 0
    local d = step
    while d <= limit do
        if not onWall(cam, w.x + ux * d, w.y + uy * d, w.z + uz * d, w) then
            break
        end
        reach = d
        d = d + step
    end
    return reach
end

local function wordWidths(words, letter)
    local widths, space = {}, letter * SPACE_EM
    for i, word in ipairs(words) do
        widths[i] = utf8len(word) * letter * CHAR_EM
    end
    return widths, space
end

local function splitRows(words, rows)
    if rows == 1 or #words < 2 then
        local all = {}
        for i = 1, #words do
            all[i] = i
        end
        return { all }
    end
    local total = 0
    for _, word in ipairs(words) do
        total = total + utf8len(word) + 1
    end
    local first, acc = {}, 0
    local cut = #words
    for i, word in ipairs(words) do
        acc = acc + utf8len(word) + 1
        if acc >= total / 2 then
            cut = math.min(i, #words - 1)
            break
        end
    end
    local second = {}
    for i = 1, #words do
        if i <= cut then
            first[#first + 1] = i
        else
            second[#second + 1] = i
        end
    end
    return { first, second }
end

local function rowWidth(row, widths, space)
    local w = 0
    for k, i in ipairs(row) do
        w = w + widths[i] + (k > 1 and space or 0)
    end
    return w
end

local function fitOnWall(words, chorus, width, height)
    local target = chorus and WALL_CHORUS or WALL_LETTER
    local best
    for rows = 1, 2 do
        local layout = splitRows(words, rows)
        local unitW, unitS = wordWidths(words, 1)
        local widest = 0
        for _, row in ipairs(layout) do
            widest = math.max(widest, rowWidth(row, unitW, unitS))
        end
        local byWidth = width * WALL_FILL / math.max(widest, 0.01)
        local byHeight = height * WALL_FILL / (#layout * ROW_GAP)
        local letter = math.min(target, byWidth, byHeight)
        if not best or letter > best.letter * 1.15 then
            best = { letter = letter, rows = layout }
        end
    end
    return best
end

local function occupied(x, y, z, radius)
    for _, t in ipairs(Mod.texts) do
        if t.wall and not (t.dying and Mod.clock - t.dying > FADE_OUT * 0.5) then
            local dx, dy, dz = t.x - x, t.y - y, t.z - z
            local r = (t.halfWidth or 1) + radius
            if dx * dx + dy * dy + dz * dz < r * r then
                return true
            end
        end
    end
    return false
end

local function measureWall(cam, w, words, chorus)
    local left = extent(cam, w, -w.tx, -w.ty, 0, WALL_SPAN, WALL_STEP)
    local right = extent(cam, w, w.tx, w.ty, 0, WALL_SPAN, WALL_STEP)
    local up = extent(cam, w, 0, 0, 1, WALL_SPAN * 0.6, WALL_STEP)
    local down = extent(cam, w, 0, 0, -1, 2.0, WALL_STEP)
    local width = left + right + WALL_STEP
    local height = up + down + WALL_STEP
    local fit = fitOnWall(words, chorus, width, height)
    if fit.letter < WALL_SMALLEST then
        return nil, string.format("mur trop petit (%.1f x %.1f m)", width, height)
    end
    local shift = (right - left) * 0.5
    local zmid = w.z + (up - down) * 0.5
    local block = #fit.rows * ROW_GAP * fit.letter
    local zc = math.max(w.z - down + block * 0.5, math.min(zmid, w.z + up - block * 0.5))
    if not chorus then
        zc = math.max(w.z - down + block * 0.5, math.min(w.z + 0.2, zc))
    end
    local cx, cy = w.x + w.tx * shift, w.y + w.ty * shift
    local unitW, unitS = wordWidths(words, fit.letter)
    local half = 0
    for _, row in ipairs(fit.rows) do
        half = math.max(half, rowWidth(row, unitW, unitS) * 0.5)
    end
    if occupied(cx, cy, zc, half) then
        return nil, "mur déjà occupé"
    end
    return {
        x = cx + w.nx * 0.05,
        y = cy + w.ny * 0.05,
        z = zc,
        wall = true,
        nx = w.nx,
        ny = w.ny,
        tx = w.tx,
        ty = w.ty,
        letter = fit.letter,
        rows = fit.rows,
        halfWidth = half,
    }, string.format("mur %.1f x %.1f m, lettres %.2f m", width, height, fit.letter)
end

local function findWall(cam, chorus, words)
    local speed = Mod.speed or 0
    if speed > WALL_FAST then
        Mod.wallInfo = "trop rapide, texte flottant"
        return nil
    end
    local near = math.max(WALL_MIN, speed * 2.5)
    local far = WALL_MAX + speed * 2
    Mod.side = -Mod.side
    local s = Mod.side
    local angles = { 22 * s, 14 * s, 30 * s, -22 * s, -14 * s, -30 * s, 6 * s, -6 * s }
    local aim = chorus and 2.2 or 0.4
    local why = "aucun mur proche"
    for _, deg in ipairs(angles) do
        local a = math.rad(deg)
        local c, sn = math.cos(a), math.sin(a)
        local dx = cam.fx * c - cam.fy * sn
        local dy = cam.fx * sn + cam.fy * c
        local dz = aim / far
        local hit = raycast(cam.x, cam.y, cam.z, cam.x + dx * far, cam.y + dy * far, cam.z + dz * far)
        if hit then
            local hx, hy = hit.x - cam.x, hit.y - cam.y
            local dist = math.sqrt(hx * hx + hy * hy)
            local nflat = math.sqrt(hit.nx * hit.nx + hit.ny * hit.ny)
            if dist >= near and dist <= far and math.abs(hit.nz) < 0.35 and nflat > 0.01 then
                local nx, ny = hit.nx / nflat, hit.ny / nflat
                if (-hx * nx - hy * ny) / dist > 0.3 then
                    local tx, ty = -ny, nx
                    if tx * cam.rx + ty * cam.ry < 0 then
                        tx, ty = -tx, -ty
                    end
                    local w = { x = hit.x, y = hit.y, z = hit.z, nx = nx, ny = ny, tx = tx, ty = ty }
                    local placed, info = measureWall(cam, w, words, chorus)
                    why = info
                    if placed then
                        Mod.wallInfo = string.format("%s, à %.0f m", info, dist)
                        return placed
                    end
                end
            end
        end
    end
    if not Mod.wallInfo:find("indisponibles") then
        Mod.wallInfo = why
    end
    return nil
end

local function placement(cam, chorus, words)
    local pitch = cam.pitch
    if Mod.walls and pitch >= LOOK_DOWN and pitch <= LOOK_UP then
        local wall = findWall(cam, chorus, words)
        if wall then
            return wall
        end
    end
    local lead = math.min(LEAD_MAX, (Mod.speed or 0) * LEAD)
    local jitter = (math.random() - 0.5) * 1.2
    if pitch < LOOK_DOWN then
        local d = math.max(2.5, math.min(9, EYE / -pitch))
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
    local words = splitWords(text)
    local where = placement(cam, chorus, words)
    clearAll()
    local t = {
        text = text,
        words = words,
        rows = where.rows,
        halfWidth = where.halfWidth,
        chorus = chorus,
        born = Mod.clock,
        sung = -1,
        x = where.x,
        y = where.y,
        z = where.z,
        world = where.world,
        wall = where.wall,
        nx = where.nx,
        ny = where.ny,
        tx = where.tx,
        ty = where.ty,
        letter = where.letter,
    }
    local ok, built = pcall(t.wall and buildWallInk or buildInk, t)
    t.ink = ok and built
    if not ok then
        Mod.status = "texte du jeu indisponible : " .. tostring(built)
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

local function project(t)
    return projectPoint(t.x, t.y, t.z)
end

local function pointInFront(x, y, cam)
    local dx, dy = x - cam.x, y - cam.y
    local flat = math.sqrt(dx * dx + dy * dy)
    return flat > 0.3 and (dx * cam.fx + dy * cam.fy) / flat > 0.1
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
    return math.max(0.2, math.min(2.5, Mod.size * (t.world or 1) * 7 / math.max(dist, 1)))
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

local function revealWords(t)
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

local function fontSizeOf(t)
    return t.chorus and CHORUS_FONT or BASE_FONT
end

local function fitScreen(t, sx, sy, vw, vh)
    local fs = fontSizeOf(t)
    local width = #t.text * fs * 0.5 * sx
    local height = fs * sy
    local k = math.min(1, MAX_WIDTH * vw / math.max(width, 1), MAX_HEIGHT * vh / math.max(height, 1))
    return sx * k, sy * k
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

local function wallFrame(t, cam, px, py, pz, vw, vh, m)
    if not pointInFront(px, py, cam) then
        return nil
    end
    local step = 0.25
    local u0, v0 = projectPoint(px, py, pz)
    local u1, v1 = projectPoint(px + t.tx * step, py + t.ty * step, pz)
    local u2, v2 = projectPoint(px, py, pz + step)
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

local function layoutWall(t, widths, space)
    t.wordPos = {}
    local rows = t.rows or { {} }
    for r, row in ipairs(rows) do
        local cursor = -rowWidth(row, widths, space) * 0.5
        local rz = ((#rows - 1) * 0.5 - (r - 1)) * ROW_GAP * t.letter
        for k, i in ipairs(row) do
            if k > 1 then
                cursor = cursor + space
            end
            t.wordPos[i] = { s = cursor + widths[i] * 0.5, z = rz }
            cursor = cursor + widths[i]
        end
    end
end

local function measureWords(t)
    local fs = fontSizeOf(t)
    local widths = {}
    for i, wb in ipairs(t.wordBoxes) do
        local ok, size = pcall(function()
            return wb.main:GetDesiredSize()
        end)
        if not ok or not size or not size.X or size.X < 1 then
            return false
        end
        widths[i] = size.X * t.letter / fs
    end
    layoutWall(t, widths, t.letter * SPACE_EM)
    return true
end

local function hideWall(t)
    for _, wb in ipairs(t.wordBoxes) do
        wb.box:SetVisible(false)
    end
end

local function updateWallInk(t, cam)
    if not t.wordPos then
        local widths, space = wordWidths(t.words, t.letter)
        layoutWall(t, widths, space)
    end
    if not t.measured and Mod.clock - t.born > 0.05 then
        t.measured = measureWords(t) or Mod.clock - t.born > 1
    end
    local a = alphaOf(t)
    local toCam = (cam.x - t.x) * t.nx + (cam.y - t.y) * t.ny
    if a <= 0.01 or toCam <= 0.2 then
        hideWall(t)
        return
    end
    local vw, vh, how = hudSize(t.root)
    Mod.hud = string.format("%d x %d (%s)", vw, vh, how)
    local m = t.letter * Mod.size / fontSizeOf(t)
    local lit = litWords(t)
    for i, wb in ipairs(t.wordBoxes) do
        if i <= lit and not t.revealAt[i] then
            t.revealAt[i] = Mod.clock
        end
        local r = t.revealAt[i]
        local k = r and math.min(1, (Mod.clock - r) / WORD_FADE) or 0
        local e = 1 - (1 - k) ^ 3
        local pos = t.wordPos[i]
        local px = t.x + t.tx * pos.s * Mod.size
        local py = t.y + t.ty * pos.s * Mod.size
        local pz = t.z + pos.z * Mod.size
        local u, v, sx, sy, angle = wallFrame(t, cam, px, py, pz, vw, vh, m)
        if e <= 0.01 or not u or sx < 0.04 then
            wb.box:SetVisible(false)
        else
            local pop = 1 + TAG_POP * (1 - e)
            wb.box:SetVisible(true)
            wb.box:SetOpacity(a)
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

local function updateInk(t, cam)
    if t.wordBoxes then
        updateWallInk(t, cam)
        return
    end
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
        u, v = project(t)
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
    revealWords(t)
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
    local u, v = project(t)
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
            if not t.wall then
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
    for _, t in ipairs(Mod.texts) do
        if t.ink and t.box then
            local ok, err = pcall(updateInk, t, cam)
            if not ok then
                Mod.status = "erreur d'affichage : " .. tostring(err)
                dropInk(t)
                t.ink = false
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
            ImGui.Text("Murs : " .. Mod.wallInfo)
            Mod.enabled = ImGui.Checkbox("Paroles dans le jeu", Mod.enabled)
            Mod.walls = ImGui.Checkbox("Coller sur les murs", Mod.walls)
            Mod.rotFlip = ImGui.Checkbox("Inverser l'inclinaison sur les murs", Mod.rotFlip)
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
            Mod.flipY = ImGui.Checkbox("Inverser la hauteur", Mod.flipY)
            if ImGui.Button("Tester une ligne") then
                spawn("Monte le son encore une fois", false)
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
