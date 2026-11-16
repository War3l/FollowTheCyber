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
for i = 0, 5 do
    local a = i * math.pi / 3
    GLOW[#GLOW + 1] = { math.cos(a) * 4, math.sin(a) * 4, 1.0 }
end
for i = 0, 7 do
    local a = (i + 0.5) * math.pi / 4
    GLOW[#GLOW + 1] = { math.cos(a) * 11, math.sin(a) * 11, 0.45 }
end

local Mod = {
    enabled = true,
    size = 1.0,
    glow = 0.12,
    posScale = 1.0,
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

local function vec2(x, y)
    return Vector2.new({ X = x, Y = y })
end

local function color(a)
    return HDRColor.new({ Red = 1, Green = 1, Blue = 1, Alpha = a or 1 })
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
        t.glowLayers[#t.glowLayers + 1] = { cells = cells, weight = o[3] }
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

local function dropInk(t)
    if t.box and t.root then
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
        t.x = t.x + dx * k
        t.y = t.y + dy * k
        t.z = t.z + dz * k
    end
end

local function placement(cam, chorus)
    local pitch = cam.pitch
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
            world = chorus and 5 or 3.5,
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
    local where = placement(cam, chorus)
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
    }
    local ok, built = pcall(buildInk, t)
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

local function project(t)
    local p
    local ok = pcall(function()
        p = Game.GetCameraSystem():ProjectPoint(Vector4.new(t.x, t.y, t.z, 1))
    end)
    if not ok or not p then
        return nil
    end
    local sy = Mod.flipY and p.y or -p.y
    return (p.x + 1) * 0.5, (sy + 1) * 0.5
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

local function updateInk(t, cam)
    local a = alphaOf(t)
    local front, dist = inFront(t, cam)
    local u, v = project(t)
    if a <= 0.01 or not front or not u then
        t.box:SetVisible(false)
        return
    end
    local vw, vh, how = hudSize(t.root)
    Mod.hud = string.format("%d x %d (%s)", vw, vh, how)
    t.box:SetVisible(true)
    t.box:SetOpacity(a)
    t.box:SetTranslation(vec2((u - 0.5) * vw * Mod.posScale, (v - 0.5) * vh * Mod.posScale))
    local s = scaleOf(t, dist)
    t.box:SetScale(vec2(s, s))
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
            t.z = t.z + 0.15 * dt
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
            Mod.enabled = ImGui.Checkbox("Paroles dans le jeu", Mod.enabled)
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
