local FEED = "live.txt"
local POLL = 0.1
local DEAD_AFTER = 3.0
local FADE_IN = 0.35
local FADE_OUT = 0.9
local MAX_TEXTS = 4

local Mod = {
    enabled = true,
    size = 1.0,
    flipY = false,
    texts = {},
    lastBeat = nil,
    lastId = nil,
    beatAt = 0,
    clock = 0,
    pollIn = 0,
    alive = false,
    status = "en attente de FollowTheLyrics",
    spot = 0,
    overlay = false,
}

local SPOTS = {
    { d = 7, r = 0, h = 2.2 },
    { d = 5, r = 3.5, h = 1.6 },
    { d = 5, r = -3.5, h = 1.6 },
    { d = 9, r = 2, h = 3.5 },
    { d = 9, r = -2, h = 3.5 },
}
local SKY = { d = 30, r = 0, h = 14 }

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
    local fx, fy = fwd.x, fwd.y
    local len = math.sqrt(fx * fx + fy * fy)
    if len < 0.001 then
        fx, fy, len = 0, 1, 1
    end
    fx, fy = fx / len, fy / len
    return {
        x = pos.x,
        y = pos.y,
        z = pos.z + 1.7,
        fx = fx,
        fy = fy,
        rx = fy,
        ry = -fx,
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
    local spot
    if chorus then
        spot = SKY
    else
        Mod.spot = Mod.spot % #SPOTS + 1
        spot = SPOTS[Mod.spot]
    end
    local jitter = (math.random() - 0.5) * 1.2
    clearAll()
    table.insert(Mod.texts, {
        text = text,
        chorus = chorus,
        born = Mod.clock,
        x = cam.x + cam.fx * spot.d + cam.rx * (spot.r + jitter),
        y = cam.y + cam.fy * spot.d + cam.ry * (spot.r + jitter),
        z = cam.z - 1.7 + spot.h,
    })
    while #Mod.texts > MAX_TEXTS do
        table.remove(Mod.texts, 1)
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
    local id, chorus, text = rows[2] or "", rows[3] == "1", rows[4] or ""
    if id ~= Mod.lastId then
        Mod.lastId = id
        if text ~= "" and Mod.enabled then
            spawn(text, chorus)
        else
            clearAll()
        end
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
    local w, h = GetDisplayResolution()
    local sy = Mod.flipY and p.y or -p.y
    return (p.x + 1) * 0.5 * w, (sy + 1) * 0.5 * h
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

local FLAGS = 0

local function drawText(i, t, cam)
    local alpha = math.min(1, (Mod.clock - t.born) / FADE_IN)
    if t.dying then
        alpha = alpha * math.max(0, 1 - (Mod.clock - t.dying) / FADE_OUT)
    end
    if alpha <= 0.01 then
        return
    end
    local front, dist = inFront(t, cam)
    if not front then
        return
    end
    local sx, sy = project(t)
    if not sx then
        return
    end
    local base = t.chorus and 3.2 or 2.0
    local top = t.chorus and 5 or 3.2
    local scale = math.max(0.7, math.min(top, base * Mod.size * 7 / math.max(dist, 1)))

    ImGui.SetNextWindowPos(sx, sy, ImGuiCond.Always, 0.5, 0.5)
    if ImGui.Begin("##ftl" .. i, FLAGS) then
        ImGui.SetWindowFontScale(scale)
        local cx, cy = ImGui.GetCursorPos()
        local g = 2 * scale
        for _, o in ipairs({ { -g, 0 }, { g, 0 }, { 0, -g }, { 0, g } }) do
            ImGui.SetCursorPos(cx + o[1], cy + o[2])
            ImGui.TextColored(1, 1, 1, 0.12 * alpha, t.text)
        end
        ImGui.SetCursorPos(cx, cy)
        ImGui.TextColored(1, 1, 1, alpha, t.text)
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

registerForEvent("onOverlayOpen", function()
    Mod.overlay = true
end)

registerForEvent("onOverlayClose", function()
    Mod.overlay = false
end)

registerForEvent("onUpdate", function(dt)
    Mod.clock = Mod.clock + dt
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
        end
    end
    Mod.texts = kept
end)

registerForEvent("onDraw", function()
    if Mod.overlay then
        if ImGui.Begin("FollowTheLyrics") then
            ImGui.Text(Mod.status)
            Mod.enabled = ImGui.Checkbox("Paroles dans le jeu", Mod.enabled)
            Mod.size = ImGui.SliderFloat("Taille", Mod.size, 0.4, 2.5)
            Mod.flipY = ImGui.Checkbox("Inverser la hauteur", Mod.flipY)
            if ImGui.Button("Tester une ligne") then
                spawn("Monte le son", false)
            end
            ImGui.SameLine()
            if ImGui.Button("Tester un refrain") then
                spawn("Encore une fois", true)
            end
        end
        ImGui.End()
    end
    if not Mod.enabled or #Mod.texts == 0 then
        return
    end
    local cam = cameraBasis()
    if not cam then
        return
    end
    for i, t in ipairs(Mod.texts) do
        local ok, err = pcall(drawText, i, t, cam)
        if not ok then
            Mod.status = "erreur d'affichage : " .. tostring(err)
        end
    end
end)

return Mod
