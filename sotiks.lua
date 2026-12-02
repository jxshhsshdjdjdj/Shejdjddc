-- xhazg v55 — project by @xhazg
local VERSION, AUTHOR = "v55", "@xhazg"
local genv = (getgenv and getgenv()) or _G
if genv.XhazgUnload then pcall(genv.XhazgUnload) end -- повторный запуск чистит прошлую копию
genv.XhazgStore = genv.XhazgStore or {}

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
local lp = Players.LocalPlayer
local START = os.clock()

local DEAD = false
local conns = {}
local function track(c)
    if DEAD then pcall(function() c:Disconnect() end) return c end
    conns[#conns+1] = c
    return c
end

print("[XHAZG] " .. VERSION .. " loading")

-- ===== error logger + safe runners =====
local notify -- задаётся ниже
local errLog, errSeen, errCount = {}, {}, 0
local function logErr(tag, e)
    errCount = errCount + 1
    local msg = tostring(e)
    local key = tag .. "|" .. msg
    errSeen[key] = (errSeen[key] or 0) + 1
    if errSeen[key] == 1 then
        errLog[#errLog + 1] = string.format("[%s] %s: %s", os.date("%H:%M:%S"), tag, msg:sub(1, 150))
        if #errLog > 40 then table.remove(errLog, 1) end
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

-- ===== executor helpers =====
local setfps = setfpscap or set_fps_cap or (syn and syn.set_fps_cap)
local setclip = setclipboard or toclipboard or (syn and syn.write_clipboard)
local execName = "unknown"
pcall(function() if identifyexecutor then execName = tostring((identifyexecutor())) end end)
local hasFS = (writefile and readfile and isfile) and true or false
local CFG_DIR = "xhazg"
pcall(function() if hasFS and makefolder and isfolder and not isfolder(CFG_DIR) then makefolder(CFG_DIR) end end)

local function mk(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function corner(o, r) return mk("UICorner", {CornerRadius = r}, o) end

-- ===== PALETTE / THEME =====
local C = {
    bg = Color3.fromRGB(10, 10, 10), panel = Color3.fromRGB(22, 22, 22),
    row = Color3.fromRGB(28, 28, 28), btn = Color3.fromRGB(42, 42, 42),
    off = Color3.fromRGB(60, 60, 60), on = Color3.fromRGB(240, 240, 240),
    text = Color3.fromRGB(235, 235, 235), sub = Color3.fromRGB(150, 150, 150),
    black = Color3.fromRGB(0, 0, 0), white = Color3.fromRGB(255, 255, 255),
}
local THEME_NAMES = {"Белая", "Красная", "Розовая", "Фиолетовая", "Голубая", "Зелёная"}
local THEME_COLORS = {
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
    killaura = false, ka2 = false, aim = true, silentAim = false, teamCheck = false,
    hitbox = true, hitboxSize = 2, crits = false, noDelay = false, reach = 9.6, mode = 1,
    kaPrio = 0, atkMethod = 0, maxCps = 10, targetHud = true, targetMark = true,
    totem = false, totemReturn = true, apple = false, autoHeal = false, autoArmor = false,
    totemThreshold = 2, appleThreshold = 12,
    halo = true, headStyle = 1, footRing = true, orbit = false, accent = 0, hitFx = 0,
    nametag = true, esp = false, chams = false, dmgNumbers = true, visRange = 150,
    watermark = true, trail = false, jumpCircle = true, fovOn = false, fov = 90, zoom = false,
    noFog = false, timeOn = false, clockTime = 14, fullbright = false,
    speedOn = false, walkSpeed = 16, autoJump = false, bunnyHop = false, infJump = false,
    fly = false, flySpeed = 50, noClip = false, antiVoid = false, antiKb = false, antiAfk = true,
    infItems = false,
    fpsCap = 5, fpsBoost = false, pingGuard = true, pingLimit = 400, pingIdx = 2,
    notify = true, perfHud = false, autoSave = true, theme = 0, uiScale = 70, profile = 0,
    btnPearl = false, btnApple = false, btnSword = false, btnWeb = false, btnTotem = false,
    btnKA = false, btnKA2 = false, btnJump = false, btnEsp = false, btnFly = false,
}
local DEFAULTS = {}
for k, v in pairs(S) do DEFAULTS[k] = v end

local binds = {panel = "RightShift", killaura = "K", ka2 = "L", totem = "T", apple = "Y", halo = "H", fly = "F"}
local DEFAULT_BINDS = {}
for k, v in pairs(binds) do DEFAULT_BINDS[k] = v end
local BIND_ORDER = {"panel", "killaura", "ka2", "totem", "apple", "halo", "fly"}
local BIND_NAMES = {panel = "Открыть/закрыть панель", killaura = "Killaura v1", ka2 = "Killaura v2",
    totem = "Auto Totem", apple = "Auto Apple", halo = "Halo / шляпа", fly = "Fly"}

local SKIP = {profile = true}
local VOLATILE = {killaura = true, ka2 = true, fly = true, noClip = true} -- после загрузки профиля всегда выкл

local modes = {
    [0] = {speed = 0.67, hits = 1, reach = 9.6},
    [1] = {speed = 1.6,  hits = 1, reach = 12},
    [2] = {speed = 2.5,  hits = 3, reach = 16},
}

local ACCENT_NAMES = {"Белый", "Красный", "Розовый", "Фиолетовый", "Голубой", "Радуга"}
local ACCENT_COLORS = {
    Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 120, 190),
    Color3.fromRGB(170, 110, 255), Color3.fromRGB(90, 200, 255),
}
local function accent()
    if S.accent == 5 then return Color3.fromHSV((os.clock() * 0.25) % 1, 0.75, 1) end
    return ACCENT_COLORS[S.accent + 1] or C.white
end

local FPS_NAMES = {"30", "60", "90", "120", "240", "Unlock"}
local FPS_VALUES = {30, 60, 90, 120, 240, 999}
local PING_VALUES = {200, 300, 400, 600, 1000}
local PING_NAMES = {"200 ms", "300 ms", "400 ms", "600 ms", "1000 ms"}

local ORIG = {
    ambient = Lighting.Ambient, outdoor = Lighting.OutdoorAmbient, brightness = Lighting.Brightness,
    shadows = Lighting.GlobalShadows, fog = Lighting.FogEnd, zoom = lp.CameraMaxZoomDistance,
}

-- ===== ping / fps monitor =====
local pingMs, fpsSm = 0, 60
loop("ping", 0.25, function()
    pingMs = tonumber(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) or 0
end)
local function pingBad() return S.pingGuard and pingMs > S.pingLimit end

local function applyFpsCap()
    if setfps then pcall(setfps, FPS_VALUES[S.fpsCap + 1] or 60) end
end
applyFpsCap()

-- ===== GUI base =====
local parent
pcall(function() parent = (gethui and gethui()) or game:GetService("CoreGui") end)
if not parent then parent = lp:WaitForChild("PlayerGui") end
local function cleanOld(container)
    pcall(function()
        for _, g in ipairs(container:GetChildren()) do
            if g:IsA("ScreenGui") and (g.Name == "XhazgVertex" or g.Name == "XhazgPanel") then g:Destroy() end
        end
    end)
end
cleanOld(parent)
cleanOld(game:GetService("CoreGui"))
pcall(function() cleanOld(lp:WaitForChild("PlayerGui")) end)
pcall(function()
    for _, n in ipairs({"XhazgHalos", "XhazgVis"}) do
        local old = workspace:FindFirstChild(n)
        if old then old:Destroy() end
    end
end)

local sg = mk("ScreenGui", {Name = "XhazgPanel", IgnoreGuiInset = true, DisplayOrder = 999,
    ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
local okParent = pcall(function() sg.Parent = parent end)
if not okParent or not sg.Parent then sg.Parent = lp:WaitForChild("PlayerGui") end
local scale = mk("UIScale", {Scale = S.uiScale / 100}, sg)
print("[XHAZG] gui ok")

local MF, tabButtons, activeTab, renderSection, setTabActive
tabButtons = {}
activeTab = 1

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
local notifHolder = mk("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 50),
    Size = UDim2.fromOffset(250, 260), BackgroundTransparency = 1, ZIndex = 120}, sg)
mk("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
    HorizontalAlignment = Enum.HorizontalAlignment.Right}, notifHolder)
local notifN = 0
notify = function(text, dur)
    if DEAD or not S.notify then return end
    dur = dur or 2.2
    notifN = notifN + 1
    local kids = {}
    for _, c in ipairs(notifHolder:GetChildren()) do
        if c:IsA("Frame") then kids[#kids + 1] = c end
    end
    if #kids >= 5 then kids[1]:Destroy() end
    local f = mk("Frame", {Size = UDim2.fromOffset(240, 26), BackgroundColor3 = C.bg, BackgroundTransparency = 1,
        BorderSizePixel = 0, LayoutOrder = notifN, ZIndex = 121}, notifHolder)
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

-- ===== открывалка + панель =====
local function togglePanel()
    if DEAD or not MF then return end
    MF.Visible = not MF.Visible
    if MF.Visible then
        if setTabActive then setTabActive(activeTab) end
        if renderSection then
            local ok, err = pcall(renderSection, activeTab)
            if not ok then logErr("render", err) end
        end
    end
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
onClick(closeBtn, function() MF.Visible = false end)
makeDrag(hdr, MF, nil)

-- ===== табы (8 штук, 4 в ряд) =====
local tabs = mk("Frame", {Size = UDim2.new(1, -16, 0, 70), Position = UDim2.fromOffset(8, 44),
    BackgroundTransparency = 1, ZIndex = 51}, MF)
local tabNames = {"Combat", "Auto", "Visual", "Misc", "Кнопки", "Keys", "Config", "Info"}

setTabActive = function(i)
    for j, bb in ipairs(tabButtons) do
        bb.BackgroundColor3 = (j == i) and C.on or C.row
        bb.TextColor3 = (j == i) and C.black or C.text
    end
end

for i, name in ipairs(tabNames) do
    local row, col = math.floor((i - 1) / 4), (i - 1) % 4
    local b = mk("TextButton", {Size = UDim2.new(0.25, -4, 0, 30), Position = UDim2.new(col * 0.25, col, 0, row * 34),
        BackgroundColor3 = C.row, BorderSizePixel = 0, Text = name, TextColor3 = C.text, TextSize = 10,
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

-- ===== контент =====
local scroll = mk("ScrollingFrame", {Size = UDim2.new(1, -16, 1, -124), Position = UDim2.fromOffset(8, 118),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
    CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y, ClipsDescendants = true, ZIndex = 51}, MF)
themeReg(scroll, "ScrollBarImageColor3")
local sContent = mk("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundTransparency = 1, ZIndex = 51}, scroll)
mk("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, sContent)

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
    mk("TextLabel", {Size = UDim2.new(1, -140, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
        Text = label, TextColor3 = C.text, TextSize = 11, Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53}, row)
    local valLbl = mk("TextLabel", {Size = UDim2.new(0, 110, 1, 0), Position = UDim2.new(1, -122, 0, 0),
        BackgroundTransparency = 1, Text = options[(initial or 0) + 1] or options[1], TextColor3 = C.white,
        TextSize = 11, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 53}, row)
    local idx = initial or 0
    onClick(row, function()
        idx = (idx + 1) % #options
        valLbl.Text = options[idx + 1]
        cb(idx, options[idx + 1])
    end)
    return row, valLbl
end

local function addButton(text, color, cb, textColor)
    local b = mk("TextButton", {Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = color, BorderSizePixel = 0,
        Text = text, TextColor3 = textColor or C.white, TextSize = 13, Font = Enum.Font.GothamBold, ZIndex = 52}, sContent)
    corner(b, UDim.new(0, 8))
    onClick(b, cb)
end

-- ===== ядро: предметы =====
local function findFirst(pred)
    for _, dir in ipairs({lp:FindFirstChild("Backpack"), lp:FindFirstChild("StarterGear"), lp.Character}) do
        if dir then
            for _, it in ipairs(dir:GetChildren()) do
                if it:IsA("Tool") and pred(it) then return it end
            end
        end
    end
    return nil
end
local function findInBackpack(pred)
    local bp = lp:FindFirstChild("Backpack")
    if bp then
        for _, it in ipairs(bp:GetChildren()) do
            if it:IsA("Tool") and pred(it) then return it end
        end
    end
    return nil
end

local function isTotem(t) local n = t.Name:lower(); return n:find("totem") or n:find("тотем") or n:find("undying") end
local function isApple(t) local n = t.Name:lower(); return n:find("gold apple") or n:find("golden apple") or n:find("яблок") end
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

-- ===== ядро: бой =====
local lastTarget, lastTargetClock = nil, 0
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
            local skip = S.teamCheck and plr.Team ~= nil and plr.Team == lp.Team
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

local lastFire, guardShown = 0, false
loop("killaura", 0.05, function()
    if not (S.killaura or S.ka2) then return end
    if pingBad() then
        if not guardShown then guardShown = true; notify("Ping Guard: пауза ударов (" .. math.floor(pingMs) .. " ms)", 2.5) end
        return
    end
    guardShown = false
    local ch = lp.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end
    local mode = modes[S.mode] or modes[1]
    local target = getTarget(math.max(S.reach, mode.reach))
    if not target then return end
    lastTarget, lastTargetClock = target, os.clock()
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

-- ===== AUTO TOTEM (когда нет в руке) / APPLE =====
local function totemEquipped(ch)
    for _, d in ipairs(ch:GetChildren()) do
        if isTotem(d) then return true end
    end
    return false
end

local lastT, lastA = 0, 0
loop("totem", 0.15, function()
    local ch = lp.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end
    if S.totem and os.clock() - lastT > 1.2 and not totemEquipped(ch) then
        local t = findInBackpack(isTotem)
        if t then
            lastT = os.clock()
            local prev = ch:FindFirstChildOfClass("Tool")
            if equip(t) then
                local remotes = RS:FindFirstChild("Remotes")
                local offhand = remotes and remotes:FindFirstChild("OffhandSwap")
                if offhand then
                    pcall(function() offhand:FireServer(t) end)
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
local HB_NAMES = {HeadBlock = 1, TorsoBlock = 1, LeftArmBlock = 1, RightArmBlock = 1,
    LeftLegBlock = 1, RightLegBlock = 1, VoxelFallbackCollider = 1}
local function applyHB(char, sf)
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") and HB_NAMES[d.Name] then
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
loop("hitbox", 2, applyAllHB)

-- ===== VIS: общие хелперы =====
local visFolder = mk("Folder", {Name = "XhazgVis"}, workspace)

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

-- ===== эффект удара / цифры урона =====
local FX = {
    [0] = {count = 9,  spread = 4.5, rise = 2.5, t = 0.95, size = 1.0, glyph = "✦"},
    [1] = {count = 7,  spread = 2.2, rise = 4.5, t = 1.5,  size = 1.1, glyph = "♡"},
    [2] = {count = 12, spread = 6.0, rise = 1.5, t = 0.65, size = 0.7, glyph = "✸"},
    [3] = {count = 10, spread = 7.5, rise = 0.5, t = 0.6,  size = 1.2, glyph = "✺"},
    [4] = {count = 6,  spread = 1.2, rise = 6.0, t = 0.5,  size = 1.3, glyph = "ϟ"},
}

local function spawnEffect(adornee, kind)
    if not adornee or not adornee.Parent then return end
    local cfg = FX[kind]
    if not cfg then return end
    local col = accent()
    for i = 1, cfg.count do
        local startOff = Vector3.new((math.random() - 0.5) * 0.8, 0.8 + math.random() * 0.8, (math.random() - 0.5) * 0.8)
        local bill = mk("BillboardGui", {Adornee = adornee, Size = UDim2.fromOffset(44, 44), AlwaysOnTop = true,
            LightInfluence = 0, StudsOffset = startOff}, sg)
        local lbl = mk("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = cfg.glyph,
            TextSize = 30, Font = Enum.Font.GothamBold, TextColor3 = col, TextStrokeColor3 = C.black,
            TextStrokeTransparency = 0.35, TextTransparency = 1}, bill)
        local sc = mk("UIScale", {Scale = 0.2}, lbl)
        local ang = (i / cfg.count) * math.pi * 2 + math.random() * 0.7
        local spread = cfg.spread * (0.65 + math.random() * 0.5)
        local endOff = startOff + Vector3.new(math.cos(ang) * spread, cfg.rise * (0.6 + math.random() * 0.6), math.sin(ang) * spread)
        TweenService:Create(bill, TweenInfo.new(cfg.t, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {StudsOffset = endOff}):Play()
        TweenService:Create(lbl, TweenInfo.new(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {TextTransparency = 0}):Play()
        TweenService:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = cfg.size}):Play()
        task.delay(cfg.t * 0.45, function()
            if not (lbl and lbl.Parent) then return end
            local fade = TweenInfo.new(cfg.t * 0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
            TweenService:Create(lbl, fade, {TextTransparency = 1, TextStrokeTransparency = 1}):Play()
            TweenService:Create(sc, fade, {Scale = cfg.size * 0.35}):Play()
        end)
        task.delay(cfg.t + 0.15, function() if bill and bill.Parent then bill:Destroy() end end)
    end
end

local lastFxTime = 0
local function hitFx(char)
    if DEAD or S.hitFx == 5 then return end
    if os.clock() - lastFxTime < 0.12 then return end
    lastFxTime = os.clock()
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then spawnEffect(hrp, S.hitFx) end
end

local function spawnDamage(adornee, amount)
    if not adornee or not adornee.Parent then return end
    local startOff = Vector3.new((math.random() - 0.5) * 1.6, 2.2, (math.random() - 0.5) * 0.6)
    local bill = mk("BillboardGui", {Adornee = adornee, Size = UDim2.fromOffset(90, 30), AlwaysOnTop = true,
        LightInfluence = 0, StudsOffset = startOff}, sg)
    local lbl = mk("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Text = string.format("-%.1f", amount), TextSize = 20, Font = Enum.Font.GothamBold,
        TextColor3 = accent(), TextStrokeColor3 = C.black, TextStrokeTransparency = 0.2}, bill)
    TweenService:Create(bill, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {StudsOffset = startOff + Vector3.new(0, 2.6, 0)}):Play()
    task.delay(0.35, function()
        if lbl and lbl.Parent then
            TweenService:Create(lbl, TweenInfo.new(0.55), {TextTransparency = 1, TextStrokeTransparency = 1}):Play()
        end
    end)
    task.delay(1, function() if bill and bill.Parent then bill:Destroy() end end)
end

-- ===== VIS: шляпа / halo, кольцо, орбиты =====
local HAT = {{1.75, 0.08}}
for i = 1, 8 do HAT[#HAT + 1] = {1.25 * (1 - (i - 1) / 9), 0.11} end
local HALO_N, HALO_R = 14, 0.85
local vis = {}

local function getHead(char) return char:FindFirstChild("HeadBlock") or char:FindFirstChild("Head") end

local function buildHead(e, style)
    e.headStyle = style
    e.headParts = {}
    if style == 1 then
        e.hatYs = {}
        local y = 0
        for i, sp in ipairs(HAT) do
            local r, h = sp[1], sp[2]
            e.headParts[i] = newPart(e.folder, Enum.PartType.Cylinder, Vector3.new(h, r * 2, r * 2))
            e.hatYs[i] = y + h / 2
            y = y + h
        end
    else
        for i = 1, HALO_N do
            e.headParts[i] = newPart(e.folder, Enum.PartType.Ball, Vector3.new(0.2, 0.2, 0.2))
        end
    end
end
local function clearHead(e)
    if e.headParts then
        for _, p in ipairs(e.headParts) do pcall(function() p:Destroy() end) end
        e.headParts, e.headStyle, e.hatYs = nil, nil, nil
    end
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
        pcall(function() e.folder:Destroy() end)
        vis[char] = nil
    end
end

loop("vis-life", 0.5, function()
    if S.halo or S.footRing or S.orbit then
        for _, plr in ipairs(Players:GetPlayers()) do
            local char = plr.Character
            if plr ~= lp and char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 and char:FindFirstChild("HumanoidRootPart") then
                    local e = vis[char]
                    if not e then
                        e = {folder = mk("Folder", {Name = char.Name}, visFolder)}
                        vis[char] = e
                    end
                    if S.halo then
                        if e.headStyle ~= S.headStyle then clearHead(e); buildHead(e, S.headStyle) end
                    else clearHead(e) end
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
            if not char or not char.Parent or not hum or hum.Health <= 0 then killVis(char) end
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
    fpsSm = fpsSm + (1 / math.max(dt, 1e-4) - fpsSm) * 0.1
    if DEAD then return end
    visT = visT + dt
    local col = accent()
    local dark = col:Lerp(C.black, 0.35)
    local seq = ColorSequence.new({ColorSequenceKeypoint.new(0, col), ColorSequenceKeypoint.new(0.5, C.white),
        ColorSequenceKeypoint.new(1, col)})
    local myHrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")

    for char, e in pairs(vis) do
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then
            local far = myHrp and (hrp.Position - myHrp.Position).Magnitude > S.visRange or false
            if far ~= (e.hidden or false) then
                e.hidden = far
                e.folder.Parent = far and nil or visFolder
            end
            if not far then
                local head = getHead(char)
                if e.headParts and head then
                    if e.headStyle == 1 and e.hatYs then
                        local base = head.Position + Vector3.new(0, head.Size.Y / 2 + 0.02 + math.sin(visT * 2) * 0.04, 0)
                        local n = #e.headParts
                        for i, p in ipairs(e.headParts) do
                            p.CFrame = CFrame.new(base + Vector3.new(0, e.hatYs[i], 0)) * CFrame.Angles(0, 0, math.pi / 2)
                            p.Color = (i == 1) and dark or col:Lerp(dark, (i - 1) / n)
                            p.Transparency = 0.1
                        end
                    else
                        local base = head.Position + Vector3.new(0, head.Size.Y / 2 + 0.75 + math.sin(visT * 2) * 0.07, 0)
                        for i, p in ipairs(e.headParts) do
                            local a = (i / HALO_N) * math.pi * 2 + visT * 1.3
                            p.CFrame = CFrame.new(base + Vector3.new(math.cos(a) * HALO_R, 0, math.sin(a) * HALO_R))
                            p.Color = col
                            p.Transparency = 0
                        end
                    end
                end
                if e.ring then
                    if os.clock() - (e.gyT or 0) > 0.1 then e.gy, e.gyT = groundY(char, hrp), os.clock() end
                    local pulse = 1 + math.sin(visT * 3) * 0.06
                    e.ring.Size = Vector3.new(4.2 * pulse, 0.05, 4.2 * pulse)
                    e.ring.CFrame = CFrame.new(hrp.Position.X, e.gy or hrp.Position.Y - 3, hrp.Position.Z)
                    e.ringGrads[1].Color, e.ringGrads[2].Color = seq, seq
                    e.ringGrads[1].Rotation = (visT * 90) % 360
                    e.ringGrads[2].Rotation = (-visT * 60) % 360
                end
                if e.orbit then
                    for k, p in ipairs(e.orbit) do
                        local a = visT * 2 + (k - 1) * math.pi / 2
                        p.CFrame = CFrame.new(hrp.Position + Vector3.new(math.cos(a) * 1.9, math.sin(visT * 3 + k) * 0.7, math.sin(a) * 1.9))
                        p.Color, p.Transparency = col, 0
                    end
                end
            end
        end
    end

    local tgt = lastTarget
    if S.targetMark and tgt and tgt.Parent and os.clock() - lastTargetClock < 1.2 then
        local thrp = tgt:FindFirstChild("HumanoidRootPart")
        if thrp then
            if tMark.Parent ~= visFolder then tMark.Parent = visFolder end
            tMark.CFrame = CFrame.new(thrp.Position.X, groundY(tgt, thrp), thrp.Position.Z)
            local pulse = 1 + math.sin(visT * 6) * 0.08
            tMark.Size = Vector3.new(5.4 * pulse, 0.05, 5.4 * pulse)
            for _, g in ipairs(tGrads) do g.Color = seq end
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

-- ===== детект ударов =====
local VC = RS:FindFirstChild("VoxelCombat")
local feedback = VC and VC:FindFirstChild("Feedback")
if feedback then
    bind(feedback.OnClientEvent, "feedback", function(kind)
        if tostring(kind) == "HitConfirm" and lastTarget and lastTarget.Parent then hitFx(lastTarget) end
    end)
end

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
                    hitFx(plr.Character)
                    if S.dmgNumbers then spawnDamage(thrp, prev - hum.Health) end
                end
                hpMemo[hum] = hum.Health
            end
        end
    end
end)

-- ===== SPEED / NOCLIP / ANTI =====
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

-- ===== AUTO JUMP / BUNNY / INF JUMP =====
local lastJump = 0
bind(RunService.Heartbeat, "autojump", function()
    if DEAD or not (S.autoJump or S.bunnyHop) then return end
    local ch = lp.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end
    local now = os.clock()
    if now - lastJump < 0.12 then return end
    pcall(function()
        if hum.UseJumpPower then
            if hum.JumpPower < 30 then hum.JumpPower = 50 end
        elseif hum.JumpHeight < 4 then
            hum.JumpHeight = 7.2
        end
        hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
    end)
    local st = hum:GetState()
    local grounded = hum.FloorMaterial ~= Enum.Material.Air
        or st == Enum.HumanoidStateType.Running
        or st == Enum.HumanoidStateType.RunningNoPhysics
        or st == Enum.HumanoidStateType.Landed
    if not grounded then return end
    if S.bunnyHop and not S.autoJump and hum.MoveDirection.Magnitude < 0.1 then return end
    lastJump = now
    pcall(function() hum.Jump = true end)
    pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
end)
bind(UIS.JumpRequest, "infjump", function()
    if DEAD or not S.infJump then return end
    local ch = lp.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

-- ===== FLY =====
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
            local flatLook = Vector3.new(look.X, 0, look.Z)
            flatLook = flatLook.Magnitude > 1e-3 and flatLook.Unit or Vector3.new(0, 0, -1)
            local flatRight = Vector3.new(-flatLook.Z, 0, flatLook.X)
            vel = look * md:Dot(flatLook) * S.flySpeed + flatRight * md:Dot(flatRight) * S.flySpeed
        end
        if hum.Jump then vel = vel + Vector3.new(0, S.flySpeed, 0) end
        flyBV.Velocity = vel
    elseif flyBV then
        killFly()
    end
end)

-- ===== LIGHTING =====
local lightTouched, fogTouched = false, false
local function restoreLighting()
    if lightTouched then
        lightTouched = false
        Lighting.Ambient, Lighting.OutdoorAmbient = ORIG.ambient, ORIG.outdoor
        Lighting.Brightness, Lighting.GlobalShadows = ORIG.brightness, ORIG.shadows
    end
    if fogTouched then
        fogTouched = false
        Lighting.FogEnd = ORIG.fog
    end
end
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

-- ===== FPS BOOST =====
local boost = {on = false, list = {}, post = {}, shadows = true}
local function setBoost(on)
    if on and not boost.on then
        boost.on = true
        boost.shadows = Lighting.GlobalShadows
        pcall(function() Lighting.GlobalShadows = false end)
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
        for _, d in ipairs(workspace:GetDescendants()) do
            if (d:IsA("ParticleEmitter") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles")
                or d:IsA("Trail") or d:IsA("Beam")) and d.Enabled and d.Name ~= "XhazgTrail" then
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

-- ===== TRAIL / JUMP CIRCLE / FOV / ZOOM =====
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

local function spawnJumpRing(pos)
    local part = newPart(visFolder, nil, Vector3.new(1, 0.05, 1))
    part.Transparency = 1
    part.CFrame = CFrame.new(pos)
    local strokes = buildRingGui(part)
    local col = accent()
    for _, s in ipairs(strokes) do
        s.Color = col
        TweenService:Create(s, TweenInfo.new(0.7), {Transparency = 1}):Play()
    end
    TweenService:Create(part, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {Size = Vector3.new(7, 0.05, 7)}):Play()
    task.delay(0.85, function() if part then part:Destroy() end end)
end

local function hookChar(ch)
    local hum = ch:WaitForChild("Humanoid", 5)
    if not hum then return end
    bind(hum.StateChanged, "jumpring", function(_, new)
        if DEAD or not S.jumpCircle then return end
        if new == Enum.HumanoidStateType.Jumping then
            local hrp = ch:FindFirstChild("HumanoidRootPart")
            if hrp then spawnJumpRing(Vector3.new(hrp.Position.X, groundY(ch, hrp), hrp.Position.Z)) end
        end
    end)
end
bind(lp.CharacterAdded, "char-hook", function(ch) task.spawn(hookChar, ch) end)
if lp.Character then task.spawn(hookChar, lp.Character) end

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
local zoomWas = false
loop("zoom", 0.5, function()
    if S.zoom ~= zoomWas then
        zoomWas = S.zoom
        lp.CameraMaxZoomDistance = zoomWas and 400 or ORIG.zoom
    end
end)

-- ===== WATERMARK / PERF HUD / TARGET HUD =====
local wm = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10),
    Size = UDim2.fromOffset(300, 26), BackgroundColor3 = C.bg, BackgroundTransparency = 0.15,
    BorderSizePixel = 0, ZIndex = 90}, sg)
corner(wm, UDim.new(1, 0))
themeReg(mk("UIStroke", {Transparency = 0.6, Thickness = 1}, wm), "Color")
local wmLbl = mk("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextColor3 = C.white,
    TextSize = 12, Font = Enum.Font.GothamBold, ZIndex = 91, Text = "xhazg"}, wm)
loop("watermark", 0.5, function()
    wm.Visible = S.watermark
    if S.watermark then
        wmLbl.Text = string.format("xhazg %s  |  %dms  |  %d FPS  |  %s", VERSION, math.floor(pingMs), math.floor(fpsSm), AUTHOR)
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
    for _ in pairs(vis) do visN = visN + 1 end
    perfLbl.Text = string.format(" FPS   %d\n PING  %d ms\n MEM   %d MB\n HB    %.1f ms\n INST  %d\n VIS   %d  ERR %d",
        math.floor(fpsSm), math.floor(pingMs), math.floor(mem), hb, inst, visN, errCount)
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
    if S.targetHud and lastTarget and lastTarget.Parent and os.clock() - lastTargetClock < 1.5 then
        local hum = lastTarget:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then
            show = true
            local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
            thCur = thCur + (ratio - thCur) * 0.3
            thFill.Size = UDim2.new(thCur, 0, 1, 0)
            thFill.BackgroundColor3 = accent()
            thName.Text = lastTarget.Name
            thHp.Text = string.format("%d / %d", math.floor(hum.Health + 0.5), math.floor(hum.MaxHealth))
        end
    end
    thud.Visible = show
end)

-- ===== QUICK BUTTONS =====
local quick = {}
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

local function toolTap(pred)
    return function()
        task.spawn(function()
            local ch = lp.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if not hum then return end
            local held = ch:FindFirstChildOfClass("Tool")
            if held and pred(held) then
                pcall(function() hum:UnequipTools() end)
            else
                local it = findFirst(pred)
                if it then equip(it) else notify("Предмет не найден", 1.5) end
            end
        end)
    end
end
local function toolOn(pred)
    return function()
        local ch = lp.Character
        local t = ch and ch:FindFirstChildOfClass("Tool")
        return (t ~= nil and pred(t)) and true or false
    end
end

local QUICK_DEFS = {
    {key = "btnPearl", name = "pearl", label = "PRL", text = "Перл", pred = isPearl},
    {key = "btnApple", name = "apple", label = "APL", text = "Яблоко", pred = isApple},
    {key = "btnSword", name = "sword", label = "SWD", text = "Меч", pred = isSword},
    {key = "btnWeb", name = "web", label = "WEB", text = "Паутина", pred = isCobweb},
    {key = "btnTotem", name = "totem", label = "TTM", text = "Тотем", pred = isTotem},
}
local FEATURE_DEFS = {
    {key = "btnKA", name = "ka", label = "KA", text = "Killaura v1", flag = "killaura"},
    {key = "btnKA2", name = "ka2", label = "KA2", text = "Killaura v2", flag = "ka2"},
    {key = "btnJump", name = "jmp", label = "JMP", text = "Auto Jump", flag = "autoJump"},
    {key = "btnEsp", name = "esp", label = "ESP", text = "ESP", flag = "esp"},
    {key = "btnFly", name = "fly", label = "FLY", text = "Fly", flag = "fly"},
}

-- ===== КОНФИГИ (профили, автосейв, сброс) =====
local function profilePath(i) return CFG_DIR .. "/profile" .. (i + 1) .. ".json" end
local function readRaw(path)
    if hasFS then
        local ok, r = pcall(function() if isfile(path) then return readfile(path) end end)
        return ok and r or nil
    end
    return genv.XhazgStore[path]
end
local function writeRaw(path, data)
    if hasFS then
        local ok = pcall(writefile, path, data)
        return ok
    end
    genv.XhazgStore[path] = data
    return true
end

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
    applyFpsCap()
    setBoost(S.fpsBoost)
    scale.Scale = S.uiScale / 100
    applyAllHB()
    local c = THEME_COLORS[S.theme + 1] or THEME_COLORS[1]
    C.on = c
    for _, t in ipairs(themed) do
        if t[1].Parent then pcall(function() t[1][t[2]] = c end) end
    end
    setTabActive(activeTab)
    if MF.Visible then pcall(renderSection, activeTab) end
end

local function saveProfile(i, silent)
    local ok = writeRaw(profilePath(i), serialize())
    writeRaw(CFG_DIR .. "/last.txt", tostring(i))
    if not silent then notify(ok and ("Профиль " .. (i + 1) .. " сохранён") or "Ошибка сохранения", 2) end
    return ok
end

local function loadProfile(i, silent)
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

local function resetAll()
    for k, v in pairs(DEFAULTS) do S[k] = v end
    for k, v in pairs(DEFAULT_BINDS) do binds[k] = v end
    for name in pairs(quick) do killQuick(name) end
    applyAfterLoad()
    notify("Настройки сброшены", 2)
end

local autoAcc = 0
loop("autosave", 1, function()
    autoAcc = autoAcc + 1
    if S.autoSave and autoAcc >= 20 then
        autoAcc = 0
        saveProfile(S.profile, true)
    end
end)

-- ===== INFO helpers =====
local placeName = "..."
task.spawn(function()
    pcall(function() placeName = MarketplaceService:GetProductInfo(game.PlaceId).Name end)
end)
local function fmtTime(sec)
    sec = math.floor(sec)
    return string.format("%02d:%02d:%02d", math.floor(sec / 3600), math.floor(sec / 60) % 60, sec % 60)
end
local function countOn()
    local n = 0
    for k, v in pairs(S) do
        if v == true and not tostring(k):find("^btn") then n = n + 1 end
    end
    return n
end

-- ===== SAFE UNLOAD =====
local function unload()
    if DEAD then return end
    if S.autoSave then pcall(saveProfile, S.profile, true) end
    DEAD = true
    pcall(function() genv.XhazgUnload = nil end)
    S.hitbox = false
    pcall(applyAllHB)
    pcall(setBoost, false)
    killFly()
    for char in pairs(vis) do killVis(char) end
    pcall(function() visFolder:Destroy() end)
    for char in pairs(espData) do killEsp(char) end
    for name in pairs(quick) do killQuick(name) end
    pcall(restoreLighting)
    pcall(function() lp.CameraMaxZoomDistance = ORIG.zoom end)
    pcall(function() if origFov and workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = origFov end end)
    pcall(function()
        local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        if hum and wsOrig[hum] ~= nil then hum.WalkSpeed = wsOrig[hum] end
    end)
    for p in pairs(ncOrig) do pcall(function() p.CanCollide = true end) end
    pcall(cleanTrail)
    if setfps then pcall(setfps, 60) end
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(function() sg:Destroy() end)
    print("[XHAZG] unloaded")
end
genv.XhazgUnload = unload

-- ===== KEYBINDS =====
local listening
local TOGGLE_BINDS = {killaura = "Killaura v1", ka2 = "Killaura v2", totem = "Auto Totem",
    apple = "Auto Apple", halo = "Halo / шляпа", fly = "Fly"}
local function runBind(action)
    if action == "panel" then togglePanel() return end
    if S[action] ~= nil then
        S[action] = not S[action]
        notify((TOGGLE_BINDS[action] or action) .. ": " .. (S[action] and "ON" or "OFF"), 1.6)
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
                notify((BIND_NAMES[listening] or listening) .. " → " .. input.KeyCode.Name, 2)
            end
            listening = nil
            if activeTab == 6 and MF.Visible then pcall(renderSection, 6) end
        end
        return
    end
    if gp or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local name = input.KeyCode.Name
    for action, key in pairs(binds) do
        if key == name then runBind(action) end
    end
end)

-- ===== RENDER =====
local function renderButtons()
    clearContent()
    addSection("Предметы (тап: взять / убрать из руки)")
    for _, d in ipairs(QUICK_DEFS) do
        addToggle(d.text, S[d.key], function(v)
            S[d.key] = v
            if v then makeQuick(d.name, d.label, toolTap(d.pred), toolOn(d.pred)) else killQuick(d.name) end
        end)
    end
    addSection("Быстрые переключатели")
    for _, d in ipairs(FEATURE_DEFS) do
        addToggle(d.text .. " (вкл/выкл)", S[d.key], function(v)
            S[d.key] = v
            if v then
                makeQuick(d.name, d.label, function()
                    S[d.flag] = not S[d.flag]
                    notify(d.text .. ": " .. (S[d.flag] and "ON" or "OFF"), 1.4)
                end, function() return S[d.flag] end)
            else
                killQuick(d.name)
            end
        end)
    end
    addSection("Действия")
    addButton("УБРАТЬ ВСЕ КНОПКИ", C.btn, function()
        for name in pairs(quick) do killQuick(name) end
        for _, d in ipairs(QUICK_DEFS) do S[d.key] = false end
        for _, d in ipairs(FEATURE_DEFS) do S[d.key] = false end
        renderButtons()
    end)
end

local function renderKeys()
    clearContent()
    addSection("Тап по строке, затем нажми клавишу (Esc = отмена). Нужна клавиатура.")
    for _, a in ipairs(BIND_ORDER) do
        local row = mk("TextButton", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.row, BorderSizePixel = 0,
            Text = "", AutoButtonColor = false, ZIndex = 52}, sContent)
        corner(row, UDim.new(0, 8))
        mk("TextLabel", {Size = UDim2.new(1, -140, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
            Text = BIND_NAMES[a], TextColor3 = C.text, TextSize = 11, Font = Enum.Font.Gotham,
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
        for k, v in pairs(DEFAULT_BINDS) do binds[k] = v end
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
    addButton("СОХРАНИТЬ профиль", C.btn, function() saveProfile(S.profile) end)
    addButton("ЗАГРУЗИТЬ профиль", C.btn, function() loadProfile(S.profile) end)
    addToggle("Автосохранение (каждые 20с и при выходе)", S.autoSave, function(v) S.autoSave = v end)
    addSection("Интерфейс")
    addSlider("Масштаб UI %", 50, 110, S.uiScale, function(v) S.uiScale = v; scale.Scale = v / 100 end, 5)
    addChooser("Цвет интерфейса", THEME_NAMES, S.theme, function(i) S.theme = i; applyAfterLoad() end)
    addToggle("Уведомления", S.notify, function(v) S.notify = v end)
    addToggle("Performance HUD", S.perfHud, function(v) S.perfHud = v end)
    addSection("Сброс")
    addButton("СБРОС ВСЕХ НАСТРОЕК", C.btn, resetAll)
    addSection(hasFS and ("Файлы: папка " .. CFG_DIR .. "/ в workspace executor-а")
        or "Executor без файлов: настройки живут только до закрытия игры")
    addSection("Killaura, Fly и NoClip после загрузки профиля всегда выключены.")
end

local function renderInfo()
    addSection("Info")
    local infoLbl = mk("TextLabel", {Size = UDim2.new(1, 0, 0, 190), BackgroundColor3 = C.row, BorderSizePixel = 0,
        Text = "", TextColor3 = C.white, TextSize = 11, Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 52}, sContent)
    corner(infoLbl, UDim.new(0, 8))
    addSection("Лог ошибок")
    local errLbl = mk("TextLabel", {Size = UDim2.new(1, 0, 0, 120), BackgroundColor3 = C.row, BorderSizePixel = 0,
        Text = "", TextColor3 = C.sub, TextSize = 10, Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, ZIndex = 52}, sContent)
    corner(errLbl, UDim.new(0, 8))
    task.spawn(function()
        while infoLbl.Parent and not DEAD do
            pcall(function()
                local ch = lp.Character
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                infoLbl.Text = table.concat({
                    "  xhazg " .. VERSION,
                    "  проект от " .. AUTHOR,
                    "  executor: " .. execName,
                    "  игра: " .. placeName,
                    "  PlaceId: " .. tostring(game.PlaceId),
                    string.format("  ping: %d ms  |  fps: %d", math.floor(pingMs), math.floor(fpsSm)),
                    "  игроков: " .. #Players:GetPlayers(),
                    "  аптайм: " .. fmtTime(os.clock() - START),
                    string.format("  HP: %d  |  WS: %d  |  Kills: %d",
                        hum and math.floor(hum.Health) or 0, hum and math.floor(hum.WalkSpeed) or 0,
                        tonumber(lp:GetAttribute("Kills")) or 0),
                    "  функций включено: " .. countOn(),
                    "  ошибок: " .. errCount .. "  |  ping guard: " .. (S.pingGuard and "on" or "off"),
                }, "\n")
                local lines = {}
                for i = math.max(1, #errLog - 7), #errLog do lines[#lines + 1] = errLog[i] end
                errLbl.Text = (#lines > 0) and table.concat(lines, "\n") or "  лог пуст"
            end)
            task.wait(0.5)
        end
    end)
    addButton("COPY " .. AUTHOR, C.btn, function()
        if setclip then pcall(setclip, AUTHOR); notify("Скопировано: " .. AUTHOR, 1.5)
        else notify("Буфер не поддерживается", 1.5) end
    end)
    addButton("COPY LOG", C.btn, function()
        if setclip then pcall(setclip, table.concat(errLog, "\n")); notify("Лог скопирован", 1.5)
        else notify("Буфер не поддерживается", 1.5) end
    end)
    addButton("CLEAR LOG", C.btn, function() errLog, errSeen, errCount = {}, {}, 0 end)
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

renderSection = function(idx)
    if idx == 5 then renderButtons() return end
    if idx == 6 then renderKeys() return end
    if idx == 7 then renderConfig() return end
    clearContent()
    if idx == 1 then
        addSection("Killaura")
        addToggle("Killaura v1 (крутит камеру)", S.killaura, function(v) S.killaura = v end)
        addToggle("Killaura v2 (экран не двигается)", S.ka2, function(v) S.ka2 = v end)
        addChooser("Режим", {"Слабая", "Обычная", "Сильная"}, S.mode, function(i)
            S.mode = i
            if modes[i] then S.reach = modes[i].reach end
        end)
        addChooser("Приоритет цели", {"Ближайший", "Мин. HP"}, S.kaPrio, function(i) S.kaPrio = i end)
        addChooser("Метод удара", {"Click (VU)", "Tool:Activate"}, S.atkMethod, function(i) S.atkMethod = i end)
        addSlider("Reach", 9, 25, S.reach, function(v) S.reach = v end)
        addSlider("Макс. ударов/сек (анти-лаг)", 3, 20, S.maxCps, function(v) S.maxCps = v end)
        addToggle("Team check", S.teamCheck, function(v) S.teamCheck = v end)
        addToggle("Silent Aim (только v1)", S.silentAim, function(v) S.silentAim = v end)
        addToggle("Crits", S.crits, function(v) S.crits = v end)
        addToggle("No Delay (в пределах лимита)", S.noDelay, function(v) S.noDelay = v end)
        addToggle("Target HUD", S.targetHud, function(v) S.targetHud = v end)
        addToggle("Метка под целью", S.targetMark, function(v) S.targetMark = v end)
        addSection("Hitbox")
        addToggle("Hitbox", S.hitbox, function(v) S.hitbox = v; applyAllHB() end)
        addSlider("Размер hitbox", 1, 8, S.hitboxSize, function(v) S.hitboxSize = v; applyAllHB() end)
    elseif idx == 2 then
        addSection("Totem")
        addToggle("Auto Totem (если нет в руке)", S.totem, function(v) S.totem = v end)
        addToggle("Вернуть прошлый предмет", S.totemReturn, function(v) S.totemReturn = v end)
        addSection("Apple")
        addToggle("Auto Apple", S.apple, function(v) S.apple = v end)
        addSlider("Apple HP", 3, 20, S.appleThreshold, function(v) S.appleThreshold = v end)
        addToggle("Auto-Heal Combo", S.autoHeal, function(v) S.autoHeal = v end)
        addSection("Armor")
        addToggle("Auto Armor", S.autoArmor, function(v) S.autoArmor = v end)
    elseif idx == 3 then
        addSection("Игроки")
        addToggle("Над головой", S.halo, function(v) S.halo = v end)
        addChooser("Стиль", {"Halo", "Шляпа"}, S.headStyle, function(i) S.headStyle = i end)
        addToggle("Кольцо под ногами", S.footRing, function(v) S.footRing = v end)
        addToggle("Орбиты вокруг игрока", S.orbit, function(v) S.orbit = v end)
        addToggle("Ник + дистанция + здоровье", S.nametag, function(v) S.nametag = v end)
        addToggle("ESP box", S.esp, function(v) S.esp = v end)
        addToggle("Chams", S.chams, function(v) S.chams = v end)
        addSlider("Дальность визуала (studs)", 40, 400, S.visRange, function(v) S.visRange = v end, 20)
        addSection("Цвет мира")
        addChooser("Акцент", ACCENT_NAMES, S.accent, function(i) S.accent = i end)
        addSection("Эффект удара")
        addChooser("Тип", {"Звёзды", "Сердца", "Искры", "Взрыв", "Молния", "Нет"}, S.hitFx, function(i) S.hitFx = i end)
        addToggle("Цифры урона", S.dmgNumbers, function(v) S.dmgNumbers = v end)
        addButton("ТЕСТ эффекта", C.btn, function()
            local ch = lp.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            if hrp then
                lastFxTime = 0
                spawnEffect(hrp, S.hitFx == 5 and 0 or S.hitFx)
                spawnDamage(hrp, 4.5)
            end
        end)
        addSection("HUD")
        addToggle("Ватермарк (ping / fps)", S.watermark, function(v) S.watermark = v end)
        addSection("Свой персонаж / мир")
        addToggle("Trail", S.trail, function(v) S.trail = v end)
        addToggle("Круги при прыжке", S.jumpCircle, function(v) S.jumpCircle = v end)
        addToggle("FOV", S.fovOn, function(v) S.fovOn = v end)
        addSlider("FOV значение", 30, 120, S.fov, function(v) S.fov = v end, 5)
        addToggle("Зум камеры (далеко)", S.zoom, function(v) S.zoom = v end)
        addToggle("Fullbright", S.fullbright, function(v) S.fullbright = v end)
        addToggle("No Fog", S.noFog, function(v) S.noFog = v end)
        addToggle("Своё время суток", S.timeOn, function(v) S.timeOn = v end)
        addSlider("Время (час)", 0, 24, S.clockTime, function(v) S.clockTime = v end)
    elseif idx == 4 then
        addSection("Movement")
        addToggle("Speed", S.speedOn, function(v) S.speedOn = v end)
        addSlider("WalkSpeed", 1, 200, S.walkSpeed, function(v) S.walkSpeed = v end, 4)
        addToggle("Fly", S.fly, function(v) S.fly = v end)
        addSlider("Fly speed", 10, 200, S.flySpeed, function(v) S.flySpeed = v end, 10)
        addToggle("Auto Jump (всегда)", S.autoJump, function(v) S.autoJump = v end)
        addToggle("Bunny Hop (в движении)", S.bunnyHop, function(v) S.bunnyHop = v end)
        addToggle("Infinite Jump", S.infJump, function(v) S.infJump = v end)
        addToggle("No-Clip", S.noClip, function(v) S.noClip = v end)
        addSection("Safety")
        addToggle("Anti-Void", S.antiVoid, function(v) S.antiVoid = v end)
        addToggle("Anti-Knockback", S.antiKb, function(v) S.antiKb = v end)
        addToggle("Anti-AFK", S.antiAfk, function(v) S.antiAfk = v end)
        addSection("Производительность")
        addChooser("FPS лимит" .. (setfps and "" or " (не поддерж.)"), FPS_NAMES, S.fpsCap, function(i)
            S.fpsCap = i
            applyFpsCap()
        end)
        addToggle("FPS Boost (без частиц/теней)", S.fpsBoost, function(v) S.fpsBoost = v; setBoost(v) end)
        addToggle("Ping Guard (пауза ударов при лаге)", S.pingGuard, function(v) S.pingGuard = v end)
        addChooser("Порог Ping Guard", PING_NAMES, S.pingIdx, function(i)
            S.pingIdx = i
            S.pingLimit = PING_VALUES[i + 1]
        end)
        addSection("Cheats")
        addToggle("Inf Items", S.infItems, function(v) S.infItems = v end)
    elseif idx == 8 then
        renderInfo()
    end
end

bind(lp.CharacterAdded, "respawn", function()
    task.wait(1.5)
    if MF then MF.Visible = false end
    task.wait(0.5)
    applyAllHB()
end)

-- ===== автозагрузка последнего профиля =====
do
    local last = tonumber(readRaw(CFG_DIR .. "/last.txt"))
    if last and last >= 0 and last <= 4 then loadProfile(last, true) end
end

applyAllHB()
setTabActive(1)
local ok, err = pcall(renderSection, 1)
if not ok then logErr("initial-render", err) end
notify("xhazg " .. VERSION .. " загружен · " .. AUTHOR, 3)
print("[XHAZG " .. VERSION .. "] READY — project by " .. AUTHOR .. " — tap ≡ to open")