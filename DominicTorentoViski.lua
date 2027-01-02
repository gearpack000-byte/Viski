--[[
    ╔══════════════════════════════════════════════╗
    ║   V I S K I   L O A D E R  •  Xmas Edition  ║
    ║   Murder Mystery 2 hub • rebuilt UI • English  ║
    ╚══════════════════════════════════════════════╝
]]

local genv = (type(getgenv) == "function" and getgenv()) or _G
if type(genv.__ViskiLoader) == "table" and type(genv.__ViskiLoader.Unload) == "function" then
    pcall(genv.__ViskiLoader.Unload)
end

local Players           = game:GetService("Players")
local UIS               = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace         = game:GetService("Workspace")
local HttpService       = game:GetService("HttpService")
local CoreGui           = game:GetService("CoreGui")
local Lighting          = game:GetService("Lighting")
local TextChatService   = game:GetService("TextChatService")
local LP                = Players.LocalPlayer

local Viski = { conns = {}, cleanups = {}, guis = {}, alive = true }
genv.__ViskiLoader = Viski

local function bind(signal, fn)
    local c = signal:Connect(fn)
    table.insert(Viski.conns, c)
    return c
end
local function onUnload(fn) table.insert(Viski.cleanups, fn) end
local function Cam() return Workspace.CurrentCamera end

-- Lag spotter: prints a console line for every frame that took longer than 90 ms, with the gap since the previous spike.
-- A steady gap (e.g. ~5 s) points at a periodic job; compare it with what you had switched on at that moment.
do
    local lastSpike = os.clock()
    bind(RunService.Heartbeat, function(dt)
        if dt > 0.09 then
            local now = os.clock()
            warn(string.format("[Viski lag] %d ms frame, %.1f s since last spike", math.floor(dt * 1000), now - lastSpike))
            lastSpike = now
        end
    end)
end

function Viski.Unload()
    Viski.alive = false
    for _, f in ipairs(Viski.cleanups) do pcall(f) end
    for _, c in ipairs(Viski.conns) do pcall(function() c:Disconnect() end) end
    for _, g in ipairs(Viski.guis) do pcall(function() g:Destroy() end) end
    if genv.__ViskiLoader == Viski then genv.__ViskiLoader = nil end
end

----------------------------------------------------------------
-- THEME
----------------------------------------------------------------------
local C = {
    bg        = Color3.fromRGB(28, 45, 40),
    side      = Color3.fromRGB(58, 91, 76),
    card      = Color3.fromRGB(70, 108, 88),
    cardHover = Color3.fromRGB(88, 132, 106),
    line      = Color3.fromRGB(116, 166, 139),
    text = Color3.fromRGB(255, 255, 255),
    dim = Color3.fromRGB(235, 244, 238),
    red       = Color3.fromRGB(205, 42, 58),
    redHi     = Color3.fromRGB(232, 66, 82),
    green     = Color3.fromRGB(38, 160, 98),
    greenDk   = Color3.fromRGB(18, 92, 62),
    gold      = Color3.fromRGB(255, 205, 92),
    snow      = Color3.fromRGB(246, 250, 252),
    off       = Color3.fromRGB(64, 86, 80),
    blue      = Color3.fromRGB(70, 150, 255),
}
local LIGHTS = { C.red, C.gold, C.green, C.blue }

----------------------------------------------------------------------
-- SETTINGS (saved to disk when the executor supports it)
----------------------------------------------------------------------
local SAVE_DIR, SAVE_FILE = "ViskiLoader", "ViskiLoader/settings.json"
local S = {
    width = 590, height = 392, textScale = 1,
    toggleKey = "RightShift", snow = true, showToggleBtn = true,
    profileSize = 40, profileNames = true, hideDead = false, flingHideDead = false,
    flingPower = 14000, flingTime = 2.5,
    loop = false, walk = false, speed = 1, favorites = {},
    gunBtnSize = 62,
    inventoryEnabled = false, inventoryMaxItems = 9999,
    speedGlitch = false, speedGlitchPower = 150, wallHop = false,
    skins = { enabled = false, keep = true, kind = "Knife" },
    flingWL = {}, loopFling = false, lockConfig = false, tourDone = false, configs = {}, autoConfig = "",
    bindColor = "", theme = "Default", bgPreset = "No Background", bgCustom = "", profileStyle = {}, skinExtraUrl = "",
}
do
    local ok, raw = pcall(function()
        if type(isfile) == "function" and isfile(SAVE_FILE) then return readfile(SAVE_FILE) end
    end)
    if ok and type(raw) == "string" then
        local ok2, data = pcall(function() return HttpService:JSONDecode(raw) end)
        if ok2 and type(data) == "table" then
            for k, v in pairs(data) do
                if S[k] ~= nil and type(S[k]) == type(v) then S[k] = v end
            end
        end
    end
    -- Sanitize persisted values: old/corrupt settings must not break UI construction.
    local vp = (Cam() and Cam().ViewportSize) or Vector2.new(1280, 720)
    S.width = math.clamp(tonumber(S.width) or 590, 420, math.max(420, vp.X - 16))
    S.height = math.clamp(tonumber(S.height) or 392, 300, math.max(300, vp.Y - 24))
    S.textScale = math.clamp(tonumber(S.textScale) or 1, 0.7, 1.5)
    S.profileSize = math.clamp(math.floor(tonumber(S.profileSize) or 40), 24, 90)
    S.flingPower = math.clamp(tonumber(S.flingPower) or 14000, 4000, 30000)
    S.flingTime = math.clamp(tonumber(S.flingTime) or 2.5, 1, 6)
    S.gunBtnSize = math.clamp(math.floor(tonumber(S.gunBtnSize) or 62), 40, 120)
    S.speed = math.clamp(tonumber(S.speed) or 1, 0.25, 3)
    S.favorites = type(S.favorites) == "table" and S.favorites or {}
    S.flingWL = type(S.flingWL) == "table" and S.flingWL or {}
    S.loopFling = S.loopFling == true
    S.lockConfig = S.lockConfig == true
    S.toggleKey = type(S.toggleKey) == "string" and S.toggleKey or "RightShift"
end
local saveQueued = false
local function Save()
    if saveQueued or type(writefile) ~= "function" then return end
    if S.lockConfig then return end
    saveQueued = true
    task.delay(0.6, function()
        saveQueued = false
        pcall(function()
            if type(isfolder) == "function" and not isfolder(SAVE_DIR) and type(makefolder) == "function" then makefolder(SAVE_DIR) end
            writefile(SAVE_FILE, HttpService:JSONEncode(S))
        end)
    end)
end

function Viski.HexToColor3(text)
    if type(text) ~= "string" then return nil end
    local h = string.match(text, "^%s*#?(%x%x%x%x%x%x)%s*$")
    if not h then return nil end
    return Color3.fromRGB(tonumber(string.sub(h, 1, 2), 16), tonumber(string.sub(h, 3, 4), 16), tonumber(string.sub(h, 5, 6), 16))
end
function Viski.ColorToHex(c)
    return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
Viski.BindColor = Viski.HexToColor3(S.bindColor)
Viski.ThemeMap = {}
function Viski.Rm(c) -- maps a color captured by an old theme to the active theme (hover handlers keep colors)
    local m = Viski.ThemeMap
    if next(m) == nil then return c end
    return m[math.floor(c.R * 255 + 0.5) * 65536 + math.floor(c.G * 255 + 0.5) * 256 + math.floor(c.B * 255 + 0.5)] or c
end

----------------------------------------------------------------------
-- UI HELPERS
----------------------------------------------------------------------
local function New(class, props, kids)
    local o = Instance.new(class)
    local parent
    for k, v in pairs(props or {}) do
        if k == "Parent" then parent = v else o[k] = v end
    end
    for _, k in ipairs(kids or {}) do k.Parent = o end
    if parent then o.Parent = parent end
    return o
end
local function Corner(o, r) return New("UICorner", { CornerRadius = UDim.new(0, r), Parent = o }) end
local function Stroke(o, col, th, tr)
    return New("UIStroke", { Color = col, Thickness = th or 1, Transparency = tr or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = o })
end
local function tw(o, props, t, style, dir)
    local tween = TweenService:Create(o, TweenInfo.new(t or 0.2, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
    tween:Play()
    return tween
end
local BACK = Enum.EasingStyle.Back

local function protect(gui)
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
    local ok = pcall(function()
        if type(gethui) == "function" then gui.Parent = gethui() else gui.Parent = CoreGui end
    end)
    if not ok or not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end
    table.insert(Viski.guis, gui)
end

-- text-size / row-size registries (for the + / - text size setting)
local textReg, rowReg = {}, {}
local function scaled(v) return math.max(8, math.floor(v * S.textScale + 0.5)) end
local function Txt(parent, props, base)
    base = base or 14
    local d = { BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextColor3 = C.text, TextStrokeColor3 = Color3.fromRGB(8, 18, 14), TextStrokeTransparency = 0.72, TextSize = base,
        TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0, Parent = parent }
    for k, v in pairs(props or {}) do d[k] = v end
    d.TextColor3 = Color3.fromRGB(255, 255, 255)
    d.TextTransparency = 0
    d.TextStrokeColor3 = Color3.fromRGB(12, 24, 18)
    d.TextStrokeTransparency = 0.48
    local o = New("TextLabel", d)
    textReg[o] = base; o.TextSize = scaled(base)
    return o
end
local function Box(parent, props, base)
    base = base or 14
    local d = { BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextColor3 = C.text, TextSize = base,
        TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0, ClearTextOnFocus = false,
        PlaceholderColor3 = C.dim, Parent = parent }
    for k, v in pairs(props or {}) do d[k] = v end
    d.TextColor3 = Color3.fromRGB(255, 255, 255)
    d.TextTransparency = 0
    d.PlaceholderColor3 = Color3.fromRGB(220, 232, 224)
    local o = New("TextBox", d)
    textReg[o] = base; o.TextSize = scaled(base)
    return o
end
local function applyTextScale()
    for o, b in pairs(textReg) do
        if o.Parent then o.TextSize = scaled(b) else textReg[o] = nil end
    end
    for f, h in pairs(rowReg) do
        if f.Parent then
            local s = f.Size
            tw(f, { Size = UDim2.new(s.X.Scale, s.X.Offset, 0, math.floor(h * S.textScale + 0.5)) }, 0.18)
        else rowReg[f] = nil end
    end
end
local function hover(f, base, over)
    base = base or f.BackgroundColor3
    over = over or C.cardHover
    f.MouseEnter:Connect(function() tw(f, { BackgroundColor3 = Viski.Rm(over) }, 0.15) end)
    f.MouseLeave:Connect(function() tw(f, { BackgroundColor3 = Viski.Rm(base) }, 0.2) end)
end
local function pressFx(btn, target)
    local sc = New("UIScale", { Parent = target or btn })
    btn.MouseButton1Down:Connect(function() tw(sc, { Scale = 0.96 }, 0.08) end)
    local function up() tw(sc, { Scale = 1 }, 0.25, BACK) end
    btn.MouseButton1Up:Connect(up)
    btn.MouseLeave:Connect(up)
end

-- generic dragging: works with mouse and touch. clickCb fires only if not moved.
local function Drag(handle, target, clickCb, onMoved)
    local dragging, moved, startIn, startPos = false, false, nil, nil
    bind(handle.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, moved, startIn, startPos = true, false, i.Position, target.Position
            local ch
            ch = i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then
                    ch:Disconnect()
                    dragging = false
                    if not moved and clickCb then clickCb() end
                    if moved and onMoved then onMoved() end
                end
            end)
        end
    end)
    bind(UIS.InputChanged, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startIn
            if d.Magnitude > 6 then moved = true end
            if moved then
                target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end
    end)
end

----------------------------------------------------------------------
-- ROOT GUI
----------------------------------------------------------------------
local Gui = New("ScreenGui", { Name = "ViskiLoader", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 50 })
protect(Gui)

Viski.Load = { Step = function() end, Finish = function() end }

-- toasts ---------------------------------------------------------------
local ToastHolder = New("Frame", { Parent = Gui, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 14),
    Size = UDim2.fromOffset(250, 400), BackgroundTransparency = 1, ZIndex = 200 })
New("UIListLayout", { Parent = ToastHolder, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
    HorizontalAlignment = Enum.HorizontalAlignment.Right })
local function Notify(text, dur, col)
    if Viski.muteNotifs then return end
    dur = dur or 3
    local wrap = New("Frame", { Parent = ToastHolder, Size = UDim2.fromOffset(240, 40), BackgroundTransparency = 1 })
    local t = New("Frame", { Parent = wrap, Position = UDim2.fromOffset(270, 0), Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = C.card, BorderSizePixel = 0 })
    Corner(t, 9); Stroke(t, col or C.gold, 1.2, 0.2)
    local bar = New("Frame", { Parent = t, Size = UDim2.new(0, 4, 1, -12), Position = UDim2.fromOffset(6, 6),
        BackgroundColor3 = col or C.gold, BorderSizePixel = 0 })
    Corner(bar, 2)
    Txt(t, { Text = tostring(text), Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -24, 1, 0), TextWrapped = true,
        TextTruncate = Enum.TextTruncate.AtEnd }, 13)
    tw(t, { Position = UDim2.fromOffset(0, 0) }, 0.4, BACK)
    task.delay(dur, function()
        if not t.Parent then return end
        tw(t, { Position = UDim2.fromOffset(270, 0) }, 0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        task.wait(0.32)
        wrap:Destroy()
    end)
end

----------------------------------------------------------------------
-- MAIN WINDOW
----------------------------------------------------------------------
local Main = New("CanvasGroup", { Name = "Main", Parent = Gui, AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(S.width, S.height),
    BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, GroupTransparency = 0, Visible = false, ZIndex = 10 })
Corner(Main, 14)
Stroke(Main, C.gold, 1.6, 0.35)
local MainScale = New("UIScale", { Parent = Main, Scale = 0.8 })
New("UIGradient", { Parent = Main, Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(249, 255, 255), Color3.fromRGB(156, 255, 219)) })

-- Lucide icon pack (https://lucide.dev), loaded through deividcomsono/lucide-roblox-direct.
-- API used (read from that module's source): Lucide.GetAsset(name) -> { Url, ImageRectSize, ImageRectOffset }.
-- The module is fetched in the background. Icons created before it is ready are queued and filled in afterwards.
-- If it cannot be loaded (no loadstring/HttpGet/getcustomasset, offline) the old emoji glyph is shown instead.
do
    local LUCIDE_URL = "https://raw.githubusercontent.com/deividcomsono/lucide-roblox-direct/refs/heads/main/source.lua"
    local alias = { home = "house", ["globe-2"] = "earth" }
    local emojiFallback = {
        ["snowflake"] = "❄️", ["tree-pine"] = "🎄", ["minus"] = "➖", ["x"] = "✖️",
        ["locate-fixed"] = "📍", ["footprints"] = "👣", ["eye"] = "👁️", ["circle"] = "⚪",
        ["eye-off"] = "🙈", ["crosshair"] = "🎯", ["skull"] = "💀", ["star"] = "⭐",
        ["house"] = "🏠", ["user"] = "👤", ["users"] = "👥", ["map"] = "🗺️", ["coins"] = "💰",
        ["globe"] = "🌍", ["backpack"] = "🎒", ["sword"] = "⚔️", ["person-standing"] = "🧍",
        ["drama"] = "🎭", ["ghost"] = "👻", ["settings"] = "⚙️", ["palette"] = "🎨",
        ["search"] = "🔍", ["gift"] = "🎁", ["bell"] = "🔔", ["play"] = "▶", ["check"] = "✓",
    }
    local pending, state, warned = {}, "loading", {} -- state: loading | ready | failed

    local function normName(n)
        local key = string.match(tostring(n or ""), "[%w%-]+") or "circle"
        return alias[key] or key
    end
    local function fill(img, name)
        local L = Viski.Lucide
        local ok, asset = pcall(function() return L.GetAsset(name) end)
        if not (ok and asset and asset.Url) then
            if not warned[name] then warned[name] = true; warn("[Viski] unknown Lucide icon name: " .. tostring(name)) end
            ok, asset = pcall(function() return L.GetAsset("circle") end)
            if not (ok and asset and asset.Url) then return false end
        end
        img.Image = asset.Url
        img.ImageRectSize = asset.ImageRectSize
        img.ImageRectOffset = asset.ImageRectOffset
        return true
    end
    local function fallbackGlyph(img, name)
        local sym = emojiFallback[name]
        if not sym or not img.Parent then return end
        img.Visible = false
        New("TextLabel", { Name = "IconFallback", Parent = img.Parent, AnchorPoint = img.AnchorPoint, Position = img.Position,
            Size = img.Size, BackgroundTransparency = 1, Text = sym, TextSize = math.max(10, img.Size.Y.Offset),
            TextColor3 = img.ImageColor3, ZIndex = img.ZIndex })
    end

    -- Put a Lucide icon on an existing ImageLabel/ImageButton.
    function Viski.SetLucide(img, name)
        name = normName(name)
        img:SetAttribute("LucideName", name)
        if state == "ready" then fill(img, name)
        elseif state == "failed" then fallbackGlyph(img, name)
        else pending[#pending + 1] = img end
        return img
    end
    -- Create a Lucide icon (ImageLabel) centered inside `parent`. `props` overrides anything (Position, Size, ZIndex...).
    function Viski.IconImage(parent, name, size, color, props)
        size = size or 20
        local z = 1
        pcall(function() z = parent.ZIndex end)
        local img = New("ImageLabel", { Name = "LucideIcon", Parent = parent, AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1,
            ImageColor3 = color or C.snow, ScaleType = Enum.ScaleType.Fit, ZIndex = z + 1 })
        for k, v in pairs(props or {}) do img[k] = v end
        return Viski.SetLucide(img, name)
    end
    -- Backwards compatible helper used all over the script: returns the ImageLabel it created.
    Viski.Icon = function(obj, names, size, color)
        if not obj or not obj.Parent then return nil end
        if obj:IsA("TextLabel") or obj:IsA("TextButton") then obj.Text = "" end
        return Viski.IconImage(obj, names, size, color)
    end
    Viski.LucideState = function() return state end

    task.spawn(function()
        local ok, lib = pcall(function() return loadstring(game:HttpGet(LUCIDE_URL))() end)
        if not Viski.alive then return end
        if ok and type(lib) == "table" and type(lib.GetAsset) == "function" then
            Viski.Lucide = lib
            state = "ready"
            for _, img in ipairs(pending) do
                if img.Parent then fill(img, img:GetAttribute("LucideName")) end
            end
        else
            state = "failed"
            warn("[Viski] Lucide icons could not be loaded, using emoji fallback: " .. tostring(lib))
            for _, img in ipairs(pending) do
                if img.Parent then fallbackGlyph(img, img:GetAttribute("LucideName")) end
            end
        end
        table.clear(pending)
    end)
end

-- falling snow (behind everything)
local Snow = New("Frame", { Parent = Main, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1, ClipsDescendants = true })
local flakes = {}
for i = 1, 30 do
    local sz = math.random(2, 5)
    local f = New("Frame", { Parent = Snow, Size = UDim2.fromOffset(sz, sz), BackgroundColor3 = C.snow, BorderSizePixel = 0,
        BackgroundTransparency = 0.2 + math.random() * 0.5 })
    Corner(f, sz)
    if i % 3 == 0 then
        local flake = Viski.Icon(f, "snowflake", math.random(9, 15))
        if flake then f.BackgroundTransparency = 1; flake.ImageTransparency = 0.35 end
    end
    flakes[i] = { f = f, x = math.random(), y = math.random(), v = 0.05 + math.random() * 0.09, ph = math.random() * 6.28 }
end
for _, sym in ipairs({ "gift", "star", "bell", "candy", "tree-pine", "snowflake" }) do
    local lbl = Viski.IconImage(Snow, sym, 14, C.snow, { AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(), ImageTransparency = 0.25 })
    flakes[#flakes + 1] = { f = lbl, x = math.random(), y = math.random(), v = 0.04 + math.random() * 0.05, ph = math.random() * 6.28 }
end

do
    for i = 0, 11 do
        local d = math.random(34, 62)
        local drift = New("Frame", { Parent = Snow, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(i / 11, 0, 1, d * 0.34),
            Size = UDim2.fromOffset(d + 22, d), BackgroundColor3 = C.snow, BackgroundTransparency = 0.25, BorderSizePixel = 0 })
        Corner(drift, d)
    end
    local tree = Viski.Icon(Snow, "tree-pine", 130, C.green)
    if tree then tree.Position = UDim2.new(1, -68, 1, -78); tree.ImageTransparency = 0.55 end
    local edge = Main:FindFirstChildOfClass("UIStroke")
    if edge then
        edge.Color, edge.Transparency, edge.Thickness = Color3.new(1, 1, 1), 0, 2.4
        local keys = {}
        for i = 0, 8 do keys[#keys + 1] = ColorSequenceKeypoint.new(i / 8, ({ C.red, C.snow, C.green, C.gold })[i % 4 + 1]) end
        local grad = New("UIGradient", { Parent = edge, Color = ColorSequence.new(keys) })
        local gradAcc = 0
        bind(RunService.Heartbeat, function(dt)
            gradAcc = gradAcc + dt
            if gradAcc < 0.07 or not Main.Visible or Viski.lowFx then return end
            grad.Rotation = (grad.Rotation + gradAcc * 40) % 360
            gradAcc = 0
        end)
    end
end

do
    -- Santa's sleigh flying over the window now and then
    local sleigh = New("Frame", { Parent = Snow, BackgroundTransparency = 1,
        Size = UDim2.fromOffset(120, 30), Position = UDim2.new(-0.3, 0, 0, 56), ZIndex = 2 })
    New("UIListLayout", { Parent = sleigh, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
        VerticalAlignment = Enum.VerticalAlignment.Center })
    for _, nm in ipairs({ "sparkles", "gift", "snowflake" }) do
        Viski.IconImage(sleigh, nm, 24, C.gold, { AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(), ZIndex = 3 })
    end
    task.spawn(function()
        task.wait(5)
        while Viski.alive do
            if not Viski.lowFx and Main.Visible then
                sleigh.Position = UDim2.new(-0.3, 0, 0, 52 + math.random(0, 30))
                tw(sleigh, { Position = UDim2.new(1.15, 0, 0, 44 + math.random(0, 30)) }, 9, Enum.EasingStyle.Linear)
            end
            task.wait(24 + math.random(0, 20))
        end
    end)
    -- presents + snowman in the bottom-left corner
    local corner = New("Frame", { Parent = Snow, BackgroundTransparency = 1, Size = UDim2.fromOffset(90, 26),
        Position = UDim2.new(0, 6, 1, -30), ZIndex = 2 })
    New("UIListLayout", { Parent = corner, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
        VerticalAlignment = Enum.VerticalAlignment.Center })
    for _, nm in ipairs({ "snowflake", "gift", "gift" }) do
        Viski.IconImage(corner, nm, 22, C.snow, { AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(), ZIndex = 3 })
    end
    Viski.IconImage(Snow, "bell", 18, C.gold, { Position = UDim2.new(0.5, 0, 1, -14), ZIndex = 3 })
end

-- top bar
local TopBar = New("Frame", { Parent = Main, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 6 })
local TopGrad = New("UIGradient", { Parent = TopBar, Rotation = 0,
    Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(176, 28, 44)), ColorSequenceKeypoint.new(0.55, Color3.fromRGB(120, 36, 52)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(18, 96, 64)) }) })
Viski.Title = Txt(TopBar, { Text = "Viski Loader", Position = UDim2.fromOffset(14, 3), Size = UDim2.new(0.6, 0, 0, 24),
    Font = Enum.Font.GothamBlack, TextColor3 = C.snow, ZIndex = 7 }, 18)
do
    local tree = Viski.Icon(TopBar, "tree-pine", 24, C.gold)
    if tree then
        Viski.Title.Text = "Viski Loader"; Viski.Title.Position = UDim2.fromOffset(44, 3)
        tree.Position = UDim2.fromOffset(24, 21)
    end
    local cane = New("Frame", { Parent = TopBar, Position = UDim2.new(0, 0, 1, -3), Size = UDim2.new(1, 0, 0, 3),
        BackgroundColor3 = C.snow, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 7 })
    for i = 0, 70 do
        New("Frame", { Parent = cane, Position = UDim2.fromOffset(i * 14, -4), Size = UDim2.fromOffset(7, 12), Rotation = 35,
            BackgroundColor3 = C.red, BorderSizePixel = 0, ZIndex = 7 })
    end
end
Txt(TopBar, { Text = (function() local d = os.date("*t"); if (d.month == 12 and d.day >= 29) or (d.month == 1 and d.day <= 3) then return "Happy New Year  •  Murder Mystery 2" end return "Merry Christmas  •  Murder Mystery 2" end)(), Position = UDim2.fromOffset(Viski.Title.Position.X.Offset + 1, 24), Size = UDim2.new(0.6, 0, 0, 16),
    TextColor3 = C.gold, ZIndex = 7 }, 11)

local function topButton(text, xOff, col)
    local b = New("TextButton", { Parent = TopBar, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xOff, 0.5, 0),
        Size = UDim2.fromOffset(30, 26), BackgroundColor3 = col, Text = text, Font = Enum.Font.GothamBlack, TextSize = 18,
        TextColor3 = C.snow, AutoButtonColor = false, ZIndex = 8 })
    Corner(b, 8); pressFx(b)
    b.MouseEnter:Connect(function() tw(b, { BackgroundTransparency = 0.25 }, 0.12) end)
    b.MouseLeave:Connect(function() tw(b, { BackgroundTransparency = 0 }, 0.18) end)
    return b
end
local MinBtn = topButton("–", -46, Color3.fromRGB(30, 60, 52))
local CloseBtn = topButton("×", -10, C.redHi)
Viski.Icon(MinBtn, "minus", 17); Viski.Icon(CloseBtn, "x", 17)

-- twinkling string lights
local lightsBar = New("Frame", { Parent = Main, Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 8), BackgroundTransparency = 1, ZIndex = 6 })
local bulbs = {}
for i = 1, 24 do
    local b = New("Frame", { Parent = lightsBar, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new((i - 0.5) / 24, 0, 0, 0),
        Size = UDim2.fromOffset(6, 7), BackgroundColor3 = LIGHTS[(i - 1) % #LIGHTS + 1], BorderSizePixel = 0, ZIndex = 6 })
    Corner(b, 4)
    bulbs[i] = b
end
New("Frame", { Parent = Main, Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.gold,
    BackgroundTransparency = 0.5, BorderSizePixel = 0, ZIndex = 6 })

-- sidebar
local SideBG = New("Frame", { Parent = Main, Position = UDim2.fromOffset(6, 58), Size = UDim2.new(0, 128, 1, -64),
    BackgroundColor3 = C.side, BorderSizePixel = 0, ZIndex = 3 })
Corner(SideBG, 10); Stroke(SideBG, C.line, 1, 0.5)
local Side = New("ScrollingFrame", { Parent = Main, Position = UDim2.fromOffset(6, 58), Size = UDim2.new(0, 128, 1, -64),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(), ZIndex = 5 })
New("UIListLayout", { Parent = Side, Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder })
New("UIPadding", { Parent = Side, PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) })
local Pill = New("Frame", { Parent = SideBG, Size = UDim2.fromOffset(116, 32), BackgroundColor3 = C.red, BackgroundTransparency = 0.2,
    BorderSizePixel = 0, ZIndex = 4, Visible = false })
Corner(Pill, 8)
New("UIGradient", { Parent = Pill, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(210, 120, 130)) })

Viski.Deco, Viski.Orn = {}, {}
do
    local function deco(obj, level) Viski.Deco[#Viski.Deco + 1] = { obj = obj, level = level }; return obj end
    function Viski.SetDeco(mode)
        for _, d in ipairs(Viski.Deco) do
            d.obj.Visible = (mode == "Full") or (mode == "Light" and d.level == 1)
        end
    end
    New("UIGradient", { Parent = SideBG, Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 185, 190)) })
    -- Santa hat next to the title
    deco(Viski.IconImage(TopBar, "party-popper", 18, C.gold, { Position = UDim2.fromOffset(163, 12), ZIndex = 8 }), 1)
    -- hanging baubles in the empty middle of the title bar
    if S.width >= 480 then
        local cols = { C.red, C.gold, C.green, C.blue, C.red, C.gold }
        for i = 1, 6 do
            local len = 10 + (i % 3) * 4
            local holder = deco(New("Frame", { Parent = TopBar, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.42 + i * 0.05, 0, 0, -2),
                Size = UDim2.fromOffset(14, 34), BackgroundTransparency = 1, ZIndex = 6 }), 2)
            New("Frame", { Parent = holder, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(1, len),
                BackgroundColor3 = C.snow, BackgroundTransparency = 0.4, BorderSizePixel = 0, ZIndex = 6 })
            local ball = New("Frame", { Parent = holder, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, len), Size = UDim2.fromOffset(12, 12),
                BackgroundColor3 = cols[i], BorderSizePixel = 0, ZIndex = 6 })
            Corner(ball, 6)
            New("UIGradient", { Parent = ball, Rotation = 45, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150)) })
            Viski.Orn[#Viski.Orn + 1] = { f = holder, ph = i * 0.9 }
        end
    end
    -- snow caps on the sidebar
    for i = 0, 7 do
        local cap = New("Frame", { Parent = SideBG, Position = UDim2.fromOffset(i * 16 + 2, -3), Size = UDim2.fromOffset(math.random(14, 24), 8),
            BackgroundColor3 = C.snow, BorderSizePixel = 0, ZIndex = 6 })
        Corner(cap, 4)
        deco(cap, 2)
    end
end

local PageArea = New("Frame", { Parent = Main, Position = UDim2.fromOffset(142, 58), Size = UDim2.new(1, -148, 1, -64),
    BackgroundTransparency = 1, ZIndex = 4 })

----------------------------------------------------------------------
-- PAGE / COMPONENT LIBRARY
----------------------------------------------------------------------
local Page = {}
Page.__index = Page
function Page:NextOrder() self.n = (self.n or 0) + 1; return self.n end
local Tabs, CurrentTab = {}, nil

local pillTween
local function movePill(tab, instant)
    if not tab or not tab.NavButton then return end

    -- Pill and tab buttons now share Side's coordinate space. This remains
    -- correct after closing/reopening, resizing and scrolling the menu.
    local button = tab.NavButton
    local scale = math.max(0.01, MainScale.Scale)
    local relative = button.AbsolutePosition - SideBG.AbsolutePosition
    local targetPosition = UDim2.fromOffset(relative.X / scale, relative.Y / scale)
    local targetSize = UDim2.fromOffset(button.AbsoluteSize.X / scale, button.AbsoluteSize.Y / scale)

    if pillTween then
        pcall(function() pillTween:Cancel() end)
        pillTween = nil
    end

    Pill.Visible = true
    if instant then
        Pill.Position = targetPosition
        Pill.Size = targetSize
    else
        pillTween = TweenService:Create(Pill, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Position = targetPosition,
            Size = targetSize
        })
        pillTween:Play()
    end
end
bind(Side:GetPropertyChangedSignal("CanvasPosition"), function() if CurrentTab then movePill(CurrentTab, true) end end)
bind(MainScale:GetPropertyChangedSignal("Scale"), function() if CurrentTab then movePill(CurrentTab, true) end end)

local function SelectTab(tab)
    if CurrentTab == tab then return end
    local old = CurrentTab
    CurrentTab = tab
    for _, t in ipairs(Tabs) do
        tw(t.ButtonLabel, { TextColor3 = (t == tab) and C.snow or C.dim }, 0.2)
        if t.IconImg then tw(t.IconImg, { ImageColor3 = (t == tab) and C.snow or C.dim }, 0.2) end
    end
    movePill(tab, old == nil)
    if old then
        tw(old.Holder, { GroupTransparency = 1 }, 0.15)
        task.delay(0.16, function() if CurrentTab ~= old then old.Holder.Visible = false end end)
    end
    tab.Holder.Visible = true
    tab.Holder.GroupTransparency = 1
    tab.Holder.Position = UDim2.fromOffset(0, 16)
    tw(tab.Holder, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }, 0.35, Enum.EasingStyle.Quint)
    if tab.OnOpen then task.spawn(tab.OnOpen) end
end

local function NewTab(name, icon)
    if Viski.Load then Viski.Load.Step(math.min(0.95, 0.06 + #Tabs * 0.06)) end
    local tab = setmetatable({ Name = name, Index = #Tabs + 1, n = 0 }, Page)
    local btn = New("TextButton", { Parent = Side, Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = "",
        AutoButtonColor = false, Active = true, Selectable = true, LayoutOrder = #Tabs + 1, ZIndex = 8 })
    tab.NavButton = btn
    tab.IconImg = Viski.IconImage(btn, icon, 16, C.dim, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), ZIndex = 9 })
    tab.ButtonLabel = Txt(btn, { Text = name, Size = UDim2.new(1, -38, 1, 0), Position = UDim2.fromOffset(32, 0),
        TextColor3 = C.dim, ZIndex = 9, TextTruncate = Enum.TextTruncate.AtEnd, Active = false, Selectable = false }, 14)
    btn.MouseEnter:Connect(function() if CurrentTab ~= tab then tw(tab.ButtonLabel, { TextColor3 = C.text }, 0.12); tw(tab.IconImg, { ImageColor3 = C.text }, 0.12) end end)
    btn.MouseLeave:Connect(function() if CurrentTab ~= tab then tw(tab.ButtonLabel, { TextColor3 = C.dim }, 0.18); tw(tab.IconImg, { ImageColor3 = C.dim }, 0.18) end end)
    btn.Activated:Connect(function() SelectTab(tab) end)
    pressFx(btn)

    tab.Holder = New("CanvasGroup", { Parent = PageArea, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        GroupTransparency = 0, Visible = false, ZIndex = 4 })
    tab.Scroll = New("ScrollingFrame", { Parent = tab.Holder, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.gold, AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(), ZIndex = 4 })
    New("UIListLayout", { Parent = tab.Scroll, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder })
    New("UIPadding", { Parent = tab.Scroll, PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) })
    table.insert(Tabs, tab)
    return tab
end

function Page:Row(h)
    local f = New("Frame", { Parent = self.Scroll, LayoutOrder = self:NextOrder(), Size = UDim2.new(1, -4, 0, h),
        BackgroundColor3 = C.card, BorderSizePixel = 0, ZIndex = 5 })
    f.Size = UDim2.new(1, -4, 0, math.floor(h * S.textScale + 0.5))
    Corner(f, 9); Stroke(f, C.line, 1, 0.55)
    rowReg[f] = h
    hover(f)
    return f
end

function Page:Section(text)
    local h = New("Frame", { Parent = self.Scroll, LayoutOrder = self:NextOrder(), Size = UDim2.new(1, -4, 0, 24), BackgroundTransparency = 1, ZIndex = 5 })
    self.secCount = (self.secCount or 0) + 1
    h:SetAttribute("SectionTitle", text)
    Viski.IconImage(h, ({ "gift", "snowflake", "tree-pine", "bell", "star", "cookie" })[(self.secCount - 1) % 6 + 1], 14, C.gold,
        { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0), ZIndex = 6 })
    Txt(h, { Text = string.upper(text), Position = UDim2.fromOffset(22, 0), Size = UDim2.new(1, -22, 1, 0), TextColor3 = C.gold, Font = Enum.Font.GothamBold, ZIndex = 5 }, 12)
    return h
end

function Page:Label(text)
    local f = New("Frame", { Parent = self.Scroll, LayoutOrder = self:NextOrder(), Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = C.card, BorderSizePixel = 0, ZIndex = 5 })
    Corner(f, 9); Stroke(f, C.line, 1, 0.55)
    New("UIPadding", { Parent = f, PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) })
    local l = Txt(f, { Text = text, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true,
        TextColor3 = C.dim, ZIndex = 6, RichText = true }, 13)
    return { Set = function(_, t) l.Text = t end, Frame = f }
end

----------------------------------------------------------------------
-- IMAGE GALLERY (thumbnail cards instead of a drop-down; used by Profile + Settings backgrounds)
----------------------------------------------------------------------
Viski.ImgCache = Viski.ImgCache or { queue = {}, running = false, mem = {} }
-- src: rbxassetid:// / rbxthumb:// are used directly; https URLs ("url||fallbackurl") are downloaded once and cached on disk.
function Viski.FetchImage(src, key, onDone, onFail)
    if type(src) ~= "string" or src == "" then return end
    if not string.match(src, "^https?://") then pcall(onDone, src) return end
    local cache = Viski.ImgCache
    if cache.mem[key] then pcall(onDone, cache.mem[key]) return end
    table.insert(cache.queue, { src = src, key = key, ok = onDone, fail = onFail })
    if cache.running then return end
    cache.running = true
    task.spawn(function()
        while #cache.queue > 0 and Viski.alive do
            local job = table.remove(cache.queue, 1)
            local okJob, asset = pcall(function()
                if type(writefile) ~= "function" or type(getcustomasset) ~= "function" then error("executor has no writefile/getcustomasset") end
                if type(isfolder) == "function" and type(makefolder) == "function" then
                    if not isfolder(SAVE_DIR) then makefolder(SAVE_DIR) end
                    if not isfolder(SAVE_DIR .. "/bgcache") then makefolder(SAVE_DIR .. "/bgcache") end
                end
                local safe = (string.gsub(job.key, "[^%w_%-]", "_"))
                local path = SAVE_DIR .. "/bgcache/" .. safe .. ".png"
                if not (type(isfile) == "function" and isfile(path)) then
                    local data
                    for url in string.gmatch(job.src, "[^|]+") do
                        local okGet, got = pcall(function() return game:HttpGet(url) end)
                        if okGet and type(got) == "string" and #got > 0 then data = got break end
                    end
                    if not data then error("download failed") end
                    writefile(path, data)
                end
                return getcustomasset(path)
            end)
            if okJob and asset then
                cache.mem[job.key] = asset
                if job.ok then pcall(job.ok, asset) end
            elseif job.fail then
                pcall(job.fail, tostring(asset))
            end
        end
        cache.running = false
    end)
end

-- items = { { name = "...", src = "<value handed to onPick>", thumb = "<image shown>", accent = "#RRGGBB" (optional) } }
-- current = name of the selected card (or nil). onPick(item) runs when a card is tapped.
function Page:ImageGrid(items, current, onPick)
    local host = New("Frame", { Parent = self.Scroll, LayoutOrder = self:NextOrder(), Size = UDim2.new(1, -4, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 5 })
    local grid = New("UIGridLayout", { Parent = host, CellPadding = UDim2.fromOffset(8, 8), CellSize = UDim2.fromOffset(120, 96),
        SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
    local cards, selected, lastW = {}, current, 0
    local obj = { Frame = host }
    local function paint()
        for name, ref in pairs(cards) do
            local on = (name == selected)
            tw(ref.stroke, { Color = on and C.gold or C.line, Thickness = on and 2.6 or 1.2, Transparency = on and 0 or 0.4 }, 0.2)
            ref.tick.Visible = on
        end
    end
    local function layoutCells()
        local avail = host.AbsoluteSize.X
        if avail < 60 then avail = math.max(220, S.width - 170) end
        if avail == lastW then return end
        lastW = avail
        local cols = math.max(2, math.floor((avail + 8) / 128))
        local cw = math.floor((avail - (cols - 1) * 8) / cols)
        grid.CellSize = UDim2.fromOffset(cw, math.floor(cw * 0.6) + 26)
    end
    host:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutCells)
    layoutCells()
    for i, it in ipairs(items) do
        local card = New("TextButton", { Parent = host, LayoutOrder = i, BackgroundColor3 = C.card, Text = "", AutoButtonColor = false, ZIndex = 6 })
        Corner(card, 10)
        local stroke = Stroke(card, C.line, 1.2, 0.4)
        local thumb = New("ImageLabel", { Parent = card, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -30),
            BackgroundColor3 = C.bg, Image = "", ScaleType = Enum.ScaleType.Crop, ZIndex = 7 })
        Corner(thumb, 8)
        local hint = Txt(thumb, { Text = (it.thumb and it.thumb ~= "") and "loading..." or "no image", Size = UDim2.fromScale(1, 1),
            TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.dim, ZIndex = 8 }, 11)
        Txt(card, { Text = it.name, Position = UDim2.new(0, 6, 1, -24), Size = UDim2.new(1, -12, 0, 20), ZIndex = 8,
            TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Center }, 12)
        local tick = New("Frame", { Parent = card, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(20, 20),
            BackgroundColor3 = C.gold, Visible = false, ZIndex = 10 })
        Corner(tick, 10)
        Txt(tick, { Text = "\u{2713}", Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 11 }, 12)
        cards[it.name] = { stroke = stroke, tick = tick }
        pressFx(card)
        if it.thumb and it.thumb ~= "" then
            Viski.FetchImage(it.thumb, "g_" .. it.name, function(asset)
                if thumb.Parent then thumb.Image = asset; hint.Visible = false end
            end, function()
                if hint.Parent then hint.Text = "preview n/a" end
            end)
        end
        card.Activated:Connect(function()
            selected = it.name
            paint()
            local okPick, err = pcall(onPick, it)
            if not okPick then warn("[Viski] gallery pick failed: " .. tostring(err)) end
        end)
    end
    paint()
    function obj:Select(name) selected = name; paint() end
    return obj
end

function Page:Toggle(name, default, cb)
    local row = self:Row(36)
    Txt(row, { Text = name, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -72, 1, 0), ZIndex = 6, TextTruncate = Enum.TextTruncate.AtEnd }, 14)
    local track = New("Frame", { Parent = row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(42, 22), BackgroundColor3 = C.off, BorderSizePixel = 0, ZIndex = 6 })
    Corner(track, 11)
    local knob = New("Frame", { Parent = track, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0),
        Size = UDim2.fromOffset(16, 16), BackgroundColor3 = C.snow, BorderSizePixel = 0, ZIndex = 7 })
    Corner(knob, 8)
    local btn = New("TextButton", { Parent = row, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8 })
    local state = false
    local obj = {}
    local function set(v, silent)
        state = v and true or false
        tw(track, { BackgroundColor3 = state and C.green or C.off }, 0.2)
        tw(knob, { Position = state and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, 0.3, BACK)
        tw(knob, { BackgroundColor3 = state and C.gold or C.snow }, 0.2)
        if not silent and cb then task.spawn(cb, state) end
    end
    set(default, true)
    btn.MouseButton1Click:Connect(function() set(not state) end)
    obj.Set = function(_, v, silent) set(v, silent) end
    obj.Get = function() return state end
    Viski.Ctl = Viski.Ctl or {}
    Viski.Ctl[self.Name .. "/" .. name] = { kind = "toggle", obj = obj, cb = cb }
    return obj
end

function Page:Button(name, cb, accent)
    -- "@lucide-name Label" puts a Lucide icon on the left of the label
    local iconName, restName = string.match(tostring(name), "^@([%w%-]+)%s+(.+)$")
    if iconName then name = restName end
    local b = New("TextButton", { Parent = self.Scroll, LayoutOrder = self:NextOrder(), Size = UDim2.new(1, -4, 0, math.floor(34 * S.textScale + 0.5)),
        BackgroundColor3 = accent or C.red, Text = "", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 5 })
    rowReg[b] = 34
    Corner(b, 9)
    New("UIGradient", { Parent = b, Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(205, 205, 205)) })
    local l = Txt(b, { Text = name, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center,
        Font = Enum.Font.GothamBold, TextColor3 = C.snow, ZIndex = 6 }, 14)
    if iconName then
        Viski.IconImage(b, iconName, 16, C.snow, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), ZIndex = 7 })
    end
    local base = accent or C.red
    b.MouseEnter:Connect(function() tw(b, { BackgroundColor3 = Viski.Rm(base):Lerp(C.snow, 0.18) }, 0.12) end)
    b.MouseLeave:Connect(function() tw(b, { BackgroundColor3 = Viski.Rm(base) }, 0.2) end)
    pressFx(b)
    b.MouseButton1Click:Connect(function() if cb then task.spawn(cb) end end)
    return { SetText = function(_, t) l.Text = t end }
end

function Page:Slider(name, min, max, default, step, cb, fmt)
    step = step or 1
    local row = self:Row(50)
    Txt(row, { Text = name, Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -90, 0, 18), ZIndex = 6 }, 14)
    local val = Txt(row, { Position = UDim2.new(1, -76, 0, 5), Size = UDim2.fromOffset(64, 18), TextXAlignment = Enum.TextXAlignment.Right,
        TextColor3 = C.gold, Font = Enum.Font.GothamBold, ZIndex = 6 }, 13)
    local track = New("Frame", { Parent = row, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -11),
        Size = UDim2.new(1, -24, 0, 6), BackgroundColor3 = C.off, BorderSizePixel = 0, ZIndex = 6 })
    Corner(track, 3)
    local fill = New("Frame", { Parent = track, Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 7 })
    Corner(fill, 3)
    New("UIGradient", { Parent = fill, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.red), ColorSequenceKeypoint.new(0.5, C.gold), ColorSequenceKeypoint.new(1, C.green) }) })
    local knob = New("Frame", { Parent = track, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(14, 14), BackgroundColor3 = C.snow, BorderSizePixel = 0, ZIndex = 8 })
    Corner(knob, 7); Stroke(knob, C.gold, 1.5)
    local value, dragging = default, false
    local function render(v, animate)
        local a = (v - min) / (max - min)
        val.Text = fmt and fmt(v) or tostring(v)
        if animate then
            tw(fill, { Size = UDim2.fromScale(a, 1) }, 0.1); tw(knob, { Position = UDim2.fromScale(a, 0.5) }, 0.1)
        else fill.Size = UDim2.fromScale(a, 1); knob.Position = UDim2.fromScale(a, 0.5) end
    end
    local function setFromX(x)
        local a = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
        local v = math.floor((min + (max - min) * a) / step + 0.5) * step
        v = math.clamp(tonumber(string.format("%.4f", v)), min, max)
        if v ~= value then value = v; render(v, true); if cb then task.spawn(cb, v) end end
    end
    render(default)
    local hit = New("TextButton", { Parent = row, Position = UDim2.new(0, 0, 1, -26), Size = UDim2.new(1, 0, 0, 26),
        BackgroundTransparency = 1, Text = "", ZIndex = 9 })
    hit.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true; self.Scroll.ScrollingEnabled = false
            tw(knob, { Size = UDim2.fromOffset(18, 18) }, 0.12, BACK)
            setFromX(i.Position.X)
        end
    end)
    bind(UIS.InputChanged, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then setFromX(i.Position.X) end
    end)
    bind(UIS.InputEnded, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
            dragging = false; self.Scroll.ScrollingEnabled = true
            tw(knob, { Size = UDim2.fromOffset(14, 14) }, 0.15)
        end
    end)
    local obj = { Set = function(_, v) value = v; render(v) end, Get = function() return value end }
    Viski.Ctl = Viski.Ctl or {}
    Viski.Ctl[self.Name .. "/" .. name] = { kind = "slider", obj = obj, cb = cb }
    return obj
end

function Page:Stepper(name, min, max, step, default, fmt, cb)
    local row = self:Row(38)
    Txt(row, { Text = name, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -170, 1, 0), ZIndex = 6, TextTruncate = Enum.TextTruncate.AtEnd }, 14)
    local value = default
    local function mk(text, x)
        local b = New("TextButton", { Parent = row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0),
            Size = UDim2.fromOffset(32, 26), BackgroundColor3 = C.red, Text = text, Font = Enum.Font.GothamBlack, TextSize = 18,
            TextColor3 = C.snow, AutoButtonColor = false, ZIndex = 7 })
        Corner(b, 8); pressFx(b)
        b.MouseEnter:Connect(function() tw(b, { BackgroundColor3 = C.redHi }, 0.1) end)
        b.MouseLeave:Connect(function() tw(b, { BackgroundColor3 = C.red }, 0.15) end)
        return b
    end
    local plus, minus = mk("+", -10), mk("−", -110)
    local lbl = Txt(row, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -46, 0.5, 0), Size = UDim2.fromOffset(60, 26),
        TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.gold, Font = Enum.Font.GothamBold, ZIndex = 7 }, 13)
    local function render() lbl.Text = fmt and fmt(value) or tostring(value) end
    render()
    local function change(d)
        local v = math.clamp(tonumber(string.format("%.4f", value + d * step)), min, max)
        if v ~= value then
            value = v; render()
            tw(lbl, { TextColor3 = C.snow }, 0.05); task.delay(0.08, function() tw(lbl, { TextColor3 = C.gold }, 0.25) end)
            if cb then task.spawn(cb, v) end
        end
    end
    plus.MouseButton1Click:Connect(function() change(1) end)
    minus.MouseButton1Click:Connect(function() change(-1) end)
    return { Set = function(_, v) value = v; render() end }
end

function Page:Selector(name, options, default, cb)
    local row = self:Row(36)
    Txt(row, { Text = name, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -150, 1, 0), ZIndex = 6, TextTruncate = Enum.TextTruncate.AtEnd }, 14)
    local idx = 1
    for i, o in ipairs(options) do if o == default then idx = i end end
    local b = New("TextButton", { Parent = row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(128, 26), BackgroundColor3 = C.greenDk, Text = "", AutoButtonColor = false, ZIndex = 7 })
    Corner(b, 8); pressFx(b)
    local l = Txt(b, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBold,
        TextColor3 = C.snow, ZIndex = 8 }, 13)
    local function render() l.Text = "‹  " .. options[idx] .. "  ›" end
    render()
    b.MouseButton1Click:Connect(function()
        idx = idx % #options + 1
        render()
        tw(b, { BackgroundColor3 = C.green }, 0.08); task.delay(0.1, function() tw(b, { BackgroundColor3 = C.greenDk }, 0.25) end)
        if cb then task.spawn(cb, options[idx]) end
    end)
    local obj = { Get = function() return options[idx] end }
    obj.Set = function(_, v)
        for i, o in ipairs(options) do
            if o == v then idx = i; render() end
        end
    end
    Viski.Ctl = Viski.Ctl or {}
    Viski.Ctl[self.Name .. "/" .. name] = { kind = "selector", obj = obj, cb = cb }
    return obj
end

-- text input row (used by Background ID / URL)
function Page:Input(name, placeholder, default, cb)
    local row = self:Row(38)
    Txt(row, { Text = name, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -196, 1, 0), ZIndex = 6, TextTruncate = Enum.TextTruncate.AtEnd }, 14)
    local box = New("TextBox", { Parent = row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(176, 26), BackgroundColor3 = C.greenDk, BorderSizePixel = 0, ClearTextOnFocus = false,
        Text = default or "", PlaceholderText = placeholder or "", PlaceholderColor3 = C.dim, TextColor3 = C.snow,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 7 })
    Corner(box, 8)
    box.FocusLost:Connect(function(enter) if cb then task.spawn(cb, box.Text, enter) end end)
    return { Get = function() return box.Text end, Set = function(_, v) box.Text = tostring(v or "") end, Box = box }
end

-- color row: swatch + hex box (type #RRGGBB, press Enter / tap away)
function Page:ColorInput(name, default, cb)
    local row = self:Row(38)
    Txt(row, { Text = name, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -150, 1, 0), ZIndex = 6, TextTruncate = Enum.TextTruncate.AtEnd }, 14)
    local current = default or Color3.new(1, 1, 1)
    local swatch = New("Frame", { Parent = row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(26, 26), BackgroundColor3 = current, BorderSizePixel = 0, ZIndex = 7 })
    Corner(swatch, 8); Stroke(swatch, C.snow, 1.5, 0.3)
    local box = New("TextBox", { Parent = row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -44, 0.5, 0),
        Size = UDim2.fromOffset(88, 26), BackgroundColor3 = C.greenDk, BorderSizePixel = 0, ClearTextOnFocus = false,
        Text = Viski.ColorToHex(current), PlaceholderText = "#RRGGBB", PlaceholderColor3 = C.dim, TextColor3 = C.snow,
        Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 7 })
    Corner(box, 8)
    local function set(col, silent)
        current = col; swatch.BackgroundColor3 = col; box.Text = Viski.ColorToHex(col)
        if not silent and cb then task.spawn(cb, col) end
    end
    box.FocusLost:Connect(function()
        local col = Viski.HexToColor3(box.Text)
        if col then set(col) else box.Text = Viski.ColorToHex(current); Notify("Use a hex color like #C382FF", 2.5, C.redHi) end
    end)
    return { Get = function() return current end, Set = function(_, col, silent) set(col, silent) end }
end

-- keybind row: click, then press a key (Esc cancels). Only stores the key name; the feature listens for it.
function Page:Keybind(name, default, cb)
    local row = self:Row(36)
    Txt(row, { Text = name, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -150, 1, 0), ZIndex = 6, TextTruncate = Enum.TextTruncate.AtEnd }, 14)
    local key, listening = default or "", false
    local b = New("TextButton", { Parent = row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(128, 26), BackgroundColor3 = C.greenDk, Text = "", AutoButtonColor = false, ZIndex = 7 })
    Corner(b, 8); pressFx(b)
    local l = Txt(b, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBold,
        TextColor3 = C.snow, ZIndex = 8 }, 13)
    local function render() l.Text = listening and "press a key…" or ((key ~= "" and key) or "None") end
    render()
    b.MouseButton1Click:Connect(function() listening = true; render() end)
    bind(UIS.InputBegan, function(i)
        if not listening or i.UserInputType ~= Enum.UserInputType.Keyboard then return end
        listening = false
        if i.KeyCode ~= Enum.KeyCode.Escape then
            key = i.KeyCode.Name
            if cb then task.spawn(cb, key) end
        end
        render()
    end)
    return { Get = function() return key end, Set = function(_, v) key = v or ""; render() end }
end

-- tiny inline checkbox used by the Emotes tab
local function MiniCheck(parent, text, default, cb, order)
    local f = New("TextButton", { Parent = parent, Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = C.card, Text = "", AutoButtonColor = false, LayoutOrder = order or 0, ZIndex = 6 })
    Corner(f, 7); Stroke(f, C.line, 1, 0.5)
    New("UIPadding", { Parent = f, PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 9) })
    New("UIListLayout", { Parent = f, FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
    local box = New("Frame", { Parent = f, Size = UDim2.fromOffset(16, 16), BackgroundColor3 = C.off, BorderSizePixel = 0, LayoutOrder = 1, ZIndex = 7 })
    Corner(box, 4)
    local tick = Viski.IconImage(box, "check", 12, C.snow, { ImageTransparency = 1, ZIndex = 8 })
    Txt(f, { Text = text, Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, ZIndex = 7 }, 12)
    local state = false
    local function set(v, silent)
        state = v and true or false
        tw(box, { BackgroundColor3 = state and C.green or C.off, Size = UDim2.fromOffset(16, 16) }, 0.18)
        tw(tick, { ImageTransparency = state and 0 or 1 }, 0.18)
        if not silent and cb then task.spawn(cb, state) end
    end
    set(default, true)
    f.MouseButton1Click:Connect(function()
        set(not state)
        box.Size = UDim2.fromOffset(11, 11); tw(box, { Size = UDim2.fromOffset(16, 16) }, 0.3, BACK)
    end)
    f.MouseEnter:Connect(function() tw(f, { BackgroundColor3 = C.cardHover }, 0.12) end)
    f.MouseLeave:Connect(function() tw(f, { BackgroundColor3 = C.card }, 0.18) end)
    return { Set = set, Get = function() return state end }
end

----------------------------------------------------------------------
-- MENU OPEN / CLOSE + FLOATING TOGGLE BUTTON
----------------------------------------------------------------------
local Menu = { open = false }
local ToggleBtn = New("TextButton", { Parent = Gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 46, 0.5, 0),
    Size = UDim2.fromOffset(52, 52), BackgroundColor3 = C.red, Text = "", AutoButtonColor = false, ZIndex = 120, Visible = false })
Corner(ToggleBtn, 26); Stroke(ToggleBtn, C.gold, 2, 0.1)
New("UIGradient", { Parent = ToggleBtn, Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 190, 190)) })
local ToggleIcon = Txt(ToggleBtn, { Text = "", Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 121 }, 26)
textReg[ToggleIcon] = nil; ToggleIcon.TextSize = 26
Viski.Icon(ToggleIcon, "tree-pine", 30, C.gold)
local ToggleScale = New("UIScale", { Parent = ToggleBtn, Scale = 0 })

function Menu.Show()
    if Menu.open then return end
    Menu.open = true
    Main.Visible = true
    Main.GroupTransparency = 0; MainScale.Scale = 0.8
    tw(Main, { GroupTransparency = 0 }, 0.3)
    tw(MainScale, { Scale = 1 }, 0.45, BACK)
    tw(ToggleScale, { Scale = 0 }, 0.15)
    task.delay(0.16, function() if Menu.open then ToggleBtn.Visible = false end end)
    if CurrentTab then movePill(CurrentTab, true) end
end
function Menu.Hide()
    if not Menu.open then return end
    Menu.open = false
    tw(Main, { GroupTransparency = 1 }, 0.2)
    tw(MainScale, { Scale = 0.85 }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
    task.delay(0.23, function() if not Menu.open then Main.Visible = false end end)
    ToggleBtn.Visible = S.showToggleBtn
    if S.showToggleBtn then
        tw(ToggleScale, { Scale = 1 }, 0.5, BACK)
    end
end
function Menu.Toggle() if Menu.open then Menu.Hide() else Menu.Show() end end

MinBtn.MouseButton1Click:Connect(Menu.Hide)
CloseBtn.MouseButton1Click:Connect(function() Notify("Viski Loader unloaded. Happy holidays!", 2); task.wait(0.4); Viski.Unload() end)
Drag(TopBar, Main)
Drag(ToggleBtn, ToggleBtn, Menu.Toggle)
bind(UIS.InputBegan, function(i, gp)
    if gp or i.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local kc = Enum.KeyCode[S.toggleKey]
    if kc and i.KeyCode == kc then Menu.Toggle() end
end)

-- animations: gradient shimmer, twinkling bulbs, floating button, snow
do
    local t0, animAcc = os.clock(), 0
    bind(RunService.Heartbeat, function(dt)
        animAcc = animAcc + dt
        if animAcc < 0.033 then return end
        dt, animAcc = animAcc, 0
        local t = os.clock() - t0
        if Menu.open and Viski.lowFx then
            Snow.Visible = false
        elseif Menu.open then
            TopGrad.Offset = Vector2.new(math.sin(t * 0.6) * 0.18, 0)
            for i, b in ipairs(bulbs) do
                local p = (math.sin(t * 2.6 + i * 0.9) + 1) / 2
                b.BackgroundTransparency = 0.55 - p * 0.55
            end
            for _, o in ipairs(Viski.Orn or {}) do o.f.Rotation = math.sin(t * 1.5 + o.ph) * 9 end
            if S.snow then
                Snow.Visible = true
                for _, f in ipairs(flakes) do
                    f.y += f.v * dt
                    f.x += math.sin(t + f.ph) * 0.02 * dt
                    if f.y > 1.02 then f.y = -0.03; f.x = math.random() end
                    f.f.Position = UDim2.fromScale(f.x, f.y)
                end
            else Snow.Visible = false end
        elseif ToggleBtn.Visible then
            ToggleIcon.Rotation = math.sin(t * 2) * 9
            ToggleIcon.Position = UDim2.fromOffset(0, math.sin(t * 3) * 2)
        end
    end)
end

----------------------------------------------------------------------
-- ROLES (Murder Mystery 2)
----------------------------------------------------------------------
local Roles = { cache = {}, lookup = nil, dataAt = 0, busy = false }
Roles.rank = { murderer = 1, sheriff = 2, hero = 2, innocent = 3, dead = 4, lobby = 5 }
Roles.color = {
    murderer = Color3.fromRGB(240, 64, 76),
    sheriff  = Color3.fromRGB(64, 148, 255),
    hero     = Color3.fromRGB(64, 148, 255),
    innocent = Color3.fromRGB(70, 210, 120),
    dead     = Color3.fromRGB(135, 140, 150),
    lobby    = Color3.fromRGB(135, 140, 150),
}
Roles.label = { murderer = "Murderer", sheriff = "Sheriff", hero = "Hero", innocent = "Innocent", dead = "Dead", lobby = "Lobby" }
function Roles.Get(p) return Roles.cache[p.UserId] or "innocent" end

do
    local remote
    local function normalize(info)
        if type(info) == "table" then
            if info.Dead == true or info.Killed == true or info.IsDead == true or info.Alive == false then return "dead" end
            info = info.Role or info.role or info.CurrentRole or info.Team or info.Class
        end
        local v = string.lower(tostring(info or "innocent")):gsub("[%s_%-]", "")
        if v:find("murder", 1, true) or v:find("killer", 1, true) then return "murderer" end
        if v:find("sheriff", 1, true) then return "sheriff" end
        if v:find("hero", 1, true) then return "hero" end
        if v:find("dead", 1, true) or v:find("killed", 1, true) then return "dead" end
        return "innocent"
    end
    local function hasTool(p, name)
        local c = p.Character
        local t = c and c:FindFirstChild(name)
        if t and t:IsA("Tool") then return true end
        local bp = p:FindFirstChildOfClass("Backpack")
        t = bp and bp:FindFirstChild(name)
        return t ~= nil and t:IsA("Tool")
    end
    local function buildLookup(data)
        local lk = {}
        local rec = (type(data.Players) == "table" and data.Players) or data
        for k, v in pairs(rec) do
            lk[string.lower(tostring(k))] = v
            if type(v) == "table" then
                local aliases = { v.Name, v.PlayerName, v.Username, v.UserId }
                for _, id in pairs(aliases) do
                    if id ~= nil then lk[string.lower(tostring(id))] = v end
                end
            end
        end
        return lk
    end
    function Roles.Scan(useRemote)
        if useRemote and not Roles.busy then
            if not (remote and remote.Parent) and os.clock() - (Roles.lastFind or -1e9) >= 5 then
                -- recursive search of ReplicatedStorage: at most every 5 s (it ran on every scan while the remote was missing)
                Roles.lastFind = os.clock()
                local r = ReplicatedStorage:FindFirstChild("GetPlayerData", true)
                remote = (r and r:IsA("RemoteFunction")) and r or nil
            end
            if remote then
                Roles.busy = true
                task.spawn(function()
                    local ok, res = pcall(function() return remote:InvokeServer() end)
                    Roles.busy = false
                    if ok and type(res) == "table" then Roles.lookup = buildLookup(res); Roles.dataAt = os.clock() end
                end)
            end
        end
        local lk = (Roles.lookup and os.clock() - Roles.dataAt < (Roles.ttl or 8)) and Roles.lookup or nil
        for _, p in ipairs(Players:GetPlayers()) do
            local info = lk and (lk[string.lower(p.Name)] or lk[tostring(p.UserId)])
            local char = p.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local alive = hum ~= nil and hum.Health > 0
            local role
            if info ~= nil then role = normalize(info) elseif lk then role = "lobby" else role = "innocent" end
            if role ~= "lobby" and role ~= "dead" then
                if not alive then role = "dead"
                elseif hasTool(p, "Knife") then role = "murderer"
                elseif role ~= "murderer" and hasTool(p, "Gun") then role = (role == "hero") and "hero" or "sheriff" end
            end
            Roles.cache[p.UserId] = role
        end
    end
    function Roles.Sorted(hideDead, includeSelf)
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if includeSelf or p ~= LP then
                local r = Roles.Get(p)
                if not (hideDead and r == "dead") then table.insert(list, p) end
            end
        end
        table.sort(list, function(a, b)
            local ra, rb = Roles.rank[Roles.Get(a)] or 9, Roles.rank[Roles.Get(b)] or 9
            if ra ~= rb then return ra < rb end
            return string.lower(a.DisplayName) < string.lower(b.DisplayName)
        end)
        return list
    end
    function Roles.Find(role)
        for _, p in ipairs(Players:GetPlayers()) do
            if Roles.Get(p) == role then return p end
        end
    end
    task.spawn(function()
        local n = 0
        while Viski.alive do
            pcall(Roles.Scan, Roles.fast or n % 3 == 0)
            n += 1
            task.wait(Roles.fast and 0.2 or 0.5)
        end
    end)
end
local function myRole() return Roles.Get(LP) end

----------------------------------------------------------------------
-- ACTIONS: spectate • expose role • fling
----------------------------------------------------------------------
local Act = { spectating = nil, following = nil, flinging = false, flingTarget = nil, onFling = nil }

function Act.StopSpectate()
    Act.spectating = nil
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if hum and Cam() then Cam().CameraSubject = hum end
end
function Act.Spectate(p)
    if not p or p == LP then return end
    if Act.spectating == p then Act.StopSpectate(); Notify("Stopped spectating", 2); return end
    local cam = Cam()
    local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
    if not cam or not hum then Notify(p.DisplayName .. " has no character right now", 2.5, C.redHi); return end
    Act.spectating = p
    cam.CameraSubject = hum
    Notify("Spectating " .. p.DisplayName, 2.5)
end
function Act.Follow(p, dist)
    if not p or p == LP then return end
    local d = dist or 4
    if Act.following == p and (Act.followDist or 4) == d then Act.following = nil; Notify("Follow stopped", 2); return end
    if not (p.Character and p.Character:FindFirstChild("HumanoidRootPart")) then
        Notify("Player character is unavailable", 2.5, C.redHi); return
    end
    Act.following = p
    Act.followDist = d
    Notify((dist and "Sticking behind " or "Following ") .. p.DisplayName, 2)
end
bind(RunService.Heartbeat, function()
    local p = Act.spectating
    if p then
        if not p.Parent then Act.StopSpectate()
        else
            local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
            if hum and Cam().CameraSubject ~= hum then Cam().CameraSubject = hum end
        end
    end
    local target = Act.following
    if target then
        local targetRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
        local myRoot = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
        if not target.Parent or not targetRoot or not myRoot then
            Act.following = nil
        else
            myRoot.CFrame = targetRoot.CFrame * CFrame.new(0, 0, Act.followDist or 4)
        end
    end
end)

function Act.Chat(msg)
    pcall(function()
        if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
            local ch = TextChatService.TextChannels:FindFirstChild("RBXGeneral")
            if ch then ch:SendAsync(msg) return end
        end
        local ev = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
        local say = ev and ev:FindFirstChild("SayMessageRequest")
        if say then say:FireServer(msg, "All") end
    end)
end
function Act.Expose(p)
    if not p then return end
    local r = Roles.label[Roles.Get(p)] or "Innocent"
    Act.Chat(p.DisplayName .. " is the " .. r)
    Notify("Exposed " .. p.DisplayName .. " as " .. r, 2.5)
end

function Act.StopFling() Act.flinging = false; Act.flingAllStop = true end

----------------------------------------------------------------------
-- SKIDFLING — port of Zyn-ic/MM2-AutoFarm Fling/source.lua
-- https://github.com/Zyn-ic/MM2-AutoFarm/blob/main/Fling/source.lua
----------------------------------------------------------------------
local Skid = {
    baseVel = 9e7,     -- source velocity
    baseRef = 14000,   -- default S.flingPower; slider maps 1:1 at default
    rot     = 9e8,     -- source angular velocity
    bodyVel = 9e8,     -- BodyVelocity anchor in the source
    success = 500,     -- "target is airborne" threshold
}

local function skid_char()
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    return char, hum, hum and hum.RootPart
end

local function skid_setPivot(char, target)
    pcall(function()
        if char.PivotTo then char:PivotTo(target)
        else char:SetPrimaryPartCFrame(target) end
    end)
end

-- one kick: teleport own character onto basePart at offset/angle, then slam velocity
local function skid_kick(char, root, basePart, offset, ang, vel, rot)
    if not (root and root.Parent and basePart and basePart.Parent) then return end
    local target = CFrame.new(basePart.Position) * offset * ang
    root.CFrame = target
    skid_setPivot(char, target)
    root.AssemblyLinearVelocity  = Vector3.new(vel, vel * 10, vel)
    root.AssemblyAngularVelocity = Vector3.new(rot, rot, rot)
end

-- the source's loop: several offsets at rotating angles until the target is airborne
local function skid_slam(char, root, basePart, tChar, tHum, tPlayer, vel, rot, stopFn)
    local timeout = os.clock() + math.clamp(tonumber(S.flingTime) or 2.5, 0.5, 6)
    local angle = 0
    repeat
        if not (root and root.Parent and basePart and basePart.Parent) then break end
        if stopFn and stopFn() then break end
        if basePart.AssemblyLinearVelocity.Magnitude < 50 then
            angle += 100
            local a  = CFrame.Angles(math.rad(angle), 0, 0)
            local mv = tHum.MoveDirection * (basePart.AssemblyLinearVelocity.Magnitude / 1.25)
            skid_kick(char, root, basePart, CFrame.new(0, 1.5, 0) + mv, a, vel, rot) task.wait()
            skid_kick(char, root, basePart, CFrame.new(0, -1.5, 0) + mv, a, vel, rot) task.wait()
            skid_kick(char, root, basePart, CFrame.new(2.25, 1.5, -2.25) + mv, a, vel, rot) task.wait()
            skid_kick(char, root, basePart, CFrame.new(-2.25, -1.5, 2.25) + mv, a, vel, rot) task.wait()
            skid_kick(char, root, basePart, CFrame.new(0, 1.5, 0) + tHum.MoveDirection, a, vel, rot) task.wait()
            skid_kick(char, root, basePart, CFrame.new(0, -1.5, 0) + tHum.MoveDirection, a, vel, rot) task.wait()
        else
            -- target already moving: alternate offsets using its own speed
            local ws  = tHum.WalkSpeed
            local tRoot = tHum.RootPart
            local tv  = tRoot and tRoot.AssemblyLinearVelocity.Magnitude or 0
            local a90 = CFrame.Angles(math.rad(90), 0, 0)
            local a0  = CFrame.Angles(0, 0, 0)
            skid_kick(char, root, basePart, CFrame.new(0, 1.5, ws), a90, vel, rot) task.wait()
            skid_kick(char, root, basePart, CFrame.new(0, -1.5, -ws), a0, vel, rot) task.wait()
            skid_kick(char, root, basePart, CFrame.new(0, 1.5, ws), a90, vel, rot) task.wait()
            skid_kick(char, root, basePart, CFrame.new(0, 1.5, tv / 1.25), a90, vel, rot) task.wait()
            skid_kick(char, root, basePart, CFrame.new(0, -1.5, -tv / 1.25), a0, vel, rot) task.wait()
            skid_kick(char, root, basePart, CFrame.new(0, 1.5, tv / 1.25), a90, vel, rot) task.wait()
            skid_kick(char, root, basePart, CFrame.new(0, -1.5, 0), a90, vel, rot) task.wait()
            skid_kick(char, root, basePart, CFrame.new(0, -1.5, 0), a0, vel, rot) task.wait()
            skid_kick(char, root, basePart, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(-90), 0, 0), vel, rot) task.wait()
            skid_kick(char, root, basePart, CFrame.new(0, -1.5, 0), a0, vel, rot) task.wait()
        end
    until basePart.AssemblyLinearVelocity.Magnitude > Skid.success
        or basePart.Parent ~= tChar
        or tPlayer.Parent ~= Players
        or tChar ~= tPlayer.Character
        or tHum.Sit
        or tHum.Health <= 0
        or os.clock() > timeout
end

function Act.Fling(p)
    if not p or p == LP or not p.Parent then return end
    if Viski.IsSafe and Viski.IsSafe(p) then Notify("Safe player - skipped", 2, C.gold) return end
    if Act.flinging then Notify("Already flinging someone", 2); return end
    local char, hum, root = skid_char()
    local tChar = p.Character
    local tHum  = tChar and tChar:FindFirstChildOfClass("Humanoid")
    local tRoot = tHum and tHum.RootPart
    local tHead = tChar and tChar:FindFirstChild("Head")
    if not (char and hum and root and hum.Health > 0) then Notify("Your character is not ready", 2, C.redHi); return end
    if not (tChar and tHum and tRoot) then Notify(p.DisplayName .. " is not in the map", 2, C.redHi); return end
    if tHum.Sit then Notify(p.DisplayName .. " is sitting", 2, C.redHi); return end

    -- slider mapping: default S.flingPower (14000) == the source's 9e7
    local mult = math.clamp((tonumber(S.flingPower) or Skid.baseRef) / Skid.baseRef, 0.25, 2)
    local vel, rot = Skid.baseVel * mult, Skid.rot * mult

    Act.flinging, Act.flingTarget = true, p
    if Act.onFling then Act.onFling(p) end

    local oldPos = root.CFrame
    local oldFall, hasFall = nil, false
    pcall(function()
        oldFall = workspace.FallenPartsDestroyHeight
        hasFall = true
        workspace.FallenPartsDestroyHeight = -1e9
    end)

    task.spawn(function()
        local bv, anchored = nil, false
        pcall(function()
            bv = Instance.new("BodyVelocity")
            bv.Name = "ViskiSkidVel"
            bv.Parent = root
            bv.Velocity = Vector3.new(Skid.bodyVel, Skid.bodyVel, Skid.bodyVel)
            bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
            pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false) end)
            anchored = true

            if Cam() then
                if tHead then Cam().CameraSubject = tHead
                elseif tRoot then Cam().CameraSubject = tRoot end
            end

            -- pick the part to overlap: Head if the target is tall (R15), else RootPart
            local basePart
            if tRoot and tHead and (tRoot.Position - tHead.Position).Magnitude > 5 then basePart = tHead
            elseif tRoot then basePart = tRoot
            elseif tHead then basePart = tHead
            else
                local acc = tChar:FindFirstChildOfClass("Accessory")
                local handle = acc and acc:FindFirstChild("Handle")
                basePart = handle
            end

            if basePart then
                skid_slam(char, root, basePart, tChar, tHum, p, vel, rot,
                    function() return not Act.flinging or not Viski.alive end)
            end
        end)

        if anchored then
            pcall(function() if bv then bv:Destroy() end end)
            pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Seated, true) end)
            pcall(function() if Cam() then Cam().CameraSubject = hum end end)
        end

        -- back to the spot we started from
        pcall(function()
            local _, hum2, root2 = skid_char()
            if not (root2 and root2.Parent and hum2) then return end
            local c = root2.Parent
            local t0 = os.clock()
            repeat
                root2.CFrame = oldPos * CFrame.new(0, 0.5, 0)
                skid_setPivot(c, oldPos * CFrame.new(0, 0.5, 0))
                pcall(function() hum2:ChangeState(Enum.HumanoidStateType.GettingUp) end)
                for _, x in ipairs(c:GetChildren()) do
                    if x:IsA("BasePart") then
                        x.AssemblyLinearVelocity  = Vector3.zero
                        x.AssemblyAngularVelocity = Vector3.zero
                    end
                end
                task.wait()
            until (root2.Position - oldPos.Position).Magnitude < 25
                or os.clock() - t0 > 3
                or not Viski.alive
        end)

        if hasFall then pcall(function() workspace.FallenPartsDestroyHeight = oldFall end) end
        Act.flinging, Act.flingTarget = false, nil
        if Act.onFling then Act.onFling(nil) end
    end)
end

----------------------------------------------------------------------
-- PROFILES above heads (+ click popup)
----------------------------------------------------------------------
local Prof = { enabled = false, items = {} }
Prof.DEFAULT = {
    shape = "Circle", ringMode = "Role", accent = "#FFCD5C", nameMode = "Role", nameColor = "#FFFFFF",
    popTop = "#1C3A30", popBottom = "#0B1814", popTransparency = 0, popStrokeMode = "Role", popImage = "", popTint = "",
    ringScale = 1, popRadius = 14, cane = true, popW = 238, popH = 124, -- popW 238 = base width of the 5-button popup
    tagOn = true, tagWalls = true, tagSelf = false, tagText = "Viski User", tagDist = 50, tagHeight = 3.2, tagColor = "#FFCD5C",
    presenceUrl = "", announce = false,
}
if type(S.profileStyle) ~= "table" then S.profileStyle = {} end
for k, v in pairs(Prof.DEFAULT) do
    if type(S.profileStyle[k]) ~= type(v) then S.profileStyle[k] = v end
end
Prof.style = S.profileStyle
function Prof.Col(hex, fallback) return Viski.HexToColor3(hex) or fallback end
function Prof.RingColor(role)
    if Prof.style.ringMode == "Custom" then return Prof.Col(Prof.style.accent, C.gold) end
    return Roles.color[role] or C.green
end
function Prof.NameColor(role)
    if Prof.style.nameMode == "Custom" then return Prof.Col(Prof.style.nameColor, C.snow) end
    return Roles.color[role] or C.snow
end
do
    local PGui = New("ScreenGui", { Name = "ViskiProfiles", ResetOnSpawn = false, IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 20 })
    protect(PGui)

    -- popup -------------------------------------------------------------
    -- 5 buttons in one row (teleport, spectate, fling, expose, kill); the width is derived from the button count
    local BTN, GAP, PAD = 38, 6, 12
    local POP_W = PAD * 2 + BTN * 5 + GAP * 4
    local BASE_W = POP_W -- smallest allowed popup width
    local POP_H = 76 + BTN + 10
    local Pop = New("Frame", { Parent = PGui, Size = UDim2.fromOffset(POP_W, POP_H), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 30 })
    local PopCorner = Corner(Pop, 14)
    local PopGrad = New("UIGradient", { Parent = Pop, Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(28, 58, 48), Color3.fromRGB(11, 24, 20)) })
    local PopStroke = Stroke(Pop, C.gold, 2, 0.1)
    local PopScale = New("UIScale", { Parent = Pop, Scale = 0.6 })
    local popBg = New("ImageLabel", { Parent = Pop, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop,
        ImageTransparency = 0.25, ZIndex = 30, Visible = false })
    local popBgCorner = New("UICorner", { Parent = popBg, CornerRadius = UDim.new(0, 14) })
    local popCane = New("Frame", { Parent = Pop, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -28, 0, 3), BackgroundColor3 = C.snow,
        BorderSizePixel = 0, ZIndex = 32, ClipsDescendants = true })
    for i = 0, 12 do
        New("Frame", { Parent = popCane, Position = UDim2.fromOffset(i * 12, -4), Size = UDim2.fromOffset(6, 12), Rotation = 35,
            BackgroundColor3 = C.red, BorderSizePixel = 0, ZIndex = 33 })
    end
    local popAv = New("ImageLabel", { Parent = Pop, Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(48, 48),
        BackgroundColor3 = C.card, ZIndex = 31 })
    New("UICorner", { Parent = popAv, CornerRadius = UDim.new(1, 0) })
    local popAvStroke = Stroke(popAv, C.green, 2.5)
    local popName = New("TextLabel", { Parent = Pop, Position = UDim2.fromOffset(70, 10), Size = UDim2.fromOffset(POP_W - 82, 20),
        BackgroundTransparency = 1, Text = "", TextColor3 = C.snow, Font = Enum.Font.GothamBlack, TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 31 })
    local popUser = New("TextLabel", { Parent = Pop, Position = UDim2.fromOffset(70, 29), Size = UDim2.fromOffset(POP_W - 82, 14),
        BackgroundTransparency = 1, Text = "", TextColor3 = C.dim, Font = Enum.Font.GothamMedium, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 31 })
    local popRole = New("TextLabel", { Parent = Pop, Position = UDim2.fromOffset(70, 45), Size = UDim2.fromOffset(POP_W - 82, 16),
        BackgroundColor3 = C.green, Text = "", TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.6,
        Font = Enum.Font.GothamBold, TextSize = 10, ZIndex = 31 })
    Corner(popRole, 8)
    New("Frame", { Parent = Pop, Position = UDim2.fromOffset(12, 68), Size = UDim2.new(1, -24, 0, 1), BackgroundColor3 = C.line,
        BackgroundTransparency = 0.4, BorderSizePixel = 0, ZIndex = 31 })

    local popTarget
    local function closePop()
        if not Pop.Visible then return end
        Pop.Visible = false
        popTarget = nil
    end
    local popBtns = {}
    local function popBtn(symbol, x, y, cb, glyph)
        local b = New("TextButton", { Parent = Pop, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(BTN, BTN),
            BackgroundColor3 = C.card, Text = "", AutoButtonColor = false, ZIndex = 31 })
        Corner(b, 10); Stroke(b, C.line, 1, 0.4); pressFx(b)
        if glyph then -- plain emoji glyph (no Lucide knife icon is confirmed, so the knife is an emoji)
            b.Text, b.TextSize, b.Font = glyph, 20, Enum.Font.GothamBold
        else
            Viski.IconImage(b, symbol, 22, C.snow, { ZIndex = 32 })
        end
        b.Activated:Connect(function() local p = popTarget; if p then cb(p) end end)
        popBtns[#popBtns + 1] = { b = b, x = x }
        return b
    end
    -- Emoji only: Teleport, Spectate (eye), Fling (explosion), Expose role in chat.
    local function bx(i) return PAD + (i - 1) * (BTN + GAP) end
    popBtn("map-pin", bx(1), 76, function(p) if Act.Teleport then Act.Teleport(p) end; closePop() end)
    popBtn("eye", bx(2), 76, function(p) Act.Spectate(p); closePop() end)
    popBtn("bomb", bx(3), 76, function(p)
        if Act.Fling then
            Act.Fling(p)
            closePop()
        else
            Notify("Fling is not ready", 2, C.redHi)
        end
    end)
    popBtn("message-square", bx(4), 76, function(p) Act.Expose(p); closePop() end)
    popBtn(nil, bx(5), 76, function(p) -- remote kill = the Murderer tab's "Kill Players" action
        if Viski.KillPlayer then
            Viski.KillPlayer(p)
            closePop()
        else
            Notify("Kill is not ready", 2, C.redHi)
        end
    end, "\240\159\148\170") -- U+1F52A knife

    -- A persistent on-screen eye control appears while spectating.
    local spectateStop = New("TextButton", { Parent = PGui, AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -18, 1, -90), Size = UDim2.fromOffset(46, 46),
        BackgroundColor3 = C.red, Text = "", TextColor3 = C.snow, Font = Enum.Font.GothamBold,
        TextSize = 23, AutoButtonColor = false, Visible = false, ZIndex = 60 })
    Corner(spectateStop, 23); Stroke(spectateStop, C.snow, 1, 0.25)
    Viski.Icon(spectateStop, "eye-off", 23)
    spectateStop.Activated:Connect(function() Act.StopSpectate() end)
    local followStop = New("TextButton", { Parent = PGui, AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -18, 1, -144), Size = UDim2.fromOffset(46, 46),
        BackgroundColor3 = C.card, Text = "", TextColor3 = C.snow, Font = Enum.Font.GothamBold,
        TextSize = 22, AutoButtonColor = false, Visible = false, ZIndex = 60 })
    Corner(followStop, 23); Stroke(followStop, C.red, 1.5, 0.15)
    Viski.Icon(followStop, "footprints", 22)
    followStop.Activated:Connect(function() Act.following = nil end)
    bind(RunService.Heartbeat, function()
        spectateStop.Visible = Act.spectating ~= nil
        followStop.Visible = Act.following ~= nil
    end)

    -- Close the popup when the user taps/clicks anywhere outside it.
    bind(UIS.InputBegan, function(input, processed)
        if not Pop.Visible or processed then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
        -- this gui ignores the top bar inset while input positions do not, so accept both coordinate systems
        local raw = Vector2.new(input.Position.X, input.Position.Y)
        local inset = game:GetService("GuiService"):GetGuiInset()
        local p, s = Pop.AbsolutePosition, Pop.AbsoluteSize
        local function within(pos)
            return pos.X >= p.X - 6 and pos.X <= p.X + s.X + 6 and pos.Y >= p.Y - 6 and pos.Y <= p.Y + s.Y + 6
        end
        if not (within(raw) or within(raw + inset)) then closePop() end
    end)

    local function openPop(p, anchor)
        popTarget = p
        local vp = Cam().ViewportSize
        local x = math.clamp(anchor.X - POP_W / 2, 6, math.max(6, vp.X - POP_W - 6))
        local y = math.clamp(anchor.Y + 6, 6, math.max(6, vp.Y - POP_H - 6))
        Pop.Position = UDim2.fromOffset(x, y)
        popAv.Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=150&h=150"
        popName.Text, popUser.Text = p.DisplayName, "@" .. p.Name
        Pop.Visible = true
        PopScale.Scale = 0.8
        tw(PopScale, { Scale = 1 }, 0.2, BACK)
    end
    local popLastCol, popLastId
    bind(RunService.Heartbeat, function()
        if Pop.Visible and popTarget then
            local r = Roles.Get(popTarget)
            local col = Roles.color[r] or C.gold
            if popLastId ~= popTarget.UserId then
                popLastId = popTarget.UserId
                popAv.Image = "rbxthumb://type=AvatarHeadShot&id=" .. popTarget.UserId .. "&w=150&h=150"
                popName.Text = popTarget.DisplayName
                popUser.Text = "@" .. popTarget.Name
            end
            if popLastCol ~= col then
                popLastCol = col
                popAvStroke.Color = Prof.RingColor(r)
                PopStroke.Color = (Prof.style.popStrokeMode == "Custom") and Prof.Col(Prof.style.accent, col) or col
                popRole.BackgroundColor3 = col
            end
            popRole.Text = string.upper(Roles.label[r] or tostring(r))
            if not popTarget.Parent then closePop() end
        end
    end)

    -- profile items -----------------------------------------------------
    local function layout(it)
        local s = S.profileSize
        it.size = s
        it.root.Size = UDim2.fromOffset(s + 50, s + 18)
        it.av.Size = UDim2.fromOffset(s, s)
        it.name.Position = UDim2.fromOffset(0, s + 2)
        it.name.Size = UDim2.new(1, 0, 0, 14)
        it.stroke.Thickness = math.max(2, s / 12) * (Prof.style.ringScale or 1)
        local sh = Prof.style.shape
        it.corner.CornerRadius = (sh == "Circle" and UDim.new(1, 0)) or (sh == "Rounded" and UDim.new(0.28, 0)) or UDim.new(0, 3)
    end
    local function makeItem(p)
        local it = {}
        it.root = New("Frame", { Parent = PGui, AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Visible = false })
        it.av = New("ImageButton", { Parent = it.root, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
            BackgroundColor3 = C.card, AutoButtonColor = false, ZIndex = 5,
            Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=150&h=150" })
        it.corner = New("UICorner", { Parent = it.av, CornerRadius = UDim.new(1, 0) })
        it.stroke = Stroke(it.av, C.green, 3)
        it.name = New("TextLabel", { Parent = it.root, BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11,
            TextColor3 = C.snow, TextStrokeTransparency = 0.35, Text = p.DisplayName, TextTruncate = Enum.TextTruncate.AtEnd, Visible = false, ZIndex = 5 })
        it.scale = New("UIScale", { Parent = it.av, Scale = 1 })
        it.av.MouseEnter:Connect(function() tw(it.scale, { Scale = 1.15 }, 0.15, BACK) end)
        it.av.MouseLeave:Connect(function() tw(it.scale, { Scale = 1 }, 0.2) end)
        it.av.MouseButton1Click:Connect(function()
            tw(it.scale, { Scale = 0.9 }, 0.06); task.delay(0.07, function() tw(it.scale, { Scale = 1.1 }, 0.25, BACK) end)
            openPop(p, it.av.AbsolutePosition + Vector2.new(it.av.AbsoluteSize.X / 2, it.av.AbsoluteSize.Y))
        end)
        layout(it)
        Prof.items[p] = it
        return it
    end
    bind(Players.PlayerRemoving, function(p)
        local it = Prof.items[p]
        if it then it.root:Destroy(); Prof.items[p] = nil end
        if popTarget == p then closePop() end
    end)
    local wasOn = false
    bind(RunService.RenderStepped, function()
        if not Prof.enabled then
            if wasOn then
                wasOn = false
                for _, it in pairs(Prof.items) do it.root.Visible = false end
                closePop()
            end
            return
        end
        wasOn = true
        local cam = Cam()
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then
                local it = Prof.items[p] or makeItem(p)
                local role = Roles.Get(p)
                local head = p.Character and p.Character:FindFirstChild("Head")
                local show = false
                if head and not (S.hideDead and role == "dead") then
                    local pos, on = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 2.2, 0))
                    if on and pos.Z > 0 then
                        it.root.Position = UDim2.fromOffset(pos.X, pos.Y)
                        show = true
                    end
                end
                if show and not it.root.Visible then
                    it.root.Visible = true
                    it.scale.Scale = 0.3; tw(it.scale, { Scale = 1 }, 0.4, BACK)
                elseif not show then it.root.Visible = false end
                if show then
                    if it.size ~= S.profileSize then layout(it) end
                    if it.role ~= role then
                        it.role = role
                        tw(it.stroke, { Color = Prof.RingColor(role) }, 0.25)
                        tw(it.name, { TextColor3 = Prof.NameColor(role) }, 0.25)
                    end
                    if it.lastName ~= p.DisplayName then it.lastName = p.DisplayName; it.name.Text = p.DisplayName end
                    if it.name.Visible ~= S.profileNames then it.name.Visible = S.profileNames end
                    local dead = (role == "dead" or role == "lobby")
                    local tr = dead and 0.45 or 0
                    if it.lastTr ~= tr then it.lastTr = tr; it.av.ImageTransparency = tr end
                end
            end
        end
    end)
    -- applies Prof.style to the icons and the popup (called by the Profile tab)
    local popImgToken = 0
    local function setPopImage(src)
        popImgToken += 1
        local mine = popImgToken
        if src == "" then popBg.Image = ""; popBg.Visible = false return end
        if string.match(src, "^https?://") then
            task.spawn(function()
                local ok, res = pcall(function()
                    local data
                    for url in string.gmatch(src, "[^|]+") do
                        local okg, got = pcall(function() return game:HttpGet(url) end)
                        if okg and type(got) == "string" and #got > 0 then data = got; break end
                    end
                    if not data then error("download failed") end
                    if type(data) ~= "string" or #data == 0 then error("empty response") end
                    if type(writefile) ~= "function" or type(getcustomasset) ~= "function" then error("executor has no writefile/getcustomasset") end
                    if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(SAVE_DIR) then makefolder(SAVE_DIR) end
                    local path = SAVE_DIR .. "/popup_bg.png"
                    writefile(path, data)
                    return getcustomasset(path)
                end)
                if mine ~= popImgToken or not Viski.alive then return end
                if ok and res then popBg.Image = res; popBg.Visible = true
                else popBg.Visible = false; Notify("Could not load the popup image: " .. tostring(res), 3, C.redHi) end
            end)
        else
            popBg.Image = src; popBg.Visible = true
        end
    end
    local lastPopImage
    function Prof.Restyle()
        local st = Prof.style
        PopGrad.Color = ColorSequence.new(Prof.Col(st.popTop, Color3.fromRGB(28, 58, 48)), Prof.Col(st.popBottom, Color3.fromRGB(11, 24, 20)))
        local hasImg = st.popImage ~= ""
        Pop.BackgroundTransparency = math.max(st.popTransparency, hasImg and 0.45 or 0)
        PopCorner.CornerRadius = UDim.new(0, st.popRadius)
        popBgCorner.CornerRadius = UDim.new(0, st.popRadius)
        do -- popup size (width/height sliders in the Profile tab)
            local vpx = (Cam() and Cam().ViewportSize.X) or 1280
            POP_W = math.clamp(math.floor(tonumber(st.popW) or BASE_W), BASE_W, math.max(BASE_W, vpx - 12))
            POP_H = math.clamp(math.floor(tonumber(st.popH) or 124), 124, 300)
            Pop.Size = UDim2.fromOffset(POP_W, POP_H)
            popName.Size = UDim2.fromOffset(POP_W - 82, 20)
            popUser.Size = UDim2.fromOffset(POP_W - 82, 14)
            popRole.Size = UDim2.fromOffset(POP_W - 82, 16)
            local shift = math.floor((POP_W - BASE_W) / 2)
            for _, e in ipairs(popBtns) do e.b.Position = UDim2.fromOffset(e.x + shift, POP_H - BTN - 10) end
        end
        popCane.Visible = st.cane == true
        do -- popup buttons follow the main color of the chosen background picture
            local tint = Prof.Col(st.popTint, nil)
            for _, e in ipairs(popBtns) do
                e.b.BackgroundColor3 = tint and tint:Lerp(Color3.new(0, 0, 0), 0.5) or C.card
                local sk = e.b:FindFirstChildOfClass("UIStroke")
                if sk then sk.Color = tint or C.line end
            end
        end
        if lastPopImage ~= st.popImage then lastPopImage = st.popImage; setPopImage(st.popImage) end
        popLastCol = nil -- force the popup colors to be recomputed
        for _, it in pairs(Prof.items) do
            it.role = nil
            layout(it)
        end
    end
    Prof.Restyle()
    onUnload(function() Prof.enabled = false; Act.StopSpectate(); Act.following = nil end)
end

----------------------------------------------------------------------
-- FLING MENU (draggable • mobile friendly • minimizable)
----------------------------------------------------------------------
local FlingUI = {}
do
    local FGui = New("ScreenGui", { Name = "ViskiFling", ResetOnSpawn = false, IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 40 })
    protect(FGui)
    local touch = UIS.TouchEnabled
    local W, H = touch and 262 or 250, touch and 340 or 330
    local ROW = touch and 50 or 44

    local Win = New("CanvasGroup", { Parent = FGui, Position = UDim2.new(1, -W - 14, 0.5, -H / 2), Size = UDim2.fromOffset(W, H),
        BackgroundColor3 = C.bg, Visible = false, GroupTransparency = 1, ZIndex = 2 })
    Corner(Win, 13); Stroke(Win, C.gold, 1.6, 0.3)
    local WinScale = New("UIScale", { Parent = Win, Scale = 0.8 })
    local Head = New("Frame", { Parent = Win, Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 3 })
    New("UIGradient", { Parent = Head, Color = ColorSequence.new(Color3.fromRGB(176, 28, 44), Color3.fromRGB(18, 96, 64)) })
    local title = Txt(Head, { Text = "Fling", Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -82, 0, 22), Font = Enum.Font.GothamBlack,
        TextColor3 = C.snow, ZIndex = 4 }, 16)
    local status = Txt(Head, { Text = "Tap a player to fling", Position = UDim2.fromOffset(13, 21), Size = UDim2.new(1, -60, 0, 14),
        TextColor3 = C.gold, ZIndex = 4 }, 10)
    textReg[title], textReg[status] = nil, nil
    title.TextSize, status.TextSize = 16, 10
    Viski.IconImage(Head, "tornado", 18, C.gold, { AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(12, 2), ZIndex = 5 })
    local minB = New("TextButton", { Parent = Head, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(32, 26), BackgroundColor3 = Color3.fromRGB(30, 60, 52), Text = "–", Font = Enum.Font.GothamBlack,
        TextSize = 18, TextColor3 = C.snow, AutoButtonColor = false, ZIndex = 5 })
    Corner(minB, 8); pressFx(minB)
    Viski.Icon(minB, "minus", 17)

    local ctrl = New("Frame", { Parent = Win, Position = UDim2.fromOffset(8, 44), Size = UDim2.new(1, -16, 0, 26), BackgroundTransparency = 1, ZIndex = 3 })
    New("UIListLayout", { Parent = ctrl, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
        VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })
    MiniCheck(ctrl, "Hide Deads", S.flingHideDead, function(v) S.flingHideDead = v; Save(); FlingUI.sig = nil end, 1)
    local stopB = New("TextButton", { Parent = ctrl, Size = UDim2.fromOffset(60, 24), BackgroundColor3 = C.red, Text = "Stop",
        Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C.snow, AutoButtonColor = false, LayoutOrder = 2, ZIndex = 4 })
    Corner(stopB, 7); pressFx(stopB)
    stopB.MouseButton1Click:Connect(Act.StopFling)

    local List = New("ScrollingFrame", { Parent = Win, Position = UDim2.fromOffset(6, 76), Size = UDim2.new(1, -12, 1, -82),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.gold,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 3 })
    New("UIListLayout", { Parent = List, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
    New("UIPadding", { Parent = List, PaddingRight = UDim.new(0, 5) })

    -- minimized pill
    local PillB = New("TextButton", { Parent = FGui, Size = UDim2.fromOffset(94, 36), BackgroundColor3 = C.red, Text = "",
        AutoButtonColor = false, Visible = false, ZIndex = 5 })
    Corner(PillB, 18); Stroke(PillB, C.gold, 1.8, 0.1)
    local PillScale = New("UIScale", { Parent = PillB, Scale = 0 })
    Txt(PillB, { Text = "Fling", Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -12, 1, 0), TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBold,
        TextColor3 = C.snow, ZIndex = 6 }, 14)
    Viski.IconImage(PillB, "tornado", 16, C.snow, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), ZIndex = 6 })

    FlingUI.open, FlingUI.minimized = false, false
    local function showWin()
        FlingUI.minimized = false
        Win.Visible = true; Win.GroupTransparency = 1; WinScale.Scale = 0.8
        tw(Win, { GroupTransparency = 0 }, 0.25); tw(WinScale, { Scale = 1 }, 0.4, BACK)
        tw(PillScale, { Scale = 0 }, 0.12)
        task.delay(0.13, function() if not FlingUI.minimized then PillB.Visible = false end end)
    end
    local function minimize()
        FlingUI.minimized = true
        PillB.Position = UDim2.new(Win.Position.X.Scale, Win.Position.X.Offset, Win.Position.Y.Scale, Win.Position.Y.Offset)
        PillB.Visible = true; PillScale.Scale = 0
        tw(PillScale, { Scale = 1 }, 0.4, BACK)
        tw(Win, { GroupTransparency = 1 }, 0.18); tw(WinScale, { Scale = 0.85 }, 0.2)
        task.delay(0.2, function() if FlingUI.minimized then Win.Visible = false end end)
    end
    function FlingUI.Set(on)
        FlingUI.open = on
        if on then showWin()
        else
            FlingUI.minimized = false
            tw(Win, { GroupTransparency = 1 }, 0.18); tw(WinScale, { Scale = 0.85 }, 0.2)
            tw(PillScale, { Scale = 0 }, 0.15)
            task.delay(0.2, function() if not FlingUI.open then Win.Visible = false; PillB.Visible = false end end)
        end
    end
    minB.MouseButton1Click:Connect(minimize)
    Drag(Head, Win)
    Drag(PillB, PillB, function() if FlingUI.open then showWin() end end)

    Act.onFling = function(p)
        status.Text = p and ("Flinging " .. p.DisplayName .. "…") or "Tap a player to fling"
        status.TextColor3 = p and C.snow or C.gold
    end

    local function buildRows(list)
        for _, c in ipairs(List:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
        for i, p in ipairs(list) do
            local role = Roles.Get(p)
            local col = Roles.color[role]
            local b = New("TextButton", { Parent = List, Size = UDim2.new(1, 0, 0, ROW), BackgroundColor3 = C.card, Text = "",
                AutoButtonColor = false, LayoutOrder = i, ZIndex = 4 })
            Corner(b, 10); Stroke(b, col, 1.4, 0.5); pressFx(b)
            local av = New("ImageLabel", { Parent = b, Position = UDim2.fromOffset(7, (ROW - 34) / 2), Size = UDim2.fromOffset(34, 34),
                BackgroundColor3 = C.bg, ZIndex = 5, ImageTransparency = (role == "dead" or role == "lobby") and 0.4 or 0,
                Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=100&h=100" })
            New("UICorner", { Parent = av, CornerRadius = UDim.new(1, 0) })
            Stroke(av, col, 2)
            local n = Txt(b, { Text = p.DisplayName, Position = UDim2.fromOffset(50, 6), Size = UDim2.new(1, -58, 0, 18), TextColor3 = col,
                Font = Enum.Font.GothamBold, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5 }, 14)
            local r = Txt(b, { Text = Roles.label[role], Position = UDim2.fromOffset(50, 24), Size = UDim2.new(1, -58, 0, 16),
                TextColor3 = col, TextTransparency = 0.25, ZIndex = 5 }, 11)
            textReg[n], textReg[r] = nil, nil
            n.TextSize, r.TextSize = 14, 11
            b.MouseEnter:Connect(function() tw(b, { BackgroundColor3 = C.cardHover }, 0.1) end)
            b.MouseLeave:Connect(function() tw(b, { BackgroundColor3 = C.card }, 0.15) end)
            b.MouseButton1Click:Connect(function() Act.Fling(p) end)
        end
    end
    task.spawn(function()
        while Viski.alive do
            if FlingUI.open and not FlingUI.minimized then
                local list = Roles.Sorted(S.flingHideDead, false)
                local parts = { tostring(S.flingHideDead) }
                for _, p in ipairs(list) do parts[#parts + 1] = p.UserId .. ":" .. Roles.Get(p) end
                local sig = table.concat(parts, ",")
                if sig ~= FlingUI.sig then FlingUI.sig = sig; buildRows(list) end
            end
            task.wait(0.4)
        end
    end)
    onUnload(function() Act.StopFling() end)
end

----------------------------------------------------------------------
-- SHARED GAME HELPERS
----------------------------------------------------------------------
local function myChar() return LP.Character end
local function myHRP() local c = LP.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function myHum() local c = LP.Character; return c and c:FindFirstChildOfClass("Humanoid") end
function Viski.IsAlive(pl)
    local c = pl and pl.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    return h ~= nil and h.Health > 0 and c:FindFirstChild("HumanoidRootPart") ~= nil
end
local function playerHasTool(p, name)
    local c = p.Character
    local t = c and c:FindFirstChild(name)
    if t and t:IsA("Tool") then return true end
    local bp = p:FindFirstChildOfClass("Backpack")
    t = bp and bp:FindFirstChild(name)
    return t ~= nil and t:IsA("Tool")
end
local Menu_Resized = {}

----------------------------------------------------------------------
-- TAB: HOME
----------------------------------------------------------------------
local Home = NewTab("Home", "house")
do
    Home:Section("Welcome")
    local hello = Home:Label("")
    Home:Section("Ready Profiles")
    Home:Label("One tap sets up a whole play style. A profile switches the feature toggles off first, then turns on what it needs. Your menu settings, Safe list and avatar are never touched.")
    local function setCtl(key, v)
        local c = Viski.Ctl and Viski.Ctl[key]
        if not c then return end
        if c.kind == "toggle" then
            c.obj:Set(v)
        else
            c.obj:Set(v)
            if c.cb then task.spawn(c.cb, v) end
        end
    end
    local function resetFeatures()
        for key, c in pairs(Viski.Ctl or {}) do
            if c.kind == "toggle"
                and not string.find(key, "^Settings/") and not string.find(key, "^Avatar/")
                and not string.find(key, "^Player Manager/Safe")
                and not string.find(key, "^World/Enable Cursor") and not string.find(key, "^World/Enable Custom")
                and key ~= "World/Notifications" and key ~= "World/Lock Bind Buttons" then
                if c.obj:Get() then c.obj:Set(false) end
            end
        end
    end
    local PROFILES = {
        { "@shield-check Legit Mode", C.greenDk, { { "Sheriff/Auto Grab Gun", true }, { "Sheriff/Auto Notify Dropped Gun", true },
            { "Visuals/Gun Drop ESP", true }, { "World/Show Round Timer", true }, { "World/Instant Role Detection", true }, { "Player/Anti AFK", true } } },
        { "@crosshair Sheriff Pro", C.green, { { "Sheriff/Auto Grab Gun", true }, { "Sheriff/Auto Shoot Murderer", true }, { "Sheriff/Gun Trigger Bot", true }, { "Sheriff/Muzzle Flash", true },
            { "Visuals/Role ESP", true }, { "Visuals/Name ESP", true }, { "Visuals/Gun Drop ESP", true }, { "World/Instant Role Detection", true } } },
        { "@sword Murderer Pro", C.red, { { "Murderer/Kill Aura", true }, { "Murderer/KnifeThrown Aura", true }, { "Murderer/Knife Wall Check", true },
            { "Murderer/Prioritize Sheriff", true }, { "Murderer/Fast Throw", true }, { "Murderer/Knife Target Redirect", true },
            { "Visuals/Role ESP", true }, { "Visuals/Name ESP", true }, { "World/Instant Role Detection", true } } },
        { "@coins Auto Farm", C.greenDk, { { "Auto Farm/Auto Farm", true }, { "Auto Farm/Auto Reset", true }, { "Auto Farm/Murder Check", true },
            { "Player/Anti AFK", true }, { "Player/Anti Void", true }, { "World/Optimize Coins", true }, { "World/Auto Remove Corpses", true },
            { "Visuals/FPS Boost", true }, { "Settings/Low Effects Mode (less lag)", true } } },
        { "@eye Full ESP", C.green, { { "Visuals/Role ESP", true }, { "Visuals/Name ESP", true }, { "Visuals/Gun Drop ESP", true },
            { "Visuals/Full Bright", true }, { "Player Manager/Safe Players ESP (blue)", true } } },
        { "@rocket Low Lag", C.greenDk, { { "Visuals/FPS Boost", true }, { "Visuals/Less Lag", true }, { "Visuals/No Shadows", true },
            { "Visuals/Frame Enhancement", true }, { "World/Optimize Coins", true }, { "World/Auto Remove Corpses", true },
            { "World/Auto Remove Pets Display", true }, { "Settings/Low Effects Mode (less lag)", true } } },
        { "@tree-pine Christmas Party", C.red, { { "Settings/Low Effects Mode (less lag)", false }, { "Settings/Snowfall", true },
            { "Effects/Effect Color", "Christmas" }, { "Effects/Shot Effect", true }, { "Effects/Shot Style", "Snowburst" },
            { "Effects/Hit Marker", true }, { "Effects/Kill Effect", true }, { "Effects/Kill Style", "Gift Burst" },
            { "Effects/Knife Trail Effect", true }, { "Effects/Throw Effect", true }, { "Effects/Throw Style", "Rainbow" } } },
    }
    for _, prof in ipairs(PROFILES) do
        Home:Button(prof[1], function()
            resetFeatures()
            task.wait(0.15)
            for _, kv in ipairs(prof[3]) do setCtl(kv[1], kv[2]) end
            Notify("Profile applied: " .. string.gsub(prof[1], "^%S+%s+", ""), 2.5, C.green)
        end, prof[2])
    end
    Home:Button("@power-off Everything Off", function()
        resetFeatures()
        Notify("All features are off", 2.5, C.redHi)
    end, C.red)
    Home:Section("Live Info")
    local info = Home:Label("")
    Home:Section("Quick Tips")
    Home:Label("• Press <b>–</b> to minimize. Tap the tree bubble (or your menu key) to bring it back.\n• Drag the top bar to move the menu.\n• Everything is resizable in <b>Settings</b>.")

    local function daysToXmas()
        local now = os.date("*t")
        if now.month == 12 and now.day == 25 then return "<b>Merry Christmas!</b>" end
        local y = now.year
        local t = os.time({ year = y, month = 12, day = 25, hour = 0 })
        if os.time() > t + 86400 then t = os.time({ year = y + 1, month = 12, day = 25, hour = 0 }) end
        local d = math.ceil((t - os.time()) / 86400)
        return "<b>" .. d .. "</b> day" .. (d == 1 and "" or "s") .. " until Christmas"
    end
    local fps, acc, frames = 60, 0, 0
    bind(RunService.RenderStepped, function(dt) acc += dt; frames += 1; if acc >= 0.5 then fps = math.floor(frames / acc + 0.5); acc, frames = 0, 0 end end)
    task.spawn(function()
        while Viski.alive do
            if Menu.open and CurrentTab == Home then
                hello:Set("Hey <b>" .. LP.DisplayName .. "</b>! Welcome to <font color='#FFCD5C'>Viski Loader</font>.\n" .. daysToXmas())
                local ping = 0
                pcall(function() ping = math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) end)
                local r = Roles.Get(LP)
                local rc = Roles.color[r]
                local hex = string.format("#%02X%02X%02X", math.floor(rc.R * 255 + 0.5), math.floor(rc.G * 255 + 0.5), math.floor(rc.B * 255 + 0.5))
                info:Set("Role: <font color='" .. hex .. "'><b>" .. Roles.label[r] .. "</b></font>\nPlayers: <b>" .. #Players:GetPlayers() ..
                    "</b>   •   FPS: <b>" .. fps .. "</b>   •   Ping: <b>" .. ping .. " ms</b>")
            end
            task.wait(0.5)
        end
    end)
end

----------------------------------------------------------------------
-- TAB: PLAYER
----------------------------------------------------------------------
Viski.Panic = {}
Viski.PToggle = function(tab, name, default, cb)
    local t = tab:Toggle(name, default, cb)
    table.insert(Viski.Panic, t)
    return t
end
local PlayerTab = NewTab("Player", "user")
local PlayerManagerTab = NewTab("Player Manager", "users")
local MapTab = NewTab("Map", "map")
local Move = { noclip = false, ws = false, wsv = 32, jp = false, jpv = 70, inf = false, fly = false, flyv = 60,
    antiFling = false, antiVoid = false, lastSafeCFrame = nil }
local Farm = { on = false, method = "Tween", speed = 26, maxCoins = 40, collected = 0, autoReset = false, avoid = true,
    skip = {}, tries = {}, gen = 0, container = nil }

-- PLAYER MANAGER + MAP TELEPORTS
local function teleportToPlayer(target)
    local root = myHRP()
    local targetRoot = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if not root or not targetRoot then Notify("Player is not in the map", 2, C.redHi); return end
    root.CFrame = targetRoot.CFrame * CFrame.new(0, 0, 3)
    Notify("Teleported to " .. target.DisplayName, 2, C.green)
end
Act.Teleport = teleportToPlayer
local function findMapPart(words, excludeWords)
    local matches = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") then
            local n = string.lower(obj.Name)
            local path = string.lower(obj:GetFullName())
            local excluded = false
            for _, word in ipairs(excludeWords or {}) do
                if path:find(word, 1, true) then excluded = true; break end
            end
            if not excluded then
                for _, word in ipairs(words) do
                    if n:find(word, 1, true) then matches[#matches + 1] = obj; break end
                end
            end
        end
    end
    table.sort(matches, function(a, b) return #a:GetFullName() < #b:GetFullName() end)
    return matches[1]
end
local function teleportToMapPart(words, label, excludeWords)
    local part = findMapPart(words, excludeWords)
    local root = myHRP()
    if not part or not root then Notify(label .. " location not found", 2.5, C.redHi); return end
    root.CFrame = part.CFrame + Vector3.new(0, 4, 0)
    Notify("Teleported to " .. label, 2, C.green)
end

do
    PlayerManagerTab:Section("Players & Roles")
    PlayerManagerTab:Label("View player names, usernames and detected roles. Use TP to move to a player.")
    local list = New("Frame", { Parent = PlayerManagerTab.Scroll, LayoutOrder = PlayerManagerTab:NextOrder(), Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, ZIndex = 5 })
    local layout = New("UIListLayout", { Parent = list, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
    local signature
    local Safe = { friends = false, fof = false, manual = {}, friendSet = {}, fofSet = {}, myFriendIds = nil, busy = false }
    Viski.Safe = Safe
    function Viski.SafeReason(p)
        if not p or p == LP then return nil end
        if Safe.manual[p.UserId] then return "manual" end
        if Safe.friends and Safe.friendSet[p.UserId] then return "friend" end
        if Safe.fof and Safe.fofSet[p.UserId] then return "fof" end
        return nil
    end
    function Viski.IsSafe(p) return Viski.SafeReason(p) ~= nil end
    local function readFriendPages(userId, onItem)
        local ok, pages = pcall(function() return Players:GetFriendsAsync(userId) end)
        if not (ok and pages) then return false end
        for _ = 1, 20 do
            for _, item in ipairs(pages:GetCurrentPage()) do
                if onItem(item.Id) then return true end
            end
            if pages.IsFinished then break end
            if not pcall(function() pages:AdvanceToNextPageAsync() end) then break end
        end
        return true
    end
    local function refreshSafe()
        if Safe.busy or not (Safe.friends or Safe.fof) then return end
        Safe.busy = true
        task.spawn(function()
            pcall(function()
                for _, pl in ipairs(Players:GetPlayers()) do
                    if pl ~= LP and Safe.friendSet[pl.UserId] == nil then
                        local ok, res = pcall(function() return LP:IsFriendsWith(pl.UserId) end)
                        if ok then Safe.friendSet[pl.UserId] = res == true end
                    end
                end
                if Safe.fof then
                    if not Safe.myFriendIds then
                        local ids = {}
                        if readFriendPages(LP.UserId, function(id) ids[id] = true end) then Safe.myFriendIds = ids end
                    end
                    if Safe.myFriendIds then
                        for _, pl in ipairs(Players:GetPlayers()) do
                            if pl ~= LP and Safe.fofSet[pl.UserId] == nil and not Safe.friendSet[pl.UserId] then
                                local found = false
                                local done = readFriendPages(pl.UserId, function(id)
                                    if Safe.myFriendIds[id] then found = true; return true end
                                end)
                                if done then Safe.fofSet[pl.UserId] = found end
                                task.wait(0.25)
                            end
                        end
                    end
                end
            end)
            Safe.busy = false
            signature = nil
        end)
    end
    bind(Players.PlayerAdded, function()
        task.wait(2)
        refreshSafe()
    end)
    PlayerManagerTab:Section("Safe Players")
    PlayerManagerTab:Toggle("Safe Friends", false, function(v) Safe.friends = v; signature = nil; refreshSafe() end)
    PlayerManagerTab:Toggle("Safe Friends' Friends", false, function(v) Safe.fof = v; signature = nil; refreshSafe() end)
    PlayerManagerTab:Button("Refresh Safe List", function()
        Safe.friendSet, Safe.fofSet, Safe.myFriendIds = {}, {}, nil
        refreshSafe()
        Notify("Refreshing safe list…", 2)
    end, C.greenDk)
    local safeEsp = { on = false, items = {} }
    local function dropSafeEsp(pl)
        local it = safeEsp.items[pl]
        if it then
            pcall(function() it.hl:Destroy() end)
            pcall(function() if it.tag then it.tag:Destroy() end end)
            safeEsp.items[pl] = nil
        end
    end
    task.spawn(function()
        while Viski.alive do
            task.wait(0.5)
            if safeEsp.on then
                for pl in pairs(safeEsp.items) do
                    if not pl.Parent then dropSafeEsp(pl) end
                end
                for _, pl in ipairs(Players:GetPlayers()) do
                    local why = Viski.SafeReason(pl)
                    local ch = pl.Character
                    local it = safeEsp.items[pl]
                    if it and (not why or not ch or it.ch ~= ch) then dropSafeEsp(pl); it = nil end
                    if why and ch and ch.Parent then
                        if not it then
                            local hl = Instance.new("Highlight")
                            hl.Name = "ViskiSafeESP"
                            hl.FillTransparency = 0.55
                            hl.OutlineTransparency = 0
                            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                            hl.Adornee = ch
                            hl.Parent = ch
                            local tag, lbl
                            local head = ch:FindFirstChild("Head")
                            if head then
                                tag = Instance.new("BillboardGui")
                                tag.Name = "ViskiSafeTag"
                                tag.Size = UDim2.fromOffset(150, 20)
                                tag.StudsOffset = Vector3.new(0, 2.6, 0)
                                tag.AlwaysOnTop = true
                                tag.Adornee = head
                                tag.Parent = head
                                lbl = Instance.new("TextLabel")
                                lbl.Size = UDim2.fromScale(1, 1)
                                lbl.BackgroundTransparency = 1
                                lbl.Font = Enum.Font.GothamBold
                                lbl.TextSize = 13
                                lbl.TextStrokeTransparency = 0.3
                                lbl.Parent = tag
                            end
                            it = { hl = hl, tag = tag, lbl = lbl, ch = ch }
                            safeEsp.items[pl] = it
                        end
                        local col = (why == "manual") and Color3.fromRGB(90, 230, 140) or Color3.fromRGB(70, 150, 255)
                        it.hl.FillColor, it.hl.OutlineColor = col, col
                        if it.lbl then
                            it.lbl.TextColor3 = col
                            it.lbl.Text = (why == "fof" and "FoF" or why == "friend" and "FRIEND" or "SAFE") .. "  ·  " .. pl.DisplayName
                        end
                    end
                end
            end
        end
    end)
    onUnload(function()
        safeEsp.on = false
        for pl in pairs(safeEsp.items) do dropSafeEsp(pl) end
    end)
    PlayerManagerTab:Toggle("Safe Players ESP (blue)", false, function(v)
        safeEsp.on = v
        if not v then for pl in pairs(safeEsp.items) do dropSafeEsp(pl) end end
    end)
    PlayerManagerTab:Label("Safe players are skipped by every tool: Murderer tools, aimlock, silent aim, gun aura, trigger bot, match finisher, the manual kill list and the Auto Farm kills. Friends and friends-of-friends show in blue with the ESP toggle, hand-picked players in green. Friends-of-friends can take a few seconds to load.")
    local function rebuild()
        for _, child in ipairs(list:GetChildren()) do if child:IsA("GuiObject") then child:Destroy() end end
        local players = Roles.Sorted(false, false)
        for i, p in ipairs(players) do
            local role = Roles.Get(p)
            local color = Roles.color[role] or C.text
            local row = New("Frame", { Parent = list, Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = C.card,
                BorderSizePixel = 0, LayoutOrder = i, ZIndex = 6 })
            Corner(row, 8); Stroke(row, color, 1, 0.55)
            New("TextLabel", { Parent = row, Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -146, 0, 19),
                BackgroundTransparency = 1, Text = p.DisplayName .. "  (" .. p.Name .. ")", TextColor3 = C.text,
                Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 7 })
            New("TextLabel", { Parent = row, Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -146, 0, 17),
                BackgroundTransparency = 1, Text = Roles.label[role] or role, TextColor3 = color,
                Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7 })
            local tp = New("TextButton", { Parent = row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -7, 0.5, 0),
                Size = UDim2.fromOffset(54, 30), BackgroundColor3 = C.red, Text = "TP", TextColor3 = C.snow,
                Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, ZIndex = 8 })
            Corner(tp, 7)
            tp.Activated:Connect(function() teleportToPlayer(p) end)
            local safeBtn = New("TextButton", { Parent = row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -67, 0.5, 0),
                Size = UDim2.fromOffset(66, 30), BackgroundColor3 = C.card, Text = "", TextColor3 = C.snow,
                Font = Enum.Font.GothamBold, TextSize = 11, AutoButtonColor = false, ZIndex = 8 })
            Corner(safeBtn, 7); Stroke(safeBtn, C.line, 1, 0.4)
            New("UIPadding", { Parent = safeBtn, PaddingLeft = UDim.new(0, 14) })
            Viski.IconImage(safeBtn, "shield-check", 12, C.snow, { Name = "SafeOn", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -10, 0.5, 0), ZIndex = 9 })
            Viski.IconImage(safeBtn, "shield", 12, C.dim, { Name = "SafeOff", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -10, 0.5, 0), ZIndex = 9 })
            local function paintSafe()
                local why = Viski.SafeReason(p)
                safeBtn.Text = (why == "friend" and "Friend" or why == "fof" and "FoF" or "Safe")
                if safeBtn:FindFirstChild("SafeOn") then safeBtn.SafeOn.Visible = why ~= nil; safeBtn.SafeOff.Visible = why == nil end
                safeBtn.BackgroundColor3 = why and C.greenDk or C.card
            end
            paintSafe()
            safeBtn.Activated:Connect(function()
                Safe.manual[p.UserId] = (not Safe.manual[p.UserId]) or nil
                paintSafe()
            end)
        end
        list.Size = UDim2.new(1, -4, 0, layout.AbsoluteContentSize.Y)
    end
    task.spawn(function()
        while Viski.alive do
            if PlayerManagerTab.Holder.Visible then
                local parts = {}
                for _, p in ipairs(Roles.Sorted(false, false)) do parts[#parts + 1] = p.UserId .. ":" .. Roles.Get(p) end
                local sig = table.concat(parts, "|")
                if sig ~= signature then signature = sig; pcall(rebuild) end
            end
            task.wait(0.6)
        end
    end)

    MapTab:Section("Map Teleports")
    MapTab:Button("Lobby", function()
        teleportToMapPart({ "lobby", "intermission" }, "Lobby")
    end, C.red)
    MapTab:Button("Match", function()
        teleportToMapPart({ "mapspawn", "playerspawn", "spawnlocation", "spawn" }, "Match", { "lobby", "intermission" })
    end, C.red)
    MapTab:Button("Random Innocent", function()
        local choices = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and Roles.Get(p) == "innocent" then
                local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
                local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                if h and h.Health > 0 and r then choices[#choices + 1] = p end
            end
        end
        if #choices == 0 then Notify("No living Innocent players found", 2.5, C.redHi)
        else teleportToPlayer(choices[math.random(1, #choices)]) end
    end, C.red)
end

do
    PlayerTab:Section("Movement")
    PlayerTab:Toggle("Walk Speed", false, function(v)
        Move.ws = v
        if not v then local h = myHum(); if h then h.WalkSpeed = 16 end end
    end)
    PlayerTab:Slider("Walk Speed Value", 16, 200, 32, 1, function(v) Move.wsv = v end)
    PlayerTab:Toggle("Jump Power", false, function(v)
        Move.jp = v
        if not v then local h = myHum(); if h then h.JumpPower = 50 end end
    end)
    PlayerTab:Slider("Jump Power Value", 50, 300, 70, 1, function(v) Move.jpv = v end)
    PlayerTab:Toggle("Infinite Jump", false, function(v) Move.inf = v end)
    PlayerTab:Toggle("Noclip", false, function(v) Move.noclip = v end)
    PlayerTab:Section("Flight")
    PlayerTab:Toggle("Fly", false, function(v) Move.fly = v end)
    PlayerTab:Slider("Fly Speed", 20, 200, 60, 1, function(v) Move.flyv = v end)
    PlayerTab:Section("Utility")
    PlayerTab:Toggle("Anti AFK", true, function(v) Move.afk = v end)
    Move.afk = true
    PlayerTab:Toggle("AntiFling", false, function(v) Move.antiFling = v end)
    PlayerTab:Toggle("Anti Void", false, function(v)
        Move.antiVoid = v
        local root = myHRP()
        if v and root then Move.lastSafeCFrame = root.CFrame end
    end)

    bind(RunService.Heartbeat, function()
        local hum = myHum()
        local root = myHRP()
        if not hum then return end
        if Move.ws and hum.WalkSpeed ~= Move.wsv then hum.WalkSpeed = Move.wsv end
        if Move.jp then
            if not hum.UseJumpPower then hum.UseJumpPower = true end
            if hum.JumpPower ~= Move.jpv then hum.JumpPower = Move.jpv end
        end
        if root then
            if Move.antiFling then
                local velocity = root.AssemblyLinearVelocity
                if velocity.Magnitude > 120 then
                    root.AssemblyLinearVelocity = velocity.Unit * 80
                end
            end
            if Move.antiVoid then
                if root.Position.Y > -45 then
                    Move.lastSafeCFrame = root.CFrame
                elseif Move.lastSafeCFrame then
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.CFrame = Move.lastSafeCFrame + Vector3.new(0, 5, 0)
                end
            end
        end
    end)
    bind(UIS.JumpRequest, function()
        if Move.inf then local h = myHum(); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end
    end)
    -- PERF: cache the character's parts instead of building a new GetDescendants() table every physics step
    local ncChar, ncParts = nil, {}
    local function ncRebuild(ch)
        ncChar = ch
        table.clear(ncParts)
        if not ch then return end
        for _, d in ipairs(ch:GetDescendants()) do
            if d:IsA("BasePart") then ncParts[#ncParts + 1] = d end
        end
    end
    local ncAddConn
    bind(RunService.Stepped, function()
        if not (Move.noclip or Farm.on) then
            if ncAddConn then ncAddConn:Disconnect(); ncAddConn = nil end
            return
        end
        local ch = LP.Character
        if not ch then return end
        if ch ~= ncChar or not ncAddConn then
            if ncAddConn then ncAddConn:Disconnect() end
            ncRebuild(ch)
            ncAddConn = ch.DescendantAdded:Connect(function(d)
                if d:IsA("BasePart") then ncParts[#ncParts + 1] = d end
            end)
        end
        for i = #ncParts, 1, -1 do
            local p = ncParts[i]
            if p.Parent then
                if p.CanCollide then p.CanCollide = false end
            else
                table.remove(ncParts, i)
            end
        end
    end)
    onUnload(function() if ncAddConn then ncAddConn:Disconnect(); ncAddConn = nil end end)
    bind(LP.Idled, function()
        if not Move.afk then return end
        pcall(function()
            local vu = game:GetService("VirtualUser")
            vu:CaptureController(); vu:ClickButton2(Vector2.new())
        end)
    end)

    -- fly
    local bv, bg
    local function stopFly()
        if bv then bv:Destroy(); bv = nil end
        if bg then bg:Destroy(); bg = nil end
        local h = myHum(); if h then h.PlatformStand = false end
    end
    bind(RunService.Heartbeat, function()
        local hrp, hum = myHRP(), myHum()
        if not (Move.fly and hrp and hum) then
            if bv or bg then stopFly() end
            return
        end
        if not bv then
            bv = New("BodyVelocity", { Name = "ViskiFly", MaxForce = Vector3.new(1e9, 1e9, 1e9), Velocity = Vector3.zero, Parent = hrp })
            bg = New("BodyGyro", { Name = "ViskiGyro", MaxTorque = Vector3.new(1e9, 1e9, 1e9), P = 9e4, Parent = hrp })
        end
        hum.PlatformStand = true
        local v = hum.MoveDirection * Move.flyv
        local up = 0
        if UIS:IsKeyDown(Enum.KeyCode.Space) or hum.Jump then up = Move.flyv end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then up = -Move.flyv end
        bv.Velocity = v + Vector3.new(0, up, 0)
        bg.CFrame = Cam().CFrame
    end)
    onUnload(stopFly)

    -- RAW Speed Glitch: apply the configured horizontal impulse while airborne.
    local SpeedGlitch = { enabled = S.speedGlitch == true, power = math.clamp(tonumber(S.speedGlitchPower) or 150, 40, 260) }
    do
        local ClickTP = { on = false }
        PlayerTab:Toggle("Click Teleport (hold Ctrl + click)", false, function(v) ClickTP.on = v end)
        bind(UIS.InputBegan, function(input, gp)
            if gp or not ClickTP.on or input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
            if not (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)) then return end
            local cam, root = Cam(), myHRP()
            if not (cam and root) then return end
            local loc = UIS:GetMouseLocation()
            local ray = cam:ViewportPointToRay(loc.X, loc.Y)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { LP.Character }
            local hit = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
            if hit then root.CFrame = CFrame.new(hit.Position + Vector3.new(0, 3, 0)) end
        end)
    end
    PlayerTab:Section("RAW Movement Extras")
    PlayerTab:Toggle("Speed Glitch", SpeedGlitch.enabled, function(v)
        SpeedGlitch.enabled = v; S.speedGlitch = v; Save()
    end)
    PlayerTab:Slider("Speed Glitch Power", 40, 260, SpeedGlitch.power, 5, function(v)
        SpeedGlitch.power = v; S.speedGlitchPower = v; Save()
    end)
    bind(RunService.Heartbeat, function()
        if not SpeedGlitch.enabled then return end
        local hum, root = myHum(), myHRP()
        if not (hum and root and hum.Health > 0) then return end
        local state = hum:GetState()
        if (state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall)
            and hum.MoveDirection.Magnitude > 0.05 then
            local d = hum.MoveDirection.Unit
            root.AssemblyLinearVelocity = Vector3.new(d.X * SpeedGlitch.power, root.AssemblyLinearVelocity.Y, d.Z * SpeedGlitch.power)
        end
    end)

    -- WallHop: jump while moving into a nearby collidable wall to kick away from it.
    Move.wallHop = false
    local wallHopDebounce = 0
    bind(UIS.JumpRequest, function()
        if not Move.wallHop or os.clock() - wallHopDebounce < 0.22 then return end
        local root, hum = myHRP(), myHum()
        if not (root and hum and hum.Health > 0) then return end
        local direction = hum.MoveDirection
        if direction.Magnitude < 0.1 then return end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { LP.Character }
        local hit = Workspace:Raycast(root.Position, direction.Unit * 3.5, params)
        if hit and hit.Instance and hit.Instance.CanCollide then
            wallHopDebounce = os.clock()
            local normal = hit.Normal
            root.AssemblyLinearVelocity = Vector3.new(normal.X * 62 + direction.X * 24, 58, normal.Z * 62 + direction.Z * 24)
        end
    end)

    -- Improved Pm-WallHop adaptation: checks two forward offsets to detect wall corners.
    local pmWall = { enabled = false, distance = 3, power = 50, last = 0 }
    PlayerTab:Toggle("Pm-WallHop (improved)", false, function(v) pmWall.enabled = v end)
    PlayerTab:Slider("Pm-WallHop Detection Distance", 1, 6, 3, 1, function(v) pmWall.distance = v end)
    PlayerTab:Slider("Pm-WallHop Power", 20, 100, 50, 5, function(v) pmWall.power = v end)
    bind(UIS.JumpRequest, function()
        if not pmWall.enabled or os.clock() - pmWall.last < 0.25 then return end
        local root, hum = myHRP(), myHum()
        if not (root and hum and hum.Health > 0) then return end
        local move = hum.MoveDirection
        if move.Magnitude < 0.1 then move = root.CFrame.LookVector end
        local params = RaycastParams.new(); params.FilterType = Enum.RaycastFilterType.Exclude; params.FilterDescendantsInstances = { LP.Character }
        local right = root.CFrame.RightVector
        local hitA = Workspace:Raycast(root.Position + right * 0.8, move.Unit * pmWall.distance, params)
        local hitB = Workspace:Raycast(root.Position - right * 0.8, move.Unit * pmWall.distance, params)
        local hit = hitA or hitB
        if hit and hit.Instance and hit.Instance.CanCollide then
            pmWall.last = os.clock()
            local n = hit.Normal
            root.AssemblyLinearVelocity = Vector3.new(n.X * pmWall.power + move.X * 20, pmWall.power * 1.25, n.Z * pmWall.power + move.Z * 20)
        end
    end)
end

----------------------------------------------------------------------
-- TAB: AUTO FARM
----------------------------------------------------------------------
local FarmTab = NewTab("Auto Farm", "coins")
do
    -- Auto Farm engine ported from raw.txt (Shitaro port: Basic/Down, murder check, auto reset, auto kill)
    local players, lp, run, rs = Players, LP, RunService, ReplicatedStorage
    local cs = game:GetService("CollectionService")
    local getgenv = getgenv or function() return _G end
    local function NoirGenv() return getgenv() end
    local NoirPersistence = {
        GetValue = function(_, _, d) return S.farmTpMode or d end,
        SetValue = function(_, _, v) S.farmTpMode = v; Save() end,
    }
    local roleCache = Roles.cache
    local murderer, sheriff
    task.spawn(function()
        while Viski.alive do
            pcall(function() murderer = Roles.Find("murderer"); sheriff = Roles.Find("sheriff") or Roles.Find("hero") end)
            task.wait(0.5)
        end
    end)
    -- the engine calls this every ~0.12s while stuck behind the murderer on a full bag
    local farmSilentSaved
    local function fireGunAt(target)
        local g = LP.Character and LP.Character:FindFirstChild("Gun")
        if not g then return end
        local s = Viski.Silent
        if s then
            if not farmSilentSaved then farmSilentSaved = { gun = s.gun } end
            s.gun, s.force = true, true
            task.delay(0.4, function()
                if farmSilentSaved then s.gun, s.force = farmSilentSaved.gun, false; farmSilentSaved = nil end
            end)
        end
        pcall(function() g:Activate() end)
    end
    pcall(function()
        NoirGenv().__NoirKnifeUtilityRuntime = { KillSheriff = function() if Viski.KillSheriff then Viski.KillSheriff() end end }
    end)

    -- ---------- grab gun (paste) ----------
    local autograb_on = false

    local grab_rs = rs
    local grab_round_mod = nil
    local function grab_has_role()
        if not grab_round_mod then
            local ok, m = pcall(function()
                return require(grab_rs:WaitForChild("Modules"):WaitForChild("CurrentRoundClient"))
            end)
            if ok and type(m) == "table" then grab_round_mod = m end
        end
        local d = grab_round_mod and grab_round_mod.PlayerData
        if type(d) ~= "table" then return false end
        local me = d[lp.Name]
        return me ~= nil and me.Role ~= nil and not me.Dead
    end

    local function has_knife()
        local char = lp.Character
        if char and char:FindFirstChild("Knife") then return true end
        local backpack = lp:FindFirstChildOfClass("Backpack")
        if backpack and backpack:FindFirstChild("Knife") then return true end
        return false
    end

    local function grab_gun(obj)
        if not autograb_on or has_knife() then return end
        if not grab_has_role() then return end
        local char = lp.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then return end
        if type(firetouchinterest) == "function" then
            pcall(firetouchinterest, root, obj, 0)
            pcall(firetouchinterest, root, obj, 1)
        else
            local prompt = obj:FindFirstChildOfClass("ProximityPrompt")
            if prompt and type(fireproximityprompt) == "function" then pcall(fireproximityprompt, prompt) end
        end
    end

    local function scan_guns()
        for _, obj in pairs(workspace:GetDescendants()) do
            if obj.Name == "GunDrop" and obj:IsA("BasePart") then
                grab_gun(obj)
            end
        end
    end

    local grab_desc_conn = nil

    local function grab_desc_added(obj)
        if obj.Name == "GunDrop" and obj:IsA("BasePart") then
            task.wait(0.1)
            grab_gun(obj)
        end
    end

    local function grab_desc_stop()
        if grab_desc_conn then
            pcall(function() grab_desc_conn:Disconnect() end)
            grab_desc_conn = nil
        end
    end

    -- ---------- farm engine (paste) ----------
    local autofarm_on = false
    local autoreset_on = false
    local autokill_on = false
    local autokillsheriff_on = false
    local tpAfterFarm_mode = NoirPersistence.GetValue("dropdowns", "autofarm::tp_mode", "None")
    if type(tpAfterFarm_mode) ~= "string" then tpAfterFarm_mode = "None" end
    local shootFull_on = false
    local flingSheriffFull_on = false
    local coins_done = false
    local saw_coins = false
    local farm_target = nil
    local nc_cache = {}
    local FARM_SPEED = 23
    local round_mod = nil
    local collected_ids = {}
    local collected_count = 0

    local farm_mode = "Basic"
    local avoid_murder = false
    local was_down = false
    local down_ref_y = nil
    local last_touch = 0
    local DOWN_DEPTH = 14
    local DOWN_RISE_XZ = 4
    local AVOID_DIST = 40
    local RISE_SAFE_DIST = 20

    getgenv().AUTOFARM_HOLD = false

    local function farm_hrp()
        local c = lp.Character
        return c and c:FindFirstChild("HumanoidRootPart")
    end

    -- ===== knife kills for autofarm (SNPWARE style: equip the knife themselves) =====
    local function farm_knife_tool()
        local function find(parent)
            if not parent then return nil end
            local named = parent:FindFirstChild("Knife")
            if named and named:IsA("Tool") then return named end
            for _, child in ipairs(parent:GetChildren()) do
                if child:IsA("Tool") and (child:FindFirstChild("KnifeStabbed", true) or child:FindFirstChild("HandleTouched", true)) then
                    return child
                end
            end
            return nil
        end
        local character = lp.Character
        local equipped = find(character)
        if equipped then return equipped end
        local backpack = lp:FindFirstChildOfClass("Backpack")
        local source = find(backpack)
        if not source and backpack and backpack:FindFirstChild("Toys") then source = find(backpack.Toys) end
        if source then
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if humanoid then pcall(function() humanoid:EquipTool(source) end) end
            return find(character) or source
        end
        return nil
    end

    local function farm_stab(knife, hrp)
        if not knife or not hrp then return false end
        local events = knife:FindFirstChild("Events")
        local stabbed = (events and events:FindFirstChild("KnifeStabbed")) or knife:FindFirstChild("KnifeStabbed", true)
        local touched = (events and events:FindFirstChild("HandleTouched")) or knife:FindFirstChild("HandleTouched", true)
        local handle = knife:FindFirstChild("Handle", true)
        if handle and type(firetouchinterest) == "function" then
            pcall(firetouchinterest, hrp, handle, 0)
            pcall(firetouchinterest, hrp, handle, 1)
        end
        if touched and touched:IsA("RemoteEvent") then pcall(touched.FireServer, touched, hrp) end
        if stabbed and stabbed:IsA("RemoteEvent") then pcall(stabbed.FireServer, stabbed) end
        return true
    end

    local function farm_kill_everyone()
        local knife = farm_knife_tool()
        if not knife then return 0 end
        local count = 0
        for _, plr in ipairs(players:GetPlayers()) do
            if plr ~= lp and not Viski.IsSafe(plr) then
                local character = plr.Character
                local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                local hrp = character and character:FindFirstChild("HumanoidRootPart")
                if hrp and humanoid and humanoid.Health > 0 then
                    farm_stab(knife, hrp)
                    count += 1
                end
            end
        end
        return count
    end

    local function farm_kill_sheriff()
        local knife = farm_knife_tool()
        if not knife then return false end
        for _, plr in ipairs(players:GetPlayers()) do
            if plr ~= lp and not Viski.IsSafe(plr) then
                local character = plr.Character
                local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                local hrp = character and character:FindFirstChild("HumanoidRootPart")
                local backpack = plr:FindFirstChildOfClass("Backpack")
                local gun = (character and character:FindFirstChild("Gun")) or (backpack and backpack:FindFirstChild("Gun"))
                if hrp and humanoid and humanoid.Health > 0 and gun then
                    farm_stab(knife, hrp)
                    return true
                end
            end
        end
        return false
    end

    local function farm_equip_gun()
        local character = lp.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not humanoid then return nil end
        local gun = character and character:FindFirstChild("Gun")
        if gun then return gun end
        local backpack = lp:FindFirstChildOfClass("Backpack")
        gun = backpack and backpack:FindFirstChild("Gun")
        if gun then pcall(function() humanoid:EquipTool(gun) end) end
        return gun
    end

    local function farm_tp_after()
        local keyword
        if tpAfterFarm_mode == "Map" then keyword = "spawn" end
        if tpAfterFarm_mode == "Lobby" then keyword = "lobby" end
        if tpAfterFarm_mode == "Secret" then keyword = "secret" end
        if not keyword then return false end
        local hrp = farm_hrp()
        if not hrp then return false end
        for _, obj in ipairs(workspace:GetDescendants()) do
            if (obj:IsA("BasePart") or obj:IsA("Model")) and string.find(string.lower(obj.Name), keyword, 1, true) then
                local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart")
                if part then
                    pcall(function() hrp.CFrame = CFrame.new(part.Position + Vector3.new(0, 3, 0)) end)
                    return true
                end
            end
        end
        return false
    end


    local function get_round_data()
        if not round_mod then
            local ok, m = pcall(function()
                return require(rs:WaitForChild("Modules"):WaitForChild("CurrentRoundClient"))
            end)
            if ok and type(m) == "table" then round_mod = m end
        end
        return round_mod and round_mod.PlayerData
    end

    local function can_farm()
        local char = lp.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return false end
        local d = get_round_data()
        if type(d) == "table" then
            local me = d[lp.Name]
            if not me or not me.Role or me.Dead then return false end
        end
        return true
    end

    local function coin_bags_full()
        local pg = lp:FindFirstChild("PlayerGui")
        local main = pg and pg:FindFirstChild("MainGUI")
        local gg = main and main:FindFirstChild("Game")
        local bags = gg and gg:FindFirstChild("CoinBags")
        local container = bags and bags:FindFirstChild("Container")
        if not container then return false end
        local any = false
        for _, v in ipairs(container:GetChildren()) do
            if v:IsA("Frame") and v.Visible then
                any = true
                local full = v:FindFirstChild("Full")
                if not (full and full.Visible) then
                    return false
                end
            end
        end
        return any
    end

    local function update_hold()
        getgenv().AUTOFARM_HOLD = autofarm_on and autokill_on and not coins_done
    end

    local function reset_farm_progress()
        collected_ids = {}
        collected_count = 0
        coins_done = false
        saw_coins = false
        farm_target = nil
        update_hold()
    end

    task.spawn(function()
        local ok, remote = pcall(function()
            return rs:WaitForChild("Remotes"):WaitForChild("Gameplay"):WaitForChild("CoinsStarted", 15)
        end)
        if ok and remote then
            remote.OnClientEvent:Connect(reset_farm_progress)
        end
    end)

    lp.CharacterAdded:Connect(function()
        reset_farm_progress()
    end)

    local function coin_available(v)
        return v and v.Parent and v:IsA("BasePart") and not v:GetAttribute("Collected") and not v:GetAttribute("Delete")
    end

    local function nearest_coin(pos, list)
        local best, bd = nil, math.huge
        for _, v in ipairs(list) do
            local d = (v.Position - pos).Magnitude
            if d < bd then bd = d best = v end
        end
        return best
    end

    local function set_farm_noclip(on)
        local char = lp.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if on then
            if not char then return end
            if hum then pcall(function() hum.PlatformStand = true end) end
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then
                    if nc_cache[p] == nil then nc_cache[p] = p.CanCollide end
                    p.CanCollide = false
                end
            end
        else
            if hum then pcall(function() hum.PlatformStand = false end) end
            for p, v in pairs(nc_cache) do
                if p and p.Parent then pcall(function() p.CanCollide = v end) end
            end
            nc_cache = {}
        end
    end

    local up_params = RaycastParams.new()
    up_params.FilterType = Enum.RaycastFilterType.Exclude
    up_params.IgnoreWater = true

    local function return_to_surface()
        local hrp = farm_hrp()
        if not hrp then return end
        local origin = hrp.Position
        up_params.FilterDescendantsInstances = { lp.Character }
        local res = workspace:Raycast(origin, Vector3.new(0, 400, 0), up_params)
        local y = res and (res.Position.Y + 5) or (down_ref_y and down_ref_y + 5 or nil)
        if not y then return end
        pcall(function()
            hrp.CFrame = CFrame.new(origin.X, y, origin.Z)
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
    end

    -- Coin Farm Mode (ported from raw): "CFrame" = stepped movement (original), "Tween" = TweenService to the coin
    local farm_move_style = "CFrame"
    local farm_tween, farm_tween_dest = nil, nil
    local function farm_tween_cancel()
        if farm_tween then pcall(function() farm_tween:Cancel() end) end
        farm_tween, farm_tween_dest = nil, nil
    end

    local function farm_release()
        farm_tween_cancel()
        if was_down then
            was_down = false
            return_to_surface()
        end
        set_farm_noclip(false)
    end

    local murder_hrp_cache, murder_hrp_t = nil, 0
    local function murderer_hrp()
        local now = os.clock()
        if now - murder_hrp_t < 0.25 then return murder_hrp_cache end
        murder_hrp_t = now
        murder_hrp_cache = nil
        local d = get_round_data()
        if type(d) == "table" then
            local me = d[lp.Name]
            if me and me.Role == "Murderer" then return nil end
            for name, info in pairs(d) do
                if type(info) == "table" and info.Role == "Murderer" and not info.Dead and name ~= lp.Name then
                    local pl = players:FindFirstChild(name)
                    local char = pl and pl.Character
                    local h = char and char:FindFirstChild("HumanoidRootPart")
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    if h and (not hum or hum.Health > 0) then murder_hrp_cache = h end
                    break
                end
            end
        end
        return murder_hrp_cache
    end

    local function flat_dist(a, b)
        return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
    end

    local function pick_coin(pos, list, mpos)
        if not (avoid_murder and mpos) then
            return nearest_coin(pos, list)
        end
        local safe, sd = nil, math.huge
        local far, fd = nil, -1
        for _, v in ipairs(list) do
            local md = flat_dist(v.Position, mpos)
            if md > fd then fd = md far = v end
            if md >= AVOID_DIST then
                local d = (v.Position - pos).Magnitude
                if d < sd then sd = d safe = v end
            end
        end
        if safe then return safe end
        if far and fd >= AVOID_DIST * 0.6 then return far end
        return nil
    end

    local function coin_ok_now(v, mpos)
        if not coin_available(v) then return false end
        if avoid_murder and mpos and flat_dist(v.Position, mpos) < AVOID_DIST * 0.6 then return false end
        return true
    end

    local function avoid_steer(cur, dest, mpos)
        if not (avoid_murder and mpos) then return dest end
        local dm = flat_dist(cur, mpos)
        if dm >= AVOID_DIST then return dest end
        local away = Vector3.new(cur.X - mpos.X, 0, cur.Z - mpos.Z)
        if away.Magnitude < 0.1 then away = Vector3.new(1, 0, 0) end
        away = away.Unit
        local want = Vector3.new(dest.X - cur.X, 0, dest.Z - cur.Z)
        local mag = want.Magnitude
        if mag < 0.1 then return dest end
        local weight = 1 + (1 - dm / AVOID_DIST) * 2
        local blend = (want.Unit + away * weight)
        if blend.Magnitude < 0.1 then blend = away else blend = blend.Unit end
        local np = cur + blend * mag
        return Vector3.new(np.X, dest.Y, np.Z)
    end

    local function touch_targets(coin)
        local list = {}
        local seen = {}
        local function add(p)
            if p and not seen[p] and p:IsA("BasePart") and p:FindFirstChildOfClass("TouchTransmitter") then
                seen[p] = true
                list[#list + 1] = p
            end
        end
        add(coin)
        for _, v in ipairs(coin:GetChildren()) do add(v) end
        local par = coin.Parent
        if par then
            if par:IsA("BasePart") then add(par) end
            for _, v in ipairs(par:GetChildren()) do add(v) end
        end
        if #list == 0 then list[1] = coin end
        return list
    end

    local function fire_touch(coin)
        if type(firetouchinterest) ~= "function" then return end
        if not coin or not coin.Parent then return end
        local now = os.clock()
        if now - last_touch < 0.05 then return end
        last_touch = now
        local hrp = farm_hrp()
        if not hrp then return end
        for _, p in ipairs(touch_targets(coin)) do
            pcall(firetouchinterest, hrp, p, 0)
            pcall(firetouchinterest, hrp, p, 1)
        end
    end

    local function farm_move(hrp, dest, dt)
        local dir = dest - hrp.Position
        local dist = dir.Magnitude
        if farm_move_style == "Tween" then
            if farm_mode == "Down" then was_down = true end
            if dist > 0.1 and (not farm_tween or not farm_tween_dest or (farm_tween_dest - dest).Magnitude > 1) then
                farm_tween_cancel()
                local rot = farm_mode == "Down" and CFrame.Angles(-math.pi * 0.5, 0, 0) or CFrame.new()
                local tw2 = TweenService:Create(hrp, TweenInfo.new(math.max(dist / math.max(1, FARM_SPEED), 0.03), Enum.EasingStyle.Linear),
                    { CFrame = CFrame.new(dest) * rot })
                farm_tween, farm_tween_dest = tw2, dest
                pcall(function()
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                end)
                tw2:Play()
            end
            return
        end
        farm_tween_cancel()
        local np = dest
        if dist > 0.1 then
            np = hrp.Position + dir.Unit * math.min(FARM_SPEED * dt, dist)
        end
        local cf = CFrame.new(np)
        if farm_mode == "Down" then
            cf = cf * CFrame.Angles(-math.pi * 0.5, 0, 0)
            was_down = true
        end
        pcall(function()
            hrp.CFrame = cf
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
    end

    local farm_conn = run.Stepped:Connect(function(_, dt)
        if not autofarm_on then return end
        if not can_farm() then
            farm_target = nil
            was_down = false
            set_farm_noclip(false)
            return
        end
        local hrp = farm_hrp()
        if not hrp then return end

        local list = {}
        for _, v in ipairs(cs:GetTagged("CoinVisual")) do
            if v and v.Parent and v:IsA("BasePart") then
                if v:GetAttribute("Collected") then
                    local id = v:GetAttribute("CoinID")
                    if id and not collected_ids[id] then
                        collected_ids[id] = true
                        collected_count = collected_count + 1
                    end
                elseif not v:GetAttribute("Delete") then
                    list[#list + 1] = v
                end
            end
        end

        local function finish()
            farm_target = nil
            farm_release()
            if not coins_done then
                coins_done = true
                update_hold()
                if tpAfterFarm_mode ~= "None" then
                    task.spawn(function()
                        task.wait(0.4)
                        pcall(farm_tp_after)
                    end)
                end
                if autoreset_on then
                    local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
                    if hum then pcall(function() hum.Health = 0 end) end
                end
            end
        end

        if saw_coins and coin_bags_full() then
            finish()
            return
        end

        if #list > 0 then
            saw_coins = true
            if coins_done then coins_done = false update_hold() end

            local mhrp = avoid_murder and murderer_hrp() or nil
            local mpos = mhrp and mhrp.Position or nil

            if not coin_ok_now(farm_target, mpos) then
                farm_target = pick_coin(hrp.Position, list, mpos)
            end

            if farm_target then
                set_farm_noclip(true)
                local cpos = farm_target.Position
                down_ref_y = cpos.Y
                local dest = cpos

                if farm_mode == "Down" then
                    local xz = flat_dist(hrp.Position, cpos)
                    local safe_to_rise = (not mpos) or flat_dist(hrp.Position, mpos) > RISE_SAFE_DIST
                    if xz <= DOWN_RISE_XZ and safe_to_rise then
                        dest = cpos
                        fire_touch(farm_target)
                    else
                        dest = Vector3.new(cpos.X, cpos.Y - DOWN_DEPTH, cpos.Z)
                    end
                elseif (cpos - hrp.Position).Magnitude <= 6 then
                    fire_touch(farm_target)
                end

                dest = avoid_steer(hrp.Position, dest, mpos)
                farm_move(hrp, dest, dt)
            elseif mpos then
                set_farm_noclip(true)
                local away = Vector3.new(hrp.Position.X - mpos.X, 0, hrp.Position.Z - mpos.Z)
                if away.Magnitude < 0.1 then away = Vector3.new(1, 0, 0) end
                away = away.Unit
                local y = hrp.Position.Y
                if farm_mode == "Down" and down_ref_y then y = down_ref_y - DOWN_DEPTH end
                farm_move(hrp, hrp.Position + away * 40 + Vector3.new(0, y - hrp.Position.Y, 0), dt)
            end
        else
            farm_target = nil
            farm_release()
            if saw_coins and not coins_done and collected_count > 0 then
                finish()
            end
        end
    end)

    -- auto kill executor: the paste's kill modules honor getgenv().AUTOFARM_HOLD
    -- (paused while coins remain, released when bags are full). This mirrors that:
    -- when the hold drops and coins are done, clear the round as the Murderer.
    task.spawn(function()
        while Viski.alive do
            task.wait(0.25)
            if not (autofarm_on and (autokill_on or autokillsheriff_on)) then continue end
            if getgenv().AUTOFARM_HOLD then continue end
            if not coins_done then continue end
            local my_root = farm_hrp()
            if not my_root then continue end
            local knife = autokill_on and farm_knife_tool() or nil
            if autokill_on and knife then
                -- kill everyone in the full bag: knife out, stab every player (no teleport)
                for _, plr in ipairs(players:GetPlayers()) do
                    if plr ~= lp and not Viski.IsSafe(plr) then
                        local tc = plr.Character
                        local hum = tc and tc:FindFirstChildOfClass("Humanoid")
                        local part = tc and (tc:FindFirstChild("HumanoidRootPart") or tc:FindFirstChild("Head"))
                        if hum and hum.Health > 0 and part then
                            farm_stab(knife, part)
                        end
                    end
                end
            end
            if autokillsheriff_on then
                -- reuse the Knife Silent Aim killer (it equips the knife and stabs the sheriff)
                pcall(function()
                    local runtime = NoirGenv().__NoirKnifeUtilityRuntime
                    if type(runtime) == "table" and type(runtime.KillSheriff) == "function" then
                        runtime:KillSheriff()
                    end
                end)
            end
        end
    end)

    -- Autofarm: shoot murder on full bag + auto fling sheriff when innocent for gun
    -- Expose flags for external access
    pcall(function() NoirGenv().__ShootFull = shootFull_on; NoirGenv().__FlingSheriffFull = flingSheriffFull_on end)
    -- Fling helper for autofarm — uses proper Noir fling from Part2 (no stretch)
    local function autofarmFlingTarget(targetPlr)
        if not targetPlr or not targetPlr.Parent then return false end
        local ok = false
        pcall(function()
            if NoirGenv().__NoirFling and typeof(NoirGenv().__NoirFling)=="function" then
                local res = NoirGenv().__NoirFling(targetPlr)
                ok = res ~= false
            elseif getgenv().__NoirFling and typeof(getgenv().__NoirFling)=="function" then
                local res = getgenv().__NoirFling(targetPlr)
                ok = res ~= false
            end
        end)
        return ok
    end

    -- ===== "bang"-режим: цепляемся мардеру за спину и едем вместе с ним =====
    -- Раньше тут был цикл «телепорт к цели -> выстрел -> телепорт назад»: персонажа
    -- мотало туда-сюда и он падал. Теперь один раз запоминаем точку, откуда
    -- телепортировало, прилипаем сзади и держимся, а возвращаемся только когда
    -- цель потеряна (мертва / раунд кончился / тоггл выключен).
    task.spawn(function()
        local attached, originCF = false, nil
        local lastSeen, lastShot, lastEquip = 0, 0, 0
        while Viski.alive do
            task.wait(0.03)   -- ~33 Гц: прилипание без дёрганья
            local active = shootFull_on and autofarm_on and coins_done and not getgenv().AUTOFARM_HOLD
            if active then
                local hasGun = false
                pcall(function()
                    local ch = lp.Character
                    local bp = lp:FindFirstChildOfClass("Backpack")
                    hasGun = (ch and ch:FindFirstChild("Gun") ~= nil) or (bp and bp:FindFirstChild("Gun") ~= nil)
                end)
                active = hasGun
            end
            local target = nil
            if active then
                target = murderer
                if not target and type(findByKnife) == "function" then
                    local okFind, found = pcall(findByKnife)
                    if okFind then target = found end
                end
                if not target and roleCache then
                    pcall(function()
                        for uid, role in pairs(roleCache) do
                            if role == "murderer" then
                                local pl = players:FindFirstChild(tostring(uid)) or players:GetPlayerByUserId(tonumber(uid) or 0)
                                if pl then target = pl break end
                            end
                        end
                    end)
                end
            end
            local my_root = farm_hrp()
            local my_hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
            local target_root, target_hum
            if target and target.Parent and target.Character then
                target_root = target.Character:FindFirstChild("HumanoidRootPart")
                target_hum = target.Character:FindFirstChildOfClass("Humanoid")
            end
            local stuck = active and my_root and my_hum and my_hum.Health > 0
                and target_root and target_hum and target_hum.Health > 0

            if stuck then
                lastSeen = os.clock()
                if not attached then
                    attached = true
                    originCF = my_root.CFrame   -- точка, откуда телепортировало
                    lastShot = 0
                    lastEquip = 0
                end
                -- держимся в системе координат цели: +Z = за спиной, +Y = повыше
                pcall(function()
                    my_root.CFrame = target_root.CFrame * CFrame.new(0, 1.6, 3.6)
                    my_root.AssemblyLinearVelocity = Vector3.zero
                    my_root.AssemblyAngularVelocity = Vector3.zero
                end)
                local now = os.clock()
                if now - lastEquip > 0.8 then
                    lastEquip = now
                    pcall(farm_equip_gun)
                end
                if now - lastShot > 0.12 then
                    lastShot = now
                    pcall(function() if fireGunAt then fireGunAt(target, true) end end)
                end
            elseif attached and (not active or os.clock() - lastSeen > 0.7) then
                attached = false
                -- один раз, в самом конце: назад на точку, откуда телепортировало
                if originCF and my_root and my_root.Parent then
                    pcall(function()
                        local rotation = originCF - originCF.Position
                        local landing = originCF
                        local down = RaycastParams.new()
                        down.FilterType = Enum.RaycastFilterType.Exclude
                        down.FilterDescendantsInstances = { lp.Character }
                        down.IgnoreWater = true
                        local hit = workspace:Raycast(originCF.Position + Vector3.new(0, 5, 0), Vector3.new(0, -80, 0), down)
                        if hit then landing = CFrame.new(hit.Position + Vector3.new(0, 3.4, 0)) * rotation end
                        my_root.CFrame = landing
                        my_root.AssemblyLinearVelocity = Vector3.zero
                        my_root.AssemblyAngularVelocity = Vector3.zero
                    end)
                end
                pcall(function() set_farm_noclip(false) end)
                originCF = nil
            end
        end
    end)

    task.spawn(function()
        while Viski.alive do
            task.wait(0.9)
            if not (flingSheriffFull_on and autofarm_on and coins_done) then continue end
            if getgenv().AUTOFARM_HOLD then continue end
            local d = get_round_data and get_round_data() or nil
            local me = type(d)=="table" and d[lp.Name] or nil
            local isInnocent = false
            if me and me.Role then
                local r = string.lower(tostring(me.Role))
                isInnocent = r:find("innocent")~=nil and not r:find("murder") and not r:find("sheriff") and not r:find("hero")
            else
                -- fallback via roleCache
                pcall(function() isInnocent = (roleCache[lp.UserId]=="innocent") end)
            end
            if not isInnocent then continue end
            -- we are innocent, find sheriff with gun
            local sh = sheriff or findByGun and findByGun() or nil
            if not sh then
                pcall(function()
                    if roleCache then
                        for uid, role in pairs(roleCache) do
                            if role=="sheriff" then
                                local pl = players:GetPlayerByUserId(tonumber(uid) or 0) or players:FindFirstChild(tostring(uid))
                                if pl then sh=pl end
                            end
                        end
                    end
                end)
            end
            if not sh or sh==lp then continue end
            local tChar = sh.Character
            local hasGun = false
            pcall(function() hasGun = tChar and tChar:FindFirstChild("Gun") ~= nil end)
            if not hasGun then
                pcall(function() hasGun = sh:FindFirstChild("Backpack") and sh.Backpack:FindFirstChild("Gun") ~= nil end)
            end
            if not hasGun then continue end
            local myGun = false
            pcall(function() myGun = lp.Character and lp.Character:FindFirstChild("Gun") ~= nil end)
            if myGun then continue end -- already have gun
            -- fling sheriff
            pcall(function() autofarmFlingTarget(sh) end)
            task.wait(3.5)
        end
    end)


    -- ---------- UI ----------
    FarmTab:Section("Auto Farm")
    Viski.PToggle(FarmTab, "Auto Farm", false, function(v)
        autofarm_on = v
        reset_farm_progress()
        if not v then farm_release() end
    end)
    FarmTab:Selector("Farm Type", { "Basic", "Down" }, "Basic", function(v)
        farm_mode = v
        farm_target = nil
        if farm_mode == "Basic" and was_down then
            was_down = false
            return_to_surface()
        end
    end)
    FarmTab:Toggle("Murder Check", false, function(v) avoid_murder = v; farm_target = nil end)
    FarmTab:Toggle("Auto Reset", false, function(v) autoreset_on = v end)
    FarmTab:Toggle("Auto Kill Everyone On Full Bag", false, function(v) autokill_on = v; update_hold() end)
    FarmTab:Toggle("Auto Kill Sheriff (Farm)", false, function(v) autokillsheriff_on = v end)
    FarmTab:Selector("TP After Farm", { "None", "Map", "Lobby", "Secret" }, tpAfterFarm_mode, function(v)
        tpAfterFarm_mode = v
        NoirPersistence.SetValue(nil, nil, v)
    end)
    FarmTab:Slider("Farm Speed", 5, 60, FARM_SPEED, 1, function(v) FARM_SPEED = v end)
    FarmTab:Toggle("Shoot Murder On Full Bag", false, function(v)
        shootFull_on = v
        pcall(function() NoirGenv().__ShootFull = v end)
    end)
    FarmTab:Toggle("Auto Fling Sheriff On Full Bag", false, function(v)
        flingSheriffFull_on = v
        pcall(function() NoirGenv().__FlingSheriffFull = v end)
    end)
    -- =====================================================================
    -- AUTO FARM EXTRAS  (ported from raw.txt "Farm" tab, only what Viski did not have)
    -- Skipped on purpose, Viski already has them: Auto Prestige, Coin Farm toggle (= Auto Farm),
    -- Coin Farm Speed (= Farm Speed), Coin Farm Position Normal/Under (= Farm Type Basic/Down),
    -- End Round on full bag (= the three "On Full Bag" toggles).
    -- =====================================================================
    do
        local FX = {
            claim_on = true,
            sessionStart = 0, bagMax = nil, bagCur = nil, conns = {}, ownedLabel = nil,
            endRound = false, xpFarm = false, deathPending = false, wasDead = false, lastFling = 0, deathTries = 0, deathSince = 0,
            hopTimerOn = true,
            totalCoins = 0, totalXP = 0, lastCount = 0, lastXP = nil, wasOn = false,
            profile = nil, profileAt = 0, levelModule = nil,
            hopRunning = false, hopStart = 0, hopPhase = nil,
            lowHop = false, hopThreshold = 4, hopMinutes = 15, antiBot = false,
            botSamples = {}, failedJobs = {},
            blackOn = false, blackGui = nil, blackLabels = nil,
            eb = { boxes = {}, selBox = nil, selCur = nil, auto = false, busy = false, gen = 0, shop = nil, prof = nil },
            -- UNKNOWN: the URL Viski2029.lua is loaded from. raw re-executes itself after a server hop through
            -- queue_on_teleport; paste the raw link of this script here to enable that. While empty, a short-lived
            -- resume flag file is still written, so Auto Farm turns itself back on when the script is auto-executed.
            REEXEC_URL = "",
        }
        FX.TS = game:GetService("TeleportService")
        FX.RESUME_FILE = SAVE_DIR .. "/farm_resume.txt"
        -- used by the Snipe tab (bot detection, round detection, re-execute URL)
        Viski.CountBots = function() return FX.countBots() end
        Viski.InRound = function() return FX.inRound() end
        Viski.GetReexecUrl = function() return FX.REEXEC_URL end

        -- ---------- small helpers ----------
        function FX.httpReq()
            if type(request) == "function" then return request end
            if type(http_request) == "function" then return http_request end
            if type(syn) == "table" and type(syn.request) == "function" then return syn.request end
            if type(fluxus) == "table" and type(fluxus.request) == "function" then return fluxus.request end
            return nil
        end
        function FX.fmtDur(sec)
            sec = math.max(0, math.floor(tonumber(sec) or 0))
            return string.format("%02d:%02d:%02d", math.floor(sec / 3600), math.floor(sec / 60) % 60, sec % 60)
        end
        function FX.commas(n)
            local s = tostring(math.max(0, math.floor(tonumber(n) or 0)))
            local r = s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
            return r
        end
        function FX.role()
            local d = get_round_data()
            local me = type(d) == "table" and d[lp.Name] or nil
            if me and me.Role then return tostring(me.Role) end
            return "Unknown"
        end
        function FX.inRound()
            local d = get_round_data()
            local me = type(d) == "table" and d[lp.Name] or nil
            return me ~= nil and me.Role ~= nil
        end
        function FX.status()
            if FX.hopRunning then return FX.hopPhase or "Server hopping" end
            if not autofarm_on then return "Disabled" end
            if not FX.inRound() then return "Waiting for round" end
            if not can_farm() then return "Dead, waiting" end
            if coins_done then return "Coin bag full" end
            if farm_target then return "Farming" end
            return "Searching for coins"
        end

        -- ---------- profile / XP (same source raw uses: Remotes.Inventory.GetProfileData, Modules.ProfileData, Modules.LevelModule) ----------
        function FX.getData(force)
            local now = os.clock()
            if force or not FX.profile or now - FX.profileAt >= 3 then
                local remotes = rs:FindFirstChild("Remotes")
                remotes = remotes and remotes:FindFirstChild("Inventory")
                local rf = remotes and remotes:FindFirstChild("GetProfileData")
                if rf and rf:IsA("RemoteFunction") then
                    local ok, prof = pcall(function() return rf:InvokeServer(lp.Name) end)
                    if ok and type(prof) == "table" then FX.profile = prof; FX.profileAt = now end
                end
            end
            if not FX.profile then
                local ok, prof = pcall(function() return require(rs.Modules.ProfileData) end)
                if ok and type(prof) == "table" then FX.profile = prof; FX.profileAt = now end
            end
            if not FX.levelModule then
                local ok, lm = pcall(function() return require(rs.Modules.LevelModule) end)
                if ok and type(lm) == "table" then FX.levelModule = lm end
            end
            return FX.profile, FX.levelModule
        end
        function FX.curXP()
            local prof = FX.getData(false)
            local n = type(prof) == "table" and tonumber(prof.NewXP) or nil
            return n and math.max(0, math.floor(n)) or nil
        end

        -- ---------- auto claim rewards ----------
        function FX.fireButton(btn)
            if not btn or not btn:IsA("GuiButton") then return false end
            local fired = false
            if type(firesignal) == "function" then
                for _, sig in ipairs({ btn.Activated, btn.MouseButton1Click }) do
                    if sig and pcall(firesignal, sig) then fired = true end
                end
                if fired then return true end
            end
            if type(getconnections) == "function" then
                for _, sig in ipairs({ btn.Activated, btn.MouseButton1Click }) do
                    if sig then
                        local okc, cons = pcall(getconnections, sig)
                        if okc and type(cons) == "table" then
                            for _, con in ipairs(cons) do
                                local ok = pcall(function()
                                    if type(con.Fire) == "function" then con:Fire()
                                    elseif type(con.Function) == "function" then con.Function() end
                                end)
                                fired = fired or ok
                            end
                        end
                    end
                end
            end
            return fired
        end
        function FX.claimCheck()
            local pg = lp:FindFirstChild("PlayerGui")
            if not pg then return false end
            local claimed = false
            local cross = pg:FindFirstChild("CrossPlatform")
            local newItem = cross and cross:FindFirstChild("NewItem")
            local medium = newItem and newItem:FindFirstChild("Medium")
            if medium and medium.Visible then
                local container = medium:FindFirstChild("Container")
                local claimBtn = container and container:FindFirstChild("Claim")
                local attempts = 0
                while medium.Visible and claimBtn and attempts < 10 do
                    attempts += 1
                    if FX.fireButton(claimBtn) then claimed = true end
                    task.wait(0.1)
                end
            end
            local mainGui = pg:FindFirstChild("MainGUI")
            local gameFrame = mainGui and mainGui:FindFirstChild("Game")
            local legacy = gameFrame and gameFrame:FindFirstChild("NewItem")
            if legacy and legacy.Visible then
                local container = legacy:FindFirstChild("Container")
                local claimBtn = container and container:FindFirstChild("Claim")
                if claimBtn and FX.fireButton(claimBtn) then claimed = true end
            end
            return claimed
        end
        task.spawn(function()
            while Viski.alive do
                if FX.claim_on then pcall(FX.claimCheck) end
                task.wait(0.5)
            end
        end)

        -- ---------- black screen (stats overlay, only while farming inside a round) ----------
        function FX.destroyBlack()
            if FX.blackGui then pcall(function() FX.blackGui:Destroy() end) end
            FX.blackGui, FX.blackLabels = nil, nil
        end
        function FX.buildBlack()
            FX.destroyBlack()
            local sg = Instance.new("ScreenGui")
            sg.Name = "ViskiFarmBlackScreen"
            sg.IgnoreGuiInset = true
            sg.ResetOnSpawn = false
            sg.DisplayOrder = 49 -- the Viski menu is 50, so the menu stays usable on top of the black screen
            sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            local cover = Instance.new("TextButton")
            cover.Name = "Cover"
            cover.Size = UDim2.fromScale(1, 1)
            cover.BackgroundColor3 = Color3.new(0, 0, 0)
            cover.BorderSizePixel = 0
            cover.AutoButtonColor = false
            cover.Text = ""
            cover.Parent = sg
            local card = Instance.new("Frame")
            card.AnchorPoint = Vector2.new(0.5, 0.5)
            card.Position = UDim2.fromScale(0.5, 0.5)
            card.Size = UDim2.fromOffset(330, 396)
            card.BackgroundColor3 = Color3.fromRGB(10, 10, 13)
            card.BorderSizePixel = 0
            card.Parent = cover
            local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 18); cc.Parent = card
            local cs2 = Instance.new("UIStroke"); cs2.Color = Color3.fromRGB(116, 166, 139); cs2.Transparency = 0.3; cs2.Parent = card
            local title = Instance.new("TextLabel")
            title.BackgroundTransparency = 1
            title.Position = UDim2.fromOffset(18, 12)
            title.Size = UDim2.new(1, -36, 0, 28)
            title.Font = Enum.Font.GothamBold
            title.TextSize = 18
            title.TextColor3 = Color3.fromRGB(255, 205, 92)
            title.TextXAlignment = Enum.TextXAlignment.Left
            title.Text = "Viski  |  Auto Farm"
            title.Parent = card
            local rows = {
                { "status", "Status" }, { "role", "Role" }, { "bag", "Coin Bag" }, { "level", "Level" },
                { "prestige", "Prestige" }, { "earnedXP", "Earned XP" }, { "collected", "Collected Coins" }, { "owned", "Total Coins" },
                { "session", "Session" },
            }
            local labels = {}
            for i, r in ipairs(rows) do
                local y = 52 + (i - 1) * 33
                local nameL = Instance.new("TextLabel")
                nameL.BackgroundTransparency = 1
                nameL.Position = UDim2.fromOffset(18, y)
                nameL.Size = UDim2.fromOffset(140, 26)
                nameL.Font = Enum.Font.GothamMedium
                nameL.TextSize = 14
                nameL.TextColor3 = Color3.fromRGB(170, 190, 180)
                nameL.TextXAlignment = Enum.TextXAlignment.Left
                nameL.Text = r[2]
                nameL.Parent = card
                local valL = Instance.new("TextLabel")
                valL.BackgroundTransparency = 1
                valL.Position = UDim2.fromOffset(150, y)
                valL.Size = UDim2.new(1, -168, 0, 26)
                valL.Font = Enum.Font.GothamBold
                valL.TextSize = 14
                valL.TextColor3 = Color3.fromRGB(246, 250, 252)
                valL.TextXAlignment = Enum.TextXAlignment.Right
                valL.Text = "-"
                valL.Parent = card
                labels[r[1]] = valL
            end
            local track = Instance.new("Frame")
            track.Position = UDim2.fromOffset(18, 52 + #rows * 33 + 8)
            track.Size = UDim2.new(1, -36, 0, 10)
            track.BackgroundColor3 = Color3.fromRGB(30, 34, 38)
            track.BorderSizePixel = 0
            track.Parent = card
            local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(0, 5); tc.Parent = track
            local fill = Instance.new("Frame")
            fill.Size = UDim2.fromScale(0, 1)
            fill.BackgroundColor3 = Color3.fromRGB(116, 166, 139)
            fill.BorderSizePixel = 0
            fill.Parent = track
            local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(0, 5); fc.Parent = fill
            labels.progress = fill
            local parent
            if type(gethui) == "function" then
                local okh, h = pcall(gethui)
                if okh and h then parent = h end
            end
            sg.Parent = parent or CoreGui
            FX.blackGui, FX.blackLabels = sg, labels
        end
        function FX.refreshBlack(role)
            if not (FX.blackOn and autofarm_on and FX.inRound()) then
                if FX.blackGui then FX.destroyBlack() end
                return
            end
            if not FX.blackGui or not FX.blackGui.Parent then FX.buildBlack() end
            local L = FX.blackLabels
            if not L then return end
            local prof, lm = FX.profile, FX.levelModule
            local xp = type(prof) == "table" and tonumber(prof.NewXP) or 0
            local level = 1
            if type(lm) == "table" and type(lm.GetLevel) == "function" then
                local ok, res = pcall(lm.GetLevel, xp)
                if ok and tonumber(res) then level = math.max(1, math.floor(tonumber(res))) end
            end
            local prestige = math.max(tonumber(lp:GetAttribute("Prestige")) or 0, type(prof) == "table" and tonumber(prof.Prestige) or 0)
            local sess = FX.sessionStart > 0 and math.max(0, os.clock() - FX.sessionStart) or 0
            local vals = {
                status = FX.status(), role = role, level = tostring(level),
                bag = FX.bagMax and (tostring(FX.bagCur or collected_count) .. " / " .. tostring(FX.bagMax)) or tostring(FX.bagCur or collected_count),
                owned = (function() local n = FX.ownedCoins(); return n and FX.commas(n) or "-" end)(),
                prestige = tostring(prestige), earnedXP = FX.commas(FX.totalXP) .. " XP", collected = FX.commas(FX.totalCoins),
                session = string.format("%02d:%02d", math.floor(sess / 60), math.floor(sess % 60)),
            }
            for k, v in pairs(vals) do
                if L[k] and L[k].Text ~= v then L[k].Text = v end
            end
            if L.progress then
                local cur = FX.bagCur or collected_count
                local a = FX.bagMax and FX.bagMax > 0 and math.clamp(cur / FX.bagMax, 0, 1) or 0
                L.progress.Size = UDim2.fromScale(a, 1)
            end
        end
        function FX.refresh()
            local role = FX.role()
            local txt = "Status: " .. FX.status() .. "\nTotal Collected Coins: " .. tostring(FX.totalCoins)
                .. "\nTotal Earned XP: " .. tostring(FX.totalXP) .. "\nRole: " .. role
            if FX.statsLbl and FX.lastStats ~= txt then FX.lastStats = txt; FX.statsLbl:Set(txt) end
            FX.refreshBlack(role)
        end

        -- ---------- server hop (low players / anti bot / timer) ----------
        function FX.fetchServers(excluded, pages)
            local list, cursor = {}, nil
            pages = math.clamp(math.floor(tonumber(pages) or 2), 1, 3)
            for _ = 1, pages do
                local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Desc&excludeFullGames=true&limit=100%s",
                    game.PlaceId, cursor and ("&cursor=" .. HttpService:UrlEncode(cursor)) or "")
                local body
                local req = FX.httpReq()
                if req then
                    local ok, res = pcall(req, { Url = url, Method = "GET", Headers = { Accept = "application/json" } })
                    if ok and type(res) == "table" then
                        local code = tonumber(res.StatusCode or res.Status)
                        if not code or (code >= 200 and code < 300) then body = res.Body or res.body end
                    end
                end
                if type(body) ~= "string" or body == "" then
                    local ok, res = pcall(game.HttpGet, game, url)
                    if ok and type(res) == "string" then body = res end
                end
                local more = false
                local okj, data = pcall(HttpService.JSONDecode, HttpService, body or "")
                if okj and type(data) == "table" and type(data.data) == "table" then
                    for _, sv in ipairs(data.data) do
                        if type(sv) == "table" then
                            local id = tostring(sv.id or "")
                            local playing = tonumber(sv.playing) or 0
                            local maxp = tonumber(sv.maxPlayers) or 0
                            if id ~= "" and id ~= tostring(game.JobId) and not excluded[id] and maxp > playing then
                                list[#list + 1] = { id = id, playing = playing, safe = maxp - playing >= 2, r = math.random() }
                            end
                        end
                    end
                    if type(data.nextPageCursor) == "string" and data.nextPageCursor ~= "" then cursor = data.nextPageCursor; more = true end
                end
                if not more then break end
            end
            table.sort(list, function(a, b)
                if a.safe ~= b.safe then return a.safe end
                if a.playing ~= b.playing then return a.playing > b.playing end
                return a.r < b.r
            end)
            return list
        end
        function FX.tryTeleport(placeId, jobId, timeout)
            local done, success = false, false
            local ev = Instance.new("BindableEvent")
            local function finish(ok)
                if done then return end
                done = true; success = ok == true
                ev:Fire()
            end
            local conns = {
                lp.OnTeleport:Connect(function(state)
                    if state == Enum.TeleportState.Started or state == Enum.TeleportState.WaitingForServer or state == Enum.TeleportState.InProgress then
                        finish(true)
                    elseif state == Enum.TeleportState.Failed then
                        finish(false)
                    end
                end),
                FX.TS.TeleportInitFailed:Connect(function(plr) if plr == lp then finish(false) end end),
            }
            task.delay(math.max(3, tonumber(timeout) or 8), function() finish(false) end)
            if not pcall(function()
                if type(jobId) == "string" and jobId ~= "" then FX.TS:TeleportToPlaceInstance(placeId, jobId, lp)
                else FX.TS:Teleport(placeId, lp) end
            end) then finish(false) end
            if not done then ev.Event:Wait() end
            for _, c in ipairs(conns) do if c.Connected then c:Disconnect() end end
            ev:Destroy()
            return success
        end
        function FX.queueResume()
            pcall(function()
                if type(writefile) == "function" then
                    if type(isfolder) == "function" and not isfolder(SAVE_DIR) and type(makefolder) == "function" then makefolder(SAVE_DIR) end
                    writefile(FX.RESUME_FILE, tostring(os.time()))
                end
            end)
            local q = (type(queue_on_teleport) == "function" and queue_on_teleport) or (type(queueonteleport) == "function" and queueonteleport)
                or (type(syn) == "table" and (syn.queue_on_teleport or syn.queueonteleport))
                or (type(fluxus) == "table" and (fluxus.queue_on_teleport or fluxus.queueonteleport))
            if type(q) == "function" and FX.REEXEC_URL ~= "" then
                pcall(q, string.format("if not game:IsLoaded() then game.Loaded:Wait() end; loadstring(game:HttpGet(%q))()", FX.REEXEC_URL))
            end
        end
        function FX.doHop(reason, phase, stillWanted, maxTry, pause, pages)
            if FX.hopRunning or not autofarm_on then return false end
            FX.hopRunning, FX.hopStart, FX.hopPhase = true, os.clock(), phase
            task.spawn(function()
                FX.queueResume()
                local list = FX.fetchServers(FX.failedJobs, pages)
                local function landed()
                    local job = game.JobId
                    task.delay(15, function()
                        if game.JobId == job then FX.hopRunning = false; FX.hopPhase = nil; FX.hopStart = os.clock() end
                    end)
                end
                for i = 1, math.min(#list, maxTry) do
                    if not Viski.alive or not autofarm_on or not stillWanted() then FX.hopRunning = false; FX.hopPhase = nil; return end
                    local id = list[i].id
                    FX.failedJobs[id] = true
                    if FX.tryTeleport(game.PlaceId, id, 7) then landed(); return end
                    task.wait(pause)
                end
                if Viski.alive and autofarm_on and stillWanted() and FX.tryTeleport(game.PlaceId, nil, 8) then landed(); return end
                FX.hopRunning = false; FX.hopPhase = nil; FX.hopStart = os.clock()
            end)
            return true
        end
        function FX.countBots()
            local lb = lp:FindFirstChildOfClass("PlayerGui")
            lb = lb and lb:FindFirstChild("MainGUI")
            lb = lb and lb:FindFirstChild("Game")
            lb = lb and lb:FindFirstChild("Leaderboard")
            lb = lb and lb:FindFirstChild("Container")
            local roman = { I = 1, II = 2, III = 3, IV = 4, V = 5, VI = 6, VII = 7, VIII = 8, IX = 9, X = 10 }
            local samples = FX.botSamples
            local now = os.clock()
            local count = 0
            for _, pl in ipairs(players:GetPlayers()) do
                if pl ~= lp then
                    local lvl = tonumber(pl:GetAttribute("Level"))
                    local pres = tonumber(pl:GetAttribute("Prestige"))
                    if lvl == nil or pres == nil then
                        local entry = lb and lb:FindFirstChild(pl.Name)
                        entry = entry and entry:FindFirstChild("Level")
                        local lvlLabel = entry and entry:FindFirstChild("Level")
                        local presLabel = entry and entry:FindFirstChild("Prestige")
                        if lvl == nil and lvlLabel and lvlLabel:IsA("TextLabel") then lvl = tonumber(tostring(lvlLabel.Text):match("%d+")) end
                        if pres == nil and presLabel and presLabel:IsA("TextLabel") then
                            local t = tostring(presLabel.Text or ""):upper():match("^%s*(.-)%s*$")
                            pres = t == "" and 0 or roman[t]
                        end
                    end
                    local s = samples[pl]
                    if type(s) ~= "table" then
                        s = { score = 0, observations = 0, lastPosition = nil, lastAt = now }
                        samples[pl] = s
                    end
                    local char = pl.Character
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    local root = char and char:FindFirstChild("HumanoidRootPart")
                    if root and hum and hum.Health > 0 then
                        local dt = math.max(0.05, now - (s.lastAt or now))
                        local moved = s.lastPosition and (root.Position - s.lastPosition).Magnitude or 0
                        local speed = moved / dt
                        local nearest, below = math.huge, false
                        for _, v in ipairs(cs:GetTagged("CoinVisual")) do
                            if coin_available(v) then
                                local d = (root.Position - v.Position).Magnitude
                                if d < nearest then below = root.Position.Y < v.Position.Y - 4; nearest = d end
                            end
                        end
                        if s.lastPosition then
                            s.observations = s.observations + 1
                            if (nearest <= 7 and speed >= 9) or (moved >= 18 and speed >= 18) or (below and nearest <= 12 and speed >= 7) then
                                s.score = math.min(12, s.score + 2)
                            else
                                s.score = math.max(0, s.score - 0.5)
                            end
                        end
                        s.lastPosition, s.lastAt = root.Position, now
                    else
                        s.score = math.max(0, s.score - 1)
                        s.lastPosition, s.lastAt = nil, now
                    end
                    local lowLevel = lvl and lvl >= 1 and lvl <= 30 and pres == 0
                    if s.observations >= 2 and s.score >= (lowLevel and 4 or 6) then count += 1 end
                end
            end
            for pl in pairs(samples) do
                if pl.Parent ~= players then samples[pl] = nil end
            end
            return count
        end

        -- ---------- main poll loop: stats, tween safety ----------
        task.spawn(function()
            while Viski.alive do
                local on = autofarm_on
                if on and not FX.wasOn then
                    FX.wasOn = true
                    FX.sessionStart, FX.hopStart = os.clock(), os.clock()
                    FX.lastCount, FX.lastXP = collected_count, FX.curXP()
                elseif not on and FX.wasOn then
                    FX.wasOn = false
                    FX.sessionStart, FX.hopStart, FX.lastXP = 0, 0, nil
                end
                if on then
                    if collected_count > FX.lastCount then FX.totalCoins += collected_count - FX.lastCount end
                    FX.lastCount = collected_count
                    local xp = FX.curXP()
                    if xp then
                        if FX.lastXP and xp > FX.lastXP then FX.totalXP += xp - FX.lastXP end
                        FX.lastXP = xp
                    end
                end
                if not on or not can_farm() then farm_tween_cancel() end
                pcall(FX.refresh)
                task.wait(0.5)
            end
        end)
        task.spawn(function() -- low player server hop: only while waiting in the lobby
            while Viski.alive do
                if autofarm_on and FX.lowHop and not FX.hopRunning and not FX.inRound() and #players:GetPlayers() <= FX.hopThreshold then
                    FX.doHop("Low player server", "Server hopping", function() return FX.lowHop end, 8, 2, 2)
                end
                task.wait(2)
            end
        end)
        task.spawn(function() -- anti bot server hop
            while Viski.alive do
                if autofarm_on and FX.antiBot and not FX.hopRunning then
                    local okc, n = pcall(FX.countBots)
                    if okc and n >= 4 then FX.doHop("Bot server detected", "Anti Bot: Server hopping", function() return FX.antiBot end, 12, 1.5, 3) end
                end
                task.wait(3)
            end
        end)
        task.spawn(function() -- timer server hop (raw runs this whenever the farm is on; the slider only sets the interval)
            while Viski.alive do
                if autofarm_on and FX.hopTimerOn and not FX.hopRunning then
                    if FX.hopStart <= 0 then FX.hopStart = os.clock() end
                    if math.clamp(FX.hopMinutes, 10, 30) * 60 <= os.clock() - FX.hopStart then
                        FX.doHop("Server hop timer", "Timer: Server hopping", function() return true end, 12, 1.5, 3)
                    end
                end
                task.wait(1)
            end
        end)
        task.spawn(function() -- resume Auto Farm after our own server hop (flag file is written right before teleporting)
            pcall(function()
                if type(isfile) ~= "function" or not isfile(FX.RESUME_FILE) then return end
                local stamp = tonumber(readfile(FX.RESUME_FILE))
                if type(delfile) == "function" then delfile(FX.RESUME_FILE) elseif type(writefile) == "function" then writefile(FX.RESUME_FILE, "") end
                if stamp and os.time() - stamp < 180 then
                    if not game:IsLoaded() then game.Loaded:Wait() end
                    task.wait(6)
                    local ctl = Viski.Ctl and Viski.Ctl["Auto Farm/Auto Farm"]
                    if ctl and ctl.obj then ctl.obj:Set(true) end
                end
            end)
        end)

        -- ---------- event boxes ----------
        local EB = FX.eb
        function EB.shopData()
            if not EB.shop then
                local db = rs:FindFirstChild("Database")
                db = db and db:FindFirstChild("Sync")
                if db then
                    local ok, res = pcall(require, db)
                    if ok and type(res) == "table" then EB.shop = res.NewShop end
                end
            end
            return EB.shop
        end
        function EB.profileData()
            if not EB.prof then
                local m = rs:FindFirstChild("Modules")
                m = m and m:FindFirstChild("ProfileData")
                if m then
                    local ok, res = pcall(require, m)
                    if ok and type(res) == "table" then EB.prof = res end
                end
            end
            return EB.prof
        end
        function EB.special(price)
            for k in pairs(price or {}) do
                if k ~= "Coins" and k ~= "Gems" and k ~= "Key" and k ~= "Robux" then return true end
            end
            return false
        end
        function EB.names()
            local shop = EB.shopData()
            local out = {}
            EB.boxes = {}
            if type(shop) ~= "table" then shop = {} end
            for k, v in pairs(shop) do
                if type(v) == "table" and v.Type == "MysteryBox" and v.Hidden ~= true and type(v.Price) == "table" then
                    EB.boxes[k] = v
                    table.insert(out, k)
                end
            end
            table.sort(out, function(a, b)
                local sa = EB.special(EB.boxes[a].Price)
                if sa ~= EB.special(EB.boxes[b].Price) then return sa end
                return string.lower(a) < string.lower(b)
            end)
            return out
        end
        function EB.currencies(box)
            local entry = EB.boxes[box]
            local price = entry and entry.Price or {}
            local out = {}
            for k in pairs(price) do
                if k ~= "Robux" then table.insert(out, k) end
            end
            local rank = { Coins = 1, Gems = 2, Key = 3 }
            table.sort(out, function(a, b)
                local sa, sb = rank[a] == nil, rank[b] == nil
                if sa ~= sb then return sa end
                return (rank[a] or 10) < (rank[b] or 10)
            end)
            return out
        end
        function EB.owned(item)
            local prof = EB.profileData()
            local mats = prof and prof.Materials and prof.Materials.Owned
            local weps = prof and prof.Weapons and prof.Weapons.Owned
            return tonumber(mats and mats[item]) or tonumber(weps and weps[item]) or 0
        end
        function EB.buy(silent)
            if EB.busy then return false end
            local box, cur = EB.selBox, EB.selCur
            local entry = box and EB.boxes[box]
            local price = entry and entry.Price and entry.Price[cur]
            if not box or not cur or type(price) ~= "number" then
                if not silent then Notify("Select a valid box and currency", 2.5, C.redHi) end
                return false
            end
            local have = EB.owned(cur)
            if have < price then
                if not silent then Notify(string.format("Not enough %s (%d/%d)", cur, have, price), 2.5, C.redHi) end
                return false
            end
            local remotes = rs:FindFirstChild("Remotes")
            remotes = remotes and remotes:FindFirstChild("Shop")
            local openCrate = remotes and remotes:FindFirstChild("OpenCrate")
            if not openCrate or not openCrate:IsA("RemoteFunction") then
                if not silent then Notify("OpenCrate remote is unavailable", 2.5, C.redHi) end
                return false
            end
            EB.busy = true
            local ok, result = pcall(function() return openCrate:InvokeServer(box, "MysteryBox", cur) end)
            ok = ok and result ~= nil and result ~= false
            local animated = false
            if ok then
                local ctrl = remotes:FindFirstChild("BoxController")
                if ctrl and ctrl:IsA("BindableEvent") then
                    animated = pcall(function() ctrl:Fire({ { MysteryBoxId = box, RewardedItemId = result } }) end)
                end
            end
            if animated then task.delay(4.6, function() EB.busy = false end) else EB.busy = false end
            if not silent and (not ok or not animated) then
                Notify(ok and ("Box opened: " .. tostring(result)) or "The server rejected the purchase", 3, ok and C.green or C.redHi)
            end
            return ok
        end


        -- ---------- bag size, owned coins, round time (readers copied from raw's GUI/remote paths) ----------
        task.spawn(function()
            local gp = rs:WaitForChild("Remotes", 15)
            gp = gp and gp:WaitForChild("Gameplay", 15)
            if not gp then return end
            local started = gp:FindFirstChild("CoinsStarted")
            if started and started:IsA("RemoteEvent") then
                table.insert(FX.conns, started.OnClientEvent:Connect(function(arg)
                    if type(arg) ~= "table" or (arg.Coin == nil and arg.Candy == nil) then return end
                    FX.bagCur = 0
                    local coin = arg.Candy ~= nil and arg.Candy or arg.Coin
                    if type(coin) == "number" then FX.bagMax = coin
                    elseif type(coin) == "table" then FX.bagMax = tonumber(coin.MaxCoins or coin.Maximum or coin.Max or coin.Capacity) end
                end))
            end
            local collected = gp:FindFirstChild("CoinCollected")
            if collected and collected:IsA("RemoteEvent") then
                table.insert(FX.conns, collected.OnClientEvent:Connect(function(a, b, c)
                    local cur = tostring(a)
                    if cur ~= "Coin" and cur ~= "Candy" then return end
                    local num, num2 = tonumber(b), tonumber(c)
                    if not (num and num2 and num > num2) then num, num2 = num2, num end
                    if num and num > 0 then FX.bagMax = math.floor(num) end
                    if num2 then FX.bagCur = math.max(0, math.floor(num2)) end
                end))
            end
        end)
        function FX.parseTime(text)
            text = tostring(text or "")
            local m, sec = text:match("(%d+)%s*m%s*(%d+)%s*s")
            if m and sec then return tonumber(m) * 60 + tonumber(sec) end
            m, sec = text:match("(%d+)%s*:%s*(%d+)")
            if m and sec then return tonumber(m) * 60 + tonumber(sec) end
            local only = text:match("^(%d+)%s*s$")
            if only then return tonumber(only) end
            return nil
        end
        function FX.roundTime()
            local pg = lp:FindFirstChildOfClass("PlayerGui")
            local lbl = pg and pg:FindFirstChild("MainGUI")
            lbl = lbl and lbl:FindFirstChild("Game")
            lbl = lbl and lbl:FindFirstChild("Timer")
            lbl = lbl and lbl:FindFirstChild("XPText")
            local t = lbl and lbl:IsA("TextLabel") and FX.parseTime(lbl.Text) or nil
            if t then return t end
            local part = workspace:FindFirstChild("RoundTimerPart")
            if part then
                local n = tonumber(part:GetAttribute("Time"))
                if n and n >= 0 then return n end
                local sg = part:FindFirstChildWhichIsA("SurfaceGui")
                sg = sg and sg:FindFirstChild("Timer", true)
                local t2 = sg and sg:IsA("TextLabel") and FX.parseTime(sg.Text) or nil
                if t2 then return t2 end
            end
            return nil
        end
        function FX.ownedCoins()
            local function amount(root)
                local title = root and root:FindFirstChild("Title")
                local box = title and title:FindFirstChild("Container")
                box = box and box:FindFirstChild("Coins") or title and title:FindFirstChild("Coins")
                box = box and box:FindFirstChild("Container")
                local a = box and box:FindFirstChild("Amount")
                if a and a:IsA("TextLabel") and a.Visible then return a end
                a = a and a:FindFirstChild("Amount")
                if a and a:IsA("TextLabel") and a.Visible then return a end
                return nil
            end
            local function parse(l)
                if not l or not l.Parent or not l:IsA("TextLabel") or not l.Visible then return nil end
                local m = tostring(l.Text or ""):match("%d[%d%.,]*")
                local n = m and tonumber((m:gsub("[^%d]", "")))
                return n and math.max(0, math.floor(n)) or nil
            end
            local function scan(root)
                local shop = root and root:FindFirstChild("CrossPlatform")
                shop = shop and shop:FindFirstChild("Shop")
                if not shop then return nil end
                local small = shop:FindFirstChild("Small")
                local a, b = parse(amount(small and small:FindFirstChild("Container"))), parse(amount(shop:FindFirstChild("Medium")))
                -- 43000 is what raw treats as a placeholder value, so it prefers the other label
                if a == 43000 and b and b ~= 43000 then return b end
                if b == 43000 and a and a ~= 43000 then return a end
                if a == 43000 and b == 43000 then return nil end
                return a or b
            end
            local n = scan(lp:FindFirstChildOfClass("PlayerGui"))
            if n then return n end
            local ok, core = pcall(function() return game:GetService("CoreGui") end)
            return ok and scan(core) or nil
        end

        -- ---------- end round (bag full or died) + XP farm; drives Viski's own full-bag actions ----------
        function FX.ctlGet(key)
            local c = Viski.Ctl and Viski.Ctl[key]
            return c and c.obj and c.obj.Get and c.obj.Get() or false
        end
        task.spawn(function()
            local overridden = false
            while Viski.alive do
                task.wait(0.2)
                local d = get_round_data()
                local me = type(d) == "table" and d[lp.Name] or nil
                local role = me and me.Role and tostring(me.Role) or nil
                local userKill = FX.ctlGet("Auto Farm/Auto Kill Everyone On Full Bag")
                local userShoot = FX.ctlGet("Auto Farm/Shoot Murder On Full Bag")
                if autofarm_on and (FX.endRound or FX.xpFarm) then
                    overridden = true
                    local tl = FX.roundTime()
                    -- XP farm: stay alive and do nothing until 10s are left (Murderer ends the round normally)
                    local hold = FX.xpFarm and role ~= "Murderer" and not (tl and tl <= 10)
                    autokill_on = (userKill or (FX.endRound and role == "Murderer")) and not hold
                    shootFull_on = (userShoot or (FX.endRound and (role == "Sheriff" or role == "Hero"))) and not hold
                    pcall(function() NoirGenv().__ShootFull = shootFull_on end)
                    update_hold()
                    local function target()
                        local t = murderer
                        if not t and type(findByKnife) == "function" then
                            local ok, f = pcall(findByKnife)
                            if ok then t = f end
                        end
                        if t and t ~= lp and t.Parent then return t end
                        return nil
                    end
                    -- Innocent ends the round by flinging the Murderer (raw behaviour)
                    if FX.endRound and coins_done and not hold and role == "Innocent" and os.clock() - FX.lastFling > 3.5 then
                        local t = target()
                        if t then
                            FX.lastFling = os.clock()
                            task.spawn(function() pcall(autofarmFlingTarget, t) end)
                        end
                    end
                    -- Died: wait for the respawn, then fling the Murderer (up to 3 tries)
                    local ch = lp.Character
                    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
                    local dead = (me and me.Dead == true) or (hum ~= nil and hum.Health <= 0)
                    if dead and not FX.wasDead and FX.endRound and role ~= "Murderer" and role ~= nil then
                        FX.deathPending, FX.deathTries, FX.deathSince = true, 0, os.clock()
                    end
                    FX.wasDead = dead
                    if FX.deathPending then
                        if not (FX.endRound and me) or os.clock() - FX.deathSince > 25 then
                            FX.deathPending = false
                        elseif not dead and hum and hum.Health > 0 and hrp and ch:IsDescendantOf(workspace) and os.clock() - FX.lastFling > 0.4 then
                            local t = target()
                            if t then
                                FX.lastFling = os.clock()
                                FX.deathTries += 1
                                task.spawn(function() pcall(autofarmFlingTarget, t) end)
                                if FX.deathTries >= 3 then FX.deathPending = false end
                            end
                        end
                    end
                elseif overridden then
                    overridden = false
                    FX.deathPending = false
                    autokill_on, shootFull_on = userKill, userShoot
                    pcall(function() NoirGenv().__ShootFull = shootFull_on end)
                    update_hold()
                end
            end
        end)

        -- ---------- re-run URL (used by queue_on_teleport after our own server hop) ----------
        FX.REEXEC_FILE = SAVE_DIR .. "/farm_reexec_url.txt"
        pcall(function()
            if type(isfile) == "function" and isfile(FX.REEXEC_FILE) then
                local u = tostring(readfile(FX.REEXEC_FILE) or ""):match("^%s*(.-)%s*$") or ""
                if u:match("^https?://") then FX.REEXEC_URL = u end
            end
        end)

        -- ---------- UI ----------
        FarmTab:Section("Progression")
        FarmTab:Toggle("Auto Claim Rewards", true, function(v) FX.claim_on = v end)

        FarmTab:Toggle("End Round When Coin Bag Is Full or Died", false, function(v)
            FX.endRound = v
            if not v and FX.xpFarm then
                FX.xpFarm = false
                if FX.xpCtl then FX.xpCtl:Set(false, true) end
            end
        end)
        FX.xpCtl = FarmTab:Toggle("Farm XP While Coin Farming", false, function(v)
            if v and not FX.endRound then
                Notify("Enable End Round When Coin Bag Is Full or Died first.", 3, C.redHi)
                if FX.xpCtl then FX.xpCtl:Set(false, true) end
                return
            end
            FX.xpFarm = v
        end)

        local statSec = FarmTab:Section("Farm Statistics")
        FX.statsLbl = FarmTab:Label("Status: Disabled\nTotal Collected Coins: 0\nTotal Earned XP: 0\nRole: Unknown")
        -- pinned above every other control of the Auto Farm tab
        statSec.LayoutOrder = -2
        FX.statsLbl.Frame.LayoutOrder = -1
        FarmTab:Section("Screen")
        FarmTab:Toggle("Black Screen", false, function(v)
            FX.blackOn = v
            if not v then FX.destroyBlack() end
        end)
        FX.renderCtl = FarmTab:Toggle("Disable 3D Rendering", false, function(v)
            if not pcall(function() run:Set3dRenderingEnabled(not v) end) then
                Notify("This executor does not support changing 3D rendering.", 3, C.redHi)
                if v and FX.renderCtl then FX.renderCtl:Set(false, true) end
            end
        end)

        FarmTab:Section("Coin Farm Movement")
        FX.mode = "CFrame"
        FarmTab:Selector("Coin Farm Mode", { "CFrame", "Tween" }, "CFrame", function(v)
            FX.mode = v
            farm_move_style = v
            farm_target = nil
            farm_tween_cancel()
        end)

        FarmTab:Section("Server Hop")
        FarmTab:Toggle("Server Hop Timer Enabled", true, function(v)
            FX.hopTimerOn = v
            FX.hopStart = autofarm_on and os.clock() or 0
        end)
        FarmTab:Input("Re-run Script URL (after hop)", "https://.../Viski2029.lua", FX.REEXEC_URL, function(text, enter)
            if not enter then return end
            local u = tostring(text or ""):match("^%s*(.-)%s*$") or ""
            if u ~= "" and not u:match("^https?://") then Notify("Enter a http(s) URL, or leave it empty to clear.", 3, C.redHi) return end
            if type(writefile) ~= "function" then Notify("This executor does not support file storage.", 3, C.redHi) return end
            local ok = pcall(function()
                if type(isfolder) == "function" and not isfolder(SAVE_DIR) and type(makefolder) == "function" then makefolder(SAVE_DIR) end
                writefile(FX.REEXEC_FILE, u)
            end)
            if ok then FX.REEXEC_URL = u end
            Notify(ok and (u == "" and "Re-run URL cleared." or "Re-run URL saved.") or "Could not save the URL.", 3, ok and C.green or C.redHi)
        end)
        FarmTab:Toggle("Server Hop If Low Players", false, function(v) FX.lowHop = v end)
        FarmTab:Slider("Server Hop Player Threshold", 1, 6, FX.hopThreshold, 1, function(v) FX.hopThreshold = math.clamp(math.floor(tonumber(v) or 4), 1, 6) end)
        FarmTab:Slider("Server Hop Timer", 10, 30, FX.hopMinutes, 1, function(v)
            FX.hopMinutes = math.clamp(math.floor(tonumber(v) or 15), 10, 30)
            FX.hopStart = autofarm_on and os.clock() or 0
        end, function(v) return tostring(v) .. " min" end)
        FarmTab:Toggle("Anti Bot Server Hop", false, function(v) FX.antiBot = v end)

        FarmTab:Section("Event Boxes")
        do
        local boxNames = EB.names()
        if #boxNames == 0 then boxNames = { "Unavailable" } end
        EB.selBox = boxNames[1] ~= "Unavailable" and boxNames[1] or nil
        -- Viski selectors have fixed option lists, so the currency selector lists every currency any box accepts;
        -- picking a box snaps the currency to one that box actually takes.
        local curList, curSeen = {}, {}
        for _, n in ipairs(boxNames) do
            if EB.boxes[n] then
                for _, c in ipairs(EB.currencies(n)) do
                    if not curSeen[c] then curSeen[c] = true; table.insert(curList, c) end
                end
            end
        end
        if #curList == 0 then curList = { "Unavailable" } end
        local firstCur = EB.selBox and EB.currencies(EB.selBox) or {}
        EB.selCur = firstCur[1]
        FarmTab:Selector("Box", boxNames, boxNames[1], function(name)
            if name == "Unavailable" or not EB.boxes[name] then return end
            EB.selBox = name
            local valid = EB.currencies(name)
            if not table.find(valid, EB.selCur) then
                EB.selCur = valid[1]
                if EB.selCur and EB.curCtl then EB.curCtl:Set(EB.selCur) end
            end
        end)
        EB.curCtl = FarmTab:Selector("Box Currency", curList, EB.selCur or curList[1], function(c)
            if c ~= "Unavailable" then EB.selCur = c end
        end)
        FarmTab:Button("Buy Box", function() task.spawn(EB.buy, false) end)
        FarmTab:Toggle("Auto Buy Boxes", false, function(v)
            EB.auto = v
            EB.gen += 1
            if not v then return end
            local gen = EB.gen
            task.spawn(function()
                while Viski.alive and EB.auto and EB.gen == gen do
                    task.wait(EB.buy(true) and 4.75 or 1.75)
                end
            end)
        end)
        end

        onUnload(function()
            FX.claim_on, FX.antiBot, FX.lowHop, EB.auto, FX.endRound, FX.xpFarm = false, false, false, false, false, false
            for _, c in ipairs(FX.conns) do pcall(function() c:Disconnect() end) end
            EB.gen += 1
            FX.destroyBlack()
            farm_tween_cancel()
            pcall(function() run:Set3dRenderingEnabled(true) end) -- never leave the screen without 3D rendering after unload
        end)
    end

    onUnload(function()
        autofarm_on, autograb_on, autokill_on, autokillsheriff_on, shootFull_on, flingSheriffFull_on = false, false, false, false, false, false
        pcall(function() getgenv().AUTOFARM_HOLD = false end)
        pcall(function() grab_desc_stop() end)
        pcall(function() farm_conn:Disconnect() end)
        pcall(farm_release)
    end)
end

----------------------------------------------------------------------
-- TAB: GRAB GUN
----------------------------------------------------------------------
local GunTab = NewTab("Sheriff", "crosshair")
local Gun = { auto = false, autoGG = false, notifyDrop = false, notifyPickup = false, lastDrop = nil, wasHolding = false }
do
    -- PERF: cached lookup. The old version walked the whole workspace (twice) on every call,
    -- every 0.45s, which is what caused the periodic stutter while no gun was on the ground.
    local dropCache, dropScanAt = nil, 0
    local function findDrop()
        if dropCache and dropCache.Parent and dropCache:IsDescendantOf(Workspace) then return dropCache end
        dropCache = nil
        local now = os.clock()
        if now < dropScanAt then return nil end
        dropScanAt = now + 1.5 -- a new drop is also caught instantly by the DescendantAdded hook below
        local d = Workspace:FindFirstChild("GunDrop", true)
        if d and d:IsA("BasePart") then dropCache = d; return d end
        return nil
    end
    bind(Workspace.DescendantAdded, function(o)
        if o.Name == "GunDrop" and o:IsA("BasePart") then dropCache = o end
    end)
    function Gun.Grab(silent)
        local hrp, hum = myHRP(), myHum()
        if not (hrp and hum and hum.Health > 0) then return false end
        if playerHasTool(LP, "Gun") then if not silent then Notify("You already have the gun", 2) end return false end
        if playerHasTool(LP, "Knife") then return false end
        local drop = findDrop()
        if not drop then if not silent then Notify("No gun on the ground right now", 2, C.redHi) end return false end
        if type(firetouchinterest) ~= "function" and type(fireproximityprompt) ~= "function" then
            if not silent then Notify("Your executor has no firetouchinterest", 3, C.redHi) end
            return false
        end
        local grabbed = false
        for _ = 1, 4 do
            if playerHasTool(LP, "Gun") then grabbed = true; break end
            drop = findDrop()
            if not drop then break end
            if type(firetouchinterest) == "function" then
                -- touch the drop from where you stand; you are never teleported
                pcall(firetouchinterest, hrp, drop, 0)
                pcall(firetouchinterest, hrp, drop, 1)
                local ch = LP.Character
                local hand = ch and (ch:FindFirstChild("RightHand") or ch:FindFirstChild("Right Arm"))
                if hand then pcall(firetouchinterest, hand, drop, 0); pcall(firetouchinterest, hand, drop, 1) end
            else
                local pr = drop:FindFirstChildOfClass("ProximityPrompt")
                if pr then pcall(fireproximityprompt, pr) end
            end
            task.wait(0.12)
        end
        if grabbed or playerHasTool(LP, "Gun") then
            Notify("Grabbed the gun!", 2, C.green)
            return true
        end
        if not silent then Notify("Could not grab the gun", 2, C.redHi) end
        return false
    end

    Viski.GrabGun = function(silent) return Gun.Grab(silent) end
    Viski.FindGunDrop = findDrop

    GunTab:Section("Grab Gun")
    GunTab:Button("Grab Gun", function() Gun.Grab(false) end, C.red)
    GunTab:Toggle("Auto Grab Gun", false, function(v) Gun.auto = v end)
    GunTab:Toggle("Auto Notify Dropped Gun", false, function(v)
        Gun.notifyDrop = v
        Gun.lastDrop = nil
    end)
    GunTab:Toggle("Gun Pickup Notify", false, function(v)
        Gun.notifyPickup = v
        Gun.wasHolding = playerHasTool(LP, "Gun")
    end)
    GunTab:Section("On-Screen Button")
    -- round draggable button (great for mobile)
    local gb = New("TextButton", { Parent = Gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -70, 0.7, 0),
        Size = UDim2.fromOffset(S.gunBtnSize, S.gunBtnSize), BackgroundColor3 = C.red, Text = "", AutoButtonColor = false,
        Visible = false, ZIndex = 110 })
    New("UICorner", { Parent = gb, CornerRadius = UDim.new(1, 0) }); Stroke(gb, C.gold, 2.2, 0.1)
    local gbl = New("TextLabel", { Parent = gb, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", TextScaled = true,
        Font = Enum.Font.GothamBlack, ZIndex = 111 })
    do
        local img = Viski.Icon(gb, "crosshair", 34)
        if img then img.Size = UDim2.fromScale(0.55, 0.55); gbl.Visible = false end
    end
    New("UIPadding", { Parent = gbl, PaddingTop = UDim.new(0.22, 0), PaddingBottom = UDim.new(0.22, 0) })
    pressFx(gb)
    Drag(gb, gb, function() task.spawn(Gun.Grab, false) end)
    GunTab:Toggle("Grab Gun Button", false, function(v)
        gb.Visible = v
        if v then local s = gb.Size; gb.Size = UDim2.fromOffset(0, 0); tw(gb, { Size = s }, 0.4, BACK) end
    end)
    GunTab:Stepper("Button Size", 40, 120, 4, S.gunBtnSize, function(v) return v .. " px" end, function(v)
        S.gunBtnSize = v; tw(gb, { Size = UDim2.fromOffset(v, v) }, 0.2, BACK); Save()
    end)
    GunTab:Label("Drag the round button anywhere. Tap it to grab the dropped gun. Grabbing uses touch interest, so you are never teleported.")
    bind(Workspace.DescendantAdded, function(o)
        if o.Name == "GunDrop" and Gun.auto and Viski.alive then
            task.wait(0.1)
            task.spawn(Gun.Grab, true)
        end
    end)

    task.spawn(function()
        while Viski.alive do
            if Gun.auto or (Gun.autoGG and not playerHasTool(LP, "Gun")) then pcall(Gun.Grab, true) end
            if Gun.notifyDrop then
                local drop = findDrop()
                if drop and drop ~= Gun.lastDrop then
                    Gun.lastDrop = drop
                    Notify("A gun has been dropped!", 2, C.gold)
                elseif not drop then
                    Gun.lastDrop = nil
                end
            end
            if Gun.notifyPickup then
                local holding = playerHasTool(LP, "Gun")
                if holding and not Gun.wasHolding then Notify("Gun picked up!", 2, C.green) end
                Gun.wasHolding = holding
            end
            task.wait(0.45)
        end
    end)
end

----------------------------------------------------------------------
-- TAB: WORLD (RAW bomb jump helpers)
----------------------------------------------------------------
local WorldTab = NewTab("World", "globe")
do
    local bombState = { FakeBomb = { enabled = false, autoGet = false, cooldown = false }, GoldBomb = { enabled = false, autoGet = false, cooldown = false } }
    local function findBomb(name)
        local char = LP.Character
        local bp = LP:FindFirstChildOfClass("Backpack")
        local tool = char and char:FindFirstChild(name)
        if not tool and bp then tool = bp:FindFirstChild(name) end
        return tool
    end
    local function requestBomb(name)
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local extras = remotes and remotes:FindFirstChild("Extras")
        local toy = extras and extras:FindFirstChild("ReplicateToy")
        if toy and toy:IsA("RemoteFunction") then
            local ok = pcall(function() toy:InvokeServer(name) end)
            return ok
        end
        return false
    end
    local function activateBomb(name, power)
        local st = bombState[name]
        if not st or st.cooldown then return end
        local char, root, hum = LP.Character, myHRP(), myHum()
        if not (char and root and hum and hum.Health > 0) then Notify("Character not ready", 2, C.redHi); return end
        local state = hum:GetState()
        if state ~= Enum.HumanoidStateType.Jumping and state ~= Enum.HumanoidStateType.Freefall and math.abs(root.AssemblyLinearVelocity.Y) < 1 then
            Notify("Jump first, then activate the bomb jump", 2, C.gold); return
        end
        local bomb = findBomb(name)
        if not bomb then
            if st.autoGet then requestBomb(name) end
            task.wait(0.15)
            bomb = findBomb(name)
        end
        if not bomb then Notify(name == "GoldBomb" and "Gold Bomb is not available in this game" or "FakeBomb unavailable", 2.5, C.redHi); return end
        if bomb.Parent ~= char then pcall(function() hum:EquipTool(bomb) end); task.wait(0.1) end
        local remote = bomb:FindFirstChild("Remote", true)
        local pos = root.Position + Cam().CFrame.LookVector * 3 + Vector3.new(0, -2, 0)
        if remote and remote:IsA("RemoteEvent") then pcall(function() remote:FireServer(CFrame.new(pos), 50) end) end
        local vel = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(vel.X, vel.Y + power, vel.Z)
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
        st.cooldown = true
        task.delay(name == "GoldBomb" and 4 or 4, function() st.cooldown = false end)
        task.delay(0.35, function() if bomb and bomb.Parent == char then pcall(function() bomb.Parent = LP:FindFirstChildOfClass("Backpack") or char end) end end)
    end
    WorldTab:Section("Bomb Jump+")
    WorldTab:Toggle("Auto Get FakeBomb", false, function(v) bombState.FakeBomb.autoGet = v; if v then requestBomb("FakeBomb") end end)
    WorldTab:Button("Bomb Jump+ (press while airborne)", function() activateBomb("FakeBomb", 65) end, C.gold)
    WorldTab:Section("Gold Bomb Jump+")
    WorldTab:Toggle("Auto Get GoldBomb", false, function(v) bombState.GoldBomb.autoGet = v; if v then requestBomb("GoldBomb") end end)
    WorldTab:Button("Gold Bomb Jump+ (supported modes only)", function() activateBomb("GoldBomb", 65) end, C.gold)
    WorldTab:Label("Bomb jump needs the matching toy/remotes in the current game mode. Gold Bomb may not exist in standard MM2.")
end

----------------------------------------------------------------
-- TAB: INVENTORY (ported from raw.txt; client-side UI limit only)
----------------------------------------------------------------

----------------------------------------------------------------------
-- EXTRAS A: bind buttons • desync • invisible • wallhop • FE anims • cursor • cleanup • info • presets • panic
----------------------------------------------------------------------
Viski.Binds, Viski.BindsLocked = {}, false
local BindPos = {
    aim = UDim2.new(1, -70, 0.25, 0), desync = UDim2.new(1, -70, 0.33, 0), invis = UDim2.new(1, -70, 0.41, 0),
    killsheriff = UDim2.new(1, -70, 0.49, 0), shoot = UDim2.new(1, -70, 0.57, 0), touch = UDim2.new(1, -70, 0.65, 0), throwknife = UDim2.new(1, -70, 0.73, 0),
}
Viski.BindPos = BindPos
function Viski.MakeBind(label, defaultPos, onTap)
    local b = New("TextButton", { Parent = Gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = defaultPos, Size = UDim2.fromOffset(60, 60),
        BackgroundColor3 = C.red, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 110 })
    local bCorner = New("UICorner", { Parent = b, CornerRadius = UDim.new(1, 0) }); local bStroke = Stroke(b, C.gold, 2.2, 0.1)
    local l = New("TextLabel", { Parent = b, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = label, TextColor3 = C.snow,
        Font = Enum.Font.GothamBold, TextScaled = true, ZIndex = 111 })
    New("UIPadding", { Parent = l, PaddingTop = UDim.new(0.28, 0), PaddingBottom = UDim.new(0.28, 0), PaddingLeft = UDim.new(0.14, 0), PaddingRight = UDim.new(0.14, 0) })
    pressFx(b)
    local home = defaultPos
    local obj = { Button = b, Label = l, Stroke = bStroke, Corner = bCorner }
    if Viski.BindColor then bStroke.Color = Viski.BindColor; l.TextColor3 = Viski.BindColor end
    b:GetPropertyChangedSignal("Position"):Connect(function()
        if Viski.BindsLocked or obj.Locked then
            if b.Position ~= home then b.Position = home end
        else
            home = b.Position
        end
    end)
    Drag(b, b, function() if onTap then onTap() end end)
    function obj.SetVisible(v) b.Visible = v end
    function obj.SetSize(px) tw(b, { Size = UDim2.fromOffset(px, px) }, 0.2, BACK) end
    function obj.SetActive(v) tw(b, { BackgroundColor3 = v and C.green or C.red }, 0.15) end
    function obj.Reset() home = defaultPos; b.Position = defaultPos end
    table.insert(Viski.Binds, obj)
    return obj
end
function Viski.BindUI(tab, name, obj, pct)
    tab:Toggle("Enable " .. name .. " Bind Button", false, function(v) obj.SetVisible(v) end)
    tab:Slider(name .. " Bind Button Size", 5, 25, pct or 10, 1, function(v) obj.SetSize(math.floor(v * 6)) end)
end
onUnload(function() for _, o in ipairs(Viski.Binds) do pcall(function() o.Button:Destroy() end) end end)
function Viski.SetBindColor(col)
    Viski.BindColor = col
    for _, o in ipairs(Viski.Binds) do
        if o.Stroke then o.Stroke.Color = col end
        if o.Label then o.Label.TextColor3 = col end
    end
end

do
    local GuiService = game:GetService("GuiService")

    ------------------------------------------------------------------
    -- DESYNC + INVISIBLE (Player tab)
    ------------------------------------------------------------------
    local Desync = { on = false, anchor = nil, pr = nil, pc = nil }
    Viski.DesyncRef = Desync
    local desyncTog, desyncBind
    local function setDesync(v)
        Desync.on = v
        if v then
            local r = myHRP()
            Desync.anchor = r and r.CFrame or nil
            if not Desync.anchor then Desync.on = false end
        else
            Desync.anchor = nil
            if Desync.pr and Desync.pr.Parent and Desync.pc then pcall(function() Desync.pr.CFrame = Desync.pc end) end
            Desync.pr, Desync.pc = nil, nil
        end
        if desyncBind then desyncBind.SetActive(Desync.on) end
        if desyncTog then desyncTog:Set(Desync.on, true) end
    end
    local rsName = "ViskiDesyncRestore_" .. tostring(LP.UserId)
    RunService:BindToRenderStep(rsName, Enum.RenderPriority.Camera.Value - 1, function()
        local r, cf = Desync.pr, Desync.pc
        Desync.pr, Desync.pc = nil, nil
        if r and r.Parent and cf then pcall(function() r.CFrame = cf end) end
    end)
    bind(RunService.Heartbeat, function()
        if not Desync.on then return end
        local r = myHRP()
        if not r then return end
        if not Desync.anchor then Desync.anchor = r.CFrame end
        Desync.pr, Desync.pc = r, r.CFrame
        pcall(function() r.CFrame = Desync.anchor end)
    end)
    bind(LP.CharacterAdded, function(ch)
        if Desync.on then
            task.wait(0.35)
            local r = ch:FindFirstChild("HumanoidRootPart")
            if r then Desync.anchor = r.CFrame end
        end
    end)
    onUnload(function() Desync.on = false; pcall(function() RunService:UnbindFromRenderStep(rsName) end) end)

    ------------------------------------------------------------------
    -- INVISIBLE: seat-weld trick (others stop seeing you) + local fade so you can still tell
    ------------------------------------------------------------------
    local Inv = { on = false, seat = nil, orig = {}, busy = false }
    local invTog, invBind
    local function invFade(on)
        local ch = LP.Character
        if on then
            if not ch then return end
            for _, d in ipairs(ch:GetDescendants()) do
                if (d:IsA("BasePart") or d:IsA("Decal")) and d.Name ~= "HumanoidRootPart" and Inv.orig[d] == nil then
                    Inv.orig[d] = d.Transparency
                    pcall(function() d.Transparency = math.max(d.Transparency, 0.55) end)
                end
            end
        else
            for d, t in pairs(Inv.orig) do
                if d and d.Parent then pcall(function() d.Transparency = t end) end
            end
            table.clear(Inv.orig)
        end
    end
    local function invSeatOn()
        local ch = LP.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local torso = ch and (ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso"))
        if not (hrp and hum and torso and hum.Health > 0) then return false end
        local back = hrp.CFrame
        local far = Vector3.new(-25.95, 84, 3537.55)
        pcall(function() ch:PivotTo(CFrame.new(far)) end)
        task.wait(0.15)
        if not (ch.Parent and torso.Parent) then return false end
        local seat = Instance.new("Seat")
        seat.Name = "ViskiInvisChair"
        seat.Anchored = false
        seat.CanCollide = false
        seat.Transparency = 1
        seat.Position = far
        seat.Parent = Workspace
        local weld = Instance.new("Weld")
        weld.Part0 = seat
        weld.Part1 = torso
        weld.Parent = seat
        task.wait()
        seat.CFrame = back
        Inv.seat = seat
        return true
    end
    local function invSeatOff()
        if Inv.seat then pcall(function() Inv.seat:Destroy() end); Inv.seat = nil end
    end
    local function setInv(v)
        v = v == true
        if Inv.busy or v == Inv.on then return end
        Inv.busy = true
        if v then
            if invSeatOn() then
                Inv.on = true
                invFade(true)
                Notify("Invisible ON", 2, C.green)
            else
                Notify("Invisible needs a living character", 2.5, C.redHi)
            end
        else
            Inv.on = false
            invSeatOff()
            invFade(false)
            Notify("Invisible OFF", 2)
        end
        Inv.busy = false
        if invBind then invBind.SetActive(Inv.on) end
        if invTog then invTog:Set(Inv.on, true) end
    end
    bind(LP.CharacterAdded, function()
        if not Inv.on then return end
        Inv.on = false
        table.clear(Inv.orig)
        invSeatOff()
        task.wait(1.2)
        if Viski.alive then setInv(true) end
    end)
    onUnload(function() Inv.on = false; invSeatOff(); invFade(false) end)

    PlayerTab:Section("Desync & Invisible")
    desyncTog = Viski.PToggle(PlayerTab, "Desync", false, function(v) setDesync(v) end)
    desyncBind = Viski.MakeBind("Desync", BindPos.desync, function() setDesync(not Desync.on) end)
    Viski.BindUI(PlayerTab, "Desync", desyncBind, 10)
    PlayerTab:Label("Desync keeps the server-facing position at the spot where you turned it on while you keep moving locally.")
    invTog = Viski.PToggle(PlayerTab, "Invisible", false, function(v) setInv(v) end)
    invBind = Viski.MakeBind("Invis", BindPos.invis, function() setInv(not Inv.on) end)
    Viski.BindUI(PlayerTab, "Invisible", invBind, 10)
    PlayerTab:Label("Invisible hides you from other players (needs a living character). If it fails, toggle it off and on again.")
end

    ------------------------------------------------------------------
    -- WALLHOP + FE ANIMS + PRESTIGE (Player tab)
    ------------------------------------------------------------------
    local WH = { on = false, key = Enum.KeyCode.Space }
    PlayerTab:Section("Wall Hop")
    Viski.PToggle(PlayerTab, "WallHop", false, function(v) WH.on = v end)
    PlayerTab:Selector("WallHop Jump Key", { "Space", "E", "Q", "F", "V", "LeftShift" }, "Space", function(v) WH.key = Enum.KeyCode[v] or Enum.KeyCode.Space end)
    PlayerTab:Label("Press the key in the air next to a wall to kick off it.")
    bind(UIS.InputBegan, function(input, gp)
        if gp or not WH.on or input.KeyCode ~= WH.key then return end
        local hrp, hum = myHRP(), myHum()
        if not (hrp and hum) or hum.FloorMaterial ~= Enum.Material.Air then return end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { LP.Character }
        for _, d in ipairs({ hrp.CFrame.LookVector, -hrp.CFrame.LookVector, hrp.CFrame.RightVector, -hrp.CFrame.RightVector }) do
            local hit = Workspace:Raycast(hrp.Position, d * 3.2, params)
            if hit and math.abs(hit.Normal.Y) < 0.3 then
                hrp.AssemblyLinearVelocity = Vector3.new(hit.Normal.X * 28, 52, hit.Normal.Z * 28)
                break
            end
        end
    end)

    local FE = { on = false, pack = "Ninja", orig = {} }
    local PACKS = {
        Ninja = { idle = "656117400", walk = "656121766", run = "656118852", jump = "656117878", fall = "656115606" },
        Zombie = { idle = "616158929", walk = "616168032", run = "616163682", jump = "616161997", fall = "616157476" },
        Levitation = { idle = "616006778", walk = "616013216", run = "616010382", jump = "616008936", fall = "616005863" },
        Robot = { idle = "616088211", walk = "616095330", run = "616091570", jump = "616090535", fall = "616087089" },
        Cartoony = { idle = "742637544", walk = "742640026", run = "742638842", jump = "742637942", fall = "742637151" },
        Mage = { idle = "707742142", walk = "707897309", run = "707861613", jump = "707853694", fall = "707829716" },
        Superhero = { idle = "616111295", walk = "616122287", run = "616117076", jump = "616115533", fall = "616108001" },
    }
    local function feSlots(an)
        local out = {}
        local function add(folder, child, key)
            local f = an:FindFirstChild(folder)
            local a = f and f:FindFirstChild(child)
            if a and a:IsA("Animation") then out[#out + 1] = { a, key } end
        end
        add("idle", "Animation1", "idle"); add("idle", "Animation2", "idle")
        add("walk", "WalkAnim", "walk"); add("run", "RunAnim", "run")
        add("jump", "JumpAnim", "jump"); add("fall", "FallAnim", "fall")
        return out
    end
    local function feRefresh(an)
        local h = myHum()
        an.Disabled = true
        if h then for _, t in ipairs(h:GetPlayingAnimationTracks()) do pcall(function() t:Stop() end) end end
        task.wait(0.1)
        an.Disabled = false
    end
    local function feApply()
        local ch = LP.Character
        local an = ch and ch:FindFirstChild("Animate")
        if not an then return end
        for _, slot in ipairs(feSlots(an)) do
            local a, key = slot[1], slot[2]
            if FE.orig[a] == nil then FE.orig[a] = a.AnimationId end
            if FE.on then a.AnimationId = "rbxassetid://" .. PACKS[FE.pack][key]
            else a.AnimationId = FE.orig[a] end
        end
        feRefresh(an)
    end
    bind(LP.CharacterAdded, function() table.clear(FE.orig); task.wait(1.2); if FE.on then feApply() end end)

    local prestigeOn = false
    local function fireKeyword(kw)
        local hit = false
        pcall(function()
            for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
                if obj:IsA("RemoteEvent") and string.find(string.lower(obj.Name), kw, 1, true) then
                    pcall(function() obj:FireServer() end)
                    hit = true
                end
            end
        end)
        return hit
    end
    PlayerTab:Section("Prestige")
    Viski.PToggle(PlayerTab, "Auto Prestige", false, function(v) prestigeOn = v end)
    PlayerTab:Button("Prestige Now", function()
        if fireKeyword("prestige") then Notify("Prestige remote fired", 2) else Notify("No prestige remote found", 2.5, C.redHi) end
    end)
    task.spawn(function()
        while Viski.alive do
            task.wait(2)
            if prestigeOn then pcall(fireKeyword, "prestige") end
        end
    end)

    ------------------------------------------------------------------
    -- CLEANUP / PERFORMANCE (World tab)
    ------------------------------------------------------------------
    local Clean = { coins = false, optCoins = false, corpses = false, pets = false, frame = false }
    local hid = { coins = {}, corpses = {}, pets = {} }
    local emitters = {}
    local function hideTree(root, store)
        for _, d in ipairs(root:GetDescendants()) do
            if d:IsA("BasePart") and not store[d] then store[d] = true; d.LocalTransparencyModifier = 1 end
        end
        if root:IsA("BasePart") and not store[root] then store[root] = true; root.LocalTransparencyModifier = 1 end
    end
    local function restoreStore(store)
        for part in pairs(store) do if part.Parent then pcall(function() part.LocalTransparencyModifier = 0 end) end end
        table.clear(store)
    end
    local function restoreEmitters()
        for inst, was in pairs(emitters) do if inst.Parent then pcall(function() inst.Enabled = was end) end end
        table.clear(emitters)
    end
    local frameSaved
    local function setFrame(on)
        if on then
            if not frameSaved then
                frameSaved = {}
                pcall(function() frameSaved.q = settings().Rendering.QualityLevel end)
                pcall(function() frameSaved.shadows = game:GetService("Lighting").GlobalShadows end)
            end
            pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
            pcall(function() game:GetService("Lighting").GlobalShadows = false end)
        elseif frameSaved then
            if frameSaved.q then pcall(function() settings().Rendering.QualityLevel = frameSaved.q end) end
            if frameSaved.shadows ~= nil then pcall(function() game:GetService("Lighting").GlobalShadows = frameSaved.shadows end) end
            frameSaved = nil
        end
    end
    task.spawn(function()
        while Viski.alive do
            task.wait(1)
            pcall(function()
                if Clean.coins or Clean.optCoins then
                    for _, m in ipairs(Workspace:GetChildren()) do
                        local cc = (m:IsA("Model") or m:IsA("Folder")) and m:FindFirstChild("CoinContainer")
                        if cc then
                            if Clean.coins then hideTree(cc, hid.coins) end
                            if Clean.optCoins then
                                for _, d in ipairs(cc:GetDescendants()) do
                                    if (d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("PointLight") or d:IsA("SpotLight")) and emitters[d] == nil then
                                        emitters[d] = d.Enabled; d.Enabled = false
                                    end
                                end
                            end
                        end
                    end
                end
                if Clean.corpses then
                    for _, pl in ipairs(Players:GetPlayers()) do
                        local ch = pl.Character
                        local h = ch and ch:FindFirstChildOfClass("Humanoid")
                        if ch and h and h.Health <= 0 and pl ~= LP then hideTree(ch, hid.corpses) end
                    end
                end
                if Clean.pets then
                    local function scan(parent)
                        for _, c in ipairs(parent:GetChildren()) do
                            local n = string.lower(c.Name)
                            if (c:IsA("Model") or c:IsA("BasePart")) and (n == "pet" or n == "pets" or n == "petdisplay" or n == "petmodel") then hideTree(c, hid.pets) end
                        end
                    end
                    scan(Workspace)
                    for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then scan(pl.Character) end end
                end
            end)
        end
    end)
    onUnload(function() restoreStore(hid.coins); restoreStore(hid.corpses); restoreStore(hid.pets); restoreEmitters(); setFrame(false) end)

    WorldTab:Section("Performance & Cleanup")
    WorldTab:Toggle("Optimize Coins", false, function(v) Clean.optCoins = v; if not v then restoreEmitters() end end)
    WorldTab:Toggle("Auto Remove Coins", false, function(v) Clean.coins = v; if not v then restoreStore(hid.coins) end end)
    WorldTab:Toggle("Auto Remove Corpses", false, function(v) Clean.corpses = v; if not v then restoreStore(hid.corpses) end end)
    WorldTab:Toggle("Auto Remove Pets Display", false, function(v) Clean.pets = v; if not v then restoreStore(hid.pets) end end)
    WorldTab:Label("Removed items are only hidden on your screen. Coins are still collectable by Auto Farm.")

    ------------------------------------------------------------------
    -- ROUND INFO (World tab)
    ------------------------------------------------------------------
    local Info = { timer = false, notify = false }
    local timerLbl = New("TextLabel", { Parent = Gui, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(100, 26),
        BackgroundColor3 = C.bg, BackgroundTransparency = 0.25, TextColor3 = C.gold, Font = Enum.Font.GothamBold, TextSize = 16, Text = "--:--",
        Visible = false, ZIndex = 100 })
    Corner(timerLbl, 8); Stroke(timerLbl, C.line, 1, 0.4)
    task.spawn(function()
        while Viski.alive do
            task.wait(0.25)
            if Info.timer then
                local text
                pcall(function()
                    local pg = LP:FindFirstChild("PlayerGui")
                    local main = pg and pg:FindFirstChild("MainGUI")
                    local g = main and main:FindFirstChild("Game")
                    local t = g and g:FindFirstChild("Timer", true)
                    if t and t:IsA("TextLabel") then text = t.Text
                    elseif t then local tl = t:FindFirstChildWhichIsA("TextLabel", true); text = tl and tl.Text end
                end)
                timerLbl.Text = (text and text ~= "") and text or "--:--"
            end
        end
    end)
    local announced = false
    task.spawn(function()
        while Viski.alive do
            task.wait(1)
            if Info.notify then
                local m = Roles.Find("murderer")
                local s = Roles.Find("sheriff") or Roles.Find("hero")
                if not m then announced = false
                elseif not announced then
                    announced = true
                    Notify("Murderer: " .. m.DisplayName .. (s and ("  |  Sheriff: " .. s.DisplayName) or ""), 5, C.redHi)
                end
            end
        end
    end)
    WorldTab:Section("Round Info")
    WorldTab:Toggle("Show Round Timer", false, function(v) Info.timer = v; timerLbl.Visible = v end)
    WorldTab:Toggle("Instant Role Detection", false, function(v) Roles.fast = v end)
    WorldTab:Toggle("Auto Notify Roles", false, function(v) Info.notify = v; announced = false end)
    WorldTab:Slider("Role Cache TTL", 2, 15, 8, 1, function(v) Roles.ttl = v end, function(v) return v .. " s" end)
    WorldTab:Button("Show Murderer Chance", function()
        local found
        for _, o in ipairs(ReplicatedStorage:GetDescendants()) do
            if o:IsA("RemoteFunction") and string.find(string.lower(o.Name), "chance", 1, true) then
                local ok, res = pcall(function() return o:InvokeServer() end)
                if ok and res ~= nil then found = tostring(res) break end
            end
        end
        if found then Notify("Murderer chance: " .. found, 4, C.gold) else Notify("Murderer chance is not available right now", 3, C.redHi) end
    end)
    WorldTab:Button("Refresh Roles", function() pcall(Roles.Scan, true); Notify("Roles refreshed", 1.5) end)

    ------------------------------------------------------------------
    -- CURSOR / NOTIFICATIONS / BINDS / PRESETS / PANIC (World tab)
    ------------------------------------------------------------------
    local CUR = { on = false, design = "Dot", scale = 1, useColor = false }
    local cursor = New("Frame", { Parent = Gui, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1,
        Visible = false, ZIndex = 500 })
    local function curColor() return CUR.useColor and C.redHi or C.snow end
    local function buildCursor()
        for _, c in ipairs(cursor:GetChildren()) do c:Destroy() end
        local s = 24 * CUR.scale
        cursor.Size = UDim2.fromOffset(s, s)
        local col = curColor()
        if CUR.design == "Dot" then
            local d = New("Frame", { Parent = cursor, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.3, 0.3), BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = 501 })
            New("UICorner", { Parent = d, CornerRadius = UDim.new(1, 0) })
        elseif CUR.design == "Cross" then
            New("Frame", { Parent = cursor, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = 501 })
            New("Frame", { Parent = cursor, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = 501 })
        else
            local r = New("Frame", { Parent = cursor, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), BackgroundTransparency = 1, ZIndex = 501 })
            New("UICorner", { Parent = r, CornerRadius = UDim.new(1, 0) })
            Stroke(r, col, 2, 0)
        end
    end
    buildCursor()
    bind(RunService.RenderStepped, function()
        if not CUR.on then return end
        local cam = Cam()
        local loc = UIS:GetMouseLocation()
        if UIS.MouseBehavior == Enum.MouseBehavior.LockCenter and cam then loc = cam.ViewportSize / 2 end
        cursor.Position = UDim2.fromOffset(loc.X, loc.Y)
    end)
    onUnload(function() pcall(function() UIS.MouseIconEnabled = true end) end)
    WorldTab:Section("Cursor & Interface")
    WorldTab:Toggle("Enable Custom Cursor", false, function(v)
        CUR.on = v; cursor.Visible = v
        pcall(function() UIS.MouseIconEnabled = not v end)
    end)
    WorldTab:Selector("Cursor Design", { "Dot", "Cross", "Ring" }, "Dot", function(v) CUR.design = v; buildCursor() end)
    WorldTab:Slider("Cursor Artwork Scale", 0.5, 3, 1, 0.1, function(v) CUR.scale = v; buildCursor() end)
    WorldTab:Toggle("Enable Cursor Color", false, function(v) CUR.useColor = v; buildCursor() end)
    WorldTab:Toggle("Notifications", true, function(v) Viski.muteNotifs = not v end)

    WorldTab:Section("Bind Buttons")
    WorldTab:Toggle("Lock Bind Buttons", false, function(v) Viski.BindsLocked = v end)
    WorldTab:Button("Reset Bind Layout", function()
        for _, o in ipairs(Viski.Binds) do o.Reset() end
        Notify("Bind layout reset", 2)
    end)

    WorldTab:Section("Presets & Panic")
    WorldTab:Button("Panic", function()
        pcall(Act.StopFling)
        for _, t in ipairs(Viski.Panic) do pcall(function() t:Set(false) end) end
        for _, b in ipairs(Viski.Binds) do b.SetVisible(false) end
        Notify("Panic: everything is off", 2.5, C.redHi)
    end, C.red)

local InventoryTab = NewTab("Inventory Unlocker", "backpack")
do
    local Inventory = {
        alive = true,
        enabled = S.inventoryEnabled == true,
        maxItems = math.clamp(math.floor(tonumber(S.inventoryMaxItems) or 9999), 2, 9999),
        changed = {},
        warnings = {},
        generation = 0,
    }

    local function inventoryWarn(key, message)
        if Inventory.warnings[key] then return end
        Inventory.warnings[key] = true
        warn("[ViskiLoader Inventory] " .. message)
    end

    local debugLibrary = type(debug) == "table" and debug or {}
    local function resolveFunction(primary, fallback, external)
        if type(primary) == "function" then return primary end
        if type(fallback) == "function" then return fallback end
        if type(external) == "function" then return external end
    end

    local env = genv or _G
    local getGC = resolveFunction(getgc, nil, env.getgc)
    local readUpvalues = resolveFunction(debugLibrary.getupvalues, getupvalues, env.getupvalues)
    local writeUpvalue = resolveFunction(debugLibrary.setupvalue, setupvalue, env.setupvalue)
    local readInfo = resolveFunction(debugLibrary.getinfo, getinfo, env.getinfo)
    local readConstants = resolveFunction(debugLibrary.getconstants, getconstants, env.getconstants)
    local readName = resolveFunction(debugLibrary.info, nil, env.debug and env.debug.info)

    local statusLabel
    local function setInventoryStatus(message)
        if statusLabel then statusLabel:Set(message) end
    end

    local function isInventoryFunction(fn)
        local name
        if readInfo then
            local ok, info = pcall(readInfo, fn)
            if ok and type(info) == "table" then name = info.name end
        elseif readName then
            local ok, value = pcall(readName, fn, "n")
            if ok then name = value end
        end
        if name == "updateItemFrame" or name == "onItemEquipped" then return true end
        if readConstants then
            local ok, constants = pcall(readConstants, fn)
            if ok and type(constants) == "table" then
                local touch, equip = false, false
                for _, value in pairs(constants) do
                    if value == "TouchBinding" then touch = true end
                    if value == "EquipButton" then equip = true end
                end
                return touch and equip
            end
        end
        return false
    end

    local function writeAndVerify(fn, index, value)
        local ok, err = pcall(writeUpvalue, fn, index, value)
        if not ok then return false, tostring(err) end
        local readable, values = pcall(readUpvalues, fn)
        if not readable or type(values) ~= "table" or values[index] ~= value then
            return false, "upvalue verification failed"
        end
        return true
    end

    local function restoreInventoryOriginals()
        local allRestored = true
        for fn, slots in pairs(Inventory.changed) do
            local readable, values = pcall(readUpvalues, fn)
            if not readable or type(values) ~= "table" then
                allRestored = false
                inventoryWarn("restore-read", "Could not inspect changed values; restoration is pending.")
            else
                for index, saved in pairs(slots) do
                    local current = values[index]
                    if current == saved.original then
                        slots[index] = nil
                    elseif current ~= saved.last then
                        inventoryWarn("conflict", "A game value changed independently; left it untouched.")
                        slots[index] = nil
                    else
                        local ok, err = writeAndVerify(fn, index, saved.original)
                        if ok then slots[index] = nil
                        else
                            allRestored = false
                            inventoryWarn("restore-write", "Could not restore an original value: " .. tostring(err))
                        end
                    end
                end
            end
            if next(slots) == nil then Inventory.changed[fn] = nil end
        end
        return allRestored
    end

    local function applyInventoryLimit()
        if not (getGC and readUpvalues and writeUpvalue and (readInfo or readName or readConstants)) then
            setInventoryStatus("UNSUPPORTED | Executor debug functions unavailable")
            inventoryWarn("debug", "Required debug functions are unavailable; no inventory values were changed.")
            return 0
        end
        local ok, objects = pcall(getGC)
        if not ok or type(objects) ~= "table" then
            setInventoryStatus("ERROR | Could not scan client functions")
            inventoryWarn("scan", "getgc failed: " .. tostring(objects))
            return 0
        end

        local count = 0
        for _, fn in pairs(objects) do
            if type(fn) == "function" and (Inventory.changed[fn] or isInventoryFunction(fn)) then
                local readable, values = pcall(readUpvalues, fn)
                if readable and type(values) == "table" then
                    for index, value in pairs(values) do
                        if type(index) == "number" and index >= 1 and index % 1 == 0 and type(value) == "number" then
                            local slots = Inventory.changed[fn]
                            local saved = slots and slots[index]
                            -- The raw module targets the game's small client UI caps (3/10),
                            -- not server inventory ownership or item granting.
                            if saved or value == 10 or value == 3 then
                                if not saved then
                                    slots = slots or {}
                                    Inventory.changed[fn] = slots
                                    saved = { original = value, last = value }
                                    slots[index] = saved
                                end
                                if value == Inventory.maxItems then
                                    saved.last = Inventory.maxItems
                                    count = count + 1
                                elseif value == saved.last or value == saved.original then
                                    saved.last = Inventory.maxItems
                                    local applied = writeAndVerify(fn, index, Inventory.maxItems)
                                    if applied then count = count + 1
                                    else inventoryWarn("apply", "Could not write/verify a client UI limit.") end
                                else
                                    inventoryWarn("conflict", "A changed game value was left untouched.")
                                end
                            end
                        end
                    end
                end
            end
        end
        if count > 0 then
            setInventoryStatus("ON | Client UI limit: " .. Inventory.maxItems .. " | verified: " .. count)
        else
            setInventoryStatus("WAITING | Inventory UI function not found yet")
        end
        return count
    end

    local function requestInventoryApply()
        Inventory.generation = Inventory.generation + 1
        local token = Inventory.generation
        if not Inventory.enabled then
            local restored = restoreInventoryOriginals()
            setInventoryStatus(restored and "OFF | Original client values restored" or "OFF | Restore pending; press Retry")
            return
        end
        setInventoryStatus("Applying client-side UI limit...")
        task.spawn(function()
            for _, delayTime in ipairs({0.2, 0.8, 2.0}) do
                task.wait(delayTime)
                if not Inventory.alive or Inventory.generation ~= token or not Inventory.enabled then return end
                applyInventoryLimit()
            end
        end)
    end

    InventoryTab:Section("Inventory Unlimiter V5")
    InventoryTab:Label("Client-side inventory display limit only. This does not grant items, change server inventory, or bypass ownership checks. Requires executor debug functions supported by the raw module.")
    local inventoryToggle = InventoryTab:Toggle("Unlimit Inventory", Inventory.enabled, function(value)
        Inventory.enabled = value
        S.inventoryEnabled = value
        Save()
        requestInventoryApply()
    end)
    InventoryTab:Slider("Max Items", 2, 9999, Inventory.maxItems, 1, function(value)
        Inventory.maxItems = math.clamp(math.floor(value), 2, 9999)
        S.inventoryMaxItems = Inventory.maxItems
        Save()
        if Inventory.enabled then requestInventoryApply() end
    end)
    statusLabel = InventoryTab:Label("Initializing...")
    InventoryTab:Button("Reapply / Retry", function() requestInventoryApply() end, C.green)

    local inventoryCharacterConnection = bind(LP.CharacterAdded, function()
        task.wait(0.65)
        if Inventory.alive and Inventory.enabled then requestInventoryApply() end
    end)
    onUnload(function()
        if inventoryCharacterConnection then inventoryCharacterConnection:Disconnect(); inventoryCharacterConnection = nil end
        Inventory.alive = false
        Inventory.generation = Inventory.generation + 1
        restoreInventoryOriginals()
    end)

    requestInventoryApply()
end

----------------------------------------------------------------
-- ROLE TABS: Sheriff and Murderer
----------------------------------------------------------------------
local SheriffTab = GunTab
local MurdererTab = NewTab("Murderer", "sword")
do
    local function knife()
        local function find(parent)
            if not parent then return nil end
            local k = parent:FindFirstChild("Knife")
            if k and k:IsA("Tool") then return k end
        end
        local c = LP.Character
        local k = find(c)
        if k then return k end
        local src = find(LP:FindFirstChildOfClass("Backpack"))
        if src then
            local h = myHum()
            if h then pcall(function() h:EquipTool(src) end) end
            return find(c) or src
        end
    end
    local function stab(k, hrp)
    if not (k and hrp) then return false end
    local ev = k:FindFirstChild("Events") or k
    local candidates_stab, candidates_touch = {}, {}
    local function addIf(list, obj)
        if obj and obj:IsA("RemoteEvent") and not table.find(list, obj) then
            table.insert(list, obj)
        end
    end
    for _, name in ipairs({"KnifeStabbed", "Stabbed", "Stab", "KnifeStab", "Attack"}) do
        addIf(candidates_stab, ev:FindFirstChild(name))
        addIf(candidates_stab, k:FindFirstChild(name, true))
    end
    for _, name in ipairs({"HandleTouched", "Touched", "Hit", "Touch"}) do
        addIf(candidates_touch, ev:FindFirstChild(name))
        addIf(candidates_touch, k:FindFirstChild(name, true))
    end
    local handle = k:FindFirstChild("Handle", true)
    local ok = false
    pcall(function()
        if handle and type(firetouchinterest) == "function" then
            firetouchinterest(handle, hrp, 0)
            firetouchinterest(handle, hrp, 1)
            firetouchinterest(hrp, handle, 0)
            firetouchinterest(hrp, handle, 1)
            ok = true
        end
    end)
    for _, rem in ipairs(candidates_touch) do
        pcall(function() rem:FireServer(hrp) end)
        ok = true
    end
    for _, rem in ipairs(candidates_stab) do
        pcall(function() rem:FireServer() end)
        ok = true
    end
    return ok
end
    local function targets(filter)
        local out = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and not Viski.IsSafe(p) and (not filter or filter(p)) then
                local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
                local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                if h and r and h.Health > 0 then table.insert(out, r) end
            end
        end
        return out
    end
    MurdererTab:Section("Murderer Tools")
    MurdererTab:Button("Kill Sheriff", function()
        local k = knife()
        if not k then Notify("You need the knife for this", 2.5, C.redHi) return end
        local list = targets(function(p) return Roles.Get(p) == "sheriff" or Roles.Get(p) == "hero" end)
        if #list == 0 then Notify("No sheriff found", 2, C.redHi) return end
        for _, r in ipairs(list) do stab(k, r) end
    end)
    Viski.KillSheriff = function()
        local k = knife()
        if not k then return end
        for _, r in ipairs(targets(function(p) return Roles.Get(p) == "sheriff" or Roles.Get(p) == "hero" end)) do stab(k, r) end
    end
    local autoKill = false
    local AimLastAutoKill = 0
    Viski.PToggle(MurdererTab, "Auto Kill (when Murderer)", false, function(v) autoKill = v end)
    bind(RunService.Heartbeat, function()
        if not autoKill or myRole() ~= "murderer" then return end
        local k = knife()
        if not k then return end
        local now = os.clock()
        if now - (AimLastAutoKill or 0) < 0.8 then return end
        AimLastAutoKill = now
        for _, r in ipairs(targets()) do if r and r.Parent then stab(k, r) end end
    end)
    Viski.KillAll = function()
        local k = knife()
        if not k then return 0 end
        local list = targets()
        for _, r in ipairs(list) do stab(k, r) end
        return #list
    end
    MurdererTab:Button("Kill All", function()
        local k = knife()
        if not k then Notify("You need the knife for this", 2.5, C.redHi) return end
        local list = targets()
        for _, r in ipairs(list) do stab(k, r) end
        Notify("Stabbed " .. #list .. " player(s)", 2)
    end, C.redHi)
    SheriffTab:Section("Aimlock")
    local Aim = { enabled = false, smooth = 18, prediction = 0.12, targetPart = "Head", wallCheck = true, key = Enum.KeyCode.T, fov = false, fovRadius = 250, hPred = false, selected = nil }
    local function aimTarget()
        local best, bestDistance = nil, math.huge
        local camera = Cam()
        if not camera then return nil end
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LP and not Viski.IsSafe(player) then
                local character = player.Character
                local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                local root = character and character:FindFirstChild("HumanoidRootPart")
                local part = character and (character:FindFirstChild(Aim.targetPart) or root)
                local isMurderer = (Aim.selected ~= nil and player == Aim.selected) or (Aim.selected == nil and (Roles.Get(player) == "murderer" or playerHasTool(player, "Knife")))
                if isMurderer and humanoid and humanoid.Health > 0 and root and part then
                    local distance = (root.Position - (myHRP() and myHRP().Position or camera.CFrame.Position)).Magnitude
                    if distance < bestDistance then best, bestDistance = { player = player, part = part }, distance end
                end
            end
        end
        return best
    end
    Viski.PToggle(SheriffTab, "Enable Aimlock", false, function(v) Aim.enabled = v end)
    SheriffTab:Toggle("Aimlock Wall Check", true, function(v) Aim.wallCheck = v end)
    SheriffTab:Slider("Aimlock Smoothness", 1, 40, 18, 1, function(v) Aim.smooth = v end)
    SheriffTab:Slider("Aimlock Prediction", 0, 0.3, 0.12, 0.01, function(v) Aim.prediction = v end)
    SheriffTab:Selector("Aimlock Target Part", { "Head", "HumanoidRootPart" }, "Head", function(v) Aim.targetPart = v end)
    SheriffTab:Label("Targets the detected Murderer. Press T to toggle Aimlock.")
    bind(UIS.InputBegan, function(input, processed)
        if not processed and input.KeyCode == Aim.key and not UIS:GetFocusedTextBox() then
            Aim.enabled = not Aim.enabled
        end
    end)
    local aimStepName = "ViskiAimlock_" .. tostring(LP.UserId)
    RunService:BindToRenderStep(aimStepName, Enum.RenderPriority.Camera.Value + 1, function(dt)
        if not Viski.alive or not Aim.enabled then return end
        local camera = Cam()
        local target = aimTarget()
        if not camera or not target or not target.part or not target.part.Parent then return end
        local part = target.part
        if Aim.fov then
            local sp, onScreen = camera:WorldToViewportPoint(part.Position)
            if not onScreen or (Vector2.new(sp.X, sp.Y) - camera.ViewportSize / 2).Magnitude > Aim.fovRadius then return end
        end
        if Aim.wallCheck then
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { LP.Character, camera }
            local direction = part.Position - camera.CFrame.Position
            local hit = Workspace:Raycast(camera.CFrame.Position, direction, params)
            if hit and not hit.Instance:IsDescendantOf(target.player.Character) then return end
        end
        local velocity = part.AssemblyLinearVelocity
        local point = part.Position + (Aim.hPred and Vector3.new(velocity.X, 0, velocity.Z) or velocity) * Aim.prediction
        local desired = CFrame.lookAt(camera.CFrame.Position, point)
        local alpha = 1 - math.exp(-Aim.smooth * math.max(dt, 1/240))
        camera.CFrame = camera.CFrame:Lerp(desired, math.clamp(alpha, 0, 1))
    end)
    onUnload(function() pcall(function() RunService:UnbindFromRenderStep(aimStepName) end) end)

    -- RAW Silent Aim adapter: redirect only the game's Shoot remote while a live target is found.
    local Silent = { piercer = false, tr = { style = "Beam", width = 0.12, duration = 0.8, rainbow = false, impact = false, muzzle = false }, gun = false, knife = false, prediction = 0.12, part = "Head", tracer = false, wallCheck = true, wallbang = false, mode = "Noir", otherShots = false }
    Viski.Silent = Silent
    local function silentTarget()
        local best, bestDist = nil, math.huge
        local origin = myHRP() and myHRP().Position or (Cam() and Cam().CFrame.Position)
        if not origin then return nil end
        local desiredRole
        if Silent.force then desiredRole = "murderer"
        elseif Silent.wbRedirect then desiredRole = "murderer" -- Wallbang toggle: every gun shot goes to the murderer
        elseif Silent.gun and myRole() == "sheriff" then desiredRole = "murderer"
        elseif Silent.knife and myRole() == "murderer" then desiredRole = "sheriff" end
        local skipSafe = not (Silent.force or Silent.wbRedirect) -- Wallbang/force must always be able to pick the murderer
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP and not (skipSafe and Viski.IsSafe(plr)) then
                local ch = plr.Character
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                local root = ch and ch:FindFirstChild("HumanoidRootPart")
                local part = ch and (ch:FindFirstChild(Silent.part) or root)
                local role = Roles.Get(plr)
                if role == "unknown" or role == nil then
                    if playerHasTool(plr, "Knife") then role = "murderer"
                    elseif playerHasTool(plr, "Gun") then role = "sheriff" end
                elseif desiredRole == "murderer" and role ~= "murderer" and role ~= "dead" and role ~= "lobby"
                    and playerHasTool(plr, "Knife") then
                    role = "murderer" -- role data missing/stale, but he is holding the knife
                end
                local roleMatch = not desiredRole or role == desiredRole or (desiredRole == "sheriff" and role == "hero")
                if hum and hum.Health > 0 and root and part and roleMatch then
                    local d = (root.Position - origin).Magnitude
                    if d < bestDist then best, bestDist = { player = plr, part = part }, d end
                end
            end
        end
        return best
    end
    local function flashAt(pos, size, col, life)
        local fp = Instance.new("Part")
        fp.Anchored = true; fp.CanCollide = false; fp.CanQuery = false; fp.CanTouch = false; fp.Shape = Enum.PartType.Ball
        fp.Material = Enum.Material.Neon; fp.Color = col; fp.Size = Vector3.new(size, size, size); fp.Position = pos; fp.Parent = Workspace
        TweenService:Create(fp, TweenInfo.new(life), { Size = Vector3.new(size * 2.4, size * 2.4, size * 2.4), Transparency = 1 }):Play()
        task.delay(life + 0.05, function() fp:Destroy() end)
    end
    local function drawShot(fromPos, toPos, force)
        if not Silent.tracer and not force then return end
        local terrain = Workspace:FindFirstChildOfClass("Terrain")
        if not terrain then return end
        local tr = Silent.tr
        local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
        a0.WorldPosition, a1.WorldPosition = fromPos, toPos
        a0.Parent, a1.Parent = terrain, terrain
        local beam = Instance.new("Beam")
        beam.Name = "ViskiBulletTracer"; beam.Attachment0 = a0; beam.Attachment1 = a1
        beam.FaceCamera = true
        local w = tr.width
        if tr.style == "Thin" then w = w * 0.4 end
        beam.Width0 = w; beam.Width1 = w * 0.3
        beam.LightEmission = 1
        if tr.rainbow then
            local h = (os.clock() * 0.6) % 1
            beam.Color = ColorSequence.new(Color3.fromHSV(h, 1, 1), Color3.fromHSV((h + 0.3) % 1, 1, 1))
        elseif tr.style == "Neon" then
            beam.Color = ColorSequence.new(Color3.fromRGB(80, 220, 255), Color3.fromRGB(120, 90, 255))
        else
            beam.Color = ColorSequence.new(C.gold, C.redHi)
        end
        beam.Parent = terrain
        if tr.muzzle then flashAt(fromPos, 0.6, Color3.fromRGB(255, 220, 120), 0.15) end
        if tr.impact then flashAt(toPos, 0.8, Color3.fromRGB(255, 90, 90), 0.3) end
        task.delay(tr.duration, function() if beam then beam:Destroy() end; if a0 then a0:Destroy() end; if a1 then a1:Destroy() end end)
    end
    Viski.PToggle(MurdererTab, "Knife Target Redirect", false, function(v) Silent.knife = v end)
    local oldNamecall, silentHookInstalled
    local SILENT_GUN = { Shoot = true, ShootGun = true }
    local SILENT_KNIFE = { Throw = true, KnifeThrown = true, ThrowKnife = true }
    -- Returns a new argument table (with .n) when the shot should be redirected, otherwise nil.
    local function silentRewrite(remoteName, ...)
        local isShoot = SILENT_GUN[remoteName] and (Silent.gun or Silent.wbRedirect)
        local isKnife = SILENT_KNIFE[remoteName] and Silent.knife
        if not (isShoot or isKnife) then return nil end
        local target = silentTarget()
        if not (target and target.part and target.part.Parent) then return nil end
        local part = target.part
        -- Flat velocity-lead overshoots at close range (and against a moving target it's tuned for one distance only,
        -- so it over/undershoots at others). Ramp: no lead at point-blank, full Silent.prediction lead from 25 studs out.
        -- 25 is my own heuristic for this tool, not a game constant -- tune it if close range still feels off either way.
        local shooterHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
        local shooterPos = shooterHrp and shooterHrp.Position or (Cam() and Cam().CFrame.Position) or part.Position
        local ramp = Silent.leadRamp or 25
        local leadScale = 1
        if not Silent.snapBusy and ramp > 0 then -- Safe Wallbang (snapBusy) shoots from 6 studs on purpose and keeps its full lead
            leadScale = math.clamp((part.Position - shooterPos).Magnitude / ramp, 0, 1)
        end
        local aim = part.Position + part.AssemblyLinearVelocity * Silent.prediction * leadScale
        local bypassWall = Silent.wallbang == true
        if Silent.wallCheck and not bypassWall then
            local camera = Cam()
            if camera and target.player.Character then
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                params.FilterDescendantsInstances = { LP.Character, camera }
                local hit = Workspace:Raycast(camera.CFrame.Position, aim - camera.CFrame.Position, params)
                if hit and not hit.Instance:IsDescendantOf(target.player.Character) then return nil end
            end
        end
        local args = table.pack(...)
        local changed = false
        -- Safety only, never moves the aim point off the real target: CFrame.lookAt(o, aim) is undefined when o and aim
        -- coincide exactly (near-zero look vector). pcall catches that one degenerate case; on failure the shot keeps
        -- its original, unmodified CFrame instead of guessing a direction.
        for i = 1, math.min(args.n, 4) do
            local kind = typeof(args[i])
            if kind == "CFrame" then
                if i == 1 then
                    local o = args[i].Position
                    if bypassWall or (Silent.piercer and Silent.mode ~= "Tering") then
                        local dv = aim - o
                        if dv.Magnitude > 4 then o = aim - dv.Unit * 3 end
                    end
                    if (aim - o).Magnitude > 0.05 then
                        local okLook, cf = pcall(CFrame.lookAt, o, aim)
                        if okLook then args[i] = cf; changed = true end
                    end
                else
                    args[i] = CFrame.new(aim); changed = true
                end
            elseif kind == "Vector3" and i > 1 then
                local v = args[i]
                if v.Magnitude > 5 then
                    args[i] = aim
                else
                    local originPos = typeof(args[1]) == "CFrame" and args[1].Position or (Cam() and Cam().CFrame.Position) or aim
                    local dir = aim - originPos
                    args[i] = dir.Magnitude > 0.1 and dir.Unit * math.max(v.Magnitude, 1) or aim
                end
                changed = true
            end
        end
        if not changed then return nil end
        local camera = Cam()
        pcall(drawShot, camera and camera.CFrame.Position or aim, aim)
        return args
    end
    if type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" and type(newcclosure) == "function" then
        local ok, old = pcall(function()
            local previous
            previous = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
                -- NOTE: every instance method call inside this hook overwrites the engine's "current namecall
                -- method". We restore it with setnamecallmethod before calling the original, otherwise the
                -- original call runs as the wrong method and the shot silently never fires.
                local method = getnamecallmethod()
                if (method == "FireServer" or method == "InvokeServer") and Viski.alive and (Silent.gun or Silent.knife or Silent.snap or Silent.wbRedirect or (Viski.FX and Viski.FX.watch))
                    and not (type(checkcaller) == "function" and checkcaller()) then
                    local okName, remoteName = pcall(function() return self.Name end)
                    if okName then
                        if Silent.snap and not Silent.snapBusy and Silent.snapReady and SILENT_GUN[tostring(remoteName)] then
                            local okReady, ready = pcall(Silent.snapReady)
                            if okReady and ready then
                                local packed = table.pack(...)
                                task.spawn(Silent.snapFire, self, method, tostring(remoteName), packed)
                                if type(setnamecallmethod) == "function" then pcall(setnamecallmethod, method) end
                                return
                            end
                        end
                        local okRewrite, newArgs = pcall(silentRewrite, tostring(remoteName), ...)
                        if Viski.FX and Viski.FX.watch and Viski.FX.onRemote then
                            if okRewrite and newArgs then
                                pcall(task.defer, Viski.FX.onRemote, tostring(remoteName), table.unpack(newArgs, 1, newArgs.n))
                            else
                                pcall(task.defer, Viski.FX.onRemote, tostring(remoteName), ...)
                            end
                        end
                        if type(setnamecallmethod) == "function" then pcall(setnamecallmethod, method) end
                        if okRewrite and newArgs then
                            return previous(self, table.unpack(newArgs, 1, newArgs.n))
                        end
                    end
                end
                if type(setnamecallmethod) == "function" then pcall(setnamecallmethod, method) end
                return previous(self, ...)
            end))
            return previous
        end)
        if ok and type(old) == "function" then
            oldNamecall = old; silentHookInstalled = true
            Viski.FX = Viski.FX or { watch = false }
            Viski.FX.hooked = true
        end
    end
    onUnload(function() Silent.gun, Silent.knife, Silent.tracer, Silent.wallbang, Silent.force = false, false, false, false, false; Silent.wbRedirect = false end)

    ------------------------------------------------------------------
    -- WALLBANG SHOOT (Sheriff): every gun shot goes to the murderer, however far away he is.
    -- How: the shot you fire is held back, you are moved right behind the murderer (server-side position), the shot is
    -- re-fired at his head with Silent Aim + Wallbang + Piercer, then you snap back to where you were.
    -- The server still validates the shot, so this is not a promise of a hit; it removes the distance and the walls.
    ------------------------------------------------------------------
    do
        local Snap = { last = 0, cooldown = 1.0, stand = 6,
            shots = 1,                 -- one shot per trigger pull, then you leave (was 2)
            part = "HumanoidRootPart", -- aim part for the snapped shot; steadier than Head while he runs or jumps
        }
        -- UNTESTED assumption: GetNetworkPing is one way, so the round trip is twice that. Used to lead a moving murderer.
        local function snapRtt()
            local p = 0.1
            pcall(function() p = LP:GetNetworkPing() end)
            return math.clamp(p * 2, 0.04, 0.4)
        end
        Snap.lead = snapRtt     -- where you stand: his position plus velocity x lead
        Snap.aimLead = snapRtt  -- Silent.prediction used for the snapped shot only
        Snap.afterShot = function() return math.clamp(snapRtt() * 0.5 + 0.06, 0.08, 0.3) end -- stay this long after firing
        local function murdererTarget()
            local pg, pf = Silent.gun, Silent.force
            Silent.gun, Silent.force = true, true
            local okT, t = pcall(silentTarget)
            Silent.gun, Silent.force = pg, pf
            if okT and t and t.player and t.player.Character then return t end
            return nil
        end
        Silent.snapReady = function()
            if not Viski.alive then return false end
            local r = myRole()
            if r ~= "sheriff" and r ~= "hero" then return false end
            if os.clock() - Snap.last < Snap.cooldown then return false end
            if not myHRP() then return false end
            return murdererTarget() ~= nil
        end
        local function sendShot(remote, method, args)
            -- called from our own thread: checkcaller() is true, so the hook lets it through untouched
            if method == "InvokeServer" then
                pcall(function() return remote:InvokeServer(table.unpack(args, 1, args.n)) end)
            else
                pcall(function() remote:FireServer(table.unpack(args, 1, args.n)) end)
            end
        end
        Silent.snapFire = function(remote, method, remoteName, packed)
            if Silent.snapBusy then return end
            Silent.snapBusy = true
            Snap.last = os.clock()
            local hrp = myHRP()
            local home = hrp and hrp.CFrame
            local saved = { Silent.gun, Silent.wallbang, Silent.piercer, Silent.force }
            local fired = false
            local okRun, err = pcall(function()
                local tgt = murdererTarget()
                if not (hrp and tgt) then return end
                local tChar = tgt.player.Character
                local function standCF()
                    local tr = tChar and tChar:FindFirstChild("HumanoidRootPart")
                    if not tr then return nil end
                    local base = tr.Position + tr.AssemblyLinearVelocity * Snap.lead()
                    local pos = base - tr.CFrame.LookVector * Snap.stand
                    return CFrame.lookAt(pos, Vector3.new(base.X, pos.Y, base.Z))
                end
                local function hold(seconds)
                    local t0 = os.clock()
                    repeat
                        local cf = standCF()
                        if cf and hrp.Parent then
                            hrp.CFrame = cf
                            hrp.AssemblyLinearVelocity = Vector3.zero
                        end
                        RunService.Heartbeat:Wait()
                    until os.clock() - t0 >= seconds or not Viski.alive
                end
                local ping = 0.1
                pcall(function() ping = LP:GetNetworkPing() end)
                hold(math.clamp(ping * 2 + 0.1, 0.12, 0.6)) -- let the server see the new position first
                for attempt = 1, Snap.shots do
                    local hum = tChar:FindFirstChildOfClass("Humanoid")
                    if not hum or hum.Health <= 0 then break end
                    Silent.gun, Silent.wallbang, Silent.piercer, Silent.force = true, true, true, true
                    local savedPred, savedPart = Silent.prediction, Silent.part
                    Silent.prediction, Silent.part = Snap.aimLead(), Snap.part
                    local okRw, newArgs = pcall(silentRewrite, remoteName, table.unpack(packed, 1, packed.n))
                    Silent.prediction, Silent.part = savedPred, savedPart
                    Silent.gun, Silent.wallbang, Silent.piercer, Silent.force = saved[1], saved[2], saved[3], saved[4]
                    if not (okRw and type(newArgs) == "table") then newArgs = packed end
                    sendShot(remote, method, newArgs)
                    fired = true
                    hold(Snap.afterShot())
                end
            end)
            Silent.gun, Silent.wallbang, Silent.piercer, Silent.force = saved[1], saved[2], saved[3], saved[4]
            if hrp and hrp.Parent and home then
                hrp.CFrame = home
                hrp.AssemblyLinearVelocity = Vector3.zero
            end
            if not fired then sendShot(remote, method, packed) end -- no murderer found after all: let the original shot through
            if not okRun then Notify("Wallbang Shoot error: " .. tostring(err), 3, C.redHi) end
            Silent.snapBusy = false
        end
    end
    SheriffTab:Section("Wallbang")
    Viski.PToggle(SheriffTab, "Wallbang", false, function(v)
        Silent.wallbang = v; Silent.wbRedirect = v; Silent.tracer = v or Silent.snap == true
        if v then
            if Silent.prevFast == nil then Silent.prevFast = Roles.fast or false end
            Roles.fast = true -- role scan every 0.2 s so the murderer is known the moment you shoot
        elseif Silent.prevFast ~= nil then
            Roles.fast = Silent.prevFast
            Silent.prevFast = nil
        end
    end)
    SheriffTab:Label("While on, every gun shot you fire is redirected to the murderer and skips the wall raycheck, so it goes through walls. You are not teleported. Works without Silent Aim; Gun Aura reads the same flag. The server still has to accept the hit.")
    if not silentHookInstalled then
        SheriffTab:Label("Wallbang needs hookmetamethod, getnamecallmethod and newcclosure; this executor is missing one, so it cannot redirect shots.")
    end
    Viski.PToggle(SheriffTab, "Safe Wallbang", false, function(v)
        Silent.snap = v; Silent.tracer = v or Silent.wallbang == true
    end)
    SheriffTab:Label("Safe Wallbang: does not shoot through walls. When you shoot, you are teleported right behind the murderer, the shot is fired at him, and you snap straight back to where you were. Sheriff only. If both Wallbang and Safe Wallbang are on, Safe Wallbang goes first.")
    onUnload(function() Silent.snap, Silent.snapBusy = false, false end)


    ------------------------------------------------------------------
    -- KILL AURA (green shield that grows with the range)
    ------------------------------------------------------------------
    local Aura = { enabled = false, range = 20, transparency = 0.7, last = 0 }
    local shield
    local function destroyShield() if shield then pcall(function() shield:Destroy() end); shield = nil end end
    local function ensureShield()
        if shield and shield.Parent then return shield end
        shield = Instance.new("Part")
        shield.Name = "ViskiAuraShield"; shield.Shape = Enum.PartType.Ball
        shield.Anchored = true; shield.CanCollide = false; shield.CanQuery = false; shield.CanTouch = false
        shield.CastShadow = false; shield.Material = Enum.Material.SmoothPlastic
        shield.Color = Color3.fromRGB(70, 255, 130)
        shield.Parent = Workspace
        return shield
    end
    MurdererTab:Section("Kill Aura")
    Viski.PToggle(MurdererTab, "Kill Aura", false, function(v) Aura.enabled = v; if not v then destroyShield() end end)
    MurdererTab:Slider("Aura Range", 5, 100, 20, 1, function(v) Aura.range = v end, function(v) return v .. " studs" end)
    MurdererTab:Slider("Shield Transparency", 0.1, 0.95, 0.7, 0.05, function(v) Aura.transparency = v end)
    MurdererTab:Label("Stabs everyone inside the green shield while you hold the Knife. Bigger range = bigger shield.")
    bind(RunService.Heartbeat, function()
        if not Aura.enabled or not Viski.alive then return end
        local hrp = myHRP()
        if not hrp then destroyShield() return end
        local s = ensureShield()
        local d = Aura.range * 2
        if s.Size.X ~= d then s.Size = Vector3.new(d, d, d) end
        s.CFrame = hrp.CFrame
        if s.Transparency ~= Aura.transparency then s.Transparency = Aura.transparency end
        local now = os.clock()
        if now - Aura.last < 0.3 then return end
        Aura.last = now
        local k = knife()
        if not k then return end
        for _, r in ipairs(targets()) do
            if r.Parent and (r.Position - hrp.Position).Magnitude <= Aura.range then stab(k, r) end
        end
    end)
    onUnload(function() Aura.enabled = false; destroyShield() end)

    ------------------------------------------------------------------
    -- KNIFE AURA (raw "Knife Aura" hostage: players inside the shield are held in front of you)
    ------------------------------------------------------------------
    local KA = { enabled = false, range = 20, show = true, transparency = 0.7, held = {}, warned = false }
    local kaShield
    local function kaDestroyShield() if kaShield then pcall(function() kaShield:Destroy() end); kaShield = nil end end
    local function kaEnsureShield()
        if kaShield and kaShield.Parent then return kaShield end
        kaShield = Instance.new("Part")
        kaShield.Name = "ViskiKnifeAuraShield"; kaShield.Shape = Enum.PartType.Ball
        kaShield.Anchored = true; kaShield.CanCollide = false; kaShield.CanQuery = false; kaShield.CanTouch = false
        kaShield.CastShadow = false; kaShield.Material = Enum.Material.SmoothPlastic
        kaShield.Color = Color3.fromRGB(70, 255, 130)
        kaShield.Parent = Workspace
        return kaShield
    end
    local function kaReleaseAll()
        for p, root in pairs(KA.held) do
            if root and root.Parent then pcall(function() root.Anchored = false end) end
            KA.held[p] = nil
        end
    end
    MurdererTab:Section("Knife Aura")
    Viski.PToggle(MurdererTab, "Knife Aura", false, function(v)
        KA.enabled = v; KA.warned = false
        if not v then kaReleaseAll(); kaDestroyShield() end
    end)
    MurdererTab:Slider("Knife Aura Distance", 5, 100, 20, 1, function(v) KA.range = v end, function(v) return v .. " studs" end)
    MurdererTab:Toggle("Show Aura", true, function(v) KA.show = v end)
    MurdererTab:Slider("Aura Transparency", 0, 0.95, 0.7, 0.05, function(v) KA.transparency = v end, function(v) return math.floor(v * 100 + 0.5) .. "%" end)
    MurdererTab:Label("Murderer only. Everyone inside the green shield is held 5 studs in front of you until they die, you turn the aura off, or you stop being the Murderer. Distance = shield radius. Show Aura hides only the shield; the aura keeps working.")
    bind(RunService.Heartbeat, function()
        if not KA.enabled or not Viski.alive then return end
        local hrp = myHRP()
        if not hrp or myRole() ~= "murderer" then
            kaReleaseAll(); kaDestroyShield()
            if hrp and not KA.warned then KA.warned = true; Notify("Knife Aura: you must be the Murderer", 2, C.redHi) end
            return
        end
        KA.warned = false
        if KA.show then
            local s = kaEnsureShield()
            local d = KA.range * 2
            if s.Size.X ~= d then s.Size = Vector3.new(d, d, d) end
            s.CFrame = hrp.CFrame
            if s.Transparency ~= KA.transparency then s.Transparency = KA.transparency end
        else
            kaDestroyShield()
        end
        local front = hrp.CFrame * CFrame.new(0, 0, -5)
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LP and not Viski.IsSafe(pl) then
                local ch = pl.Character
                local r = ch and ch:FindFirstChild("HumanoidRootPart")
                local h = ch and ch:FindFirstChildOfClass("Humanoid")
                if r and h and h.Health > 0 then
                    if KA.held[pl] == r then
                        r.CFrame = front
                    elseif not KA.held[pl] and (r.Position - hrp.Position).Magnitude <= KA.range then
                        KA.held[pl] = r
                        r.Anchored = true
                        r.CFrame = front
                    end
                elseif KA.held[pl] then
                    KA.held[pl] = nil
                end
            end
        end
    end)
    onUnload(function() KA.enabled = false; kaReleaseAll(); kaDestroyShield() end)

    ------------------------------------------------------------------
    -- THROW KNIFE BUTTON (raw fn51 throw + its button settings)
    ------------------------------------------------------------------
    local TK = { mode = "Normal", size = "Medium", shape = "Square", busy = false, nextAt = 0, cooldown = 0.4, offset = 2.8 }
    local TK_W = { Small = 135, Medium = 170, Large = 210 }
    local TK_H = { Small = 52, Medium = 70, Large = 86 }
    local tkBtn
    local function tkApply()
        if not tkBtn then return end
        local h, w = TK_H[TK.size] or 70, TK_W[TK.size] or 170
        if TK.shape == "Square" then
            local sq = math.floor(h * 1.25 + 0.5)
            tw(tkBtn.Button, { Size = UDim2.fromOffset(sq, sq) }, 0.2, BACK)
            tkBtn.Corner.CornerRadius = UDim.new(0, 8)
        else
            tw(tkBtn.Button, { Size = UDim2.fromOffset(w, h) }, 0.2, BACK)
            tkBtn.Corner.CornerRadius = UDim.new(0, 12)
        end
    end
    local function tkPickTarget()
        local me = myHRP()
        if not me then return nil end
        local best, bestD = nil, math.huge
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LP and not Viski.IsSafe(pl) then
                local ch = pl.Character
                local r = ch and ch:FindFirstChild("HumanoidRootPart")
                local h = ch and ch:FindFirstChildOfClass("Humanoid")
                if r and h and h.Health > 0 then
                    local d = (r.Position - me.Position).Magnitude
                    if d < bestD then best, bestD = pl, d end
                end
            end
        end
        return best
    end
    local function tkThrow()
        local me = myHRP()
        if not (me and myHum()) then return false end
        local k = knife()
        if not k then Notify("Knife not found - you must be the Murderer", 2, C.redHi) return false end
        local target = tkPickTarget()
        local tch = target and target.Character
        local tr = tch and tch:FindFirstChild("HumanoidRootPart")
        if not tr then Notify("No target found", 2, C.redHi) return false end
        local th = tch:FindFirstChildOfClass("Humanoid")
        local move = th and th.MoveDirection or Vector3.new()
        local n2 = TK.offset + 1
        local aim = tr.Position + tr.AssemblyLinearVelocity * Vector3.new(0.75, 0.5, 0.75) * n2 / 15 + move * n2
        local hand = LP.Character and (LP.Character:FindFirstChild("RightHand") or LP.Character:FindFirstChild("Right Arm"))
        local pos = hand and hand.Position or me.Position
        if TK.mode == "Behind Walls" then
            local unit
            if move.Magnitude <= 0.001 then
                local flat = tr.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
                unit = flat.Magnitude > 0.001 and flat.Unit or tr.CFrame.LookVector
            else
                unit = move.Unit
            end
            pos = aim + unit * 1.35 + Vector3.new(0, 0.8, 0)
        end
        local ev = k:FindFirstChild("Events") or k:WaitForChild("Events", 1)
        local rem = ev and (ev:FindFirstChild("KnifeThrown") or ev:WaitForChild("KnifeThrown", 1))
        if not (rem and rem:IsA("RemoteEvent")) then Notify("Knife remote not found", 2, C.redHi) return false end
        local handle = k:FindFirstChild("Handle")
        local origin = handle and handle.CFrame or CFrame.new(pos)
        local ok = pcall(function() rem:FireServer(origin, CFrame.new(aim)) end)
        if not ok then Notify("Throw failed", 2, C.redHi) end
        return ok
    end
    local function tkTrigger()
        local now = os.clock()
        if TK.busy or now < TK.nextAt then return end
        TK.busy = true; TK.nextAt = now + TK.cooldown
        task.spawn(function() pcall(tkThrow); TK.busy = false end)
    end
    MurdererTab:Section("Throw Knife")
    tkBtn = Viski.MakeBind("Throw", Viski.BindPos.throwknife, tkTrigger)
    tkBtn.Locked = true -- raw default: draggable = false
    MurdererTab:Toggle("Throw Knife Button", false, function(v) tkBtn.SetVisible(v) end)
    MurdererTab:Selector("Throw Knife Mode", { "Normal", "Behind Walls" }, "Normal", function(v) TK.mode = v end)
    MurdererTab:Selector("Throw Knife Button Size", { "Small", "Medium", "Large" }, "Medium", function(v) TK.size = v; tkApply() end)
    MurdererTab:Selector("Throw Knife Button Shape", { "Square", "Rectangle" }, "Square", function(v) TK.shape = v; tkApply() end)
    MurdererTab:ColorInput("Throw Knife Icon Color", Viski.BindColor or C.gold, function(col)
        tkBtn.Stroke.Color = col; tkBtn.Label.TextColor3 = col
    end)
    MurdererTab:Toggle("Throw Knife Button Draggable", false, function(v) tkBtn.Locked = not v end)
    local tkKey = MurdererTab:Keybind("Throw Knife Keybind", "Z", nil)
    bind(UIS.InputBegan, function(i, gp)
        if gp or i.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local key = tkKey.Get()
        if key ~= "" and i.KeyCode.Name == key then tkTrigger() end
    end)
    tkApply()

    ------------------------------------------------------------------
    -- KILL PLAYERS (right side panel of the Murderer tab)
    ------------------------------------------------------------------
    do
        local function killPlayer(p)
    if not p or not p.Parent then return end
    if Viski.IsSafe(p) then Notify("Safe player - skipped", 2, C.gold) return end
    local k = knife()
    if not k then
        local bp = LP:FindFirstChildOfClass("Backpack")
        if bp then
            local kb = bp:FindFirstChild("Knife")
            if kb and kb:IsA("Tool") then
                local hum = myHum()
                if hum then pcall(function() hum:EquipTool(kb) end) end
                task.wait(0.15)
                k = knife()
            end
        end
    end
    if not k then Notify("You need the Knife (Murderer) to kill players", 2.5, C.redHi) return end
    task.spawn(function()
        for _ = 1, 6 do
            local ch = p.Character
            local r = ch and (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("Head"))
            local h = ch and ch:FindFirstChildOfClass("Humanoid")
            if not (r and h) or h.Health <= 0 then break end
            if k.Parent ~= LP.Character then
                local hum = myHum()
                if hum then pcall(function() hum:EquipTool(k) end) end
                task.wait(0.1)
            end
            stab(k, r)
            task.wait(0.12)
        end
        local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
        if not h or h.Health <= 0 then Notify("Killed " .. p.DisplayName, 2, C.green)
        else Notify("Could not kill " .. p.DisplayName, 2, C.redHi) end
    end)
end
        Viski.KillPlayer = killPlayer -- used by the knife button in the Profile popup
        onUnload(function() Viski.KillPlayer = nil end)
        local holder, scroll = MurdererTab.Holder, MurdererTab.Scroll
        scroll.Size = UDim2.new(0.56, -4, 1, 0)
        local panel = New("Frame", { Parent = holder, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 0),
            Size = UDim2.new(0.44, -4, 1, -4), BackgroundColor3 = C.card, BorderSizePixel = 0, ZIndex = 5 })
        Corner(panel, 10); Stroke(panel, C.line, 1, 0.55)
        New("TextLabel", { Parent = panel, Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 20), BackgroundTransparency = 1,
            Text = "Kill Players", TextColor3 = C.gold, Font = Enum.Font.GothamBlack, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6 })
        New("TextLabel", { Parent = panel, Position = UDim2.fromOffset(10, 27), Size = UDim2.new(1, -20, 0, 30), BackgroundTransparency = 1,
            Text = "instant kill players, you dont need to go him.", TextColor3 = C.dim, Font = Enum.Font.Gotham, TextSize = 11,
            TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 6 })
        local list = New("ScrollingFrame", { Parent = panel, Position = UDim2.fromOffset(6, 62), Size = UDim2.new(1, -12, 1, -68),
            BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.gold,
            AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 6 })
        New("UIListLayout", { Parent = list, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
        local ROW = 46
        local sig
        local function build(players)
            for _, c in ipairs(list:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
            for i, p in ipairs(players) do
                local role = Roles.Get(p)
                local col = Roles.color[role]
                local row = New("Frame", { Parent = list, Size = UDim2.new(1, -4, 0, ROW), BackgroundColor3 = C.bg, BorderSizePixel = 0, LayoutOrder = i, ZIndex = 7 })
                Corner(row, 10); Stroke(row, col, 1.4, 0.4)
                local av = New("ImageLabel", { Parent = row, Position = UDim2.fromOffset(6, (ROW - 32) / 2), Size = UDim2.fromOffset(32, 32),
                    BackgroundColor3 = C.card, ZIndex = 8, ImageTransparency = (role == "dead" or role == "lobby") and 0.4 or 0,
                    Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=100&h=100" })
                New("UICorner", { Parent = av, CornerRadius = UDim.new(1, 0) })
                Stroke(av, col, 2)
                New("TextLabel", { Parent = row, Position = UDim2.fromOffset(44, 6), Size = UDim2.new(1, -90, 0, 18), BackgroundTransparency = 1,
                    Text = p.DisplayName, TextColor3 = col, Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 8 })
                New("TextLabel", { Parent = row, Position = UDim2.fromOffset(44, 24), Size = UDim2.new(1, -90, 0, 16), BackgroundTransparency = 1,
                    Text = Roles.label[role] or role, TextColor3 = col, TextTransparency = 0.25, Font = Enum.Font.Gotham, TextSize = 11,
                    TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8 })
                local skull = New("TextButton", { Parent = row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0),
                    Size = UDim2.fromOffset(34, 34), BackgroundColor3 = C.red, Text = "", TextColor3 = Color3.new(1, 1, 1),
                    Font = Enum.Font.GothamBold, TextSize = 20, AutoButtonColor = false, ZIndex = 9 })
                Corner(skull, 8)
                Viski.Icon(skull, "skull", 20)
                skull.MouseButton1Click:Connect(function() killPlayer(p) end)
            end
        end
        task.spawn(function()
            while Viski.alive do
                if holder.Visible then
                    local players = Roles.Sorted(false, false)
                    local parts = {}
                    for _, p in ipairs(players) do parts[#parts + 1] = p.UserId .. ":" .. tostring(Roles.Get(p)) end
                    local s = table.concat(parts, ",")
                    if s ~= sig then sig = s; pcall(build, players) end
                end
                task.wait(0.5)
            end
        end)
    end

    ------------------------------------------------------------------
    -- EXTRAS: gun utilities • aimlock extras • tracers • knife utilities • bind buttons
    ------------------------------------------------------------------
    do
        local GunX = { trigger = false, trigWall = true, trigPred = false, aura = false, auraRange = 60 }
        local autoMurd = { on = false, delay = 0.6, last = 0 }
        -- returns the Gun tool in the character (equips it from the backpack first), or nil
        local function equipGun()
            local ch = LP.Character
            local inHand = ch and ch:FindFirstChild("Gun")
            if inHand and inHand:IsA("Tool") then return inHand end
            local bp = LP:FindFirstChildOfClass("Backpack")
            local src = bp and bp:FindFirstChild("Gun")
            if src and src:IsA("Tool") then
                local h = myHum()
                if h then pcall(function() h:EquipTool(src) end) end
                return (ch and ch:FindFirstChild("Gun")) or src
            end
            return nil
        end
        local function shootMurderer()
            local g = equipGun()
            if not g then Notify("You need the gun", 2, C.redHi) return false end
            local pg, pf = Silent.gun, Silent.force
            Silent.gun, Silent.force = true, true
            pcall(function() g:Activate() end)
            task.delay(0.4, function() Silent.gun, Silent.force = pg, pf end)
            return true
        end
        Viski.ShootMurderer = shootMurderer

        SheriffTab:Section("Gun Utilities")
        Viski.PToggle(SheriffTab, "Gun Trigger Bot", false, function(v) GunX.trigger = v end)
        SheriffTab:Toggle("Gun Trigger Bot Wall Check", true, function(v) GunX.trigWall = v end)
        SheriffTab:Toggle("Apply Prediction On Gun Trigger Bot", false, function(v) GunX.trigPred = v end)
        Viski.PToggle(SheriffTab, "Auto Shoot Murderer", false, function(v) autoMurd.on = v end)
        SheriffTab:Slider("Auto Shoot Delay", 0.1, 3, 0.6, 0.1, function(v) autoMurd.delay = v end, function(v) return string.format("%.1f s", v) end)
        Viski.PToggle(SheriffTab, "Gun Aura", false, function(v) GunX.aura = v end)
        SheriffTab:Slider("Gun Aura Range", 10, 300, 60, 5, function(v) GunX.auraRange = v end, function(v) return v .. " studs" end)
        SheriffTab:Toggle("Piercer Bullet", false, function(v) Silent.piercer = v end)
        SheriffTab:Label("Piercer: the shot starts right next to the target, so walls in between don't block it. Use it together with Silent Aim.")

        local trigArmed = true
        local trigParams, trigCh
        bind(RunService.RenderStepped, function()
            if not GunX.trigger or not Viski.alive then return end
            local ch = LP.Character
            if not (ch and ch:FindFirstChild("Gun")) then return end
            local cam = Cam()
            local m = Roles.Find("murderer")
            if m and Viski.IsSafe(m) then m = nil end
            local mc = m and m ~= LP and m.Character
            if not (cam and mc) then return end
            local loc = UIS:GetMouseLocation()
            if UIS.MouseBehavior == Enum.MouseBehavior.LockCenter then loc = cam.ViewportSize / 2 end
            local ray = cam:ViewportPointToRay(loc.X, loc.Y)
            if not trigParams then trigParams = RaycastParams.new(); trigParams.FilterType = Enum.RaycastFilterType.Exclude end
            if trigCh ~= ch then trigCh = ch; trigParams.FilterDescendantsInstances = { ch } end
            local params = trigParams
            local onTarget = false
            local root = mc:FindFirstChild("HumanoidRootPart")
            if GunX.trigWall then
                local hit = Workspace:Raycast(ray.Origin, ray.Direction * 600, params)
                if hit and hit.Instance:IsDescendantOf(mc) then onTarget = true end
            elseif root then
                local pos = root.Position + (GunX.trigPred and root.AssemblyLinearVelocity * Silent.prediction or Vector3.zero)
                local v = pos - ray.Origin
                local proj = v:Dot(ray.Direction)
                if proj > 0 then onTarget = (v - ray.Direction * proj).Magnitude < 2.5 end
            end
            if onTarget and trigArmed then trigArmed = false; shootMurderer()
            elseif not onTarget then trigArmed = true end
        end)
        task.spawn(function()
            local last = 0
            while Viski.alive do
                task.wait(0.15)
                if GunX.aura and playerHasTool(LP, "Gun") and os.clock() - last > 0.9 then
                    local m = Roles.Find("murderer")
                    if m and Viski.IsSafe(m) then m = nil end
                    local mr = m and m ~= LP and m.Character and m.Character:FindFirstChild("HumanoidRootPart")
                    local me = myHRP()
                    if mr and me and Viski.IsAlive(m) and (mr.Position - me.Position).Magnitude <= GunX.auraRange then
                        local clear = true
                        if not Silent.wallbang then
                            local params = RaycastParams.new()
                            params.FilterType = Enum.RaycastFilterType.Exclude
                            params.FilterDescendantsInstances = { LP.Character }
                            local hit = Workspace:Raycast(me.Position, mr.Position - me.Position, params)
                            if hit and not hit.Instance:IsDescendantOf(m.Character) then clear = false end
                        end
                        if clear then last = os.clock(); shootMurderer() end
                    end
                end
            end
        end)
        task.spawn(function()
            while Viski.alive do
                task.wait(0.1)
                if autoMurd.on and os.clock() - autoMurd.last >= autoMurd.delay and playerHasTool(LP, "Gun") then
                    local m = Roles.Find("murderer")
                    if m and m ~= LP and Viski.IsAlive(m) and not Viski.IsSafe(m) then
                        autoMurd.last = os.clock()
                        shootMurderer()
                    end
                end
            end
        end)

        -- shoot murder + aimlock bind buttons
        SheriffTab:Section("Shoot Murder & Aimlock Buttons")
        SheriffTab:Button("Shoot Murder", function() shootMurderer() end, C.red)
        local shootBind = Viski.MakeBind("Shoot", Viski.BindPos.shoot, function() shootMurderer() end)
        Viski.BindUI(SheriffTab, "Shoot Murder", shootBind, 10)
        local aimBind
        aimBind = Viski.MakeBind("Aim", Viski.BindPos.aim, function() Aim.enabled = not Aim.enabled; aimBind.SetActive(Aim.enabled) end)
        Viski.BindUI(SheriffTab, "Aimlock", aimBind, 10)

        -- aimlock extras
        SheriffTab:Section("Aimlock Extras")
        local fovC = New("Frame", { Parent = Gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(500, 500), BackgroundTransparency = 1, Visible = false, ZIndex = 90 })
        New("UICorner", { Parent = fovC, CornerRadius = UDim.new(1, 0) }); Stroke(fovC, C.gold, 1.5, 0.35)
        onUnload(function() pcall(function() fovC:Destroy() end) end)
        SheriffTab:Toggle("Aimlock FOV Check", false, function(v) Aim.fov = v; fovC.Visible = v end)
        SheriffTab:Slider("Aimlock FOV Radius", 50, 800, 250, 10, function(v) Aim.fovRadius = v; fovC.Size = UDim2.fromOffset(v * 2, v * 2) end)
        SheriffTab:Toggle("Aimlock Horizontal Prediction", false, function(v) Aim.hPred = v end)
        local autoPred = false
        SheriffTab:Toggle("Auto Prediction", false, function(v) autoPred = v end)
        task.spawn(function()
            local stats = game:GetService("Stats")
            while Viski.alive do
                task.wait(1)
                if autoPred then
                    pcall(function()
                        local ping = stats.Network.ServerStatsItem["Data Ping"]:GetValue()
                        local pr = math.clamp(ping / 1000 * 1.1, 0.04, 0.3)
                        Aim.prediction, Silent.prediction = pr, pr
                    end)
                end
            end
        end)
        local aimLbl = SheriffTab:Label("Aimlock target: <b>Auto Murderer</b>")
        local function aimLabel() aimLbl:Set("Aimlock target: <b>" .. (Aim.selected and Aim.selected.DisplayName or "Auto Murderer") .. "</b>") end
        SheriffTab:Button("Next Aimlock Target", function()
            local list = {}
            for _, pl in ipairs(Players:GetPlayers()) do if pl ~= LP then list[#list + 1] = pl end end
            table.sort(list, function(a, b) return string.lower(a.Name) < string.lower(b.Name) end)
            local idx = 0
            for i, pl in ipairs(list) do if pl == Aim.selected then idx = i end end
            Aim.selected = list[idx + 1]   -- after the last player it goes back to Auto Murderer
            aimLabel()
        end)
        SheriffTab:Button("Clear Aimlock Player Selection", function() Aim.selected = nil; aimLabel() end)

        -- tracer settings
        SheriffTab:Section("Tracer Settings")
        SheriffTab:Label("These tracer settings belong to Wallbang: its shots are drawn while Wallbang is on.")
        SheriffTab:Selector("Tracer Style", { "Beam", "Neon", "Thin" }, "Beam", function(v) Silent.tr.style = v end)
        SheriffTab:Slider("Tracer Width", 0.05, 0.6, 0.12, 0.01, function(v) Silent.tr.width = v end)
        SheriffTab:Slider("Tracer Duration", 0.2, 3, 0.8, 0.1, function(v) Silent.tr.duration = v end, function(v) return v .. " s" end)
        SheriffTab:Toggle("Rainbow Tracers", false, function(v) Silent.tr.rainbow = v end)
        SheriffTab:Toggle("Impact Effect", false, function(v) Silent.tr.impact = v end)
        SheriffTab:Toggle("Muzzle Flash", false, function(v) Silent.tr.muzzle = v end)
        SheriffTab:Toggle("Show Other Shots", false, function(v) Silent.otherShots = v end)
        SheriffTab:Button("Preview Tracer", function()
            local cam = Cam()
            if not cam then return end
            local from = cam.CFrame.Position + cam.CFrame.LookVector * 3 + Vector3.new(0, -1, 0)
            drawShot(from, cam.CFrame.Position + cam.CFrame.LookVector * 60, true)
        end)
        task.spawn(function()
            local firing = {}
            while Viski.alive do
                task.wait(0.05)
                if not Silent.otherShots then
                    table.clear(firing)
                else
                    for _, pl in ipairs(Players:GetPlayers()) do
                        if pl ~= LP then
                            local ch = pl.Character
                            local g = ch and ch:FindFirstChild("Gun")
                            local handle = g and g:FindFirstChild("Handle")
                            if handle then
                                local snd
                                for _, child in ipairs(handle:GetChildren()) do
                                    if child:IsA("Sound") and string.find(string.lower(child.Name), "fire", 1, true) then
                                        snd = child
                                        break
                                    end
                                end
                                if snd then
                                    if snd.Playing and not firing[pl] then
                                        firing[pl] = true
                                        local from = handle.Position
                                        drawShot(from, from + handle.CFrame.LookVector * 120, true)
                                    elseif not snd.Playing then
                                        firing[pl] = nil
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end)

        -- knife utilities
        MurdererTab:Section("Knife Utilities")
        local KX = { aura = false, radius = 25, wall = true, prioSheriff = false, instant = false, fast = false, autoSheriff = false }
        Viski.PToggle(MurdererTab, "KnifeThrown Aura", false, function(v) KX.aura = v end)
        MurdererTab:Slider("Knife Throw Aura", 1, 100, 25, 1, function(v) KX.radius = v end, function(v) return v .. " studs" end)
        MurdererTab:Toggle("Knife Wall Check", true, function(v) KX.wall = v end)
        MurdererTab:Toggle("Prioritize Sheriff", false, function(v) KX.prioSheriff = v end)
        MurdererTab:Toggle("Instant Throw", false, function(v) KX.instant = v end)
        MurdererTab:Toggle("Fast Throw", false, function(v) KX.fast = v end)
        Viski.PToggle(MurdererTab, "Auto Kill Sheriff", false, function(v) KX.autoSheriff = v end)
        MurdererTab:Label("Instant / Fast Throw shorten the delay between the aura's throws.")
        local function throwKnife(part)
            local k = knife()
            local me = myHRP()
            if not (k and me) then return false end
            local ev = k:FindFirstChild("Events") or k
            local rem = ev:FindFirstChild("KnifeThrown") or ev:FindFirstChild("Throw") or k:FindFirstChild("KnifeThrown", true) or k:FindFirstChild("Throw", true)
            if not (rem and rem:IsA("RemoteEvent")) then return false end
            local aim = part.Position + part.AssemblyLinearVelocity * Silent.prediction
            pcall(function() rem:FireServer(CFrame.new(me.Position, aim), aim) end)
            return true
        end
        task.spawn(function()
            local last = 0
            while Viski.alive do
                task.wait(0.1)
                local cd = KX.instant and 0.15 or (KX.fast and 0.35 or 0.8)
                if KX.aura and myRole() == "murderer" and os.clock() - last > cd then
                    local me = myHRP()
                    if me then
                        local best, bestScore
                        for _, pl in ipairs(Players:GetPlayers()) do
                            if pl ~= LP and not Viski.IsSafe(pl) and Viski.IsAlive(pl) then
                                local r = pl.Character:FindFirstChild("HumanoidRootPart")
                                local d = r and (r.Position - me.Position).Magnitude
                                if r and d <= KX.radius then
                                    local ok = true
                                    if KX.wall then
                                        local params = RaycastParams.new()
                                        params.FilterType = Enum.RaycastFilterType.Exclude
                                        params.FilterDescendantsInstances = { LP.Character }
                                        local hit = Workspace:Raycast(me.Position, r.Position - me.Position, params)
                                        if hit and not hit.Instance:IsDescendantOf(pl.Character) then ok = false end
                                    end
                                    if ok then
                                        local role = Roles.Get(pl)
                                        local score = d - ((KX.prioSheriff and (role == "sheriff" or role == "hero")) and 1000 or 0)
                                        if not bestScore or score < bestScore then best, bestScore = r, score end
                                    end
                                end
                            end
                        end
                        if best and throwKnife(best) then last = os.clock() end
                    end
                end
            end
        end)
        task.spawn(function()
            while Viski.alive do
                task.wait(0.8)
                if KX.autoSheriff and myRole() == "murderer" then pcall(Viski.KillSheriff) end
            end
        end)
        local ksBind = Viski.MakeBind("KS", Viski.BindPos.killsheriff, function() pcall(Viski.KillSheriff) end)
        Viski.BindUI(MurdererTab, "Kill Sheriff", ksBind, 10)
    end

    MurdererTab:Section("Info")
    MurdererTab:Label("These work while you hold the Knife as the Murderer.")
end

----------------------------------------------------------------------
-- TAB: MATCH FINISHER
----------------------------------------------------------------------
local FinisherTab = NewTab("Match Finisher", "skull")
do
    local Fin = {
        autoClassic = false,
        running = false, token = 0, cooldown = 0,
        retryEvery = 1.2, stickDist = 3, phase = "idle", last = "none",
    }

    local function finAlive()
        local hum = myHum()
        return hum ~= nil and hum.Health > 0 and myHRP() ~= nil
    end
    local function fin_round_live()
        for _, p in ipairs(Players:GetPlayers()) do
            local r = Roles.Get(p)
            if r == "murderer" or r == "sheriff" or r == "hero" then return true end
        end
        return false
    end
    local function fin_find_murderer()
        local m = Roles.Find("murderer")
        if m and m ~= LP and not Viski.IsSafe(m) then return m end
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and not Viski.IsSafe(p) and playerHasTool(p, "Knife") then return p end
        end
    end
    local function fin_find_sheriff()
        local s = Roles.Find("sheriff") or Roles.Find("hero")
        if s and s ~= LP then return s end
    end
    -- true when the player is gone, dead or flagged dead
    local function playerDown(m)
        if not m or not m.Parent then return true end
        local ch = m.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return true end
        return Roles.Get(m) == "dead"
    end
    local function fin_my_gun()
        local ch = LP.Character
        if not ch then return nil end
        local g = ch:FindFirstChild("Gun")
        if g and g:IsA("Tool") then return g end
        local bp = LP:FindFirstChildOfClass("Backpack")
        g = bp and bp:FindFirstChild("Gun")
        if g and g:IsA("Tool") then
            local hum = ch:FindFirstChildOfClass("Humanoid")
            if hum then pcall(function() hum:EquipTool(g) end) end
            task.wait(0.1)
            return ch:FindFirstChild("Gun")
        end
    end

    -- step 1: fling the sheriff (skipped when you are the sheriff, when he is Safe, or already down)
    local function fin_fling_sheriff(token)
        for _ = 1, 3 do
            if token ~= Fin.token or not Viski.alive or not finAlive() then return end
            local s = fin_find_sheriff()
            if not s or Viski.IsSafe(s) or playerDown(s) then return end
            Fin.phase = "flinging sheriff"
            local w0 = os.clock()
            while Act.flinging and os.clock() - w0 < 8 and token == Fin.token do task.wait(0.1) end
            Act.Fling(s)
            task.wait(0.15)
            local t1 = os.clock()
            while Act.flinging and os.clock() - t1 < 12 and token == Fin.token and Viski.alive do task.wait(0.1) end
            local t2 = os.clock()
            while not playerDown(s) and os.clock() - t2 < 2 and token == Fin.token do task.wait(0.1) end
            if playerDown(s) then return end
        end
    end

    -- step 2: take the gun with touch interest only (no teleport)
    local function fin_get_gun(token)
        if fin_my_gun() then return true end
        local t0 = os.clock()
        while os.clock() - t0 < 6 and Viski.alive and finAlive() and token == Fin.token do
            Fin.phase = "taking gun"
            if Viski.GrabGun then pcall(Viski.GrabGun, true) end
            task.wait(0.25)
            if fin_my_gun() then return true end
        end
        return fin_my_gun() ~= nil
    end
    local function aimAt(part, frames)
        for _ = 1, frames do
            local cam = Cam()
            if cam and part and part.Parent then cam.CFrame = CFrame.lookAt(cam.CFrame.Position, part.Position) end
            RunService.RenderStepped:Wait()
        end
    end

    local function fin_run()
        if Fin.running or os.clock() < Fin.cooldown then return end
        if not finAlive() then Notify("You must be alive to run the finisher", 2, C.redHi); return end
        local role = myRole()
        local murderer
        if role ~= "murderer" then
            murderer = fin_find_murderer()
            if not murderer then Notify("No murderer found", 2, C.redHi); return end
        end
        Fin.running, Fin.phase = true, "classic"
        Fin.token = Fin.token + 1
        local token = Fin.token
        task.spawn(function()
            local saved = { Silent.gun, Silent.wallbang, Silent.piercer, Silent.force }
            local ok, err = pcall(function()
                if role == "murderer" then
                    -- you are the murderer: stab everyone who is left (Safe players are skipped)
                    Fin.phase = "murderer - stabbing"
                    local bp = LP:FindFirstChildOfClass("Backpack")
                    local kb = bp and bp:FindFirstChild("Knife")
                    local hum = myHum()
                    if kb and hum then
                        pcall(function() hum:EquipTool(kb) end)
                        task.wait(0.2)
                    end
                    local total = 0
                    for _ = 1, 6 do
                        if token ~= Fin.token or not finAlive() then Fin.last = "cancelled"; return end
                        local n = Viski.KillAll and Viski.KillAll() or 0
                        total = total + n
                        if n == 0 then break end
                        task.wait(0.4)
                    end
                    if total > 0 then
                        Fin.last = "stabbed " .. total
                        Notify("Finisher: stabbed " .. total .. " player(s)", 2.5, C.green)
                    else
                        Fin.last = "nobody to stab"
                        Notify("Finisher: nobody left to stab (or you have no knife)", 2.5, C.redHi)
                    end
                    return
                end

                -- 1) sheriff out of the way (you keep your own gun if you are the sheriff)
                if not fin_my_gun() then fin_fling_sheriff(token) end
                if token ~= Fin.token then Fin.last = "cancelled"; return end

                -- 2) gun via touch interest
                Fin.phase = "taking gun"
                if not fin_get_gun(token) then
                    Fin.last = "no gun"
                    Notify("Could not get the Gun (it must be yours or lying on the ground)", 3, C.redHi)
                    return
                end

                -- 3) stick right behind the murderer and shoot him in the head
                for attempt = 1, 4 do
                    if token ~= Fin.token or not Viski.alive or not finAlive() then Fin.last = "cancelled"; return end
                    if playerDown(murderer) then break end
                    local tChar = murderer.Character
                    local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
                    local head = tChar and (tChar:FindFirstChild("Head") or tRoot)
                    if not (tRoot and head) then break end
                    Fin.phase = "behind murderer - shot " .. attempt
                    Act.following = murderer
                    Act.followDist = Fin.stickDist
                    Silent.gun, Silent.wallbang, Silent.piercer, Silent.force = true, true, true, true
                    task.wait(0.1)
                    aimAt(head, 2)
                    local g = fin_my_gun()
                    if not g and fin_get_gun(token) then g = fin_my_gun() end
                    if not g then break end
                    pcall(function() g:Activate() end)
                    aimAt(head, 3)
                    local t0 = os.clock()
                    while os.clock() - t0 < 0.9 and not playerDown(murderer) and token == Fin.token do task.wait(0.05) end
                end
                if murderer and Act.following == murderer then Act.following = nil end
                if playerDown(murderer) then
                    Fin.last = "murderer down"
                    Notify("Finisher: murderer is down", 2.5, C.green)
                elseif Fin.last ~= "cancelled" then
                    Fin.last = "shots missed"
                    Notify("Finisher: the shots did not land, try again", 2.5, C.redHi)
                end
            end)
            if murderer and Act.following == murderer then Act.following = nil end
            Silent.gun, Silent.wallbang, Silent.piercer, Silent.force = saved[1], saved[2], saved[3], saved[4]
            if not ok then
                Fin.last = "error"
                Notify("Finisher error: " .. tostring(err), 3, C.redHi)
            end
            if token == Fin.token then Fin.running, Fin.phase = false, "idle" end
            Fin.cooldown = os.clock() + 1.5
        end)
    end

    -- auto: starts as soon as a round is live (sheriff / murderer are known)
    task.spawn(function()
        while Viski.alive do
            task.wait(Fin.retryEvery)
            if Fin.autoClassic and not Fin.running and fin_round_live() and finAlive() then
                fin_run()
            end
        end
    end)

    FinisherTab:Section("Manual")
    FinisherTab:Button("Run Match Finisher (Classic)", function() fin_run() end, C.red)
    FinisherTab:Button("Stop Finisher", function()
        Fin.token = Fin.token + 1
        Fin.running, Fin.phase = false, "idle"
        Act.following = nil
        Silent.gun, Silent.wallbang, Silent.piercer, Silent.force = false, false, false, false
        Notify("Finisher stopped", 2)
    end, C.greenDk)

    FinisherTab:Section("Auto")
    FinisherTab:Toggle("Auto Match Finisher (Classic)", false, function(v) Fin.autoClassic = v end)
    FinisherTab:Slider("Stick Distance Behind Murderer", 2, 8, Fin.stickDist, 1, function(v) Fin.stickDist = v end, function(v) return v .. " studs" end)
    FinisherTab:Slider("Auto Retry Interval", 0.5, 5, Fin.retryEvery, 0.1, function(v) Fin.retryEvery = v end, function(v) return string.format("%.1f s", v) end)

    FinisherTab:Section("Status")
    local finLbl = FinisherTab:Label("Finisher: idle")
    task.spawn(function()
        while Viski.alive do
            task.wait(0.3)
            if FinisherTab.Holder.Visible then
                local m = fin_find_murderer()
                local s = fin_find_sheriff()
                finLbl:Set(string.format(
                    "Finisher: <b>%s</b>\nLast result: <b>%s</b>\nAuto classic: <b>%s</b>\nMurderer: <b>%s</b>   Sheriff: <b>%s</b>",
                    Fin.running and Fin.phase or "idle", Fin.last,
                    Fin.autoClassic and "on" or "off",
                    m and m.DisplayName or "none", s and s.DisplayName or "none"))
            end
        end
    end)
    FinisherTab:Label("As the murderer it stabs everyone who is left. Otherwise (Classic): the sheriff is flung, the gun is taken with touch interest, then you stick right behind the murderer and shoot him in the head. If you are the sheriff the fling and pickup are skipped. It retries up to 4 times and always restores your Silent Aim settings. Safe players are never targeted.")
end

----------------------------------------------------------------------
-- TAB: VISUALS
----------------------------------------------------------------------
local VisTab = NewTab("Visuals", "eye")
do
    local ESP = { role = false, names = false, gun = false, fb = false }
    local folder = New("Folder", { Name = "ViskiESP", Parent = Gui })
    local objs = {}
    local function clear(p)
        local o = objs[p]
        if o then
            if o.hl then o.hl:Destroy() end
            if o.bb then o.bb:Destroy() end
            objs[p] = nil
        end
    end
    local gunHL
    local origLight
    task.spawn(function()
        while Viski.alive do
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LP then
                    local char = p.Character
                    local head = char and char:FindFirstChild("Head")
                    local role = Roles.Get(p)
                    local o = objs[p]
                    if char and head and (ESP.role or ESP.names) then
                        if not o then o = {}; objs[p] = o end
                        local col = Roles.color[role]
                        if ESP.role then
                            if not o.hl or o.hl.Adornee ~= char then
                                if o.hl then o.hl:Destroy() end
                                o.hl = New("Highlight", { Parent = folder, Adornee = char, FillTransparency = 0.6, OutlineTransparency = 0,
                                    DepthMode = Enum.HighlightDepthMode.AlwaysOnTop })
                            end
                            o.hl.FillColor, o.hl.OutlineColor = col, col
                        elseif o.hl then o.hl:Destroy(); o.hl = nil end
                        if ESP.names then
                            if not o.bb or o.bb.Adornee ~= head then
                                if o.bb then o.bb:Destroy() end
                                o.bb = New("BillboardGui", { Parent = folder, Adornee = head, AlwaysOnTop = true, Size = UDim2.fromOffset(160, 34),
                                    StudsOffset = Vector3.new(0, 2.6, 0) })
                                o.tl = New("TextLabel", { Parent = o.bb, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
                                    Font = Enum.Font.GothamBold, TextSize = 14, TextStrokeTransparency = 0.4 })
                            end
                            o.tl.Text = p.DisplayName .. "\n[" .. Roles.label[role] .. "]"
                            o.tl.TextColor3 = col
                        elseif o.bb then o.bb:Destroy(); o.bb = nil end
                    else clear(p) end
                end
            end
            if ESP.gun then
                local d = Viski.FindGunDrop and Viski.FindGunDrop() or nil
                if d and d:IsA("BasePart") then
                    if not gunHL or gunHL.Adornee ~= d then
                        if gunHL then gunHL:Destroy() end
                        gunHL = New("Highlight", { Parent = folder, Adornee = d, FillColor = C.gold, OutlineColor = C.gold,
                            FillTransparency = 0.3, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop })
                    end
                elseif gunHL then gunHL:Destroy(); gunHL = nil end
            elseif gunHL then gunHL:Destroy(); gunHL = nil end
            task.wait(0.25)
        end
    end)
    bind(Players.PlayerRemoving, clear)

    VisTab:Section("ESP")
    VisTab:Toggle("Role ESP", false, function(v) ESP.role = v end)
    VisTab:Toggle("Name ESP", false, function(v) ESP.names = v end)
    VisTab:Toggle("Gun Drop ESP", false, function(v) ESP.gun = v end)
    VisTab:Section("World")
    VisTab:Toggle("Full Bright", false, function(v)
        if v then
            origLight = origLight or { Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd, Lighting.GlobalShadows, Lighting.Ambient }
            Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd, Lighting.GlobalShadows = 2, 14, 1e6, false
            Lighting.Ambient = Color3.fromRGB(190, 190, 190)
        elseif origLight then
            Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd, Lighting.GlobalShadows, Lighting.Ambient = table.unpack(origLight)
        end
    end)
    onUnload(function()
        folder:Destroy()
        ESP.role, ESP.names, ESP.gun = false, false, false
        if origLight then
            Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd, Lighting.GlobalShadows, Lighting.Ambient = table.unpack(origLight)
            origLight = nil
        end
    end)
end

----------------------------------------------------------------------
-- RAW PORT: VISUAL PERFORMANCE
-- Adapted to Viski's existing page system; all modified properties restore.
----------------------------------------------------------------------
do
    local Perf = {
        fps = false, lessLag = false, noShadows = false, frame = false, chroma = false,
        originals = {}, quality = nil, meshDetail = nil, connection = nil,
    }

    local function rememberSet(instance, property, value)
        if not instance or not instance.Parent then return end
        local record = Perf.originals[instance]
        if not record then record = {}; Perf.originals[instance] = record end
        if record[property] == nil then
            local ok, original = pcall(function() return instance[property] end)
            if ok then record[property] = original end
        end
        pcall(function() instance[property] = value end)
    end

    local function isVisualEffect(instance)
        return instance:IsA("ParticleEmitter") or instance:IsA("Trail")
            or instance:IsA("Smoke") or instance:IsA("Fire")
            or instance:IsA("Sparkles") or instance:IsA("Beam")
            or instance:IsA("PointLight") or instance:IsA("SpotLight")
            or instance:IsA("SurfaceLight")
    end

    local function restoreProperties()
        for instance, properties in pairs(Perf.originals) do
            if instance and instance.Parent then
                for property, value in pairs(properties) do
                    pcall(function() instance[property] = value end)
                end
            end
        end
        table.clear(Perf.originals)
    end

    local function performanceActive()
        return Perf.fps or Perf.lessLag or Perf.noShadows or Perf.frame or Perf.chroma
    end

    local function applyPerformance(instance)
        if not performanceActive() or not instance then return end
        local reduceEffects = Perf.fps or Perf.lessLag or Perf.frame
        local disableShadows = Perf.fps or Perf.lessLag or Perf.noShadows or Perf.frame
        if disableShadows and instance:IsA("BasePart") then
            rememberSet(instance, "CastShadow", false)
        elseif reduceEffects and isVisualEffect(instance) then
            rememberSet(instance, "Enabled", false)
        elseif reduceEffects and (instance:IsA("ColorCorrectionEffect")
            or instance:IsA("BloomEffect") or instance:IsA("BlurEffect")
            or instance:IsA("SunRaysEffect") or instance:IsA("DepthOfFieldEffect")) then
            rememberSet(instance, "Enabled", false)
        end
        if Perf.chroma and (instance:IsA("ColorCorrectionEffect") or instance:IsA("BloomEffect")
            or instance:IsA("BlurEffect") or instance:IsA("SunRaysEffect")) then
            local n = string.lower(instance.Name)
            if n:find("chroma", 1, true) or n:find("chrom", 1, true) or n:find("aberr", 1, true) then
                rememberSet(instance, "Enabled", false)
            end
        end
    end

    local function refreshPerformance()
        restoreProperties()
        Perf.gen = (Perf.gen or 0) + 1
        local myGen = Perf.gen
        if performanceActive() then
            -- PERF: yield every 300 instances instead of freezing the client for one long frame
            task.spawn(function()
                local list = Workspace:GetDescendants()
                for i = 1, #list do
                    if Perf.gen ~= myGen or not Viski.alive then return end
                    applyPerformance(list[i])
                    if i % 300 == 0 then RunService.Heartbeat:Wait() end
                end
            end)
            if not Perf.connection then
                Perf.connection = Workspace.DescendantAdded:Connect(function(instance)
                    task.defer(applyPerformance, instance)
                end)
            end
        elseif Perf.connection then
            Perf.connection:Disconnect()
            Perf.connection = nil
        end

        local lowQuality = Perf.fps or Perf.frame
        pcall(function()
            if lowQuality then
                if Perf.quality == nil then
                    Perf.quality = settings().Rendering.QualityLevel
                    Perf.meshDetail = settings().Rendering.MeshPartDetailLevel
                end
                settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
                settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Disabled
            elseif Perf.quality ~= nil then
                settings().Rendering.QualityLevel = Perf.quality
                settings().Rendering.MeshPartDetailLevel = Perf.meshDetail
                Perf.quality, Perf.meshDetail = nil, nil
            end
        end)
    end

    do
        local Lighting = game:GetService("Lighting")
        local Cx = { fov = false, fovValue = 90, fovBase = nil, time = false, clock = 14, fog = false, fogSaved = nil }
        VisTab:Section("Camera & Atmosphere")
        VisTab:Toggle("FOV Changer", false, function(v)
            Cx.fov = v
            local cam = Cam()
            if v then Cx.fovBase = cam and cam.FieldOfView or 70
            elseif cam and Cx.fovBase then cam.FieldOfView = Cx.fovBase end
        end)
        VisTab:Slider("FOV Value", 40, 120, 90, 5, function(v) Cx.fovValue = v end, function(v) return v .. "°" end)
        VisTab:Toggle("Lock Time Of Day", false, function(v) Cx.time = v end)
        VisTab:Slider("Clock Time", 0, 24, 14, 1, function(v) Cx.clock = v end, function(v) return v .. ":00" end)
        VisTab:Toggle("Remove Fog", false, function(v)
            Cx.fog = v
            if v then
                local atm = Lighting:FindFirstChildOfClass("Atmosphere")
                Cx.fogSaved = { start = Lighting.FogStart, stop = Lighting.FogEnd, dens = atm and atm.Density or nil }
            elseif Cx.fogSaved then
                Lighting.FogStart, Lighting.FogEnd = Cx.fogSaved.start, Cx.fogSaved.stop
                local atm = Lighting:FindFirstChildOfClass("Atmosphere")
                if atm and Cx.fogSaved.dens then atm.Density = Cx.fogSaved.dens end
            end
        end)
        local cxAtm
        bind(RunService.RenderStepped, function()
            if not (Cx.fov or Cx.time or Cx.fog) then return end
            if Cx.fov then
                local cam = Cam()
                if cam and cam.FieldOfView ~= Cx.fovValue then cam.FieldOfView = Cx.fovValue end
            end
            if Cx.time and Lighting.ClockTime ~= Cx.clock then Lighting.ClockTime = Cx.clock end
            if Cx.fog then
                if Lighting.FogStart ~= 0 then Lighting.FogStart = 0 end
                if Lighting.FogEnd ~= 1e6 then Lighting.FogEnd = 1e6 end
                if not (cxAtm and cxAtm.Parent) then cxAtm = Lighting:FindFirstChildOfClass("Atmosphere") end
                if cxAtm and cxAtm.Density ~= 0 then cxAtm.Density = 0 end
            end
        end)
        onUnload(function()
            Cx.fov, Cx.time, Cx.fog = false, false, false
            local cam = Cam()
            if cam and Cx.fovBase then cam.FieldOfView = Cx.fovBase end
        end)
    end
    VisTab:Section("Performance")
    VisTab:Toggle("FPS Boost", false, function(v) Perf.fps = v; refreshPerformance() end)
    VisTab:Toggle("Less Lag", false, function(v) Perf.lessLag = v; refreshPerformance() end)
    VisTab:Toggle("No Shadows", false, function(v) Perf.noShadows = v; refreshPerformance() end)
    VisTab:Toggle("Frame Enhancement", false, function(v) Perf.frame = v; refreshPerformance() end)
    VisTab:Toggle("Auto Remove Chroma Effects", false, function(v) Perf.chroma = v; refreshPerformance() end)
    VisTab:Label("Local visual-performance controls. Original graphics settings are restored when disabled or unloaded.")

    onUnload(function()
        if Perf.connection then Perf.connection:Disconnect(); Perf.connection = nil end
        restoreProperties()
        pcall(function()
            if Perf.quality ~= nil then
                settings().Rendering.QualityLevel = Perf.quality
                settings().Rendering.MeshPartDetailLevel = Perf.meshDetail
            end
        end)
        Perf.quality, Perf.meshDetail = nil, nil
    end)
end

----------------------------------------------------------------------------
-- TAB: AVATAR (RAW feature port: local Korblox / Headless cosmetics)
----------------------------------------------------------------------
local AvatarTab = NewTab("Avatar", "person-standing")
do
    local KORBLOX_RIGHT_LEG = 139607718
    local KORBLOX_PARTS = {
        RightFoot = { mesh = "rbxassetid://902942089", transparency = 1 },
        RightLowerLeg = { mesh = "rbxassetid://902942093", transparency = 1 },
        RightUpperLeg = { mesh = "rbxassetid://902942096", texture = "rbxassetid://902843398", transparency = 0 },
    }
    local state = { korblox = false, headless = false, originals = setmetatable({}, {__mode="k"}), head = setmetatable({}, {__mode="k"}), applying = setmetatable({}, {__mode="k"}) }
    local function humanoidOf(char) return char and char:FindFirstChildWhichIsA("Humanoid") end
    local function applyHeadless(char)
        if not state.headless then return end
        local head = char and char:FindFirstChild("Head")
        if not (head and head:IsA("BasePart")) then return end
        local old = state.head[head]
        if not old then
            old = { transparency = head.LocalTransparencyModifier, decals = {} }
            state.head[head] = old
            for _, d in ipairs(head:GetDescendants()) do
                if d:IsA("Decal") or d:IsA("Texture") then old.decals[d] = d.Transparency end
            end
        end
        head.LocalTransparencyModifier = 1
        for d in pairs(old.decals) do if d and d.Parent then d.Transparency = 1 end end
        local face = head:FindFirstChildWhichIsA("Decal")
        if face and old.decals[face] == nil then old.decals[face] = face.Transparency; face.Transparency = 1 end
    end
    local function restoreHeadless(char)
        local head = char and char:FindFirstChild("Head")
        local old = head and state.head[head]
        if not old then return end
        if head.Parent then head.LocalTransparencyModifier = old.transparency end
        for d, transparency in pairs(old.decals) do if d and d.Parent then d.Transparency = transparency end end
        state.head[head] = nil
    end
    local function applyKorbloxMesh(char)
        if not (state.korblox and char) then return end
        for name, look in pairs(KORBLOX_PARTS) do
            local part = char:FindFirstChild(name)
            if part and part:IsA("MeshPart") then
                local old = state.originals[part]
                if not old then old = { mesh=part.MeshId, texture=part.TextureID, transparency=part.Transparency }; state.originals[part] = old end
                pcall(function() part.MeshId = look.mesh; if look.texture then part.TextureID = look.texture end; part.Transparency = look.transparency end)
            end
        end
    end
    local function restoreKorbloxMesh(char)
        if not char then return end
        for _, part in ipairs(char:GetDescendants()) do
            local old = state.originals[part]
            if old and part:IsA("MeshPart") then
                pcall(function() part.MeshId, part.TextureID, part.Transparency = old.mesh, old.texture, old.transparency end)
                state.originals[part] = nil
            end
        end
    end
    local function applyKorblox(char)
        if not state.korblox then return end
        local hum = humanoidOf(char)
        if not (hum and hum.RigType == Enum.HumanoidRigType.R15) or state.applying[char] then return end
        local ok, desc = pcall(function() return hum:GetAppliedDescription() end)
        if ok and desc then
            if state.applying[char] == nil then state.applying[char] = desc.RightLeg end
            if desc.RightLeg ~= KORBLOX_RIGHT_LEG then
                desc.RightLeg = KORBLOX_RIGHT_LEG
                pcall(function() hum:ApplyDescription(desc) end)
            end
        end
        applyKorbloxMesh(char)
    end
    local function restoreKorblox(char)
        local hum = humanoidOf(char)
        local oldLeg = char and state.applying[char]
        if hum and oldLeg ~= nil then
            local ok, desc = pcall(function() return hum:GetAppliedDescription() end)
            if ok and desc then desc.RightLeg = oldLeg; pcall(function() hum:ApplyDescription(desc) end) end
        end
        if char then state.applying[char] = nil end
        restoreKorbloxMesh(char)
    end
    local function applyAll(char)
        if state.korblox then applyKorblox(char) end
        if state.headless then applyHeadless(char) end
    end
    AvatarTab:Section("Extras")
    AvatarTab:Toggle("Korblox", false, function(v)
        state.korblox = v == true
        local char = LP.Character
        if state.korblox then applyKorblox(char) else restoreKorblox(char) end
    end)
    AvatarTab:Toggle("Headless", false, function(v)
        state.headless = v == true
        local char = LP.Character
        if state.headless then applyHeadless(char) else restoreHeadless(char) end
    end)
    AvatarTab:Section("FE Animations (R15)")
    local FE = { enabled = false, preset = "Default", originals = {}, animate = nil }
    local FE_PRESETS = {
        ["Default"] = nil,
        ["Vampire"] = { idle1 = 1083445855, idle2 = 1083450166, walk = 1083473930, run = 1083462077, jump = 1083455352, climb = 1083439238, fall = 1083443587 },
        ["Hero"] = { idle1 = 616111295, idle2 = 616113536, walk = 616122287, run = 616117076, jump = 616115533, climb = 616104706, fall = 616108001 },
        ["Zombie Classic"] = { idle1 = 616158929, idle2 = 616160636, walk = 616168032, run = 616163682, jump = 616161997, climb = 616156119, fall = 616157476 },
        ["Mage"] = { idle1 = 707742142, idle2 = 707855907, walk = 707897309, run = 707861613, jump = 707853694, climb = 707826056, fall = 707829716 },
        ["Ghost"] = { idle1 = 616006778, idle2 = 616008087, walk = 616010382, run = 616013216, jump = 616008936, climb = 616003713, fall = 616005863 },
    }
    local function applyFE(char)
        if not char then return end
        local animate = char:FindFirstChild("Animate")
        if not animate then return end
        FE.animate = animate
        if not FE.enabled or FE.preset == "Default" then
            for obj, old in pairs(FE.originals) do if obj and obj.Parent then pcall(function() obj.AnimationId = old end) end end
            table.clear(FE.originals)
            return
        end
        local map = FE_PRESETS[FE.preset]
        if not map then return end
        local keys = {
            idle = { { "Animation1", "idle1" }, { "Animation2", "idle2" } },
            walk = { { "WalkAnim", "walk" } }, run = { { "RunAnim", "run" } },
            jump = { { "JumpAnim", "jump" } }, climb = { { "ClimbAnim", "climb" } }, fall = { { "FallAnim", "fall" } },
        }
        for folderName, entries in pairs(keys) do
            local folder = animate:FindFirstChild(folderName)
            if folder then
                for _, entry in ipairs(entries) do
                    local anim = folder:FindFirstChild(entry[1]) or folder:FindFirstChild(entry[2])
                    local id = map[entry[2]]
                    if anim and anim:IsA("Animation") and id then
                        if FE.originals[anim] == nil then FE.originals[anim] = anim.AnimationId end
                        anim.AnimationId = "rbxassetid://" .. tostring(id)
                    end
                end
            end
        end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Landed) end) end
    end
    AvatarTab:Toggle("Enable FE Animation Preset", false, function(v) FE.enabled = v; applyFE(LP.Character) end)
    AvatarTab:Selector("FE Animation Preset", { "Default", "Vampire", "Hero", "Zombie Classic", "Mage", "Ghost" }, "Default", function(v) FE.preset = v; if FE.enabled then applyFE(LP.Character) end end)
    AvatarTab:Label("Animation IDs are applied locally to the R15 Animate script. FE replication depends on Roblox and the current experience; it is not guaranteed.")
    AvatarTab:Label("Client-side appearance only. Korblox requires R15; changes are restored when disabled or unloaded.")

    ------------------------------------------------------------------
    -- WEAR A PLAYER'S AVATAR (search, pick, wear)
    ------------------------------------------------------------------
    AvatarTab:Section("Wear Player Avatar")
    local wearLbl = AvatarTab:Label("Wearing: your own avatar")
    local searchRow = New("Frame", { Parent = AvatarTab.Scroll, LayoutOrder = AvatarTab:NextOrder(), Size = UDim2.new(1, -4, 0, 38),
        BackgroundColor3 = C.card, BorderSizePixel = 0, ZIndex = 5 })
    Corner(searchRow, 10); Stroke(searchRow, C.line, 1, 0.4)
    Viski.IconImage(searchRow, "search", 16, C.dim, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), ZIndex = 7 })
    local searchBox = New("TextBox", { Parent = searchRow, Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -46, 1, 0),
        BackgroundTransparency = 1, Text = "", PlaceholderText = "Search any Roblox player…",
        PlaceholderColor3 = C.dim, TextColor3 = C.snow, Font = Enum.Font.GothamMedium, TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ZIndex = 6 })
    local listF = New("Frame", { Parent = AvatarTab.Scroll, LayoutOrder = AvatarTab:NextOrder(), Size = UDim2.new(1, -4, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
    New("UIListLayout", { Parent = listF, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })

    local origDesc, wearing = nil, false
    local function wearUser(userId, label)
        if wearing then Notify("Still loading the last avatar…", 2); return end
        local hum = myHum()
        if not hum or hum.Health <= 0 then Notify("You need a living character", 2, C.redHi); return end
        wearing = true
        Notify("Loading " .. label .. "…", 2)
        task.spawn(function()
            local ok, err = pcall(function()
                if not origDesc then origDesc = hum:GetAppliedDescription() end
                local desc = Players:GetHumanoidDescriptionFromUserId(userId)
                hum:ApplyDescription(desc)
            end)
            wearing = false
            if ok then
                wearLbl:Set("Wearing: <b>" .. label .. "</b>")
                Notify("Wearing " .. label, 2.5, C.green)
                task.wait(0.6)
                local ch = LP.Character
                if ch then
                    applyAll(ch)
                    if FE.enabled then applyFE(ch) end
                end
            else
                Notify("Could not wear that avatar: " .. tostring(err), 3, C.redHi)
            end
        end)
    end
    local function wearByName(text)
        local name = string.match(text or "", "^%s*(.-)%s*$")
        if name == "" then return end
        task.spawn(function()
            local ok, id = pcall(function() return Players:GetUserIdFromNameAsync(name) end)
            if ok and id then wearUser(id, name) else Notify("User not found: " .. name, 2.5, C.redHi) end
        end)
    end
    local function card(order, userId, title, sub, cb)
        local f = New("Frame", { Parent = listF, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = C.card,
            BorderSizePixel = 0, ZIndex = 6 })
        Corner(f, 10); Stroke(f, C.line, 1, 0.5)
        local av = New("ImageLabel", { Parent = f, Position = UDim2.fromOffset(8, 7), Size = UDim2.fromOffset(40, 40),
            BackgroundColor3 = C.bg, ZIndex = 7 })
        if userId then av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. userId .. "&w=150&h=150" end
        New("UICorner", { Parent = av, CornerRadius = UDim.new(1, 0) })
        New("TextLabel", { Parent = f, Position = UDim2.fromOffset(56, 8), Size = UDim2.new(1, -144, 0, 18), BackgroundTransparency = 1,
            Text = title, TextColor3 = C.snow, Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 7 })
        New("TextLabel", { Parent = f, Position = UDim2.fromOffset(56, 27), Size = UDim2.new(1, -144, 0, 16), BackgroundTransparency = 1,
            Text = sub, TextColor3 = C.dim, Font = Enum.Font.GothamMedium, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 7 })
        local btn = New("TextButton", { Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
            Size = UDim2.fromOffset(72, 30), BackgroundColor3 = C.green, Text = "Wear", TextColor3 = Color3.new(1, 1, 1),
            Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, ZIndex = 8 })
        Corner(btn, 8); pressFx(btn)
        btn.Activated:Connect(cb)
    end
    local FEATURED = {
        { title = "Korblox + Headless", sub = "Your own look with both", base = "me", head = true, leg = true, thumb = LP.UserId },
        { title = "Korblox only", sub = "Your own look with Korblox", base = "me", leg = true, thumb = LP.UserId },
        { title = "Headless only", sub = "Your own look with Headless", base = "me", head = true, thumb = LP.UserId },
        { title = "Builderman + Korblox + Headless", sub = "Builderman's look", base = 156, head = true, leg = true, thumb = 156 },
        { title = "Roblox + Korblox + Headless", sub = "Roblox's look", base = 1, head = true, leg = true, thumb = 1 },
        { title = "Shedletsky + Korblox + Headless", sub = "Shedletsky's look", base = 261, head = true, leg = true, thumb = 261 },
    }
    local function finishWear(ok, err, label)
        wearing = false
        if ok then
            wearLbl:Set("Wearing: <b>" .. label .. "</b>")
            Notify("Wearing " .. label, 2.5, C.green)
            task.wait(0.6)
            local ch = LP.Character
            if ch then
                applyAll(ch)
                if FE.enabled then applyFE(ch) end
            end
        else
            Notify("Could not wear that avatar: " .. tostring(err), 3, C.redHi)
        end
    end
    local function wearPreset(fp)
        if wearing then Notify("Still loading the last avatar…", 2); return end
        local hum = myHum()
        if not hum or hum.Health <= 0 then Notify("You need a living character", 2, C.redHi); return end
        wearing = true
        Notify("Loading " .. fp.title .. "…", 2)
        task.spawn(function()
            local ok, err = pcall(function()
                if not origDesc then origDesc = hum:GetAppliedDescription() end
                local desc
                if fp.base == "me" then desc = origDesc:Clone() else desc = Players:GetHumanoidDescriptionFromUserId(fp.base) end
                if fp.head then desc.Head = 134082579 end
                if fp.leg then desc.RightLeg = 139607718 end
                hum:ApplyDescription(desc)
            end)
            finishWear(ok, err, fp.title)
        end)
    end
    local renderList
    local webCache, webBusy = {}, {}
    local function webSearch(q)
        if webCache[q] or webBusy[q] or #q < 3 then return end
        webBusy[q] = true
        task.spawn(function()
            local results
            for _, host in ipairs({ "users.roblox.com", "users.roproxy.com" }) do
                local ok, body = pcall(function()
                    return game:HttpGet("https://" .. host .. "/v1/users/search?keyword=" .. HttpService:UrlEncode(q) .. "&limit=10")
                end)
                if ok and body then
                    local ok2, data = pcall(function() return HttpService:JSONDecode(body) end)
                    if ok2 and type(data) == "table" and type(data.data) == "table" then results = data.data; break end
                end
            end
            webBusy[q] = nil
            webCache[q] = results or {}
            if string.lower(string.match(searchBox.Text or "", "^%s*(.-)%s*$")) == q then renderList() end
        end)
    end
    renderList = function()
        for _, ch in ipairs(listF:GetChildren()) do
            if ch:IsA("GuiObject") then ch:Destroy() end
        end
        local raw = string.match(searchBox.Text or "", "^%s*(.-)%s*$")
        local q = string.lower(raw)
        local order = 0
        local function add(userId, title, sub, cb)
            order = order + 1
            card(order, userId, title, sub, cb)
        end
        for _, fp in ipairs(FEATURED) do
            if q == "" or string.find(string.lower(fp.title .. " " .. fp.sub), q, 1, true) then
                add(fp.thumb, fp.title, fp.sub, function() wearPreset(fp) end)
            end
        end
        local seen, exact = {}, false
        local shown = {}
        for _, pl in ipairs(Players:GetPlayers()) do
            local nm, dn = string.lower(pl.Name), string.lower(pl.DisplayName)
            if q == "" or nm:find(q, 1, true) or dn:find(q, 1, true) then shown[#shown + 1] = pl end
            if q ~= "" and (nm == q or dn == q) then exact = true end
        end
        table.sort(shown, function(x, y) return string.lower(x.DisplayName) < string.lower(y.DisplayName) end)
        for _, pl in ipairs(shown) do
            seen[pl.UserId] = true
            add(pl.UserId, pl.DisplayName, "@" .. pl.Name .. (pl == LP and "   (you)" or "   •   in this server"), function() wearUser(pl.UserId, pl.DisplayName) end)
        end
        if q ~= "" then
            local res = webCache[q]
            if res then
                for _, u in ipairs(res) do
                    if u.id and not seen[u.id] then
                        local shownName = (u.displayName and u.displayName ~= "") and u.displayName or u.name
                        if string.lower(u.name or "") == q then exact = true end
                        add(u.id, shownName, "@" .. tostring(u.name) .. "   •   Roblox", function() wearUser(u.id, shownName) end)
                    end
                end
            elseif #q >= 3 then
                add(nil, "Searching all of Roblox…", "one moment", function() end)
                webSearch(q)
            else
                add(nil, "Keep typing…", "3 letters or more searches every Roblox player", function() end)
            end
            if not exact then
                add(nil, "Wear exact username", "\"" .. raw .. "\"", function() wearByName(raw) end)
            end
        end
    end
    local searchToken = 0
    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        searchToken = searchToken + 1
        local mine = searchToken
        task.delay(0.55, function() if mine == searchToken then renderList() end end)
    end)
    bind(Players.PlayerAdded, function() task.wait(1); renderList() end)
    bind(Players.PlayerRemoving, function() task.defer(renderList) end)
    bind(LP.CharacterAdded, function() wearLbl:Set("Wearing: your own avatar") end)
    renderList()
    AvatarTab:Button("Restore My Avatar", function()
        local hum = myHum()
        if not (hum and origDesc) then Notify("Nothing to restore", 2); return end
        pcall(function() hum:ApplyDescription(origDesc) end)
        wearLbl:Set("Wearing: your own avatar")
        Notify("Avatar restored", 2, C.green)
        task.delay(0.6, function()
            local ch = LP.Character
            if ch then
                applyAll(ch)
                if FE.enabled then applyFE(ch) end
            end
        end)
    end, C.greenDk)
    AvatarTab:Label("Avatar changes are client-side, so only you see them. Headless and Korblox below stay applied after you wear someone's avatar.")
    bind(LP.CharacterAdded, function(char) task.wait(.8); if Viski.alive then applyAll(char); if FE.enabled then applyFE(char) end end end)
    bind(LP.CharacterAppearanceLoaded, function(char) task.wait(.25); if Viski.alive then applyAll(char); if FE.enabled then applyFE(char) end end end)
    local refreshAt = 0
    bind(RunService.Heartbeat, function()
        if not (state.korblox or state.headless) then return end
        if os.clock() < refreshAt then return end
        refreshAt = os.clock() + .5
        local char = LP.Character
        if state.korblox then applyKorbloxMesh(char) end
        if state.headless then applyHeadless(char) end
    end)
    onUnload(function()
        state.korblox, state.headless = false, false
        FE.enabled = false; FE.preset = "Default"; applyFE(LP.Character)
        local char = LP.Character
        restoreKorblox(char); restoreHeadless(char)
    end)
end

----------------------------------------------------------------
-- TAB: EMOTES
----------------------------------------------------------------------
local EmoTab = NewTab("Emotes", "drama")
do
    local URL = "https://raw.githubusercontent.com/7yd7/sniper-Emote/refs/heads/test/EmoteSniper.json"
    local CACHE = SAVE_DIR .. "/emotes_cache.json"
    local Emo = { catalog = {}, filtered = {}, page = 1, perPage = 24, cards = {}, query = "", favOnly = false,
        loop = S.loop, walk = S.walk, speed = S.speed, gen = 0, playingId = nil, loaded = false, fav = {} }
    for _, f in ipairs(S.favorites) do if type(f) == "table" and f.id then Emo.fav[f.id] = f.name end end

    local function parseId(v)
        local n = tonumber(v)
        if n and n > 0 and n == math.floor(n) then return n end
        if type(v) == "string" then
            local d = v:match("^%s*(%d+)%s*$") or v:match("rbxassetid://(%d+)") or v:match("[?&]id=(%d+)") or v:match("catalog/(%d+)")
            return d and tonumber(d)
        end
    end
    local function idText(id) return string.format("%.0f", id) end

    -- ---------- playback ----------
    local function disposeTrack()
        Emo.gen += 1
        if Emo.endConn then Emo.endConn:Disconnect(); Emo.endConn = nil end
        local tr, an = Emo.track, Emo.anim
        Emo.track, Emo.anim, Emo.char = nil, nil, nil
        if tr then pcall(function() tr:Stop(0); tr:Destroy() end) end
        if an then pcall(function() an:Destroy() end) end
    end
    local nowLbl, setPlaying
    local function setStatus(t) if nowLbl then nowLbl:Set(t) end end
    local function stopEmote(msg)
        disposeTrack()
        Emo.playingId = nil
        if setPlaying then setPlaying(nil) end
        setStatus(msg or "Nothing playing")
    end
    local resolved = {}
    local function resolve(id)
        if resolved[id] then return resolved[id] end
        local ok, objs = pcall(function() return game:GetObjects("rbxassetid://" .. idText(id)) end)
        if not ok or type(objs) ~= "table" then return nil end
        local found
        pcall(function()
            for _, root in ipairs(objs) do
                if root:IsA("Animation") then found = parseId(root.AnimationId) end
                if not found then
                    for i, o in ipairs(root:GetDescendants()) do
                        if i > 3000 then break end
                        if o:IsA("Animation") then found = parseId(o.AnimationId); if found then break end end
                    end
                end
                if found then break end
            end
        end)
        for _, r in ipairs(objs) do pcall(function() r:Destroy() end) end
        if found then resolved[id] = found end
        return found
    end
    local function play(item, direct)
        -- Normalize and validate the ID once. Never pass an empty/non-numeric
        -- value to Roblox's emote API or to Animation.AnimationId.
        local requestedId = item and parseId(item.id)
        if not requestedId then Notify("Pick an emote or enter a valid ID", 2.5, C.redHi) return end
        requestedId = tonumber(requestedId)
        if not requestedId or requestedId <= 0 or requestedId ~= math.floor(requestedId) then
            Notify("Pick an emote or enter a valid ID", 2.5, C.redHi)
            return
        end
        local requestedIdText = string.format("%.0f", requestedId)
        disposeTrack()
        local ticket = Emo.gen
        local char = LP.Character
        if not char then setStatus("Waiting for your character…") return end
        Emo.playingId = item.id
        if setPlaying then setPlaying(item.id) end
        setStatus("Loading <b>" .. item.name .. "</b>…")
        task.spawn(function()
            local track, anim
            local function current() return Viski.alive and Emo.gen == ticket and LP.Character == char end
            local ok, err = pcall(function()
                local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 8)
                if not current() then return end
                if not hum or hum.Health <= 0 then error("Character is not ready") end
                if hum.RigType ~= Enum.HumanoidRigType.R15 then error("R15 character required") end
                -- Prefer Roblox's native emote path first. When the experience
                -- permits the emote, this is the best-supported route for normal
                -- character animation replication to other players.
                local nativeOK, nativeTrack = pcall(function()
                    return hum:PlayEmoteAndGetAnimTrackById(requestedIdText)
                end)
                if nativeOK and typeof(nativeTrack) == "Instance" and nativeTrack:IsA("AnimationTrack") then
                    track = nativeTrack
                end
                if not track then
                    -- Custom/catalog animation fallback. This can replicate only
                    -- when Roblox created the character Animator on the server
                    -- and the animation is permitted for this experience.
                    local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 8)
                    if not animator or animator.Parent ~= hum then error("Server character Animator is not ready") end
                    local animId = direct and requestedId or resolve(requestedId)
                    -- A catalog lookup may fail; use the already validated
                    -- requested ID rather than ever constructing an empty URI.
                    animId = parseId(animId) or requestedId
                    if not current() then return end
                    anim = Instance.new("Animation")
                    anim.AnimationId = "rbxassetid://" .. string.format("%.0f", animId)
                    if anim.AnimationId == "" or not anim.AnimationId:match("^rbxassetid://%d+$") then
                        error("Invalid animation asset ID")
                    end
                    track = animator:LoadAnimation(anim)
                end
                if not current() then return end
                track.Priority = Enum.AnimationPriority.Action
                track.Looped = Emo.loop
                if not track.IsPlaying then track:Play(0.1, 1, Emo.speed) else track:AdjustSpeed(Emo.speed) end
                Emo.track, Emo.anim, Emo.char = track, anim, char
                Emo.endConn = track.Ended:Connect(function() if Emo.track == track and current() then stopEmote("Finished <b>" .. item.name .. "</b>") end end)
                local dl = os.clock() + 8
                while current() and Emo.track == track and track.Length <= 0 and os.clock() < dl do task.wait(0.1) end
                if not current() or Emo.track ~= track then return end
                if track.Length <= 0 then error("Animation did not load (restricted or deleted)") end
                setStatus("Playing <b>" .. item.name .. "</b>")
            end)
            if not current() then
                if Emo.track ~= track then
                    if track then pcall(function() track:Stop(0); track:Destroy() end) end
                    if anim then pcall(function() anim:Destroy() end) end
                end
                return
            end
            if not ok then
                stopEmote("Cannot play this emote")
                Notify(tostring(err), 3.5, C.redHi)
            end
        end)
    end
    bind(RunService.Heartbeat, function()
        if not Emo.track then return end
        local hum = Emo.char and Emo.char:FindFirstChildOfClass("Humanoid")
        if LP.Character ~= Emo.char or not hum or hum.Health <= 0 then stopEmote() return end
        if not Emo.walk and hum.MoveDirection.Magnitude > 0.05 then stopEmote("Stopped on movement") end
    end)
    bind(LP.CharacterAdded, function() stopEmote() end)

    -- ---------- UI ----------
    local searchRow = EmoTab:Row(38)
    Viski.IconImage(searchRow, "search", 16, C.dim, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), ZIndex = 7 })
    local search = Box(searchRow, { PlaceholderText = "Search emotes…", Position = UDim2.fromOffset(34, 0),
        Size = UDim2.new(1, -46, 1, 0), ZIndex = 6 }, 14)

    -- option checkboxes: bottom-right of the search box
    local optRow = New("Frame", { Parent = EmoTab.Scroll, Size = UDim2.new(1, -4, 0, 26), BackgroundTransparency = 1, ZIndex = 5 })
    New("UIListLayout", { Parent = optRow, FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
    local filterAndRender
    MiniCheck(optRow, "Loop", Emo.loop, function(v)
        Emo.loop = v; S.loop = v; Save()
        if Emo.track then Emo.track.Looped = v end
    end, 1)
    MiniCheck(optRow, "Move While Playing", Emo.walk, function(v) Emo.walk = v; S.walk = v; Save() end, 2)
    MiniCheck(optRow, "Favorites Only", false, function(v) Emo.favOnly = v; Emo.page = 1; filterAndRender() end, 3)

    EmoTab:Slider("Emote Speed", 0.25, 3, Emo.speed, 0.05, function(v)
        Emo.speed = v; S.speed = v; Save()
        if Emo.track then pcall(function() Emo.track:AdjustSpeed(v) end) end
    end, function(v) return string.format("%.2fx", v) end)

    -- now playing + stop
    local npRow = EmoTab:Row(38)
    nowLbl = (function()
        local l = Txt(npRow, { Text = "Nothing playing", Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -100, 1, 0), RichText = true,
            TextColor3 = C.dim, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6 }, 13)
        return { Set = function(_, t) l.Text = t end }
    end)()
    local stopB = New("TextButton", { Parent = npRow, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(74, 26), BackgroundColor3 = C.red, Text = "■ Stop", Font = Enum.Font.GothamBold, TextSize = 13,
        TextColor3 = C.snow, AutoButtonColor = false, ZIndex = 7 })
    Corner(stopB, 8); pressFx(stopB)
    stopB.MouseButton1Click:Connect(function() stopEmote("Stopped") end)
    local origSet = nowLbl.Set
    nowLbl.Set = function(self, t) origSet(self, t) end

    -- nav row
    local navRow = New("Frame", { Parent = EmoTab.Scroll, Size = UDim2.new(1, -4, 0, 30), BackgroundTransparency = 1, ZIndex = 5 })
    local pageLbl = Txt(navRow, { Text = "Loading emotes…", Size = UDim2.new(1, -90, 1, 0), TextColor3 = C.dim, ZIndex = 6, RichText = true }, 12)
    local function navBtn(text, x)
        local b = New("TextButton", { Parent = navRow, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0),
            Size = UDim2.fromOffset(38, 26), BackgroundColor3 = C.greenDk, Text = text, Font = Enum.Font.GothamBlack, TextSize = 16,
            TextColor3 = C.snow, AutoButtonColor = false, ZIndex = 6 })
        Corner(b, 8); pressFx(b)
        b.MouseEnter:Connect(function() tw(b, { BackgroundColor3 = C.green }, 0.1) end)
        b.MouseLeave:Connect(function() tw(b, { BackgroundColor3 = C.greenDk }, 0.15) end)
        return b
    end
    local prevB, nextB = navBtn("‹", -46), navBtn("›", -4)

    -- grid
    local Grid = New("Frame", { Parent = EmoTab.Scroll, Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, ZIndex = 5 })
    local gl = New("UIGridLayout", { Parent = Grid, CellPadding = UDim2.fromOffset(8, 8), CellSize = UDim2.fromOffset(110, 146),
        SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })

    -- custom ID
    EmoTab:Section("Custom Emote ID")
    local idRow = EmoTab:Row(38)
    local idBox = Box(idRow, { PlaceholderText = "Paste an emote / animation ID…", Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -100, 1, 0), ZIndex = 6 }, 13)
    local idPlay = New("TextButton", { Parent = idRow, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(74, 26), BackgroundColor3 = C.green, Text = "Play", Font = Enum.Font.GothamBold, TextSize = 13,
        TextColor3 = C.snow, AutoButtonColor = false, ZIndex = 7 })
    Corner(idPlay, 8); pressFx(idPlay)
    New("UIPadding", { Parent = idPlay, PaddingLeft = UDim.new(0, 14) })
    Viski.IconImage(idPlay, "play", 12, C.snow, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -4, 0.5, 0), ZIndex = 8 })
    idPlay.MouseButton1Click:Connect(function()
        local id = parseId(idBox.Text)
        if not id then Notify("That is not a valid ID", 2.5, C.redHi) return end
        play({ id = id, name = "Custom " .. idText(id) }, false)
    end)

    -- cards
    local function saveFavs()
        local arr = {}
        for id, name in pairs(Emo.fav) do arr[#arr + 1] = { id = id, name = name } end
        S.favorites = arr; Save()
    end
    function setPlaying(id)
        for cid, ref in pairs(Emo.cards) do
            local on = (cid == id)
            tw(ref.stroke, { Color = on and C.gold or C.line, Thickness = on and 2.6 or 1.2, Transparency = on and 0 or 0.4 }, 0.2)
            tw(ref.badge, { BackgroundTransparency = on and 0 or 1, TextTransparency = on and 0 or 1 }, 0.2)
        end
    end
    local function pulse(ref)
        tw(ref.sc, { Scale = 0.92 }, 0.07)
        task.delay(0.08, function()
            if not ref.sc.Parent then return end
            tw(ref.sc, { Scale = 1.07 }, 0.22, BACK)
            task.delay(0.24, function() if ref.sc.Parent then tw(ref.sc, { Scale = 1 }, 0.2) end end)
        end)
        ref.flash.BackgroundTransparency = 0.35
        tw(ref.flash, { BackgroundTransparency = 1 }, 0.55)
    end
    local function renderCards()
        for _, c in ipairs(Grid:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
        Emo.cards = {}
        local avail = (EmoTab.Scroll.AbsoluteSize.X > 60) and (EmoTab.Scroll.AbsoluteSize.X - 14) or (S.width - 170)
        local cols = math.max(2, math.floor((avail + 8) / 128))
        local cw = math.floor((avail - (cols - 1) * 8) / cols)
        gl.CellSize = UDim2.fromOffset(cw, cw + 38)
        local pages = math.max(1, math.ceil(#Emo.filtered / Emo.perPage))
        Emo.page = math.clamp(Emo.page, 1, pages)
        pageLbl.Text = "Page <b>" .. Emo.page .. "</b> / " .. pages .. "   •   " .. #Emo.filtered .. " emotes"
        local first = (Emo.page - 1) * Emo.perPage + 1
        for i = first, math.min(first + Emo.perPage - 1, #Emo.filtered) do
            local item = Emo.filtered[i]
            local card = New("Frame", { Parent = Grid, BackgroundColor3 = C.card, BorderSizePixel = 0, LayoutOrder = i, ZIndex = 6 })
            Corner(card, 10)
            local stroke = Stroke(card, C.line, 1.2, 0.4)
            local sc = New("UIScale", { Parent = card })
            local img = New("ImageLabel", { Parent = card, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, cw - 12),
                BackgroundColor3 = C.bg, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Fit, ZIndex = 7,
                Image = "rbxthumb://type=Asset&id=" .. idText(item.id) .. "&w=150&h=150" })
            Corner(img, 8)
            local flash = New("Frame", { Parent = card, Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.gold, BackgroundTransparency = 1,
                BorderSizePixel = 0, ZIndex = 12 })
            Corner(flash, 10)
            local title = Txt(card, { Text = item.name, Position = UDim2.fromOffset(6, cw - 4), Size = UDim2.new(1, -12, 0, 34),
                TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextXAlignment = Enum.TextXAlignment.Center,
                TextTruncate = Enum.TextTruncate.AtEnd, Font = Enum.Font.GothamBold, ZIndex = 8 }, 11)
            textReg[title] = nil; title.TextSize = scaled(11)
            textReg[title] = 11
            local badge = New("TextLabel", { Parent = card, Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(52, 16),
                BackgroundColor3 = C.green, BackgroundTransparency = 1, TextTransparency = 1, Text = "PLAYING", Font = Enum.Font.GothamBlack,
                TextSize = 9, TextColor3 = C.snow, ZIndex = 10 })
            Corner(badge, 8)
            local click = New("TextButton", { Parent = card, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 9 })
            local star = New("TextButton", { Parent = card, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8),
                Size = UDim2.fromOffset(22, 22), BackgroundColor3 = C.bg, BackgroundTransparency = 0.25, Text = "",
                TextColor3 = C.gold, TextSize = 15, Font = Enum.Font.GothamBlack, AutoButtonColor = false, ZIndex = 11 })
            Corner(star, 11)
            local starImg = Viski.Icon(star, "star", 14, Emo.fav[item.id] and C.gold or C.off)
            local ref = { sc = sc, stroke = stroke, badge = badge, flash = flash }
            Emo.cards[item.id] = ref
            click.MouseEnter:Connect(function() tw(sc, { Scale = 1.04 }, 0.15, BACK); tw(card, { BackgroundColor3 = C.cardHover }, 0.12) end)
            click.MouseLeave:Connect(function() tw(sc, { Scale = 1 }, 0.2); tw(card, { BackgroundColor3 = C.card }, 0.15) end)
            click.MouseButton1Click:Connect(function() pulse(ref); play(item, false) end)
            star.MouseButton1Click:Connect(function()
                if Emo.fav[item.id] then Emo.fav[item.id] = nil else Emo.fav[item.id] = item.name end
                if starImg then star.Text = ""; starImg.ImageColor3 = Emo.fav[item.id] and C.gold or C.off end
                tw(star, { Rotation = star.Rotation + 144 }, 0.35, BACK)
                saveFavs()
                if Emo.favOnly then task.delay(0.35, filterAndRender) end
            end)
            if Emo.playingId == item.id then
                stroke.Color, stroke.Thickness, stroke.Transparency = C.gold, 2.6, 0
                badge.BackgroundTransparency, badge.TextTransparency = 0, 0
            end
            -- pop-in animation
            sc.Scale = 0.8
            task.delay(((i - first) % 12) * 0.025, function() if sc.Parent then tw(sc, { Scale = 1 }, 0.35, BACK) end end)
        end
    end
    function filterAndRender()
        local words = {}
        for w in Emo.query:lower():gmatch("%S+") do words[#words + 1] = w end
        local src = Emo.catalog
        if Emo.favOnly then
            src = {}
            for id, name in pairs(Emo.fav) do src[#src + 1] = { id = id, name = name } end
            table.sort(src, function(a, b) return a.name:lower() < b.name:lower() end)
        end
        local out = {}
        for _, it in ipairs(src) do
            local hay = it.name:lower() .. " " .. idText(it.id)
            local okAll = true
            for _, w in ipairs(words) do if not hay:find(w, 1, true) then okAll = false; break end end
            if okAll then out[#out + 1] = it end
        end
        Emo.filtered = out
        renderCards()
    end
    local deb = 0
    search:GetPropertyChangedSignal("Text"):Connect(function()
        deb += 1
        local my = deb
        task.delay(0.3, function()
            if my == deb then Emo.query = search.Text; Emo.page = 1; filterAndRender() end
        end)
    end)
    prevB.MouseButton1Click:Connect(function() if Emo.page > 1 then Emo.page -= 1; renderCards() end end)
    nextB.MouseButton1Click:Connect(function()
        if Emo.page < math.ceil(#Emo.filtered / Emo.perPage) then Emo.page += 1; renderCards() end
    end)
    table.insert(Menu_Resized, function() if Emo.loaded then renderCards() end end)
    EmoTab.OnOpen = function() if Emo.loaded then task.wait(0.05); renderCards() end end

    -- catalog loading (with a disk cache fallback)
    task.spawn(function()
        local data
        local ok, raw = pcall(function() return game:HttpGet(URL) end)
        if ok and type(raw) == "string" then
            local ok2, d = pcall(function() return HttpService:JSONDecode(raw) end)
            if ok2 and type(d) == "table" then
                data = d
                pcall(function()
                    if type(writefile) == "function" then
                        if type(isfolder) == "function" and not isfolder(SAVE_DIR) and type(makefolder) == "function" then makefolder(SAVE_DIR) end
                        writefile(CACHE, raw)
                    end
                end)
            end
        end
        if not data then
            pcall(function()
                if type(isfile) == "function" and isfile(CACHE) then data = HttpService:JSONDecode(readfile(CACHE)) end
            end)
        end
        local src = data and (type(data.data) == "table" and data.data or data)
        local seen, items = {}, {}
        if src then
            for i, v in ipairs(src) do
                if i > 60000 then break end
                if type(v) == "table" then
                    local id = parseId(v.id)
                    if id and not seen[id] then
                        seen[id] = true
                        local name = type(v.name) == "string" and v.name:gsub("%c", " ") or ("Emote " .. idText(id))
                        if #name == 0 or #name > 200 then name = "Emote " .. idText(id) end
                        items[#items + 1] = { id = id, name = name }
                    end
                end
            end
        end
        Emo.catalog = items
        Emo.loaded = true
        if #items == 0 then
            pageLbl.Text = "Could not load the emote list. You can still use a custom ID below."
        else
            filterAndRender()
        end
    end)
    -- pulsing outline on the playing card
    bind(RunService.Heartbeat, function()
        local id = Emo.playingId
        local ref = id and Emo.cards[id]
        if ref then ref.stroke.Transparency = 0.1 + (math.sin(os.clock() * 5) + 1) * 0.15 end
    end)
    onUnload(function() disposeTrack() end)
end

----------------------------------------------------------------------
-- TAB: TROLL
----------------------------------------------------------------------
-- Keep the existing Emotes controls (Loop, Move While Playing,
-- Favorites Only and Emote Speed) as the only emote settings.
-- The separate FE preset controls from the earlier draft were removed to
-- avoid duplicating or replacing the user's existing Emotes configuration.

----------------------------------------------------------------------
-- TAB: PROFILE (profile icons, popup menu, presets, themes, "Viski User" tag)
----------------------------------------------------------------------
do
    local PT = NewTab("Profile", "id-card")
    local st = Prof.style
    local ui = {}
    local function col(h, fb) return Prof.Col(h, fb) end
    local function commit() Save(); Prof.Restyle() end

    PT:Section("Profile Icons")
    PT:Toggle("Profile", false, function(v) Prof.enabled = v end)
    PT:Toggle("Hide Deads", S.hideDead, function(v) S.hideDead = v; Save() end)
    PT:Toggle("Show Names", S.profileNames, function(v) S.profileNames = v; Save() end)
    PT:Stepper("Profile Size", 24, 90, 4, S.profileSize, function(v) return v .. " px" end, function(v) S.profileSize = v; Save() end)
    PT:Label("Tap a player profile for icon controls: teleport, spectate, fling, expose role and kill (the knife works like the Kill Players list in the Murderer tab, so you need the Knife). Tap outside the popup to dismiss it. The eye control on-screen stops spectating.")
    PT:Slider("Stick Distance", 5, 15, 7, 1, function(v) Act.stickDist = v end, function(v) return v .. " studs" end)

    ---------------------------------------------------------------- presets
    local STYLE_KEYS = { "shape", "ringMode", "accent", "nameMode", "nameColor", "popTop", "popBottom", "popTransparency",
        "popStrokeMode", "popImage", "popTint", "ringScale", "popRadius", "cane" }
    local PRESETS = {
        Classic = {},
        Neon = { shape = "Circle", ringMode = "Custom", accent = "#00F0FF", nameMode = "Custom", nameColor = "#00F0FF", popTop = "#06121F",
            popBottom = "#02060C", popTransparency = 0.1, popStrokeMode = "Custom", ringScale = 1.4, popRadius = 10, cane = false },
        Glass = { shape = "Rounded", nameMode = "Custom", nameColor = "#FFFFFF", popTop = "#FFFFFF", popBottom = "#A8C8D8", popTransparency = 0.55,
            popStrokeMode = "Custom", accent = "#FFFFFF", ringScale = 0.8, popRadius = 18, cane = false },
        Christmas = { shape = "Circle", ringMode = "Custom", accent = "#FFCD5C", nameMode = "Custom", nameColor = "#FFFFFF", popTop = "#B01C2C",
            popBottom = "#12603F", popStrokeMode = "Custom", ringScale = 1.2, popRadius = 14, cane = true },
        Midnight = { shape = "Rounded", ringMode = "Custom", accent = "#8080E0", nameMode = "Custom", nameColor = "#E0E0FF", popTop = "#2E2E5C",
            popBottom = "#101026", popStrokeMode = "Custom", ringScale = 1, popRadius = 16, cane = false },
        Sakura = { shape = "Circle", ringMode = "Custom", accent = "#FF9EC7", nameMode = "Custom", nameColor = "#FFD6E8", popTop = "#5C2E46",
            popBottom = "#2A1220", popStrokeMode = "Custom", ringScale = 1.1, popRadius = 16, cane = false },
        Minimal = { shape = "Square", popTop = "#2A2A2A", popBottom = "#161616", ringScale = 0.6, popRadius = 6, cane = false },
    }
    local PRESET_ORDER = { "Classic", "Neon", "Glass", "Christmas", "Midnight", "Sakura", "Minimal" }
    -- popup background images (asset ids already used by the menu background presets)
    local POP_IMG = { Main = "rbxassetid://82503368188240", Extra = "rbxassetid://75141440720375", ["Extra 1"] = "rbxassetid://131127340766745",
        ["Extra 2"] = "rbxassetid://103408204293875", Furina = "rbxassetid://133222171266319" }
    local POP_IMG_ORDER = { "None", "Main", "Extra", "Extra 1", "Extra 2", "Furina", "Custom" }
    local function imgChoice()
        if st.popImage == "" then return "None" end
        for name, id in pairs(POP_IMG) do if id == st.popImage then return name end end
        return "Custom"
    end
    local function syncUi()
        local function try(obj, ...) if obj then pcall(obj.Set, obj, ...) end end
        try(ui.shape, st.shape); try(ui.ringMode, st.ringMode); try(ui.nameMode, st.nameMode); try(ui.popStroke, st.popStrokeMode)
        try(ui.accent, col(st.accent, C.gold), true); try(ui.nameColor, col(st.nameColor, C.snow), true)
        try(ui.popTop, col(st.popTop, C.bg), true); try(ui.popBottom, col(st.popBottom, C.bg), true)
        try(ui.ringScale, st.ringScale); try(ui.popTransparency, st.popTransparency); try(ui.popRadius, st.popRadius)
        try(ui.cane, st.cane, true); try(ui.imgPreset, imgChoice())
        if ui.imgInput and POP_IMG[imgChoice()] == nil then pcall(ui.imgInput.Set, ui.imgInput, st.popImage) end
    end
    local function applyPreset(name)
        local pr = PRESETS[name]
        if not pr then return end
        for _, k in ipairs(STYLE_KEYS) do
            if pr[k] ~= nil then st[k] = pr[k] else st[k] = Prof.DEFAULT[k] end
        end
        syncUi(); commit()
        Notify("Profile preset: " .. name, 2, C.green)
    end

    PT:Section("Ready-Made Profiles")
    PT:Selector("Preset", PRESET_ORDER, "Classic", function(v) applyPreset(v) end)
    PT:Label("Picking a preset replaces the icon shape, colors and popup look. You can keep tweaking everything below afterwards.")

    ---------------------------------------------------------------- custom theme
    PT:Section("Custom Theme")
    ui.shape = PT:Selector("Icon Shape", { "Circle", "Rounded", "Square" }, st.shape, function(v) st.shape = v; commit() end)
    ui.ringMode = PT:Selector("Ring Color", { "Role", "Custom" }, st.ringMode, function(v) st.ringMode = v; commit() end)
    ui.accent = PT:ColorInput("Accent Color", col(st.accent, C.gold), function(c) st.accent = Viski.ColorToHex(c); commit() end)
    ui.nameMode = PT:Selector("Name Color", { "Role", "Custom" }, st.nameMode, function(v) st.nameMode = v; commit() end)
    ui.nameColor = PT:ColorInput("Custom Name Color", col(st.nameColor, C.snow), function(c) st.nameColor = Viski.ColorToHex(c); commit() end)
    ui.ringScale = PT:Slider("Ring Thickness", 0.5, 2.5, st.ringScale, 0.1, function(v) st.ringScale = v; commit() end, function(v) return string.format("%.1fx", v) end)

    ---------------------------------------------------------------- popup
    PT:Section("Popup Menu Background")
    ui.popTop = PT:ColorInput("Top Color", col(st.popTop, C.bg), function(c) st.popTop = Viski.ColorToHex(c); commit() end)
    ui.popBottom = PT:ColorInput("Bottom Color", col(st.popBottom, C.bg), function(c) st.popBottom = Viski.ColorToHex(c); commit() end)
    ui.popTransparency = PT:Slider("Transparency", 0, 0.9, st.popTransparency, 0.05, function(v) st.popTransparency = v; commit() end, function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end)
    ui.popRadius = PT:Slider("Corner Radius", 0, 24, st.popRadius, 1, function(v) st.popRadius = v; commit() end, function(v) return v .. " px" end)
    ui.popW = PT:Slider("Popup Width", 238, 420, math.max(238, st.popW), 2, function(v) st.popW = v; commit() end, function(v) return v .. " px" end)
    ui.popH = PT:Slider("Popup Height", 124, 300, st.popH, 2, function(v) st.popH = v; commit() end, function(v) return v .. " px" end)
    ui.popStroke = PT:Selector("Border Color", { "Role", "Custom" }, st.popStrokeMode, function(v) st.popStrokeMode = v; commit() end)
    ui.cane = PT:Toggle("Candy Cane Bar", st.cane, function(v) st.cane = v; commit() end)
    ui.imgInput = PT:Input("Custom Image ID / URL", "rbxassetid://… or https://…", POP_IMG[imgChoice()] == nil and st.popImage or "", function(text)
        local m = string.match(text or "", "^%s*(.-)%s*$")
        if m == "" then return end
        if string.match(m, "^%d+$") then m = "rbxassetid://" .. m end
        if not (string.match(m, "^rbxassetid://") or string.match(m, "^https?://")) then
            Notify("Use rbxassetid://<id> or an https:// URL", 3, C.redHi)
            return
        end
        st.popImage = m
        st.popTint = ""
        pcall(ui.imgPreset.Set, ui.imgPreset, "Custom")
        commit()
    end)

    ---------------------------------------------------------------- gallery backgrounds (Wikimedia Commons, no watermarks / ads)
    PT:Section("Backgrounds")
    local GALLERY = {
        { name = "Aurora Over Alaska", src = "https://upload.wikimedia.org/wikipedia/commons/thumb/d/d3/Aurora_borealis_over_Eielson_Air_Force_Base%2C_Alaska.jpg/1280px-Aurora_borealis_over_Eielson_Air_Force_Base%2C_Alaska.jpg||https://upload.wikimedia.org/wikipedia/commons/d/d3/Aurora_borealis_over_Eielson_Air_Force_Base%2C_Alaska.jpg", credit = "Public domain (US government work) • Wikimedia Commons" },
        { name = "Aurora STEVE", src = "https://upload.wikimedia.org/wikipedia/commons/thumb/0/07/The_Aurora_Named_STEVE_%2826938621998%29.jpg/1280px-The_Aurora_Named_STEVE_%2826938621998%29.jpg||https://upload.wikimedia.org/wikipedia/commons/0/07/The_Aurora_Named_STEVE_%2826938621998%29.jpg", credit = "CC0 • Wikimedia Commons" },
        { name = "Lyngen Alps Aurora", src = "https://upload.wikimedia.org/wikipedia/commons/thumb/6/60/Aurora_borealis_above_Storfjorden_and_the_Lyngen_Alps_in_moonlight%2C_2012_March.jpg/1280px-Aurora_borealis_above_Storfjorden_and_the_Lyngen_Alps_in_moonlight%2C_2012_March.jpg||https://upload.wikimedia.org/wikipedia/commons/6/60/Aurora_borealis_above_Storfjorden_and_the_Lyngen_Alps_in_moonlight%2C_2012_March.jpg", credit = "see the file page on Wikimedia Commons • Wikimedia Commons" },
        { name = "Grand Canyon Sunset", src = "https://upload.wikimedia.org/wikipedia/commons/thumb/8/8f/Grand_Canyon_Hopi_Point_Evening_Light_2013.jpg/1280px-Grand_Canyon_Hopi_Point_Evening_Light_2013.jpg||https://upload.wikimedia.org/wikipedia/commons/8/8f/Grand_Canyon_Hopi_Point_Evening_Light_2013.jpg", credit = "CC BY-SA 3.0, Tuxyso • Wikimedia Commons" },
        { name = "Swiss Alps Scuol", src = "https://upload.wikimedia.org/wikipedia/commons/thumb/c/c9/Scuol-Motta_Naluns%2C_15-09-2023._%28actm.%29_09.jpg/1280px-Scuol-Motta_Naluns%2C_15-09-2023._%28actm.%29_09.jpg||https://upload.wikimedia.org/wikipedia/commons/c/c9/Scuol-Motta_Naluns%2C_15-09-2023._%28actm.%29_09.jpg", credit = "CC0 • Wikimedia Commons" },
        { name = "Estonian Aurora", src = "https://upload.wikimedia.org/wikipedia/commons/thumb/0/07/Virmalised_18.03.15_%282%29.jpg/1280px-Virmalised_18.03.15_%282%29.jpg||https://upload.wikimedia.org/wikipedia/commons/0/07/Virmalised_18.03.15_%282%29.jpg", credit = "CC BY-SA 4.0 • Wikimedia Commons" },
        { name = "Shipka Pass Snow", src = "https://upload.wikimedia.org/wikipedia/commons/thumb/7/72/Snow_Scene_at_Shipka_Pass_1.JPG/1280px-Snow_Scene_at_Shipka_Pass_1.JPG||https://upload.wikimedia.org/wikipedia/commons/7/72/Snow_Scene_at_Shipka_Pass_1.JPG", credit = "see the file page on Wikimedia Commons • Wikimedia Commons" },
        { name = "Lapland Green Sky", src = "https://upload.wikimedia.org/wikipedia/commons/thumb/8/80/Gentle_but_wide_green_aurora_display_over_Levi%2C_Kittil%C3%A4%2C_Lapland%2C_Finland%2C_2023_September_-_2.jpg/1280px-Gentle_but_wide_green_aurora_display_over_Levi%2C_Kittil%C3%A4%2C_Lapland%2C_Finland%2C_2023_September_-_2.jpg||https://upload.wikimedia.org/wikipedia/commons/8/80/Gentle_but_wide_green_aurora_display_over_Levi%2C_Kittil%C3%A4%2C_Lapland%2C_Finland%2C_2023_September_-_2.jpg", credit = "see the file page on Wikimedia Commons • Wikimedia Commons" },
        { name = "Torkilstöten Night", src = "https://upload.wikimedia.org/wikipedia/commons/thumb/0/0d/Aurora_borealis_Torkilst%C3%B6ten_December_2016_01.jpg/1280px-Aurora_borealis_Torkilst%C3%B6ten_December_2016_01.jpg||https://upload.wikimedia.org/wikipedia/commons/0/0d/Aurora_borealis_Torkilst%C3%B6ten_December_2016_01.jpg", credit = "see the file page on Wikimedia Commons • Wikimedia Commons" },
        { name = "Church Aurora Painting", src = "https://upload.wikimedia.org/wikipedia/commons/thumb/d/da/Frederic_Edwin_Church_-_Aurora_Borealis_-_Google_Art_Project.jpg/1280px-Frederic_Edwin_Church_-_Aurora_Borealis_-_Google_Art_Project.jpg||https://upload.wikimedia.org/wikipedia/commons/d/da/Frederic_Edwin_Church_-_Aurora_Borealis_-_Google_Art_Project.jpg", credit = "Public domain painting • Wikimedia Commons" },
        { name = "Vintage Northern Lights", src = "https://upload.wikimedia.org/wikipedia/commons/thumb/4/4f/Aurora_Borealis_or_Northern_lights.jpg/1280px-Aurora_Borealis_or_Northern_lights.jpg||https://upload.wikimedia.org/wikipedia/commons/4/4f/Aurora_Borealis_or_Northern_lights.jpg", credit = "Public domain (published before 1929) • Wikimedia Commons" },
    }
    local creditLbl = PT:Label("Tap a picture to use it as the profile popup background. Online pictures are downloaded once from Wikimedia Commons and cached, so the executor needs HttpGet, writefile and getcustomasset. The popup buttons take on the picture's main color.")
    -- main color per picture (picked from each picture's title/theme, not measured from the pixels)
    local BG_ACCENT = {
        ["Aurora Over Alaska"] = "#3DDC97", ["Aurora STEVE"] = "#B565FF", ["Lyngen Alps Aurora"] = "#4FE3C1", ["Grand Canyon Sunset"] = "#FF8A4C",
        ["Swiss Alps Scuol"] = "#4DA3FF", ["Estonian Aurora"] = "#57E389", ["Shipka Pass Snow"] = "#9CC9F2", ["Lapland Green Sky"] = "#6BE86B",
        ["Torkilst\u{F6}ten Night"] = "#4BD6A8", ["Church Aurora Painting"] = "#D9A441", ["Vintage Northern Lights"] = "#7FD1B9",
    }
    local bgItems = { { name = "None", src = "", thumb = "" } }
    for _, pname in ipairs({ "Main", "Extra", "Extra 1", "Extra 2", "Furina" }) do
        if POP_IMG[pname] then bgItems[#bgItems + 1] = { name = pname, src = POP_IMG[pname], thumb = POP_IMG[pname], credit = "Menu background asset" } end
    end
    for _, g in ipairs(GALLERY) do
        bgItems[#bgItems + 1] = { name = g.name, src = g.src, thumb = g.src, accent = BG_ACCENT[g.name], credit = g.credit }
    end
    local function bgCurrent()
        for _, it in ipairs(bgItems) do if it.src == st.popImage then return it.name end end
        return nil
    end
    ui.bgGrid = PT:ImageGrid(bgItems, bgCurrent(), function(it)
        st.popImage = it.src
        st.popTint = it.accent or ""
        if it.src == "" then creditLbl:Set("Background removed.")
        else creditLbl:Set(it.name .. "  \u{2022}  " .. tostring(it.credit or "")) end
        commit()
    end)
    ui.imgPreset = { Set = function() if ui.bgGrid then ui.bgGrid:Select(bgCurrent()) end end }

    ---------------------------------------------------------------- Viski User tag + presence
    local tagFolder = New("Folder", { Name = "ViskiTags", Parent = Gui })
    Viski.Users = Viski.Users or {}
    local Pres = { server = {}, manual = {}, status = "Presence server URL not set" }
    local tags = {}

    PT:Section("Viski User Tag")
    PT:Toggle("Viski User Tag", st.tagOn, function(v) st.tagOn = v; Save() end)
    PT:Toggle("Hide Behind Walls", st.tagWalls, function(v) st.tagWalls = v; Save() end)
    PT:Toggle("Show Tag On Me (preview)", st.tagSelf, function(v) st.tagSelf = v; Save() end)
    PT:Slider("Tag Distance", 20, 100, st.tagDist, 5, function(v) st.tagDist = v; Save() end, function(v) return v .. " studs" end)
    PT:Slider("Tag Height", 1, 8, st.tagHeight, 0.1, function(v) st.tagHeight = v; Save() end, function(v) return string.format("%.1f studs", v) end)
    PT:ColorInput("Tag Color", col(st.tagColor, C.gold), function(c) st.tagColor = Viski.ColorToHex(c); Save() end)
    PT:Input("Tag Text", "Viski User", st.tagText, function(text)
        local m = string.match(text or "", "^%s*(.-)%s*$")
        if m ~= "" then st.tagText = string.sub(m, 1, 20); Save() end
    end)
    PT:Label("The tag shows above other players who run this script. Full strength up to 10 studs inside the distance, fading out toward the limit (50 studs by default: 40 solid, 45 half, 50 gone). It rises above the profile icon when Profile is on and is hidden when a wall is in the way.")

    PT:Section("Presence")
    local presLbl = PT:Label(Pres.status)
    PT:Input("Presence Server URL", "https://your-server", st.presenceUrl, function(text)
        local m = string.match(text or "", "^%s*(.-)%s*$")
        if m ~= "" and not string.match(m, "^https?://") then Notify("The URL must start with https://", 3, C.redHi) return end
        st.presenceUrl = m; Save()
    end)
    PT:Toggle("Announce Me As Viski User", st.announce, function(v) st.announce = v; Save() end)
    PT:Label("Other script users can only be told apart through a server both sides talk to. Every 30 s the script sends this server's job id and your user id to the URL above and gets back the Viski users in this server; your id is only stored while Announce is on.")
    PT:Input("Mark Player As Viski User", "username", "", function(text)
        local m = string.match(text or "", "^%s*(.-)%s*$")
        if m == "" then return end
        local pl = Players:FindFirstChild(m)
        if not pl then
            for _, q in ipairs(Players:GetPlayers()) do
                if string.lower(q.DisplayName) == string.lower(m) then pl = q break end
            end
        end
        if not pl then Notify("Player not found in this server", 2.5, C.redHi) return end
        Pres.manual[pl.UserId] = true; Viski.Users[pl] = true
        Notify("Marked " .. pl.DisplayName, 2, C.green)
    end)
    PT:Button("@trash Clear Marked Players", function()
        table.clear(Pres.manual)
        for pl in pairs(Viski.Users) do if not Pres.server[pl.UserId] then Viski.Users[pl] = nil end end
        Notify("Marks cleared", 2)
    end, C.red)

    local function reqFn()
        return (type(request) == "function" and request) or (type(http_request) == "function" and http_request)
            or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
            or (type(fluxus) == "table" and type(fluxus.request) == "function" and fluxus.request) or nil
    end
    -- protocol (see viski-presence/worker.js): POST {url}/sync {"job":"<jobId>","user":<userId>,"announce":bool} -> {"users":[<userId>, ...]}
    local function pollOnce()
        local url = string.gsub(st.presenceUrl or "", "/+$", "")
        if url == "" then Pres.status = "Presence server URL not set" return end
        local req = reqFn()
        if not req then Pres.status = "Executor has no request()" return end
        local ok, res = pcall(req, { Url = url .. "/sync", Method = "POST", Headers = { ["Content-Type"] = "application/json" },
            Body = HttpService:JSONEncode({ job = game.JobId, user = LP.UserId, announce = st.announce == true }) })
        if not (ok and type(res) == "table") then Pres.status = "Server unreachable" return end
        local code = tonumber(res.StatusCode or res.Status)
        if code and (code < 200 or code >= 300) then Pres.status = "Server error " .. code return end
        local okj, data = pcall(HttpService.JSONDecode, HttpService, res.Body or res.body or "")
        if not (okj and type(data) == "table" and type(data.users) == "table") then Pres.status = "Unexpected reply (expected {\"users\":[ids]})" return end
        table.clear(Pres.server)
        for _, id in ipairs(data.users) do Pres.server[tonumber(id) or 0] = true end
        Pres.status = "Connected • " .. #data.users .. " Viski user(s) reported for this server"
    end
    local function applyUsers()
        for _, pl in ipairs(Players:GetPlayers()) do
            Viski.Users[pl] = ((Pres.server[pl.UserId] or Pres.manual[pl.UserId]) and true) or nil
        end
    end
    PT:Button("@refresh-cw Refresh Users Now", function() task.spawn(function() pollOnce(); applyUsers(); presLbl:Set(Pres.status) end) end, C.greenDk)
    task.spawn(function()
        task.wait(3)
        while Viski.alive do
            if st.presenceUrl ~= "" then pcall(pollOnce) end
            applyUsers()
            presLbl:Set(Pres.status)
            task.wait(30) -- one request per 30 s keeps a free Cloudflare plan (100k requests/day) good for ~34 always-on users
        end
    end)

    ---------------------------------------------------------------- tag rendering (10 Hz)
    local function dropTag(pl)
        local rec = tags[pl]
        if rec then pcall(function() rec.gui:Destroy() end); tags[pl] = nil end
    end
    local function makeTag(head)
        local tc = col(st.tagColor, C.gold)
        local gui = New("BillboardGui", { Name = "ViskiUserTag", Adornee = head, AlwaysOnTop = false, Size = UDim2.fromOffset(112, 22),
            StudsOffset = Vector3.new(0, st.tagHeight, 0), LightInfluence = 0, Enabled = false, Parent = tagFolder })
        local frame = New("Frame", { Parent = gui, Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.bg, BackgroundTransparency = 0.25, BorderSizePixel = 0 })
        Corner(frame, 8)
        local stroke = Stroke(frame, tc, 1.2, 0)
        local ic = Viski.IconImage(frame, "badge-check", 13, tc, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, 0), ZIndex = 3 })
        local lbl = New("TextLabel", { Parent = frame, BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -28, 1, 0),
            Text = st.tagText, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = tc, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 })
        return { gui = gui, frame = frame, stroke = stroke, ic = ic, lbl = lbl, head = head, text = nil, color = nil }
    end
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    local acc = 0
    bind(RunService.Heartbeat, function(dt)
        acc += dt
        if acc < 0.1 then return end
        acc = 0
        local cam = Cam()
        if not cam then return end
        if not st.tagOn or (next(Viski.Users) == nil and not st.tagSelf) then
            for pl in pairs(tags) do dropTag(pl) end
            return
        end
        local filter
        if st.tagWalls then
            filter = {}
            for _, q in ipairs(Players:GetPlayers()) do if q.Character then filter[#filter + 1] = q.Character end end
            rayParams.FilterDescendantsInstances = filter
        end
        local camPos = cam.CFrame.Position
        local maxD = st.tagDist
        local fadeFrom = math.max(1, maxD - 10)
        local tanHalf = math.tan(math.rad(cam.FieldOfView) / 2)
        for _, pl in ipairs(Players:GetPlayers()) do
            local on = Viski.Users[pl] or (pl == LP and st.tagSelf)
            local head = on and pl.Character and pl.Character:FindFirstChild("Head")
            if not head then
                if tags[pl] then dropTag(pl) end
            else
                local rec = tags[pl]
                if rec and rec.head ~= head then dropTag(pl); rec = nil end
                if not rec then rec = makeTag(head); tags[pl] = rec end
                local dist = (head.Position - camPos).Magnitude
                local visible = dist <= maxD
                if visible and st.tagWalls then
                    local hit = Workspace:Raycast(camPos, head.Position + Vector3.new(0, 1, 0) - camPos, rayParams)
                    if hit and hit.Instance.CanCollide and hit.Instance.Transparency < 0.8 then visible = false end
                end
                if rec.gui.Enabled ~= visible then rec.gui.Enabled = visible end
                if visible then
                    local a = math.clamp((dist - fadeFrom) / (maxD - fadeFrom), 0, 1)
                    if rec.lastA ~= a then
                        rec.lastA = a
                        rec.frame.BackgroundTransparency = 0.25 + 0.75 * a
                        rec.stroke.Transparency = a
                        rec.ic.ImageTransparency = a
                        rec.lbl.TextTransparency = a
                    end
                    local offset = st.tagHeight
                    local pit = Prof.enabled and Prof.items[pl]
                    if pit and pit.root.Visible then
                        local k = 2 * dist * tanHalf / math.max(1, cam.ViewportSize.Y)
                        offset = math.max(offset, 2.2 + (S.profileSize + 18 + 8) * k)
                    end
                    if rec.lastOff ~= offset then rec.lastOff = offset; rec.gui.StudsOffset = Vector3.new(0, offset, 0) end
                    if rec.text ~= st.tagText then
                        rec.text = st.tagText; rec.lbl.Text = st.tagText
                        rec.gui.Size = UDim2.fromOffset(math.clamp(34 + #st.tagText * 7, 60, 190), 22)
                    end
                    if rec.color ~= st.tagColor then
                        rec.color = st.tagColor
                        local tc = col(st.tagColor, C.gold)
                        rec.stroke.Color, rec.ic.ImageColor3, rec.lbl.TextColor3 = tc, tc, tc
                    end
                end
            end
        end
    end)
    bind(Players.PlayerRemoving, function(pl) dropTag(pl); Viski.Users[pl] = nil end)
    onUnload(function()
        for pl in pairs(tags) do dropTag(pl) end
        pcall(function() tagFolder:Destroy() end)
    end)

    PT:Section("Spectate")
    PT:Button("@eye-off Stop Spectating", function() Act.StopSpectate() end, C.greenDk)
end

local TrollTab = NewTab("Troll", "venetian-mask")
do
    TrollTab:Section("Fling")
    TrollTab:Toggle("Fling Menu", false, function(v) FlingUI.Set(v) end)
    TrollTab:Slider("Fling Power", 4000, 30000, S.flingPower, 500, function(v) S.flingPower = v; Save() end)
    TrollTab:Slider("Fling Duration", 1, 6, S.flingTime, 0.5, function(v) S.flingTime = v; Save() end, function(v) return v .. " s" end)
    do
        local flingAllRunning = false
        TrollTab:Button("Fling All Players", function()
            if flingAllRunning or Act.flinging then Notify("A fling is already running", 2, C.gold) return end
            flingAllRunning, Act.flingAllStop = true, false
            local tried, ran = 0, 0
            for _, p in ipairs(Players:GetPlayers()) do
                if not Viski.alive or Act.flingAllStop then break end
                if p ~= LP and p.Parent and not (Viski.IsSafe and Viski.IsSafe(p)) then
                    local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 and hum.RootPart and not hum.Sit then
                        tried = tried + 1
                        Act.Fling(p)
                        if Act.flinging then
                            ran = ran + 1
                            local t0 = os.clock()
                            while Act.flinging and Viski.alive and not Act.flingAllStop
                                and os.clock() - t0 < (tonumber(S.flingTime) or 2.5) + 8 do
                                task.wait(0.1)
                            end
                            if Act.flinging and not Act.flingAllStop then Act.flinging = false end
                        end
                        task.wait(0.1)
                    end
                end
            end
            flingAllRunning = false
            Notify(string.format("Fling All: tried %d, started on %d player(s)", tried, ran), 3, C.green)
        end)
    end
    local touchFling = false
    local touchConnections = {}
    local touchDebounce = {}
    local function clearTouchConnections()
        for _, c in ipairs(touchConnections) do pcall(function() c:Disconnect() end) end
        table.clear(touchConnections)
        table.clear(touchDebounce)
    end
    local function hookTouchFling(character)
        clearTouchConnections()
        if not touchFling or not character then return end
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                touchConnections[#touchConnections + 1] = part.Touched:Connect(function(hit)
                    if not touchFling or not hit then return end
                    local model = hit:FindFirstAncestorOfClass("Model")
                    local target = model and Players:GetPlayerFromCharacter(model)
                    if not target or target == LP or touchDebounce[target] or Act.flinging then return end
                    touchDebounce[target] = true
                    Act.Fling(target)
                    task.delay(math.max(1, S.flingTime), function() touchDebounce[target] = nil end)
                end)
            end
        end
    end
    TrollTab:Toggle("Touch Fling", false, function(v)
        touchFling = v
        if v then hookTouchFling(LP.Character) else clearTouchConnections() end
    end)
    bind(LP.CharacterAdded, function(character) task.wait(0.4); hookTouchFling(character) end)
    onUnload(clearTouchConnections)
    TrollTab:Button("Stop Fling", function() Act.StopFling() end, C.redHi)

    ------------------------------------------------------------------
    -- FLING EXTRAS: targets • whitelist • loop • auto • touch fling button
    ------------------------------------------------------------------
    do
        local WL = {}
        for _, userId in ipairs(S.flingWL) do
            if type(userId) == "number" then WL[userId] = true end
        end
        local FX = { sel = nil, loop = S.loopFling, autoSheriff = false, autoMurd = false, sheriffDelay = 6, murdDelay = 6, cancel = false }
        local origFling = Act.Fling
        Act.Fling = function(p)
            if p and WL[p.UserId] then Notify(p.DisplayName .. " is whitelisted", 2, C.gold) return end
            origFling(p)
        end
        local function setTouch(v)
            touchFling = v
            if v then hookTouchFling(LP.Character) else clearTouchConnections() end
        end
        local touchBind
        touchBind = Viski.MakeBind("TF", Viski.BindPos.touch, function() setTouch(not touchFling); touchBind.SetActive(touchFling) end)
        local function valid(p)
            return p and p ~= LP and p.Parent and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and not WL[p.UserId]
        end
        local function flingAndWait(p)
            if not valid(p) then return end
            Act.Fling(p)
            local t0 = os.clock()
            task.wait(0.1)
            while Act.flinging and Viski.alive and os.clock() - t0 < 10 and not FX.cancel do task.wait(0.1) end
        end
        TrollTab:Section("Fling Targets")
        TrollTab:Button("Fling Everyone", function()
            task.spawn(function()
                FX.cancel = false
                for _, p in ipairs(Players:GetPlayers()) do
                    if FX.cancel or not Viski.alive then break end
                    flingAndWait(p)
                end
            end)
        end, C.red)
        TrollTab:Button("Fling Nearest", function()
            local me = myHRP()
            if not me then return end
            local best, bd
            for _, p in ipairs(Players:GetPlayers()) do
                if valid(p) then
                    local d = (p.Character.HumanoidRootPart.Position - me.Position).Magnitude
                    if not bd or d < bd then best, bd = p, d end
                end
            end
            if best then Act.Fling(best) else Notify("No one to fling", 2, C.redHi) end
        end)
        TrollTab:Button("Fling Murderer", function()
            local m = Roles.Find("murderer")
            if valid(m) then Act.Fling(m) else Notify("No murderer found", 2, C.redHi) end
        end)
        TrollTab:Button("Fling Sheriff", function()
            local s = Roles.Find("sheriff") or Roles.Find("hero")
            if valid(s) then Act.Fling(s) else Notify("No sheriff found", 2, C.redHi) end
        end)
        TrollTab:Button("Cancel Fling", function() FX.cancel = true; Act.StopFling() end, C.redHi)

        TrollTab:Section("Selected Player & Whitelist")
        local selLbl = TrollTab:Label("Selected: <b>None</b>")
        local function selLabel()
            selLbl:Set("Selected: <b>" .. (FX.sel and FX.sel.DisplayName or "None") .. "</b>" .. ((FX.sel and WL[FX.sel.UserId]) and "  (whitelisted)" or ""))
        end
        TrollTab:Button("Select Next Player", function()
            local list = {}
            for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then list[#list + 1] = p end end
            table.sort(list, function(a, b) return string.lower(a.Name) < string.lower(b.Name) end)
            local idx = 0
            for i, p in ipairs(list) do if p == FX.sel then idx = i end end
            FX.sel = list[idx + 1]
            selLabel()
        end)
        TrollTab:Button("Fling Selected", function()
            if FX.sel then Act.Fling(FX.sel) else Notify("Select a player first", 2, C.redHi) end
        end, C.red)
        TrollTab:Button("Whitelist Selected", function()
            if FX.sel then
                if not WL[FX.sel.UserId] then
                    WL[FX.sel.UserId] = true
                    table.insert(S.flingWL, FX.sel.UserId)
                    Save()
                end
                selLabel()
                Notify("Whitelisted " .. FX.sel.DisplayName, 2, C.green)
            end
        end)
        TrollTab:Button("Un-whitelist Selected", function()
            if FX.sel then
                WL[FX.sel.UserId] = nil
                for i = #S.flingWL, 1, -1 do
                    if S.flingWL[i] == FX.sel.UserId then table.remove(S.flingWL, i) end
                end
                Save()
                selLabel()
            end
        end)
        TrollTab:Button("Clear WL", function()
            table.clear(WL)
            table.clear(S.flingWL)
            Save()
            selLabel()
            Notify("Whitelist cleared", 2)
        end)

        TrollTab:Section("Auto & Loop")
        Viski.PToggle(TrollTab, "Loop Fling", FX.loop, function(v)
            FX.loop, S.loopFling = v, v
            Save()
            if not v then FX.cancel = true; task.delay(0.3, function() FX.cancel = false end) end
        end)
        TrollTab:Label("Loop flings the selected player, or goes through everyone if nobody is selected.")
        Viski.PToggle(TrollTab, "Auto Fling Sheriff", false, function(v) FX.autoSheriff = v end)
        TrollTab:Slider("Auto Sheriff Delay", 1, 30, 6, 1, function(v) FX.sheriffDelay = v end, function(v) return v .. " s" end)
        Viski.PToggle(TrollTab, "Auto Fling Murderer", false, function(v) FX.autoMurd = v end)
        TrollTab:Slider("Auto Murderer Delay", 1, 30, 6, 1, function(v) FX.murdDelay = v end, function(v) return v .. " s" end)
        Viski.BindUI(TrollTab, "Touch Fling", touchBind, 10)

        task.spawn(function()
            local idx = 0
            while Viski.alive do
                if FX.loop and not Act.flinging then
                    if FX.sel then flingAndWait(FX.sel)
                    else
                        local list = Players:GetPlayers()
                        idx = idx % math.max(#list, 1) + 1
                        flingAndWait(list[idx])
                    end
                end
                task.wait(0.25)
            end
        end)
        task.spawn(function()
            local lastS, lastM = 0, 0
            while Viski.alive do
                task.wait(0.5)
                local now = os.clock()
                if FX.autoSheriff and not Act.flinging and now - lastS >= FX.sheriffDelay then
                    local s = Roles.Find("sheriff") or Roles.Find("hero")
                    if valid(s) then lastS = now; Act.Fling(s) end
                end
                if FX.autoMurd and not Act.flinging and now - lastM >= FX.murdDelay then
                    local m = Roles.Find("murderer")
                    if valid(m) then lastM = now; Act.Fling(m) end
                end
            end
        end)
    end
end

----------------------------------------------------------------------
-- TAB: SETTINGS
----------------------------------------------------------------------
local SetTab = NewTab("Settings", "settings")
do
    local vp = Cam().ViewportSize
    local function resizeMain()
        tw(Main, { Size = UDim2.fromOffset(S.width, S.height) }, 0.3, BACK)
        task.delay(0.35, function()
            if CurrentTab then movePill(CurrentTab, true) end
            for _, f in ipairs(Menu_Resized) do pcall(f) end
        end)
        Save()
    end
    SetTab:Section("Menu Size")
    SetTab:Stepper("Menu Width", 420, math.max(420, math.min(980, vp.X - 10)), 20, S.width, function(v) return v .. " px" end,
        function(v) S.width = v; resizeMain() end)
    SetTab:Stepper("Menu Height", 300, math.max(300, math.min(720, vp.Y - 20)), 20, S.height, function(v) return v .. " px" end,
        function(v) S.height = v; resizeMain() end)
    SetTab:Stepper("Text Size", 0.7, 1.5, 0.1, S.textScale, function(v) return math.floor(v * 100 + 0.5) .. "%" end,
        function(v) S.textScale = v; applyTextScale(); Save() end)
    SetTab:Section("Behavior")
    SetTab:Selector("Menu Key", { "RightShift", "RightControl", "Insert", "Home", "Delete", "K" }, S.toggleKey,
        function(v) S.toggleKey = v; Save(); Notify("Menu key: " .. v, 2); if Viski.MenuKeyBind then Viski.MenuKeyBind.Set(nil, v) end end)
    SetTab:Toggle("Snowfall", S.snow, function(v) S.snow = v; Save() end)
    SetTab:Toggle("Show Toggle Button", S.showToggleBtn, function(v)
        S.showToggleBtn = v; Save()
        if not Menu.open then
            ToggleBtn.Visible = v
            if v then tw(ToggleScale, { Scale = 1 }, 0.4, BACK) end
        end
    end)
    SetTab:Toggle("Lock Config", S.lockConfig, function(v)
        S.lockConfig = v
        if v then
            Notify("Config locked — changes are not saved", 2.5, C.gold)
        else
            Save()
            Notify("Config unlocked and saved", 2, C.green)
        end
    end)
    SetTab:Section("Extras")
    SetTab:Selector("Christmas Decorations", { "Full", "Light", "Off" }, "Full", function(v) Viski.SetDeco(v) end)
    SetTab:Button("Replay Tutorial", function() if Viski.StartTour then Viski.StartTour() end end, C.greenDk)
    SetTab:Toggle("Low Effects Mode (less lag)", false, function(v)
        Viski.lowFx = v
        Snow.Visible = (not v) and S.snow == true
    end)
    SetTab:Slider("Snow Amount", 0, 36, 36, 1, function(v)
        for i, fl in ipairs(flakes) do fl.f.Visible = i <= v end
    end, function(v) return tostring(math.floor(v)) end)
    local statLbl = New("TextLabel", { Parent = Gui, Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(170, 22),
        BackgroundColor3 = C.card, BackgroundTransparency = 0.2, Text = "", TextColor3 = C.snow, Font = Enum.Font.GothamBold,
        TextSize = 12, Visible = false, ZIndex = 120 })
    Corner(statLbl, 8)
    local frames, lastT = 0, os.clock()
    bind(RunService.RenderStepped, function()
        frames = frames + 1
        local now = os.clock()
        if now - lastT >= 0.5 then
            local fps = math.floor(frames / (now - lastT) + 0.5)
            frames, lastT = 0, now
            if statLbl.Visible then
                local ping = 0
                pcall(function() ping = math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) end)
                statLbl.Text = "" .. fps .. " FPS  •  " .. ping .. " ms"
            end
        end
    end)
    SetTab:Toggle("FPS & Ping Counter", false, function(v) statLbl.Visible = v end)
    SetTab:Button("Rejoin Server", function()
        Notify("Rejoining…", 2)
        local TS = game:GetService("TeleportService")
        if game.JobId ~= "" then pcall(function() TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
        else pcall(function() TS:Teleport(game.PlaceId, LP) end) end
    end, C.greenDk)
    SetTab:Button("Server Hop", function()
        Notify("Looking for another server…", 2)
        task.spawn(function()
            local ok, err = pcall(function()
                local HttpService = game:GetService("HttpService")
                local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
                local data = HttpService:JSONDecode(game:HttpGet(url))
                for _, sv in ipairs(data.data or {}) do
                    if sv.id ~= game.JobId and sv.playing and sv.maxPlayers and sv.playing < sv.maxPlayers - 1 then
                        game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, sv.id, LP)
                        return
                    end
                end
                error("no free server found")
            end)
            if not ok then Notify("Server hop failed: " .. tostring(err), 3, C.redHi) end
        end)
    end, C.greenDk)
    ----------------------------------------------------------------
    -- KEYBIND (menu key: click the box, press any key)
    ----------------------------------------------------------------
    SetTab:Section("Keybind")
    Viski.MenuKeyBind = SetTab:Keybind("Menu Keybind", S.toggleKey, function(k)
        S.toggleKey = k; Save(); Notify("Menu key: " .. k, 2)
        local c = Viski.Ctl and Viski.Ctl["Settings/Menu Key"]
        if c then pcall(function() c.obj:Set(k) end) end
    end)

    ----------------------------------------------------------------
    -- MOBILE BUTTON STYLE (icon + outline color of every bind / action button)
    ----------------------------------------------------------------
    SetTab:Section("Mobile Button Style")
    SetTab:ColorInput("Mobile Button Icon Color", Viski.BindColor or C.gold, function(col)
        Viski.SetBindColor(col); S.bindColor = Viski.ColorToHex(col); Save()
    end)
    SetTab:Label("Recolors the label and outline of every bind button (Throw Knife, Desync, Invis, Shoot, Aim, ...). The round Grab Gun button keeps its own look.")

    ----------------------------------------------------------------
    -- THEME / BACKGROUND
    ----------------------------------------------------------------
    SetTab:Section("Theme / Background")
    local THEME_NAMES = { "Default", "Lunar Abyss" }
    local PAL0 = {}
    for _, k in ipairs({ "bg", "side", "card", "cardHover", "line", "off", "red", "redHi", "green", "greenDk", "gold", "dim" }) do PAL0[k] = C[k] end
    local function hx(t) return Viski.HexToColor3(t) end
    local PAL = {
        Default = PAL0,
        -- colors are the hex values of raw.txt's "Lunar Abyss" theme; which slot gets which one is my mapping
        ["Lunar Abyss"] = {
            bg = hx("#1A1A33"), side = hx("#2E2E5C"), card = hx("#333366"), cardHover = hx("#404080"), line = hx("#6060A0"),
            off = hx("#101026"), red = hx("#6060C0"), redHi = hx("#8080E0"), green = hx("#A0A0FF"), greenDk = hx("#5050A0"),
            gold = hx("#C0C0FF"), dim = hx("#E0E0FF"),
        },
    }
    local gradObj = { main = Main:FindFirstChildOfClass("UIGradient"), top = TopGrad, side = SideBG:FindFirstChildOfClass("UIGradient") }
    local function kp(t, c) return ColorSequenceKeypoint.new(t, c) end
    local GRAD = { Default = {}, ["Lunar Abyss"] = {
        main = ColorSequence.new(hx("#0A0A1A"), hx("#2E2E5C")),
        top = ColorSequence.new({ kp(0, hx("#404080")), kp(0.55, hx("#5050A0")), kp(1, hx("#6060C0")) }),
        side = ColorSequence.new(hx("#101026"), hx("#333366")),
    } }
    for key, g in pairs(gradObj) do if g then GRAD.Default[key] = g.Color end end
    local function ck(c) return math.floor(c.R * 255 + 0.5) * 65536 + math.floor(c.G * 255 + 0.5) * 256 + math.floor(c.B * 255 + 0.5) end
    local curTheme = "Default"
    local function applyTheme(name)
        local to, from = PAL[name], PAL[curTheme]
        if not to or name == curTheme then return end
        local map = {}
        for k, newCol in pairs(to) do
            if from[k] then map[ck(from[k])] = newCol end
        end
        local function walk(root)
            for _, d in ipairs(root:GetDescendants()) do
                pcall(function()
                    if d:IsA("GuiObject") then
                        local n = map[ck(d.BackgroundColor3)]; if n then d.BackgroundColor3 = n end
                    end
                    if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
                        local n = map[ck(d.TextColor3)]; if n then d.TextColor3 = n end
                    end
                    if d:IsA("ImageLabel") or d:IsA("ImageButton") then
                        local n = map[ck(d.ImageColor3)]; if n then d.ImageColor3 = n end
                    end
                    if d:IsA("ScrollingFrame") then
                        local n = map[ck(d.ScrollBarImageColor3)]; if n then d.ScrollBarImageColor3 = n end
                    end
                    if d:IsA("UIStroke") then
                        local n = map[ck(d.Color)]; if n then d.Color = n end
                    end
                    if d:IsA("UIGradient") then
                        local pts, changed = {}, false
                        for _, p in ipairs(d.Color.Keypoints) do
                            local n = map[ck(p.Value)]
                            if n then changed = true end
                            pts[#pts + 1] = ColorSequenceKeypoint.new(p.Time, n or p.Value)
                        end
                        if changed then d.Color = ColorSequence.new(pts) end
                    end
                end)
            end
        end
        walk(Gui)
        for _, g in ipairs(Viski.guis) do if g ~= Gui then walk(g) end end
        for k, v in pairs(to) do C[k] = v end
        for key, seq in pairs(GRAD[name] or {}) do
            local g = gradObj[key]
            if g and g.Parent then g.Color = seq end
        end
        local tmap = {}
        for _, pal in pairs(PAL) do
            for k, col in pairs(pal) do if to[k] then tmap[ck(col)] = to[k] end end
        end
        Viski.ThemeMap = tmap
        curTheme = name
    end
    if not PAL[S.theme] then S.theme = "Default" end
    local pendingTheme = S.theme
    SetTab:Selector("Select Theme", THEME_NAMES, S.theme, function(v) pendingTheme = v end)
    SetTab:Button("Apply Theme", function()
        if not PAL[pendingTheme] then Notify("No theme selected", 2, C.redHi) return end
        applyTheme(pendingTheme)
        S.theme = pendingTheme; Save()
        Notify("Theme applied: " .. pendingTheme, 2, C.green)
    end, C.greenDk)
    if S.theme ~= "Default" then applyTheme(S.theme) end

    -- background image behind the pages (asset ids are the ones listed in raw.txt)
    local BG_PRESETS = {
        ["No Background"] = "rbxassetid://0", Main = "rbxassetid://82503368188240", Extra = "rbxassetid://75141440720375",
        ["Extra 1"] = "rbxassetid://131127340766745", Furina = "rbxassetid://133222171266319", ["Extra 2"] = "rbxassetid://103408204293875",
    }
    local BG_ORDER = { "No Background", "Main", "Extra", "Extra 1", "Extra 2", "Furina" }
    local bgImg = New("ImageLabel", { Name = "ViskiBackground", Parent = Main, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Image = "", ScaleType = Enum.ScaleType.Crop, ImageTransparency = 0.6, ZIndex = 0, Visible = false })
    Corner(bgImg, 14)
    local function setBackground(src)
        if src == "" or src == "rbxassetid://0" then bgImg.Image = ""; bgImg.Visible = false return end
        bgImg.Image = src; bgImg.Visible = true
    end
    local function loadBackground(src)
        if string.match(src, "^https?://") then
            task.spawn(function()
                local ok, res = pcall(function()
                    local data = game:HttpGet(src)
                    if type(data) ~= "string" or #data == 0 then error("empty response") end
                    if type(writefile) ~= "function" or type(getcustomasset) ~= "function" then error("executor has no writefile/getcustomasset") end
                    if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(SAVE_DIR) then makefolder(SAVE_DIR) end
                    local path = SAVE_DIR .. "/background.png"
                    writefile(path, data)
                    return getcustomasset(path)
                end)
                if ok and res and Viski.alive then setBackground(res)
                else Notify("Could not load that image: " .. tostring(res), 3, C.redHi) end
            end)
        else
            setBackground(src)
        end
    end
    local function normalizeImage(text)
        if type(text) ~= "string" then return nil end
        local m = string.match(text, "^%s*(.-)%s*$")
        if m == "" then return "" end
        if string.match(m, "^%d+$") then return "rbxassetid://" .. m end
        if string.match(m, "^rbxassetid://") or string.match(m, "^https?://") then return m end
        return nil
    end
    if not BG_PRESETS[S.bgPreset] then S.bgPreset = "No Background" end
    local bgInput
    local bgGridItems = {}
    for _, bname in ipairs(BG_ORDER) do
        local asset = BG_PRESETS[bname]
        bgGridItems[#bgGridItems + 1] = { name = bname, src = asset, thumb = (asset == "rbxassetid://0") and "" or asset }
    end
    SetTab:ImageGrid(bgGridItems, S.bgCustom == "" and S.bgPreset or nil, function(it)
        S.bgPreset, S.bgCustom = it.name, ""; Save()
        if bgInput then bgInput:Set("") end
        loadBackground(BG_PRESETS[it.name])
    end)
    bgInput = SetTab:Input("Background ID / URL", "rbxassetid://… or https://…", S.bgCustom, function(text)
        local src = normalizeImage(text)
        if src == nil then Notify("Use rbxassetid://<id> or an https:// URL", 3, C.redHi) return end
        if src == "" then return end
        S.bgCustom = src; Save()
        loadBackground(src)
    end)
    if S.bgCustom ~= "" then loadBackground(S.bgCustom) else loadBackground(BG_PRESETS[S.bgPreset]) end
    onUnload(function() pcall(function() bgImg:Destroy() end) end)

    SetTab:Section("Skin Catalog")
    SetTab:Input("Extra Catalog URL", "https://…/items.json", S.skinExtraUrl, function(text)
        local m = string.match(text or "", "^%s*(.-)%s*$")
        if m ~= "" and not string.match(m, "^https?://") then Notify("The URL must start with https://", 3, C.redHi) return end
        S.skinExtraUrl = m; Save()
    end)
    SetTab:Button("@refresh-cw Sync Skins From Game", function()
        if genv.__ViskiSkinSync then genv.__ViskiSkinSync(false) else Notify("Skin module is not loaded", 2, C.redHi) end
    end, C.greenDk)
    SetTab:Label("The skin list is the tables inside this script plus the game's own item data, so a sync picks up new updates. Names from GitHub lists are only kept when the game has a 3D model for them.")
    SetTab:Section("Menu")
    SetTab:Button("Center Menu", function()
        tw(Main, { Position = UDim2.fromScale(0.5, 0.5) }, 0.4, BACK)
    end, C.greenDk)
    SetTab:Button("Unload Viski Loader", function()
        Notify("Viski Loader unloaded. Happy holidays!", 2)
        task.wait(0.4)
        Viski.Unload()
    end, C.redHi)
end


----------------------------------------------------------------
-- SKINS CATALOG (ported from RAW; visual-only local overrides)
----------------------------------------------------------------
local SkinsTab = NewTab("Inventory Changer", "palette")
local SkinAdapter = {
    holder = SkinsTab.Holder,
    scroll = SkinsTab.Scroll,
    players = Players,
    localPlayer = LP,
    runService = RunService,
    replicatedStorage = ReplicatedStorage,
    workspace = Workspace,
    C = {
        accent = C.green, off = C.off, border = C.line,
        surface = C.card, panel = C.cardHover,
        text = C.text, dim = C.dim,
    },
    New = New,
    corner = function(o, r) Corner(o, r or 10) end,
    stroke = function(o, col, transparency) Stroke(o, col, 1, transparency or 0) end,
    text = function(parent, value, size, position, wrapped)
        local height = wrapped and 30 or 22
        return Txt(parent, { Text = value, Position = position or UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, -8, 0, height), TextSize = size or 13,
            TextWrapped = wrapped == true, TextColor3 = C.text, ZIndex = 6 }, size or 13)
    end,
    notify = function(message, duration) Notify(message, duration or 2, C.green) end,
    persistence = { data = S, Save = Save },
    bind = bind,
    cleanup = onUnload,
}
genv.__ViskiSkinContext = SkinAdapter
SkinsTab.OnOpen = function() if genv.__ViskiSkinSync then genv.__ViskiSkinSync(true) end end
local __VISKI_SKINS_SOURCE = [====[
local sharedEnv = (type(getgenv) == "function" and getgenv()) or _G
local CTX = sharedEnv.__ViskiSkinContext
if type(CTX) ~= "table" or not CTX.holder then return end

local Players = CTX.players
-- This skin module is compiled with loadstring, so it cannot see the loader's local UIS.
-- Acquire UserInputService inside this chunk before connecting touch events.
local UIS = game:GetService("UserInputService")
local LocalPlayer = CTX.localPlayer
local RunService = CTX.runService
local ReplicatedStorage = CTX.replicatedStorage
local Workspace = CTX.workspace
local New = CTX.New
local C = CTX.C
local corner = CTX.corner
local stroke = CTX.stroke
local text = CTX.text
local notify = CTX.notify
local persistence = CTX.persistence
local cleanup = CTX.cleanup or function() end
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local AssetService = game:GetService("AssetService")
local FONT_HEAD = Enum.Font.GothamBlack
local FONT_BOLD = Enum.Font.GothamBold

local RARITIES = { "Common", "Uncommon", "Rare", "Legendary", "Godly", "Ancient", "Unique", "Chroma", "Vintage" }
local RARITY_COLOR = {
    Common = Color3.fromRGB(175, 178, 186),
    Uncommon = Color3.fromRGB(72, 210, 118),
    Rare = Color3.fromRGB(64, 140, 255),
    Legendary = Color3.fromRGB(176, 86, 255),
    Godly = Color3.fromRGB(255, 72, 96),
    Ancient = Color3.fromRGB(255, 186, 64),
    Unique = Color3.fromRGB(255, 92, 176),
    Chroma = Color3.fromRGB(72, 255, 230),
    Vintage = Color3.fromRGB(196, 148, 92),
}

local state = {
    enabled = false,
    keep = true,
    kind = "Knife",
    query = "",
    rarity = nil,
    inventoryOnly = false,
    selectedKnife = nil,
    selectedGun = nil,
    catalog = { Knife = {}, Gun = {} },
    cards = {},
    templates = {},
    hints = {},
    meshLib = {},
    applying = false,
    invCards = {}, -- { {name=, kind=} } skins that also get a card in the game inventory
}

pcall(function()
    local saved = persistence and persistence.data and persistence.data.skins
    if type(saved) == "table" then
        state.enabled = saved.enabled == true
        state.keep = saved.keep ~= false
        state.kind = saved.kind == "Gun" and "Gun" or "Knife"
        state.selectedKnife = saved.knife
        state.selectedGun = saved.gun
        if type(saved.cards) == "table" then
            for _, c in ipairs(saved.cards) do
                if type(c) == "table" and type(c.name) == "string" and (c.kind == "Knife" or c.kind == "Gun") then
                    state.invCards[#state.invCards + 1] = { name = c.name, kind = c.kind }
                end
            end
        end
        if type(saved.meshes) == "table" and saved.meshV == 2 then state.meshLib = saved.meshes end
    end
end)

local function save()
    if not (persistence and persistence.data) then return end
    persistence.data.skins = {
        enabled = state.enabled,
        keep = state.keep,
        kind = state.kind,
        knife = state.selectedKnife,
        gun = state.selectedGun,
        meshes = state.meshLib,
        meshV = 2,
        cards = state.invCards,
    }
    if persistence.Save then pcall(persistence.Save) end
end

local JUNK_NAME = {
    knifedisplay = true, gundisplay = true, display = true, handle = true, blade = true,
    template = true, preview = true, camera = true, humanoid = true, part = true,
    mesh = true, model = true, weapon = true, default = true, classic = true,
}
local MARKERS = { "Amerilaser", "Luger", "Seer", "Tides", "Pixel", "BattleAxe", "ChromaLuger", "Harvester", "Batwing" }

local function normalizeRarity(value)
    local textValue = tostring(value or "Common")
    local lower = string.lower(textValue)
    for _, name in ipairs(RARITIES) do
        if string.lower(name) == lower then return name end
    end
    if string.find(lower, "chroma", 1, true) then return "Chroma" end
    if string.find(lower, "godly", 1, true) then return "Godly" end
    if string.find(lower, "ancient", 1, true) then return "Ancient" end
    if string.find(lower, "unique", 1, true) then return "Unique" end
    if string.find(lower, "legend", 1, true) then return "Legendary" end
    if string.find(lower, "vintage", 1, true) or string.find(lower, "classic", 1, true) then return "Vintage" end
    if string.find(lower, "uncommon", 1, true) then return "Uncommon" end
    if string.find(lower, "rare", 1, true) then return "Rare" end
    return "Common"
end

-- list order, rarest first. This ordering is my choice, not read from the game; edit the numbers to reorder.
state.rank = { Chroma = 1, Vintage = 2, Unique = 3, Ancient = 4, Godly = 5, Legendary = 6, Rare = 7, Uncommon = 8, Common = 9 }
function state.rankOf(r) return state.rank[normalizeRarity(r)] or 99 end
function state.cmp(a, b)
    local ra, rb = state.rankOf(a.rarity), state.rankOf(b.rarity)
    if ra ~= rb then return ra < rb end
    return string.lower(a.name) < string.lower(b.name)
end

local function toImage(value)
    if type(value) == "number" and value > 100 then return "rbxassetid://" .. tostring(value) end
    if type(value) ~= "string" or value == "" then return "" end
    if string.find(value, "rbxthumb://", 1, true) or string.find(value, "rbxassetid://", 1, true) then return value end
    local id = string.match(value, "(%d%d%d%d%d+)")
    if id then return "rbxassetid://" .. id end
    return ""
end
local function raw(t, key)
    if type(t) ~= "table" then return nil end
    local ok, value = pcall(rawget, t, key)
    return ok and value or nil
end

local function itemImage(data)
    if type(data) ~= "table" then return "" end
    for _, key in ipairs({ "Image", "ImageId", "ImageID", "Icon", "Thumbnail", "TextureId", "AssetId", "ItemImage", "Picture", "image", "IconImage", "InventoryImage", "ShopImage" }) do
        local value = raw(data, key)
        local img = toImage(value)
        if img == "" and type(value) == "table" then
            img = toImage(raw(value, "Image") or raw(value, "Id") or raw(value, "id") or raw(value, "Icon"))
        end
        if img ~= "" then return img end
    end
    local nested = raw(data, "Images") or raw(data, "Icons")
    if type(nested) == "table" then
        local img = toImage(raw(nested, "Shop") or raw(nested, "Inventory") or raw(nested, "Image") or raw(nested, "Icon"))
        if img ~= "" then return img end
    end
    return ""
end

local function itemKind(data, key)
    local typ = ""
    if type(data) == "table" then
        typ = string.lower(tostring(raw(data, "ItemType") or raw(data, "itemType") or raw(data, "Type") or raw(data, "WeaponType") or raw(data, "Class") or ""))
    end
    if typ == "pet" or typ == "box" or typ == "crate" or typ == "effect" or typ == "emote" or typ == "perk" or typ == "misc" or typ == "toy" then
        return nil
    end
    if string.find(typ, "gun", 1, true) or typ == "ranged" then return "Gun" end
    if string.find(typ, "knife", 1, true) or typ == "melee" then return "Knife" end
    local n = string.lower(tostring((type(data) == "table" and (raw(data, "ItemName") or raw(data, "Name"))) or key or ""))
    if n == "" then return nil end
    if string.find(n, "knife", 1, true) or string.find(n, "blade", 1, true) or string.find(n, "axe", 1, true) or string.find(n, "sword", 1, true) or string.find(n, "scythe", 1, true) then
        return "Knife"
    end
    if string.find(n, "gun", 1, true) or string.find(n, "luger", 1, true) or string.find(n, "revolver", 1, true) or string.find(n, "shot", 1, true) or string.find(n, "cannon", 1, true) or string.find(n, "pistol", 1, true) or string.find(n, "blaster", 1, true) then
        if n == "amerilaser" or n == "laser" then return "Knife" end
        return "Gun"
    end
    return nil
end

local function playerData()
    local pd
    pcall(function()
        if type(getrenv) == "function" then
            local g = getrenv()._G
            pd = g and g.PlayerData
        end
    end)
    return type(pd) == "table" and pd or nil
end

local function addItem(name, kind, rarity, image, displayName)
    if type(name) ~= "string" or name == "" or name == "N/A" then return end
    if JUNK_NAME[string.lower(name)] then return end
    if #name < 2 or #name > 64 then return end
    local list = state.catalog[kind]
    if not list then return end
    local want = string.lower((name:gsub("[%s%p]", "")))
    for _, item in ipairs(list) do
        if item.name == name or (item.displayName and string.lower((tostring(item.displayName):gsub("[%s%p]", ""))) == want) then
            -- Keep the exact per-skin thumbnail; never replace it with a sibling variant.
            if image and image ~= "" then item.image = image end
            if displayName and displayName ~= "" then item.displayName = displayName end
            if item.rarity == "Common" and rarity and rarity ~= "Common" then item.rarity = rarity end
            return
        end
    end
    if string.sub(string.lower(name), 1, 6) == "chroma" then rarity = "Chroma" end
    list[#list + 1] = { name = name, displayName = displayName or name, kind = kind, rarity = rarity or "Common", image = image or "", meshId = "", textureId = "" }
end

local function harvestEntry(data, key)
    if type(data) ~= "table" then return end
    local name = raw(data, "ItemName") or raw(data, "itemName") or raw(data, "Name") or raw(data, "DisplayName") or (type(key) == "string" and key or nil)
    local kind = itemKind(data, name)
    local img = itemImage(data)
    if not kind then
        for _, list in pairs(state.catalog) do
            for _, item in ipairs(list) do
                if item.name == name then
                    if img ~= "" and (item.image == "" or item.image == nil) then item.image = img end
                    return
                end
            end
        end
        return
    end
    local rarity = normalizeRarity(raw(data, "Rarity") or raw(data, "rarity") or raw(data, "Tier"))
    if string.sub(string.lower(name), 1, 6) == "chroma" then rarity = "Chroma" end
    addItem(name, kind, rarity, img)
    local meshId = toImage(raw(data, "MeshId") or raw(data, "MeshID") or raw(data, "meshId"))
    local texId = toImage(raw(data, "TextureId") or raw(data, "TextureID") or raw(data, "textureId") or raw(data, "Texture"))
    if meshId ~= "" or texId ~= "" then
        local list = state.catalog[kind]
        if list then
            for _, item in ipairs(list) do
                if item.name == name then
                    if meshId ~= "" then item.meshId = meshId end
                    if texId ~= "" then item.textureId = texId end
                    break
                end
            end
        end
    end
end

local function isItemDictionary(t)
    if type(t) ~= "table" then return false end
    local hits = 0
    for _, key in ipairs(MARKERS) do
        if raw(t, key) ~= nil then hits += 1 end
    end
    return hits >= 2
end

local function harvestTable(t)
    if type(t) ~= "table" then return end
    pcall(function()
        if isItemDictionary(t) then
            for key, value in pairs(t) do harvestEntry(value, key) end
            return
        end
        harvestEntry(t, nil)
        for _, key in ipairs({ "Item", "Items", "Weapons", "Skins", "Database" }) do
            local bucket = raw(t, key)
            if type(bucket) == "table" then
                for name, value in pairs(bucket) do harvestEntry(value, name) end
            end
        end
    end)
end

local function compactName(value)
    return string.lower((tostring(value or ""):gsub("[%s%p]", "")))
end

local function indexTemplates()
    local function consider(inst)
        if not inst or inst.Name == "" then return end
        local n = inst.Name
        if n == "KnifeDisplay" or n == "GunDisplay" or n == "Handle" or n == "Knife" or n == "Gun" then return end
        if JUNK_NAME[string.lower(n)] then return end
        local useful = inst:IsA("Tool") or inst:IsA("Model") or inst:IsA("MeshPart") or inst:FindFirstChildOfClass("SpecialMesh") or inst:FindFirstChild("Handle")
        if useful and state.templates[n] == nil then state.templates[n] = inst end
    end
    for _, root in ipairs({ ReplicatedStorage, game:GetService("Lighting"), Workspace, game:GetService("StarterPack"), game:GetService("ReplicatedFirst") }) do
        pcall(function()
            for _, inst in ipairs(root:GetDescendants()) do consider(inst) end
        end)
    end
    pcall(function()
        if type(getnilinstances) ~= "function" then return end
        for _, inst in ipairs(getnilinstances()) do consider(inst) end
    end)
end

local function getTemplate(name)
    if type(name) ~= "string" or name == "" then return nil end
    local direct = state.templates[name]
    if direct then return direct end
    local want = compactName(name)
    for n, inst in pairs(state.templates) do
        if inst and compactName(n) == want then return inst end
    end
end

local function pullEnvTables()
    pcall(function()
        if type(getrenv) == "function" then
            local env = getrenv()
            harvestTable(env)
            if type(env) == "table" then harvestTable(env._G) harvestTable(env.shared) end
        end
    end)
    pcall(function() harvestTable(sharedEnv and sharedEnv._G) end)
    pcall(function()
        if type(getsenv) ~= "function" or type(getscripts) ~= "function" then return end
        for _, script in ipairs(getscripts()) do
            local ok, env = pcall(getsenv, script)
            if ok then harvestTable(env) end
        end
    end)
    pcall(function()
        for _, inst in ipairs(ReplicatedStorage:GetDescendants()) do
            if inst:IsA("ModuleScript") then
                local name = string.lower(inst.Name)
                if name == "database" or name == "itemdata" or name == "items" or name == "weapondata" or name == "skindata" then
                    local ok, mod = pcall(require, inst)
                    if ok then harvestTable(mod) end
                end
            end
        end
    end)
    pcall(function()
        local dbFolder = ReplicatedStorage:FindFirstChild("Database")
        if dbFolder then
            for _, inst in ipairs(dbFolder:GetDescendants()) do
                if inst:IsA("ModuleScript") then
                    local ok, mod = pcall(require, inst)
                    if ok then harvestTable(mod) end
                end
            end
        end
    end)
    pcall(function()
        local function invokeHarvest(obj, remote)
            if not obj then return end
            for _, key in ipairs({ false, "Item", "Items", "Weapons", "Database" }) do
                pcall(function()
                    local data
                    if remote then
                        data = key == false and obj:InvokeServer() or obj:InvokeServer(key)
                    else
                        data = key == false and obj:Invoke() or obj:Invoke(key)
                    end
                    harvestTable(data)
                    if type(data) == "table" then harvestTable(raw(data, "Item") or raw(data, "Items")) end
                end)
            end
        end
        invokeHarvest(ReplicatedStorage:FindFirstChild("GetSyncData"), true)
        invokeHarvest(ReplicatedStorage:FindFirstChild("GetSyncDataServer"), false)
        invokeHarvest(ReplicatedStorage:FindFirstChild("GetDataServer"), false)
    end)
end

local function pullGarbage()
    if type(getgc) ~= "function" then return end
    local ok, dumped = pcall(getgc, true)
    if not ok or type(dumped) ~= "table" then return end
    local scanned = 0
    for _, object in pairs(dumped) do
        scanned += 1
        if scanned > 90000 then break end
        if type(object) == "table" then
            pcall(function()
                if isItemDictionary(object) then
                    harvestTable(object)
                elseif type(raw(object, "ItemType")) == "string" or type(raw(object, "itemType")) == "string" then
                    harvestEntry(object, raw(object, "ItemName") or raw(object, "Name"))
                end
            end)
        end
        if scanned % 4000 == 0 then task.wait() end
    end
end

local function pullHttpFallback()
    -- name lists from GitHub. Names are only hints: entries without a 3D model in the running game are removed again after the sync.
    local urls = { "https://raw.githubusercontent.com/timez170/mm2-values/main/values.json" }
    local extra = persistence and persistence.data and persistence.data.skinExtraUrl
    if type(extra) == "string" and string.match(extra, "^https?://") then urls[#urls + 1] = extra end
    local HttpService = game:GetService("HttpService")
    for _, url in ipairs(urls) do
        local body
        pcall(function() body = game:HttpGet(url) end)
        if type(body) == "string" and body ~= "" then
            local ok, data = pcall(HttpService.JSONDecode, HttpService, body)
            local items = ok and type(data) == "table" and (data.items or data)
            if type(items) == "table" then
                for _, row in ipairs(items) do
                    if type(row) == "table" and type(row.name) == "string" then
                        local hint = string.lower(tostring(row.type or row.kind or ""))
                        local kind = (string.find(hint, "gun", 1, true) and "Gun") or (string.find(hint, "knife", 1, true) and "Knife")
                            or itemKind({ ItemName = row.name, Rarity = row.category }, row.name) or "Knife"
                        local rarity = normalizeRarity(row.category)
                        if string.sub(string.lower(row.name), 1, 6) == "chroma" then rarity = "Chroma" end
                        local before = #state.catalog[kind]
                        addItem(row.name, kind, rarity, "")
                        if #state.catalog[kind] > before then state.hints[row.name] = kind end
                    end
                end
            end
        end
    end
end

local function pullGuiIcons()
    local gui = LocalPlayer:FindFirstChild("PlayerGui")
    if not gui then return end
    local names = {}
    for _, kind in ipairs({ "Knife", "Gun" }) do
        for _, item in ipairs(state.catalog[kind]) do
            names[string.lower(item.name)] = item
            names[compactName(item.name)] = item
        end
    end
    pcall(function()
        for _, inst in ipairs(gui:GetDescendants()) do
            if (inst:IsA("ImageLabel") or inst:IsA("ImageButton")) and inst.Image ~= "" then
                local converted = toImage(inst.Image)
                if converted ~= "" then
                    local node = inst
                    for _ = 1, 6 do
                        if not node then break end
                        for _, ch in ipairs(node:GetChildren()) do
                            if ch:IsA("TextLabel") or ch:IsA("TextButton") then
                                local item = names[string.lower(ch.Text or "")] or names[compactName(ch.Text)]
                                if item and (item.image == "" or item.image == nil) then item.image = converted end
                            end
                        end
                        node = node.Parent
                    end
                end
            end
        end
    end)
end

local function rebuildCatalog()
    state.catalog.Knife, state.catalog.Gun = {}, {}
    state.templates = {}
    pcall(function()
        for k, v in pairs(MESH_DB) do
            if type(v) == "table" then
                addItem(k, v.kind or "Knife", v.rarity or "Godly", skinIcon(k))
            end
        end
        for k, v in pairs(CATALOG_DB) do
            if type(v) == "table" then
                addItem(v.ItemName or k, v.ItemType or "Knife", v.Rarity or "Godly", v.Image or "")
            end
        end
    end)
    pcall(pullHttpFallback)
    pcall(pullEnvTables)
    pcall(pullGarbage)
    pcall(pullGuiIcons)
    pcall(indexTemplates)
    local function sortList(list)
        table.sort(list, state.cmp)
    end
    sortList(state.catalog.Knife)
    sortList(state.catalog.Gun)
end

local SKIN_TAG = "NoirSkin"

local BODY_PART = {
    Head = true, Torso = true, UpperTorso = true, LowerTorso = true, HumanoidRootPart = true,
    ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true,
    LeftUpperArm = true, LeftLowerArm = true, LeftHand = true, RightUpperArm = true, RightLowerArm = true, RightHand = true,
    LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true, RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
}
local function looksLikeBody(obj)
    if obj:IsA("BasePart") and BODY_PART[obj.Name] then return true end
    if obj:FindFirstChildOfClass("Humanoid") then return true end
    for _, d in ipairs(obj:GetDescendants()) do
        if d:IsA("Humanoid") or (d:IsA("BasePart") and BODY_PART[d.Name]) then return true end
    end
    return false
end

local function getDisplayObj(char, slot)
    if not char then return nil end
    local ref = char:FindFirstChild("DisplayRef" .. slot)
    if ref and ref:IsA("ObjectValue") and ref.Value and ref.Value.Parent then
        return ref.Value
    end
    return char:FindFirstChild(slot .. "Display")
end

local function getAnchor(container)
    if not container then return nil end
    if container:IsA("Tool") then
        local h = container:FindFirstChild("Handle")
        if h and h:IsA("BasePart") then return h end
    end
    if container:IsA("BasePart") then return (not BODY_PART[container.Name]) and container or nil end
    local h = container:FindFirstChild("Handle", true)
    if h and h:IsA("BasePart") then return h end
    local pp = container:IsA("Model") and container.PrimaryPart
    if pp and not BODY_PART[pp.Name] then return pp end
    -- never fall back to an avatar body part: that is how a skin-coloured box ends up on the weapon
    for _, d in ipairs(container:GetDescendants()) do
        if d:IsA("BasePart") and not BODY_PART[d.Name] then return d end
    end
    return nil
end

local function restoreSkin(container)
    if not container then return end
    local folder = container:FindFirstChild(SKIN_TAG)
    if folder then folder:Destroy() end
    local list = container:GetDescendants()
    list[#list + 1] = container
    for _, d in ipairs(list) do
        local orig = d:GetAttribute("NoirOrigT")
        if orig ~= nil then
            pcall(function() d.Transparency = orig end)
            d:SetAttribute("NoirOrigT", nil)
        end
    end
    container:SetAttribute("NoirSkin", nil)
end

local function applySkinCore(container, srcObj)
    local anchor = getAnchor(container)
    if not (anchor and srcObj) then return false end
    if looksLikeBody(srcObj) then
        warn("[Viski skin] refused template '" .. tostring(srcObj.Name) .. "': it is a character/body part, not a weapon model")
        return false
    end
    local ok, clone = pcall(function() return srcObj:Clone() end)
    if not ok or not clone then return false end
    for _, d in ipairs(clone:GetDescendants()) do
        if d:IsA("LuaSourceContainer") or d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("Humanoid") then
            d:Destroy()
        end
    end
    local parts = {}
    if clone:IsA("BasePart") then parts[#parts + 1] = clone end
    for _, d in ipairs(clone:GetDescendants()) do
        if d:IsA("BasePart") then parts[#parts + 1] = d end
    end
    if #parts == 0 then
        clone:Destroy()
        return false
    end
    local ref = clone:IsA("Tool") and clone:FindFirstChild("Handle") or nil
    if (not ref or not ref:IsA("BasePart")) and clone:IsA("Model") then ref = clone.PrimaryPart end
    if not ref or not ref:IsA("BasePart") then ref = parts[1] end
    local list = container:GetDescendants()
    list[#list + 1] = container
    for _, d in ipairs(list) do
        if d:IsA("BasePart") or d:IsA("Decal") or d:IsA("Texture") then
            if d:GetAttribute("NoirOrigT") == nil then d:SetAttribute("NoirOrigT", d.Transparency) end
            pcall(function() d.Transparency = 1 end)
        end
    end
    local folder = Instance.new("Folder")
    folder.Name = SKIN_TAG
    local refInv = ref.CFrame:Inverse()
    local anchorCF = anchor.CFrame
    for _, part in ipairs(parts) do
        local rel = refInv * part.CFrame
        part.Anchored = false
        part.CanCollide = false
        part.CanTouch = false
        part.Massless = true
        pcall(function() part.CanQuery = false end)
        part.CFrame = anchorCF * rel
        local w = Instance.new("Weld")
        w.Part0 = anchor
        w.Part1 = part
        w.C0 = rel
        w.Parent = part
        part.Parent = folder
    end
    folder.Parent = container
    if not clone:IsA("BasePart") then clone:Destroy() end
    return true
end

local function equippedName(kind)
    local pd = playerData()
    if type(pd) ~= "table" then return nil end
    local weapons = raw(pd, "Weapons") or raw(pd, "weapons")
    local equipped = type(weapons) == "table" and (raw(weapons, "Equipped") or raw(weapons, "equipped"))
    if type(equipped) == "table" then
        if kind == "Gun" then return equipped.Gun or equipped.gun end
        return equipped.Knife or equipped.knife
    end
    if kind == "Gun" then return pd.Gun or pd.EquippedGun end
    return pd.Knife or pd.EquippedKnife
end

local function stashTemplate(name, inst)
    if type(name) ~= "string" or name == "" or not inst then return end
    if name == "Knife" or name == "Gun" or name == "KnifeDisplay" or name == "GunDisplay" or JUNK_NAME[string.lower(name)] then return end
    if state.templates[name] then return end
    local ok, cl = pcall(function() return inst:Clone() end)
    if ok and cl then state.templates[name] = cl end
end

local function capturePlayers()
    for _, plr in ipairs(Players:GetPlayers()) do
        local char = plr.Character
        if char then
            for _, slot in ipairs({ "Knife", "Gun" }) do
                local fromData = plr == LocalPlayer and equippedName(slot) or nil
                local tool = char:FindFirstChild(slot)
                if tool then
                    local guess = tool:GetAttribute("ItemName") or tool:GetAttribute("SkinName") or fromData
                    if guess and guess ~= slot then stashTemplate(guess, tool) end
                end
                local display = getDisplayObj(char, slot)
                if display then
                    local guess = display:GetAttribute("ItemName") or display:GetAttribute("SkinName") or fromData
                    if guess then stashTemplate(guess, display) end
                end
            end
        end
    end
end

local function tryGetObjects(value)
    local id = tostring(value or ""):match("(%d%d%d%d%d+)")
    if not id then return nil end
    local ok, objs = pcall(function()
        return game:GetObjects("rbxassetid://" .. id)
    end)
    if not (ok and type(objs) == "table") then return nil end
    for _, obj in ipairs(objs) do
        if obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("Accessory") or obj:IsA("BasePart") then return obj end
        local inner = obj:FindFirstChildWhichIsA("Tool", true) or obj:FindFirstChildWhichIsA("Model", true) or obj:FindFirstChildWhichIsA("BasePart", true)
        if inner then return inner end
    end
end

local function stealViewport()
    local gui = LocalPlayer:FindFirstChild("PlayerGui")
    if not gui then return nil end
    local best
    pcall(function()
        for _, v in ipairs(gui:GetDescendants()) do
            if v:IsA("ViewportFrame") then
                for _, d in ipairs(v:GetDescendants()) do
                    if d:IsA("Model") or d:IsA("MeshPart") or (d:IsA("BasePart") and d:FindFirstChildOfClass("SpecialMesh")) then
                        if d.Name ~= "WorldModel" and d.Name ~= "Camera" then best = d end
                    end
                end
            end
        end
    end)
    return best
end

local function clickNamed(name)
    local gui = LocalPlayer:FindFirstChild("PlayerGui")
    if not gui then return end
    local want = string.lower(name)
    pcall(function()
        for _, v in ipairs(gui:GetDescendants()) do
            if (v:IsA("TextLabel") or v:IsA("TextButton")) and string.lower(v.Text or "") == want then
                local btn = v
                for _ = 1, 6 do
                    if not btn then break end
                    if btn:IsA("GuiButton") then
                        pcall(function() firesignal(btn.MouseButton1Click) end)
                        pcall(function() firesignal(btn.Activated) end)
                        return
                    end
                    btn = btn.Parent
                end
            end
        end
    end)
end

local MESH_DB = {
    ["AmericaGun"] = { mesh = "rbxassetid://25298496", tex = "rbxassetid://164669251", sx = 1.5, sy = 1.5, sz = 1.5, kind = "Gun", name = "America", rarity = "Classic", itemid = 196751752, mk = "SpecialMesh", grip = {0,-0.65,-0.3,1,0,0,0,0,-1,0,1,0}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["AmericaSword"] = { mesh = "rbxassetid://262027449", tex = "rbxassetid://445805934", sx = 0.6, sy = 0.6, sz = 0.6, kind = "Knife", name = "Old Glory", rarity = "Godly", itemid = 473570051, mk = "SpecialMesh", grip = {0.054822,0.179559,1.24594,1,0,0,0,0,1,0,-1,0}, att = "CustomAttachment", acf = {0.0177259,0.0807257,-0.124788,0.999176,0.00772075,0.0398573,-0.0403774,0.0867157,0.995415,0.00422909,-0.996203,0.0869559}, snd = "rbxassetid://12222225", spd = 1.25 },
    ["Amerilaser"] = { mesh = "rbxassetid://116657254", tex = "rbxassetid://445884341", sx = 0.7, sy = 0.7, sz = 0.7, kind = "Gun", name = "Amerilaser", rarity = "Godly", itemid = 446050753, mk = "SpecialMesh", grip = {0.054822,-0.366262,0.815063,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.1,-0.270276,0.243827,1,0,0,0,0.207886,0.978153,0,-0.978153,0.207886}, snd = "rbxassetid://106018135", spd = 0.5 },
    ["AuroraGun"] = { mesh = "rbxassetid://16070198638", tex = "rbxassetid://107873598804292", sx = 0.0469345, sy = 0.0469345, sz = 0.0469345, kind = "Gun", name = "Borealis", rarity = "Godly", itemid = 108635848059846, mk = "MeshPart", grip = {0,-0.217888,0.660378,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["AuroraKnife"] = { mesh = "rbxassetid://16025287191", tex = "rbxassetid://97521579968070", sx = 0.0753198, sy = 0.0753198, sz = 0.0753198, kind = "Knife", name = "Australis", rarity = "Godly", itemid = 101343256002049, mk = "MeshPart", grip = {0,-1.19981,-0.104736,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["BattleAxe"] = { mesh = "rbxassetid://1084767698", tex = "rbxassetid://1084767901", sx = 0.55, sy = 0.55, sz = 0.555, kind = "Knife", name = "BattleAxe", rarity = "Godly", itemid = 1133237368, mk = "SpecialMesh", grip = {0.0177402,-0.713677,0.0700035,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["BattleAxe2"] = { mesh = "rbxassetid://2397016406", tex = "rbxassetid://2513526862", sx = 0.735696, sy = 0.735696, sz = 0.735696, kind = "Knife", name = "BattleAxe II", rarity = "Godly", itemid = 2513535503, mk = "MeshPart", grip = {0,-1.0273,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Bauble"] = { mesh = "rbxassetid://107813118898769", tex = "rbxassetid://137012201908941", sx = 0.0472855, sy = 0.0472855, sz = 0.0472855, kind = "Gun", name = "Bauble", rarity = "Godly", itemid = 84481559639371, mk = "MeshPart", grip = {0,-0.355123,0.703253,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["BaubleChroma"] = { mesh = "rbxassetid://107813118898769", tex = "rbxassetid://137012201908941", sx = 0.0470986, sy = 0.0470986, sz = 0.0470986, kind = "Gun", name = "Bauble", rarity = "Godly", itemid = 84481559639371, mk = "SpecialMesh", grip = {0,-0.345,0.660999,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.238636,0.107277,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["BaubleKnife"] = { mesh = "rbxassetid://116508096109443", tex = "rbxassetid://135843404105980", sx = 0.0731184, sy = 0.0731184, sz = 0.0731184, kind = "Knife", name = "Ornament", rarity = "Godly", itemid = 111092946728824, mk = "MeshPart", grip = {0,-1.3,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["BaubleKnifeChroma"] = { mesh = "rbxassetid://116508096109443", tex = "rbxassetid://135843404105980", sx = 0.073257, sy = 0.073257, sz = 0.073257, kind = "Knife", name = "Ornament", rarity = "Godly", itemid = 111092946728824, mk = "SpecialMesh", grip = {0,-1.3,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Bioblade"] = { mesh = "rbxassetid://4662600017", tex = "rbxassetid://4751538400", sx = 0.0684207, sy = 0.0684207, sz = 0.0684207, kind = "Knife", name = "Bioblade", rarity = "Godly", itemid = 4751539262, mk = "MeshPart", grip = {0,-1.17,0.0699999,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Blaster"] = { mesh = "rbxassetid://92656610", tex = "rbxassetid://386269992", sx = 0.4, sy = 0.45, sz = 0.5, kind = "Gun", name = "Blaster", rarity = "Godly", itemid = 386277381, mk = "SpecialMesh", grip = {0,-0.418468,0.658007,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.15,0.0549043,0.204904,1,0,0,0,0.173624,0.984812,0,-0.984812,0.173624} },
    ["Blizzard"] = { mesh = "rbxassetid://77235373292363", tex = "rbxassetid://131115493735176", sx = 0.0429874, sy = 0.0429874, sz = 0.0429874, kind = "Gun", name = "Blizzard", rarity = "Godly", itemid = 88928894807422, mk = "MeshPart", grip = {0,-0.180945,0.489342,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["BlizzardChroma"] = { mesh = "rbxassetid://77235373292363", tex = "rbxassetid://97280881789656", sx = 0.0433356, sy = 0.0433356, sz = 0.0433356, kind = "Gun", name = "Blizzard", rarity = "Godly", itemid = 88928894807422, mk = "SpecialMesh", grip = {0,-0.181,0.489,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.192723,0.0866371,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["BloodKnife"] = { mesh = "rbxassetid://51682254", tex = "rbxassetid://51941734", sx = 0.5, sy = 0.5, sz = 0.3, kind = "Knife", name = "Blood", rarity = "Classic", itemid = 473573464, mk = "SpecialMesh", grip = {0,-0.127214,-0.9,1,0,0,0,0,-1,0,1,0}, att = "CustomAttachment", acf = {0.0034399,-0.203739,0.284567,0.997816,0.000875117,-0.0660461,-0.0657253,-0.0861623,-0.994111,-0.00656065,0.996281,-0.0859166} },
    ["Bloom"] = { mesh = "rbxassetid://73266355643345", tex = "rbxassetid://103489229144925", sx = 0.074, sy = 0.074, sz = 0.074, kind = "Knife", name = "Bloom", rarity = "Godly", itemid = 128553215441980, mk = "MeshPart", grip = {0,-1.19981,-0.023262,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Blossom_G"] = { mesh = "rbxassetid://12322809632", tex = "rbxassetid://12322809917", sx = 0.0437653, sy = 0.0437653, sz = 0.0437653, kind = "Gun", name = "Blossom", rarity = "Godly", itemid = 12339377105, mk = "MeshPart", grip = {4.76837e-07,-0.313024,0.631208,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["BlueCandy"] = { mesh = "rbxassetid://19040337", tex = "rbxassetid://131330386966411", sx = 1.1, sy = 1.4, sz = 1.1, kind = "Knife", name = "Blue Candy", rarity = "Unique", itemid = 1489495701, mk = "SpecialMesh", grip = {0.0770696,0.794289,0,-4.98295e-05,1.04494e-06,1,-0.0418635,-0.999123,-1.04494e-06,0.999123,-0.0418635,4.98891e-05}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["BlueHarvester"] = { mesh = "rbxassetid://7775027413", tex = "rbxassetid://8194214938", sx = 0.0507252, sy = 0.0507252, sz = 0.0507252, kind = "Gun", name = "Blue Harvester", rarity = "Unique", itemid = 8194219645, mk = "MeshPart", grip = {0,-0.510937,0.34054,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.129903,2.22922e-06,0.075002,2.05636e-05,-0.5,-0.866025,1,-4.04856e-05,4.71192e-05,-5.86212e-05,-0.866025,0.5}, snd = "rbxassetid://7808472682", spd = 1.4, br = 0.00392157, bg = 0.352941, bb = 1, bw = 0.2 },
    ["BlueSeer"] = { mesh = "rbxassetid://156092238", tex = "rbxassetid://3184062977", sx = 0.7, sy = 0.91, sz = 1, kind = "Knife", name = "Blue Seer", rarity = "Godly", itemid = 3184125087, mk = "SpecialMesh", grip = {0.061,-1,0.2,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["BlueSugar"] = { mesh = "rbxassetid://101086719", tex = "rbxassetid://126757843697598", sx = 0.5, sy = 0.5, sz = 0.5, kind = "Gun", name = "Blue Sugar", rarity = "Unique", itemid = 3215262120, mk = "SpecialMesh", grip = {-0.1,0.537018,0.851522,-1,0,0,0,-1,0,0,0,1}, att = "CustomAttachment", acf = {-0.0999983,0.282317,0.307193,-1,0,0,0,-0.0871315,-0.996197,0,-0.996197,0.0871315} },
    ["BlueVampiresEdge"] = { mesh = "rbxassetid://5841895234", tex = "rbxassetid://116887066557099", sx = 0.067029, sy = 0.067029, sz = 0.067029, kind = "Knife", name = "Blue Vamp's Edge", rarity = "Unique", itemid = 6084854835, mk = "MeshPart", grip = {0.0177402,-1.31739,0.0700035,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Boneblade"] = { mesh = "rbxassetid://1857106669", tex = "rbxassetid://2514936637", sx = 0.721065, sy = 0.721065, sz = 0.721065, kind = "Knife", name = "Boneblade", rarity = "Godly", itemid = 2513505477, mk = "MeshPart", grip = {0,-1.06141,-0.044395,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["BonebladeChroma"] = { mesh = "rbxassetid://1857106669", tex = "rbxassetid://2513576265", sx = 0.73, sy = 0.73, sz = 0.73, kind = "Knife", name = "Boneblade", rarity = "Godly", itemid = 2513598419, mk = "SpecialMesh", grip = {0,-1,-0.1,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["BronzeCandy"] = { mesh = "rbxassetid://19040337", tex = "rbxassetid://122395366490499", sx = 1.1, sy = 1.4, sz = 1.1, kind = "Knife", name = "Bronze Candy", rarity = "Unique", itemid = 1520189487, mk = "SpecialMesh", grip = {0.0770696,0.794289,0,-4.98295e-05,1.04494e-06,1,-0.0418635,-0.999123,-1.04494e-06,0.999123,-0.0418635,4.98891e-05}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["BronzeHallow"] = { mesh = "rbxassetid://179155055", tex = "rbxassetid://71680119591069", sx = 0.57, sy = 0.57, sz = 0.57, kind = "Knife", name = "Bronze Hallow", rarity = "Unique", itemid = 2511342846, mk = "SpecialMesh", grip = {0,-0.953644,0.0308308,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["BronzeHarvester"] = { mesh = "rbxassetid://7775027413", tex = "rbxassetid://117093283533361", sx = 0.0507252, sy = 0.0507252, sz = 0.0507252, kind = "Gun", name = "Bronze Harvester", rarity = "Unique", itemid = 8194221072, mk = "MeshPart", grip = {0,-0.510937,0.34054,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.129903,2.22922e-06,0.075002,2.05636e-05,-0.5,-0.866025,1,-4.04856e-05,4.71192e-05,-5.86212e-05,-0.866025,0.5}, snd = "rbxassetid://7808472682", spd = 1.4, br = 0.961959, bg = 0.42591, bb = 0, bw = 0.2 },
    ["BronzeIceblaster"] = { mesh = "rbxassetid://6125828567", tex = "rbxassetid://6246948951", sx = 1, sy = 1, sz = 1, kind = "Gun", name = "Bronze Iceblaster", rarity = "Unique", itemid = 6404167442, mk = "MeshPart", grip = {-0.00846958,-0.700001,-0.546006,1,0,0,0,0,-1,0,1,0}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["BronzeIcebreaker"] = { mesh = "rbxassetid://6124173614", tex = "rbxassetid://6237991982", sx = 0.968497, sy = 0.968497, sz = 0.968497, kind = "Knife", name = "Bronze Icebreaker", rarity = "Unique", itemid = 6404127119, mk = "MeshPart", grip = {0,-0.95,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["BronzeSugar"] = { mesh = "rbxassetid://101086719", tex = "rbxassetid://134631320762313", sx = 0.5, sy = 0.5, sz = 0.5, kind = "Gun", name = "Bronze Sugar", rarity = "Unique", itemid = 3215261913, mk = "SpecialMesh", grip = {-0.1,0.537018,0.851522,-1,0,0,0,-1,0,0,0,1}, att = "CustomAttachment", acf = {-0.0999983,0.282317,0.307193,-1,0,0,0,-0.0871315,-0.996197,0,-0.996197,0.0871315} },
    ["BronzeVampiresEdge"] = { mesh = "rbxassetid://5841895234", tex = "rbxassetid://124129066234254", sx = 0.067029, sy = 0.067029, sz = 0.067029, kind = "Knife", name = "Bronze Vamp's Edge", rarity = "Unique", itemid = 6084842077, mk = "MeshPart", grip = {0.0177402,-1.31739,0.0700035,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Candleflame"] = { mesh = "rbxassetid://7791364860", tex = "rbxassetid://7791364988", sx = 0.0667517, sy = 0.0667517, sz = 0.0667517, kind = "Knife", name = "Candleflame", rarity = "Godly", itemid = 7805833970, mk = "MeshPart", grip = {0,-1.37884,-0.128277,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["CandleflameChroma"] = { mesh = "rbxassetid://7791364860", tex = "rbxassetid://7806078587", sx = 0.065, sy = 0.065, sz = 0.065, kind = "Knife", name = "Candleflame", rarity = "Godly", itemid = 7806121918, mk = "SpecialMesh", grip = {0,-1.37884,-0.128277,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Candy"] = { mesh = "rbxassetid://19040337", tex = "rbxassetid://19040326", sx = 1.1, sy = 1.4, sz = 1.1, kind = "Knife", name = "Candy", rarity = "Godly", itemid = 332021011, mk = "SpecialMesh", grip = {0.0770696,0.794289,0,-4.98295e-05,1.04494e-06,1,-0.0418635,-0.999123,-1.04494e-06,0.999123,-0.0418635,4.98891e-05}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Celestial"] = { mesh = "rbxassetid://109711282082830", tex = "rbxassetid://79010754957272", sx = 0.0532974, sy = 0.0532974, sz = 0.0532974, kind = "Knife", name = "Celestial", rarity = "Ancient", itemid = 136673966529736, mk = "MeshPart", grip = {0,-0.0444214,0.238319,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Celestial_Bronze"] = { mesh = "rbxassetid://109711282082830", tex = "rbxassetid://124232719247901", sx = 0.0532974, sy = 0.0532974, sz = 0.0532974, kind = "Knife", name = "Bronze Celestial", rarity = "Unique", itemid = 119399643874968, mk = "MeshPart", grip = {0,-0.0444214,0.238319,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Celestial_Gold"] = { mesh = "rbxassetid://109711282082830", tex = "rbxassetid://129146338255815", sx = 0.0532974, sy = 0.0532974, sz = 0.0532974, kind = "Knife", name = "Gold Celestial", rarity = "Unique", itemid = 104229967982042, mk = "MeshPart", grip = {0,-0.0444214,0.238319,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Celestial_Red"] = { mesh = "rbxassetid://109711282082830", tex = "rbxassetid://84015112962151", sx = 0.0532974, sy = 0.0532974, sz = 0.0532974, kind = "Knife", name = "Red Celestial", rarity = "Unique", itemid = 119157529694972, mk = "MeshPart", grip = {0,-0.0444214,0.238319,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Celestial_Silver"] = { mesh = "rbxassetid://109711282082830", tex = "rbxassetid://118490445339878", sx = 0.0532974, sy = 0.0532974, sz = 0.0532974, kind = "Knife", name = "Silver Celestial", rarity = "Unique", itemid = 90241292303974, mk = "MeshPart", grip = {0,-0.0444214,0.238319,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Chill"] = { mesh = "rbxassetid://105329941", tex = "rbxassetid://105978218", sx = 0.5, sy = 0.5, sz = 0.5, kind = "Knife", name = "Chill", rarity = "Godly", itemid = 332022166, mk = "SpecialMesh", grip = {0,-0.9,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["ChromaDarkbringer"] = { mesh = "rbxassetid://4730813852", tex = "rbxassetid://4728494788", sx = 0.039, sy = 0.039, sz = 0.039, kind = "Gun", name = "Darkbringer", rarity = "Godly", itemid = 4751501078, mk = "SpecialMesh", grip = {-3.58615e-06,-0.606,0.7,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {5.49779e-15,-0.186602,0.123206,1,0,0,0,0.173624,0.984812,0,-0.984812,0.173624} },
    ["ChromaLightbringer"] = { mesh = "rbxassetid://4730813852", tex = "rbxassetid://4728487789", sx = 0.039, sy = 0.039, sz = 0.039, kind = "Gun", name = "Lightbringer", rarity = "Godly", itemid = 4751500761, mk = "SpecialMesh", grip = {-3.58615e-06,-0.606,0.7,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {5.49779e-15,-0.186602,0.123206,1,0,0,0,0.173624,0.984812,0,-0.984812,0.173624} },
    ["Clockwork"] = { mesh = "rbxassetid://352571495", tex = "rbxassetid://352570357", sx = 1.1, sy = 1.6, sz = 1.2, kind = "Knife", name = "Clockwork", rarity = "Godly", itemid = 473570519, mk = "SpecialMesh", grip = {8.74227e-09,-0.0120606,1.13687,-1,0,0,0,0,-1,0,-1,0}, att = "CustomAttachment", acf = {0.00150982,-0.126983,-0.154513,-0.998668,0.037272,0.035678,-0.0409772,-0.152762,-0.987413,-0.0313526,-0.98756,0.154086}, snd = "rbxassetid://12222225" },
    ["Constellation"] = { mesh = "rbxassetid://124598402927958", tex = "rbxassetid://79010754957272", sx = 0.100662, sy = 0.100662, sz = 0.100662, kind = "Gun", name = "Constellation", rarity = "Godly", itemid = 114197436469014, mk = "MeshPart", grip = {0,-0.355123,0.703253,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["Constellation_Bronze"] = { mesh = "rbxassetid://124598402927958", tex = "rbxassetid://85789126329446", sx = 0.100662, sy = 0.100662, sz = 0.100662, kind = "Gun", name = "Bronze Constellation", rarity = "Unique", itemid = 112811587103866, mk = "MeshPart", grip = {0,0,0.8,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["Constellation_Gold"] = { mesh = "rbxassetid://124598402927958", tex = "rbxassetid://108397462027809", sx = 0.100662, sy = 0.100662, sz = 0.100662, kind = "Gun", name = "Gold Constellation", rarity = "Unique", itemid = 132975248521820, mk = "MeshPart", grip = {0,0,0.8,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["Constellation_Red"] = { mesh = "rbxassetid://124598402927958", tex = "rbxassetid://140180602253767", sx = 0.100662, sy = 0.100662, sz = 0.100662, kind = "Gun", name = "Red Constellation", rarity = "Unique", itemid = 85766514163212, mk = "MeshPart", grip = {0,0,0.8,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["Constellation_Silver"] = { mesh = "rbxassetid://124598402927958", tex = "rbxassetid://112129076164350", sx = 0.100662, sy = 0.100662, sz = 0.100662, kind = "Gun", name = "Silver Constellation", rarity = "Unique", itemid = 100747436297625, mk = "MeshPart", grip = {0,0,0.8,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["ConstellationChroma"] = { mesh = "rbxassetid://124598402927958", tex = "rbxassetid://123603327635244", sx = 0.101232, sy = 0.101232, sz = 0.101232, kind = "Gun", name = "Constellation", rarity = "Godly", itemid = 114197436469014, mk = "SpecialMesh", grip = {0,-0.345,0.660999,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.512915,0.230577,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["Cookieblade"] = { mesh = "rbxassetid://6123168377", tex = "rbxassetid://6123168583", sx = 1.27854, sy = 1.27854, sz = 1.27854, kind = "Knife", name = "Cookieblade", rarity = "Godly", itemid = 6125733703, mk = "MeshPart", grip = {0,-1.35,-9.53674e-07,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Darkbringer"] = { mesh = "rbxassetid://4730813852", tex = "rbxassetid://4728494788", sx = 0.0392784, sy = 0.0392784, sz = 0.0392784, kind = "Gun", name = "Darkbringer", rarity = "Godly", itemid = 4749071819, mk = "MeshPart", grip = {-3.58615e-06,-0.606,0.7,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {5.49779e-15,-0.186602,0.123206,1,0,0,0,0.173624,0.984812,0,-0.984812,0.173624} },
    ["Darkshot"] = { mesh = "rbxassetid://15027451531", tex = "rbxassetid://15027451643", sx = 0.047408, sy = 0.047408, sz = 0.047408, kind = "Gun", name = "Darkshot", rarity = "Godly", itemid = 15080280688, mk = "MeshPart", grip = {0,-0.289256,0.491812,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["Darksword"] = { mesh = "rbxassetid://15020899066", tex = "rbxassetid://15020899218", sx = 0.0696, sy = 0.0696, sz = 0.0696, kind = "Knife", name = "Darksword", rarity = "Godly", itemid = 15080267070, mk = "MeshPart", grip = {0,-1.18229,-0.0377426,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Dartbringer"] = { mesh = "rbxassetid://8624544930", tex = "rbxassetid://83484652111915", sx = 0.467648, sy = 0.467648, sz = 0.467648, kind = "Gun", name = "Dartbringer", rarity = "Unique", itemid = 8626617523, mk = "MeshPart", grip = {0.0350037,-0.22834,0.534668,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {-2.05636e-06,-0.139718,0.0899086,1,0,0,0,0.173624,0.984812,0,-0.984812,0.173624} },
    ["Deathshard"] = { mesh = "rbxassetid://62275962", tex = "rbxassetid://192567360", sx = 0.75, sy = 0.75, sz = 0.75, kind = "Knife", name = "Deathshard", rarity = "Godly", itemid = 196750305, mk = "SpecialMesh", grip = {0,-1,0,0,0,-1,0,1,0,1,0,0}, att = "CustomAttachment", acf = {-2.38419e-07,9.53675e-07,1.90735e-06,-0.0446012,-0.000306059,-0.999005,0.0354857,0.999368,-0.00189045,0.998374,-0.0355347,-0.0445622} },
    ["DeathshardChroma"] = { mesh = "rbxassetid://62275962", tex = "rbxassetid://3167029738", sx = 0.8, sy = 0.8, sz = 0.8, kind = "Knife", name = "Deathshard", rarity = "Godly", itemid = 3187390667, mk = "SpecialMesh", grip = {0,-1,0,0,0,-1,0,1,0,1,0,0}, att = "CustomAttachment", acf = {-2.38419e-07,9.53675e-07,1.90735e-06,-0.0446012,-0.000306059,-0.999005,0.0354857,0.999368,-0.00189045,0.998374,-0.0355347,-0.0445622} },
    ["DefaultGun"] = { mesh = "rbxassetid://79401392", tex = "rbxassetid://91723031", sx = 1.6, sy = 1.6, sz = 1.6, kind = "Gun", name = "Default Gun", rarity = "Common", itemid = 196751820, mk = "SpecialMesh", grip = {0,-0.7,-0.3,1,0,0,0,0,-1,0,1,0}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["DefaultKnife"] = { mesh = "rbxassetid://121944778", tex = "rbxassetid://121944805", sx = 1, sy = 1, sz = 1, kind = "Knife", name = "Default Knife", rarity = "Common", itemid = 196750384, mk = "SpecialMesh", grip = {0,-1,-0.1,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Disint"] = { mesh = "rbxassetid://18265627", tex = "rbxassetid://18265614", sx = 1, sy = 1, sz = 1, kind = "Gun", name = "Laser", rarity = "Classic", itemid = 196751943, mk = "SpecialMesh", grip = {0,-0.65,-0.3,1,0,0,0,0,-1,0,1,0}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Eggblade"] = { mesh = "rbxassetid://6596834762", tex = "rbxassetid://6596824396", sx = 0.0686377, sy = 0.0686377, sz = 0.0686377, kind = "Knife", name = "Eggblade", rarity = "Godly", itemid = 6607277825, mk = "MeshPart", grip = {2.38419e-07,-1.45,-0.0500002,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["ElderwoodGun"] = { mesh = "rbxassetid://4210029922", tex = "rbxassetid://4210038158", sx = 0.0298, sy = 0.0298, sz = 0.0298, kind = "Gun", name = "Elderwood Revolver", rarity = "Godly", itemid = 4211142894, mk = "MeshPart", grip = {-0.632908,-0.235519,-1.74846e-08,0,0,-1,0,1,0,1,0,0}, att = "CustomAttachment", acf = {-0.229904,0.098208,0.099999,6.25849e-06,0.984814,-0.173615,-5.48363e-06,0.173615,0.984814,1,-5.2114e-06,6.48692e-06} },
    ["ElderwoodGunBlue"] = { mesh = "rbxassetid://4210029922", tex = "rbxassetid://111273533561439", sx = 0.0298, sy = 0.0298, sz = 0.0298, kind = "Gun", name = "Blue Elderwood", rarity = "Unique", itemid = 4468574885, mk = "MeshPart", grip = {-0.55,-0.18,0,0,0,-1,0,1,0,1,0,0}, att = "CustomAttachment", acf = {-0.229904,0.098208,0.099999,6.25849e-06,0.984814,-0.173615,-5.48363e-06,0.173615,0.984814,1,-5.2114e-06,6.48692e-06} },
    ["ElderwoodGunBronze"] = { mesh = "rbxassetid://4210029922", tex = "rbxassetid://89898811925886", sx = 0.0298, sy = 0.0298, sz = 0.0298, kind = "Gun", name = "Bronze Elderwood", rarity = "Unique", itemid = 4468585407, mk = "MeshPart", grip = {-0.55,-0.18,0,0,0,-1,0,1,0,1,0,0}, att = "CustomAttachment", acf = {-0.229904,0.098208,0.099999,6.25849e-06,0.984814,-0.173615,-5.48363e-06,0.173615,0.984814,1,-5.2114e-06,6.48692e-06} },
    ["ElderwoodGunGold"] = { mesh = "rbxassetid://4210029922", tex = "rbxassetid://98250213602721", sx = 0.0298, sy = 0.0298, sz = 0.0298, kind = "Gun", name = "Gold Elderwood", rarity = "Unique", itemid = 4468584345, mk = "MeshPart", grip = {-0.55,-0.18,0,0,0,-1,0,1,0,1,0,0}, att = "CustomAttachment", acf = {-0.229904,0.098208,0.099999,6.25849e-06,0.984814,-0.173615,-5.48363e-06,0.173615,0.984814,1,-5.2114e-06,6.48692e-06} },
    ["ElderwoodGunSilver"] = { mesh = "rbxassetid://4210029922", tex = "rbxassetid://77403541034696", sx = 0.0298, sy = 0.0298, sz = 0.0298, kind = "Gun", name = "Silver Elderwood", rarity = "Unique", itemid = 4468583758, mk = "MeshPart", grip = {-0.55,-0.18,0,0,0,-1,0,1,0,1,0,0}, att = "CustomAttachment", acf = {-0.229904,0.098208,0.099999,6.25849e-06,0.984814,-0.173615,-5.48363e-06,0.173615,0.984814,1,-5.2114e-06,6.48692e-06} },
    ["ElderwoodKnife"] = { mesh = "rbxassetid://11238166013", tex = "rbxassetid://11238176757", sx = 0.0706252, sy = 0.0706252, sz = 0.0706252, kind = "Knife", name = "Elderwood Blade", rarity = "Godly", itemid = 11262771067, mk = "MeshPart", grip = {0,-1.4,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["ElderwoodKnifeBlue"] = { mesh = "rbxassetid://11238166013", tex = "rbxassetid://137018711799502", sx = 0.07, sy = 0.07, sz = 0.07, kind = "Knife", name = "Blue Elderwood", rarity = "Unique", itemid = 11505913287, mk = "SpecialMesh", grip = {0,-1,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["ElderwoodKnifeBronze"] = { mesh = "rbxassetid://11238166013", tex = "rbxassetid://120623125132110", sx = 0.07, sy = 0.07, sz = 0.07, kind = "Knife", name = "Bronze Elderwood", rarity = "Unique", itemid = 11505914752, mk = "SpecialMesh", grip = {0,-1,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["ElderwoodKnifeChroma"] = { mesh = "rbxassetid://11238166013", tex = "rbxassetid://11254938322", sx = 0.07, sy = 0.07, sz = 0.07, kind = "Knife", name = "Elderwood Blade", rarity = "Godly", itemid = 11254975176, mk = "SpecialMesh", grip = {0,-1.4,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["ElderwoodKnifeGold"] = { mesh = "rbxassetid://11238166013", tex = "rbxassetid://113214638430721", sx = 0.07, sy = 0.07, sz = 0.07, kind = "Knife", name = "Gold Elderwood", rarity = "Unique", itemid = 11505917850, mk = "SpecialMesh", grip = {0,-1,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["ElderwoodKnifeSilver"] = { mesh = "rbxassetid://11238166013", tex = "rbxassetid://87458348923705", sx = 0.07, sy = 0.07, sz = 0.07, kind = "Knife", name = "Silver Elderwood", rarity = "Unique", itemid = 11505916486, mk = "SpecialMesh", grip = {0,-1,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["ElderwoodScythe"] = { mesh = "rbxassetid://4217523241", tex = "rbxassetid://4210044808", sx = 0.0764365, sy = 0.0764365, sz = 0.0764365, kind = "Knife", name = "Elderwood Scythe", rarity = "Ancient", itemid = 4211148191, mk = "MeshPart", grip = {0.0797924,-0.918995,0.577861,1,0,0,0,0.994759,0.102244,0,-0.102244,0.994759}, att = "CustomAttachment", acf = {0.101576,0.159643,0.156115,0.998996,-0.0298194,-0.0334473,0.0400339,0.929256,0.367262,0.0201295,-0.368232,0.929516} },
    ["Eternal"] = { mesh = "rbxassetid://532155954", tex = "rbxassetid://532156041", sx = 0.5, sy = 0.5, sz = 0.5, kind = "Knife", name = "Eternal", rarity = "Godly", itemid = 619605312, mk = "SpecialMesh", grip = {0.0500774,-1.27523,0.05,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Eternal2"] = { mesh = "rbxassetid://532155954", tex = "rbxassetid://2545251852", sx = 0.5, sy = 0.5, sz = 0.5, kind = "Knife", name = "Eternal II", rarity = "Godly", itemid = 2545253030, mk = "SpecialMesh", grip = {0.0500774,-1.27523,0.05,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Eternal3"] = { mesh = "rbxassetid://3132923779", tex = "rbxassetid://3279683257", sx = 0.95, sy = 0.95, sz = 0.95, kind = "Knife", name = "Eternal III", rarity = "Godly", itemid = 3279011390, mk = "SpecialMesh", grip = {0.0177402,-1.21739,0.0700035,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Eternal4"] = { mesh = "rbxassetid://3132923779", tex = "rbxassetid://4999951444", sx = 0.95, sy = 0.95, sz = 0.95, kind = "Knife", name = "Eternal IV", rarity = "Godly", itemid = 4999958740, mk = "SpecialMesh", grip = {0.0177402,-1.21739,0.0700035,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["EternalCane"] = { mesh = "rbxassetid://3132923779", tex = "rbxassetid://4488374804", sx = 0.95, sy = 0.95, sz = 0.95, kind = "Knife", name = "Eternalcane", rarity = "Godly", itemid = 4488391411, mk = "SpecialMesh", grip = {0.0177402,-1.21739,0.0700035,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Fang"] = { mesh = "rbxassetid://117500241", tex = "rbxassetid://117500388", sx = 0.4, sy = 0.37, sz = 0.37, kind = "Knife", name = "Fang", rarity = "Godly", itemid = 198442811, mk = "SpecialMesh", grip = {0,-0.75,0,0,0,-1,0,1,0,1,0,0}, att = "CustomAttachment", acf = {-9.53678e-07,-9.53677e-07,-9.53679e-07,-0.0395697,-0.00050411,-0.999217,0.0176802,0.999843,-0.00120458,0.99906,-0.017714,-0.0395546} },
    ["FangChroma"] = { mesh = "rbxassetid://117500241", tex = "", sx = 0.4, sy = 0.37, sz = 0.37, kind = "Knife", name = "Fang", rarity = "Godly", itemid = 3187392501, mk = "SpecialMesh", grip = {0,-0.75,0,0,0,-1,0,1,0,1,0,0}, att = "CustomAttachment", acf = {-9.53678e-07,-9.53677e-07,-9.53679e-07,-0.0395697,-0.00050411,-0.999217,0.0176802,0.999843,-0.00120458,0.99906,-0.017714,-0.0395546} },
    ["Flames"] = { mesh = "rbxassetid://238314098", tex = "rbxassetid://238314124", sx = 0.6, sy = 0.8, sz = 0.73, kind = "Knife", name = "Flames", rarity = "Godly", itemid = 585873746, mk = "SpecialMesh", grip = {0.0249702,0.139695,1.33923,1,0,0,0,0,1,0,-1,0}, att = "CustomAttachment", acf = {0.00653267,0.0892989,-0.120347,0.999995,0.00227194,-0.00213599,0.00188706,0.104428,0.994531,0.00248257,-0.99453,0.104423} },
    ["Flora"] = { mesh = "rbxassetid://108253816085047", tex = "rbxassetid://116621225933096", sx = 0.0457048, sy = 0.0457048, sz = 0.0457048, kind = "Gun", name = "Flora", rarity = "Godly", itemid = 138204709945147, mk = "MeshPart", grip = {0,-0.217888,0.660378,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["FlowerwoodGun"] = { mesh = "rbxassetid://16895099893", tex = "rbxassetid://16895448237", sx = 0.0518675, sy = 0.0518675, sz = 0.0518675, kind = "Gun", name = "Flowerwood Gun", rarity = "Godly", itemid = 16963894455, mk = "MeshPart", grip = {0,-0.299998,0.700001,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["FlowerwoodKnife"] = { mesh = "rbxassetid://16883629972", tex = "rbxassetid://16895441338", sx = 0.0791632, sy = 0.0791632, sz = 0.0791632, kind = "Knife", name = "Flowerwood", rarity = "Godly", itemid = 16963860501, mk = "MeshPart", grip = {0,-1.30001,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Frostbite"] = { mesh = "rbxassetid://4528435571", tex = "rbxassetid://4528435630", sx = 1.14388, sy = 1.14388, sz = 1.14388, kind = "Knife", name = "Frostbite", rarity = "Godly", itemid = 4528484880, mk = "MeshPart", grip = {0.00589678,-1.12466,0.2,0.999957,-0.0065604,-0.0065604,0.0065604,0.999978,-2.15199e-05,0.0065604,-2.15199e-05,0.999978}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Frostsaber"] = { mesh = "rbxassetid://1192795322", tex = "rbxassetid://1192795941", sx = 0.55, sy = 0.55, sz = 0.6, kind = "Knife", name = "Frostsaber", rarity = "Godly", itemid = 1269580035, mk = "SpecialMesh", grip = {-0.0485067,-0.140247,1.32605,-0.998248,-6.51926e-07,-0.0591818,0.0591818,-2.21729e-05,-0.998247,-6.51926e-07,-1,2.18749e-05}, att = "CustomAttachment", acf = {0.00213432,0.0183688,-0.0464553,1,0,0,0,-0.156446,0.987687,0,-0.987687,-0.156446} },
    ["Gemstone"] = { mesh = "rbxassetid://1626714161", tex = "rbxassetid://3183579677", sx = 25, sy = 25, sz = 25, kind = "Knife", name = "Gemstone", rarity = "Godly", itemid = 3183598040, mk = "SpecialMesh", grip = {0.0177402,-1.21739,0.0700035,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["GemstoneChroma"] = { mesh = "rbxassetid://1626714161", tex = "rbxassetid://3183577898", sx = 25, sy = 25, sz = 25, kind = "Knife", name = "Gemstone", rarity = "Godly", itemid = 3183597816, mk = "SpecialMesh", grip = {0.0177402,-1.21739,0.0700035,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Ghostblade"] = { mesh = "rbxassetid://4217554208", tex = "rbxassetid://4210531490", sx = 0.053454, sy = 0.053454, sz = 0.053454, kind = "Knife", name = "Ghostblade", rarity = "Godly", itemid = 4221789003, mk = "MeshPart", grip = {0.0146688,-1.02177,0.210029,0.982585,0,0.185814,0,1,0,-0.185814,0,0.982585}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["GhostK2018"] = { mesh = "rbxassetid://121944778", tex = "rbxassetid://2514800940", sx = 1, sy = 1, sz = 1, kind = "Knife", name = "Ghost", rarity = "Legendary", itemid = 2513732969, mk = "SpecialMesh", grip = {0,-1,-0.1,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Gingerblade"] = { mesh = "rbxassetid://2248389833", tex = "rbxassetid://2248390749", sx = 0.61, sy = 0.61, sz = 0.609524, kind = "Knife", name = "Gingerblade", rarity = "Godly", itemid = 2669336659, mk = "SpecialMesh", grip = {0,-1,0.0695633,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["GingerbladeChroma"] = { mesh = "rbxassetid://2248389833", tex = "rbxassetid://2672327402", sx = 0.61, sy = 0.61, sz = 0.609524, kind = "Knife", name = "Gingerblade", rarity = "Godly", itemid = 2672349340, mk = "SpecialMesh", grip = {0,-1,0.0695633,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["GingerLuger"] = { mesh = "rbxassetid://95356090", tex = "rbxassetid://2674981863", sx = 1.8, sy = 1.8, sz = 1.8, kind = "Gun", name = "Ginger Luger", rarity = "Godly", itemid = 2674983099, mk = "SpecialMesh", grip = {0,-0.206,0.5,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.150001,0.0383508,0.333212,1,0,0,0,0,1,0,-1,0} },
    ["Gingermint_G"] = { mesh = "rbxassetid://11866444071", tex = "rbxassetid://11866444253", sx = 0.0475529, sy = 0.0475529, sz = 0.0475529, kind = "Gun", name = "Gingermint", rarity = "Godly", itemid = 11872179646, mk = "MeshPart", grip = {5.19329e-07,-0.250001,0.700008,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {-0.0946884,-0.0992584,0.236683,0.991792,0.113654,0.0585769,-0.115783,0.60394,0.788575,0.0542479,-0.788884,0.612142} },
    ["Gingermint_K"] = { mesh = "rbxassetid://11837984324", tex = "rbxassetid://11837984504", sx = 0.0664162, sy = 0.0664162, sz = 0.0664162, kind = "Knife", name = "Cookiecane", rarity = "Godly", itemid = 11855306927, mk = "MeshPart", grip = {0.00698853,-1.25001,-0.0497513,0.997562,0,-0.0697919,0,1,0,0.0697919,0,0.997562}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Gingermint_KChroma"] = { mesh = "rbxassetid://11837984324", tex = "rbxassetid://11837984504", sx = 0.0686548, sy = 0.0686548, sz = 0.0686548, kind = "Knife", name = "Cookiecane", rarity = "Godly", itemid = 11873640255, mk = "SpecialMesh", grip = {0,-1.4,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Gingerscope"] = { mesh = "rbxassetid://15374602183", tex = "rbxassetid://15409041564", sx = 0.0841985, sy = 0.0841985, sz = 0.0841985, kind = "Gun", name = "Gingerscope", rarity = "Ancient", itemid = 15666469505, mk = "MeshPart", anim = "rbxassetid://134818020160275", shoot = "rbxassetid://124281955370937", reload = "rbxassetid://127786188145385",  grip = {0,-0.399999,0.9,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.129903,2.22922e-06,0.075002,1,0,0,0,0.707134,0.707079,0,-0.707079,0.707134}, snd = "rbxassetid://90731824782499", br = 1, bg = 1, bb = 1, btex = "rbxassetid://15374653796", bw = 1 },
    ["Gingerscope_Blue"] = { mesh = "rbxassetid://15374602183", tex = "rbxassetid://100142423147247", sx = 0.0841984, sy = 0.0841984, sz = 0.0841984, kind = "Gun", name = "Blue Gingerscope", rarity = "Unique", itemid = 16964462231, mk = "MeshPart", anim = "rbxassetid://134818020160275", shoot = "rbxassetid://124281955370937", reload = "rbxassetid://127786188145385",  grip = {0,-0.399999,0.9,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.129903,2e-06,0.075002,1,0,0,0,0.707134,0.707079,0,-0.707079,0.707134}, snd = "rbxassetid://90731824782499", br = 0, bg = 0.235294, bb = 1, btex = "rbxassetid://16221396385", bw = 1 },
    ["Gingerscope_Bronze"] = { mesh = "rbxassetid://15374602183", tex = "rbxassetid://93684911189915", sx = 0.0841984, sy = 0.0841984, sz = 0.0841984, kind = "Gun", name = "Bronze Gingerscope", rarity = "Unique", itemid = 16964465320, mk = "MeshPart", anim = "rbxassetid://134818020160275", shoot = "rbxassetid://124281955370937", reload = "rbxassetid://127786188145385",  grip = {0,-0.399999,0.9,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.129903,2e-06,0.075002,1,0,0,0,0.707134,0.707079,0,-0.707079,0.707134}, snd = "rbxassetid://90731824782499", br = 0.952407, bg = 0.398367, bb = 0, btex = "rbxassetid://16221396385", bw = 1 },
    ["Gingerscope_Gold"] = { mesh = "rbxassetid://15374602183", tex = "rbxassetid://75888854860786", sx = 0.0841984, sy = 0.0841984, sz = 0.0841984, kind = "Gun", name = "Gold Gingerscope", rarity = "Unique", itemid = 16964471890, mk = "MeshPart", anim = "rbxassetid://134818020160275", shoot = "rbxassetid://124281955370937", reload = "rbxassetid://127786188145385",  grip = {0,-0.399999,0.9,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.129903,2e-06,0.075002,1,0,0,0,0.707134,0.707079,0,-0.707079,0.707134}, snd = "rbxassetid://90731824782499", br = 0.96434, bg = 0.814771, bb = 0.0339513, btex = "rbxassetid://16221396385", bw = 1 },
    ["Gingerscope_Silver"] = { mesh = "rbxassetid://15374602183", tex = "rbxassetid://129527194826480", sx = 0.0841984, sy = 0.0841984, sz = 0.0841984, kind = "Gun", name = "Silver Gingerscope", rarity = "Unique", itemid = 16964468980, mk = "MeshPart", anim = "rbxassetid://134818020160275", shoot = "rbxassetid://124281955370937", reload = "rbxassetid://127786188145385",  grip = {0,-0.399999,0.9,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.129903,2e-06,0.075002,1,0,0,0,0.707134,0.707079,0,-0.707079,0.707134}, snd = "rbxassetid://90731824782499", br = 0.807843, bg = 0.984314, bb = 1, btex = "rbxassetid://106972878353658", bw = 0.5 },
    ["Gingerscythe_Ancient"] = { mesh = "rbxassetid://15395668244", tex = "rbxassetid://15409195246", sx = 0.0637743, sy = 0.0637743, sz = 0.0637743, kind = "Knife", name = "Gingerscythe", rarity = "Ancient", itemid = 15683188776, mk = "MeshPart", grip = {7.62939e-06,-0.187927,1.0434,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Gingerscythe_Blue"] = { mesh = "rbxassetid://15397282571", tex = "rbxassetid://103762316034631", sx = 0.0696348, sy = 0.0696348, sz = 0.0696348, kind = "Knife", name = "Blue Gingerscythe", rarity = "Unique", itemid = 16964448042, mk = "MeshPart", grip = {0,-1.18239,-0.0377426,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Gingerscythe_Bronze"] = { mesh = "rbxassetid://15397282571", tex = "rbxassetid://94302913285936", sx = 0.0696348, sy = 0.0696348, sz = 0.0696348, kind = "Knife", name = "Bronze Gingerscythe", rarity = "Unique", itemid = 16964449392, mk = "MeshPart", grip = {0,-1.18239,-0.0377426,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Gingerscythe_Gold"] = { mesh = "rbxassetid://15397282571", tex = "rbxassetid://82340099638846", sx = 0.0696348, sy = 0.0696348, sz = 0.0696348, kind = "Knife", name = "Gold Gingerscythe", rarity = "Unique", itemid = 16964452491, mk = "MeshPart", grip = {0,-1.18239,-0.0377426,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Gingerscythe_Silver"] = { mesh = "rbxassetid://15397282571", tex = "rbxassetid://73196038702629", sx = 0.0696348, sy = 0.0696348, sz = 0.0696348, kind = "Knife", name = "Silver Gingerscythe", rarity = "Unique", itemid = 16964450895, mk = "MeshPart", grip = {0,-1.18239,-0.0377426,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["GoldCandy"] = { mesh = "rbxassetid://19040337", tex = "rbxassetid://124067045659964", sx = 1.1, sy = 1.4, sz = 1.1, kind = "Knife", name = "Gold Candy", rarity = "Unique", itemid = 1520188792, mk = "SpecialMesh", grip = {0.0770696,0.794289,0,-4.98295e-05,1.04494e-06,1,-0.0418635,-0.999123,-1.04494e-06,0.999123,-0.0418635,4.98891e-05}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["GoldenGun"] = { mesh = "rbxassetid://25298496", tex = "rbxassetid://134632723", sx = 1.5, sy = 1.5, sz = 1.5, kind = "Gun", name = "Golden", rarity = "Classic", itemid = 196751989, mk = "SpecialMesh", grip = {0,-0.65,-0.3,1,0,0,0,0,-1,0,1,0}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["GoldHallow"] = { mesh = "rbxassetid://179155055", tex = "rbxassetid://94638424624420", sx = 0.57, sy = 0.57, sz = 0.57, kind = "Knife", name = "Gold Hallow", rarity = "Unique", itemid = 2511340308, mk = "SpecialMesh", grip = {0,-0.953644,0.0308308,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["GoldHarvester"] = { mesh = "rbxassetid://7775027413", tex = "rbxassetid://130531096424715", sx = 0.0507252, sy = 0.0507252, sz = 0.0507252, kind = "Gun", name = "Gold Harvester", rarity = "Unique", itemid = 8194222523, mk = "MeshPart", grip = {0,-0.510937,0.34054,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.129903,2.22922e-06,0.075002,2.05636e-05,-0.5,-0.866025,1,-4.04856e-05,4.71192e-05,-5.86212e-05,-0.866025,0.5}, snd = "rbxassetid://7808472682", spd = 1.4, br = 0.961959, bg = 0.818204, bb = 0, bw = 0.2 },
    ["GoldIceblaster"] = { mesh = "rbxassetid://6125828567", tex = "rbxassetid://6246949956", sx = 1, sy = 1, sz = 1, kind = "Gun", name = "Gold Iceblaster", rarity = "Unique", itemid = 6404165933, mk = "MeshPart", grip = {-0.00846958,-0.700001,-0.546006,1,0,0,0,0,-1,0,1,0}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["GoldIcebreaker"] = { mesh = "rbxassetid://6124173614", tex = "rbxassetid://6237993632", sx = 0.968497, sy = 0.968497, sz = 0.968497, kind = "Knife", name = "Gold Icebreaker", rarity = "Unique", itemid = 6404115112, mk = "MeshPart", grip = {0,-0.95,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["GoldSugar"] = { mesh = "rbxassetid://101086719", tex = "rbxassetid://132002664307056", sx = 0.5, sy = 0.5, sz = 0.5, kind = "Gun", name = "Gold Sugar", rarity = "Unique", itemid = 3215260149, mk = "SpecialMesh", grip = {-0.1,0.537018,0.851522,-1,0,0,0,-1,0,0,0,1}, att = "CustomAttachment", acf = {-0.0999983,0.282317,0.307193,-1,0,0,0,-0.0871315,-0.996197,0,-0.996197,0.0871315} },
    ["GoldVampiresEdge"] = { mesh = "rbxassetid://5841895234", tex = "rbxassetid://89466623295527", sx = 0.067029, sy = 0.067029, sz = 0.067029, kind = "Knife", name = "Gold Vamp's Edge", rarity = "Unique", itemid = 6084838617, mk = "MeshPart", grip = {0.0177402,-1.31739,0.0700035,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["GreenLuger"] = { mesh = "rbxassetid://95356090", tex = "rbxassetid://126534866", sx = 1.8, sy = 1.8, sz = 1.8, kind = "Gun", name = "Green Luger", rarity = "Godly", itemid = 332044679, mk = "SpecialMesh", grip = {0,-0.206,0.5,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.150001,0.0383508,0.333212,1,0,0,0,0,1,0,-1,0} },
    ["Gun1"] = { mesh = "rbxassetid://79401392", tex = "rbxassetid://79401500", sx = 1.5, sy = 1.5, sz = 1.5, kind = "Gun", name = "Cowboy", rarity = "Classic", itemid = 196752052, mk = "SpecialMesh", grip = {0,-0.65,-0.3,1,0,0,0,0,-1,0,1,0}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Hallow"] = { mesh = "rbxassetid://179155055", tex = "rbxassetid://179155105", sx = 0.55, sy = 0.55, sz = 0.555, kind = "Knife", name = "Hallow's Edge", rarity = "Godly", itemid = 531878205, mk = "SpecialMesh", grip = {0.0177402,-1.21739,0.0700035,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Hallowgun"] = { mesh = "rbxassetid://5841866437", tex = "rbxassetid://5841868338", sx = 0.0408, sy = 0.0408, sz = 0.0408, kind = "Gun", name = "Hallowgun", rarity = "Godly", itemid = 5878721461, mk = "MeshPart", grip = {-0.75,-0.450001,-0.0499973,0,0,-1,0,1,0,1,0,0}, att = "CustomAttachment", acf = {-0.224863,0.0446573,-1.97889e-06,5.96046e-07,0.996192,-0.0871878,-5.66244e-07,0.0871878,0.996192,1,-5.44407e-07,6.16056e-07} },
    ["HallowsBlade"] = { mesh = "rbxassetid://179155055", tex = "rbxassetid://1132750758", sx = 0.55, sy = 0.55, sz = 0.555, kind = "Knife", name = "Hallow's Blade", rarity = "Godly", itemid = 1132775323, mk = "SpecialMesh", grip = {0.0177402,-1.21739,0.0700035,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Hallowscythe"] = { mesh = "rbxassetid://5841877975", tex = "rbxassetid://5841879647", sx = 0.070831, sy = 0.070831, sz = 0.070831, kind = "Knife", name = "Hallowscythe", rarity = "Ancient", itemid = 5877016863, mk = "MeshPart", grip = {0.079792,-0.895706,0.676565,1,0,0,0,0.999885,0.0151922,0,-0.0151922,0.999885}, att = "CustomAttachment", acf = {0.00824374,0.05459,0.624058,-0.998682,0.0469117,0.0208489,0.0457347,0.997507,-0.0537364,-0.0233178,-0.052712,-0.998338} },
    ["Handsaw"] = { mesh = "rbxassetid://54430772", tex = "rbxassetid://54430066", sx = 0.4, sy = 0.6, sz = 0.53, kind = "Knife", name = "Handsaw", rarity = "Godly", itemid = 473572138, mk = "SpecialMesh", grip = {0,0.104716,-0.727579,-1,0,0,0,0,1,0,1,0}, att = "CustomAttachment", acf = {0.00497055,0.0763541,0.129017,-0.996987,0.0736893,0.0242452,0.0243051,-8.42811e-05,0.999705,0.0736695,0.997281,-0.001707} },
    ["Harvester"] = { mesh = "rbxassetid://7775027413", tex = "rbxassetid://7775245551", sx = 0.0507252, sy = 0.0507252, sz = 0.0507252, kind = "Gun", name = "Harvester", rarity = "Ancient", itemid = 7800847534, mk = "MeshPart", grip = {0,-0.510937,0.34054,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.129903,2.22922e-06,0.075002,2.05636e-05,-0.5,-0.866025,1,-4.04856e-05,4.71192e-05,-5.86212e-05,-0.866025,0.5}, snd = "rbxassetid://7808472682", spd = 1.4, br = 0, bg = 1, bb = 0, bw = 0.2 },
    ["Heartblade"] = { mesh = "rbxassetid://6404140078", tex = "rbxassetid://6413074818", sx = 1.10033, sy = 1.10033, sz = 1.10033, kind = "Knife", name = "Heartblade", rarity = "Godly", itemid = 6413145922, mk = "MeshPart", grip = {0.0177402,-1.41739,0.0200024,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["HeartWand"] = { mesh = "rbxassetid://77738838473091", tex = "rbxassetid://76246633927299", sx = 0.0781557, sy = 0.0781557, sz = 0.0781557, kind = "Knife", name = "Heart Wand", rarity = "Godly", itemid = 118334707962654, mk = "MeshPart", grip = {0,-0.839715,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["HeartWandChroma"] = { mesh = "rbxassetid://77738838473091", tex = "rbxassetid://78842905206144", sx = 0.0782133, sy = 0.0782133, sz = 0.0782133, kind = "Knife", name = "Heart Wand", rarity = "Godly", itemid = 78479059410850, mk = "SpecialMesh", grip = {0,-0.84,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Heat"] = { mesh = "rbxassetid://105333894", tex = "rbxassetid://105334003", sx = 0.3, sy = 0.3, sz = 0.3, kind = "Knife", name = "Heat", rarity = "Godly", itemid = 201238541, mk = "SpecialMesh", grip = {0,-1.2,0.1,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["HeatChroma"] = { mesh = "rbxassetid://105333894", tex = "rbxassetid://3171194706", sx = 0.3, sy = 0.3, sz = 0.3, kind = "Knife", name = "Heat", rarity = "Godly", itemid = 3187395238, mk = "SpecialMesh", grip = {0,-1.2,0.1,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Icebeam"] = { mesh = "rbxassetid://8310908064", tex = "rbxassetid://8231066536", sx = 1, sy = 1, sz = 1, kind = "Gun", name = "Icebeam", rarity = "Godly", itemid = 8311005531, mk = "MeshPart", grip = {0.029747,-0.599978,-0.342647,1,0,0,0,0,-1,0,1,0}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Iceblaster"] = { mesh = "rbxassetid://6125828567", tex = "rbxassetid://6120563948", sx = 1, sy = 1, sz = 1, kind = "Gun", name = "Iceblaster", rarity = "Godly", itemid = 6125814417, mk = "MeshPart", grip = {-0.00846958,-0.700001,-0.546006,1,0,0,0,0,-1,0,1,0}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Icebreaker"] = { mesh = "rbxassetid://6124173614", tex = "rbxassetid://6124173821", sx = 0.968497, sy = 0.968497, sz = 0.968497, kind = "Knife", name = "Icebreaker", rarity = "Ancient", itemid = 6125729383, mk = "MeshPart", grip = {0,-0.95,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["IceDragon"] = { mesh = "rbxassetid://165708869", tex = "rbxassetid://165708903", sx = 0.5, sy = 0.5, sz = 0.5, kind = "Knife", name = "Ice Dragon", rarity = "Godly", itemid = 585872642, mk = "SpecialMesh", grip = {0.0463572,0.0795177,1.34601,1,0,0,0,0,1,0,-1,0}, att = "CustomAttachment", acf = {-0.00895599,-0.126844,-0.154374,-0.999928,-0.00780805,0.0091104,-0.00780806,-0.153079,-0.988183,0.0091104,-0.988183,0.153007} },
    ["Iceflake"] = { mesh = "rbxassetid://8231045240", tex = "rbxassetid://8231046270", sx = 0.0675376, sy = 0.0675376, sz = 0.0675376, kind = "Knife", name = "Iceflake", rarity = "Godly", itemid = 8304818186, mk = "MeshPart", grip = {0,-1.37884,-0.128277,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["IceHammer_Ancient"] = { mesh = "rbxassetid://11848711686", tex = "rbxassetid://11850483027", sx = 0.073617, sy = 0.073617, sz = 0.073617, kind = "Knife", name = "Icecrusher", rarity = "Ancient", itemid = 11855274019, mk = "MeshPart", grip = {0,-0.446154,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["IceHammerBronze"] = { mesh = "rbxassetid://11848711686", tex = "rbxassetid://88591542566831", sx = 0.073617, sy = 0.073617, sz = 0.073617, kind = "Knife", name = "Bronze Icecrusher", rarity = "Unique", itemid = 12227148356, mk = "MeshPart", grip = {0,-0.446154,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["IceHammerGold"] = { mesh = "rbxassetid://11848711686", tex = "rbxassetid://132842079563749", sx = 0.073617, sy = 0.073617, sz = 0.073617, kind = "Knife", name = "Gold Icecrusher", rarity = "Unique", itemid = 12227137860, mk = "MeshPart", grip = {0,-0.446154,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["IceHammerRed"] = { mesh = "rbxassetid://11848711686", tex = "rbxassetid://71714696554176", sx = 0.073617, sy = 0.073617, sz = 0.073617, kind = "Knife", name = "Red Icecrusher", rarity = "Unique", itemid = 12227186408, mk = "MeshPart", grip = {0,-0.446154,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["IceHammerSilver"] = { mesh = "rbxassetid://11848711686", tex = "rbxassetid://108890976731643", sx = 0.073617, sy = 0.073617, sz = 0.073617, kind = "Knife", name = "Silver Icecrusher", rarity = "Unique", itemid = 12227142478, mk = "MeshPart", grip = {0,-0.446154,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Icepiercer"] = { mesh = "rbxassetid://11868991644", tex = "rbxassetid://11869075814", sx = 0.0547671, sy = 0.0547671, sz = 0.0547671, kind = "Gun", name = "Icepiercer", rarity = "Ancient", itemid = 11874071041, mk = "MeshPart", grip = {0,-0.533587,0.30557,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.129903,2.22922e-06,0.075002,2.05636e-05,-0.5,-0.866025,1,-4.04856e-05,4.71192e-05,-5.86212e-05,-0.866025,0.5}, snd = "rbxassetid://7808472682", spd = 1.4, br = 0, bg = 0.898039, bb = 1, bw = 0.2 },
    ["IcepiercerBronze"] = { mesh = "rbxassetid://11868991644", tex = "rbxassetid://136041212037383", sx = 0.0547671, sy = 0.0547671, sz = 0.0547671, kind = "Gun", name = "Bronze Icepiercer", rarity = "Unique", itemid = 12226920195, mk = "MeshPart", grip = {0,-0.533587,0.30557,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.129903,2.22922e-06,0.075002,2.05636e-05,-0.5,-0.866025,1,-4.04856e-05,4.71192e-05,-5.86212e-05,-0.866025,0.5}, snd = "rbxassetid://7808472682", spd = 1.4, br = 0.844236, bg = 0.366995, bb = 0.0916762, bw = 0.2 },
    ["IcepiercerGold"] = { mesh = "rbxassetid://11868991644", tex = "rbxassetid://89221956008018", sx = 0.0547671, sy = 0.0547671, sz = 0.0547671, kind = "Gun", name = "Gold Icepiercer", rarity = "Unique", itemid = 12226688172, mk = "MeshPart", grip = {0,-0.533587,0.30557,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.129903,2.22922e-06,0.075002,2.05636e-05,-0.5,-0.866025,1,-4.04856e-05,4.71192e-05,-5.86212e-05,-0.866025,0.5}, snd = "rbxassetid://7808472682", spd = 1.4, br = 1, bg = 0.846952, bb = 0.292454, bw = 0.2 },
    ["IcepiercerRed"] = { mesh = "rbxassetid://11868991644", tex = "rbxassetid://12196203001", sx = 0.0547671, sy = 0.0547671, sz = 0.0547671, kind = "Gun", name = "Red Icepiercer", rarity = "Unique", itemid = 12227133450, mk = "MeshPart", grip = {0,-0.533587,0.30557,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.129903,2.22922e-06,0.075002,2.05636e-05,-0.5,-0.866025,1,-4.04856e-05,4.71192e-05,-5.86212e-05,-0.866025,0.5}, snd = "rbxassetid://7808472682", spd = 1.4, br = 1, bg = 0, bb = 0, bw = 0.2 },
    ["IcepiercerSilver"] = { mesh = "rbxassetid://11868991644", tex = "rbxassetid://122077395445706", sx = 0.0547671, sy = 0.0547671, sz = 0.0547671, kind = "Gun", name = "Silver Icepiercer", rarity = "Unique", itemid = 12226843957, mk = "MeshPart", grip = {0,-0.533587,0.30557,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.129903,2.22922e-06,0.075002,2.05636e-05,-0.5,-0.866025,1,-4.04856e-05,4.71192e-05,-5.86212e-05,-0.866025,0.5}, snd = "rbxassetid://7808472682", spd = 1.4, br = 0.827451, bg = 0.835294, bb = 0.835294, bw = 0.2 },
    ["IceShard"] = { mesh = "rbxassetid://188539751", tex = "rbxassetid://188539820", sx = 1, sy = 1, sz = 1, kind = "Knife", name = "Ice Shard", rarity = "Godly", itemid = 1268710824, mk = "SpecialMesh", grip = {0.0407002,0.133125,1.12955,1,0,0,0,0,1,0,-1,0}, att = "CustomAttachment", acf = {-0.00999929,-0.137043,-0.176407,0.997816,-0.0657253,-0.00656065,0.000875115,-0.0861623,0.996281,-0.0660461,-0.994111,-0.0859166} },
    ["Icewing"] = { mesh = "rbxassetid://3183449780", tex = "rbxassetid://2279588369", sx = 0.085, sy = 0.085, sz = 0.085, kind = "Knife", name = "Icewing", rarity = "Ancient", itemid = 3183085102, mk = "SpecialMesh", grip = {0.0962919,-0.656312,0.180963,0.999517,-0.00434376,-0.0307792,-0.0060457,0.944113,-0.329567,0.0304906,0.329593,0.943631}, att = "CustomAttachment", acf = {0.00309754,-0.00952182,0.205912,-0.999764,0.0167396,0.013862,0.0203675,0.944196,0.328755,-0.00758521,0.328959,-0.944314} },
    ["Jinglegun"] = { mesh = "rbxassetid://6125843704", tex = "rbxassetid://6125843755", sx = 1, sy = 1, sz = 1, kind = "Gun", name = "Jinglegun", rarity = "Godly", itemid = 6125742758, mk = "MeshPart", grip = {1.90735e-06,-0.55,-0.600001,1,0,0,0,0,-1,0,1,0}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Knife1"] = { mesh = "rbxassetid://22771612", tex = "rbxassetid://22771560", sx = 0.15, sy = 0.15, sz = 0.15, kind = "Knife", name = "Splitter", rarity = "Classic", itemid = 473574001, mk = "SpecialMesh", grip = {0,0,-0.9,0,0,1,1,0,0,0,1,0}, att = "CustomAttachment", acf = {0.0173359,0.0196896,0.319081,-0.00758743,-0.0867671,-0.9962,-0.996192,0.0871843,-6.20866e-06,0.0868535,0.992406,-0.0870982} },
    ["Laser"] = { mesh = "rbxassetid://130099641", tex = "rbxassetid://209727730", sx = 0.5, sy = 0.5, sz = 0.5, kind = "Gun", name = "Laser", rarity = "Godly", itemid = 238546983, mk = "SpecialMesh", grip = {0,-0.1,0.75,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["LaserChroma"] = { mesh = "rbxassetid://130099641", tex = "", sx = 0.5, sy = 0.5, sz = 0.5, kind = "Gun", name = "Laser", rarity = "Godly", itemid = 3187395952, mk = "SpecialMesh", grip = {0,-0.1,0.75,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Lightbringer"] = { mesh = "rbxassetid://4730813852", tex = "rbxassetid://4728487789", sx = 0.0392784, sy = 0.0392784, sz = 0.0392784, kind = "Gun", name = "Lightbringer", rarity = "Godly", itemid = 4749070432, mk = "MeshPart", grip = {-3.58615e-06,-0.606,0.7,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {5.49779e-15,-0.186602,0.123206,1,0,0,0,0.173624,0.984812,0,-0.984812,0.173624} },
    ["Logchopper"] = { mesh = "rbxassetid://4535643726", tex = "rbxassetid://4535641077", sx = 1, sy = 1, sz = 1, kind = "Knife", name = "Logchopper", rarity = "Ancient", itemid = 4535644282, mk = "MeshPart", grip = {0.00589465,-0.824661,0.35,0.999957,-0.0065604,0.0065604,0.0065604,0.999978,2.15199e-05,-0.0065604,2.15199e-05,0.999978}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["LogchopperBlue"] = { mesh = "rbxassetid://4535643726", tex = "rbxassetid://90990239556011", sx = 1, sy = 1, sz = 1, kind = "Knife", name = "Blue Logchopper", rarity = "Unique", itemid = 4753353471, mk = "MeshPart", grip = {0.00589465,-0.824661,0.35,0.999957,-0.0065604,0.0065604,0.0065604,0.999978,2.15199e-05,-0.0065604,2.15199e-05,0.999978}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["LogchopperBronze"] = { mesh = "rbxassetid://4535643726", tex = "rbxassetid://127121771510597", sx = 1, sy = 1, sz = 1, kind = "Knife", name = "Bronze Logchopper", rarity = "Unique", itemid = 4753354123, mk = "MeshPart", grip = {0.00589465,-0.824661,0.35,0.999957,-0.0065604,0.0065604,0.0065604,0.999978,2.15199e-05,-0.0065604,2.15199e-05,0.999978}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["LogchopperGold"] = { mesh = "rbxassetid://4535643726", tex = "rbxassetid://112033796594911", sx = 1, sy = 1, sz = 1, kind = "Knife", name = "Gold Logchopper", rarity = "Unique", itemid = 4753354638, mk = "MeshPart", grip = {0.00589465,-0.824661,0.35,0.999957,-0.0065604,0.0065604,0.0065604,0.999978,2.15199e-05,-0.0065604,2.15199e-05,0.999978}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["LogchopperSilver"] = { mesh = "rbxassetid://4535643726", tex = "rbxassetid://89600238306839", sx = 1, sy = 1, sz = 1, kind = "Knife", name = "Silver Logchopper", rarity = "Unique", itemid = 4753352581, mk = "MeshPart", grip = {0.00589465,-0.824661,0.35,0.999957,-0.0065604,0.0065604,0.0065604,0.999978,2.15199e-05,-0.0065604,2.15199e-05,0.999978}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Luger"] = { mesh = "rbxassetid://95356090", tex = "rbxassetid://126534866", sx = 1.8, sy = 1.8, sz = 1.8, kind = "Gun", name = "Luger", rarity = "Godly", itemid = 198042673, mk = "SpecialMesh", grip = {0,-0.206,0.5,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.150001,0.0383508,0.333212,1,0,0,0,0,1,0,-1,0} },
    ["Lugercane"] = { mesh = "rbxassetid://95356090", tex = "rbxassetid://4535479829", sx = 1.8, sy = 1.8, sz = 1.8, kind = "Gun", name = "Lugercane", rarity = "Godly", itemid = 4535482609, mk = "SpecialMesh", grip = {0,-0.206,0.5,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.150001,0.0383508,0.333212,1,0,0,0,0,1,0,-1,0} },
    ["LugerChroma"] = { mesh = "rbxassetid://95356090", tex = "", sx = 1.8, sy = 1.8, sz = 1.8, kind = "Gun", name = "Luger", rarity = "Godly", itemid = 3187395551, mk = "SpecialMesh", grip = {0,-0.206,0.5,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.150001,0.0383508,0.333212,1,0,0,0,0,1,0,-1,0} },
    ["Makeshift"] = { mesh = "rbxassetid://11158364935", tex = "rbxassetid://11274360089", sx = 0.0546193, sy = 0.0546193, sz = 0.0546193, kind = "Gun", name = "Makeshift", rarity = "Godly", itemid = 11229837140, mk = "MeshPart", grip = {7.62939e-06,-0.127979,0.994688,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["Minty"] = { mesh = "rbxassetid://4528424409", tex = "rbxassetid://4528424475", sx = 1.11905, sy = 1.11905, sz = 1.11905, kind = "Gun", name = "Minty", rarity = "Godly", itemid = 4535408229, mk = "MeshPart", grip = {0.0177417,0.282615,0.770003,-1,0,0,0,-1,0,0,0,1}, att = "CustomAttachment", acf = {-0.0500001,-0.0725527,0.239245,-1,0,0,0,0,-1,0,-1,0} },
    ["MintyBlue"] = { mesh = "rbxassetid://4528424409", tex = "rbxassetid://83313292518621", sx = 1.11905, sy = 1.11905, sz = 1.11905, kind = "Gun", name = "Blue Minty", rarity = "Unique", itemid = 4753347062, mk = "MeshPart", grip = {0.0177417,0.282615,0.770003,-1,0,0,0,-1,0,0,0,1}, att = "CustomAttachment", acf = {-0.0500001,-0.0725527,0.239245,-1,0,0,0,0,-1,0,-1,0} },
    ["MintyBronze"] = { mesh = "rbxassetid://4528424409", tex = "rbxassetid://108884241261095", sx = 1.11905, sy = 1.11905, sz = 1.11905, kind = "Gun", name = "Bronze Minty", rarity = "Unique", itemid = 4753348263, mk = "MeshPart", grip = {0.0177417,0.282615,0.770003,-1,0,0,0,-1,0,0,0,1}, att = "CustomAttachment", acf = {-0.0500001,-0.0725527,0.239245,-1,0,0,0,0,-1,0,-1,0} },
    ["MintyGold"] = { mesh = "rbxassetid://4528424409", tex = "rbxassetid://133580134365239", sx = 1.11905, sy = 1.11905, sz = 1.11905, kind = "Gun", name = "Gold Minty", rarity = "Unique", itemid = 4753347636, mk = "MeshPart", grip = {0.0177417,0.282615,0.770003,-1,0,0,0,-1,0,0,0,1}, att = "CustomAttachment", acf = {-0.0500001,-0.0725527,0.239245,-1,0,0,0,0,-1,0,-1,0} },
    ["MintySilver"] = { mesh = "rbxassetid://4528424409", tex = "rbxassetid://90324993702879", sx = 1.11905, sy = 1.11905, sz = 1.11905, kind = "Gun", name = "Silver Minty", rarity = "Unique", itemid = 4753346087, mk = "MeshPart", grip = {0.0177417,0.282615,0.770003,-1,0,0,0,-1,0,0,0,1}, att = "CustomAttachment", acf = {-0.0500001,-0.0725527,0.239245,-1,0,0,0,0,-1,0,-1,0} },
    ["Nebula"] = { mesh = "rbxassetid://6596839942", tex = "rbxassetid://6256756879", sx = 1.15222, sy = 1.15222, sz = 1.15222, kind = "Knife", name = "Nebula", rarity = "Godly", itemid = 6598123521, mk = "MeshPart", grip = {9.53674e-07,-1.55,0,-1,0,0,0,1,0,0,0,-1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Nightblade"] = { mesh = "rbxassetid://103838505", tex = "rbxassetid://103838996", sx = 0.7, sy = 0.45, sz = 0.5, kind = "Knife", name = "Nightblade", rarity = "Godly", itemid = 475478854, mk = "SpecialMesh", grip = {0.0234361,-1.24887,0.06,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.00606721,0.15099,0.0465335,0.999992,0.00281926,-0.00271514,-0.00304504,0.996195,-0.0870984,0.00245925,0.087106,0.996196} },
    ["NikKnife"] = { mesh = "rbxassetid://305826272", tex = "rbxassetid://2533345412", sx = 1, sy = 1, sz = 1, kind = "Knife", name = "Nik's Scythe", rarity = "Ancient", itemid = 2533351841, mk = "SpecialMesh", grip = {0,-0.482422,0.319824,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Ocean_G"] = { mesh = "rbxassetid://13928587755", tex = "rbxassetid://13928590054", sx = 0.0489149, sy = 0.0489149, sz = 0.0489149, kind = "Gun", name = "Ocean", rarity = "Godly", itemid = 13945898892, mk = "MeshPart", grip = {4.76837e-07,-0.313025,0.724285,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["OrangeSeer"] = { mesh = "rbxassetid://156092238", tex = "rbxassetid://3184063179", sx = 0.7, sy = 0.91, sz = 1, kind = "Knife", name = "Orange Seer", rarity = "Godly", itemid = 3184124504, mk = "SpecialMesh", grip = {0.061,-1,0.2,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Pearl_G"] = { mesh = "rbxassetid://18280804203", tex = "rbxassetid://18280805635", sx = 0.0430963, sy = 0.0430963, sz = 0.0430963, kind = "Gun", name = "Pearlshine", rarity = "Godly", itemid = 18322646152, mk = "MeshPart", grip = {0,-0.245422,0.622181,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["Pearl_K"] = { mesh = "rbxassetid://18276861801", tex = "rbxassetid://18276866373", sx = 0.0697198, sy = 0.0697198, sz = 0.0697198, kind = "Knife", name = "Pearl", rarity = "Godly", itemid = 18322621319, mk = "MeshPart", grip = {0,-1.08937,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Peppermint"] = { mesh = "rbxassetid://6085025295", tex = "rbxassetid://6074789360", sx = 0.05928, sy = 0.05928, sz = 0.05928, kind = "Knife", name = "Peppermint", rarity = "Godly", itemid = 6085035357, mk = "MeshPart", grip = {2.38419e-07,-1.25,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Phantom2022"] = { mesh = "rbxassetid://11158775938", tex = "rbxassetid://11158776140", sx = 0.0689691, sy = 0.0689691, sz = 0.0689691, kind = "Knife", name = "Phantom", rarity = "Godly", itemid = 11229732037, mk = "MeshPart", grip = {0,-1,-0.1,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Phaser"] = { mesh = "rbxassetid://69486593", tex = "rbxassetid://69486519", sx = 0.8, sy = 0.8, sz = 0.8, kind = "Gun", name = "Phaser", rarity = "Classic", itemid = 196752144, mk = "SpecialMesh", grip = {0,-0.65,-0.3,1,0,0,0,0,-1,0,1,0}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Pixel"] = { mesh = "rbxassetid://361629844", tex = "rbxassetid://361630114", sx = 2, sy = 3, sz = 3, kind = "Knife", name = "Pixel", rarity = "Godly", itemid = 473573054, mk = "SpecialMesh", grip = {0.0409632,0.0228622,1.10536,1,0,0,0,0,1,0,-1,0}, att = "CustomAttachment", acf = {-0.00634003,0.0351667,-0.220734,0.998168,-0.0604927,-0.000748175,0.0060784,0.0879775,0.996104,-0.0601912,-0.994284,0.0881841}, snd = "rbxassetid://12222208" },
    ["Plasmabeam"] = { mesh = "rbxassetid://9702755186", tex = "rbxassetid://10015208201", sx = 0.0435385, sy = 0.0435385, sz = 0.0435385, kind = "Gun", name = "Plasmabeam", rarity = "Godly", itemid = 10014717343, mk = "MeshPart", grip = {4.76837e-07,-0.366637,0.688645,1,0,0,0,0.999392,0.0348688,0,-0.0348688,0.999392}, att = "CustomAttachment", acf = {0.0642943,0.056468,0.191866,1,0,0,0,0.292319,0.956321,0,-0.956321,0.292319} },
    ["Plasmablade"] = { mesh = "rbxassetid://9702732853", tex = "rbxassetid://10015130416", sx = 0.00161661, sy = 0.00161661, sz = 0.00161661, kind = "Knife", name = "Plasmablade", rarity = "Godly", itemid = 10014680882, mk = "MeshPart", grip = {0.00261497,-1.25,0.0499308,0.998632,0,0.0522932,0,1,0,-0.0522932,0,0.998632}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Prismatic"] = { mesh = "rbxassetid://5355753728", tex = "rbxassetid://5355747943", sx = 0.0654659, sy = 0.0654659, sz = 0.0654659, kind = "Knife", name = "Prismatic", rarity = "Godly", itemid = 5360359935, mk = "MeshPart", grip = {-1.4117e-06,-1.2,-1.49012e-08,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Pumpking"] = { mesh = "rbxassetid://94840342", tex = "rbxassetid://1133078553", sx = 0.45, sy = 0.45, sz = 0.45, kind = "Knife", name = "Pumpking", rarity = "Godly", itemid = 1138143590, mk = "SpecialMesh", grip = {0,-1.48171,0.0448484,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["PurpleSeer"] = { mesh = "rbxassetid://156092238", tex = "rbxassetid://3184063317", sx = 0.7, sy = 0.91, sz = 1, kind = "Knife", name = "Purple Seer", rarity = "Godly", itemid = 3184125244, mk = "SpecialMesh", grip = {0.061,-1,0.2,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Rainbow_G"] = { mesh = "rbxassetid://12921221200", tex = "rbxassetid://12921231088", sx = 0.0518927, sy = 0.0518927, sz = 0.0518927, kind = "Gun", name = "Rainbow Gun", rarity = "Godly", itemid = 12966354606, mk = "MeshPart", grip = {4.76837e-07,-0.313025,0.724285,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["Rainbow_K"] = { mesh = "rbxassetid://12921240966", tex = "rbxassetid://12921241867", sx = 0.065222, sy = 0.065222, sz = 0.065222, kind = "Knife", name = "Rainbow", rarity = "Godly", itemid = 12966184630, mk = "MeshPart", grip = {0,-1.18239,-0.0377426,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Raygun"] = { mesh = "rbxassetid://115447220952926", tex = "rbxassetid://127881437685243", sx = 0.0471077, sy = 0.0471077, sz = 0.0471077, kind = "Gun", name = "Raygun", rarity = "Godly", itemid = 139431943195380, mk = "MeshPart", grip = {2.86102e-06,-0.324906,0.504986,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763}, snd = "rbxassetid://76985543647435", spd = 1.4, br = 0, bg = 1, bb = 0, bw = 0.2 },
    ["RaygunBronze"] = { mesh = "rbxassetid://115447220952926", tex = "rbxassetid://95710988105793", sx = 0.0471077, sy = 0.0471077, sz = 0.0471077, kind = "Gun", name = "Bronze Raygun", rarity = "Unique", itemid = 139431943195380, mk = "MeshPart", grip = {2.86102e-06,-0.324906,0.504986,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763}, snd = "rbxassetid://76985543647435", spd = 1.4, br = 1, bg = 0.392157, bb = 0, bw = 0.2 },
    ["RaygunChroma"] = { mesh = "rbxassetid://115447220952926", tex = "rbxassetid://127881437685243", sx = 0.047203, sy = 0.047203, sz = 0.047203, kind = "Gun", name = "Raygun", rarity = "Godly", itemid = 139431943195380, mk = "SpecialMesh", grip = {2.86102e-06,-0.324906,0.504986,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763}, snd = "rbxassetid://76985543647435", spd = 1.6, br = 1, bg = 0, bb = 0.0156863, bw = 0.2 },
    ["RaygunGold"] = { mesh = "rbxassetid://115447220952926", tex = "rbxassetid://77180826972361", sx = 0.0471077, sy = 0.0471077, sz = 0.0471077, kind = "Gun", name = "Gold Raygun", rarity = "Unique", itemid = 139431943195380, mk = "MeshPart", grip = {2.86102e-06,-0.324906,0.504986,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763}, snd = "rbxassetid://76985543647435", spd = 1.4, br = 1, bg = 0.823529, bb = 0.156863, bw = 0.2 },
    ["RaygunRed"] = { mesh = "rbxassetid://115447220952926", tex = "rbxassetid://140527708015963", sx = 0.0471077, sy = 0.0471077, sz = 0.0471077, kind = "Gun", name = "Red Raygun", rarity = "Unique", itemid = 132354489228618, mk = "MeshPart", grip = {2.86102e-06,-0.324906,0.504986,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763}, snd = "rbxassetid://76985543647435", spd = 1.4, br = 1, bg = 0, bb = 0, bw = 0.2 },
    ["RaygunSilver"] = { mesh = "rbxassetid://115447220952926", tex = "rbxassetid://138772116957894", sx = 0.0471077, sy = 0.0471077, sz = 0.0471077, kind = "Gun", name = "Silver Raygun", rarity = "Unique", itemid = 139431943195380, mk = "MeshPart", grip = {2.86102e-06,-0.324906,0.504986,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763}, snd = "rbxassetid://76985543647435", spd = 1.4, br = 0.784314, bg = 0.784314, bb = 1, bw = 0.2 },
    ["Reaver_Ancient"] = { mesh = "rbxassetid://7774148738", tex = "rbxassetid://93300711960239", sx = 0.272558, sy = 0.272558, sz = 0.272558, kind = "Knife", name = "Reaver", rarity = "Ancient", itemid = 7791640819, mk = "MeshPart", grip = {0,0,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["RedHallow"] = { mesh = "rbxassetid://179155055", tex = "rbxassetid://127350385960219", sx = 0.57, sy = 0.57, sz = 0.57, kind = "Knife", name = "Red Hallow", rarity = "Unique", itemid = 2511343130, mk = "SpecialMesh", grip = {0,-0.953644,0.0308308,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["RedIceblaster"] = { mesh = "rbxassetid://6125828567", tex = "rbxassetid://6246951385", sx = 1, sy = 1, sz = 1, kind = "Gun", name = "Red Iceblaster", rarity = "Unique", itemid = 6404168049, mk = "MeshPart", grip = {-0.00846958,-0.700001,-0.546006,1,0,0,0,0,-1,0,1,0}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["RedIcebreaker"] = { mesh = "rbxassetid://6124173614", tex = "rbxassetid://6237994207", sx = 0.968497, sy = 0.968497, sz = 0.968497, kind = "Knife", name = "Red Icebreaker", rarity = "Unique", itemid = 6404129111, mk = "MeshPart", grip = {0,-0.95,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["RedLuger"] = { mesh = "rbxassetid://95356090", tex = "rbxassetid://126534866", sx = 1.8, sy = 1.8, sz = 1.8, kind = "Gun", name = "Red Luger", rarity = "Godly", itemid = 332044583, mk = "SpecialMesh", grip = {0,-0.206,0.5,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.150001,0.0383508,0.333212,1,0,0,0,0,1,0,-1,0} },
    ["RedSeer"] = { mesh = "rbxassetid://156092238", tex = "rbxassetid://3184063443", sx = 0.7, sy = 0.91, sz = 1, kind = "Knife", name = "Red Seer", rarity = "Godly", itemid = 3184122829, mk = "SpecialMesh", grip = {0.061,-1,0.2,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Sakura_K"] = { mesh = "rbxassetid://12307707430", tex = "rbxassetid://12307707797", sx = 0.0741183, sy = 0.0741183, sz = 0.0741183, kind = "Knife", name = "Sakura", rarity = "Godly", itemid = 12339366064, mk = "MeshPart", grip = {0.00698853,-1.25001,-0.0497513,0.997562,0,-0.0697919,0,1,0,0.0697919,0,0.997562}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Saw"] = { mesh = "rbxassetid://168119698", tex = "rbxassetid://168119736", sx = 0.5, sy = 0.5, sz = 0.55, kind = "Knife", name = "Saw", rarity = "Godly", itemid = 235381341, mk = "SpecialMesh", grip = {-0.1,-1.1,0.2,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SawChroma"] = { mesh = "rbxassetid://168119698", tex = "rbxassetid://3171086347", sx = 0.5, sy = 0.5, sz = 0.55, kind = "Knife", name = "Saw", rarity = "Godly", itemid = 3187392992, mk = "SpecialMesh", grip = {-0.1,-1.1,0.2,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Scythe"] = { mesh = "rbxassetid://305826272", tex = "rbxassetid://2511673515", sx = 1, sy = 1, sz = 1, kind = "Knife", name = "Batwing", rarity = "Ancient", itemid = 2511791893, mk = "SpecialMesh", grip = {0,-0.851566,0.310403,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SeerChroma"] = { mesh = "rbxassetid://156092238", tex = "rbxassetid://3184059718", sx = 0.7, sy = 0.91, sz = 1, kind = "Knife", name = "Seer", rarity = "Godly", itemid = 3184125538, mk = "SpecialMesh", grip = {0.061,-1,0.2,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["ShadowKnife"] = { mesh = "rbxassetid://86297695", tex = "rbxassetid://86290910", sx = 0.4, sy = 0.2, sz = 0.25, kind = "Knife", name = "Shadow", rarity = "Classic", itemid = 474030882, mk = "SpecialMesh", grip = {0,0,-0.9,0,0,1,1,0,0,0,1,0}, att = "CustomAttachment", acf = {0.0174751,0.00359154,0.110369,-5.96046e-07,0.0871879,0.996192,1,6.16056e-07,5.44407e-07,-5.66244e-07,0.996192,-0.0871879} },
    ["Shark"] = { mesh = "rbxassetid://118269783", tex = "rbxassetid://203858007", sx = 0.3, sy = 0.43, sz = 0.4, kind = "Gun", name = "Shark", rarity = "Godly", itemid = 203858533, mk = "SpecialMesh", grip = {0,-0.5,0.33,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.150001,-0.243558,0.230608,1,0,0,0,0,1,0,-1,0} },
    ["SharkChroma"] = { mesh = "rbxassetid://118269783", tex = "rbxassetid://3171214838", sx = 0.3, sy = 0.43, sz = 0.4, kind = "Gun", name = "Shark", rarity = "Godly", itemid = 3187395738, mk = "SpecialMesh", grip = {0,-0.5,0.33,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.150001,-0.243558,0.230608,1,0,0,0,0,1,0,-1,0} },
    ["SharkSeeker"] = { mesh = "rbxassetid://6967743598", tex = "rbxassetid://116456411083958", sx = 0.747508, sy = 0.747508, sz = 0.747508, kind = "Gun", name = "SharkSeeker", rarity = "Unique", itemid = 6967771328, mk = "MeshPart", grip = {0.100067,-0.460144,-0.500244,1,0,0,0,0,-1,0,1,0}, att = "CustomAttachment", acf = {0.150013,-0.132543,-0.259675,1,-9.02003e-06,-8.58495e-05,-9.02003e-06,0.978163,-0.207842,8.58495e-05,0.207842,0.978163} },
    ["SilverCandy"] = { mesh = "rbxassetid://19040337", tex = "rbxassetid://121270219768463", sx = 1.1, sy = 1.4, sz = 1.1, kind = "Knife", name = "Silver Candy", rarity = "Unique", itemid = 1520190188, mk = "SpecialMesh", grip = {0.0770696,0.794289,0,-4.98295e-05,1.04494e-06,1,-0.0418635,-0.999123,-1.04494e-06,0.999123,-0.0418635,4.98891e-05}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SilverHallow"] = { mesh = "rbxassetid://179155055", tex = "rbxassetid://89776718839618", sx = 0.57, sy = 0.57, sz = 0.57, kind = "Knife", name = "Silver Hallow", rarity = "Unique", itemid = 2511341094, mk = "SpecialMesh", grip = {0,-0.953644,0.0308308,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SilverHarvester"] = { mesh = "rbxassetid://7775027413", tex = "rbxassetid://135754701701228", sx = 0.0507252, sy = 0.0507252, sz = 0.0507252, kind = "Gun", name = "Silver Harvester", rarity = "Unique", itemid = 8194217388, mk = "MeshPart", grip = {0,-0.510937,0.34054,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0.129903,2.22922e-06,0.075002,2.05636e-05,-0.5,-0.866025,1,-4.04856e-05,4.71192e-05,-5.86212e-05,-0.866025,0.5}, snd = "rbxassetid://7808472682", spd = 1.4, br = 0.754406, bg = 0.756634, bb = 0.717739, bw = 0.2 },
    ["SilverIceblaster"] = { mesh = "rbxassetid://6125828567", tex = "rbxassetid://6246950589", sx = 1, sy = 1, sz = 1, kind = "Gun", name = "Silver Iceblaster", rarity = "Unique", itemid = 6404166698, mk = "MeshPart", grip = {-0.00846958,-0.700001,-0.546006,1,0,0,0,0,-1,0,1,0}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SilverIcebreaker"] = { mesh = "rbxassetid://6124173614", tex = "rbxassetid://6237992602", sx = 0.968497, sy = 0.968497, sz = 0.968497, kind = "Knife", name = "Silver Icebreaker", rarity = "Unique", itemid = 6404126280, mk = "MeshPart", grip = {0,-0.95,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SilverSugar"] = { mesh = "rbxassetid://101086719", tex = "rbxassetid://94596753362122", sx = 0.5, sy = 0.5, sz = 0.5, kind = "Gun", name = "Silver Sugar", rarity = "Unique", itemid = 3215261680, mk = "SpecialMesh", grip = {-0.1,0.537018,0.851522,-1,0,0,0,-1,0,0,0,1}, att = "CustomAttachment", acf = {-0.0999983,0.282317,0.307193,-1,0,0,0,-0.0871315,-0.996197,0,-0.996197,0.0871315} },
    ["SilverVampiresEdge"] = { mesh = "rbxassetid://5841895234", tex = "rbxassetid://93427229045342", sx = 0.067029, sy = 0.067029, sz = 0.067029, kind = "Knife", name = "Silver Vamp's Edge", rarity = "Unique", itemid = 6084840560, mk = "MeshPart", grip = {0.0177402,-1.31739,0.0700035,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Slasher"] = { mesh = "rbxassetid://283709822", tex = "rbxassetid://313894904", sx = 0.45, sy = 0.45, sz = 0.45, kind = "Knife", name = "Slasher", rarity = "Godly", itemid = 315506122, mk = "SpecialMesh", grip = {0,-1.1,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SlasherChroma"] = { mesh = "rbxassetid://283709822", tex = "rbxassetid://3171107559", sx = 0.45, sy = 0.45, sz = 0.45, kind = "Knife", name = "Slasher", rarity = "Godly", itemid = 3187393285, mk = "SpecialMesh", grip = {0,-1.1,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Snowcannon"] = { mesh = "rbxassetid://99836890880541", tex = "rbxassetid://122392330922281", sx = 0.0499913, sy = 0.0499913, sz = 0.0499913, kind = "Gun", name = "Snowcannon", rarity = "Godly", itemid = 129186939023729, mk = "MeshPart", grip = {0,-0.0631877,0.533081,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,0,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763}, snd = "rbxassetid://138706272607549", spd = 1.4, br = 1, bg = 1, bb = 1, bw = 0.5 },
    ["SnowcannonChroma"] = { mesh = "rbxassetid://99836890880541", tex = "rbxassetid://122392330922281", sx = 0.0496382, sy = 0.0496382, sz = 0.0496382, kind = "Gun", name = "Snowcannon", rarity = "Godly", itemid = 129186939023729, mk = "SpecialMesh", grip = {0,-0.0631877,0.533081,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.251504,0.113062,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763}, snd = "rbxassetid://138706272607549", spd = 1.4, br = 1, bg = 0, bb = 0.0156863, bw = 0.5 },
    ["SnowDagger"] = { mesh = "rbxassetid://140633396635861", tex = "rbxassetid://77812964601215", sx = 0.0598018, sy = 0.0598018, sz = 0.0598018, kind = "Knife", name = "Snow Dagger", rarity = "Godly", itemid = 95328449981238, mk = "MeshPart", grip = {0,-0.811623,-0.0925598,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SnowDaggerChroma"] = { mesh = "rbxassetid://140633396635861", tex = "rbxassetid://77812964601215", sx = 0.0597824, sy = 0.0597823, sz = 0.0597824, kind = "Knife", name = "Snow Dagger", rarity = "Godly", itemid = 95328449981238, mk = "SpecialMesh", grip = {0,-0.812,-0.093,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Snowflake"] = { mesh = "rbxassetid://582120569", tex = "rbxassetid://582120836", sx = 0.3, sy = 0.5, sz = 0.5, kind = "Knife", name = "Snowflake", rarity = "Godly", itemid = 1268932977, mk = "SpecialMesh", grip = {-0.0485067,-1.32605,-0.140247,-0.998247,0,-0.059191,0,1,0,0.059191,0,-0.998247}, att = "CustomAttachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1}, snd = "rbxassetid://12222208" },
    ["Snowstorm"] = { mesh = "rbxassetid://86944837615327", tex = "rbxassetid://84853425379784", sx = 0.07704, sy = 0.07704, sz = 0.07704, kind = "Knife", name = "Snowstorm", rarity = "Godly", itemid = 70973050894155, mk = "MeshPart", grip = {0,-1.24664,-0.20897,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SnowstormChroma"] = { mesh = "rbxassetid://86944837615327", tex = "rbxassetid://86253759560362", sx = 0.0770485, sy = 0.0770485, sz = 0.0770485, kind = "Knife", name = "Snowstorm", rarity = "Godly", itemid = 70973050894155, mk = "SpecialMesh", grip = {0,-1.247,-0.209,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Sorry"] = { mesh = "rbxassetid://121944778", tex = "rbxassetid://162016526", sx = 1, sy = 1, sz = 1, kind = "Knife", name = "Corrupt", rarity = "Unique", itemid = 197879343, mk = "SpecialMesh", grip = {0,-1,-0.1,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Spectre2022"] = { mesh = "rbxassetid://11165536294", tex = "rbxassetid://11165715120", sx = 0.0519647, sy = 0.0519647, sz = 0.0519647, kind = "Gun", name = "Spectre", rarity = "Godly", itemid = 11229779932, mk = "MeshPart", grip = {-9.53674e-07,-0.400002,0.85001,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Spider"] = { mesh = "rbxassetid://302165984", tex = "rbxassetid://315122091", sx = 0.55, sy = 0.57, sz = 0.52, kind = "Knife", name = "Spider", rarity = "Godly", itemid = 473571549, mk = "SpecialMesh", grip = {0.025,0,1.23,1,0,0,0,0,1,0,-1,0}, att = "CustomAttachment", acf = {-0.00147438,0.0873165,-0.121957,0.998168,-0.0604927,-0.000748175,0.0060784,0.0879775,0.996104,-0.0601912,-0.994284,0.0881841} },
    ["Sugar"] = { mesh = "rbxassetid://101086719", tex = "rbxassetid://101086650", sx = 0.5, sy = 0.5, sz = 0.5, kind = "Gun", name = "Sugar", rarity = "Godly", itemid = 332848695, mk = "SpecialMesh", grip = {-0.1,0.537018,0.851522,-1,0,0,0,-1,0,0,0,1}, att = "CustomAttachment", acf = {-0.0999983,0.282317,0.307193,-1,0,0,0,-0.0871315,-0.996197,0,-0.996197,0.0871315} },
    ["SunsetGun"] = { mesh = "rbxassetid://109742397574153", tex = "rbxassetid://71731808219690", sx = 0.045846, sy = 0.045846, sz = 0.045846, kind = "Gun", name = "Sunrise", rarity = "Godly", itemid = 129480661108374, mk = "SpecialMesh", grip = {0,-0.312398,0.598953,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SunsetGunChroma"] = { mesh = "rbxassetid://109742397574153", tex = "rbxassetid://71731808219690", sx = 0.045846, sy = 0.045846, sz = 0.045846, kind = "Gun", name = "Sunrise", rarity = "Godly", itemid = 129480661108374, mk = "SpecialMesh", grip = {0,-0.312398,0.598953,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SunsetKnife"] = { mesh = "rbxassetid://137082284051764", tex = "rbxassetid://93782017269677", sx = 0.0739118, sy = 0.0739118, sz = 0.0739118, kind = "Knife", name = "Sunset", rarity = "Godly", itemid = 103526268515240, mk = "SpecialMesh", grip = {0,-1.19981,-0.0379448,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SunsetKnifeChroma"] = { mesh = "rbxassetid://137082284051764", tex = "rbxassetid://93782017269677", sx = 0.074, sy = 0.074, sz = 0.074, kind = "Knife", name = "Sunset", rarity = "Godly", itemid = 103526268515240, mk = "SpecialMesh", grip = {0,-1.19981,-0.0379448,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Sweet"] = { mesh = "rbxassetid://88250692342609", tex = "rbxassetid://75844398224824", sx = 0.0690688, sy = 0.0690688, sz = 0.0690688, kind = "Knife", name = "Sweet", rarity = "Godly", itemid = 126937716954396, mk = "MeshPart", grip = {0,-1,-0.0851784,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SweetChroma"] = { mesh = "rbxassetid://88250692342609", tex = "rbxassetid://120707737118924", sx = 0.0691317, sy = 0.0691317, sz = 0.0691317, kind = "Knife", name = "Sweet", rarity = "Godly", itemid = 126937716954396, mk = "SpecialMesh", grip = {0,-1,-0.0851784,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SwirlyAxe"] = { mesh = "rbxassetid://8293463844", tex = "rbxassetid://8293464070", sx = 0.0579297, sy = 0.0579297, sz = 0.0579297, kind = "Knife", name = "Swirly Axe", rarity = "Ancient", itemid = 8304801000, mk = "MeshPart", grip = {0,-1.37884,-0.128277,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SwirlyAxeBlue"] = { mesh = "rbxassetid://8293463844", tex = "rbxassetid://104936887740570", sx = 0.0579297, sy = 0.0579297, sz = 0.0579297, kind = "Knife", name = "Blue Swirly", rarity = "Unique", itemid = 9552048857, mk = "MeshPart", grip = {0,-1.37884,-0.128277,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SwirlyAxeBronze"] = { mesh = "rbxassetid://8293463844", tex = "rbxassetid://72640876732961", sx = 0.0579297, sy = 0.0579297, sz = 0.0579297, kind = "Knife", name = "Bronze Swirly", rarity = "Unique", itemid = 9552050165, mk = "MeshPart", grip = {0,-1.37884,-0.128277,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SwirlyAxeGold"] = { mesh = "rbxassetid://8293463844", tex = "rbxassetid://114259248231480", sx = 0.0579297, sy = 0.0579297, sz = 0.0579297, kind = "Knife", name = "Gold Swirly", rarity = "Unique", itemid = 9552054920, mk = "MeshPart", grip = {0,-1.37884,-0.128277,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SwirlyAxeSilver"] = { mesh = "rbxassetid://8293463844", tex = "rbxassetid://130265773868655", sx = 0.0579297, sy = 0.0579297, sz = 0.0579297, kind = "Knife", name = "Silver Swirly", rarity = "Unique", itemid = 9552051805, mk = "MeshPart", grip = {0,-1.37884,-0.128277,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SwirlyBlade"] = { mesh = "rbxassetid://8302964090", tex = "rbxassetid://8302965681", sx = 0.0669408, sy = 0.0669408, sz = 0.0669408, kind = "Knife", name = "Swirly Blade", rarity = "Godly", itemid = 8304805693, mk = "MeshPart", grip = {0,-1.37884,-0.128277,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SwirlyGun"] = { mesh = "rbxassetid://8310911339", tex = "rbxassetid://8293539377", sx = 1, sy = 1, sz = 1, kind = "Gun", name = "Swirly Gun", rarity = "Godly", itemid = 8305264097, mk = "MeshPart", grip = {0,-0.7,-0.3,1,0,0,0,0,-1,0,1,0}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SwirlyGunBlue"] = { mesh = "rbxassetid://8310911339", tex = "rbxassetid://128080442870136", sx = 1, sy = 1, sz = 1, kind = "Gun", name = "Blue Swirly", rarity = "Unique", itemid = 9552060741, mk = "MeshPart", grip = {0,-1.0327,-0.184568,1,0,0,0,0.00986373,-0.999951,0,0.999951,0.00986373}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SwirlyGunBronze"] = { mesh = "rbxassetid://8310911339", tex = "rbxassetid://131739931967450", sx = 1, sy = 1, sz = 1, kind = "Gun", name = "Bronze Swirly", rarity = "Unique", itemid = 9552063524, mk = "MeshPart", grip = {0,-1.0327,-0.184568,1,0,0,0,0.00986373,-0.999951,0,0.999951,0.00986373}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SwirlyGunChroma"] = { mesh = "rbxassetid://8310911339", tex = "rbxassetid://8320249073", sx = 1, sy = 1, sz = 1, kind = "Gun", name = "Swirly Gun", rarity = "Godly", itemid = 8311393414, mk = "SpecialMesh", grip = {0,-0.7,-0.3,1,0,0,0,0,-1,0,1,0}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SwirlyGunGold"] = { mesh = "rbxassetid://8310911339", tex = "rbxassetid://86525853241824", sx = 1, sy = 1, sz = 1, kind = "Gun", name = "Gold Swirly", rarity = "Unique", itemid = 9552065167, mk = "MeshPart", grip = {0,-1.0327,-0.184568,1,0,0,0,0.00986373,-0.999951,0,0.999951,0.00986373}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["SwirlyGunSilver"] = { mesh = "rbxassetid://8310911339", tex = "rbxassetid://136221464386403", sx = 1, sy = 1, sz = 1, kind = "Gun", name = "Silver Swirly", rarity = "Unique", itemid = 9552064240, mk = "MeshPart", grip = {0,-1.0327,-0.184568,1,0,0,0,0.00986373,-0.999951,0,0.999951,0.00986373}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Synthwave_Ancient"] = { mesh = "rbxassetid://108638551470204", tex = "rbxassetid://84281380230931", sx = 0.0853938, sy = 0.0853938, sz = 0.0853938, kind = "Knife", name = "Synthwave", rarity = "Ancient", itemid = 133828016595037, mk = "SpecialMesh", grip = {0,-0.900002,0.400002,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Synthwave_Blue"] = { mesh = "rbxassetid://108638551470204", tex = "rbxassetid://73646848153331", sx = 0.0853938, sy = 0.0853938, sz = 0.0853938, kind = "Knife", name = "Blue Synthwave", rarity = "Unique", itemid = 122762984016505, mk = "SpecialMesh", grip = {0,-0.900002,0.400002,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Synthwave_Bronze"] = { mesh = "rbxassetid://108638551470204", tex = "rbxassetid://127127222066235", sx = 0.0853938, sy = 0.0853938, sz = 0.0853938, kind = "Knife", name = "Bronze Synthwave", rarity = "Unique", itemid = 72230744607038, mk = "SpecialMesh", grip = {0,-0.900002,0.400002,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Synthwave_Gold"] = { mesh = "rbxassetid://108638551470204", tex = "rbxassetid://138590993593024", sx = 0.0853938, sy = 0.0853938, sz = 0.0853938, kind = "Knife", name = "Gold Synthwave", rarity = "Unique", itemid = 138834911796124, mk = "SpecialMesh", grip = {0,-0.900002,0.400002,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Synthwave_Silver"] = { mesh = "rbxassetid://108638551470204", tex = "rbxassetid://123410713974388", sx = 0.0853938, sy = 0.0853938, sz = 0.0853938, kind = "Knife", name = "Silver Synthwave", rarity = "Unique", itemid = 103455022994358, mk = "SpecialMesh", grip = {0,-0.900002,0.400002,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["TheSeer"] = { mesh = "rbxassetid://156092238", tex = "rbxassetid://156092253", sx = 0.7, sy = 0.91, sz = 1, kind = "Knife", name = "Seer", rarity = "Godly", itemid = 198441783, mk = "SpecialMesh", grip = {0.061,-1,0.2,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Tides"] = { mesh = "rbxassetid://238314382", tex = "rbxassetid://238314431", sx = 0.7, sy = 0.9, sz = 0.7, kind = "Knife", name = "Tides", rarity = "Godly", itemid = 473569625, mk = "SpecialMesh", grip = {-0.00129008,-0.0207807,1.27181,1,0,0,0,0,1,0,-1,0}, att = "CustomAttachment", acf = {-0.0034008,0.12727,-0.215154,0.99799,-0.0632672,-0.00356949,0.00362949,0.000833333,0.999993,-0.0632638,-0.997996,0.00106129}, snd = "rbxassetid://96667910" },
    ["TidesChroma"] = { mesh = "rbxassetid://238314382", tex = "rbxassetid://3171168641", sx = 0.7, sy = 0.9, sz = 0.7, kind = "Knife", name = "Tides", rarity = "Godly", itemid = 3187394934, mk = "SpecialMesh", grip = {-0.00129008,-0.0207807,1.27181,1,0,0,0,0,1,0,-1,0}, att = "CustomAttachment", acf = {-0.0034008,0.12727,-0.215154,0.99799,-0.0632672,-0.00356949,0.00362949,0.000833333,0.999993,-0.0632638,-0.997996,0.00106129}, snd = "rbxassetid://96667910" },
    ["TimeKnife"] = { mesh = "rbxassetid://70990583", tex = "rbxassetid://70990591", sx = 0.5, sy = 0.8, sz = 0.6, kind = "Knife", name = "Prince", rarity = "Classic", itemid = 473575049, mk = "SpecialMesh", grip = {0,0,-0.9,0,0,1,1,0,0,0,1,0}, att = "CustomAttachment", acf = {0.0869875,-0.00751591,0.121968,0.0420246,0.0839162,0.995586,0.995594,-0.0871232,-0.0346815,0.0838284,0.992657,-0.0872077} },
    ["TravelerAxe"] = { mesh = "rbxassetid://15057341638", tex = "rbxassetid://15057460725", sx = 0.06812, sy = 0.06812, sz = 0.06812, kind = "Knife", name = "Traveler's Axe", rarity = "Ancient", itemid = 15070870271, mk = "MeshPart", grip = {0,-1.06253,0.209976,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["TravelerAxeBronze"] = { mesh = "rbxassetid://15057341638", tex = "rbxassetid://132387132630890", sx = 0.06812, sy = 0.06812, sz = 0.06812, kind = "Knife", name = "Bronze Traveler's", rarity = "Unique", itemid = 15695407020, mk = "MeshPart", grip = {0,-1.06253,0.209976,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["TravelerAxeGold"] = { mesh = "rbxassetid://15057341638", tex = "rbxassetid://130867860442100", sx = 0.06812, sy = 0.06812, sz = 0.06812, kind = "Knife", name = "Gold Traveler's", rarity = "Unique", itemid = 15695408631, mk = "MeshPart", grip = {0,-1.06253,0.209976,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["TravelerAxeRed"] = { mesh = "rbxassetid://15057341638", tex = "rbxassetid://80712779531954", sx = 0.06812, sy = 0.06812, sz = 0.06812, kind = "Knife", name = "Red Traveler's", rarity = "Unique", itemid = 15695405379, mk = "MeshPart", grip = {0,-1.06253,0.209976,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["TravelerAxeSilver"] = { mesh = "rbxassetid://15057341638", tex = "rbxassetid://96319320406960", sx = 0.06812, sy = 0.06812, sz = 0.06812, kind = "Knife", name = "Silver Traveler's", rarity = "Unique", itemid = 15695407742, mk = "MeshPart", grip = {0,-1.06253,0.209976,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["TravelerGun"] = { mesh = "rbxassetid://15090814396", tex = "rbxassetid://15090814672", sx = 0.049101, sy = 0.049101, sz = 0.049101, kind = "Gun", name = "Traveler's Gun", rarity = "Godly", itemid = 15091442039, mk = "MeshPart", grip = {0,-0.327408,0.66172,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["TravelerGunChroma"] = { mesh = "rbxassetid://15090814396", tex = "rbxassetid://15090814672", sx = 0.0499, sy = 0.0499, sz = 0.0499, kind = "Gun", name = "Traveler's Gun", rarity = "Godly", itemid = 15097897227, mk = "SpecialMesh", grip = {0,-0.327408,0.66172,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Treat"] = { mesh = "rbxassetid://135790480817772", tex = "rbxassetid://108067764674565", sx = 0.0538993, sy = 0.0538993, sz = 0.0538993, kind = "Gun", name = "Treat", rarity = "Godly", itemid = 131626924640663, mk = "MeshPart", grip = {0,-0.217681,0.510811,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["TreatChroma"] = { mesh = "rbxassetid://135790480817772", tex = "rbxassetid://86649236464456", sx = 0.0538449, sy = 0.0538449, sz = 0.0538449, kind = "Gun", name = "Treat", rarity = "Godly", itemid = 131626924640663, mk = "SpecialMesh", grip = {0,-0.217681,0.510811,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["TreeGun2023"] = { mesh = "rbxassetid://15408863676", tex = "rbxassetid://15408849730", sx = 0.0204573, sy = 0.0204573, sz = 0.0204573, kind = "Gun", name = "Evergun", rarity = "Godly", itemid = 15682703596, mk = "MeshPart", grip = {0,-0.399999,0.700001,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["TreeGun2023Chroma"] = { mesh = "rbxassetid://15408863676", tex = "", sx = 0.021, sy = 0.021, sz = 0.0205, kind = "Gun", name = "Evergun", rarity = "Godly", itemid = 15682703596, mk = "SpecialMesh", grip = {0,-0.399999,0.700001,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["TreeKnife2023"] = { mesh = "rbxassetid://15408280573", tex = "rbxassetid://15408244684", sx = 0.00460388, sy = 0.00460388, sz = 0.00460388, kind = "Knife", name = "Evergreen", rarity = "Godly", itemid = 15667157715, mk = "SpecialMesh", grip = {0,-1.78239,-0.0377426,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["TreeKnife2023Chroma"] = { mesh = "rbxassetid://15408280573", tex = "", sx = 0.00460388, sy = 0.00460388, sz = 0.00460388, kind = "Knife", name = "Evergreen", rarity = "Godly", itemid = 15694110573, mk = "SpecialMesh", grip = {0,-1.78239,-0.0377426,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Turkey2023"] = { mesh = "rbxassetid://15320557481", tex = "rbxassetid://15320558272", sx = 0.056, sy = 0.056, sz = 0.056, kind = "Knife", name = "Turkey", rarity = "Godly", itemid = 15413149176, mk = "SpecialMesh", grip = {0,-0.869298,-0.00832939,0.29273,0,-0.956195,0,1,0,0.956195,0,0.29273}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1}, snd = "rbxassetid://22593942", spd = 2 },
    ["UFOKnife"] = { mesh = "rbxassetid://86649405964534", tex = "rbxassetid://94763497877100", sx = 0.0758249, sy = 0.0758249, sz = 0.0758249, kind = "Knife", name = "Alienbeam", rarity = "Godly", itemid = 77607127867154, mk = "MeshPart", grip = {0,-1.33999,-0.0485134,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["UFOKnifeChroma"] = { mesh = "rbxassetid://86649405964534", tex = "rbxassetid://94763497877100", sx = 0.0769716, sy = 0.0769716, sz = 0.0769716, kind = "Knife", name = "Alienbeam", rarity = "Godly", itemid = 77607127867154, mk = "SpecialMesh", grip = {0,-1.33999,-0.0485134,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["VampireAxe"] = { mesh = "rbxassetid://92263601594064", tex = "rbxassetid://73008954478338", sx = 0.0725499, sy = 0.0725499, sz = 0.0725499, kind = "Knife", name = "Vampire's Axe", rarity = "Ancient", itemid = 130837676383567, mk = "MeshPart", grip = {0,-0.662537,0.230433,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["VampireAxe_Gold"] = { mesh = "rbxassetid://92263601594064", tex = "rbxassetid://74854973007045", sx = 0.0725499, sy = 0.0725499, sz = 0.0725499, kind = "Knife", name = "Gold Vampire's Axe", rarity = "Unique", itemid = 130837676383567, mk = "MeshPart", grip = {0,-0.662537,0.230433,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["VampireAxe_Purple"] = { mesh = "rbxassetid://92263601594064", tex = "rbxassetid://105697888796687", sx = 0.0725499, sy = 0.0725499, sz = 0.0725499, kind = "Knife", name = "Purple Vampire's Axe", rarity = "Unique", itemid = 130837676383567, mk = "MeshPart", grip = {0,-0.662537,0.230433,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["VampireAxe_Silver"] = { mesh = "rbxassetid://92263601594064", tex = "rbxassetid://134673784441932", sx = 0.0725499, sy = 0.0725499, sz = 0.0725499, kind = "Knife", name = "Silver Vampire's Axe", rarity = "Unique", itemid = 130837676383567, mk = "MeshPart", grip = {0,-0.662537,0.230433,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["VampireGun"] = { mesh = "rbxassetid://126591885289479", tex = "rbxassetid://104946799389637", sx = 0.0482543, sy = 0.0482543, sz = 0.0482543, kind = "Gun", name = "Vampire's Gun", rarity = "Godly", itemid = 90274872705656, mk = "MeshPart", grip = {0,-0.355123,0.703253,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["VampireGunChroma"] = { mesh = "rbxassetid://126591885289479", tex = "rbxassetid://104946799389637", sx = 0.05, sy = 0.05, sz = 0.05, kind = "Gun", name = "Vampire's Gun", rarity = "Godly", itemid = 90274872705656, mk = "SpecialMesh", grip = {0,-0.355123,0.703253,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["VampiresEdge"] = { mesh = "rbxassetid://5841895234", tex = "rbxassetid://5842343736", sx = 0.067029, sy = 0.067029, sz = 0.067029, kind = "Knife", name = "Vampire's Edge", rarity = "Godly", itemid = 5873256998, mk = "MeshPart", grip = {0.0177402,-1.31739,0.0700035,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Virtual"] = { mesh = "rbxassetid://130101214", tex = "rbxassetid://386250868", sx = 0.6, sy = 0.6, sz = 0.7, kind = "Knife", name = "Virtual", rarity = "Godly", itemid = 386276987, mk = "SpecialMesh", grip = {0,-1.35075,0.05,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Watergun"] = { mesh = "rbxassetid://18280999342", tex = "rbxassetid://18281003313", sx = 0.0399999, sy = 0.0399999, sz = 0.0399999, kind = "Gun", name = "Watergun", rarity = "Godly", itemid = 18351388416, mk = "MeshPart", grip = {0,-0.144856,0.660992,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["WatergunChroma"] = { mesh = "rbxassetid://18280999342", tex = "rbxassetid://18281003313", sx = 0.0394732, sy = 0.0394732, sz = 0.0394732, kind = "Gun", name = "Watergun", rarity = "Godly", itemid = 18351401528, mk = "SpecialMesh", grip = {0,-0.145,0.661,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["Waves_K"] = { mesh = "rbxassetid://13916938702", tex = "rbxassetid://13916939964", sx = 0.0792409, sy = 0.0792409, sz = 0.0792409, kind = "Knife", name = "Waves", rarity = "Godly", itemid = 13945892398, mk = "MeshPart", grip = {0,-1.18239,-0.0377426,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["WintersEdge"] = { mesh = "rbxassetid://93108071", tex = "rbxassetid://93112631", sx = 0.45, sy = 0.45, sz = 0.45, kind = "Knife", name = "Winter's Edge", rarity = "Godly", itemid = 1268708987, mk = "SpecialMesh", grip = {0.130483,-1.22531,-0.0485067,-0.0591605,0,0.998249,0,1,0,-0.998249,0,-0.0591605}, att = "CustomAttachment", acf = {-0.0510927,0.0859613,-0.000505446,-0.0348276,-0.00183551,-0.999392,0.0347391,0.999392,-0.00304612,0.998789,-0.0348241,-0.0347426} },
    ["WraithGun"] = { mesh = "rbxassetid://79527507796407", tex = "rbxassetid://80102752403085", sx = 0.0443862, sy = 0.0443862, sz = 0.0443862, kind = "Gun", name = "Soul", rarity = "Godly", itemid = 75233248021696, mk = "MeshPart", grip = {0,-0.255122,0.603252,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["WraithKnife"] = { mesh = "rbxassetid://112444333460928", tex = "rbxassetid://131787177447081", sx = 0.104685, sy = 0.104685, sz = 0.104685, kind = "Knife", name = "Spirit", rarity = "Godly", itemid = 107190526940939, mk = "MeshPart", grip = {0,-1.09678,0.0128136,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["XenoGun"] = { mesh = "rbxassetid://96867436912658", tex = "rbxassetid://103568875118220", sx = 0.0533505, sy = 0.0533505, sz = 0.0533505, kind = "Gun", name = "Xenoshot", rarity = "Godly", itemid = 79722325448464, mk = "MeshPart", grip = {2.38419e-06,-0.0123981,0.76688,1,0,0,0,1,0,0,0,1}, att = "CustomAttachment", acf = {0,-0.2,0.0899086,1,0,0,0,0.642763,0.766065,0,-0.766065,0.642763} },
    ["XenoKnife"] = { mesh = "rbxassetid://136619680236977", tex = "rbxassetid://113651973865393", sx = 0.0783815, sy = 0.0783815, sz = 0.0783815, kind = "Knife", name = "Xenoknife", rarity = "Godly", itemid = 100576599313371, mk = "MeshPart", grip = {0,-1.1,0,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["Xmas"] = { mesh = "rbxassetid://187852667", tex = "rbxassetid://187852629", sx = 0.6, sy = 0.6, sz = 0.6, kind = "Knife", name = "Xmas", rarity = "Godly", itemid = 473572568, mk = "SpecialMesh", grip = {0,0,1.37163,1,0,0,0,0,1,0,-1,0}, att = "CustomAttachment", acf = {0,0,0,0.99799,-0.0632672,-0.00356949,0.00362949,0.000833333,0.999993,-0.0632638,-0.997996,0.00106129} },
    ["YellowSeer"] = { mesh = "rbxassetid://156092238", tex = "rbxassetid://3184063623", sx = 0.7, sy = 0.91, sz = 1, kind = "Knife", name = "Yellow Seer", rarity = "Godly", itemid = 3184124768, mk = "SpecialMesh", grip = {0.061,-1,0.2,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
    ["ZombieBat"] = { mesh = "rbxassetid://11182796403", tex = "rbxassetid://11192090515", sx = 0.0740612, sy = 0.0740612, sz = 0.0740612, kind = "Knife", name = "Bat", rarity = "Godly", itemid = 11229814357, mk = "MeshPart", grip = {0,-1.35,-0.0499954,1,0,0,0,1,0,0,0,1}, att = "Attachment", acf = {0,0,0,1,0,0,0,1,0,0,0,1} },
}
do local alias = {}
    for k, v in pairs(MESH_DB) do
        if type(v.name) == 'string' and v.name ~= '' and MESH_DB[v.name] == nil then alias[v.name] = v end
    end
    for k, v in pairs(alias) do MESH_DB[k] = v end
end

local CATALOG_DB = {
    ["AmericaSword"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=446047742", ItemID = 473570051, ItemName = "Old Glory", ItemType = "Knife", Rarity = "Godly" },
    ["Amerilaser"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=446050753", ItemID = 446050753, ItemName = "Amerilaser", ItemType = "Gun", Rarity = "Godly" },
    ["AuroraGun"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=108635848059846", ItemID = 108635848059846, ItemName = "Borealis", ItemType = "Gun", Rarity = "Godly" },
    ["AuroraKnife"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=101343256002049", ItemID = 101343256002049, ItemName = "Australis", ItemType = "Knife", Rarity = "Godly" },
    ["BattleAxe"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=1133237368", ItemID = 1133237368, ItemName = "BattleAxe", ItemType = "Knife", Rarity = "Godly" },
    ["BattleAxe2"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=2513535503", ItemID = 2513535503, ItemName = "BattleAxe II", ItemType = "Knife", Rarity = "Godly" },
    ["Bauble"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=84481559639371", ItemID = 84481559639371, ItemName = "Bauble", ItemType = "Gun", Rarity = "Godly" },
    ["BaubleChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=137938731902685", ItemID = 84481559639371, ItemName = "Bauble", ItemType = "Gun", Rarity = "Godly" },
    ["BaubleKnife"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=111092946728824", ItemID = 111092946728824, ItemName = "Ornament", ItemType = "Knife", Rarity = "Godly" },
    ["BaubleKnifeChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=74528014775455", ItemID = 111092946728824, ItemName = "Ornament", ItemType = "Knife", Rarity = "Godly" },
    ["Bioblade"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4751540097", ItemID = 4751539262, ItemName = "Bioblade", ItemType = "Knife", Rarity = "Godly" },
    ["Blaster"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=386277381", ItemID = 386277381, ItemName = "Blaster", ItemType = "Gun", Rarity = "Godly" },
    ["Blizzard"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=88928894807422", ItemID = 88928894807422, ItemName = "Blizzard", ItemType = "Gun", Rarity = "Godly" },
    ["BlizzardChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=139495852635932", ItemID = 88928894807422, ItemName = "Blizzard", ItemType = "Gun", Rarity = "Godly" },
    ["Bloom"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=132419834610569", ItemID = 128553215441980, ItemName = "Bloom", ItemType = "Knife", Rarity = "Godly" },
    ["Blossom_G"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=12339377105", ItemID = 12339377105, ItemName = "Blossom", ItemType = "Gun", Rarity = "Godly" },
    ["BlueCandy"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=1489495701", ItemID = 1489495701, ItemName = "Blue Candy", ItemType = "Knife", Rarity = "Unique" },
    ["BlueHarvester"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=8194219645", ItemID = 8194219645, ItemName = "Blue Harvester", ItemType = "Gun", Rarity = "Unique" },
    ["BlueSeer"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3184139996", ItemID = 3184125087, ItemName = "Blue Seer", ItemType = "Knife", Rarity = "Godly" },
    ["BlueSugar"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3215355152", ItemID = 3215262120, ItemName = "Blue Sugar", ItemType = "Gun", Rarity = "Unique" },
    ["BlueVampiresEdge"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=12253491988", ItemID = 6084854835, ItemName = "Blue Vamp's Edge", ItemType = "Knife", Rarity = "Unique" },
    ["Boneblade"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=2513505477", ItemID = 2513505477, ItemName = "Boneblade", ItemType = "Knife", Rarity = "Godly" },
    ["BonebladeChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=2513597845", ItemID = 2513598419, ItemName = "Boneblade", ItemType = "Knife", Rarity = "Godly" },
    ["BronzeCandy"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=1520189487", ItemID = 1520189487, ItemName = "Bronze Candy", ItemType = "Knife", Rarity = "Unique" },
    ["BronzeHallow"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=2511342846", ItemID = 2511342846, ItemName = "Bronze Hallow", ItemType = "Knife", Rarity = "Unique" },
    ["BronzeHarvester"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=8194221072", ItemID = 8194221072, ItemName = "Bronze Harvester", ItemType = "Gun", Rarity = "Unique" },
    ["BronzeIceblaster"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=6404167442", ItemID = 6404167442, ItemName = "Bronze Iceblaster", ItemType = "Gun", Rarity = "Unique" },
    ["BronzeIcebreaker"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=6404127119", ItemID = 6404127119, ItemName = "Bronze Icebreaker", ItemType = "Knife", Rarity = "Unique" },
    ["BronzeSugar"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3215355397", ItemID = 3215261913, ItemName = "Bronze Sugar", ItemType = "Gun", Rarity = "Unique" },
    ["BronzeVampiresEdge"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=12253493272", ItemID = 6084842077, ItemName = "Bronze Vamp's Edge", ItemType = "Knife", Rarity = "Unique" },
    ["Candleflame"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=7805833970", ItemID = 7805833970, ItemName = "Candleflame", ItemType = "Knife", Rarity = "Godly" },
    ["CandleflameChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=7806149582", ItemID = 7806121918, ItemName = "Candleflame", ItemType = "Knife", Rarity = "Godly" },
    ["Candy"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=332021011", ItemID = 332021011, ItemName = "Candy", ItemType = "Knife", Rarity = "Godly" },
    ["Celestial"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=136673966529736", ItemID = 136673966529736, ItemName = "Celestial", ItemType = "Knife", Rarity = "Ancient" },
    ["Celestial_Bronze"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=119399643874968", ItemID = 119399643874968, ItemName = "Bronze Celestial", ItemType = "Knife", Rarity = "Unique" },
    ["Celestial_Gold"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=104229967982042", ItemID = 104229967982042, ItemName = "Gold Celestial", ItemType = "Knife", Rarity = "Unique" },
    ["Celestial_Red"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=119157529694972", ItemID = 119157529694972, ItemName = "Red Celestial", ItemType = "Knife", Rarity = "Unique" },
    ["Celestial_Silver"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=90241292303974", ItemID = 90241292303974, ItemName = "Silver Celestial", ItemType = "Knife", Rarity = "Unique" },
    ["Chill"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=332022166", ItemID = 332022166, ItemName = "Chill", ItemType = "Knife", Rarity = "Godly" },
    ["ChromaDarkbringer"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4751507011", ItemID = 4751501078, ItemName = "Darkbringer", ItemType = "Gun", Rarity = "Godly" },
    ["ChromaLightbringer"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4751507078", ItemID = 4751500761, ItemName = "Lightbringer", ItemType = "Gun", Rarity = "Godly" },
    ["Clockwork"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=360609441", ItemID = 473570519, ItemName = "Clockwork", ItemType = "Knife", Rarity = "Godly" },
    ["Constellation"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=114197436469014", ItemID = 114197436469014, ItemName = "Constellation", ItemType = "Gun", Rarity = "Godly" },
    ["Constellation_Bronze"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=112811587103866", ItemID = 112811587103866, ItemName = "Bronze Constellation", ItemType = "Gun", Rarity = "Unique" },
    ["Constellation_Gold"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=132975248521820", ItemID = 132975248521820, ItemName = "Gold Constellation", ItemType = "Gun", Rarity = "Unique" },
    ["Constellation_Red"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=85766514163212", ItemID = 85766514163212, ItemName = "Red Constellation", ItemType = "Gun", Rarity = "Unique" },
    ["Constellation_Silver"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=100747436297625", ItemID = 100747436297625, ItemName = "Silver Constellation", ItemType = "Gun", Rarity = "Unique" },
    ["ConstellationChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=98517109155878", ItemID = 114197436469014, ItemName = "Constellation", ItemType = "Gun", Rarity = "Godly" },
    ["Cookieblade"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=6121574620", ItemID = 6125733703, ItemName = "Cookieblade", ItemType = "Knife", Rarity = "Godly" },
    ["Darkbringer"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4751387674", ItemID = 4749071819, ItemName = "Darkbringer", ItemType = "Gun", Rarity = "Godly" },
    ["Darkshot"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=15080280688", ItemID = 15080280688, ItemName = "Darkshot", ItemType = "Gun", Rarity = "Godly" },
    ["Darksword"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=15080267070", ItemID = 15080267070, ItemName = "Darksword", ItemType = "Knife", Rarity = "Godly" },
    ["Dartbringer"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=8626617523", ItemID = 8626617523, ItemName = "Dartbringer", ItemType = "Gun", Rarity = "Unique" },
    ["Dartbringer"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=8626617523", ItemID = 8626617523, ItemName = "Dartbringer", ItemType = "Gun", Rarity = "Unique" },
    ["Deathshard"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3175017717", ItemID = 196750305, ItemName = "Deathshard", ItemType = "Knife", Rarity = "Godly" },
    ["DeathshardChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3187397317", ItemID = 3187390667, ItemName = "Deathshard", ItemType = "Knife", Rarity = "Godly" },
    ["Eggblade"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=6607512359", ItemID = 6607277825, ItemName = "Eggblade", ItemType = "Knife", Rarity = "Godly" },
    ["ElderwoodGun"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4468571736", ItemID = 4211142894, ItemName = "Elderwood Revolver", ItemType = "Gun", Rarity = "Godly" },
    ["ElderwoodGunBlue"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4468574885", ItemID = 4468574885, ItemName = "Blue Elderwood", ItemType = "Gun", Rarity = "Unique" },
    ["ElderwoodGunBronze"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4468585407", ItemID = 4468585407, ItemName = "Bronze Elderwood", ItemType = "Gun", Rarity = "Unique" },
    ["ElderwoodGunGold"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4468584345", ItemID = 4468584345, ItemName = "Gold Elderwood", ItemType = "Gun", Rarity = "Unique" },
    ["ElderwoodGunSilver"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4468583758", ItemID = 4468583758, ItemName = "Silver Elderwood", ItemType = "Gun", Rarity = "Unique" },
    ["ElderwoodKnife"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=11254879631", ItemID = 11262771067, ItemName = "Elderwood Blade", ItemType = "Knife", Rarity = "Godly" },
    ["ElderwoodKnifeBlue"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=11505913287", ItemID = 11505913287, ItemName = "Blue Elderwood", ItemType = "Knife", Rarity = "Unique" },
    ["ElderwoodKnifeBronze"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=11505914752", ItemID = 11505914752, ItemName = "Bronze Elderwood", ItemType = "Knife", Rarity = "Unique" },
    ["ElderwoodKnifeChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=11255021976", ItemID = 11254975176, ItemName = "Elderwood Blade", ItemType = "Knife", Rarity = "Godly" },
    ["ElderwoodKnifeGold"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=11505917850", ItemID = 11505917850, ItemName = "Gold Elderwood", ItemType = "Knife", Rarity = "Unique" },
    ["ElderwoodKnifeSilver"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=11505916486", ItemID = 11505916486, ItemName = "Silver Elderwood", ItemType = "Knife", Rarity = "Unique" },
    ["ElderwoodScythe"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4468593654", ItemID = 4211148191, ItemName = "Elderwood Scythe", ItemType = "Knife", Rarity = "Ancient" },
    ["Emptybringer"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4751388150", ItemID = 4749071819, ItemName = "???", ItemType = "Gun", Rarity = "Godly" },
    ["EmptybringerChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4751388150", ItemID = 4749071819, ItemName = "???", ItemType = "Gun", Rarity = "Godly" },
    ["Eternal"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=538706317", ItemID = 619605312, ItemName = "Eternal", ItemType = "Knife", Rarity = "Godly" },
    ["Eternal2"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=2545253030", ItemID = 2545253030, ItemName = "Eternal II", ItemType = "Knife", Rarity = "Godly" },
    ["Eternal3"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3281170430", ItemID = 3279011390, ItemName = "Eternal III", ItemType = "Knife", Rarity = "Godly" },
    ["Eternal4"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4999958740", ItemID = 4999958740, ItemName = "Eternal IV", ItemType = "Knife", Rarity = "Godly" },
    ["EternalCane"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4488391411", ItemID = 4488391411, ItemName = "Eternalcane", ItemType = "Knife", Rarity = "Godly" },
    ["Fang"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3187397768", ItemID = 198442811, ItemName = "Fang", ItemType = "Knife", Rarity = "Godly" },
    ["FangChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3187397850", ItemID = 3187392501, ItemName = "Fang", ItemType = "Knife", Rarity = "Godly" },
    ["Flames"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=585873746", ItemID = 585873746, ItemName = "Flames", ItemType = "Knife", Rarity = "Godly" },
    ["Flora"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=139276091458016", ItemID = 138204709945147, ItemName = "Flora", ItemType = "Gun", Rarity = "Godly" },
    ["FlowerwoodGun"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=16963894455", ItemID = 16963894455, ItemName = "Flowerwood Gun", ItemType = "Gun", Rarity = "Godly" },
    ["FlowerwoodKnife"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=16963860501", ItemID = 16963860501, ItemName = "Flowerwood", ItemType = "Knife", Rarity = "Godly" },
    ["Frostbite"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4528373246", ItemID = 4528484880, ItemName = "Frostbite", ItemType = "Knife", Rarity = "Godly" },
    ["Frostsaber"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=1268934541", ItemID = 1269580035, ItemName = "Frostsaber", ItemType = "Knife", Rarity = "Godly" },
    ["Gemstone"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3183657748", ItemID = 3183598040, ItemName = "Gemstone", ItemType = "Knife", Rarity = "Godly" },
    ["GemstoneChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3183657875", ItemID = 3183597816, ItemName = "Gemstone", ItemType = "Knife", Rarity = "Godly" },
    ["Ghostblade"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4217586790", ItemID = 4221789003, ItemName = "Ghostblade", ItemType = "Knife", Rarity = "Godly" },
    ["Gingerblade"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=2669336659", ItemID = 2669336659, ItemName = "Gingerblade", ItemType = "Knife", Rarity = "Godly" },
    ["GingerbladeChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=2672351679", ItemID = 2672349340, ItemName = "Gingerblade", ItemType = "Knife", Rarity = "Godly" },
    ["GingerLuger"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=2674983099", ItemID = 2674983099, ItemName = "Ginger Luger", ItemType = "Gun", Rarity = "Godly" },
    ["Gingermint_G"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=11872179646", ItemID = 11872179646, ItemName = "Gingermint", ItemType = "Gun", Rarity = "Godly" },
    ["Gingermint_K"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=11855306927", ItemID = 11855306927, ItemName = "Cookiecane", ItemType = "Knife", Rarity = "Godly" },
    ["Gingermint_KChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=11979596437", ItemID = 11873640255, ItemName = "Cookiecane", ItemType = "Knife", Rarity = "Godly" },
    ["Gingerscope"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=15666596216", ItemID = 15666469505, ItemName = "Gingerscope", ItemType = "Gun", Rarity = "Ancient" },
    ["Gingerscope_Blue"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=16964462231", ItemID = 16964462231, ItemName = "Blue Gingerscope", ItemType = "Gun", Rarity = "Unique" },
    ["Gingerscope_Bronze"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=16964465320", ItemID = 16964465320, ItemName = "Bronze Gingerscope", ItemType = "Gun", Rarity = "Unique" },
    ["Gingerscope_Gold"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=16964471890", ItemID = 16964471890, ItemName = "Gold Gingerscope", ItemType = "Gun", Rarity = "Unique" },
    ["Gingerscope_Silver"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=16964468980", ItemID = 16964468980, ItemName = "Silver Gingerscope", ItemType = "Gun", Rarity = "Unique" },
    ["Gingerscythe_Ancient"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=15683188776", ItemID = 15683188776, ItemName = "Gingerscythe", ItemType = "Knife", Rarity = "Ancient" },
    ["Gingerscythe_Blue"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=16964448042", ItemID = 16964448042, ItemName = "Blue Gingerscythe", ItemType = "Knife", Rarity = "Unique" },
    ["Gingerscythe_Bronze"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=16964449392", ItemID = 16964449392, ItemName = "Bronze Gingerscythe", ItemType = "Knife", Rarity = "Unique" },
    ["Gingerscythe_Godly"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=15683175970", ItemID = 15683175970, ItemName = "Gingerscythe", ItemType = "Knife", Rarity = "Godly" },
    ["Gingerscythe_Gold"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=16964452491", ItemID = 16964452491, ItemName = "Gold Gingerscythe", ItemType = "Knife", Rarity = "Unique" },
    ["Gingerscythe_Silver"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=16964450895", ItemID = 16964450895, ItemName = "Silver Gingerscythe", ItemType = "Knife", Rarity = "Unique" },
    ["GoldCandy"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=1520188792", ItemID = 1520188792, ItemName = "Gold Candy", ItemType = "Knife", Rarity = "Unique" },
    ["GoldHallow"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=2511340308", ItemID = 2511340308, ItemName = "Gold Hallow", ItemType = "Knife", Rarity = "Unique" },
    ["GoldHarvester"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=8194222523", ItemID = 8194222523, ItemName = "Gold Harvester", ItemType = "Gun", Rarity = "Unique" },
    ["GoldIceblaster"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=6404165933", ItemID = 6404165933, ItemName = "Gold Iceblaster", ItemType = "Gun", Rarity = "Unique" },
    ["GoldIcebreaker"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=6404115112", ItemID = 6404115112, ItemName = "Gold Icebreaker", ItemType = "Knife", Rarity = "Unique" },
    ["GoldSugar"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3215355797", ItemID = 3215260149, ItemName = "Gold Sugar", ItemType = "Gun", Rarity = "Unique" },
    ["GoldVampiresEdge"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=12253496571", ItemID = 6084838617, ItemName = "Gold Vamp's Edge", ItemType = "Knife", Rarity = "Unique" },
    ["GreenLuger"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=332044679", ItemID = 332044679, ItemName = "Green Luger", ItemType = "Gun", Rarity = "Godly" },
    ["Hallow"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=531878205", ItemID = 531878205, ItemName = "Hallow's Edge", ItemType = "Knife", Rarity = "Godly" },
    ["Hallowgun"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=5877089721", ItemID = 5878721461, ItemName = "Hallowgun", ItemType = "Gun", Rarity = "Godly" },
    ["HallowsBlade"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=1132775323", ItemID = 1132775323, ItemName = "Hallow's Blade", ItemType = "Knife", Rarity = "Godly" },
    ["Hallowscythe"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=5877016863", ItemID = 5877016863, ItemName = "Hallowscythe", ItemType = "Knife", Rarity = "Ancient" },
    ["Handsaw"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=332042435", ItemID = 473572138, ItemName = "Handsaw", ItemType = "Knife", Rarity = "Godly" },
    ["Harvester"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=7800847534", ItemID = 7800847534, ItemName = "Harvester", ItemType = "Gun", Rarity = "Ancient" },
    ["Heartblade"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=6413214382", ItemID = 6413145922, ItemName = "Heartblade", ItemType = "Knife", Rarity = "Godly" },
    ["HeartWand"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=118334707962654", ItemID = 118334707962654, ItemName = "Heart Wand", ItemType = "Knife", Rarity = "Godly" },
    ["HeartWandChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=99154743764163", ItemID = 78479059410850, ItemName = "Heart Wand", ItemType = "Knife", Rarity = "Godly" },
    ["Heat"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3187444758", ItemID = 201238541, ItemName = "Heat", ItemType = "Knife", Rarity = "Godly" },
    ["HeatChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3187444849", ItemID = 3187395238, ItemName = "Heat", ItemType = "Knife", Rarity = "Godly" },
    ["Icebeam"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=8305000161", ItemID = 8311005531, ItemName = "Icebeam", ItemType = "Gun", Rarity = "Godly" },
    ["Iceblaster"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=6121579464", ItemID = 6125814417, ItemName = "Iceblaster", ItemType = "Gun", Rarity = "Godly" },
    ["Icebreaker"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=6121572723", ItemID = 6125729383, ItemName = "Icebreaker", ItemType = "Knife", Rarity = "Ancient" },
    ["IceDragon"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=585846454", ItemID = 585872642, ItemName = "Ice Dragon", ItemType = "Knife", Rarity = "Godly" },
    ["Iceflake"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=8304818186", ItemID = 8304818186, ItemName = "Iceflake", ItemType = "Knife", Rarity = "Godly" },
    ["IceHammer_Ancient"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=11855274019", ItemID = 11855274019, ItemName = "Icecrusher", ItemType = "Knife", Rarity = "Ancient" },
    ["IceHammer_Godly"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=11855282546", ItemID = 11855282546, ItemName = "Icecrusher", ItemType = "Knife", Rarity = "Godly" },
    ["IceHammerBronze"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=12227148356", ItemID = 12227148356, ItemName = "Bronze Icecrusher", ItemType = "Knife", Rarity = "Unique" },
    ["IceHammerGold"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=12227137860", ItemID = 12227137860, ItemName = "Gold Icecrusher", ItemType = "Knife", Rarity = "Unique" },
    ["IceHammerRed"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=12227186408", ItemID = 12227186408, ItemName = "Red Icecrusher", ItemType = "Knife", Rarity = "Unique" },
    ["IceHammerSilver"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=12227142478", ItemID = 12227142478, ItemName = "Silver Icecrusher", ItemType = "Knife", Rarity = "Unique" },
    ["Icepiercer"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=11874071041", ItemID = 11874071041, ItemName = "Icepiercer", ItemType = "Gun", Rarity = "Ancient" },
    ["IcepiercerBronze"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=12226920195", ItemID = 12226920195, ItemName = "Bronze Icepiercer", ItemType = "Gun", Rarity = "Unique" },
    ["IcepiercerGold"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=12226688172", ItemID = 12226688172, ItemName = "Gold Icepiercer", ItemType = "Gun", Rarity = "Unique" },
    ["IcepiercerRed"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=12227133450", ItemID = 12227133450, ItemName = "Red Icepiercer", ItemType = "Gun", Rarity = "Unique" },
    ["IcepiercerSilver"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=12226843957", ItemID = 12226843957, ItemName = "Silver Icepiercer", ItemType = "Gun", Rarity = "Unique" },
    ["IceShard"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=1268710824", ItemID = 1268710824, ItemName = "Ice Shard", ItemType = "Knife", Rarity = "Godly" },
    ["Icewing"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=2669997196", ItemID = 3183085102, ItemName = "Icewing", ItemType = "Knife", Rarity = "Ancient" },
    ["Jinglegun"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=6121678262", ItemID = 6125742758, ItemName = "Jinglegun", ItemType = "Gun", Rarity = "Godly" },
    ["Laser"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3187422496", ItemID = 238546983, ItemName = "Laser", ItemType = "Gun", Rarity = "Godly" },
    ["LaserChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3187422628", ItemID = 3187395952, ItemName = "Laser", ItemType = "Gun", Rarity = "Godly" },
    ["Lightbringer"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4751387063", ItemID = 4749070432, ItemName = "Lightbringer", ItemType = "Gun", Rarity = "Godly" },
    ["Logchopper"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4528268775", ItemID = 4535644282, ItemName = "Logchopper", ItemType = "Knife", Rarity = "Ancient" },
    ["LogchopperBlue"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4753353471", ItemID = 4753353471, ItemName = "Blue Logchopper", ItemType = "Knife", Rarity = "Unique" },
    ["LogchopperBronze"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4753354123", ItemID = 4753354123, ItemName = "Bronze Logchopper", ItemType = "Knife", Rarity = "Unique" },
    ["LogchopperGold"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4753354638", ItemID = 4753354638, ItemName = "Gold Logchopper", ItemType = "Knife", Rarity = "Unique" },
    ["LogchopperSilver"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4753352581", ItemID = 4753352581, ItemName = "Silver Logchopper", ItemType = "Knife", Rarity = "Unique" },
    ["Luger"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3187399148", ItemID = 198042673, ItemName = "Luger", ItemType = "Gun", Rarity = "Godly" },
    ["Lugercane"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4535482609", ItemID = 4535482609, ItemName = "Lugercane", ItemType = "Gun", Rarity = "Godly" },
    ["LugerChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3187399258", ItemID = 3187395551, ItemName = "Luger", ItemType = "Gun", Rarity = "Godly" },
    ["Makeshift"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=11229837140", ItemID = 11229837140, ItemName = "Makeshift", ItemType = "Gun", Rarity = "Godly" },
    ["Minty"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4528291487", ItemID = 4535408229, ItemName = "Minty", ItemType = "Gun", Rarity = "Godly" },
    ["MintyBlue"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4753347062", ItemID = 4753347062, ItemName = "Blue Minty", ItemType = "Gun", Rarity = "Unique" },
    ["MintyBronze"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4753348263", ItemID = 4753348263, ItemName = "Bronze Minty", ItemType = "Gun", Rarity = "Unique" },
    ["MintyGold"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4753347636", ItemID = 4753347636, ItemName = "Gold Minty", ItemType = "Gun", Rarity = "Unique" },
    ["MintySilver"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4753346087", ItemID = 4753346087, ItemName = "Silver Minty", ItemType = "Gun", Rarity = "Unique" },
    ["Nebula"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=6598123521", ItemID = 6598123521, ItemName = "Nebula", ItemType = "Knife", Rarity = "Godly" },
    ["Nightblade"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=475478854", ItemID = 475478854, ItemName = "Nightblade", ItemType = "Knife", Rarity = "Godly" },
    ["NikKnife"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=2533350813", ItemID = 2533351841, ItemName = "Nik's Scythe", ItemType = "Knife", Rarity = "Ancient" },
    ["Ocean_G"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=13933165014", ItemID = 13945898892, ItemName = "Ocean", ItemType = "Gun", Rarity = "Godly" },
    ["OrangeSeer"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3184139504", ItemID = 3184124504, ItemName = "Orange Seer", ItemType = "Knife", Rarity = "Godly" },
    ["Pearl_G"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=18322646152", ItemID = 18322646152, ItemName = "Pearlshine", ItemType = "Gun", Rarity = "Godly" },
    ["Pearl_K"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=18322621319", ItemID = 18322621319, ItemName = "Pearl", ItemType = "Knife", Rarity = "Godly" },
    ["Peppermint"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=6076067750", ItemID = 6085035357, ItemName = "Peppermint", ItemType = "Knife", Rarity = "Godly" },
    ["Phantom2022"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=11229732037", ItemID = 11229732037, ItemName = "Phantom", ItemType = "Knife", Rarity = "Godly" },
    ["Pixel"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=365347166", ItemID = 473573054, ItemName = "Pixel", ItemType = "Knife", Rarity = "Godly" },
    ["Plasmabeam"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=10014717343", ItemID = 10014717343, ItemName = "Plasmabeam", ItemType = "Gun", Rarity = "Godly" },
    ["Plasmablade"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=10014680882", ItemID = 10014680882, ItemName = "Plasmablade", ItemType = "Knife", Rarity = "Godly" },
    ["Prismatic"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=5360359935", ItemID = 5360359935, ItemName = "Prismatic", ItemType = "Knife", Rarity = "Godly" },
    ["Pumpking"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=1133082421", ItemID = 1138143590, ItemName = "Pumpking", ItemType = "Knife", Rarity = "Godly" },
    ["PurpleSeer"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3184140119", ItemID = 3184125244, ItemName = "Purple Seer", ItemType = "Knife", Rarity = "Godly" },
    ["Rainbow_G"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=12966354606", ItemID = 12966354606, ItemName = "Rainbow Gun", ItemType = "Gun", Rarity = "Godly" },
    ["Rainbow_K"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=12966184630", ItemID = 12966184630, ItemName = "Rainbow", ItemType = "Knife", Rarity = "Godly" },
    ["Raygun"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=139431943195380", ItemID = 139431943195380, ItemName = "Raygun", ItemType = "Gun", Rarity = "Godly" },
    ["RaygunBronze"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=138881346504998", ItemID = 139431943195380, ItemName = "Bronze Raygun", ItemType = "Gun", Rarity = "Unique" },
    ["RaygunChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=83259634072260", ItemID = 139431943195380, ItemName = "Raygun", ItemType = "Gun", Rarity = "Godly" },
    ["RaygunGold"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=76250851065456", ItemID = 139431943195380, ItemName = "Gold Raygun", ItemType = "Gun", Rarity = "Unique" },
    ["RaygunRed"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=132354489228618", ItemID = 132354489228618, ItemName = "Red Raygun", ItemType = "Gun", Rarity = "Unique" },
    ["RaygunSilver"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=71511736314707", ItemID = 139431943195380, ItemName = "Silver Raygun", ItemType = "Gun", Rarity = "Unique" },
    ["Reaver_Ancient"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=7791640819", ItemID = 7791640819, ItemName = "Reaver", ItemType = "Knife", Rarity = "Ancient" },
    ["Reaver_Godly"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=7791511648", ItemID = 7791511648, ItemName = "Reaver", ItemType = "Knife", Rarity = "Godly" },
    ["RedHallow"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=2511343130", ItemID = 2511343130, ItemName = "Red Hallow", ItemType = "Knife", Rarity = "Unique" },
    ["RedIceblaster"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=6404168049", ItemID = 6404168049, ItemName = "Red Iceblaster", ItemType = "Gun", Rarity = "Unique" },
    ["RedIcebreaker"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=6404129111", ItemID = 6404129111, ItemName = "Red Icebreaker", ItemType = "Knife", Rarity = "Unique" },
    ["RedLuger"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=332044583", ItemID = 332044583, ItemName = "Red Luger", ItemType = "Gun", Rarity = "Godly" },
    ["RedSeer"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3184139367", ItemID = 3184122829, ItemName = "Red Seer", ItemType = "Knife", Rarity = "Godly" },
    ["Sakura_K"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=12339366064", ItemID = 12339366064, ItemName = "Sakura", ItemType = "Knife", Rarity = "Godly" },
    ["Saw"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3187397991", ItemID = 235381341, ItemName = "Saw", ItemType = "Knife", Rarity = "Godly" },
    ["SawChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3187398132", ItemID = 3187392992, ItemName = "Saw", ItemType = "Knife", Rarity = "Godly" },
    ["Scythe"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=375690925", ItemID = 2511791893, ItemName = "Batwing", ItemType = "Knife", Rarity = "Ancient" },
    ["SeerChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3184140321", ItemID = 3184125538, ItemName = "Seer", ItemType = "Knife", Rarity = "Godly" },
    ["Shark"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3187421705", ItemID = 203858533, ItemName = "Shark", ItemType = "Gun", Rarity = "Godly" },
    ["SharkChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3187421856", ItemID = 3187395738, ItemName = "Shark", ItemType = "Gun", Rarity = "Godly" },
    ["SharkSeeker"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=6967771328", ItemID = 6967771328, ItemName = "SharkSeeker", ItemType = "Gun", Rarity = "Unique" },
    ["SilverCandy"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=1520190188", ItemID = 1520190188, ItemName = "Silver Candy", ItemType = "Knife", Rarity = "Unique" },
    ["SilverHallow"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=2511341094", ItemID = 2511341094, ItemName = "Silver Hallow", ItemType = "Knife", Rarity = "Unique" },
    ["SilverHarvester"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=8194217388", ItemID = 8194217388, ItemName = "Silver Harvester", ItemType = "Gun", Rarity = "Unique" },
    ["SilverIceblaster"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=6404166698", ItemID = 6404166698, ItemName = "Silver Iceblaster", ItemType = "Gun", Rarity = "Unique" },
    ["SilverIcebreaker"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=6404126280", ItemID = 6404126280, ItemName = "Silver Icebreaker", ItemType = "Knife", Rarity = "Unique" },
    ["SilverSugar"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3215355602", ItemID = 3215261680, ItemName = "Silver Sugar", ItemType = "Gun", Rarity = "Unique" },
    ["SilverVampiresEdge"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=12253494893", ItemID = 6084840560, ItemName = "Silver Vamp's Edge", ItemType = "Knife", Rarity = "Unique" },
    ["Slasher"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3187398274", ItemID = 315506122, ItemName = "Slasher", ItemType = "Knife", Rarity = "Godly" },
    ["SlasherChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3187398385", ItemID = 3187393285, ItemName = "Slasher", ItemType = "Knife", Rarity = "Godly" },
    ["SlouseClown"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=315501118", ItemID = 315501118, ItemName = "Clown", ItemType = "Knife", Rarity = "Unique" },
    ["SlouseClownGun"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=4659627976", ItemID = 4659627976, ItemName = "Clown", ItemType = "Gun", Rarity = "Unique" },
    ["Snowcannon"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=129186939023729", ItemID = 129186939023729, ItemName = "Snowcannon", ItemType = "Gun", Rarity = "Godly" },
    ["SnowcannonChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=110767110638211", ItemID = 129186939023729, ItemName = "Snowcannon", ItemType = "Gun", Rarity = "Godly" },
    ["SnowDagger"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=95328449981238", ItemID = 95328449981238, ItemName = "Snow Dagger", ItemType = "Knife", Rarity = "Godly" },
    ["SnowDaggerChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=128749805685925", ItemID = 95328449981238, ItemName = "Snow Dagger", ItemType = "Knife", Rarity = "Godly" },
    ["Snowflake"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=1268932977", ItemID = 1268932977, ItemName = "Snowflake", ItemType = "Knife", Rarity = "Godly" },
    ["Snowstorm"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=70973050894155", ItemID = 70973050894155, ItemName = "Snowstorm", ItemType = "Knife", Rarity = "Godly" },
    ["SnowstormChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=94202294092932", ItemID = 70973050894155, ItemName = "Snowstorm", ItemType = "Knife", Rarity = "Godly" },
    ["Sorry"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=197879343", ItemID = 197879343, ItemName = "Corrupt", ItemType = "Knife", Rarity = "Unique" },
    ["Spectre2022"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=11229779932", ItemID = 11229779932, ItemName = "Spectre", ItemType = "Gun", Rarity = "Godly" },
    ["Spider"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=315120760", ItemID = 473571549, ItemName = "Spider", ItemType = "Knife", Rarity = "Godly" },
    ["Sugar"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3215356000", ItemID = 332848695, ItemName = "Sugar", ItemType = "Gun", Rarity = "Godly" },
    ["SunsetGun"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=129480661108374", ItemID = 129480661108374, ItemName = "Sunrise", ItemType = "Gun", Rarity = "Godly" },
    ["SunsetGunChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=124766755976937", ItemID = 129480661108374, ItemName = "Sunrise", ItemType = "Gun", Rarity = "Godly" },
    ["SunsetKnife"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=103526268515240", ItemID = 103526268515240, ItemName = "Sunset", ItemType = "Knife", Rarity = "Godly" },
    ["SunsetKnifeChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=118232478609755", ItemID = 103526268515240, ItemName = "Sunset", ItemType = "Knife", Rarity = "Godly" },
    ["Sweet"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=126937716954396", ItemID = 126937716954396, ItemName = "Sweet", ItemType = "Knife", Rarity = "Godly" },
    ["SweetChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=90923771881248", ItemID = 126937716954396, ItemName = "Sweet", ItemType = "Knife", Rarity = "Godly" },
    ["SwirlyAxe"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=8304801000", ItemID = 8304801000, ItemName = "Swirly Axe", ItemType = "Knife", Rarity = "Ancient" },
    ["SwirlyAxeBlue"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=9552048857", ItemID = 9552048857, ItemName = "Blue Swirly", ItemType = "Knife", Rarity = "Unique" },
    ["SwirlyAxeBronze"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=9552050165", ItemID = 9552050165, ItemName = "Bronze Swirly", ItemType = "Knife", Rarity = "Unique" },
    ["SwirlyAxeGold"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=9552054920", ItemID = 9552054920, ItemName = "Gold Swirly", ItemType = "Knife", Rarity = "Unique" },
    ["SwirlyAxeSilver"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=9552051805", ItemID = 9552051805, ItemName = "Silver Swirly", ItemType = "Knife", Rarity = "Unique" },
    ["SwirlyBlade"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=8304805693", ItemID = 8304805693, ItemName = "Swirly Blade", ItemType = "Knife", Rarity = "Godly" },
    ["SwirlyGun"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=8305002569", ItemID = 8305264097, ItemName = "Swirly Gun", ItemType = "Gun", Rarity = "Godly" },
    ["SwirlyGunBlue"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=9552060741", ItemID = 9552060741, ItemName = "Blue Swirly", ItemType = "Gun", Rarity = "Unique" },
    ["SwirlyGunBronze"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=9552063524", ItemID = 9552063524, ItemName = "Bronze Swirly", ItemType = "Gun", Rarity = "Unique" },
    ["SwirlyGunChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=8311453396", ItemID = 8311393414, ItemName = "Swirly Gun", ItemType = "Gun", Rarity = "Godly" },
    ["SwirlyGunGold"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=9552065167", ItemID = 9552065167, ItemName = "Gold Swirly", ItemType = "Gun", Rarity = "Unique" },
    ["SwirlyGunSilver"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=9552064240", ItemID = 9552064240, ItemName = "Silver Swirly", ItemType = "Gun", Rarity = "Unique" },
    ["Synthwave_Ancient"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=133828016595037", ItemID = 133828016595037, ItemName = "Synthwave", ItemType = "Knife", Rarity = "Ancient" },
    ["Synthwave_Blue"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=122762984016505", ItemID = 122762984016505, ItemName = "Blue Synthwave", ItemType = "Knife", Rarity = "Unique" },
    ["Synthwave_Bronze"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=72230744607038", ItemID = 72230744607038, ItemName = "Bronze Synthwave", ItemType = "Knife", Rarity = "Unique" },
    ["Synthwave_Godly"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=116075729415230", ItemID = 15683175970, ItemName = "Synthwave", ItemType = "Knife", Rarity = "Godly" },
    ["Synthwave_Gold"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=138834911796124", ItemID = 138834911796124, ItemName = "Gold Synthwave", ItemType = "Knife", Rarity = "Unique" },
    ["Synthwave_Silver"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=103455022994358", ItemID = 103455022994358, ItemName = "Silver Synthwave", ItemType = "Knife", Rarity = "Unique" },
    ["TheSeer"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3184139765", ItemID = 198441783, ItemName = "Seer", ItemType = "Knife", Rarity = "Godly" },
    ["Tides"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3187398809", ItemID = 473569625, ItemName = "Tides", ItemType = "Knife", Rarity = "Godly" },
    ["TidesChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3187398906", ItemID = 3187394934, ItemName = "Tides", ItemType = "Knife", Rarity = "Godly" },
    ["TravelerAxe"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=15070870271", ItemID = 15070870271, ItemName = "Traveler's Axe", ItemType = "Knife", Rarity = "Ancient" },
    ["TravelerAxeBronze"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=15695407020", ItemID = 15695407020, ItemName = "Bronze Traveler's", ItemType = "Knife", Rarity = "Unique" },
    ["TravelerAxeGold"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=15695408631", ItemID = 15695408631, ItemName = "Gold Traveler's", ItemType = "Knife", Rarity = "Unique" },
    ["TravelerAxeRed"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=15695405379", ItemID = 15695405379, ItemName = "Red Traveler's", ItemType = "Knife", Rarity = "Unique" },
    ["TravelerAxeSilver"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=15695407742", ItemID = 15695407742, ItemName = "Silver Traveler's", ItemType = "Knife", Rarity = "Unique" },
    ["TravelerGun"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=15091442039", ItemID = 15091442039, ItemName = "Traveler's Gun", ItemType = "Gun", Rarity = "Godly" },
    ["TravelerGunChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=15097920149", ItemID = 15097897227, ItemName = "Traveler's Gun", ItemType = "Gun", Rarity = "Godly" },
    ["Treat"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=131626924640663", ItemID = 131626924640663, ItemName = "Treat", ItemType = "Gun", Rarity = "Godly" },
    ["TreatChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=98449489175264", ItemID = 131626924640663, ItemName = "Treat", ItemType = "Gun", Rarity = "Godly" },
    ["TreeGun2023"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=15694357721", ItemID = 15682703596, ItemName = "Evergun", ItemType = "Gun", Rarity = "Godly" },
    ["TreeGun2023Chroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=15694208971", ItemID = 15682703596, ItemName = "Evergun", ItemType = "Gun", Rarity = "Godly" },
    ["TreeKnife2023"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=15694357137", ItemID = 15667157715, ItemName = "Evergreen", ItemType = "Knife", Rarity = "Godly" },
    ["TreeKnife2023Chroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=15694192241", ItemID = 15694110573, ItemName = "Evergreen", ItemType = "Knife", Rarity = "Godly" },
    ["Turkey2023"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=15413162319", ItemID = 15413149176, ItemName = "Turkey", ItemType = "Knife", Rarity = "Godly" },
    ["UFOKnife"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=77607127867154", ItemID = 77607127867154, ItemName = "Alienbeam", ItemType = "Knife", Rarity = "Godly" },
    ["UFOKnifeChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=104256106059730", ItemID = 77607127867154, ItemName = "Alienbeam", ItemType = "Knife", Rarity = "Godly" },
    ["VampireAxe"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=130837676383567", ItemID = 130837676383567, ItemName = "Vampire's Axe", ItemType = "Knife", Rarity = "Ancient" },
    ["VampireAxe_Bronze"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=124355442556907", ItemID = 130837676383567, ItemName = "Bronze Vampire's Axe", ItemType = "Knife", Rarity = "Unique" },
    ["VampireAxe_Gold"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=78223003853564", ItemID = 130837676383567, ItemName = "Gold Vampire's Axe", ItemType = "Knife", Rarity = "Unique" },
    ["VampireAxe_Purple"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=131000108157235", ItemID = 130837676383567, ItemName = "Purple Vampire's Axe", ItemType = "Knife", Rarity = "Unique" },
    ["VampireAxe_Silver"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=112808340410054", ItemID = 130837676383567, ItemName = "Silver Vampire's Axe", ItemType = "Knife", Rarity = "Unique" },
    ["VampireGun"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=90274872705656", ItemID = 90274872705656, ItemName = "Vampire's Gun", ItemType = "Gun", Rarity = "Godly" },
    ["VampireGunChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=85107391551890", ItemID = 90274872705656, ItemName = "Vampire's Gun", ItemType = "Gun", Rarity = "Godly" },
    ["VampiresEdge"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=5873256998", ItemID = 5873256998, ItemName = "Vampire's Edge", ItemType = "Knife", Rarity = "Godly" },
    ["Virtual"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=386276987", ItemID = 386276987, ItemName = "Virtual", ItemType = "Knife", Rarity = "Godly" },
    ["Watergun"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=18351388416", ItemID = 18351388416, ItemName = "Watergun", ItemType = "Gun", Rarity = "Godly" },
    ["WatergunChroma"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=18351465514", ItemID = 18351401528, ItemName = "Watergun", ItemType = "Gun", Rarity = "Godly" },
    ["Waves_K"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=13933066522", ItemID = 13945892398, ItemName = "Waves", ItemType = "Knife", Rarity = "Godly" },
    ["WintersEdge"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=1268708987", ItemID = 1268708987, ItemName = "Winter's Edge", ItemType = "Knife", Rarity = "Godly" },
    ["WraithGun"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=75233248021696", ItemID = 75233248021696, ItemName = "Soul", ItemType = "Gun", Rarity = "Godly" },
    ["WraithKnife"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=107190526940939", ItemID = 107190526940939, ItemName = "Spirit", ItemType = "Knife", Rarity = "Godly" },
    ["XenoGun"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=96859273002742", ItemID = 79722325448464, ItemName = "Xenoshot", ItemType = "Gun", Rarity = "Godly" },
    ["XenoKnife"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=115021756767182", ItemID = 100576599313371, ItemName = "Xenoknife", ItemType = "Knife", Rarity = "Godly" },
    ["Xmas"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=332077449", ItemID = 473572568, ItemName = "Xmas", ItemType = "Knife", Rarity = "Godly" },
    ["YellowSeer"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=3184139648", ItemID = 3184124768, ItemName = "Yellow Seer", ItemType = "Knife", Rarity = "Godly" },
    ["ZombieBat"] = { Image = "rbxthumb://type=Asset&w=150&h=150&id=11229814357", ItemID = 11229814357, ItemName = "Bat", ItemType = "Knife", Rarity = "Godly" },
}

local function makeMeshPart(name)
    local d = MESH_DB[name]
    if not d then return nil end
    if state.templates[name] then return state.templates[name] end
    local part = Instance.new("Part")
    part.Name = name
    part.Size = Vector3.new(1, 1, 1)
    part.CanCollide = false
    local mesh = Instance.new("SpecialMesh")
    mesh.MeshType = Enum.MeshType.FileMesh
    mesh.MeshId = d.mesh or d[1]
    mesh.TextureId = d.tex or d[2] or ""
    mesh.Scale = Vector3.new(d.sx or d[3] or 1, d.sy or d[4] or 1, d.sz or d[5] or 1)
    mesh.Parent = part
    state.templates[name] = part
    return part
end

local visualTargets

-- Draws the weapon as its own welded SpecialMesh part on top of the game's handle and hides the handle's look.
-- Used when the handle is a MeshPart (its MeshId cannot be re-scaled, a new mesh gets stretched to the old size)
-- or when writing the mesh did not stick.
local function overlayMesh(target, part, meshId, texId, scale)
    local okAll = pcall(function()
        restoreSkin(target)
        local folder = Instance.new("Folder")
        folder.Name = SKIN_TAG
        local m = Instance.new("Part")
        m.Name = "ViskiSkinMesh"
        m.Size = Vector3.new(1, 1, 1)
        m.Color = Color3.new(1, 1, 1)
        m.Anchored, m.CanCollide, m.CanTouch, m.Massless = false, false, false, true
        pcall(function() m.CanQuery = false end)
        local mesh = Instance.new("SpecialMesh")
        mesh.MeshType = Enum.MeshType.FileMesh
        mesh.MeshId = meshId
        mesh.TextureId = (type(texId) == "string") and texId or ""
        mesh.Scale = (typeof(scale) == "Vector3") and scale or Vector3.new(1, 1, 1)
        mesh.Parent = m
        m.CFrame = part.CFrame
        local w = Instance.new("Weld")
        w.Part0, w.Part1, w.C0 = part, m, CFrame.new()
        w.Parent = m
        m.Parent = folder
        local list = target:GetDescendants()
        list[#list + 1] = target
        for _, d in ipairs(list) do
            if d:IsA("BasePart") or d:IsA("Decal") or d:IsA("Texture") then
                if d:GetAttribute("NoirOrigT") == nil then d:SetAttribute("NoirOrigT", d.Transparency) end
                pcall(function() d.Transparency = 1 end)
            end
        end
        folder.Parent = target
        target:SetAttribute("ViskiOverlay", tostring(meshId) .. "|" .. tostring(texId))
    end)
    return okAll
end

local function applyMeshDirect(kind, meshId, texId, scale)
    if type(meshId) ~= "string" or meshId == "" then return false end
    local ok = false
    local sig = meshId .. "|" .. tostring(texId)
    for _, target in ipairs(visualTargets(kind)) do
        local part = getAnchor(target)
        if part then
            if target:GetAttribute("ViskiOverlay") == sig and target:FindFirstChild(SKIN_TAG) then
                ok = true -- already drawn, nothing to rewrite
            elseif part:IsA("MeshPart") then
                if overlayMesh(target, part, meshId, texId, scale) then ok = true end
            else
                local mesh = part:FindFirstChildOfClass("SpecialMesh")
                if mesh and mesh.MeshId == meshId then
                    ok = true
                else
                    pcall(function()
                        if not mesh then
                            mesh = Instance.new("SpecialMesh")
                            mesh.MeshType = Enum.MeshType.FileMesh
                            mesh.Name = "Mesh"
                            mesh.Parent = part
                        end
                        if mesh:GetAttribute("NoirOrigMesh") == nil then
                            mesh:SetAttribute("NoirOrigMesh", mesh.MeshId)
                            mesh:SetAttribute("NoirOrigTex", mesh.TextureId)
                        end
                        mesh.MeshId = meshId
                        if type(texId) == "string" and texId ~= "" then mesh.TextureId = texId end
                        if typeof(scale) == "Vector3" then mesh.Scale = scale end
                    end)
                    if mesh and mesh.Parent and mesh.MeshId == meshId then
                        part:SetAttribute("NoirMesh", meshId)
                        ok = true
                    elseif overlayMesh(target, part, meshId, texId, scale) then
                        ok = true
                    end
                end
            end
        end
    end
    return ok
end

-- Reverts mesh/texture overrides written by applyMeshDirect (used by Enable off).
local function restoreMeshOverride(container)
    if not container then return end
    local list = container:GetDescendants()
    list[#list + 1] = container
    for _, d in ipairs(list) do
        local om = d:GetAttribute("NoirOrigMesh")
        if om ~= nil then
            pcall(function()
                d.MeshId = om
                local ot = d:GetAttribute("NoirOrigTex")
                if ot ~= nil then
                    if d:IsA("MeshPart") then d.TextureID = ot else d.TextureId = ot end
                end
            end)
            d:SetAttribute("NoirOrigMesh", nil)
            d:SetAttribute("NoirOrigTex", nil)
        end
        if d:GetAttribute("NoirMesh") ~= nil then d:SetAttribute("NoirMesh", nil) end
    end
end

local function extractMesh(inst)
    local meshId, texId, scale
    local function take(obj)
        if not obj then return false end
        if obj:IsA("SpecialMesh") and obj.MeshId ~= "" then
            meshId, texId, scale = obj.MeshId, obj.TextureId, obj.Scale
            return true
        end
        if obj:IsA("MeshPart") and obj.MeshId ~= "" then
            meshId, texId = obj.MeshId, obj.TextureID
            return true
        end
        return false
    end
    if take(inst) then return meshId, texId, scale end
    local sm = inst:FindFirstChildOfClass("SpecialMesh")
    if take(sm) then return meshId, texId, scale end
    local handle = inst:FindFirstChild("Handle")
    if handle then
        if take(handle) then return meshId, texId, scale end
        if take(handle:FindFirstChildOfClass("SpecialMesh")) then return meshId, texId, scale end
    end
    pcall(function()
        for _, d in ipairs(inst:GetDescendants()) do
            if take(d) then return end
        end
    end)
    return meshId, texId, scale
end

local function resolveSkinName(name)
    if type(name) ~= "string" or name == "" then return nil end
    if JUNK_NAME[string.lower(name)] then return nil end
    for _, kind in ipairs({ "Knife", "Gun" }) do
        for _, item in ipairs(state.catalog[kind]) do
            if item.name == name or compactName(item.name) == compactName(name) then
                return item.name
            end
        end
    end
    if #name >= 2 and #name <= 42 then return name end
end

local function recordMesh(name, inst)
    if inst and (BODY_PART[inst.Name] or inst:FindFirstChildOfClass("Humanoid")) then return end
    local resolved = resolveSkinName(name)
    if not resolved then return end
    if inst then stashTemplate(resolved, inst) end
    local meshId, texId, scale = extractMesh(inst)
    if type(meshId) == "string" and meshId ~= "" then
        state.meshLib[resolved] = {
            mesh = meshId,
            tex = texId or "",
            sx = (scale and scale.X) or 1,
            sy = (scale and scale.Y) or 1,
            sz = (scale and scale.Z) or 1,
        }
    end
end

local function collectAllMeshes()
    pcall(capturePlayers)
    local function consider(inst)
        if not inst or inst.Name == "" then return end
        recordMesh(inst.Name, inst)
        local attr = inst:GetAttribute("ItemName") or inst:GetAttribute("SkinName")
        if type(attr) == "string" then recordMesh(attr, inst) end
    end
    for _, root in ipairs({ ReplicatedStorage, game:GetService("Lighting"), Workspace, game:GetService("StarterPack"), game:GetService("ReplicatedFirst") }) do
        pcall(function()
            for _, inst in ipairs(root:GetDescendants()) do consider(inst) end
        end)
    end
    pcall(function()
        if type(getnilinstances) ~= "function" then return end
        for _, inst in ipairs(getnilinstances()) do consider(inst) end
    end)
    for _, plr in ipairs(Players:GetPlayers()) do
        local char = plr.Character
        if char then
            for _, slot in ipairs({ "Knife", "Gun" }) do
                local name = plr == LocalPlayer and equippedName(slot) or nil
                local tool = char:FindFirstChild(slot)
                if tool then recordMesh(name or tool:GetAttribute("ItemName") or tool.Name, tool) end
                local display = getDisplayObj(char, slot)
                if display then recordMesh(name or display:GetAttribute("ItemName") or display.Name, display) end
            end
        end
    end
    local n = 0
    for _ in pairs(state.meshLib) do n += 1 end
    save()
    return n
end

local function loadModel(name, kind)
    local built = makeMeshPart(name)
    if built then return built end
    do
        local c = CATALOG_DB[name]
        local id = type(c) == "table" and tonumber(c.ItemID) or tonumber(c)
        if id then
            local obj = tryGetObjects(id)
            if obj then
                state.templates[name] = obj
                return obj
            end
        end
    end
    capturePlayers()
    local t = getTemplate(name)
    if t then return t end
    pcall(function()
        if type(getrenv) ~= "function" then return end
        local db = getrenv()._G and getrenv()._G.Database
        local item = db and raw(db, "Item")
        item = type(item) == "table" and (item[name] or (raw(item, kind) and raw(item, kind)[name]))
        if type(item) ~= "table" then return end
        for _, key in ipairs({ "AssetId", "ModelId", "MeshId", "AssetID", "Model", "Id", "ItemId" }) do
            local obj = tryGetObjects(raw(item, key))
            if obj then
                state.templates[name] = obj
                return
            end
        end
    end)
    t = getTemplate(name)
    if t then return t end
    task.wait(0.05)
    capturePlayers()
    t = getTemplate(name)
    if t then return t end
    -- (removed) stealViewport() fallback: it cloned whatever model was last in ANY ViewportFrame (an avatar limb among
    -- them), which is not the skin you picked. No model found = "No 3D model for ..." instead of a wrong object.
end

visualTargets = function(kind)
    local list, seen = {}, {}
    local function add(inst)
        if inst and not seen[inst] then
            seen[inst] = true
            list[#list + 1] = inst
        end
    end
    local character = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    local slot = kind == "Gun" and "Gun" or "Knife"
    if character then
        add(getDisplayObj(character, slot))
        add(character:FindFirstChild(slot))
        add(character:FindFirstChild(slot .. "Display"))
    end
    if backpack then add(backpack:FindFirstChild(slot)) end
    return list
end

local function catalogItem(kind, skinName)
    for _, item in ipairs(state.catalog[kind] or {}) do
        if item.name == skinName then return item end
    end
end

local function writePlayerData(kind, skinName)
    if type(skinName) ~= "string" or skinName == "" then return end
    local pd = playerData()
    if type(pd) ~= "table" then return end
    pcall(function()
        if kind == "Gun" then
            pd.Gun, pd.gun, pd.EquippedGun = skinName, skinName, skinName
        else
            pd.Knife, pd.knife, pd.EquippedKnife = skinName, skinName, skinName
        end
        local weapons = raw(pd, "Weapons") or raw(pd, "weapons")
        if type(weapons) ~= "table" then return end
        if type(raw(weapons, "Owned")) == "table" then weapons.Owned[skinName] = weapons.Owned[skinName] or 1 end
        local equipped = raw(weapons, "Equipped") or raw(weapons, "equipped")
        if type(equipped) == "table" then
            if kind == "Gun" then equipped.Gun = skinName; equipped.gun = skinName else equipped.Knife = skinName; equipped.knife = skinName end
        end
        if type(raw(weapons, "Current")) == "table" then
            if kind == "Gun" then weapons.Current.Gun = skinName else weapons.Current.Knife = skinName end
        end
    end)
end

local function skinIcon(skinName)
    if type(skinName) ~= "string" or skinName == "" then return "" end
    local c = CATALOG_DB[skinName]
    if type(c) ~= "table" then
        local db = MESH_DB[skinName]
        local want = db and db.name or skinName
        for _, v in pairs(CATALOG_DB) do
            if type(v) == "table" and (v.ItemName == skinName or v.ItemName == want) then
                c = v
                break
            end
        end
    end
    if type(c) == "table" and type(c.Image) == "string" and c.Image ~= "" then return c.Image end
    local db = MESH_DB[skinName]
    local id = 0
    if type(c) == "table" then id = tonumber(c.ItemID) or 0 end
    if id == 0 and type(db) == "table" then id = tonumber(db.itemid) or 0 end
    if id and id > 0 then return "rbxthumb://type=Asset&w=150&h=150&id=" .. tostring(id) end
    return ""
end

local function eachSlotTool(kind, fn)
    local slot = kind == "Gun" and "Gun" or "Knife"
    local character = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if character then
        local t = character:FindFirstChild(slot)
        if t then fn(t) end
    end
    if backpack then
        local t = backpack:FindFirstChild(slot)
        if t then fn(t) end
    end
end

local function applyGrip(kind, db)
    if type(db) ~= "table" or type(db.grip) ~= "table" or #db.grip < 12 then return end
    local g = db.grip
    pcall(function()
        eachSlotTool(kind, function(tool)
            if tool:IsA("Tool") then
                tool.Grip = CFrame.new(g[1], g[2], g[3], g[4], g[5], g[6], g[7], g[8], g[9], g[10], g[11], g[12])
            end
        end)
    end)
end

local hudIconCache = { Equip = nil, Throw = nil, EquipGun = nil, EquipKnife = nil, scanned = 0 }
local inventoryGuiIconCache = setmetatable({}, { __mode = "k" })
local toolTextureCache = setmetatable({}, { __mode = "k" })
local lastHud = { Gun = "", Knife = "" }
local DEFAULT_MARK = {
    Gun = { "126534866", "198042673", "95356090" },
    Knife = { "12222216", "121944778" },
}

local function isNoirGui(inst)
    local p = inst
    for _ = 1, 14 do
        if not p then return false end
        local n = p.Name
        if n == "SkinsContent" or n == "NOIR" or n == "NoirHub" then return true end
        p = p.Parent
    end
    return false
end

local function setIconTree(obj, img)
    if not obj or not obj.Parent then return end
    local function paint(c)
        if c.Image == img then return end
        if not inventoryGuiIconCache[c] then inventoryGuiIconCache[c] = c.Image end
        c.Image = img
    end
    if obj:IsA("ImageButton") or obj:IsA("ImageLabel") then paint(obj) end
    for _, c in ipairs(obj:GetDescendants()) do
        if c:IsA("ImageButton") or c:IsA("ImageLabel") then paint(c) end
    end
end

local function cacheHudIcons()
    local function alive(o) return o ~= nil and o.Parent ~= nil end
    if alive(hudIconCache.Equip) and alive(hudIconCache.Throw) and alive(hudIconCache.EquipGun) and alive(hudIconCache.EquipKnife) then return end
    if os.clock() - hudIconCache.scanned < 2 then return end -- full GUI scans are not free
    hudIconCache.scanned = os.clock()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return end
    pcall(function()
        local roots = {}
        for _, n in ipairs({ "MainGUI", "MainGui", "HUD", "GameGUI" }) do
            local g = pg:FindFirstChild(n)
            if g then roots[#roots + 1] = g end
        end
        if #roots == 0 then
            for _, g in ipairs(pg:GetChildren()) do
                if g:IsA("ScreenGui") and g.Name ~= "SkinsContent" then
                    roots[#roots + 1] = g
                    if #roots >= 2 then break end
                end
            end
        end
        for _, root in ipairs(roots) do
            for _, d in ipairs(root:GetDescendants()) do
                if d:IsA("TextLabel") or d:IsA("TextButton") then
                    local t = string.lower((string.gsub(d.Text or "", "%s+", "")))
                    local slot
                    if t == "equip" then slot = "Equip"
                    elseif t == "throw" then slot = "Throw"
                    elseif t == "equipgun" then slot = "EquipGun"
                    elseif t == "equipknife" then slot = "EquipKnife" end
                    if slot then
                        local imgObj = d
                        while imgObj and not (imgObj:IsA("ImageButton") or imgObj:IsA("ImageLabel")) do
                            imgObj = imgObj.Parent
                        end
                        if imgObj and not isNoirGui(imgObj) then hudIconCache[slot] = imgObj end
                    end
                end
            end
        end
    end)
end

local function cfFromList(g)
    if type(g) ~= "table" or #g < 12 then return nil end
    return CFrame.new(g[1], g[2], g[3], g[4], g[5], g[6], g[7], g[8], g[9], g[10], g[11], g[12])
end

local function applyHolster(kind, db)
    if type(db) ~= "table" then return end
    local cf = cfFromList(db.acf)
    if not cf then return end
    pcall(function()
        local character = LocalPlayer.Character
        if not character then return end
        local slot = kind == "Gun" and "Gun" or "Knife"
        local display = getDisplayObj(character, slot) or character:FindFirstChild(slot .. "Display")
        if not display then return end
        local att = (type(db.att) == "string" and db.att ~= "" and display:FindFirstChild(db.att, true))
            or display:FindFirstChild("CustomAttachment", true)
            or display:FindFirstChild("Attachment", true)
            or display:FindFirstChildWhichIsA("Attachment", true)
        if att and att:IsA("Attachment") then
            att.CFrame = cf
        end
    end)
end

local function findPath(root, path)
    local node = root
    for _, name in ipairs(path) do
        node = node and node:FindFirstChild(name)
        if not node then return nil end
    end
    return node
end

-- Only the small inventory / backpack subtrees are scanned (names taken from this game's UI dump), never the whole GUI.
-- true when inst sits inside a card / Equipped slot that the inventory-cards feature owns (the painter below must leave it alone)
local function viskiOwned(inst)
    local n = inst
    for _ = 1, 8 do
        if not n then return false end
        if n:GetAttribute("ViskiOwned") then return true end
        n = n.Parent
    end
    return false
end
local INVENTORY_ROOTS = { { "CrossPlatform", "Inventory" }, { "MainGUI", "Lobby", "Screens", "Inventory" }, { "BackpackUI" } }
local function inOtherSlot(obj, kind, root)
    if not kind then return false end
    local other = kind == "Gun" and "Knife" or "Gun"
    local n = obj
    while n and n ~= root do
        if n.Name == other then return true end
        n = n.Parent
    end
    return false
end
local function applyInventoryGuiIcon(skinName, img, kind)
    local roots = {}
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if pg then
        for _, path in ipairs(INVENTORY_ROOTS) do
            local r = findPath(pg, path)
            if r then roots[#roots + 1] = r end
        end
    end

    local wanted = compactName(skinName)
    for _, root in ipairs(roots) do
        for _, label in ipairs(root:GetDescendants()) do
            if (label:IsA("TextLabel") or label:IsA("TextButton")) and compactName(label.Text) == wanted and not viskiOwned(label) and not inOtherSlot(label, kind, root) then
                local node = label
                for _ = 1, 4 do
                    if not node then break end
                    local images = {}
                    if node:IsA("ImageLabel") or node:IsA("ImageButton") then
                        images[#images + 1] = node
                    end
                    for _, child in ipairs(node:GetDescendants()) do
                        if (child:IsA("ImageLabel") or child:IsA("ImageButton")) and not inOtherSlot(child, kind, root) then
                            images[#images + 1] = child
                        end
                    end
                    for _, child in ipairs(images) do
                        if not inventoryGuiIconCache[child] then inventoryGuiIconCache[child] = child.Image end
                        child.Image = img
                    end
                    node = node.Parent
                end
            end
        end
    end
end

local iconWant = {} -- kind -> image currently forced onto the HUD icons (cleared on restore)
local function restoreInventoryGuiIcons()
    for k in pairs(iconWant) do iconWant[k] = nil end
    for obj, original in pairs(inventoryGuiIconCache) do
        if obj and obj.Parent then pcall(function() obj.Image = original end) end
        inventoryGuiIconCache[obj] = nil
    end
    for tool, original in pairs(toolTextureCache) do
        if tool and tool.Parent then pcall(function() tool.TextureId = original end) end
        toolTextureCache[tool] = nil
    end
end

-- Exact icon locations in PlayerGui (from the inventory_ui_dump of this game). Each one is painted once and then only
-- re-painted when the game itself changes its Image again (property-changed event), so nothing runs per frame.
local HUD_TARGETS = {
    Gun = { { "MainGUI", "Game", "Gun" }, { "MainGUI", "Game", "Gun", "ImageLabel" } },
    Knife = {
        { "MainGUI", "Game", "Knife", "KnifeIcon" }, { "MainGUI", "Game", "Throw" }, { "MainGUI", "Game", "Throw", "KnifeIcon" },
        { "GameplayControlsUI", "TouchControls", "RightBar", "Throw", "ControlIcon" },
        { "GameplayControlsUI", "_", "TabletOld", "Knife", "KnifeIcon" }, { "GameplayControlsUI", "_", "TabletOld", "Throw", "KnifeIcon" },
    },
    -- the single "Equip" button of the touch bar shows whichever weapon you carry
    Equip = { { "GameplayControlsUI", "TouchControls", "RightBar", "EquipWeapon", "ControlIcon" } },
}
local hudWatch = setmetatable({}, { __mode = "k" })
local hudConns = {}

local function paintIcon(obj, img)
    if not (obj and obj.Parent) or obj.Image == img then return end
    if not inventoryGuiIconCache[obj] then inventoryGuiIconCache[obj] = obj.Image end
    obj.Image = img
end

local function watchIcon(obj, group)
    if hudWatch[obj] then return end
    local conn = obj:GetPropertyChangedSignal("Image"):Connect(function()
        local want = iconWant[group]
        if want and state.enabled and obj.Image ~= want then
            task.defer(function() paintIcon(obj, want) end)
        end
    end)
    hudWatch[obj] = conn
    hudConns[#hudConns + 1] = conn
end

local function paintHud(kind, img)
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return end
    iconWant[kind] = img
    for _, path in ipairs(HUD_TARGETS[kind] or {}) do
        local obj = findPath(pg, path)
        if obj and (obj:IsA("ImageLabel") or obj:IsA("ImageButton")) then
            paintIcon(obj, img)
            watchIcon(obj, kind)
        end
    end
    -- touch "Equip Gun" / "Equip Knife" buttons: located by their visible text (no fixed path known), see cacheHudIcons
    pcall(cacheHudIcons)
    do
        local slotKey = kind == "Gun" and "EquipGun" or "EquipKnife"
        local btnIcon = hudIconCache[slotKey]
        if btnIcon and btnIcon.Parent and (btnIcon:IsA("ImageLabel") or btnIcon:IsA("ImageButton")) then
            iconWant[slotKey] = img
            paintIcon(btnIcon, img)
            watchIcon(btnIcon, slotKey)
        end
    end
    -- generic Equip button (the round HUD button that shows whatever is equipped): follows the weapon that
    -- exists in the character/backpack. Painted both via its fixed path (HUD_TARGETS.Equip) AND via the
    -- name-scan cache (hudIconCache.Equip, found by its "Equip" text, same lookup used for EquipGun/EquipKnife)
    -- since the two don't always resolve to the same GuiObject.
    local hasTool = false
    eachSlotTool(kind, function(tool) hasTool = true end)
    if hasTool then
        iconWant.Equip = img
        for _, path in ipairs(HUD_TARGETS.Equip) do
            local obj = findPath(pg, path)
            if obj and (obj:IsA("ImageLabel") or obj:IsA("ImageButton")) then
                paintIcon(obj, img)
                watchIcon(obj, "Equip")
            end
        end
        pcall(cacheHudIcons)
        local cached = hudIconCache.Equip
        if cached and cached.Parent and (cached:IsA("ImageLabel") or cached:IsA("ImageButton")) then
            paintIcon(cached, img)
            watchIcon(cached, "Equip")
        end
    end
end

-- full = also repaint the inventory screen / backpack item rows (small subtrees); full=false is the cheap HUD-only pass
local function applyIcons(kind, skinName, full)
    local img = skinIcon(skinName)
    if img == "" then return end
    pcall(function()
        eachSlotTool(kind, function(tool)
            if tool:IsA("Tool") then
                if toolTextureCache[tool] == nil then toolTextureCache[tool] = tool.TextureId end
                if tool.TextureId ~= img then tool.TextureId = img end -- local Tool icon (BackpackUI reads it)
            end
        end)
    end)
    pcall(paintHud, kind, img)
    if full ~= false then
        pcall(function()
            eachSlotTool(kind, function(tool) applyInventoryGuiIcon(tool.Name, img, kind) end)
            applyInventoryGuiIcon(equippedName(kind) or skinName, img, kind)
            applyInventoryGuiIcon(skinName, img, kind)
        end)
    end
    lastHud[kind] = img
end

-- Effective shot FX for a skin db: sound falls back to the skin's own shoot
-- sample, beam color falls back to the rarity color so EVERY skin gets a
-- visible tracer color and (when known) its own shot sound.
local function fxOf(db, kind)
    local snd = nil
    if kind == "Gun" then
        if type(db.snd) == "string" and db.snd ~= "" and not string.find(db.snd, "90731824782499", 1, true) then
            snd = db.snd
        elseif type(db.shoot) == "string" and db.shoot ~= "" then
            snd = db.shoot
        end
    elseif type(db.snd) == "string" and db.snd ~= "" and not string.find(db.snd, "90731824782499", 1, true) then
        snd = db.snd
    end
    local br, bg, bb = db.br, db.bg, db.bb
    if type(br) ~= "number" then
        local rc = RARITY_COLOR[db.rarity] or RARITY_COLOR.Godly
        br, bg, bb = rc.R, rc.G, rc.B
    end
    return snd, br, bg, bb
end

local function saveColorOrig(inst)
    if inst:GetAttribute("NoirOrigCol") == nil then
        pcall(function()
            local seq = inst.Color.Keypoints
            if seq and seq[1] then
                local c = seq[1].Color
                inst:SetAttribute("NoirOrigCol", tostring(c.R) .. "," .. tostring(c.G) .. "," .. tostring(c.B))
            end
        end)
    end
end

local function paintFXInst(inst, db, kind)
    if not inst or type(db) ~= "table" then return end
    local snd, br, bg, bb = fxOf(db, kind)
    if inst:IsA("Sound") and kind == "Gun" then
        local n = string.lower(inst.Name)
        local useId = nil
        if string.find(n, "reload") and type(db.reload) == "string" and db.reload ~= "" then
            useId = db.reload
        elseif snd and (string.find(n, "shoot") or string.find(n, "shot") or string.find(n, "fire") or string.find(n, "alt") or string.find(n, "pew") or n == "sound" or string.find(n, "gun")) then
            useId = snd
        end
        if useId then
            if inst:GetAttribute("NoirOrigSnd") == nil then
                inst:SetAttribute("NoirOrigSnd", inst.SoundId)
                inst:SetAttribute("NoirOrigSpd", inst.PlaybackSpeed)
            end
            inst.SoundId = useId
            if type(db.spd) == "number" and useId == snd then inst.PlaybackSpeed = db.spd end
        end
    elseif inst:IsA("Beam") or inst:IsA("Trail") or inst:IsA("ParticleEmitter") then
        saveColorOrig(inst)
        local col = Color3.new(br, bg or 1, bb or 1)
        pcall(function() inst.Color = ColorSequence.new(col) end)
        if inst:IsA("Beam") then
            if type(db.btex) == "string" and db.btex ~= "" then
                if inst:GetAttribute("NoirOrigBTex") == nil then inst:SetAttribute("NoirOrigBTex", inst.Texture) end
                inst.Texture = db.btex
            end
            if type(db.bw) == "number" then
                if inst:GetAttribute("NoirOrigBW") == nil then inst:SetAttribute("NoirOrigBW", inst.Width0) end
                inst.Width0 = db.bw inst.Width1 = db.bw
            end
        end
    elseif inst:IsA("BasePart") then
        local n = string.lower(inst.Name)
        if string.find(n, "bullet") or string.find(n, "tracer") or string.find(n, "laser") or string.find(n, "shot") or string.find(n, "beam") or string.find(n, "pew") then
            pcall(function() inst.Color = Color3.new(br, bg or 1, bb or 1) end)
        end
    end
end

-- Reverts every FX override paintFXInst left behind (used by Enable off).
local function restoreFXOverrides(container)
    if not container then return end
    local list = container:GetDescendants()
    list[#list + 1] = container
    for _, d in ipairs(list) do
        local osnd = d:GetAttribute("NoirOrigSnd")
        if osnd ~= nil then
            pcall(function() d.SoundId = osnd end)
            local spd = d:GetAttribute("NoirOrigSpd")
            if type(spd) == "number" then pcall(function() d.PlaybackSpeed = spd end) end
            d:SetAttribute("NoirOrigSnd", nil)
            d:SetAttribute("NoirOrigSpd", nil)
        end
        local oc = d:GetAttribute("NoirOrigCol")
        if oc ~= nil then
            local r, g, b = string.match(oc, "([%d.e%-]+),([%d.e%-]+),([%d.e%-]+)")
            if r then pcall(function() d.Color = ColorSequence.new(Color3.new(tonumber(r), tonumber(g), tonumber(b))) end) end
            d:SetAttribute("NoirOrigCol", nil)
        end
        local otex = d:GetAttribute("NoirOrigBTex")
        if otex ~= nil then
            pcall(function() d.Texture = otex end)
            d:SetAttribute("NoirOrigBTex", nil)
        end
        local ow = d:GetAttribute("NoirOrigBW")
        if type(ow) == "number" then
            pcall(function() d.Width0 = ow d.Width1 = ow end)
            d:SetAttribute("NoirOrigBW", nil)
        end
    end
end

local armShotListen
local applyKind
local function applyFX(kind, db)
    if type(db) ~= "table" then return end
    pcall(function()
        eachSlotTool(kind, function(tool)
            for _, d in ipairs(tool:GetDescendants()) do paintFXInst(d, db, kind) end
            if kind == "Gun" and not tool:GetAttribute("NoirShotHook") then
                tool:SetAttribute("NoirShotHook", true)
                tool.Activated:Connect(function()
                    if state.enabled then armShotListen() end
                end)
            end
            -- The game re-asserts the real skin when a tool is equipped; re-apply
            -- ours right after equip so the chosen skin always sticks.
            if not tool:GetAttribute("NoirEquipHook") then
                tool:SetAttribute("NoirEquipHook", true)
                tool.Equipped:Connect(function()
                    if state.enabled then
                        task.delay(0.12, function()
                            if state.enabled then applyKind(kind, false, true) end
                        end)
                    end
                end)
            end
        end)
        local character = LocalPlayer.Character
        if character then
            local slot = kind == "Gun" and "Gun" or "Knife"
            local display = getDisplayObj(character, slot)
            if display then
                for _, d in ipairs(display:GetDescendants()) do paintFXInst(d, db, kind) end
            end
        end
    end)
end

local noirAnimTrack
local function applyHoldAnim()
end

applyKind = function(kind, allowLoad, light)
    if not state.enabled then return false end
    local skinName = kind == "Gun" and state.selectedGun or state.selectedKnife
    if type(skinName) ~= "string" or skinName == "" then return false end
    -- Client-side visual only: do not alter PlayerData or ownership.
    local db = MESH_DB[skinName]
    if db and db.kind and db.kind ~= kind then return false end -- never paint a gun mesh on the knife slot (or the reverse)
    if db then
        local scale = Vector3.new(db.sx or db[3] or 1, db.sy or db[4] or 1, db.sz or db[5] or 1)
        local painted = applyMeshDirect(kind, db.mesh or db[1], db.tex or db[2], scale)
        if not state.traced then state.traced = {} end
        if not state.traced[kind .. skinName] then
            state.traced[kind .. skinName] = true
            print(string.format("[Viski skin] %s '%s' -> MESH_DB mesh=%s tex=%s painted=%s", kind, skinName, tostring(db.mesh), tostring(db.tex), tostring(painted)))
        end
        applyGrip(kind, db)
        applyHolster(kind, db)
        if not light then
            applyIcons(kind, skinName)
            applyFX(kind, db)
        end
        if painted or light then return true end
    end
    local lib = state.meshLib[skinName]
    if lib and lib.mesh then
        if applyMeshDirect(kind, lib.mesh, lib.tex, Vector3.new(lib.sx or 1, lib.sy or 1, lib.sz or 1)) then return true end
    end
    local template = getTemplate(skinName)
    if not template and allowLoad then template = loadModel(skinName, kind) end
    if not template then return false end
    print(string.format("[Viski skin] %s '%s' -> template %s (%s)", kind, skinName, tostring(template.Name), template.ClassName))
    local ok = false
    for _, target in ipairs(visualTargets(kind)) do
        if target ~= template then
            if target:GetAttribute("NoirSkin") ~= skinName then
                restoreSkin(target)
                if applySkinCore(target, template) then
                    target:SetAttribute("NoirSkin", skinName)
                    ok = true
                end
            else
                ok = true
            end
        end
    end
    if light then return ok end
    applyGrip(kind, MESH_DB[skinName])
    applyHolster(kind, MESH_DB[skinName])
    applyIcons(kind, skinName)
    applyFX(kind, MESH_DB[skinName])
    return ok
end

local function applyAll(light)
    if state.applying or not state.enabled then return end
    state.applying = true
    pcall(function()
        applyKind("Knife", false, light)
        applyKind("Gun", false, light)
    end)
    state.applying = false
end

local InvCards = {} -- filled in by the INVENTORY CARDS block further down

-- Full revert: removes cloned skin folders, restores original meshes/textures
-- and every beam/sound override, so disabling Enable gives back stock weapons.
local function restoreAll()
    pcall(function()
        if InvCards.clear then InvCards.clear() end
        restoreInventoryGuiIcons()
        for _, kind in ipairs({ "Knife", "Gun" }) do
            eachSlotTool(kind, function(tool)
                restoreSkin(tool)
                restoreMeshOverride(tool)
                restoreFXOverrides(tool)
            end)
            local character = LocalPlayer.Character
            if character then
                local display = getDisplayObj(character, kind)
                if display then
                    restoreSkin(display)
                    restoreMeshOverride(display)
                    restoreFXOverrides(display)
                end
                restoreMeshOverride(character)
                restoreFXOverrides(character)
            end
        end
    end)
end

-- UI
local page = New("Frame", { Parent = CTX.holder, Name = "ViskiSkinsContent", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
if CTX.scroll then CTX.scroll.Visible = false end

local root = New("Frame", { Parent = page, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true })

-- Inventory Changer has two inner tabs: Settings and Skins.
local innerTabs = New("Frame", {
    Parent = root, Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 38),
    BackgroundTransparency = 1
})
local innerTabLayout = New("UIListLayout", {
    Parent = innerTabs, FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder
})
local innerContent = New("Frame", {
    Parent = root, Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 1, -44),
    BackgroundTransparency = 1, ClipsDescendants = true
})
local settingsPage = New("Frame", {
    Parent = innerContent, Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1, Visible = true
})
local skinsPage = New("Frame", {
    Parent = innerContent, Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1, Visible = false, ClipsDescendants = true
})
local function makeInnerTab(label, order)
    local b = New("TextButton", {
        Parent = innerTabs, Size = UDim2.new(0.5, -4, 1, 0), LayoutOrder = order,
        BackgroundColor3 = C.surface, Text = label, TextColor3 = C.text,
        TextSize = 13, Font = FONT_HEAD, AutoButtonColor = false
    })
    corner(b, 9); stroke(b, C.border, .45)
    return b
end
local settingsTabButton = makeInnerTab("Settings", 1)
local skinsTabButton = makeInnerTab("Skins", 2)
local activeInnerTab = "Settings"
local function selectInnerTab(which)
    activeInnerTab = which
    settingsPage.Visible = which == "Settings"
    skinsPage.Visible = which == "Skins"
    settingsTabButton.BackgroundColor3 = which == "Settings" and C.accent or C.surface
    skinsTabButton.BackgroundColor3 = which == "Skins" and C.accent or C.surface
    settingsTabButton.TextColor3 = which == "Settings" and Color3.new(1, 1, 1) or C.text
    skinsTabButton.TextColor3 = which == "Skins" and Color3.new(1, 1, 1) or C.text
end
settingsTabButton.Activated:Connect(function() selectInnerTab("Settings") end)
skinsTabButton.Activated:Connect(function() selectInnerTab("Skins") end)
selectInnerTab("Settings")

local header = New("Frame", { Parent = settingsPage, Size = UDim2.new(1, 0, 0, 184), BackgroundTransparency = 1 })
do local t = text(header, "SKINCHANGER", 18, UDim2.fromOffset(4, 2)); pcall(function() t.Font = FONT_HEAD; t.TextSize = 20 end) end
text(header, "Local-only weapon appearance and inventory icons.", 11, UDim2.fromOffset(4, 26), true)

local function makeToggle(parent, label, position, initial, callback)
    local holder = New("TextButton", {
        Parent = parent, Position = position, Size = UDim2.fromOffset(260, 46),
        BackgroundColor3 = C.surface, Text = "", AutoButtonColor = false, Active = true
    })
    corner(holder, 10); stroke(holder, C.border, .45)
    local labelNode = New("TextLabel", {
        Parent = holder, Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(1, -76, 1, 0),
        BackgroundTransparency = 1, Text = label, TextColor3 = C.text,
        TextSize = 13, Font = FONT_BOLD,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd
    })
    local pill = New("Frame", {
        Parent = holder, AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(42, 26),
        BackgroundColor3 = initial and C.accent or C.off
    })
    corner(pill, 13); stroke(pill, C.border, .5)
    local dot = New("Frame", {
        Parent = pill, Position = initial and UDim2.fromOffset(23, 6) or UDim2.fromOffset(3, 6),
        Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.new(1, 1, 1)
    })
    corner(dot, 7)
    local on = initial == true
    local last = 0
    local function set(v)
        on = v == true
        pill.BackgroundColor3 = on and C.accent or C.off
        dot.Position = on and UDim2.fromOffset(25, 6) or UDim2.fromOffset(3, 6)
        callback(on)
    end
    local function tap()
        local now = os.clock()
        if now - last < .22 then return end
        last = now
        set(not on)
    end
    holder.Activated:Connect(tap)
    local function resize(x, y, width, compact)
        holder.Position = UDim2.fromOffset(x, y)
        holder.Size = UDim2.fromOffset(width, 46)
        labelNode.Size = UDim2.new(1, -76, 1, 0)
        labelNode.TextSize = compact and 12 or 13
        pill.Position = UDim2.new(1, -12, .5, 0)
    end
    return set, resize
end

local setEnable, resizeEnable = makeToggle(header, "Enable Skin Changer", UDim2.fromOffset(4, 64), state.enabled, function(v)
    state.enabled = v
    save()
    if v then
        applyAll()
        if InvCards.sync then InvCards.sync() end
    else
        restoreAll()
    end
end)
local setKeep, resizeKeep = makeToggle(header, "Keep Skin Applied", UDim2.fromOffset(4, 118), state.keep, function(v)
    state.keep = v
    save()
end)

local toolbar, gridHost
local compactSkinLayout = false
local skinHeaderHeight = 40
local skinToolbarY = 0
local skinGridY = 40
local toolbarHidden = false
local function resizeHeaderControls()
    local width = math.max(1, header.AbsoluteSize.X)
    compactSkinLayout = width < 680
    skinHeaderHeight, skinToolbarY, skinGridY = 40, 0, 40
    header.Size = UDim2.new(1, 0, 0, 184)
    local rowWidth = math.max(180, width - 8)
    resizeEnable(4, 64, rowWidth, compactSkinLayout)
    resizeKeep(4, 118, rowWidth, compactSkinLayout)
    if toolbar then
        toolbar.Position = toolbarHidden and UDim2.fromOffset(0, -40)
            or UDim2.fromOffset(0, skinToolbarY)
    end
    if header then
        header.Position = UDim2.fromOffset(0, 0)
    end
    if gridHost then
        gridHost.Position = toolbarHidden and UDim2.fromOffset(0, 0)
            or UDim2.fromOffset(0, skinGridY)
        gridHost.Size = toolbarHidden and UDim2.new(1, 0, 1, 0)
            or UDim2.new(1, 0, 1, -skinGridY)
    end
end
header:GetPropertyChangedSignal("AbsoluteSize"):Connect(resizeHeaderControls)
task.defer(resizeHeaderControls)

toolbar = New("Frame", { Parent = skinsPage, Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, ZIndex = 5 })
local kindBar = New("Frame", { Parent = toolbar, Size = UDim2.fromOffset(188, 34), BackgroundColor3 = C.surface, ZIndex = 6 })
corner(kindBar, 10); stroke(kindBar, C.border, .45)
local function kindButton(label, x)
    local b = New("TextButton", { Parent = kindBar, Position = UDim2.fromOffset(x, 3), Size = UDim2.fromOffset(88, 28), BackgroundColor3 = C.surface, Text = label, TextColor3 = C.text, TextSize = 13, Font = FONT_HEAD, AutoButtonColor = false, ZIndex = 7 })
    corner(b, 8)
    return b
end
local knivesBtn = kindButton("Knives", 4)
local gunsBtn = kindButton("Guns", 96)

local search = New("TextBox", { Parent = toolbar, Position = UDim2.fromOffset(272, 0), Size = UDim2.new(1, -272, 0, 34), BackgroundColor3 = C.surface, Text = "", PlaceholderText = "Search skins by name...", TextColor3 = C.text, PlaceholderColor3 = C.dim, TextSize = 13, Font = Enum.Font.Gotham, ClearTextOnFocus = false })
corner(search, 10); stroke(search, C.border, .45)
state.getAllBtn = New("TextButton", {
    Parent = toolbar, Position = UDim2.fromOffset(196, 0), Size = UDim2.fromOffset(68, 34), BackgroundColor3 = C.accent,
    Text = "GET ALL", TextColor3 = Color3.new(1, 1, 1), TextSize = 12, Font = FONT_HEAD, AutoButtonColor = false, ZIndex = 6,
})
corner(state.getAllBtn, 10)
local countLabel = New("TextLabel", { Parent = toolbar, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 36), Size = UDim2.fromOffset(112, 4), BackgroundTransparency = 1, Text = "", TextColor3 = C.dim, TextSize = 10, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Right, Visible = false })

local function resizeSkinToolbar()
    local width = math.max(1, toolbar.AbsoluteSize.X)
    search.Size = UDim2.fromOffset(math.max(48, width - 272), 34)
    countLabel.Visible = width > 320
end
toolbar:GetPropertyChangedSignal("AbsoluteSize"):Connect(resizeSkinToolbar)
task.defer(resizeSkinToolbar)

gridHost = New("ScrollingFrame", { Parent = skinsPage, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -40), BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, ScrollingEnabled = true, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = C.accent, CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.None })
local grid = New("UIGridLayout", { Parent = gridHost, CellSize = UDim2.fromOffset(128, 132), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, FillDirectionMaxCells = 6 })
local function updateSkinCanvas()
    local content = grid.AbsoluteContentSize
    gridHost.CanvasSize = UDim2.fromOffset(0, math.max(0, content.Y + 24))
end
grid:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateSkinCanvas)
task.defer(updateSkinCanvas)
local function resizeSkinGrid()
    local width = math.max(1, gridHost.AbsoluteSize.X)
    local columns = math.clamp(math.floor((width + 10) / 138), 2, 6)
    local cellWidth = math.max(96, math.floor((width - 8 - (columns - 1) * 10) / columns))
    grid.FillDirectionMaxCells = columns
    grid.CellSize = UDim2.fromOffset(cellWidth, 132)
end
gridHost:GetPropertyChangedSignal("AbsoluteSize"):Connect(resizeSkinGrid)
task.defer(resizeSkinGrid)
task.defer(resizeHeaderControls)
-- Smoothly collapse the header + filters while scrolling; restore at the top.
local toolbarTween, headerTween, gridTween
local function cancelTween(t)
    if t then pcall(function() t:Cancel() end) end
end

local function setToolbarHidden(hidden)
    if toolbarHidden == hidden then return end
    toolbarHidden = hidden

    cancelTween(toolbarTween)
    cancelTween(gridTween)

    local info = TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    local toolbarTarget = hidden
        and UDim2.fromOffset(0, -140)
        or UDim2.fromOffset(0, 0)
    local gridPosition = hidden and UDim2.fromOffset(0, 0)
        or UDim2.fromOffset(0, skinGridY)
    local gridSize = hidden and UDim2.new(1, 0, 1, 0)
        or UDim2.new(1, 0, 1, -skinGridY)

    toolbarTween = TweenService:Create(toolbar, info, { Position = toolbarTarget })
    gridTween = TweenService:Create(gridHost, info, {
        Position = gridPosition,
        Size = gridSize
    })
    toolbarTween:Play()
    if headerTween then headerTween:Play() end
    gridTween:Play()
end

local function refreshToolbarFromScroll()
    local y = gridHost.CanvasPosition.Y
    if y > 12 then
        setToolbarHidden(true)
    elseif y <= 2 then
        setToolbarHidden(false)
    end
end

gridHost:GetPropertyChangedSignal("CanvasPosition"):Connect(refreshToolbarFromScroll)

-- Native scrolling works when a gesture starts on the skin grid. For gestures
-- beginning on the search/filter/header area, forward touch movement to the grid.
header.Active = true
toolbar.Active = true
gridHost.Active = true
gridHost.ScrollingEnabled = true
gridHost.ScrollingDirection = Enum.ScrollingDirection.Y
gridHost.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable

local settingsTouch
local settingsLastY
local settingsStartY
local settingsDragged = false

local function pointInside(gui, point)
    if not gui or not gui.Parent then return false end
    local p, size = gui.AbsolutePosition, gui.AbsoluteSize
    return point.X >= p.X and point.X <= p.X + size.X
        and point.Y >= p.Y and point.Y <= p.Y + size.Y
end

UIS.InputBegan:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.Touch then return end
    local pos = input.Position
    if activeInnerTab == "Skins" and pointInside(toolbar, pos) then
        settingsTouch = input
        settingsStartY = pos.Y
        settingsLastY = pos.Y
        settingsDragged = false
    end
end)

-- TouchMoved is used instead of relying only on InputChanged; on mobile this
-- consistently reports finger movement even when the gesture starts on a button.
UIS.TouchMoved:Connect(function(input)
    if not settingsTouch or input.UserInputType ~= Enum.UserInputType.Touch then return end
    local pos = input.Position
    local y = pos.Y
    local delta = settingsLastY - y

    if math.abs(y - settingsStartY) > 6 then
        settingsDragged = true
    end

    if settingsDragged and math.abs(delta) > 0 then
        local canvasHeight = math.max(gridHost.CanvasSize.Y.Offset, gridHost.AbsoluteCanvasSize.Y)
        local viewHeight = gridHost.AbsoluteWindowSize.Y
        local maxY = math.max(0, canvasHeight - viewHeight)
        gridHost.CanvasPosition = Vector2.new(
            0,
            math.clamp(gridHost.CanvasPosition.Y + delta, 0, maxY)
        )
    end
    settingsLastY = y
end)

UIS.TouchEnded:Connect(function(input)
    if settingsTouch and input.UserInputType == Enum.UserInputType.Touch then
        settingsTouch = nil
        settingsStartY = nil
        settingsLastY = nil
        settingsDragged = false
    end
end)

-- Recompute canvas after grid dimensions or card count changes.
local function refreshSkinCanvas()
    task.defer(function()
        if not gridHost or not grid then return end
        gridHost.CanvasSize = UDim2.fromOffset(
            0,
            math.max(0, grid.AbsoluteContentSize.Y + 24)
        )
        refreshToolbarFromScroll()
    end)
end
grid:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(refreshSkinCanvas)
gridHost:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(refreshSkinCanvas)
task.defer(refreshSkinCanvas)

New("UIPadding", { Parent = gridHost, PaddingBottom = UDim.new(0, 12) })

local function ownedInventorySet()
    local owned = {}
    local pd = playerData()
    if type(pd) ~= "table" then return owned end
    local weapons = raw(pd, "Weapons") or raw(pd, "weapons")
    local buckets = {}
    local ownedBucket = type(weapons) == "table" and (raw(weapons, "Owned") or raw(weapons, "owned")) or nil
    local invBucket = raw(pd, "Inventory") or raw(pd, "inventory")
    if type(ownedBucket) == "table" then buckets[#buckets + 1] = ownedBucket end
    if type(invBucket) == "table" then buckets[#buckets + 1] = invBucket end
    for _, bucket in ipairs(buckets) do
        if type(bucket) == "table" then
            for key, value in pairs(bucket) do
                local name
                if type(key) == "string" and (value == true or value == 1 or type(value) == "table") then
                    name = key
                elseif type(value) == "table" then
                    name = raw(value, "ItemName") or raw(value, "Name") or raw(value, "name")
                end
                if type(name) == "string" and name ~= "" then
                    owned[string.lower(name)] = true
                    owned[compactName(name)] = true
                end
            end
        end
    end
    -- Include currently equipped items even if the game omits them from Owned.
    for _, kind in ipairs({ "Knife", "Gun" }) do
        local equipped = equippedName(kind)
        if type(equipped) == "string" then
            owned[string.lower(equipped)] = true
            owned[compactName(equipped)] = true
        end
    end
    return owned
end

local function hasModel(item)
    local db = MESH_DB[item.name]
    if type(db) == "table" and type(db.mesh) == "string" and db.mesh ~= "" then return true end
    if (item.meshId or "") ~= "" then return true end
    return state.templates[compactName(item.name)] ~= nil or state.templates[item.name] ~= nil
end

local function currentList()
    local src = state.catalog[state.kind] or {}
    local out = {}
    local q = string.lower(state.query or "")
    for _, item in ipairs(src) do
        if hasModel(item) and (q == "" or string.find(string.lower(item.name), q, 1, true) or string.find(string.lower(item.displayName or item.name), q, 1, true)) then
            out[#out + 1] = item
        end
    end
    table.sort(out, state.cmp)
    return out, #src
end

local function selectedName()
    return state.kind == "Gun" and state.selectedGun or state.selectedKnife
end

local function paintKind()
    knivesBtn.BackgroundColor3 = state.kind == "Knife" and C.accent or C.surface
    gunsBtn.BackgroundColor3 = state.kind == "Gun" and C.accent or C.surface
end

-- ===== modern grid: image-only cards, thumbnail fallback chain, 3D preview, popup with the item name =====
local iconBusy = 0

local function iconCandidates(item)
    local list, seen = {}, {}
    local function add(v)
        if type(v) == "string" and v ~= "" and not seen[v] then seen[v] = true; list[#list + 1] = v end
    end
    add(item.image)
    add(skinIcon(item.name))
    local c = CATALOG_DB[item.name]
    local id = type(c) == "table" and tonumber(c.ItemID) or nil
    local db = MESH_DB[item.name]
    if (not id or id <= 0) and type(db) == "table" then id = tonumber(db.itemid) end
    if id and id > 0 then
        add("rbxthumb://type=Asset&w=150&h=150&id=" .. tostring(id))
        add("rbxthumb://type=Asset&w=420&h=420&id=" .. tostring(id))
        add("rbxassetid://" .. tostring(id))
    end
    return list
end

local function imageLoads(icon, src)
    icon.Image = src
    local status
    local ok = pcall(function()
        ContentProvider:PreloadAsync({ icon }, function(_, st) status = st end)
    end)
    if not icon.Parent then return false end
    if status == Enum.AssetFetchStatus.Success then return true end
    if status == nil then
        return ok and icon.IsLoaded == true
    end
    return false
end

local function buildPreview(host, item)
    local db = MESH_DB[item.name]
    if type(db) ~= "table" or type(db.mesh) ~= "string" or db.mesh == "" then return false end
    local vp = New("ViewportFrame", {
        Parent = host, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3,
        Ambient = Color3.fromRGB(170, 170, 180), LightColor = Color3.fromRGB(255, 255, 255),
        LightDirection = Vector3.new(-1, -1, -1),
    })
    local cam = Instance.new("Camera")
    cam.FieldOfView = 28
    cam.Parent = vp
    vp.CurrentCamera = cam
    local obj
    local okMp, mp = pcall(function() return AssetService:CreateMeshPartAsync(db.mesh) end)
    if okMp and mp then
        mp.Anchored = true
        mp.CanCollide = false
        pcall(function() mp.TextureID = db.tex or "" end)
        local sz = mp.Size
        local longest = math.max(sz.X, sz.Y, sz.Z, 0.01)
        mp.Size = sz * (3 / longest)
        obj = mp
    else
        -- mesh bounds are unknown on this path, so the framing is a best guess
        local part = Instance.new("Part")
        part.Anchored = true
        part.CanCollide = false
        part.Size = Vector3.new(1, 1, 1)
        local mesh = Instance.new("SpecialMesh")
        mesh.MeshType = Enum.MeshType.FileMesh
        mesh.MeshId = db.mesh
        mesh.TextureId = db.tex or ""
        mesh.Scale = Vector3.new(db.sx or 1, db.sy or 1, db.sz or 1)
        mesh.Parent = part
        obj = part
    end
    obj.CFrame = CFrame.Angles(0, math.rad(-30), math.rad(35))
    obj.Parent = vp
    cam.CFrame = CFrame.lookAt(Vector3.new(0, 0, 7), Vector3.new(0, 0, 0))
    return true
end

local function buildMonogram(host, item, col)
    local f = New("Frame", {
        Parent = host, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(54, 54), BackgroundColor3 = col, BackgroundTransparency = 0.78, ZIndex = 3,
    })
    corner(f, 27)
    stroke(f, col, 0.35)
    New("TextLabel", {
        Parent = f, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Text = string.upper(string.sub(item.displayName or item.name, 1, 1)),
        TextColor3 = col, TextSize = 26, Font = FONT_HEAD, ZIndex = 4,
    })
end

local function loadItemVisual(host, item, tint, isAlive)
    local icon = New("ImageLabel", {
        Parent = host, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "",
        ScaleType = Enum.ScaleType.Fit, ImageTransparency = 1, ZIndex = 3,
    })
    task.spawn(function()
        while iconBusy >= 5 do
            task.wait(0.05)
            if not isAlive() then return end
        end
        iconBusy = iconBusy + 1
        local done = false
        for _, src in ipairs(iconCandidates(item)) do
            if not isAlive() then break end
            if imageLoads(icon, src) then done = true; break end
        end
        iconBusy = iconBusy - 1
        if not isAlive() then return end
        if done then
            TweenService:Create(icon, TweenInfo.new(0.25), { ImageTransparency = 0 }):Play()
        else
            icon:Destroy()
            if not buildPreview(host, item) then buildMonogram(host, item, tint) end
        end
    end)
end

local popup
local function closePopup()
    if popup then pcall(function() popup:Destroy() end); popup = nil end
end
cleanup(closePopup)

local rebuildGrid

local function equipItem(item)
    if state.kind == "Gun" then state.selectedGun = item.name else state.selectedKnife = item.name end
    save()
    local shown = item.displayName or item.name
    if not state.enabled then
        notify("Turn Enable on first", 2)
    else
        task.spawn(function()
            local ok = applyKind(state.kind, true)
            if ok then
                notify("Skin: " .. shown, 2)
                if InvCards.add then InvCards.add(item) end
            else
                notify("No 3D model for " .. shown, 2)
            end
        end)
    end
    rebuildGrid()
end

-- ===== INVENTORY CARDS ==============================================================================================
-- Skins you equip in this tab also get a card in the game's own inventory list, and the Equipped slot shows them.
-- Clicking such a card equips the skin through the same path as the grid above (client-side look only).
-- CLIENT-SIDE ONLY: the server inventory is untouched, other players still see your real weapon, a card is a UI clone.
-- PlayerGui paths below come from inventory_cards_dump.txt (instance names, not offsets; game build/version unknown).
-- NOT in the dump (unknown on purpose): which of the two inventory UIs is the one that is visible to you, how the game sorts
-- the list (clones keep the template's LayoutOrder), and whether the game's own scripts walk every child of the list
-- (clones are named "ViskiCard" so a lookup by the original card name skips them).
do
    local IC = InvCards
    IC.alive = true
    IC.warned, IC.listConns, IC.propConns = {}, {}, {}
    IC.watchedLists = setmetatable({}, { __mode = "k" })
    IC.watchedProps = setmetatable({}, { __mode = "k" })
    IC.slotOriginals = setmetatable({}, { __mode = "k" })
    IC.equippedView = {}   -- kind -> catalog item whose look is forced onto the Equipped slot
    IC.pickedIcon, IC.iconState = {}, {}
    IC.queued = false

    -- source for every path: inventory_cards_dump.txt (PlayerGui-relative). card = name of the stock card used as template.
    IC.adapters = {
        {
            id = "Lobby (MainGUI)",
            list = { "MainGUI", "Lobby", "Screens", "Inventory", "Main", "Weapons", "Items", "Container", "Current", "Container" },
            card = "NewItem",
            icon = { "Container", "Icon" }, button = { "Container", "ActionButton" }, label = { "ItemName", "Label" },
            gradient = { "Container", "Gradient" }, locked = { "Locked" },
            clearText = { { "Container", "Amount" }, { "Container", "TradeAmount" } },
            slots = {
                Knife = { "MainGUI", "Lobby", "Screens", "Inventory", "Main", "Weapons", "Equipped", "Container", "Knife" },
                Gun = { "MainGUI", "Lobby", "Screens", "Inventory", "Main", "Weapons", "Equipped", "Container", "Gun" },
            },
            slotIcon = { "Container", "Container", "Icon" }, slotLabel = { "Container", "ItemName", "Label" },
        },
        {
            id = "CrossPlatform Medium",
            list = { "CrossPlatform", "Inventory", "Medium", "Container", "Main", "Items", "Items", "Container", "Items", "ItemsList" },
            card = "ItemFrame",
            icon = { "Container", "Icon" }, button = { "Container", "ActionButton" }, label = { "ItemName", "TextLabel" },
            gradient = { "Container", "Gradient" }, tags = { "Container", "Tags" },
            clearText = { { "Container", "Amount" } },
            slots = {
                Knife = { "CrossPlatform", "Inventory", "Medium", "Container", "Main", "Equipped", "Weapons", "Knife" },
                Gun = { "CrossPlatform", "Inventory", "Medium", "Container", "Main", "Equipped", "Weapons", "Gun" },
            },
            slotIcon = { "Container", "Icon" }, slotLabel = { "ItemName", "TextLabel" },
        },
        {
            -- the dump has only the Equipped row for the Small layout, no item list: slots only
            id = "CrossPlatform Small",
            slots = {
                Knife = { "CrossPlatform", "Inventory", "Small", "Container", "Contents", "Main", "Equipped", "Weapons", "Knife" },
                Gun = { "CrossPlatform", "Inventory", "Small", "Container", "Contents", "Main", "Equipped", "Weapons", "Gun" },
            },
            slotIcon = { "Container", "Icon" }, slotLabel = { "ItemName", "TextLabel" },
        },
    }

    function IC.warnOnce(key, msg)
        if IC.warned[key] then return end
        IC.warned[key] = true
        warn("[ViskiLoader Cards] " .. msg)
    end

    function IC.pgui() return LocalPlayer:FindFirstChild("PlayerGui") end

    function IC.selectedFor(kind) return kind == "Gun" and state.selectedGun or state.selectedKnife end

    function IC.entryIndex(name, kind)
        for i, e in ipairs(state.invCards) do
            if e.name == name and e.kind == kind then return i end
        end
        return nil
    end

    function IC.itemFor(name, kind)
        return catalogItem(kind, name) or { name = name, kind = kind, rarity = "Common" }
    end

    function IC.iconFor(item)
        return IC.pickedIcon[item.name] or iconCandidates(item)[1] or ""
    end

    -- same fallback chain the grid uses (item.image, catalog image, rbxthumb ids); picks the first one that really loads.
    -- One worker at a time, so "Get All" never starts hundreds of preloads at once.
    IC.resolveQueue, IC.resolving = {}, false
    function IC.resolveIcon(item)
        if IC.pickedIcon[item.name] or IC.iconState[item.name] ~= nil then return end
        if #iconCandidates(item) == 0 then
            IC.iconState[item.name] = false
            return
        end
        IC.iconState[item.name] = "queued"
        IC.resolveQueue[#IC.resolveQueue + 1] = item
        if IC.resolving then return end
        IC.resolving = true
        task.spawn(function()
            local probe = Instance.new("ImageLabel")
            probe.BackgroundTransparency = 1
            probe.ImageTransparency = 1
            probe.Size = UDim2.fromOffset(2, 2)
            probe.Parent = page
            local done = 0
            while IC.alive and #IC.resolveQueue > 0 and probe.Parent do
                local it = table.remove(IC.resolveQueue, 1)
                for _, src in ipairs(iconCandidates(it)) do
                    if not probe.Parent then break end
                    if imageLoads(probe, src) then
                        IC.pickedIcon[it.name] = src
                        break
                    end
                end
                IC.iconState[it.name] = false
                done += 1
                if done % 15 == 0 then IC.repaintIcons() end
            end
            pcall(function() probe:Destroy() end)
            IC.resolving = false
            if IC.alive then IC.repaintIcons() end
        end)
    end

    -- ---------- Equipped slot (client-side text/image swap with restore) ----------
    function IC.setProp(obj, prop, value)
        local saved = IC.slotOriginals[obj]
        if not saved then
            saved = {}
            IC.slotOriginals[obj] = saved
        end
        if saved[prop] == nil then saved[prop] = obj[prop] end
        if obj[prop] ~= value then obj[prop] = value end
    end

    -- if the game rewrites the property, put ours back; gives up after 30 rewrites in 2 s so it never fights forever
    function IC.watchProp(obj, prop, getWanted)
        local mine = IC.watchedProps[obj]
        if not mine then
            mine = {}
            IC.watchedProps[obj] = mine
        end
        if mine[prop] then return end
        local hits, stamp, conn = 0, os.clock(), nil
        conn = obj:GetPropertyChangedSignal(prop):Connect(function()
            local want = getWanted()
            if want == nil or obj[prop] == want then return end
            local now = os.clock()
            if now - stamp > 2 then stamp, hits = now, 0 end
            hits += 1
            if hits > 30 then
                conn:Disconnect()
                IC.warnOnce("fight-" .. prop, "the game keeps rewriting " .. obj:GetFullName() .. "." .. prop .. "; stopped re-applying it")
                return
            end
            task.defer(function()
                local again = getWanted()
                if again ~= nil and obj.Parent and obj[prop] ~= again then pcall(function() obj[prop] = again end) end
            end)
        end)
        mine[prop] = conn
        IC.propConns[#IC.propConns + 1] = conn
    end

    function IC.paintSlots(kind)
        local item = IC.equippedView[kind]
        if not item then return end
        local pg = IC.pgui()
        if not pg then return end
        for _, ad in ipairs(IC.adapters) do
            local slot = ad.slots and ad.slots[kind] and findPath(pg, ad.slots[kind])
            if slot then
                slot:SetAttribute("ViskiOwned", true)
                local icon = findPath(slot, ad.slotIcon)
                if icon and (icon:IsA("ImageLabel") or icon:IsA("ImageButton")) then
                    IC.setProp(icon, "Image", IC.iconFor(item))
                    IC.watchProp(icon, "Image", function()
                        local v = IC.equippedView[kind]
                        return v and IC.iconFor(v) or nil
                    end)
                end
                local label = findPath(slot, ad.slotLabel)
                if label and label:IsA("TextLabel") then
                    IC.setProp(label, "Text", item.displayName or item.name)
                    IC.watchProp(label, "Text", function()
                        local v = IC.equippedView[kind]
                        return v and (v.displayName or v.name) or nil
                    end)
                end
            end
        end
    end

    function IC.restoreSlots()
        for kind in pairs(IC.equippedView) do IC.equippedView[kind] = nil end
        for obj, props in pairs(IC.slotOriginals) do
            if obj.Parent then
                for prop, original in pairs(props) do
                    pcall(function() obj[prop] = original end)
                end
            end
            IC.slotOriginals[obj] = nil
        end
    end

    -- ---------- cards in the item list ----------
    function IC.stripScripts(root)
        for _, d in ipairs(root:GetDescendants()) do
            if d:IsA("LuaSourceContainer") then pcall(function() d:Destroy() end) end
        end
    end

    function IC.newBadge(parent)
        local b = Instance.new("TextLabel")
        b.Name = "ViskiBadge"
        b.BackgroundColor3 = C.accent
        b.BackgroundTransparency = 0.1
        b.BorderSizePixel = 0
        b.Position = UDim2.fromScale(0.04, 0.04)
        b.Size = UDim2.fromScale(0.5, 0.14)
        b.TextScaled = true
        b.Font = Enum.Font.GothamBold
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Text = "SKIN"
        b.ZIndex = 50
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 4)
        corner.Parent = b
        b.Parent = parent
        return b
    end

    -- rank of an item for colouring: "Classic" (old catalog rows) counts as Vintage, anything named *Chroma* is Chroma
    function IC.rarityOf(item)
        if string.find(string.lower(tostring(item.name or "")), "chroma", 1, true) then return "Chroma" end
        local r = item.rarity
        if RARITY_COLOR[r] then return r end
        return normalizeRarity(r)
    end

    -- Paints the card's rarity colour. The game's Gradient object can be an ImageLabel, a Frame, or carry a UIGradient
    -- (a UIGradient multiplies with ImageColor3/BackgroundColor3, so with one present the base colour is set to white and
    -- the UIGradient gets the colour). Which of these the real card uses is NOT in my data: if the header is still grey,
    -- IC.warnOnce prints what was found.
    function IC.paintRarity(card, ad, item)
        local col = RARITY_COLOR[IC.rarityOf(item)]
        if not col then return end
        local seq = ColorSequence.new(col)
        local function paint(obj)
            local grads = {}
            if obj:IsA("UIGradient") then grads[1] = obj end
            for _, d in ipairs(obj:GetDescendants()) do
                if d:IsA("UIGradient") then grads[#grads + 1] = d end
            end
            local base = #grads > 0 and Color3.new(1, 1, 1) or col
            if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then obj.ImageColor3 = base end
            if obj:IsA("GuiObject") and not obj:IsA("TextLabel") then obj.BackgroundColor3 = base end
            for _, g in ipairs(grads) do g.Color = seq end
            return #grads
        end
        local gradient = ad.gradient and findPath(card, ad.gradient)
        if gradient then
            paint(gradient)
            return
        end
        IC.warnOnce("grad-" .. ad.id, "no Gradient found at the configured path in a card of " .. ad.id .. "; painting every UIGradient in the card instead")
        for _, d in ipairs(card:GetDescendants()) do
            if d:IsA("UIGradient") and not d:FindFirstAncestor("ActionButton") then d.Color = seq end
        end
    end

    -- Cards sit rarest-first. A negative LayoutOrder puts them ahead of the stock cards ONLY IF the game's list sorts by
    -- LayoutOrder; the list's SortOrder is not in the dump, so that part is unverified.
    function IC.sortEntries()
        table.sort(state.invCards, function(a, b)
            local ra = state.rankOf(IC.rarityOf(IC.itemFor(a.name, a.kind)))
            local rb = state.rankOf(IC.rarityOf(IC.itemFor(b.name, b.kind)))
            if ra ~= rb then return ra < rb end
            return string.lower(a.name) < string.lower(b.name)
        end)
    end
    function IC.orderOf(name, kind)
        return -1000000 + (IC.entryIndex(name, kind) or 0)
    end
    function IC.relayout()
        IC.eachCard(function(card)
            card.LayoutOrder = IC.orderOf(card:GetAttribute("ViskiCardName"), card:GetAttribute("ViskiCardKind"))
        end)
    end

    function IC.buildCard(ad, tpl, entry)
        local okClone, card = pcall(function() return tpl:Clone() end)
        if not okClone or not card then
            IC.warnOnce("clone-" .. ad.id, "the template card in " .. ad.id .. " could not be cloned")
            return nil
        end
        IC.stripScripts(card) -- a cloned LocalScript would start a second copy of the game's handler
        card.Name = "ViskiCard"
        card.LayoutOrder = IC.orderOf(entry.name, entry.kind)
        card:SetAttribute("ViskiOwned", true)
        card:SetAttribute("ViskiCardName", entry.name)
        card:SetAttribute("ViskiCardKind", entry.kind)
        local item = IC.itemFor(entry.name, entry.kind)

        local label = findPath(card, ad.label)
        if label and label:IsA("TextLabel") then label.Text = item.displayName or item.name end
        for _, path in ipairs(ad.clearText or {}) do
            local t = findPath(card, path)
            if t and t:IsA("TextLabel") then t.Text = "" end
        end
        local locked = ad.locked and findPath(card, ad.locked)
        if locked and locked:IsA("GuiObject") then locked.Visible = false end
        local tags = ad.tags and findPath(card, ad.tags)
        if tags then
            for _, tag in ipairs(tags:GetChildren()) do
                if tag:IsA("GuiObject") then tag.Visible = (tag.Name == "Chroma" and IC.rarityOf(item) == "Chroma") end
            end
        end
        IC.paintRarity(card, ad, item)

        local icon = findPath(card, ad.icon)
        if icon and (icon:IsA("ImageLabel") or icon:IsA("ImageButton")) then
            icon.Image = IC.iconFor(item)
            IC.newBadge(icon.Parent or card)
        else
            IC.newBadge(card)
        end
        IC.resolveIcon(item)

        local btn = findPath(card, ad.button)
        if btn and btn:IsA("GuiButton") then
            btn.Activated:Connect(function() IC.use(entry.name, entry.kind) end)
        else
            IC.warnOnce("btn-" .. ad.id, "no ActionButton found in a cloned card of " .. ad.id .. "; that card cannot be clicked")
        end
        return card
    end

    function IC.eachCard(fn)
        local pg = IC.pgui()
        if not pg then return end
        for _, ad in ipairs(IC.adapters) do
            local list = ad.list and findPath(pg, ad.list)
            if list then
                for _, child in ipairs(list:GetChildren()) do
                    if child:GetAttribute("ViskiCardName") then fn(child, ad) end
                end
            end
        end
    end

    function IC.refreshBadges()
        IC.eachCard(function(card)
            local badge = card:FindFirstChild("ViskiBadge", true)
            if badge then
                local kind, name = card:GetAttribute("ViskiCardKind"), card:GetAttribute("ViskiCardName")
                badge.Text = (IC.selectedFor(kind) == name) and "SKIN  ON" or "SKIN"
            end
        end)
    end

    function IC.repaintIcons()
        IC.eachCard(function(card, ad)
            local item = IC.itemFor(card:GetAttribute("ViskiCardName"), card:GetAttribute("ViskiCardKind"))
            local icon = findPath(card, ad.icon)
            if icon and (icon:IsA("ImageLabel") or icon:IsA("ImageButton")) then icon.Image = IC.iconFor(item) end
        end)
        IC.paintSlots("Knife")
        IC.paintSlots("Gun")
    end

    function IC.queueEnsure(delaySec)
        if IC.queued then return end
        IC.queued = true
        task.delay(delaySec or 0.25, function()
            IC.queued = false
            if IC.alive then pcall(IC.ensureCards) end
        end)
    end

    function IC.watchList(list)
        if IC.watchedLists[list] then return end
        IC.watchedLists[list] = true
        IC.listConns[#IC.listConns + 1] = list.ChildAdded:Connect(function() IC.queueEnsure(0.25) end)
        IC.listConns[#IC.listConns + 1] = list.ChildRemoved:Connect(function() IC.queueEnsure(0.25) end)
    end

    -- idempotent: creates missing cards, removes stale/duplicate ones, removes all of them while Enable is off
    function IC.ensureCards()
        if IC.ensuring then
            IC.again = true
            return
        end
        IC.ensuring = true
        local ok, err = pcall(IC.ensureOnce)
        IC.ensuring = false
        if not ok then IC.warnOnce("ensure", "ensureCards failed: " .. tostring(err)) end
        if IC.again then
            IC.again = false
            IC.queueEnsure(0.1)
        end
    end

    function IC.ensureOnce()
        local pg = IC.pgui()
        if not pg then return end
        local active = state.enabled
        IC.sortEntries()
        for _, ad in ipairs(IC.adapters) do
            local list = ad.list and findPath(pg, ad.list)
            if list then
                IC.watchList(list)
                local have = {}
                for _, child in ipairs(list:GetChildren()) do
                    local cname = child:GetAttribute("ViskiCardName")
                    if cname then
                        local ckind = child:GetAttribute("ViskiCardKind")
                        local key = tostring(ckind) .. ":" .. tostring(cname)
                        if active and not have[key] and IC.entryIndex(cname, ckind) then
                            have[key] = child
                        else
                            pcall(function() child:Destroy() end)
                        end
                    end
                end
                if active and #state.invCards > 0 then
                    local tpl = nil
                    for _, child in ipairs(list:GetChildren()) do
                        if child.Name == ad.card and child:IsA("GuiObject") then
                            tpl = child
                            break
                        end
                    end
                    if tpl then
                        local created = 0
                        for _, entry in ipairs(state.invCards) do
                            if not (state.enabled and list.Parent and tpl.Parent) then break end
                            local key = entry.kind .. ":" .. entry.name
                            if not have[key] then
                                local card = IC.buildCard(ad, tpl, entry)
                                if card then
                                    card.Parent = list
                                    have[key] = card
                                end
                                created += 1
                                if created % 20 == 0 then task.wait() end -- big batches (Get All) must not freeze the client
                            end
                        end
                    end
                end
            end
        end
        IC.relayout()
        IC.refreshBadges()
    end

    -- ---------- public API ----------
    function IC.use(name, kind)
        if not state.enabled then
            notify("Turn Enable Skin Changer on first", 2)
            return
        end
        local item = IC.itemFor(name, kind)
        if kind == "Gun" then state.selectedGun = name else state.selectedKnife = name end
        save()
        local shown = item.displayName or item.name
        task.spawn(function()
            local ok = applyKind(kind, true)
            if ok then
                IC.equippedView[kind] = item
                IC.paintSlots(kind)
                IC.refreshBadges()
                notify("Skin: " .. shown, 2)
            else
                notify("No 3D model for " .. shown, 2)
            end
            if rebuildGrid then rebuildGrid() end
        end)
    end

    -- called by equipItem once the skin really applied
    function IC.add(item)
        if type(item) ~= "table" or type(item.name) ~= "string" then return end
        local kind = item.kind == "Gun" and "Gun" or "Knife"
        if not IC.entryIndex(item.name, kind) then
            state.invCards[#state.invCards + 1] = { name = item.name, kind = kind }
            IC.sortEntries()
            save()
        end
        IC.equippedView[kind] = item
        IC.ensureCards()
        IC.paintSlots(kind)
        IC.refreshBadges()
    end

    -- Get All: adds every skin in `list` (already filtered by kind/search) to the inventory cards
    function IC.addMany(list, kindFallback)
        local have, added, total = {}, 0, 0
        for _, e in ipairs(state.invCards) do have[e.kind .. ":" .. e.name] = true end
        for _, item in ipairs(list or {}) do
            if type(item) == "table" and type(item.name) == "string" then
                total += 1
                local kind = item.kind == "Gun" and "Gun" or (item.kind == "Knife" and "Knife") or (kindFallback == "Gun" and "Gun" or "Knife")
                local key = kind .. ":" .. item.name
                if not have[key] then
                    have[key] = true
                    state.invCards[#state.invCards + 1] = { name = item.name, kind = kind }
                    added += 1
                end
            end
        end
        if total == 0 then
            notify("Nothing to add (list is empty)", 2)
            return
        end
        IC.sortEntries()
        save()
        if state.enabled then
            task.spawn(IC.ensureCards)
            notify(string.format("Get All: %d new cards (%d in list)", added, total), 3)
        else
            notify(string.format("Get All: %d saved; cards show once Enable is on", added), 3)
        end
    end

    function IC.sync()
        IC.ensureCards()
        for _, kind in ipairs({ "Knife", "Gun" }) do
            local name = IC.selectedFor(kind)
            if state.enabled and type(name) == "string" and name ~= "" and IC.entryIndex(name, kind) then
                IC.equippedView[kind] = IC.itemFor(name, kind)
                IC.paintSlots(kind)
            end
        end
        IC.refreshBadges()
    end

    -- removes every clone and restores the Equipped slots; the saved list stays, so Enable brings the cards back
    function IC.clear()
        IC.eachCard(function(card) pcall(function() card:Destroy() end) end)
        IC.restoreSlots()
        for _, c in ipairs(IC.propConns) do pcall(function() c:Disconnect() end) end
        table.clear(IC.propConns)
        for obj in pairs(IC.watchedProps) do IC.watchedProps[obj] = nil end
    end

    function IC.wipe()
        table.clear(state.invCards)
        save()
        IC.clear()
        notify("Inventory cards cleared", 2)
    end

    function IC.report()
        local pg = IC.pgui()
        local lines = {}
        for _, ad in ipairs(IC.adapters) do
            if not ad.list then
                lines[#lines + 1] = ad.id .. ": Equipped row only"
            else
                local list = pg and findPath(pg, ad.list)
                if not list then
                    lines[#lines + 1] = ad.id .. ": list NOT found"
                else
                    local stock, ours = 0, 0
                    for _, c in ipairs(list:GetChildren()) do
                        if c.Name == ad.card then stock += 1 elseif c:GetAttribute("ViskiCardName") then ours += 1 end
                    end
                    lines[#lines + 1] = string.format("%s: list found, stock cards=%d, viski cards=%d", ad.id, stock, ours)
                end
            end
        end
        print("[Viski Cards] " .. table.concat(lines, " | "))
        return lines
    end

    sharedEnv.__ViskiCardsRefresh = function()
        IC.sync()
        local lines = IC.report()
        notify("Cards: " .. table.concat(lines, " | "), 4)
    end
    sharedEnv.__ViskiCardsClear = function() IC.wipe() end

    cleanup(function()
        IC.alive = false
        for _, c in ipairs(IC.listConns) do pcall(function() c:Disconnect() end) end
        pcall(IC.clear)
        sharedEnv.__ViskiCardsRefresh, sharedEnv.__ViskiCardsClear = nil, nil
    end)

    -- the game rebuilds its GUIs after a respawn / when a new top-level GUI shows up: re-check then (event-driven, no polling)
    CTX.bind(LocalPlayer.CharacterAdded, function()
        task.delay(2.5, function()
            if IC.alive and state.enabled then IC.sync() end
        end)
    end)
    task.spawn(function()
        local pg = LocalPlayer:WaitForChild("PlayerGui", 10)
        if pg and IC.alive then CTX.bind(pg.ChildAdded, function() IC.queueEnsure(1) end) end
    end)
    task.delay(3, function()
        if IC.alive and state.enabled then IC.sync() end
    end)
end

local function openPopup(item)
    closePopup()
    local tint = RARITY_COLOR[item.rarity] or C.accent
    local shown = item.displayName or item.name
    popup = New("TextButton", {
        Parent = page, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, ZIndex = 40,
    })
    popup.Activated:Connect(closePopup)
    local card = New("Frame", {
        Parent = popup, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(280, 330), BackgroundColor3 = C.surface, Active = true, ZIndex = 41,
    })
    corner(card, 20)
    stroke(card, tint, 0.2)
    New("TextLabel", {
        Parent = card, Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 0, 28), BackgroundTransparency = 1,
        Text = shown, TextColor3 = C.text, TextSize = 22, Font = FONT_HEAD, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 42,
    })
    New("TextLabel", {
        Parent = card, Position = UDim2.fromOffset(14, 40), Size = UDim2.new(1, -28, 0, 18), BackgroundTransparency = 1,
        Text = string.upper((item.rarity or "Common") .. "  \u{2022}  " .. (state.kind == "Gun" and "Gun" or "Knife")),
        TextColor3 = tint, TextSize = 12, Font = FONT_BOLD, ZIndex = 42,
    })
    local stage = New("Frame", {
        Parent = card, Position = UDim2.fromOffset(20, 66), Size = UDim2.new(1, -40, 0, 170),
        BackgroundColor3 = C.panel, ClipsDescendants = true, ZIndex = 42,
    })
    corner(stage, 14)
    loadItemVisual(stage, item, tint, function() return stage.Parent ~= nil end)
    local equip = New("TextButton", {
        Parent = card, Position = UDim2.fromOffset(20, 250), Size = UDim2.new(0.5, -26, 0, 40), BackgroundColor3 = C.accent,
        Text = "EQUIP", TextColor3 = Color3.new(1, 1, 1), TextSize = 14, Font = FONT_HEAD, AutoButtonColor = false, ZIndex = 42,
    })
    corner(equip, 12)
    local close = New("TextButton", {
        Parent = card, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 250), Size = UDim2.new(0.5, -26, 0, 40),
        BackgroundColor3 = C.surface, Text = "CLOSE", TextColor3 = C.text, TextSize = 14, Font = FONT_HEAD, AutoButtonColor = false, ZIndex = 42,
    })
    corner(close, 12)
    stroke(close, C.border, 0.4)
    equip.Activated:Connect(function() closePopup(); equipItem(item) end)
    close.Activated:Connect(closePopup)
end

-- Get All: every skin (both kinds) that has a 3D model AND at least one image candidate goes into the inventory cards
state.getAllBtn.Activated:Connect(function()
    local all = {}
    for _, kind in ipairs({ "Knife", "Gun" }) do
        for _, item in ipairs(state.catalog[kind] or {}) do
            if hasModel(item) and #iconCandidates(item) > 0 then all[#all + 1] = item end
        end
    end
    if InvCards.addMany then InvCards.addMany(all) end
end)

local gridGen = 0
rebuildGrid = function()
    gridGen = gridGen + 1
    local myGen = gridGen
    for _, card in ipairs(state.cards) do pcall(function() card:Destroy() end) end
    table.clear(state.cards)
    local list, total = currentList()
    countLabel.Text = string.format("%02d of %d %s", #list, total, state.kind == "Gun" and "guns" or "knives")
    local chosen = selectedName()
    for index, item in ipairs(list) do
        local tint = RARITY_COLOR[item.rarity] or C.dim
        local isChosen = item.name == chosen
        local card = New("TextButton", { Parent = gridHost, BackgroundColor3 = C.panel, Text = "", AutoButtonColor = false, LayoutOrder = index })
        corner(card, 16)
        stroke(card, isChosen and C.accent or tint, isChosen and 0.05 or 0.7)
        local stage = New("Frame", {
            Parent = card, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -36),
            BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2,
        })
        loadItemVisual(stage, item, tint, function() return myGen == gridGen and stage.Parent ~= nil end)
        local bar = New("Frame", {
            Parent = card, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8),
            Size = UDim2.new(1, -16, 0, 18), BackgroundColor3 = tint, BackgroundTransparency = 0.8, ZIndex = 3,
        })
        corner(bar, 9)
        New("TextLabel", {
            Parent = bar, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
            Text = string.upper(item.rarity or "Common") .. (isChosen and "  \u{2022}  ON" or ""),
            TextColor3 = tint, TextSize = 10, Font = FONT_HEAD, ZIndex = 4,
        })
        card.Activated:Connect(function() openPopup(item) end)
        state.cards[#state.cards + 1] = card
    end
end

local function setKind(kind)
    state.kind = kind
    paintKind()
    rebuildGrid()
    save()
end
knivesBtn.MouseButton1Click:Connect(function() setKind("Knife") end)
gunsBtn.MouseButton1Click:Connect(function() setKind("Gun") end)
knivesBtn.Activated:Connect(function() setKind("Knife") end)
gunsBtn.Activated:Connect(function() setKind("Gun") end)

search:GetPropertyChangedSignal("Text"):Connect(function()
    state.query = search.Text or ""
    rebuildGrid()
end)

state.rarity = nil
for k, v in pairs(MESH_DB) do
    if type(v) == "table" then
        addItem(k, v.kind or "Knife", v.rarity or "Godly", skinIcon(k))
    end
end
for k, v in pairs(CATALOG_DB) do
    if type(v) == "table" then
        -- Use the catalog key as the unique internal name. ItemName is display-only;
        -- variants such as Chroma/Gold/Silver must remain separate cards and images.
        addItem(k, v.ItemType or "Knife", v.Rarity or "Godly", v.Image or skinIcon(k), v.ItemName or k)
    end
end
rebuildGrid()

-- ===== live sync with the running game ===============================================================
-- The tables embedded above are a snapshot. This reads the game's own item data (new updates included),
-- merges name lists from GitHub / Christmas 2026 hints, and keeps hint-only names only when the game has a model for them.
local SEED = {
    -- names from lolga.com "MM2 Christmas 2026 Update" (19 Dec 2026), rblxguide.com and propelrc.com weapon lists; no asset ids
    { "Peppermint Hammer", "Knife", "Ancient" }, { "Chroma Peppermint Hammer", "Knife", "Chroma" },
    { "Gingerspray", "Gun", "Godly" }, { "Chroma Gingerspray", "Gun", "Chroma" },
    { "Lollipop", "Knife", "Godly" }, { "Chroma Lollipop", "Knife", "Chroma" },
    { "Cookiegun", "Gun", "Godly" }, { "Chroma Cookiegun", "Gun", "Chroma" },
    { "Chroma Frosting", "Knife", "Chroma" }, { "Chroma Icing", "Gun", "Chroma" },
    { "Candy Swirl", "Knife", "Common" }, { "Plushies", "Knife", "Common" }, { "Present", "Knife", "Common" }, { "Mints", "Gun", "Common" },
    { "Sweater", "Knife", "Uncommon" }, { "Presents", "Gun", "Uncommon" },
    { "Emberbow", "Gun", "Ancient" }, { "Emberscythe", "Knife", "Ancient" }, { "Embersickle", "Knife", "Godly" },
    { "Chroma Emberbow", "Gun", "Chroma" }, { "Chroma Emberscythe", "Knife", "Chroma" }, { "Chroma Embersickle", "Knife", "Chroma" },
    { "Embergun", "Gun", "Legendary" }, { "Emberknife", "Knife", "Legendary" },
    { "Heart Wand", "Knife", "Godly" }, { "Chroma Heart Wand", "Knife", "Chroma" }, { "Cupid", "Knife", "Legendary" }, { "Icecream", "Knife", "Godly" },
}
local function liveSync(silent)
    if state.syncing then return end
    if silent and os.clock() - (state.lastSync or -1e9) < 60 then return end
    state.syncing, state.lastSync = true, os.clock()
    task.spawn(function()
        local before = #state.catalog.Knife + #state.catalog.Gun
        pcall(pullEnvTables); pcall(pullGarbage); pcall(pullHttpFallback); pcall(pullGuiIcons); pcall(indexTemplates)
        local keys = {}
        for k in pairs(state.templates) do keys[compactName(k)] = true end
        for _, row in ipairs(SEED) do
            local list = state.catalog[row[2]]
            local before2 = #list
            addItem(row[1], row[2], row[3], "")
            if #list > before2 then state.hints[row[1]] = row[2] end
        end
        -- drop hint-only entries the game has no model for
        for name, kind in pairs(state.hints) do
            if not keys[compactName(name)] then
                local list = state.catalog[kind]
                for i = #list, 1, -1 do
                    if list[i].name == name and (list[i].meshId or "") == "" then table.remove(list, i) end
                end
            end
        end
        state.syncing = false
        local after = #state.catalog.Knife + #state.catalog.Gun
        rebuildGrid()
        if not silent or after > before then
            notify(string.format("Skins synced: %d knives, %d guns (%+d new)", #state.catalog.Knife, #state.catalog.Gun, after - before), 3)
        end
    end)
end
sharedEnv.__ViskiSkinSync = liveSync
task.delay(2.5, function() liveSync(true) end)

local function paintShot(inst)
    if not state.enabled then return end
    local db = MESH_DB[state.selectedGun]
    if type(db) ~= "table" then return end
    paintFXInst(inst, db, "Gun")
end

-- Persistent shot-FX listener: the old 0.35s window per tool.Activated missed
-- autofire bursts and server-spawned beams, which made beam color and shoot
-- sound apply "sometimes". This one stays armed the whole session and paints
-- every Beam/Trail/ParticleEmitter/shoot-Sound spawned under OUR character or
-- backpack tools, regardless of how the shot was triggered.
local shotConn = nil
armShotListen = function()
    if shotConn then return end
    shotConn = CTX.bind(workspace.DescendantAdded, function(inst)
        if not state.enabled then return end
        local cls = inst.ClassName
        if not (cls == "Beam" or cls == "Trail" or cls == "ParticleEmitter" or cls == "Sound") then return end
        local character = LocalPlayer.Character
        if not character then return end
        local own = inst:IsDescendantOf(character)
        if not own then
            local backpack = LocalPlayer:FindFirstChild("Backpack")
            own = backpack ~= nil and inst:IsDescendantOf(backpack)
        end
        if not own then return end
        local kind = state.kind
        local name = kind == "Gun" and state.selectedGun or state.selectedKnife
        local db = MESH_DB[name]
        if type(db) ~= "table" then return end
        paintFXInst(inst, db, kind)
    end)
end
armShotListen()

-- Keep the backpack / Equip Gun / Equip Knife icons on the chosen skin picture. Event-driven: nothing polls.
-- Triggers: a new top-level GUI appears, a row is added to the backpack GUI, the character respawns (see CharacterAdded below),
-- and every painted icon watches its own Image property.
do
    local running, queued = true, false
    cleanup(function()
        running = false
        for _, c in ipairs(hudConns) do pcall(function() c:Disconnect() end) end
    end)
    -- Fires once per actual change (skin pick, respawn, backpack/PlayerGui rebuild) via queueRefresh's debounce.
    -- There is no polling loop here: nothing calls this on a timer.
    local function refreshIcons()
        if not (running and state.enabled) then return end
        for _, kind in ipairs({ "Knife", "Gun" }) do
            local name = kind == "Gun" and state.selectedGun or state.selectedKnife
            if type(name) == "string" and name ~= "" then pcall(applyIcons, kind, name, false) end
        end
    end
    local function queueRefresh(delaySec)
        if queued then return end
        queued = true
        task.delay(delaySec or 0.5, function()
            queued = false
            refreshIcons()
        end)
    end
    sharedEnv.__ViskiRefreshIcons = function() queueRefresh(0.2) end
    task.spawn(function()
        local pg = LocalPlayer:WaitForChild("PlayerGui", 10)
        if not (pg and running) then return end
        CTX.bind(pg.ChildAdded, function() queueRefresh(0.8) end)
        local bp = pg:WaitForChild("BackpackUI", 10)
        if bp and running then
            CTX.bind(bp.DescendantAdded, function(inst)
                if inst:IsA("TextLabel") or inst:IsA("ImageLabel") then queueRefresh(0.3) end
            end)
        end
    end)
    -- Settings > "Dump Inventory UI Paths": writes where the game keeps its gun/knife/equip icons, so the matching can be tuned for this build.
    -- Settings > "Dump Inventory Item Cards": full layout (class / name / text / image) of the inventory item list and the equipped-weapon row.
    sharedEnv.__ViskiDumpCards = function()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local lines = {}
        local roots = {
            { "CrossPlatform", "Inventory", "Medium", "Container", "Main", "Items", "Items", "Container", "Items", "ItemsList" },
            { "CrossPlatform", "Inventory", "Medium", "Container", "Main", "Equipped", "Weapons" },
            { "CrossPlatform", "Inventory", "Small", "Container", "Contents", "Main", "Equipped", "Weapons" },
            { "MainGUI", "Lobby", "Screens", "Inventory", "Main", "Weapons" },
        }
        for _, path in ipairs(roots) do
            local node = pg
            for _, name in ipairs(path) do node = node and node:FindFirstChild(name) end
            if node then
                lines[#lines + 1] = "== " .. node:GetFullName() .. " (" .. #node:GetChildren() .. " children)"
                local shown = 0
                for _, d in ipairs(node:GetDescendants()) do
                    if shown >= 220 then break end
                    shown += 1
                    local extra = ""
                    if d:IsA("TextLabel") or d:IsA("TextButton") then extra = " text=" .. tostring(d.Text)
                    elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then extra = " image=" .. tostring(d.Image) end
                    lines[#lines + 1] = d.ClassName .. " | " .. string.sub(d:GetFullName(), #node:GetFullName() + 2) .. extra
                end
            else
                lines[#lines + 1] = "-- not found: " .. table.concat(path, ".")
            end
        end
        local out = table.concat(lines, "\n")
        pcall(function()
            if type(writefile) == "function" then
                if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder("ViskiLoader") then makefolder("ViskiLoader") end
                writefile("ViskiLoader/inventory_cards_dump.txt", out)
            end
        end)
        print("[Viski] inventory cards dump (" .. #lines .. " lines)\n" .. out)
        notify("Cards dump: " .. #lines .. " lines (ViskiLoader/inventory_cards_dump.txt)", 3)
    end
    sharedEnv.__ViskiDumpUI = function()
        local lines = {}
        local function interesting(txt)
            txt = string.lower(txt or "")
            return string.find(txt, "equip", 1, true) or string.find(txt, "throw", 1, true) or string.find(txt, "knife", 1, true) or string.find(txt, "gun", 1, true)
        end
        local function walk(root, tag)
            if not root then return end
            for _, d in ipairs(root:GetDescendants()) do
                if #lines >= 500 then return end
                if d:IsA("TextLabel") or d:IsA("TextButton") then
                    if interesting(d.Text) or interesting(d.Name) then
                        lines[#lines + 1] = tag .. " | " .. d.ClassName .. " | " .. d:GetFullName() .. " | text=" .. tostring(d.Text)
                    end
                elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
                    if interesting(d.Name) or (d.Parent and interesting(d.Parent.Name)) then
                        lines[#lines + 1] = tag .. " | " .. d.ClassName .. " | " .. d:GetFullName() .. " | image=" .. tostring(d.Image)
                    end
                end
            end
        end
        walk(LocalPlayer:FindFirstChild("PlayerGui"), "PlayerGui")
        pcall(function() walk(game:GetService("CoreGui"), "CoreGui") end)
        local out = table.concat(lines, "\n")
        pcall(function()
            if type(writefile) == "function" then
                if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder("ViskiLoader") then makefolder("ViskiLoader") end
                writefile("ViskiLoader/inventory_ui_dump.txt", out)
            end
        end)
        print("[Viski] inventory UI dump (" .. #lines .. " lines)\n" .. out)
        notify("UI dump: " .. #lines .. " lines (console + ViskiLoader/inventory_ui_dump.txt)", 3)
    end
end

local keepQueued = false
local function queueKeep()
    if keepQueued or not (state.enabled and state.keep) then return end
    keepQueued = true
    task.delay(0.4, function()
        keepQueued = false
        if state.enabled and state.keep then
            applyAll(true)
            -- light apply skips icons: set the Tool.TextureId (Roblox hotbar) + HUD icons for the tools that just arrived
            if sharedEnv.__ViskiRefreshIcons then sharedEnv.__ViskiRefreshIcons() end
        end
    end)
end

local function hookCharacter(character)
    if not character then return end
    character.ChildAdded:Connect(queueKeep)
    character.DescendantAdded:Connect(function(inst)
        local cls = inst.ClassName
        if cls == "Beam" or cls == "Trail" then paintShot(inst) end
    end)
end
CTX.characterConnection = CTX.bind(LocalPlayer.CharacterAdded, function(character)
    hookCharacter(character)
    hudIconCache.Equip, hudIconCache.Throw, hudIconCache.EquipGun, hudIconCache.EquipKnife = nil, nil, nil, nil
    hudIconCache.scanned = 0
    task.delay(0.4, function()
        if state.enabled and state.keep then applyAll() end
    end)
    task.delay(2, function()
        if sharedEnv.__ViskiRefreshIcons then sharedEnv.__ViskiRefreshIcons() end -- GUIs are rebuilt after a respawn
    end)
end)
hookCharacter(LocalPlayer.Character)
pcall(function()
    local backpack = LocalPlayer:WaitForChild("Backpack", 5)
    if backpack then CTX.backpackConnection = CTX.bind(backpack.ChildAdded, queueKeep) end
end)
-- (no polling loop: queueKeep fires when a tool is added to the character/backpack, CharacterAdded re-applies after respawn)


-- ViskiLoader lifecycle cleanup
cleanup(function()
    pcall(function()
        if shotConn then shotConn:Disconnect(); shotConn = nil end
        restoreAll()
        if page then page:Destroy() end
    end)
end)

]====]

local __skinCompiler = loadstring
if type(__skinCompiler) == "function" then
    local __skinFn, __skinErr = __skinCompiler(__VISKI_SKINS_SOURCE)
    if type(__skinFn) == "function" then
        local __skinOk, __skinRunErr = pcall(__skinFn)
        if not __skinOk then warn("[ViskiLoader Skins] " .. tostring(__skinRunErr)) end
    else
        warn("[ViskiLoader Skins] compile failed: " .. tostring(__skinErr))
    end
else
    Notify("Skins catalog requires loadstring support", 4, C.red)
end
onUnload(function()
    pcall(function() if genv.__ViskiSkinContext == SkinAdapter then genv.__ViskiSkinContext = nil end end)
end)

----------------------------------------------------------------------
-- TAB: EFFECTS (client-side visuals only you can see)
----------------------------------------------------------------------
do
    local FXTab = NewTab("Effects", "sparkles")
    local Debris = game:GetService("Debris")
    local FX = Viski.FX or { watch = false }
    Viski.FX = FX
    FX.shot, FX.hit, FX.kill, FX.trailOn, FX.throw = false, false, false, false, false
    FX.shotStyle, FX.hitStyle, FX.killStyle, FX.throwStyle, FX.knifeAnim = "Snowburst", "Cross", "Snow Poof", "Trail", "Spin"
    FX.color, FX.hitSize, FX.hitSound, FX.killSound, FX.trailLen = "Christmas", 40, false, false, 0.6
    FX.lastAct, FX.lastEmit = { t = 0, kind = "", pos = nil }, 0

    local function colors()
        local m = FX.color
        if m == "Blue" then return Color3.fromRGB(70, 150, 255), Color3.fromRGB(160, 225, 255)
        elseif m == "Gold" then return Color3.fromRGB(255, 205, 90), Color3.fromRGB(255, 240, 170)
        elseif m == "White" then return Color3.new(1, 1, 1), Color3.fromRGB(190, 225, 255)
        elseif m == "Rainbow" then
            local h = (os.clock() * 0.5) % 1
            return Color3.fromHSV(h, 1, 1), Color3.fromHSV((h + 0.35) % 1, 1, 1)
        end
        return Color3.fromRGB(235, 55, 75), Color3.fromRGB(70, 210, 120)
    end
    local function ahead(d)
        local cam = Cam()
        if not cam then return Vector3.new(0, 5, 0) end
        return cam.CFrame.Position + cam.CFrame.LookVector * d
    end
    local function ghost(pos, size)
        local part = Instance.new("Part")
        part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
        part.Material = Enum.Material.Neon
        part.Size = size
        part.CFrame = CFrame.new(pos)
        part.Parent = Workspace
        return part
    end
    local function burst(pos, c1, c2, count, speed, size)
        local a = ghost(pos, Vector3.new(0.2, 0.2, 0.2))
        a.Transparency = 1
        local pe = Instance.new("ParticleEmitter")
        pe.Rate = 0
        pe.Lifetime = NumberRange.new(0.4, 0.9)
        pe.Speed = NumberRange.new(speed * 0.5, speed)
        pe.SpreadAngle = Vector2.new(180, 180)
        pe.Size = NumberSequence.new(size, 0)
        pe.Color = ColorSequence.new(c1, c2)
        pe.LightEmission = 1
        pe.Drag = 2
        pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
        pe.Parent = a
        pe:Emit(count)
        Debris:AddItem(a, 1.6)
    end
    local function ring(pos, c, big)
        local part = ghost(pos, Vector3.new(0.15, 1, 1))
        part.Shape = Enum.PartType.Cylinder
        part.Color = c
        part.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
        tw(part, { Size = Vector3.new(0.15, big or 10, big or 10), Transparency = 1 }, 0.55)
        Debris:AddItem(part, 0.7)
    end
    local function bolt(a, b, c, thick)
        local pts = { a }
        local dir = b - a
        for i = 1, 6 do
            local jitter = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * (dir.Magnitude * 0.08)
            pts[#pts + 1] = a + dir * (i / 7) + jitter
        end
        pts[#pts + 1] = b
        for i = 1, #pts - 1 do
            local p1, p2 = pts[i], pts[i + 1]
            local len = (p2 - p1).Magnitude
            if len > 0.05 then
                local seg = ghost((p1 + p2) / 2, Vector3.new(thick or 0.14, thick or 0.14, len))
                seg.CFrame = CFrame.lookAt((p1 + p2) / 2, p2)
                seg.Color = c
                tw(seg, { Transparency = 1 }, 0.4)
                Debris:AddItem(seg, 0.5)
            end
        end
    end
    function FX.sound()
        local snd = Instance.new("Sound")
        snd.SoundId = "rbxasset://sounds/electronicpingshort.wav"
        snd.Volume = 0.8
        snd.Parent = game:GetService("SoundService")
        snd:Play()
        Debris:AddItem(snd, 2)
    end

    -- shot effect -----------------------------------------------------
    function FX.shotEffect(origin, aim, style)
        style = style or FX.shotStyle
        local c1, c2 = colors()
        if style == "Snowburst" then c1, c2 = Color3.new(1, 1, 1), Color3.fromRGB(170, 215, 255) end
        if style == "Snowburst" or style == "Spark" then
            burst(aim, c1, c2, style == "Snowburst" and 34 or 20, 26, 0.7)
            burst(origin, c1, c2, 8, 10, 0.4)
        elseif style == "Ring" then
            ring(aim, c1, 9)
            ring(origin, c2, 4)
        else
            bolt(origin, aim, c1, 0.16)
            burst(aim, c1, c2, 12, 18, 0.5)
        end
    end

    -- hit marker ------------------------------------------------------
    local hm = New("Frame", { Parent = Gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Visible = false, ZIndex = 300 })
    local hmScale = New("UIScale", { Parent = hm, Scale = 1 })
    local ticks = {}
    for i = 1, 4 do
        ticks[i] = New("Frame", { Parent = hm, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(4, 14),
            BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 301 })
    end
    local hmToken = 0
    function FX.hitMarker(style, quiet)
        style = style or FX.hitStyle
        local s = FX.hitSize
        hm.Size = UDim2.fromOffset(s, s)
        local off = s * 0.3
        local layout
        if style == "Plus" then
            layout = { { 0, -off, 0 }, { 0, off, 0 }, { -off, 0, 90 }, { off, 0, 90 } }
        else
            layout = { { -off, -off, -45 }, { off, -off, 45 }, { -off, off, 45 }, { off, off, -45 } }
        end
        local c1 = colors()
        for i, t in ipairs(ticks) do
            local l = layout[i]
            t.Position = UDim2.new(0.5, l[1], 0.5, l[2])
            t.Rotation = l[3]
            t.Size = UDim2.fromOffset(4, math.floor(s * 0.35))
            t.BackgroundColor3 = c1
            t.BackgroundTransparency = 0
        end
        hm.Visible = true
        hmScale.Scale = 1.5
        tw(hmScale, { Scale = 0.9 }, 0.25)
        hmToken = hmToken + 1
        local mine = hmToken
        for _, t in ipairs(ticks) do tw(t, { BackgroundTransparency = 1 }, 0.45) end
        task.delay(0.5, function() if hmToken == mine then hm.Visible = false end end)
        if FX.hitSound and not quiet then FX.sound() end
    end

    -- kill effects ----------------------------------------------------
    function FX.killEffect(pos, style)
        style = style or FX.killStyle
        local c1, c2 = colors()
        local floor = pos - Vector3.new(0, 2.5, 0)
        if style == "Explosion" then
            burst(pos, c1, c2, 40, 34, 1)
            ring(floor, c1, 14)
        elseif style == "Snow Poof" then
            burst(pos, Color3.new(1, 1, 1), Color3.fromRGB(170, 215, 255), 50, 22, 1.1)
            ring(floor, Color3.fromRGB(190, 225, 255), 12)
        elseif style == "Gift Burst" then
            local icons = { "gift", "tree-pine", "star", "bell", "snowflake", "candy" }
            for _ = 1, 7 do
                local a = ghost(pos + Vector3.new(math.random(-2, 2), 0, math.random(-2, 2)), Vector3.new(0.2, 0.2, 0.2))
                a.Transparency = 1
                local gui = Instance.new("BillboardGui")
                gui.Size = UDim2.fromOffset(46, 46)
                gui.AlwaysOnTop = true
                gui.Adornee = a
                gui.Parent = a
                local lbl = Instance.new("ImageLabel")
                lbl.Size = UDim2.fromScale(1, 1)
                lbl.BackgroundTransparency = 1
                lbl.Parent = gui
                Viski.SetLucide(lbl, icons[math.random(#icons)])
                tw(a, { Position = a.Position + Vector3.new(math.random(-4, 4), 7 + math.random() * 3, math.random(-4, 4)) }, 1.1)
                tw(lbl, { ImageTransparency = 1 }, 1.1)
                Debris:AddItem(a, 1.3)
            end
        elseif style == "Soul Rise" then
            local orb = ghost(pos, Vector3.new(1.4, 1.4, 1.4))
            orb.Shape = Enum.PartType.Ball
            orb.Color = c1
            tw(orb, { Position = pos + Vector3.new(0, 9, 0), Transparency = 1, Size = Vector3.new(0.4, 0.4, 0.4) }, 1.2)
            burst(pos, c1, c2, 16, 8, 0.6)
            Debris:AddItem(orb, 1.4)
        else
            bolt(pos + Vector3.new(0, 45, 0), pos, c1, 0.4)
            burst(pos, c1, c2, 26, 28, 0.9)
            ring(floor, c2, 12)
        end
        if FX.killSound then FX.sound() end
    end

    -- throw effect ----------------------------------------------------
    function FX.throwEffect(origin, aim, style)
        style = style or FX.throwStyle
        local dist = (aim - origin).Magnitude
        if dist < 0.5 then return end
        local c1, c2 = colors()
        local part = ghost(origin, Vector3.new(0.35, 0.35, 0.9))
        part.CFrame = CFrame.lookAt(origin, aim)
        part.Color = c1
        local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
        a0.Position, a1.Position = Vector3.new(0, 0.15, 0), Vector3.new(0, -0.15, 0)
        a0.Parent, a1.Parent = part, part
        local tr = Instance.new("Trail")
        tr.Attachment0, tr.Attachment1 = a0, a1
        tr.Lifetime = 0.45
        tr.LightEmission = 1
        tr.Transparency = NumberSequence.new(0, 1)
        if style == "Rainbow" then
            tr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 70)),
                ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 220, 80)), ColorSequenceKeypoint.new(0.66, Color3.fromRGB(80, 230, 140)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 150, 255)) })
        else
            tr.Color = ColorSequence.new(c1, c2)
        end
        tr.Parent = part
        local dur = math.clamp(dist / 120, 0.12, 0.7)
        tw(part, { CFrame = CFrame.lookAt(aim, aim + (aim - origin)) }, dur, Enum.EasingStyle.Linear)
        task.delay(dur, function()
            if style == "Comet" then burst(aim, c1, c2, 22, 20, 0.6) end
            part.Transparency = 1
            Debris:AddItem(part, 0.6)
        end)
    end

    -- knife trail on your own knife -------------------------------------
    local trailObj
    local function knifeHandle()
        local ch = LP.Character
        local bp = LP:FindFirstChildOfClass("Backpack")
        local k = (ch and ch:FindFirstChild("Knife")) or (bp and bp:FindFirstChild("Knife"))
        return k and (k:FindFirstChild("Handle") or k:FindFirstChildWhichIsA("BasePart", true))
    end
    local function applyTrail()
        if trailObj then
            for _, o in ipairs(trailObj) do pcall(function() o:Destroy() end) end
            trailObj = nil
        end
        if not FX.trailOn then return end
        local h = knifeHandle()
        if not h then return end
        local c1, c2 = colors()
        local sz = h.Size
        local axis = Vector3.new(0, 0, 1)
        if sz.X >= sz.Y and sz.X >= sz.Z then axis = Vector3.new(1, 0, 0)
        elseif sz.Y >= sz.Z then axis = Vector3.new(0, 1, 0) end
        local half = math.max(sz.X, sz.Y, sz.Z) / 2
        local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
        a0.Position, a1.Position = axis * half, -axis * half
        a0.Parent, a1.Parent = h, h
        local tr = Instance.new("Trail")
        tr.Name = "ViskiTrail"
        tr.Attachment0, tr.Attachment1 = a0, a1
        tr.Lifetime = FX.trailLen
        tr.LightEmission = 1
        tr.Transparency = NumberSequence.new(0.1, 1)
        tr.Color = ColorSequence.new(c1, c2)
        tr.Parent = h
        trailObj = { a0, a1, tr }
    end
    task.spawn(function()
        while Viski.alive do
            task.wait(1.5)
            if FX.trailOn then
                local h = knifeHandle()
                if h and not h:FindFirstChild("ViskiTrail") then pcall(applyTrail) end
            end
        end
    end)

    -- knife animation preview ---------------------------------------------
    function FX.knifePreview(style)
        local cam = Cam()
        if not cam then return end
        local c1, c2 = colors()
        local blade = Instance.new("Part")
        blade.Anchored, blade.CanCollide, blade.CanQuery, blade.CanTouch, blade.CastShadow = true, false, false, false, false
        blade.Material = Enum.Material.Metal
        blade.Color = Color3.fromRGB(215, 225, 235)
        blade.Size = Vector3.new(0.18, 0.5, 2.2)
        blade.Parent = Workspace
        local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
        a0.Position, a1.Position = Vector3.new(0, 0, 1.1), Vector3.new(0, 0, -1.1)
        a0.Parent, a1.Parent = blade, blade
        local tr = Instance.new("Trail")
        tr.Attachment0, tr.Attachment1 = a0, a1
        tr.Lifetime = 0.5
        tr.LightEmission = 1
        tr.Transparency = NumberSequence.new(0.1, 1)
        tr.Color = ColorSequence.new(c1, c2)
        tr.Parent = blade
        local t0, dur = os.clock(), 1.4
        local conn
        conn = RunService.RenderStepped:Connect(function()
            local t = (os.clock() - t0) / dur
            local now = Cam()
            if t >= 1 or not now or not blade.Parent then
                conn:Disconnect()
                blade:Destroy()
                return
            end
            local base = now.CFrame * CFrame.new(0, -0.4, -6)
            if style == "Flip" then
                blade.CFrame = base * CFrame.Angles(t * math.pi * 4, 0, 0)
            elseif style == "Slash" then
                local ang = math.rad(135 - 270 * t)
                blade.CFrame = base * CFrame.new(2.4 * math.cos(ang), 2.4 * math.sin(ang), 0)
                    * CFrame.Angles(0, 0, ang + math.rad(90)) * CFrame.Angles(0, math.rad(90), 0)
            elseif style == "Stab" then
                blade.CFrame = now.CFrame * CFrame.new(0, -0.4, -2 - math.sin(t * math.pi) * 6)
            else
                blade.CFrame = base * CFrame.Angles(0, t * math.pi * 6, 0)
            end
        end)
    end

    -- event plumbing ------------------------------------------------------
    local gunNames = { Shoot = true, ShootGun = true }
    local throwNames = { Throw = true, KnifeThrown = true, ThrowKnife = true }
    function FX.noteAction(kind, pos) FX.lastAct = { t = os.clock(), kind = kind, pos = pos } end
    function FX.onRemote(name, ...)
        local isGun, isThrow = gunNames[name], throwNames[name]
        if not (isGun or isThrow) then return end
        local args = table.pack(...)
        local origin, aim
        for i = 1, math.min(args.n, 4) do
            local v = args[i]
            local k = typeof(v)
            if k == "CFrame" then
                if i == 1 then origin = v.Position else aim = aim or v.Position end
            elseif k == "Vector3" and i > 1 and v.Magnitude > 5 then
                aim = aim or v
            end
        end
        if not aim then return end
        local cam, me = Cam(), myHRP()
        if not origin or (me and (origin - me.Position).Magnitude > 60) then
            origin = (cam and cam.CFrame.Position) or (me and me.Position) or aim
        end
        local dir = aim - origin
        if dir.Magnitude > 3 then origin = origin + dir.Unit * 2 + Vector3.new(0, -0.8, 0) end
        local now = os.clock()
        if now - FX.lastEmit < 0.08 then return end
        FX.lastEmit = now
        FX.noteAction(isGun and "shot" or "throw", aim)
        if isGun and FX.shot then FX.shotEffect(origin, aim) end
        if isThrow and FX.throw then FX.throwEffect(origin, aim) end
    end
    function FX.onDeath(ch)
        local act = FX.lastAct
        if os.clock() - act.t > 1.4 then return end
        local root = ch:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local near
        if act.kind == "stab" then
            local me = myHRP()
            near = me and (root.Position - me.Position).Magnitude < 16
        else
            near = act.pos and (root.Position - act.pos).Magnitude < 16
        end
        if not near then return end
        FX.lastAct = { t = 0, kind = "", pos = nil }
        if FX.hit then FX.hitMarker() end
        if FX.kill then FX.killEffect(root.Position) end
    end
    local function hookChar(pl, ch)
        local hum = ch:WaitForChild("Humanoid", 5)
        if hum then hum.Died:Connect(function() FX.onDeath(ch) end) end
    end
    local function hookPlayer(pl)
        if pl == LP then return end
        if pl.Character then task.spawn(hookChar, pl, pl.Character) end
        bind(pl.CharacterAdded, function(ch) hookChar(pl, ch) end)
    end
    for _, pl in ipairs(Players:GetPlayers()) do hookPlayer(pl) end
    bind(Players.PlayerAdded, hookPlayer)

    local watched = setmetatable({}, { __mode = "k" })
    local mouse = LP:GetMouse()
    local function watchTool(t)
        if not t:IsA("Tool") or watched[t] then return end
        watched[t] = true
        t.Activated:Connect(function()
            if t.Name == "Knife" then
                FX.noteAction("stab", nil)
            elseif t.Name == "Gun" and not FX.hooked then
                local ok, pos = pcall(function() return mouse.Hit.Position end)
                local cam = Cam()
                if ok and pos and cam then
                    FX.noteAction("shot", pos)
                    if FX.shot then FX.shotEffect(cam.CFrame.Position + cam.CFrame.LookVector * 2 + Vector3.new(0, -0.8, 0), pos) end
                end
            end
        end)
    end
    local function watchContainer(c)
        if not c then return end
        for _, o in ipairs(c:GetChildren()) do watchTool(o) end
        bind(c.ChildAdded, watchTool)
    end
    watchContainer(LP.Character)
    watchContainer(LP:FindFirstChildOfClass("Backpack"))
    bind(LP.CharacterAdded, function(ch)
        task.wait(0.5)
        watchContainer(ch)
        watchContainer(LP:FindFirstChildOfClass("Backpack"))
        if FX.trailOn then task.wait(0.5); pcall(applyTrail) end
    end)
    local function syncWatch() FX.watch = FX.shot or FX.throw end
    onUnload(function()
        FX.watch, FX.shot, FX.hit, FX.kill, FX.throw, FX.trailOn = false, false, false, false, false, false
        pcall(applyTrail)
        hm.Visible = false
    end)

    -- UI --------------------------------------------------------------------
    local COLORS = { "Christmas", "Blue", "Gold", "White", "Rainbow" }
    FXTab:Section("Effect Color")
    FXTab:Selector("Effect Color", COLORS, "Christmas", function(v) FX.color = v; if FX.trailOn then pcall(applyTrail) end end)
    FXTab:Label("Colors are shared by every effect below. Effects are visuals on your screen only.")
    FXTab:Section("Shot Effect")
    FXTab:Toggle("Shot Effect", false, function(v) FX.shot = v; syncWatch() end)
    FXTab:Selector("Shot Style", { "Snowburst", "Spark", "Ring", "Lightning" }, "Snowburst", function(v) FX.shotStyle = v end)
    FXTab:Button("Preview Shot Effect", function()
        FX.shotEffect(ahead(3) + Vector3.new(0, -1, 0), ahead(45))
    end, C.greenDk)
    FXTab:Section("Hit Marker")
    FXTab:Toggle("Hit Marker", false, function(v) FX.hit = v end)
    FXTab:Selector("Hit Marker Style", { "Cross", "Plus" }, "Cross", function(v) FX.hitStyle = v end)
    FXTab:Slider("Hit Marker Size", 24, 80, 40, 4, function(v) FX.hitSize = v end, function(v) return v .. " px" end)
    FXTab:Toggle("Hit Sound", false, function(v) FX.hitSound = v end)
    FXTab:Button("Preview Hit Marker", function() FX.hitMarker(nil, false) end, C.greenDk)
    FXTab:Section("Kill Effects")
    FXTab:Toggle("Kill Effect", false, function(v) FX.kill = v end)
    FXTab:Selector("Kill Style", { "Snow Poof", "Explosion", "Gift Burst", "Soul Rise", "Lightning Strike" }, "Snow Poof", function(v) FX.killStyle = v end)
    FXTab:Toggle("Kill Sound", false, function(v) FX.killSound = v end)
    FXTab:Button("Preview Kill Effect", function() FX.killEffect(ahead(14)) end, C.greenDk)
    FXTab:Section("Knife Trail")
    FXTab:Toggle("Knife Trail Effect", false, function(v) FX.trailOn = v; pcall(applyTrail) end)
    FXTab:Slider("Trail Length", 0.2, 1.5, 0.6, 0.1, function(v) FX.trailLen = v; if FX.trailOn then pcall(applyTrail) end end,
        function(v) return string.format("%.1f s", v) end)
    FXTab:Label("The trail sticks to your own knife and shows while you swing it. Equip the knife first.")
    FXTab:Section("Throw Effect")
    FXTab:Toggle("Throw Effect", false, function(v) FX.throw = v; syncWatch() end)
    FXTab:Selector("Throw Style", { "Trail", "Comet", "Rainbow" }, "Trail", function(v) FX.throwStyle = v end)
    FXTab:Button("Preview Throw Effect", function()
        FX.throwEffect(ahead(3) + Vector3.new(0, -1, 0), ahead(50))
    end, C.greenDk)
    FXTab:Section("Knife Animation Preview")
    FXTab:Selector("Knife Animation", { "Spin", "Slash", "Flip", "Stab" }, "Spin", function(v) FX.knifeAnim = v end)
    FXTab:Button("Preview Knife Animation", function() FX.knifePreview(FX.knifeAnim) end, C.greenDk)
    FXTab:Label("Shot and throw effects need the executor hook (the same one Silent Aim uses). Hit marker and kill effects trigger when someone dies right after your shot, throw or stab.")
end

----------------------------------------------------------------------
-- MENU SEARCH
----------------------------------------------------------------------
do
    local Debris = game:GetService("Debris")
    local SearchBtn = topButton("", -82, Color3.fromRGB(30, 60, 52))
    SearchBtn.TextSize = 14
    Viski.Icon(SearchBtn, "search", 16)
    Viski.SearchBtn = SearchBtn
    local Panel = New("Frame", { Parent = Main, Position = UDim2.fromOffset(12, 54), Size = UDim2.new(1, -24, 1, -66),
        BackgroundColor3 = C.bg, BorderSizePixel = 0, Visible = false, ZIndex = 150 })
    Corner(Panel, 12); Stroke(Panel, C.gold, 1.6, 0.2)
    local Box = New("TextBox", { Parent = Panel, Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 34),
        BackgroundColor3 = C.card, Text = "", PlaceholderText = "Search any feature…", PlaceholderColor3 = C.dim,
        TextColor3 = C.snow, Font = Enum.Font.GothamMedium, TextSize = 14, ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 151 })
    Corner(Box, 9)
    New("UIPadding", { Parent = Box, PaddingLeft = UDim.new(0, 32) })
    Viski.IconImage(Panel, "search", 16, C.dim, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(20, 27), ZIndex = 152 })
    local Results = New("ScrollingFrame", { Parent = Panel, Position = UDim2.fromOffset(10, 52), Size = UDim2.new(1, -20, 1, -62),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.gold,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 151 })
    New("UIListLayout", { Parent = Results, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })

    local function buildIndex()
        local list = {}
        for _, tab in ipairs(Tabs) do
            local kids = {}
            for _, ch in ipairs(tab.Scroll:GetChildren()) do
                if ch:IsA("GuiObject") then kids[#kids + 1] = ch end
            end
            table.sort(kids, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
            local section = ""
            for _, ch in ipairs(kids) do
                local title = ch:GetAttribute("SectionTitle")
                if title then
                    section = title
                    list[#list + 1] = { name = title, section = "", isSection = true, tab = tab, frame = ch,
                        key = string.lower(title .. " " .. tab.Name) }
                elseif not ch:FindFirstChildOfClass("UIListLayout") then
                    local name
                    for _, d in ipairs(ch:GetDescendants()) do
                        if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then name = d.Text; break end
                    end
                    if name and #name <= 48 then
                        list[#list + 1] = { name = name, section = section, tab = tab, frame = ch,
                            key = string.lower(name .. " " .. section .. " " .. tab.Name) }
                    end
                end
            end
        end
        return list
    end
    local function go(it)
        Panel.Visible = false
        SelectTab(it.tab)
        task.delay(0.45, function()
            local sc, fr = it.tab.Scroll, it.frame
            if not (sc and fr and fr.Parent) then return end
            local scale = math.max(0.01, MainScale.Scale)
            local y = (fr.AbsolutePosition.Y - sc.AbsolutePosition.Y) / scale + sc.CanvasPosition.Y
            sc.CanvasPosition = Vector2.new(0, math.max(0, y - 8))
            local st = Instance.new("UIStroke")
            st.Color = C.gold
            st.Thickness = 2.5
            st.Parent = fr
            tw(st, { Transparency = 1 }, 1.6)
            Debris:AddItem(st, 1.8)
        end)
    end
    local function render(q)
        for _, ch in ipairs(Results:GetChildren()) do
            if ch:IsA("GuiObject") then ch:Destroy() end
        end
        q = string.lower(string.match(q or "", "^%s*(.-)%s*$"))
        local words = {}
        for w in string.gmatch(q, "%S+") do words[#words + 1] = w end
        local shown = 0
        for _, it in ipairs(buildIndex()) do
            local ok = true
            if #words == 0 then
                ok = it.isSection == true
            else
                for _, w in ipairs(words) do
                    if not string.find(it.key, w, 1, true) then ok = false; break end
                end
            end
            if ok and shown < 60 then
                shown = shown + 1
                local b = New("TextButton", { Parent = Results, LayoutOrder = shown, Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = C.card,
                    Text = "", AutoButtonColor = false, ZIndex = 152 })
                Corner(b, 8)
                New("TextLabel", { Parent = b, Position = UDim2.fromOffset(10, 3), Size = UDim2.new(1, -20, 0, 18), BackgroundTransparency = 1,
                    Text = it.name, TextColor3 = C.snow, Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 153 })
                New("TextLabel", { Parent = b, Position = UDim2.fromOffset(10, 21), Size = UDim2.new(1, -20, 0, 16), BackgroundTransparency = 1,
                    Text = it.tab.Name .. (it.isSection and "  •  section" or ("  •  " .. it.section)), TextColor3 = C.dim,
                    Font = Enum.Font.GothamMedium, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 153 })
                b.Activated:Connect(function() go(it) end)
            end
        end
        if shown == 0 then
            New("TextLabel", { Parent = Results, Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Text = "No results",
                TextColor3 = C.dim, Font = Enum.Font.GothamMedium, TextSize = 13, ZIndex = 152 })
        end
    end
    local searchToken = 0
    Box:GetPropertyChangedSignal("Text"):Connect(function()
        searchToken = searchToken + 1
        local mine = searchToken
        task.delay(0.15, function() if mine == searchToken and Panel.Visible then render(Box.Text) end end)
    end)
    SearchBtn.Activated:Connect(function()
        if Panel.Visible then
            Panel.Visible = false
        else
            Panel.Visible = true
            Box.Text = ""
            render("")
            Box:CaptureFocus()
        end
    end)
end

----------------------------------------------------------------------
-- GUIDED TOUR (first run, can be skipped or replayed from Settings)
----------------------------------------------------------------------
do
    local Tour = { idx = 0, active = false }
    local steps = {
        { title = "Welcome to Viski Loader", text = "Let's take a quick tour of the menu. You can skip it at any time." },
        { title = "Tabs", text = "Every feature group lives in a tab on the left: Player, Sheriff, Murderer, Auto Farm, Visuals and more.",
            target = function() return SideBG end },
        { title = "Search", text = "Looking for a feature? Tap the magnifier, type its name and tap a result to jump straight to it.",
            target = function() return Viski.SearchBtn end },
        { title = "Ready Profiles", text = "The Home tab has ready-made profiles. One tap sets up a whole play style, like Sheriff Pro or Low Lag.",
            target = function() return PageArea end, tab = "Home" },
        { title = "Player profiles", text = "Small avatar bubbles show up on screen. Tap one to teleport, follow, stick behind, spectate, copy a name or kill (knife button, Murderer only)." },
        { title = "Safe Players", text = "In Player Manager you can mark friends and friends of friends as Safe. No tool ever targets a Safe player.",
            target = function() return PageArea end, tab = "Player Manager" },
        { title = "Hide and reopen", text = "The minus button hides the menu. Bring it back with the tree button or your menu key.",
            target = function() return MinBtn end },
        { title = "Settings and lag", text = "In Settings you can resize the menu and turn on Low Effects Mode if the game lags. You can replay this tour there too.",
            target = function() return PageArea end, tab = "Settings" },
        { title = "You're all set!", text = "Happy holidays and have fun!" },
    }
    local Box = New("Frame", { Parent = Gui, BackgroundTransparency = 1, Visible = false, ZIndex = 690 })
    Corner(Box, 10)
    Stroke(Box, C.gold, 3, 0)
    local Card = New("Frame", { Parent = Gui, Size = UDim2.fromOffset(284, 158), BackgroundColor3 = C.bg, Visible = false, ZIndex = 700 })
    Corner(Card, 14); Stroke(Card, C.gold, 2, 0.1)
    local cTitle = New("TextLabel", { Parent = Card, Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(200, 20), BackgroundTransparency = 1,
        Text = "", TextColor3 = C.gold, Font = Enum.Font.GothamBlack, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 701 })
    local cStep = New("TextLabel", { Parent = Card, Position = UDim2.new(1, -64, 0, 10), Size = UDim2.fromOffset(50, 20), BackgroundTransparency = 1,
        Text = "", TextColor3 = C.dim, Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 701 })
    local cText = New("TextLabel", { Parent = Card, Position = UDim2.fromOffset(14, 34), Size = UDim2.fromOffset(256, 72), BackgroundTransparency = 1,
        Text = "", TextColor3 = C.snow, Font = Enum.Font.GothamMedium, TextSize = 12, TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 701 })
    local function tourBtn(text, x, w, col)
        local b = New("TextButton", { Parent = Card, Position = UDim2.fromOffset(x, 118), Size = UDim2.fromOffset(w, 30), BackgroundColor3 = col,
            Text = text, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, ZIndex = 702 })
        Corner(b, 8); pressFx(b)
        return b
    end
    local skipB = tourBtn("Skip", 14, 64, Color3.fromRGB(70, 50, 56))
    local backB = tourBtn("Back", 134, 64, C.greenDk)
    local nextB = tourBtn("Next", 204, 66, C.green)

    local function finish()
        Tour.active = false
        Box.Visible, Card.Visible = false, false
        if not S.tourDone then S.tourDone = true; Save() end
    end
    local function show(i)
        i = math.clamp(i, 1, #steps)
        Tour.idx = i
        local st = steps[i]
        if not Menu.open then Menu.Show(); task.wait(0.55) end
        if st.tab then
            for _, t in ipairs(Tabs) do
                if t.Name == st.tab then SelectTab(t) end
            end
            task.wait(0.45)
        end
        cTitle.Text = st.title
        cText.Text = st.text
        cStep.Text = i .. "/" .. #steps
        backB.Visible = i > 1
        nextB.Text = (i == #steps) and "Done" or "Next"
        local cam = Cam()
        local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
        local target = st.target and st.target()
        if target and target.Parent and target.AbsoluteSize.X > 0 then
            local abs, size = target.AbsolutePosition, target.AbsoluteSize
            local origin = Gui.AbsolutePosition
            Box.Position = UDim2.fromOffset(abs.X - origin.X - 3, abs.Y - origin.Y - 3)
            Box.Size = UDim2.fromOffset(size.X + 6, size.Y + 6)
            Box.Visible = true
            local cx = abs.X + size.X / 2
            local cy = abs.Y + size.Y / 2
            local y = (cy < vp.Y / 2) and (vp.Y - 172) or 12
            Card.Position = UDim2.fromOffset(math.clamp(cx - 142, 8, math.max(8, vp.X - 292)), y)
        else
            Box.Visible = false
            Card.Position = UDim2.fromOffset(math.max(8, vp.X / 2 - 142), math.max(8, vp.Y / 2 - 79))
        end
        Card.Visible = true
    end
    nextB.Activated:Connect(function()
        if not Tour.active then return end
        if Tour.idx >= #steps then finish() else task.spawn(show, Tour.idx + 1) end
    end)
    backB.Activated:Connect(function()
        if Tour.active and Tour.idx > 1 then task.spawn(show, Tour.idx - 1) end
    end)
    skipB.Activated:Connect(function() if Tour.active then finish() end end)
    function Viski.StartTour()
        Tour.active = true
        task.spawn(show, 1)
    end
    onUnload(function() Tour.active = false; Box.Visible, Card.Visible = false, false end)
end

----------------------------------------------------------------------
-- CONFIG SYSTEM (save / load / delete / auto load / export / import)
----------------------------------------------------------------------
do
    local SKIP = { ["Settings/Lock Config"] = true, ["Settings/Menu Key"] = true, ["Player/Invisible"] = true, ["Player/Desync"] = true,
        ["Snipe/Auto Find Clean Server"] = true, ["Snipe/Auto Hop When Bots Found"] = true } -- never restore auto-teleport features from a config
    S.configs = type(S.configs) == "table" and S.configs or {}
    S.autoConfig = type(S.autoConfig) == "string" and S.autoConfig or ""

    local function snapshot()
        local data, n = {}, 0
        for key, c in pairs(Viski.Ctl or {}) do
            if not SKIP[key] then
                local ok, v = pcall(function() return c.obj:Get() end)
                if ok and (type(v) == "boolean" or type(v) == "number" or type(v) == "string") then
                    data[key] = v
                    n = n + 1
                end
            end
        end
        return data, n
    end
    local loading = false
    local KIND_ORDER = { selector = 1, slider = 2, toggle = 3 }
    local function applyData(data, label)
        if loading then Notify("A config is already loading", 2); return end
        loading = true
        task.spawn(function()
            local keys = {}
            for key in pairs(data) do
                if Viski.Ctl[key] and not SKIP[key] then keys[#keys + 1] = key end
            end
            table.sort(keys, function(x, y)
                local kx, ky = KIND_ORDER[Viski.Ctl[x].kind] or 9, KIND_ORDER[Viski.Ctl[y].kind] or 9
                if kx ~= ky then return kx < ky end
                return x < y
            end)
            for i, key in ipairs(keys) do
                local c, v = Viski.Ctl[key], data[key]
                pcall(function()
                    if c.kind == "toggle" then
                        if type(v) == "boolean" and c.obj:Get() ~= v then c.obj:Set(v) end
                    elseif c.kind == "slider" then
                        if type(v) == "number" then
                            c.obj:Set(v)
                            if c.cb then task.spawn(c.cb, v) end
                        end
                    elseif c.kind == "selector" then
                        if type(v) == "string" then
                            c.obj:Set(v)
                            if c.cb then task.spawn(c.cb, v) end
                        end
                    end
                end)
                if i % 8 == 0 then task.wait() end
            end
            loading = false
            Notify("Loaded config: " .. label .. " (" .. #keys .. " settings)", 3, C.green)
        end)
    end
    function Viski.LoadConfig(name)
        local data = S.configs[name]
        if type(data) == "table" then applyData(data, name) end
    end

    local function cleanName(text)
        local name = string.match(text or "", "^%s*(.-)%s*$")
        return string.sub(name, 1, 24)
    end
    local function countKeys(t)
        local n = 0
        for _ in pairs(t) do n = n + 1 end
        return n
    end

    SetTab:Section("Configs")
    local nameRow = New("Frame", { Parent = SetTab.Scroll, LayoutOrder = SetTab:NextOrder(), Size = UDim2.new(1, -4, 0, 38),
        BackgroundColor3 = C.card, BorderSizePixel = 0, ZIndex = 5 })
    Corner(nameRow, 10); Stroke(nameRow, C.line, 1, 0.4)
    local nameBox = New("TextBox", { Parent = nameRow, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0),
        BackgroundTransparency = 1, Text = "", PlaceholderText = "Config name…", PlaceholderColor3 = C.dim, TextColor3 = C.snow,
        Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ZIndex = 6 })
    local listF = New("Frame", { Parent = SetTab.Scroll, LayoutOrder = 0, Size = UDim2.new(1, -4, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
    New("UIListLayout", { Parent = listF, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })

    local function render()
        for _, ch in ipairs(listF:GetChildren()) do
            if ch:IsA("GuiObject") then ch:Destroy() end
        end
        local names = {}
        for name in pairs(S.configs) do names[#names + 1] = name end
        table.sort(names, function(x, y) return string.lower(x) < string.lower(y) end)
        if #names == 0 then
            New("TextLabel", { Parent = listF, Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = "No saved configs yet",
                TextColor3 = C.dim, Font = Enum.Font.GothamMedium, TextSize = 12, ZIndex = 6 })
        end
        for i, name in ipairs(names) do
            local f = New("Frame", { Parent = listF, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = C.card, BorderSizePixel = 0, ZIndex = 6 })
            Corner(f, 10); Stroke(f, C.line, 1, 0.5)
            New("TextLabel", { Parent = f, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -170, 0, 18), BackgroundTransparency = 1,
                Text = name, TextColor3 = C.snow, Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 7 })
            New("TextLabel", { Parent = f, Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -170, 0, 16), BackgroundTransparency = 1,
                Text = countKeys(S.configs[name]) .. " settings" .. (S.autoConfig == name and "  •  auto load" or ""),
                TextColor3 = (S.autoConfig == name) and C.gold or C.dim, Font = Enum.Font.GothamMedium, TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7 })
            local function mini(text, xOff, w, col, cb)
                local isIcon = string.sub(text, 1, 1) == "@"
                local b = New("TextButton", { Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xOff, 0.5, 0),
                    Size = UDim2.fromOffset(w, 30), BackgroundColor3 = col, Text = isIcon and "" or text, TextColor3 = Color3.new(1, 1, 1),
                    Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, ZIndex = 8 })
                Corner(b, 8); pressFx(b)
                if isIcon then Viski.Icon(b, string.sub(text, 2), 16) end
                b.Activated:Connect(cb)
            end
            mini("@trash", -8, 34, Color3.fromRGB(150, 50, 60), function()
                S.configs[name] = nil
                if S.autoConfig == name then S.autoConfig = "" end
                Save()
                render()
                Notify("Deleted config: " .. name, 2)
            end)
            mini("@star", -48, 34, (S.autoConfig == name) and C.gold or C.off, function()
                S.autoConfig = (S.autoConfig == name) and "" or name
                Save()
                render()
                Notify(S.autoConfig == "" and "Auto load is off" or ("Auto load: " .. name), 2)
            end)
            mini("Load", -88, 62, C.green, function() applyData(S.configs[name] or {}, name) end)
        end
    end
    SetTab:Button("Save Config", function()
        local name = cleanName(nameBox.Text)
        if name == "" then Notify("Type a config name first", 2, C.redHi); return end
        local data, n = snapshot()
        S.configs[name] = data
        Save()
        render()
        Notify("Saved config: " .. name .. " (" .. n .. " settings)", 2.5, C.green)
    end, C.green)
    listF.LayoutOrder = SetTab:NextOrder()
    SetTab:Label("Saves every toggle, slider and selector of the menu. Tap Load to apply a config, the star makes it load by itself at startup. Lock Config stops anything from being written to disk.")
    local importRow = New("Frame", { Parent = SetTab.Scroll, LayoutOrder = SetTab:NextOrder(), Size = UDim2.new(1, -4, 0, 38),
        BackgroundColor3 = C.card, BorderSizePixel = 0, ZIndex = 5 })
    Corner(importRow, 10); Stroke(importRow, C.line, 1, 0.4)
    local importBox = New("TextBox", { Parent = importRow, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0),
        BackgroundTransparency = 1, Text = "", PlaceholderText = "Paste an exported config here…", PlaceholderColor3 = C.dim,
        TextColor3 = C.snow, Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6 })
    SetTab:Button("Import Config", function()
        local ok, decoded = pcall(function() return HttpService:JSONDecode(importBox.Text) end)
        if not (ok and type(decoded) == "table" and type(decoded.data) == "table") then
            Notify("That is not a valid config", 2.5, C.redHi)
            return
        end
        local name = cleanName(type(decoded.name) == "string" and decoded.name or "Imported")
        if name == "" then name = "Imported" end
        local base, n = name, 1
        while S.configs[name] do n = n + 1; name = string.sub(base, 1, 20) .. " " .. n end
        S.configs[name] = decoded.data
        Save()
        importBox.Text = ""
        render()
        Notify("Imported config: " .. name, 2.5, C.green)
    end, C.greenDk)
    SetTab:Button("Export Current Settings (copy)", function()
        local data, n = snapshot()
        local name = cleanName(nameBox.Text)
        local json = HttpService:JSONEncode({ name = name ~= "" and name or "Exported", data = data })
        if type(setclipboard) == "function" then
            pcall(setclipboard, json)
            Notify("Copied " .. n .. " settings to the clipboard", 2.5, C.green)
        else
            Notify("Clipboard is not supported here", 2.5, C.redHi)
        end
    end, C.greenDk)
    render()
end

----------------------------------------------------------------------
-- FINAL TAB ORDER
----------------------------------------------------------------------
----------------------------------------------------------------------
-- RAW PORT: Radio / Crosshair / Teleports tabs (only controls Viski did not have)
-- Not ported on purpose: TP to Lobby / TP to Game Arena (Viski Map tab has Lobby / Match),
-- TP to Player + Refresh (Viski Player Manager has TP), Anti Lag (Viski has FPS Boost / Less Lag).
----------------------------------------------------------------------
do
    local RadioTab = NewTab("Radio", "radio")
    local SoundService = game:GetService("SoundService")
    local inv = ReplicatedStorage:FindFirstChild("Remotes")
    inv = inv and inv:FindFirstChild("Inventory")
    local playSong = inv and inv:FindFirstChild("PlaySong")
    local R = {
        mode = "Server (FE)", id = "", volume = 50, looped = false, sound = nil,
        mute = false, muted = setmetatable({}, { __mode = "k" }), conAdd = nil, conRem = nil,
    }

    function R.isOtherRadio(snd)
        if not snd or not snd:IsA("Sound") or snd == R.sound then return false end
        for _, pl in ipairs(Players:GetPlayers()) do
            local ch = pl ~= LP and pl.Character or nil
            if ch and snd:IsDescendantOf(ch) then
                local node = snd
                while node and node ~= ch do
                    local n = node.Name:lower()
                    if n:find("radio", 1, true) or n:find("boombox", 1, true) then return true end
                    node = node.Parent
                end
                return false
            end
        end
        return false
    end
    function R.unmuteOne(snd)
        local info = R.muted[snd]
        if not info then return end
        if info.conn then info.conn:Disconnect() end
        if snd and snd.Parent then pcall(function() snd.Volume = info.volume end) end
        R.muted[snd] = nil
    end
    function R.muteOne(snd)
        if not R.mute or not R.isOtherRadio(snd) or R.muted[snd] then return end
        R.muted[snd] = {
            volume = snd.Volume,
            conn = snd:GetPropertyChangedSignal("Volume"):Connect(function()
                if R.mute and snd.Parent and snd.Volume ~= 0 then snd.Volume = 0 end
            end),
        }
        snd.Volume = 0
    end
    function R.setMute(on)
        R.mute = on and true or false
        if not R.mute then
            if R.conAdd then R.conAdd:Disconnect(); R.conAdd = nil end
            if R.conRem then R.conRem:Disconnect(); R.conRem = nil end
            for snd in pairs(R.muted) do R.unmuteOne(snd) end
            return
        end
        if not R.conAdd then R.conAdd = Workspace.DescendantAdded:Connect(R.muteOne) end
        if not R.conRem then
            R.conRem = Workspace.DescendantRemoving:Connect(function(d) if R.muted[d] then R.unmuteOne(d) end end)
        end
        task.spawn(function()
            for i, d in ipairs(Workspace:GetDescendants()) do
                if not R.mute then break end
                if d:IsA("Sound") then R.muteOne(d) end
                if i % 250 == 0 then RunService.Heartbeat:Wait() end
            end
        end)
    end
    function R.getSound()
        if R.sound and R.sound.Parent then return R.sound end
        local old = SoundService:FindFirstChild("ViskiLocalRadio")
        if old then old:Destroy() end
        local s = Instance.new("Sound")
        s.Name = "ViskiLocalRadio"
        s.Volume = R.volume / 100
        s.Looped = R.looped
        s.Parent = SoundService
        R.sound = s
        return s
    end
    function R.parseId(text)
        local m = tostring(text or ""):match("(%d+)")
        if not m or tonumber(m) == 0 then return nil end
        return m
    end
    function R.playLocal(id)
        local s = R.getSound()
        s:Stop()
        s.SoundId = "rbxassetid://" .. id
        s.TimePosition = 0
        s:Play()
    end
    function R.play()
        local id = R.parseId(R.id)
        if not id then Notify("Enter a valid Roblox audio ID.", 3, C.redHi) return end
        if R.mode == "Server (FE)" then
            if LP:GetAttribute("Radio") and playSong and playSong:IsA("RemoteEvent") then
                playSong:FireServer("https://www.roblox.com/asset/?id=" .. id)
                Notify("Playing through MM2's server radio.", 3, C.green)
                return
            end
            R.playLocal(id)
            Notify("MM2 Radio access was not detected. Playing locally instead.", 4, C.redHi)
            return
        end
        R.playLocal(id)
    end
    function R.stop()
        if R.sound then R.sound:Stop(); R.sound.SoundId = "" end
        if R.mode == "Server (FE)" and LP:GetAttribute("Radio") and playSong and playSong:IsA("RemoteEvent") then
            playSong:FireServer("")
        end
    end

    RadioTab:Section("FE Radio")
    RadioTab:Label("Server (FE) uses MM2's replicated radio and requires Radio access. Local mode is heard only by you.")
    RadioTab:Input("Audio ID", "Enter a Roblox audio ID", "", function(text) R.id = tostring(text or "") end)
    RadioTab:Selector("Radio Mode", { "Server (FE)", "Local" }, "Server (FE)", function(v)
        if v == "Server (FE)" or v == "Local" then R.stop(); R.mode = v end
    end)
    RadioTab:Slider("Local Volume", 0, 100, 50, 1, function(v)
        R.volume = math.clamp(tonumber(v) or 50, 0, 100)
        if R.sound then R.sound.Volume = R.volume / 100 end
    end)
    RadioTab:Toggle("Loop Local Radio", false, function(v)
        R.looped = v and true or false
        if R.sound then R.sound.Looped = R.looped end
    end)
    RadioTab:Toggle("Mute Other Players' Radios", false, function(v) R.setMute(v) end)
    RadioTab:Button("Play Radio", function() R.play() end)
    RadioTab:Button("Stop Radio", function() R.stop() end)
    ---------------------------------------------------------------- preset music (local playback)
    local PRESET_TRACKS = {
        { name = "Moonlight Sonata (I)", file = "radio_moonlight.ogg", url = "https://upload.wikimedia.org/wikipedia/commons/4/48/Ludwig_van_Beethoven_-_sonata_no._14_in_c_sharp_minor_%27moonlight%27%2C_op._27_no._2_-_i._adagio_sostenuto.ogg", note = "Beethoven, Paul Pitman for Musopen, public domain" },
        { name = "Gymnopedie No. 1", file = "radio_gymnopedie.ogg", url = "https://upload.wikimedia.org/wikipedia/commons/9/90/Erik_Satie_-_gymnopedies_-_la_1_ere._lent_et_douloureux.ogg", note = "Satie, see the file page on Wikimedia Commons for the recording license" },
        { name = "Canon in D (synth)", file = "radio_canon.ogg", url = "https://upload.wikimedia.org/wikipedia/commons/8/8a/Canon_and_Gigue_in_D.ogg", note = "Pachelbel arr. JCHall, see the file page on Wikimedia Commons for the license" },
        { name = "Chant du menestrel", file = "radio_menestrel.ogg", url = "https://upload.wikimedia.org/wikipedia/commons/5/54/Alexander_Glazunov_-_chant_du_menestrel%2C_op._71.ogg", note = "Glazunov, Musopen, public domain" },
    }
    function R.playPreset(p, label)
        task.spawn(function()
            if type(writefile) ~= "function" or type(getcustomasset) ~= "function" then
                Notify("This executor has no writefile/getcustomasset, presets need both.", 4, C.redHi)
                return
            end
            Notify("Loading " .. p.name .. "...", 3, C.gold)
            local ok, res = pcall(function()
                local path = SAVE_DIR .. "/" .. p.file
                local have = type(isfile) == "function" and isfile(path)
                if not have then
                    local data = game:HttpGet(p.url)
                    if type(data) ~= "string" or #data < 1024 then error("download failed") end
                    if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(SAVE_DIR) then makefolder(SAVE_DIR) end
                    writefile(path, data)
                end
                return getcustomasset(path)
            end)
            if not Viski.alive then return end
            if not (ok and res) then
                Notify("Could not load preset: " .. tostring(res), 4, C.redHi)
                return
            end
            local snd = R.getSound()
            snd:Stop()
            snd.SoundId = res
            snd.Volume = R.volume / 100
            snd.Looped = R.looped
            snd.TimePosition = 0
            snd:Play()
            label:Set("Now playing: " .. p.name .. "  \u{2022}  " .. p.note)
            Notify("Playing " .. p.name, 3, C.green)
        end)
    end
    RadioTab:Section("Preset Music")
    local nowLbl = RadioTab:Label("Four ready-made tracks (public domain or free recordings from Wikimedia Commons). They play locally, so only you hear them. Use Stop Radio to stop.")
    for _, p in ipairs(PRESET_TRACKS) do
        RadioTab:Button("Play: " .. p.name, function() R.playPreset(p, nowLbl) end, C.greenDk)
    end
    onUnload(function()
        R.setMute(false)
        if R.sound then pcall(function() R.sound:Destroy() end); R.sound = nil end
    end)
end

do
    local CrossTab = NewTab("Crosshair", "locate-fixed")
    local X = {
        enabled = false, style = "star", mode = "Shiftlock / First Person", size = 30, speed = 360,
        rgb = false, color = Color3.fromRGB(255, 255, 255), gui = nil, root = nil, parts = {},
        conn = nil, cursorConn = nil, angle = 0, last = 0, hidden = false, suppress = false, origIcon = nil,
        interval = UIS.TouchEnabled and (1 / 30) or (1 / 60),
    }
    local ugs = nil
    pcall(function() ugs = UserSettings():GetService("UserGameSettings") end)

    function X.restoreCursor()
        X.suppress = false
        if X.hidden and X.origIcon ~= nil then UIS.MouseIconEnabled = X.origIcon end
        X.hidden, X.origIcon = false, nil
    end
    function X.hideCursor()
        if not X.hidden then X.origIcon = UIS.MouseIconEnabled; X.hidden = true end
        X.suppress = true
        UIS.MouseIconEnabled = false
    end
    function X.destroy()
        if X.conn then X.conn:Disconnect(); X.conn = nil end
        if X.cursorConn then X.cursorConn:Disconnect(); X.cursorConn = nil end
        if X.gui then pcall(function() X.gui:Destroy() end); X.gui, X.root = nil, nil end
        table.clear(X.parts)
        X.angle, X.last = 0, 0
        X.restoreCursor()
    end
    function X.apply()
        local col = X.rgb and Color3.fromHSV(os.clock() * 0.16 % 1, 0.9, 1) or X.color
        for _, p in ipairs(X.parts) do
            if p and p.Parent then
                if p:IsA("ImageLabel") then p.ImageColor3 = col
                elseif p:IsA("TextLabel") then p.TextColor3 = col
                elseif p:IsA("UIStroke") then p.Color = col
                else p.BackgroundColor3 = col end
            end
        end
    end
    -- raw draws Lucide icons through WindUI's icon module; those images are not available here,
    -- so the four styles are drawn with glyphs / frames instead
    function X.bar(parent, pos, size)
        local f = Instance.new("Frame")
        f.AnchorPoint = Vector2.new(0.5, 0.5)
        f.Position, f.Size = pos, size
        f.BorderSizePixel = 0
        f.BackgroundColor3 = X.color
        f.ZIndex = 101
        f.Parent = parent
        table.insert(X.parts, f)
        return f
    end
    function X.icon(parent, name)
        local img = Viski.IconImage(parent, name, 24, X.color, { Size = UDim2.fromScale(1, 1), ZIndex = 101 })
        table.insert(X.parts, img)
    end
    function X.glyph(parent, text)
        local t = Instance.new("TextLabel")
        t.AnchorPoint = Vector2.new(0.5, 0.5)
        t.Position = UDim2.fromScale(0.5, 0.5)
        t.Size = UDim2.fromScale(1, 1)
        t.BackgroundTransparency = 1
        t.Text = text
        t.Font = Enum.Font.GothamBold
        t.TextScaled = true
        t.TextColor3 = X.color
        t.ZIndex = 101
        t.Parent = parent
        table.insert(X.parts, t)
    end
    function X.build()
        X.destroy()
        if not X.enabled then return end
        local sg = Instance.new("ScreenGui")
        sg.Name = "ViskiCrosshair"
        sg.IgnoreGuiInset = true
        sg.ResetOnSpawn = false
        sg.DisplayOrder = 40
        local root = Instance.new("Frame")
        root.Name = "CustomCrosshair"
        root.AnchorPoint = Vector2.new(0.5, 0.5)
        root.Position = UDim2.fromScale(0.5, 0.5)
        root.Size = UDim2.fromOffset(X.size, X.size)
        root.BackgroundTransparency = 1
        root.BorderSizePixel = 0
        root.ZIndex = 100
        root.Parent = sg
        local th = math.max(2, math.floor(X.size / 12))
        if X.style == "star" then X.icon(root, "star")
        elseif X.style == "heart" then X.icon(root, "heart")
        elseif X.style == "circle-plus" then
            local ring = Instance.new("Frame")
            ring.AnchorPoint = Vector2.new(0.5, 0.5)
            ring.Position, ring.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
            ring.BackgroundTransparency = 1
            ring.ZIndex = 101
            ring.Parent = root
            local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(1, 0); rc.Parent = ring
            local st = Instance.new("UIStroke"); st.Thickness = th; st.Color = X.color; st.Parent = ring
            table.insert(X.parts, st)
            X.bar(root, UDim2.fromScale(0.5, 0.5), UDim2.new(0.5, 0, 0, th))
            X.bar(root, UDim2.fromScale(0.5, 0.5), UDim2.new(0, th, 0.5, 0))
        else -- crosshair
            X.bar(root, UDim2.fromScale(0.5, 0.17), UDim2.new(0, th, 0.3, 0))
            X.bar(root, UDim2.fromScale(0.5, 0.83), UDim2.new(0, th, 0.3, 0))
            X.bar(root, UDim2.fromScale(0.17, 0.5), UDim2.new(0.3, 0, 0, th))
            X.bar(root, UDim2.fromScale(0.83, 0.5), UDim2.new(0.3, 0, 0, th))
        end
        local parent
        if type(gethui) == "function" then
            local okh, h = pcall(gethui)
            if okh and h then parent = h end
        end
        sg.Parent = parent or CoreGui
        X.gui, X.root = sg, root
        X.apply()
        X.last = os.clock()
        X.cursorConn = UIS:GetPropertyChangedSignal("MouseIconEnabled"):Connect(function()
            if X.enabled and X.suppress and UIS.MouseIconEnabled then UIS.MouseIconEnabled = false end
        end)
        X.conn = RunService.RenderStepped:Connect(function(dt)
            if not X.enabled or not X.root or not X.root.Parent then return end
            local now = os.clock()
            local el = now - X.last
            if el < X.interval then return end
            X.last = now
            local head = LP.Character and LP.Character:FindFirstChild("Head")
            local cam = Cam()
            local firstPerson = LP.CameraMode == Enum.CameraMode.LockFirstPerson or (head and cam and (cam.CFrame.Position - head.Position).Magnitude <= 1.25) or false
            local icon = LP:GetMouse().Icon
            local locked = type(icon) == "string" and string.find(string.lower(icon), "mouselockedcursor", 1, true) ~= nil
            firstPerson = firstPerson or locked or (ugs ~= nil and ugs.RotationType == Enum.RotationType.CameraRelative)
            X.root.Visible = X.mode == "Always" or firstPerson
            if firstPerson then X.hideCursor() else X.restoreCursor() end
            X.angle = (X.angle + X.speed * math.max(el, dt)) % 360
            X.root.Rotation = X.angle
            if X.rgb then X.apply() end
        end)
    end

    CrossTab:Section("Custom Crosshair")
    CrossTab:Toggle("Custom Crosshair", false, function(v) X.enabled = v and true or false; X.build() end)
    CrossTab:Selector("Crosshair Style", { "star", "heart", "circle-plus", "crosshair" }, "star", function(v)
        X.style = v
        if X.enabled then X.build() end
    end)
    CrossTab:Selector("Crosshair Visibility", { "Shiftlock / First Person", "Always" }, "Shiftlock / First Person", function(v) X.mode = v end)
    CrossTab:Slider("Crosshair Size", 16, 64, 30, 1, function(v)
        X.size = tonumber(v) or 30
        if X.enabled then X.build() end
    end)
    CrossTab:Toggle("RGB Crosshair", false, function(v) X.rgb = v and true or false; X.apply() end)
    CrossTab:ColorInput("Crosshair Color", Color3.fromRGB(255, 255, 255), function(c)
        if typeof(c) == "Color3" then X.color = c; X.apply() end
    end)
    onUnload(function() X.enabled = false; X.destroy() end)
end

do
    local TpTab = NewTab("Teleports", "compass")
    local TS = { board = "Board 1", auto = false, gen = 0, safe = nil }

    local function alive()
        local ch = LP.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if ch and hum and hum.Health > 0 and hrp then return ch, hrp end
        return nil
    end
    local function tpTo(cf, label)
        local ch, hrp = alive()
        if not ch then Notify("Your character is not alive.", 2.5, C.redHi) return false end
        pcall(function()
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            ch:PivotTo(cf)
            hrp.CFrame = cf
        end)
        Notify("Teleported to " .. (label or "location") .. "!", 2, C.green)
        return true
    end
    local function hasTool(pl, name)
        local ch = pl.Character
        local bp = pl:FindFirstChildOfClass("Backpack")
        return (ch and ch:FindFirstChild(name)) or (bp and bp:FindFirstChild(name)) or nil
    end
    local function tpRole(role)
        local ch, hrp = alive()
        if not ch then Notify("Your character is not alive.", 2.5, C.redHi) return end
        local target
        if role == "Gun" then
            target = Viski.FindGunDrop and Viski.FindGunDrop() or nil
            if not target then
                local d = Workspace:FindFirstChild("GunDrop", true)
                if d and d:IsA("BasePart") then target = d end
            end
        else
            local tool = role == "Murderer" and "Knife" or "Gun"
            for _, pl in ipairs(Players:GetPlayers()) do
                if pl ~= LP and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") and hasTool(pl, tool) then
                    target = pl.Character.HumanoidRootPart
                    break
                end
            end
        end
        if not target then Notify(role .. " cannot be found", 1.5, C.redHi) return end
        if role == "Murderer" then
            hrp.CFrame = CFrame.new(target.Position - target.CFrame.LookVector * 15 + Vector3.new(0, 3, 0))
        else
            hrp.CFrame = target.CFrame + Vector3.new(0, 3, 0)
        end
    end
    local function safezone()
        if not (TS.safe and TS.safe.Parent) then
            local old = Workspace:FindFirstChild("Viski_MM2_Safezone")
            local base = old and (old:FindFirstChild("Base") or old:FindFirstChildWhichIsA("BasePart"))
            if base then TS.safe = base
            else
                local model = Instance.new("Model")
                model.Name = "Viski_MM2_Safezone"
                model.Parent = Workspace
                local part = Instance.new("Part")
                part.Name = "Base"
                part.Size = Vector3.new(40, 1, 40)
                part.Anchored, part.CanCollide = true, true
                part.Material = Enum.Material.Neon
                part.Color = Color3.fromRGB(0, 170, 255)
                part.Transparency = 0.2
                part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
                part.Parent = model
                local _, hrp = alive()
                part.CFrame = CFrame.new((hrp and hrp.Position or Vector3.new(0, 200, 0)) + Vector3.new(10000, 150, 0))
                TS.safe = part
            end
        end
        local cf = TS.safe.CFrame + Vector3.new(0, 3, 0)
        if tpTo(cf, "Safezone") then
            task.delay(0.15, function()
                local _, hrp = alive()
                if hrp and (hrp.Position - cf.Position).Magnitude > 4 then hrp.CFrame = cf end
            end)
        end
    end

    -- voting board / auto map vote (same workspace paths raw uses)
    local function votePads()
        for _, name in ipairs({ "Lobby", "NormalLobby", "SummerLobby", "HalloweenLobby", "ChristmasLobby", "EasterLobby" }) do
            local lob = Workspace:FindFirstChild(name)
            local vp = lob and lob:FindFirstChild("VotePads")
            if vp then return vp end
        end
        return Workspace:FindFirstChild("VotePads", true)
    end
    local function votePad()
        local vp = votePads()
        if not vp then return nil end
        return vp:FindFirstChild("VotePad" .. (tostring(TS.board):match("%d") or "1"))
    end
    -- Stands at the CENTRE of the Pad part's top surface (not a flat +3 studs, which used to float above short pads and
    -- sink into tall ones), and steps sideways off any player already standing there so you don't land on top of them.
    -- HRP height above the floor so the FEET touch the surface: HipHeight + half the HRP (R15). R6 has HipHeight 0 but 2-stud
    -- legs, so 2 is used there. 0.05 of clearance so the character starts in contact, not in the air and not sunk in.
    local function standOffset()
        local ch, hrp = alive()
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not (hum and hrp) then return 3 end
        local hip = hum.HipHeight
        if hum.RigType == Enum.HumanoidRigType.R6 or hip <= 0.05 then hip = 2 end
        return hip + hrp.Size.Y / 2 + 0.05
    end
    local function padCenter(part)
        return part.Position + Vector3.new(0, part.Size.Y / 2 + standOffset(), 0)
    end
    local function nearbyPlayer(pos, radius)
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP then
                local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp and (hrp.Position - pos).Magnitude < radius then
                    return hrp
                end
            end
        end
        return nil
    end
    local function boardCF(pad, inside)
        local part = pad and pad:FindFirstChild("Pad")
        if not part or not part:IsA("BasePart") then return nil end
        local gui = pad:FindFirstChild("MapInfoGui")
        local adornee = gui and gui.Adornee
        -- inside = true: the exact centre of the Pad part itself (the voters), otherwise its top surface (teleports/GO TO BOARD)
        local base = inside and part.Position or padCenter(part)
        local pos = base
        -- up to 3 tries to sidestep someone already occupying the centre, staying within the pad's own footprint
        for i = 1, 3 do
            local occ = nearbyPlayer(pos, 2.2)
            if not occ then break end
            local away = (pos - occ.Position)
            away = away.Magnitude > 0.05 and away.Unit or Vector3.new(1, 0, 0)
            local maxOff = math.min(part.Size.X, part.Size.Z) / 2 - 1.5
            pos = base + away * math.clamp(1.3 * i, 0, math.max(maxOff, 0))
        end
        if adornee and adornee:IsA("BasePart") then
            return CFrame.lookAt(pos, Vector3.new(adornee.Position.X, pos.Y, adornee.Position.Z))
        end
        return CFrame.new(pos) * part.CFrame.Rotation
    end
    local function padVotes(pad)
        local gui = pad and pad:FindFirstChild("VoteInfoGui")
        local box = gui and gui:FindFirstChild("Container")
        local lbl = box and box:FindFirstChild("Votes")
        if lbl and lbl:IsA("TextLabel") then return tonumber(lbl.Text:match("%d+")) or 0 end
        return 0
    end
    local function votingActive()
        local vp = votePads()
        if not vp then return false end
        for _, pad in ipairs(vp:GetChildren()) do
            local gui = pad:FindFirstChild("VoteInfoGui")
            if gui and gui:IsA("SurfaceGui") and gui.Enabled then return true end
        end
        return false
    end
    local function quietTp(cf)
        local ch, hrp = alive()
        if not ch then return false end
        if Viski.voteNoclip then -- set by the Map Voter while a run is active; restored by Viski.voteNoclipRestore
            Viski.voteNoclipOrig = Viski.voteNoclipOrig or setmetatable({}, { __mode = "k" })
            pcall(function()
                for _, p in ipairs(ch:GetDescendants()) do
                    if p:IsA("BasePart") and p.CanCollide then
                        Viski.voteNoclipOrig[p] = true
                        p.CanCollide = false
                    end
                end
            end)
        end
        pcall(function()
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            ch:PivotTo(cf)
            hrp.CFrame = cf
        end)
        return true
    end
    function Viski.voteNoclipRestore()
        Viski.voteNoclip = false
        for p in pairs(Viski.voteNoclipOrig or {}) do
            if p.Parent then pcall(function() p.CanCollide = true end) end
            Viski.voteNoclipOrig[p] = nil
        end
    end
    -- A plain re-assignment to the SAME CFrame can fail to re-fire Touched (no overlap state change), which is the
    -- likely reason some attempts silently never count: this lifts out and drops back in, guaranteeing a fresh touch.
    local function forceTouch(cf)
        quietTp(cf + Vector3.new(0, 6, 0))
        task.wait()
        quietTp(cf)
    end
    local function voteCycle(gen)
        local function on() return Viski.alive and TS.auto and TS.gen == gen end
        while on() do
            if not votingActive() then task.wait(0.5) continue end
            local pad = votePad()
            local cf = boardCF(pad)
            if not cf then task.wait(0.5) continue end
            local start = padVotes(pad)
            quietTp(cf)
            local rose, t0 = false, os.clock()
            while on() and votingActive() and os.clock() - t0 < 3 do
                if padVotes(pad) > start then rose = true break end
                if os.clock() - t0 > 1.2 then quietTp(cf) end
                task.wait(0.05)
            end
            if rose and on() and votingActive() then
                local ch = LP.Character
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    pcall(function() hum.Health = 0 end)
                    if hum.Health > 0 then pcall(function() ch:BreakJoints() end) end
                end
                local deadline = os.clock() + 6
                while on() and os.clock() < deadline do
                    local c2 = LP.Character
                    local h2 = c2 and c2:FindFirstChildOfClass("Humanoid")
                    if c2 and h2 and c2:FindFirstChild("HumanoidRootPart") and h2.Health > 0 then task.wait(0.12) break end
                    task.wait(0.05)
                end
            else
                task.wait(0.2)
            end
        end
    end

    TpTab:Section("Teleports")
    TpTab:Button("TP to Murderer", function() tpRole("Murderer") end)
    TpTab:Button("TP to Sheriff", function() tpRole("Sheriff") end)
    TpTab:Button("TP to Gun", function() tpRole("Gun") end)
    TpTab:Button("TP to Safezone", safezone)
    TpTab:Button("TP to Voting Board", function()
        local pad = votePad()
        local cf = boardCF(pad)
        if not cf then Notify("Voting board not found.", 2, C.redHi) return end
        local gui = pad:FindFirstChild("VoteInfoGui")
        local name = gui and gui:FindFirstChild("Container") and gui.Container:FindFirstChild("MapName")
        local label = TS.board
        if name and name:IsA("TextLabel") and name.Text ~= "" then label = label .. " (" .. name.Text .. ")" end
        tpTo(cf, label)
    end)
    TpTab:Section("Map Vote")
    TpTab:Toggle("Auto Map Vote", false, function(v)
        TS.auto = v and true or false
        TS.gen += 1
        if TS.auto then
            local gen = TS.gen
            task.spawn(function() voteCycle(gen) end)
        end
    end)
    TpTab:Selector("Voting Board", { "Board 1", "Board 2", "Board 3" }, "Board 1", function(v) TS.board = v or "Board 1" end)
    ------------------------------------------------------------------
    -- MAP VOTER: its own tab + a black pop-up that opens by itself while the map vote is open.
    -- Reuses votePads / padVotes / votingActive / boardCF / quietTp from Auto Map Vote above, so it relies on the same
    -- paths that your script already uses: Lobby.VotePads.VotePad1..3, VoteInfoGui.Container.MapName / .Votes,
    -- VoteInfoGui.Enabled (voting open) and MapInfoGui.
    -- UNCONFIRMED: where the map photo lives. The resolver takes the biggest ImageLabel/ImageButton under
    -- VotePadN.MapInfoGui. If there is none, the card shows "No image" and the console prints one warn with the reason.
    -- One "vote" = stand on the pad until its counter rises. For amounts above 1 the character is reset between votes
    -- (the same trick Auto Map Vote uses). Whether the server counts repeated votes this way is untested.
    ------------------------------------------------------------------
    local MV = { panel = false, pick = 1, amount = 1, maxAmount = 20, gen = 0, running = nil, auto = false, autoDone = false, chips = {}, mode = "Normal",
        mute = { enabled = false, active = false, hooked = setmetatable({}, { __mode = "k" }), orig = {}, conns = {}, seen = {}, hookedAll = false },
        shown = false, minimized = false, preview = false, warned = {} }
    local MapVoterTab = NewTab("Map Voter", "vote")
    for _, t in ipairs(Tabs) do
        if t ~= MapVoterTab and t.NavButton.LayoutOrder >= 2 then t.NavButton.LayoutOrder = t.NavButton.LayoutOrder + 1 end
    end
    MapVoterTab.NavButton.LayoutOrder = 2 -- right under Home

    local BK = { bgTop = Color3.fromRGB(24, 27, 40), bg = Color3.fromRGB(12, 13, 20), card = Color3.fromRGB(26, 29, 42),
        img = Color3.fromRGB(38, 42, 60), line = Color3.fromRGB(58, 64, 90), text = Color3.fromRGB(240, 243, 250),
        dim = Color3.fromRGB(140, 148, 172) }
    local function mkLabel(parent, props)
        local d = { Parent = parent, BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 13,
            TextColor3 = BK.text, BorderSizePixel = 0 }
        for k, v in pairs(props) do d[k] = v end
        return New("TextLabel", d)
    end

    local function padInfo(idx)
        local vp = votePads()
        local pad = vp and vp:FindFirstChild("VotePad" .. idx)
        if not pad then return nil end
        local info = { pad = pad, votes = padVotes(pad) }
        local vg = pad:FindFirstChild("VoteInfoGui")
        local box = vg and vg:FindFirstChild("Container")
        local nl = box and box:FindFirstChild("MapName")
        if nl and nl:IsA("TextLabel") and nl.Text ~= "" then info.name = nl.Text end
        local mg = pad:FindFirstChild("MapInfoGui")
        if mg then
            local best, bestArea
            for _, d in ipairs(mg:GetDescendants()) do
                if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.Image ~= "" then
                    local area = d.AbsoluteSize.X * d.AbsoluteSize.Y
                    if not best or area > bestArea then best, bestArea = d, area end
                end
            end
            if best then
                info.image, info.rectOffset, info.rectSize = best.Image, best.ImageRectOffset, best.ImageRectSize
                info.imageFrom = best:GetFullName()
            end
        end
        return info
    end

    local PanelGui, Panel, PanelScale, voteBtn, amountLbl
    local cards = {}

    local function paintPick()
        for i = 1, 3 do
            local c = cards[i]
            if c then
                local on = (MV.pick == i)
                TweenService:Create(c.stroke, TweenInfo.new(0.18), { Color = on and C.green or BK.line, Transparency = on and 0 or 0.3 }):Play()
                TweenService:Create(c.scale, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Scale = on and 1.03 or 1 }):Play()
                c.btn.BackgroundColor3 = on and C.green or BK.img
                c.btn.Text = on and "SELECTED" or "SELECT"
                c.btn.TextColor3 = on and Color3.new(1, 1, 1) or BK.text
            end
        end
        for v, b in pairs(MV.chips) do
            local on = (MV.amount == v)
            b.BackgroundColor3 = on and C.green or BK.card
            b.TextColor3 = on and Color3.new(1, 1, 1) or BK.dim
        end
        if amountLbl then amountLbl.Text = tostring(MV.amount) end
    end

    local function setVoteText(t) if MV.voteLbl then MV.voteLbl.Text = t end end

    local function runVotes(idx, amount, gen, onProgress)
        local function on() return Viski.alive and MV.gen == gen end
        local done, fails = 0, 0
        while on() and done < amount and fails < 6 do
            if not votingActive() then break end
            local vp = votePads()
            local pad = vp and vp:FindFirstChild("VotePad" .. idx)
            local cf = boardCF(pad)
            if not cf then fails = fails + 1; task.wait(0.4) continue end
            local start = padVotes(pad)
            forceTouch(cf)
            local rose, t0, nextPulse = false, os.clock(), 0.8
            while on() and votingActive() and os.clock() - t0 < 3 do
                if padVotes(pad) > start then rose = true break end
                if os.clock() - t0 > nextPulse then forceTouch(cf); nextPulse = nextPulse + 0.8 end
                task.wait(0.05)
            end
            if rose then
                done = done + 1
                fails = 0
                onProgress(done)
                if done < amount and on() and votingActive() then
                    local ch = LP.Character
                    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 then
                        pcall(function() hum.Health = 0 end)
                        if hum.Health > 0 then pcall(function() ch:BreakJoints() end) end
                    end
                    local deadline = os.clock() + 6
                    while on() and os.clock() < deadline do
                        local c2 = LP.Character
                        local h2 = c2 and c2:FindFirstChildOfClass("Humanoid")
                        if c2 and h2 and c2:FindFirstChild("HumanoidRootPart") and h2.Health > 0 then task.wait(0.12) break end
                        task.wait(0.05)
                    end
                end
            else
                fails = fails + 1
                task.wait(0.2)
            end
        end
        return done
    end

    -- ===== FAST mode =====================================================================================================
    -- Normal = stand on the pad until the counter rises, reset the character between votes (slow: one respawn per vote).
    -- Fast   = no respawn: keep the character in the pad centre and re-trigger the pad every 0.05 s (firetouchinterest begin/end
    --          when the executor has it, otherwise a 1-frame hop out and back in), counting every rise of the pad counter.
    -- UNTESTED: whether the server counts a vote per touch is not something I can see from here. If the counter does not move
    -- for 2.5 s, Fast gives up and hands the remaining votes to Normal, so a vote run never hangs.
    function MV.runFast(idx, amount, gen, onProgress)
        local function on() return Viski.alive and MV.gen == gen end
        local vp = votePads()
        local pad = vp and vp:FindFirstChild("VotePad" .. idx)
        local part = pad and pad:FindFirstChild("Pad")
        local cf = boardCF(pad) -- top surface of the Pad, feet touching it
        if not (cf and part and part:IsA("BasePart")) then return 0 end
        local canTouch = type(firetouchinterest) == "function"
        local done, last, stalled = 0, padVotes(pad), false
        local lastRise = os.clock()
        quietTp(cf)
        while on() and votingActive() and done < amount do
            local ch, hrp = alive()
            if ch and hrp then
                if (hrp.Position - cf.Position).Magnitude > 2 then quietTp(cf) end
                if canTouch then
                    pcall(function() firetouchinterest(hrp, part, 0); firetouchinterest(hrp, part, 1) end)
                else
                    pcall(function() hrp.CFrame = cf + Vector3.new(0, 7, 0) end)
                    RunService.Heartbeat:Wait()
                    pcall(function() hrp.CFrame = cf end)
                end
            end
            local now = padVotes(pad)
            if now > last then
                done = math.min(amount, done + (now - last))
                lastRise = os.clock()
                onProgress(done)
            end
            last = now
            if os.clock() - lastRise > 2.5 then stalled = true break end
            task.wait(0.05)
        end
        if stalled and on() and votingActive() and done < amount then
            Notify("Fast mode was not counted by the server, finishing in Normal.", 3, C.gold)
            local base = done
            return base + runVotes(idx, amount - base, gen, function(n) onProgress(base + n) end)
        end
        return done
    end

    -- ===== SILENT VOTER ==================================================================================================
    -- The exact Sound the game plays on a vote is not in anything I was given, so this is path-free: while a vote run is active
    -- (plus 1.5 s after), every SHORT (< 6 s), non-looping Sound that starts playing is zeroed and stopped, then restored.
    -- Every silenced sound's full name is printed once to the console, so the real one can be pinned down later.
    function MV.muteSound(s)
        local m = MV.mute
        if not (m.active and s and s.Parent) or s.Looping or s.TimeLength > 6 then return end
        if m.orig[s] == nil then m.orig[s] = s.Volume end
        pcall(function() s.Volume = 0; if s.Playing then s:Stop() end end)
        local key = s:GetFullName()
        if not m.seen[key] then
            m.seen[key] = true
            print("[Viski MapVoter] silenced sound: " .. key)
        end
    end
    function MV.hookSound(s)
        local m = MV.mute
        if m.hooked[s] or not s:IsA("Sound") then return end
        m.hooked[s] = true
        m.conns[#m.conns + 1] = s.Played:Connect(function() MV.muteSound(s) end)
        m.conns[#m.conns + 1] = s:GetPropertyChangedSignal("Playing"):Connect(function()
            if s.Playing then MV.muteSound(s) end
        end)
    end
    function MV.hookAllSounds()
        local m = MV.mute
        if m.hookedAll then return end
        m.hookedAll = true
        local roots = { Workspace, game:GetService("SoundService"), LP:FindFirstChild("PlayerGui") }
        for _, root in ipairs(roots) do
            m.conns[#m.conns + 1] = root.DescendantAdded:Connect(function(d)
                if d:IsA("Sound") then MV.hookSound(d) end
            end)
        end
        task.spawn(function()
            local n = 0
            for _, root in ipairs(roots) do
                for _, d in ipairs(root:GetDescendants()) do
                    if d:IsA("Sound") then MV.hookSound(d) end
                    n += 1
                    if n % 300 == 0 then task.wait() end
                end
            end
        end)
    end
    function MV.silenceStart()
        local m = MV.mute
        m.active = true
        MV.hookAllSounds()
        local vp = votePads()
        if vp then -- sounds that already live on the vote pads are muted before anything can play
            for _, d in ipairs(vp:GetDescendants()) do
                if d:IsA("Sound") then
                    if m.orig[d] == nil then m.orig[d] = d.Volume end
                    pcall(function() d.Volume = 0 end)
                end
            end
        end
    end
    function MV.silenceStop()
        local m = MV.mute
        if MV.running then return end -- a newer run is active; it restores at its own end
        m.active = false
        for s, v in pairs(m.orig) do
            if s.Parent then pcall(function() s.Volume = v end) end
            m.orig[s] = nil
        end
    end

    local function startVote()
        if not votingActive() then Notify("Voting is not open right now.", 2.5, C.redHi) return end
        MV.gen = MV.gen + 1
        local gen = MV.gen
        MV.running = gen
        Viski.voteNoclip = true
        if MV.mute.enabled then MV.silenceStart() end
        local idx, amount = MV.pick, MV.amount
        setVoteText("Voting 0/" .. amount .. "  (tap to stop)")
        task.spawn(function()
            local ok, res = pcall(MV.mode == "Fast" and MV.runFast or runVotes, idx, amount, gen, function(n)
                setVoteText("Voting " .. n .. "/" .. amount .. "  (tap to stop)")
                if MV.setProgress then MV.setProgress(n, amount) end
            end)
            if MV.running == gen then MV.running = nil end
            setVoteText("VOTE")
            if MV.setProgress then MV.setProgress(0, 1) end
            if not MV.running then Viski.voteNoclipRestore() end
            task.delay(1.5, MV.silenceStop)
            if not ok then
                Notify("Map Voter error: " .. tostring(res), 3.5, C.redHi)
            elseif MV.gen == gen then
                Notify("Voted " .. tostring(res) .. "/" .. amount .. " times.", 2.5, C.green)
            end
        end)
    end

    local function hidePanel()
        if Panel then Panel.Visible = false end
        MV.shown = false
    end

    local function buildPanel()
        if PanelGui and PanelGui.Parent then return end
        local W, H = 520, 396
        PanelGui = New("ScreenGui", { Name = "ViskiMapVoter", ResetOnSpawn = false, IgnoreGuiInset = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 60 })
        protect(PanelGui)
        -- Holder = the thing that gets dragged (no UIScale on it, so drag offsets stay in plain pixels).
        -- Panel sits inside it, anchored top-center, and carries the UIScale + minimize resize.
        local Holder = New("Frame", { Parent = PanelGui, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 24),
            Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, BorderSizePixel = 0 })
        Panel = New("Frame", { Parent = Holder, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
            Size = UDim2.fromOffset(W, H), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Visible = false,
            ClipsDescendants = true })
        Corner(Panel, 18); Stroke(Panel, BK.line, 1.5, 0.15)
        New("UIGradient", { Parent = Panel, Rotation = 90, Color = ColorSequence.new(BK.bgTop, BK.bg) })
        PanelScale = New("UIScale", { Parent = Panel, Scale = 1 })

        -- header: title, live total, status pill, minimize
        mkLabel(Panel, { Text = "SELECT MAP", Font = Enum.Font.GothamBlack, TextSize = 19, Position = UDim2.fromOffset(18, 8),
            Size = UDim2.new(1, -200, 0, 24), TextXAlignment = Enum.TextXAlignment.Left })
        MV.totalLbl = mkLabel(Panel, { Text = "0 votes in total", TextColor3 = BK.dim, TextSize = 12, Position = UDim2.fromOffset(18, 31),
            Size = UDim2.new(1, -200, 0, 16), TextXAlignment = Enum.TextXAlignment.Left })
        local pill = New("Frame", { Parent = Panel, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -50, 0, 14),
            Size = UDim2.fromOffset(112, 24), BackgroundColor3 = BK.card, BorderSizePixel = 0 })
        Corner(pill, 12)
        local pillDot = New("Frame", { Parent = pill, Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(8, 8),
            BackgroundColor3 = BK.dim, BorderSizePixel = 0 })
        Corner(pillDot, 4)
        local pillTxt = mkLabel(pill, { Text = "CLOSED", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = BK.dim,
            Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -28, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
        MV.pill = { dot = pillDot, txt = pillTxt }
        -- drag handle = header strip (leaves room on the right for the minimize button)
        local Head = New("Frame", { Parent = Panel, BackgroundTransparency = 1, BorderSizePixel = 0,
            Size = UDim2.new(1, -44, 0, 52), ZIndex = 2 })
        local minBtn = New("TextButton", { Parent = Panel, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 13),
            Size = UDim2.fromOffset(26, 26), BackgroundColor3 = BK.card, Text = "-", Font = Enum.Font.GothamBold, TextSize = 18,
            TextColor3 = BK.dim, AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 3 })
        Corner(minBtn, 8)

        -- keep the header reachable: after a drag, pull the holder back if it ended up (almost) off-screen
        local function clampHolder()
            local cam = Cam()
            if not cam then return end
            local vs, ap, sz = cam.ViewportSize, Holder.AbsolutePosition, Holder.AbsoluteSize
            local nx = math.clamp(ap.X, 60 - sz.X, vs.X - 60)
            local ny = math.clamp(ap.Y, 0, vs.Y - 40)
            local dx, dy = nx - ap.X, ny - ap.Y
            if dx ~= 0 or dy ~= 0 then
                local hp = Holder.Position
                Holder.Position = UDim2.new(hp.X.Scale, hp.X.Offset + dx, hp.Y.Scale, hp.Y.Offset + dy)
            end
        end
        Drag(Head, Holder, nil, clampHolder)

        -- three map cards: photo, name, votes + share bar, select button
        local row = New("Frame", { Parent = Panel, Position = UDim2.fromOffset(16, 58), Size = UDim2.new(1, -32, 0, 226),
            BackgroundTransparency = 1 })
        New("UIListLayout", { Parent = row, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10),
            HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })

        for i = 1, 3 do
            local card = New("Frame", { Parent = row, LayoutOrder = i, Size = UDim2.fromOffset(156, 226),
                BackgroundColor3 = BK.card, BorderSizePixel = 0 })
            Corner(card, 14)
            local cstroke = Stroke(card, BK.line, 1.5, 0.3)
            local cscale = New("UIScale", { Parent = card, Scale = 1 })
            local img = New("ImageLabel", { Parent = card, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 104),
                BackgroundColor3 = BK.img, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop, Image = "" })
            Corner(img, 10)
            local noImg = mkLabel(img, { Text = "No image", TextColor3 = BK.dim, Size = UDim2.fromScale(1, 1),
                TextXAlignment = Enum.TextXAlignment.Center })
            local numChip = New("Frame", { Parent = img, Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(26, 20),
                BackgroundColor3 = BK.bg, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 3 })
            Corner(numChip, 8)
            mkLabel(numChip, { Text = tostring(i), Font = Enum.Font.GothamBold, TextSize = 12, Size = UDim2.fromScale(1, 1),
                TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 })
            local lead = New("Frame", { Parent = img, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6),
                Size = UDim2.fromOffset(48, 20), BackgroundColor3 = C.gold, BorderSizePixel = 0, ZIndex = 3, Visible = false })
            Corner(lead, 8)
            mkLabel(lead, { Text = "LEAD", Font = Enum.Font.GothamBlack, TextSize = 11, TextColor3 = Color3.fromRGB(40, 28, 0),
                Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 })
            local nameL = mkLabel(card, { Text = "...", Font = Enum.Font.GothamBold, TextSize = 14, Position = UDim2.fromOffset(8, 116),
                Size = UDim2.new(1, -16, 0, 20), TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd })
            local votesL = mkLabel(card, { Text = "0 votes", TextColor3 = BK.dim, TextSize = 12, Position = UDim2.fromOffset(8, 137),
                Size = UDim2.new(1, -16, 0, 16), TextXAlignment = Enum.TextXAlignment.Center })
            local track = New("Frame", { Parent = card, Position = UDim2.fromOffset(10, 160), Size = UDim2.new(1, -20, 0, 6),
                BackgroundColor3 = BK.img, BorderSizePixel = 0 })
            Corner(track, 3)
            local fillBar = New("Frame", { Parent = track, Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.green, BorderSizePixel = 0 })
            Corner(fillBar, 3)
            local pickBtn = New("TextButton", { Parent = card, Position = UDim2.fromOffset(8, 176), Size = UDim2.new(1, -16, 0, 38),
                BackgroundColor3 = BK.img, Text = "SELECT", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = BK.text,
                AutoButtonColor = false, BorderSizePixel = 0 })
            Corner(pickBtn, 10)
            local imgBtn = New("TextButton", { Parent = img, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5 })
            local function pick() MV.pick = i; paintPick() end
            pickBtn.MouseButton1Click:Connect(pick)
            imgBtn.MouseButton1Click:Connect(pick)
            cards[i] = { img = img, noImg = noImg, name = nameL, votes = votesL, fill = fillBar, stroke = cstroke,
                scale = cscale, btn = pickBtn, lead = lead }
        end

        -- amount row: quick chips + stepper
        local amtRow = New("Frame", { Parent = Panel, Position = UDim2.fromOffset(16, 296), Size = UDim2.new(1, -32, 0, 34),
            BackgroundTransparency = 1 })
        mkLabel(amtRow, { Text = "Votes to cast", Font = Enum.Font.GothamBold, TextSize = 13, Size = UDim2.fromOffset(92, 34),
            TextXAlignment = Enum.TextXAlignment.Left })
        for n, v in ipairs({ 1, 5, 10, 20 }) do
            local b = New("TextButton", { Parent = amtRow, Position = UDim2.fromOffset(98 + (n - 1) * 46, 3), Size = UDim2.fromOffset(40, 28),
                BackgroundColor3 = BK.card, Text = v .. "x", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = BK.dim,
                AutoButtonColor = false, BorderSizePixel = 0 })
            Corner(b, 8)
            b.MouseButton1Click:Connect(function() MV.amount = math.clamp(v, 1, MV.maxAmount); paintPick() end)
            MV.chips[v] = b
        end
        local grp = New("Frame", { Parent = amtRow, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0),
            Size = UDim2.fromOffset(124, 34), BackgroundTransparency = 1 })
        local function stepBtn(text, x, delta)
            local b = New("TextButton", { Parent = grp, Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(34, 34),
                BackgroundColor3 = BK.card, Text = text, Font = Enum.Font.GothamBold, TextSize = 20, TextColor3 = BK.text,
                AutoButtonColor = false, BorderSizePixel = 0 })
            Corner(b, 10); Stroke(b, BK.line, 1, 0.3)
            b.MouseButton1Click:Connect(function()
                MV.amount = math.clamp(MV.amount + delta, 1, MV.maxAmount)
                paintPick()
            end)
        end
        stepBtn("-", 0, -1)
        amountLbl = mkLabel(grp, { Text = "1", Font = Enum.Font.GothamBold, TextSize = 18, Position = UDim2.fromOffset(34, 0),
            Size = UDim2.fromOffset(56, 34), TextXAlignment = Enum.TextXAlignment.Center })
        stepBtn("+", 90, 1)

        -- action row: VOTE (doubles as a progress bar while voting) + jump to the picked board
        local actRow = New("Frame", { Parent = Panel, Position = UDim2.fromOffset(16, 340), Size = UDim2.new(1, -32, 0, 42),
            BackgroundTransparency = 1 })
        voteBtn = New("TextButton", { Parent = actRow, Size = UDim2.new(1, -126, 1, 0), BackgroundColor3 = C.greenDk, Text = "",
            AutoButtonColor = false, BorderSizePixel = 0, ClipsDescendants = true })
        Corner(voteBtn, 12)
        MV.voteFill = New("Frame", { Parent = voteBtn, Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.green, BorderSizePixel = 0, ZIndex = 1 })
        MV.voteLbl = mkLabel(voteBtn, { Text = "VOTE", Font = Enum.Font.GothamBlack, TextSize = 15, TextColor3 = Color3.new(1, 1, 1),
            Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
        MV.setProgress = function(n, total)
            if not (MV.voteFill and MV.voteFill.Parent) then return end
            local f = total > 0 and math.clamp(n / total, 0, 1) or 0
            TweenService:Create(MV.voteFill, TweenInfo.new(0.25), { Size = UDim2.fromScale(f, 1) }):Play()
        end
        voteBtn.MouseButton1Click:Connect(function()
            if MV.running then MV.gen = MV.gen + 1 return end -- tap while voting = stop
            startVote()
        end)
        local tpBtn = New("TextButton", { Parent = actRow, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0),
            Size = UDim2.fromOffset(114, 42), BackgroundColor3 = BK.card, Text = "GO TO BOARD", Font = Enum.Font.GothamBold,
            TextSize = 11, TextColor3 = BK.text, AutoButtonColor = false, BorderSizePixel = 0 })
        Corner(tpBtn, 12); Stroke(tpBtn, BK.line, 1, 0.3)
        tpBtn.MouseButton1Click:Connect(function()
            local vp = votePads()
            local pad = vp and vp:FindFirstChild("VotePad" .. MV.pick)
            local cf = boardCF(pad)
            if not cf then Notify("Voting board not found.", 2, C.redHi) return end
            quietTp(cf)
        end)

        local function applyMin()
            local m = MV.minimized
            row.Visible, amtRow.Visible, actRow.Visible = not m, not m, not m
            Panel.Size = m and UDim2.fromOffset(340, 52) or UDim2.fromOffset(W, H)
            minBtn.Text = m and "+" or "-"
        end
        minBtn.MouseButton1Click:Connect(function() MV.minimized = not MV.minimized; applyMin() end)
        applyMin()
        paintPick()
    end

    local function refreshPanel()
        if not (Panel and Panel.Visible) then return end
        local infos, best, bestVotes, tie, total = {}, nil, 0, false, 0
        for i = 1, 3 do
            local info = padInfo(i)
            infos[i] = info
            if info then
                total += info.votes
                if info.votes > bestVotes then
                    best, bestVotes, tie = i, info.votes, false
                elseif info.votes == bestVotes and info.votes > 0 then
                    tie = true
                end
            end
        end
        if tie then best = nil end -- a tie has no leader
        if MV.totalLbl then MV.totalLbl.Text = total .. (total == 1 and " vote in total" or " votes in total") end
        if MV.pill then
            local txt, col = "CLOSED", BK.dim
            if votingActive() then txt, col = "VOTING OPEN", C.green
            elseif MV.preview then txt, col = "PREVIEW", C.gold end
            MV.pill.txt.Text, MV.pill.txt.TextColor3, MV.pill.dot.BackgroundColor3 = txt, col, col
        end
        for i = 1, 3 do
            local c, info = cards[i], infos[i]
            if info then
                c.name.Text = info.name or ("Map " .. i)
                local share = total > 0 and info.votes / total or 0
                c.votes.Text = info.votes .. (info.votes == 1 and " vote" or " votes") .. "  -  " .. math.floor(share * 100 + 0.5) .. "%"
                c.lead.Visible = (best == i)
                c.fill.BackgroundColor3 = (best == i) and C.gold or C.green
                TweenService:Create(c.fill, TweenInfo.new(0.25), { Size = UDim2.fromScale(share, 1) }):Play()
                if info.image then
                    if c.img.Image ~= info.image then c.img.Image = info.image end
                    c.img.ImageRectOffset, c.img.ImageRectSize = info.rectOffset, info.rectSize
                    c.noImg.Visible = false
                    if not MV.warned["f" .. i] then
                        MV.warned["f" .. i] = true
                        warn("[Viski MapVoter] pad " .. i .. " image taken from " .. tostring(info.imageFrom))
                    end
                else
                    c.img.Image = ""
                    c.noImg.Visible = true
                    if not MV.warned["n" .. i] then
                        MV.warned["n" .. i] = true
                        warn("[Viski MapVoter] pad " .. i .. ": no ImageLabel/ImageButton with an Image found under MapInfoGui")
                    end
                end
            else
                c.name.Text = "Board " .. i .. " not found"
                c.votes.Text = ""
                c.lead.Visible = false
                c.fill.Size = UDim2.fromScale(0, 1)
                c.img.Image = ""
                c.noImg.Visible = true
            end
        end
    end

    local function showPanel()
        buildPanel()
        local camera = Cam()
        if camera and PanelScale then PanelScale.Scale = math.clamp(math.min(camera.ViewportSize.X / 580, camera.ViewportSize.Y / 440), 0.5, 1) end
        Panel.Visible = true
        MV.shown = true
        paintPick()
        refreshPanel()
    end

    task.spawn(function()
        while Viski.alive do
            task.wait(0.5)
            local okLoop, errLoop = pcall(function()
                local active = votingActive()
                if MV.panel and active and not MV.shown then showPanel() end
                -- optional: cast the chosen votes once per round, as soon as voting opens
                if MV.auto and active and not MV.autoDone and not MV.running then
                    MV.autoDone = true
                    startVote()
                end
                if not active then
                    MV.autoDone = false
                    if MV.shown and not MV.preview then MV.gen = MV.gen + 1; hidePanel() end
                end
                if MV.shown then refreshPanel() end
            end)
            if not okLoop then warn("[Viski MapVoter] loop error: " .. tostring(errLoop)) end
        end
    end)

    MapVoterTab:Section("Map Voter")
    Viski.PToggle(MapVoterTab, "Map Voter Panel", false, function(v)
        MV.panel = v and true or false
        if not MV.panel then
            MV.gen = MV.gen + 1
            MV.preview = false
            hidePanel()
        end
    end)
    MapVoterTab:Toggle("Auto-vote my pick when voting opens", false, function(v) MV.auto = v and true or false end)
    MapVoterTab:Section("Vote Settings")
    MapVoterTab:Selector("Vote Mode", { "Normal", "Fast" }, "Normal", function(v) MV.mode = (v == "Fast") and "Fast" or "Normal" end)
    MapVoterTab:Label("Normal: stand in the pad centre, one vote per respawn. Fast: no respawn, the pad is re-triggered about 20 times a second so several votes per second are possible, if the server counts them (untested; it falls back to Normal by itself if the counter stops moving).")
    MapVoterTab:Toggle("Silent Voter", false, function(v)
        MV.mute.enabled = v and true or false
        if not MV.mute.enabled then MV.silenceStop() end
    end)
    MapVoterTab:Label("Silent Voter mutes short sounds that start while a vote run is active, and restores them afterwards. Muted sound names are printed to the console.")
    MapVoterTab:Stepper("Default vote amount", 1, MV.maxAmount, 1, MV.amount, function(v) return v .. "x" end, function(v)
        MV.amount = v
        paintPick()
    end)
    MapVoterTab:Label("With the panel on, a Select Map card opens by itself when the map vote opens and closes when it ends. It shows each map's photo, live votes, share bar and a LEAD badge. Tap a card to select, choose 1x/5x/10x/20x or use - / +, then VOTE (the button fills as votes land, tap again to stop). Drag the header to move it, - minimizes it.")
    MapVoterTab:Button("Preview Panel (press again to hide)", function()
        if MV.shown and MV.preview then
            MV.preview = false
            hidePanel()
        else
            MV.preview = true
            showPanel()
        end
    end)
    onUnload(function()
        MV.panel = false
        MV.gen = MV.gen + 1
        MV.running = nil
        pcall(Viski.voteNoclipRestore)
        pcall(MV.silenceStop)
        for _, c in ipairs(MV.mute.conns) do pcall(function() c:Disconnect() end) end
    end)

    onUnload(function()
        TS.auto = false
        TS.gen += 1
        if TS.safe and TS.safe.Parent then pcall(function() TS.safe.Parent:Destroy() end) end
    end)
end

----------------------------------------------------------------------
-- RAW PORT: Spinbot (Player tab) and Hitbox Expander (Murderer tab)
----------------------------------------------------------------------
do
    local SB = { enabled = false, speed = 1, conn = nil, hum = nil, orig = nil }
    function SB.restore()
        if SB.hum and SB.hum.Parent and SB.orig ~= nil then SB.hum.AutoRotate = SB.orig end
        SB.hum, SB.orig = nil, nil
    end
    function SB.set(on)
        SB.enabled = on and true or false
        if SB.conn then SB.conn:Disconnect(); SB.conn = nil end
        SB.restore()
        if not SB.enabled then return end
        SB.conn = RunService.Heartbeat:Connect(function(dt)
            if not SB.enabled then return end
            local ch = LP.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            if not hum or not hrp or hum.Health <= 0 then return end
            if SB.hum ~= hum then
                SB.restore()
                SB.hum, SB.orig = hum, hum.AutoRotate
                hum.AutoRotate = false
            elseif hum.AutoRotate then
                hum.AutoRotate = false
            end
            hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(SB.speed * 1440 * dt), 0)
        end)
    end
    PlayerTab:Section("Spinbot")
    PlayerTab:Toggle("Spinbot", false, function(v) SB.set(v) end)
    PlayerTab:Slider("Spin Speed", 1, 3, 1, 1, function(v) SB.speed = math.clamp(tonumber(v) or 1, 1, 3) end)
    onUnload(function() SB.set(false) end)
end

do
    ------------------------------------------------------------------
    -- ANTI AIM (Player tab)
    -- Same trick as Desync: the server-facing CFrame is offset right after physics (Heartbeat) and the real
    -- CFrame is put back before the camera/render step, so you still move normally on your screen.
    -- UNTESTED: whether MM2's server validates knife/gun hits against your server-side position is not confirmed.
    ------------------------------------------------------------------
    local AA = { on = false, level = 5, mode = "Smart", evade = true, pr = nil, pc = nil, lastEvade = 0 }
    local aaName = "ViskiAntiAimRestore_" .. tostring(LP.UserId)
    RunService:BindToRenderStep(aaName, Enum.RenderPriority.Camera.Value - 1, function()
        local r, cf = AA.pr, AA.pc
        AA.pr, AA.pc = nil, nil
        if r and r.Parent and cf then pcall(function() r.CFrame = cf end) end
    end)

    local aaRay = RaycastParams.new()
    aaRay.FilterType = Enum.RaycastFilterType.Exclude

    -- who can hurt me, depending on my own role
    local function isThreatRole(role)
        local mine = myRole()
        if mine == "murderer" then return role == "sheriff" or role == "hero" end
        if mine == "sheriff" or mine == "hero" then return role == "murderer" end
        return role == "murderer" or role == "sheriff" or role == "hero"
    end
    local function nearestThreat(myPos, range)
        local bestRoot, bestDist, bestRole
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and Viski.IsAlive(p) and not (Viski.IsSafe and Viski.IsSafe(p)) then
                local role = Roles.Get(p)
                if isThreatRole(role) then
                    local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                    if hrp then
                        local d = (hrp.Position - myPos).Magnitude
                        if d <= range and (bestDist == nil or d < bestDist) then
                            bestRoot, bestDist, bestRole = hrp, d, role
                        end
                    end
                end
            end
        end
        return bestRoot, bestDist, bestRole
    end

    bind(RunService.Heartbeat, function()
        if not AA.on then return end
        if Viski.DesyncRef and Viski.DesyncRef.on then return end -- never fight the Desync toggle
        local r, hum = myHRP(), myHum()
        if not r or not hum or hum.Health <= 0 then return end
        local lvl = AA.level
        local threat, dist, role = nearestThreat(r.Position, 14 + lvl * 4)

        local away = Vector3.new(0, 0, 0)
        if threat then
            local flat = Vector3.new(r.Position.X - threat.Position.X, 0, r.Position.Z - threat.Position.Z)
            if flat.Magnitude > 0.05 then away = flat.Unit end
        end

        -- fallback for what a position spoof cannot cover: a real side-step away from a close knife holder
        if AA.evade and threat and role == "murderer" and dist < (7 + lvl * 0.5)
            and (os.clock() - AA.lastEvade) > math.max(0.8, 2.6 - lvl * 0.18) and away.Magnitude > 0 then
            local side = Vector3.new(-away.Z, 0, away.X)
            if math.random() < 0.5 then side = -side end
            local dest = r.Position + side * (6 + lvl * 0.6) + away * 3
            aaRay.FilterDescendantsInstances = { LP.Character }
            local hit = Workspace:Raycast(dest + Vector3.new(0, 6, 0), Vector3.new(0, -16, 0), aaRay)
            if hit then
                AA.lastEvade = os.clock()
                local look = r.CFrame.LookVector
                local target = hit.Position + Vector3.new(0, 3, 0)
                pcall(function() r.CFrame = CFrame.new(target, target + look) end)
            end
        end

        if AA.mode == "Smart" and not threat then return end -- nobody armed nearby: stay put
        local radius = 1.5 + lvl * 1.35 -- level 1 = ~2.9 studs, level 10 = 15 studs
        local ang = math.random() * math.pi * 2
        local jitter = Vector3.new(math.cos(ang), 0, math.sin(ang))
        local offset = away * radius * 0.6 + jitter * radius * (threat and 0.7 or 1)
        if lvl >= 6 then
            offset = offset + Vector3.new(0, (math.random() * 2 - 1) * math.min(6, (lvl - 5) * 1.2), 0)
        end
        AA.pr, AA.pc = r, r.CFrame
        pcall(function() r.CFrame = r.CFrame + offset end)
    end)

    PlayerTab:Section("Anti Aim")
    Viski.PToggle(PlayerTab, "Anti Aim", false, function(v)
        AA.on = v
        if not v then AA.pr, AA.pc = nil, nil end
    end)
    PlayerTab:Slider("Anti Aim Level", 1, 10, 5, 1, function(v)
        AA.level = math.clamp(math.floor(tonumber(v) or 5), 1, 10)
    end, function(v) return "Lv " .. tostring(v) end)
    PlayerTab:Selector("Anti Aim Mode", { "Smart", "Always" }, "Smart", function(v) AA.mode = v end)
    PlayerTab:Toggle("Evade Step (close knife)", true, function(v) AA.evade = v end)
    PlayerTab:Label("Offsets the position the server sees (1.5 + 1.35 x level studs) so knife stabs and gun shots aimed at you land beside you, not on you. Smart only jitters while an armed enemy is near; Always jitters constantly. Evade Step is the fallback: a real side-step away from a murderer standing very close. Untested against MM2's hit checks, so higher levels are not a guarantee. Do not combine with Desync.")
    onUnload(function()
        AA.on = false
        pcall(function() RunService:UnbindFromRenderStep(aaName) end)
    end)
end


do
    local H = {
        enabled = false, size = 6, visible = false, originals = {}, partConns = {}, playerConns = {},
        addConn = nil, localCharConn = nil, localPlayerConn = nil, toolConns = {}, gen = 0, active = false,
    }
    function H.restorePart(part)
        local o = H.originals[part]
        if not o then return end
        local conns = H.partConns[part]
        if conns then
            for _, c in pairs(conns) do if c and c.Connected then c:Disconnect() end end
            H.partConns[part] = nil
        end
        H.originals[part] = nil
        if not part.Parent then return end
        pcall(function()
            part.Size = o.Size
            part.CanCollide = o.CanCollide
            part.CanQuery = o.CanQuery
            part.CanTouch = o.CanTouch
            part.Massless = o.Massless
            part.Transparency = o.Transparency
            part.LocalTransparencyModifier = o.LocalTransparencyModifier
            part.Color = o.Color
            part.Material = o.Material
        end)
    end
    function H.applyChar(pl, ch)
        if not H.enabled or not H.active or pl == LP or not ch then return end
        if Viski.IsSafe and Viski.IsSafe(pl) then return end
        local hrp = ch:FindFirstChild("HumanoidRootPart") or ch:WaitForChild("HumanoidRootPart", 5)
        if not H.enabled or not H.active or not hrp or not hrp:IsA("BasePart") then return end
        if not H.originals[hrp] then
            H.originals[hrp] = {
                Size = hrp.Size, CanCollide = hrp.CanCollide, CanQuery = hrp.CanQuery, CanTouch = hrp.CanTouch,
                Massless = hrp.Massless, Transparency = hrp.Transparency,
                LocalTransparencyModifier = hrp.LocalTransparencyModifier, Color = hrp.Color, Material = hrp.Material,
            }
        end
        local n = math.clamp(tonumber(H.size) or 6, 2, 50)
        if not H.partConns[hrp] then
            H.partConns[hrp] = {
                hrp:GetPropertyChangedSignal("Size"):Connect(function()
                    if not H.enabled or not H.active or not hrp.Parent then return end
                    local k = math.clamp(tonumber(H.size) or 6, 2, 50)
                    if (hrp.Size - Vector3.new(k, k, k)).Magnitude <= 0.01 then return end
                    local o = H.originals[hrp]
                    if o then o.Size = hrp.Size end
                    task.defer(H.applyChar, pl, ch)
                end),
                hrp:GetPropertyChangedSignal("CanCollide"):Connect(function()
                    if H.enabled and H.active and hrp.Parent and hrp.CanCollide then hrp.CanCollide = false end
                end),
                hrp:GetPropertyChangedSignal("Massless"):Connect(function()
                    if H.enabled and H.active and hrp.Parent and not hrp.Massless then hrp.Massless = true end
                end),
            }
        end
        pcall(function()
            hrp.Size = Vector3.new(n, n, n)
            hrp.CanCollide = false
            hrp.Massless = true
            hrp.CanQuery = true
            hrp.CanTouch = true
            hrp.Transparency = H.visible and 0.55 or 0.99
            hrp.LocalTransparencyModifier = H.visible and 0 or 1
            if H.visible then
                hrp.Color = Color3.fromRGB(255, 70, 70)
                hrp.Material = Enum.Material.Neon
            end
        end)
    end
    function H.applyAll()
        if not H.enabled then return end
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LP and pl.Character then task.spawn(H.applyChar, pl, pl.Character) end
        end
    end
    function H.restoreAll()
        local list = {}
        for part in pairs(H.originals) do list[#list + 1] = part end
        for _, part in ipairs(list) do H.restorePart(part) end
    end
    function H.track(pl)
        if pl == LP or H.playerConns[pl] then return end
        H.playerConns[pl] = pl.CharacterAdded:Connect(function(ch)
            if H.enabled then task.spawn(H.applyChar, pl, ch) end
        end)
        if H.enabled and pl.Character then task.spawn(H.applyChar, pl, pl.Character) end
    end
    function H.endWindow(gen)
        if gen and H.gen ~= gen then return false end
        H.gen += 1
        H.active = false
        H.restoreAll()
        return true
    end
    function H.beginStab()
        if not H.enabled then return nil end
        local knife = LP.Character and LP.Character:FindFirstChild("Knife")
        if not knife or not knife:IsA("Tool") then return nil end
        H.gen += 1
        local gen = H.gen
        H.active = true
        H.applyAll()
        task.delay(0.55, function() H.endWindow(gen) end)
        return gen
    end
    function H.trackKnife(child)
        if not H.enabled or not child or not child:IsA("Tool") or child.Name ~= "Knife" or H.toolConns[child] then return end
        H.toolConns[child] = child.Activated:Connect(function() H.beginStab() end)
    end
    function H.dropKnifeTracking()
        if H.localCharConn then H.localCharConn:Disconnect(); H.localCharConn = nil end
        for k, c in pairs(H.toolConns) do
            if c and c.Connected then c:Disconnect() end
            H.toolConns[k] = nil
        end
    end
    function H.startKnifeTracking()
        H.dropKnifeTracking()
        local ch = LP.Character
        if not ch then return end
        for _, child in ipairs(ch:GetChildren()) do H.trackKnife(child) end
        H.localCharConn = ch.ChildAdded:Connect(function(child) H.trackKnife(child) end)
    end
    function H.set(on)
        H.enabled = on and true or false
        if H.enabled then
            H.startKnifeTracking()
            if H.localPlayerConn then H.localPlayerConn:Disconnect() end
            H.localPlayerConn = LP.CharacterAdded:Connect(function() task.defer(H.startKnifeTracking) end)
            for _, pl in ipairs(Players:GetPlayers()) do H.track(pl) end
            if not H.addConn then H.addConn = Players.PlayerAdded:Connect(H.track) end
        else
            H.gen += 1
            H.active = false
            H.dropKnifeTracking()
            if H.localPlayerConn then H.localPlayerConn:Disconnect(); H.localPlayerConn = nil end
            if H.addConn then H.addConn:Disconnect(); H.addConn = nil end
            for pl, c in pairs(H.playerConns) do c:Disconnect(); H.playerConns[pl] = nil end
            H.restoreAll()
        end
    end
    MurdererTab:Section("Hitbox Expander")
    MurdererTab:Toggle("Hitbox Expander", false, function(v) H.set(v) end)
    MurdererTab:Label("Works during knife stabs: players' hitboxes grow for a split second after you swing the Knife.")
    MurdererTab:Slider("Hitbox Size", 2, 50, 6, 1, function(v)
        H.size = math.clamp(tonumber(v) or 6, 2, 50)
        if H.active then H.applyAll() end
    end)
    MurdererTab:Toggle("Show Hitboxes", false, function(v)
        H.visible = v and true or false
        if H.active then H.applyAll() end
    end)
    onUnload(function() H.set(false) end)
end

----------------------------------------------------------------------
-- TAB: SNIPE  (server browser that hides servers flagged as bot servers)
----------------------------------------------------------------------
do
    local SnipeTab = NewTab("Snipe", "radar")
    local TS = game:GetService("TeleportService")
    local FILE = SAVE_DIR .. "/snipe.json"
    local RESUME = SAVE_DIR .. "/snipe_resume.json"
    local TTL = 6 * 3600 -- a bot / clean verdict is forgotten after 6 h (servers are short lived)

    local SN = {
        servers = {}, shown = {}, fetching = false, fetchedAt = -1e9, status = "Not loaded yet",
        flagged = {}, clean = {}, visited = {}, failed = {},
        sort = "Most players", minPlayers = 1, maxPlayers = 100, minFree = 1, pages = 3, maxRows = 20,
        hideFlagged = true, onlyClean = false, hideVisited = true,
        autoLearn = true, threshold = 4, verifySecs = 45, autoHop = false, findClean = false, tries = 0,
        joinedAt = os.time(), roundSecs = 0, lobbySecs = 0, lastCount = nil, busyJoin = false, lastJoin = nil,
        warnedUrl = false,
    }

    ------------------------------------------------------------ persistence
    local function prune(t)
        local n = os.time()
        for k, v in pairs(t) do
            if type(v) ~= "number" or n - v > TTL then t[k] = nil end
        end
    end
    pcall(function()
        if type(isfile) == "function" and isfile(FILE) then
            local d = HttpService:JSONDecode(readfile(FILE))
            if type(d) == "table" then
                for _, key in ipairs({ "flagged", "clean", "visited" }) do
                    if type(d[key]) == "table" then SN[key] = d[key] end
                end
            end
        end
    end)
    prune(SN.flagged); prune(SN.clean); prune(SN.visited)
    local saveQueued = false
    local function saveLists()
        if saveQueued or type(writefile) ~= "function" then return end
        saveQueued = true
        task.delay(0.8, function()
            saveQueued = false
            pcall(function()
                if type(isfolder) == "function" and not isfolder(SAVE_DIR) and type(makefolder) == "function" then makefolder(SAVE_DIR) end
                writefile(FILE, HttpService:JSONEncode({ flagged = SN.flagged, clean = SN.clean, visited = SN.visited }))
            end)
        end)
    end
    local function clearResume()
        pcall(function()
            if type(isfile) == "function" and isfile(RESUME) then
                if type(delfile) == "function" then delfile(RESUME) elseif type(writefile) == "function" then writefile(RESUME, "") end
            end
        end)
    end

    ------------------------------------------------------------ helpers
    local function statusOf(id)
        if SN.flagged[id] then return "flagged" end
        if SN.clean[id] then return "clean" end
        if SN.visited[id] then return "visited" end
        return "unknown"
    end
    local function rank(st)
        if st == "clean" then return 0 elseif st == "unknown" then return 1 elseif st == "visited" then return 2 end
        return 3
    end
    local function candidateOk(sv)
        if sv.id == game.JobId or SN.failed[sv.id] then return false end
        if sv.playing < SN.minPlayers or sv.playing > SN.maxPlayers then return false end
        if sv.max > 0 and (sv.max - sv.playing) < SN.minFree then return false end
        return true
    end
    local function visible(sv)
        if not candidateOk(sv) then return false end
        local st = statusOf(sv.id)
        if st == "flagged" and SN.hideFlagged then return false end
        if st == "visited" and SN.hideVisited then return false end
        if SN.onlyClean and st ~= "clean" then return false end
        return true
    end
    local function sortList(list)
        local mode = SN.sort
        table.sort(list, function(a, b)
            local ra, rb = rank(statusOf(a.id)), rank(statusOf(b.id))
            if ra ~= rb then return ra < rb end -- verified clean first, flagged last
            if mode == "Most players" then
                if a.playing ~= b.playing then return a.playing > b.playing end
            elseif mode == "Fewest players" then
                if a.playing ~= b.playing then return a.playing < b.playing end
            elseif mode == "Best ping" then
                local pa, pb = a.ping or 1e9, b.ping or 1e9
                if pa ~= pb then return pa < pb end
            elseif mode == "Best FPS" then
                local fa, fb = a.fps or -1, b.fps or -1
                if fa ~= fb then return fa > fb end
            elseif mode == "Random" then
                return a.r < b.r
            end
            return a.id < b.id
        end)
    end
    local function httpGet(url)
        local req = (type(request) == "function" and request) or (type(http_request) == "function" and http_request)
            or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
            or (type(fluxus) == "table" and type(fluxus.request) == "function" and fluxus.request) or nil
        if req then
            local ok, res = pcall(req, { Url = url, Method = "GET", Headers = { Accept = "application/json" } })
            if ok and type(res) == "table" then
                local code = tonumber(res.StatusCode or res.Status)
                local body = res.Body or res.body
                if code == 429 then return nil, 429 end
                if (not code or (code >= 200 and code < 300)) and type(body) == "string" and body ~= "" then return body, code end
            end
        end
        local ok, body = pcall(game.HttpGet, game, url)
        if ok and type(body) == "string" and body ~= "" then return body, 200 end
        return nil, nil
    end

    ------------------------------------------------------------ UI: browser
    local render, scheduleRender, fetchServers, join, hopNext
    local statusLbl, infoLbl, findToggle
    local holder

    local function makeRow(sv, idx)
        local st = statusOf(sv.id)
        local f = New("Frame", { Parent = holder, LayoutOrder = idx, Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = C.card,
            BorderSizePixel = 0, ZIndex = 5 })
        Corner(f, 9); Stroke(f, C.line, 1, 0.55)
        local icoName = (st == "clean" and "shield-check") or (st == "flagged" and "bot") or (st == "visited" and "clock") or "circle-question-mark"
        local icoCol = (st == "clean" and C.green) or (st == "flagged" and C.redHi) or (st == "visited" and C.gold) or C.dim
        Viski.IconImage(f, icoName, 18, icoCol, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), ZIndex = 6 })
        local verdict = ({ clean = "Verified clean", flagged = "Bot server", visited = "Visited", unknown = "Not checked" })[st]
        New("TextLabel", { Parent = f, BackgroundTransparency = 1, Position = UDim2.fromOffset(40, 7), Size = UDim2.new(1, -160, 0, 18),
            Text = string.format("%d/%d players  •  %s", sv.playing, sv.max, verdict), TextColor3 = C.snow, Font = Enum.Font.GothamBold,
            TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6 })
        New("TextLabel", { Parent = f, BackgroundTransparency = 1, Position = UDim2.fromOffset(40, 26), Size = UDim2.new(1, -160, 0, 16),
            Text = string.format("ping %s  •  fps %s  •  %s", sv.ping and (math.floor(sv.ping + 0.5) .. " ms") or "–",
                sv.fps and tostring(math.floor(sv.fps + 0.5)) or "–", string.sub(sv.id, 1, 8)),
            TextColor3 = C.dim, Font = Enum.Font.GothamMedium, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6 })
        local jb = New("TextButton", { Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(70, 30), BackgroundColor3 = C.green, Text = "Join", TextColor3 = C.snow, Font = Enum.Font.GothamBold,
            TextSize = 13, AutoButtonColor = false, ZIndex = 7 })
        Corner(jb, 8); pressFx(jb)
        New("UIPadding", { Parent = jb, PaddingLeft = UDim.new(0, 16) })
        Viski.IconImage(jb, "log-in", 14, C.snow, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -12, 0.5, 0), ZIndex = 8 })
        jb.Activated:Connect(function() join(sv.id) end)
        if type(setclipboard) == "function" then
            local cb = New("TextButton", { Parent = f, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -86, 0.5, 0),
                Size = UDim2.fromOffset(30, 30), BackgroundColor3 = C.off, Text = "", AutoButtonColor = false, ZIndex = 7 })
            Corner(cb, 8); pressFx(cb)
            Viski.Icon(cb, "copy", 14)
            cb.Activated:Connect(function()
                pcall(setclipboard, sv.id)
                Notify("Server id copied", 2, C.green)
            end)
        end
    end

    render = function()
        if not holder or not holder.Parent then return end
        for _, c in ipairs(holder:GetChildren()) do
            if c:IsA("GuiObject") then c:Destroy() end
        end
        local shown, hiddenBots = {}, 0
        for _, sv in ipairs(SN.servers) do
            if visible(sv) then shown[#shown + 1] = sv
            elseif candidateOk(sv) and SN.flagged[sv.id] then hiddenBots += 1 end
        end
        sortList(shown)
        SN.shown = shown
        local n = math.min(#shown, SN.maxRows)
        for i = 1, n do makeRow(shown[i], i) end
        if n == 0 then
            New("TextLabel", { Parent = holder, Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = C.card, BorderSizePixel = 0,
                Text = SN.fetching and "Loading…" or "No servers match the current filters", TextColor3 = C.dim,
                Font = Enum.Font.GothamMedium, TextSize = 13, ZIndex = 5 })
        end
        if statusLbl then
            statusLbl:Set(string.format("%s  •  showing <b>%d</b> of %d  •  %d bot servers hidden", SN.status, n, #shown, hiddenBots))
        end
    end
    local renderPending = false
    scheduleRender = function()
        if renderPending then return end
        renderPending = true
        task.delay(0.15, function() renderPending = false; if Viski.alive then render() end end)
    end

    fetchServers = function()
        if SN.fetching then return end
        SN.fetching = true
        SN.status = "Loading servers…"
        scheduleRender()
        task.spawn(function()
            local list, cursor, err = {}, nil, nil
            local order = (SN.sort == "Fewest players") and "Asc" or "Desc"
            for page = 1, SN.pages do
                local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&excludeFullGames=true&limit=100%s",
                    game.PlaceId, order, cursor and ("&cursor=" .. HttpService:UrlEncode(cursor)) or "")
                local body, code = httpGet(url)
                if not body then
                    err = (code == 429) and "Rate limited by Roblox (wait ~10 s)" or "Could not reach the server list API"
                    break
                end
                local okj, data = pcall(HttpService.JSONDecode, HttpService, body)
                if not (okj and type(data) == "table" and type(data.data) == "table") then
                    err = "Unexpected response from the server list API"
                    break
                end
                for _, sv in ipairs(data.data) do
                    if type(sv) == "table" and sv.id then
                        -- ping / fps are only shown when the API sends them
                        list[#list + 1] = { id = tostring(sv.id), playing = tonumber(sv.playing) or 0, max = tonumber(sv.maxPlayers) or 0,
                            ping = tonumber(sv.ping), fps = tonumber(sv.fps), r = math.random() }
                    end
                end
                if page < SN.pages and type(data.nextPageCursor) == "string" and data.nextPageCursor ~= "" then
                    cursor = data.nextPageCursor
                    task.wait(0.4)
                else
                    break
                end
            end
            SN.fetching = false
            if not Viski.alive then return end
            if #list > 0 then SN.servers = list; SN.fetchedAt = os.clock() end
            SN.status = err and (err .. ((#list > 0) and (" – kept " .. #list .. " loaded") or "")) or (#list .. " servers loaded")
            render()
        end)
    end

    ------------------------------------------------------------ joining / hopping
    local function queueFind()
        SN.tries += 1
        pcall(function()
            if type(writefile) ~= "function" then return end
            if type(isfolder) == "function" and not isfolder(SAVE_DIR) and type(makefolder) == "function" then makefolder(SAVE_DIR) end
            writefile(RESUME, HttpService:JSONEncode({ t = os.time(), tries = SN.tries }))
        end)
        local q = (type(queue_on_teleport) == "function" and queue_on_teleport) or (type(queueonteleport) == "function" and queueonteleport)
            or (type(syn) == "table" and (syn.queue_on_teleport or syn.queueonteleport))
            or (type(fluxus) == "table" and (fluxus.queue_on_teleport or fluxus.queueonteleport))
        local url = Viski.GetReexecUrl and Viski.GetReexecUrl() or ""
        if type(q) == "function" and url ~= "" then
            pcall(q, string.format("if not game:IsLoaded() then game.Loaded:Wait() end; loadstring(game:HttpGet(%q))()", url))
        elseif not SN.warnedUrl then
            SN.warnedUrl = true
            Notify("Find Clean can only continue after a hop if this script auto-executes or the re-execute URL is set (Auto Farm tab)", 5, C.gold)
        end
    end
    join = function(id)
        if not id or id == "" then return end
        if SN.busyJoin then Notify("Already teleporting…", 2, C.gold) return end
        SN.busyJoin, SN.lastJoin = true, id
        SN.visited[id] = os.time(); saveLists()
        if SN.findClean then queueFind() end
        Notify("Joining server " .. string.sub(id, 1, 8) .. "…", 2.5, C.green)
        local ok, err = pcall(function() TS:TeleportToPlaceInstance(game.PlaceId, id, LP) end)
        if not ok then
            SN.busyJoin = false
            clearResume()
            Notify("Teleport failed: " .. tostring(err), 3.5, C.redHi)
        else
            task.delay(15, function() SN.busyJoin = false end)
        end
    end
    bind(TS.TeleportInitFailed, function(plr, result, msg)
        if plr ~= LP then return end
        SN.busyJoin = false
        if SN.lastJoin then SN.failed[SN.lastJoin] = true end
        clearResume()
        Notify("Join failed: " .. tostring(msg or result), 3.5, C.redHi)
        scheduleRender()
    end)
    local function pickNext()
        local cand = {}
        for _, sv in ipairs(SN.servers) do
            local st = statusOf(sv.id)
            if candidateOk(sv) and st ~= "flagged" and st ~= "visited" then cand[#cand + 1] = sv end
        end
        sortList(cand)
        return cand[1]
    end
    hopNext = function(reason)
        if SN.busyJoin or SN.fetching then return end
        if os.time() - SN.joinedAt < 20 then return end -- dwell time, never teleport-spam
        if SN.tries >= 15 and SN.findClean then
            SN.findClean = false
            clearResume()
            if findToggle then findToggle:Set(false, true) end
            Notify("Auto Find Clean stopped after 15 hops", 4, C.gold)
            return
        end
        if #SN.servers == 0 or os.clock() - SN.fetchedAt > 60 then fetchServers() return end
        local sv = pickNext()
        if not sv then
            Notify("No more candidate servers, refreshing the list…", 2.5, C.gold)
            fetchServers()
            return
        end
        Notify(reason .. " – hopping", 2.5, C.gold)
        join(sv.id)
    end

    ------------------------------------------------------------ controls
    SnipeTab:Section("Server Browser")
    SnipeTab:Selector("Sort By", { "Most players", "Fewest players", "Best ping", "Best FPS", "Random" }, "Most players", function(v)
        local refetch = (v == "Fewest players") ~= (SN.sort == "Fewest players")
        SN.sort = v
        if refetch then fetchServers() else scheduleRender() end
    end)
    SnipeTab:Button("@refresh-cw Refresh Servers", function() fetchServers() end, C.green)
    SnipeTab:Button("@zap Join Best Server", function()
        local sv = SN.shown[1]
        if sv then join(sv.id) else Notify("No server in the list – refresh first", 2.5, C.redHi) end
    end, C.greenDk)
    SnipeTab:Button("@shuffle Join Random Server", function()
        local pool = {}
        for _, sv in ipairs(SN.shown) do if statusOf(sv.id) ~= "flagged" then pool[#pool + 1] = sv end end
        if #pool > 0 then join(pool[math.random(#pool)].id) else Notify("No server in the list – refresh first", 2.5, C.redHi) end
    end, C.greenDk)
    statusLbl = SnipeTab:Label("Open this tab to load servers.")
    holder = New("Frame", { Parent = SnipeTab.Scroll, LayoutOrder = SnipeTab:NextOrder(), Size = UDim2.new(1, -4, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 5 })
    New("UIListLayout", { Parent = holder, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })

    SnipeTab:Section("Bot Filter")
    SnipeTab:Toggle("Hide Bot Servers", true, function(v) SN.hideFlagged = v; scheduleRender() end)
    SnipeTab:Toggle("Only Verified Clean", false, function(v) SN.onlyClean = v; scheduleRender() end)
    SnipeTab:Toggle("Hide Visited Servers", true, function(v) SN.hideVisited = v; scheduleRender() end)
    SnipeTab:Toggle("Learn Bots While Playing", true, function(v) SN.autoLearn = v end)
    SnipeTab:Slider("Bot Threshold", 2, 8, 4, 1, function(v) SN.threshold = v end, function(v) return v .. " bots" end)
    SnipeTab:Slider("Clean Verify Time", 20, 120, 45, 5, function(v) SN.verifySecs = v end, function(v) return v .. " s" end)
    SnipeTab:Toggle("Auto Hop When Bots Found", false, function(v) SN.autoHop = v end)
    findToggle = SnipeTab:Toggle("Auto Find Clean Server", false, function(v)
        SN.findClean = v
        SN.tries = 0
        if not v then clearResume() end
        if v then Notify("Auto Find Clean: hopping until a server is verified clean", 3.5, C.green) end
    end)
    SnipeTab:Label("Roblox does not tell anyone which players are in another server, so bot servers cannot be spotted from the list. This tab learns them instead: while you play, the Auto Farm bot check runs; a server that reaches the threshold is flagged and hidden here, and one with no bots after the verify time (round running, at least 4 players) is marked verified clean and shown first. Auto Find Clean hops through unknown servers until one verifies clean.")

    SnipeTab:Section("Filters")
    SnipeTab:Slider("Min Players", 1, 100, 1, 1, function(v) SN.minPlayers = v; scheduleRender() end)
    SnipeTab:Slider("Max Players", 1, 100, 100, 1, function(v) SN.maxPlayers = v; scheduleRender() end)
    SnipeTab:Slider("Min Free Slots", 0, 10, 1, 1, function(v) SN.minFree = v; scheduleRender() end)
    SnipeTab:Slider("Pages To Load", 1, 5, 3, 1, function(v) SN.pages = v end, function(v) return v .. " x100" end)
    SnipeTab:Slider("Rows Shown", 5, 50, 20, 5, function(v) SN.maxRows = v; scheduleRender() end)

    SnipeTab:Section("Current Server")
    infoLbl = SnipeTab:Label("…")
    SnipeTab:Button("@bot Mark This Server As Bots", function()
        local id = game.JobId
        if id == "" then Notify("This server has no id", 2, C.redHi) return end
        SN.flagged[id] = os.time(); SN.clean[id] = nil; saveLists()
        Notify("Marked as bot server", 2.5, C.redHi)
        scheduleRender()
        if SN.autoHop or SN.findClean then hopNext("Marked as bots") end
    end, C.red)
    SnipeTab:Button("@shield-check Mark This Server As Clean", function()
        local id = game.JobId
        if id == "" then Notify("This server has no id", 2, C.redHi) return end
        SN.clean[id] = os.time(); SN.flagged[id] = nil; saveLists()
        Notify("Marked as clean", 2.5, C.green)
        scheduleRender()
    end, C.greenDk)

    SnipeTab:Section("Lists")
    SnipeTab:Button("@trash Clear Bot List", function() SN.flagged = {}; saveLists(); scheduleRender(); Notify("Bot list cleared", 2) end, C.red)
    SnipeTab:Button("@trash Clear Verified Clean List", function() SN.clean = {}; saveLists(); scheduleRender(); Notify("Clean list cleared", 2) end, C.red)
    SnipeTab:Button("@trash Clear Visited List", function() SN.visited = {}; SN.failed = {}; saveLists(); scheduleRender(); Notify("Visited list cleared", 2) end, C.red)

    SnipeTab.OnOpen = function()
        if not SN.fetching and os.clock() - SN.fetchedAt > 45 then fetchServers() else render() end
    end

    ------------------------------------------------------------ bot learning loop (every 3 s, same cadence as the Anti Bot hop)
    local function infoText()
        local id = game.JobId
        local st = (id ~= "") and statusOf(id) or "unknown"
        local verdict = ({ clean = "<b>verified clean</b>", flagged = "<b>flagged as bot server</b>", visited = "visited, not checked", unknown = "not checked yet" })[st]
        local obs = SN.lastCount and (" • last bot count: " .. SN.lastCount) or ""
        return string.format("Server <b>%s</b> • %d players • %s%s\nRound time observed: %d s of %d s needed to verify",
            (id ~= "") and string.sub(id, 1, 8) or "n/a", #Players:GetPlayers(), verdict, obs, SN.roundSecs, SN.verifySecs)
    end
    task.spawn(function()
        while Viski.alive do
            task.wait(3)
            local id = game.JobId
            if id ~= "" and (SN.autoLearn or SN.findClean) and Viski.CountBots and Viski.InRound then
                local okR, inRound = pcall(Viski.InRound)
                if okR and inRound then
                    SN.roundSecs += 3
                    SN.lobbySecs = 0
                    local ok, n = pcall(Viski.CountBots)
                    if ok and type(n) == "number" then
                        SN.lastCount = n
                        if n >= SN.threshold then
                            if not SN.flagged[id] then
                                SN.flagged[id] = os.time(); SN.clean[id] = nil; saveLists()
                                Notify("Bot server detected – added to the bot list", 3, C.redHi)
                                scheduleRender()
                            end
                            if SN.autoHop or SN.findClean then hopNext("Bot server") end
                        elseif n == 0 and SN.roundSecs >= SN.verifySecs and #Players:GetPlayers() >= 4 and not SN.flagged[id] then
                            if not SN.clean[id] then
                                SN.clean[id] = os.time(); saveLists()
                                Notify("Server verified clean", 3, C.green)
                                scheduleRender()
                            end
                            if SN.findClean then
                                SN.findClean = false
                                clearResume()
                                if findToggle then findToggle:Set(false, true) end
                                Notify("Auto Find Clean: you are in a clean server", 4, C.green)
                            end
                        end
                    end
                else
                    SN.lobbySecs += 3
                    if SN.findClean and SN.lobbySecs >= 150 then hopNext("No round for 150 s, cannot verify") end
                end
            end
            if infoLbl then infoLbl:Set(infoText()) end
        end
    end)

    ------------------------------------------------------------ startup: mark this server, resume Find Clean after a hop
    task.spawn(function()
        task.wait(2.5)
        if not Viski.alive then return end
        local id = game.JobId
        if id ~= "" and not SN.visited[id] then SN.visited[id] = os.time(); saveLists() end
        pcall(function()
            if type(isfile) ~= "function" or not isfile(RESUME) then return end
            local raw = readfile(RESUME)
            clearResume()
            local d = HttpService:JSONDecode(raw)
            if type(d) == "table" and os.time() - (tonumber(d.t) or 0) < 240 then
                SN.findClean = true
                SN.tries = tonumber(d.tries) or 0
                if findToggle then findToggle:Set(true, true) end
                Notify("Auto Find Clean resumed (hop " .. SN.tries .. ")", 3.5, C.green)
            end
        end)
        if infoLbl then infoLbl:Set(infoText()) end
    end)
    onUnload(function() SN.findClean = false end)
end

do
    local order = {
        ["Home"] = 1, ["Murderer"] = 2, ["Sheriff"] = 3, ["Player"] = 4, ["Match Finisher"] = 5, ["Player Manager"] = 6, ["Profile"] = 7, ["Map"] = 8, ["Auto Farm"] = 9, ["Visuals"] = 10, ["Emotes"] = 11, ["Troll"] = 12, ["Effects"] = 13, ["Inventory Changer"] = 14, ["Inventory Unlocker"] = 15, ["World"] = 16, ["Avatar"] = 17, ["Radio"] = 18, ["Crosshair"] = 19, ["Teleports"] = 20, ["Snipe"] = 21, ["Settings"] = 22,
    }
    for _, tab in ipairs(Tabs) do
        local rank = order[tab.Name]
        if rank then
            tab.Index = rank
            if tab.NavButton then tab.NavButton.LayoutOrder = rank end
        end
    end
end


do
    local byName = {}
    for _, t in ipairs(Tabs) do byName[t.Name] = t end
    local function groups(tab)
        local kids = {}
        for _, ch in ipairs(tab.Scroll:GetChildren()) do
            if ch:IsA("GuiObject") then kids[#kids + 1] = ch end
        end
        table.sort(kids, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
        local list, cur = {}, nil
        for _, ch in ipairs(kids) do
            local title = ch:GetAttribute("SectionTitle")
            if title then
                cur = { title = title, items = { ch } }
                list[#list + 1] = cur
            elseif cur then
                cur.items[#cur.items + 1] = ch
            else
                cur = { title = "", items = { ch } }
                list[#list + 1] = cur
            end
        end
        return list
    end
    local function renumber(tab, list)
        local n = 0
        for _, g in ipairs(list) do
            for _, it in ipairs(g.items) do n = n + 1; it.LayoutOrder = n end
        end
        tab.n = n
    end
    local function moveSection(fromName, title, toName, afterTitle)
        local from, to = byName[fromName], byName[toName]
        if not (from and to) then return end
        local fg = groups(from)
        local moved
        for i, g in ipairs(fg) do
            if g.title == title then moved = table.remove(fg, i); break end
        end
        if not moved then return end
        renumber(from, fg)
        local tg = groups(to)
        local pos = #tg + 1
        if afterTitle then
            for i, g in ipairs(tg) do
                if g.title == afterTitle then pos = i + 1; break end
            end
        end
        table.insert(tg, pos, moved)
        for _, it in ipairs(moved.items) do it.Parent = to.Scroll end
        renumber(to, tg)
    end
    local function orderSections(tabName, wanted)
        local tab = byName[tabName]
        if not tab then return end
        local gl, out = groups(tab), {}
        if gl[1] and gl[1].title == "" then out[1] = table.remove(gl, 1) end
        for _, t in ipairs(wanted) do
            for i, g in ipairs(gl) do
                if g.title == t then out[#out + 1] = table.remove(gl, i); break end
            end
        end
        for _, g in ipairs(gl) do out[#out + 1] = g end
        renumber(tab, out)
    end
    pcall(function()
        moveSection("Player", "Prestige", "Auto Farm")
        moveSection("World", "Performance & Cleanup", "Visuals", "Performance")
        moveSection("World", "Cursor & Interface", "Settings", "Behavior")
        moveSection("World", "Bind Buttons", "Settings", "Cursor & Interface")
        moveSection("World", "Presets & Panic", "Settings", "Bind Buttons")
        moveSection("Troll", "Profile", "Player Manager", "Players & Roles")
        moveSection("Troll", "Spectate", "Player Manager", "Profile")
        orderSections("Player Manager", { "Safe Players", "Players & Roles", "Profile", "Spectate" })
        orderSections("Avatar", { "Wear Player Avatar", "Extras", "FE Animations (R15)" })
        orderSections("Effects", { "Effect Color", "Shot Effect", "Hit Marker", "Kill Effects", "Knife Trail", "Throw Effect", "Knife Animation Preview" })
        orderSections("Player", { "Movement", "Flight", "Utility", "RAW Movement Extras", "Desync & Invisible", "Anti Aim", "Wall Hop" })
        orderSections("Auto Farm", { "Farm Statistics" })
        orderSections("Sheriff", { "Grab Gun", "Wallbang", "Tracer Settings", "Aimlock", "Aimlock Extras", "Gun Utilities",
            "Shoot Murder & Aimlock Buttons", "On-Screen Button" })
        orderSections("Visuals", { "ESP", "World", "Camera & Atmosphere", "Performance", "Performance & Cleanup" })
        orderSections("Settings", { "Menu Size", "Behavior", "Keybind", "Cursor & Interface", "Bind Buttons", "Mobile Button Style", "Theme / Background", "Presets & Panic", "Configs", "Extras", "Menu" })
    end)
end

----------------------------------------------------------------------
-- START
----------------------------------------------------------------------
Main.Size = UDim2.fromOffset(S.width, S.height)
applyTextScale()
SelectTab(Home)
task.wait()
if Viski.Load then Viski.Load.Finish() end
Menu.Show()
task.delay(2.2, function()
    local auto = S.autoConfig
    if type(auto) == "string" and auto ~= "" and Viski.LoadConfig and Viski.alive then Viski.LoadConfig(auto) end
end)
task.delay(1.4, function()
    if not S.tourDone and Viski.StartTour and Viski.alive then Viski.StartTour() end
end)
Notify("Viski Loader ready  •  RAW features v6", 4)
if UIS.TouchEnabled then Notify("Tap the tree bubble to reopen the menu", 4, C.green) end
