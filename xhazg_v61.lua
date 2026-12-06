-- xhazg v61 — project by @xhazg  (один файл, ошибки запуска показываются на экране)
local function bootError(title, msg)
    msg = tostring(msg)
    warn("[XHAZG BOOT] " .. title .. ": " .. msg)
    pcall(function()
        local g = Instance.new("ScreenGui")
        g.Name = "XhazgBoot"
        g.IgnoreGuiInset = true
        g.DisplayOrder = 1000000
        g.ResetOnSpawn = false
        local okp = pcall(function() g.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
        if not okp or not g.Parent then
            g.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
        end
        local f = Instance.new("Frame")
        f.Size = UDim2.new(0.94, 0, 0, 240)
        f.Position = UDim2.new(0.03, 0, 0, 40)
        f.BackgroundColor3 = Color3.fromRGB(22, 8, 8)
        f.BorderSizePixel = 0
        f.Parent = g
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 10)
        c.Parent = f
        local t = Instance.new("TextLabel")
        t.Size = UDim2.new(1, -16, 0, 22)
        t.Position = UDim2.fromOffset(8, 6)
        t.BackgroundTransparency = 1
        t.Text = "xhazg: " .. title
        t.TextColor3 = Color3.fromRGB(255, 110, 110)
        t.Font = Enum.Font.GothamBold
        t.TextSize = 15
        t.TextXAlignment = Enum.TextXAlignment.Left
        t.Parent = f
        local m = Instance.new("TextLabel")
        m.Size = UDim2.new(1, -16, 1, -84)
        m.Position = UDim2.fromOffset(8, 30)
        m.BackgroundTransparency = 1
        m.Text = msg:sub(1, 700)
        m.TextColor3 = Color3.fromRGB(235, 235, 235)
        m.Font = Enum.Font.Code
        m.TextSize = 12
        m.TextWrapped = true
        m.TextXAlignment = Enum.TextXAlignment.Left
        m.TextYAlignment = Enum.TextYAlignment.Top
        m.Parent = f
        local function btn(txt, x, cb)
            local b = Instance.new("TextButton")
            b.Size = UDim2.fromOffset(110, 34)
            b.Position = UDim2.new(0, x, 1, -42)
            b.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
            b.TextColor3 = Color3.fromRGB(255, 255, 255)
            b.Font = Enum.Font.GothamBold
            b.TextSize = 13
            b.Text = txt
            b.BorderSizePixel = 0
            b.Parent = f
            local bc = Instance.new("UICorner")
            bc.CornerRadius = UDim.new(0, 8)
            bc.Parent = b
            b.Activated:Connect(cb)
        end
        btn("COPY", 8, function()
            local clip = setclipboard or toclipboard
            if clip then pcall(clip, title .. ": " .. msg) end
        end)
        btn("CLOSE", 126, function() g:Destroy() end)
    end)
end

if not loadstring then
    bootError("нет loadstring", "этот executor не поддерживает loadstring")
    return
end

local SRC = [==[
-- xhazg v61 — project by @xhazg
local VERSION, AUTHOR = "v61", "@xhazg"
local genv = (getgenv and getgenv()) or _G
if genv.XhazgUnload then pcall(genv.XhazgUnload) end
genv.XhazgStore = genv.XhazgStore or {}
if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local VU = game:GetService("VirtualUser")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local TeleportService = game:GetService("TeleportService")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")
local SoundService = game:GetService("SoundService")
local lp = Players.LocalPlayer
while not lp do task.wait(0.1); lp = Players.LocalPlayer end
local START = os.clock()

local DEAD = false
local conns = {}
local function track(c)
    if DEAD then pcall(function() c:Disconnect() end) return c end
    conns[#conns + 1] = c
    return c
end

print("[XHAZG] " .. VERSION .. " loading")

-- ===== общий namespace (лимит 200 локалок на функцию в Luau) =====
local X = {cleanups = {}, pingMs = 0, fps = 60, target = nil, targetClock = 0, kills = 0, streak = 0, lastKill = 0, loud = 0}
local ERR = {log = {}, seen = {}, count = 0}
local notify
local function onUnload(fn) X.cleanups[#X.cleanups + 1] = fn end

local function logErr(tag, e)
    ERR.count = ERR.count + 1
    local msg = tostring(e)
    local key = tag .. "|" .. msg
    ERR.seen[key] = (ERR.seen[key] or 0) + 1
    if ERR.seen[key] == 1 then
        ERR.log[#ERR.log + 1] = string.format("[%s] %s: %s", os.date("%H:%M:%S"), tag, (msg:gsub("\n", " ")):sub(1, 150))
        if #ERR.log > 40 then table.remove(ERR.log, 1) end
        warn("[XHAZG][ERR] " .. tag .. ": " .. msg)
        if notify then notify("Ошибка: " .. tag, 3) end
    end
end

local function loop(name, interval, fn)
    task.spawn(function()
        while not DEAD do
            local ok, e = pcall(fn)
            if not ok then logErr(name, e); task.wait(1) end
            task.wait(interval)
        end
    end)
end

local function bind(signal, name, fn)
    return track(signal:Connect(function(...)
        local ok, e = pcall(fn, ...)
        if not ok then logErr(name, e) end
    end))
end

local EXE = {
    fps = setfpscap or set_fps_cap or (syn and syn.set_fps_cap),
    clip = setclipboard or toclipboard or (syn and syn.write_clipboard),
    name = "unknown",
    fs = (writefile and readfile and isfile) and true or false,
    dir = "xhazg",
}
pcall(function() if identifyexecutor then EXE.name = tostring((identifyexecutor())) end end)
pcall(function() if EXE.fs and makefolder and isfolder and not isfolder(EXE.dir) then makefolder(EXE.dir) end end)

local function mk(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function corner(o, r) return mk("UICorner", {CornerRadius = r}, o) end

-- ===== PALETTE =====
local C = {
    bg = Color3.fromRGB(10, 10, 10), panel = Color3.fromRGB(22, 22, 22),
    row = Color3.fromRGB(28, 28, 28), btn = Color3.fromRGB(42, 42, 42),
    off = Color3.fromRGB(60, 60, 60), on = Color3.fromRGB(240, 240, 240),
    text = Color3.fromRGB(235, 235, 235), sub = Color3.fromRGB(150, 150, 150),
    black = Color3.fromRGB(0, 0, 0), white = Color3.fromRGB(255, 255, 255),
}
X.THEME_NAMES = {"Белая", "Красная", "Розовая", "Фиолетовая", "Голубая", "Зелёная"}
X.THEME_COLORS = {
    Color3.fromRGB(240, 240, 240), Color3.fromRGB(255, 95, 95), Color3.fromRGB(255, 130, 195),
    Color3.fromRGB(175, 120, 255), Color3.fromRGB(100, 205, 255), Color3.fromRGB(110, 230, 140),
}
local themed = {}
local function themeReg(obj, prop)
    themed[#themed + 1] = {obj, prop}
    obj[prop] = C.on
end

-- ===== STATE =====
local S = {
    killaura = false, ka2 = false, ka3 = false, aim = true, silentAim = false, teamCheck = false, friendsSafe = true,
    hitbox = true, hitboxSize = 2, crits = false, noDelay = false, reach = 9.6, mode = 1,
    kaPrio = 0, atkMethod = 0, maxCps = 10, targetHud = true, targetMark = true,
    totem = false, totemMode = 1, totemReturn = true, apple = false, autoHeal = false, autoArmor = false,
    totemThreshold = 2, appleThreshold = 12,
    -- auto crystal
    crystal = false, crRange = 9, crSafe = 5, crMinHp = 10, crDelay = 500, crBtn = 0, crBlock = 3,
    -- визуал игроков (модельки)
    aura = false, auraStyle = 1, auraSize = 100, auraSpeed = 100, auraDensity = 100,
    autoQuality = true,
    -- анимации: крылья, бег
    wings = true, wingsWho = 2, wingsStyle = 0, wingsSize = 100, wingsFeathers = 6, wingsFlap = 100, wingsAmp = 100,
    wingsSpread = 100, wingsShim = 2, wingsTrans = 15, wingsNeon = true, wingsGlow = true, wingsOffY = 0, wingsOffZ = 0,
    wingsRunBoost = 100,
    runAnim = false, runMode = 0, runLean = 100, runBounce = 100, runSwing = 100, runSpeed = 100, runInvert = false, runWho = 0,
    runDust = false, runDustAmt = 100, runDustColor = 0,
    animSpeedOn = false, animSpeed = 130, animWho = 0,
    -- визуал игроков
    halo = true, headStyle = 1, footRing = true, orbit = false, spawnAnim = true, selfFx = false, accent = 0,
    nametag = true, esp = false, chams = false, tracers = false, visRange = 150,
    hitMarker = true, killFx = true, crosshair = false, radar = false, radarRange = 120,
    colorSrc = 0, cAh = 280, cAs = 70, cAv = 100, cBh = 200,
    haloSize = 100, haloThick = 10, haloLift = 0, haloTilt = 10, haloSpin = 100, haloShim = 2,
    hatSize = 100, hatLift = 0, hatTilt = 0, hatTrans = 10, hatShim = 0,
    ringSize = 100, ringShim = 2,
    -- эффекты ударов (вкладка Sword)
    hitFx = 7, fxAngle = 50, fxSide = 1, fxScale = 100, fxSpeed = 100, fxCount = 100, fxLen = 100, fxThick = 100,
    fxShim = 0, fxFlash = true, fxShock = true, fxSparks = true, fxOnlyTarget = false,
    dmgNumbers = true, dmgSize = 22, hitSound = false, hitSoundId = 0, hitSoundVol = 60, hitSoundCustom = "",
    -- мир
    snow = false, rain = false, stars = false, petals = false, fireflies = false, meteors = false,
    atmoRate = 100, atmoWind = 0, lowHpFx = true,
    watermark = true, trail = false, jumpCircle = true, fovOn = false, fov = 90, zoom = false,
    noFog = false, timeOn = false, clockTime = 14, fullbright = false,
    -- музыка
    musicVol = 50, musicLoop = false, musicShuffle = false, musicAuto = true, musicPulse = true,
    miniPlayer = true, musicCat = 0,
    speedOn = false, walkSpeed = 16, autoJump = false, bunnyHop = false, infJump = false,
    jumpMethod = 0, jumpPower = 50, bhopBoost = 24, airStrafe = true,
    fly = false, flySpeed = 50, noClip = false, antiVoid = false, antiKb = false, antiAfk = true,
    infItems = false,
    fpsCap = 5, fpsBoost = false, pingGuard = true, pingLimit = 400, pingIdx = 2,
    notify = true, perfHud = false, autoSave = true, theme = 0, uiScale = 70, profile = 0,
    btnPearl = false, btnApple = false, btnSword = false, btnWeb = false, btnTotem = false,
    btnObs = false, btnCry = false,
    btnKA = false, btnKA2 = false, btnKA3 = false, btnJump = false, btnEsp = false, btnFly = false, btnCrystal = false,
}
local DEFAULTS = {}
for k, v in pairs(S) do DEFAULTS[k] = v end

local binds = {panel = "RightShift", killaura = "K", ka2 = "L", ka3 = "J", totem = "T", apple = "Y",
    crystal = "C", music = "M", halo = "H", fly = "F"}
X.DEFAULT_BINDS = {}
for k, v in pairs(binds) do X.DEFAULT_BINDS[k] = v end
X.BIND_ORDER = {"panel", "killaura", "ka2", "ka3", "totem", "apple", "crystal", "music", "halo", "fly"}
X.BIND_NAMES = {panel = "Открыть/закрыть панель", killaura = "Killaura v1", ka2 = "Killaura v2",
    ka3 = "Killaura v3 (classic)", totem = "Auto Totem", apple = "Auto Apple", crystal = "Auto Crystal",
    music = "Музыка: плей/пауза", halo = "Halo / шляпа", fly = "Fly"}

X.modes = {
    [0] = {speed = 0.67, hits = 1, reach = 9.6},
    [1] = {speed = 1.6,  hits = 1, reach = 12},
    [2] = {speed = 2.5,  hits = 3, reach = 16},
}
X.ACCENT_NAMES = {"Белый", "Красный", "Розовый", "Фиолетовый", "Голубой", "Радуга"}
X.ACCENT_COLORS = {
    Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 120, 190),
    Color3.fromRGB(170, 110, 255), Color3.fromRGB(90, 200, 255),
}

-- ===== цвета мира: пресет или свой HSV + переливания =====
local function hsvC(h, s, v)
    return Color3.fromHSV((h % 360) / 360, math.clamp(s / 100, 0, 1), math.clamp(v / 100, 0, 1))
end
local function accent()
    if S.colorSrc == 1 then return hsvC(S.cAh, S.cAs, S.cAv) end
    if S.accent == 5 then return Color3.fromHSV((os.clock() * 0.25) % 1, 0.75, 1) end
    return X.ACCENT_COLORS[S.accent + 1] or C.white
end
local function colB()
    if S.colorSrc == 1 then return hsvC(S.cBh, 75, 100) end
    return accent():Lerp(C.white, 0.65)
end
X.colA, X.colB = accent, colB
X.SHIM_NAMES = {"Нет", "Радуга", "Градиент A-B", "Пульс A-B", "Огонь", "Океан"}
local function shimmerColor(mode, u, t, a, b)
    if mode == 1 then
        return Color3.fromHSV((u + t * 0.25) % 1, 0.75, 1)
    elseif mode == 2 then
        local w = (math.sin((u + t * 0.35) * math.pi * 2) + 1) / 2
        return a:Lerp(b, w)
    elseif mode == 3 then
        local w = (math.sin(t * 3) + 1) / 2
        return a:Lerp(b, w)
    elseif mode == 4 then
        local w = (math.sin((u * 2 - t * 1.4) * math.pi) + 1) / 2
        return Color3.fromRGB(255, 70, 20):Lerp(Color3.fromRGB(255, 215, 70), w)
    elseif mode == 5 then
        local w = (math.sin((u * 2 + t * 1.2) * math.pi) + 1) / 2
        return Color3.fromRGB(40, 120, 255):Lerp(Color3.fromRGB(120, 255, 230), w)
    end
    return a
end
local function shimmerSeq(mode, t, a, b)
    local pts = {}
    local n = 8
    for k = 0, n do
        pts[#pts + 1] = ColorSequenceKeypoint.new(k / n, shimmerColor(mode, k / n, t, a, b))
    end
    return ColorSequence.new(pts)
end

X.FPS_NAMES = {"30", "60", "90", "120", "240", "Unlock"}
X.FPS_VALUES = {30, 60, 90, 120, 240, 999}
X.PING_VALUES = {200, 300, 400, 600, 1000}
X.PING_NAMES = {"200 ms", "300 ms", "400 ms", "600 ms", "1000 ms"}
X.pingBad = function() return S.pingGuard and X.pingMs > S.pingLimit end

loop("ping", 0.25, function()
    local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
    if ok then X.pingMs = tonumber(v) or 0 end
end)
bind(RunService.RenderStepped, "fps", function(dt)
    X.fps = X.fps + (1 / math.max(dt, 1e-4) - X.fps) * 0.1
end)

-- ===== GUI base =====
-- sg: основной интерфейс (с UIScale). sg2: оверлей без масштаба (центр экрана, виньетка, прицел)
local sg, sg2, scale
do
    local parent
    pcall(function() parent = (gethui and gethui()) or game:GetService("CoreGui") end)
    if not parent then parent = lp:WaitForChild("PlayerGui") end
    local function cleanOld(container)
        pcall(function()
            for _, g in ipairs(container:GetChildren()) do
                if g:IsA("ScreenGui") and (g.Name == "XhazgVertex" or g.Name == "XhazgPanel" or g.Name == "XhazgOverlay") then
                    g:Destroy()
                end
            end
        end)
    end
    cleanOld(parent)
    cleanOld(game:GetService("CoreGui"))
    pcall(function() cleanOld(lp:WaitForChild("PlayerGui")) end)
    pcall(function()
        for _, n in ipairs({"XhazgHalos", "XhazgVis", "XhazgAtmo", "XhazgAtmoFire"}) do
            local old = workspace:FindFirstChild(n)
            if old then old:Destroy() end
        end
    end)
    sg = mk("ScreenGui", {Name = "XhazgPanel", IgnoreGuiInset = true, DisplayOrder = 999,
        ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
    local okParent = pcall(function() sg.Parent = parent end)
    if not okParent or not sg.Parent then sg.Parent = lp:WaitForChild("PlayerGui") end
    scale = mk("UIScale", {Scale = S.uiScale / 100}, sg)
    sg2 = mk("ScreenGui", {Name = "XhazgOverlay", IgnoreGuiInset = true, DisplayOrder = 998,
        ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
    local ok2 = pcall(function() sg2.Parent = sg.Parent end)
    if not ok2 or not sg2.Parent then sg2.Parent = lp:WaitForChild("PlayerGui") end
end

local function onClick(gui, cb)
    local fired = false
    local function fire()
        if DEAD or fired then return end
        fired = true
        task.delay(0.15, function() fired = false end)
        local ok, e = pcall(cb)
        if not ok then logErr("ui", e) end
    end
    pcall(function() track(gui.Activated:Connect(fire)) end)
    pcall(function() track(gui.MouseButton1Click:Connect(fire)) end)
end

local function makeDrag(handle, target, onTap)
    local dragging, dragInput, dragStart, startPos, moved = false, nil, nil, nil, false
    track(handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging, moved = true, false
            dragStart, startPos = input.Position, target.Position
            local c
            c = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    c:Disconnect()
                    dragging = false
                    if not moved and onTap and not DEAD then
                        local ok, e = pcall(onTap)
                        if not ok then logErr("tap", e) end
                    end
                end
            end)
        end
    end))
    track(handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end))
    track(UIS.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local d = (input.Position - dragStart) / scale.Scale
            if not moved and (math.abs(d.X) > 6 or math.abs(d.Y) > 6) then moved = true end
            if moved then
                target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                    startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end
    end))
end

-- ===== уведомления =====
do
    local holder = mk("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 50),
        Size = UDim2.fromOffset(250, 260), BackgroundTransparency = 1, ZIndex = 120}, sg)
    mk("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
        HorizontalAlignment = Enum.HorizontalAlignment.Right}, holder)
    local n = 0
    notify = function(text, dur)
        if DEAD or not S.notify then return end
        dur = dur or 2.2
        n = n + 1
        local kids = {}
        for _, c in ipairs(holder:GetChildren()) do
            if c:IsA("Frame") then kids[#kids + 1] = c end
        end
        if #kids >= 5 then kids[1]:Destroy() end
        local f = mk("Frame", {Size = UDim2.fromOffset(240, 26), BackgroundColor3 = C.bg, BackgroundTransparency = 1,
            BorderSizePixel = 0, LayoutOrder = n, ZIndex = 121}, holder)
        corner(f, UDim.new(0, 8))
        local st = mk("UIStroke", {Color = C.on, Thickness = 1, Transparency = 1}, f)
        local lbl = mk("TextLabel", {Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1,
            Text = text, TextColor3 = C.white, TextSize = 11, Font = Enum.Font.GothamBold,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
            TextTransparency = 1, ZIndex = 122}, f)
        TweenService:Create(f, TweenInfo.new(0.2), {BackgroundTransparency = 0.1}):Play()
        TweenService:Create(st, TweenInfo.new(0.2), {Transparency = 0.4}):Play()
        TweenService:Create(lbl, TweenInfo.new(0.2), {TextTransparency = 0}):Play()
        task.delay(dur, function()
            if not f.Parent then return end
            local ti = TweenInfo.new(0.3)
            TweenService:Create(f, ti, {BackgroundTransparency = 1}):Play()
            TweenService:Create(st, ti, {Transparency = 1}):Play()
            TweenService:Create(lbl, ti, {TextTransparency = 1}):Play()
            task.delay(0.35, function() if f and f.Parent then f:Destroy() end end)
        end)
    end
end

-- ===== сплэш =====
do
    local f = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
        Size = UDim2.fromOffset(300, 98), BackgroundColor3 = C.bg, BackgroundTransparency = 0.05,
        BorderSizePixel = 0, ZIndex = 300}, sg)
    corner(f, UDim.new(0, 14))
    local st = mk("UIStroke", {Color = C.white, Thickness = 1.5, Transparency = 0.4}, f)
    local title = mk("TextLabel", {Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 8), BackgroundTransparency = 1,
        Text = "xhazg " .. VERSION, TextColor3 = C.white, TextSize = 24, Font = Enum.Font.GothamBold, ZIndex = 301}, f)
    local sub = mk("TextLabel", {Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 40), BackgroundTransparency = 1,
        Text = "project by " .. AUTHOR, TextColor3 = C.sub, TextSize = 11, Font = Enum.Font.Gotham, ZIndex = 301}, f)
    local barBg = mk("Frame", {Position = UDim2.fromOffset(20, 64), Size = UDim2.new(1, -40, 0, 6),
        BackgroundColor3 = C.off, BorderSizePixel = 0, ZIndex = 301}, f)
    corner(barBg, UDim.new(1, 0))
    local fill = mk("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.white, BorderSizePixel = 0, ZIndex = 302}, barBg)
    corner(fill, UDim.new(1, 0))
    local status = mk("TextLabel", {Size = UDim2.new(1, -40, 0, 14), Position = UDim2.fromOffset(20, 76), BackgroundTransparency = 1,
        Text = "запуск...", TextColor3 = C.sub, TextSize = 10, Font = Enum.Font.Code,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 301}, f)
    X.splash = function(text, pct, isErr)
        if not f.Parent then return end
        status.Text = text
        status.TextColor3 = isErr and Color3.fromRGB(255, 110, 110) or C.sub
        TweenService:Create(fill, TweenInfo.new(0.2), {Size = UDim2.fromScale(math.clamp(pct, 0, 1), 1)}):Play()
    end
    X.splashClose = function()
        if not f.Parent then return end
        local ti = TweenInfo.new(0.4)
        TweenService:Create(f, ti, {BackgroundTransparency = 1}):Play()
        TweenService:Create(st, ti, {Transparency = 1}):Play()
        TweenService:Create(title, ti, {TextTransparency = 1}):Play()
        TweenService:Create(sub, ti, {TextTransparency = 1}):Play()
        TweenService:Create(status, ti, {TextTransparency = 1}):Play()
        TweenService:Create(barBg, ti, {BackgroundTransparency = 1}):Play()
        TweenService:Create(fill, ti, {BackgroundTransparency = 1}):Play()
        task.delay(0.5, function() if f then f:Destroy() end end)
    end
end

local SECTION_TOTAL, secDone = 13, 0
local function section(name, fn)
    local ok, e = xpcall(fn, function(m) return debug.traceback(tostring(m), 2) end)
    if not ok then logErr("init:" .. name, e) end
    secDone = secDone + 1
    print("[XHAZG] " .. name .. (ok and " ok" or " FAIL"))
    if X.splash then X.splash((ok and "загрузка: " or "ошибка: ") .. name, secDone / SECTION_TOTAL, not ok) end
end

local function unload()
    if DEAD then return end
    if S.autoSave and X.saveProfile then pcall(X.saveProfile, S.profile, true) end
    DEAD = true
    pcall(function() genv.XhazgUnload = nil end)
    for _, fn in ipairs(X.cleanups) do pcall(fn) end
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(function() sg:Destroy() end)
    pcall(function() sg2:Destroy() end)
    print("[XHAZG] unloaded")
end
genv.XhazgUnload = unload

-- =====================================================================
-- 1. COMBAT (предметы, killaura v1/v2/v3, totem v1/v2, apple, armor, hitbox)
-- =====================================================================
section("combat", function()
    local function findFirst(pred)
        for _, dir in ipairs({lp:FindFirstChild("Backpack"), lp:FindFirstChild("StarterGear"), lp.Character}) do
            if dir then
                for _, it in ipairs(dir:GetChildren()) do
                    if it:IsA("Tool") and pred(it) then return it end
                end
            end
        end
    end
    local function findInBackpack(pred)
        local bp = lp:FindFirstChild("Backpack")
        if bp then
            for _, it in ipairs(bp:GetChildren()) do
                if it:IsA("Tool") and pred(it) then return it end
            end
        end
    end
    local function isTotem(t) local n = t.Name:lower(); return n:find("totem") or n:find("тотем") or n:find("undying") end
    local function isApple(t) local n = t.Name:lower(); return n:find("gold apple") or n:find("golden apple") or n:find("яблок") end
    local function isShield(t) local n = t.Name:lower(); return n == "shield" or n:find("щит") end
    local function isPearl(t) local n = t.Name:lower(); return n:find("pearl") or n:find("жемчуг") end
    local function isSword(t)
        local n = t.Name:lower()
        return t:GetAttribute("WeaponType") == "sword" or n:find("sword") or n:find("меч")
            or n:find("netherite") or n:find("diamond")
    end
    local function isCobweb(t) local n = t.Name:lower(); return n:find("cobweb") or n:find("паутин") end
    local function isArmor(t)
        local n = t.Name:lower()
        return n:find("helmet") or n:find("chestplate") or n:find("leggings") or n:find("boots")
            or n:find("шлем") or n:find("нагруд") or n:find("понож") or n:find("ботин")
    end
    X.findFirst = findFirst
    X.pred = {totem = isTotem, apple = isApple, pearl = isPearl, sword = isSword, web = isCobweb}

    local function equip(tool)
        if not tool then return false end
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not hum then return false end
        if ch:FindFirstChildOfClass("Tool") == tool then return true end
        pcall(function() hum:EquipTool(tool) end)
        task.wait(0.08)
        if ch:FindFirstChildOfClass("Tool") == tool then return true end
        pcall(function() tool.Parent = ch end)
        task.wait(0.08)
        if ch:FindFirstChildOfClass("Tool") == tool then return true end
        pcall(function() tool:Activate() end)
        task.wait(0.08)
        return ch:FindFirstChildOfClass("Tool") == tool
    end
    X.equip = equip

    local function eatApple()
        local a = findFirst(isApple)
        if not a or not equip(a) then return false end
        task.wait(0.1)
        local eatRemote = RS:FindFirstChild("EatGoldenApple")
        if eatRemote then pcall(function() eatRemote:FireServer(a) end) end
        local dur = a:GetAttribute("EatingDuration") or 1.45
        pcall(function() a:Activate() end)
        task.wait(dur + 0.1)
        pcall(function() a:Deactivate() end)
        return true
    end

    -- друзей не бьём (кэш, проверка асинхронная)
    local friendCache = {}
    local function isFriend(plr)
        if not S.friendsSafe then return false end
        local c = friendCache[plr.UserId]
        if c == nil then
            friendCache[plr.UserId] = false
            task.spawn(function()
                local ok, r = pcall(lp.IsFriendsWith, lp, plr.UserId)
                if ok then friendCache[plr.UserId] = r and true or false end
            end)
            return false
        end
        return c
    end

    local aimSetT = 0
    local function setAimAttr(dir, force)
        local now = os.clock()
        if not force and now - aimSetT < 0.1 then return end
        aimSetT = now
        pcall(function() lp:SetAttribute("FrontCameraAimDirection", dir) end)
    end

    local function fireAttack()
        if S.atkMethod == 1 then
            local ch = lp.Character
            local tool = ch and ch:FindFirstChildOfClass("Tool")
            if tool then
                pcall(function() tool:Activate() end)
                return
            end
        end
        local cam = workspace.CurrentCamera
        if not cam then return end
        pcall(function()
            VU:Button1Down(Vector2.new(0.5, 0.5), cam.CFrame)
            task.wait(0.01)
            VU:Button1Up(Vector2.new(0.5, 0.5), cam.CFrame)
        end)
    end

    local function getTarget(reach)
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil end
        local eye = hrp.Position + Vector3.new(0, 1.5, 0)
        local best, bestScore = nil, math.huge
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= lp and plr.Character then
                local skip = (S.teamCheck and plr.Team ~= nil and plr.Team == lp.Team) or isFriend(plr)
                local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                if not skip and thrp and hum and hum.Health > 0 then
                    local d = (thrp.Position - eye).Magnitude
                    if d <= reach then
                        local score = (S.kaPrio == 1) and hum.Health or d
                        if score < bestScore then best, bestScore = plr.Character, score end
                    end
                end
            end
        end
        return best
    end
    X.getTarget = getTarget

    -- v1 крутит камеру (если не silent). v2 камеру не трогает вообще
    local function aimAt(target, v2)
        if not target then return end
        if not v2 and not S.aim then return end
        local ch = lp.Character
        local myHRP = ch and ch:FindFirstChild("HumanoidRootPart")
        local tHRP = target:FindFirstChild("HumanoidRootPart")
        if not myHRP or not tHRP then return end
        local eye = myHRP.Position + Vector3.new(0, 1.5, 0)
        local dir = ((tHRP.Position + Vector3.new(0, 1, 0)) - eye).Unit
        setAimAttr(dir, true)
        if v2 or S.silentAim then return end
        local cam = workspace.CurrentCamera
        if cam then
            local camPos = cam.CFrame.Position
            pcall(function() cam.CFrame = cam.CFrame:Lerp(CFrame.new(camPos, camPos + dir * 100), 0.3) end)
        end
    end

    -- только одна килка за раз
    X.kaSet = function(name, v)
        S[name] = v
        if v then
            for _, n in ipairs({"killaura", "ka2", "ka3"}) do
                if n ~= name then S[n] = false end
            end
        end
    end

    local lastFire, guardShown = 0, false
    loop("killaura", 0.05, function()
        if not (S.killaura or S.ka2) then return end
        if X.pingBad() then
            if not guardShown then
                guardShown = true
                notify("Ping Guard: пауза ударов (" .. math.floor(X.pingMs) .. " ms)", 2.5)
            end
            return
        end
        guardShown = false
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end
        local mode = X.modes[S.mode] or X.modes[1]
        local target = getTarget(math.max(S.reach, mode.reach))
        if not target then return end
        X.target, X.targetClock = target, os.clock()
        aimAt(target, S.ka2)
        local tool = ch:FindFirstChildOfClass("Tool")
        local speed = tool and mode.speed or mode.speed * 2.5
        local minGap = 1 / math.max(S.maxCps, 1)
        local cd = math.max(1 / speed, minGap * mode.hits)
        if S.noDelay then cd = minGap * mode.hits end
        local now = os.clock()
        if now - lastFire < cd then return end
        lastFire = now
        for i = 1, mode.hits do
            fireAttack()
            if i < mode.hits then task.wait(minGap) end
        end
        if S.crits then task.wait(minGap); fireAttack() end
    end)

    -- ===== KILLAURA v3 (classic: алгоритм из первых версий) =====
    local function aimClassic(target)
        if not target or not S.aim then return end
        local ch = lp.Character
        local myHRP = ch and ch:FindFirstChild("HumanoidRootPart")
        local tHRP = target:FindFirstChild("HumanoidRootPart")
        if not myHRP or not tHRP then return end
        local eye = myHRP.Position + Vector3.new(0, 1.5, 0)
        local dir = ((tHRP.Position + Vector3.new(0, 1, 0)) - eye).Unit
        pcall(function() lp:SetAttribute("FrontCameraAimDirection", dir) end)
        if S.silentAim then return end
        local cam = workspace.CurrentCamera
        if cam then
            local camPos = cam.CFrame.Position
            pcall(function() cam.CFrame = cam.CFrame:Lerp(CFrame.new(camPos, camPos + dir * 100), 0.3) end)
        end
    end
    local function clickClassic()
        local cam = workspace.CurrentCamera
        if not cam then return end
        pcall(function()
            VU:Button1Down(Vector2.new(0.5, 0.5), cam.CFrame)
            task.wait(0.01)
            VU:Button1Up(Vector2.new(0.5, 0.5), cam.CFrame)
        end)
    end
    local lastFire3 = 0
    loop("killaura3", 0.03, function()
        if not S.ka3 then return end
        if X.pingBad() then return end
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end
        local mode = X.modes[S.mode] or X.modes[1]
        local target = getTarget(math.max(S.reach, mode.reach))
        if not target then return end
        X.target, X.targetClock = target, os.clock()
        aimClassic(target)
        local tool = ch:FindFirstChildOfClass("Tool")
        local speed = mode.speed
        if not tool then speed = mode.speed * 2.5 end
        local cd = 1 / speed
        local now = os.clock()
        if not S.noDelay and now - lastFire3 < cd + 0.02 then return end
        lastFire3 = now
        for i = 1, mode.hits do
            clickClassic()
            if i < mode.hits then task.wait(0.02) end
        end
        if S.crits then task.wait(0.02); clickClassic() end
    end)

    -- ===== AUTO TOTEM: v1 = по HP (старый), v2 = если нет в руке =====
    local function totemEquipped(ch)
        for _, d in ipairs(ch:GetChildren()) do
            if isTotem(d) then return true end
        end
        return false
    end
    local function offhandSwap(t)
        local remotes = RS:FindFirstChild("Remotes")
        local offhand = remotes and remotes:FindFirstChild("OffhandSwap")
        if offhand then
            pcall(function() offhand:FireServer(t) end)
            return true
        end
        return false
    end

    local lastT, lastA = 0, 0
    loop("totem", 0.15, function()
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end

        if S.totem then
            if S.totemMode == 0 then
                -- v1: по HP
                if hum.Health <= S.totemThreshold and os.clock() - lastT > 0.8 then
                    lastT = os.clock()
                    local cur = ch:FindFirstChildOfClass("Tool")
                    if not (cur and isTotem(cur)) then
                        local t = findFirst(isTotem)
                        if t then
                            equip(t)
                            offhandSwap(t)
                        else
                            local sh = findFirst(isShield)
                            if sh then equip(sh) end
                        end
                    end
                end
            elseif os.clock() - lastT > 1.2 and not totemEquipped(ch) then
                -- v2: берёт тотем, когда его нет в руке
                local t = findInBackpack(isTotem)
                if t then
                    lastT = os.clock()
                    local prev = ch:FindFirstChildOfClass("Tool")
                    if equip(t) and offhandSwap(t) then
                        task.wait(0.15)
                        if S.totemReturn and prev and prev.Parent and prev ~= t then equip(prev) end
                    end
                end
            end
        end

        if (S.apple or S.autoHeal) and hum.Health < S.appleThreshold and os.clock() - lastA > 2 then
            lastA = os.clock()
            eatApple()
        end
    end)

    local lastArmor = 0
    loop("armor", 1, function()
        if not S.autoArmor or os.clock() - lastArmor < 3 then return end
        lastArmor = os.clock()
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local bp = lp:FindFirstChild("Backpack")
        if not hum or not bp then return end
        for _, it in ipairs(bp:GetChildren()) do
            if it:IsA("Tool") and isArmor(it) then
                pcall(function() hum:EquipTool(it) end)
                task.wait(0.15)
            end
        end
    end)

    -- ===== HITBOX =====
    local hbOrig = setmetatable({}, {__mode = "k"})
    local hbApplied = setmetatable({}, {__mode = "k"})
    local HB = {HeadBlock = 1, TorsoBlock = 1, LeftArmBlock = 1, RightArmBlock = 1,
        LeftLegBlock = 1, RightLegBlock = 1, VoxelFallbackCollider = 1}
    local function applyHB(char, sf)
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") and HB[d.Name] then
                if not hbOrig[d] then hbOrig[d] = d.Size end
                pcall(function()
                    d.Size = hbOrig[d] * sf
                    if sf > 1 then d.Transparency = 1; d.CanCollide = false end
                end)
            end
        end
        hbApplied[char] = sf
    end
    local function applyAllHB()
        local sf = S.hitbox and S.hitboxSize or 1
        for _, plr in ipairs(Players:GetPlayers()) do
            local char = plr.Character
            if plr ~= lp and char and hbApplied[char] ~= sf then applyHB(char, sf) end
        end
    end
    X.applyAllHB = applyAllHB
    loop("hitbox", 2, applyAllHB)
    onUnload(function() S.hitbox = false; applyAllHB() end)
end)

-- =====================================================================
-- 2. VIS BASE
-- =====================================================================
section("visbase", function()
    local visFolder = mk("Folder", {Name = "XhazgVis"}, workspace)
    X.visFolder = visFolder
    onUnload(function() visFolder:Destroy() end)

    local function newPart(parentObj, shape, size)
        local p = Instance.new("Part")
        p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
        p.CastShadow, p.Massless = false, true
        p.Material = Enum.Material.Neon
        if shape then p.Shape = shape end
        p.Size = size
        p.Parent = parentObj
        return p
    end

    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    local function groundY(char, hrp)
        rayParams.FilterDescendantsInstances = {char, visFolder}
        local r = workspace:Raycast(hrp.Position, Vector3.new(0, -15, 0), rayParams)
        if r then return r.Position.Y + 0.06 end
        return hrp.Position.Y - 3
    end

    local function buildRingGui(part)
        local gui = mk("SurfaceGui", {Face = Enum.NormalId.Top, LightInfluence = 0, AlwaysOnTop = false, PixelsPerStud = 50}, part)
        local fr = mk("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0}, gui)
        corner(fr, UDim.new(1, 0))
        local st1 = mk("UIStroke", {Thickness = 6, Color = C.white}, fr)
        local g1 = mk("UIGradient", {}, st1)
        local inner = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(0.8, 0.8), BackgroundTransparency = 1, BorderSizePixel = 0}, fr)
        corner(inner, UDim.new(1, 0))
        local st2 = mk("UIStroke", {Thickness = 3, Transparency = 0.5, Color = C.white}, inner)
        local g2 = mk("UIGradient", {}, st2)
        return {st1, st2}, {g1, g2}
    end

    -- ударное кольцо, расходится по земле
    X.shock = function(pos, size, col, t)
        t = t or 0.7
        local part = newPart(visFolder, nil, Vector3.new(1, 0.05, 1))
        part.Transparency = 1
        part.CFrame = CFrame.new(pos)
        local strokes = buildRingGui(part)
        col = col or accent()
        for _, s in ipairs(strokes) do
            s.Color = col
            TweenService:Create(s, TweenInfo.new(t), {Transparency = 1}):Play()
        end
        TweenService:Create(part, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {Size = Vector3.new(size, 0.05, size)}):Play()
        task.delay(t + 0.15, function() if part then part:Destroy() end end)
    end

    X.newPart, X.groundY, X.buildRingGui = newPart, groundY, buildRingGui
end)

-- =====================================================================
-- 3. FX (эффекты ударов: падают плавно под углом, настраиваются во вкладке Sword)
-- =====================================================================
section("fx", function()
    local newPart, visFolder, groundY = X.newPart, X.visFolder, X.groundY

    local function frame(parent, w, h, rot, col, round, dx, dy)
        local f = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, dx or 0, 0.5, dy or 0),
            Size = UDim2.fromOffset(w, h), Rotation = rot or 0, BackgroundColor3 = col, BorderSizePixel = 0}, parent)
        if round then corner(f, UDim.new(1, 0)) end
        return f
    end

    -- фигуры из Frame: star / heart / circle / diamond
    local function makeShape(kind, parent, col)
        local root = mk("Frame", {Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1}, parent)
        local parts = {}
        if kind == "star" then
            for _, r in ipairs({0, 45, 90, 135}) do parts[#parts + 1] = frame(root, 26, 4, r, col, true) end
            parts[#parts + 1] = frame(root, 8, 8, 0, C.white, true)
        elseif kind == "heart" then
            parts[1] = frame(root, 14, 14, 45, col, false, 0, 1)
            parts[2] = frame(root, 14, 14, 0, col, true, -5, -4)
            parts[3] = frame(root, 14, 14, 0, col, true, 5, -4)
        elseif kind == "diamond" then
            parts[1] = frame(root, 13, 13, 45, col, false)
            parts[2] = frame(root, 5, 5, 45, C.white, false)
        else
            parts[1] = frame(root, 12, 12, 0, col, true)
            parts[2] = frame(root, 5, 5, 0, C.white, true)
        end
        return root, parts
    end

    local function fadeParts(parts, ti)
        for _, o in ipairs(parts) do
            TweenService:Create(o, ti, {BackgroundTransparency = 1}):Play()
        end
    end

    local function particle(adornee, kind, col, s0, e0, t, size, drop, spin)
        if not (adornee and adornee.Parent) then return end
        local bill = mk("BillboardGui", {Adornee = adornee, Size = UDim2.fromOffset(40, 40), AlwaysOnTop = true,
            LightInfluence = 0, StudsOffsetWorldSpace = s0}, sg)
        local root, parts = makeShape(kind, bill, col)
        local sc = mk("UIScale", {Scale = 0.1}, root)
        TweenService:Create(bill, TweenInfo.new(t, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {StudsOffsetWorldSpace = e0}):Play()
        TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = size}):Play()
        if spin and spin ~= 0 then
            TweenService:Create(root, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Rotation = spin}):Play()
        end
        task.delay(t * 0.4, function()
            if not (bill and bill.Parent) then return end
            local ti = TweenInfo.new(t * 0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
            fadeParts(parts, ti)
            TweenService:Create(sc, ti, {Scale = size * 0.3}):Play()
            if drop and drop > 0 then
                TweenService:Create(bill, ti, {StudsOffsetWorldSpace = e0 - Vector3.new(0, drop, 0)}):Play()
            end
        end)
        task.delay(t + 0.1, function() if bill and bill.Parent then bill:Destroy() end end)
    end

    local function flash(pos, col, size, t)
        local p = newPart(visFolder, Enum.PartType.Ball, Vector3.new(0.5, 0.5, 0.5))
        p.CFrame = CFrame.new(pos)
        p.Color, p.Transparency = col, 0.25
        TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {Size = Vector3.new(size, size, size), Transparency = 1}):Play()
        task.delay(t + 0.05, function() if p then p:Destroy() end end)
    end

    local function sparkBurst(pos, col, n)
        local p = Instance.new("Part")
        p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
        p.Transparency, p.Size, p.CFrame = 1, Vector3.new(0.2, 0.2, 0.2), CFrame.new(pos)
        p.Parent = visFolder
        local pe = mk("ParticleEmitter", {Texture = "rbxasset://textures/particles/sparkles_main.dds",
            Color = ColorSequence.new(col), LightEmission = 1, Rate = 0, Drag = 3,
            Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0)}),
            Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(8, 16),
            SpreadAngle = Vector2.new(180, 180)}, p)
        pe:Emit(n)
        task.delay(1.4, function() if p then p:Destroy() end end)
    end

    -- настоящий разряд молнии из неоновых сегментов
    local function bolt(pos, col)
        local top = pos + Vector3.new(0, 9, 0)
        local pts = {top}
        for i = 1, 5 do
            pts[#pts + 1] = top:Lerp(pos, i / 6) + Vector3.new((math.random() - 0.5) * 1.8, 0, (math.random() - 0.5) * 1.8)
        end
        pts[#pts + 1] = pos
        for i = 1, #pts - 1 do
            local a, b = pts[i], pts[i + 1]
            local len = (b - a).Magnitude
            if len > 0.01 then
                local p = newPart(visFolder, nil, Vector3.new(0.2, 0.2, len))
                p.CFrame = CFrame.lookAt((a + b) / 2, b)
                p.Color = (i % 2 == 0) and col or C.white
                TweenService:Create(p, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                    {Transparency = 1, Size = Vector3.new(0.02, 0.02, len)}):Play()
                task.delay(0.45, function() if p then p:Destroy() end end)
            end
        end
        flash(pos, C.white, 3.2, 0.25)
    end

    local function spawnText(adornee, text, col, size, rise, t)
        if not (adornee and adornee.Parent) then return end
        local s0 = Vector3.new((math.random() - 0.5) * 1.6, 2.2, (math.random() - 0.5) * 0.6)
        local bill = mk("BillboardGui", {Adornee = adornee, Size = UDim2.fromOffset(170, 40), AlwaysOnTop = true,
            LightInfluence = 0, StudsOffsetWorldSpace = s0}, sg)
        local lbl = mk("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = text, TextSize = size,
            Font = Enum.Font.GothamBold, TextColor3 = col, TextStrokeColor3 = C.black, TextStrokeTransparency = 0.2}, bill)
        local sc = mk("UIScale", {Scale = 0.4}, lbl)
        TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
        TweenService:Create(bill, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {StudsOffsetWorldSpace = s0 + Vector3.new(0, rise, 0)}):Play()
        task.delay(t * 0.45, function()
            if lbl and lbl.Parent then
                TweenService:Create(lbl, TweenInfo.new(t * 0.55), {TextTransparency = 1, TextStrokeTransparency = 1}):Play()
            end
        end)
        task.delay(t + 0.1, function() if bill and bill.Parent then bill:Destroy() end end)
    end
    X.spawnText = spawnText

    local function rnd(a, b) return a + math.random() * (b - a) end
    local function radial(hrp, n, shapes, spread, rise, t, size, drop, col, colFn)
        for i = 1, n do
            local ang = (i / n) * math.pi * 2 + math.random() * 0.6
            local sp = spread * rnd(0.6, 1.1)
            local s0 = Vector3.new(rnd(-0.4, 0.4), rnd(0.6, 1.4), rnd(-0.4, 0.4))
            local e0 = s0 + Vector3.new(math.cos(ang) * sp, rise * rnd(0.5, 1.2), math.sin(ang) * sp)
            particle(hrp, shapes[(i - 1) % #shapes + 1], colFn and colFn(i) or col, s0, e0,
                t * rnd(0.85, 1.15), size * rnd(0.8, 1.2), drop, rnd(-200, 200))
        end
    end

    -- настройки из вкладки Sword
    local function cnt(n) return math.max(1, math.floor(n * S.fxCount / 100 + 0.5)) end
    local function fxCol(i, n)
        local A, B = accent(), colB()
        if S.fxShim == 0 then return (i % 2 == 0) and A or B end
        return shimmerColor(S.fxShim, (i - 1) / math.max(n - 1, 1), os.clock(), A, B)
    end
    local function fflash(pos, col, size, t) if S.fxFlash then flash(pos, col, size, t) end end
    local function fshock(pos, size, col, t) if S.fxShock then X.shock(pos, size, col, t) end end
    local function fspark(pos, col, n) if S.fxSparks then sparkBurst(pos, col, n) end end

    -- ===== падающие эффекты: направление вниз под заданным углом (в координатах экрана) =====
    local function fxDir()
        local side = S.fxSide
        if side == 2 then side = math.random(0, 1) end
        local sgn = (side == 0) and 1 or -1
        local th = math.rad(S.fxAngle)
        return math.sin(th) * sgn, math.cos(th), sgn
    end

    -- росчерки: тонкие полосы, плавно уходят вниз под углом
    local function slashFall(adornee)
        if not (adornee and adornee.Parent) then return end
        local dx, dy, sgn = fxDir()
        local sc, ts = S.fxScale / 100, 100 / S.fxSpeed
        local rot = -S.fxAngle * sgn
        local bill = mk("BillboardGui", {Adornee = adornee, Size = UDim2.fromOffset(520, 520), AlwaysOnTop = true,
            LightInfluence = 0, StudsOffsetWorldSpace = Vector3.new(0, 1.2, 0)}, sg)
        local n = cnt(6)
        for i = 1, n do
            local len = (80 + math.random() * 70) * sc * (S.fxLen / 100)
            local thick = (3 + math.random() * 2.5) * sc * (S.fxThick / 100)
            local lateral = (i - (n + 1) / 2) * 22 * sc
            local sx = -dx * 60 * sc + dy * lateral
            local sy = -dy * 60 * sc - dx * lateral
            local dist = (150 + math.random() * 80) * sc
            local f = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, sx, 0.5, sy),
                Size = UDim2.fromOffset(thick, len), Rotation = rot, BackgroundColor3 = fxCol(i, n),
                BackgroundTransparency = 1, BorderSizePixel = 0}, bill)
            corner(f, UDim.new(1, 0))
            mk("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0.35),
                NumberSequenceKeypoint.new(1, 0)})}, f)
            task.delay((i - 1) * 0.045 * ts, function()
                if not (f and f.Parent) then return end
                TweenService:Create(f, TweenInfo.new(0.08 * ts), {BackgroundTransparency = 0}):Play()
                TweenService:Create(f, TweenInfo.new(0.75 * ts, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                    {Position = UDim2.new(0.5, sx + dx * dist, 0.5, sy + dy * dist)}):Play()
                task.delay(0.3 * ts, function()
                    if f and f.Parent then
                        TweenService:Create(f, TweenInfo.new(0.45 * ts, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
                            {BackgroundTransparency = 1}):Play()
                    end
                end)
            end)
        end
        task.delay(1.6 * ts, function() if bill and bill.Parent then bill:Destroy() end end)
    end

    -- дуга меча: полумесяц из сегментов, проявляется взмахом и плавно опускается под углом
    local function arcSlash(adornee, big)
        if not (adornee and adornee.Parent) then return end
        local dx, dy, sgn = fxDir()
        local sc = (S.fxScale / 100) * (big and 1.5 or 1)
        local ts = 100 / S.fxSpeed
        local A, B = accent(), colB()
        local bill = mk("BillboardGui", {Adornee = adornee, Size = UDim2.fromOffset(560, 560), AlwaysOnTop = true,
            LightInfluence = 0, StudsOffsetWorldSpace = Vector3.new(0, 1.2, 0)}, sg)
        local cont = mk("Frame", {Size = UDim2.fromOffset(0, 0), Position = UDim2.fromScale(0.5, 0.5),
            BackgroundTransparency = 1, Rotation = -S.fxAngle * sgn + (math.random() - 0.5) * 20}, bill)
        local N, R = 16, 78 * sc * (S.fxLen / 100)
        local a0, a1 = math.rad(-95), math.rad(95)
        local segs = {}
        for i = 1, N do
            local a = a0 + (a1 - a0) * (i - 0.5) / N
            local px, py = math.sin(a) * R, -math.cos(a) * R * 0.55
            local tx, ty = math.cos(a) * R, math.sin(a) * R * 0.55
            local thick = (3 + 9 * math.sin(math.pi * (i - 0.5) / N)) * sc * (S.fxThick / 100)
            local col = (S.fxShim == 0) and A:Lerp(B, i / N) or fxCol(i, N)
            local seg = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(px, py),
                Size = UDim2.fromOffset(R * (a1 - a0) / N * 1.5, thick), Rotation = math.deg(math.atan2(ty, tx)),
                BackgroundColor3 = col, BackgroundTransparency = 1, BorderSizePixel = 0}, cont)
            corner(seg, UDim.new(1, 0))
            segs[#segs + 1] = seg
            task.delay((i - 1) / N * 0.16 * ts, function()
                if seg and seg.Parent then
                    TweenService:Create(seg, TweenInfo.new(0.05 * ts), {BackgroundTransparency = 0.05}):Play()
                end
            end)
        end
        local dist = (150 + math.random() * 40) * sc
        task.delay(0.2 * ts, function()
            if not (cont and cont.Parent) then return end
            TweenService:Create(cont, TweenInfo.new(0.8 * ts, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                {Position = UDim2.new(0.5, dx * dist, 0.5, dy * dist)}):Play()
        end)
        task.delay(0.34 * ts, function()
            for _, seg in ipairs(segs) do
                if seg and seg.Parent then
                    TweenService:Create(seg, TweenInfo.new(0.5 * ts, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
                        {BackgroundTransparency = 1}):Play()
                end
            end
        end)
        task.delay(1.3 * ts, function() if bill and bill.Parent then bill:Destroy() end end)
    end

    -- осколки: падают дождём вниз под углом и плавно гаснут
    local function shardRain(adornee, count)
        if not (adornee and adornee.Parent) then return end
        local dx, dy, sgn = fxDir()
        local sc, ts = S.fxScale / 100, 100 / S.fxSpeed
        local rot0 = -S.fxAngle * sgn
        local bill = mk("BillboardGui", {Adornee = adornee, Size = UDim2.fromOffset(560, 560), AlwaysOnTop = true,
            LightInfluence = 0, StudsOffsetWorldSpace = Vector3.new(0, 1.4, 0)}, sg)
        for i = 1, count do
            local x0 = (math.random() - 0.5) * 140 * sc
            local y0 = -(20 + math.random() * 60) * sc
            local size = (6 + math.random() * 8) * sc * (S.fxThick / 100)
            local dist = (110 + math.random() * 130) * sc
            local t = (0.7 + math.random() * 0.5) * ts
            local rot = rot0 + (math.random() - 0.5) * 24
            local col = (i % 3 == 0 and S.fxShim == 0) and C.white or fxCol(i, count)
            local f = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x0, 0.5, y0),
                Size = UDim2.fromOffset(size, size * 1.8 * (S.fxLen / 100)), Rotation = rot,
                BackgroundColor3 = col, BackgroundTransparency = 1, BorderSizePixel = 0}, bill)
            corner(f, UDim.new(0, 2))
            task.delay(math.random() * 0.12 * ts, function()
                if not (f and f.Parent) then return end
                TweenService:Create(f, TweenInfo.new(0.07 * ts), {BackgroundTransparency = 0}):Play()
                TweenService:Create(f, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Position = UDim2.new(0.5, x0 + dx * dist, 0.5, y0 + dy * dist),
                    Rotation = rot + (math.random() - 0.5) * 40,
                    Size = UDim2.fromOffset(size * 0.5, size * 0.9)}):Play()
                task.delay(t * 0.4, function()
                    if f and f.Parent then
                        TweenService:Create(f, TweenInfo.new(t * 0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
                            {BackgroundTransparency = 1}):Play()
                    end
                end)
            end)
        end
        task.delay(2.2 * ts, function() if bill and bill.Parent then bill:Destroy() end end)
    end

    -- 0 звёзды, 1 сердца, 2 искры, 3 взрыв, 4 молния, 5 радуга,
    -- 6 росчерк (вниз под углом), 7 дуга меча, 8 осколки (дождь под углом), 9 нет
    local function burst(char, kind)
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local col = accent()
        local pos = hrp.Position
        local ground = Vector3.new(pos.X, groundY(char, hrp), pos.Z)
        if kind == 0 then
            radial(hrp, cnt(8), {"star", "circle"}, 4.5, 2.2, 0.9, 1.0, 0, col)
            fflash(pos, col, 2.5, 0.25)
            fshock(ground, 6, col, 0.6)
            fspark(pos, col, 10)
        elseif kind == 1 then
            radial(hrp, cnt(6), {"heart"}, 2.0, 4.8, 1.5, 1.0, 0, Color3.fromRGB(255, 105, 165))
            fflash(pos, Color3.fromRGB(255, 105, 165), 2, 0.3)
        elseif kind == 2 then
            radial(hrp, cnt(14), {"circle", "diamond"}, 6.5, 1.8, 0.65, 0.7, 2.5, col)
            fspark(pos, col, 22)
            fflash(pos, col, 1.8, 0.2)
        elseif kind == 3 then
            fflash(pos, col, 6, 0.35)
            fshock(ground, 12, col, 0.6)
            radial(hrp, cnt(10), {"diamond"}, 8, 1, 0.6, 1.1, 1.5, col)
            radial(hrp, cnt(6), {"star"}, 5, 3, 0.8, 1.2, 0, col)
            fspark(pos, col, 30)
        elseif kind == 4 then
            bolt(pos, col)
            radial(hrp, cnt(6), {"star"}, 2, 3, 0.5, 0.8, 0, col)
        elseif kind == 5 then
            radial(hrp, cnt(12), {"star", "circle", "diamond", "heart"}, 5.5, 2.5, 0.9, 1.0, 1, col,
                function(i) return Color3.fromHSV(i / 12, 0.8, 1) end)
            fshock(ground, 7, Color3.fromHSV(math.random(), 0.8, 1), 0.6)
            fflash(pos, Color3.fromHSV(math.random(), 0.7, 1), 2.5, 0.25)
        elseif kind == 6 then
            slashFall(hrp)
            fflash(pos, col, 1.8, 0.2)
            fspark(pos, col, 8)
        elseif kind == 7 then
            arcSlash(hrp, false)
            fflash(pos, col, 1.6, 0.18)
        elseif kind == 8 then
            shardRain(hrp, cnt(16))
            fspark(pos, col, 12)
            fshock(ground, 5, col, 0.5)
        end
    end

    -- звук удара (встроенные звуки движка; если файла нет, будет тишина)
    local hitSnd = mk("Sound", {Name = "XhazgHit", Volume = 0.6}, SoundService)
    onUnload(function() pcall(function() hitSnd:Destroy() end) end)
    local HIT_SOUNDS = {"rbxasset://sounds/electronicpingshort.wav", "rbxasset://sounds/snap.mp3",
        "rbxasset://sounds/uuhhh.mp3", "rbxasset://sounds/impact_explosion_03.mp3"}
    X.HIT_SOUND_NAMES = {"Пинг", "Щелчок", "Oof", "Взрыв", "Свой ID (мяу/няшки и т.д, вставь ниже)"}
    -- я не подбираю ID звуков за игрока (мяу/няшка и т.п.) — это конкретные чужие аудио в Roblox,
    -- и вставлять наугад нечестно: часть ID будет 404. Поле ниже принимает любой ID или rbxassetid://.
    local function resolveHitId(src)
        src = tostring(src or ""):match("^%s*(.-)%s*$")
        if src == "" then return nil end
        if src:match("^%d+$") then return "rbxassetid://" .. src end
        if src:find("^rbxassetid://") or src:find("^rbxasset://") then return src end
        return nil
    end
    local function playHit()
        if not S.hitSound then return end
        local custom = (S.hitSoundId == #HIT_SOUNDS) and resolveHitId(S.hitSoundCustom) or nil
        hitSnd.SoundId = custom or HIT_SOUNDS[S.hitSoundId + 1] or HIT_SOUNDS[1]
        hitSnd.Volume = S.hitSoundVol / 100
        hitSnd.TimePosition = 0
        hitSnd:Play()
    end

    local lastFxTime = 0
    local function hitFx(char)
        if DEAD then return end
        if os.clock() - lastFxTime < 0.12 then return end
        lastFxTime = os.clock()
        playHit()
        if S.hitFx ~= 9 then burst(char, S.hitFx) end
        if X.hitMarker then X.hitMarker(false) end
    end

    local function spawnDamage(adornee, amount)
        spawnText(adornee, string.format("-%.1f", amount), accent(), S.dmgSize + (amount >= 6 and 4 or 0), 2.6, 0.9)
    end

    local function killFx(char)
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        if os.clock() - X.lastKill > 12 then X.streak = 0 end
        X.kills, X.streak, X.lastKill = X.kills + 1, X.streak + 1, os.clock()
        local col = accent()
        local pos = hrp.Position
        fflash(pos, col, 7, 0.45)
        fshock(Vector3.new(pos.X, groundY(char, hrp), pos.Z), 15, col, 0.8)
        radial(hrp, cnt(16), {"star", "diamond", "circle", "heart"}, 7, 3.5, 1.0, 1.2, 1.5, col)
        arcSlash(hrp, true)
        shardRain(hrp, cnt(22))
        fspark(pos, col, 40)
        spawnText(hrp, "KILL x" .. X.streak, col, 30, 3.2, 1.3)
        if X.hitMarker then X.hitMarker(true) end
        notify(string.format("KILL +1 (серия %d, всего %d)", X.streak, X.kills), 2)
    end

    X.hitFx, X.spawnDamage, X.killFx = hitFx, spawnDamage, killFx
    X.testFx = function()
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if hrp then
            playHit()
            burst(ch, S.hitFx == 9 and 6 or S.hitFx)
            spawnDamage(hrp, 4.5)
            if X.hitMarker then X.hitMarker(false) end
        end
    end
    X.testFxSeries = function()
        for i = 1, 4 do task.delay((i - 1) * 0.4, function() if not DEAD then X.testFx() end end) end
    end

    local VC = RS:FindFirstChild("VoxelCombat")
    local feedback = VC and VC:FindFirstChild("Feedback")
    if feedback then
        bind(feedback.OnClientEvent, "feedback", function(kind)
            if tostring(kind) == "HitConfirm" and X.target and X.target.Parent then hitFx(X.target) end
        end)
    end

    -- падение HP рядом = удар; HP 0 = килл
    local hpMemo = setmetatable({}, {__mode = "k"})
    loop("hit-detect", 0.1, function()
        local ch = lp.Character
        local myHRP = ch and ch:FindFirstChild("HumanoidRootPart")
        if not myHRP then return end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= lp and plr.Character then
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if hum and thrp then
                    local prev = hpMemo[hum]
                    if prev and hum.Health < prev - 0.01 and (thrp.Position - myHRP.Position).Magnitude <= 18 then
                        local mine = (X.target == plr.Character and os.clock() - X.targetClock < 1.5)
                        if mine or not S.fxOnlyTarget then
                            hitFx(plr.Character)
                            if S.dmgNumbers then spawnDamage(thrp, prev - hum.Health) end
                            if hum.Health <= 0 and S.killFx then killFx(plr.Character) end
                        end
                    end
                    hpMemo[hum] = hum.Health
                end
            end
        end
    end)
end)

-- =====================================================================
-- 4. PLAYERS (halo-кольцо / шляпа / точки, кольцо под ногами, орбиты, ESP, трейсеры)
-- =====================================================================
section("players", function()
    local newPart, visFolder, groundY, buildRingGui = X.newPart, X.visFolder, X.groundY, X.buildRingGui
    local HAT_BASE = {{1.75, 0.08}}
    for i = 1, 8 do HAT_BASE[#HAT_BASE + 1] = {1.25 * (1 - (i - 1) / 9), 0.11} end
    local DOT_N = 14
    local vis = {}
    X.vis = vis

    local function getHead(char) return char:FindFirstChild("HeadBlock") or char:FindFirstChild("Head") end

    -- шляпа: слои, размер масштабируется S.hatSize
    local function buildHat(e)
        local hs = S.hatSize / 100
        e.headParts, e.hatYs = {}, {}
        local y = 0
        for i, sp in ipairs(HAT_BASE) do
            local r, h = sp[1] * hs, sp[2] * hs
            e.headParts[i] = newPart(e.folder, Enum.PartType.Cylinder, Vector3.new(h, r * 2, r * 2))
            e.hatYs[i] = y + h / 2
            y = y + h
        end
    end

    -- halo: настоящее круглое кольцо (SurfaceGui сверху и снизу), цвет и переливание через UIGradient
    local function buildHalo(e)
        local d = (1.7 * S.haloSize / 100) / 0.72
        local p = newPart(e.folder, nil, Vector3.new(d, 0.05, d))
        p.Transparency = 1
        e.hGrads, e.hStrokes = {}, {}
        for _, face in ipairs({Enum.NormalId.Top, Enum.NormalId.Bottom}) do
            local gui = mk("SurfaceGui", {Face = face, LightInfluence = 0, AlwaysOnTop = false, PixelsPerStud = 100}, p)
            local fr = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromScale(0.72, 0.72), BackgroundTransparency = 1, BorderSizePixel = 0}, gui)
            corner(fr, UDim.new(1, 0))
            local st = mk("UIStroke", {Thickness = S.haloThick, Color = C.white}, fr)
            e.hStrokes[#e.hStrokes + 1] = st
            e.hGrads[#e.hGrads + 1] = mk("UIGradient", {}, st)
        end
        e.haloPart = p
    end

    -- halo-billboard: кольцо, всегда повёрнутое лицом к камере
    local function buildHaloBB(e, head)
        local sz = math.floor(140 * S.haloSize / 100)
        local bill = mk("BillboardGui", {Adornee = head, Size = UDim2.fromOffset(sz, sz), AlwaysOnTop = true,
            LightInfluence = 0, StudsOffsetWorldSpace = Vector3.new(0, 2, 0)}, sg)
        local ring = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(0.78, 0.78), BackgroundTransparency = 1, BorderSizePixel = 0}, bill)
        corner(ring, UDim.new(1, 0))
        local st = mk("UIStroke", {Thickness = 4, Color = C.white}, ring)
        e.hbb, e.hbbRing, e.hbbStroke = bill, ring, st
        e.hbbGrad = mk("UIGradient", {}, st)
    end

    -- точки (старый вариант)
    local function buildDots(e)
        e.headParts = {}
        for i = 1, DOT_N do
            e.headParts[i] = newPart(e.folder, Enum.PartType.Ball, Vector3.new(0.2, 0.2, 0.2))
        end
    end

    local function clearHead(e)
        if e.headParts then
            for _, p in ipairs(e.headParts) do pcall(function() p:Destroy() end) end
        end
        if e.haloPart then pcall(function() e.haloPart:Destroy() end) end
        if e.hbb then pcall(function() e.hbb:Destroy() end) end
        e.headParts, e.hatYs, e.haloPart, e.hGrads, e.hStrokes = nil, nil, nil, nil, nil
        e.hbb, e.hbbRing, e.hbbStroke, e.hbbGrad = nil, nil, nil, nil
        e.headStyle, e.headKey, e.hTr = nil, nil, nil
    end

    local function headKey()
        if S.headStyle == 1 then return "1:" .. S.hatSize end
        if S.headStyle == 0 or S.headStyle == 2 then return S.headStyle .. ":" .. S.haloSize end
        return "3"
    end

    local function buildRing(e)
        local p = newPart(e.folder, nil, Vector3.new(4.2, 0.05, 4.2))
        p.Transparency = 1
        e.ring = p
        e.ringStrokes, e.ringGrads = buildRingGui(p)
    end
    local function clearRing(e)
        if e.ring then pcall(function() e.ring:Destroy() end) end
        e.ring, e.ringStrokes, e.ringGrads = nil, nil, nil
    end
    local function buildOrbit(e)
        e.orbit = {}
        for k = 1, 4 do e.orbit[k] = newPart(e.folder, Enum.PartType.Ball, Vector3.new(0.25, 0.25, 0.25)) end
    end
    local function clearOrbit(e)
        if e.orbit then
            for _, p in ipairs(e.orbit) do pcall(function() p:Destroy() end) end
            e.orbit = nil
        end
    end
    local function killVis(char)
        local e = vis[char]
        if e then
            clearHead(e)
            pcall(function() e.folder:Destroy() end)
            vis[char] = nil
        end
    end

    loop("vis-life", 0.5, function()
        if S.halo or S.footRing or S.orbit then
            for _, plr in ipairs(Players:GetPlayers()) do
                local char = plr.Character
                if (plr ~= lp or S.selfFx) and char then
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 and char:FindFirstChild("HumanoidRootPart") then
                        local e = vis[char]
                        if not e then
                            e = {folder = mk("Folder", {Name = char.Name}, visFolder), born = os.clock()}
                            vis[char] = e
                        end
                        if S.halo then
                            local key = headKey()
                            if e.headKey ~= key then
                                clearHead(e)
                                local st = S.headStyle
                                if st == 1 then
                                    buildHat(e)
                                elseif st == 0 then
                                    buildHalo(e)
                                elseif st == 2 then
                                    local hd = getHead(char)
                                    if hd then buildHaloBB(e, hd) end
                                else
                                    buildDots(e)
                                end
                                e.headKey, e.headStyle = key, st
                            end
                        else
                            clearHead(e)
                        end
                        if S.footRing then
                            if not e.ring then buildRing(e) end
                        else clearRing(e) end
                        if S.orbit then
                            if not e.orbit then buildOrbit(e) end
                        else clearOrbit(e) end
                    end
                end
            end
            for char in pairs(vis) do
                local hum = char and char.Parent and char:FindFirstChildOfClass("Humanoid")
                if not char or not char.Parent or not hum or hum.Health <= 0
                    or (char == lp.Character and not S.selfFx) then
                    killVis(char)
                end
            end
        else
            for char in pairs(vis) do killVis(char) end
        end
    end)

    local tMark = newPart(visFolder, nil, Vector3.new(5.4, 0.05, 5.4))
    tMark.Transparency = 1
    local _, tGrads = buildRingGui(tMark)
    tMark.Parent = nil

    local visT = 0
    bind(RunService.RenderStepped, "render", function(dt)
        if DEAD then return end
        visT = visT + dt
        local A, B = accent(), colB()
        local darkA = A:Lerp(C.black, 0.35)
        local now = os.clock()
        local myHrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        local L = (S.musicPulse and X.loud) or 0

        -- цвета считаем один раз за кадр (общие для всех игроков)
        local haloSeq = shimmerSeq(S.haloShim, visT, A, B)
        local ringSeq = shimmerSeq(S.ringShim, visT, A, B)
        local haloRot = (visT * 120 * S.haloSpin / 100) % 360
        local nHat = #HAT_BASE
        local hatCols = {}
        for i = 1, nHat do
            if S.hatShim == 0 then
                hatCols[i] = (i == 1) and darkA or A:Lerp(darkA, (i - 1) / nHat)
            else
                hatCols[i] = shimmerColor(S.hatShim, (i - 1) / (nHat - 1), visT, A, B)
            end
        end
        local dotCols = {}
        for i = 1, DOT_N do dotCols[i] = shimmerColor(S.haloShim, i / DOT_N, visT, A, B) end
        local ringScale = (S.ringSize / 100) * (1 + L * 0.35)

        for char, e in pairs(vis) do
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if hrp then
                local far = myHrp and (hrp.Position - myHrp.Position).Magnitude > S.visRange or false
                if far ~= (e.hidden or false) then
                    e.hidden = far
                    e.folder.Parent = far and nil or visFolder
                end
                if e.hbb then e.hbb.Enabled = not far end
                if not far then
                    -- анимация появления: easeOutCubic за 0.7с
                    local age = now - (e.born or 0)
                    local g = (S.spawnAnim and age < 0.7) and (1 - (1 - age / 0.7) ^ 3) or 1
                    local head = getHead(char)
                    if head then
                        if e.headStyle == 1 and e.headParts and e.hatYs then
                            local base = head.Position + Vector3.new(0, head.Size.Y / 2 + 0.02 + S.hatLift * 0.1
                                + math.sin(visT * 2) * 0.04 + (1 - g) * 2.4, 0)
                            local baseCF = CFrame.new(base) * CFrame.Angles(math.rad(S.hatTilt), 0, 0)
                            local tr = math.clamp(S.hatTrans / 100 + (1 - g) * 0.9, 0, 1)
                            for i, p in ipairs(e.headParts) do
                                p.CFrame = baseCF * CFrame.new(0, e.hatYs[i], 0) * CFrame.Angles(0, 0, math.pi / 2)
                                p.Color = hatCols[i]
                                p.Transparency = tr
                            end
                        elseif e.headStyle == 0 and e.haloPart then
                            local pos = head.Position + Vector3.new(0, head.Size.Y / 2 + 0.75 + S.haloLift * 0.1
                                + math.sin(visT * 2) * 0.06 + (1 - g) * 1.5, 0)
                            e.haloPart.CFrame = CFrame.new(pos) * CFrame.Angles(math.rad(S.haloTilt), 0, 0)
                            for _, gr in ipairs(e.hGrads) do
                                gr.Color = haloSeq
                                gr.Rotation = haloRot
                            end
                            local tr = 1 - g
                            for _, st in ipairs(e.hStrokes) do
                                st.Thickness = S.haloThick * (1 + L * 0.6)
                                if e.hTr ~= tr then st.Transparency = tr end
                            end
                            e.hTr = tr
                        elseif e.headStyle == 2 and e.hbb then
                            e.hbb.StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y / 2 + 0.9 + S.haloLift * 0.1
                                + math.sin(visT * 2) * 0.06 + (1 - g) * 1.5, 0)
                            local pul = 0.78 + math.sin(visT * 3) * 0.03 + L * 0.06
                            e.hbbRing.Size = UDim2.fromScale(pul, pul)
                            e.hbbGrad.Color = haloSeq
                            e.hbbGrad.Rotation = haloRot
                            e.hbbStroke.Thickness = math.clamp(S.haloThick * 0.5, 2, 12)
                            e.hbbStroke.Transparency = 1 - g
                        elseif e.headStyle == 3 and e.headParts then
                            local base = head.Position + Vector3.new(0, head.Size.Y / 2 + 0.75 + S.haloLift * 0.1
                                + math.sin(visT * 2) * 0.07 + (1 - g) * 1.5, 0)
                            local r = 0.85 * (S.haloSize / 100) * (0.4 + 0.6 * g)
                            for i, p in ipairs(e.headParts) do
                                local a = (i / DOT_N) * math.pi * 2 + visT * 1.3
                                p.CFrame = CFrame.new(base + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
                                p.Color = dotCols[i]
                                p.Transparency = 1 - g
                            end
                        end
                    end
                    if e.ring then
                        if now - (e.gyT or 0) > 0.1 then e.gy, e.gyT = groundY(char, hrp), now end
                        local pulse = (1 + math.sin(visT * 3) * 0.06) * math.max(g, 0.05) * ringScale
                        e.ring.Size = Vector3.new(4.2 * pulse, 0.05, 4.2 * pulse)
                        e.ring.CFrame = CFrame.new(hrp.Position.X, e.gy or hrp.Position.Y - 3, hrp.Position.Z)
                        e.ringGrads[1].Color, e.ringGrads[2].Color = ringSeq, ringSeq
                        e.ringGrads[1].Rotation = (visT * 90) % 360
                        e.ringGrads[2].Rotation = (-visT * 60) % 360
                    end
                    if e.orbit then
                        for k, p in ipairs(e.orbit) do
                            local a = visT * 2 + (k - 1) * math.pi / 2
                            local rr = 1.9 * g * (1 + L * 0.3)
                            p.CFrame = CFrame.new(hrp.Position + Vector3.new(math.cos(a) * rr, math.sin(visT * 3 + k) * 0.7, math.sin(a) * rr))
                            p.Color, p.Transparency = shimmerColor(S.ringShim, k / 4, visT, A, B), (1 - g)
                        end
                    end
                end
            end
        end

        local tgt = X.target
        if S.targetMark and tgt and tgt.Parent and now - X.targetClock < 1.2 then
            local thrp = tgt:FindFirstChild("HumanoidRootPart")
            if thrp then
                if tMark.Parent ~= visFolder then tMark.Parent = visFolder end
                tMark.CFrame = CFrame.new(thrp.Position.X, groundY(tgt, thrp), thrp.Position.Z)
                local pulse = 1 + math.sin(visT * 6) * 0.08
                tMark.Size = Vector3.new(5.4 * pulse, 0.05, 5.4 * pulse)
                for _, gr in ipairs(tGrads) do gr.Color = ringSeq end
                tGrads[1].Rotation = (-visT * 140) % 360
                tGrads[2].Rotation = (visT * 100) % 360
            elseif tMark.Parent then tMark.Parent = nil end
        elseif tMark.Parent then
            tMark.Parent = nil
        end
    end)

    -- ===== NAMETAG / ESP / CHAMS =====
    local espData = {}
    local function killEsp(char)
        local d = espData[char]
        if d then
            pcall(function() if d.box then d.box:Destroy() end end)
            pcall(function() if d.bill then d.bill:Destroy() end end)
            pcall(function() if d.chams then d.chams:Destroy() end end)
            espData[char] = nil
        end
    end

    loop("esp", 0.15, function()
        if not (S.esp or S.nametag or S.chams) then
            for char in pairs(espData) do killEsp(char) end
            return
        end
        local col = accent()
        local myHrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        for _, plr in ipairs(Players:GetPlayers()) do
            local char = plr.Character
            if plr ~= lp and char and not espData[char] then
                local hrp = char:FindFirstChild("HumanoidRootPart")
                local colPart = char:FindFirstChild("VoxelFallbackCollider") or hrp
                if colPart then
                    local box = mk("SelectionBox", {Adornee = colPart, LineThickness = 0.08, Color3 = col, SurfaceTransparency = 1}, sg)
                    local bill = mk("BillboardGui", {Adornee = getHead(char) or colPart, Size = UDim2.fromOffset(200, 50),
                        StudsOffset = Vector3.new(0, 3.5, 0), AlwaysOnTop = true, LightInfluence = 0}, sg)
                    local nm = mk("TextLabel", {Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = plr.Name,
                        TextColor3 = C.white, TextStrokeColor3 = C.black, TextStrokeTransparency = 0.3, TextSize = 13,
                        Font = Enum.Font.GothamBold}, bill)
                    local hp = mk("TextLabel", {Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 18),
                        BackgroundTransparency = 1, Text = "? Здоровья", TextColor3 = col, TextStrokeColor3 = C.black,
                        TextStrokeTransparency = 0.3, TextSize = 12, Font = Enum.Font.GothamBold}, bill)
                    local barBg = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 36),
                        Size = UDim2.fromOffset(90, 5), BackgroundColor3 = C.off, BorderSizePixel = 0}, bill)
                    corner(barBg, UDim.new(1, 0))
                    local barFill = mk("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = col, BorderSizePixel = 0}, barBg)
                    corner(barFill, UDim.new(1, 0))
                    espData[char] = {box = box, bill = bill, hp = hp, nm = nm, fill = barFill, name = plr.Name}
                end
            end
        end
        for char, data in pairs(espData) do
            if not char or not char.Parent then
                killEsp(char)
            else
                local hum = char:FindFirstChildOfClass("Humanoid")
                local hrp = char:FindFirstChild("HumanoidRootPart")
                if hum then
                    data.hp.Text = string.format("%d Здоровья", math.floor(hum.Health + 0.5))
                    local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                    data.fill.Size = UDim2.new(ratio, 0, 1, 0)
                    data.fill.BackgroundColor3 = Color3.fromRGB(255, 70, 70):Lerp(col, ratio)
                end
                if myHrp and hrp then
                    data.nm.Text = string.format("%s  [%dm]", data.name, math.floor((hrp.Position - myHrp.Position).Magnitude))
                end
                data.hp.TextColor3 = col
                data.box.Color3 = col
                data.box.Visible = S.esp
                data.bill.Enabled = S.nametag
                if S.chams and not data.chams then
                    data.chams = mk("Highlight", {FillColor = col, FillTransparency = 0.6, OutlineColor = C.black, Adornee = char}, sg)
                elseif data.chams and S.chams then
                    data.chams.FillColor = col
                elseif not S.chams and data.chams then
                    data.chams:Destroy()
                    data.chams = nil
                end
            end
        end
    end)

    -- ===== TRACERS (линии от низа экрана к игрокам) =====
    local lines = {}
    bind(RunService.RenderStepped, "tracers", function()
        if not S.tracers then
            for k, f in pairs(lines) do f:Destroy(); lines[k] = nil end
            return
        end
        local cam = workspace.CurrentCamera
        if not cam then return end
        local vp = cam.ViewportSize
        local s = scale.Scale
        local ax, ay = vp.X / 2, vp.Y
        local col = accent()
        local seen = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            local char = plr.Character
            local hrp = plr ~= lp and char and char:FindFirstChild("HumanoidRootPart")
            if hrp then
                seen[plr] = true
                local v = cam:WorldToViewportPoint(hrp.Position)
                local f = lines[plr]
                if v.Z > 0 then
                    if not f then
                        f = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, ZIndex = 5}, sg)
                        lines[plr] = f
                    end
                    local dx, dy = v.X - ax, v.Y - ay
                    local len = math.sqrt(dx * dx + dy * dy)
                    f.Size = UDim2.fromOffset(len / s, 1.6 / s)
                    f.Position = UDim2.fromOffset((ax + dx / 2) / s, (ay + dy / 2) / s)
                    f.Rotation = math.deg(math.atan2(dy, dx))
                    f.BackgroundColor3 = col
                    f.BackgroundTransparency = 0.35
                    f.Visible = true
                elseif f then
                    f.Visible = false
                end
            end
        end
        for plr, f in pairs(lines) do
            if not seen[plr] then f:Destroy(); lines[plr] = nil end
        end
    end)

    onUnload(function()
        for char in pairs(vis) do killVis(char) end
        for char in pairs(espData) do killEsp(char) end
        for k, f in pairs(lines) do pcall(function() f:Destroy() end); lines[k] = nil end
    end)
end)

-- =====================================================================
-- 5. MOVEMENT
-- =====================================================================
section("movement", function()
    local groundY = X.groundY
    local ORIG = {zoom = lp.CameraMaxZoomDistance}

    X.applyFpsCap = function()
        if EXE.fps then pcall(EXE.fps, X.FPS_VALUES[S.fpsCap + 1] or 60) end
    end
    X.applyFpsCap()
    onUnload(function() if EXE.fps then pcall(EXE.fps, 60) end end)

    -- speed
    local wsOrig = setmetatable({}, {__mode = "k"})
    loop("speed", 0.1, function()
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not hum then return end
        if S.speedOn then
            if wsOrig[hum] == nil then wsOrig[hum] = hum.WalkSpeed end
            if hum.WalkSpeed ~= S.walkSpeed then hum.WalkSpeed = S.walkSpeed end
        elseif wsOrig[hum] ~= nil then
            hum.WalkSpeed = wsOrig[hum]
            wsOrig[hum] = nil
        end
    end)
    onUnload(function()
        local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        if hum and wsOrig[hum] ~= nil then hum.WalkSpeed = wsOrig[hum] end
    end)

    -- noclip
    local ncOrig = setmetatable({}, {__mode = "k"})
    loop("noclip", 0.2, function()
        local ch = lp.Character
        if S.noClip and ch then
            for _, d in ipairs(ch:GetDescendants()) do
                if d:IsA("BasePart") and d.CanCollide then
                    ncOrig[d] = true
                    d.CanCollide = false
                end
            end
        elseif not S.noClip then
            for p in pairs(ncOrig) do
                pcall(function() p.CanCollide = true end)
                ncOrig[p] = nil
            end
        end
    end)
    onUnload(function() for p in pairs(ncOrig) do pcall(function() p.CanCollide = true end) end end)

    loop("antivoid", 0.2, function()
        if not S.antiVoid then return end
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if hrp and hrp.Position.Y < -50 then hrp.CFrame = CFrame.new(hrp.Position.X, 100, hrp.Position.Z) end
    end)
    loop("antikb", 0.05, function()
        if not S.antiKb then return end
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if hrp then
            local v = hrp.Velocity
            if v.Y > 15 then hrp.Velocity = Vector3.new(v.X * 0.5, 0, v.Z * 0.5) end
        end
    end)
    bind(lp.Idled, "antiafk", function()
        if DEAD or not S.antiAfk then return end
        VU:CaptureController()
        VU:ClickButton2(Vector2.new(0, 0))
    end)
    loop("infitems", 2, function()
        if not S.infItems then return end
        local bp = lp:FindFirstChild("Backpack")
        if bp then
            for _, it in ipairs(bp:GetChildren()) do
                if it:IsA("Tool") and it:GetAttribute("Count") ~= nil then it:SetAttribute("Count", 999) end
            end
        end
    end)

    -- ===== AUTO JUMP / BUNNY HOP =====
    -- 3 метода прыжка: Humanoid, импульс (скорость вверх), клавиша Space (VirtualInputManager).
    -- В режиме "Авто" скрипт сам переключает метод, если прыжок не поднимает персонажа.
    local jumpRP = RaycastParams.new()
    jumpRP.FilterType = Enum.RaycastFilterType.Exclude
    local function isGrounded(ch, hrp, hum)
        local vy = hrp.AssemblyLinearVelocity.Y
        if math.abs(vy) > 8 then return false end
        jumpRP.FilterDescendantsInstances = {ch, X.visFolder}
        local len = math.max(4.5, hum.HipHeight + hrp.Size.Y / 2 + 2)
        if workspace:Raycast(hrp.Position, Vector3.new(0, -len, 0), jumpRP) then return true end
        local st = hum:GetState()
        if st == Enum.HumanoidStateType.Running or st == Enum.HumanoidStateType.RunningNoPhysics
            or st == Enum.HumanoidStateType.Landed then
            return true
        end
        return hum.FloorMaterial ~= Enum.Material.Air
    end

    local JUMP_NAMES = {"Humanoid", "Импульс", "Клавиша"}
    local autoM, jumpFails, lastJump = 1, 0, 0

    local function doJump(m, hum, hrp, md)
        local v = hrp.AssemblyLinearVelocity
        local hv = Vector3.new(v.X, 0, v.Z)
        local boosted = false
        if S.bunnyHop and S.bhopBoost > 0 and md.Magnitude > 0.1 then
            hv = md.Unit * math.max(S.bhopBoost, hv.Magnitude)
            boosted = true
        end
        if m == 2 then
            hrp.AssemblyLinearVelocity = Vector3.new(hv.X, S.jumpPower, hv.Z)
            return
        end
        if m == 1 then
            pcall(function()
                if hum.UseJumpPower then
                    if hum.JumpPower < 30 then hum.JumpPower = 50 end
                elseif hum.JumpHeight < 4 then
                    hum.JumpHeight = 7.2
                end
                hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
            end)
            hum.Jump = true
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
        else
            pcall(function()
                local vim = game:GetService("VirtualInputManager")
                vim:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
                task.delay(0.05, function() vim:SendKeyEvent(false, Enum.KeyCode.Space, false, game) end)
            end)
        end
        if boosted then
            local cv = hrp.AssemblyLinearVelocity
            hrp.AssemblyLinearVelocity = Vector3.new(hv.X, cv.Y, hv.Z)
        end
    end

    bind(RunService.Heartbeat, "autojump", function()
        if DEAD or not (S.autoJump or S.bunnyHop) then return end
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if not hum or not hrp or hum.Health <= 0 then return end
        local md = hum.MoveDirection
        if not isGrounded(ch, hrp, hum) then
            -- air-strafe: в воздухе плавно поворачиваем скорость в сторону стика, не теряя её
            if S.bunnyHop and S.airStrafe and md.Magnitude > 0.1 then
                local v = hrp.AssemblyLinearVelocity
                local hv = Vector3.new(v.X, 0, v.Z)
                local sp = hv.Magnitude
                if sp > 3 then
                    local nd = hv.Unit:Lerp(md.Unit, 0.1)
                    if nd.Magnitude > 0.01 then
                        nd = nd.Unit * sp
                        hrp.AssemblyLinearVelocity = Vector3.new(nd.X, v.Y, nd.Z)
                    end
                end
            end
            return
        end
        if S.bunnyHop and not S.autoJump and md.Magnitude < 0.1 then return end
        local now = os.clock()
        if now - lastJump < 0.14 then return end
        lastJump = now
        local m = (S.jumpMethod == 0) and autoM or S.jumpMethod
        doJump(m, hum, hrp, md)
        if S.jumpMethod == 0 then
            task.delay(0.16, function()
                local ok, vy = pcall(function() return hrp.AssemblyLinearVelocity.Y end)
                if ok and vy > 10 then
                    jumpFails = 0
                else
                    jumpFails = jumpFails + 1
                    if jumpFails >= 3 then
                        jumpFails = 0
                        autoM = autoM % 3 + 1
                        notify("Прыжок: метод " .. JUMP_NAMES[autoM], 1.6)
                    end
                end
            end)
        end
    end)

    bind(UIS.JumpRequest, "infjump", function()
        if DEAD or not S.infJump then return end
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if hum and hrp then
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
            local v = hrp.AssemblyLinearVelocity
            if v.Y < 20 then hrp.AssemblyLinearVelocity = Vector3.new(v.X, S.jumpPower, v.Z) end
        end
    end)

    -- fly
    local flyBV
    local function killFly()
        if flyBV then pcall(function() flyBV:Destroy() end); flyBV = nil end
    end
    bind(RunService.Heartbeat, "fly", function()
        if DEAD then return end
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if S.fly and hrp and hum and hum.Health > 0 then
            if not flyBV or flyBV.Parent ~= hrp then
                killFly()
                flyBV = mk("BodyVelocity", {MaxForce = Vector3.new(1e9, 1e9, 1e9), Velocity = Vector3.zero}, hrp)
            end
            local cam = workspace.CurrentCamera
            local md = hum.MoveDirection
            local vel = Vector3.zero
            if cam and md.Magnitude > 0.05 then
                local look = cam.CFrame.LookVector
                local fl = Vector3.new(look.X, 0, look.Z)
                fl = fl.Magnitude > 1e-3 and fl.Unit or Vector3.new(0, 0, -1)
                local fr = Vector3.new(-fl.Z, 0, fl.X)
                vel = look * md:Dot(fl) * S.flySpeed + fr * md:Dot(fr) * S.flySpeed
            end
            if hum.Jump then vel = vel + Vector3.new(0, S.flySpeed, 0) end
            flyBV.Velocity = vel
        elseif flyBV then
            killFly()
        end
    end)
    onUnload(killFly)

    -- waypoint
    X.wpSave = function()
        local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if hrp then X.wp = hrp.CFrame; notify("Точка сохранена", 1.6) end
    end
    X.wpTp = function()
        local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if hrp and X.wp then hrp.CFrame = X.wp; notify("ТП к точке", 1.6) else notify("Точка не задана", 1.6) end
    end

    -- fps boost
    local boost = {on = false, list = {}, post = {}, shadows = true}
    X.setBoost = function(on)
        if on and not boost.on then
            boost.on = true
            boost.shadows = Lighting.GlobalShadows
            pcall(function() Lighting.GlobalShadows = false end)
            pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
            for _, d in ipairs(workspace:GetDescendants()) do
                if (d:IsA("ParticleEmitter") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles")
                    or d:IsA("Trail") or d:IsA("Beam")) and d.Enabled and d.Name ~= "XhazgTrail"
                    and not d:IsDescendantOf(X.visFolder) and not (d.Parent and d.Parent.Name:find("^XhazgAtmo")) then
                    boost.list[#boost.list + 1] = d
                    pcall(function() d.Enabled = false end)
                end
            end
            for _, d in ipairs(Lighting:GetChildren()) do
                if d:IsA("PostEffect") and d.Enabled then
                    boost.post[#boost.post + 1] = d
                    pcall(function() d.Enabled = false end)
                end
            end
        elseif not on and boost.on then
            boost.on = false
            pcall(function() Lighting.GlobalShadows = boost.shadows end)
            for _, d in ipairs(boost.list) do pcall(function() d.Enabled = true end) end
            for _, d in ipairs(boost.post) do pcall(function() d.Enabled = true end) end
            boost.list, boost.post = {}, {}
        end
    end
    onUnload(function() X.setBoost(false) end)

    -- trail
    local function cleanTrail()
        local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            for _, n in ipairs({"XhazgTrail", "XhazgA0", "XhazgA1"}) do
                local o = hrp:FindFirstChild(n)
                if o then o:Destroy() end
            end
        end
    end
    loop("trail", 0.5, function()
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local tr = hrp:FindFirstChild("XhazgTrail")
        if S.trail then
            if not tr then
                local a0 = mk("Attachment", {Name = "XhazgA0", Position = Vector3.new(0, 0.8, 0)}, hrp)
                local a1 = mk("Attachment", {Name = "XhazgA1", Position = Vector3.new(0, -0.8, 0)}, hrp)
                tr = mk("Trail", {Name = "XhazgTrail", Attachment0 = a0, Attachment1 = a1, Lifetime = 0.6,
                    LightEmission = 1, MinLength = 0.05,
                    Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1)})}, hrp)
            end
            tr.Color = ColorSequence.new(accent())
        elseif tr then
            cleanTrail()
        end
    end)
    onUnload(cleanTrail)

    -- круги при прыжке
    local function hookChar(ch)
        local hum = ch:WaitForChild("Humanoid", 5)
        if not hum then return end
        bind(hum.StateChanged, "jumpring", function(_, new)
            if DEAD or not S.jumpCircle then return end
            if new == Enum.HumanoidStateType.Jumping then
                local hrp = ch:FindFirstChild("HumanoidRootPart")
                if hrp then X.shock(Vector3.new(hrp.Position.X, groundY(ch, hrp), hrp.Position.Z), 7, accent(), 0.7) end
            end
        end)
    end
    bind(lp.CharacterAdded, "char-hook", function(ch) task.spawn(hookChar, ch) end)
    if lp.Character then task.spawn(hookChar, lp.Character) end

    -- fov / zoom
    local origFov
    bind(RunService.RenderStepped, "fov", function()
        local cam = workspace.CurrentCamera
        if not cam or DEAD then return end
        if S.fovOn then
            if not origFov then origFov = cam.FieldOfView end
            cam.FieldOfView = S.fov
        elseif origFov then
            cam.FieldOfView = origFov
            origFov = nil
        end
    end)
    onUnload(function()
        if origFov and workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = origFov end
        lp.CameraMaxZoomDistance = ORIG.zoom
    end)
    local zoomWas = false
    loop("zoom", 0.5, function()
        if S.zoom ~= zoomWas then
            zoomWas = S.zoom
            lp.CameraMaxZoomDistance = zoomWas and 400 or ORIG.zoom
        end
    end)
end)

-- =====================================================================
-- 6. ATMO (мир: снег, дождь, звездопад, метеоры, лепестки, светлячки, свет, виньетка)
-- =====================================================================
section("atmo", function()
    local newPart, visFolder = X.newPart, X.visFolder
    local ORIG = {ambient = Lighting.Ambient, outdoor = Lighting.OutdoorAmbient, brightness = Lighting.Brightness,
        shadows = Lighting.GlobalShadows, fog = Lighting.FogEnd}

    -- ----- свет -----
    local lightTouched, fogTouched = false, false
    loop("lighting", 0.5, function()
        if S.fullbright then
            if not lightTouched then
                lightTouched = true
                ORIG.ambient, ORIG.outdoor = Lighting.Ambient, Lighting.OutdoorAmbient
                ORIG.brightness, ORIG.shadows = Lighting.Brightness, Lighting.GlobalShadows
            end
            Lighting.Ambient = Color3.fromRGB(200, 200, 200)
            Lighting.OutdoorAmbient = Color3.fromRGB(200, 200, 200)
            Lighting.Brightness = 3
            Lighting.GlobalShadows = false
        elseif lightTouched then
            Lighting.Ambient, Lighting.OutdoorAmbient = ORIG.ambient, ORIG.outdoor
            Lighting.Brightness, Lighting.GlobalShadows = ORIG.brightness, ORIG.shadows
            lightTouched = false
        end
        if S.noFog then
            if not fogTouched then fogTouched = true; ORIG.fog = Lighting.FogEnd end
            Lighting.FogEnd = 1e6
        elseif fogTouched then
            Lighting.FogEnd = ORIG.fog
            fogTouched = false
        end
        if S.timeOn then Lighting.ClockTime = S.clockTime end
    end)
    onUnload(function()
        if lightTouched then
            Lighting.Ambient, Lighting.OutdoorAmbient = ORIG.ambient, ORIG.outdoor
            Lighting.Brightness, Lighting.GlobalShadows = ORIG.brightness, ORIG.shadows
        end
        if fogTouched then Lighting.FogEnd = ORIG.fog end
    end)

    -- ----- погодные частицы: части следуют за камерой -----
    local function mkPart(name, size)
        return mk("Part", {Name = name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
            Transparency = 1, Size = size, CastShadow = false}, workspace)
    end
    local skyPart = mkPart("XhazgAtmo", Vector3.new(90, 1, 90))
    local groundPart = mkPart("XhazgAtmoFire", Vector3.new(60, 5, 60))
    onUnload(function()
        pcall(function() skyPart:Destroy() end)
        pcall(function() groundPart:Destroy() end)
    end)

    local TEX_SPARK = "rbxasset://textures/particles/sparkles_main.dds"
    local TEX_SMOKE = "rbxasset://textures/particles/smoke_main.dds"
    local function fade(a, b, c)
        return NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, a),
            NumberSequenceKeypoint.new(0.85, b), NumberSequenceKeypoint.new(1, c)})
    end
    local function constSize(s) return NumberSequence.new({NumberSequenceKeypoint.new(0, s), NumberSequenceKeypoint.new(1, s)}) end

    local emitters = {}
    local function addEmitter(name, parentPart, acc, props)
        props.Acceleration = acc
        local e = mk("ParticleEmitter", props, parentPart)
        e.Enabled = false
        emitters[name] = {e = e, base = props.Rate, acc = acc}
    end

    addEmitter("snow", skyPart, Vector3.new(0, -2, 0), {
        Texture = TEX_SPARK, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)), LightEmission = 0.4,
        Rate = 160, Lifetime = NumberRange.new(7, 10), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(25, 25),
        EmissionDirection = Enum.NormalId.Bottom, Size = constSize(0.28), Transparency = fade(0.1, 0.2, 1),
        RotSpeed = NumberRange.new(-60, 60), Rotation = NumberRange.new(0, 360)})
    addEmitter("rain", skyPart, Vector3.new(0, -60, 0), {
        Texture = TEX_SMOKE, Color = ColorSequence.new(Color3.fromRGB(170, 205, 255)), LightEmission = 0.5,
        Rate = 380, Lifetime = NumberRange.new(0.6, 0.9), Speed = NumberRange.new(40, 60), SpreadAngle = Vector2.new(2, 2),
        EmissionDirection = Enum.NormalId.Bottom, Size = constSize(0.22), Transparency = fade(0.35, 0.45, 1),
        Orientation = Enum.ParticleOrientation.VelocityParallel})
    addEmitter("stars", skyPart, Vector3.new(0, -3, 0), {
        Texture = TEX_SPARK, LightEmission = 1, Rate = 36, Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(2, 5),
        SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Bottom, Size = constSize(1.5),
        Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 232, 130)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 200, 90))}),
        Transparency = fade(0.05, 0.2, 1), RotSpeed = NumberRange.new(-180, 180), Rotation = NumberRange.new(0, 360)})
    addEmitter("petals", skyPart, Vector3.new(3, -2.5, 1), {
        Texture = TEX_SPARK, Color = ColorSequence.new(Color3.fromRGB(255, 150, 195)), LightEmission = 0.3,
        Rate = 40, Lifetime = NumberRange.new(8, 11), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(40, 40),
        EmissionDirection = Enum.NormalId.Bottom, Size = constSize(0.5), Transparency = fade(0.1, 0.25, 1),
        RotSpeed = NumberRange.new(-120, 120), Rotation = NumberRange.new(0, 360)})
    addEmitter("fireflies", groundPart, Vector3.new(0, 0.3, 0), {
        Texture = TEX_SPARK, Color = ColorSequence.new(Color3.fromRGB(210, 255, 120)), LightEmission = 1,
        Rate = 10, Lifetime = NumberRange.new(5, 7), Speed = NumberRange.new(0.4, 1.2), SpreadAngle = Vector2.new(180, 180),
        EmissionDirection = Enum.NormalId.Top, Size = constSize(0.4),
        Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.1),
            NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(0.8, 0.1), NumberSequenceKeypoint.new(1, 1)})})

    bind(RunService.RenderStepped, "atmo-follow", function()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local p = cam.CFrame.Position
        skyPart.CFrame = CFrame.new(p.X, p.Y + 38, p.Z)
        groundPart.CFrame = CFrame.new(p.X, p.Y - 2, p.Z)
    end)

    loop("atmo-apply", 0.3, function()
        local k = S.atmoRate / 100
        local flags = {snow = S.snow, rain = S.rain, stars = S.stars, petals = S.petals, fireflies = S.fireflies}
        for name, d in pairs(emitters) do
            local on = flags[name] and true or false
            if d.e.Enabled ~= on then d.e.Enabled = on end
            if on then
                d.e.Rate = d.base * k
                local w = S.atmoWind * (name == "rain" and 1.2 or 0.4)
                d.e.Acceleration = Vector3.new(d.acc.X + w, d.acc.Y, d.acc.Z)
            end
        end
    end)

    -- ----- падающие метеоры (звёзды с хвостом) -----
    local function spawnMeteor()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local cp = cam.CFrame.Position
        local ang = math.random() * math.pi * 2
        local dist = 140 + math.random() * 80
        local start = cp + Vector3.new(math.cos(ang) * dist, 90 + math.random() * 60, math.sin(ang) * dist)
        local tangent = Vector3.new(-math.sin(ang), 0, math.cos(ang)) * (math.random() < 0.5 and 1 or -1)
        local dir = (tangent * 0.6 + Vector3.new(0, -0.8, 0)).Unit
        local stop = start + dir * 260
        local col = accent()
        local p = newPart(visFolder, Enum.PartType.Ball, Vector3.new(1.4, 1.4, 1.4))
        p.Color = col
        p.Position = start
        local a0 = mk("Attachment", {Position = Vector3.new(0, 0.6, 0)}, p)
        local a1 = mk("Attachment", {Position = Vector3.new(0, -0.6, 0)}, p)
        mk("Trail", {Attachment0 = a0, Attachment1 = a1, Lifetime = 0.9, LightEmission = 1, MinLength = 0,
            Color = ColorSequence.new(col, C.white),
            Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)}),
            WidthScale = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)})}, p)
        TweenService:Create(p, TweenInfo.new(1.7, Enum.EasingStyle.Linear), {Position = stop}):Play()
        task.delay(2.8, function() if p then p:Destroy() end end)
    end
    local nextMeteor = 0
    loop("meteors", 0.25, function()
        if not S.meteors then return end
        local now = os.clock()
        if now >= nextMeteor then
            spawnMeteor()
            nextMeteor = now + (2 + math.random() * 4) / math.max(S.atmoRate / 100, 0.2)
        end
    end)

    -- ----- красная виньетка при низком HP (оверлей без UIScale) -----
    local vigFrames = {}
    local function mkEdge(size, pos, anchor, rot)
        local f = mk("Frame", {Size = size, Position = pos, AnchorPoint = anchor, BackgroundColor3 = Color3.fromRGB(255, 20, 20),
            BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 8}, sg2)
        mk("UIGradient", {Rotation = rot, Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})}, f)
        vigFrames[#vigFrames + 1] = f
    end
    mkEdge(UDim2.new(1, 0, 0.25, 0), UDim2.fromScale(0, 0), Vector2.new(0, 0), 90)
    mkEdge(UDim2.new(1, 0, 0.25, 0), UDim2.fromScale(0, 1), Vector2.new(0, 1), 270)
    mkEdge(UDim2.new(0.16, 0, 1, 0), UDim2.fromScale(0, 0), Vector2.new(0, 0), 0)
    mkEdge(UDim2.new(0.16, 0, 1, 0), UDim2.fromScale(1, 0), Vector2.new(1, 0), 180)
    loop("vignette", 0.05, function()
        local show, intensity = false, 0
        if S.lowHpFx then
            local ch = lp.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local frac = hum.Health / math.max(hum.MaxHealth, 1)
                if frac < 0.35 then show, intensity = true, (0.35 - frac) / 0.35 end
            end
        end
        local tr = 1
        if show then tr = 1 - math.clamp(0.35 + intensity * 0.55 + math.sin(os.clock() * 5) * 0.12, 0, 1) end
        for _, f in ipairs(vigFrames) do
            f.Visible = show
            f.BackgroundTransparency = tr
        end
    end)
end)

-- =====================================================================
-- 7. HUD (watermark, perf, target HUD, radar, crosshair, hit marker)
-- =====================================================================
section("hud", function()
    local wm = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10),
        Size = UDim2.fromOffset(330, 26), BackgroundColor3 = C.bg, BackgroundTransparency = 0.15,
        BorderSizePixel = 0, ZIndex = 90}, sg)
    corner(wm, UDim.new(1, 0))
    themeReg(mk("UIStroke", {Transparency = 0.6, Thickness = 1}, wm), "Color")
    local wmLbl = mk("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextColor3 = C.white,
        TextSize = 12, Font = Enum.Font.GothamBold, ZIndex = 91, Text = "xhazg"}, wm)
    loop("watermark", 0.5, function()
        wm.Visible = S.watermark
        if S.watermark then
            wmLbl.Text = string.format("xhazg %s | %dms | %d FPS | K %d | %s", VERSION,
                math.floor(X.pingMs), math.floor(X.fps), X.kills, AUTHOR)
        end
    end)

    local perfLbl = mk("TextLabel", {Size = UDim2.fromOffset(200, 96), Position = UDim2.new(0, 12, 0, 70),
        BackgroundColor3 = C.bg, BackgroundTransparency = 0.25, BorderSizePixel = 0, TextColor3 = C.white,
        TextSize = 11, Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, Visible = false, ZIndex = 90, Text = ""}, sg)
    corner(perfLbl, UDim.new(0, 8))
    loop("perfhud", 0.5, function()
        perfLbl.Visible = S.perfHud
        if not S.perfHud then return end
        local mem, hb, inst = 0, 0, 0
        pcall(function() mem = Stats:GetTotalMemoryUsageMb() end)
        pcall(function() hb = Stats.HeartbeatTimeMs end)
        pcall(function() inst = Stats.InstanceCount end)
        local visN = 0
        for _ in pairs(X.vis or {}) do visN = visN + 1 end
        perfLbl.Text = string.format(" FPS   %d\n PING  %d ms\n MEM   %d MB\n HB    %.1f ms\n INST  %d\n VIS   %d  ERR %d",
            math.floor(X.fps), math.floor(X.pingMs), math.floor(mem), hb, inst, visN, ERR.count)
    end)

    local thud = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 48),
        Size = UDim2.fromOffset(220, 54), BackgroundColor3 = C.bg, BackgroundTransparency = 0.1,
        BorderSizePixel = 0, Visible = false, ZIndex = 90}, sg)
    corner(thud, UDim.new(0, 10))
    themeReg(mk("UIStroke", {Transparency = 0.6}, thud), "Color")
    local thName = mk("TextLabel", {Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 6), BackgroundTransparency = 1,
        TextColor3 = C.white, TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 91}, thud)
    local thBarBg = mk("Frame", {Size = UDim2.new(1, -16, 0, 8), Position = UDim2.fromOffset(8, 30), BackgroundColor3 = C.off,
        BorderSizePixel = 0, ZIndex = 91}, thud)
    corner(thBarBg, UDim.new(1, 0))
    local thFill = mk("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.white, BorderSizePixel = 0, ZIndex = 92}, thBarBg)
    corner(thFill, UDim.new(1, 0))
    local thHp = mk("TextLabel", {Size = UDim2.new(1, -16, 0, 12), Position = UDim2.fromOffset(8, 40), BackgroundTransparency = 1,
        TextColor3 = C.sub, TextSize = 10, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 91}, thud)
    local thCur = 1
    loop("target-hud", 0.05, function()
        local show = false
        local t = X.target
        if S.targetHud and t and t.Parent and os.clock() - X.targetClock < 1.5 then
            local hum = t:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                show = true
                local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                thCur = thCur + (ratio - thCur) * 0.3
                thFill.Size = UDim2.new(thCur, 0, 1, 0)
                thFill.BackgroundColor3 = accent()
                thName.Text = t.Name
                thHp.Text = string.format("%d / %d", math.floor(hum.Health + 0.5), math.floor(hum.MaxHealth))
            end
        end
        thud.Visible = show
    end)

    -- radar
    local R = 56
    local radar = mk("Frame", {Position = UDim2.new(0, 12, 0, 180), Size = UDim2.fromOffset(R * 2, R * 2),
        BackgroundColor3 = C.bg, BackgroundTransparency = 0.3, BorderSizePixel = 0, Visible = false,
        ZIndex = 90, ClipsDescendants = true}, sg)
    corner(radar, UDim.new(1, 0))
    themeReg(mk("UIStroke", {Thickness = 1.5, Transparency = 0.4}, radar), "Color")
    mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = C.white, BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 91}, radar)
    mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 1, 1, 0),
        BackgroundColor3 = C.white, BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 91}, radar)
    corner(mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(6, 6),
        BackgroundColor3 = C.white, BorderSizePixel = 0, ZIndex = 93}, radar), UDim.new(1, 0))
    local dots = {}
    loop("radar", 0.1, function()
        radar.Visible = S.radar
        if not S.radar then return end
        local cam = workspace.CurrentCamera
        local myHrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if not cam or not myHrp then return end
        local look = cam.CFrame.LookVector
        local fl = Vector3.new(look.X, 0, look.Z)
        fl = fl.Magnitude > 1e-3 and fl.Unit or Vector3.new(0, 0, -1)
        local fr = Vector3.new(-fl.Z, 0, fl.X)
        local col = accent()
        local seen = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            local char = plr.Character
            local hrp = plr ~= lp and char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then
                seen[plr] = true
                local rel = hrp.Position - myHrp.Position
                local rx, rz = rel:Dot(fr), rel:Dot(fl)
                local dist = math.sqrt(rx * rx + rz * rz)
                local d = dots[plr]
                if dist <= S.radarRange then
                    if not d then
                        d = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 6),
                            BorderSizePixel = 0, ZIndex = 92}, radar)
                        corner(d, UDim.new(1, 0))
                        dots[plr] = d
                    end
                    local k = (R - 4) / S.radarRange
                    d.Position = UDim2.fromOffset(R + rx * k, R - rz * k)
                    local isT = X.target == char and os.clock() - X.targetClock < 1.5
                    d.BackgroundColor3 = isT and Color3.fromRGB(255, 80, 80) or col
                    d.Size = isT and UDim2.fromOffset(8, 8) or UDim2.fromOffset(6, 6)
                    d.Visible = true
                elseif d then
                    d.Visible = false
                end
            end
        end
        for plr, d in pairs(dots) do
            if not seen[plr] then d:Destroy(); dots[plr] = nil end
        end
    end)

    -- crosshair (оверлей без масштаба)
    local cross = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Visible = false, ZIndex = 95}, sg2)
    local crossParts = {}
    for _, d in ipairs({{0, -9, 2, 7}, {0, 9, 2, 7}, {-9, 0, 7, 2}, {9, 0, 7, 2}, {0, 0, 2, 2}}) do
        crossParts[#crossParts + 1] = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, d[1], 0.5, d[2]),
            Size = UDim2.fromOffset(d[3], d[4]), BorderSizePixel = 0, ZIndex = 95}, cross)
    end
    loop("crosshair", 0.1, function()
        cross.Visible = S.crosshair
        if S.crosshair then
            local col = accent()
            for _, p in ipairs(crossParts) do p.BackgroundColor3 = col end
        end
    end)

    -- hit marker (красный при килле), по центру экрана
    X.hitMarker = function(isKill)
        if not S.hitMarker then return end
        local col = isKill and Color3.fromRGB(255, 80, 80) or C.white
        local holder = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(60, 60), BackgroundTransparency = 1, ZIndex = 96}, sg2)
        for i = 1, 4 do
            local ang = math.rad(45 + (i - 1) * 90)
            local r0, r1 = 8, 8 + (isKill and 18 or 11)
            local b = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(0.5, math.cos(ang) * r0, 0.5, math.sin(ang) * r0),
                Size = UDim2.fromOffset(isKill and 12 or 9, 2), Rotation = math.deg(ang),
                BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = 96}, holder)
            TweenService:Create(b, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Position = UDim2.new(0.5, math.cos(ang) * r1, 0.5, math.sin(ang) * r1), BackgroundTransparency = 1}):Play()
        end
        task.delay(0.3, function() if holder then holder:Destroy() end end)
    end
end)

-- =====================================================================
-- 8. QUICK BUTTONS + CONFIG
-- =====================================================================
section("quick-config", function()
    local quick = {}
    X.quick = quick
    local function killQuick(name)
        if quick[name] then
            pcall(function() quick[name].btn:Destroy() end)
            quick[name] = nil
        end
    end
    local function makeQuick(name, label, onTap, isOn)
        if quick[name] then return end
        local count = 0
        for _ in pairs(quick) do count = count + 1 end
        local btn = mk("TextButton", {Size = UDim2.fromOffset(46, 46),
            Position = UDim2.new(0, 80 + math.floor(count / 6) * 56, 0.5, -150 + (count % 6) * 56),
            BackgroundColor3 = C.bg, BackgroundTransparency = 0.1, BorderSizePixel = 0, Text = label, TextColor3 = C.white,
            TextSize = 11, Font = Enum.Font.GothamBold, Active = true, AutoButtonColor = false, ZIndex = 80}, sg)
        corner(btn, UDim.new(1, 0))
        themeReg(mk("UIStroke", {Thickness = 2, Transparency = 0.2}, btn), "Color")
        makeDrag(btn, btn, onTap)
        quick[name] = {btn = btn, isOn = isOn}
    end
    X.makeQuick, X.killQuick = makeQuick, killQuick
    loop("quick-state", 0.2, function()
        for _, q in pairs(quick) do
            if q.btn.Parent then
                local on = false
                if q.isOn then
                    local ok, r = pcall(q.isOn)
                    on = ok and r and true or false
                end
                q.btn.BackgroundColor3 = on and C.on or C.bg
                q.btn.TextColor3 = on and C.black or C.white
            end
        end
    end)
    onUnload(function() for name in pairs(quick) do killQuick(name) end end)

    X.toolTap = function(pred)
        return function()
            task.spawn(function()
                local ch = lp.Character
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                if not hum then return end
                local held = ch:FindFirstChildOfClass("Tool")
                if held and pred(held) then
                    pcall(function() hum:UnequipTools() end)
                else
                    local it = X.findFirst(pred)
                    if it then X.equip(it) else notify("Предмет не найден", 1.5) end
                end
            end)
        end
    end
    X.toolOn = function(pred)
        return function()
            local ch = lp.Character
            local t = ch and ch:FindFirstChildOfClass("Tool")
            return (t ~= nil and pred(t)) and true or false
        end
    end

    X.QUICK_DEFS = {
        {key = "btnPearl", name = "pearl", label = "PRL", text = "Перл", pk = "pearl"},
        {key = "btnApple", name = "apple", label = "APL", text = "Яблоко", pk = "apple"},
        {key = "btnSword", name = "sword", label = "SWD", text = "Меч", pk = "sword"},
        {key = "btnWeb", name = "web", label = "WEB", text = "Паутина", pk = "web"},
        {key = "btnTotem", name = "totem", label = "TTM", text = "Тотем", pk = "totem"},
        {key = "btnObs", name = "obs", label = "OBS", text = "Обсидиан", pk = "obs"},
        {key = "btnCry", name = "cry", label = "CRY", text = "Кристалл", pk = "cry"},
    }
    X.FEATURE_DEFS = {
        {key = "btnKA", name = "ka", label = "KA", text = "Killaura v1", flag = "killaura"},
        {key = "btnKA2", name = "ka2", label = "KA2", text = "Killaura v2", flag = "ka2"},
        {key = "btnKA3", name = "ka3", label = "KA3", text = "Killaura v3", flag = "ka3"},
        {key = "btnCrystal", name = "acr", label = "ACR", text = "Auto Crystal", flag = "crystal"},
        {key = "btnJump", name = "jmp", label = "JMP", text = "Auto Jump", flag = "autoJump"},
        {key = "btnEsp", name = "esp", label = "ESP", text = "ESP", flag = "esp"},
        {key = "btnFly", name = "fly", label = "FLY", text = "Fly", flag = "fly"},
    }

    -- ===== профили настроек =====
    local VOLATILE = {killaura = true, ka2 = true, ka3 = true, crystal = true, fly = true, noClip = true}
    local SKIP = {profile = true}
    local function profilePath(i) return EXE.dir .. "/profile" .. (i + 1) .. ".json" end
    local function readRaw(path)
        if EXE.fs then
            local ok, r = pcall(function() if isfile(path) then return readfile(path) end end)
            return ok and r or nil
        end
        return genv.XhazgStore[path]
    end
    local function writeRaw(path, data)
        if EXE.fs then return (pcall(writefile, path, data)) end
        genv.XhazgStore[path] = data
        return true
    end
    X.readRaw, X.writeRaw = readRaw, writeRaw

    local function serialize()
        local d = {}
        for k, v in pairs(S) do
            local t = type(v)
            if (t == "boolean" or t == "number") and not SKIP[k] and not tostring(k):find("^btn") then d[k] = v end
        end
        d.__binds = binds
        return HttpService:JSONEncode(d)
    end

    local function applyAfterLoad()
        if X.applyFpsCap then X.applyFpsCap() end
        if X.setBoost then X.setBoost(S.fpsBoost) end
        scale.Scale = S.uiScale / 100
        if X.applyAllHB then X.applyAllHB() end
        local c = X.THEME_COLORS[S.theme + 1] or X.THEME_COLORS[1]
        C.on = c
        for _, t in ipairs(themed) do
            if t[1].Parent then pcall(function() t[1][t[2]] = c end) end
        end
        if X.refreshUI then X.refreshUI() end
    end

    X.saveProfile = function(i, silent)
        local ok = writeRaw(profilePath(i), serialize())
        writeRaw(EXE.dir .. "/last.txt", tostring(i))
        if not silent then notify(ok and ("Профиль " .. (i + 1) .. " сохранён") or "Ошибка сохранения", 2) end
        return ok
    end

    X.loadProfile = function(i, silent)
        local raw = readRaw(profilePath(i))
        if not raw then
            if not silent then notify("Профиль " .. (i + 1) .. " пуст", 2) end
            return false
        end
        local ok, d = pcall(function() return HttpService:JSONDecode(raw) end)
        if not ok or type(d) ~= "table" then
            logErr("config", d)
            if not silent then notify("Файл профиля повреждён", 2.5) end
            return false
        end
        for k, v in pairs(d) do
            if k == "__binds" and type(v) == "table" then
                for a, key in pairs(v) do
                    if binds[a] ~= nil and type(key) == "string" then binds[a] = key end
                end
            elseif S[k] ~= nil and type(S[k]) == type(v) and not SKIP[k] and not tostring(k):find("^btn") then
                S[k] = v
            end
        end
        for k in pairs(VOLATILE) do S[k] = false end
        S.profile = i
        applyAfterLoad()
        if not silent then notify("Профиль " .. (i + 1) .. " загружен", 2) end
        return true
    end

    X.resetAll = function()
        for k, v in pairs(DEFAULTS) do S[k] = v end
        for k, v in pairs(X.DEFAULT_BINDS) do binds[k] = v end
        for name in pairs(quick) do killQuick(name) end
        applyAfterLoad()
        notify("Настройки сброшены", 2)
    end
    X.applyAfterLoad = applyAfterLoad

    local acc = 0
    loop("autosave", 1, function()
        acc = acc + 1
        if S.autoSave and acc >= 20 then
            acc = 0
            X.saveProfile(S.profile, true)
        end
    end)
end)

-- =====================================================================
-- 9. MUSIC (плеер: ID Roblox или прямая ссылка на mp3, плейлист по категориям)
-- =====================================================================
section("music", function()
    local snd = mk("Sound", {Name = "XhazgMusic", Volume = S.musicVol / 100, Looped = false}, SoundService)
    onUnload(function() pcall(function() snd:Destroy() end) end)
    local getasset = getcustomasset or getsynasset
    X.MUSIC_CATS = {"Фонк", "Рок", "Электро", "Другое"}
    local tracks = {}
    X.tracks = tracks
    local cur = {idx = nil, playing = false}
    local MUSIC_FILE = EXE.dir .. "/music.json"

    local function saveMusic()
        local data = {}
        for _, t in ipairs(tracks) do data[#data + 1] = {n = t.name, s = t.src, c = t.cat} end
        local okj, js = pcall(function() return HttpService:JSONEncode(data) end)
        if okj then X.writeRaw(MUSIC_FILE, js) end
    end
    do
        local raw = X.readRaw(MUSIC_FILE)
        if raw then
            local ok, d = pcall(function() return HttpService:JSONDecode(raw) end)
            if ok and type(d) == "table" then
                for _, t in ipairs(d) do
                    if type(t) == "table" and t.n and t.s then
                        tracks[#tracks + 1] = {name = tostring(t.n), src = tostring(t.s), cat = tonumber(t.c) or 3}
                    end
                end
            end
        end
    end

    local function hashStr(s)
        local h = 5381
        for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
        return tostring(h)
    end

    -- ===== поиск звуков в каталоге Roblox (без ID и ссылок от тебя) =====
    -- Честно: это публичный поиск каталога Roblox под капотом, я его отсюда не запускал и не проверял —
    -- Roblox мог поменять этот эндпоинт или закрыть аудио в каталоге. Если поиск ничего не находит
    -- или падает с ошибкой, ниже всё равно остаётся ручное добавление по ID на крайний случай.
    local function catalogSearch(query, cb)
        local url = "https://catalog.roblox.com/v1/search/items/details?Category=Audio&Limit=10&Keyword="
            .. HttpService:UrlEncode(query)
        task.spawn(function()
            local ok, res = pcall(function() return game:HttpGet(url) end)
            if not ok or type(res) ~= "string" then cb(nil, "поиск не отвечает (" .. tostring(res):sub(1, 80) .. ")") return end
            local ok2, data = pcall(function() return HttpService:JSONDecode(res) end)
            if not ok2 or type(data) ~= "table" or type(data.data) ~= "table" then
                cb(nil, "Roblox вернул не то, что ожидалось — поиск сломан")
                return
            end
            local list = {}
            for _, item in ipairs(data.data) do
                if item.id and item.name then
                    list[#list + 1] = {name = tostring(item.name), id = tostring(item.id)}
                end
            end
            if #list == 0 then cb(nil, "ничего не найдено") return end
            cb(list)
        end)
    end
    X.musicSearch = catalogSearch

    -- превращает ID / rbxasset / ссылку в SoundId (ссылки скачиваются в файл и берутся через getcustomasset)
    local function resolveSource(src, cb)
        src = tostring(src or ""):match("^%s*(.-)%s*$")
        if src:match("^%d+$") then cb("rbxassetid://" .. src) return end
        if src:find("^rbxassetid://") or src:find("^rbxasset://") then cb(src) return end
        if src:find("^https?://") then
            if not (getasset and EXE.fs) then cb(nil, "для ссылок нужны getcustomasset и файлы") return end
            task.spawn(function()
                local path = EXE.dir .. "/music_" .. hashStr(src) .. ".mp3"
                local exists = false
                pcall(function() exists = isfile(path) end)
                if not exists then
                    local ok2, data = pcall(function() return game:HttpGet(src, true) end)
                    if not ok2 or type(data) ~= "string" or #data < 2000 then cb(nil, "не скачалось") return end
                    if not pcall(writefile, path, data) then cb(nil, "не записалось в файл") return end
                end
                local ok4, asset = pcall(getasset, path)
                if ok4 and asset then cb(asset) else cb(nil, "getcustomasset не сработал") end
            end)
            return
        end
        cb(nil, "неверный ID или ссылка")
    end

    local playToken = 0
    local function playTrack(i)
        local t = tracks[i]
        if not t then return end
        playToken = playToken + 1
        local token = playToken
        cur.idx = i
        notify("Загружаю: " .. t.name, 1.6)
        resolveSource(t.src, function(id, err)
            if token ~= playToken then return end
            if not id then notify("Ошибка: " .. tostring(err), 3) return end
            snd.SoundId = id
            snd.Volume = S.musicVol / 100
            snd.TimePosition = 0
            snd:Play()
            cur.playing = true
            task.delay(6, function()
                if token == playToken and not DEAD and not snd.IsLoaded then
                    notify("Трек не загрузился (ID закрыт?)", 3)
                end
            end)
        end)
    end

    local function catList(cat)
        local l = {}
        for i, t in ipairs(tracks) do
            if t.cat == cat then l[#l + 1] = i end
        end
        return l
    end
    local function step(dir)
        if #tracks == 0 then notify("Плейлист пуст", 1.6) return end
        local cat = (cur.idx and tracks[cur.idx]) and tracks[cur.idx].cat or S.musicCat
        local list = catList(cat)
        if #list == 0 then notify("В категории пусто", 1.6) return end
        if S.musicShuffle then playTrack(list[math.random(#list)]) return end
        local pos = 1
        for k, i in ipairs(list) do
            if i == cur.idx then pos = k break end
        end
        pos = ((pos - 1 + dir) % #list) + 1
        playTrack(list[pos])
    end

    X.musicPlay, X.musicStep = playTrack, step
    X.musicToggle = function()
        if cur.playing then
            snd:Pause()
            cur.playing = false
        elseif snd.SoundId ~= "" and snd.TimePosition > 0 then
            snd:Resume()
            cur.playing = true
        else
            local list = catList(S.musicCat)
            if #list == 0 then notify("В категории нет треков, добавь во вкладке Музыка", 2.5) return end
            local keep = cur.idx and tracks[cur.idx] and tracks[cur.idx].cat == S.musicCat
            playTrack(keep and cur.idx or list[1])
        end
    end
    X.musicAdd = function(name, src, cat)
        name = tostring(name or ""):match("^%s*(.-)%s*$")
        src = tostring(src or ""):match("^%s*(.-)%s*$")
        if src == "" then return false, "Введи ID или ссылку" end
        if name == "" then name = "Трек " .. (#tracks + 1) end
        tracks[#tracks + 1] = {name = name, src = src, cat = cat}
        saveMusic()
        return true, "Добавлено: " .. name
    end
    X.musicDel = function(i)
        if not tracks[i] then return end
        table.remove(tracks, i)
        if cur.idx == i then cur.idx = nil elseif cur.idx and cur.idx > i then cur.idx = cur.idx - 1 end
        saveMusic()
    end
    X.musicNow = function()
        local t = cur.idx and tracks[cur.idx]
        if not t then return nil, 0, 0 end
        return t.name, snd.TimePosition, snd.TimeLength
    end

    bind(snd.Ended, "music-ended", function()
        cur.playing = false
        if S.musicAuto then step(1) end
    end)

    -- громкость, повтор, бас-пульс эффектов
    loop("music-loud", 0.03, function()
        snd.Looped = S.musicLoop
        snd.Volume = S.musicVol / 100
        local l = 0
        if cur.playing then l = math.clamp(snd.PlaybackLoudness / 500, 0, 1) end
        X.loud = X.loud + (l - X.loud) * 0.35
    end)

    -- мини-плеер на экране (можно перетаскивать)
    local mini = mk("Frame", {Size = UDim2.fromOffset(250, 62), Position = UDim2.new(0, 12, 1, -150),
        BackgroundColor3 = C.bg, BackgroundTransparency = 0.12, BorderSizePixel = 0, Visible = false, Active = true, ZIndex = 85}, sg)
    corner(mini, UDim.new(0, 10))
    themeReg(mk("UIStroke", {Transparency = 0.5, Thickness = 1}, mini), "Color")
    local miniName = mk("TextLabel", {Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 4), BackgroundTransparency = 1,
        Text = "", TextColor3 = C.white, TextSize = 11, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 86}, mini)
    local miniBg = mk("Frame", {Size = UDim2.new(1, -16, 0, 4), Position = UDim2.fromOffset(8, 24), BackgroundColor3 = C.off,
        BorderSizePixel = 0, ZIndex = 86}, mini)
    corner(miniBg, UDim.new(1, 0))
    local miniFill = mk("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.white, BorderSizePixel = 0, ZIndex = 87}, miniBg)
    corner(miniFill, UDim.new(1, 0))
    local bars = {}
    for i = 1, 14 do
        local b = mk("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(8 + (i - 1) * 17, 58),
            Size = UDim2.fromOffset(12, 4), BackgroundColor3 = C.white, BorderSizePixel = 0, ZIndex = 86}, mini)
        corner(b, UDim.new(0, 2))
        bars[i] = b
    end
    makeDrag(mini, mini, function() X.musicToggle() end)
    loop("mini-player", 0.05, function()
        mini.Visible = S.miniPlayer and (cur.idx ~= nil)
        if not mini.Visible then return end
        local name, pos, len = X.musicNow()
        miniName.Text = tostring(name or "")
        miniFill.Size = UDim2.new((len and len > 0) and math.clamp(pos / len, 0, 1) or 0, 0, 1, 0)
        local col = accent()
        miniFill.BackgroundColor3 = col
        for i, b in ipairs(bars) do
            local h = 4
            if cur.playing then
                h = 4 + X.loud * (12 + 20 * math.abs(math.sin(os.clock() * 6 + i * 0.9))) + math.random() * 3
            end
            b.Size = UDim2.fromOffset(12, h)
            b.BackgroundColor3 = col
        end
    end)
end)

-- =====================================================================
-- 10. AUTO CRYSTAL (обсидиан -> кристалл -> взрыв рядом с ногами цели)
-- Сделано без знания механики установки блоков в этой игре: прицел камерой + клик.
-- Способ клика и размер блока настраиваются, есть тесты по шагам.
-- =====================================================================
section("crystal", function()
    local function isObs(t) local n = t.Name:lower(); return n:find("obsidian") or n:find("обсидиан") end
    local function isCry(t) local n = t.Name:lower(); return n:find("crystal") or n:find("кристал") end
    X.pred.obs, X.pred.cry = isObs, isCry

    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    local function groundPoint(pos)
        local list = {X.visFolder}
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then list[#list + 1] = p.Character end
        end
        rp.FilterDescendantsInstances = list
        local r = workspace:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -24, 0), rp)
        return r and r.Position or nil
    end

    -- на короткое время принудительно направляем камеру в точку (поверх стандартной камеры)
    local camLock
    RunService:BindToRenderStep("XhazgCamLock", Enum.RenderPriority.Camera.Value + 1, function()
        if camLock then
            if os.clock() < camLock.untilT then
                local cam = workspace.CurrentCamera
                if cam then cam.CFrame = CFrame.lookAt(cam.CFrame.Position, camLock.point) end
            else
                camLock = nil
            end
        end
    end)
    onUnload(function() pcall(function() RunService:UnbindFromRenderStep("XhazgCamLock") end) end)

    local function aimPoint(point, dur)
        camLock = {point = point, untilT = os.clock() + (dur or 0.3)}
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if hrp then
            local dir = (point - (hrp.Position + Vector3.new(0, 1.5, 0))).Unit
            pcall(function() lp:SetAttribute("FrontCameraAimDirection", dir) end)
        end
    end

    local function clickLeft()
        local cam = workspace.CurrentCamera
        if not cam then return end
        pcall(function()
            VU:Button1Down(Vector2.new(0.5, 0.5), cam.CFrame)
            task.wait(0.03)
            VU:Button1Up(Vector2.new(0.5, 0.5), cam.CFrame)
        end)
    end
    local function clickPlace()
        local cam = workspace.CurrentCamera
        if not cam then return end
        if S.crBtn == 0 then
            local ch = lp.Character
            local tool = ch and ch:FindFirstChildOfClass("Tool")
            if tool then pcall(function() tool:Activate() end) end
        elseif S.crBtn == 1 then
            clickLeft()
        else
            pcall(function()
                VU:Button2Down(Vector2.new(0.5, 0.5), cam.CFrame)
                task.wait(0.03)
                VU:Button2Up(Vector2.new(0.5, 0.5), cam.CFrame)
            end)
        end
    end

    local function holdTool(pred)
        local ch = lp.Character
        local held = ch and ch:FindFirstChildOfClass("Tool")
        if held and pred(held) then return true end
        local t = X.findFirst(pred)
        if not t then return false end
        return X.equip(t)
    end
    local function useAt(pred, point)
        if not holdTool(pred) then return false end
        aimPoint(point, 0.3)
        task.wait(0.1)
        clickPlace()
        task.wait(0.08)
        return true
    end
    local function hitAt(point)
        if X.findFirst(X.pred.sword) then holdTool(X.pred.sword) end
        aimPoint(point, 0.3)
        task.wait(0.1)
        clickLeft()
    end

    local function findEntity(pos, radius)
        local ok, parts = pcall(function() return workspace:GetPartBoundsInRadius(pos, radius) end)
        if not ok then return nil end
        local best, bd = nil, math.huge
        for _, p in ipairs(parts) do
            if not p:IsDescendantOf(X.visFolder) then
                local n = p.Name:lower()
                local pn = p.Parent and p.Parent.Name:lower() or ""
                if n:find("crystal") or n:find("кристал") or pn:find("crystal") or pn:find("кристал") then
                    local d = (p.Position - pos).Magnitude
                    if d < bd then best, bd = p, d end
                end
            end
        end
        return best
    end

    -- один цикл: обсидиан рядом с ногами цели -> кристалл сверху -> удар по кристаллу
    local function cycle(target)
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local thrp = target:FindFirstChild("HumanoidRootPart")
        if not hrp or not thrp then return end
        local g = groundPoint(thrp.Position)
        if not g then return end
        local toMe = hrp.Position - thrp.Position
        local flat = Vector3.new(toMe.X, 0, toMe.Z)
        flat = (flat.Magnitude > 0.1) and flat.Unit or Vector3.new(1, 0, 0)
        local B = S.crBlock
        local P = g + flat * B
        local gp = groundPoint(P) or P
        if not useAt(isObs, gp) then return end
        task.wait(0.12)
        local top = gp + Vector3.new(0, B, 0)
        if not useAt(isCry, top) then return end
        task.wait(0.15)
        local ent = findEntity(top + Vector3.new(0, 1, 0), 4)
        hitAt(ent and ent.Position or (top + Vector3.new(0, 1, 0)))
    end

    local busy, lastCycle, warnT = false, 0, 0
    loop("autocrystal", 0.1, function()
        if not S.crystal or busy then return end
        if X.pingBad() then return end
        if os.clock() - lastCycle < S.crDelay / 1000 then return end
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if not hum or not hrp or hum.Health < S.crMinHp then return end
        local target = X.getTarget(S.crRange)
        if not target then return end
        local thrp = target:FindFirstChild("HumanoidRootPart")
        if not thrp then return end
        if (thrp.Position - hrp.Position).Magnitude < S.crSafe then return end
        if not X.findFirst(isObs) or not X.findFirst(isCry) then
            if os.clock() - warnT > 6 then
                warnT = os.clock()
                notify("Auto Crystal: нужен обсидиан и кристалл в инвентаре", 3)
            end
            return
        end
        busy = true
        X.target, X.targetClock = target, os.clock()
        local ok, e = pcall(cycle, target)
        busy = false
        lastCycle = os.clock()
        if not ok then logErr("crystal", e) end
    end)

    -- тесты по шагам (перед собой)
    X.crTest = function(stepN)
        task.spawn(function()
            local ch = lp.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            local cam = workspace.CurrentCamera
            if not hrp or not cam then return end
            local look = cam.CFrame.LookVector
            local flat = Vector3.new(look.X, 0, look.Z)
            flat = (flat.Magnitude > 0.1) and flat.Unit or Vector3.new(0, 0, -1)
            local base = hrp.Position + flat * 5
            local g = groundPoint(base) or (base - Vector3.new(0, 3, 0))
            if stepN == 1 then
                if not useAt(isObs, g) then notify("Нет обсидиана в инвентаре", 2) end
            elseif stepN == 2 then
                if not useAt(isCry, g + Vector3.new(0, S.crBlock, 0)) then notify("Нет кристалла в инвентаре", 2) end
            else
                hitAt(g + Vector3.new(0, S.crBlock + 1, 0))
            end
        end)
    end
end)

-- =====================================================================
-- 10b. ANIM (крылья, анимация бега, пыль, скорость анимаций)
-- =====================================================================
section("anim", function()
    local newPart, visFolder, groundY = X.newPart, X.visFolder, X.groundY
    X.WING_NAMES = {"Energy", "Fire", "Angel", "Demon", "Crystal", "Rainbow"}
    X.RUN_NAMES = {"Спринт (наклон)", "Прыгучий", "Робот", "Плавный"}

    -- кого обрабатываем: who 0 = только я, 1 = только другие, 2 = все; cap = максимум игроков (ближайшие)
    local function pickWho(who, cap)
        local list = {}
        local cam = workspace.CurrentCamera
        local cp = cam and cam.CFrame.Position
        for _, plr in ipairs(Players:GetPlayers()) do
            local ch = plr.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then
                local isMe = (plr == lp)
                if (isMe and who ~= 1) or (not isMe and who ~= 0) then
                    local d = cp and (hrp.Position - cp).Magnitude or 0
                    if isMe or d <= S.visRange then list[#list + 1] = {ch = ch, hrp = hrp, d = isMe and -1 or d} end
                end
            end
        end
        table.sort(list, function(a, b) return a.d < b.d end)
        while #list > cap do table.remove(list) end
        return list
    end
    local function torsoOf(ch, hrp)
        return ch:FindFirstChild("TorsoBlock") or ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso") or hrp
    end

    -- ================= КРЫЛЬЯ =================
    local function wingColor(style, u, t, A, B)
        if style == 1 then return shimmerColor(4, u, t, A, B)
        elseif style == 2 then return Color3.fromRGB(255, 255, 255):Lerp(Color3.fromRGB(180, 220, 255), u)
        elseif style == 3 then return Color3.fromRGB(110, 5, 20):Lerp(Color3.fromRGB(255, 40, 60), 0.35 + 0.35 * math.sin(t * 2 + u * 4))
        elseif style == 4 then return Color3.fromRGB(120, 235, 255):Lerp(Color3.fromRGB(205, 150, 255), u)
        elseif style == 5 then return shimmerColor(1, u, t, A, B)
        end
        return shimmerColor(S.wingsShim, u, t, A, B)
    end

    local wr = {}   -- char -> rig
    local function buildWings(ch)
        local n = S.wingsFeathers
        local folder = mk("Folder", {Name = ch.Name .. "_wings"}, visFolder)
        local parts = {}
        for side = 1, 2 do
            for i = 1, n do
                local p = newPart(folder, nil, Vector3.new(0.4, 0.1, 1))
                p.Material = S.wingsNeon and Enum.Material.Neon or Enum.Material.SmoothPlastic
                parts[#parts + 1] = {p = p, side = (side == 1) and 1 or -1, i = i}
            end
        end
        local core, light
        core = mk("Part", {Name = "Core", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
            Transparency = 1, Size = Vector3.new(1, 1, 1), CastShadow = false}, folder)
        if S.wingsGlow then
            light = mk("PointLight", {Range = 12, Brightness = 1.2, Shadows = false}, core)
        end
        return {folder = folder, parts = parts, n = n, neon = S.wingsNeon, glow = S.wingsGlow, core = core, light = light}
    end
    local function destroyWings(rig)
        pcall(function() rig.folder:Destroy() end)
    end

    local function updateWings(rig, ch, hrp, t, A, B)
        local tor = torsoOf(ch, hrp)
        local tcf = tor.CFrame
        local rot = tcf - tcf.Position
        local sz = S.wingsSize / 100
        local v = hrp.AssemblyLinearVelocity
        local sp = Vector3.new(v.X, 0, v.Z).Magnitude
        local mv = math.clamp(sp / 16, 0, 1.5)
        local boost = S.wingsRunBoost / 100
        local flapSpeed = 3 * S.wingsFlap / 100 * (1 + boost * mv)
        local amp = 0.30 * S.wingsAmp / 100 * (0.45 + 0.55 * math.min(mv, 1))
        local ph = math.sin(t * flapSpeed) * amp + 0.45 * mv * math.min(boost, 1)
        local spread = S.wingsSpread / 100
        local n = rig.n
        local top = 52 * spread
        local step = (n > 1) and (100 * spread / (n - 1)) or 0
        local tr = math.clamp(S.wingsTrans / 100, 0, 1)
        local offY, offZ = S.wingsOffY * 0.1, S.wingsOffZ * 0.1
        local style = S.wingsStyle
        local width = 0.5 * sz * ((style == 3) and 0.7 or 1)
        local cosPh, sinPh = math.cos(ph), math.sin(ph)
        for _, w in ipairs(rig.parts) do
            local i, side = w.i, w.side
            local theta = math.rad(top - (i - 1) * step)
            local u = (n > 1) and ((i - 1) / (n - 1)) or 0
            local len = (2.8 - 1.5 * math.abs(u - 0.25)) * sz
            local ct, st = math.cos(theta), math.sin(theta)
            local dir = Vector3.new(side * ct * cosPh, st, ct * sinPh)
            local pivot = tcf.Position + rot * Vector3.new(side * 0.35, 0.5 + offY, 0.45 + offZ)
            local wdir = rot * dir
            local pos = pivot + wdir * (len / 2)
            w.p.Size = Vector3.new(width, 0.1, len)
            w.p.CFrame = CFrame.lookAt(pos, pos + wdir)
            w.p.Color = wingColor(style, u, t, A, B)
            local tt = tr
            if style == 1 then tt = math.clamp(tr + 0.15 * math.sin(t * 20 + i + (side == 1 and 0 or 3)), 0, 0.95) end
            w.p.Transparency = tt
        end
        rig.core.CFrame = CFrame.new(tcf.Position + rot * Vector3.new(0, 0.5, 0.6))
        if rig.light then
            rig.light.Color = wingColor(style, 0.5, t, A, B)
            rig.light.Brightness = 1.2 + 0.4 * math.sin(t * 4)
        end
    end

    loop("wings-manage", 0.4, function()
        local want = {}
        if S.wings then
            for _, e in ipairs(pickWho(S.wingsWho, math.min(8, X.qCap or 12))) do want[e.ch] = true end
        end
        for ch, rig in pairs(wr) do
            if not want[ch] or not ch.Parent then
                destroyWings(rig)
                wr[ch] = nil
            end
        end
        for ch in pairs(want) do
            if not wr[ch] then wr[ch] = buildWings(ch) end
        end
    end)

    bind(RunService.RenderStepped, "wings-render", function()
        if DEAD or not next(wr) then return end
        local t = os.clock()
        local A, B = accent(), colB()
        for ch, rig in pairs(wr) do
            local hrp = ch:FindFirstChild("HumanoidRootPart")
            if hrp then
                if rig.n ~= S.wingsFeathers or rig.neon ~= S.wingsNeon or rig.glow ~= S.wingsGlow then
                    destroyWings(rig)
                    rig = buildWings(ch)
                    wr[ch] = rig
                end
                updateWings(rig, ch, hrp, t, A, B)
            end
        end
    end)

    -- ================= ПРОЦЕДУРНАЯ АНИМАЦИЯ БЕГА (через Motor6D.Transform) =================
    local motorCache = setmetatable({}, {__mode = "k"})
    local runState = setmetatable({}, {__mode = "k"})
    local runList = {}
    local wasRun = false
    local warnedNoMotor = false

    local function scanMotors(ch)
        local m = {}
        for _, d in ipairs(ch:GetDescendants()) do
            if d:IsA("Motor6D") then m[d.Name] = d end
        end
        return m
    end

    local function runReset()
        for ch, st in pairs(runState) do
            if st.set then
                for _, m in pairs(st.set) do pcall(function() m.Transform = CFrame.new() end) end
            end
            st.set, st.on = {}, false
        end
    end

    local function runApply(ch, hrp, dt)
        local ms = motorCache[ch]
        if not ms then ms = scanMotors(ch); motorCache[ch] = ms end
        local st = runState[ch]
        if not st then st = {phase = 0, set = {}}; runState[ch] = st end
        local v = hrp.AssemblyLinearVelocity
        local sp = Vector3.new(v.X, 0, v.Z).Magnitude
        if sp < 2.5 then
            if st.on then
                for _, m in pairs(st.set) do pcall(function() m.Transform = CFrame.new() end) end
                st.set, st.on = {}, false
            end
            return
        end
        st.on = true
        st.phase = st.phase + dt * (5 + sp * 0.55) * S.runSpeed / 100
        local mode, ph = S.runMode, st.phase
        local w = math.sin(ph)
        if mode == 2 then w = (w > 0) and 1 or -1 elseif mode == 3 then w = w * 0.7 end
        local swing = math.rad(55) * S.runSwing / 100
        local inv = S.runInvert and -1 or 1
        local r6 = ms["Right Shoulder"] ~= nil
        local function set(name, cf)
            local m = ms[name]
            if m then m.Transform = cf; st.set[name] = m end
        end
        local function ang(a)
            if r6 then return CFrame.Angles(0, 0, a) end
            return CFrame.Angles(a, 0, 0)
        end
        local aR, aL = w * swing, -w * swing * inv
        set("Right Shoulder", ang(aR)); set("Left Shoulder", ang(aL))
        set("RightShoulder", ang(aR)); set("LeftShoulder", ang(aL))
        set("Right Hip", ang(-aR * 0.9)); set("Left Hip", ang(-aL * 0.9))
        set("RightHip", ang(-aR * 0.9)); set("LeftHip", ang(-aL * 0.9))
        local bobK = (mode == 1) and 0.45 or 0.22
        local bob = math.abs(math.sin(ph)) * bobK * S.runBounce / 100
        local lean = math.rad(14) * S.runLean / 100 * math.clamp(sp / 16, 0.3, 1.4)
        if r6 then
            set("RootJoint", CFrame.new(0, 0, bob))
        else
            set("Root", CFrame.new(0, bob, 0))
            set("Waist", CFrame.Angles(-lean, 0, 0))
        end
    end

    loop("run-pick", 0.4, function()
        if S.runAnim then
            runList = pickWho(S.runWho, 6)
            wasRun = true
            if not warnedNoMotor and runList[1] then
                local ms = motorCache[runList[1].ch] or scanMotors(runList[1].ch)
                motorCache[runList[1].ch] = ms
                if not next(ms) then
                    warnedNoMotor = true
                    notify("Бег: у модели нет Motor6D (кастомный риг) — анимация недоступна", 4)
                end
            end
        else
            runList = {}
            if wasRun then wasRun = false; runReset() end
        end
    end)
    bind(RunService.RenderStepped, "run-anim", function(dt)
        if DEAD or not S.runAnim then return end
        for _, e in ipairs(runList) do
            if e.ch.Parent and e.hrp.Parent then runApply(e.ch, e.hrp, dt) end
        end
    end)

    -- ================= ПЫЛЬ ПРИ БЕГЕ =================
    local dust = {}
    loop("dust-manage", 0.4, function()
        local want = {}
        if S.runDust then
            for _, e in ipairs(pickWho(S.runWho, 6)) do want[e.ch] = e end
        end
        for ch, d in pairs(dust) do
            if not want[ch] or not ch.Parent then
                pcall(function() d.part:Destroy() end)
                dust[ch] = nil
            end
        end
        local col = (S.runDustColor == 1) and accent() or Color3.fromRGB(200, 200, 205)
        for ch, e in pairs(want) do
            local d = dust[ch]
            if not d then
                local part = mk("Part", {Name = "Dust", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
                    Transparency = 1, Size = Vector3.new(1.5, 0.2, 1.5), CastShadow = false}, visFolder)
                local em = mk("ParticleEmitter", {Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 0,
                    Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(1.5, 4), SpreadAngle = Vector2.new(45, 45),
                    EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, 1, 0),
                    Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.2)}),
                    Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1)}),
                    Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-80, 80)}, part)
                d = {part = part, em = em, gy = nil, gyT = 0}
                dust[ch] = d
            end
            d.em.Color = ColorSequence.new(col)
        end
    end)
    bind(RunService.Heartbeat, "dust-follow", function()
        if DEAD or not next(dust) then return end
        local now = os.clock()
        for ch, d in pairs(dust) do
            local hrp = ch:FindFirstChild("HumanoidRootPart")
            if hrp then
                local v = hrp.AssemblyLinearVelocity
                local sp = Vector3.new(v.X, 0, v.Z).Magnitude
                if now - d.gyT > 0.15 then d.gy, d.gyT = groundY(ch, hrp), now end
                d.part.CFrame = CFrame.new(hrp.Position.X, d.gy or hrp.Position.Y - 3, hrp.Position.Z)
                d.em.Rate = (sp > 3) and (22 * S.runDustAmt / 100 * math.clamp(sp / 16, 0.5, 2)) or 0
            end
        end
    end)

    -- ================= СКОРОСТЬ ВСТРОЕННЫХ АНИМАЦИЙ (Animator) =================
    local spedTracks = setmetatable({}, {__mode = "k"})
    local wasSpeed = false
    loop("anim-speed", 0.25, function()
        if S.animSpeedOn then
            wasSpeed = true
            for _, e in ipairs(pickWho(S.animWho, 6)) do
                local hum = e.ch:FindFirstChildOfClass("Humanoid")
                local an = hum and hum:FindFirstChildOfClass("Animator")
                if an then
                    for _, tr in ipairs(an:GetPlayingAnimationTracks()) do
                        tr:AdjustSpeed(S.animSpeed / 100)
                        spedTracks[tr] = true
                    end
                end
            end
        elseif wasSpeed then
            wasSpeed = false
            for tr in pairs(spedTracks) do pcall(function() tr:AdjustSpeed(1) end) end
            spedTracks = setmetatable({}, {__mode = "k"})
        end
    end)

    -- диагностика: какие суставы и анимации есть у моей модели
    X.animScan = function()
        local ch = lp.Character
        if not ch then return end
        local names = {}
        for _, d in ipairs(ch:GetDescendants()) do
            if d:IsA("Motor6D") then names[#names + 1] = d.Name end
        end
        local hum = ch:FindFirstChildOfClass("Humanoid")
        local an = hum and hum:FindFirstChildOfClass("Animator")
        local tracks = an and #an:GetPlayingAnimationTracks() or 0
        print("[ANIM] Motor6D (" .. #names .. "): " .. table.concat(names, ", ") .. " | треков сейчас: " .. tracks)
        notify(string.format("Суставов: %d, анимаций сейчас: %d (имена в консоли)", #names, tracks), 4)
    end

    onUnload(function()
        for ch, rig in pairs(wr) do destroyWings(rig) end
        for ch, d in pairs(dust) do pcall(function() d.part:Destroy() end) end
        runReset()
        for tr in pairs(spedTracks) do pcall(function() tr:AdjustSpeed(1) end) end
    end)
end)

-- =====================================================================
-- 11. PANEL (UI, вкладки, клавиши)
-- =====================================================================
section("panel", function()
    local MF, mfScale, scroll, sContent
    local tabButtons, activeTab = {}, 1
    local setTabActive, rawRender
    local listening
    local closing = false

    local function setPanel(open)
        if open then
            closing = false
            MF.Visible = true
            mfScale.Scale = 0.88
            TweenService:Create(mfScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
            if X.refreshUI then X.refreshUI() end
        else
            closing = true
            TweenService:Create(mfScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.88}):Play()
            task.delay(0.13, function() if closing then MF.Visible = false end end)
        end
    end
    local function togglePanel()
        if MF.Visible and not closing then setPanel(false) else setPanel(true) end
    end

    local openBtn = mk("TextButton", {Size = UDim2.fromOffset(50, 50), Position = UDim2.new(0, 15, 0.5, -25),
        BackgroundColor3 = C.bg, BackgroundTransparency = 0.05, BorderSizePixel = 0, Text = "≡",
        TextColor3 = C.white, TextSize = 24, Font = Enum.Font.GothamBold, Active = true, ZIndex = 100}, sg)
    corner(openBtn, UDim.new(1, 0))
    themeReg(mk("UIStroke", {Thickness = 2}, openBtn), "Color")
    makeDrag(openBtn, openBtn, togglePanel)

    MF = mk("Frame", {Size = UDim2.fromOffset(540, 440), Position = UDim2.new(0.5, -270, 0.5, -220),
        BackgroundColor3 = C.bg, BorderSizePixel = 0, Visible = false, Active = true,
        ClipsDescendants = true, ZIndex = 50}, sg)
    corner(MF, UDim.new(0, 12))
    themeReg(mk("UIStroke", {Thickness = 1.5, Transparency = 0.5}, MF), "Color")
    mfScale = mk("UIScale", {Scale = 1}, MF)

    local hdr = mk("Frame", {Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = C.panel, BorderSizePixel = 0,
        Active = true, ZIndex = 51}, MF)
    corner(hdr, UDim.new(0, 12))
    mk("TextLabel", {Size = UDim2.new(1, -80, 1, 0), Position = UDim2.fromOffset(16, 0), BackgroundTransparency = 1,
        Text = "xhazg " .. VERSION .. "  ·  " .. AUTHOR, TextColor3 = C.white, TextSize = 14,
        Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 52}, hdr)
    local closeBtn = mk("TextButton", {Size = UDim2.fromOffset(32, 24), Position = UDim2.new(1, -40, 0, 8),
        BackgroundColor3 = C.white, BorderSizePixel = 0, Text = "X", TextColor3 = C.black, TextSize = 12,
        Font = Enum.Font.GothamBold, ZIndex = 52}, hdr)
    corner(closeBtn, UDim.new(0, 6))
    onClick(closeBtn, function() setPanel(false) end)
    makeDrag(hdr, MF, nil)

    -- 11 вкладок, 6 в ряд
    local tabs = mk("Frame", {Size = UDim2.new(1, -16, 0, 70), Position = UDim2.fromOffset(8, 44),
        BackgroundTransparency = 1, ZIndex = 51}, MF)
    local tabNames = {"Combat", "Sword", "Auto", "Visual", "World", "Misc", "Музыка", "Кнопки", "Keys", "Config", "Info", "Анимации"}

    setTabActive = function(i)
        for j, bb in ipairs(tabButtons) do
            bb.BackgroundColor3 = (j == i) and C.on or C.row
            bb.TextColor3 = (j == i) and C.black or C.text
        end
    end

    local function renderSection(idx)
        rawRender(idx)
        if MF.Visible then
            sContent.Position = UDim2.fromOffset(0, 14)
            TweenService:Create(sContent, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                {Position = UDim2.fromOffset(0, 0)}):Play()
        end
    end

    for i, name in ipairs(tabNames) do
        local row, col = math.floor((i - 1) / 6), (i - 1) % 6
        local b = mk("TextButton", {Size = UDim2.new(1 / 6, -4, 0, 30), Position = UDim2.new(col / 6, col, 0, row * 34),
            BackgroundColor3 = C.row, BorderSizePixel = 0, Text = name, TextColor3 = C.text, TextSize = 9,
            Font = Enum.Font.GothamBold, ZIndex = 52}, tabs)
        corner(b, UDim.new(0, 6))
        tabButtons[i] = b
        onClick(b, function()
            activeTab = i
            setTabActive(i)
            local ok, err = pcall(renderSection, i)
            if not ok then logErr("tab" .. i, err) end
        end)
    end

    scroll = mk("ScrollingFrame", {Size = UDim2.new(1, -16, 1, -124), Position = UDim2.fromOffset(8, 118),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
        CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y, ClipsDescendants = true, ZIndex = 51}, MF)
    themeReg(scroll, "ScrollBarImageColor3")
    sContent = mk("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, ZIndex = 51}, scroll)
    mk("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, sContent)

    X.refreshUI = function()
        setTabActive(activeTab)
        if MF.Visible then
            local ok, err = pcall(renderSection, activeTab)
            if not ok then logErr("render", err) end
        end
    end

    local function clearContent()
        for _, c in ipairs(sContent:GetChildren()) do
            if c:IsA("GuiObject") then c:Destroy() end
        end
    end
    local function addSection(text)
        mk("TextLabel", {Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Text = text, TextColor3 = C.sub,
            TextSize = 11, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true, ZIndex = 52}, sContent)
    end
    local function addToggle(label, initial, cb)
        local row = mk("TextButton", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.row, BorderSizePixel = 0,
            Text = "", AutoButtonColor = false, ZIndex = 52}, sContent)
        corner(row, UDim.new(0, 8))
        mk("TextLabel", {Size = UDim2.new(1, -70, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
            Text = label, TextColor3 = C.text, TextSize = 11, Font = Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53}, row)
        local sw = mk("Frame", {Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -52, 0.5, -10),
            BackgroundColor3 = initial and C.on or C.off, BorderSizePixel = 0, ZIndex = 53}, row)
        corner(sw, UDim.new(1, 0))
        local knob = mk("Frame", {Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(initial and 22 or 2, 2),
            BackgroundColor3 = initial and C.black or Color3.fromRGB(190, 190, 190), BorderSizePixel = 0, ZIndex = 54}, sw)
        corner(knob, UDim.new(1, 0))
        local state = initial or false
        onClick(row, function()
            state = not state
            sw.BackgroundColor3 = state and C.on or C.off
            knob.BackgroundColor3 = state and C.black or Color3.fromRGB(190, 190, 190)
            TweenService:Create(knob, TweenInfo.new(0.15), {Position = UDim2.fromOffset(state and 22 or 2, 2)}):Play()
            cb(state)
            notify(label .. ": " .. (state and "ON" or "OFF"), 1.6)
        end)
    end
    local function addSlider(label, min, max, initial, cb, step)
        step = step or 1
        local frame = mk("Frame", {Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = C.row, BorderSizePixel = 0, ZIndex = 52}, sContent)
        corner(frame, UDim.new(0, 8))
        mk("TextLabel", {Size = UDim2.new(1, -130, 0, 22), Position = UDim2.fromOffset(12, 4), BackgroundTransparency = 1,
            Text = label, TextColor3 = C.text, TextSize = 11, Font = Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53}, frame)
        local valLbl = mk("TextLabel", {Size = UDim2.fromOffset(50, 22), Position = UDim2.new(1, -62, 0, 4),
            BackgroundTransparency = 1, Text = tostring(math.floor(initial)), TextColor3 = C.white, TextSize = 11,
            Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 53}, frame)
        local function mkBtn(txt, x)
            local b = mk("TextButton", {Size = UDim2.fromOffset(40, 22), Position = UDim2.new(1, x, 0, 24),
                BackgroundColor3 = C.btn, BorderSizePixel = 0, Text = txt, TextColor3 = C.text, TextSize = 14,
                Font = Enum.Font.GothamBold, ZIndex = 53}, frame)
            corner(b, UDim.new(0, 5))
            return b
        end
        local bMinus, bPlus = mkBtn("-", -112), mkBtn("+", -66)
        local value = initial
        local function setV(v)
            v = math.clamp(v, min, max)
            value = v
            valLbl.Text = tostring(math.floor(v))
            cb(v)
        end
        onClick(bMinus, function() setV(value - step) end)
        onClick(bPlus, function() setV(value + step) end)
    end
    local function addChooser(label, options, initial, cb)
        local row = mk("TextButton", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.row, BorderSizePixel = 0,
            Text = "", AutoButtonColor = false, ZIndex = 52}, sContent)
        corner(row, UDim.new(0, 8))
        mk("TextLabel", {Size = UDim2.new(1, -150, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
            Text = label, TextColor3 = C.text, TextSize = 11, Font = Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53}, row)
        local valLbl = mk("TextLabel", {Size = UDim2.new(0, 140, 1, 0), Position = UDim2.new(1, -152, 0, 0),
            BackgroundTransparency = 1, Text = options[(initial or 0) + 1] or options[1], TextColor3 = C.white,
            TextSize = 11, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Right,
            TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 53}, row)
        local idx = initial or 0
        onClick(row, function()
            idx = (idx + 1) % #options
            valLbl.Text = options[idx + 1]
            cb(idx, options[idx + 1])
        end)
    end
    local function addButton(text, color, cb, textColor)
        local b = mk("TextButton", {Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = color, BorderSizePixel = 0,
            Text = text, TextColor3 = textColor or C.white, TextSize = 13, Font = Enum.Font.GothamBold, ZIndex = 52}, sContent)
        corner(b, UDim.new(0, 8))
        onClick(b, cb)
    end
    local function addButtonRow(items)
        local row = mk("Frame", {Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, ZIndex = 52}, sContent)
        local n = #items
        for i, it in ipairs(items) do
            local b = mk("TextButton", {Size = UDim2.new(1 / n, -4, 1, 0), Position = UDim2.new((i - 1) / n, 2, 0, 0),
                BackgroundColor3 = C.btn, BorderSizePixel = 0, Text = it[1], TextColor3 = C.white, TextSize = 11,
                Font = Enum.Font.GothamBold, ZIndex = 52}, row)
            corner(b, UDim.new(0, 8))
            onClick(b, it[2])
        end
    end
    local function addInput(placeholder)
        local box = mk("TextBox", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.row, BorderSizePixel = 0, Text = "",
            PlaceholderText = placeholder, PlaceholderColor3 = C.sub, TextColor3 = C.white, TextSize = 12,
            Font = Enum.Font.Gotham, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 52}, sContent)
        corner(box, UDim.new(0, 8))
        mk("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, box)
        return box
    end
    -- образец цветов A и B (обновляется при изменении настроек цвета)
    local function addSwatch()
        local row = mk("Frame", {Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.row, BorderSizePixel = 0, ZIndex = 52}, sContent)
        corner(row, UDim.new(0, 8))
        mk("TextLabel", {Size = UDim2.new(0.5, 0, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
            Text = "Цвета A и B", TextColor3 = C.text, TextSize = 11, Font = Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53}, row)
        local a = mk("Frame", {Size = UDim2.fromOffset(60, 18), Position = UDim2.new(1, -140, 0.5, -9),
            BorderSizePixel = 0, ZIndex = 53}, row)
        corner(a, UDim.new(0, 5))
        local b = mk("Frame", {Size = UDim2.fromOffset(60, 18), Position = UDim2.new(1, -72, 0.5, -9),
            BorderSizePixel = 0, ZIndex = 53}, row)
        corner(b, UDim.new(0, 5))
        local function upd()
            a.BackgroundColor3 = X.colA()
            b.BackgroundColor3 = X.colB()
        end
        upd()
        return upd
    end

    local function isKA(flag) return flag == "killaura" or flag == "ka2" or flag == "ka3" end
    local function fmtSec(s)
        s = math.floor(s or 0)
        return string.format("%d:%02d", math.floor(s / 60), s % 60)
    end

    -- ===== вкладки =====
    local function renderButtons()
        clearContent()
        addSection("Предметы (тап: взять / убрать из руки)")
        for _, d in ipairs(X.QUICK_DEFS) do
            addToggle(d.text, S[d.key], function(v)
                S[d.key] = v
                if v then
                    local pred = X.pred[d.pk]
                    X.makeQuick(d.name, d.label, X.toolTap(pred), X.toolOn(pred))
                else
                    X.killQuick(d.name)
                end
            end)
        end
        addSection("Быстрые переключатели")
        for _, d in ipairs(X.FEATURE_DEFS) do
            addToggle(d.text .. " (вкл/выкл)", S[d.key], function(v)
                S[d.key] = v
                if v then
                    X.makeQuick(d.name, d.label, function()
                        if isKA(d.flag) then X.kaSet(d.flag, not S[d.flag]) else S[d.flag] = not S[d.flag] end
                        notify(d.text .. ": " .. (S[d.flag] and "ON" or "OFF"), 1.4)
                    end, function() return S[d.flag] end)
                else
                    X.killQuick(d.name)
                end
            end)
        end
        addSection("Действия")
        addButton("УБРАТЬ ВСЕ КНОПКИ", C.btn, function()
            for name in pairs(X.quick) do X.killQuick(name) end
            for _, d in ipairs(X.QUICK_DEFS) do S[d.key] = false end
            for _, d in ipairs(X.FEATURE_DEFS) do S[d.key] = false end
            renderButtons()
        end)
    end

    local function renderKeys()
        clearContent()
        addSection("Тап по строке, затем нажми клавишу (Esc = отмена). Нужна клавиатура.")
        for _, a in ipairs(X.BIND_ORDER) do
            local row = mk("TextButton", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.row, BorderSizePixel = 0,
                Text = "", AutoButtonColor = false, ZIndex = 52}, sContent)
            corner(row, UDim.new(0, 8))
            mk("TextLabel", {Size = UDim2.new(1, -140, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
                Text = X.BIND_NAMES[a], TextColor3 = C.text, TextSize = 11, Font = Enum.Font.Gotham,
                TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53}, row)
            local val = mk("TextLabel", {Size = UDim2.new(0, 110, 1, 0), Position = UDim2.new(1, -122, 0, 0),
                BackgroundTransparency = 1, Text = (listening == a) and "нажми..." or binds[a], TextColor3 = C.white,
                TextSize = 11, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 53}, row)
            onClick(row, function()
                listening = a
                val.Text = "нажми..."
            end)
        end
        addButton("СБРОСИТЬ КЛАВИШИ", C.btn, function()
            for k, v in pairs(X.DEFAULT_BINDS) do binds[k] = v end
            listening = nil
            renderKeys()
            notify("Клавиши сброшены", 1.6)
        end)
    end

    local function renderConfig()
        clearContent()
        addSection("Профили настроек")
        addChooser("Профиль", {"Профиль 1", "Профиль 2", "Профиль 3", "Профиль 4", "Профиль 5"}, S.profile,
            function(i) S.profile = i end)
        addButton("СОХРАНИТЬ профиль", C.btn, function() X.saveProfile(S.profile) end)
        addButton("ЗАГРУЗИТЬ профиль", C.btn, function() X.loadProfile(S.profile) end)
        addToggle("Автосохранение (каждые 20с и при выходе)", S.autoSave, function(v) S.autoSave = v end)
        addSection("Интерфейс")
        addSlider("Масштаб UI %", 50, 110, S.uiScale, function(v) S.uiScale = v; scale.Scale = v / 100 end, 5)
        addChooser("Цвет интерфейса", X.THEME_NAMES, S.theme, function(i) S.theme = i; X.applyAfterLoad() end)
        addToggle("Уведомления", S.notify, function(v) S.notify = v end)
        addToggle("Performance HUD", S.perfHud, function(v) S.perfHud = v end)
        addSection("Сброс")
        addButton("СБРОС ВСЕХ НАСТРОЕК", C.btn, X.resetAll)
        addSection(EXE.fs and ("Файлы: папка " .. EXE.dir .. "/ в workspace executor-а")
            or "Executor без файлов: настройки живут только до закрытия игры")
        addSection("Killaura, Auto Crystal, Fly и NoClip после загрузки профиля всегда выключены.")
    end

    local function renderMusic()
        clearContent()
        addSection("Плеер")
        local np = mk("TextLabel", {Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.row, BorderSizePixel = 0, Text = "",
            TextColor3 = C.white, TextSize = 11, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 52}, sContent)
        corner(np, UDim.new(0, 8))
        mk("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, np)
        task.spawn(function()
            while np.Parent and not DEAD do
                local name, pos, len = X.musicNow()
                np.Text = name and string.format("Играет: %s   %s / %s", name, fmtSec(pos), fmtSec(len)) or "Ничего не играет"
                task.wait(0.5)
            end
        end)
        addButtonRow({
            {"< ПРЕД", function() X.musicStep(-1) end},
            {"ПЛЕЙ / ПАУЗА", function() X.musicToggle() end},
            {"СЛЕД >", function() X.musicStep(1) end},
        })
        addSlider("Громкость %", 0, 100, S.musicVol, function(v) S.musicVol = v end, 5)
        addToggle("Повтор трека", S.musicLoop, function(v) S.musicLoop = v end)
        addToggle("Случайный порядок", S.musicShuffle, function(v) S.musicShuffle = v end)
        addToggle("Автопереход на следующий", S.musicAuto, function(v) S.musicAuto = v end)
        addToggle("Эффекты пульсируют под бас", S.musicPulse, function(v) S.musicPulse = v end)
        addToggle("Мини-плеер на экране", S.miniPlayer, function(v) S.miniPlayer = v end)

        addSection("Категория и треки")
        addChooser("Категория", X.MUSIC_CATS, S.musicCat, function(i) S.musicCat = i; renderMusic() end)
        local any = false
        for i, t in ipairs(X.tracks) do
            if t.cat == S.musicCat then
                any = true
                local row = mk("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, ZIndex = 52}, sContent)
                local pb = mk("TextButton", {Size = UDim2.new(1, -44, 1, 0), BackgroundColor3 = C.row, BorderSizePixel = 0,
                    Text = t.name, TextColor3 = C.text, TextSize = 11, Font = Enum.Font.Gotham,
                    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 52}, row)
                corner(pb, UDim.new(0, 8))
                mk("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, pb)
                onClick(pb, function() X.musicPlay(i) end)
                local db = mk("TextButton", {Size = UDim2.fromOffset(38, 34), Position = UDim2.new(1, -38, 0, 0),
                    BackgroundColor3 = C.btn, BorderSizePixel = 0, Text = "X", TextColor3 = C.white, TextSize = 12,
                    Font = Enum.Font.GothamBold, ZIndex = 52}, row)
                corner(db, UDim.new(0, 8))
                onClick(db, function() X.musicDel(i); renderMusic() end)
            end
        end
        if not any then addSection("В этой категории пока пусто. Найди треки ниже.") end

        addSection("Найти музыку (просто слово, например: phonk) — сам найдёт и предложит варианты")
        local searchBox = addInput("Например: phonk, lofi, бас")
        addButton("НАЙТИ", C.btn, function()
            local q = searchBox.Text
            if q == "" then notify("Введи слово для поиска", 1.6) return end
            notify("Ищу: " .. q .. "...", 1.6)
            X.musicSearch(q, function(list, err)
                if not list then notify("Поиск не удался: " .. tostring(err), 3); return end
                X.lastSearch = list
                notify("Нашлось: " .. #list, 1.6)
                renderMusic()
            end)
        end)
        if X.lastSearch and #X.lastSearch > 0 then
            addSection("Результаты поиска (тап = добавить в \"" .. X.MUSIC_CATS[S.musicCat + 1] .. "\")")
            for _, item in ipairs(X.lastSearch) do
                addButton(item.name, C.row, function()
                    local ok, msg = X.musicAdd(item.name, item.id, S.musicCat)
                    notify(msg, 2)
                    if ok then renderMusic() end
                end)
            end
        end

        addSection("Или добавь сам по ID / ссылке (если поиск не сработал)")
        local nameBox = addInput("Название (например: Phonk 1)")
        local srcBox = addInput("ID (число) или прямая ссылка на mp3")
        addButton("ДОБАВИТЬ", C.btn, function()
            local ok, msg = X.musicAdd(nameBox.Text, srcBox.Text, S.musicCat)
            notify(msg, 2)
            if ok then renderMusic() end
        end)
        addSection("Поиск — это публичный каталог Roblox, им не управляю и его не проверял: может не работать. Ссылка: скачается в файл (нужны getcustomasset и файлы).")
    end

    local function renderInfo()
        addSection("Info")
        local infoLbl = mk("TextLabel", {Size = UDim2.new(1, 0, 0, 210), BackgroundColor3 = C.row, BorderSizePixel = 0,
            Text = "", TextColor3 = C.white, TextSize = 11, Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 52}, sContent)
        corner(infoLbl, UDim.new(0, 8))
        addSection("Лог ошибок")
        local errLbl = mk("TextLabel", {Size = UDim2.new(1, 0, 0, 120), BackgroundColor3 = C.row, BorderSizePixel = 0,
            Text = "", TextColor3 = C.sub, TextSize = 10, Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, ZIndex = 52}, sContent)
        corner(errLbl, UDim.new(0, 8))
        local placeName = "..."
        task.spawn(function()
            pcall(function() placeName = MarketplaceService:GetProductInfo(game.PlaceId).Name end)
        end)
        task.spawn(function()
            while infoLbl.Parent and not DEAD do
                pcall(function()
                    local ch = lp.Character
                    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                    local sec = math.floor(os.clock() - START)
                    local n = 0
                    for k, v in pairs(S) do
                        if v == true and not tostring(k):find("^btn") then n = n + 1 end
                    end
                    infoLbl.Text = table.concat({
                        "  xhazg " .. VERSION,
                        "  проект от " .. AUTHOR,
                        "  executor: " .. EXE.name,
                        "  игра: " .. placeName,
                        "  PlaceId: " .. tostring(game.PlaceId),
                        string.format("  ping: %d ms  |  fps: %d", math.floor(X.pingMs), math.floor(X.fps)),
                        "  игроков: " .. #Players:GetPlayers(),
                        string.format("  аптайм: %02d:%02d:%02d", math.floor(sec / 3600), math.floor(sec / 60) % 60, sec % 60),
                        string.format("  HP: %d  |  WS: %d", hum and math.floor(hum.Health) or 0, hum and math.floor(hum.WalkSpeed) or 0),
                        string.format("  киллы: %d  |  серия: %d", X.kills, X.streak),
                        "  функций включено: " .. n,
                        "  ошибок: " .. ERR.count .. "  |  ping guard: " .. (S.pingGuard and "on" or "off"),
                        "  fpscap: " .. (EXE.fps and "да" or "нет") .. "  |  файлы: " .. (EXE.fs and "да" or "нет"),
                    }, "\n")
                    local lines = {}
                    for i = math.max(1, #ERR.log - 7), #ERR.log do lines[#lines + 1] = ERR.log[i] end
                    errLbl.Text = (#lines > 0) and table.concat(lines, "\n") or "  лог пуст"
                end)
                task.wait(0.5)
            end
        end)
        addButton("COPY " .. AUTHOR, C.btn, function()
            if EXE.clip then pcall(EXE.clip, AUTHOR); notify("Скопировано: " .. AUTHOR, 1.5)
            else notify("Буфер не поддерживается", 1.5) end
        end)
        addButton("COPY LOG", C.btn, function()
            if EXE.clip then pcall(EXE.clip, table.concat(ERR.log, "\n")); notify("Лог скопирован", 1.5)
            else notify("Буфер не поддерживается", 1.5) end
        end)
        addButton("CLEAR LOG", C.btn, function() ERR.log, ERR.seen, ERR.count = {}, {}, 0 end)
        addButton("SCAN INVENTORY", C.btn, function()
            local bp = lp:FindFirstChild("Backpack")
            if bp then
                for _, it in ipairs(bp:GetChildren()) do
                    if it:IsA("Tool") then print("[INV] " .. it.Name) end
                end
            end
        end)
        addButton("SCAN CHARACTER (оффхенд/тотем)", C.btn, function()
            local ch = lp.Character
            if ch then
                for _, d in ipairs(ch:GetChildren()) do print("[CHAR] " .. d.ClassName .. " : " .. d.Name) end
            end
        end)
        addButton("SCAN WORLD (блоки и кристаллы рядом)", C.btn, function()
            local ch = lp.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            local ok, parts = pcall(function() return workspace:GetPartBoundsInRadius(hrp.Position, 25) end)
            if not ok then return end
            local seen, n = {}, 0
            for _, p in ipairs(parts) do
                local key = p.ClassName .. ":" .. p.Name .. " (" .. (p.Parent and p.Parent.Name or "?") .. ")"
                if not seen[key] and not p:IsDescendantOf(ch) then
                    seen[key] = true
                    n = n + 1
                    if n <= 60 then print("[WORLD] " .. key) end
                end
            end
        end)
        addButton("SCAN REMOTES", C.btn, function()
            local n = 0
            for _, d in ipairs(RS:GetDescendants()) do
                if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
                    n = n + 1
                    if n <= 80 then print("[REMOTE] " .. d:GetFullName()) end
                end
            end
        end)
        addButton("REJOIN", C.btn, function() pcall(function() TeleportService:Teleport(game.PlaceId, lp) end) end)
        addButton("ВЫГРУЗИТЬ СКРИПТ (safe unload)", C.white, unload, C.black)
    end

    local function renderAnim()
        clearContent()
        addSection("Крылья (видно в виде от третьего лица, у всех, у кого включено)")
        addToggle("Крылья", S.wings, function(v) S.wings = v end)
        addChooser("Кому показывать", {"Только мне", "Только другим", "Всем"}, S.wingsWho, function(i) S.wingsWho = i end)
        addChooser("Стиль крыльев", X.WING_NAMES, S.wingsStyle, function(i) S.wingsStyle = i end)
        addSlider("Размер %", 30, 300, S.wingsSize, function(v) S.wingsSize = v end, 10)
        addSlider("Перьев в крыле", 3, 10, S.wingsFeathers, function(v) S.wingsFeathers = v end, 1)
        addSlider("Скорость взмаха %", 20, 300, S.wingsFlap, function(v) S.wingsFlap = v end, 10)
        addSlider("Амплитуда взмаха %", 20, 300, S.wingsAmp, function(v) S.wingsAmp = v end, 10)
        addSlider("Раскрытие %", 40, 160, S.wingsSpread, function(v) S.wingsSpread = v end, 10)
        addSlider("Прозрачность %", 0, 90, S.wingsTrans, function(v) S.wingsTrans = v end, 5)
        addSlider("Высота крыльев (x0.1)", -10, 20, S.wingsOffY, function(v) S.wingsOffY = v end, 1)
        addSlider("Вынос назад (x0.1)", -10, 20, S.wingsOffZ, function(v) S.wingsOffZ = v end, 1)
        addSlider("Взмах быстрее при беге %", 0, 300, S.wingsRunBoost, function(v) S.wingsRunBoost = v end, 10)
        addChooser("Переливание (Energy)", X.SHIM_NAMES, S.wingsShim, function(i) S.wingsShim = i end)
        addToggle("Свечение (Neon)", S.wingsNeon, function(v) S.wingsNeon = v end)
        addToggle("Свет от крыльев", S.wingsGlow, function(v) S.wingsGlow = v end)

        addSection("Скорость встроенных анимаций (ходьба, бег, прыжок)")
        addToggle("Менять скорость анимаций", S.animSpeedOn, function(v) S.animSpeedOn = v end)
        addSlider("Скорость анимаций %", 30, 300, S.animSpeed, function(v) S.animSpeed = v end, 10)
        addChooser("Кому (скорость)", {"Только мне", "Только другим", "Всем"}, S.animWho, function(i) S.animWho = i end)

        addSection("Процедурный бег (экспериментально: работает, только если у модели есть Motor6D)")
        addToggle("Своя анимация бега", S.runAnim, function(v) S.runAnim = v end)
        addChooser("Стиль бега", X.RUN_NAMES, S.runMode, function(i) S.runMode = i end)
        addSlider("Размах рук и ног %", 20, 250, S.runSwing, function(v) S.runSwing = v end, 10)
        addSlider("Наклон вперёд %", 0, 300, S.runLean, function(v) S.runLean = v end, 10)
        addSlider("Подпрыгивание %", 0, 300, S.runBounce, function(v) S.runBounce = v end, 10)
        addSlider("Темп бега %", 30, 300, S.runSpeed, function(v) S.runSpeed = v end, 10)
        addToggle("Инвертировать левую сторону (если руки/ноги синхронны)", S.runInvert, function(v) S.runInvert = v end)
        addChooser("Кому (бег)", {"Только мне", "Только другим", "Всем"}, S.runWho, function(i) S.runWho = i end)
        addButton("ДИАГНОСТИКА: суставы и анимации моей модели", C.btn, function() X.animScan() end)

        addSection("Пыль при беге")
        addToggle("Пыль из-под ног", S.runDust, function(v) S.runDust = v end)
        addSlider("Количество пыли %", 20, 300, S.runDustAmt, function(v) S.runDustAmt = v end, 10)
        addChooser("Цвет пыли", {"Серая", "Цвет мира"}, S.runDustColor, function(i) S.runDustColor = i end)
    end

    rawRender = function(idx)
        if idx == 12 then renderAnim() return end
        if idx == 7 then renderMusic() return end
        if idx == 8 then renderButtons() return end
        if idx == 9 then renderKeys() return end
        if idx == 10 then renderConfig() return end
        if idx == 11 then clearContent(); renderInfo() return end
        clearContent()
        if idx == 1 then
            addSection("Killaura (одновременно работает одна)")
            addToggle("Killaura v1 (крутит камеру)", S.killaura, function(v) X.kaSet("killaura", v); if v then X.refreshUI() end end)
            addToggle("Killaura v2 (экран не двигается)", S.ka2, function(v) X.kaSet("ka2", v); if v then X.refreshUI() end end)
            addToggle("Killaura v3 (classic, как в старых версиях)", S.ka3, function(v) X.kaSet("ka3", v); if v then X.refreshUI() end end)
            addChooser("Режим", {"Слабая", "Обычная", "Сильная"}, S.mode, function(i)
                S.mode = i
                if X.modes[i] then S.reach = X.modes[i].reach end
            end)
            addChooser("Приоритет цели (v1/v2/v3)", {"Ближайший", "Мин. HP"}, S.kaPrio, function(i) S.kaPrio = i end)
            addChooser("Метод удара (v1/v2)", {"Click (VU)", "Tool:Activate"}, S.atkMethod, function(i) S.atkMethod = i end)
            addSlider("Reach", 9, 25, S.reach, function(v) S.reach = v end)
            addSlider("Макс. ударов/сек (v1/v2)", 3, 20, S.maxCps, function(v) S.maxCps = v end)
            addToggle("Не бить друзей", S.friendsSafe, function(v) S.friendsSafe = v end)
            addToggle("Team check", S.teamCheck, function(v) S.teamCheck = v end)
            addToggle("Silent Aim (v1/v3)", S.silentAim, function(v) S.silentAim = v end)
            addToggle("Crits", S.crits, function(v) S.crits = v end)
            addToggle("No Delay", S.noDelay, function(v) S.noDelay = v end)
            addToggle("Target HUD", S.targetHud, function(v) S.targetHud = v end)
            addToggle("Метка под целью", S.targetMark, function(v) S.targetMark = v end)
            addSection("Hitbox")
            addToggle("Hitbox", S.hitbox, function(v) S.hitbox = v; X.applyAllHB() end)
            addSlider("Размер hitbox", 1, 8, S.hitboxSize, function(v) S.hitboxSize = v; X.applyAllHB() end)
        elseif idx == 2 then
            addSection("Эффект удара мечом (падает плавно под углом)")
            addChooser("Тип удара", {"Звёзды", "Сердца", "Искры", "Взрыв", "Молния", "Радуга",
                "Росчерк (вниз под углом)", "Дуга меча", "Осколки (дождь под углом)", "Нет"}, S.hitFx,
                function(i) S.hitFx = i end)
            addSlider("Угол падения °", 0, 80, S.fxAngle, function(v) S.fxAngle = v end, 5)
            addChooser("Сторона падения", {"Вправо", "Влево", "Случайно"}, S.fxSide, function(i) S.fxSide = i end)
            addSlider("Размер %", 50, 250, S.fxScale, function(v) S.fxScale = v end, 10)
            addSlider("Скорость %", 50, 200, S.fxSpeed, function(v) S.fxSpeed = v end, 10)
            addSlider("Количество %", 50, 250, S.fxCount, function(v) S.fxCount = v end, 10)
            addSlider("Длина полос / дуги %", 50, 250, S.fxLen, function(v) S.fxLen = v end, 10)
            addSlider("Толщина %", 50, 300, S.fxThick, function(v) S.fxThick = v end, 10)
            addChooser("Переливание эффекта", X.SHIM_NAMES, S.fxShim, function(i) S.fxShim = i end)
            addSection("Дополнительно")
            addToggle("Вспышка", S.fxFlash, function(v) S.fxFlash = v end)
            addToggle("Ударное кольцо по земле", S.fxShock, function(v) S.fxShock = v end)
            addToggle("Искры", S.fxSparks, function(v) S.fxSparks = v end)
            addToggle("Цифры урона", S.dmgNumbers, function(v) S.dmgNumbers = v end)
            addSlider("Размер цифр", 14, 40, S.dmgSize, function(v) S.dmgSize = v end, 2)
            addToggle("Hit marker (крестик в центре)", S.hitMarker, function(v) S.hitMarker = v end)
            addToggle("Эффект убийства (KILL xN)", S.killFx, function(v) S.killFx = v end)
            addToggle("Эффекты только по цели килауры", S.fxOnlyTarget, function(v) S.fxOnlyTarget = v end)
            addSection("Звук удара (встроенные звуки движка)")
            addToggle("Звук удара", S.hitSound, function(v) S.hitSound = v end)
            addChooser("Звук", X.HIT_SOUND_NAMES, S.hitSoundId, function(i) S.hitSoundId = i end)
            local hsBox = addInput("ID звука (мяу/няшка и т.д) — вставь свой ID")
            hsBox.Text = S.hitSoundCustom
            hsBox.FocusLost:Connect(function() S.hitSoundCustom = hsBox.Text end)
            addSection("У меня нет проверенных ID для мяу/няшек — вставь свой выше и выбери \"Свой ID\" в списке звука.")
            addSlider("Громкость %", 0, 100, S.hitSoundVol, function(v) S.hitSoundVol = v end, 10)
            addSection("Тест (эффект на тебе)")
            addButton("ТЕСТ одного удара", C.btn, function() X.testFx() end)
            addButton("ТЕСТ серии (4 удара)", C.btn, function() X.testFxSeries() end)
        elseif idx == 3 then
            addSection("Totem")
            addToggle("Auto Totem", S.totem, function(v) S.totem = v end)
            addChooser("Режим тотема", {"v1 — по HP", "v2 — если нет в руке"}, S.totemMode, function(i) S.totemMode = i end)
            addSlider("Totem HP (для v1)", 1, 10, S.totemThreshold, function(v) S.totemThreshold = v end)
            addToggle("v2: вернуть прошлый предмет", S.totemReturn, function(v) S.totemReturn = v end)
            addSection("Apple")
            addToggle("Auto Apple", S.apple, function(v) S.apple = v end)
            addSlider("Apple HP", 3, 20, S.appleThreshold, function(v) S.appleThreshold = v end)
            addToggle("Auto-Heal Combo", S.autoHeal, function(v) S.autoHeal = v end)
            addSection("Armor")
            addToggle("Auto Armor", S.autoArmor, function(v) S.autoArmor = v end)
            addSection("Auto Crystal [C]: обсидиан, кристалл на нём, подрыв рядом с ногами цели")
            addToggle("Auto Crystal", S.crystal, function(v) S.crystal = v end)
            addSlider("Дистанция до цели (studs)", 4, 20, S.crRange, function(v) S.crRange = v end, 1)
            addSlider("Не ближе (studs), чтобы не взорвать себя", 3, 15, S.crSafe, function(v) S.crSafe = v end, 1)
            addSlider("Мин. HP для работы", 1, 20, S.crMinHp, function(v) S.crMinHp = v end, 1)
            addSlider("Пауза между циклами (мс)", 100, 2000, S.crDelay, function(v) S.crDelay = v end, 100)
            addSlider("Размер блока (studs)", 2, 6, S.crBlock, function(v) S.crBlock = v end, 1)
            addChooser("Кнопка установки", {"Tool:Activate", "ЛКМ (VU)", "ПКМ (VU)"}, S.crBtn, function(i) S.crBtn = i end)
            addSection("Тесты по шагам (камера дёргается ~0.3с)")
            addButton("ТЕСТ 1: обсидиан перед собой", C.btn, function() X.crTest(1) end)
            addButton("ТЕСТ 2: кристалл на обсидиан", C.btn, function() X.crTest(2) end)
            addButton("ТЕСТ 3: ударить по кристаллу", C.btn, function() X.crTest(3) end)
        elseif idx == 4 then
            addSection("Игроки")
            addToggle("Над головой (halo / шляпа)", S.halo, function(v) S.halo = v end)
            addChooser("Стиль", {"Halo — кольцо", "Шляпа", "Halo — billboard", "Точки (старое)"}, S.headStyle,
                function(i) S.headStyle = i end)
            addToggle("Кольцо под ногами", S.footRing, function(v) S.footRing = v end)
            addToggle("Орбиты вокруг игрока", S.orbit, function(v) S.orbit = v end)
            addToggle("Анимация появления", S.spawnAnim, function(v) S.spawnAnim = v end)
            addToggle("Эффекты и на мне", S.selfFx, function(v) S.selfFx = v end)
            addToggle("Ник + дистанция + здоровье", S.nametag, function(v) S.nametag = v end)
            addToggle("ESP box", S.esp, function(v) S.esp = v end)
            addToggle("Chams", S.chams, function(v) S.chams = v end)
            addToggle("Tracers (линии к игрокам)", S.tracers, function(v) S.tracers = v end)
            addSlider("Дальность визуала (studs)", 40, 400, S.visRange, function(v) S.visRange = v end, 20)

            local updSwatch
            addSection("Цвета (всё, что рисуется в мире)")
            updSwatch = addSwatch()
            addChooser("Источник цвета", {"Пресет", "Свой цвет"}, S.colorSrc, function(i) S.colorSrc = i; updSwatch() end)
            addChooser("Пресет", X.ACCENT_NAMES, S.accent, function(i) S.accent = i; updSwatch() end)
            addSlider("Свой цвет A: оттенок", 0, 360, S.cAh, function(v) S.cAh = v; updSwatch() end, 10)
            addSlider("Свой цвет A: насыщенность", 0, 100, S.cAs, function(v) S.cAs = v; updSwatch() end, 10)
            addSlider("Свой цвет A: яркость", 20, 100, S.cAv, function(v) S.cAv = v; updSwatch() end, 10)
            addSlider("Свой цвет B: оттенок", 0, 360, S.cBh, function(v) S.cBh = v; updSwatch() end, 10)

            addSection("Halo (кольцо)")
            addSlider("Размер %", 50, 200, S.haloSize, function(v) S.haloSize = v end, 10)
            addSlider("Толщина", 4, 30, S.haloThick, function(v) S.haloThick = v end, 2)
            addSlider("Высота (x0.1)", -10, 20, S.haloLift, function(v) S.haloLift = v end, 1)
            addSlider("Наклон °", 0, 45, S.haloTilt, function(v) S.haloTilt = v end, 5)
            addSlider("Скорость вращения %", 0, 300, S.haloSpin, function(v) S.haloSpin = v end, 25)
            addChooser("Переливание", X.SHIM_NAMES, S.haloShim, function(i) S.haloShim = i end)

            addSection("Шляпа")
            addSlider("Размер %", 50, 200, S.hatSize, function(v) S.hatSize = v end, 10)
            addSlider("Высота (x0.1)", -10, 20, S.hatLift, function(v) S.hatLift = v end, 1)
            addSlider("Наклон °", 0, 45, S.hatTilt, function(v) S.hatTilt = v end, 5)
            addSlider("Прозрачность %", 0, 80, S.hatTrans, function(v) S.hatTrans = v end, 10)
            addChooser("Переливание", X.SHIM_NAMES, S.hatShim, function(i) S.hatShim = i end)

            addSection("Кольцо под ногами / орбиты / метка цели")
            addSlider("Размер %", 50, 250, S.ringSize, function(v) S.ringSize = v end, 10)
            addChooser("Переливание", X.SHIM_NAMES, S.ringShim, function(i) S.ringShim = i end)

            addSection("HUD")
            addToggle("Ватермарк (ping / fps / kills)", S.watermark, function(v) S.watermark = v end)
            addToggle("Радар", S.radar, function(v) S.radar = v end)
            addSlider("Дальность радара", 40, 300, S.radarRange, function(v) S.radarRange = v end, 20)
            addToggle("Прицел (crosshair)", S.crosshair, function(v) S.crosshair = v end)
            addSection("Свой персонаж")
            addToggle("Trail", S.trail, function(v) S.trail = v end)
            addToggle("Круги при прыжке", S.jumpCircle, function(v) S.jumpCircle = v end)
        elseif idx == 5 then
            addSection("Атмосфера (эффекты вокруг тебя)")
            addToggle("Снег", S.snow, function(v) S.snow = v end)
            addToggle("Дождь", S.rain, function(v) S.rain = v end)
            addToggle("Звездопад", S.stars, function(v) S.stars = v end)
            addToggle("Падающие метеоры", S.meteors, function(v) S.meteors = v end)
            addToggle("Лепестки сакуры", S.petals, function(v) S.petals = v end)
            addToggle("Светлячки", S.fireflies, function(v) S.fireflies = v end)
            addSlider("Интенсивность %", 20, 300, S.atmoRate, function(v) S.atmoRate = v end, 20)
            addSlider("Ветер", -20, 20, S.atmoWind, function(v) S.atmoWind = v end, 2)
            addSection("Экран")
            addToggle("Красная рамка при низком HP", S.lowHpFx, function(v) S.lowHpFx = v end)
            addToggle("Fullbright", S.fullbright, function(v) S.fullbright = v end)
            addToggle("No Fog", S.noFog, function(v) S.noFog = v end)
            addToggle("Своё время суток", S.timeOn, function(v) S.timeOn = v end)
            addSlider("Время (час)", 0, 24, S.clockTime, function(v) S.clockTime = v end)
            addSection("Камера")
            addToggle("FOV", S.fovOn, function(v) S.fovOn = v end)
            addSlider("FOV значение", 30, 120, S.fov, function(v) S.fov = v end, 5)
            addToggle("Зум камеры (далеко)", S.zoom, function(v) S.zoom = v end)
        elseif idx == 6 then
            addSection("Movement")
            addToggle("Speed", S.speedOn, function(v) S.speedOn = v end)
            addSlider("WalkSpeed", 1, 200, S.walkSpeed, function(v) S.walkSpeed = v end, 4)
            addToggle("Fly", S.fly, function(v) S.fly = v end)
            addSlider("Fly speed", 10, 200, S.flySpeed, function(v) S.flySpeed = v end, 10)
            addSection("Прыжок / Bunny Hop")
            addToggle("Auto Jump (всегда)", S.autoJump, function(v) S.autoJump = v end)
            addToggle("Bunny Hop (прыжки в движении)", S.bunnyHop, function(v) S.bunnyHop = v end)
            addChooser("Метод прыжка", {"Авто (сам подбирает)", "Humanoid", "Импульс", "Клавиша Space"}, S.jumpMethod,
                function(i) S.jumpMethod = i end)
            addSlider("Сила прыжка (импульс)", 30, 120, S.jumpPower, function(v) S.jumpPower = v end, 5)
            addSlider("Bhop: скорость (0 = без буста)", 0, 80, S.bhopBoost, function(v) S.bhopBoost = v end, 4)
            addToggle("Bhop: air-strafe (поворот в воздухе)", S.airStrafe, function(v) S.airStrafe = v end)
            addToggle("Infinite Jump", S.infJump, function(v) S.infJump = v end)
            addToggle("No-Clip", S.noClip, function(v) S.noClip = v end)
            addSection("Точка возврата")
            addButton("СОХРАНИТЬ ТОЧКУ", C.btn, function() X.wpSave() end)
            addButton("ТП К ТОЧКЕ", C.btn, function() X.wpTp() end)
            addSection("Safety")
            addToggle("Anti-Void", S.antiVoid, function(v) S.antiVoid = v end)
            addToggle("Anti-Knockback", S.antiKb, function(v) S.antiKb = v end)
            addToggle("Anti-AFK", S.antiAfk, function(v) S.antiAfk = v end)
            addSection("Производительность")
            addChooser("FPS лимит" .. (EXE.fps and "" or " (не поддерж.)"), X.FPS_NAMES, S.fpsCap, function(i)
                S.fpsCap = i
                X.applyFpsCap()
            end)
            addToggle("FPS Boost (без частиц/теней)", S.fpsBoost, function(v) S.fpsBoost = v; X.setBoost(v) end)
            addToggle("Ping Guard (пауза ударов при лаге)", S.pingGuard, function(v) S.pingGuard = v end)
            addChooser("Порог Ping Guard", X.PING_NAMES, S.pingIdx, function(i)
                S.pingIdx = i
                S.pingLimit = X.PING_VALUES[i + 1]
            end)
            addSection("Cheats")
            addToggle("Inf Items", S.infItems, function(v) S.infItems = v end)
        end
    end

    -- ===== клавиши =====
    local TOGGLE_NAMES = {killaura = "Killaura v1", ka2 = "Killaura v2", ka3 = "Killaura v3", totem = "Auto Totem",
        apple = "Auto Apple", crystal = "Auto Crystal", halo = "Halo / шляпа", fly = "Fly"}
    local function runBind(action)
        if action == "panel" then togglePanel() return end
        if action == "music" then X.musicToggle() return end
        if S[action] ~= nil then
            local nv = not S[action]
            if isKA(action) then X.kaSet(action, nv) else S[action] = nv end
            notify((TOGGLE_NAMES[action] or action) .. ": " .. (S[action] and "ON" or "OFF"), 1.6)
        end
    end
    bind(UIS.InputBegan, "keybinds", function(input, gp)
        if DEAD then return end
        if listening then
            if input.UserInputType == Enum.UserInputType.Keyboard then
                if input.KeyCode == Enum.KeyCode.Escape then
                    notify("Отмена", 1.2)
                else
                    binds[listening] = input.KeyCode.Name
                    notify((X.BIND_NAMES[listening] or listening) .. " → " .. input.KeyCode.Name, 2)
                end
                listening = nil
                if activeTab == 9 and MF.Visible then pcall(renderSection, 9) end
            end
            return
        end
        if gp or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local name = input.KeyCode.Name
        for action, key in pairs(binds) do
            if key == name then runBind(action) end
        end
    end)

    bind(lp.CharacterAdded, "respawn", function()
        task.wait(1.5)
        if MF.Visible then setPanel(false) end
        task.wait(0.5)
        if X.applyAllHB then X.applyAllHB() end
    end)

    X.setTabActive = setTabActive
end)

-- =====================================================================
-- 12. BOOT
-- =====================================================================
section("boot", function()
    local last = X.readRaw and tonumber(X.readRaw(EXE.dir .. "/last.txt"))
    if last and last >= 0 and last <= 4 and X.loadProfile then X.loadProfile(last, true) end
    if X.applyAllHB then X.applyAllHB() end
    if X.refreshUI then X.refreshUI() end
    notify("xhazg " .. VERSION .. " загружен · " .. AUTHOR, 3)
    notify(string.format("%s | fpscap:%s | файлы:%s", EXE.name, EXE.fps and "да" or "нет", EXE.fs and "да" or "нет"), 3.5)
end)

task.delay(0.4, function() if X.splashClose then X.splashClose() end end)
print("[XHAZG " .. VERSION .. "] READY — project by " .. AUTHOR .. " — tap ≡ to open (ошибок при старте: " .. ERR.count .. ")")
]==]

print("[XHAZG] boot: компиляция...")
local fn, cerr = loadstring(SRC, "=xhazg")
if not fn then fn, cerr = loadstring(SRC) end
if not fn then
    bootError("ошибка компиляции", cerr)
    return
end

local ok, rerr = xpcall(fn, function(m) return debug.traceback(tostring(m), 2) end)
if not ok then
    bootError("ошибка выполнения", rerr)
end
