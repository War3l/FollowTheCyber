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
    { name = "Rajdhani", path = "base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily", style = "Bold" },
    { name = "Orbitron", path = "base\\gameplay\\gui\\fonts\\orbitron\\orbitron.inkfontfamily", style = "Bold" },
    wide = { name = "Mgen+", path = "base\\gameplay\\gui\\fonts\\foreign\\japanese\\mgenplus\\mgenplus.inkfontfamily", style = "Bold" },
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
    for yaw = -44, 44, 8 do
        SCAN[#SCAN + 1] = { yaw, el }
    end
end
for _, el in ipairs({ 2, 10, 20 }) do
    for _, yaw in ipairs({ -7, -4, -2, 2, 4, 7 }) do
        SCAN[#SCAN + 1] = { yaw, el }
    end
end
for _, el in ipairs({ -2, 5, 12 }) do
    for yaw = -35, 35, 5 do
        SCAN[#SCAN + 1] = { yaw, el }
    end
end
for _, el in ipairs({ -4, -7, -11, -16, -24 }) do
    for yaw = -40, 40, 10 do
        SCAN[#SCAN + 1] = { yaw, el, true }
    end
end
local SCAN_PER_FRAME = 10
local SCAN_RANGE = 32
local SCAN_MAX = 90
local SCAN_FRESH = 1.2
local OCCLUDERS = {
    "Static", "Dynamic", "Vehicle", "Terrain", "Destructible", "FoliageDestructible", "Interaction",
    "Collider", "Debris", "PlayerBlocker", "NetworkDevice", "DestructibleCluster", "Visibility",
}
local BAD_SURFACES = {
    "glass", "neon", "screen", "light", "emiss", "holo", "led", "monitor", "display", "lamp", "sign", "electronic",
    "transparent", "invisible",
}
local OCCLUDE_GAP = 0.08
local OCCLUDE_EVERY = 0.12
local OCCLUDE_FADE = 10
local CAR_SKIP = 4.5
local AHEAD_TIME = 1.0

local SURF_NEAR = 2.5
local SURF_FAR = 30
local SURF_IDEAL = 9
local LETTER_PER_M = 0.025
local LETTER_MIN = 0.16
local LETTER_MAX = 1.2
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
local VIRTUAL_SPOTS = {}
for _, depth in ipairs({ 1, 1.4, 1.9, 2.6 }) do
    for _, v in ipairs({ 0.5, 0.25, 0.75 }) do
        for _, u in ipairs({ 0.5, 0.22, 0.78 }) do
            VIRTUAL_SPOTS[#VIRTUAL_SPOTS + 1] = { u, v, depth }
        end
    end
end
local VIRTUAL_FOV_X = 0.62
local VIRTUAL_FOV_Y = 0.36
local SPREAD_W = 0.45
local FLOOR_PENALTY = 8
local FLOOR_LETTER = 1.25
local TAG_FAR = 55
local SURFACE_WAIT = 0.5


local K = {
    RUN_AHEAD = 2.4,
    CENTER_W = 1.0,
    FRAME_RAYS = 200,
    FACE_W = 2.5,
    FACE_MIN = 0.6,
    RUN_CENTER = 0.32,
    AIR_FONT = 150,
    AIR_CHORUS_FONT = 170,
    AIR_HEIGHT = 0.65,
    AIR_D = 9,
    AIR_NEAR = 4,
    AIR_LEAD = 2.2,
    AIR_FAR = 40,
    AIR_RISE = 0.16,
    AIR_CARRY = 0.55,
    AIR_CLOSE = 3,
    AIR_POP = 0.45,
    AIR_BEND = 0.3,
    AIR_BEND_LIVELY = 0.55,
    AIR_BOB_SPEED = 2.1,
    AIR_SWAP = 0.22,
    AIR_ARRIVE = 0.35,
    MIX_AIR = 0.4,
    BIG_W = 2.2,
    BIG_W_PER_M = 0.1,
    BIG_H = 1.2,
    BIG_H_PER_M = 0.045,
    READ_MIN = 0.016,
    PRELOAD_DEPTH = 60,
    PRELOAD_MOVE = 600,
    PRELOAD_EVERY = 2,
    SKY_D = 15,
    SKY_RISE = 0.2,
    SKY_HEIGHT = 2.4,
    SIDE_D = 8,
    SIDE_TAN = 0.3,
    SIDE_ANGLE = 50,
    SIDE_Z = -0.3,
    SIDE_H = 0.55,
    SIDE_H_PER_M = 0.065,
    SIDE_W = 6.5,
    SIDE_BEND = 7,
    SIDE_BEND_LIVELY = 4.5,
    SIDE_EDGE = 0.04,
    SIDE_MAX_SCALE = 1.15,
    SIDE_ROWS = 3,
    SIDE_FLOOR = 0.6,
    SIDE_BOTTOM = 0.1,
    CLOUD_PUFFS = 6,
    CLOUD_JITTER = 0.08,
    CLOUD_PUFF_ALPHA = 0.24,
    CLOUD_PUFF_SCALE = 0.2,
    CLOUD_CORE = 0.5,
    CLOUD_D = 240,
    CLOUD_ANGLE = 2.2,
    CLOUD_ROW_DEG = 32,
    CLOUD_ROWS = 3,
    CLOUD_ABOVE = 12,
    CLOUD_LOW = 12,
    CLOUD_HIGH = 30,
    CLOUD_TILT = 4,
    CLOUD_WAVE = 0.07,
    CLOUD_STEP = 0.1,
    CLOUD_INK = 0.7,
    CLOUD_HOLD = 12,
    CLOUD_FADE = 12,
    CLOUD_GROW = 0.012,
    CLOUD_BLOW = 1.4,
    CLOUD_WIND = 0.9,
    CLOUD_OCC_EVERY = 0.3,
    CLOUD_OCCLUDERS = { "Static", "Terrain" },
    CLOUD_KEYS = {
        { 0, 0.62, 0.58, 0.8, 0.55 },
        { 5, 0.62, 0.58, 0.8, 0.55 },
        { 6.5, 1, 0.8, 0.74, 0.85 },
        { 9, 0.96, 0.97, 1, 0.9 },
        { 17, 0.97, 0.95, 0.92, 0.9 },
        { 19.5, 1, 0.72, 0.58, 0.85 },
        { 21, 0.7, 0.62, 0.86, 0.6 },
        { 24, 0.62, 0.58, 0.8, 0.55 },
    },
    FAKE_D = 13,
    FAKE_LEAD = 1.6,
    FAKE_SIDE = 0.24,
    FAKE_ANGLE = 24,
    FAKE_H = 0.8,
    FAKE_H_PER_M = 0.075,
    FAKE_FLOOR = 0.35,
    FAKE_W = 7.5,
    FAKE_ROWS = 3,
    FAKE_CHORUS = 1.5,
    FAKE_BACK = 0.62,
    FAKE_FLAT = 10000,
    CONTROL = "control.txt",
    STATE = "state.txt",
    VERSION = "version.txt",
    ARCHIVE = "FollowTheCyber",
    CONTROL_EVERY = 0.25,
    STATE_EVERY = 0.5,
    RADIO_EVERY = 1.0,
    SKY3_D = 9,
    SKY3_D_MIN = 5,
    SKY3_D_MAX = 25,
    SKY3_WORD_SEC = 0.4,
    SKY3_WORD_MIN = 0.2,
    SKY3_WORD_MAX = 1,
    SKY3_SECS_MAX = 8,
    SKY3_PACE_DROP = 0.8,
    SKY3_PACE_FOOT = 8,
    SKY3_GOOD = 0.7,
    SKY3_TRIES = 4,
    SKY3_BACK_OFF = 0.93,
    SKY3_STEP = 0.8,
    SKY3_RAYS = 320,
    SKY3_RETRY = 0.5,
    SKY3_SLICE = 40,
    SKY3_LEAD = 1,
    SKY3_MEASURE = 1.5,
    SKY3_NEARBY = 3.5,
    SKY3_TOL = 0.4,
    SKY3_SOFT = 1.5,
    SKY3_OCC_WORDS = 2,
    SCAN_RATE = 600,
    SCAN_IDLE = 150,
    SCAN_REST = 6,
    HUD_EVERY = 0.5,
    PERF_EVERY = 5,
    PERF_SLOW = 1.8,
    SKY3_PASS = 1.5,
    SKY3_PASS_SEC = 0.6,
    SKY3_LINGER = 0.8,
    SKY3_AHEAD = 1.5,
    SKY3_FAR = 34,
    SKY3_CAR_NEAR = 8,
    TAG_AHEAD = 2,
    TAG_TRIES = 1,
    TAG_RETRY = 0.08,
    TAG_EVICT = 0.1,
    ERASE_STEP = 0.03,
    ERASE_TIME = 0.4,
    LINE_ROW_EM = 16,
    LINE_SLACK = 1.12,
    PLAN_RAYS = 70,
    PLAN_TRIES = 6,
    NEAR_W = 0.35,
    FLOOR_TRIES = 6,
    SKY3_CARRY = 0.8,
    SKY3_OCCLUDERS = { "Static", "Terrain", "Vehicle", "Destructible" },
    SKY3_SEE_THROUGH = { "fence", "grill", "grid", "mesh", "chain", "wire", "net", "rail", "glass", "foliage", "leaf", "decal" },
    SKY3_HIDE_AFTER = 0.3,
    SKY3_KINETIC_LIFT = 0.35,
    SKY3_KINETIC_POP = 0.3,
    SKY3_FAST = 15,
    SKY3_NARROW_YAW = 0.5,
    SKY3_NARROW_ELEV = 0.3,
    SKY3_NEAR = 3,
    SKY3_ANGLE = 2.5,
    SKY3_ROW_DEG = 30,
    SKY3_ROWS = 2,
    SKY3_ONE_ROW = 1.4,
    SKY3_MIN_K = 0.55,
    SKY3_SPOTS = { { -16, 8 }, { 15, -5 }, { 16, 8 }, { -15, -5 }, { 0, 11 } },
    SKY3_MORE = {
        { -16, 14 }, { 16, 14 }, { 0, 16 }, { -24, 4 }, { 24, 4 }, { 0, -8 },
        { 0, 10, 0.55, true }, { 0, 4, 0.55, true }, { -14, 6, 0.55 }, { 14, 6, 0.55 },
        { 0, 12, 0.55 }, { 0, 3, 0.4, true }, { 0, 2, 0.4 },
    },
    SKY3_NARROW_ROWS = 4,
    SKY3_CHORUS = 1.3,
    SKY3_FLOOR = 0.35,
    SKY3_DEPTH = 0.28,
    SKY3_SINK = 0.1,
    SKY3_LAYERS = 5,
    SKY3_FAINT = 0.25,
    SKY3_POP = 0.35,
    SKY3_STAGGER = 0.035,
    SKY3_HAZE_FROM = 30,
    SKY3_HAZE_TO = 80,
    SKY3_OCC_EVERY = 0.2,
    SKY3_MAX_SCALE = 14,
    SKY3_CLOSE = 0.4,
    SKY3_REPLACE = 1.0,
    SKY3_KEYS = {
        { 0, 0.80, 0.74, 1.00 },
        { 5, 0.80, 0.74, 1.00 },
        { 6.5, 1.00, 0.80, 0.66 },
        { 9, 1.00, 0.96, 0.90 },
        { 16.5, 1.00, 0.96, 0.90 },
        { 18.5, 1.00, 0.78, 0.58 },
        { 20.5, 0.86, 0.72, 0.98 },
        { 24, 0.80, 0.74, 1.00 },
    },
}

local F = {}

F.LANGS = { "auto", "en", "fr", "es", "zh" }
F.LANG_NAMES = { auto = "Auto", en = "English", fr = "Français", es = "Español", zh = "中文 (Chinese)" }
F.LANG_COL = { en = 1, es = 2, zh = 3 }
F.TR = {
    ["en attente de FollowTheLyrics"] = { "waiting for FollowTheLyrics", "esperando a FollowTheLyrics", "正在等待 FollowTheLyrics" },
    ["pas de lien avec FollowTheLyrics"] = { "no link with FollowTheLyrics", "sin conexión con FollowTheLyrics", "未连接到 FollowTheLyrics" },
    ["FollowTheLyrics est fermé"] = { "FollowTheLyrics is closed", "FollowTheLyrics está cerrado", "FollowTheLyrics 已关闭" },
    ["connecté à FollowTheLyrics"] = { "connected to FollowTheLyrics", "conectado a FollowTheLyrics", "已连接到 FollowTheLyrics" },
    ["FollowTheLyrics ne répond plus"] = { "FollowTheLyrics stopped responding", "FollowTheLyrics no responde", "FollowTheLyrics 无响应" },
    ["il manque Codeware (et RED4ext) : installe-les puis relance le jeu"] = {
        "Codeware (and RED4ext) missing: install them, then restart the game",
        "faltan Codeware (y RED4ext): instálalos y reinicia el juego",
        "缺少 Codeware（和 RED4ext）：安装后重启游戏",
    },
    ["relance complètement le jeu : FollowTheCyber.archive n'est pas chargée"] = {
        "fully restart the game: FollowTheCyber.archive is not loaded",
        "reinicia el juego por completo: FollowTheCyber.archive no está cargado",
        "请完全重启游戏：FollowTheCyber.archive 未加载",
    },
    ["texte du jeu indisponible : "] = { "game text unavailable: ", "texto del juego no disponible: ", "游戏文本不可用：" },
    ["erreur d'affichage : "] = { "display error: ", "error de visualización: ", "显示错误：" },
    ["erreur : "] = { "error: ", "error: ", "错误：" },
    ["Paroles dans le jeu"] = { "Lyrics in game", "Letras en el juego", "游戏内歌词" },
    ["Afficher"] = { "Show", "Mostrar", "显示" },
    ["Lettres 3D"] = { "3D letters", "Letras 3D", "3D 字母" },
    ["Murs"] = { "Walls", "Paredes", "墙面" },
    ["Les deux"] = { "Both", "Ambos", "两者" },
    ["Style des lettres 3D"] = { "3D letter style", "Estilo de letras 3D", "3D 字母样式" },
    ["Cinétique"] = { "Kinetic", "Cinético", "动态" },
    ["Karaoké"] = { "Karaoke", "Karaoke", "卡拉 OK" },
    ["Taille"] = { "Size", "Tamaño", "大小" },
    ["Distance du texte 3D (m)"] = { "3D text distance (m)", "Distancia del texto 3D (m)", "3D 文字距离（米）" },
    ["Glow"] = { "Glow", "Brillo", "光晕" },
    ["Police"] = { "Font", "Fuente", "字体" },
    ["Espacement des lettres"] = { "Letter spacing", "Espaciado de letras", "字母间距" },
    ["Part sur les murs"] = { "Share on walls", "Parte en las paredes", "墙面比例" },
    ["Paroles au sol"] = { "Lyrics on the ground", "Letras en el suelo", "地面歌词" },
    ["Sur les pubs et graffitis"] = { "On ads and graffiti", "Sobre anuncios y grafitis", "覆盖广告和涂鸦" },
    ["Suivre le regard vers le ciel"] = { "Follow your gaze to the sky", "Seguir la mirada al cielo", "跟随视线到天空" },
    ["Vérifier que ça marche"] = { "Check that it works", "Comprobar que funciona", "检查是否正常" },
    ["Couleur des lettres"] = { "Letter color", "Color de las letras", "字母颜色" },
    ["Blanc"] = { "White", "Blanco", "白色" },
    ["Couleur de l'album"] = { "Album color", "Color del álbum", "专辑颜色" },
    ["Couleur du ciel"] = { "Sky color", "Color del cielo", "天空颜色" },
    ["Monte le son encore une fois ce soir"] = {
        "Turn it up one more time tonight",
        "Sube el volumen una vez más esta noche",
        "Turn it up one more time tonight",
    },
    ["Langue"] = { "Language", "Idioma", "语言" },
}
F.TR_PREFIX = { "texte du jeu indisponible : ", "erreur d'affichage : ", "erreur : " }
F.GLASS = { "glass", "transparent", "invisible" }

local AIR_GLOW = {}
for i = 0, 5 do
    local a = i * math.pi / 3
    AIR_GLOW[#AIR_GLOW + 1] = { math.cos(a) * 3, math.sin(a) * 3, 1.0 }
end
local SHRINK = { 1, 0.7, 0.5 }
local TAG_SCAN = 60
local SPREAD_CAP = 8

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
    dist = K.SKY3_D,
    glow = 0.1,
    posScale = 1.0,
    walls = true,
    rotFlip = false,
    wallInfo = "pas encore cherché",
    hud = "?",
    font = 1,
    flipY = false,
    openMode = "sky",
    show = "both",
    skyStyle = "kinetic",
    lang = "auto",
    appLang = "en",
    dev = false,
    version = "",
    radio = true,
    radioInfo = "pas encore regardé",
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

function F.lang()
    local lang = Mod.lang ~= "auto" and Mod.lang or Mod.appLang
    return F.LANG_NAMES[lang] and lang ~= "auto" and lang or "en"
end

function F.tr(text)
    local col = F.LANG_COL[F.lang()]
    if not col or type(text) ~= "string" then
        return text
    end
    local row = F.TR[text]
    if row then
        return row[col]
    end
    for _, prefix in ipairs(F.TR_PREFIX) do
        if text:sub(1, #prefix) == prefix then
            return F.TR[prefix][col] .. text:sub(#prefix + 1)
        end
    end
    return text
end

local TAG_STEP = 0.05
local TAG_WORD_TIME = 0.2
local TAG_PER_FRAME = 4
local TAG_KEEP_LINES = 5
local TAG_LIFE = 45
local TAG_MAX_LIVE = 320
local TAG_RESERVE = 30

local GLYPHS_OK, GLYPHS = pcall(require, "glyphs")
if not GLYPHS_OK or type(GLYPHS) ~= "table" then
    GLYPHS = nil
end
Mod.tags = GLYPHS ~= nil
Mod.colorMode = 2

function F.applyShow()
    Mod.walls = Mod.show ~= "sky"
    Mod.tags = GLYPHS ~= nil
    Mod.openMode = "sky"
end
Mod.albumColor = nil
local COLOR_MODES = { "Blanc", "Couleur de l'album", "Couleur du ciel" }

local function hexColor(text)
    if type(text) ~= "string" or not text:match("^#%x%x%x%x%x%x$") then
        return nil
    end
    return tonumber(text:sub(2, 3), 16), tonumber(text:sub(4, 5), 16), tonumber(text:sub(6, 7), 16)
end

local function pickColor()
    if not GLYPHS or not GLYPHS.colors then
        return "b"
    end
    local r, g, b = hexColor(Mod.albumColor)
    if Mod.colorMode ~= 2 or not r then
        return GLYPHS.colors[1].code
    end
    local top = math.max(r, g, b, 1)
    local low = math.min(r, g, b)
    if (top - low) / top < 0.22 then
        return GLYPHS.colors[1].code
    end
    r, g, b = r * 255 / top, g * 255 / top, b * 255 / top
    local best, bestD = GLYPHS.colors[1].code, math.huge
    for k, c in ipairs(GLYPHS.colors) do
        if k > 1 then
            local d = (c.r - r) ^ 2 + (c.g - g) ^ 2 + (c.b - b) ^ 2
            if d < bestD then
                best, bestD = c.code, d
            end
        end
    end
    return best
end

local function glyphSuffix(virtual, color)
    if not GLYPHS or not GLYPHS.colors then
        return ""
    end
    return "_w" .. (color or "b")
end

local function quatFromBasis(f)
    local xx, xy, xz = f.ny * f.uz - f.nz * f.uy, f.nz * f.ux - f.nx * f.uz, f.nx * f.uy - f.ny * f.ux
    local m00, m01, m02 = xx, f.nx, f.ux
    local m10, m11, m12 = xy, f.ny, f.uy
    local m20, m21, m22 = xz, f.nz, f.uz
    local tr = m00 + m11 + m22
    local i, j, k, r
    if tr > 0 then
        local q = math.sqrt(tr + 1) * 2
        r, i, j, k = 0.25 * q, (m21 - m12) / q, (m02 - m20) / q, (m10 - m01) / q
    elseif m00 > m11 and m00 > m22 then
        local q = math.sqrt(1 + m00 - m11 - m22) * 2
        r, i, j, k = (m21 - m12) / q, 0.25 * q, (m01 + m10) / q, (m02 + m20) / q
    elseif m11 > m22 then
        local q = math.sqrt(1 + m11 - m00 - m22) * 2
        r, i, j, k = (m02 - m20) / q, (m01 + m10) / q, 0.25 * q, (m12 + m21) / q
    else
        local q = math.sqrt(1 + m22 - m00 - m11) * 2
        r, i, j, k = (m10 - m01) / q, (m02 + m20) / q, (m12 + m21) / q, 0.25 * q
    end
    local ok, q = pcall(Quaternion.new, i, j, k, r)
    if ok and q then
        return q
    end
    q = Quaternion.new()
    q.i, q.j, q.k, q.r = i, j, k, r
    return q
end
Mod.tagQueue = {}
Mod.oldLines = {}
Mod.reserved = {}
Mod.tagLive = 0
Mod.erasing = {}
Mod.wiped = 0
Mod.moved = 0
Mod.cast = 0
Mod.lost = 0
Mod.rays = 0
Mod.em = {}
Mod.track = 0
Mod.wallShare = 50
Mod.ground = false
Mod.onAds = false
Mod.lookUp = true
Mod.combat = false
Mod.scanDue = 0
Mod.occLeft = 0
Mod.perfNow = {}
Mod.perfTop = { ms = 0, frame = 0, rays = 0 }
Mod.tagInfo = GLYPHS and "prêt" or "lettres introuvables (glyphs.lua)"

local UPPER = {
    ["à"] = "À", ["â"] = "Â", ["ä"] = "Ä", ["á"] = "Á", ["ç"] = "Ç", ["é"] = "É", ["è"] = "È",
    ["ê"] = "Ê", ["ë"] = "Ë", ["í"] = "Í", ["î"] = "Î", ["ï"] = "Ï", ["ó"] = "Ó", ["ô"] = "Ô",
    ["ö"] = "Ö", ["ú"] = "Ú", ["ù"] = "Ù", ["û"] = "Û", ["ü"] = "Ü", ["ÿ"] = "Ÿ", ["ñ"] = "Ñ",
    ["æ"] = "Æ", ["œ"] = "Œ", ["‘"] = "’", ["`"] = "'", ["“"] = "\"", ["”"] = "\"",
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

function F.wide(text)
    for b1, b2, b3 in string.gmatch(text, "([\224-\244])([\128-\191])([\128-\191])") do
        local c1 = string.byte(b1)
        if c1 >= 240 then
            return true
        end
        local cp = (c1 - 224) * 4096 + (string.byte(b2) - 128) * 64 + (string.byte(b3) - 128)
        if cp >= 0x2E80 and cp <= 0xD7AF or cp >= 0xF900 and cp <= 0xFAFF or cp >= 0xFF00 and cp <= 0xFFEF then
            return true
        end
    end
    return false
end

function F.wallsOnly(t)
    return Mod.show == "walls" and not (t and t.wide)
end

function F.airFirst(t)
    if F.wallsOnly(t) then
        return false
    end
    if t.skyOnly then
        return true
    end
    if Mod.wallShare == 50 then
        return t.chorus or (Mod.lastLine == "wall" and math.random() < K.MIX_AIR)
    end
    return math.random() * 100 >= Mod.wallShare
end

function F.redo(field, value)
    if Mod[field] ~= value then
        Mod[field] = value
        Mod.lastId = nil
    end
end

local function tagLetter(ch)
    if GLYPHS and GLYPHS.adv[ch] then
        return ch, GLYPHS.adv[ch]
    end
    local up = UPPER[ch] or (#ch == 1 and string.upper(ch)) or ch
    if GLYPHS and GLYPHS.adv[up] then
        return up, GLYPHS.adv[up]
    end
    return nil, GLYPHS and GLYPHS.space or 0.27
end

local function snapLetter(letter)
    local cell = letter * GLYPHS.cellPerEm
    local best, bestD = 1, math.huge
    for i, c in ipairs(GLYPHS.cells) do
        local d = math.abs(math.log(c / cell))
        if d < bestD then
            best, bestD = i, d
        end
    end
    return GLYPHS.cells[best] / GLYPHS.cellPerEm, best
end

local function splitWords(text)
    local words = {}
    for w in string.gmatch(text, "[^ \t\r\n]+") do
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
        Mod.pace = 0
        return 0, 0, 0
    end
    local v = math.sqrt(dx * dx + dy * dy) / dt
    Mod.speed = (Mod.speed or 0) + (v - (Mod.speed or 0)) * math.min(1, dt * 4)
    Mod.pace = math.max(Mod.speed, (Mod.pace or 0) - dt * K.SKY3_PACE_DROP)
    if Mod.paceCar ~= Mod.inCar then
        Mod.paceCar = Mod.inCar
        Mod.pace = Mod.speed
    end
    if v > 0.5 then
        local k = math.min(1, dt * 4)
        Mod.hx = (Mod.hx or 0) + (dx / dt / v - (Mod.hx or 0)) * k
        Mod.hy = (Mod.hy or 0) + (dy / dt / v - (Mod.hy or 0)) * k
    end
    return dx, dy, dz
end

local function shift(o, dx, dy, dz, k)
    o.x, o.y, o.z = o.x + dx * k, o.y + dy * k, o.z + dz * k
end

local function carry(dx, dy, dz)
    if dz ~= 0 then
        for _, t in ipairs(Mod.texts) do
            if t.air and t.air.world3d then
                local s = t.air.search and t.air.search.pick
                if s then
                    shift(s, 0, 0, dz, 1)
                end
                shift(t.air, 0, 0, dz, 1)
                for _, old in ipairs(t.oldAirs or {}) do
                    shift(old, 0, 0, dz, 1)
                end
            end
        end
    end
    local s = Mod.speed or 0
    local k = clamp((s - FOLLOW_FROM) / (FOLLOW_FULL - FOLLOW_FROM), 0, 1)
    if k <= 0 then
        return
    end
    for _, t in ipairs(Mod.texts) do
        if not t.wordMode then
            shift(t, dx, dy, dz, k)
        elseif t.air then
            if t.air.world3d then
                if Mod.inCar then
                    shift(t.air, dx, dy, 0, K.SKY3_CARRY)
                    for _, old in ipairs(t.oldAirs or {}) do
                        shift(old, dx, dy, 0, K.SKY3_CARRY)
                    end
                end
            elseif not t.air.fake then
                shift(t.air, dx, dy, dz, k * K.AIR_CARRY)
            end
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

function F.projectRaw(x, y, z)
    return (Mod.camSys or Game.GetCameraSystem()):ProjectPoint(Vector4.new(x, y, z, 1))
end

local function projectPoint(x, y, z)
    local ok, p = pcall(F.projectRaw, x, y, z)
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

local function badSurface(mat)
    if type(mat) ~= "string" or mat == "" then
        return false
    end
    local low = string.lower(mat)
    for _, word in ipairs(Mod.onAds and F.GLASS or BAD_SURFACES) do
        if string.find(low, word, 1, true) then
            return true
        end
    end
    return false
end

function F.paint()
    return Mod.onAds and 0.05 or PAINT_OFFSET
end

function F.rayRaw(ax, ay, az, bx, by, bz, group)
    return (Mod.raySys or Game.GetSpatialQueriesSystem()):SyncRaycastByCollisionGroup(
        Vector4.new(ax, ay, az, 1),
        Vector4.new(bx, by, bz, 1),
        group or "Static",
        false,
        false
    )
end

function F.matName(res)
    return Game.NameToString(res.material)
end

local function raycast(ax, ay, az, bx, by, bz, group)
    Mod.cast = Mod.cast + 1
    local ok, hit, res = pcall(F.rayRaw, ax, ay, az, bx, by, bz, group)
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
    local named, mat = pcall(F.matName, res)
    mat = named and mat or nil
    return { x = p.x, y = p.y, z = p.z, nx = n.x / nl, ny = n.y / nl, nz = n.z / nl, mat = mat }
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
        ox, oy, oz = px + f.nx * OCCLUDE_GAP, py + f.ny * OCCLUDE_GAP, pz + f.nz * OCCLUDE_GAP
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
    if not r or badSurface(r.mat) then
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
        local yaw, el, low = SCAN[Mod.scanIdx][1], SCAN[Mod.scanIdx][2], SCAN[Mod.scanIdx][3]
        local a, e = math.rad(yaw), math.rad(el)
        if Mod.ground and (cam.pitch or 0) < -0.1 then
            e = math.max(e + math.asin(math.max(cam.pitch, -1)), math.rad(-80))
        end
        local c, s = math.cos(a), math.sin(a)
        local ce = math.cos(e)
        local dx = (cam.fx * c - cam.fy * s) * ce
        local dy = (cam.fx * s + cam.fy * c) * ce
        local dz = math.sin(e)
        local range = math.min(SCAN_MAX, (Mod.tags and TAG_SCAN or SCAN_RANGE) + (Mod.speed or 0) * 2)
        local skip = Mod.skip or 0
        local hit = raycast(
            cam.x + dx * skip,
            cam.y + dy * skip,
            cam.z + dz * skip,
            cam.x + dx * range,
            cam.y + dy * range,
            cam.z + dz * range
        )
        if not hit and not Mod.badGroups.Terrain then
            hit = raycast(
                cam.x + dx * skip,
                cam.y + dy * skip,
                cam.z + dz * skip,
                cam.x + dx * range,
                cam.y + dy * range,
                cam.z + dz * range,
                "Terrain"
            )
        end
        local keep = nil
        if hit and badSurface(hit.mat) then
            Mod.badSeen = (Mod.badSeen or 0) + 1
            hit = nil
        end
        local wall = hit and math.abs(hit.nz) < 0.35
        local floor = hit and hit.nz > 0.85 and Mod.tags and (low or not wall)
        if wall or floor then
            local facing = -(dx * hit.nx + dy * hit.ny + dz * hit.nz)
            if facing > 0.2 then
                keep = {
                    x = hit.x, y = hit.y, z = hit.z, nx = hit.nx, ny = hit.ny, nz = hit.nz,
                    at = Mod.clock, floor = not wall, mat = hit.mat,
                }
            end
        end
        Mod.hits[Mod.scanIdx] = keep
    end
end

function F.scan(cam)
    if #Mod.texts > 0 then
        Mod.textAt = Mod.clock
    end
    local busy = Mod.clock - (Mod.textAt or -99) < K.SCAN_REST
    local rate = busy and K.SCAN_RATE or K.SCAN_IDLE
    Mod.scanDue = math.min(SCAN_PER_FRAME, Mod.scanDue + rate * math.min(Mod.dt, 0.05))
    local n = math.floor(Mod.scanDue)
    Mod.scanDue = Mod.scanDue - n
    scanStep(cam, n)
end

local function fontSizeOf(t)
    if t.airLine then
        return t.chorus and K.AIR_CHORUS_FONT or K.AIR_FONT
    end
    return t.chorus and CHORUS_FONT or BASE_FONT
end

local function makeText(content, size, tint)
    local font = F.wide(content) and FONTS.wide or FONTS[Mod.font] or FONTS[1]
    local w = inkText.new()
    w:SetAnchor(inkEAnchor.Centered)
    w:SetAnchorPoint(vec2(0.5, 0.5))
    w:SetFontFamily(font.path, font.style)
    w:SetFontSize(size)
    w:SetLetterCase(textLetterCase.OriginalCase)
    w:SetTintColor(tint or color(1))
    w:SetText(content)
    pcall(F.fit, w)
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

local function buildWordTags(t)
    t.root = nil
    t.wordBoxes = {}
    for i, word in ipairs(t.words) do
        local letters = {}
        for _, ch in ipairs(utf8chars(word)) do
            local up, adv = tagLetter(ch)
            letters[#letters + 1] = { ch = ch, tag = up, adv = adv }
        end
        t.wordBoxes[i] = { letters = letters }
    end
    t.tagMode = true
    t.color = pickColor()
    t.tagIds = { list = {} }
    t.box = true
    return true
end

local function despawnHolder(holder)
    holder.dead = true
    for _, id in ipairs(holder.list) do
        pcall(function()
            Game.GetStaticEntitySystem():DespawnEntity(id)
        end)
        if not holder.preload then
            Mod.tagLive = math.max(0, Mod.tagLive - 1)
        end
    end
    holder.list = {}
end

local function trimOldLines()
    while #Mod.oldLines > 0 do
        local first = Mod.oldLines[1]
        local tooMany = #Mod.oldLines > TAG_KEEP_LINES or Mod.tagLive > TAG_MAX_LIVE
        if not tooMany and Mod.clock - first.at < TAG_LIFE then
            break
        end
        F.erase(first.holder)
        Mod.reserved[#Mod.reserved + 1] = { spots = first.spots, untilAt = Mod.clock + TAG_RESERVE }
        table.remove(Mod.oldLines, 1)
    end
    local kept = {}
    for _, r in ipairs(Mod.reserved) do
        if r.untilAt > Mod.clock then
            kept[#kept + 1] = r
        end
    end
    Mod.reserved = kept
end

function F.erase(holder)
    if holder.dead or holder.erasing then
        return
    end
    holder.erasing = true
    holder.next = 1
    holder.step = math.min(K.ERASE_STEP, K.ERASE_TIME / math.max(1, #holder.list))
    if not holder.preload then
        Mod.tagLive = math.max(0, Mod.tagLive - #holder.list)
    end
    Mod.erasing[#Mod.erasing + 1] = holder
end

function F.clearAt(holder)
    return Mod.clock + #holder.list * (holder.step or 0)
end

function F.eraseStep()
    local kept = {}
    for _, holder in ipairs(Mod.erasing) do
        holder.next = holder.next + Mod.dt / holder.step
        while holder.next >= 1 and #holder.list > 0 do
            holder.next = holder.next - 1
            local id = table.remove(holder.list, 1)
            pcall(function()
                Game.GetStaticEntitySystem():DespawnEntity(id)
            end)
        end
        if #holder.list > 0 then
            kept[#kept + 1] = holder
        else
            holder.dead = true
        end
    end
    Mod.erasing = kept
end

function F.overlaps(spots, p)
    for _, q in ipairs(spots) do
        local dx, dy, dz = q.x - p.x, q.y - p.y, q.z - p.z
        local r = p.half + q.half
        if dx * dx + dy * dy + dz * dz < r * r then
            return true
        end
    end
    return false
end

function F.wipeUnder(p, self)
    local keep = {}
    for _, line in ipairs(Mod.oldLines) do
        if F.overlaps(line.spots, p) then
            F.erase(line.holder)
            p.clearAt = math.max(p.clearAt or 0, F.clearAt(line.holder))
            Mod.wiped = Mod.wiped + 1
        else
            keep[#keep + 1] = line
        end
    end
    Mod.oldLines = keep
    keep = {}
    for _, r in ipairs(Mod.reserved) do
        if not F.overlaps(r.spots, p) then
            keep[#keep + 1] = r
        end
    end
    Mod.reserved = keep
    for _, t in ipairs(Mod.texts) do
        if t ~= self and t.dying and t.tagIds and t.wordBoxes then
            local spots = {}
            for _, wb in ipairs(t.wordBoxes) do
                spots[#spots + 1] = wb.p
            end
            if F.overlaps(spots, p) then
                F.erase(t.tagIds)
                p.clearAt = math.max(p.clearAt or 0, F.clearAt(t.tagIds))
                t.tagIds = { list = {} }
                for _, wb in ipairs(t.wordBoxes) do
                    wb.p = nil
                end
                Mod.wiped = Mod.wiped + 1
            end
        end
    end
end

function F.logError(where, err)
    local msg = where .. " : " .. tostring(err):gsub("%s+", " "):sub(1, 180)
    Mod.errLog = Mod.errLog or {}
    for _, e in ipairs(Mod.errLog) do
        if e.msg == msg then
            e.n = e.n + 1
            return
        end
    end
    table.insert(Mod.errLog, 1, { msg = msg, n = 1 })
    if #Mod.errLog > 6 then
        table.remove(Mod.errLog)
    end
end

function F.errors()
    local out = {}
    for _, e in ipairs(Mod.errLog or {}) do
        out[#out + 1] = e.n > 1 and (e.msg .. " (x" .. e.n .. ")") or e.msg
    end
    return table.concat(out, " ; ")
end

function F.logTag(text)
    Mod.tagLog = Mod.tagLog or {}
    table.insert(Mod.tagLog, 1, text)
    if #Mod.tagLog > 8 then
        table.remove(Mod.tagLog)
    end
end

local function retireTags(t)
    local spots = {}
    for _, wb in ipairs(t.wordBoxes or {}) do
        if wb.p then
            spots[#spots + 1] = wb.p
        end
    end
    Mod.oldLines[#Mod.oldLines + 1] = { holder = t.tagIds, spots = spots, at = Mod.clock }
    trimOldLines()
end

local function clearTags()
    for _, t in ipairs(Mod.texts) do
        if t.tagIds then
            despawnHolder(t.tagIds)
        end
    end
    for _, line in ipairs(Mod.oldLines) do
        despawnHolder(line.holder)
    end
    for _, holder in ipairs(Mod.erasing) do
        despawnHolder(holder)
    end
    Mod.erasing = {}
    Mod.oldLines = {}
    Mod.reserved = {}
    Mod.tagQueue = {}
    Mod.tagLive = 0
end

local function dropInk(t)
    if t.tagMode and t.box then
        retireTags(t)
    end
    local air = t.air
    if air and air.box and air.root then
        pcall(function()
            air.root:RemoveChild(air.box)
        end)
        air.box = nil
    end
    for _, old in ipairs(t.oldAirs or {}) do
        if old.box and old.root then
            pcall(function()
                old.root:RemoveChild(old.box)
            end)
            old.box = nil
        end
    end
    if t.root and t.wordBoxes then
        for _, wb in ipairs(t.wordBoxes) do
            for _, l in ipairs(wb.letters or {}) do
                if l.box then
                    pcall(function()
                        t.root:RemoveChild(l.box)
                    end)
                end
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
    if t.tagMode then
        local total = 0
        for _, l in ipairs(t.wordBoxes[i].letters) do
            total = total + l.adv
        end
        return total * letter
    end
    return wordPx(t, i) * letter / fontSizeOf(t)
end

local function floorFrame(h, cam)
    local nx, ny, nz = h.nx, h.ny, h.nz
    local dx, dy = h.x - cam.x, h.y - cam.y
    local d = dx * nx + dy * ny
    local ux, uy, uz = dx - nx * d, dy - ny * d, -nz * d
    local ul = math.sqrt(ux * ux + uy * uy + uz * uz)
    if ul < 0.5 then
        return nil
    end
    ux, uy, uz = ux / ul, uy / ul, uz / ul
    return {
        floor = true,
        x = h.x + nx * F.paint(),
        y = h.y + ny * F.paint(),
        z = h.z + nz * F.paint(),
        ox = h.x, oy = h.y, oz = h.z,
        nx = nx, ny = ny, nz = nz,
        tx = uy * nz - uz * ny, ty = uz * nx - ux * nz, tz = ux * ny - uy * nx,
        ux = ux, uy = uy, uz = uz,
    }
end

local function frameFrom(h, cam)
    if h.floor then
        return floorFrame(h, cam)
    end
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
        x = h.x + nx * F.paint(),
        y = h.y + ny * F.paint(),
        z = h.z + nz * F.paint(),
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

local function tagSpots()
    local out = {}
    for _, group in ipairs(Mod.ignoreOld and {} or { Mod.oldLines, Mod.reserved }) do
        for _, line in ipairs(group) do
            if not line.untilAt or line.untilAt > Mod.clock then
                for _, p in ipairs(line.spots) do
                    out[#out + 1] = p
                end
            end
        end
    end
    for _, t in ipairs(Mod.texts) do
        local alive = t.tagMode or not (t.dying and Mod.clock - t.dying > FADE_OUT * 0.5)
        if Mod.ignoreOld and t.dying then
            alive = false
        end
        if t.wordBoxes and alive then
            for _, wb in ipairs(t.wordBoxes) do
                local p = wb.p
                if p and (p.fixed or not p.virtual) then
                    out[#out + 1] = p
                end
            end
        end
    end
    return out
end

local function occupied(x, y, z, radius, skip)
    for _, p in ipairs(tagSpots()) do
        if p.seg == nil or p.seg ~= skip then
            local dx, dy, dz = p.x - x, p.y - y, p.z - z
            local r = radius + p.half
            if dx * dx + dy * dy + dz * dz < r * r then
                return true
            end
        end
    end
    return false
end

local function clearance(spots, x, y, z)
    local best = SPREAD_CAP
    for _, p in ipairs(spots) do
        local dx, dy, dz = p.x - x, p.y - y, p.z - z
        local d = math.sqrt(dx * dx + dy * dy + dz * dz) - p.half
        if d < best then
            best = d
        end
    end
    return math.max(0, best)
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
        return not (seg.tag and occupied(cx, cy, cz, half, seg))
    end
    local toCam = (cam.x - cx) * f.nx + (cam.y - cy) * f.ny + (cam.z - cz) * f.nz
    if toCam < 0.3 then
        return false
    end
    local ahead = (cx - cam.x) * cam.fx + (cy - cam.y) * cam.fy
    if ahead < (Mod.speed or 0) * K.RUN_AHEAD * 0.6 then
        return false
    end
    if not (seg.planned and seg.rows <= seg.planned) and occupied(cx, cy, cz, half, seg) then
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
    for _, k in ipairs({ 0, -0.85, 0.85 }) do
        local x, y, z = along(f, o, half * k, 0)
        if hiddenFrom(cam, x, y, z, f) then
            return false
        end
    end
    return true
end

local function surfaceCandidates(cam, t)
    local list = {}
    local last = t.seg and t.seg.f or Mod.lastSurface
    local speed = Mod.speed or 0
    local near = math.max(SURF_NEAR, (Mod.skip or 0) + 0.5, speed * K.RUN_AHEAD)
    local far = (t.tagMode and TAG_FAR or SURF_FAR) + speed * 2
    local ideal = SURF_IDEAL + speed * K.RUN_AHEAD * 1.5
    local running = speed > FOLLOW_FROM
    local spots = t.tagMode and tagSpots() or {}
    local cont = t.seg and not t.seg.virtual and t.seg.cur
    for _, h in pairs(Mod.hits) do
        if Mod.clock - h.at <= SCAN_FRESH and (t.tagMode or not h.floor) then
            local dx, dy, dz = h.x - cam.x, h.y - cam.y, h.z - cam.z
            local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
            local toCam = -(dx * h.nx + dy * h.ny + dz * h.nz)
            local ahead = dx * cam.fx + dy * cam.fy
            if dist >= near and dist <= far and toCam > 0.5 and ahead >= speed * K.RUN_AHEAD then
                local u, v = visibleAt(h.x, h.y, h.z, cam, SCREEN_START)
                if u and running and math.abs(u - 0.5) > K.RUN_CENTER then
                    u = nil
                end
                if u then
                    local score = -math.abs(dist - ideal) * 0.12 - math.abs(v - 0.45) * (t.tagMode and 0.5 or 1.2)
                    score = score - math.abs(u - 0.5) * (K.CENTER_W + speed * 0.5)
                    if Mod.combat then
                        score = score - math.abs(u - 0.5) * 3 - math.abs(v - 0.5) * 2 - math.max(0, dist - 12) * 0.3
                    end
                    if t.tagMode then
                        score = score + clearance(spots, h.x, h.y, h.z) * SPREAD_W
                        if Mod.lastV and not cont then
                            score = score + math.abs(v - Mod.lastV) * 2
                        end
                    end
                    if not h.floor then
                        score = score - math.max(0, K.FACE_MIN - toCam / dist) * K.FACE_W
                    end
                    local rel = h.z - cam.z
                    if h.floor then
                        score = score - (Mod.ground and -3 or FLOOR_PENALTY)
                    elseif rel < -1.1 then
                        score = score - 2 + rel * 0.5
                    elseif rel > 4 then
                        score = score - (rel - 4) * 0.15
                    end
                    if cont then
                        local ex, ey, ez = h.x - cont.x, h.y - cont.y, h.z - cont.z
                        score = score - math.sqrt(ex * ex + ey * ey + ez * ez) * K.NEAR_W
                    elseif last and not last.virtual then
                        if samePlane(last, h) then
                            score = score - 4
                        end
                        if Mod.lastU then
                            score = score + math.abs(u - Mod.lastU) * 3.5 / (1 + speed * 0.4)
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

local function bigWall(cam, f, c)
    local h = c.h
    if h.big ~= nil then
        return h.big
    end
    local w = math.max(K.BIG_W, c.dist * K.BIG_W_PER_M)
    local ht = math.max(K.BIG_H, c.dist * K.BIG_H_PER_M)
    local o = { x = h.x, y = h.y, z = h.z }
    local good, total = 0, 0
    for _, a in ipairs({ -0.5, -0.25, 0, 0.25, 0.5 }) do
        for _, b in ipairs({ -0.5, 0, 0.5 }) do
            total = total + 1
            local x, y, z = along(f, o, w * a, ht * b)
            if surfaceAt(cam, x, y, z, f) then
                good = good + 1
            end
        end
    end
    h.big = good >= total - 1
    if not h.big then
        Mod.smallWalls = (Mod.smallWalls or 0) + 1
    end
    return h.big
end

function F.planBlock(t, i, cam, seg, cx, cy, cz)
    local letter, f = seg.letter, seg.f
    local total, widest = 0, 0
    for k = i, #t.words do
        local w = wordMeters(t, k, letter)
        widest = math.max(widest, w)
        total = total + w + (k > i and letter * SPACE_EM or 0)
    end
    local cap = math.max(widest, K.LINE_ROW_EM * letter)
    local gap = ROW_GAP * letter
    local o = { x = cx, y = cy, z = cz }
    for rows = 1, MAX_ROWS do
        local rowW = math.max(widest, total / rows)
        if rowW <= cap or rows == MAX_ROWS then
            local top = (rows - 1) * 0.5 * gap
            local n = math.max(3, math.min(6, math.ceil(rowW / 0.8) + 1))
            local ok = true
            for r = 0, rows - 1 do
                for k = 0, n - 1 do
                    if Mod.rays <= 0 then
                        return nil
                    end
                    Mod.rays = Mod.rays - 1
                    local x, y, z = along(f, o, -rowW * 0.5 + rowW * k / (n - 1), top - r * gap)
                    if not visibleAt(x, y, z, cam, SCREEN_EDGE) or occupied(x, y, z, letter * 0.6, nil) or not surfaceAt(cam, x, y, z, f) then
                        ok = false
                        break
                    end
                end
                if not ok then
                    break
                end
            end
            if ok then
                local sx, sy, sz = along(f, o, -rowW * 0.5, top)
                return { x = sx, y = sy, z = sz, rowW = rowW, rows = rows }
            end
        end
    end
    return nil
end

function F.startSeg(t, i, cam, whole)
    local tries, floors = 0, 0
    local cap = K.FRAME_RAYS * (whole and 0.35 or 0.7)
    if Mod.ignoreOld then
        cap = cap + K.FRAME_RAYS * 0.3
    end
    for _, c in ipairs(surfaceCandidates(cam, t)) do
        local f
        local spare = c.h.floor and t.useFloor
        if spare then
            floors = floors + 1
        elseif not (whole and c.h.floor and not Mod.ground) then
            tries = tries + 1
        end
        if Mod.cast > cap or whole and (tries > K.PLAN_TRIES or Mod.rays <= 0) then
            return nil
        end
        if not (whole and c.h.floor and not Mod.ground) and (spare and floors <= K.FLOOR_TRIES or not spare and tries <= (t.tagMode and 12 or 5)) then
            f = frameFrom(c.h, cam)
        end
        if f and not f.floor and not bigWall(cam, f, c) then
            f = nil
        end
        if f then
            local base = clamp(c.dist * LETTER_PER_M, LETTER_MIN, LETTER_MAX) * Mod.size
            if f.floor then
                base = math.min(LETTER_MAX, base * FLOOR_LETTER)
            end
            if t.chorus then
                base = math.min(LETTER_MAX * 1.4, base * CHORUS_BOOST)
            end
            local lastCell
            for n, scale in ipairs(t.tagMode and SHRINK or { 1 }) do
                local letter, cell = base * scale, nil
                if t.tagMode then
                    letter, cell = snapLetter(letter)
                end
                local readable = n == 1 or letter >= c.dist * K.READ_MIN
                if readable and (cell == nil or cell ~= lastCell) then
                    lastCell = cell
                    local seg = newSegment(f, letter, false)
                    seg.cell = cell
                    seg.tag = t.tagMode
                    local w = wordMeters(t, i, letter)
                    for _, k in ipairs(n == 1 and { 0, -0.6, 0.6, -1.2, 1.2, -2 } or { 0, -0.6, 0.6 }) do
                        if Mod.cast > cap then
                            return nil
                        end
                        local cx, cy, cz = along(f, f, w * k, 0)
                        local plan
                        local fits = wordFits(seg, cam, cx, cy, cz, w * 0.5)
                        if fits and whole then
                            plan = F.planBlock(t, i, cam, seg, cx, cy, cz)
                        end
                        if plan or fits and not whole then
                            seg.cur.x, seg.cur.y, seg.cur.z = along(f, { x = cx, y = cy, z = cz }, -w * 0.5, 0)
                            if plan then
                                seg.cur.x, seg.cur.y, seg.cur.z = plan.x, plan.y, plan.z
                                seg.maxRow = plan.rowW * K.LINE_SLACK
                                seg.planned = plan.rows
                            end
                            seg.row.x, seg.row.y, seg.row.z = seg.cur.x, seg.cur.y, seg.cur.z
                            Mod.wallInfo = string.format(
                                "%s à %.0f m, lettres %.2f m", f.floor and "sol" or "mur", c.dist, letter
                            )
                            Mod.lastMat = c.h.mat
                            F.logTag(string.format(
                                "%s %s %.0fm h%+.1f c%s",
                                f.floor and "sol" or "mur",
                                tostring(c.h.mat or "?"),
                                c.dist,
                                c.h.z - cam.z,
                                tostring(t.color)
                            ))
                            return seg
                        end
                    end
                end
            end
        end
    end
    return nil
end

function F.wipeBlock(seg, t)
    local rowW = seg.maxRow / K.LINE_SLACK
    local n = math.max(2, math.ceil(rowW / (seg.letter * 2)))
    for r = 0, seg.planned - 1 do
        for k = 0, n do
            local x, y, z = along(seg.f, seg.row, rowW * k / n, -r * ROW_GAP * seg.letter)
            local spot = { x = x, y = y, z = z, half = seg.letter }
            F.wipeUnder(spot, t)
            seg.clearAt = math.max(seg.clearAt or 0, spot.clearAt or 0)
        end
    end
end

local function startSegment(t, i, cam)
    if t.tagMode and Mod.rays > 0 then
        local over = Mod.ignoreOld
        local seg = F.startSeg(t, i, cam, true)
        if not seg and not over and Mod.rays > 0 and (#Mod.oldLines > 0 or #Mod.reserved > 0 or #Mod.texts > 1) then
            over = true
            Mod.ignoreOld = true
            local ok, res = pcall(F.startSeg, t, i, cam, true)
            Mod.ignoreOld = false
            seg = ok and res or nil
        end
        if seg and over then
            F.wipeBlock(seg, t)
        end
        if seg then
            return seg
        end
    end
    return F.startSeg(t, i, cam, false)
end

local function virtualLetter(t, d)
    return VIRTUAL_LETTER * Mod.size * (t.chorus and CHORUS_BOOST or 1) * d / VIRTUAL_D
end

local function virtualBlock(t, i, d)
    local letter = virtualLetter(t, d)
    local maxRow = VIRTUAL_ROW * d / VIRTUAL_D
    local total = 0
    for k = i, #t.words do
        total = total + wordMeters(t, k, letter) + letter * SPACE_EM
    end
    local rows = math.min(MAX_ROWS, math.max(1, math.ceil(total / maxRow)))
    return math.min(total, maxRow), rows * ROW_GAP * letter, rows
end

local function virtualSpot(t, i, cam, d, pitch)
    local best, bestScore
    for _, o in ipairs(VIRTUAL_SPOTS) do
        local dd = d * o[3]
        local w, h = virtualBlock(t, i, dd)
        local side = (o[1] - 0.5) * 2 * dd * VIRTUAL_FOV_X
        local rise = (0.5 - o[2]) * 2 * dd * VIRTUAL_FOV_Y
        local x = cam.x + cam.fx * dd + cam.rx * side
        local y = cam.y + cam.fy * dd + cam.ry * side
        local z = cam.z + pitch * dd + rise
        local clear = not raycast(cam.x, cam.y, cam.z, x, y, z) and not raycast(cam.x, cam.y, cam.z, x, y, z - h)
        local free, total = 0, 0
        for _, a in ipairs({ -0.5, 0, 0.5 }) do
            for _, b in ipairs({ 0, -0.5, -1 }) do
                local px = x + cam.rx * w * a
                local py = y + cam.ry * w * a
                local pz = z + h * b
                total = total + 1
                if visibleAt(px, py, pz, cam, 0.03) and not occupied(px, py, pz, 0.35, nil) then
                    free = free + 1
                end
            end
        end
        local score = (clear and 0 or -50) + free / total * 12 - (o[3] - 1) * 1.6 - math.abs(o[1] - 0.5) - math.abs(o[2] - 0.5) + math.random() * 1.5
        if not bestScore or score > bestScore then
            best, bestScore = { side = side, rise = rise, depth = o[3] }, score
        end
    end
    return best
end

local function virtualSegment(t, i, cam)
    local pitch = clamp(cam.pitch, -0.25, 0.5)
    local d = math.min(VIRTUAL_FAR, math.max(VIRTUAL_D, (Mod.skip or 0) + 3) + (Mod.speed or 0) * AHEAD_TIME)
    local spot
    if t.tagMode then
        spot = virtualSpot(t, i, cam, d, pitch)
        d = d * spot.depth
    end
    local letter = virtualLetter(t, d)
    local cell
    if t.tagMode then
        letter, cell = snapLetter(letter)
    end
    local ox, oy, oz = 0, 0, 0
    if spot then
        ox, oy, oz = cam.rx * spot.side, cam.ry * spot.side, spot.rise
    end
    local f = {
        virtual = true,
        x = cam.x + cam.fx * d + ox,
        y = cam.y + cam.fy * d + oy,
        z = cam.z + pitch * d + oz,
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
    seg.cell = cell
    seg.tag = t.tagMode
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
    if seg.maxRow and seg.count > 0 and seg.width + gap + w > seg.maxRow then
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

local function airAnchor(cam)
    local speed = Mod.speed or 0
    local pitch = clamp(cam.pitch, -0.3, 0.4)
    local d = math.min(K.AIR_FAR, K.SKY_D + speed * K.AIR_LEAD)
    local side = (math.random() - 0.5) * d * 0.2
    local rise = d * K.SKY_RISE
    local x = cam.x + cam.fx * d + cam.rx * side
    local y = cam.y + cam.fy * d + cam.ry * side
    local z = cam.z + pitch * d + rise
    local dx, dy, dz = x - cam.x, y - cam.y, z - cam.z
    local len = math.sqrt(dx * dx + dy * dy + dz * dz)
    local ax, ay, az = rayStart(cam, dx, dy, dz, len)
    local hit = raycast(ax, ay, az, x, y, z)
    if hit then
        local hx, hy, hz = hit.x - cam.x, hit.y - cam.y, hit.z - cam.z
        local k = math.min(1, math.max(K.AIR_NEAR, math.sqrt(hx * hx + hy * hy + hz * hz) * 0.75) / len)
        x, y, z = cam.x + dx * k, cam.y + dy * k, cam.z + dz * k
    end
    return x, y, z
end

local function airLayout(air)
    if air.widths then
        return air.widths, air.total
    end
    local fs = fontSizeOf(air)
    local widths, total, measured = {}, 0, true
    for i, c in ipairs(air.cells) do
        local px
        pcall(function()
            local size = c.main:GetDesiredSize()
            if size and size.X and size.X >= 1 then
                px = size.X
            end
        end)
        if not px then
            measured = false
            px = #utf8chars(air.words[i]) * fs * CHAR_EM
        end
        widths[i] = px
        total = total + px + (i > 1 and fs * SPACE_EM or 0)
    end
    if measured then
        air.widths, air.total = widths, total
    end
    return widths, total
end

local function airTint(code)
    for _, c in ipairs(GLYPHS and GLYPHS.colors or {}) do
        if c.code == code then
            return HDRColor.new({ Red = c.r / 255, Green = c.g / 255, Blue = c.b / 255, Alpha = 1 })
        end
    end
    return color(1)
end

local function buildAirInk(air)
    if air.world3d then
        return F.buildSky(air)
    end
    local root = hudRoot()
    if not root then
        return false
    end
    local box = inkCanvas.new()
    box:SetAnchor(inkEAnchor.Centered)
    box:SetAnchorPoint(vec2(0.5, 0.5))
    box:SetOpacity(0)
    local size = fontSizeOf(air)
    local tint = airTint(air.color)
    air.cells = {}
    for i, word in ipairs(air.words) do
        local holder = inkCanvas.new()
        holder:SetAnchor(inkEAnchor.Centered)
        holder:SetAnchorPoint(vec2(0.5, 0.5))
        holder:SetOpacity(0)
        local back, edge
        if air.fake then
            back = inkRectangle.new()
            back:SetAnchor(inkEAnchor.Centered)
            back:SetAnchorPoint(vec2(0.5, 0.5))
            back:SetTintColor(HDRColor.new({ Red = 0.02, Green = 0.025, Blue = 0.04, Alpha = 1 }))
            back:SetOpacity(K.FAKE_BACK)
            back:SetSize(vec2(size, size * 1.3))
            back:Reparent(holder, -1)
            edge = inkRectangle.new()
            edge:SetAnchor(inkEAnchor.Centered)
            edge:SetAnchorPoint(vec2(0.5, 0.5))
            edge:SetTintColor(tint)
            edge:SetOpacity(0.85)
            edge:SetSize(vec2(size, size * 0.06))
            edge:SetTranslation(vec2(0, size * 0.62))
            edge:Reparent(holder, -1)
        end
        local glows = {}
        for gi, o in ipairs(AIR_GLOW) do
            local g = makeText(word, size)
            g:SetTintColor(tint)
            g:SetTranslation(vec2(o[1], o[2]))
            g:Reparent(holder, -1)
            glows[gi] = g
        end
        local main = makeText(word, size)
        main:SetTintColor(tint)
        main:SetOpacity(1)
        main:Reparent(holder, -1)
        holder:Reparent(box, -1)
        air.cells[i] = { holder = holder, main = main, glows = glows, back = back, edge = edge }
    end
    box:Reparent(root, -1)
    air.box, air.root = box, root
    return true
end

local function sideFit(air, maxW, maxRows)
    maxW, maxRows = maxW or K.SIDE_W, maxRows or K.SIDE_ROWS
    local _, total = airLayout(air)
    local tw = total * air.h / fontSizeOf(air)
    local rows = math.max(1, math.ceil(tw / maxW))
    if rows > maxRows then
        air.h = air.h * maxRows * maxW * 0.92 / tw
        tw = total * air.h / fontSizeOf(air)
        rows = maxRows
    end
    air.rows = rows
    air.rowW = math.min(maxW, tw / rows * 1.12)
    return math.min(tw, air.rowW) * 0.5, (rows - 1) * ROW_GAP * air.h + air.h * 0.6
end

local function sidePanel(cam, air)
    local speed = Mod.speed or 0
    Mod.side = -(Mod.side or -1)
    local d0 = math.min(K.AIR_FAR, K.SIDE_D + speed * K.AIR_LEAD)
    local c, sn = math.cos(math.rad(K.SIDE_ANGLE)), math.sin(math.rad(K.SIDE_ANGLE))
    local first
    for _, side in ipairs({ Mod.side, -Mod.side }) do
        for _, k in ipairs({ 1, 0.75, 0.55 }) do
            local d = math.max(K.AIR_NEAR + 1, d0 * k)
            air.h = math.max(K.SIDE_H, d * K.SIDE_H_PER_M) * Mod.size
            local half, drop = sideFit(air)
            local lat = d * K.SIDE_TAN * side
            local p = {
                x = cam.x + cam.fx * d + cam.rx * lat,
                y = cam.y + cam.fy * d + cam.ry * lat,
                z = cam.z + K.SIDE_Z,
                h = air.h,
                rows = air.rows,
                rowW = air.rowW,
            }
            local g = raycast(p.x, p.y, cam.z + 1, p.x, p.y, cam.z - 12)
            local ground = g and g.z or (cam.z - EYE)
            if p.z - drop < ground + K.SIDE_FLOOR then
                p.z = ground + K.SIDE_FLOOR + drop
            end
            if side > 0 then
                p.tx, p.ty = -cam.fx * c + cam.rx * sn, -cam.fy * c + cam.ry * sn
            else
                p.tx, p.ty = cam.fx * c + cam.rx * sn, cam.fy * c + cam.ry * sn
            end
            p.nx, p.ny = -p.ty, p.tx
            if p.nx * (cam.x - p.x) + p.ny * (cam.y - p.y) < 0 then
                p.nx, p.ny = -p.nx, -p.ny
            end
            first = first or p
            local base = p.z
            for _, lift in ipairs({ 0, 0.5, 1.1 }) do
                p.z = base + lift
                local ok = true
                for _, e in ipairs({ -half, 0, half }) do
                    local x, y = p.x + p.tx * e, p.y + p.ty * e
                    for _, z in ipairs({ p.z + p.h * 0.5, p.z - drop }) do
                        if ok then
                            local u, v = visibleAt(x, y, z, cam, K.SIDE_EDGE)
                            if not u or v > 1 - K.SIDE_BOTTOM or raycast(cam.x, cam.y, cam.z, x, y, z) then
                                ok = false
                            end
                        end
                    end
                end
                if ok then
                    return p
                end
            end
            p.z = base
        end
    end
    return first
end

function F.fakePanel(cam, air)
    local speed = Mod.speed or 0
    Mod.side = -(Mod.side or -1)
    local d0 = math.min(K.AIR_FAR, K.FAKE_D + speed * K.FAKE_LEAD)
    local grow = air.chorus and K.FAKE_CHORUS or 1
    local first
    for _, side in ipairs({ Mod.side, -Mod.side, 0 }) do
        for _, k in ipairs({ 1, 0.75, 0.55 }) do
            local d = math.max(K.AIR_NEAR + 2, d0 * k)
            air.h = math.max(K.FAKE_H, d * K.FAKE_H_PER_M) * Mod.size * grow
            local half, drop = sideFit(air, K.FAKE_W * grow, K.FAKE_ROWS)
            local lat = d * K.FAKE_SIDE * side
            local p = {
                x = cam.x + cam.fx * d + cam.rx * lat,
                y = cam.y + cam.fy * d + cam.ry * lat,
                h = air.h,
                rows = air.rows,
                rowW = air.rowW,
            }
            local g = raycast(p.x, p.y, cam.z + 2, p.x, p.y, cam.z - 15)
            local ground = g and g.z or (cam.z - EYE)
            p.z = ground + K.FAKE_FLOOR + drop
            local a = math.rad(K.FAKE_ANGLE) * side
            local ca, sa = math.cos(a), math.sin(a)
            p.tx, p.ty = cam.rx * ca + cam.fx * sa, cam.ry * ca + cam.fy * sa
            p.nx, p.ny = -p.ty, p.tx
            if p.nx * (cam.x - p.x) + p.ny * (cam.y - p.y) < 0 then
                p.nx, p.ny = -p.nx, -p.ny
            end
            first = first or p
            local base = p.z
            for _, lift in ipairs({ 0, 0.6, 1.4 }) do
                p.z = base + lift
                local ok = true
                for _, e in ipairs({ -half, 0, half }) do
                    local x, y = p.x + p.tx * e, p.y + p.ty * e
                    for _, z in ipairs({ p.z + p.h * 0.5, p.z - drop }) do
                        if ok then
                            local u, v = visibleAt(x, y, z, cam, K.SIDE_EDGE)
                            if not u or v > 1 - K.SIDE_BOTTOM or raycast(cam.x, cam.y, cam.z, x, y, z) then
                                ok = false
                            end
                        end
                    end
                end
                if ok then
                    return p
                end
            end
            p.z = base
        end
    end
    return first
end

local function placeAir(cam, air)
    if air.world3d then
        return F.skyPlace(cam, air)
    end
    if air.sky then
        air.x, air.y, air.z = airAnchor(cam)
        return
    end
    local p = air.fake and F.fakePanel(cam, air) or sidePanel(cam, air)
    air.x, air.y, air.z, air.h = p.x, p.y, p.z, p.h
    air.rows, air.rowW = p.rows, p.rowW
    air.tx, air.ty, air.nx, air.ny = p.tx, p.ty, p.nx, p.ny
end

local function startAir(t, i, cam)
    if F.wallsOnly(t) then
        return false
    end
    local words = {}
    for k = i, #t.words do
        words[#words + 1] = t.words[k]
    end
    local air = {
        words = words,
        text = table.concat(words, " "),
        chorus = t.chorus,
        color = t.color,
        airLine = true,
        born = Mod.clock,
        sung = -1,
        from = i,
    }
    air.fake = Mod.openMode == "fake"
    air.world3d = Mod.openMode == "sky"
    air.sky = t.chorus and not air.fake and not air.world3d
    air.revealAt = {}
    Mod.airCount = (Mod.airCount or 0) + 1
    air.lively = not air.fake and not air.world3d and Mod.airCount % 2 == 0
    local ok, built = pcall(buildAirInk, air)
    if not ok or not built then
        return false
    end
    placeAir(cam, air)
    t.air = air
    t.airFrom = t.airFrom or i
    if i == 1 then
        Mod.lastLine = "air"
    end
    Mod.wallInfo = air.world3d and "lettres 3D posées dans le ciel"
        or air.fake and "faux mur planté devant toi"
        or air.sky and "refrain en gros dans le ciel"
        or (t.airFirst and "panneau sur le côté (mélange avec les murs)" or "aucun grand mur, panneau sur le côté")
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
        if t.tagMode and t.airFirst and not t.seg then
            if not startAir(t, i, cam) then
                t.airFirst = false
            end
            return
        end
        seg = Mod.walls and startSegment(t, i, cam) or nil
        if seg and i == 1 then
            Mod.lastLine = "wall"
        end
        if not seg and t.tagMode then
            if t.allowAir and not F.wallsOnly(t) then
                startAir(t, i, cam)
            end
            return
        end
        if not seg then
            seg = virtualSegment(t, i, cam)
        end
        t.seg = seg
        cx, cy, cz, w, gap = tryOnSegment(t, i, cam, seg)
        local retry = 0
        while not cx and seg.virtual and seg.tag and retry < 3 do
            retry = retry + 1
            seg = virtualSegment(t, i, cam)
            t.seg = seg
            cx, cy, cz, w, gap = tryOnSegment(t, i, cam, seg)
        end
        if not cx then
            w, gap = wordMeters(t, i, seg.letter), 0
            cx, cy, cz = along(seg.f, seg.cur, w * 0.5, 0)
        end
    end
    seg.cur.x, seg.cur.y, seg.cur.z = along(seg.f, seg.cur, gap + w, 0)
    seg.count = seg.count + 1
    seg.width = seg.width + gap + w
    local u = projectPoint(cx, cy, cz)
    local _, v = projectPoint(cx, cy, cz)
    if v then
        Mod.lastV = v
    end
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
        cell = seg.cell,
        half = w * 0.5,
        virtual = seg.virtual,
        fixed = seg.tag,
        seg = seg,
        at = Mod.clock,
    }
end

function F.placeOver(t, i, cam)
    if #Mod.oldLines == 0 and #Mod.reserved == 0 and #Mod.texts < 2 then
        return
    end
    Mod.ignoreOld = true
    local ok, err = pcall(placeWord, t, i, cam)
    Mod.ignoreOld = false
    if not ok then
        error(err, 0)
    end
    local p = t.wordBoxes[i].p
    if p then
        F.wipeUnder(p, t)
    end
end

local function queueWordTags(t, wb)
    local p = wb.p
    local total = 0
    for _, l in ipairs(wb.letters) do
        total = total + l.adv
    end
    local rot
    if p.f.floor then
        rot = quatFromBasis(p.f)
    else
        rot = Vector4.ToRotation(Vector4.new(p.f.nx, p.f.ny, p.f.nz or 0, 0)):ToQuat()
    end
    local step = math.min(TAG_STEP, TAG_WORD_TIME / math.max(1, #wb.letters))
    local cursor = -total * 0.5
    local start = math.max(Mod.clock, p.clearAt or 0, p.seg and p.seg.clearAt or 0)
    for j, l in ipairs(wb.letters) do
        local off = (cursor + l.adv * 0.5) * p.letter
        cursor = cursor + l.adv
        if l.tag then
            local x, y, z = along(p.f, p, off, 0)
            Mod.tagQueue[#Mod.tagQueue + 1] = {
                at = start + (j - 1) * step,
                path = GLYPHS.dir .. "\\" .. GLYPHS.code[l.tag] .. "_" .. p.cell .. glyphSuffix(p.virtual, t.color) .. ".ent",
                x = x,
                y = y,
                z = z,
                rot = rot,
                holder = t.tagIds,
            }
        end
    end
end

local function spawnQueued()
    local system = Game.GetStaticEntitySystem()
    local done, kept = 0, {}
    for _, q in ipairs(Mod.tagQueue) do
        if q.holder.dead or q.holder.erasing then
            q.skip = true
        elseif q.at <= Mod.clock and done < TAG_PER_FRAME then
            done = done + 1
            local spec = StaticEntitySpec.new()
            spec.templatePath = q.path
            spec.position = Vector4.new(q.x, q.y, q.z, 1)
            spec.orientation = q.rot
            spec.attached = true
            local id = system:SpawnEntity(spec)
            if id and id.hash and id.hash ~= 0 then
                q.holder.list[#q.holder.list + 1] = id
                if not q.holder.preload then
                    Mod.tagLive = Mod.tagLive + 1
                end
            else
                Mod.tagInfo = "le jeu refuse " .. q.path
            end
        else
            kept[#kept + 1] = q
        end
    end
    Mod.tagQueue = kept
end

local function preloadGlyphs(cam)
    if not GLYPHS or not GLYPHS.colors then
        return
    end
    local code = pickColor()
    local p = Mod.preload
    if p and p.color == code then
        local dx, dy = cam.x - p.x, cam.y - p.y
        if dx * dx + dy * dy < K.PRELOAD_MOVE * K.PRELOAD_MOVE then
            return
        end
    end
    if p then
        despawnHolder(p.holder)
    end
    local holder = { list = {}, preload = true }
    Mod.preload = { color = code, x = cam.x, y = cam.y, holder = holder }
    local rot = Quaternion.new({ i = 0, j = 0, k = 0, r = 1 })
    local n = 0
    for _, glyph in pairs(GLYPHS.code) do
        n = n + 1
        Mod.tagQueue[#Mod.tagQueue + 1] = {
            at = Mod.clock + n * 0.02,
            path = GLYPHS.dir .. "\\" .. glyph .. "_1" .. glyphSuffix(false, code) .. ".ent",
            x = cam.x + (n % 12) * 0.3,
            y = cam.y + math.floor(n / 12) * 0.3,
            z = cam.z - K.PRELOAD_DEPTH,
            rot = rot,
            holder = holder,
        }
    end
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
    t.wide = F.wide(text)
    if Mod.walls and Mod.tags and GLYPHS and not t.wide then
        builder = buildWordTags
    elseif Mod.openMode == "sky" then
        builder = F.skyOnly
    elseif not Mod.walls then
        builder = buildFloatInk
        t.wordMode = false
    end
    local ok, built = pcall(builder, t)
    t.ink = ok and built
    if not ok then
        Mod.status = "texte du jeu indisponible : " .. tostring(built)
        F.logError("création", built)
        t.wordBoxes = nil
    end
    if not t.ink then
        t.wordMode = false
    end
    if t.tagMode then
        t.airFirst = F.airFirst(t)
    end
    Mod.renderer = t.tagMode and "lettres posées dans le monde" or (t.ink and "textes du jeu" or "rien (erreur)")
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

function F.checkDeps()
    if (Mod.deps and Mod.deps.codeware) or not Game.GetPlayer() then
        return
    end
    local cw = pcall(function()
        assert(Game.GetStaticEntitySystem() ~= nil)
    end)
    if not cw then
        Mod.depsFrom = Mod.depsFrom or Mod.clock
        if Mod.clock - Mod.depsFrom >= 30 then
            Mod.deps = { codeware = false, archive = true }
        end
        return
    end
    local arc = true
    if cw then
        local ok, found = pcall(function()
            local depot = GameInstance.GetResourceDepot and GameInstance.GetResourceDepot() or Game.GetResourceDepot()
            return depot:ArchiveExists(K.ARCHIVE .. ".archive") or depot:ArchiveExists(K.ARCHIVE)
        end)
        arc = not ok or found == true
    end
    Mod.deps = { codeware = cw, archive = arc }
end

function F.missing()
    if not Mod.deps then
        return ""
    end
    return not Mod.deps.codeware and "codeware" or not Mod.deps.archive and "archive" or ""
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
    pcall(F.checkDeps)
    if F.missing() == "codeware" then
        Mod.status = "il manque Codeware (et RED4ext) : installe-les puis relance le jeu"
    elseif F.missing() == "archive" then
        Mod.status = "relance complètement le jeu : FollowTheCyber.archive n'est pas chargée"
    end
    local id, chorus = rows[2] or "", rows[3] == "1"
    local sung, text = tonumber(rows[4]) or -1, rows[5] or ""
    if rows[7] and rows[7] ~= "" then
        Mod.albumColor = rows[7]
    end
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
        if sung > t.sung and t.sung >= 1 and t.sungAt then
            local sec = (Mod.clock - t.sungAt) / (sung - t.sung)
            local old = Mod.wordSec or K.SKY3_WORD_SEC
            Mod.wordSec = clamp(old + (sec - old) * 0.2, K.SKY3_WORD_MIN, K.SKY3_WORD_MAX)
        end
        if sung ~= t.sung then
            t.sungAt = Mod.clock
        end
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

function F.lookedAway(t, i, cam)
    local p = t.wordBoxes[i].p
    if p.virtual then
        return false
    end
    return not visibleAt(p.x, p.y, p.z, cam, 0) or hiddenFrom(cam, p.x, p.y, p.z, p.f)
end

function F.unplace(t, i)
    for k = i, #t.wordBoxes do
        local wb = t.wordBoxes[k]
        if not wb.queued then
            wb.p = nil
            wb.retryAt = nil
        end
    end
    t.seg = nil
    Mod.moved = Mod.moved + 1
end

local function updateTags(t, cam)
    local lit = litWords(t)
    local tries = 0
    for i, wb in ipairs(t.wordBoxes) do
        if t.air and i >= (t.airFrom or t.air.from) then
            break
        end
        if wb.p and i <= lit and not wb.queued and not t.dying and F.lookedAway(t, i, cam) then
            F.unplace(t, i)
        end
        if i <= lit + K.TAG_AHEAD and not wb.p and not wb.lost and not t.dying then
            if i <= lit then
                wb.wait = wb.wait or Mod.clock
            end
            local late = wb.wait and Mod.clock - wb.wait or 0
            if Mod.clock >= (wb.retryAt or 0) and tries < K.TAG_TRIES then
                tries = tries + 1
                wb.retryAt = Mod.clock + K.TAG_RETRY
                t.allowAir = late >= SURFACE_WAIT
                if t.allowAir and F.wallsOnly(t) then
                    wb.lost = true
                    Mod.lost = Mod.lost + 1
                else
                    placeWord(t, i, cam)
                    if not wb.p and not t.air then
                        F.placeOver(t, i, cam)
                    end
                    if not wb.p and not t.air and late >= K.TAG_EVICT then
                        if F.wallsOnly(t) then
                            t.useFloor = true
                            placeWord(t, i, cam)
                        end
                    end
                end
            end
            if not wb.p and not wb.lost then
                break
            end
        end
        if wb.p and i <= lit and not wb.queued and not (wb.p.virtual and t.root) then
            wb.queued = true
            queueWordTags(t, wb)
        end
    end
end

local function scaleOf(t, dist)
    return clamp(Mod.size * (t.world or 1) * 7 / math.max(dist, 1), 0.2, 2.5)
end

local function hudSize(root)
    local c = Mod.hudCache
    if c and Mod.clock - c.at < K.HUD_EVERY then
        return c.w, c.h, c.how
    end
    c = { at = Mod.clock }
    pcall(function()
        local s = root:GetSize()
        if s and s.X and s.Y and s.X > 100 and s.Y > 100 then
            c.w, c.h, c.how = s.X, s.Y, "mesurée"
        end
    end)
    if not c.w then
        local dw, dh = GetDisplayResolution()
        c.w, c.h, c.how = 1080 * dw / dh, 1080, "supposée"
    end
    Mod.hudCache = c
    Mod.hud = string.format("%d x %d (%s)", c.w, c.h, c.how)
    return c.w, c.h, c.how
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
    return sx, sy, angle, ax, ay, cx, cy, (a0 + a1) * 0.5, (b0 + b1) * 0.5
end

local function updateWords(t, cam)
    local a = alphaOf(t)
    local vw, vh, how = hudSize(t.root)
    Mod.hud = string.format("%d x %d (%s)", vw, vh, how)
    local lit = litWords(t)
    local fs = fontSizeOf(t)
    for i, wb in ipairs(t.wordBoxes) do
        if not t.tagMode and i <= lit and not wb.p and not t.dying then
            placeWord(t, i, cam)
        end
        local p = wb.p
        if t.tagMode and p and not p.virtual then
            p = nil
        end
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

local function easeBack(k)
    local c = 1.7
    return 1 + (c + 1) * (k - 1) ^ 3 + c * (k - 1) ^ 2
end

local function animateAir(air)
    local widths, total = airLayout(air)
    local fs = fontSizeOf(air)
    local space = fs * SPACE_EM
    local half = math.max(total * 0.5, 1)
    local bend = (air.lively and K.AIR_BEND_LIVELY or K.AIR_BEND) * fs * math.min(1, total / (fs * 5))
    local lit = litWords(air)
    local cursor = -total * 0.5
    for i, c in ipairs(air.cells) do
        local xc = cursor + widths[i] * 0.5
        cursor = cursor + widths[i] + space
        if i <= lit and not air.revealAt[i] then
            air.revealAt[i] = Mod.clock
        end
        local r = air.revealAt[i]
        if r then
            local k = math.min(1, (Mod.clock - r) / K.AIR_POP)
            local e = 1 - (1 - k) ^ 3
            local q = xc / half
            local y = bend * q * q
            local angle = math.deg(math.atan(2 * bend * q / half))
            local scale = 1
            local phase = Mod.clock * K.AIR_BOB_SPEED + i * 0.8
            if air.lively then
                scale = (0.55 + 0.45 * easeBack(k)) * (1 + 0.025 * math.sin(phase * 1.3))
                angle = angle + (1 - e) * (i % 2 == 0 and 14 or -14)
                y = y - (1 - e) * WORD_RISE * 2 + math.sin(phase) * fs * 0.05
            else
                y = y + (1 - e) * WORD_RISE + math.sin(phase) * fs * 0.02
            end
            c.holder:SetOpacity(e)
            c.holder:SetTranslation(vec2(xc, y))
            c.holder:SetRotation(angle)
            c.holder:SetScale(vec2(scale, scale))
        end
        if c.glow ~= Mod.glow then
            c.glow = Mod.glow
            for gi, g in ipairs(c.glows) do
                g:SetOpacity(math.min(1, Mod.glow * AIR_GLOW[gi][3] * 2.5))
            end
        end
    end
    return total
end

local function drawSide(air, cam, vw, vh)
    local widths = airLayout(air)
    local fs = fontSizeOf(air)
    local m = air.h / fs
    local space = fs * SPACE_EM * m
    local limit = air.rowW or K.SIDE_W
    local rows
    for _ = 1, 4 do
        local row, w = {}, 0
        rows = {}
        for i, px in ipairs(widths) do
            local ww = px * m
            if #row > 0 and w + space + ww > limit then
                rows[#rows + 1] = { list = row, width = w }
                row, w = {}, 0
            end
            w = w + (#row > 0 and space or 0) + ww
            row[#row + 1] = i
        end
        rows[#rows + 1] = { list = row, width = w }
        if #rows <= (air.rows or K.SIDE_ROWS) then
            break
        end
        limit = limit * 1.15
    end
    local radius = air.fake and K.FAKE_FLAT or (air.lively and K.SIDE_BEND_LIVELY or K.SIDE_BEND)
    local lit = litWords(air)
    for r, rw in ipairs(rows) do
        local cursor = -rw.width * 0.5
        local dz = -(r - 1) * ROW_GAP * air.h
        for _, i in ipairs(rw.list) do
            local c = air.cells[i]
            local ww = widths[i] * m
            local mid = cursor + ww * 0.5
            cursor = cursor + ww + space
            if i <= lit and not air.revealAt[i] then
                air.revealAt[i] = Mod.clock
            end
            local at = air.revealAt[i]
            local shown = false
            if at then
                local arc = mid / radius
                local sa, ca = math.sin(arc), math.cos(arc)
                local p = {
                    x = air.x + air.tx * radius * sa + air.nx * radius * (1 - ca),
                    y = air.y + air.ty * radius * sa + air.ny * radius * (1 - ca),
                    z = air.z + dz,
                }
                p.f = {
                    virtual = true,
                    tx = air.tx * ca + air.nx * sa,
                    ty = air.ty * ca + air.ny * sa,
                    tz = 0,
                    ux = 0,
                    uy = 0,
                    uz = 1,
                }
                local sx, sy = wordFrame(p, cam, vw, vh, m)
                local u, v = projectPoint(p.x, p.y, p.z)
                local u0, v0 = projectPoint(p.x - p.f.tx * 0.1, p.y - p.f.ty * 0.1, p.z)
                local u1, v1 = projectPoint(p.x + p.f.tx * 0.1, p.y + p.f.ty * 0.1, p.z)
                if sx and u and u0 and u1 and sx > 0.02 then
                    local angle = math.deg(atan2((v1 - v0) * vh, (u1 - u0) * vw)) * (Mod.rotFlip and -1 or 1)
                    shown = true
                    local big = math.max(sx, sy)
                    if big > K.SIDE_MAX_SCALE then
                        sx, sy = sx * K.SIDE_MAX_SCALE / big, sy * K.SIDE_MAX_SCALE / big
                    end
                    local k = math.min(1, (Mod.clock - at) / K.AIR_POP)
                    local e = 1 - (1 - k) ^ 3
                    local phase = Mod.clock * K.AIR_BOB_SPEED + i * 0.8
                    local pop, lift, turn = 1, (1 - e) * 24 + math.sin(phase) * 3, 0
                    if air.lively then
                        pop = (0.55 + 0.45 * easeBack(k)) * (1 + 0.025 * math.sin(phase * 1.3))
                        lift = -(1 - e) * 40 + math.sin(phase) * 6
                        turn = (1 - e) * (i % 2 == 0 and 14 or -14)
                    end
                    if c.back then
                        local bw = widths[i] + fs * SPACE_EM * 1.02
                        if c.backW ~= bw then
                            c.backW = bw
                            c.back:SetSize(vec2(bw, fs * 1.3))
                            c.edge:SetSize(vec2(bw, fs * 0.06))
                        end
                        lift = (1 - e) * 10
                    end
                    c.holder:SetVisible(true)
                    c.holder:SetOpacity(e)
                    c.holder:SetTranslation(vec2((u - 0.5) * vw * Mod.posScale, (v - 0.5) * vh * Mod.posScale + lift))
                    c.holder:SetRotation(angle + turn)
                    c.holder:SetScale(vec2(sx * pop, sy * pop))
                end
            end
            if not shown then
                c.holder:SetVisible(false)
            end
            if c.glow ~= Mod.glow then
                c.glow = Mod.glow
                for gi, g in ipairs(c.glows) do
                    g:SetOpacity(math.min(1, Mod.glow * AIR_GLOW[gi][3] * 2.5))
                end
            end
        end
    end
end

function F.rgb(r, g, b)
    return HDRColor.new({ Red = r, Green = g, Blue = b, Alpha = 1 })
end

function F.skyHour()
    if Mod.hourAt and Mod.clock - Mod.hourAt < 2 then
        return Mod.hour or 13
    end
    Mod.hourAt = Mod.clock
    pcall(function()
        local gt = Game.GetTimeSystem():GetGameTime()
        Mod.hour = gt:Hours() + gt:Minutes() / 60
    end)
    return Mod.hour or 13
end

function F.skyColor()
    if Mod.colorMode == 1 then
        return 1, 1, 1
    end
    if Mod.colorMode == 2 then
        local r, g, b = hexColor(Mod.albumColor)
        if r then
            local top = math.max(r, g, b, 1)
            return r / top * 0.6 + 0.4, g / top * 0.6 + 0.4, b / top * 0.6 + 0.4
        end
    end
    local h = F.skyHour() % 24
    local keys = K.SKY3_KEYS
    for i = 2, #keys do
        local a, b = keys[i - 1], keys[i]
        if h <= b[1] then
            local k = (h - a[1]) / math.max(b[1] - a[1], 0.001)
            return a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k, a[4] + (b[4] - a[4]) * k
        end
    end
    return 1, 1, 1
end

function F.buildSky(air)
    local root = hudRoot()
    if not root then
        return false
    end
    local box = inkCanvas.new()
    box:SetAnchor(inkEAnchor.Centered)
    box:SetAnchorPoint(vec2(0.5, 0.5))
    box:SetOpacity(0)
    local size = fontSizeOf(air)
    local r, g, b = F.skyColor()
    air.face = F.rgb(r, g, b)
    air.tints = {}
    for j = 1, K.SKY3_LAYERS do
        local k = 0.52 - 0.2 * j / K.SKY3_LAYERS
        air.tints[j] = F.rgb(r * k + 0.02, g * k + 0.02, b * k + 0.05)
    end
    air.letters, air.wordsL, air.cells, air.probes = {}, {}, {}, {}
    for wi, word in ipairs(air.words) do
        local list = {}
        for _, ch in ipairs(utf8chars(word)) do
            local l = { ch = ch, key = (F.wide(ch) and "w" or Mod.font) .. ch }
            if not Mod.em[l.key] and not air.probes[l.key] then
                local w = makeText(ch, size)
                w:Reparent(box, -1)
                air.probes[l.key] = w
            end
            air.letters[#air.letters + 1] = l
            list[#list + 1] = l
        end
        air.wordsL[wi] = { list = list }
    end
    box:Reparent(root, -1)
    air.box, air.root = box, root
    return true
end

function F.canvas(parent)
    local c = inkCanvas.new()
    c:SetAnchor(inkEAnchor.Centered)
    c:SetAnchorPoint(vec2(0.5, 0.5))
    c:Reparent(parent, -1)
    return c
end

function F.skyWord(air, wl)
    local size = fontSizeOf(air)
    local holder = F.canvas(air.box)
    holder:SetOpacity(0)
    wl.holder, wl.back, wl.o, wl.on = holder, {}, {}, true
    for _, l in ipairs(wl.list) do
        l.layers, l.o = {}, { a = 0, da = 0, x = 0, y = 0, bx = 0, by = 0, r = 0, sx = 1, sy = 1 }
    end
    for j = K.SKY3_LAYERS, 1, -1 do
        local c = F.canvas(holder)
        wl.back[j] = c
        for _, l in ipairs(wl.list) do
            local w = makeText(l.ch, size, air.tints[j])
            w:Reparent(c, -1)
            l.layers[j] = w
        end
    end
    for _, l in ipairs(wl.list) do
        l.main = makeText(l.ch, size, air.face)
        l.main:Reparent(holder, -1)
    end
end

function F.skyWidth(air, h, maxW)
    local fs = fontSizeOf(air)
    local m = h / fs
    local gap = fs * SPACE_EM * m
    local rows, rw, widest = 1, 0, 0
    for _, wl in ipairs(air.wordsL) do
        local w = 0
        for _, l in ipairs(wl.list) do
            w = w + (l.px + fs * Mod.track) * m
        end
        if rw > 0 and rw + gap + w > maxW then
            rows = rows + 1
            widest = math.max(widest, rw)
            rw = 0
        end
        rw = rw + (rw > 0 and gap or 0) + w
    end
    return math.max(widest, rw), rows
end

function F.seeThrough(mat)
    local m = tostring(mat or ""):lower()
    for _, word in ipairs(K.SKY3_SEE_THROUGH) do
        if m:find(word, 1, true) then
            return true
        end
    end
    return false
end

function F.skyClear(cam, x, y, z, groups)
    local dx, dy, dz = x - cam.x, y - cam.y, z - cam.z
    local ax, ay, az = rayStart(cam, dx, dy, dz, math.sqrt(dx * dx + dy * dy + dz * dz))
    for _, group in ipairs(groups or K.SKY3_OCCLUDERS) do
        if not Mod.badGroups[group] then
            local r = raycast(ax, ay, az, x, y, z, group)
            if r and not F.seeThrough(r.mat) then
                local ex, ey = r.x - cam.x, r.y - cam.y
                return false, math.sqrt(ex * ex + ey * ey)
            end
        end
    end
    return true
end

function F.skyGround(cam, x, y, z)
    local g = raycast(x, y, cam.z + 2, x, y, cam.z - 15)
    if g and g.z > cam.z then
        g = raycast(x, y, math.max(z, cam.z) + 0.2, x, y, cam.z - 15) or g
    end
    return g and g.z or (cam.z - EYE)
end

function F.skyYaw(cam, spot)
    local fast = clamp((Mod.speed or 0) / K.SKY3_FAST, 0, 1)
    local yaw = math.rad(spot[1] * (1 - K.SKY3_NARROW_YAW * fast))
    if spot[4] then
        local hx, hy = Mod.hx or 0, Mod.hy or 0
        local ahead, side = hx * cam.fx + hy * cam.fy, hx * cam.rx + hy * cam.ry
        if (Mod.speed or 0) < 0.7 or ahead < 0.7 then
            return nil
        end
        yaw = clamp(math.atan(side / ahead), -0.42, 0.42)
    end
    local elev = math.rad(spot[2] * (1 - K.SKY3_NARROW_ELEV * fast))
    if Mod.lookUp and not Mod.inCar then
        local up = math.asin(clamp(cam.pitch or 0, -1, 1)) - math.rad(12)
        if up > 0 then
            elev = elev + math.min(up, math.rad(55))
        end
    end
    return yaw, elev
end

function F.skySpot(cam, air, spot, d)
    local grow = air.chorus and K.SKY3_CHORUS or 1
    local h = d * math.tan(math.rad(K.SKY3_ANGLE)) * Mod.size * grow
    local maxW = d * math.rad(K.SKY3_ROW_DEG) * math.min(grow, 1.15) * (spot[3] or 1)
    local full = F.skyWidth(air, h, math.huge)
    local rows = full <= maxW * K.SKY3_ONE_ROW and 1 or (spot[3] and K.SKY3_NARROW_ROWS or K.SKY3_ROWS)
    h = h * clamp(maxW * rows / math.max(full, 0.01), K.SKY3_MIN_K, 1)
    local width, nrows = F.skyWidth(air, h, maxW)
    local yaw, elev = F.skyYaw(cam, spot)
    if not yaw then
        return nil
    end
    local cy, sy = math.cos(yaw), math.sin(yaw)
    local dx, dy = cam.fx * cy + cam.rx * sy, cam.fy * cy + cam.ry * sy
    local p = { d = d, h = h, maxW = maxW, x = cam.x + dx * d, y = cam.y + dy * d }
    p.tx, p.ty = cam.rx * cy - cam.fx * sy, cam.ry * cy - cam.fy * sy
    p.nx, p.ny = -dx, -dy
    local drop = (nrows - 1) * ROW_GAP * h
    p.z = cam.z + d * math.tan(elev) + drop * 0.5
    local ground = F.skyGround(cam, p.x, p.y, p.z)
    for _, s in ipairs({ -width * 0.5, width * 0.5 }) do
        ground = math.max(ground, F.skyGround(cam, p.x + p.tx * s, p.y + p.ty * s, p.z))
    end
    p.z = math.max(p.z, ground + K.SKY3_FLOOR + drop + h * 0.5)
    p.ok = true
    for _, s in ipairs({ 0, -width * 0.5, width * 0.5 }) do
        local a = s / d
        local x = p.x + p.tx * d * math.sin(a) + p.nx * d * (1 - math.cos(a))
        local y = p.y + p.ty * d * math.sin(a) + p.ny * d * (1 - math.cos(a))
        for _, z in ipairs({ p.z + h * 0.5, p.z - drop - h * 0.5 }) do
            if p.ok and not visibleAt(x, y, z, cam, 0.02) then
                p.ok, p.off = false, true
            elseif p.ok then
                p.ok, p.wall = F.skyClear(cam, x, y, z)
            end
        end
    end
    return p
end

function F.skyPlace(cam, air)
    F.skyMeasure(air)
    local near = Mod.inCar and K.SKY3_CAR_NEAR or K.SKY3_NEAR
    local rel = math.max(Mod.speed or 0, Mod.pace or 0)
    rel = Mod.inCar and rel * (1 - K.SKY3_CARRY) or math.min(rel, K.SKY3_PACE_FOOT)
    local secs = clamp(#air.words * (Mod.wordSec or K.SKY3_WORD_SEC) + K.SKY3_LINGER, 1.5, K.SKY3_SECS_MAX)
    local d0 = clamp(Mod.dist + rel * secs * K.SKY3_AHEAD, near, K.SKY3_FAR + math.max(0, Mod.dist - K.SKY3_D))
    local good = math.min(d0, math.max(d0 * K.SKY3_GOOD, K.SKY3_NEAR + rel * secs))
    local spots = {}
    Mod.skySpot = (Mod.skySpot or 0) % #K.SKY3_SPOTS + 1
    for n = 0, #K.SKY3_SPOTS - 1 do
        spots[#spots + 1] = K.SKY3_SPOTS[(Mod.skySpot + n - 1) % #K.SKY3_SPOTS + 1]
    end
    for _, spot in ipairs(K.SKY3_MORE) do
        spots[#spots + 1] = spot
    end
    air.search = { spots = spots, i = 1, tries = 0, d = d0, d0 = d0, near = near, good = good, cast = 0, frames = 0 }
    F.skyStep(cam, air)
    if air.search and not air.placed then
        local p = air.search.pick or air.search.spare or air.search.first
        F.skyCommit(air, p)
    end
end

function F.skyCommit(air, p)
    air.x, air.y, air.z, air.h, air.maxW = p.x, p.y, p.z, p.h, p.maxW
    air.tx, air.ty, air.nx, air.ny = p.tx, p.ty, p.nx, p.ny
    air.radius = p.d
    air.slope = 0
    air.laid = false
    air.blocked = not p.ok
end

function F.skyStep(cam, air)
    local s = air.search
    local stop = Mod.cast + K.SKY3_SLICE
    s.frames = s.frames + 1
    while true do
        local spot = s.spots[s.i]
        if not spot or s.pick and s.pick.d >= s.good or s.cast > K.SKY3_RAYS then
            break
        end
        if Mod.cast >= stop then
            return
        end
        local before = Mod.cast
        local p = F.skySpot(cam, air, spot, s.d)
        s.cast = s.cast + Mod.cast - before
        s.tries = s.tries + 1
        local nd
        if p and p.ok then
            if not s.pick or p.d > s.pick.d then
                s.pick, p.spot = p, spot
            end
        elseif p then
            s.first = s.first or p
            nd = math.max(s.near, math.min(s.d * K.SKY3_STEP, p.wall and p.wall * K.SKY3_BACK_OFF or s.d))
            if s.tries >= K.SKY3_TRIES or nd >= s.d or s.pick and nd <= s.pick.d then
                nd = nil
            end
        end
        if nd then
            s.d = nd
        else
            s.spare = s.spare or s.first
            s.first = nil
            s.i, s.tries, s.d = s.i + 1, 0, s.d0
        end
    end
    local pick = s.pick or s.spare
    if s.frames > 1 and s.pick then
        local q = F.skySpot(cam, air, pick.spot, pick.d)
        if q and (q.ok or not visibleAt(pick.x, pick.y, pick.z, cam, 0)) then
            pick = q
        end
    end
    F.skyCommit(air, pick)
    air.placed = true
    air.search = nil
    if s.frames > 1 or s.again then
        air.arrived = Mod.clock
    end
end

function F.widthOf(w)
    local size = w:GetDesiredSize()
    if size and size.X and size.X >= 1 then
        return size.X
    end
end

function F.skyMeasure(air)
    if air.measured then
        return
    end
    local fs = fontSizeOf(air)
    local all = true
    for _, l in ipairs(air.letters) do
        local em = l.key and Mod.em[l.key]
        local w = not em and (l.key and air.probes and air.probes[l.key] or l.main)
        if w then
            local ok, px = pcall(F.widthOf, w)
            if ok and px then
                em = px / fs
                if l.key then
                    Mod.em[l.key] = em
                end
            end
        end
        if not em then
            all = false
            em = F.wide(l.ch) and 1 or l.ch:match("[iIl1!'.,:;|]") and 0.26 or (l.ch:match("[mwMW]") and 0.7 or 0.48)
        end
        l.px = fs * em
    end
    air.measured = all or Mod.clock - air.born > K.SKY3_MEASURE
    air.laid = false
    if air.measured and air.probes then
        for _, w in pairs(air.probes) do
            pcall(F.drop, air.box, w)
        end
        air.probes = nil
    end
end

function F.skyLayout(air)
    if air.laid then
        return
    end
    F.skyMeasure(air)
    local m = air.h / fontSizeOf(air)
    local gap = fontSizeOf(air) * SPACE_EM * m
    for _, wl in ipairs(air.wordsL) do
        wl.w = 0
        for _, l in ipairs(wl.list) do
            l.w = (l.px + fontSizeOf(air) * Mod.track) * m
            wl.w = wl.w + l.w
        end
    end
    local rows, row, rw = {}, {}, 0
    for _, wl in ipairs(air.wordsL) do
        if #row > 0 and rw + gap + wl.w > air.maxW then
            rows[#rows + 1] = { list = row, w = rw }
            row, rw = {}, 0
        end
        rw = rw + (#row > 0 and gap or 0) + wl.w
        row[#row + 1] = wl
    end
    rows[#rows + 1] = { list = row, w = rw }
    for r, rr in ipairs(rows) do
        local s = -rr.w * 0.5
        for _, wl in ipairs(rr.list) do
            wl.row, wl.s = r, s + wl.w * 0.5
            for _, l in ipairs(wl.list) do
                l.row, l.s = r, s + l.w * 0.5
                s = s + l.w
            end
            s = s + gap
        end
    end
    air.laid = air.measured
end

function F.skyPoint(air, s, row, lift)
    local a = s / air.radius
    local sa, ca = math.sin(a), math.cos(a)
    local R = air.radius
    local x = air.x + air.tx * R * sa + air.nx * R * (1 - ca)
    local y = air.y + air.ty * R * sa + air.ny * R * (1 - ca)
    local z = air.z + s * air.slope - (row - 1) * ROW_GAP * air.h + (lift or 0)
    return x, y, z, air.tx * ca + air.nx * sa, air.ty * ca + air.ny * sa, air.nx * ca - air.tx * sa, air.ny * ca - air.ty * sa
end

function F.skyMove(o, w, x, y, tol)
    if not o.x or math.abs(o.x - x) > tol or math.abs(o.y - y) > tol then
        o.x, o.y = x, y
        w:SetTranslation(vec2(x, y))
    end
end

function F.skyTurn(o, w, r)
    if not o.r or math.abs(o.r - r) > 0.06 then
        o.r = r
        w:SetRotation(r)
    end
end

function F.skyZoom(o, w, sx, sy)
    if not o.sx or math.abs(o.sx - sx) > 0.0015 * math.abs(sx) or math.abs(o.sy - sy) > 0.0015 * math.abs(sy) then
        o.sx, o.sy = sx, sy
        w:SetScale(vec2(sx, sy))
    end
end

function F.skyFade(o, w, a)
    if not o.a or o.a ~= a and (math.abs(o.a - a) >= 0.015 or a == 0 or a == 1) then
        o.a = a
        w:SetOpacity(a)
    end
end

function F.skyLetter(l, x, y, bx, by, r, sx, sy, tol)
    local o = l.o
    if math.abs(o.x - x) > tol or math.abs(o.y - y) > tol or math.abs(o.bx - bx) > tol or math.abs(o.by - by) > tol then
        o.x, o.y, o.bx, o.by = x, y, bx, by
        local at = vec2(x, y)
        l.main:SetTranslation(at)
        local n = #l.layers
        local flat = bx == 0 and by == 0
        for j, w in ipairs(l.layers) do
            w:SetTranslation(flat and at or vec2(x + bx * j / n, y + by * j / n))
        end
    end
    if math.abs(o.r - r) > 0.06 then
        o.r = r
        l.main:SetRotation(r)
        for _, w in ipairs(l.layers) do
            w:SetRotation(r)
        end
    end
    if math.abs(o.sx - sx) > 0.006 * sx or math.abs(o.sy - sy) > 0.006 * sy then
        o.sx, o.sy = sx, sy
        local v = vec2(sx, sy)
        l.main:SetScale(v)
        for _, w in ipairs(l.layers) do
            w:SetScale(v)
        end
    end
end

function F.skyAlpha(l, a, depth)
    local o = l.o
    if o.a ~= a and (math.abs(o.a - a) >= 0.02 or a == 0 or a == 1) then
        o.a = a
        l.main:SetOpacity(a)
    end
    if o.da ~= depth and (math.abs(o.da - depth) >= 0.02 or depth == 0 or depth == 1) then
        o.da = depth
        for _, w in ipairs(l.layers) do
            w:SetOpacity(depth)
        end
    end
end

function F.skyHide(wl)
    if wl.holder and wl.on then
        wl.on = false
        wl.holder:SetVisible(false)
    end
end

function F.skyPop(st, at, li)
    if not at then
        return 0
    end
    local k = clamp((Mod.clock - at - (li - 1) * K.SKY3_STAGGER) / K.SKY3_POP, 0, 1)
    return 1 - (1 - k) ^ 3
end

function F.skyFar(st, air, wl, at, fr)
    local ps, m = Mod.posScale, st.m
    local sx, sy, angle, ax, ay, cx, cy, u0, v0 = fr[1], fr[2], fr[3], fr[4], fr[5], fr[6], fr[7], fr[8], fr[9]
    local big = math.max(sx, sy)
    if big > K.SKY3_MAX_SCALE then
        sx, sy = sx * K.SKY3_MAX_SCALE / big, sy * K.SKY3_MAX_SCALE / big
    end
    local bx, by = fr.bx, fr.by
    local blen, bmax = math.sqrt(bx * bx + by * by), st.fs * sy * 0.45
    if blen > bmax then
        bx, by = bx * bmax / blen, by * bmax / blen
    end
    local lc = math.sqrt(cx * cx + cy * cy)
    local ex, ey = -cy / lc, cx / lc
    local lx, ly = (bx * ex + by * ey) / sx, (-bx * ey + by * ex) / sy
    local shear = (-ax * ey + ay * ex) * m / sy
    local o = wl.o
    F.skyMove(o, wl.holder, (u0 - 0.5) * st.vw * ps, (v0 - 0.5) * st.vh * ps, K.SKY3_TOL * 0.5)
    F.skyTurn(o, wl.holder, angle)
    F.skyZoom(o, wl.holder, sx, sy)
    local n = #wl.back
    local tol = K.SKY3_TOL / math.min(sx, sy)
    if not wl.lx or math.abs(wl.lx - lx) > tol or math.abs(wl.ly - ly) > tol then
        wl.lx, wl.ly = lx, ly
        for j, c in ipairs(wl.back) do
            c:SetTranslation(vec2(lx * j / n, ly * j / n))
        end
    end
    local depth, bend = fr.depth, fr.bend
    for li, l in ipairs(wl.list) do
        local e = F.skyPop(st, at, li)
        local pop, lift = 1, 0
        if at and e < 1 then
            pop = 1 + (1 - e) * st.popK
            lift = (1 - e) * st.riseK * air.h / m
        end
        if e > 0 or st.faint > 0 then
            local s = l.s - wl.s
            local far = depth / math.max(depth * 0.5, depth + s * fr.turn + s * s * bend)
            local x = s / m * far
            F.skyLetter(l, x, x * shear - lift, 0, 0, 0, pop * far, pop * far, tol * K.SKY3_SOFT)
        end
        local a = st.faint + (1 - st.faint) * e
        F.skyAlpha(l, a, a * e)
    end
end

function F.skyNear(st, air, wl, at, cam)
    local ps, m, vw, vh, fs = Mod.posScale, st.m, st.vw, st.vh, st.fs
    local o = wl.o
    F.skyMove(o, wl.holder, 0, 0, 0)
    F.skyTurn(o, wl.holder, 0)
    F.skyZoom(o, wl.holder, 1, 1)
    if wl.lx ~= 0 or wl.ly ~= 0 then
        wl.lx, wl.ly = 0, 0
        for _, c in ipairs(wl.back) do
            c:SetTranslation(vec2(0, 0))
        end
    end
    for li, l in ipairs(wl.list) do
        local e = F.skyPop(st, at, li)
        local alpha = 0
        if e > 0 or st.faint > 0 then
            local lift = at and (1 - e) * st.riseK * air.h or 0
            local lx, ly, lz, ltx, lty, lnx, lny = F.skyPoint(air, l.s, l.row, lift)
            local ex, ey, ez = lx - cam.x, ly - cam.y, lz - cam.z
            local dl = math.sqrt(ex * ex + ey * ey + ez * ez)
            if dl > K.SKY3_CLOSE and pointInFront(lx, ly, cam) then
                local u, v = projectPoint(lx, ly, lz)
                if u and u > -0.25 and u < 1.25 and v > -0.25 and v < 1.25 then
                    local pop = 1 + (at and (1 - e) * st.popK or 0)
                    local fx, fy, fa = wordFrame(F.skyFrame(lx, ly, lz, ltx, lty), cam, vw, vh, m)
                    local ub, vb = projectPoint(lx - lnx * st.back, ly - lny * st.back, lz - st.sink)
                    if fx and fx > 0.01 and ub then
                        fx, fy = fx * pop, fy * pop
                        local big = math.max(fx, fy)
                        if big > K.SKY3_MAX_SCALE then
                            fx, fy = fx * K.SKY3_MAX_SCALE / big, fy * K.SKY3_MAX_SCALE / big
                        end
                        local bx, by = (ub - u) * vw * ps, (vb - v) * vh * ps
                        local blen, bmax = math.sqrt(bx * bx + by * by), fs * fy * 0.45
                        if blen > bmax then
                            bx, by = bx * bmax / blen, by * bmax / blen
                        end
                        alpha = st.faint + (1 - st.faint) * e
                        F.skyLetter(l, (u - 0.5) * vw * ps, (v - 0.5) * vh * ps, bx, by, fa, fx, fy, K.SKY3_TOL)
                    end
                end
            end
        end
        F.skyAlpha(l, alpha, alpha * e)
    end
end

function F.skyFrame(x, y, z, tx, ty)
    local p = F.frameP
    if not p then
        p = { f = { virtual = true, tz = 0, ux = 0, uy = 0, uz = 1 } }
        F.frameP = p
    end
    p.x, p.y, p.z, p.f.tx, p.f.ty = x, y, z, tx, ty
    return p
end

function F.skyDraw(air, cam, vw, vh)
    F.skyLayout(air)
    local fs = fontSizeOf(air)
    local m = air.h / fs
    local lit = litWords(air)
    local karaoke = Mod.skyStyle == "karaoke"
    local st = F.skySt or {}
    F.skySt = st
    st.vw, st.vh, st.fs, st.m = vw, vh, fs, m
    st.faint = karaoke and K.SKY3_FAINT or 0
    st.riseK = karaoke and 0.15 or K.SKY3_KINETIC_LIFT
    st.popK = karaoke and 0.18 or K.SKY3_KINETIC_POP
    st.back, st.sink = air.h * K.SKY3_DEPTH, air.h * K.SKY3_SINK
    local dt = Mod.dt or 0.016
    local made = 0
    for wi, wl in ipairs(air.wordsL) do
        local cut = air.cut and wi > air.cut
        local want = not cut and (karaoke or wi <= lit + K.SKY3_LEAD)
        if want and not wl.holder and made < 1 then
            made = made + 1
            F.skyWord(air, wl)
        end
        if not cut and wl.holder and wi <= lit and not air.revealAt[wi] then
            air.revealAt[wi] = Mod.clock
        end
        local at = air.revealAt[wi]
        local show = false
        if want and wl.holder and (at or karaoke) then
            local x, y, z, tx, ty, nx, ny = F.skyPoint(air, wl.s, wl.row, 0)
            local dx, dy, dz = x - cam.x, y - cam.y, z - cam.z
            local dw = math.sqrt(dx * dx + dy * dy + dz * dz)
            local near = dw < K.SKY3_NEARBY or wl.w > dw * 0.5
            local fr = st.fr or {}
            st.fr = fr
            fr[1] = nil
            if not near then
                fr[1], fr[2], fr[3], fr[4], fr[5], fr[6], fr[7], fr[8], fr[9] = wordFrame(F.skyFrame(x, y, z, tx, ty), cam, vw, vh, m)
                local u, v = fr[8], fr[9]
                if fr[1] and (fr[1] <= 0.01 or u < -0.35 or u > 1.35 or v < -0.35 or v > 1.35) then
                    fr[1] = nil
                end
                if fr[1] then
                    local ub, vb = projectPoint(x - nx * st.back, y - ny * st.back, z - st.sink)
                    local flat = math.sqrt(math.max(0, 1 - cam.pitch * cam.pitch))
                    fr.depth = (dx * cam.fx + dy * cam.fy) * flat + dz * cam.pitch
                    fr.turn = (tx * cam.fx + ty * cam.fy) * flat
                    fr.bend = (nx * cam.fx + ny * cam.fy) * flat * 0.5 / air.radius
                    if ub and fr.depth > 0.5 then
                        fr.bx, fr.by = (ub - u) * vw * Mod.posScale, (vb - v) * vh * Mod.posScale
                    else
                        fr[1] = nil
                    end
                end
            end
            if Mod.occLeft > 0 and Mod.clock - (wl.occAt or -1) >= K.SKY3_OCC_EVERY then
                wl.occAt = Mod.clock
                local hid = false
                if fr[1] and dw > 2 then
                    Mod.occLeft = Mod.occLeft - 1
                    hid = not F.skyClear(cam, x, y, z)
                end
                wl.hiddenAt = hid and (wl.hiddenAt or Mod.clock) or nil
            end
            local hidden = wl.hiddenAt and Mod.clock - wl.hiddenAt >= K.SKY3_HIDE_AFTER
            wl.vis = clamp((wl.vis or 1) + (hidden and -4 or 6) * dt, 0, 1)
            show = wl.vis > 0.01 and (near or fr[1] ~= nil)
            if show then
                local haze = 1 - 0.55 * clamp((dw - K.SKY3_HAZE_FROM) / (K.SKY3_HAZE_TO - K.SKY3_HAZE_FROM), 0, 1)
                if not wl.on then
                    wl.on = true
                    wl.holder:SetVisible(true)
                end
                F.skyFade(wl.o, wl.holder, haze * wl.vis)
                if near then
                    F.skyNear(st, air, wl, at, cam)
                else
                    F.skyFar(st, air, wl, at, fr)
                end
            end
        end
        if not show then
            F.skyHide(wl)
        end
    end
end

function F.skyShow(air, cam, a)
    if air.arrived then
        a = a * math.min(1, (Mod.clock - air.arrived) / K.AIR_ARRIVE)
    end
    local on = a > 0.01 and air.placed == true
    if on ~= air.on then
        air.on = on
        air.box:SetVisible(on)
    end
    if not on then
        return
    end
    local vw, vh = hudSize(air.root)
    air.o = air.o or {}
    F.skyFade(air.o, air.box, a)
    F.skyDraw(air, cam, vw, vh)
end

function F.skySeen(air, cam)
    local x, y, z = air.x, air.y, air.z
    local wl = air.laid and air.wordsL[clamp(litWords(air) + 1, 1, #air.wordsL)]
    if wl then
        x, y, z = F.skyPoint(air, wl.s, wl.row, 0)
    elseif not inFront(air, cam) then
        return false
    end
    if not pointInFront(x, y, cam) then
        return false
    end
    local u, v = projectPoint(x, y, z)
    return u ~= nil and u > -0.08 and u < 1.08 and v > -0.12 and v < 1.12
end

function F.skyPassing(air, cam)
    local speed = Mod.speed or 0
    if Mod.inCar or speed < 0.7 then
        return false
    end
    local x, y = air.x, air.y
    local wl = air.laid and air.wordsL[clamp(litWords(air) + 1, 1, #air.wordsL)]
    if wl then
        x, y = F.skyPoint(air, wl.s, wl.row, 0)
    end
    local ahead = (x - cam.x) * (Mod.hx or 0) + (y - cam.y) * (Mod.hy or 0)
    return ahead < K.SKY3_PASS + speed * K.SKY3_PASS_SEC
end

function F.skyUpdate(t, cam)
    local air = t.air
    for _, old in ipairs(t.oldAirs or {}) do
        if old.box then
            old.dying = t.dying
            F.skyShow(old, cam, alphaOf(old))
        end
    end
    local lit = litWords(air)
    local remaining = not t.dying and lit < #air.words
    local age = Mod.clock - (air.arrived or air.born)
    if air.search then
        F.skyStep(cam, air)
    elseif remaining and (air.blocked and age > K.SKY3_RETRY * 2 ^ math.min(air.retry or 0, 4) or age > K.SKY3_REPLACE and (not F.skySeen(air, cam) or F.skyPassing(air, cam))) then
        local retry = air.blocked and (air.retry or 0) + 1 or 0
        air.retry = retry
        if lit >= 1 then
            t.oldAirs = t.oldAirs or {}
            if #t.oldAirs >= 4 then
                local first = table.remove(t.oldAirs, 1)
                if first.box and first.root then
                    pcall(function()
                        first.root:RemoveChild(first.box)
                    end)
                    first.box = nil
                end
            end
            air.cut = lit
            t.oldAirs[#t.oldAirs + 1] = air
            t.air = nil
            if startAir(t, air.from + lit, cam) and t.air then
                t.air.retry = retry
                t.air.arrived = Mod.clock
                if t.air.search then
                    t.air.search.again = true
                end
                return
            end
            table.remove(t.oldAirs)
            air.cut = nil
            t.air = air
        end
        placeAir(cam, air)
        if air.search then
            air.search.again = true
        else
            air.arrived = Mod.clock
        end
    end
    F.skyShow(air, cam, alphaOf(air))
end

function F.skyOnly(t)
    t.wordBoxes = {}
    for i = 1, #t.words do
        t.wordBoxes[i] = { letters = {} }
    end
    t.tagMode = true
    t.skyOnly = true
    t.color = pickColor()
    t.tagIds = { list = {} }
    t.box = true
    return true
end

local function updateAir(t, cam)
    local air = t.air
    if not air.box then
        return
    end
    air.dying = t.dying
    air.sung = t.sung >= 0 and math.max(0, t.sung - air.from + 1) or -1
    if air.world3d then
        return F.skyUpdate(t, cam)
    end
    local a = alphaOf(air)
    local remaining = not t.dying and litWords(air) < #air.words
    local front, dist = inFront(air, cam)
    if front and not air.sky and not air.fake and not visibleAt(air.x, air.y, air.z, cam, -0.15) then
        front = false
    end
    if air.fake then
        if remaining and not front then
            placeAir(cam, air)
            air.arrived = Mod.clock
            front, dist = inFront(air, cam)
        end
    elseif air.leaving then
        local k = (Mod.clock - air.leaving) / K.AIR_SWAP
        if k >= 1 then
            air.leaving = nil
            placeAir(cam, air)
            air.arrived = Mod.clock
            front, dist = inFront(air, cam)
        else
            a = a * (1 - k)
        end
    elseif remaining and (not front or dist < K.AIR_CLOSE) then
        if front then
            air.leaving = Mod.clock
        else
            placeAir(cam, air)
            air.arrived = Mod.clock
            front, dist = inFront(air, cam)
        end
    end
    if air.arrived then
        a = a * math.min(1, (Mod.clock - air.arrived) / K.AIR_ARRIVE)
    end
    if a <= 0.01 then
        air.box:SetVisible(false)
        return
    end
    local vw, vh = hudSize(air.root)
    if not air.sky then
        if not front then
            air.box:SetVisible(false)
            return
        end
        air.box:SetVisible(true)
        air.box:SetOpacity(a)
        air.box:SetTranslation(vec2(0, 0))
        air.box:SetRotation(0)
        air.box:SetScale(vec2(1, 1))
        drawSide(air, cam, vw, vh)
        return
    end
    local u, v, s
    if front then
        u, v = projectPoint(air.x, air.y, air.z)
        local _, v1 = projectPoint(air.x, air.y, air.z + 1)
        if u and v1 then
            local px = math.abs(v1 - v) * vh
            s = K.SKY_HEIGHT * Mod.size * px / fontSizeOf(air)
        end
    end
    if not s or s < 0.05 then
        air.box:SetVisible(false)
        return
    end
    local total = animateAir(air)
    s = math.min(s, 1, MAX_WIDTH * vw / math.max(total, 1), MAX_HEIGHT * vh / fontSizeOf(air))
    air.box:SetVisible(true)
    air.box:SetOpacity(a)
    air.box:SetTranslation(vec2((u - 0.5) * vw * Mod.posScale, (v - 0.5) * vh * Mod.posScale))
    air.box:SetRotation(0)
    air.box:SetScale(vec2(s, s))
end

local function updateInk(t, cam)
    if t.tagMode then
        updateTags(t, cam)
        if t.air then
            updateAir(t, cam)
        end
    elseif t.wordBoxes then
        updateWords(t, cam)
    else
        updateFloat(t, cam)
    end
end

function F.cloudTint()
    local h = F.skyHour() % 24
    local keys = K.CLOUD_KEYS
    for i = 2, #keys do
        local a, b = keys[i - 1], keys[i]
        if h <= b[1] then
            local k = (h - a[1]) / math.max(b[1] - a[1], 0.001)
            local out = {}
            for n = 2, 5 do
                out[n - 1] = a[n] + (b[n] - a[n]) * k
            end
            return out[1], out[2], out[3], out[4]
        end
    end
    return 1, 1, 1, 0.9
end

function F.cloudOp(o, w, a)
    if math.abs(o.op - a) > 0.01 or (a == 0) ~= (o.op == 0) then
        o.op = a
        w:SetOpacity(a)
    end
end

function F.cloudBuild(text, cam, root)
    local msg = { airLine = true, words = splitWords(text), letters = {}, wordsL = {}, born = Mod.clock, root = root }
    local box = inkCanvas.new()
    box:SetAnchor(inkEAnchor.Centered)
    box:SetAnchorPoint(vec2(0.5, 0.5))
    local size = fontSizeOf(msg)
    local r, g, b, a = F.cloudTint()
    msg.alpha = a
    local smoke = F.rgb(r, g, b)
    local shade = F.rgb(r * 0.8, g * 0.82, b * 0.9)
    for wi, word in ipairs(msg.words) do
        local list = {}
        for _, ch in ipairs(utf8chars(word)) do
            local l = {
                ch = ch,
                j = #msg.letters + 1,
                puffs = {},
                rot = (math.random() - 0.5) * 2 * K.CLOUD_TILT,
                dz = (math.random() - 0.5) * 2 * K.CLOUD_WAVE,
                op = -1,
            }
            msg.letters[#msg.letters + 1] = l
            list[#list + 1] = l
        end
        msg.wordsL[wi] = { list = list }
    end
    for _, l in ipairs(msg.letters) do
        for n = 1, K.CLOUD_PUFFS do
            local w = makeText(l.ch, size)
            w:SetTintColor(n % 2 == 0 and shade or smoke)
            w:Reparent(box, -1)
            local ang = math.random() * math.pi * 2
            local d = (0.35 + math.random() * 0.65) * K.CLOUD_JITTER * size
            l.puffs[n] = {
                w = w,
                ox = math.cos(ang) * d,
                oy = math.sin(ang) * d,
                sc = 1 + math.random() * K.CLOUD_PUFF_SCALE,
                drift = math.random() * math.pi * 2,
                op = -1,
            }
        end
        l.main = makeText(l.ch, size)
        l.main:SetTintColor(smoke)
        l.main:Reparent(box, -1)
    end
    box:Reparent(root, -1)
    msg.box = box
    F.skyMeasure(msg)
    F.cloudPlace(msg, cam)
    return msg
end

function F.cloudPlace(msg, cam)
    local D = K.CLOUD_D
    local h = D * math.tan(math.rad(K.CLOUD_ANGLE))
    local maxW = D * math.rad(K.CLOUD_ROW_DEG)
    local full = F.skyWidth(msg, h, math.huge)
    local rows = clamp(math.ceil(full / maxW), 1, K.CLOUD_ROWS)
    if full > maxW * rows then
        h = h * maxW * rows / full
        full = maxW * rows
    end
    msg.h = h
    msg.maxW = math.min(maxW, full / rows * 1.15 + h)
    msg.radius = D
    msg.slope = 0
    msg.tx, msg.ty, msg.nx, msg.ny = cam.rx, cam.ry, -cam.fx, -cam.fy
    msg.x, msg.y = cam.x + cam.fx * D, cam.y + cam.fy * D
    local look = math.deg(math.asin(clamp(cam.pitch or 0, -1, 1)))
    local base = clamp(look + K.CLOUD_ABOVE, K.CLOUD_LOW, K.CLOUD_HIGH)
    local drop = (rows - 1) * ROW_GAP * h
    local pick
    for _, extra in ipairs({ 0, 7, 14 }) do
        if not pick then
            msg.z = cam.z + D * math.tan(math.rad(base + extra)) + drop * 0.5
            local ok = true
            for _, sAt in ipairs({ -full * 0.5, 0, full * 0.5 }) do
                local x, y, z = F.skyPoint(msg, sAt, rows, -h * 0.5)
                if ok and not F.skyClear(cam, x, y, z, K.CLOUD_OCCLUDERS) then
                    ok = false
                end
            end
            if ok then
                pick = msg.z
            end
        end
    end
    msg.z = pick or msg.z
    msg.laid = false
end

function F.cloudDraw(msg, cam)
    local age = Mod.clock - msg.born
    local fadeAt = #msg.letters * K.CLOUD_STEP + K.CLOUD_HOLD
    if age > fadeAt + K.CLOUD_FADE then
        return false
    end
    local dt = Mod.dt or 0.016
    msg.x, msg.y = msg.x + msg.tx * K.CLOUD_WIND * dt, msg.y + msg.ty * K.CLOUD_WIND * dt
    F.skyLayout(msg)
    local vw, vh = hudSize(msg.root)
    local ps = Mod.posScale
    local fs = fontSizeOf(msg)
    local m = msg.h / fs
    local thin = clamp((age - fadeAt) / K.CLOUD_FADE, 0, 1)
    local occ = Mod.clock - (msg.occAt or -1) >= K.CLOUD_OCC_EVERY
    if occ then
        msg.occAt = Mod.clock
    end
    msg.box:SetVisible(true)
    msg.box:SetOpacity(1)
    msg.box:SetTranslation(vec2(0, 0))
    for _, wl in ipairs(msg.wordsL) do
        local x, y, z = F.skyPoint(msg, wl.s, wl.row, 0)
        if occ then
            local hid = pointInFront(x, y, cam) and not F.skyClear(cam, x, y, z, K.CLOUD_OCCLUDERS)
            wl.hiddenAt = hid and (wl.hiddenAt or Mod.clock) or nil
        end
        local hidden = wl.hiddenAt and Mod.clock - wl.hiddenAt >= K.SKY3_HIDE_AFTER
        wl.vis = clamp((wl.vis or 1) + (hidden and -3 or 3) * dt, 0, 1)
        for _, l in ipairs(wl.list) do
            local since = age - (l.j - 1) * K.CLOUD_STEP
            local ink = clamp(since / K.CLOUD_INK, 0, 1)
            local lx, ly, lz, ltx, lty = F.skyPoint(msg, l.s, l.row, l.dz * msg.h)
            local u, v, sx, sy, ang
            if ink > 0 and wl.vis > 0.01 and pointInFront(lx, ly, cam) then
                u, v = projectPoint(lx, ly, lz)
                if u and (u < -0.2 or u > 1.2 or v < -0.2 or v > 1.2) then
                    u = nil
                end
                if u then
                    sx, sy, ang = wordFrame({ x = lx, y = ly, z = lz, f = { virtual = true, tx = ltx, ty = lty, tz = 0, ux = 0, uy = 0, uz = 1 } }, cam, vw, vh, m)
                end
            end
            if sx and sx > 0.001 then
                local big = math.max(sx, sy)
                if big > K.SKY3_MAX_SCALE then
                    sx, sy = sx * K.SKY3_MAX_SCALE / big, sy * K.SKY3_MAX_SCALE / big
                end
                local a = msg.alpha * ink * wl.vis
                local px, py = (u - 0.5) * vw * ps, (v - 0.5) * vh * ps
                local rot = ang + l.rot
                local spread = 0.55 + 0.45 * ink + since * K.CLOUD_GROW + thin * K.CLOUD_BLOW
                l.main:SetTranslation(vec2(px, py))
                l.main:SetRotation(rot)
                l.main:SetScale(vec2(sx, sy))
                F.cloudOp(l, l.main, a * K.CLOUD_CORE * (1 - thin))
                local puffA = a * K.CLOUD_PUFF_ALPHA * (1 - thin * thin)
                for _, pf in ipairs(l.puffs) do
                    local wob = math.sin(Mod.clock * 0.4 + pf.drift) * 0.02 * fs * (1 + 3 * thin)
                    pf.w:SetTranslation(vec2(px + (pf.ox * spread + wob) * sy, py + (pf.oy * spread + wob * 0.5) * sy))
                    pf.w:SetRotation(rot)
                    local g = pf.sc * (1 + 0.3 * thin)
                    pf.w:SetScale(vec2(sx * g, sy * g))
                    F.cloudOp(pf, pf.w, puffA)
                end
            else
                F.cloudOp(l, l.main, 0)
                for _, pf in ipairs(l.puffs) do
                    F.cloudOp(pf, pf.w, 0)
                end
            end
        end
    end
    return true
end

local function dropSkyMsg()
    local m = Mod.skyMsg
    Mod.skyMsg = nil
    if m and m.box and m.root then
        pcall(function()
            m.root:RemoveChild(m.box)
        end)
    end
end

local function skyWrite(text)
    local cam = cameraBasis()
    local root = hudRoot()
    if not cam or not root then
        return
    end
    dropSkyMsg()
    Mod.skyMsg = F.cloudBuild(text, cam, root)
end

local function updateSkyMsg(cam)
    if not F.cloudDraw(Mod.skyMsg, cam) then
        dropSkyMsg()
    end
end

function F.flag(v)
    return v and "1" or "0"
end

function F.oneLine(v)
    return (tostring(v or ""):gsub("[\r\n]+", " "))
end

function F.readKeys(name)
    local f = io.open(name, "r")
    if not f then
        return nil
    end
    local keys, done = {}, false
    for row in f:lines() do
        if row == "end" then
            done = true
        else
            local k, v = row:match("^([%w_]+)=(.*)$")
            if k then
                keys[k] = v
            end
        end
    end
    f:close()
    return done and keys or nil
end

function F.number(v, lo, hi, old)
    local n = tonumber(v)
    if not n then
        return old
    end
    return clamp(n, lo, hi)
end

function F.customFont(spec)
    spec = (spec or ""):gsub("/", "\\")
    local path, style = spec:match("^%s*(.-)%s*|%s*(.-)%s*$")
    path = path or spec:match("^%s*(.-)%s*$")
    local f = nil
    if path:lower():match("%.inkfontfamily$") then
        f = { name = "Custom", path = path, style = (style and style ~= "") and style or "Regular" }
    end
    local old = FONTS[3]
    if (old and old.path .. old.style) ~= (f and f.path .. f.style) then
        FONTS[3] = f
        Mod.lastId = nil
    end
    if not f and Mod.font == 3 then
        Mod.font = 1
    end
end

function F.command(name)
    if name == "test_line" then
        spawn(F.tr("Monte le son encore une fois ce soir"), false)
    elseif name == "test_chorus" then
        spawn("Encore une fois", true)
    elseif name == "test_sky" then
        pcall(skyWrite, "Monte le son encore une fois, toute la ville nous entend ce soir")
    elseif name == "clear_tags" then
        clearTags()
    elseif name == "radio_restart" then
        Mod.radioSince = Mod.clock
        Mod.radioFresh = true
    end
end

function F.readControl()
    local c = F.readKeys(K.CONTROL)
    if not c then
        return
    end
    local id, name = (c.cmd or ""):match("^(%d+)%s+([%w_]+)$")
    if Mod.cmdSeen == nil then
        Mod.cmdSeen = id or ""
    elseif id and id ~= Mod.cmdSeen then
        Mod.cmdSeen = id
        pcall(F.command, name)
    end
    if c.rev == Mod.ctlRev then
        return
    end
    Mod.ctlRev = c.rev
    if c.enabled then
        Mod.enabled = c.enabled == "1"
    end
    if c.walls then
        Mod.walls = c.walls == "1"
    end
    if c.ground then
        Mod.ground = c.ground == "1"
    end
    if c.onads then
        Mod.onAds = c.onads == "1"
    end
    if c.lookup then
        Mod.lookUp = c.lookup == "1"
    end
    if c.tags and GLYPHS then
        Mod.tags = c.tags == "1"
    end
    if c.open == "air" or c.open == "fake" or c.open == "sky" then
        Mod.openMode = c.open
    end
    if c.show == "sky" or c.show == "walls" or c.show == "both" then
        Mod.show = c.show
        F.applyShow()
    end
    if c.style == "kinetic" or c.style == "karaoke" then
        Mod.skyStyle = c.style
    end
    if c.color == "white" then
        Mod.colorMode = 1
    elseif c.color == "album" then
        Mod.colorMode = 2
    elseif c.color == "sky" then
        Mod.colorMode = 3
    end
    F.customFont(c.fontpath)
    for i, f in ipairs(FONTS) do
        if c.font and c.font:lower() == f.name:lower() then
            F.redo("font", i)
        end
    end
    Mod.size = F.number(c.size, 0.4, 2.5, Mod.size)
    F.redo("track", F.number(c.track, 0, 0.4, Mod.track))
    Mod.wallShare = F.number(c.wallshare, 0, 100, Mod.wallShare)
    Mod.dist = F.number(c.dist, K.SKY3_D_MIN, K.SKY3_D_MAX, Mod.dist)
    Mod.glow = F.number(c.glow, 0, 0.35, Mod.glow)
    Mod.posScale = F.number(c.pos, 0.25, 2.5, Mod.posScale)
    if c.rotflip then
        Mod.rotFlip = c.rotflip == "1"
    end
    if c.flipy then
        Mod.flipY = c.flipy == "1"
    end
    if c.radio then
        Mod.radio = c.radio == "1"
    end
    if c.dev then
        Mod.dev = c.dev == "1"
    end
    if c.lang and F.LANG_NAMES[c.lang] then
        Mod.lang = c.lang
    end
    if c.applang and F.LANG_NAMES[c.applang] then
        Mod.appLang = c.applang
    end
end

function F.nameText(n)
    if n == nil then
        return "", ""
    end
    local raw = ""
    pcall(function()
        raw = Game.NameToString(n)
    end)
    if not raw or raw == "" then
        pcall(function()
            raw = n.value or tostring(n)
        end)
    end
    if not raw or raw == "" or raw == "None" then
        return "", ""
    end
    local text = ""
    pcall(function()
        text = GetLocalizedTextByKey(n)
    end)
    if not text or text == "" then
        pcall(function()
            text = GetLocalizedText(raw)
        end)
    end
    if not text or text == "" or text:match("^LocKey") then
        text = raw
    end
    return text, raw
end

function F.tryCall(obj, names)
    for _, name in ipairs(names) do
        local ok, v = pcall(function()
            return obj[name](obj)
        end)
        if ok and v ~= nil then
            return v, name
        end
    end
    return nil
end

function F.radioNow()
    local player = Game.GetPlayer()
    if not player then
        return nil
    end
    local veh = Game.GetMountedVehicle(player)
    if veh then
        local on = F.tryCall(veh, { "IsRadioReceiverActive" })
        if on then
            local st = F.tryCall(veh, { "GetRadioReceiverStationName" })
            local tr = F.tryCall(veh, { "GetRadioReceiverTrackName" })
            local station = F.nameText(st)
            local track, raw = F.nameText(tr)
            return "voiture", station, track, raw
        end
    end
    local radio = F.tryCall(player, { "GetPocketRadio" })
    if radio then
        local on = F.tryCall(radio, { "IsActive", "IsOn", "IsPlaying" })
        if on then
            local st = F.tryCall(radio, { "GetStationName", "GetCurrentStationName", "GetStation" })
            local tr, how = F.tryCall(radio, { "GetTrackName", "GetCurrentTrackName", "GetTrack" })
            local station = type(st) == "number" and ("station " .. st) or F.nameText(st)
            local track, raw = F.nameText(tr)
            return "radio de poche" .. (how and "" or " (morceau introuvable)"), station, track, raw
        end
    end
    return nil
end

function F.pollRadio()
    local ok, src, station, track, raw = pcall(F.radioNow)
    if not ok then
        Mod.radioInfo = "erreur : " .. tostring(src)
        src = nil
    end
    if not src or not track or track == "" then
        Mod.radioOn = false
        Mod.radioTrack = nil
        if ok then
            Mod.radioInfo = src and (src .. " allumée, morceau inconnu") or "aucune radio allumée"
        end
        return
    end
    if track ~= Mod.radioTrack then
        Mod.radioFresh = Mod.radioOn == true and Mod.radioTrack ~= nil
        Mod.radioTrack = track
        Mod.radioSince = Mod.clock
    end
    Mod.radioOn = true
    Mod.radioSrc, Mod.radioStation, Mod.radioRaw = src, station or "", raw or ""
    Mod.radioInfo = string.format("%s : %s | %s", src, Mod.radioStation, track)
end

function F.writeState()
    local fresh = 0
    for _, h in pairs(Mod.hits) do
        if Mod.clock - h.at <= SCAN_FRESH then
            fresh = fresh + 1
        end
    end
    local t = current()
    local rows = {
        "rev=" .. F.oneLine(Mod.ctlRev or ""),
        "version=" .. F.oneLine(Mod.version),
        "status=" .. F.oneLine(Mod.status),
        "renderer=" .. F.oneLine(Mod.renderer),
        "hud=" .. F.oneLine(Mod.hud),
        "walls_info=" .. F.oneLine(Mod.wallInfo),
        "surfaces=" .. fresh,
        "small_walls=" .. (Mod.smallWalls or 0),
        "aim=" .. F.oneLine(Mod.aimMat or "?"),
        "last_mat=" .. F.oneLine(Mod.lastMat or "?"),
        "speed=" .. string.format("%.0f", (Mod.speed or 0) * 3.6),
        "in_car=" .. F.flag(Mod.inCar),
        "tag_info=" .. F.oneLine(Mod.tagInfo),
        "tag_log=" .. F.oneLine(table.concat(Mod.tagLog or {}, " ; ")),
        "tags_live=" .. (Mod.tagLive or 0),
        "tags_erasing=" .. #Mod.erasing,
        "tags_wiped=" .. Mod.wiped,
        "tags_moved=" .. Mod.moved,
        "words_lost=" .. Mod.lost,
        "tags_queue=" .. #Mod.tagQueue,
        "line=" .. F.oneLine(t and t.text or ""),
        "glyphs=" .. F.flag(GLYPHS ~= nil),
        "missing=" .. F.missing(),
        "errors=" .. F.oneLine(F.errors()),
        "enabled=" .. F.flag(Mod.enabled),
        "walls=" .. F.flag(Mod.walls),
        "tags=" .. F.flag(Mod.tags),
        "open=" .. Mod.openMode,
        "show=" .. Mod.show,
        "style=" .. Mod.skyStyle,
        "lang=" .. Mod.lang,
        "color=" .. ({ "white", "album", "sky" })[Mod.colorMode],
        "font=" .. (FONTS[Mod.font] or FONTS[1]).name:lower(),
        "track=" .. string.format("%.2f", Mod.track),
        "wallshare=" .. string.format("%.0f", Mod.wallShare),
        "size=" .. string.format("%.2f", Mod.size),
        "dist=" .. string.format("%.1f", Mod.dist),
        "glow=" .. string.format("%.3f", Mod.glow),
        "pos=" .. string.format("%.2f", Mod.posScale),
        "rotflip=" .. F.flag(Mod.rotFlip),
        "flipy=" .. F.flag(Mod.flipY),
        "radio=" .. F.flag(Mod.radio),
        "ground=" .. F.flag(Mod.ground),
        "onads=" .. F.flag(Mod.onAds),
        "lookup=" .. F.flag(Mod.lookUp),
        "combat=" .. F.flag(Mod.combat),
        "radio_on=" .. F.flag(Mod.radio and Mod.dev and Mod.radioOn),
        "radio_src=" .. F.oneLine(Mod.radioSrc or ""),
        "radio_station=" .. F.oneLine(Mod.radioStation or ""),
        "radio_track=" .. F.oneLine(Mod.radioTrack or ""),
        "radio_raw=" .. F.oneLine(Mod.radioRaw or ""),
        "radio_elapsed=" .. string.format("%.2f", Mod.clock - (Mod.radioSince or Mod.clock)),
        "radio_fresh=" .. F.flag(Mod.radioFresh),
        "radio_info=" .. F.oneLine(Mod.radioInfo),
        "perf=" .. F.oneLine(Mod.perfText or ""),
        "perf_top=" .. string.format("mod %.0f ms, image %.0f ms, rayons %d", Mod.perfTop.ms, Mod.perfTop.frame, Mod.perfTop.rays),
        "perf_log=" .. F.oneLine(table.concat(Mod.perfLog or {}, " ; ")),
        "end",
    }
    local f = io.open(K.STATE, "w")
    if f then
        f:write(table.concat(rows, "\n") .. "\n")
        f:close()
    end
end

function F.tick(dt)
    Mod.ctlIn = (Mod.ctlIn or 0) - dt
    if Mod.ctlIn <= 0 then
        Mod.ctlIn = K.CONTROL_EVERY
        pcall(F.readControl)
        local ok, fight = pcall(function()
            return Game.GetPlayer():IsInCombat()
        end)
        Mod.combat = ok and fight == true
    end
    Mod.radioIn = (Mod.radioIn or 0) - dt
    if Mod.radioIn <= 0 then
        Mod.radioIn = K.RADIO_EVERY
        if Mod.radio and Mod.dev then
            F.pollRadio()
        else
            Mod.radioOn = false
            Mod.radioInfo = "désactivée"
        end
    end
    Mod.stateIn = (Mod.stateIn or 0) - dt
    if Mod.stateIn <= 0 then
        Mod.stateIn = K.STATE_EVERY
        pcall(F.writeState)
    end
end

registerForEvent("onInit", function()
    math.randomseed(os.time())
    pcall(function()
        local f = io.open(K.VERSION, "r")
        if f then
            Mod.version = (f:read("*l") or ""):gsub("%s+", "")
            f:close()
        end
    end)
    print("[FollowTheLyrics] mod chargé " .. Mod.version)
end)

registerForEvent("onShutdown", function()
    for _, t in ipairs(Mod.texts) do
        dropInk(t)
    end
    clearTags()
    dropSkyMsg()
    if Mod.preload then
        despawnHolder(Mod.preload.holder)
    end
end)

registerForEvent("onOverlayOpen", function()
    Mod.overlay = true
end)

registerForEvent("onOverlayClose", function()
    Mod.overlay = false
end)

function F.mounted()
    return Game.GetMountedVehicle(Game.GetPlayer())
end

function F.systems()
    Mod.camSys = Game.GetCameraSystem()
    Mod.raySys = Game.GetSpatialQueriesSystem()
end

function F.perf(dt, sec)
    local p, top = Mod.perfNow, Mod.perfTop
    local ms = sec * 1000
    p.n = (p.n or 0) + 1
    p.t = (p.t or 0) + dt
    p.ms = (p.ms or 0) + ms
    p.max = math.max(p.max or 0, ms)
    p.rays = math.max(p.rays or 0, Mod.cast)
    local usual = p.usual or dt
    if dt > usual * K.PERF_SLOW and dt > 0.014 then
        p.slow = (p.slow or 0) + 1
        if ms > dt * 500 then
            p.ours = (p.ours or 0) + 1
        end
    end
    p.frame = math.max(p.frame or 0, dt * 1000)
    p.usual = usual + (math.min(dt, usual * 2) - usual) * 0.02
    top.ms, top.frame, top.rays = math.max(top.ms, ms), math.max(top.frame, Mod.clock > 10 and dt * 1000 or 0), math.max(top.rays, Mod.cast)
    if p.t >= K.PERF_EVERY then
        Mod.perfText = string.format(
            "%.0f fps, mod %.2f ms moy, %.0f ms max, image la plus longue %.0f ms, saccades %d dont mod %d, rayons max %d",
            p.n / p.t, p.ms / p.n, p.max, p.frame, p.slow or 0, p.ours or 0, p.rays
        )
        Mod.perfNow = { usual = p.usual }
        if #Mod.texts > 0 then
            Mod.perfLog = Mod.perfLog or {}
            table.insert(Mod.perfLog, Mod.perfText)
            while #Mod.perfLog > 12 do
                table.remove(Mod.perfLog, 1)
            end
        end
    end
end

function F.update(dt)
    Mod.clock = Mod.clock + dt
    Mod.dt = dt
    Mod.rays = K.PLAN_RAYS
    Mod.cast = 0
    Mod.occLeft = K.SKY3_OCC_WORDS
    Mod.camSys, Mod.raySys = nil, nil
    pcall(F.systems)
    F.tick(dt)
    local okCar, car = pcall(F.mounted)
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
            F.logError("lecture", err)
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
    if #Mod.tagQueue > 0 then
        local ok, err = pcall(spawnQueued)
        if not ok then
            Mod.tagInfo = "erreur de pose : " .. tostring(err)
            F.logError("pose", err)
            Mod.tagQueue = {}
        end
    end
    if #Mod.oldLines > 0 then
        trimOldLines()
    end
    if #Mod.erasing > 0 then
        pcall(F.eraseStep)
    end
    if not Mod.enabled then
        return
    end
    local cam = cameraBasis()
    if not cam then
        return
    end
    if Mod.walls and Mod.alive then
        pcall(F.scan, cam)
    end
    if Mod.skyMsg then
        local ok = pcall(updateSkyMsg, cam)
        if not ok then
            dropSkyMsg()
        end
    end
    if Mod.tags and Mod.walls and Mod.alive and Mod.clock >= (Mod.preloadAt or 0) then
        Mod.preloadAt = Mod.clock + K.PRELOAD_EVERY
        pcall(preloadGlyphs, cam)
    end
    if Mod.overlay and Mod.clock >= (Mod.aimAt or 0) then
        Mod.aimAt = Mod.clock + 0.3
        pcall(function()
            local h = math.sqrt(math.max(0, 1 - cam.pitch * cam.pitch))
            local r = raycast(cam.x, cam.y, cam.z, cam.x + cam.fx * h * 60, cam.y + cam.fy * h * 60, cam.z + cam.pitch * 60)
            Mod.aimMat = r and (r.mat or "inconnue") or "rien"
        end)
    end
    for _, t in ipairs(Mod.texts) do
        if t.ink and t.box then
            local ok, err = pcall(updateInk, t, cam)
            if not ok then
                Mod.status = "erreur d'affichage : " .. tostring(err)
                F.logError("affichage", err)
                dropInk(t)
                t.ink = false
                t.wordMode = false
            end
        end
    end
end

registerForEvent("onUpdate", function(dt)
    local start = os.clock()
    F.update(dt)
    F.perf(dt, os.clock() - start)
end)

registerForEvent("onDraw", function()
    if Mod.overlay then
        if ImGui.Begin("FollowTheLyrics") then
            ImGui.Text(F.tr(Mod.status))
            local langLabel = F.tr("Langue") .. (F.lang() == "en" and "" or " (Language)")
            if ImGui.BeginCombo(langLabel, F.LANG_NAMES[Mod.lang] or "Auto") then
                for _, k in ipairs(F.LANGS) do
                    if ImGui.Selectable(F.LANG_NAMES[k], Mod.lang == k) then
                        Mod.lang = k
                    end
                end
                ImGui.EndCombo()
            end
            if Mod.dev then
            ImGui.Text("Rendu : " .. Mod.renderer)
            ImGui.Text("Vitesse du mod : " .. (Mod.perfText or "mesure en cours"))
            ImGui.Text("HUD : " .. Mod.hud)
            local fresh = 0
            for _, h in pairs(Mod.hits) do
                if Mod.clock - h.at <= SCAN_FRESH then
                    fresh = fresh + 1
                end
            end
            ImGui.Text("Murs : " .. Mod.wallInfo .. " (" .. fresh .. " surfaces autour, " .. (Mod.smallWalls or 0) .. " petits murs ignorés)")
            ImGui.Text(string.format(
                "Surface visée : %s | dernier tag sur : %s | surfaces lumineuses évitées : %d",
                tostring(Mod.aimMat or "?"),
                tostring(Mod.lastMat or "?"),
                Mod.badSeen or 0
            ))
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
            end
            Mod.enabled = ImGui.Checkbox(F.tr("Paroles dans le jeu"), Mod.enabled)
            local showNames = { sky = F.tr("Lettres 3D"), walls = F.tr("Murs"), both = F.tr("Les deux") }
            if ImGui.BeginCombo(F.tr("Afficher"), showNames[Mod.show] or showNames.both) then
                for _, k in ipairs({ "sky", "walls", "both" }) do
                    if ImGui.Selectable(showNames[k], Mod.show == k) then
                        Mod.show = k
                        F.applyShow()
                    end
                end
                ImGui.EndCombo()
            end
            if ImGui.BeginCombo(F.tr("Style des lettres 3D"), F.tr(Mod.skyStyle == "karaoke" and "Karaoké" or "Cinétique")) then
                if ImGui.Selectable(F.tr("Cinétique"), Mod.skyStyle == "kinetic") then
                    Mod.skyStyle = "kinetic"
                end
                if ImGui.Selectable(F.tr("Karaoké"), Mod.skyStyle == "karaoke") then
                    Mod.skyStyle = "karaoke"
                end
                ImGui.EndCombo()
            end
            if Mod.dev then
                Mod.radio = ImGui.Checkbox("Paroles de la radio du jeu", Mod.radio)
                ImGui.Text("Radio : " .. tostring(Mod.radioInfo))
            end
            Mod.size = ImGui.SliderFloat(F.tr("Taille"), Mod.size, 0.4, 2.5)
            Mod.dist = ImGui.SliderFloat(F.tr("Distance du texte 3D (m)"), Mod.dist, K.SKY3_D_MIN, K.SKY3_D_MAX)
            Mod.glow = ImGui.SliderFloat(F.tr("Glow"), Mod.glow, 0, 0.35)
            F.redo("track", ImGui.SliderFloat(F.tr("Espacement des lettres"), Mod.track, 0, 0.4))
            Mod.wallShare = ImGui.SliderFloat(F.tr("Part sur les murs"), Mod.wallShare, 0, 100, "%.0f %%")
            Mod.ground = ImGui.Checkbox(F.tr("Paroles au sol"), Mod.ground)
            Mod.onAds = ImGui.Checkbox(F.tr("Sur les pubs et graffitis"), Mod.onAds)
            Mod.lookUp = ImGui.Checkbox(F.tr("Suivre le regard vers le ciel"), Mod.lookUp)
            if Mod.dev then
                Mod.posScale = ImGui.SliderFloat("Correction position", Mod.posScale, 0.25, 2.5)
            end
            if ImGui.BeginCombo(F.tr("Police"), FONTS[Mod.font].name) then
                for i, f in ipairs(FONTS) do
                    if ImGui.Selectable(f.name, i == Mod.font) then
                        F.redo("font", i)
                    end
                end
                ImGui.EndCombo()
            end
            if Mod.dev then
                Mod.rotFlip = ImGui.Checkbox("Inverser l'inclinaison sur les murs", Mod.rotFlip)
                Mod.flipY = ImGui.Checkbox("Inverser la hauteur", Mod.flipY)
            end
            if ImGui.Button(Mod.dev and "Tester une ligne" or F.tr("Vérifier que ça marche")) then
                spawn(F.tr("Monte le son encore une fois ce soir"), false)
            end
            if Mod.dev then
                ImGui.SameLine()
                if ImGui.Button("Tester un refrain") then
                    spawn("Encore une fois", true)
                end
                if ImGui.Button("Tester un message dans le ciel") then
                    pcall(skyWrite, "Monte le son encore une fois, toute la ville nous entend ce soir")
                end
            end
            ImGui.Separator()
            if GLYPHS then
                if GLYPHS.colors and ImGui.BeginCombo(F.tr("Couleur des lettres"), F.tr(COLOR_MODES[Mod.colorMode])) then
                    for i, name in ipairs(COLOR_MODES) do
                        if ImGui.Selectable(F.tr(name), i == Mod.colorMode) then
                            Mod.colorMode = i
                        end
                    end
                    ImGui.EndCombo()
                end
            end
            if Mod.dev then
                ImGui.Text(string.format("Tags : %s | %d lettres posées, %d en attente", Mod.tagInfo, Mod.tagLive, #Mod.tagQueue))
                if ImGui.Button("Effacer les tags") then
                    clearTags()
                end
            end
        end
        ImGui.End()
    end
end)

return Mod
