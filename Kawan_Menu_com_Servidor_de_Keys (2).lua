

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local Stats = game:GetService("Stats")
local PhysicsService = game:GetService("PhysicsService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local guiRoot = (type(gethui) == "function" and gethui()) or playerGui
for _, root in ipairs({playerGui, guiRoot}) do
    local old = root:FindFirstChild("KawanMenu")
    if old then old:Destroy() end
end

local Settings = {
    anim = true,          
    speed = 1,            
    ripple = true,        
    rainbow = false,      
    topline = true,       
    glow = true,          
    toggleKey = Enum.KeyCode.RightShift,
    xmas = {snow = true, hat = true, lights = true}, 
    snowCount = 90, snowSize = 1, wind = 0, snowColor = Color3.new(1, 1, 1),
}

local unlocked, isKeyAdmin, activeKey = false, false, nil
local streamer = false

local getKeyRecord
do
    local SERVER_URL = "https://kawanmenu.onrender.com"   
    local HttpService_ = game:GetService("HttpService")
    local keyCache = {}

    local function getHwid()
        local ok, id = pcall(function() return game:GetService("RbxAnalyticsService"):GetClientId() end)
        return ok and id or "unknown"
    end

    local function httpGet(url)
        local ok, res = pcall(function() return game:HttpGet(url) end)
        if ok and type(res) == "string" then return res end
        local req = (syn and syn.request) or (http and http.request) or http_request or request
        if req then
            local ok2, r = pcall(req, {Url = url, Method = "GET"})
            if ok2 and type(r) == "table" and r.Body then return r.Body end
        end
        return nil
    end

    getKeyRecord = function(key)
        if not key or key == "" then return nil end
        -- KEY DE TESTE (remova estas 3 linhas antes de publicar para todo mundo)
        if key == "23232" then
            return {expiresAt = nil, revoked = false, admin = false, tier = "MEMBRO"}
        end
        local cached = keyCache[key]
        if cached and os.clock() - cached.t < 10 then return cached.record end

        local body = httpGet(SERVER_URL .. "/api/validate?key=" .. HttpService_:UrlEncode(key) .. "&hwid=" .. HttpService_:UrlEncode(getHwid()))
        if not body then
            return cached and cached.record or nil
        end
        local ok, data = pcall(function() return HttpService_:JSONDecode(body) end)
        local record = nil
        if ok and type(data) == "table" and data.valid then
            record = {expiresAt = data.expiresAt, revoked = false, admin = data.admin == true}
            if not record.expiresAt then record.tier = "MEMBRO" end
        end
        keyCache[key] = {t = os.clock(), record = record}
        return record
    end
end
local EASE_OUT = Enum.EasingStyle.Quad
local function tween(inst, time, props, style, dir)
    if not Settings.anim then
        for k, v in pairs(props) do inst[k] = v end
        return
    end
    local t = TweenService:Create(inst,
        TweenInfo.new(time / Settings.speed, style or EASE_OUT, dir or Enum.EasingDirection.Out), props)
    t:Play()
    return t
end

local rgb = Color3.fromRGB
local Themes = {
    {name = "Natal Vermelho", accent = rgb(235, 64, 82)},
    {name = "Natal Verde",    accent = rgb(70, 210, 120)},
    {name = "Roxo",     accent = rgb(150, 140, 255)},
    {name = "Ciano",    accent = rgb(35, 205, 255)},
    {name = "Azul",     accent = rgb(70, 140, 255)},
    {name = "Vermelho", accent = rgb(255, 90, 105)},
    {name = "Rosa",     accent = rgb(255, 120, 200)},
    {name = "Laranja",  accent = rgb(255, 150, 60)},
    {name = "Dourado",  accent = rgb(255, 195, 70)},
    {name = "Verde",    accent = rgb(80, 235, 155)},
    {name = "Gelo",     accent = rgb(225, 235, 255)},
}
local Backgrounds = {
    {name = "Preto",      window = rgb(5, 5, 7), side = rgb(9, 9, 12), card = rgb(15, 15, 19), inset = rgb(3, 3, 5)},
    {name = "Gelo",       window = rgb(14, 26, 40), side = rgb(18, 32, 50), card = rgb(24, 43, 64), inset = rgb(11, 21, 33)},
    {name = "Preto suave", window = rgb(14, 14, 18), side = rgb(17, 17, 22), card = rgb(21, 21, 27), inset = rgb(12, 12, 16)},
    {name = "Grafite",    window = rgb(24, 25, 28), side = rgb(29, 30, 34), card = rgb(35, 36, 41), inset = rgb(20, 21, 24)},
    {name = "Azul-noite", window = rgb(9, 13, 24),  side = rgb(12, 17, 31), card = rgb(16, 23, 40), inset = rgb(8, 12, 21)},
    {name = "Roxo-noite", window = rgb(16, 11, 26), side = rgb(20, 14, 32), card = rgb(26, 19, 42), inset = rgb(13, 9, 22)},
    {name = "Vinho",      window = rgb(22, 10, 14), side = rgb(27, 12, 17), card = rgb(34, 16, 22), inset = rgb(17, 8, 11)},
}

local accent = Themes[1].accent
local C = {
    window = Backgrounds[1].window, side = Backgrounds[1].side,
    card = Backgrounds[1].card, inset = Backgrounds[1].inset,
    line = rgb(40, 40, 50), text = rgb(240, 240, 245),
    muted = rgb(135, 135, 150), off = rgb(46, 46, 56),
}

local accentRefs, accentHooks, bgRefs, cornerRefs = {}, {}, {}, {}

local function track(inst, prop)
    table.insert(accentRefs, {inst = inst, prop = prop})
    inst[prop] = accent
    return inst
end
local function bg(inst, prop, key)
    table.insert(bgRefs, {inst = inst, prop = prop, key = key})
    inst[prop] = C[key]
    return inst
end
local function setAccent(color)
    accent = color
    for i = #accentRefs, 1, -1 do
        local r = accentRefs[i]
        if not r.inst.Parent then
            table.remove(accentRefs, i)
        elseif not r.inst:GetAttribute("Off") then
            r.inst[r.prop] = color
        end
    end
    for _, hook in ipairs(accentHooks) do hook() end
end
local function setBackground(preset)
    for _, k in ipairs({"window", "side", "card", "inset"}) do C[k] = preset[k] end
    for i = #bgRefs, 1, -1 do
        local r = bgRefs[i]
        if not r.inst.Parent then table.remove(bgRefs, i) else r.inst[r.prop] = C[r.key] end
    end
end

Settings.accentTween = 0
Settings.smoothAccent = function(target)
    Settings.accentTween += 1
    local id = Settings.accentTween
    if not Settings.anim then setAccent(target) return end
    local from = accent
    task.spawn(function()
        local steps = 14
        for i = 1, steps do
            if id ~= Settings.accentTween then return end
            setAccent(from:Lerp(target, i / steps))
            task.wait(0.03 / Settings.speed)
        end
    end)
end

local function new(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props or {}) do inst[k] = v end
    if parent then inst.Parent = parent end
    return inst
end
local function corner(inst, r, registry)
    local c = new("UICorner", {CornerRadius = UDim.new(0, r or 8)}, inst)
    if registry then table.insert(cornerRefs, {inst = c, offset = registry}) end
    return c
end
local function stroke(inst, color, t, tr)
    return new("UIStroke", {Color = color or C.line, Thickness = t or 1, Transparency = tr or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, inst)
end
local function label(parent, props)
    props.BackgroundTransparency = 1
    props.Font = props.Font or Enum.Font.GothamMedium
    props.TextColor3 = props.TextColor3 or C.text
    props.TextSize = props.TextSize or 12
    return new("TextLabel", props, parent)
end

-- LOGO DA BRASÍLIA: desenhada com elementos de UI. Se quiser a imagem exata, suba a logo no Roblox
-- (Creator Hub > Imagens) e cole o ID aqui, por exemplo: "rbxassetid://123456789"
local BRASILIA_LOGO_ID = ""
local function makeBrasiliaLogo(parent, w, h, pos)
    local box = new("Frame", {Name = "BrasiliaLogo", Size = UDim2.fromOffset(w, h), Position = pos,
        AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, BorderSizePixel = 0}, parent)
    if BRASILIA_LOGO_ID ~= "" then
        new("ImageLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = BRASILIA_LOGO_ID,
            ScaleType = Enum.ScaleType.Fit, BorderSizePixel = 0}, box)
        return box
    end
    local green = rgb(20, 168, 75)
    local art = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Rotation = -4}, box)
    local textH = math.floor(h * 0.78)
    local size = math.floor(h * 0.74)
    local function word(color, dx, dy, z)
        return label(art, {Size = UDim2.new(1, 0, 0, textH), Position = UDim2.fromOffset(dx, dy), Text = "BSB",
            TextColor3 = color, TextSize = size, Font = Enum.Font.GothamBlack, ZIndex = z})
    end
    word(green, 2, 2, 1)
    word(rgb(245, 245, 240), 0, 0, 2)
    local bandH = math.max(12, math.floor(h * 0.26))
    local band = new("Frame", {Size = UDim2.new(0.88, 0, 0, bandH), Position = UDim2.new(0.06, 0, 1, -bandH),
        BackgroundColor3 = green, BorderSizePixel = 0, ZIndex = 3}, art)
    corner(band, 3)
    label(band, {Size = UDim2.fromScale(1, 1), Text = "BRASÍLIA", TextColor3 = rgb(255, 255, 255),
        TextSize = math.max(8, bandH - 4), Font = Enum.Font.GothamBlack, ZIndex = 4})
    return box
end

local clickEnabled, notifyEnabled = true, true
Settings.notifyLog = {}

local gui = new("ScreenGui", {
    Name = "KawanMenu", ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 50,
}, guiRoot)

local MobilePad = {}
do
    local touchOnly = UIS.TouchEnabled
    local held = {forward = false, back = false, left = false, right = false, up = false, down = false}
    local activeInputs = {}
    local pad
    local function setHeld(key, value) held[key] = value and true or false end
    function MobilePad.Down(key) return held[key] == true end
    function MobilePad.Hide()
        for key in pairs(held) do
            held[key] = false
            activeInputs[key] = nil
        end
        if pad then pad.Visible = false end
    end
    function MobilePad.Show(mode)
        if not touchOnly then return end
        if not pad then
            pad = new("Frame", {Name = "KawanTouchFlightControls", AnchorPoint = Vector2.new(1, 1),
                Position = UDim2.new(1, -16, 1, -155), Size = UDim2.fromOffset(244, 100),
                BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 100, Visible = false}, gui)
            local buttons = {
                {key = "forward", text = "▲", x = 48, y = 0},
                {key = "left", text = "◀", x = 0, y = 48},
                {key = "back", text = "▼", x = 48, y = 48},
                {key = "right", text = "▶", x = 96, y = 48},
                {key = "up", text = "+", x = 192, y = 0},
                {key = "down", text = "−", x = 192, y = 48},
            }
            for _, item in ipairs(buttons) do
                local button = new("TextButton", {Name = "Touch_" .. item.key,
                    Position = UDim2.fromOffset(item.x, item.y), Size = UDim2.fromOffset(44, 44),
                    BackgroundColor3 = Color3.fromRGB(24, 27, 36), BackgroundTransparency = 0.12,
                    Text = item.text, TextColor3 = Color3.new(1, 1, 1), TextSize = 22,
                    Font = Enum.Font.GothamBold, AutoButtonColor = true, Active = true,
                    BorderSizePixel = 0, ZIndex = 101}, pad)
                corner(button, 10)
                stroke(button, accent, 1.2, 0.15)
                button.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                        activeInputs[item.key] = input
                        setHeld(item.key, true)
                    end
                end)
                button.InputEnded:Connect(function(input)
                    if activeInputs[item.key] == input then
                        activeInputs[item.key] = nil
                        setHeld(item.key, false)
                    end
                end)
            end
            label(pad, {Name = "TouchControlHint", Position = UDim2.fromOffset(0, -18),
                Size = UDim2.fromOffset(244, 16), Text = "MOVIMENTO • TOQUE E SEGURE",
                TextSize = 9, TextColor3 = Color3.fromRGB(235, 235, 245),
                TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 101})
        end
        pad.Visible = true
        local hint = pad:FindFirstChild("TouchControlHint")
        if hint then hint.Text = string.upper(mode or "CONTROLES") .. " • TOQUE E SEGURE" end
    end
    UIS.InputEnded:Connect(function(input)
        for key, activeInput in pairs(activeInputs) do
            if activeInput == input then
                activeInputs[key] = nil
                setHeld(key, false)
            end
        end
    end)
end

local clickSound = new("Sound", {SoundId = "rbxassetid://6895079853", Volume = 0.22}, gui)
local function playClick()
    if clickEnabled then pcall(function() clickSound:Play() end) end
end

local uiScale = new("UIScale", {Scale = 1}, gui)
local userScale = 1
local WIN_W, WIN_H, SIDE_W, TOP_H = 740, 520, (UIS.TouchEnabled and 112 or 172), 46
local function refreshScale()
    local cam = workspace.CurrentCamera
    local vs = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local mobile = UIS.TouchEnabled
    if mobile then
        -- No celular, a janela ocupa a tela útil em vez de reduzir tudo até ficar ilegível.
        uiScale.Scale = math.clamp(userScale, 0.82, 1)
    else
        uiScale.Scale = math.min(1, vs.X / (WIN_W + 60), vs.Y / (WIN_H + 60)) * userScale
    end
end
refreshScale()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(refreshScale)
end

local function ripple(btn)
    btn.ClipsDescendants = true
    btn.MouseButton1Down:Connect(function(x, y)
        if not Settings.ripple or not Settings.anim then return end
        local s = uiScale.Scale
        local px = (x - btn.AbsolutePosition.X) / s
        local py = (y - btn.AbsolutePosition.Y) / s
        local size = math.max(btn.AbsoluteSize.X, btn.AbsoluteSize.Y) / s * 2.4
        local dot = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(px, py),
            Size = UDim2.fromOffset(0, 0), BackgroundColor3 = accent, BackgroundTransparency = 0.72,
            BorderSizePixel = 0, ZIndex = 20}, btn)
        corner(dot, 999)
        tween(dot, 0.45, {Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1})
        task.delay(0.5 / Settings.speed, function() dot:Destroy() end)
    end)
end

local toastHolder = new("Frame", {Size = UDim2.fromOffset(250, 300), Position = UDim2.new(1, -266, 1, -316),
    BackgroundTransparency = 1}, gui)
new("UIListLayout", {Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Bottom,
    SortOrder = Enum.SortOrder.LayoutOrder}, toastHolder)

local function notify(text)
    if Settings.quiet or (Settings.cfgHold or 0) > 0 then return end
    table.insert(Settings.notifyLog, 1, os.date("%H:%M:%S") .. "  " .. tostring(text))
    if #Settings.notifyLog > 20 then table.remove(Settings.notifyLog) end
    if not notifyEnabled then return end
    local toast = new("Frame", {Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = C.side,
        BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true}, toastHolder)
    corner(toast, 8)
    local st = stroke(toast, accent, 1, 1)
    local lbl = label(toast, {Size = UDim2.new(1, -20, 1, -4), Position = UDim2.fromOffset(12, 0),
        Text = text, TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left})
    local timer = new("Frame", {Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2),
        BackgroundColor3 = accent, BackgroundTransparency = 1, BorderSizePixel = 0}, toast)
    tween(toast, 0.2, {BackgroundTransparency = 0.05})
    tween(st, 0.2, {Transparency = 0.4})
    tween(lbl, 0.2, {TextTransparency = 0})
    tween(timer, 0.2, {BackgroundTransparency = 0})
    if Settings.anim then
        TweenService:Create(timer, TweenInfo.new(2.6, Enum.EasingStyle.Linear), {Size = UDim2.new(0, 0, 0, 2)}):Play()
    end
    task.delay(2.6, function()
        tween(toast, 0.25, {BackgroundTransparency = 1})
        tween(st, 0.25, {Transparency = 1})
        tween(lbl, 0.25, {TextTransparency = 1})
        tween(timer, 0.25, {BackgroundTransparency = 1})
        task.wait(0.3)
        toast:Destroy()
    end)
end

local baseGT = 0 

local main = new("CanvasGroup", {
    Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.fromOffset(WIN_W, WIN_H), BorderSizePixel = 0, GroupTransparency = 1,
})
bg(main, "BackgroundColor3", "window")
main.Visible = false
main.Parent = gui
if UIS.TouchEnabled then
    main.Size = UDim2.new(1, -16, 1, -72)
end
corner(main, 10, 0)
stroke(main, C.line, 1, 0.2)
local winScale = new("UIScale", {Scale = 0.94}, main)

local topLine = new("Frame", {Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0, ZIndex = 10}, main)
local topGrad = new("UIGradient", {}, topLine)
topLine.BackgroundColor3 = Color3.new(1, 1, 1)

local sidebar = new("Frame", {Size = UDim2.new(0, SIDE_W, 1, 0), BorderSizePixel = 0}, main)
bg(sidebar, "BackgroundColor3", "side")
new("Frame", {Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0),
    BackgroundColor3 = C.line, BackgroundTransparency = 0.3, BorderSizePixel = 0}, sidebar)

local brand = label(sidebar, {Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 80),
    Text = "KAWAN", TextSize = 24, Font = Enum.Font.GothamBlack})
local brandGrad = new("UIGradient", {}, brand)
local menuTag = label(sidebar, {Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 108),
    Text = "M E N U", TextSize = 11, Font = Enum.Font.GothamBold})
track(menuTag, "TextColor3")
makeBrasiliaLogo(sidebar, UIS.TouchEnabled and 92 or 130, UIS.TouchEnabled and 44 or 56, UDim2.new(0.5, 0, 0, 10))
do
    local sideDivider = new("Frame", {Size = UDim2.new(1, -28, 0, 1), Position = UDim2.fromOffset(14, 132),
        BackgroundColor3 = C.line, BackgroundTransparency = 0.2, BorderSizePixel = 0}, sidebar)
    new("UIGradient", {Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})}, sideDivider)
end

local function updateGradients()
    local dim = accent:Lerp(Color3.new(0, 0, 0), 0.8)
    topGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, dim),
        ColorSequenceKeypoint.new(0.5, accent),
        ColorSequenceKeypoint.new(1, dim),
    })
    brandGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
        ColorSequenceKeypoint.new(0.5, accent),
        ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
    })
end
table.insert(accentHooks, updateGradients)
updateGradients()

do
    local XM = Settings.xmas

    for _, n in ipairs({"KawanSnow", "KawanSnowTop"}) do
        local o = playerGui:FindFirstChild(n)
        if o then o:Destroy() end
    end

    local lights = new("Frame", {Name = "XmasLights", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        BorderSizePixel = 0, ZIndex = 45, Visible = XM.lights}, main)
    local bulbColors = {rgb(255, 70, 80), rgb(80, 230, 130), rgb(255, 205, 80), rgb(100, 170, 255)}
    local bulbs, N = {}, 28
    for i = 1, N do
        local x = (i - 0.5) / N * WIN_W
        local y = 1 + 3 * math.sin(math.pi * (((i - 1) % 4) + 0.5) / 4)
        local b = new("Frame", {Size = UDim2.fromOffset(5, 8), AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromOffset(x, y), BackgroundColor3 = bulbColors[(i - 1) % 4 + 1],
            BorderSizePixel = 0}, lights)
        new("UICorner", {CornerRadius = UDim.new(1, 0)}, b)
        bulbs[i] = b
    end

    local RED, WHITE = rgb(215, 40, 50), rgb(250, 250, 255)
    local hat = new("Frame", {Name = "SantaHat", Size = UDim2.fromOffset(46, 34), BackgroundTransparency = 1,
        Rotation = -12, ZIndex = 46, Visible = XM.hat}, main)
    local function part(size, pos, color, rot, radius)
        local f = new("Frame", {Size = size, Position = pos, BackgroundColor3 = color, BorderSizePixel = 0,
            Rotation = rot or 0}, hat)
        new("UICorner", {CornerRadius = UDim.new(0, radius)}, f)
        return f
    end
    part(UDim2.fromOffset(28, 22), UDim2.fromOffset(5, 6), RED, 0, 12)        
    part(UDim2.fromOffset(22, 10), UDim2.fromOffset(22, 4), RED, 30, 5)       
    part(UDim2.fromOffset(10, 10), UDim2.fromOffset(36, 9), WHITE, 0, 5)      
    part(UDim2.fromOffset(36, 9), UDim2.fromOffset(2, 23), WHITE, 0, 5)       

    local function placeHat()
        local w = brand.TextBounds.X
        if w <= 0 then w = 85 end
        hat.Position = UDim2.fromOffset(math.floor((SIDE_W - w) / 2) - 14, 61)
    end
    placeHat()
    brand:GetPropertyChangedSignal("TextBounds"):Connect(placeHat)

    local snowGui = new("ScreenGui", {Name = "KawanSnow", ResetOnSpawn = false, DisplayOrder = 49,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false}, playerGui)
    local field = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0}, snowGui)

    local topGui = new("ScreenGui", {Name = "KawanSnowTop", ResetOnSpawn = false, DisplayOrder = 51,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false}, playerGui)
    gui.Destroying:Connect(function()
        snowGui:Destroy()
        topGui:Destroy()
    end)

    local SNOW = rgb(244, 248, 255)
    local MAX_CRUST = 13
    local crustH = 0
    local crust = new("CanvasGroup", {Name = "SnowCrust", AnchorPoint = Vector2.new(0, 1),
        Size = UDim2.fromOffset(WIN_W, 40), BackgroundTransparency = 1, BorderSizePixel = 0}, topGui)
    local crustBase = new("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
        Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = SNOW, BorderSizePixel = 0}, crust)
    new("UICorner", {CornerRadius = UDim.new(0, 5)}, crustBase)
    local crustBumps, BN = {}, 44
    for i = 1, BN do
        local b = new("Frame", {BackgroundColor3 = SNOW, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new((i - 0.5) / BN, 0, 1, 0), Size = UDim2.fromOffset(0, 0)}, crust)
        new("UICorner", {CornerRadius = UDim.new(1, 0)}, b)
        crustBumps[i] = {gui = b, x = (i - 0.5) / BN, f = 0.9 + math.random() * 0.8}
    end
    local function setCrust(h)
        crustH = math.clamp(h, 0, MAX_CRUST)
        local baseH = crustH * 0.45
        crustBase.Size = UDim2.new(1, 0, 0, baseH)
        for _, bb in ipairs(crustBumps) do
            local d = crustH * bb.f
            bb.gui.Size = UDim2.fromOffset(d, d)
            bb.gui.Position = UDim2.new(bb.x, 0, 1, -baseH)
        end
    end

    local function screenSize()
        local fs = field.AbsoluteSize
        if fs.X > 0 and fs.Y > 0 then return fs.X, fs.Y end
        local cam = workspace.CurrentCamera
        local v = cam and cam.ViewportSize or Vector2.new(1280, 720)
        return v.X, v.Y
    end

    local clumps = {}
    local function dropSnow(mp, ms)
        local h = crustH
        setCrust(0)
        if not Settings.anim then return end
        local count = 18
        for i = 1, count do
            local size = math.max(5, h * (0.8 + math.random()))
            local g = new("Frame", {BackgroundColor3 = SNOW, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromOffset(size, size * (0.7 + math.random() * 0.5))}, topGui)
            new("UICorner", {CornerRadius = UDim.new(0, math.floor(size / 2))}, g)
            local y = mp.Y + 3 - h * 0.6
            table.insert(clumps, {
                gui = g, x = mp.X + (i - 0.5) / count * ms.X + (math.random() - 0.5) * 10, y = y, y0 = y,
                vx = (math.random() - 0.5) * 60, vy = math.random() * 40,
                rot = (math.random() - 0.5) * 260, delay = math.random() * 0.2,
            })
        end
    end
    local function clearClumps()
        for _, c in ipairs(clumps) do c.gui:Destroy() end
        table.clear(clumps)
    end
    local lastPos = main.Position
    local movedAcc, lastMove = 0, -10

    local flakes = {}

    -- Floco = cruz de 3 braços arredondados a 60° um do outro (silhueta de estrela de 6 pontas),
    -- em vez de um círculo cheio — assim não parece mais uma bolinha.
    local function makeFlakeGui(parent)
        local holder = new("Frame", {BackgroundTransparency = 1, BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5)}, parent)
        local arms = {}
        for a = 1, 3 do
            local arm = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
                Rotation = (a - 1) * 60}, holder)
            new("UICorner", {CornerRadius = UDim.new(1, 0)}, arm)
            arms[a] = arm
        end
        return holder, arms
    end

    local function resetFlake(f, w, h, above, mx, mw)
        local size = math.max(2, math.floor(math.random(3, 7) * Settings.snowSize + 0.5))
        f.x = math.random() * w
        f.y = above and -math.random() * h or math.random() * h
        f.speed = 16 + size * 9 + math.random(0, 14)
        f.sway = math.random(5, 16)
        f.phase = math.random() * 6.28
        f.lander = mw ~= nil and mw > 0 and f.x >= mx and f.x <= mx + mw and math.random() < 0.6
        f.rotSpeed = (math.random() - 0.5) * 70
        f.gui.Rotation = math.random(0, 359)
        local len = size * 2.1
        local thick = math.max(1, math.floor(size * 0.32 + 0.5))
        local trans = math.clamp(0.03 + (6 - size) * 0.08, 0, 0.9)
        f.gui.Size = UDim2.fromOffset(len, len)
        for _, arm in ipairs(f.arms) do
            arm.Size = UDim2.fromOffset(len, thick)
            arm.BackgroundTransparency = trans
            arm.BackgroundColor3 = Settings.snowColor
        end
    end
    local w0, h0 = screenSize()
    for i = 1, 90 do
        local g, arms = makeFlakeGui(field)
        local f = {gui = g, arms = arms}
        resetFlake(f, w0, h0, false)
        flakes[i] = f
    end

    Settings.xmasRestart = function()
        setCrust(0)
        local w, h = screenSize()
        local mp, ms = main.AbsolutePosition, main.AbsoluteSize
        for _, f in ipairs(flakes) do resetFlake(f, w, h, true, mp.X, ms.X) end
    end

    Settings.snowRefresh = function()
        local w, h = screenSize()
        for _, f in ipairs(flakes) do resetFlake(f, w, h, false) end
    end
    Settings.setBulbs = function(cols)
        for i, b in ipairs(bulbs) do b.BackgroundColor3 = cols[(i - 1) % #cols + 1] end
    end

    function Settings.xmasApply()
        lights.Visible = XM.lights
        hat.Visible = XM.hat
    end

    RunService.Heartbeat:Connect(function(dt)
        local t = os.clock()
        dt = math.min(dt, 0.1)
        local vis = main.Visible
        if vis then
            if XM.lights then
                for i, b in ipairs(bulbs) do
                    b.BackgroundTransparency = 0.45 + 0.4 * math.sin(t * 3 + i * 1.3)
                end
            end
            if XM.hat then hat.Rotation = -12 + math.sin(t * 2) * 3 end
        end

        local cp = main.Position
        local ddx, ddy = cp.X.Offset - lastPos.X.Offset, cp.Y.Offset - lastPos.Y.Offset
        local moved = math.sqrt(ddx * ddx + ddy * ddy)
        lastPos = cp
        if moved > 0.01 then
            if t - lastMove > 0.3 then movedAcc = 0 end
            movedAcc += moved
            lastMove = t
        end

        local snowOn = vis and XM.snow
        snowGui.Enabled = snowOn
        topGui.Enabled = snowOn
        if not snowOn then
            if #clumps > 0 then clearClumps() end
            return
        end

        local mp, ms = main.AbsolutePosition, main.AbsoluteSize
        if moved > 0.01 and crustH > 1.5 and movedAcc > 4 then dropSnow(mp, ms) end
        crust.Position = UDim2.fromOffset(mp.X, mp.Y + 3)
        crust.Size = UDim2.fromOffset(ms.X, 40)
        crust.GroupTransparency = main.GroupTransparency

        for i = #clumps, 1, -1 do
            local c = clumps[i]
            if c.delay > 0 then
                c.delay -= dt
            else
                c.vy += 1100 * dt
                c.y += c.vy * dt
                c.x += c.vx * dt
                c.gui.Rotation += c.rot * dt
                c.gui.BackgroundTransparency = math.clamp((c.y - c.y0 - 120) / 250, 0, 1)
            end
            c.gui.Position = UDim2.fromOffset(c.x, c.y)
            if c.y - c.y0 > 400 then
                c.gui:Destroy()
                table.remove(clumps, i)
            end
        end
        if not Settings.anim then return end

        local still = (t - lastMove) > 0.6
        local w, h = screenSize()
        local landY = mp.Y - crustH * 0.9
        local grow = still and dt * 0.5 * Settings.speed or 0
        for fi, f in ipairs(flakes) do
            local on = fi <= Settings.snowCount
            if f.gui.Visible ~= on then f.gui.Visible = on end
            if not on then continue end
            f.y += f.speed * dt * Settings.speed
            f.x += Settings.wind * dt
            if f.x > w + 12 then f.x = -10 elseif f.x < -12 then f.x = w + 10 end
            if f.lander and f.y >= landY and f.x >= mp.X and f.x <= mp.X + ms.X then
                if still then grow += 0.2 end
                resetFlake(f, w, h, true, mp.X, ms.X)
            elseif f.y > h + 6 then
                resetFlake(f, w, h, true, mp.X, ms.X)
                f.y = -4
            end
            f.gui.Position = UDim2.fromOffset(f.x + math.sin(t * 0.8 + f.phase) * f.sway, f.y)
            f.gui.Rotation += f.rotSpeed * dt * Settings.speed
        end
        if grow > 0 and crustH < MAX_CRUST then setCrust(crustH + grow) end
    end)
end

local sidebarList = new("ScrollingFrame", {Size = UDim2.new(1, 0, 1, -210), Position = UDim2.fromOffset(0, 138),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y}, sidebar)
new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, sidebarList)
new("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, sidebarList)

local profile = new("Frame", {Size = UDim2.new(1, 0, 0, 58), Position = UDim2.new(0, 0, 1, -58),
    BackgroundTransparency = 1}, sidebar)
new("Frame", {Size = UDim2.new(1, -24, 0, 1), Position = UDim2.fromOffset(12, 0),
    BackgroundColor3 = C.line, BackgroundTransparency = 0.4, BorderSizePixel = 0}, profile)
local avatar = new("ImageLabel", {Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(14, 14),
    BorderSizePixel = 0}, profile)
bg(avatar, "BackgroundColor3", "card")
corner(avatar, 17)
local avatarRing = stroke(avatar, accent, 1.5, 0.3)
track(avatarRing, "Color")
task.spawn(function()
    local ok, img = pcall(function()
        return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
    end)
    if ok then avatar.Image = img end
end)
local profileName = label(profile, {Size = UDim2.new(1, -60, 0, 16), Position = UDim2.fromOffset(56, 15), Text = player.DisplayName,
    TextSize = 12, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd})
local crown = label(profile, {Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(34, 4),
    Text = "👑", TextSize = 14, Visible = false, ZIndex = 3})
local statusTag = label(profile, {Size = UDim2.new(1, -60, 0, 14), Position = UDim2.fromOffset(56, 31),
    Text = "Sessão ativa", TextSize = 11, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left})
track(statusTag, "TextColor3")
local function updateProfileLicense(record)
    if record.admin then
        statusTag.Text = "👑 Dono • Vitalício"
    elseif record.tier == "MEMBRO" and not record.expiresAt then
        statusTag.Text = "♾️ Membro • Vitalício"
    elseif record.expiresAt and (record.expiresAt - os.time()) > 100 * 365 * 86400 then
        statusTag.Text = "♾️ Vitalício"
    else
        local ok, d = pcall(os.date, "%d/%m/%Y", record.expiresAt)
        statusTag.Text = ok and ("📅 Vence: " .. d) or "✅ Key ativa"
    end
end

local topBar = new("Frame", {Size = UDim2.new(1, -SIDE_W, 0, TOP_H), Position = UDim2.fromOffset(SIDE_W, 0),
    BackgroundTransparency = 1}, main)
new("Frame", {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1),
    BackgroundColor3 = C.line, BackgroundTransparency = 0.4, BorderSizePixel = 0}, topBar)

local closeBtn = new("TextButton", {Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -36, 0.5, -13),
    Text = "×", TextColor3 = C.muted, TextSize = 16, Font = Enum.Font.GothamBold, AutoButtonColor = false,
    BorderSizePixel = 0, ZIndex = 5}, topBar)
bg(closeBtn, "BackgroundColor3", "card")
corner(closeBtn, 9)
closeBtn.MouseEnter:Connect(function()
    tween(closeBtn, 0.12, {TextColor3 = Color3.fromRGB(255, 110, 120), Rotation = 90})
end)
closeBtn.MouseLeave:Connect(function()
    tween(closeBtn, 0.12, {TextColor3 = C.muted, Rotation = 0})
end)

local BANNER_H = UIS.TouchEnabled and 0 or 62
local content = new("Frame", {Size = UDim2.new(1, -SIDE_W, 1, -(TOP_H + BANNER_H)), Position = UDim2.fromOffset(SIDE_W, TOP_H + BANNER_H),
    BackgroundTransparency = 1}, main)

local banner = new("Frame", {Name = "Welcome", Position = UDim2.fromOffset(SIDE_W + 14, TOP_H + 8),
    Size = UDim2.new(1, -SIDE_W - 28, 0, math.max(BANNER_H - 12, 0)), BorderSizePixel = 0,
    ClipsDescendants = true, Visible = BANNER_H > 0}, main)
bg(banner, "BackgroundColor3", "card")
corner(banner, 10)
do
    local glow = new("Frame", {Size = UDim2.fromScale(0.6, 1), Position = UDim2.fromScale(0.4, 0),
        BackgroundColor3 = rgb(200, 45, 60), BorderSizePixel = 0}, banner)
    corner(glow, 10)
    new("UIGradient", {Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.72)})}, glow)
    track(new("Frame", {Size = UDim2.new(0, 3, 1, 0), BorderSizePixel = 0}, banner), "BackgroundColor3")
    local welcomeTitle = label(banner, {Size = UDim2.new(1, -130, 0, 24), Position = UDim2.fromOffset(16, 8), Text = "",
        TextSize = 16, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, RichText = true})
    label(banner, {Size = UDim2.new(1, -130, 0, 16), Position = UDim2.fromOffset(16, 31),
        Text = "Aproveite sua experiência com o Kawan Menu • Feliz Natal!", TextColor3 = C.muted, TextSize = 11,
        Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd})
    for i, ch in ipairs({"❄", "✦", "❄"}) do
        label(banner, {Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, -34 - (i - 1) * 30, 0.5, -12),
            Text = ch, TextSize = 20 - i * 2, TextColor3 = rgb(235, 244, 255), TextTransparency = 0.3})
    end
    local safeName = tostring(player.DisplayName):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
    local function paintWelcome()
        welcomeTitle.Text = 'Bem-vindo de volta, <font color="#' .. accent:ToHex() .. '">' .. safeName .. '</font>!'
    end
    table.insert(accentHooks, paintWelcome)
    paintWelcome()
end

local function updateMobileWindow()
    if UIS.TouchEnabled then
        main.Size = UDim2.new(1, -16, 1, -72)
        SIDE_W = 112
    else
        main.Size = UDim2.fromOffset(WIN_W, WIN_H)
        SIDE_W = 172
    end
    sidebar.Size = UDim2.new(0, SIDE_W, 1, 0)
    topBar.Position = UDim2.fromOffset(SIDE_W, 0)
    topBar.Size = UDim2.new(1, -SIDE_W, 0, TOP_H)
    content.Position = UDim2.fromOffset(SIDE_W, TOP_H + BANNER_H)
    content.Size = UDim2.new(1, -SIDE_W, 1, -(TOP_H + BANNER_H))
    banner.Position = UDim2.fromOffset(SIDE_W + 14, TOP_H + 8)
    banner.Size = UDim2.new(1, -SIDE_W - 28, 0, math.max(BANNER_H - 12, 0))
    refreshScale()
end
updateMobileWindow()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateMobileWindow)
end

do
    local dragging, dragStart, startPos
    local function begin(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, startPos = true, input.Position, main.Position
        end
    end
    topBar.InputBegan:Connect(begin)
    sidebar.InputBegan:Connect(begin)
    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = (input.Position - dragStart) / uiScale.Scale
            main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

do
    local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
    local minimized = false
    local BUBBLE_PX = 52                       

    local bs = isMobile and 32 or 26
    closeBtn.Size = UDim2.fromOffset(bs, bs)
    closeBtn.Position = UDim2.new(1, -(bs + 10), 0.5, -bs / 2)

    local minBtn = new("TextButton", {
        Name = "MinBtn", Size = UDim2.fromOffset(bs, bs),
        Position = UDim2.new(1, -(bs * 2 + 16), 0.5, -bs / 2),
        Text = "−", TextColor3 = C.muted, TextSize = 18, Font = Enum.Font.GothamBold,
        AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 5,
    }, topBar)
    bg(minBtn, "BackgroundColor3", "card")
    corner(minBtn, 9)
    minBtn.MouseEnter:Connect(function() tween(minBtn, 0.12, {TextColor3 = accent}) end)
    minBtn.MouseLeave:Connect(function() tween(minBtn, 0.12, {TextColor3 = C.muted}) end)

    local reserve = bs * 2 + 26
    topBar.ChildAdded:Connect(function(c)
        if c:IsA("Frame") and c.Size.X.Offset == -50 then
            c.Size = UDim2.new(1, -reserve, 1, 0)
        end
    end)

    local bubble = new("TextButton", {
        Name = "KawanBubble", Position = UDim2.fromOffset(14, 120),
        Text = "K", Font = Enum.Font.GothamBlack, AutoButtonColor = false,
        BorderSizePixel = 0, Visible = false, ZIndex = 60,
    }, gui)
    bg(bubble, "BackgroundColor3", "window")
    track(bubble, "TextColor3")
    track(stroke(bubble, accent, 2, 0.1), "Color")
    new("UICorner", {CornerRadius = UDim.new(1, 0)}, bubble)

    local function fitBubble()
        local s = math.max(uiScale.Scale, 0.05)
        local px = BUBBLE_PX / s
        bubble.Size = UDim2.fromOffset(px, px)
        bubble.TextSize = math.clamp(22 / s, 14, 80)
    end
    uiScale:GetPropertyChangedSignal("Scale"):Connect(fitBubble)
    fitBubble()

    local function clampBubble()
        local s = math.max(uiScale.Scale, 0.05)
        local vs = gui.AbsoluteSize / s
        local sz = BUBBLE_PX / s
        local p = bubble.Position
        bubble.Position = UDim2.fromOffset(
            math.clamp(p.X.Offset, 4, math.max(4, vs.X - sz - 4)),
            math.clamp(p.Y.Offset, 4, math.max(4, vs.Y - sz - 4)))
    end

    local function updateBubble()
        bubble.Visible = unlocked and not main.Visible and (minimized or isMobile)
        if bubble.Visible then clampBubble() end
    end

    local function minimize()
        if not main.Visible or minimized then return end
        minimized = true
        playClick()
        tween(main, 0.2, {GroupTransparency = 1})
        tween(winScale, 0.2, {Scale = 0.9})
        task.delay(Settings.anim and (0.22 / Settings.speed) or 0, function()
            if minimized then main.Visible = false end
            updateBubble()
        end)
    end

    local function restore()
        if main.Visible then return end
        playClick()
        minimized = false
        main.Position = UDim2.new(0.5, 0, 0.5, 0)
        winScale.Scale = 0.94
        main.GroupTransparency = 1
        main.Visible = true
        if Settings.xmasRestart then pcall(Settings.xmasRestart) end
        tween(main, 0.25, {GroupTransparency = baseGT})
        tween(winScale, 0.25, {Scale = 1}, Enum.EasingStyle.Back)
        updateBubble()
    end

    minBtn.Activated:Connect(minimize)

    main:GetPropertyChangedSignal("Visible"):Connect(function()
        if main.Visible then minimized = false end
        updateBubble()
    end)
    updateBubble()

    local dragging, moved, startIn, startPos = false, false, nil, nil
    bubble.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging, moved = true, false
            startIn, startPos = input.Position, bubble.Position
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            local d = (input.Position - startIn) / math.max(uiScale.Scale, 0.05)
            if d.Magnitude > 6 then moved = true end
            if moved then
                bubble.Position = UDim2.fromOffset(startPos.X.Offset + d.X, startPos.Y.Offset + d.Y)
            end
        end
    end)
    UIS.InputEnded:Connect(function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
            if moved then clampBubble() else restore() end
        end
    end)
end

local pages, activePage = {}, nil

local function selectSub(page, sub, force)
    for _, s in ipairs(page.subs) do
        local on = (s == sub)
        if on then
            if force or not s.body.Visible then
                s.body.GroupTransparency = 1
                s.body.Position = UDim2.fromOffset(0, 16)
                s.body.Visible = true
                tween(s.body, 0.26, {GroupTransparency = 0, Position = UDim2.fromOffset(0, 0)})
            end
        else
            s.body.Visible = false
        end
        s.indicator.Visible = on
        tween(s.button, 0.15, {TextColor3 = on and C.text or C.muted})
    end
    page.activeSub = sub
end

local function selectPage(page)
    if activePage == page then return end
    for _, p in ipairs(pages) do
        local on = (p == page)
        p.bar.Visible = on
        p.body.Visible = on
        tween(p.item, 0.18, {BackgroundTransparency = on and 0.78 or 1})
        tween(p.text, 0.18, {TextColor3 = on and C.text or C.muted})
        tween(p.icon, 0.18, {TextColor3 = on and accent or C.muted, TextTransparency = on and 0 or 0.4})
        tween(p.indicator, 0.22, {Size = UDim2.new(0, 3, 0, on and 20 or 0)}, Enum.EasingStyle.Back)
    end
    activePage = page
    selectSub(page, page.activeSub or page.subs[1], true)
end
table.insert(accentHooks, function()
    if activePage then activePage.icon.TextColor3 = accent end
end)

local keybindEntries = {}
local waitingForKeybind = nil

-- ===== Persistência de opções (toggles, sliders, dropdowns, textos e keybinds) =====
Settings.cfgItems = {}
Settings.cfgKeys = {}
Settings.autoOpts = true
Settings.cfgRegister = function(cardTitle, text, item)
    local key = tostring(cardTitle) .. "|" .. tostring(text)
    local n = (Settings.cfgKeys[key] or 0) + 1
    Settings.cfgKeys[key] = n
    if n > 1 then key = key .. "#" .. n end
    item.key = key
    table.insert(Settings.cfgItems, item)
    -- opção criada depois do carregamento inicial: aplica o valor salvo assim que ela existe
    if Settings.cfgReady and Settings.autoOpts and Settings.savedOpts and Settings.savedOpts[key] ~= nil then
        task.defer(Settings.applyOne, item)
    end
end
Settings.cfgDirty = function()
    if not Settings.cfgReady or Settings.cfgLoading or not Settings.autoOpts or Settings.cfgQueued
        or (Settings.cfgHold or 0) > 0 then return end
    Settings.cfgQueued = true
    task.delay(1.5, function()
        Settings.cfgQueued = false
        if Settings.doSave then Settings.doSave() end
    end)
end
Settings.collectOptions = function()
    local out = {}
    for k, v in pairs(Settings.savedOpts or {}) do out[k] = v end -- mantém o que ainda não foi criado
    for _, item in ipairs(Settings.cfgItems) do
        if not item.skip then
            local entry = {}
            if not item.noValue then entry.v = item.get() end
            if item.keyEntry and item.keyEntry.key then entry.k = item.keyEntry.key.Name end
            out[item.key] = entry
        end
    end
    return out
end
Settings.applyOne = function(item)
    local saved = Settings.savedOpts and Settings.savedOpts[item.key]
    if type(saved) ~= "table" or item.skip then return end
    -- noclip nunca volta ligado ao abrir o menu (era isso que causava kick ao entrar)
    if item.kind == "toggle" then
        local k = string.lower(tostring(item.key or ""))
        if string.find(k, "noclip", 1, true) or string.find(k, "atravessar paredes", 1, true) then return end
    end
    pcall(function()
        if item.kind == "toggle" and item.keyEntry then
            local kc
            if saved.k then
                local ok, found = pcall(function() return Enum.KeyCode[saved.k] end)
                if ok then kc = found end
            end
            if kc and kc ~= Settings.toggleKey then
                item.keyEntry.key = kc
                item.keyEntry.button.Text = kc.Name
            elseif not saved.k then
                item.keyEntry.key = nil
                item.keyEntry.button.Text = "—"
            end
        end
        if saved.v ~= nil then item.set(saved.v) end
    end)
end
Settings.applyOptions = function(opts)
    Settings.savedOpts = opts
    Settings.cfgLoading = true
    Settings.quiet = true
    local n = 0
    for _, item in ipairs(Settings.cfgItems) do
        Settings.applyOne(item)
        n += 1
        if n % 6 == 0 then task.wait() end
    end
    task.wait(0.5)
    Settings.quiet = false
    Settings.cfgLoading = false
end

local function newCategory(name)
    local l = label(sidebarList, {Size = UDim2.new(1, 0, 0, 26), Text = "  " .. string.upper(name), TextColor3 = C.muted,
        TextSize = 10, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left})
    return l
end

local function newPage(name, icon)
    local item = new("TextButton", {Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Text = "",
        AutoButtonColor = false, BorderSizePixel = 0}, sidebarList)
    track(item, "BackgroundColor3")
    corner(item, 9)
    ripple(item)
    local ind = new("Frame", {Size = UDim2.new(0, 3, 0, 0), Position = UDim2.new(0, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5), BorderSizePixel = 0}, item)
    track(ind, "BackgroundColor3")
    local ic = label(item, {Size = UDim2.fromOffset(20, 36), Position = UDim2.fromOffset(10, 0), Text = "◆",
        TextColor3 = C.muted, TextSize = 9, Font = Enum.Font.GothamBold})
    local tx = label(item, {Size = UDim2.new(1, -40, 1, 0), Position = UDim2.fromOffset(36, 0), Text = name,
        TextColor3 = C.muted, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left})

    local bar = new("Frame", {Size = UDim2.new(1, -50, 1, 0), BackgroundTransparency = 1, Visible = false}, topBar)
    new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
        VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder}, bar)
    new("UIPadding", {PaddingLeft = UDim.new(0, 14)}, bar)
    local body = new("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false,
        ClipsDescendants = true}, content)

    local page = {item = item, text = tx, icon = ic, indicator = ind, bar = bar, body = body, subs = {}}
    table.insert(pages, page)
    item.Activated:Connect(function() playClick() selectPage(page) end)
    item.MouseEnter:Connect(function()
        tween(ic, 0.15, {Position = UDim2.fromOffset(14, 0)})
        if activePage ~= page then
            tween(item, 0.12, {BackgroundTransparency = 0.94})
            tween(tx, 0.12, {TextColor3 = C.text})
        end
    end)
    item.MouseLeave:Connect(function()
        tween(ic, 0.15, {Position = UDim2.fromOffset(10, 0)})
        if activePage ~= page then
            tween(item, 0.12, {BackgroundTransparency = 1})
            tween(tx, 0.12, {TextColor3 = C.muted})
        end
    end)

    function page:SubTab(subName)
        local btn = new("TextButton", {Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1, Text = subName, TextColor3 = C.muted, TextSize = 12,
            Font = Enum.Font.GothamMedium, AutoButtonColor = false, BorderSizePixel = 0}, bar)
        new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8)}, btn)
        local sind = new("Frame", {Size = UDim2.new(0, 2, 0, 14), Position = UDim2.new(0, 0, 0.5, -7),
            BorderSizePixel = 0, Visible = false}, btn)
        track(sind, "BackgroundColor3")
        btn.MouseEnter:Connect(function()
            if page.activeSub and page.activeSub.button ~= btn then tween(btn, 0.12, {TextColor3 = C.text}) end
        end)
        btn.MouseLeave:Connect(function()
            if page.activeSub and page.activeSub.button ~= btn then tween(btn, 0.12, {TextColor3 = C.muted}) end
        end)

        local wrap = new("CanvasGroup", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
            Visible = false}, body)
        local scroll = new("ScrollingFrame", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
            BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y}, wrap)
        track(scroll, "ScrollBarImageColor3")
        new("UIPadding", {PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14),
            PaddingRight = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14)}, scroll)

        local cols = {}
        local mobileLayout = UIS.TouchEnabled
        local columnCount = mobileLayout and 1 or 2
        for i = 1, columnCount do
            local col = new("Frame", {Size = mobileLayout and UDim2.new(1, 0, 0, 0) or UDim2.new(0.5, -6, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Position = mobileLayout and UDim2.fromOffset(0, 0) or UDim2.new(i == 1 and 0 or 0.5, i == 1 and 0 or 6, 0, 0),
                BackgroundTransparency = 1}, scroll)
            new("UIListLayout", {Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder}, col)
            cols[i] = col
        end

        local sub = {button = btn, body = wrap, indicator = sind}
        table.insert(self.subs, sub)
        btn.Activated:Connect(function()
            if page.activeSub == sub then return end
            playClick()
            selectSub(page, sub, true)
        end)

        local nextCol = 1
        function sub:Card(title, icon, colIndex)
            local col
            if mobileLayout then
                col = cols[1]
            else
                col = cols[colIndex or nextCol]
                nextCol = nextCol % 2 + 1
            end
            local card = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BorderSizePixel = 0}, col)
            bg(card, "BackgroundColor3", "card")
            corner(card, 8, -2)
            local cardStroke = stroke(card, C.line, 1, 0.55)
            new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, card)
            new("UIPadding", {PaddingBottom = UDim.new(0, 6)}, card)
            card.MouseEnter:Connect(function()
                tween(cardStroke, 0.18, {Color = accent, Transparency = 0.3})
            end)
            card.MouseLeave:Connect(function()
                tween(cardStroke, 0.18, {Color = C.line, Transparency = 0.55})
            end)

            local head = new("Frame", {Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1}, card)
            local hic = label(head, {Size = UDim2.fromOffset(20, 36), Position = UDim2.fromOffset(12, 0),
                Text = icon or "◆", TextSize = 13, Font = Enum.Font.GothamBold})
            track(hic, "TextColor3")
            label(head, {Size = UDim2.new(1, -44, 1, 0), Position = UDim2.fromOffset(34, 0), Text = title,
                TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left})

            local function row(h)
                local r = new("Frame", {Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = Color3.new(1, 1, 1),
                    BackgroundTransparency = 1, BorderSizePixel = 0}, card)
                r.MouseEnter:Connect(function() tween(r, 0.1, {BackgroundTransparency = 0.96}) end)
                r.MouseLeave:Connect(function() tween(r, 0.1, {BackgroundTransparency = 1}) end)
                return r
            end

            local api = {}

            function api:Toggle(text, default, callback)
                local r = row(32)
                label(r, {Size = UDim2.new(1, -116, 1, 0), Position = UDim2.fromOffset(12, 0), Text = text,
                    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd})
                local keyBtn = new("TextButton", {Size = UDim2.fromOffset(38, 20), Position = UDim2.new(1, -91, 0.5, -10),
                    BackgroundColor3 = C.inset, Text = "—", TextColor3 = C.text, TextSize = 10,
                    Font = Enum.Font.GothamBold, AutoButtonColor = false, BorderSizePixel = 0}, r)
                corner(keyBtn, 5)
                stroke(keyBtn, accent, 1, 0.25)
                local pill = new("TextButton", {Size = UDim2.fromOffset(34, 18), Position = UDim2.new(1, -46, 0.5, -9),
                    Text = "", AutoButtonColor = false, BorderSizePixel = 0}, r)
                corner(pill, 9)
                local knob = new("Frame", {Size = UDim2.fromOffset(12, 12), BackgroundColor3 = C.text,
                    BorderSizePixel = 0}, pill)
                corner(knob, 6)
                table.insert(accentRefs, {inst = pill, prop = "BackgroundColor3"})
                local state = default and true or false
                local function render(animate)
                    pill:SetAttribute("Off", not state)
                    local col = state and accent or C.off
                    local pos = state and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6)
                    if animate then
                        tween(pill, 0.18, {BackgroundColor3 = col})
                        tween(knob, 0.22, {Position = pos}, Enum.EasingStyle.Back)
                    else
                        pill.BackgroundColor3 = col
                        knob.Position = pos
                    end
                end
                render(false)
                local function set(v, silent)
                    state = v and true or false
                    render(true)
                    if not silent then Settings.cfgDirty() end
                    if not silent and callback then task.spawn(callback, state) end
                end
                local keyEntry = {key = nil, button = keyBtn, getState = function() return state end,
                    setState = function(v) set(v, false) end, label = text}
                table.insert(keybindEntries, keyEntry)
                Settings.cfgRegister(title, text, {kind = "toggle", keyEntry = keyEntry,
                    get = function() return state end,
                    set = function(v) if type(v) == "boolean" and v ~= state then set(v, false) end end})
                keyBtn.Activated:Connect(function()
                    playClick()
                    if UIS.TouchEnabled and not UIS.KeyboardEnabled then
                        notify("Atalho de teclado disponível somente no PC; use o botão da função")
                        return
                    end
                    waitingForKeybind = keyEntry
                    keyBtn.Text = "..."
                    notify("Pressione a tecla desejada • Backspace remove • Esc cancela")
                end)
                pill.Activated:Connect(function() playClick() set(not state) end)
                pill.MouseButton1Down:Connect(function() tween(knob, 0.08, {Size = UDim2.fromOffset(16, 12)}) end)
                pill.MouseButton1Up:Connect(function() tween(knob, 0.12, {Size = UDim2.fromOffset(12, 12)}) end)
                if state then task.spawn(callback, state) end
                return {Set = function(_, v) set(v, true) end}
            end

            function api:Slider(text, min, max, default, callback)
                local r = row(54)
                local value = default
                local step = math.max(1, math.floor((max - min) / 50))

                local function stepBtn(txt, x)
                    local b = new("TextButton", {Size = UDim2.fromOffset(18, 18), Position = x,
                        BackgroundTransparency = 1, Text = txt, TextColor3 = C.muted, TextSize = 15,
                        Font = Enum.Font.GothamBold, AutoButtonColor = false}, r)
                    b.MouseEnter:Connect(function() tween(b, 0.1, {TextColor3 = accent}) end)
                    b.MouseLeave:Connect(function() tween(b, 0.1, {TextColor3 = C.muted}) end)
                    return b
                end
                local minus = stepBtn("−", UDim2.fromOffset(10, 8))
                label(r, {Size = UDim2.new(1, -110, 0, 18), Position = UDim2.fromOffset(30, 8), Text = text,
                    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd})
                local plus = stepBtn("+", UDim2.new(1, -72, 0, 8))
                local box = new("TextLabel", {Size = UDim2.fromOffset(40, 18), Position = UDim2.new(1, -52, 0, 8),
                    TextColor3 = C.muted, TextSize = 11, Font = Enum.Font.GothamMedium, BorderSizePixel = 0}, r)
                bg(box, "BackgroundColor3", "inset")
                corner(box, 4)
                local bar = new("Frame", {Size = UDim2.new(1, -24, 0, 5), Position = UDim2.new(0, 12, 0, 36),
                    BackgroundColor3 = C.off, BorderSizePixel = 0}, r)
                corner(bar, 3)
                local fill = new("Frame", {Size = UDim2.new(0, 0, 1, 0), BorderSizePixel = 0}, bar)
                corner(fill, 3)
                track(fill, "BackgroundColor3")
                local handle = new("Frame", {Size = UDim2.fromOffset(10, 10), AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = C.text, BorderSizePixel = 0}, fill)
                corner(handle, 5)

                local function render(animate)
                    local size = UDim2.new((value - min) / (max - min), 0, 1, 0)
                    if animate then tween(fill, 0.1, {Size = size}) else fill.Size = size end
                    box.Text = tostring(value)
                end
                local function setValue(v)
                    v = math.clamp(math.floor(v + 0.5), min, max)
                    if v ~= value then
                        value = v
                        render(true)
                        callback(value)
                        Settings.cfgDirty()
                    end
                end
                render(false)
                Settings.cfgRegister(title, text, {kind = "slider", get = function() return value end,
                    set = function(v) if tonumber(v) then setValue(tonumber(v)) end end})
                minus.Activated:Connect(function() playClick() setValue(value - step) end)
                plus.Activated:Connect(function() playClick() setValue(value + step) end)

                local dragging = false
                local function fromX(x)
                    setValue(min + math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1) * (max - min))
                end
                local hit = new("TextButton", {Size = UDim2.new(1, -16, 0, 20), Position = UDim2.new(0, 8, 0, 29),
                    BackgroundTransparency = 1, Text = ""}, r)
                hit.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = true
                        tween(handle, 0.12, {Size = UDim2.fromOffset(14, 14)}, Enum.EasingStyle.Back)
                        fromX(input.Position.X)
                    end
                end)
                hit.MouseEnter:Connect(function() tween(handle, 0.12, {Size = UDim2.fromOffset(13, 13)}) end)
                hit.MouseLeave:Connect(function()
                    if not dragging then tween(handle, 0.12, {Size = UDim2.fromOffset(10, 10)}) end
                end)
                UIS.InputChanged:Connect(function(input)
                    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                        fromX(input.Position.X)
                    end
                end)
                UIS.InputEnded:Connect(function(input)
                    if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
                        dragging = false
                        tween(handle, 0.14, {Size = UDim2.fromOffset(10, 10)})
                    end
                end)
                return {Set = function(_, v)
                    value = math.clamp(math.floor(v + 0.5), min, max)
                    render(true)
                end}
            end

            function api:Dropdown(text, options, startIndex, callback)
                local r = row(58)
                label(r, {Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(12, 6), Text = text,
                    TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Left})
                local index = startIndex or 1
                local box = new("TextButton", {Size = UDim2.new(1, -24, 0, 26), Position = UDim2.fromOffset(12, 26),
                    Text = "", AutoButtonColor = false, BorderSizePixel = 0}, r)
                bg(box, "BackgroundColor3", "inset")
                corner(box, 6)
                ripple(box)
                local bs = stroke(box, C.line, 1, 0.4)
                local val = label(box, {Size = UDim2.new(1, -30, 1, 0), Position = UDim2.fromOffset(10, 0),
                    Text = options[index], TextXAlignment = Enum.TextXAlignment.Left})
                local chev = label(box, {Size = UDim2.fromOffset(20, 26), Position = UDim2.new(1, -24, 0, 0),
                    Text = "⌄", TextColor3 = C.muted, TextSize = 14, Font = Enum.Font.GothamBold})
                box.MouseEnter:Connect(function() tween(bs, 0.12, {Color = accent, Transparency = 0.2}) end)
                box.MouseLeave:Connect(function() tween(bs, 0.12, {Color = C.line, Transparency = 0.4}) end)
                local item = {kind = "dropdown", get = function() return index end,
                    set = function(i)
                        i = math.clamp(math.floor(tonumber(i) or index), 1, #options)
                        if i ~= index then
                            index = i
                            val.Text = options[index]
                            callback(options[index], index)
                        end
                    end}
                if #options >= 2 then Settings.cfgRegister(title, text, item) end
                box.Activated:Connect(function()
                    playClick()
                    index = index % #options + 1
                    val.Text = options[index]
                    chev.Rotation = 0
                    tween(chev, 0.25, {Rotation = 360}, Enum.EasingStyle.Back)
                    callback(options[index], index)
                    Settings.cfgDirty()
                end)
                return {
                    Set = function(_, i)
                        if #options == 0 then return end
                        index = math.clamp(i, 1, #options)
                        val.Text = options[index]
                    end,
                    SetOptions = function(_, newOptions, newIndex)
                        item.skip = true
                        options = (type(newOptions) == "table" and #newOptions > 0) and newOptions or {"Nenhum veículo listado"}
                        index = math.clamp(tonumber(newIndex) or 1, 1, #options)
                        val.Text = options[index]
                    end
                }
            end

            function api:Button(text, buttonText, callback)
                local r = row(34)
                label(r, {Size = UDim2.new(1, -100, 1, 0), Position = UDim2.fromOffset(12, 0), Text = text,
                    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd})
                local b = new("TextButton", {Size = UDim2.fromOffset(70, 22), Position = UDim2.new(1, -82, 0.5, -11),
                    Text = buttonText or "OK", TextColor3 = C.text, TextSize = 10, Font = Enum.Font.GothamBold,
                    AutoButtonColor = false, BorderSizePixel = 0}, r)
                bg(b, "BackgroundColor3", "inset")
                corner(b, 5)
                ripple(b)
                track(stroke(b, accent, 1, 0.5), "Color")
                b.MouseEnter:Connect(function() tween(b, 0.1, {BackgroundColor3 = C.off}) end)
                b.MouseLeave:Connect(function() tween(b, 0.1, {BackgroundColor3 = C.inset}) end)
                b.Activated:Connect(function() playClick() callback() end)
            end

            function api:TextBox(text, placeholder, default, callback)
                local r = row(58)
                label(r, {Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(12, 6), Text = text,
                    TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Left})
                local box = new("TextBox", {Size = UDim2.new(1, -24, 0, 26), Position = UDim2.fromOffset(12, 26),
                    Text = default or "", PlaceholderText = placeholder or "", PlaceholderColor3 = C.muted,
                    TextColor3 = C.text, TextSize = 12, Font = Enum.Font.GothamMedium, ClearTextOnFocus = false,
                    TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0}, r)
                bg(box, "BackgroundColor3", "inset")
                corner(box, 6)
                new("UIPadding", {PaddingLeft = UDim.new(0, 10)}, box)
                local bs = stroke(box, C.line, 1, 0.4)
                box.Focused:Connect(function() tween(bs, 0.12, {Color = accent, Transparency = 0}) end)
                box.FocusLost:Connect(function()
                    tween(bs, 0.12, {Color = C.line, Transparency = 0.4})
                    callback(box.Text)
                    Settings.cfgDirty()
                end)
                local lowered, skipText = string.lower(text), false
                for _, w in ipairs({"json", "colar", "pesquis", "nome da função", "anotaç", "waypoint"}) do
                    if string.find(lowered, w, 1, true) then skipText = true end
                end
                if not skipText then
                    Settings.cfgRegister(title, text, {kind = "text", get = function() return box.Text end,
                        set = function(t) if type(t) == "string" then box.Text = t callback(t) end end})
                end
                return box
            end

            function api:Swatch(text)
                local r = row(32)
                label(r, {Size = UDim2.new(1, -64, 1, 0), Position = UDim2.fromOffset(12, 0), Text = text,
                    TextXAlignment = Enum.TextXAlignment.Left})
                local sw = new("Frame", {Size = UDim2.fromOffset(34, 18), Position = UDim2.new(1, -46, 0.5, -9),
                    BorderSizePixel = 0}, r)
                corner(sw, 5)
                track(sw, "BackgroundColor3")
            end

            function api:List()
                local r = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1}, card)
                local lbl = label(r, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                    TextColor3 = C.muted, TextSize = 11, Font = Enum.Font.Code, TextWrapped = true,
                    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top})
                new("UIPadding", {PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
                    PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 6)}, lbl)
                return lbl
            end

            function api:Info()
                local r = row(44)
                return label(r, {Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0),
                    TextColor3 = C.muted, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left})
            end

            function api:Note(text)
                local lbl = label(card, {Size = UDim2.new(1, -24, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                    Text = text, TextColor3 = C.muted, TextSize = 11, Font = Enum.Font.Gotham,
                    TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left})
                new("UIPadding", {PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
                    PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 4)}, lbl)
            end

            return api
        end
        return sub
    end
    return page
end

local P = {}
newCategory("Geral")
P.Home = newPage("Início", "🏠")
newCategory("EXCLUSIVOS")
P.Exclusivos = newPage("EXCLUSIVOS", "⭐")
newCategory("Jogo")
P.Players = newPage("Jogadores", "👥")
P.Pvp = newPage("PvP", "⚔️")
P.Carro = newPage("Carro", "🚗")
P.Rp = newPage("Roleplay", "🎭")
newCategory("Outros")
P.Tools = newPage("Ferramentas", "🧰")
P.Hud = newPage("HUD", "📊")
P.Style = newPage("Estilo", "🎨")
P.Settings = newPage("Ajustes", "⚙️")

do
    local sub = P.Home:SubTab("📋 Resumo")
    local info = sub:Card("Sessão", "👤", 1):Info()
    local start = os.clock()
    local credits = sub:Card("Sobre o menu", "ℹ️", 2)
    credits:Note("Menu feito por Kawan\\nDiscord: https://discord.gg/9UqMWENDCd")
    task.spawn(function()
        while info.Parent do
            local t = math.floor(os.clock() - start)
            info.Text = string.format("%s\nTempo de sessão: %02d:%02d:%02d", streamer and "••••••" or player.DisplayName,
                t // 3600, (t % 3600) // 60, t % 60)
            task.wait(1)
        end
    end)

    -- Ajuda compartilhada: segura valores/atributos numéricos (pelo nome) no maior valor já visto
    Settings.keepMax = function(holder, terms, store, attrStore)
        if not holder or not holder.Parent then return end
        local function like(n)
            n = string.lower(n)
            for _, t in ipairs(terms) do
                if string.find(n, t, 1, true) then return true end
            end
            return false
        end
        local list = holder:GetDescendants()
        table.insert(list, holder)
        for _, d in ipairs(list) do
            if (d:IsA("IntValue") or d:IsA("NumberValue")) and like(d.Name) then
                local m = store[d]
                if not m or d.Value > m then m = d.Value store[d] = m end
                if d.Value < m then d.Value = m end
            end
            if not d:IsA("BasePart") then
                for name, v in pairs(d:GetAttributes()) do
                    if type(v) == "number" and like(name) then
                        local saved = attrStore[d]
                        if not saved then saved = {} attrStore[d] = saved end
                        if not saved[name] or v > saved[name] then saved[name] = v end
                        if v < saved[name] then d:SetAttribute(name, saved[name]) end
                    end
                end
            end
        end
    end

    local carNoclipEnabled = false
    local carNoclipToggle
    local carNoclipModel, carNoclipConn, carNoclipAddedConn = nil, nil, nil
    local carCollisionSaved = {}
    local carPartConns = {}
    local carNoclipSpeed, carHover, carNitro = 60, 3, true

    local function getCurrentDrivenCar()
        local character = player.Character
        local hum = character and character:FindFirstChildOfClass("Humanoid")
        local seat = hum and hum.SeatPart
        if not seat or not (seat:IsA("VehicleSeat") or seat:IsA("Seat")) then return nil end
        local model = seat:FindFirstAncestorOfClass("Model")
        if not model or model == workspace then return nil end
        while model.Parent and model.Parent ~= workspace and model.Parent:IsA("Model")
            and not model.Parent:FindFirstChildOfClass("Humanoid") do
            model = model.Parent
        end
        local root = seat.AssemblyRootPart or seat
        return root, model, seat
    end

    local function restoreCarCollision()
        if carNoclipConn then carNoclipConn:Disconnect(); carNoclipConn = nil end
        if carNoclipAddedConn then carNoclipAddedConn:Disconnect(); carNoclipAddedConn = nil end
        for part, oldValue in pairs(carCollisionSaved) do
            if part and part.Parent then
                pcall(function() part.CanCollide = oldValue end)
            end
        end
        for _, c in pairs(carPartConns) do c:Disconnect() end
        table.clear(carPartConns)
        table.clear(carCollisionSaved)
        carNoclipModel = nil
        carNoclipEnabled = false
    end

    local function setCarNoclip(on)
        if on == carNoclipEnabled then return end
        if not on then
            local r = getCurrentDrivenCar()
            restoreCarCollision()
            if r then r.AssemblyAngularVelocity = Vector3.zero end
            notify("Noclip do carro desligado • colisões restauradas")
            return
        end

        local root, model = getCurrentDrivenCar()
        if not root or not model then
            notify("Entre no carro pelo banco do motorista primeiro")
            if carNoclipToggle then carNoclipToggle:Set(false) end
            return
        end
        local lowerName = string.lower(model.Name)
        if string.find(lowerName, "heli", 1, true) then
            notify("Noclip do carro não se aplica ao helicóptero")
            if carNoclipToggle then carNoclipToggle:Set(false) end
            return
        end

        carNoclipEnabled = true
        carNoclipModel = model
        table.clear(carCollisionSaved)

        -- Todas as partes (inclusive chassi e rodas) perdem colisão. Sem colisão, rodas não
        -- empurram o carro, então o movimento é guiado aqui: acelerador/volante do banco,
        -- altura mantida por raycast no chão, carro mantido nivelado.
        local function disablePart(obj)
            if obj:IsA("BasePart") then
                if carCollisionSaved[obj] == nil then carCollisionSaved[obj] = obj.CanCollide end
                obj.CanCollide = false
                if not carPartConns[obj] then
                    carPartConns[obj] = obj:GetPropertyChangedSignal("CanCollide"):Connect(function()
                        if carNoclipEnabled and obj.CanCollide then obj.CanCollide = false end
                    end)
                end
            end
        end
        for _, obj in ipairs(model:GetDescendants()) do disablePart(obj) end
        carNoclipAddedConn = model.DescendantAdded:Connect(disablePart)

        local rayParams = RaycastParams.new()
        rayParams.FilterType = Enum.RaycastFilterType.Exclude
        rayParams.FilterDescendantsInstances = {model, player.Character}
        rayParams.RespectCanCollide = true
        local startHit = workspace:Raycast(root.Position, Vector3.new(0, -60, 0), rayParams)
        carHover = startHit and math.clamp(root.Position.Y - startHit.Position.Y, 1, 12) or 3

        carNoclipConn = RunService.Stepped:Connect(function(_, dt)
            if not carNoclipEnabled then return end
            local curRoot, curModel, curSeat = getCurrentDrivenCar()
            if not curRoot or curModel ~= carNoclipModel then
                restoreCarCollision()
                if carNoclipToggle then carNoclipToggle:Set(false) end
                notify("Noclip desligado • você saiu do carro")
                return
            end

            for part in pairs(carCollisionSaved) do
                if part.Parent then part.CanCollide = false end
            end

            local throttle, steer
            if curSeat:IsA("VehicleSeat") then
                throttle, steer = curSeat.ThrottleFloat, curSeat.SteerFloat
            else
                throttle = (UIS:IsKeyDown(Enum.KeyCode.W) and 1 or 0) - (UIS:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
                steer = (UIS:IsKeyDown(Enum.KeyCode.D) and 1 or 0) - (UIS:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
            end

            local fwd = curSeat.CFrame.LookVector * Vector3.new(1, 0, 1)
            if fwd.Magnitude < 1e-3 then fwd = curRoot.CFrame.LookVector * Vector3.new(1, 0, 1) end
            fwd = fwd.Unit

            local cur = curRoot.AssemblyLinearVelocity
            local topSpeed = carNoclipSpeed * ((carNitro and UIS:IsKeyDown(Enum.KeyCode.LeftShift)) and 1.7 or 1)
            local response = math.abs(throttle) > 0.05 and 3 or 6
            local horizontal = Vector3.new(cur.X, 0, cur.Z):Lerp(fwd * throttle * topSpeed, 1 - math.exp(-dt * response))

            -- E sobe, Q desce (Espaço faria o personagem sair do banco)
            local lift = (UIS:IsKeyDown(Enum.KeyCode.E) and 1 or 0) - (UIS:IsKeyDown(Enum.KeyCode.Q) and 1 or 0)
            carHover = math.clamp(carHover + lift * dt * 18, 0.5, 80)

            local vy = 0
            local hit = workspace:Raycast(curRoot.Position, Vector3.new(0, -300, 0), rayParams)
            if hit then
                vy = math.clamp((hit.Position.Y + carHover - curRoot.Position.Y) * 8, -50, 50)
            end
            curRoot.AssemblyLinearVelocity = Vector3.new(horizontal.X, vy, horizontal.Z)

            local tilt = curRoot.CFrame.UpVector:Cross(Vector3.yAxis) * 6
            local dirSign = horizontal:Dot(fwd) >= 0 and 1 or -1
            local yaw = -steer * 1.6 * math.clamp(horizontal.Magnitude / 15, 0, 1) * dirSign
            curRoot.AssemblyAngularVelocity = Vector3.new(tilt.X, yaw, tilt.Z)
        end)
        notify("Noclip do carro ativado")
    end

    local carNoclipCard = sub:Card("Noclip do carro", "🚗", 1)
    carNoclipToggle = carNoclipCard:Toggle("Atravessar paredes com o carro", false, setCarNoclip)
    Settings.getDrivenCar = getCurrentDrivenCar
    Settings.setCarNoclip = setCarNoclip
    Settings.carNoclipOn = function() return carNoclipEnabled end
    Settings.carNoclipToggle = carNoclipToggle
    carNoclipCard:Slider("Velocidade do carro (noclip)", 20, 150, 60, function(v) carNoclipSpeed = v end)
    carNoclipCard:Toggle("Nitro com Shift", true, function(on) carNitro = on end)
    local carFuelOn = false
    local fuelMax = setmetatable({}, {__mode = "k"})
    local fuelAttrMax = setmetatable({}, {__mode = "k"})
    local FUEL_TERMS = {"fuel", "combust", "gasol", "tank"}
    carNoclipCard:Toggle("Combustível infinito (cliente)", false, function(on)
        carFuelOn = on
        notify(on and "Combustível infinito ativado" or "Combustível infinito desativado")
    end)
    task.spawn(function()
        while gui.Parent do
            task.wait(0.3)
            if carFuelOn then
                local _, model = getCurrentDrivenCar()
                if model then Settings.keepMax(model, FUEL_TERMS, fuelMax, fuelAttrMax) end
                local char = player.Character
                if char then Settings.keepMax(char, FUEL_TERMS, fuelMax, fuelAttrMax) end
                for _, c in ipairs(player:GetChildren()) do
                    if not c:IsA("PlayerGui") and not c:IsA("Backpack") and not c:IsA("PlayerScripts") then
                        Settings.keepMax(c, FUEL_TERMS, fuelMax, fuelAttrMax)
                    end
                end
            end
        end
    end)
    carNoclipCard:Note("Remove a colisão de todo o carro e conduz pelo acelerador e volante do banco, mantendo altura do chão e o carro nivelado. Ao desligar ou sair do banco, as colisões originais voltam. E sobe e Q desce o carro; Shift ativa nitro. Velocidades altas são mais fáceis de o servidor perceber.")
    gui.Destroying:Connect(restoreCarCollision)

    local tips = sub:Card("Atalhos", "⌨️", 2)
    tips:Note("Abra e feche o painel com RightShift (a tecla pode ser alterada em Ajustes).")
    tips:Note("Cada toggle tem um campo de tecla ao lado: clique nele e pressione a tecla desejada.")
    tips:Note("Backspace remove um atalho, Esc cancela a edição e cada tecla só pode ser usada uma vez.")
    tips:Note("Arraste pela barra superior ou pela lateral para mover a janela.")
end

do
    local hud = new("TextLabel", {Name = "KawanHUD", Size = UDim2.fromOffset(170, 26), Position = UDim2.new(0, 12, 0, 12),
        BackgroundTransparency = 0.2, BorderSizePixel = 0, Visible = false, TextColor3 = C.text, TextSize = 12,
        Font = Enum.Font.GothamBold}, gui)
    bg(hud, "BackgroundColor3", "window")
    corner(hud, 8)
    track(stroke(hud, accent, 1, 0.5), "Color")

    local showFps, showPing = true, true
    local frames, elapsed = 0, 0
    RunService.RenderStepped:Connect(function(dt)
        frames += 1
        elapsed += dt
        if elapsed >= 0.5 then
            local fps = math.floor(frames / elapsed + 0.5)
            frames, elapsed = 0, 0
            if hud.Visible then
                local parts = {}
                if showFps then table.insert(parts, fps .. " FPS") end
                if showPing then
                    local ok, ping = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
                    table.insert(parts, (ok and math.floor(ping) or 0) .. " ms")
                end
                hud.Text = table.concat(parts, "  •  ")
            end
        end
    end)

    local hudSub = P.Hud:SubTab("📊 Indicadores")
    Settings.hudSub = hudSub
    local card = hudSub:Card("Na tela", "📶", 1)
    card:Toggle("Mostrar HUD", false, function(on) hud.Visible = on end)
    card:Toggle("Exibir FPS", true, function(on) showFps = on end)
    card:Toggle("Exibir ping", true, function(on) showPing = on end)
end

do
    local det = {on = true, invisible = true, flying = true}

    local frame = new("Frame", {Name = "Detector", Size = UDim2.fromOffset(214, 30), Position = UDim2.new(0, 12, 0, 46),
        BackgroundTransparency = 0.2, BorderSizePixel = 0, Visible = false}, gui)
    bg(frame, "BackgroundColor3", "window")
    corner(frame, 8)
    track(stroke(frame, accent, 1, 0.5), "Color")
    local header = label(frame, {Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(10, 0),
        Text = "🛰️ Detector", TextSize = 11, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left})
    track(header, "TextColor3")

    local rows = {}
    for i = 1, 8 do
        local r = new("Frame", {Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 26 + (i - 1) * 22),
            BackgroundTransparency = 1, Visible = false}, frame)
        local nm = label(r, {Size = UDim2.fromOffset(104, 22), Position = UDim2.fromOffset(10, 0), Text = "",
            TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd})
        local tg = label(r, {Size = UDim2.fromOffset(50, 22), Position = UDim2.fromOffset(116, 0), Text = "", TextSize = 12})
        local ds = label(r, {Size = UDim2.fromOffset(40, 22), Position = UDim2.new(1, -48, 0, 0), Text = "",
            TextSize = 11, TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Right})
        rows[i] = {frame = r, name = nm, tag = tg, dist = ds}
    end

    local airborne = {}
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude

    local function isInvisible(char)
        local found = false
        for _, d in ipairs(char:GetChildren()) do
            if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
                found = true
                if d.Transparency < 0.6 then return false end
            end
        end
        return found
    end

    local function isFlying(plr, char, root, hum, step)
        if hum.Sit then airborne[plr] = 0 return false end
        local okS, state = pcall(function() return hum:GetState() end)
        if okS and (state == Enum.HumanoidStateType.Climbing or state == Enum.HumanoidStateType.Swimming) then
            airborne[plr] = 0
            return false
        end
        rayParams.FilterDescendantsInstances = {char}
        if workspace:Raycast(root.Position, Vector3.new(0, -8, 0), rayParams) then
            airborne[plr] = 0
            return false
        end
        airborne[plr] = (airborne[plr] or 0) + step
        local vy = root.AssemblyLinearVelocity.Y
        return airborne[plr] > 1.2 and (math.abs(vy) < 6 or vy > 15)
    end

    Players.PlayerRemoving:Connect(function(plr) airborne[plr] = nil end)

    task.spawn(function()
        local step = 0.25
        while gui.Parent do
            task.wait(step)
            pcall(function()
                local list = {}
                if det.on and unlocked then
                    local myChar = player.Character
                    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr ~= player then
                            local char = plr.Character
                            local root = char and char:FindFirstChild("HumanoidRootPart")
                            local hum = char and char:FindFirstChildOfClass("Humanoid")
                            if root and hum and hum.Health > 0 then
                                local tags = {}
                                if det.invisible and isInvisible(char) then table.insert(tags, "👻") end
                                if det.flying and isFlying(plr, char, root, hum, step) then table.insert(tags, "🕊️") end
                                if #tags > 0 then
                                    table.insert(list, {
                                        name = plr.Name, tags = table.concat(tags, " "),
                                        dist = myRoot and (root.Position - myRoot.Position).Magnitude or 0,
                                    })
                                end
                            else
                                airborne[plr] = 0
                            end
                        end
                    end
                    table.sort(list, function(a, b) return a.dist < b.dist end)
                end
                local n = math.min(#list, #rows)
                for i, r in ipairs(rows) do
                    local e = list[i]
                    if e then
                        r.frame.Visible = true
                        r.name.Text = e.name
                        r.tag.Text = e.tags
                        r.dist.Text = math.floor(e.dist) .. "m"
                    else
                        r.frame.Visible = false
                    end
                end
                header.Text = "🛰️ Detector • " .. #list
                frame.Size = UDim2.fromOffset(214, 30 + n * 22)
                frame.Visible = n > 0
            end)
        end
    end)

    local card = Settings.hudSub:Card("Detector", "🛰️", 2)
    card:Toggle("Mostrar quem está invisível/voando", true, function(on) det.on = on end)
    card:Toggle("👻 Detectar invisíveis", true, function(on) det.invisible = on end)
    card:Toggle("🕊️ Detectar voando", true, function(on) det.flying = on end)
    card:Note("Aparece no canto da tela só quando alguém for detectado. É uma estimativa: veículos e pulos altos podem enganar.")
end

local TeleportService = game:GetService("TeleportService")
local TextChatService = game:GetService("TextChatService")

local function copyText(txt)
    local ok = pcall(function() setclipboard(txt) end)
    notify(ok and "Copiado" or "Copiar não é suportado aqui")
end
local function sayInChat(msg)
    msg = string.sub(msg or "", 1, 200)
    if msg == "" then return end
    pcall(function()
        if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
            local ch = TextChatService.TextChannels:FindFirstChild("RBXGeneral")
            if ch then ch:SendAsync(msg) end
        else
            game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents.SayMessageRequest:FireServer(msg, "All")
        end
    end)
end
local function fmtTime(t)
    t = math.floor(t)
    return string.format("%02d:%02d:%02d", t // 3600, (t % 3600) // 60, t % 60)
end
local function getHumanoid()
    local ch = player.Character
    return ch and ch:FindFirstChildOfClass("Humanoid")
end

do
    local sub = P.Players:SubTab("👥 Servidor")
    local listCard = sub:Card("Jogadores online", "👥", 1)
    local listLabel = listCard:List()
    local pick = sub:Card("Perfil", "🪪", 2)
    local infoLabel = pick:Info()
    local selected = 1
    local ordered = {}
    local spectateTarget = nil

    local function refresh()
        ordered = Players:GetPlayers()
        table.sort(ordered, function(a, b) return a.DisplayName:lower() < b.DisplayName:lower() end)
        local rows = {}
        for _, p in ipairs(ordered) do
            local you = (p == player) and " (você)" or ""
            table.insert(rows, string.format("%s (@%s)%s", p.DisplayName, p.Name, you))
        end
        listLabel.Text = #ordered .. " jogador(es)\n" .. table.concat(rows, "\n")
        if selected > #ordered then selected = 1 end
        local p = ordered[selected]
        if p then
            infoLabel.Text = string.format("%s (@%s)\nID: %d\nConta: %d dias", p.DisplayName, p.Name, p.UserId, p.AccountAge)
            task.spawn(function()
                if p == player then return end
                local ok, friend = pcall(function() return player:IsFriendsWith(p.UserId) end)
                if ok and ordered[selected] == p then
                    infoLabel.Text = infoLabel.Text .. (friend and "  •  Amigo" or "")
                end
            end)
        end
    end
    pick:Button("Próximo jogador", "PRÓXIMO", function()
        selected = selected % math.max(#ordered, 1) + 1
        refresh()
    end)
    pick:Button("Atualizar lista", "ATUALIZAR", function() refresh() end)
    pick:Button("Observar jogador", "SPECTATE", function()
        local target = ordered[selected]
        local humanoid = target and target.Character and target.Character:FindFirstChildOfClass("Humanoid")
        local camera = workspace.CurrentCamera
        if target and target ~= player and humanoid and camera then
            camera.CameraSubject = humanoid
            spectateTarget = target
            notify("Observando " .. target.DisplayName)
        else
            notify("Selecione outro jogador com personagem ativo")
        end
    end)
    pick:Button("Voltar para meu personagem", "VOLTAR", function()
        local camera = workspace.CurrentCamera
        local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if camera and humanoid then camera.CameraSubject = humanoid end
        spectateTarget = nil
        notify("Câmera restaurada")
    end)
    pick:Button("Teleportar até jogador", "IR ATÉ", function()
        local target = ordered[selected]
        local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        local targetRoot = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
        if target and target ~= player and myRoot and targetRoot then
            myRoot.CFrame = targetRoot.CFrame * CFrame.new(3, 0, 0)
            notify("Teleportado até " .. target.DisplayName)
        elseif target == player then
            notify("Você já está selecionado")
        else
            notify("Jogador ou personagem indisponível")
        end
    end)

    Players.PlayerAdded:Connect(function() refresh() end)
    Players.PlayerRemoving:Connect(function(p)
        if spectateTarget == p then
            local camera = workspace.CurrentCamera
            local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            if camera and humanoid then camera.CameraSubject = humanoid end
            spectateTarget = nil
        end
        task.defer(refresh)
    end)
    gui.Destroying:Connect(function()
        local camera = workspace.CurrentCamera
        local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if spectateTarget and camera and humanoid then camera.CameraSubject = humanoid end
        spectateTarget = nil
    end)
    refresh()
end

do
    local crossGui = playerGui:FindFirstChild("KawanMenuCross")
    if crossGui then crossGui:Destroy() end
    crossGui = new("ScreenGui", {Name = "KawanMenuCross", ResetOnSpawn = false, IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 49}, playerGui)
    gui.Destroying:Connect(function() crossGui:Destroy() end)

    local cross = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Visible = false}, crossGui)
    local bars = {}
    for i = 1, 5 do
        bars[i] = new("Frame", {BorderSizePixel = 0, BackgroundColor3 = accent}, cross)
    end
    local cfg = {size = 8, gap = 4, thick = 2, dot = false, colorMode = 1}
    local fixed = {nil, Color3.new(1, 1, 1), rgb(80, 235, 155), rgb(255, 90, 105), rgb(255, 235, 90)}
    local colorNames = {"Cor do tema", "Branco", "Verde", "Vermelho", "Amarelo"}

    local function layout()
        local s, g, t = cfg.size, cfg.gap, cfg.thick
        bars[1].Size, bars[1].Position = UDim2.fromOffset(t, s), UDim2.fromOffset(-t / 2, -g - s)
        bars[2].Size, bars[2].Position = UDim2.fromOffset(t, s), UDim2.fromOffset(-t / 2, g)
        bars[3].Size, bars[3].Position = UDim2.fromOffset(s, t), UDim2.fromOffset(-g - s, -t / 2)
        bars[4].Size, bars[4].Position = UDim2.fromOffset(s, t), UDim2.fromOffset(g, -t / 2)
        bars[5].Size, bars[5].Position = UDim2.fromOffset(t, t), UDim2.fromOffset(-t / 2, -t / 2)
        bars[5].Visible = cfg.dot
    end
    local function recolor()
        local col = fixed[cfg.colorMode] or accent
        for _, b in ipairs(bars) do b.BackgroundColor3 = col end
    end
    table.insert(accentHooks, recolor)
    layout()

    local sub = P.Pvp:SubTab("🎯 Mira")
    local cc = sub:Card("Mira personalizada", "🎯", 1)
    cc:Toggle("Mostrar mira na tela", false, function(on) cross.Visible = on end)
    cc:Toggle("Ponto central", false, function(on) cfg.dot = on layout() end)
    cc:Dropdown("Cor da mira:", colorNames, 1, function(_, i) cfg.colorMode = i recolor() end)

    local aimCfg = {
        Aimbot = false, SilentAim = false, SmoothAim = true,
        SmoothnessAimbot = 8, SmoothnessSilent = 8,
        Wallcheck = false, Teamcheck = false, Friendcheck = true,
        ShowFOV = false, FOV = 170, AimBodyPart = "Head",
        HitboxDebug = false,
        MaxDistance = 1000, Priority = 1, Prediction = 0, Sticky = false,
        IgnoreFF = false, ShowTarget = false,
    }
    Settings.aimCfg = aimCfg
    -- Cache de amigo por UserId (5s) pra não chamar IsFriendsWith toda frame, pra todo player.
    local friendCache = {}
    local function isFriendCached(targetPlayer)
        local id = targetPlayer.UserId
        local now = os.clock()
        local c = friendCache[id]
        if c and now - c.t < 5 then return c.v end
        local ok, v = pcall(function() return player:IsFriendsWith(id) end)
        v = ok and v or false
        friendCache[id] = {v = v, t = now}
        return v
    end
    Settings.isFriendCached = isFriendCached
    local aimCircle = new("Frame", {
        Name = "KawanAimFOV", AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(aimCfg.FOV, aimCfg.FOV),
        BackgroundTransparency = 1, Visible = false, BorderSizePixel = 0,
    }, crossGui)
    new("UICorner", {CornerRadius = UDim.new(1, 0)}, aimCircle)
    local aimCircleStroke = new("UIStroke", {Color = accent, Thickness = 1.5, Transparency = 0.12}, aimCircle)
    local function refreshAimCircle()
        local cam = workspace.CurrentCamera
        if cam then
            aimCircle.Position = UDim2.fromOffset(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
        end
        aimCircle.Size = UDim2.fromOffset(aimCfg.FOV, aimCfg.FOV)
        aimCircle.Visible = aimCfg.ShowFOV
    end
    table.insert(accentHooks, function() aimCircleStroke.Color = accent end)
    local aimHeld = false
    local mobileAim = UIS.TouchEnabled and not UIS.KeyboardEnabled
    UIS.InputBegan:Connect(function(input, processed)
        if not processed and input.UserInputType == Enum.UserInputType.MouseButton2 then aimHeld = true end
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton2 then aimHeld = false end
    end)
    local function getAimPart(character)
        local names = {
            Head = {"Head"}, Chest = {"UpperTorso", "Torso", "HumanoidRootPart"},
            Abdomen = {"LowerTorso", "Torso", "HumanoidRootPart"},
            Neck = {"Head", "UpperTorso", "Torso"},
            LeftArm = {"LeftHand", "LeftLowerArm", "Left Arm"},
            RightArm = {"RightHand", "RightLowerArm", "Right Arm"},
            LeftLeg = {"LeftFoot", "LeftLowerLeg", "Left Leg"},
            RightLeg = {"RightFoot", "RightLowerLeg", "Right Leg"},
        }
        for _, name in ipairs(names[aimCfg.AimBodyPart] or names.Head) do
            local part = character and character:FindFirstChild(name)
            if part and part:IsA("BasePart") then return part end
        end
        return character and character:FindFirstChild("HumanoidRootPart")
    end
    local function validAimTarget(target, camera)
        if target == player then return false end
        if aimCfg.Teamcheck and player.Team and target.Team == player.Team then return false end
        if aimCfg.Friendcheck and isFriendCached(target) then return false end
        local character = target.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local part = getAimPart(character)
        if not humanoid or humanoid.Health <= 0 or not part then return false end
        if aimCfg.IgnoreFF and character:FindFirstChildOfClass("ForceField") then return false end
        if (part.Position - camera.CFrame.Position).Magnitude > aimCfg.MaxDistance then return false end
        local point, visible = camera:WorldToViewportPoint(part.Position)
        if not visible or point.Z <= 0 then return false end
        local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
        local distance = (Vector2.new(point.X, point.Y) - center).Magnitude
        if distance > aimCfg.FOV / 2 then return false end
        if aimCfg.Wallcheck then
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {player.Character}
            local result = workspace:Raycast(camera.CFrame.Position, part.Position - camera.CFrame.Position, params)
            if not result or not result.Instance:IsDescendantOf(character) then return false end
        end
        return true, part, distance
    end
    -- Ponto de mira com previsão de movimento (ms de velocidade do alvo)
    local function aimPoint(part)
        local p = part.Position
        if aimCfg.Prediction > 0 then
            p = p + part.AssemblyLinearVelocity * (aimCfg.Prediction / 1000)
        end
        return p
    end
    -- Pontuação do alvo conforme a prioridade escolhida (menor vence)
    local function aimScore(part, screenDist)
        local pr = aimCfg.Priority
        if pr == 2 then
            local cam = workspace.CurrentCamera
            return cam and (part.Position - cam.CFrame.Position).Magnitude or screenDist
        elseif pr == 3 then
            local hum = part.Parent and part.Parent:FindFirstChildOfClass("Humanoid")
            return hum and hum.Health or screenDist
        end
        return screenDist
    end
    RunService:BindToRenderStep("KawanMenuAimAssist", Enum.RenderPriority.Camera.Value + 1, function(dt)
        refreshAimCircle()
        if not aimCfg.Aimbot or (not aimHeld and not mobileAim) then return end
        local camera = workspace.CurrentCamera
        if not camera then return end
        local bestPart, bestScore
        for _, target in ipairs(Players:GetPlayers()) do
            local valid, part, distance = validAimTarget(target, camera)
            if valid then
                local score = aimScore(part, distance)
                if not bestScore or score < bestScore then
                    bestPart, bestScore = part, score
                end
            end
        end
        if bestPart then
            local goal = CFrame.lookAt(camera.CFrame.Position, aimPoint(bestPart))
            if aimCfg.SmoothAim then
                local smooth = math.max(aimCfg.SmoothnessAimbot, 1)
                camera.CFrame = camera.CFrame:Lerp(goal, 1 - math.exp(-dt * (60 / smooth)))
            else
                camera.CFrame = goal
            end
        end
    end)
    gui.Destroying:Connect(function()
        pcall(function() RunService:UnbindFromRenderStep("KawanMenuAimAssist") end)
    end)

    local aimSub = P.Pvp:SubTab("🎯 Combate")
    local aimCard = aimSub:Card("Combate / assistência de mira", "🎯", 1)
    aimCard:Toggle("Aimbot (mobile automático / PC botão direito)", false, function(on) aimCfg.Aimbot = on end)
    aimCard:Toggle("Silent Aim (configuração; requer integração com armas)", false, function(on) aimCfg.SilentAim = on end)
    aimCard:Toggle("Smooth Aim", true, function(on) aimCfg.SmoothAim = on end)
    aimCard:Slider("Suavidade do Aimbot", 1, 30, 8, function(v) aimCfg.SmoothnessAimbot = v end)
    aimCard:Slider("Suavidade do Silent Aim", 1, 30, 8, function(v) aimCfg.SmoothnessSilent = v end)
    aimCard:Toggle("Wall Check", false, function(on) aimCfg.Wallcheck = on end)
    aimCard:Toggle("Team Check", false, function(on) aimCfg.Teamcheck = on end)
    aimCard:Toggle("Friend Check (não mira em amigos)", true, function(on) aimCfg.Friendcheck = on end)
    aimCard:Toggle("Exibir círculo de FOV", false, function(on) aimCfg.ShowFOV = on refreshAimCircle() end)
    aimCard:Slider("Tamanho do FOV", 50, 500, 170, function(v) aimCfg.FOV = v refreshAimCircle() end)
    aimCard:Dropdown("Parte do corpo:", {"Head", "Neck", "Chest", "Abdomen", "LeftArm", "RightArm", "LeftLeg", "RightLeg"}, 1,
        function(value) aimCfg.AimBodyPart = value end)
    aimCard:Note("Aimbot move a câmera. Silent Aim redireciona raycast e mouse das armas dentro do FOV; precisa de executor com hookmetamethod. As opções novas de Silent Aim estão em Início > 🆕 Novas.")

    -- Opções novas: ficam na aba Início
    local novasSub = P.Home:SubTab("🆕 Novas")
    Settings.novasSub = novasSub
    local silentCard = novasSub:Card("🎯 Silent Aim e Aimbot", "🎯", 1)
    silentCard:Dropdown("Prioridade de alvo:", {"Mais perto da mira", "Mais perto de você", "Menor vida"}, 1,
        function(_, i) aimCfg.Priority = i end)
    silentCard:Slider("Distância máxima do alvo (studs)", 50, 3000, 1000, function(v) aimCfg.MaxDistance = v end)
    silentCard:Slider("Previsão de movimento (ms)", 0, 300, 0, function(v) aimCfg.Prediction = v end)
    silentCard:Toggle("Alvo fixo (Silent Aim mantém o alvo até sair do FOV)", false, function(on) aimCfg.Sticky = on end)
    silentCard:Toggle("Ignorar alvos com ForceField", false, function(on) aimCfg.IgnoreFF = on end)
    silentCard:Toggle("Destacar alvo atual do Silent Aim", false, function(on) aimCfg.ShowTarget = on end)
    silentCard:Note("Prioridade, distância máxima, previsão e ForceField valem para Aimbot e Silent Aim; alvo fixo e destaque são só do Silent Aim. Ligue o Silent Aim na aba PvP > Combate.")

    -- Configurações experimentais de armas: armazenadas pelo menu, sem alterar
    -- disparos de terceiros. Para efeito real, conecte-as ao código da arma.
    local weaponCfg = {
        RapidFire = false,
        FireInterval = 0.12,
        MagicBullet = false,
        MagicBulletRange = 100,
    }
    local weaponCard = aimSub:Card("⚡ Configurações experimentais de armas", "⚡", 2)
    weaponCard:Toggle("Tiro Rápido (configuração)", false, function(on)
        weaponCfg.RapidFire = on
    end)
    weaponCard:Slider("Intervalo entre disparos (segundos x100)", 5, 100, 12, function(v)
        weaponCfg.FireInterval = math.max(0.05, v / 100)
    end)
    weaponCard:Toggle("Bala Mágica (configuração)", false, function(on)
        weaponCfg.MagicBullet = on
    end)
    weaponCard:Slider("Distância da Bala Mágica", 10, 500, 100, function(v)
        weaponCfg.MagicBulletRange = v
    end)
    weaponCard:Note("Tiro Rápido re-dispara a arma equipada enquanto o botão esquerdo está pressionado. Bala Mágica redireciona o tiro para o inimigo mais próximo dentro da distância.")

    -- ===== Integração: Silent Aim, Bala Mágica, Tiro Rápido, Vida e Munição infinitas =====
    local combatExtra = {HitChance = 100, InfHealth = false, InfAmmo = false}
    local hasHook = type(hookmetamethod) == "function" and type(getnamecallmethod) == "function"
        and type(checkcaller) == "function"
    local wrapC = type(newcclosure) == "function" and newcclosure or function(f) return f end

    local function holdingTool()
        local char = player.Character
        return char and char:FindFirstChildOfClass("Tool") ~= nil
    end

    local function nearShooter(origin)
        local cam = workspace.CurrentCamera
        if cam and (origin - cam.CFrame.Position).Magnitude < 15 then return true end
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        return root ~= nil and (origin - root.Position).Magnitude < 15
    end

    local function aimTargetFor(mode)
        local cam = workspace.CurrentCamera
        if not cam then return nil end
        local bestPart, bestScore
        for _, target in ipairs(Players:GetPlayers()) do
            if target ~= player and not (aimCfg.Teamcheck and player.Team and target.Team == player.Team)
                and not (aimCfg.Friendcheck and isFriendCached(target)) then
                local char = target.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local part = getAimPart(char)
                if hum and hum.Health > 0 and part then
                    local score
                    if mode == "magic" then
                        local d = (part.Position - cam.CFrame.Position).Magnitude
                        if d <= weaponCfg.MagicBulletRange then score = d end
                    else
                        local ok, p, dist = validAimTarget(target, cam)
                        if ok then score, part = aimScore(p, dist), p end
                    end
                    if score and (not bestScore or score < bestScore) then
                        bestPart, bestScore = part, score
                    end
                end
            end
        end
        return bestPart
    end

    local lastPick, lastPickT = nil, 0
    local stickyPart
    local function stickyStillValid(cam)
        if not stickyPart or not stickyPart.Parent then return false end
        local owner = Players:GetPlayerFromCharacter(stickyPart.Parent)
        if not owner then return false end
        return (validAimTarget(owner, cam)) == true
    end
    local function pickTarget()
        if not (aimCfg.SilentAim or weaponCfg.MagicBullet) then return nil end
        local now = os.clock()
        if now - lastPickT < 0.05 then return lastPick end
        lastPickT = now
        lastPick = nil
        if math.random(100) > combatExtra.HitChance then return nil end
        if weaponCfg.MagicBullet then lastPick = aimTargetFor("magic") end
        if not lastPick and aimCfg.SilentAim then
            local cam = workspace.CurrentCamera
            if aimCfg.Sticky and cam and stickyStillValid(cam) then
                lastPick = stickyPart
            else
                lastPick = aimTargetFor("fov")
                stickyPart = lastPick
            end
        end
        return lastPick
    end

    -- Destaque do alvo atual do Silent Aim
    local aimHl = new("Highlight", {Name = "KawanSilentTarget", FillTransparency = 1, OutlineColor = accent,
        OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, workspace.CurrentCamera)
    table.insert(accentHooks, function() aimHl.OutlineColor = accent end)
    task.spawn(function()
        while gui.Parent do
            task.wait(0.1)
            local t
            local cam = workspace.CurrentCamera
            if cam and aimHl.Parent ~= cam then aimHl.Parent = cam end
            if aimCfg.ShowTarget and aimCfg.SilentAim and cam then
                if aimCfg.Sticky and stickyStillValid(cam) then t = stickyPart else t = aimTargetFor("fov") end
            end
            aimHl.Adornee = t and t.Parent or nil
        end
    end)
    gui.Destroying:Connect(function() pcall(function() aimHl:Destroy() end) end)

    if hasHook then
        local oldNamecall, oldIndex
        local okNc = pcall(function()
            oldNamecall = hookmetamethod(game, "__namecall", wrapC(function(self, ...)
                if not checkcaller() then
                    local method = getnamecallmethod()
                    if self == workspace and (aimCfg.SilentAim or weaponCfg.MagicBullet) and holdingTool() then
                        if method == "Raycast" then
                            local origin, dir, params = ...
                            if typeof(origin) == "Vector3" and typeof(dir) == "Vector3"
                                and dir.Magnitude > 20 and nearShooter(origin) then
                                local part = pickTarget()
                                if part then
                                    return oldNamecall(self, origin, (aimPoint(part) - origin).Unit * dir.Magnitude, params)
                                end
                            end
                        elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList"
                            or method == "FindPartOnRayWithWhitelist" then
                            local ray = ...
                            if typeof(ray) == "Ray" and ray.Direction.Magnitude > 20 and nearShooter(ray.Origin) then
                                local part = pickTarget()
                                if part then
                                    return oldNamecall(self,
                                        Ray.new(ray.Origin, (aimPoint(part) - ray.Origin).Unit * ray.Direction.Magnitude),
                                        select(2, ...))
                                end
                            end
                        end
                    elseif combatExtra.InfHealth and method == "FireServer" and typeof(self) == "Instance"
                        and self:IsA("RemoteEvent") then
                        -- descarta só relatórios de dano de queda/afogamento (não mexe nos remotes de tiro)
                        local n = string.lower(self.Name)
                        if string.find(n, "fall", 1, true) or string.find(n, "queda", 1, true)
                            or string.find(n, "drown", 1, true) or string.find(n, "afog", 1, true) then
                            return
                        end
                        -- remote de dano com só números/texto (sem alvo, posição ou direção) é o jogo
                        -- reportando dano em você; os de ataque sempre levam um alvo ou uma posição
                        if string.find(n, "damage", 1, true) or string.find(n, "dano", 1, true)
                            or string.find(n, "hurt", 1, true) then
                            local selfReport = true
                            local char = player.Character
                            for i = 1, select("#", ...) do
                                local a = select(i, ...)
                                local t = typeof(a)
                                if t == "Vector3" or t == "CFrame" or t == "Ray"
                                    or (t == "Instance" and not (char and (a == char or a:IsDescendantOf(char)))) then
                                    selfReport = false
                                    break
                                end
                            end
                            if selfReport then return end
                        end
                    end
                end
                return oldNamecall(self, ...)
            end))
        end)
        local mouse = player:GetMouse()
        local okIdx = pcall(function()
            oldIndex = hookmetamethod(game, "__index", wrapC(function(self, key)
                if self == mouse and (key == "Hit" or key == "Target") and not checkcaller()
                    and (aimCfg.SilentAim or weaponCfg.MagicBullet) and holdingTool() then
                    local part = pickTarget()
                    if part then
                        if key == "Hit" then return CFrame.new(aimPoint(part)) end
                        return part
                    end
                end
                return oldIndex(self, key)
            end))
        end)
        if not okNc and not okIdx then hasHook = false end
    end

    -- Tiro Rápido: re-dispara a ferramenta equipada enquanto o botão esquerdo está pressionado
    local fireHeld = false
    UIS.InputBegan:Connect(function(input, processed)
        if processed or input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        fireHeld = true
        task.spawn(function()
            while fireHeld and weaponCfg.RapidFire and gui.Parent do
                local char = player.Character
                local tool = char and char:FindFirstChildOfClass("Tool")
                if tool then pcall(function() tool:Activate() end) end
                task.wait(weaponCfg.FireInterval)
            end
        end)
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then fireHeld = false end
    end)

    do
    -- Munição infinita: segura valores/atributos de munição no maior valor visto (reativo + varredura)
    local AMMO_TERMS = {"ammo", "muni", "bullet", "bala", "clip", "carreg", "cartu", "reserva", "reserve"}
    local function ammoLike(name)
        name = string.lower(name)
        for _, term in ipairs(AMMO_TERMS) do
            if string.find(name, term, 1, true) then return true end
        end
        return false
    end
    local ammoMax = setmetatable({}, {__mode = "k"})
    local ammoConns = setmetatable({}, {__mode = "k"})
    local ammoAttrMax = setmetatable({}, {__mode = "k"})
    local ammoAttrConns = setmetatable({}, {__mode = "k"})

    local function hookAmmoValue(d)
        if ammoConns[d] then return end
        ammoMax[d] = d.Value
        ammoConns[d] = d:GetPropertyChangedSignal("Value"):Connect(function()
            if not combatExtra.InfAmmo then return end
            local m = ammoMax[d]
            if d.Value > m then ammoMax[d] = d.Value
            elseif d.Value < m then d.Value = m end
        end)
    end
    local function hookAmmoAttr(inst, attr, value)
        local saved = ammoAttrMax[inst]
        if not saved then saved = {} ammoAttrMax[inst] = saved end
        if saved[attr] ~= nil then return end
        saved[attr] = value
        local conns = ammoAttrConns[inst]
        if not conns then conns = {} ammoAttrConns[inst] = conns end
        conns[attr] = inst:GetAttributeChangedSignal(attr):Connect(function()
            if not combatExtra.InfAmmo then return end
            local v = inst:GetAttribute(attr)
            if type(v) ~= "number" then return end
            if v > saved[attr] then saved[attr] = v
            elseif v < saved[attr] then inst:SetAttribute(attr, saved[attr]) end
        end)
    end
    task.spawn(function()
        while gui.Parent do
            task.wait(0.25)
            if combatExtra.InfAmmo then
                local holders = {}
                if player.Character then table.insert(holders, player.Character) end
                local backpack = player:FindFirstChildOfClass("Backpack")
                if backpack then table.insert(holders, backpack) end
                for _, c in ipairs(player:GetChildren()) do
                    if not c:IsA("PlayerGui") and not c:IsA("Backpack") and not c:IsA("PlayerScripts") then
                        table.insert(holders, c)
                    end
                end
                for _, holder in ipairs(holders) do
                    local list = holder:GetDescendants()
                    table.insert(list, holder)
                    for _, d in ipairs(list) do
                        if (d:IsA("IntValue") or d:IsA("NumberValue")) and ammoLike(d.Name) then
                            hookAmmoValue(d)
                            if d.Value < ammoMax[d] then d.Value = ammoMax[d] end
                        end
                        if not d:IsA("BasePart") then
                            for attr, v in pairs(d:GetAttributes()) do
                                if type(v) == "number" and ammoLike(attr) then
                                    hookAmmoAttr(d, attr, v)
                                    local saved = ammoAttrMax[d]
                                    if v < saved[attr] then d:SetAttribute(attr, saved[attr]) end
                                end
                            end
                        end
                    end
                end
            end
        end
    end)
    end

    local scanCustomHealth
    do
    -- Vida infinita (cliente): trava a vida do Humanoid e os valores de vida que o próprio jogo
    -- guarda no personagem ou no jogador (NumberValue, IntValue e atributos chamados health, hp, vida...).
    local healthConn, diedConn
    local HEALTH_SET = {health = true, hp = true, vida = true, life = true, saude = true, ["saúde"] = true,
        currenthealth = true, curhealth = true, currenthp = true, curhp = true, playerhealth = true, vidaatual = true}
    local function isHealthName(name)
        local n = string.gsub(string.lower(name), "[%s_%-]", "")
        return HEALTH_SET[n] == true
    end
    local valMax = setmetatable({}, {__mode = "k"})
    local valConns = setmetatable({}, {__mode = "k"})
    local attrMax = setmetatable({}, {__mode = "k"})
    local attrConns = setmetatable({}, {__mode = "k"})

    local function lockValue(d)
        if valConns[d] then
            if d.Value < valMax[d] then d.Value = valMax[d] end
            return
        end
        valMax[d] = d.Value
        valConns[d] = d:GetPropertyChangedSignal("Value"):Connect(function()
            if not combatExtra.InfHealth then return end
            if d.Value > valMax[d] then valMax[d] = d.Value
            elseif d.Value < valMax[d] then d.Value = valMax[d] end
        end)
    end
    local function lockAttr(inst, attr, value)
        local saved = attrMax[inst]
        if not saved then saved = {} attrMax[inst] = saved end
        if saved[attr] ~= nil then
            if value < saved[attr] then inst:SetAttribute(attr, saved[attr]) end
            return
        end
        saved[attr] = value
        local conns = attrConns[inst]
        if not conns then conns = {} attrConns[inst] = conns end
        conns[attr] = inst:GetAttributeChangedSignal(attr):Connect(function()
            if not combatExtra.InfHealth then return end
            local v = inst:GetAttribute(attr)
            if type(v) ~= "number" then return end
            if v > saved[attr] then saved[attr] = v
            elseif v < saved[attr] then inst:SetAttribute(attr, saved[attr]) end
        end)
    end

    -- Retorna quantos valores de vida do jogo foram encontrados e travados.
    scanCustomHealth = function()
        local holders = {}
        if player.Character then table.insert(holders, player.Character) end
        for _, c in ipairs(player:GetChildren()) do
            if not c:IsA("PlayerGui") and not c:IsA("Backpack") and not c:IsA("PlayerScripts") then
                table.insert(holders, c)
            end
        end
        local count = 0
        for _, holder in ipairs(holders) do
            local list = holder:GetDescendants()
            table.insert(list, holder)
            for _, d in ipairs(list) do
                if (d:IsA("IntValue") or d:IsA("NumberValue")) and isHealthName(d.Name) then
                    lockValue(d)
                    count += 1
                end
                if not d:IsA("BasePart") then
                    for attr, v in pairs(d:GetAttributes()) do
                        if type(v) == "number" and isHealthName(attr) then
                            lockAttr(d, attr, v)
                            count += 1
                        end
                    end
                end
            end
        end
        return count
    end

    local function bindHealth(char)
        if healthConn then healthConn:Disconnect() healthConn = nil end
        if diedConn then diedConn:Disconnect() diedConn = nil end
        local hum = char and char:WaitForChild("Humanoid", 5)
        if not hum then return end
        healthConn = hum.HealthChanged:Connect(function(h)
            if combatExtra.InfHealth and h > 0 and h < hum.MaxHealth then hum.Health = hum.MaxHealth end
        end)
        diedConn = hum.Died:Connect(function()
            if combatExtra.InfHealth then
                notify("Você morreu com a vida infinita ligada: neste jogo o servidor controla a vida e o dano")
            end
        end)
    end
    task.spawn(bindHealth, player.Character)
    player.CharacterAdded:Connect(function(c) task.spawn(bindHealth, c) end)
    task.spawn(function()
        while gui.Parent do
            task.wait(0.5)
            if combatExtra.InfHealth then pcall(scanCustomHealth) end
        end
    end)
    gui.Destroying:Connect(function()
        if healthConn then healthConn:Disconnect() end
        if diedConn then diedConn:Disconnect() end
    end)
    end

    local extraCard = aimSub:Card("🛡️ Sobrevivência e munição", "🛡️", 1)
    extraCard:Toggle("Vida infinita (cliente)", false, function(on)
        combatExtra.InfHealth = on
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if on and hum and hum.Health > 0 then hum.Health = hum.MaxHealth end
        if not on then notify("Vida infinita desativada") return end
        local ok, n = pcall(scanCustomHealth)
        n = ok and n or 0
        notify(n > 0 and string.format("Vida infinita ativada • %d valor(es) de vida do jogo travado(s)", n)
            or "Vida infinita ativada • só a vida do Humanoid foi travada; se o servidor calcula o dano, você ainda pode morrer")
    end)
    do
        local autoHeal = {On = false, Rate = 10}
        local healConn = RunService.Heartbeat:Connect(function(dt)
            if not autoHeal.On then return end
            local char = player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 and hum.Health < hum.MaxHealth then
                hum.Health = math.min(hum.MaxHealth, hum.Health + autoHeal.Rate * dt)
            end
        end)
        gui.Destroying:Connect(function() healConn:Disconnect() end)
        extraCard:Toggle("Cura automática (cliente)", false, function(on)
            autoHeal.On = on
            notify(on and "Cura automática ativada • se o servidor controla a vida, a cura pode não valer"
                or "Cura automática desativada")
        end)
        extraCard:Slider("Cura por segundo (vida)", 1, 100, 10, function(v) autoHeal.Rate = v end)
    end
    extraCard:Toggle("Munição infinita (cliente)", false, function(on)
        combatExtra.InfAmmo = on
        notify(on and "Munição infinita ativada" or "Munição infinita desativada")
    end)
    extraCard:Slider("Chance de acerto do Silent Aim (%)", 10, 100, 100, function(v) combatExtra.HitChance = v end)
    do

    -- ===== Extras: auto-reviver, necessidades travadas, hitbox maior =====
    local extra2 = {AutoRevive = false, LockNeeds = false, Hitbox = false, HitboxSize = 8}
    local lastCFrame, prevCFrame, aliveStamp, deathCFrame = nil, nil, 0, nil
    local DOWN_TERMS = {"caido", "caído", "downed", "knocked", "knockout", "ragdoll", "unconscious", "desmaiado"}
    local NEED_TERMS = {"fome", "sede", "hunger", "thirst", "stamina", "estamina", "energia", "energy"}
    local needsMax = setmetatable({}, {__mode = "k"})
    local needsAttrMax = setmetatable({}, {__mode = "k"})

    local function downLike(n)
        n = string.lower(n)
        for _, t in ipairs(DOWN_TERMS) do
            if string.find(n, t, 1, true) then return true end
        end
        return false
    end
    local function clearDownFlags(inst, deep)
        if not inst then return end
        for name, v in pairs(inst:GetAttributes()) do
            if v == true and downLike(name) then inst:SetAttribute(name, false) end
        end
        if deep then
            for _, d in ipairs(inst:GetDescendants()) do
                if d:IsA("BoolValue") and d.Value and downLike(d.Name) then d.Value = false end
            end
        elseif inst:IsA("BoolValue") and inst.Value and downLike(inst.Name) then
            inst.Value = false
        end
    end

    local function onCharacterRevive(char)
        local hum = char:WaitForChild("Humanoid", 10)
        local root = char:WaitForChild("HumanoidRootPart", 10)
        if not hum or not root then return end
        hum.Died:Connect(function() deathCFrame = prevCFrame or lastCFrame end)
        if extra2.AutoRevive and deathCFrame then
            local target = deathCFrame
            deathCFrame = nil
            task.wait(0.7)
            if root.Parent and hum.Health > 0 then
                root.CFrame = target + Vector3.new(0, 3, 0)
                notify("Auto-reviver: de volta ao local da morte")
            end
        end
    end
    task.spawn(function() if player.Character then onCharacterRevive(player.Character) end end)
    player.CharacterAdded:Connect(onCharacterRevive)

    task.spawn(function()
        while gui.Parent do
            task.wait(0.25)
            local char = player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if hum and root and hum.Health > 0 then
                local now = os.clock()
                if now - aliveStamp >= 1 then
                    prevCFrame, lastCFrame, aliveStamp = lastCFrame, root.CFrame, now
                end
                if extra2.AutoRevive then
                    clearDownFlags(char, true)
                    clearDownFlags(player, false)
                    for _, c in ipairs(player:GetChildren()) do
                        if not c:IsA("PlayerGui") and not c:IsA("Backpack") and not c:IsA("PlayerScripts") then
                            clearDownFlags(c, true)
                        end
                    end
                    local st = hum:GetState()
                    if st == Enum.HumanoidStateType.FallingDown or st == Enum.HumanoidStateType.Ragdoll then
                        hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                    end
                end
            end
            if extra2.LockNeeds then
                if char then Settings.keepMax(char, NEED_TERMS, needsMax, needsAttrMax) end
                for _, c in ipairs(player:GetChildren()) do
                    if not c:IsA("PlayerGui") and not c:IsA("Backpack") and not c:IsA("PlayerScripts") then
                        Settings.keepMax(c, NEED_TERMS, needsMax, needsAttrMax)
                    end
                end
            end
        end
    end)

    local hitboxOriginal = setmetatable({}, {__mode = "k"})
    local function restoreHitboxes()
        for part, data in pairs(hitboxOriginal) do
            if part.Parent then
                part.Size, part.Transparency, part.CanCollide = data.Size, data.Transparency, data.CanCollide
            end
            hitboxOriginal[part] = nil
        end
    end
    task.spawn(function()
        while gui.Parent do
            task.wait(0.2)
            if extra2.Hitbox then
                for _, target in ipairs(Players:GetPlayers()) do
                    if target ~= player and not (aimCfg.Teamcheck and player.Team and target.Team == player.Team)
                and not (aimCfg.Friendcheck and isFriendCached(target)) then
                        local char = target.Character
                        local hum = char and char:FindFirstChildOfClass("Humanoid")
                        local part = char and char:FindFirstChild("HumanoidRootPart")
                        if part and hum and hum.Health > 0 then
                            if not hitboxOriginal[part] then
                                hitboxOriginal[part] = {Size = part.Size, Transparency = part.Transparency,
                                    CanCollide = part.CanCollide}
                            end
                            local s = extra2.HitboxSize
                            part.Size = Vector3.new(s, s, s)
                            part.Transparency = Settings.recording and 1 or 0.85
                            part.CanCollide = false
                        end
                    end
                end
            end
        end
    end)
    gui.Destroying:Connect(restoreHitboxes)

    local extraCard2 = aimSub:Card("♻️ Revive, necessidades e hitbox", "♻️", 2)
    extraCard2:Toggle("Auto-reviver (volta ao local da morte)", false, function(on)
        extra2.AutoRevive = on
        notify(on and "Auto-reviver ativado" or "Auto-reviver desativado")
    end)
    extraCard2:Toggle("Estamina, fome e sede travadas (cliente)", false, function(on)
        extra2.LockNeeds = on
        notify(on and "Necessidades travadas" or "Necessidades liberadas")
    end)
    extraCard2:Toggle("Hitbox maior nos inimigos (cliente)", false, function(on)
        extra2.Hitbox = on
        if not on then restoreHitboxes() end
        notify(on and "Hitbox maior ativada" or "Hitbox restaurada")
    end)
    extraCard2:Slider("Tamanho da hitbox", 2, 25, 8, function(v) extra2.HitboxSize = v end)
    extraCard2:Note("Auto-reviver: não ressuscita no servidor. Quando você renasce, ele te devolve ao ponto onde morreu e limpa localmente flags de caído/ragdoll. Necessidades: só funcionam se o jogo guardar esses valores no cliente; se fome/sede contarem para cima, deixe desligado. Hitbox: só muda o que o seu cliente enxerga, então depende de o jogo validar o tiro no cliente.")
    end

    do
    -- ===== Arma: sem recuo/dispersão e troca de som dos tiros =====
    local gunCfg = {NoRecoil = false, SoundOn = false, SoundId = "", Vol = 100, Pitch = 100}
    local RECOIL_TERMS = {"recoil", "recuo", "kick", "spread", "dispers", "sway", "bloom", "camshake", "screenshake"}
    local function recoilLike(n)
        n = string.lower(tostring(n))
        for _, t in ipairs(RECOIL_TERMS) do
            if string.find(n, t, 1, true) then return true end
        end
        return false
    end
    local recoilTbl = setmetatable({}, {__mode = "k"})
    local recoilVal = setmetatable({}, {__mode = "k"})
    local recoilAttr = setmetatable({}, {__mode = "k"})
    local recoilConns = setmetatable({}, {__mode = "k"})
    local recoilSeen = setmetatable({}, {__mode = "k"})

    local function zeroTable(t, depth, seen)
        if depth > 3 or seen[t] then return end
        seen[t] = true
        for k, v in pairs(t) do
            if type(k) == "string" and recoilLike(k) then
                local zero
                if type(v) == "number" then zero = 0
                elseif typeof(v) == "Vector3" then zero = Vector3.zero
                elseif typeof(v) == "Vector2" then zero = Vector2.zero end
                if zero ~= nil then
                    local saved = recoilTbl[t]
                    if not saved then saved = {} recoilTbl[t] = saved end
                    if saved[k] == nil then saved[k] = v end
                    pcall(function() t[k] = zero end)
                end
            elseif type(v) == "table" then
                zeroTable(v, depth + 1, seen)
            end
        end
    end
    local function requireAndZero(moduleScript)
        recoilSeen[moduleScript] = true
        local ok, mod = pcall(require, moduleScript)
        if ok and type(mod) == "table" then zeroTable(mod, 0, {}) end
    end
    local function applyNoRecoil(tool)
        local list = tool:GetDescendants()
        table.insert(list, tool)
        for _, d in ipairs(list) do
            if (d:IsA("IntValue") or d:IsA("NumberValue")) and recoilLike(d.Name) then
                if recoilVal[d] == nil then recoilVal[d] = d.Value end
                if d.Value ~= 0 then d.Value = 0 end
                if not recoilConns[d] then
                    recoilConns[d] = d:GetPropertyChangedSignal("Value"):Connect(function()
                        if gunCfg.NoRecoil and d.Value ~= 0 then d.Value = 0 end
                    end)
                end
            elseif d:IsA("ModuleScript") and not recoilSeen[d] then
                requireAndZero(d)
            end
            if not d:IsA("BasePart") then
                for attr, v in pairs(d:GetAttributes()) do
                    if type(v) == "number" and recoilLike(attr) and v ~= 0 then
                        local saved = recoilAttr[d]
                        if not saved then saved = {} recoilAttr[d] = saved end
                        if saved[attr] == nil then saved[attr] = v end
                        d:SetAttribute(attr, 0)
                    end
                end
            end
        end
        if not recoilSeen[tool] then
            recoilSeen[tool] = true
            local tname = string.lower(tool.Name)
            for _, d in ipairs(game:GetService("ReplicatedStorage"):GetDescendants()) do
                if d:IsA("ModuleScript") and not recoilSeen[d] and string.find(string.lower(d.Name), tname, 1, true) then
                    requireAndZero(d)
                end
            end
        end
    end
    local function restoreRecoil()
        for t, saved in pairs(recoilTbl) do
            for k, v in pairs(saved) do pcall(function() t[k] = v end) end
            recoilTbl[t] = nil
        end
        for d, v in pairs(recoilVal) do
            if d.Parent then d.Value = v end
            recoilVal[d] = nil
        end
        for inst, saved in pairs(recoilAttr) do
            for attr, v in pairs(saved) do pcall(function() inst:SetAttribute(attr, v) end) end
            recoilAttr[inst] = nil
        end
    end

    local sndOrig = setmetatable({}, {__mode = "k"})
    local SKIP_SND = {"reload", "recarreg", "equip", "draw", "empty", "vazio", "click", "pump", "bolt"}
    local function normSoundId(s)
        s = (tostring(s or ""):gsub("%s+", ""))
        if s == "" then return "" end
        if s:match("^%d+$") then return "rbxassetid://" .. s end
        return s
    end
    local function patchSound(snd)
        if not snd:IsA("Sound") then return end
        local lname = string.lower(snd.Name)
        for _, w in ipairs(SKIP_SND) do
            if string.find(lname, w, 1, true) then return end
        end
        local o = sndOrig[snd]
        if not o then
            o = {Id = snd.SoundId, Vol = snd.Volume, Speed = snd.PlaybackSpeed}
            sndOrig[snd] = o
        end
        local id = normSoundId(gunCfg.SoundId)
        if id ~= "" and snd.SoundId ~= id then snd.SoundId = id end
        snd.Volume = o.Vol * gunCfg.Vol / 100
        snd.PlaybackSpeed = o.Speed * gunCfg.Pitch / 100
    end
    local function restoreSounds()
        for snd, o in pairs(sndOrig) do
            if snd.Parent then
                snd.SoundId, snd.Volume, snd.PlaybackSpeed = o.Id, o.Vol, o.Speed
            end
            sndOrig[snd] = nil
        end
    end

    local hookedTool, hookedConn
    task.spawn(function()
        while gui.Parent do
            task.wait(0.25)
            local char = player.Character
            local tool = char and char:FindFirstChildOfClass("Tool")
            if tool and gunCfg.NoRecoil then applyNoRecoil(tool) end
            if tool and gunCfg.SoundOn then
                if tool ~= hookedTool then
                    if hookedConn then hookedConn:Disconnect() end
                    hookedTool = tool
                    hookedConn = tool.DescendantAdded:Connect(function(d)
                        if gunCfg.SoundOn then patchSound(d) end
                    end)
                end
                for _, d in ipairs(tool:GetDescendants()) do patchSound(d) end
            end
        end
    end)

    local gunCard = aimSub:Card("🔫 Arma: recuo e som", "🔫", 2)
    gunCard:Toggle("Sem recuo e dispersão (cliente)", false, function(on)
        gunCfg.NoRecoil = on
        if not on then restoreRecoil() end
        notify(on and "Sem recuo ativado" or "Recuo restaurado")
    end)
    gunCard:Toggle("Trocar som dos tiros", false, function(on)
        gunCfg.SoundOn = on
        if not on then restoreSounds() end
        notify(on and "Som dos tiros personalizado" or "Sons originais restaurados")
    end)
    gunCard:TextBox("ID do som (número ou rbxassetid://):", "Vazio mantém o som original", "", function(t)
        gunCfg.SoundId = t
    end)
    gunCard:Slider("Volume do tiro (%)", 0, 300, 100, function(v) gunCfg.Vol = v end)
    gunCard:Slider("Tom do tiro (%)", 50, 200, 100, function(v) gunCfg.Pitch = v end)
    gunCard:Note("Sem recuo zera valores, atributos e campos de módulo da arma equipada com nomes como recoil, recuo, kick, spread e sway. Se o recuo for aplicado direto na câmera por um script do jogo, isso não pega. Som: troca só sons que ficam dentro da ferramenta; o ID precisa ser um áudio que o jogo consiga tocar.")
    end

    extraCard:Note(hasHook
        and "Vida e munição agem no cliente: só valem se o jogo calcular isso localmente. Silent Aim e Bala Mágica redirecionam raycast e mouse das armas. Chance abaixo de 100% deixa o padrão de acerto menos perfeito."
        or "Seu executor não tem hookmetamethod/getnamecallmethod/checkcaller: Silent Aim e Bala Mágica ficam indisponíveis. Vida e munição infinitas continuam funcionando no cliente.")

    do
    -- ===== Teleporte até jogadores =====
    local tpSub = P.Players:SubTab("📍 Teleporte")
    local tpCard = tpSub:Card("Teleporte até jogador", "📍", 1)
    local tpCfg = {Gradual = true, Speed = 70}
    local tpTargets, tpSelected, tpBack, tpBusy = {}, 1, nil, false
    local tpDropdown

    local function tpRefresh()
        local prev = tpTargets[tpSelected] and tpTargets[tpSelected].Name
        tpTargets = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player then table.insert(tpTargets, p) end
        end
        table.sort(tpTargets, function(a, b) return a.DisplayName:lower() < b.DisplayName:lower() end)
        local labels, idx = {}, 1
        for i, p in ipairs(tpTargets) do
            labels[i] = string.format("%s (@%s)", p.DisplayName, p.Name)
            if p.Name == prev then idx = i end
        end
        tpSelected = idx
        if tpDropdown then
            tpDropdown:SetOptions(#labels > 0 and labels or {"Nenhum outro jogador"}, idx)
        end
    end

    -- Move o carro (se você estiver dirigindo) ou o personagem. Instantâneo ou gradual.
    local function tpMove(buildDest)
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not hum or not root or hum.Health <= 0 then notify("Personagem indisponível") return false end
        local vroot, vmodel = Settings.getDrivenCar()
        local subject = vmodel or char
        local velRoot = vroot or root
        local startCF = subject:GetPivot()
        local destPos = buildDest(vmodel ~= nil)
        if not destPos then return false end
        tpBack = startCF
        local rot = startCF.Rotation
        if tpCfg.Gradual then
            if tpBusy then notify("Teleporte em andamento") return false end
            tpBusy = true
            task.spawn(function()
                -- Viagem guiada por velocidade: a posição que o servidor vê muda de forma coerente com a
                -- velocidade do corpo, em vez de saltos. Sem colisão durante o trajeto.
                local saved = {}
                local prevPlatform = hum.PlatformStand
                if not vmodel then hum.PlatformStand = true end
                local startT = os.clock()
                while gui.Parent and subject.Parent and hum.Parent and hum.Health > 0 do
                    local dt = RunService.Heartbeat:Wait()
                    for _, d in ipairs(subject:GetDescendants()) do
                        if d:IsA("BasePart") then
                            if saved[d] == nil then saved[d] = d.CanCollide end
                            d.CanCollide = false
                        end
                    end
                    local delta = destPos - subject:GetPivot().Position
                    if delta.Magnitude <= math.max(3, tpCfg.Speed * dt * 1.5) or os.clock() - startT > 120 then break end
                    velRoot.AssemblyLinearVelocity = delta.Unit * tpCfg.Speed
                    velRoot.AssemblyAngularVelocity = Vector3.zero
                end
                velRoot.AssemblyLinearVelocity = Vector3.zero
                if subject.Parent and hum.Health > 0 then
                    local left = destPos - subject:GetPivot().Position
                    if left.Magnitude <= 6 then subject:PivotTo(CFrame.new(destPos) * rot) end
                end
                for d, v in pairs(saved) do
                    if d.Parent then d.CanCollide = v end
                end
                if not vmodel then hum.PlatformStand = prevPlatform end
                tpBusy = false
            end)
        else
            subject:PivotTo(CFrame.new(destPos) * rot)
            velRoot.AssemblyLinearVelocity = Vector3.zero
        end
        return true
    end

    local function tpGoTo(target)
        local targetRoot = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
        if not targetRoot then notify("Jogador ou personagem indisponível") return end
        local ok = tpMove(function(inCar)
            local offset = inCar and Vector3.new(6, 3, 10) or Vector3.new(3, 2, 3)
            return (targetRoot.CFrame * CFrame.new(offset)).Position
        end)
        if ok then notify("Teleportando até " .. target.DisplayName) end
    end

    Settings.tpMoveTo = function(pos) return tpMove(function() return pos end) end

    tpDropdown = tpCard:Dropdown("Jogador:", {"Carregando..."}, 1, function(_, i) tpSelected = i end)
    tpCard:Button("Ir até o jogador selecionado", "IR ATÉ", function()
        tpGoTo(tpTargets[tpSelected])
    end)
    tpCard:Button("Ir até o jogador mais próximo", "PRÓXIMO", function()
        local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not myRoot then notify("Personagem indisponível") return end
        local best, bestDist
        for _, p in ipairs(tpTargets) do
            local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
            if r and h and h.Health > 0 then
                local d = (r.Position - myRoot.Position).Magnitude
                if not bestDist or d < bestDist then best, bestDist = p, d end
            end
        end
        if best then tpGoTo(best) else notify("Nenhum jogador vivo encontrado") end
    end)
    tpCard:Button("Voltar à posição anterior", "VOLTAR", function()
        if not tpBack then notify("Nenhuma posição anterior salva") return end
        local target = tpBack.Position
        if tpMove(function() return target end) then notify("Voltando à posição anterior") end
    end)
    tpCard:Button("Atualizar lista", "ATUALIZAR", function() tpRefresh() end)
    tpCard:Toggle("Teleporte gradual (menos suspeito)", true, function(on) tpCfg.Gradual = on end)
    tpCard:Slider("Velocidade do teleporte gradual", 30, 300, 70, function(v) tpCfg.Speed = v end)
    tpCard:Note("Se você estiver dirigindo, o carro inteiro é levado junto. O modo gradual viaja por velocidade, sem colisão no trajeto, em vez de saltar: a posição que o servidor vê acompanha a velocidade do corpo. Se ainda der flag, baixe a velocidade para perto da de caminhada ou do carro. Voltar usa o mesmo caminho e alterna entre as duas posições.")
    Players.PlayerAdded:Connect(function() task.defer(tpRefresh) end)
    Players.PlayerRemoving:Connect(function() task.defer(tpRefresh) end)
    tpRefresh()
    end

    do
    -- ===== ESP Pro: visual refinado =====
    local proSub = P.Players:SubTab("✨ ESP Pro")
    local proCard = proSub:Card("ESP Pro", "✨", 1)
    local pro = {
        Enabled = false, Corners = true, Filled = false, Name = true, Info = true,
        Health = true, Tracer = false, TracerFrom = 1, VisColor = true, Chams = false,
        MaxDistance = 1500, Thickness = 2, ColorMode = 1,
    }
    local proObjects = {}
    local proRoot = new("Frame", {Name = "KawanESPPro", BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1), ZIndex = 20}, crossGui)
    local VIS_COLOR, HID_COLOR = Color3.fromRGB(90, 255, 160), Color3.fromRGB(255, 85, 105)
    local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
    local proRay = RaycastParams.new()
    proRay.FilterType = Enum.RaycastFilterType.Exclude
    proRay.RespectCanCollide = true

    local function proLine(parent)
        local f = new("Frame", {BorderSizePixel = 0, Visible = false, ZIndex = 22}, parent)
        new("UIStroke", {Color = BLACK, Thickness = 1, Transparency = 0.45}, f)
        return f
    end
    local function proText(size, anchorY, z)
        return new("TextLabel", {BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = size,
            TextColor3 = WHITE, TextStrokeColor3 = BLACK, TextStrokeTransparency = 0.35,
            AnchorPoint = Vector2.new(0.5, anchorY), Size = UDim2.fromOffset(180, size + 4),
            Visible = false, ZIndex = z}, proRoot)
    end
    local function makeProObject()
        local o = {corners = {}, visT = 0, vis = true}
        o.fill = new("Frame", {BorderSizePixel = 0, BackgroundTransparency = 0.88, Visible = false, ZIndex = 21}, proRoot)
        for i = 1, 8 do o.corners[i] = proLine(proRoot) end
        o.tracer = new("Frame", {BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 21}, proRoot)
        o.hpBack = new("Frame", {BorderSizePixel = 0, BackgroundColor3 = Color3.fromRGB(8, 8, 10),
            BackgroundTransparency = 0.2, Visible = false, ZIndex = 22}, proRoot)
        new("UIStroke", {Color = BLACK, Thickness = 1, Transparency = 0.3}, o.hpBack)
        o.hpFill = new("Frame", {BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
            Size = UDim2.fromScale(1, 1), ZIndex = 23}, o.hpBack)
        o.hpText = new("TextLabel", {BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10,
            TextColor3 = WHITE, TextStrokeColor3 = BLACK, TextStrokeTransparency = 0.35,
            AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(32, 12), Visible = false, ZIndex = 24,
            TextXAlignment = Enum.TextXAlignment.Right}, proRoot)
        o.tag = proText(12, 1, 24)
        o.info = proText(11, 0, 24)
        return o
    end
    local function proHide(o)
        o.fill.Visible = false
        for _, l in ipairs(o.corners) do l.Visible = false end
        o.tracer.Visible, o.hpBack.Visible, o.hpText.Visible = false, false, false
        o.tag.Visible, o.info.Visible = false, false
    end
    local function proDestroy(o)
        for _, k in ipairs({"fill", "tracer", "hpBack", "hpText", "tag", "info", "chams"}) do
            if o[k] then pcall(function() o[k]:Destroy() end) o[k] = nil end
        end
        for _, l in ipairs(o.corners or {}) do pcall(function() l:Destroy() end) end
        o.corners = nil
    end
    local function proClear()
        for target, o in pairs(proObjects) do
            proDestroy(o)
            proObjects[target] = nil
        end
    end
    local function setLine(l, color, px, py, sx, sy)
        l.Position = UDim2.fromOffset(math.floor(px), math.floor(py))
        l.Size = UDim2.fromOffset(math.ceil(sx), math.ceil(sy))
        l.BackgroundColor3 = color
        l.Visible = true
    end

    local function updatePro()
        if not pro.Enabled then
            if next(proObjects) then proClear() end
            return
        end
        local cam = workspace.CurrentCamera
        if not cam then return end
        local myChar = player.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local viewport = cam.ViewportSize
        local now = os.clock()
        for _, target in ipairs(Players:GetPlayers()) do
            if target ~= player then
                local char = target.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local head = char and char:FindFirstChild("Head")
                local root = char and char:FindFirstChild("HumanoidRootPart")
                local o = proObjects[target]
                local drawn = false
                if hum and head and root and hum.Health > 0 then
                    local origin = cam.CFrame.Position
                    local dist = ((myRoot and myRoot.Position or origin) - root.Position).Magnitude
                    if dist <= pro.MaxDistance then
                        local topP = cam:WorldToViewportPoint(head.Position + Vector3.new(0, head.Size.Y / 2 + 0.3, 0))
                        local botP = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 3.1, 0))
                        local h = botP.Y - topP.Y
                        if topP.Z > 0 and botP.Z > 0 and h > 4 then
                            drawn = true
                            if not o then o = makeProObject() proObjects[target] = o end
                            local w = h * 0.52
                            local cx = (topP.X + botP.X) / 2
                            local x, y = cx - w / 2, topP.Y
                            if now - o.visT > 0.12 then
                                o.visT = now
                                local ignore = {char}
                                if myChar then table.insert(ignore, myChar) end
                                proRay.FilterDescendantsInstances = ignore
                                o.vis = workspace:Raycast(origin, root.Position - origin, proRay) == nil
                            end
                            local color
                            if pro.ColorMode == 1 then
                                color = o.vis and VIS_COLOR or HID_COLOR
                            elseif pro.ColorMode == 2 then
                                color = VIS_COLOR
                            elseif pro.ColorMode == 3 then
                                color = accent
                            else
                                color = (target.Team and target.Team.TeamColor.Color) or accent
                            end

                            local t = pro.Thickness
                            local L = math.max(6, math.min(w, h) * 0.28)
                            local lh = pro.Corners and L or w
                            local lv = pro.Corners and L or h
                            local c = o.corners
                            setLine(c[1], color, x, y, lh, t)
                            setLine(c[2], color, x, y, t, lv)
                            setLine(c[3], color, x + w - lh, y, lh, t)
                            setLine(c[4], color, x + w - t, y, t, lv)
                            setLine(c[5], color, x, y + h - t, lh, t)
                            setLine(c[6], color, x, y + h - lv, t, lv)
                            setLine(c[7], color, x + w - lh, y + h - t, lh, t)
                            setLine(c[8], color, x + w - t, y + h - lv, t, lv)

                            if pro.Filled then
                                o.fill.Position = UDim2.fromOffset(x, y)
                                o.fill.Size = UDim2.fromOffset(w, h)
                                o.fill.BackgroundColor3 = color
                                o.fill.Visible = true
                            else
                                o.fill.Visible = false
                            end

                            if pro.Health then
                                local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                                o.hpBack.Position = UDim2.fromOffset(x - 7, y)
                                o.hpBack.Size = UDim2.fromOffset(4, h)
                                o.hpFill.Size = UDim2.fromScale(1, frac)
                                o.hpFill.BackgroundColor3 = Color3.fromHSV(frac * 0.33, 0.85, 1)
                                o.hpBack.Visible = true
                                o.hpText.Position = UDim2.fromOffset(x - 10, y + h * (1 - frac))
                                o.hpText.Text = tostring(math.floor(hum.Health + 0.5))
                                o.hpText.Visible = true
                            else
                                o.hpBack.Visible, o.hpText.Visible = false, false
                            end

                            if pro.Name then
                                o.tag.Position = UDim2.fromOffset(cx, y - 3)
                                o.tag.Text = target.DisplayName
                                o.tag.Visible = true
                            else
                                o.tag.Visible = false
                            end
                            if pro.Info then
                                local parts = {math.floor(dist + 0.5) .. "m"}
                                local tool = char:FindFirstChildOfClass("Tool")
                                if tool then table.insert(parts, tool.Name) end
                                o.info.Position = UDim2.fromOffset(cx, y + h + 2)
                                o.info.Text = table.concat(parts, "  •  ")
                                o.info.TextColor3 = color
                                o.info.Visible = true
                            else
                                o.info.Visible = false
                            end

                            if pro.Tracer then
                                local sx = viewport.X / 2
                                local sy = pro.TracerFrom == 1 and viewport.Y or (pro.TracerFrom == 2 and viewport.Y / 2 or 0)
                                local ex, ey = cx, y + h
                                local dx, dy = ex - sx, ey - sy
                                local len = math.sqrt(dx * dx + dy * dy)
                                o.tracer.Position = UDim2.fromOffset((sx + ex) / 2, (sy + ey) / 2)
                                o.tracer.Size = UDim2.fromOffset(len, 1.4)
                                o.tracer.Rotation = math.deg(math.atan2(dy, dx))
                                o.tracer.BackgroundColor3 = color
                                o.tracer.Visible = len > 1
                            else
                                o.tracer.Visible = false
                            end

                            if pro.Chams and not Settings.recording then
                                if not o.chams or not o.chams.Parent then
                                    o.chams = new("Highlight", {Name = "KawanProChams", Adornee = char,
                                        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
                                        FillTransparency = 0.65, OutlineTransparency = 0}, char)
                                end
                                o.chams.FillColor = color
                                o.chams.OutlineColor = color:Lerp(WHITE, 0.5)
                            elseif o.chams then
                                o.chams:Destroy()
                                o.chams = nil
                            end
                        end
                    end
                end
                if not drawn and o then
                    if hum and hum.Health > 0 and char then
                        proHide(o)
                    else
                        proDestroy(o)
                        proObjects[target] = nil
                    end
                end
            end
        end
    end
    local proConn = RunService.RenderStepped:Connect(updatePro)
    Players.PlayerRemoving:Connect(function(target)
        if proObjects[target] then proDestroy(proObjects[target]) proObjects[target] = nil end
    end)
    gui.Destroying:Connect(function()
        proConn:Disconnect()
        proClear()
    end)

    proCard:Toggle("Ativar ESP Pro", false, function(on)
        pro.Enabled = on
        if not on then proClear() end
    end)
    proCard:Toggle("Caixa em cantos (desligado = caixa completa)", true, function(on) pro.Corners = on end)
    proCard:Toggle("Caixa preenchida", false, function(on) pro.Filled = on end)
    proCard:Toggle("Nome", true, function(on) pro.Name = on end)
    proCard:Toggle("Distância e arma", true, function(on) pro.Info = on end)
    proCard:Toggle("Barra de vida com número", true, function(on) pro.Health = on end)
    local PRO_PRESETS = {
        {"Verde", Color3.fromRGB(90, 255, 160)}, {"Vermelho", Color3.fromRGB(255, 85, 105)},
        {"Azul", Color3.fromRGB(90, 160, 255)}, {"Amarelo", Color3.fromRGB(255, 225, 90)},
        {"Roxo", Color3.fromRGB(180, 110, 255)}, {"Ciano", Color3.fromRGB(80, 240, 255)},
        {"Laranja", Color3.fromRGB(255, 150, 60)}, {"Rosa", Color3.fromRGB(255, 120, 200)},
        {"Branco", Color3.fromRGB(255, 255, 255)},
    }
    local hidNames, visNames = {}, {}
    for idx, preset in ipairs(PRO_PRESETS) do hidNames[idx] = preset[1] visNames[idx] = preset[1] end
    table.insert(visNames, "Personalizada")
    local customRGB = {255, 255, 255}
    local visIdx = 1
    local function applyVisColor()
        if visIdx <= #PRO_PRESETS then
            VIS_COLOR = PRO_PRESETS[visIdx][2]
        else
            VIS_COLOR = Color3.fromRGB(customRGB[1], customRGB[2], customRGB[3])
        end
    end
    proCard:Dropdown("Modo de cor:", {"Por visibilidade", "Cor fixa", "Cor do tema", "Cor da equipe"}, 1,
        function(_, i) pro.ColorMode = i end)
    proCard:Dropdown("Cor visível / fixa:", visNames, 1, function(_, i) visIdx = i applyVisColor() end)
    proCard:Dropdown("Cor atrás da parede:", hidNames, 2, function(_, i) HID_COLOR = PRO_PRESETS[i][2] end)
    proCard:Slider("Personalizada: vermelho", 0, 255, 255, function(x) customRGB[1] = x applyVisColor() end)
    proCard:Slider("Personalizada: verde", 0, 255, 255, function(x) customRGB[2] = x applyVisColor() end)
    proCard:Slider("Personalizada: azul", 0, 255, 255, function(x) customRGB[3] = x applyVisColor() end)
    proCard:Toggle("Chams (brilho através das paredes)", false, function(on) pro.Chams = on end)
    proCard:Toggle("Linha até o jogador", false, function(on) pro.Tracer = on end)
    proCard:Dropdown("Origem da linha:", {"Baixo", "Centro", "Topo"}, 1, function(_, i) pro.TracerFrom = i end)
    proCard:Slider("Espessura da caixa", 1, 4, 2, function(v) pro.Thickness = v end)
    proCard:Slider("Distância máxima", 100, 3000, 1500, function(v) pro.MaxDistance = v end)
    proCard:Note("Caixa e barra seguem a cabeça e os pés do personagem, então não tremem com a animação. Modo de cor: por visibilidade usa um raycast da câmera até o alvo (cor visível e cor atrás da parede); cor fixa usa só a cor visível/fixa; escolha Personalizada nesse menu para usar os três sliders RGB. Chams existem no máximo 31 por vez no Roblox.")
    end

    do
        -- ===== Vantagens: visão, câmera, interação e carro =====
        local Lighting = game:GetService("Lighting")
        local vSub = P.Tools:SubTab("🧰 Vantagens")
        local visCard = vSub:Card("Visão e câmera", "👁", 1)
        local useCard = vSub:Card("Interação e carro", "🧰", 2)
        local v = {Fullbright = false, NoFog = false, FovOn = false, Fov = 90, Zoom = false, NoFx = false,
            Instant = false, Turbo = false, TurboMult = 150}
        local fbSaved, fogSaved, fovSaved, zoomSaved
        local fxSaved = setmetatable({}, {__mode = "k"})
        local promptSaved = setmetatable({}, {__mode = "k"})
        local seatSaved = setmetatable({}, {__mode = "k"})

        local function restoreFullbright()
            if fbSaved then
                for k, val in pairs(fbSaved) do pcall(function() Lighting[k] = val end) end
                fbSaved = nil
            end
        end
        local function restoreFog()
            if fogSaved then
                pcall(function() Lighting.FogEnd, Lighting.FogStart = fogSaved.FogEnd, fogSaved.FogStart end)
                if fogSaved.Atmo and fogSaved.Atmo.Parent then fogSaved.Atmo.Density = fogSaved.Density end
                fogSaved = nil
            end
        end
        local function restoreFx()
            for fx, enabled in pairs(fxSaved) do
                if fx.Parent then fx.Enabled = enabled end
                fxSaved[fx] = nil
            end
        end
        local function restorePrompts()
            for p, o in pairs(promptSaved) do
                if p.Parent then p.HoldDuration = o end
                promptSaved[p] = nil
            end
        end
        local function restoreSeats()
            for seat, o in pairs(seatSaved) do
                if seat.Parent then seat.MaxSpeed, seat.Torque = o.Max, o.Torque end
                seatSaved[seat] = nil
            end
        end
        local function patchPrompt(p)
            if p:IsA("ProximityPrompt") then
                if promptSaved[p] == nil then promptSaved[p] = p.HoldDuration end
                p.HoldDuration = 0
            end
        end

        local FX_CLASSES = {BlurEffect = true, ColorCorrectionEffect = true, BloomEffect = true,
            SunRaysEffect = true, DepthOfFieldEffect = true}
        local function sweepFx(container)
            for _, d in ipairs(container:GetChildren()) do
                if FX_CLASSES[d.ClassName] and d.Enabled then
                    if fxSaved[d] == nil then fxSaved[d] = true end
                    d.Enabled = false
                end
            end
        end

        RunService.Heartbeat:Connect(function()
            if v.Fullbright then
                if not fbSaved then
                    fbSaved = {Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime,
                        GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient,
                        OutdoorAmbient = Lighting.OutdoorAmbient}
                end
                Lighting.Brightness = 2
                Lighting.ClockTime = 14
                Lighting.GlobalShadows = false
                Lighting.Ambient = Color3.fromRGB(180, 180, 180)
                Lighting.OutdoorAmbient = Color3.fromRGB(180, 180, 180)
            end
            if v.NoFog then
                if not fogSaved then
                    fogSaved = {FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart}
                    local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
                    if atmo then fogSaved.Atmo, fogSaved.Density = atmo, atmo.Density end
                end
                Lighting.FogEnd = 1e6
                Lighting.FogStart = 1e5
                if fogSaved.Atmo and fogSaved.Atmo.Parent then fogSaved.Atmo.Density = 0 end
            end
        end)
        RunService.RenderStepped:Connect(function()
            if v.FovOn then
                local cam = workspace.CurrentCamera
                if cam then cam.FieldOfView = v.Fov end
            end
        end)
        task.spawn(function()
            while gui.Parent do
                task.wait(0.3)
                if v.NoFx then
                    sweepFx(Lighting)
                    local cam = workspace.CurrentCamera
                    if cam then sweepFx(cam) end
                end
                if v.Turbo then
                    local _, _, seat = Settings.getDrivenCar()
                    if seat and seat:IsA("VehicleSeat") then
                        local o = seatSaved[seat]
                        if not o then
                            o = {Max = seat.MaxSpeed, Torque = seat.Torque}
                            seatSaved[seat] = o
                        end
                        seat.MaxSpeed = o.Max * v.TurboMult / 100
                        seat.Torque = o.Torque * v.TurboMult / 100
                    end
                end
            end
        end)
        workspace.DescendantAdded:Connect(function(d)
            if v.Instant then patchPrompt(d) end
        end)
        gui.Destroying:Connect(function()
            restoreFullbright() restoreFog() restoreFx() restorePrompts() restoreSeats()
            if fovSaved and workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = fovSaved end
            if zoomSaved then player.CameraMaxZoomDistance = zoomSaved end
        end)

        visCard:Toggle("Fullbright (sem escuridão)", false, function(on)
            v.Fullbright = on
            if not on then restoreFullbright() end
        end)
        visCard:Toggle("Sem neblina", false, function(on)
            v.NoFog = on
            if not on then restoreFog() end
        end)
        visCard:Toggle("Sem efeitos de tela (blur, flash, cor)", false, function(on)
            v.NoFx = on
            if not on then restoreFx() end
        end)
        visCard:Toggle("Campo de visão personalizado", false, function(on)
            v.FovOn = on
            local cam = workspace.CurrentCamera
            if on and cam then fovSaved = fovSaved or cam.FieldOfView end
            if not on and cam and fovSaved then cam.FieldOfView = fovSaved fovSaved = nil end
        end)
        visCard:Slider("Campo de visão (FOV)", 40, 120, 90, function(x) v.Fov = x end)
        visCard:Toggle("Zoom livre da câmera (terceira pessoa distante)", false, function(on)
            v.Zoom = on
            if on then
                zoomSaved = zoomSaved or player.CameraMaxZoomDistance
                player.CameraMaxZoomDistance = 500
            elseif zoomSaved then
                player.CameraMaxZoomDistance = zoomSaved
                zoomSaved = nil
            end
        end)
        visCard:Note("Tudo aqui é local: só muda o que o seu cliente enxerga. Se o jogo reescrever iluminação ou FOV, o menu reaplica a cada quadro.")

        useCard:Toggle("Interação instantânea (sem segurar)", false, function(on)
            v.Instant = on
            if on then
                task.spawn(function()
                    local n = 0
                    for _, d in ipairs(workspace:GetDescendants()) do
                        patchPrompt(d)
                        n += 1
                        if n % 800 == 0 then task.wait() end
                    end
                end)
            else
                restorePrompts()
            end
        end)
        useCard:Toggle("Turbo do carro (VehicleSeat)", false, function(on)
            v.Turbo = on
            if not on then restoreSeats() end
        end)
        useCard:Slider("Turbo do carro (%)", 100, 500, 150, function(x) v.TurboMult = x end)
        useCard:Note("Interação instantânea zera o tempo de segurar de todo ProximityPrompt do mapa; o servidor ainda decide se a ação vale. Turbo sobe velocidade máxima e torque de carros que usam VehicleSeat; carros com sistema próprio de física não respondem.")
    end

    local cs = sub:Card("Formato", "📐", 2)
    cs:Slider("Comprimento", 2, 30, cfg.size, function(v) cfg.size = v layout() end)
    cs:Slider("Distância do centro", 0, 20, cfg.gap, function(v) cfg.gap = v layout() end)
    cs:Slider("Espessura", 1, 6, cfg.thick, function(v) cfg.thick = v layout() end)

    local deaths, aliveSince = 0, os.clock()
    local function hook(char)
        aliveSince = os.clock()
        local h = char:WaitForChild("Humanoid", 5)
        if h then h.Died:Connect(function() deaths += 1 end) end
    end
    if player.Character then task.spawn(hook, player.Character) end
    player.CharacterAdded:Connect(hook)

    local st = P.Pvp:SubTab("📈 Sessão")
    local stats = st:Card("Estatísticas", "📈", 1):List()
    task.spawn(function()
        while gui.Parent do
            local lines = {"Mortes na sessão: " .. deaths, "Tempo vivo: " .. fmtTime(os.clock() - aliveSince)}
            local ls = player:FindFirstChild("leaderstats")
            if ls then
                for _, v in ipairs(ls:GetChildren()) do
                    if v:IsA("ValueBase") then table.insert(lines, v.Name .. ": " .. tostring(v.Value)) end
                end
            end
            stats.Text = table.concat(lines, "\n")
            task.wait(0.5)
        end
    end)
end

do
    local act = P.Rp:SubTab("💬 Ações")
    local em = act:Card("Emotes", "💃", 1)
    local emotes = {"dance", "dance2", "dance3", "wave", "point", "cheer", "laugh", "salute"}
    local emIdx = 1
    em:Dropdown("Emote:", emotes, 1, function(_, i) emIdx = i end)
    em:Button("Executar emote", "EXECUTAR", function() sayInChat("/e " .. emotes[emIdx]) end)
    em:Note("Usa o comando /e do chat padrão do Roblox.")
end

do
    -- Isola os controles de movimentos/veículos em uma função própria.
    -- Isso evita estourar o limite de 200 registradores locais do Luau
    -- no escopo principal durante a criação de favoriteCard.
    local function buildExclusiveMovements()
    local sub = P.Exclusivos:SubTab("🚀 Movimentos")
    local airCard = sub:Card("Movimentos especiais", "🪽", 1)
    local jumpCard = sub:Card("Pulo reforçado", "⬆️", 2)
    local extraMoveCard = sub:Card("Mobilidade extra", "⚡", 1)
    local vehicleCard = sub:Card("Modo helicóptero", "🚁", 2)
    local supermanCard = sub:Card("Modo Superman", "🦸", 1)

    local getMoveCharacter
    local supermanEnabled, supermanConn = false, nil
    local supermanVelocity, supermanGyro = nil, nil
    local supermanCfg = {Speed = 35, Vert = 25, Response = 6, Upright = false}
    local function stopSuperman()
        supermanEnabled = false
        MobilePad.Hide()
        if supermanConn then supermanConn:Disconnect(); supermanConn = nil end
        if supermanVelocity then supermanVelocity:Destroy(); supermanVelocity = nil end
        if supermanGyro then supermanGyro:Destroy(); supermanGyro = nil end
    end
    local function startSuperman()
        local _, hum, root = getMoveCharacter()
        if not hum or not root or hum.Health <= 0 then notify("Personagem ainda não carregou") return end
        stopSuperman()
        supermanEnabled = true
        MobilePad.Show("SUPERMAN")
        supermanVelocity = Instance.new("BodyVelocity")
        supermanVelocity.Name = "KawanSupermanVelocity"
        supermanVelocity.MaxForce = Vector3.new(1e7, 1e7, 1e7)
        supermanVelocity.P = 16000
        supermanVelocity.Parent = root
        supermanGyro = Instance.new("BodyGyro")
        supermanGyro.Name = "KawanSupermanGyro"
        supermanGyro.MaxTorque = Vector3.new(1e7, 1e7, 1e7)
        supermanGyro.P = 12000
        supermanGyro.D = 700
        supermanGyro.Parent = root
        local current = Vector3.zero
        supermanConn = RunService.RenderStepped:Connect(function(dt)
            local _, currentHum, currentRoot = getMoveCharacter()
            local cam = workspace.CurrentCamera
            if not supermanEnabled or not currentHum or not currentRoot or currentHum.Health <= 0 or not cam then
                stopSuperman()
                return
            end
            local forward = ((UIS:IsKeyDown(Enum.KeyCode.W) or MobilePad.Down("forward")) and 1 or 0) - ((UIS:IsKeyDown(Enum.KeyCode.S) or MobilePad.Down("back")) and 1 or 0)
            local side = ((UIS:IsKeyDown(Enum.KeyCode.D) or MobilePad.Down("right")) and 1 or 0) - ((UIS:IsKeyDown(Enum.KeyCode.A) or MobilePad.Down("left")) and 1 or 0)
            local vertical = ((UIS:IsKeyDown(Enum.KeyCode.Space) or MobilePad.Down("up")) and 1 or 0) - ((UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.C) or MobilePad.Down("down")) and 1 or 0)
            local direction = cam.CFrame.LookVector * forward + cam.CFrame.RightVector * side
            if direction.Magnitude > 1 then direction = direction.Unit end
            local target = direction * supermanCfg.Speed + Vector3.new(0, vertical * supermanCfg.Vert, 0)
            current = current:Lerp(target, 1 - math.exp(-dt * supermanCfg.Response))
            supermanVelocity.Velocity = current
            local look = cam.CFrame.LookVector
            if supermanCfg.Upright then
                look = Vector3.new(look.X, 0, look.Z)
                if look.Magnitude < 1e-3 then look = currentRoot.CFrame.LookVector end
            end
            supermanGyro.CFrame = CFrame.lookAt(currentRoot.Position, currentRoot.Position + look)
        end)
        notify(UIS.TouchEnabled and not UIS.KeyboardEnabled and "Superman ativado • use os botões na tela" or "Modo Superman ativado • W/A/S/D, Espaço sobe, Ctrl desce")
    end

    local airWalkEnabled, airWalkPlatform, airWalkConn = false, nil, nil
    local wallRunEnabled, wallRunConn = false, nil
    local wallRunOldAutoRotate = nil
    local jumpBoostEnabled = false
    local jumpBoostPower = 110
    local savedJumpPower = nil
    local infiniteJumpEnabled, slowFallEnabled, sprintEnabled = false, false, false
    local savedWalkSpeed = nil
    local slowFallConn = nil
    local vehicleFlyEnabled, vehicleFlyConn = false, nil
    local vehicleFlightSpeedKmh = 1000
    local vehicleFlightSpeed = (vehicleFlightSpeedKmh / 3.6) / 0.28
    local activeVehicleRoot, vehicleVelocity, vehicleGyro = nil, nil, nil
    local antiFlipEnabled, antiFlipGyro, antiFlipConn = false, nil, nil
    local markedPosition = nil

    getMoveCharacter = function()
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        return char, hum, root
    end

    local function stopAirWalk()
        airWalkEnabled = false
        if airWalkConn then airWalkConn:Disconnect(); airWalkConn = nil end
        if airWalkPlatform then airWalkPlatform:Destroy(); airWalkPlatform = nil end
    end

    local function startAirWalk()
        local char, hum, root = getMoveCharacter()
        if not char or not hum or not root then notify("Personagem ainda não carregou") return end
        stopAirWalk()
        local platform = Instance.new("Part")
        platform.Name = "KawanAirWalkPlatform"
        platform.Size = Vector3.new(7, 0.7, 7)
        platform.Transparency = 1
        platform.Anchored = true
        platform.CanCollide = true
        platform.CanTouch = false
        platform.CanQuery = false
        platform.Parent = workspace
        airWalkPlatform = platform
        airWalkEnabled = true
        airWalkConn = RunService.RenderStepped:Connect(function()
            local _, currentHum, currentRoot = getMoveCharacter()
            if not airWalkEnabled or not airWalkPlatform or not airWalkPlatform.Parent then
                stopAirWalk()
                return
            end
            if not currentHum or not currentRoot or currentHum.Health <= 0 then
                stopAirWalk()
                return
            end
            airWalkPlatform.CFrame = CFrame.new(currentRoot.Position - Vector3.new(0, 3.6, 0))
        end)
        notify("Air Walk ativado • plataforma invisível sob seus pés")
    end

    local function stopWallRun()
        wallRunEnabled = false
        if wallRunConn then wallRunConn:Disconnect(); wallRunConn = nil end
        local _, hum = getMoveCharacter()
        if hum and wallRunOldAutoRotate ~= nil then hum.AutoRotate = wallRunOldAutoRotate end
        wallRunOldAutoRotate = nil
    end

    local function startWallRun()
        local char, hum, root = getMoveCharacter()
        if not char or not hum or not root then notify("Personagem ainda não carregou") return end
        stopWallRun()
        wallRunEnabled = true
        wallRunOldAutoRotate = hum.AutoRotate
        hum.AutoRotate = false
        wallRunConn = RunService.Heartbeat:Connect(function()
            if not wallRunEnabled then return end
            local currentChar, currentHum, currentRoot = getMoveCharacter()
            if not currentChar or not currentHum or not currentRoot or currentHum.Health <= 0 then
                stopWallRun()
                return
            end
            local moveDir = currentHum.MoveDirection
            if moveDir.Magnitude < 0.15 then return end
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {currentChar}
            local rightHit = workspace:Raycast(currentRoot.Position, currentRoot.CFrame.RightVector * 3.2, params)
            local leftHit = workspace:Raycast(currentRoot.Position, -currentRoot.CFrame.RightVector * 3.2, params)
            local hit
            if rightHit and rightHit.Instance and rightHit.Instance.CanCollide then hit = rightHit end
            if leftHit and leftHit.Instance and leftHit.Instance.CanCollide
                and (not hit or leftHit.Distance < hit.Distance) then hit = leftHit end
            if hit then
                local tangent = moveDir - hit.Normal * moveDir:Dot(hit.Normal)
                if tangent.Magnitude > 0.1 then
                    tangent = tangent.Unit
                    currentRoot.AssemblyLinearVelocity = tangent * 42 + Vector3.new(0, 7, 0)
                    currentRoot.CFrame = CFrame.lookAt(currentRoot.Position, currentRoot.Position + tangent, hit.Normal)
                    currentHum:ChangeState(Enum.HumanoidStateType.Freefall)
                end
            end
        end)
        notify("Wall Run ativado • corra próximo de uma parede")
    end

    local function applyJumpBoost()
        local _, hum = getMoveCharacter()
        if not hum then return end
        if jumpBoostEnabled then
            if savedJumpPower == nil then savedJumpPower = hum.JumpPower end
            hum.UseJumpPower = true
            hum.JumpPower = jumpBoostPower
        else
            if savedJumpPower ~= nil then hum.JumpPower = savedJumpPower end
            savedJumpPower = nil
        end
    end

    local jumpRequestConn = UIS.JumpRequest:Connect(function()
        if not infiniteJumpEnabled then return end
        local _, hum = getMoveCharacter()
        if hum and hum.Health > 0 and hum.FloorMaterial == Enum.Material.Air then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)

    local function applySprint(on)
        local _, hum = getMoveCharacter()
        if not hum then return end
        if on then
            if savedWalkSpeed == nil then savedWalkSpeed = hum.WalkSpeed end
            hum.WalkSpeed = math.max(savedWalkSpeed, 16) * 1.65
        else
            if savedWalkSpeed ~= nil then hum.WalkSpeed = savedWalkSpeed end
            savedWalkSpeed = nil
        end
    end

    local function setSlowFall(on)
        slowFallEnabled = on
        if slowFallConn then slowFallConn:Disconnect(); slowFallConn = nil end
        if on then
            slowFallConn = RunService.Heartbeat:Connect(function()
                local _, hum, root = getMoveCharacter()
                if hum and root and hum.Health > 0 and hum.FloorMaterial == Enum.Material.Air then
                    local v = root.AssemblyLinearVelocity
                    if v.Y < -18 then root.AssemblyLinearVelocity = Vector3.new(v.X, -18, v.Z) end
                end
            end)
        end
    end

    local function dashForward()
        local _, hum, root = getMoveCharacter()
        if not hum or not root or hum.Health <= 0 then notify("Personagem ainda não carregou") return end
        local direction = hum.MoveDirection
        if direction.Magnitude < 0.1 then
            local cam = workspace.CurrentCamera
            direction = cam and Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z) or root.CFrame.LookVector
        end
        if direction.Magnitude > 0.1 then
            direction = direction.Unit
            local current = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.new(direction.X * 72, math.max(current.Y, 8), direction.Z * 72)
        end
    end

    local function removeVehicleFlight()
        if vehicleFlyConn then vehicleFlyConn:Disconnect(); vehicleFlyConn = nil end
        if vehicleVelocity then vehicleVelocity:Destroy(); vehicleVelocity = nil end
        if vehicleGyro then vehicleGyro:Destroy(); vehicleGyro = nil end
        activeVehicleRoot = nil
    end

    local function findDrivenVehicle()
        local _, hum = getMoveCharacter()
        local seat = hum and hum.SeatPart
        if not seat or not seat:IsA("VehicleSeat") then return nil end
        local model = seat:FindFirstAncestorOfClass("Model")
        local root = seat.AssemblyRootPart or (model and (model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")))
        if root and root:IsA("BasePart") then return root end
        return nil
    end

    local heliCollisionGroup = "KawanHeli_" .. tostring(player.UserId)
    local heliCollisionSaved = {}
    local heliCollisionModel, heliCollisionAddedConn = nil, nil
    local function restoreHeliSelfCollision()
        if heliCollisionAddedConn then
            heliCollisionAddedConn:Disconnect()
            heliCollisionAddedConn = nil
        end
        for part, oldGroup in pairs(heliCollisionSaved) do
            if part and part.Parent then
                pcall(function()
                    PhysicsService:SetPartCollisionGroup(part, oldGroup)
                end)
            end
        end
        table.clear(heliCollisionSaved)
        heliCollisionModel = nil
    end

    local function enableHeliSelfCollisionFilter(model)
        restoreHeliSelfCollision()
        if not model then return end
        local ok = pcall(function()
            PhysicsService:RegisterCollisionGroup(heliCollisionGroup)
        end)

        pcall(function()
            PhysicsService:CollisionGroupSetCollidable(heliCollisionGroup, heliCollisionGroup, false)
        end)
        local function assignPart(obj)
            if obj and obj:IsA("BasePart") and heliCollisionSaved[obj] == nil then
                local oldGroup = obj.CollisionGroup
                heliCollisionSaved[obj] = oldGroup
                pcall(function()
                    PhysicsService:SetPartCollisionGroup(obj, heliCollisionGroup)
                end)
            end
        end
        for _, obj in ipairs(model:GetDescendants()) do
            assignPart(obj)
        end
        heliCollisionModel = model
        heliCollisionAddedConn = model.DescendantAdded:Connect(assignPart)
    end

    local function stopVehicleFly()
        vehicleFlyEnabled = false
        MobilePad.Hide()
        removeVehicleFlight()
        restoreHeliSelfCollision()
    end

    local function startVehicleFly()
        local root = findDrivenVehicle()
        if not root then
            notify("Entre no banco do motorista (VehicleSeat) antes de ativar")
            return
        end
        removeVehicleFlight()
        local _, driverHum = getMoveCharacter()
        local driverSeat = driverHum and driverHum.SeatPart
        local vehicleModel = driverSeat and driverSeat:FindFirstAncestorOfClass("Model")
        if vehicleModel then
            enableHeliSelfCollisionFilter(vehicleModel)
        end
        activeVehicleRoot = root
        vehicleFlyEnabled = true
        MobilePad.Show("CARRO / HELICÓPTERO")
        vehicleVelocity = Instance.new("BodyVelocity")
        vehicleVelocity.Name = "KawanVehicleFlyVelocity"
        vehicleVelocity.MaxForce = Vector3.new(1e7, 1e7, 1e7)
        vehicleVelocity.P = 18000
        vehicleVelocity.Velocity = Vector3.zero
        vehicleVelocity.Parent = root
        vehicleGyro = Instance.new("BodyGyro")
        vehicleGyro.Name = "KawanVehicleFlyGyro"
        vehicleGyro.MaxTorque = Vector3.new(1e7, 1e7, 1e7)
        vehicleGyro.P = 14000
        vehicleGyro.D = 900
        vehicleGyro.CFrame = root.CFrame
        vehicleGyro.Parent = root
        vehicleFlyConn = RunService.RenderStepped:Connect(function()
            if not vehicleFlyEnabled then return end
            local currentRoot = findDrivenVehicle()
            if not currentRoot or currentRoot ~= activeVehicleRoot or not currentRoot.Parent then
                stopVehicleFly()
                notify("Voo do carro desligado • veículo não está mais sob seu controle")
                return
            end
            local cam = workspace.CurrentCamera
            if not cam then return end
            
            local forward = ((UIS:IsKeyDown(Enum.KeyCode.W) or MobilePad.Down("forward")) and 1 or 0) - ((UIS:IsKeyDown(Enum.KeyCode.S) or MobilePad.Down("back")) and 1 or 0)
            local side = ((UIS:IsKeyDown(Enum.KeyCode.D) or MobilePad.Down("right")) and 1 or 0) - ((UIS:IsKeyDown(Enum.KeyCode.A) or MobilePad.Down("left")) and 1 or 0)
            local vertical = ((UIS:IsKeyDown(Enum.KeyCode.Space) or MobilePad.Down("up")) and 1 or 0) - ((UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.C) or MobilePad.Down("down")) and 1 or 0)
            local direction = cam.CFrame.LookVector * forward + cam.CFrame.RightVector * side + Vector3.new(0, vertical, 0)
            if direction.Magnitude > 1 then direction = direction.Unit end
            vehicleVelocity.Velocity = direction * vehicleFlightSpeed
            local look = Vector3.new(cam.CFrame.LookVector.X, cam.CFrame.LookVector.Y, cam.CFrame.LookVector.Z)
            if look.Magnitude > 0.05 then

                local _, currentHum = getMoveCharacter()
                local seat = currentHum and currentHum.SeatPart
                if seat and seat:IsA("VehicleSeat") then
                    local seatRelativeRotation = currentRoot.CFrame:ToObjectSpace(seat.CFrame).Rotation
                    local desiredSeatFrame = CFrame.lookAt(
                        currentRoot.Position,
                        currentRoot.Position + look.Unit
                    )
                    vehicleGyro.CFrame = desiredSeatFrame * seatRelativeRotation:Inverse()
                else
                    vehicleGyro.CFrame = CFrame.lookAt(
                        currentRoot.Position,
                        currentRoot.Position + look.Unit
                    )
                end
            end
        end)
        notify(UIS.TouchEnabled and not UIS.KeyboardEnabled and "Voo do veículo ativado • use os botões na tela" or "Carro voador ativado • W/S/A/D, Espaço sobe, Ctrl desce")
    end

    airCard:Toggle("Air Walk • flutuar no ar", false, function(on)
        if on then startAirWalk() else stopAirWalk() notify("Air Walk desativado") end
    end)
    airCard:Toggle("Wall Run • correr nas paredes", false, function(on)
        if on then startWallRun() else stopWallRun() notify("Wall Run desativado") end
    end)
    
    local blinkDistance = 16
    local blinkCooldown = false
    airCard:Slider("Distância do Blink", 5, 30, blinkDistance, function(value)
        blinkDistance = value
    end)
    airCard:Button("Blink • teleporte curto", "BLINK", function()
        local _, hum, root = getMoveCharacter()
        local cam = workspace.CurrentCamera
        if not hum or not root or hum.Health <= 0 or not cam then
            notify("Personagem ainda não carregou")
            return
        end
        if blinkCooldown then
            notify("Blink recarregando")
            return
        end
        local direction = cam.CFrame.LookVector
        if direction.Magnitude < 0.05 then return end
        direction = direction.Unit
        local origin = root.Position
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {player.Character}
        local hit = workspace:Raycast(origin, direction * blinkDistance, params)
        local travel = hit and math.max(0, hit.Distance - 3) or blinkDistance
        if travel < 3 then
            notify("Há um obstáculo muito perto")
            return
        end
        local destination = origin + direction * travel
        local oldVelocity = root.AssemblyLinearVelocity
        player.Character:PivotTo(CFrame.new(destination, destination + Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)))
        root.AssemblyLinearVelocity = Vector3.new(oldVelocity.X * 0.25, math.clamp(oldVelocity.Y, -20, 20), oldVelocity.Z * 0.25)
        blinkCooldown = true
        notify("Blink realizado")
        task.delay(2, function() blinkCooldown = false end)
    end)
    airCard:Note("Air Walk cria uma plataforma invisível sob o personagem. Wall Run funciona ao correr perto de uma parede. Blink faz um teleporte curto na direção da câmera e para antes de obstáculos.")

    jumpCard:Toggle("Pulo reforçado", false, function(on)
        jumpBoostEnabled = on
        applyJumpBoost()
        notify(on and "Pulo reforçado ativado" or "Pulo restaurado")
    end)
    jumpCard:Slider("Força do pulo", 60, 180, jumpBoostPower, function(value)
        jumpBoostPower = value
        if jumpBoostEnabled then applyJumpBoost() end
    end)

    extraMoveCard:Toggle("Pulo infinito", false, function(on)
        infiniteJumpEnabled = on
        notify(on and "Pulo infinito ativado" or "Pulo infinito desativado")
    end)
    extraMoveCard:Toggle("Queda lenta", false, function(on)
        setSlowFall(on)
        notify(on and "Queda lenta ativada" or "Queda lenta desativada")
    end)
    extraMoveCard:Toggle("Corrida rápida", false, function(on)
        sprintEnabled = on
        applySprint(on)
        notify(on and "Corrida rápida ativada" or "Velocidade restaurada")
    end)
    extraMoveCard:Button("Dash para frente", "DASH", dashForward)
    local chargedJumpReady = true
    extraMoveCard:Button("Salto carregado VIP", "SALTO", function()
        local _, hum, root = getMoveCharacter()
        if not hum or not root or hum.Health <= 0 then notify("Personagem ainda não carregou") return end
        if not chargedJumpReady then notify("Salto carregado recarregando") return end
        chargedJumpReady = false
        local velocity = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(velocity.X, 92, velocity.Z)
        notify("Salto carregado! • recarga de 3 segundos")
        task.delay(3, function() chargedJumpReady = true end)
    end)
    extraMoveCard:Note("Dash também funciona no ar. Salto carregado dá um impulso vertical forte e tem recarga própria. Queda lenta reduz a velocidade de descida.")

    vehicleCard:Toggle("Ativar modo helicóptero", false, function(on)
        if on then startVehicleFly() else stopVehicleFly(); notify("Carro voador desativado") end
    end)
    vehicleCard:Slider("Velocidade do helicóptero (km/h)", 100, 1000, vehicleFlightSpeedKmh, function(value)
        vehicleFlightSpeedKmh = value
        vehicleFlightSpeed = (value / 3.6) / 0.28
    end)
    vehicleCard:Note("No modo helicóptero, peças do próprio veículo deixam de colidir entre si; colisões com o mapa continuam ativas. W/S/A/D controlam a direção, Espaço sobe e Ctrl desce. 1000 km/h é o alvo configurável; a velocidade real depende da física do veículo e do servidor.")

    supermanCard:Toggle("Voar como Superman", false, function(on)
        if on then startSuperman() else stopSuperman(); notify("Modo Superman desativado") end
    end)
    supermanCard:Slider("Velocidade do voo", 5, 140, supermanCfg.Speed, function(value) supermanCfg.Speed = value end)
    supermanCard:Slider("Velocidade vertical (subir e descer)", 5, 100, supermanCfg.Vert, function(value) supermanCfg.Vert = value end)
    supermanCard:Slider("Resposta (baixo = suave, alto = seco)", 1, 20, supermanCfg.Response, function(value) supermanCfg.Response = value end)
    supermanCard:Dropdown("Postura do corpo:", {"Superman (inclina para a câmera)", "Em pé (só gira para os lados)"}, 1,
        function(_, i) supermanCfg.Upright = (i == 2) end)
    supermanCard:Note("Voo livre do personagem com direção da câmera. Espaço sobe, Ctrl ou C desce. A velocidade horizontal e a vertical são separadas, a resposta controla o quanto o voo acelera e freia aos poucos, e a postura define se o corpo inclina como o Superman ou fica em pé.")

    local vehicleExtraCard = sub:Card("Extras do veículo", "🏎️", 1)
    local nearbyVehicleCard = sub:Card("Carros próximos", "🚘", 2)
    local pointCard = sub:Card("Ponto marcado", "📍", 3)

    -- Scanner e seletor: permite escolher um veículo encontrado na lista.
    local nearbyVehiclesLabel = nearbyVehicleCard:List()
    local nearbyVehicleModels = {}
    local selectedNearbyVehicle = nil
    local vehicleOptions = {"Atualize a lista primeiro"}
    local nearbyVehicleDropdown = nearbyVehicleCard:Dropdown("Escolher veículo:", vehicleOptions, 1, function(_, index)
        selectedNearbyVehicle = nearbyVehicleModels[index]
        local chosen = selectedNearbyVehicle
        if chosen then
            notify("Selecionado: " .. chosen.Name)
        end
    end)

    local function scanNearbyVehicles()
        local _, _, playerRoot = getMoveCharacter()
        if not playerRoot then
            nearbyVehiclesLabel.Text = "Personagem ainda não carregou."
            return
        end

        local found, seen = {}, {}
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("Model") and not seen[obj] then
                local seat = obj:FindFirstChildWhichIsA("VehicleSeat", true)
                if seat then
                    local root = obj.PrimaryPart or seat
                    local distance = (root.Position - playerRoot.Position).Magnitude
                    if distance <= 500 then
                        seen[obj] = true
                        table.insert(found, {model = obj, distance = distance})
                    end
                end
            end
        end

        table.sort(found, function(a, b) return a.distance < b.distance end)
        nearbyVehicleModels = {}
        local lines, options = {}, {}
        for i = 1, math.min(#found, 30) do
            local item = found[i]
            nearbyVehicleModels[i] = item.model
            options[i] = string.format("%02d. %s • %.0f studs", i, item.model.Name, item.distance)
            table.insert(lines, options[i])
        end
        if #options == 0 then
            nearbyVehicleModels = {}
            options = {"Nenhum veículo encontrado"}
            selectedNearbyVehicle = nil
            nearbyVehiclesLabel.Text = "Nenhum veículo com VehicleSeat encontrado em até 500 studs."
        else
            selectedNearbyVehicle = nearbyVehicleModels[1]
            nearbyVehiclesLabel.Text = table.concat(lines, "\n")
                .. (#found > 30 and string.format("\n... e mais %d veículo(s).", #found - 30) or "")
        end
        nearbyVehicleDropdown:SetOptions(options, 1)
        notify(string.format("Scanner encontrou %d veículo(s) próximo(s)", #found))
    end

    nearbyVehicleCard:Button("Atualizar lista de veículos", "ATUALIZAR", scanNearbyVehicles)
    nearbyVehicleCard:Button("Confirmar seleção", "SELECIONAR", function()
        if not selectedNearbyVehicle or not selectedNearbyVehicle.Parent then
            notify("Atualize a lista e escolha um veículo primeiro")
            return
        end
        notify("Veículo selecionado: " .. selectedNearbyVehicle.Name)
    end)
    nearbyVehicleCard:Button("Puxar veículo selecionado (somente seu)", "PUXAR MEU CARRO", function()
        local model = selectedNearbyVehicle
        if not model or not model.Parent then
            notify("Atualize a lista e selecione um veículo primeiro")
            return
        end
        local _, _, charRoot = getMoveCharacter()
        if not charRoot then
            notify("Personagem ainda não carregou")
            return
        end
        local seat = model:FindFirstChildWhichIsA("VehicleSeat", true)
        local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        local ownerId = model:GetAttribute("OwnerUserId") or model:GetAttribute("OwnerId") or model:GetAttribute("CreatorUserId")
        local isYourCar = (seat and humanoid and seat.Occupant == humanoid)
            or (tonumber(ownerId) == player.UserId)
        if not isYourCar then
            notify("Só é possível puxar um veículo que você esteja dirigindo ou que esteja marcado como seu")
            return
        end
        local target = charRoot.CFrame * CFrame.new(0, 0, -14)
        local ok = pcall(function() model:PivotTo(target) end)
        if ok then
            notify("Pedido para puxar seu veículo enviado; o servidor pode impedir o reposicionamento")
        else
            notify("Não foi possível reposicionar esse veículo")
        end
    end)
    nearbyVehicleCard:Note("Escolha um carro na lista e use PUXAR MEU CARRO. Por segurança, o botão só tenta reposicionar um veículo que você esteja dirigindo ou que tenha seu UserId no atributo de dono. O servidor do jogo pode bloquear ou reverter o movimento.")

    local turboEnabled, turboConn = false, nil
    local turboTargetKmh = 1000
    local function setTurbo(on)
        turboEnabled = on
        if turboConn then turboConn:Disconnect(); turboConn = nil end
        if not on then
            notify("Turbo desligado")
            return
        end
        if not findDrivenVehicle() then
            turboEnabled = false
            notify("Entre no veículo como motorista primeiro")
            return
        end
        turboConn = RunService.Heartbeat:Connect(function(dt)
            if not turboEnabled then return end
            local root = findDrivenVehicle()
            if not root then
                turboEnabled = false
                if turboConn then turboConn:Disconnect(); turboConn = nil end
                notify("Turbo desligado • você saiu do banco do motorista")
                return
            end
            local seat = (select(1, getMoveCharacter()))
            local hum = seat and seat:FindFirstChildOfClass("Humanoid")
            local vehicleSeat = hum and hum.SeatPart
            if not vehicleSeat or not vehicleSeat:IsA("VehicleSeat") then return end

            if vehicleFlyEnabled or vehicleSeat.ThrottleFloat <= 0.05 then return end

            local forward = Vector3.new(vehicleSeat.CFrame.LookVector.X, 0, vehicleSeat.CFrame.LookVector.Z)
            if forward.Magnitude < 0.05 then return end
            forward = forward.Unit

            local targetStudsPerSecond = (turboTargetKmh / 3.6) / 0.28
            local current = root.AssemblyLinearVelocity
            local horizontal = Vector3.new(current.X, 0, current.Z)
            local forwardSpeed = horizontal:Dot(forward)

            if forwardSpeed < targetStudsPerSecond then
                local nextSpeed = math.min(targetStudsPerSecond, math.max(0, forwardSpeed) + 600 * dt)
                local lateral = horizontal - forward * forwardSpeed
                root.AssemblyLinearVelocity = forward * nextSpeed + lateral + Vector3.new(0, current.Y, 0)
            end
        end)
        notify("Turbo ativado • alvo de " .. turboTargetKmh .. " km/h")
    end

    airCard:Toggle("Turbo contínuo", false, setTurbo)
    airCard:Slider("Velocidade máxima do turbo (km/h)", 100, 1000, turboTargetKmh, function(value)
        turboTargetKmh = value
        if turboEnabled then notify("Turbo ajustado para " .. value .. " km/h") end
    end)
    airCard:Note("O turbo fica em Movimentos especiais. Entre no veículo e mantenha W/acelerador; 1000 km/h é um alvo teórico e depende da física e do servidor.")

    vehicleExtraCard:Button("Turbo / Nitro", "NITRO", function()
        local root = findDrivenVehicle()
        if not root then notify("Entre no veículo como motorista primeiro") return end
        local forward = root.CFrame.LookVector
        local current = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(forward.X * 145, math.max(current.Y, 8), forward.Z * 145)
        notify("Nitro ativado!")
    end)
    vehicleExtraCard:Toggle("Anti-capotamento", false, function(on)
        antiFlipEnabled = on
        if antiFlipConn then antiFlipConn:Disconnect(); antiFlipConn = nil end
        if antiFlipGyro then antiFlipGyro:Destroy(); antiFlipGyro = nil end
        if on then
            antiFlipConn = RunService.Heartbeat:Connect(function()
                local root = findDrivenVehicle()
                if not root then
                    if antiFlipGyro then antiFlipGyro:Destroy(); antiFlipGyro = nil end
                    return
                end
                if not antiFlipGyro or antiFlipGyro.Parent ~= root then
                    if antiFlipGyro then antiFlipGyro:Destroy() end
                    antiFlipGyro = Instance.new("BodyGyro")
                    antiFlipGyro.Name = "KawanAntiFlipGyro"
                    antiFlipGyro.MaxTorque = Vector3.new(0, 0, 0)
                    antiFlipGyro.P = 4500
                    antiFlipGyro.D = 450
                    antiFlipGyro.Parent = root
                end
                antiFlipGyro.MaxTorque = Vector3.new(1e6, 0, 1e6)
                local _, yaw = root.CFrame:ToOrientation()
                antiFlipGyro.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
            end)
        end
        notify(on and "Anti-capotamento ativado" or "Anti-capotamento desativado")
    end)
    vehicleExtraCard:Button("Drift lateral", "DRIFT", function()
        local root = findDrivenVehicle()
        if not root then notify("Entre no veículo como motorista primeiro") return end
        local side = root.CFrame.RightVector
        local current = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = current + side * 65 + root.CFrame.LookVector * 18
        notify("Drift aplicado")
    end)
    
    local earthquakeEnabled, earthquakeConn = false, nil
    vehicleExtraCard:Toggle("Modo terremoto", false, function(on)
        earthquakeEnabled = on
        if earthquakeConn then earthquakeConn:Disconnect(); earthquakeConn = nil end
        if on then
            if not findDrivenVehicle() then earthquakeEnabled = false; notify("Entre no veículo como motorista primeiro"); return end
            local started = os.clock()
            earthquakeConn = RunService.Heartbeat:Connect(function()
                local root = findDrivenVehicle()
                if not earthquakeEnabled or not root then
                    earthquakeEnabled = false
                    if earthquakeConn then earthquakeConn:Disconnect(); earthquakeConn = nil end
                    return
                end
                local t = os.clock() - started
                root.AssemblyAngularVelocity += Vector3.new(math.sin(t * 17) * 1.8, math.sin(t * 11) * 0.8, math.cos(t * 15) * 1.8)
            end)
        end
        notify(on and "Modo terremoto ativado" or "Modo terremoto desligado")
    end)
    vehicleExtraCard:Button("Capotar carro", "CAPOTAR", function()
        local root = findDrivenVehicle()
        if not root then notify("Entre no veículo como motorista primeiro"); return end
        root.AssemblyAngularVelocity = root.CFrame.RightVector * 7 + root.CFrame.LookVector * 2
        root:ApplyImpulse(Vector3.new(0, root.AssemblyMass * 38, 0))
        notify("Capotamento aplicado no seu veículo")
    end)
    local crazyEnabled, crazyConn = false, nil
    vehicleExtraCard:Toggle("Carro descontrolado", false, function(on)
        crazyEnabled = on
        if crazyConn then crazyConn:Disconnect(); crazyConn = nil end
        if on then
            if not findDrivenVehicle() then crazyEnabled = false; notify("Entre no veículo como motorista primeiro"); return end
            local started = os.clock()
            crazyConn = RunService.Heartbeat:Connect(function()
                local root = findDrivenVehicle()
                if not crazyEnabled or not root then
                    crazyEnabled = false
                    if crazyConn then crazyConn:Disconnect(); crazyConn = nil end
                    return
                end
                local t = os.clock() - started
                local side = math.sin(t * 8) * 24
                local forward = math.cos(t * 5) * 18
                local look, right = root.CFrame.LookVector, root.CFrame.RightVector
                local v = root.AssemblyLinearVelocity
                root.AssemblyLinearVelocity = Vector3.new(v.X, v.Y, v.Z) + (look * forward + right * side) * 0.035
                root.AssemblyAngularVelocity += Vector3.new(math.sin(t * 9), math.cos(t * 6) * 0.7, math.cos(t * 8)) * 0.45
            end)
        end
        notify(on and "Carro descontrolado ativado" or "Carro descontrolado desligado")
    end)
    local lockedEnabled, lockedConn = false, nil
    vehicleExtraCard:Toggle("Carro travado", false, function(on)
        lockedEnabled = on
        if lockedConn then lockedConn:Disconnect(); lockedConn = nil end
        if on then
            if not findDrivenVehicle() then lockedEnabled = false; notify("Entre no veículo como motorista primeiro"); return end
            lockedConn = RunService.Heartbeat:Connect(function()
                local root = findDrivenVehicle()
                if not lockedEnabled or not root then
                    lockedEnabled = false
                    if lockedConn then lockedConn:Disconnect(); lockedConn = nil end
                    return
                end
                local v = root.AssemblyLinearVelocity
                root.AssemblyLinearVelocity = Vector3.new(0, v.Y, 0)
                root.AssemblyAngularVelocity = Vector3.zero
            end)
        end
        notify(on and "Veículo travado" or "Veículo liberado")
    end)
    vehicleExtraCard:Button("Freio de mão", "FREAR", function()
        local root = findDrivenVehicle()
        if not root then notify("Entre no veículo como motorista primeiro") return end
        local v = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(0, v.Y, 0)
        root.AssemblyAngularVelocity = Vector3.zero
        notify("Freio de mão aplicado")
    end)
    local cruiseEnabled, cruiseConn, cruiseSpeed = false, nil, 70
    local function setCruiseControl(on)
        cruiseEnabled = on
        if cruiseConn then cruiseConn:Disconnect(); cruiseConn = nil end
        if not on then return end
        local root = findDrivenVehicle()
        if not root then cruiseEnabled = false; notify("Entre no veículo como motorista primeiro"); return end
        local horizontal = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
        cruiseSpeed = math.clamp(horizontal.Magnitude, 35, 120)
        cruiseConn = RunService.Heartbeat:Connect(function()
            local current = findDrivenVehicle()
            if not cruiseEnabled or not current then
                cruiseEnabled = false
                if cruiseConn then cruiseConn:Disconnect(); cruiseConn = nil end
                return
            end
            local direction = Vector3.new(current.CFrame.LookVector.X, 0, current.CFrame.LookVector.Z)
            if direction.Magnitude > 0.05 then
                local v = current.AssemblyLinearVelocity
                current.AssemblyLinearVelocity = direction.Unit * cruiseSpeed + Vector3.new(0, v.Y, 0)
            end
        end)
        notify("Controle de cruzeiro ativado • velocidade mantida")
    end
    vehicleExtraCard:Toggle("Controle de cruzeiro", false, function(on)
        setCruiseControl(on)
    end)
    vehicleExtraCard:Slider("Velocidade de cruzeiro", 35, 120, 70, function(value)
        cruiseSpeed = value
    end)
    vehicleExtraCard:Button("Freio de emergência", "PARAR", function()
        local root = findDrivenVehicle()
        if not root then notify("Entre no veículo como motorista primeiro") return end
        setCruiseControl(false)
        root.AssemblyLinearVelocity = Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
        root.AssemblyAngularVelocity = Vector3.zero
        notify("Freio de emergência aplicado")
    end)
    vehicleExtraCard:Note("Nitro dá impulso, anti-capotamento estabiliza o carro, Drift aplica impulso lateral, Freio de mão reduz a velocidade e o controle de cruzeiro mantém a velocidade escolhida.")

    pointCard:Button("Marcar posição atual", "MARCAR", function()
        local _, hum, root = getMoveCharacter()
        if not root or not hum or hum.Health <= 0 then notify("Personagem não está pronto") return end
        markedPosition = root.CFrame
        notify("Posição marcada! Use Voltar ao ponto para retornar")
    end)
    pointCard:Button("Voltar ao ponto marcado", "VOLTAR", function()
        local _, hum, root = getMoveCharacter()
        if not markedPosition then notify("Marque uma posição primeiro") return end
        if not root or not hum or hum.Health <= 0 then notify("Personagem não está pronto") return end
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = markedPosition + Vector3.new(0, 3, 0)
        notify("Você voltou ao ponto marcado")
    end)

    local vipCard = sub:Card("Habilidades VIP", "👑", 1)
    local vipAuraOn, vipAuraObjects = false, {}
    local vipTrailOn, vipTrailObjects = false, {}
    local waterWalkOn, waterPlatform, waterConn = false, nil, nil
    local landingConn = nil
    local landingFxEnabled = false

    local function clearObjects(list)
        for _, obj in ipairs(list) do
            if obj and obj.Parent then obj:Destroy() end
        end
        table.clear(list)
    end
    local function setVipAura(on)
        vipAuraOn = on
        clearObjects(vipAuraObjects)
        local char, _, root = getMoveCharacter()
        if not on or not char or not root then return end
        local h = Instance.new("Highlight")
        h.Name = "KawanVIPAura"
        h.FillColor = Color3.fromRGB(0, 145, 255)
        h.OutlineColor = Color3.fromRGB(120, 210, 255)
        h.FillTransparency = 0.72
        h.OutlineTransparency = 0.08
        h.Parent = char
        table.insert(vipAuraObjects, h)
        local a = Instance.new("Attachment")
        a.Name = "KawanVIPAuraAttachment"
        a.Parent = root
        table.insert(vipAuraObjects, a)
        local pe = Instance.new("ParticleEmitter")
        pe.Name = "KawanVIPAuraParticles"
        pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
        pe.Rate = 18
        pe.Lifetime = NumberRange.new(0.45, 0.9)
        pe.Speed = NumberRange.new(1, 3)
        pe.SpreadAngle = Vector2.new(180, 180)
        pe.LightEmission = 0.8
        pe.Color = ColorSequence.new(Color3.fromRGB(40, 155, 255), Color3.fromRGB(190, 235, 255))
        pe.Parent = a
        table.insert(vipAuraObjects, pe)
    end
    local function setVipWings(on)
        vipTrailOn = on
        clearObjects(vipTrailObjects)
        local char, _, root = getMoveCharacter()
        if not on or not char or not root then return end
        local a0 = Instance.new("Attachment")
        a0.Position = Vector3.new(-1.1, 0.7, 0.5)
        a0.Parent = root
        local a1 = Instance.new("Attachment")
        a1.Position = Vector3.new(1.1, 0.7, 0.5)
        a1.Parent = root
        for _, pair in ipairs({{a0,a1}}) do
            local trail = Instance.new("Trail")
            trail.Attachment0 = pair[1]
            trail.Attachment1 = pair[2]
            trail.Color = ColorSequence.new(Color3.fromRGB(255, 105, 25), Color3.fromRGB(255, 220, 80))
            trail.Lifetime = 0.35
            trail.LightEmission = 0.9
            trail.Parent = root
            table.insert(vipTrailObjects, trail)
        end
        table.insert(vipTrailObjects, a0)
        table.insert(vipTrailObjects, a1)
    end
    local function waterWalkStop()
        waterWalkOn = false
        if waterConn then waterConn:Disconnect(); waterConn = nil end
        if waterPlatform then waterPlatform:Destroy(); waterPlatform = nil end
    end
    local function waterWalkStart()
        local _, hum, root = getMoveCharacter()
        if not hum or not root then notify("Personagem ainda não carregou") return end
        waterWalkStop()
        local part = Instance.new("Part")
        part.Name = "KawanVIPWaterWalk"
        part.Size = Vector3.new(7, 0.5, 7)
        part.Transparency = 1
        part.Anchored = true
        part.CanCollide = true
        part.CanTouch = false
        part.CanQuery = false
        part.Parent = workspace
        waterPlatform = part
        waterWalkOn = true
        waterConn = RunService.Heartbeat:Connect(function()
            local _, h, r = getMoveCharacter()
            if not waterWalkOn or not h or not r or h.Health <= 0 then waterWalkStop(); return end
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {player.Character, waterPlatform}
            local hit = workspace:Raycast(r.Position, Vector3.new(0, -18, 0), params)
            if hit and hit.Material == Enum.Material.Water then
                waterPlatform.CFrame = CFrame.new(r.Position.X, hit.Position.Y + 0.1, r.Position.Z)
                waterPlatform.CanCollide = true
            else
                waterPlatform.CanCollide = false
                waterPlatform.CFrame = CFrame.new(r.Position - Vector3.new(0, 4, 0))
            end
        end)
    end
    local function landingBurst()
        local _, _, root = getMoveCharacter()
        if not root then return end
        local orb = Instance.new("Part")
        orb.Name = "KawanVIPLandingFX"
        orb.Shape = Enum.PartType.Ball
        orb.Material = Enum.Material.Neon
        orb.Color = Color3.fromRGB(35, 155, 255)
        orb.Transparency = 0.25
        orb.Anchored = true
        orb.CanCollide = false
        orb.CanTouch = false
        orb.CanQuery = false
        orb.Size = Vector3.new(1, 1, 1)
        orb.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.5, 0))
        orb.Parent = workspace
        local tw = TweenService:Create(orb, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size=Vector3.new(12, 1, 12), Transparency=1})
        tw:Play()
        tw.Completed:Connect(function() if orb.Parent then orb:Destroy() end end)
    end
    vipCard:Toggle("Aura elétrica VIP", false, function(on)
        setVipAura(on); notify(on and "Aura VIP ativada" or "Aura VIP desativada")
    end)
    vipCard:Toggle("Asas de fogo / rastro", false, function(on)
        setVipWings(on); notify(on and "Rastro de fogo ativado" or "Rastro desativado")
    end)
    vipCard:Toggle("Passos aquáticos", false, function(on)
        if on then waterWalkStart() else waterWalkStop() end
        notify(on and "Passos aquáticos ativados" or "Passos aquáticos desativados")
    end)
    vipCard:Toggle("Pouso impactante", false, function(on)
        landingFxEnabled = on
        if landingConn then landingConn:Disconnect(); landingConn = nil end
        if on then
            local _, hum = getMoveCharacter()
            if hum then landingConn = hum.StateChanged:Connect(function(_, state)
                if state == Enum.HumanoidStateType.Landed then landingBurst() end
            end) end
        end
        notify(on and "Efeito de pouso ativado" or "Efeito de pouso desativado")
    end)
    vipCard:Note("Efeitos visuais locais para o seu personagem. O pouso cria uma onda azul ao tocar o chão.")

    local garageCard = sub:Card("Garagem VIP", "🅿️", 2)
    local vehicleStyleCard = sub:Card("Estilo e manobras", "✨", 1)
    local savedVehicleModel, savedVehiclePivot = nil, nil
    local hoverEnabled, hoverBody = false, nil
    local neonTrailEnabled, neonTrailObjects = false, {}
    local autoPilotEnabled, autoPilotConn = false, nil

    local function getDrivenModel()
        local root = findDrivenVehicle()
        if not root then return nil, nil end
        return root:FindFirstAncestorOfClass("Model"), root
    end
    local function saveVehicle()
        local model = getDrivenModel()
        if not model then notify("Entre no banco do motorista para salvar") return end
        savedVehicleModel = model
        savedVehiclePivot = model:GetPivot()
        notify("Veículo salvo na garagem desta sessão")
    end
    local function returnVehicle()
        if not savedVehicleModel or not savedVehicleModel.Parent then notify("Nenhum veículo salvo nesta sessão") return end
        local _, _, charRoot = getMoveCharacter()
        if not charRoot then notify("Personagem ainda não carregou") return end
        local seat = savedVehicleModel:FindFirstChildWhichIsA("VehicleSeat", true)
        if seat and seat.Occupant and seat.Occupant ~= (player.Character and player.Character:FindFirstChildOfClass("Humanoid")) then
            notify("Esse veículo está ocupado por outro jogador") return
        end
        local target = charRoot.CFrame * CFrame.new(0, 0, -14)
        pcall(function() savedVehicleModel:PivotTo(target) end)
        notify("Veículo reposicionado perto de você (se a rede permitir)")
    end
    local function setVehicleHover(on)
        hoverEnabled = on
        if hoverBody then hoverBody:Destroy(); hoverBody = nil end
        if not on then return end
        local root = findDrivenVehicle()
        if not root then hoverEnabled = false; notify("Entre no veículo como motorista primeiro"); return end
        hoverBody = Instance.new("BodyPosition")
        hoverBody.Name = "KawanVehicleHover"
        hoverBody.MaxForce = Vector3.new(0, 1e7, 0)
        hoverBody.P = 6500
        hoverBody.D = 900
        hoverBody.Position = root.Position
        hoverBody.Parent = root
        task.spawn(function()
            while hoverEnabled and hoverBody and hoverBody.Parent do
                local current = findDrivenVehicle()
                if not current then break end
                hoverBody.Position = Vector3.new(current.Position.X, current.Position.Y + 1.8, current.Position.Z)
                task.wait(0.08)
            end
            if hoverEnabled then hoverEnabled = false end
            if hoverBody then hoverBody:Destroy(); hoverBody = nil end
        end)
    end
    local function setNeonTrail(on)
        neonTrailEnabled = on
        clearObjects(neonTrailObjects)
        local root = findDrivenVehicle()
        if not on or not root then if on then notify("Entre no veículo como motorista primeiro") end return end
        local a0 = Instance.new("Attachment")
        a0.Position = Vector3.new(-1.2, 0, 1.8)
        a0.Parent = root
        local a1 = Instance.new("Attachment")
        a1.Position = Vector3.new(1.2, 0, 1.8)
        a1.Parent = root
        local tr = Instance.new("Trail")
        tr.Name = "KawanVehicleNeonTrail"
        tr.Attachment0 = a0
        tr.Attachment1 = a1
        tr.Color = ColorSequence.new(Color3.fromRGB(0, 145, 255), Color3.fromRGB(150, 225, 255))
        tr.Lifetime = 0.5
        tr.LightEmission = 1
        tr.Parent = root
        table.insert(neonTrailObjects, tr)
        table.insert(neonTrailObjects, a0)
        table.insert(neonTrailObjects, a1)
    end
    local function vehicleStunt(kind)
        local root = findDrivenVehicle()
        if not root then notify("Entre no veículo como motorista primeiro") return end
        if kind == "pulo" then
            root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + Vector3.new(0, 55, 0)
        elseif kind == "giro" then
            root.AssemblyAngularVelocity = root.CFrame.RightVector * 5
        elseif kind == "hidraulica" then
            root.AssemblyAngularVelocity = root.CFrame.RightVector * -3.5
        end
        notify(kind == "pulo" and "Pulo hidráulico aplicado" or (kind == "giro" and "Giro aéreo aplicado" or "Hidráulica aplicada"))
    end
    local function startAutoPilot()
        local root = findDrivenVehicle()
        if not root then notify("Entre no veículo como motorista primeiro") return end
        if not markedPosition then notify("Marque primeiro um destino com Marcar posição atual") return end
        if autoPilotConn then autoPilotConn:Disconnect(); autoPilotConn = nil end
        autoPilotEnabled = true
        autoPilotConn = RunService.Heartbeat:Connect(function()
            local current = findDrivenVehicle()
            if not autoPilotEnabled or not current or not markedPosition then
                if autoPilotConn then autoPilotConn:Disconnect(); autoPilotConn = nil end
                autoPilotEnabled = false
                return
            end
            local delta = markedPosition.Position - current.Position
            local flat = Vector3.new(delta.X, 0, delta.Z)
            if flat.Magnitude < 12 then
                autoPilotEnabled = false
                autoPilotConn:Disconnect(); autoPilotConn = nil
                current.AssemblyLinearVelocity = Vector3.new(0, current.AssemblyLinearVelocity.Y, 0)
                notify("Destino alcançado")
                return
            end
            local dir = flat.Unit
            current.AssemblyLinearVelocity = Vector3.new(dir.X * 48, current.AssemblyLinearVelocity.Y, dir.Z * 48)
            current.CFrame = CFrame.lookAt(current.Position, current.Position + dir)
        end)
        notify("Piloto automático experimental ativado até o ponto marcado")
    end

    garageCard:Button("Salvar veículo atual", "SALVAR", saveVehicle)
    garageCard:Button("Chamar / retornar veículo salvo", "CHAMAR", returnVehicle)
    garageCard:Button("Piloto automático até o ponto marcado", "PILOTO", startAutoPilot)
    garageCard:Note("Garagem salva o veículo somente durante esta sessão. Reposicionar e dirigir automaticamente dependem da propriedade de rede e das regras do seu jogo.")
    vehicleStyleCard:Toggle("Modo Hover", false, function(on)
        setVehicleHover(on); notify(on and "Hover ativado" or "Hover desativado")
    end)
    vehicleStyleCard:Toggle("Rastro neon azul", false, function(on)
        setNeonTrail(on); notify(on and "Rastro neon ativado" or "Rastro neon desativado")
    end)
    vehicleStyleCard:Button("Pulo hidráulico", "PULAR", function() vehicleStunt("pulo") end)
    vehicleStyleCard:Button("Giro aéreo 360°", "GIRO", function() vehicleStunt("giro") end)
    vehicleStyleCard:Button("Hidráulica dianteira", "HIDRO", function() vehicleStunt("hidraulica") end)
    vehicleStyleCard:Note("O modo helicóptero usa o controle de voo do veículo. Manobras são impulsos físicos do veículo.")

    local vehicleInvisible = false
    local invisibleSaved = {}
    local function setVehicleInvisible(on)
        if on == vehicleInvisible then return end
        if on then
            local model = getDrivenModel()
            if not model then notify("Entre no veículo como motorista primeiro") return end
            table.clear(invisibleSaved)
            for _, obj in ipairs(model:GetDescendants()) do
                if obj:IsA("BasePart") or obj:IsA("Decal") or obj:IsA("Texture") then
                    invisibleSaved[obj] = obj.Transparency
                    obj.Transparency = 1
                end
            end
            vehicleInvisible = true
            notify("Carro invisível ativado (somente na sua tela)")
        else
            for obj, transparency in pairs(invisibleSaved) do
                if obj and obj.Parent then obj.Transparency = transparency end
            end
            table.clear(invisibleSaved)
            vehicleInvisible = false
            notify("A aparência original do veículo foi restaurada")
        end
    end
    local invisibleCard = sub:Card("Carro invisível", "👻", 2)
    invisibleCard:Toggle("Ocultar meu veículo", false, setVehicleInvisible)
    invisibleCard:Note("A transparência é aplicada localmente e pode não ficar invisível para os outros jogadores. Desative para restaurar as peças.")

    local favoriteCard = sub:Card("Atalhos da garagem", "⭐", 1)
    local favoriteVehicles = {}
    local function saveFavorite(slot)
        local model = getDrivenModel()
        if not model then notify("Entre no veículo como motorista primeiro") return end
        favoriteVehicles[slot] = model
        notify("Veículo salvo no atalho " .. slot)
    end
    local function callFavorite(slot)
        local model = favoriteVehicles[slot]
        if not model or not model.Parent then notify("Atalho " .. slot .. " vazio ou veículo removido") return end
        local _, _, charRoot = getMoveCharacter()
        if not charRoot then notify("Personagem ainda não carregou") return end
        local seat = model:FindFirstChildWhichIsA("VehicleSeat", true)
        local ownHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if seat and seat.Occupant and seat.Occupant ~= ownHum then
            notify("Esse veículo está ocupado por outro jogador")
            return
        end
        local ok = pcall(function() model:PivotTo(charRoot.CFrame * CFrame.new(0, 0, -12)) end)
        notify(ok and ("Atalho " .. slot .. " chamado") or "Não foi possível reposicionar o veículo")
    end
    for slot = 1, 3 do
        favoriteCard:Button("Salvar veículo no atalho " .. slot, "SALVAR", function() saveFavorite(slot) end)
        favoriteCard:Button("Chamar veículo do atalho " .. slot, "CHAMAR", function() callFavorite(slot) end)
    end
    favoriteCard:Note("Os atalhos guardam referências durante esta sessão. O reposicionamento depende das permissões de rede e das regras do seu jogo.")

    local vipVehicleCard = sub:Card("Bônus VIP de veículos", "💎", 2)
    vipVehicleCard:Button("Nitro VIP", "VIP NITRO", function()
        local root = findDrivenVehicle()
        if not root then notify("Entre no veículo como motorista primeiro") return end
        local direction = root.CFrame.LookVector
        local velocity = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(direction.X * 190, math.max(velocity.Y, 12), direction.Z * 190)
        notify("Nitro VIP ativado")
    end)
    vipVehicleCard:Toggle("Rastro neon VIP", false, function(on)
        setNeonTrail(on)
        notify(on and "Rastro neon VIP ativado" or "Rastro neon VIP desativado")
    end)
    vipVehicleCard:Button("Pulo VIP do veículo", "PULO VIP", function() vehicleStunt("pulo") end)
    vipVehicleCard:Note("Bônus visuais e impulsos locais. Não concede acesso a veículos bloqueados pelo servidor do jogo.")

    player.CharacterAdded:Connect(function()
        task.wait(0.45)
        if airWalkEnabled then startAirWalk() end
        if wallRunEnabled then startWallRun() end
        if jumpBoostEnabled then savedJumpPower = nil; applyJumpBoost() end
        if sprintEnabled then savedWalkSpeed = nil; applySprint(true) end
        if vipAuraOn then setVipAura(true) end
        if vipTrailOn then setVipWings(true) end
        if landingConn then landingConn:Disconnect(); landingConn = nil end
        local _, newHum = getMoveCharacter()
        if newHum and landingFxEnabled then
            landingConn = newHum.StateChanged:Connect(function(_, state)
                if state == Enum.HumanoidStateType.Landed then landingBurst() end
            end)
        end
    end)
    player.CharacterRemoving:Connect(function()

        if airWalkConn then airWalkConn:Disconnect(); airWalkConn = nil end
        if airWalkPlatform then airWalkPlatform:Destroy(); airWalkPlatform = nil end
        if wallRunConn then wallRunConn:Disconnect(); wallRunConn = nil end
        local oldCharacter = player.Character
        local oldHumanoid = oldCharacter and oldCharacter:FindFirstChildOfClass("Humanoid")
        if oldHumanoid and wallRunOldAutoRotate ~= nil then
            oldHumanoid.AutoRotate = wallRunOldAutoRotate
        end
        wallRunOldAutoRotate = nil
        if savedWalkSpeed ~= nil then
            local oldHum = oldCharacter and oldCharacter:FindFirstChildOfClass("Humanoid")
            if oldHum then oldHum.WalkSpeed = savedWalkSpeed end
        end
        savedWalkSpeed = nil
    end)
    gui.Destroying:Connect(function()
        stopAirWalk()
        stopWallRun()
        jumpBoostEnabled = false
        applyJumpBoost()
        infiniteJumpEnabled = false
        setSlowFall(false)
        sprintEnabled = false
        applySprint(false)
        stopVehicleFly()
        if vehicleInvisible then setVehicleInvisible(false) end
        stopSuperman()
        waterWalkStop()
        setVipAura(false)
        setVipWings(false)
        if landingConn then landingConn:Disconnect(); landingConn = nil end
        if hoverBody then hoverBody:Destroy(); hoverBody = nil end
        hoverEnabled = false
        clearObjects(neonTrailObjects)
        if autoPilotConn then autoPilotConn:Disconnect(); autoPilotConn = nil end
        autoPilotEnabled = false
        antiFlipEnabled = false
        cruiseEnabled = false
        if cruiseConn then cruiseConn:Disconnect(); cruiseConn = nil end
        if antiFlipConn then antiFlipConn:Disconnect(); antiFlipConn = nil end
        if antiFlipGyro then antiFlipGyro:Destroy(); antiFlipGyro = nil end
        if jumpRequestConn then jumpRequestConn:Disconnect(); jumpRequestConn = nil end
    end)
    end -- buildExclusiveMovements
    buildExclusiveMovements()
end


do
    local sub = P.Exclusivos:SubTab("🎥 Cinemático")
    local ghostCard = sub:Card("Modo Fantasma", "👻", 1)
    local cameraCard = sub:Card("Modo Cinematográfico", "🎬", 2)

    -- Modo Fantasma: noclip de verdade. Reaplica CanCollide=false se o jogo tentar religar
    -- (via GetPropertyChangedSignal), empurra o personagem se ele travar parado numa parede
    -- (igual ao Noclip de Movimento), e ao sentar num veículo ghosta o veículo também.
    local ghostEnabled = false
    local ghostSaved = {}
    local ghostPartConns = {}
    local ghostConnections = {}
    local ghostVehicleModel, ghostVehicleConn = nil, nil
    local ghostBlockedFor = 0
    local ghostHeartbeatConn

    local function ghostPart(part)
        if not part:IsA("BasePart") then return end
        if ghostSaved[part] == nil then ghostSaved[part] = part.CanCollide end
        part.CanCollide = false
        if ghostPartConns[part] then return end
        ghostPartConns[part] = part:GetPropertyChangedSignal("CanCollide"):Connect(function()
            if ghostEnabled and part.CanCollide then part.CanCollide = false end
        end)
    end

    local function ghostDescendants(model)
        for _, d in ipairs(model:GetDescendants()) do ghostPart(d) end
    end

    local function restoreGhost()
        for part, oldValue in pairs(ghostSaved) do
            if part and part.Parent then part.CanCollide = oldValue end
        end
        for _, c in pairs(ghostPartConns) do c:Disconnect() end
        table.clear(ghostSaved)
        table.clear(ghostPartConns)
    end

    local function detachGhostVehicle()
        ghostVehicleModel = nil
        if ghostVehicleConn then ghostVehicleConn:Disconnect() ghostVehicleConn = nil end
    end

    local function attachGhostVehicle(model)
        if not model or ghostVehicleModel == model then return end
        ghostVehicleModel = model
        ghostDescendants(model)
        if ghostVehicleConn then ghostVehicleConn:Disconnect() end
        ghostVehicleConn = model.DescendantAdded:Connect(function(d)
            if ghostEnabled then ghostPart(d) end
        end)
    end

    -- Ghosta todo o assembly físico do assento (rodas, chassi e peças soldadas), mesmo quando
    -- o assento fica num sub-model e o Model mais próximo não cobre o carro inteiro.
    local ghostAssemblyTimer = 0
    local function ghostAssembly(seat)
        if not seat then return end
        local ok, parts = pcall(function() return seat:GetConnectedParts(true) end)
        if not ok or not parts then return end
        for _, part in ipairs(parts) do ghostPart(part) end
    end

    local function applyGhostToCharacter(character)
        if not ghostEnabled or not character then return end
        ghostDescendants(character)
    end

    local function setGhost(on)
        ghostEnabled = on
        if on then
            applyGhostToCharacter(player.Character)
            local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            local vehicle = hum and hum.SeatPart and (hum.SeatPart:FindFirstAncestorWhichIsA("Model") or hum.SeatPart.Parent)
            if vehicle then attachGhostVehicle(vehicle) end
            ghostAssembly(hum and hum.SeatPart)
            notify("👻 Modo Fantasma ativado • funciona a pé e em veículos")
        else
            restoreGhost()
            detachGhostVehicle()
            ghostBlockedFor = 0
            notify("Modo Fantasma desativado")
        end
    end

    table.insert(ghostConnections, player.CharacterAdded:Connect(function(character)
        task.wait(0.25)
        if ghostEnabled then applyGhostToCharacter(character) end
    end))

    ghostHeartbeatConn = RunService.Heartbeat:Connect(function(dt)
        if not ghostEnabled then return end
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not hum or not root then return end

        local seat = hum.SeatPart
        if seat then
            local vehicle = seat:FindFirstAncestorWhichIsA("Model") or seat.Parent
            if vehicle then attachGhostVehicle(vehicle) end
            ghostAssemblyTimer += dt
            if ghostAssemblyTimer > 0.4 then
                ghostAssemblyTimer = 0
                ghostAssembly(seat)
            end
        elseif ghostVehicleModel then
            detachGhostVehicle()
            ghostAssemblyTimer = 0
        end

        if not seat and not hum.PlatformStand and hum.MoveDirection.Magnitude > 0.1 then
            local v = root.AssemblyLinearVelocity
            if Vector3.new(v.X, 0, v.Z).Magnitude < hum.WalkSpeed * 0.35 then
                ghostBlockedFor += dt
                if ghostBlockedFor > 0.2 then
                    root.CFrame = root.CFrame + hum.MoveDirection * (hum.WalkSpeed * dt)
                end
            else
                ghostBlockedFor = 0
            end
        else
            ghostBlockedFor = 0
        end
    end)
    table.insert(ghostConnections, ghostHeartbeatConn)

    gui.Destroying:Connect(function()
        for _, c in ipairs(ghostConnections) do pcall(function() c:Disconnect() end) end
    end)

    ghostCard:Toggle("Noclip (personagem + veículo)", false, setGhost)
    ghostCard:Note("Atravessa paredes a pé e dentro de um carro/moto/barco em que esteja sentado. Reaplica a colisão desligada se o jogo tentar religar, e empurra pra frente se travar parado. Mudanças são locais; o servidor do jogo pode limitar o efeito.")

    -- Câmera livre local para gravações e capturas, sem mover o personagem.
    local cameraEnabled = false
    local cameraConnection = nil
    local savedCameraType, savedCameraSubject, savedCameraCFrame
    local savedMouseBehavior, savedMouseIcon
    local heldKeys = {}
    local rotating = false
    local cameraSpeed = 45
    local cameraYaw, cameraPitch = 0, 0
    local playerControls = nil
    local controlsWereDisabled = false

    local function getPlayerControls()
        if playerControls then return playerControls end
        local ok, result = pcall(function()
            local playerModule = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
            return playerModule:GetControls()
        end)
        if ok then playerControls = result end
        return playerControls
    end

    local function stopCinematicCamera()
        cameraEnabled = false
        rotating = false
        heldKeys = {}
        if controlsWereDisabled then
            local controls = getPlayerControls()
            if controls then pcall(function() controls:Enable() end) end
            controlsWereDisabled = false
        end
        if cameraConnection then
            cameraConnection:Disconnect()
            cameraConnection = nil
        end

        local cam = workspace.CurrentCamera
        if cam then
            cam.CameraType = savedCameraType or Enum.CameraType.Custom
            if savedCameraSubject and savedCameraSubject.Parent then
                cam.CameraSubject = savedCameraSubject
            end
            if savedCameraCFrame then cam.CFrame = savedCameraCFrame end
        end
        if savedMouseBehavior then UIS.MouseBehavior = savedMouseBehavior end
        if savedMouseIcon ~= nil then UIS.MouseIconEnabled = savedMouseIcon end
    end

    local function startCinematicCamera()
        local cam = workspace.CurrentCamera
        if not cam then
            notify("Câmera indisponível")
            return
        end

        savedCameraType = cam.CameraType
        savedCameraSubject = cam.CameraSubject
        savedCameraCFrame = cam.CFrame
        savedMouseBehavior = UIS.MouseBehavior
        savedMouseIcon = UIS.MouseIconEnabled

        -- Impede que WASD/Q/E também sejam enviados aos controles do personagem.
        local controls = getPlayerControls()
        if controls then
            local ok = pcall(function() controls:Disable() end)
            controlsWereDisabled = ok
        end

        local rx, ry = cam.CFrame:ToOrientation()
        cameraPitch, cameraYaw = rx, ry
        cameraEnabled = true
        UIS.MouseBehavior = Enum.MouseBehavior.Default
        UIS.MouseIconEnabled = true
        cam.CameraType = Enum.CameraType.Scriptable

        cameraConnection = RunService.RenderStepped:Connect(function(dt)
            if not cameraEnabled then return end
            local currentCam = workspace.CurrentCamera
            if not currentCam then
                stopCinematicCamera()
                return
            end

            if rotating then
                local delta = UIS:GetMouseDelta()
                cameraYaw -= delta.X * 0.0025
                cameraPitch = math.clamp(cameraPitch - delta.Y * 0.0025, -1.45, 1.45)
            end

            local rotation = CFrame.fromOrientation(cameraPitch, cameraYaw, 0)
            local move = Vector3.zero
            if heldKeys[Enum.KeyCode.W] then move += rotation.LookVector end
            if heldKeys[Enum.KeyCode.S] then move -= rotation.LookVector end
            if heldKeys[Enum.KeyCode.D] then move += rotation.RightVector end
            if heldKeys[Enum.KeyCode.A] then move -= rotation.RightVector end
            if heldKeys[Enum.KeyCode.E] or heldKeys[Enum.KeyCode.Space] then move += Vector3.yAxis end
            if heldKeys[Enum.KeyCode.Q] or heldKeys[Enum.KeyCode.LeftControl] then move -= Vector3.yAxis end

            local position = currentCam.CFrame.Position
            if move.Magnitude > 0 then
                position += move.Unit * cameraSpeed * math.min(dt, 0.05)
            end
            currentCam.CFrame = CFrame.new(position) * rotation
        end)

        notify("🎥 Câmera livre ativada • segure botão direito para girar")
    end

    UIS.InputBegan:Connect(function(input, processed)
        if not cameraEnabled then return end
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            rotating = true
            UIS.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
        elseif input.UserInputType == Enum.UserInputType.Keyboard then
            heldKeys[input.KeyCode] = true
        end
    end)

    UIS.InputEnded:Connect(function(input)
        if not cameraEnabled then return end
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            rotating = false
            UIS.MouseBehavior = Enum.MouseBehavior.Default
        elseif input.UserInputType == Enum.UserInputType.Keyboard then
            heldKeys[input.KeyCode] = nil
        end
    end)

    cameraCard:Toggle("Ativar câmera livre", false, function(on)
        if on then startCinematicCamera() else stopCinematicCamera() end
    end)
    cameraCard:Note("WASD move • Q/E desce/sobe • segure botão direito do mouse para girar.")
    cameraCard:Slider("Velocidade da câmera", 10, 150, 45, function(value)
        cameraSpeed = value
    end)

    gui.Destroying:Connect(function()
        if ghostEnabled then restoreGhost() end
        for _, connection in ipairs(ghostConnections) do
            if connection then connection:Disconnect() end
        end
        stopCinematicCamera()
    end)
end

do
    local sw = P.Tools:SubTab("⏱️ Relógios")
    local swCard = sw:Card("Cronômetro", "⏱️", 1)
    local swLabel = swCard:Info()
    local running, startAt, accum = false, 0, 0
    local function elapsed() return accum + (running and (os.clock() - startAt) or 0) end
    swLabel.Text = "00:00:00"
    swCard:Button("Iniciar / pausar", "ALTERNAR", function()
        if running then accum = elapsed() running = false
        else startAt = os.clock() running = true end
    end)
    swCard:Button("Zerar", "ZERAR", function() running, accum = false, 0 end)
    task.spawn(function()
        while gui.Parent do
            swLabel.Text = fmtTime(elapsed())
            task.wait(0.2)
        end
    end)

    local notes = sw:Card("Bloco de notas", "🗒️", 2)
    local noteText = ""
    notes:TextBox("Anotação (vale só nesta sessão):", "Escreva aqui", "", function(t) noteText = t end)
    notes:Button("Copiar nota", "COPIAR", function() copyText(noteText) end)

    local move = P.Tools:SubTab("🏃 Movimento")
    local moveCard = move:Card("Movimentação de teste", "🏃", 1)
    local baseWalk, baseJump = 16, 50
    local flyOn, noclipOn = false, false
    local flyConn, noclipConn
    local flyBV, flyBG
    local function currentCharacter()
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        return char, hum, root
    end
    local function stopFly()
        flyOn = false
        MobilePad.Hide()
        if flyConn then flyConn:Disconnect() flyConn = nil end
        if flyBV then flyBV:Destroy() flyBV = nil end
        if flyBG then flyBG:Destroy() flyBG = nil end
        local _, hum = currentCharacter()
        if hum then hum.PlatformStand = false end
    end
    local flyCfg = {Speed = 30, Vert = 20, Smooth = true}
    local function startFly()
        local char, hum, root = currentCharacter()
        if not char or not hum or not root then notify("Personagem indisponível") return end
        stopFly()
        flyOn = true
        MobilePad.Show("VOO")
        hum.PlatformStand = true
        flyBV = new("BodyVelocity", {Name = "KawanFlyVelocity", MaxForce = Vector3.new(1e5, 1e5, 1e5),
            Velocity = Vector3.zero}, root)
        flyBG = new("BodyGyro", {Name = "KawanFlyGyro", MaxTorque = Vector3.new(1e5, 1e5, 1e5),
            P = 1e4, CFrame = workspace.CurrentCamera.CFrame}, root)
        local current = Vector3.zero
        flyConn = RunService.RenderStepped:Connect(function(dt)
            if not flyOn or not root.Parent then stopFly() return end
            local cam = workspace.CurrentCamera
            if not cam then return end
            local move = Vector3.zero
            if UIS:IsKeyDown(Enum.KeyCode.W) or MobilePad.Down("forward") then move += cam.CFrame.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.S) or MobilePad.Down("back") then move -= cam.CFrame.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.D) or MobilePad.Down("right") then move += cam.CFrame.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.A) or MobilePad.Down("left") then move -= cam.CFrame.RightVector end
            local vert = 0
            if UIS:IsKeyDown(Enum.KeyCode.Space) or MobilePad.Down("up") then vert += 1 end
            if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or MobilePad.Down("down") then vert -= 1 end
            local target = (move.Magnitude > 0 and move.Unit * flyCfg.Speed or Vector3.zero)
                + Vector3.yAxis * (vert * flyCfg.Vert)
            if flyCfg.Smooth then
                current = current:Lerp(target, 1 - math.exp(-dt * 7))
            else
                current = target
            end
            flyBV.Velocity = current
            flyBG.CFrame = cam.CFrame
        end)
        notify(UIS.TouchEnabled and not UIS.KeyboardEnabled and "Voo ativado • use os botões na tela" or "Voo ativado • WASD, Espaço e Ctrl")
    end
    moveCard:Slider("Velocidade", 16, 100, 16, function(v)
        local _, hum = currentCharacter()
        if hum then hum.WalkSpeed = v end
    end)
    moveCard:Slider("Força do pulo", 50, 150, 50, function(v)
        local _, hum = currentCharacter()
        if hum then hum.UseJumpPower = true hum.JumpPower = v end
    end)
    moveCard:Toggle("Voo", false, function(on)
        if on then startFly() else stopFly() notify("Voo desativado") end
    end)
    moveCard:Slider("Velocidade do voo", 5, 150, 30, function(v) flyCfg.Speed = v end)
    moveCard:Slider("Velocidade vertical do voo", 5, 100, 20, function(v) flyCfg.Vert = v end)
    moveCard:Toggle("Voo suave (acelera e freia aos poucos)", true, function(on) flyCfg.Smooth = on end)
    -- Nadar no ar: força o estado de nado e zera a gravidade local; sentado num veículo, a gravidade volta.
    local airSwim = {conn = nil, gravity = nil}
    function airSwim.stop()
        if airSwim.conn then airSwim.conn:Disconnect() airSwim.conn = nil end
        if airSwim.gravity then workspace.Gravity = airSwim.gravity airSwim.gravity = nil end
        local _, hum = currentCharacter()
        if hum and hum.Health > 0 and not hum.SeatPart then
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
        end
    end
    function airSwim.start()
        airSwim.stop()
        local normal = workspace.Gravity
        airSwim.gravity = normal
        airSwim.conn = RunService.Heartbeat:Connect(function()
            local _, hum = currentCharacter()
            if not hum or hum.Health <= 0 then return end
            if hum.SeatPart then
                if workspace.Gravity ~= normal then workspace.Gravity = normal end
                return
            end
            if workspace.Gravity ~= 0 then workspace.Gravity = 0 end
            if hum:GetState() ~= Enum.HumanoidStateType.Swimming then
                pcall(function() hum:ChangeState(Enum.HumanoidStateType.Swimming) end)
            end
        end)
        notify("Nadar no ar ativado • movimento 3D na direção da câmera")
    end
    moveCard:Toggle("Nadar no ar", false, function(on)
        if on then airSwim.start() else airSwim.stop() notify("Nadar no ar desativado") end
    end)
    moveCard:Toggle("Noclip", false, function(on)
        noclipOn = on
        if noclipConn then noclipConn:Disconnect() noclipConn = nil end
        if on then
            -- Camadas: (1) CanCollide=false a cada Stepped e Heartbeat, (2) reação imediata se algum script
            -- do jogo religar a colisão, (3) se ainda assim travar numa parede, empurra pela direção do
            -- movimento na velocidade de caminhada, (4) sentado num carro, liga o noclip do carro.
            local conns, partConns = {}, {}
            local lastCarCheck, autoSeat, blockedFor = 0, nil, 0
            local function ghostPart(part)
                if not part:IsA("BasePart") then return end
                part.CanCollide = false
                if partConns[part] then return end
                partConns[part] = part:GetPropertyChangedSignal("CanCollide"):Connect(function()
                    if noclipOn and part.CanCollide then part.CanCollide = false end
                end)
            end
            local function ghostChar(char)
                for _, d in ipairs(char:GetDescendants()) do ghostPart(d) end
                table.insert(conns, char.DescendantAdded:Connect(ghostPart))
            end
            local function collide()
                local char = player.Character
                if not char then return end
                for _, d in ipairs(char:GetDescendants()) do
                    if d:IsA("BasePart") and d.CanCollide then d.CanCollide = false end
                end
            end
            local function heartbeat(dt)
                collide()
                local _, hum, root = currentCharacter()
                if not hum or not root then return end
                local now = os.clock()
                if now - lastCarCheck > 0.4 then
                    lastCarCheck = now
                    local seat = hum.SeatPart
                    if not seat then
                        autoSeat = nil
                    elseif seat ~= autoSeat then
                        autoSeat = seat
                        if Settings.setCarNoclip and Settings.carNoclipOn and not Settings.carNoclipOn() then
                            Settings.setCarNoclip(true)
                            if Settings.carNoclipOn() then
                                Settings.noclipAutoCar = true
                                if Settings.carNoclipToggle then Settings.carNoclipToggle:Set(true) end
                            end
                        end
                    end
                end
                if not hum.SeatPart and not hum.PlatformStand and hum.MoveDirection.Magnitude > 0.1 then
                    local v = root.AssemblyLinearVelocity
                    if Vector3.new(v.X, 0, v.Z).Magnitude < hum.WalkSpeed * 0.35 then
                        blockedFor += dt
                        if blockedFor > 0.2 then
                            root.CFrame = root.CFrame + hum.MoveDirection * (hum.WalkSpeed * dt)
                        end
                    else
                        blockedFor = 0
                    end
                else
                    blockedFor = 0
                end
            end
            local c0 = player.Character
            if c0 then ghostChar(c0) end
            table.insert(conns, player.CharacterAdded:Connect(function(c)
                task.wait(0.3)
                if noclipOn then ghostChar(c) end
            end))
            table.insert(conns, RunService.Stepped:Connect(collide))
            table.insert(conns, RunService.Heartbeat:Connect(heartbeat))
            noclipConn = {Disconnect = function()
                for _, c in ipairs(conns) do c:Disconnect() end
                for _, c in pairs(partConns) do c:Disconnect() end
                table.clear(conns)
                table.clear(partConns)
            end}
            notify("Noclip ativado")
        else
            local char = player.Character
            if char then
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then part.CanCollide = true end
                end
            end
            if Settings.noclipAutoCar and Settings.carNoclipOn and Settings.carNoclipOn() then
                Settings.setCarNoclip(false)
                if Settings.carNoclipToggle then Settings.carNoclipToggle:Set(false) end
            end
            Settings.noclipAutoCar = false
            notify("Noclip desativado")
        end
    end)

    -- ===== Testes de remotos: registra e repete FireServer/InvokeServer =====
    -- Serve para checar se um remote confia no cliente (valor enviado pelo cliente,
    -- sem flag de "já resgatado" no servidor, ou janela de corrida). Não altera nada
    -- por conta própria: só mostra o que o jogo já envia e deixa repetir a mesma chamada.
    do
        local logging = false
        local remoteLog = {}
        local MAX_LOG = 150
        local replaying = false
        local hookReady = false
        local origNamecall

        local supported = type(hookmetamethod) == "function" and type(getnamecallmethod) == "function"
            and type(getrawmetatable) == "function"

        local function argToStr(v)
            local ty = typeof(v)
            if ty == "Instance" then return v.Name
            elseif ty == "string" then return string.format("%q", v)
            elseif ty == "number" or ty == "boolean" then return tostring(v)
            elseif ty == "nil" then return "nil"
            elseif ty == "Vector3" then return string.format("Vec3(%.1f, %.1f, %.1f)", v.X, v.Y, v.Z)
            elseif ty == "table" then return "{tabela}"
            else return "<" .. ty .. ">" end
        end
        local function argsToStr(args, n)
            local parts = {}
            for i = 1, n do parts[i] = argToStr(args[i]) end
            return table.concat(parts, ", ")
        end

        local remoteDrop
        local function optionLabel(e)
            return string.format("#%d  %s  %s  (%s)", e.id, os.date("%H:%M:%S", e.time), e.name, e.method)
        end
        local function refreshDropdown()
            if not remoteDrop then return end
            local names = {}
            for i, e in ipairs(remoteLog) do names[i] = optionLabel(e) end
            if #names == 0 then names = {"Nenhuma chamada registrada ainda"} end
            remoteDrop:SetOptions(names, 1)
        end

        local logView
        local function refreshView()
            if not logView then return end
            if #remoteLog == 0 then
                logView.Text = "Nenhuma chamada registrada. Ative o registro e colete uma recompensa."
                return
            end
            local lines = {}
            for i = 1, math.min(12, #remoteLog) do
                local e = remoteLog[i]
                lines[i] = optionLabel(e) .. "\n    args: " .. argsToStr(e.args, e.n)
            end
            logView.Text = table.concat(lines, "\n")
        end

        local nextId = 1
        local function logCall(inst, method, args, n)
            local entry = {
                id = nextId, time = os.time(), inst = inst, method = method,
                args = args, n = n, name = inst.Name,
                path = (pcall(function() return inst:GetFullName() end)) and inst:GetFullName() or inst.Name,
            }
            nextId += 1
            table.insert(remoteLog, 1, entry)
            if #remoteLog > MAX_LOG then table.remove(remoteLog) end
            refreshDropdown()
            refreshView()
        end

        local function ensureHook()
            if hookReady or not supported then return end
            local ok = pcall(function()
                origNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
                    if logging and not replaying and typeof(self) == "Instance" then
                        local method = getnamecallmethod()
                        if method == "FireServer" or method == "InvokeServer" then
                            local args = table.pack(...)
                            task.spawn(logCall, self, method, args, args.n)
                        end
                    end
                    return origNamecall(self, ...)
                end))
            end)
            hookReady = ok
        end

        local selectedIndex = 1
        local function fireOnce(e)
            if not e then return end
            replaying = true
            local ok, err = pcall(function()
                e.inst[e.method](e.inst, table.unpack(e.args, 1, e.n))
            end)
            replaying = false
            if not ok then notify("Falha ao repetir: " .. tostring(err)) end
        end

        local remCard = move:Card("🧪 Testes de remotos (duplicação)", "🧪", 2)
        remCard:Toggle("Registrar FireServer / InvokeServer", false, function(on)
            if on and not supported then
                notify("Seu executor não suporta hook de remotos (hookmetamethod/getnamecallmethod)")
                return
            end
            ensureHook()
            logging = on and hookReady
            if on and not hookReady then notify("Não foi possível instalar o hook de remotos") end
        end)
        logView = remCard:List()
        refreshView()
        remoteDrop = remCard:Dropdown("Chamada registrada:", {"Nenhuma chamada registrada ainda"}, 1,
            function(_, i) selectedIndex = i end)
        local burstCount = 5
        remCard:Slider("Repetições na rajada", 2, 20, 5, function(v) burstCount = v end)
        remCard:Button("Repetir 1x", "REPETIR", function()
            local e = remoteLog[selectedIndex]
            if not e then notify("Nenhuma chamada selecionada") return end
            fireOnce(e)
            notify("Repetido: " .. e.name)
        end)
        remCard:Button("Repetir em rajada", "RAJADA", function()
            local e = remoteLog[selectedIndex]
            if not e then notify("Nenhuma chamada selecionada") return end
            for _ = 1, burstCount do fireOnce(e) end
            notify("Rajada de " .. burstCount .. "x em " .. e.name)
        end)
        remCard:Button("Limpar registro", "LIMPAR", function()
            table.clear(remoteLog)
            nextId = 1
            refreshDropdown()
            refreshView()
            notify("Registro limpo")
        end)
        remCard:Note("Ative o registro, complete a missão e colete a recompensa: a chamada do remote aparece na lista com os argumentos exatos enviados. Selecione-a e use Repetir ou Rajada para ver se o servidor paga de novo. Se o saldo não mudar na segunda vez, o servidor já valida (flag de resgate ou recálculo no servidor) e não há o que explorar aí. Precisa de um executor com hookmetamethod/getnamecallmethod (Synapse, Script-Ware, Krnl e similares).")
        gui.Destroying:Connect(function() logging = false end)
    end

    moveCard:Button("Restaurar movimento", "RESETAR", function()
        stopFly()
        airSwim.stop()
        noclipOn = false
        if noclipConn then noclipConn:Disconnect() noclipConn = nil end
        local char, hum = currentCharacter()
        if hum then hum.WalkSpeed = baseWalk hum.UseJumpPower = true hum.JumpPower = baseJump end
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then part.CanCollide = true end
            end
        end
        notify("Movimento restaurado")
    end)
    player.CharacterAdded:Connect(function()
        task.wait(0.5)
        if flyOn then startFly() end
    end)
    gui.Destroying:Connect(function()
        stopFly()
        airSwim.stop()
        if noclipConn then noclipConn:Disconnect() noclipConn = nil end
    end)

    local sv = P.Tools:SubTab("🖥️ Servidor")
    local svCard = sv:Card("Informações", "🖥️", 1)
    local svInfo = svCard:List()
    task.spawn(function()
        while gui.Parent do
            svInfo.Text = string.format("Jogadores: %d/%d\nTempo do servidor: %s\nPlace ID: %d\nJob ID: %s",
                #Players:GetPlayers(), Players.MaxPlayers, fmtTime(workspace.DistributedGameTime),
                game.PlaceId, string.sub(game.JobId, 1, 8) .. (game.JobId ~= "" and "…" or "(Studio)"))
            task.wait(1)
        end
    end)
    local act = sv:Card("Ações", "⚙️", 2)
    act:Button("Copiar Job ID", "COPIAR", function() copyText(game.JobId) end)
    act:Button("Copiar Place ID", "COPIAR", function() copyText(tostring(game.PlaceId)) end)
    act:Button("Copiar posição", "COPIAR", function()
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if root then
            local p = root.Position
            copyText(string.format("%d, %d, %d", math.floor(p.X), math.floor(p.Y), math.floor(p.Z)))
        end
    end)
    act:Button("Reentrar neste servidor", "REENTRAR", function()
        notify("Reentrando…")
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player) end)
    end)
end

local rainbowToggle
do
    local themeNames, bgNames = {}, {}
    for _, t in ipairs(Themes) do table.insert(themeNames, t.name) end
    for _, b in ipairs(Backgrounds) do table.insert(bgNames, b.name) end

    local sub = P.Style:SubTab("🎨 Cores")
    local theme = sub:Card("Tema", "🎨", 1)
    theme:Dropdown("Cor de destaque:", themeNames, 1, function(_, i)
        if rainbowToggle then rainbowToggle:Set(false) end
        Settings.rainbow = false
        Settings.themeIdx = i
        Settings.smoothAccent(Themes[i].accent)
        notify("Tema: " .. Themes[i].name)
    end)
    rainbowToggle = theme:Toggle("🌈 Modo arco-íris", false, function(on)
        Settings.rainbow = on
        if on then Settings.ownerPalette = nil end
    end)
    theme:Dropdown("Cor de fundo:", bgNames, 1, function(_, i)
        Settings.bgIdx = i
        setBackground(Backgrounds[i])
        notify("Fundo: " .. Backgrounds[i].name)
    end)

    local custom = sub:Card("Cor personalizada", "🖌️", 2)
    local rgbv = {r = math.floor(accent.R * 255), g = math.floor(accent.G * 255), b = math.floor(accent.B * 255)}
    local function applyRGB()
        Settings.rainbow = false
        rainbowToggle:Set(false)
        setAccent(Color3.fromRGB(rgbv.r, rgbv.g, rgbv.b))
    end
    custom:Slider("Vermelho (R)", 0, 255, rgbv.r, function(v) rgbv.r = v applyRGB() end)
    custom:Slider("Verde (G)", 0, 255, rgbv.g, function(v) rgbv.g = v applyRGB() end)
    custom:Slider("Azul (B)", 0, 255, rgbv.b, function(v) rgbv.b = v applyRGB() end)
    custom:Swatch("Prévia")

    local look = P.Style:SubTab("🪟 Janela")
    local shape = look:Card("Formato", "📐", 1)
    shape:Slider("Arredondamento", 0, 20, 10, function(v)
        for i = #cornerRefs, 1, -1 do
            local r = cornerRefs[i]
            if r.inst.Parent then r.inst.CornerRadius = UDim.new(0, math.max(v + r.offset, 0))
            else table.remove(cornerRefs, i) end
        end
    end)
    shape:Slider("Opacidade do painel (%)", 50, 100, 100, function(v)
        baseGT = 1 - v / 100
        if main.Visible then main.GroupTransparency = baseGT end
    end)
    shape:Slider("Tamanho do painel (%)", 70, 130, 100, function(v)
        userScale = v / 100
        refreshScale()
    end)

    local name = look:Card("Nome do painel", "✏️", 2)
    name:TextBox("Título (máx. 10 letras):", "KAWAN", "KAWAN", function(txt)
        txt = txt:sub(1, 10)
        brand.Text = (txt ~= "" and txt or "KAWAN")
        Settings.title = brand.Text
    end)
    name:Note("Troque pelo nome do seu servidor ou da sua facção.")
end

local setOpen
do
    local sub = P.Settings:SubTab("✨ Animações")
    local fx = sub:Card("Efeitos", "✨", 1)
    fx:Toggle("Animações", true, function(on) Settings.anim = on end)
    fx:Toggle("Efeito de clique", true, function(on) Settings.ripple = on end)
    fx:Toggle("Linha animada no topo", true, function(on)
        Settings.topline = on
        topLine.Visible = on
    end)
    fx:Toggle("Brilho animado no título", true, function(on)
        Settings.glow = on
        if not on then brandGrad.Offset = Vector2.new(0, 0) end
    end)
    local speed = sub:Card("Velocidade", "⚡", 2)
    speed:Slider("Velocidade das animações (%)", 50, 200, 100, function(v) Settings.speed = v / 100 end)
    local xm = sub:Card("Natal", "🎄", 3)
    Settings.xmasToggles = {}
    Settings.xmasToggles.snow = xm:Toggle("❄️ Neve na tela + crosta", true, function(on) Settings.xmas.snow = on Settings.xmasApply() end)
    Settings.xmasToggles.hat = xm:Toggle("🎅 Gorro de Papai Noel", true, function(on) Settings.xmas.hat = on Settings.xmasApply() end)
    Settings.xmasToggles.lights = xm:Toggle("💡 Luzes de Natal", true, function(on) Settings.xmas.lights = on Settings.xmasApply() end)

    local gen = P.Settings:SubTab("🎛️ Geral")
    local prefs = gen:Card("Preferências", "🎛️", 1)
    prefs:Toggle("Som de clique", true, function(on) clickEnabled = on end)
    prefs:Toggle("Notificações", true, function(on) notifyEnabled = on end)
    prefs:Button("Posição da janela", "CENTRALIZAR", function()
        tween(main, 0.35, {Position = UDim2.new(0.5, 0, 0.5, 0)}, Enum.EasingStyle.Back)
    end)

    local keys = {"RightShift", "Insert", "RightControl", "Home", "F4"}
    local keyCard = gen:Card("Atalho", "⌨️", 2)
    keyCard:Dropdown("Tecla para abrir/fechar:", keys, 1, function(k)
        Settings.toggleKey = Enum.KeyCode[k]
        notify("Tecla: " .. k)
    end)
end

P.Keys = newPage("Chaves", "🔑")
P.Keys.item.Visible = false

local ownerCat = newCategory("Exclusivo")
P.Owner = newPage("Dono", "👑")
ownerCat.Visible = false
P.Owner.item.Visible = false

local resetOwner
do
    local ownerState = {crown = true, tag = false, tagText = "👑 DONO", aura = false}
    local tagGui, auraEmitter
    local handles = {}

    local function applyCrown() crown.Visible = isKeyAdmin and ownerState.crown end
    local function applyTag()
        if tagGui then tagGui:Destroy() tagGui = nil end
        if not ownerState.tag then return end
        local head = player.Character and player.Character:FindFirstChild("Head")
        if not head then return end
        tagGui = new("BillboardGui", {Name = "KawanTag", Adornee = head, Size = UDim2.fromOffset(200, 30),
            StudsOffset = Vector3.new(0, 2.5, 0)}, head)
        local l = label(tagGui, {Size = UDim2.fromScale(1, 1), Text = ownerState.tagText, TextSize = 18,
            Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.4})
        track(l, "TextColor3")
    end
    local function applyAura(on)
        if auraEmitter then auraEmitter:Destroy() auraEmitter = nil end
        if not on then return end
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        auraEmitter = new("ParticleEmitter", {Rate = 18, Lifetime = NumberRange.new(1, 1.6),
            Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), LightEmission = 1,
            Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0)}),
            Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1)}),
            Color = ColorSequence.new(accent)}, root)
    end
    table.insert(accentHooks, function()
        if auraEmitter then auraEmitter.Color = ColorSequence.new(accent) end
    end)
    player.CharacterAdded:Connect(function()
        task.wait(1)
        if ownerState.tag then applyTag() end
        if ownerState.aura then applyAura(true) end
    end)

    local filters = {
        {"Normal"},
        {"Vibrante", sat = 0.45, con = 0.1, tint = rgb(255, 255, 255)},
        {"Noir", sat = -1, con = 0.2, tint = rgb(255, 255, 255)},
        {"Quente", sat = 0.1, con = 0.05, tint = rgb(255, 225, 190)},
        {"Frio", sat = 0.05, con = 0.05, tint = rgb(190, 215, 255)},
        {"Sonhador", sat = 0.2, con = -0.05, tint = rgb(255, 215, 245)},
    }
    local function applyFilter(i)
        local f = Lighting:FindFirstChild("KawanFilter")
        if i == 1 then
            if f then f:Destroy() end
            return
        end
        local d = filters[i]
        f = f or new("ColorCorrectionEffect", {Name = "KawanFilter"}, Lighting)
        f.Saturation, f.Contrast, f.TintColor = d.sat, d.con, d.tint
    end

    local palettes = {
        {"Nenhum"},
        {"Real", rgb(255, 195, 70), rgb(255, 245, 210)},
        {"Aurora", rgb(35, 205, 255), rgb(185, 105, 255), rgb(255, 120, 200)},
        {"Fogo", rgb(255, 90, 105), rgb(255, 150, 60), rgb(255, 195, 70)},
        {"Oceano", rgb(70, 140, 255), rgb(35, 205, 255), rgb(80, 235, 155)},
    }

    local function applyStreamer()
        profileName.Text = streamer and "••••••" or player.DisplayName
        avatar.ImageTransparency = streamer and 1 or 0
    end
    local posLabel = new("TextLabel", {Name = "KawanPos", Position = UDim2.fromOffset(12, 46), Size = UDim2.fromOffset(230, 24),
        BackgroundTransparency = 0.2, BorderSizePixel = 0, Visible = false, TextColor3 = C.text, TextSize = 12,
        Font = Enum.Font.GothamBold}, gui)
    bg(posLabel, "BackgroundColor3", "window")
    corner(posLabel, 8)
    track(stroke(posLabel, accent, 1, 0.5), "Color")
    task.spawn(function()
        while gui.Parent do
            if posLabel.Visible then
                local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                local pp = root and root.Position or Vector3.zero
                posLabel.Text = string.format("📍 %d, %d, %d  •  🕒 %s", math.floor(pp.X), math.floor(pp.Y), math.floor(pp.Z), os.date("%H:%M"))
            end
            task.wait(0.25)
        end
    end)
    local function announce(text)
        text = string.sub(text or "", 1, 80)
        if text == "" then return end
        local b = new("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -60),
            Size = UDim2.fromOffset(420, 44), BorderSizePixel = 0, ZIndex = 90}, gui)
        bg(b, "BackgroundColor3", "window")
        corner(b, 10)
        track(stroke(b, accent, 1.5, 0.2), "Color")
        label(b, {Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), Text = "📢  " .. text,
            TextSize = 14, Font = Enum.Font.GothamBold, TextWrapped = true})
        tween(b, 0.4, {Position = UDim2.new(0.5, 0, 0, 18)}, Enum.EasingStyle.Back)
        task.delay(4, function()
            tween(b, 0.3, {Position = UDim2.new(0.5, 0, 0, -60)})
            task.wait(0.35)
            b:Destroy()
        end)
    end
    local announceText = ""

    local sub = P.Owner:SubTab("✨ Exclusivos")
    local id = sub:Card("Identidade", "👑", 1)
    handles.crown = id:Toggle("Coroa animada no perfil", true, function(on) ownerState.crown = on applyCrown() end)
    handles.tag = id:Toggle("Tag sobre a cabeça", false, function(on) ownerState.tag = on applyTag() end)
    id:TextBox("Texto da tag:", "👑 DONO", "👑 DONO", function(txt)
        ownerState.tagText = (txt ~= "" and string.sub(txt, 1, 20) or "👑 DONO")
        if ownerState.tag then applyTag() end
    end)
    id:Note("A tag aparece só para você (visual local).")

    local th = sub:Card("Temas do Dono", "💎", 2)
    local palNames = {}
    for _, pl in ipairs(palettes) do table.insert(palNames, pl[1]) end
    handles.pal = th:Dropdown("Paleta animada:", palNames, 1, function(_, i)
        if i == 1 then
            Settings.ownerPalette = nil
        else
            Settings.rainbow = false
            if rainbowToggle then rainbowToggle:Set(false) end
            local colors = {}
            for k = 2, #palettes[i] do table.insert(colors, palettes[i][k]) end
            Settings.ownerPalette = colors
        end
        notify("💎 Paleta: " .. palNames[i])
    end)
    th:Note("As cores do painel ficam mudando suavemente entre as da paleta.")

    local fx = P.Owner:SubTab("🎆 Efeitos")
    local fl = fx:Card("Filtros de tela", "🎞️", 1)
    local filterNames = {}
    for _, f in ipairs(filters) do table.insert(filterNames, f[1]) end
    handles.filter = fl:Dropdown("Filtro:", filterNames, 1, function(_, i) applyFilter(i) end)
    local au = fx:Card("Aura", "🌟", 2)
    handles.aura = au:Toggle("Partículas ao redor do personagem", false, function(on)
        ownerState.aura = on
        applyAura(on)
    end)
    au:Note("Efeito visual só no seu cliente, na cor do tema.")

    local pn = P.Owner:SubTab("🛠️ Painel")
    local pv = pn:Card("Privacidade", "🕶️", 1)
    handles.streamer = pv:Toggle("Modo streamer (esconde nome e foto)", false, function(on)
        streamer = on
        applyStreamer()
    end)
    local ex = pn:Card("Extras", "📍", 2)
    handles.pos = ex:Toggle("Mostrar posição e hora", false, function(on) posLabel.Visible = on end)
    local an = pn:Card("Anúncio na tela", "📢", 1)
    an:TextBox("Mensagem (máx. 80 letras):", "Bem-vindos ao servidor!", "", function(txt) announceText = txt end)
    an:Button("Mostrar banner", "ENVIAR", function() announce(announceText) end)
    an:Note("O banner aparece só na sua tela.")

    resetOwner = function()
        handles.crown:Set(true)
        handles.tag:Set(false)
        handles.aura:Set(false)
        handles.streamer:Set(false)
        handles.pos:Set(false)
        handles.pal:Set(1)
        handles.filter:Set(1)
        ownerState.tag, ownerState.aura, ownerState.crown = false, false, true
        applyTag()
        applyAura(false)
        applyFilter(1)
        Settings.ownerPalette = nil
        streamer = false
        applyStreamer()
        posLabel.Visible = false
        crown.Visible = false
    end
end

Settings.safe = function(name, fn)
    local ok, err = pcall(fn)
    if not ok then
        warn("[Kawan] erro em " .. name .. ": " .. tostring(err))
        pcall(notify, "⚠️ Erro em: " .. name)
    end
end

Settings.applyLook = function(color, bgIdx, instant)
    if Settings.rainbow then
        Settings.rainbow = false
        if rainbowToggle then rainbowToggle:Set(false) end
    end
    Settings.ownerPalette = nil
    if color then
        if instant then setAccent(color) else Settings.smoothAccent(color) end
    end
    if bgIdx and Backgrounds[bgIdx] then
        Settings.bgIdx = bgIdx
        setBackground(Backgrounds[bgIdx])
    end
end

Settings.safe("Personalização: salvar, perfis, fontes, atalhos", function()
    local HttpService = game:GetService("HttpService")
    local XM = Settings.xmas
    Settings.slots = Settings.slots or {}

    local function colorToTable(c)
        return {math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)}
    end
    local function tableToColor(t)
        if type(t) ~= "table" then return nil end
        local r, g, b = tonumber(t[1]), tonumber(t[2]), tonumber(t[3])
        if not (r and g and b) then return nil end
        return Color3.fromRGB(math.clamp(r, 0, 255), math.clamp(g, 0, 255), math.clamp(b, 0, 255))
    end
    local function collect()
        return {
            accent = colorToTable(accent), bg = Settings.bgIdx or 1, theme = Settings.themeIdx,
            snowCount = Settings.snowCount, snowSize = Settings.snowSize, wind = Settings.wind,
            snowColorIdx = Settings.snowColorIdx or 1,
            xmas = {snow = XM.snow, hat = XM.hat, lights = XM.lights},
            scale = userScale, title = Settings.title, slots = Settings.slots,
            autoOpts = Settings.autoOpts, opts = Settings.collectOptions(), waypoints = Settings.waypoints,
        }
    end
    local function applyConfig(d)
        if type(d) ~= "table" then return false end
        local color = tableToColor(d.accent)
        Settings.applyLook(color, tonumber(d.bg), true)
        if tonumber(d.theme) then Settings.themeIdx = tonumber(d.theme) end
        local ss = Settings.snowSliders or {}
        if tonumber(d.snowCount) then
            Settings.snowCount = math.clamp(d.snowCount, 0, 90)
            if ss.count then ss.count:Set(Settings.snowCount) end
        end
        if tonumber(d.snowSize) then
            Settings.snowSize = math.clamp(d.snowSize, 0.5, 2)
            if ss.size then ss.size:Set(Settings.snowSize * 100) end
        end
        if tonumber(d.wind) then
            Settings.wind = math.clamp(d.wind, -60, 60)
            if ss.wind then ss.wind:Set(Settings.wind) end
        end
        local sci = tonumber(d.snowColorIdx)
        if sci and sci >= 1 and sci <= 4 and Settings.snowColorDrop then
            Settings.snowColorDrop:Set(sci)
            local opts = {Color3.new(1, 1, 1), rgb(190, 220, 255), rgb(255, 225, 140), rgb(255, 200, 225)}
            Settings.snowColorIdx = sci
            Settings.snowColor = opts[sci]
        end
        if Settings.snowRefresh then Settings.snowRefresh() end
        if type(d.xmas) == "table" then
            for _, k in ipairs({"snow", "hat", "lights"}) do
                if type(d.xmas[k]) == "boolean" then
                    XM[k] = d.xmas[k]
                    local tg = Settings.xmasToggles
                    if tg and tg[k] then tg[k]:Set(d.xmas[k]) end
                end
            end
            if Settings.xmasApply then Settings.xmasApply() end
        end
        if tonumber(d.scale) then
            userScale = math.clamp(d.scale, 0.7, 1.3)
            refreshScale()
        end
        if type(d.title) == "string" and d.title ~= "" then
            Settings.title = string.sub(d.title, 1, 10)
            brand.Text = Settings.title
        end
        if type(d.slots) == "table" then Settings.slots = d.slots end
        if type(d.waypoints) == "table" then
            Settings.waypoints = d.waypoints
            if Settings.wpRefresh then Settings.wpRefresh() end
        end
        if type(d.autoOpts) == "boolean" then
            Settings.autoOpts = d.autoOpts
            if Settings.autoToggle then Settings.autoToggle:Set(d.autoOpts) end
        end
        if Settings.autoOpts and type(d.opts) == "table" then task.spawn(Settings.applyOptions, d.opts) end
        return true
    end

    local FILE = "KawanMenu_config.json"
    Settings.doSave = function()
        pcall(function() writefile(FILE, HttpService:JSONEncode(collect())) end)
    end
    local function saveFile()
        local ok, err = pcall(function() writefile(FILE, HttpService:JSONEncode(collect())) end)
        notify(ok and "💾 Configurações salvas" or "Salvar em arquivo não é suportado aqui • use Copiar config")
    end
    local function loadFile()
        local ok, txt = pcall(function()
            if isfile and isfile(FILE) then return readfile(FILE) end
            return nil
        end)
        if not ok or not txt then return false end
        local ok2, d = pcall(function() return HttpService:JSONDecode(txt) end)
        return ok2 and applyConfig(d)
    end

    local sub = P.Style:SubTab("💾 Perfis")
    local sv = sub:Card("Salvar configurações", "💾", 1)
    sv:Button("Salvar em arquivo", "SALVAR", saveFile)
    sv:Button("Carregar do arquivo", "CARREGAR", function()
        notify(loadFile() and "📂 Configurações carregadas" or "Nenhum arquivo salvo encontrado")
    end)
    sv:Button("Copiar config (JSON)", "COPIAR", function()
        copyText(HttpService:JSONEncode(collect()))
    end)
    sv:TextBox("Colar config (JSON):", "Cole aqui e saia do campo", "", function(t)
        if t == "" then return end
        local ok, d = pcall(function() return HttpService:JSONDecode(t) end)
        notify((ok and applyConfig(d)) and "📂 Config aplicada" or "JSON inválido")
    end)
    Settings.autoToggle = sv:Toggle("Salvar e restaurar opções automaticamente", true, function(on)
        Settings.autoOpts = on
        if Settings.cfgReady and not Settings.cfgLoading then Settings.doSave() end
    end)
    sv:Note("Salva visual e também todas as opções ligadas, sliders, dropdowns e keybinds. Com a opção acima ligada, cada mudança é gravada sozinha 1,5 s depois e o arquivo é carregado ao abrir, se o executor suportar writefile/readfile.")
    task.spawn(function()
        task.wait(1.2)
        loadFile()
        Settings.cfgReady = true
    end)

    local presets = {
        {"Natal", Themes[1].accent, 1},
        {"Noturno", Themes[4].accent, 5},
        {"Streamer", Themes[3].accent, 3},
    }
    local presetNames = {}
    for _, p in ipairs(presets) do table.insert(presetNames, p[1]) end
    local pr = sub:Card("Perfis de tema", "🎭", 2)
    local presetIdx = 1
    pr:Dropdown("Perfil pronto:", presetNames, 1, function(_, i) presetIdx = i end)
    pr:Button("Aplicar perfil", "APLICAR", function()
        local p = presets[presetIdx]
        Settings.applyLook(p[2], p[3])
        notify("Perfil: " .. p[1])
    end)
    for n = 1, 3 do
        pr:Button("Salvar visual atual no slot " .. n, "SALVAR", function()
            Settings.slots[tostring(n)] = {accent = colorToTable(accent), bg = Settings.bgIdx or 1}
            notify("Slot " .. n .. " salvo")
        end)
        pr:Button("Carregar slot " .. n, "CARREGAR", function()
            local s = Settings.slots[tostring(n)]
            if not s then notify("Slot " .. n .. " está vazio") return end
            Settings.applyLook(tableToColor(s.accent), tonumber(s.bg))
            notify("Slot " .. n .. " carregado")
        end)
    end

    local fsub = P.Style:SubTab("🔤 Fontes")
    local families = {
        {"Gotham (padrão)", Enum.Font.GothamBlack, Enum.Font.GothamBold, Enum.Font.GothamMedium},
        {"Ubuntu", Enum.Font.Ubuntu, Enum.Font.Ubuntu, Enum.Font.Ubuntu},
        {"Source Sans", Enum.Font.SourceSansBold, Enum.Font.SourceSansBold, Enum.Font.SourceSans},
        {"Arial", Enum.Font.ArialBold, Enum.Font.ArialBold, Enum.Font.Arial},
        {"Fredoka", Enum.Font.FredokaOne, Enum.Font.FredokaOne, Enum.Font.FredokaOne},
        {"Arcade", Enum.Font.Arcade, Enum.Font.Arcade, Enum.Font.Arcade},
    }
    local famNames = {}
    for _, f in ipairs(families) do table.insert(famNames, f[1]) end
    local function applyFont(idx)
        local fam = families[idx]
        for _, o in ipairs(gui:GetDescendants()) do
            if (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) and o.Font ~= Enum.Font.Code then
                local w = o:GetAttribute("KW")
                if not w then
                    w = (o.Font == Enum.Font.GothamBlack) and 1 or ((o.Font == Enum.Font.GothamBold) and 2 or 3)
                    o:SetAttribute("KW", w)
                end
                o.Font = fam[w + 1]
            end
        end
    end
    local fc = fsub:Card("Fonte do painel", "🔤", 1)
    fc:Dropdown("Fonte:", famNames, 1, function(_, i)
        applyFont(i)
        notify("Fonte: " .. famNames[i])
    end)
    fc:Note("Muda os textos que já existem no painel. Notificações novas continuam na fonte padrão.")

    local nm = fsub:Card("Nome do painel", "✏️", 2)
    nm:Note("Para trocar o título, use Estilo > Janela > Nome do painel. O nome também é salvo na config.")
end)

Settings.safe("Movimento avançado: waypoints, click-teleport, anti-void e mais", function()
    Settings.waypoints = Settings.waypoints or {}
    local sub = P.Tools:SubTab("🧭 Avançado")
    local wpCard = sub:Card("📌 Waypoints", "📌", 1)
    local autoCard = sub:Card("Movimento automático", "🧭", 2)

    -- ===== Waypoints (por mapa, salvos no arquivo de config) =====
    local placeKey = tostring(game.PlaceId)
    local function wpList()
        local list = Settings.waypoints[placeKey]
        if not list then
            list = {}
            Settings.waypoints[placeKey] = list
        end
        return list
    end
    local wpName, wpSelected, wpDrop = "", 1, nil
    Settings.wpRefresh = function()
        local names = {}
        for i, w in ipairs(wpList()) do names[i] = w.n end
        wpSelected = math.clamp(wpSelected, 1, math.max(#names, 1))
        if wpDrop then
            wpDrop:SetOptions(#names > 0 and names or {"Nenhum waypoint salvo"}, wpSelected)
        end
    end
    wpCard:TextBox("Nome do waypoint:", "Ex: Casa", "", function(t) wpName = t end)
    wpCard:Button("Salvar posição atual", "SALVAR", function()
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then notify("Personagem indisponível") return end
        local list = wpList()
        local name = string.sub((wpName ~= "" and wpName) or ("Ponto " .. (#list + 1)), 1, 24)
        for i, w in ipairs(list) do
            if w.n == name then table.remove(list, i) break end
        end
        table.insert(list, {n = name, x = root.Position.X, y = root.Position.Y, z = root.Position.Z})
        wpSelected = #list
        Settings.wpRefresh()
        Settings.cfgDirty()
        notify("Waypoint salvo: " .. name)
    end)
    wpDrop = wpCard:Dropdown("Waypoint:", {"Nenhum waypoint salvo"}, 1, function(_, i) wpSelected = i end)
    wpCard:Button("Ir até o waypoint", "IR", function()
        local w = wpList()[wpSelected]
        if not w then notify("Nenhum waypoint selecionado") return end
        if Settings.tpMoveTo and Settings.tpMoveTo(Vector3.new(w.x, w.y, w.z)) then
            notify("Indo para " .. w.n)
        end
    end)
    wpCard:Button("Apagar waypoint selecionado", "APAGAR", function()
        local list = wpList()
        local w = list[wpSelected]
        if not w then return end
        table.remove(list, wpSelected)
        Settings.wpRefresh()
        Settings.cfgDirty()
        notify("Waypoint apagado: " .. w.n)
    end)
    wpCard:Note("Os waypoints ficam separados por mapa e são salvos no arquivo de config. A viagem usa o teleporte gradual de Players > Teleporte, com a mesma velocidade e o mesmo modo.")
    Settings.wpRefresh()

    -- ===== Movimento automático =====
    local st = {ClickTp = false, AntiVoid = false, AntiRag = false, AutoJump = false, Sprint = false, SprintSpeed = 24}
    local safeCF, safeT, voidCool, ragChar, sprinting, baseSpeed = nil, 0, 0, nil, false, 16

    UIS.InputBegan:Connect(function(input, processed)
        if not st.ClickTp or processed or input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        if not UIS:IsKeyDown(Enum.KeyCode.LeftControl) then return end
        local cam = workspace.CurrentCamera
        if not cam or not Settings.tpMoveTo then return end
        local loc = UIS:GetMouseLocation()
        local ray = cam:ViewportPointToRay(loc.X, loc.Y)
        local ignore = {}
        if player.Character then table.insert(ignore, player.Character) end
        local _, car = Settings.getDrivenCar()
        if car then table.insert(ignore, car) end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = ignore
        local hit = workspace:Raycast(ray.Origin, ray.Direction * 3000, params)
        if hit then Settings.tpMoveTo(hit.Position + Vector3.new(0, 3.5, 0)) end
    end)

    RunService.Heartbeat:Connect(function()
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not hum or not root or hum.Health <= 0 then return end
        local now = os.clock()

        if st.AntiVoid and not hum.SeatPart then
            if hum.FloorMaterial ~= Enum.Material.Air and now - safeT > 0.5 then
                safeCF, safeT = root.CFrame, now
            end
            if safeCF and now > voidCool then
                local belowMap = root.Position.Y < workspace.FallenPartsDestroyHeight + 100
                local freefall = false
                if not belowMap and root.AssemblyLinearVelocity.Y < -90 and root.Position.Y < safeCF.Position.Y - 60 then
                    local p = RaycastParams.new()
                    p.FilterType = Enum.RaycastFilterType.Exclude
                    p.FilterDescendantsInstances = {char}
                    freefall = workspace:Raycast(root.Position, Vector3.new(0, -600, 0), p) == nil
                end
                if belowMap or freefall then
                    voidCool = now + 1.5
                    char:PivotTo(safeCF + Vector3.new(0, 3, 0))
                    root.AssemblyLinearVelocity = Vector3.zero
                    notify("Anti-void: voltou ao último ponto seguro")
                end
            end
        end

        if st.AntiRag then
            if ragChar ~= char then
                ragChar = char
                hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
            end
            local state = hum:GetState()
            if state == Enum.HumanoidStateType.FallingDown or state == Enum.HumanoidStateType.Ragdoll then
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
            end
        end

        if st.AutoJump and not hum.SeatPart and UIS:IsKeyDown(Enum.KeyCode.Space)
            and hum.FloorMaterial ~= Enum.Material.Air then
            hum.Jump = true
        end

        local want = st.Sprint and not hum.SeatPart and UIS:IsKeyDown(Enum.KeyCode.LeftShift)
            and hum.MoveDirection.Magnitude > 0.1
        if want then
            if not sprinting then
                sprinting = true
                baseSpeed = hum.WalkSpeed
            end
            hum.WalkSpeed = st.SprintSpeed
        elseif sprinting then
            sprinting = false
            hum.WalkSpeed = baseSpeed
        end
    end)

    autoCard:Toggle("Click-teleport (Ctrl + clique)", false, function(on) st.ClickTp = on end)
    autoCard:Toggle("Anti-void (volta ao último chão seguro)", false, function(on)
        st.AntiVoid = on
        if not on then safeCF = nil end
    end)
    autoCard:Toggle("Anti-ragdoll (levanta sozinho)", false, function(on)
        st.AntiRag = on
        if not on then
            local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            if hum then
                hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
                hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
            end
            ragChar = nil
        end
    end)
    autoCard:Toggle("Auto-pulo (segure Espaço)", false, function(on) st.AutoJump = on end)
    autoCard:Toggle("Auto-sprint (segure Shift)", false, function(on) st.Sprint = on end)
    autoCard:Slider("Velocidade do sprint", 18, 60, 24, function(v) st.SprintSpeed = v end)
    autoCard:Note("Click-teleport usa o teleporte gradual. Anti-void só age a pé: ele guarda o último chão onde você pisou e volta para lá se cair no vazio. Anti-ragdoll cobre os estados de queda do Humanoid; ragdolls feitos por script do jogo com juntas próprias não são cobertos. Auto-pulo e auto-sprint dependem de teclado.")
end)

Settings.safe("Pânico e modo gravação", function()
    local sub = P.Settings:SubTab("🚨 Pânico")
    local card = sub:Card("Modo gravação e pânico", "🚨", 1)
    local recording, panic, forcedHide, worldOff = false, false, false, true
    local recSaved, panicSaved, hiddenSet = {}, {}, {}
    local WORLD_LABELS = {"Fullbright", "Sem neblina", "Sem efeitos de tela", "Campo de visão personalizado", "Zoom livre"}
    local KEEP = {"Som de clique", "Notificações", "Salvar e restaurar", "Modo gravação", "Pânico"}

    local function matches(key, list)
        for _, w in ipairs(list) do
            if string.find(key, w, 1, true) then return true end
        end
        return false
    end
    local function hold(seconds)
        Settings.cfgHold = (Settings.cfgHold or 0) + 1
        task.delay(seconds, function() Settings.cfgHold = Settings.cfgHold - 1 end)
    end

    -- Esconde todas as ScreenGuis do menu (painel, ESP, círculo, neve, fogos) e lembra quais estavam visíveis.
    local function sweepHide()
        for _, root in ipairs({playerGui, guiRoot}) do
            for _, g in ipairs(root:GetChildren()) do
                if g:IsA("ScreenGui") and string.sub(g.Name, 1, 5) == "Kawan" and g.Enabled then
                    hiddenSet[g] = true
                    g.Enabled = false
                end
            end
        end
    end
    local function setHidden(on)
        Settings.recording = on
        if on then
            sweepHide()
            task.spawn(function()
                while Settings.recording and gui.Parent do
                    task.wait(0.4)
                    sweepHide()
                end
            end)
        else
            for g in pairs(hiddenSet) do
                if g.Parent then g.Enabled = true end
                hiddenSet[g] = nil
            end
        end
    end

    local function worldToggles(off)
        hold(0.8)
        if off then
            recSaved = {}
            for _, item in ipairs(Settings.cfgItems) do
                if item.kind == "toggle" and matches(item.key, WORLD_LABELS) and item.get() then
                    table.insert(recSaved, item)
                    item.set(false)
                end
            end
        else
            for _, item in ipairs(recSaved) do item.set(true) end
            recSaved = {}
        end
    end

    card:Toggle("Modo gravação (esconde painel, ESP, círculo e brilho das caixas)", false, function(on)
        recording = on
        if on then
            setHidden(true)
            if worldOff then worldToggles(true) end
        else
            worldToggles(false)
            if not panic then setHidden(false) end
        end
    end)
    local recItem = Settings.cfgItems[#Settings.cfgItems]
    recItem.noValue = true
    if not recItem.keyEntry.key then
        recItem.keyEntry.key = Enum.KeyCode.End
        recItem.keyEntry.button.Text = "End"
    end

    card:Toggle("Pânico (desliga todas as opções e esconde tudo)", false, function(on)
        panic = on
        hold(0.8)
        if on then
            panicSaved = {}
            for _, item in ipairs(Settings.cfgItems) do
                if item.kind == "toggle" and not item.noValue and not matches(item.key, KEEP) and item.get() then
                    table.insert(panicSaved, item)
                    item.set(false)
                end
            end
            if not recording then
                forcedHide = true
                setHidden(true)
            end
        else
            for _, item in ipairs(panicSaved) do item.set(true) end
            panicSaved = {}
            if forcedHide then
                forcedHide = false
                if not recording then setHidden(false) end
            end
        end
    end)
    local panicItem = Settings.cfgItems[#Settings.cfgItems]
    panicItem.noValue = true
    if not panicItem.keyEntry.key then
        panicItem.keyEntry.key = Enum.KeyCode.Delete
        panicItem.keyEntry.button.Text = "Delete"
    end

    card:Toggle("Modo gravação também desliga visuais do mundo (fullbright, neblina, FOV, zoom)", true, function(on)
        worldOff = on
    end)
    card:Note("Teclas padrão: End liga e desliga o modo gravação, Delete liga e desliga o pânico; dá para trocar no botão de tecla de cada opção. Modo gravação só esconde o que é desenhado pelo menu: painel, ESP, círculo de FOV, neve e chams. Pânico desliga todas as opções ligadas, esconde tudo e, ao desligar, religa exatamente o que estava ligado. Movimento da câmera do aimbot, hitbox e efeitos do jogo que continuarem ligados aparecem na gravação.")
end)

Settings.safe("Rage: kill aura, reach, spinbot, CFrame speed e auto-interagir", function()
    local sub = Settings.novasSub or P.Home:SubTab("🆕 Novas")
    local atk = sub:Card("Ataque", "⚔️", 1)
    local mov = sub:Card("Movimento e farm", "☠️", 2)
    local ext = sub:Card("Extras de rage", "💀", 2)
    local carSub = P.Carro:SubTab("🚗 Carro")
    local carPull = carSub:Card("🚗 Puxar veículos", "🚗", 1)
    local carThrow = carSub:Card("🏋️ Carregar e arremessar", "🏋️", 2)
    local R = {Aura = false, AuraRange = 12, AuraDelay = 150, AuraFace = true, Reach = false, ReachSize = 12,
        Spin = false, SpinSpeed = 20, CfSpeed = false, CfValue = 20, AutoPrompt = false, PromptRange = 12, Filter = "",
        AuraPriority = 1, AuraMax = 1, AuraAngle = 360, AuraLowHP = 100, AuraWall = false, AuraFF = false,
        AuraTouch = true, AuraEquip = false, AuraHold = false, AuraRing = false,
        AuraMethod = 3, AuraCam = false, AuraDiag = true}

    local function validEnemy(p)
        if p == player then return false end
        local ac = Settings.aimCfg
        if ac and ac.Teamcheck and player.Team and p.Team == player.Team then return false end
        if ac and ac.Friendcheck and Settings.isFriendCached and Settings.isFriendCached(p) then return false end
        local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
        return hum ~= nil and hum.Health > 0
    end

    -- ===== Kill aura: usa a ferramenta equipada em quem estiver no alcance =====
    local function auraTargets(root)
        local found = {}
        local params
        if R.AuraWall then
            params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {player.Character}
        end
        local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
        for _, p in ipairs(Players:GetPlayers()) do
            if validEnemy(p) then
                local ch = p.Character
                local r = ch and ch:FindFirstChild("HumanoidRootPart")
                local h = ch and ch:FindFirstChildOfClass("Humanoid")
                if r and h and not (R.AuraFF and ch:FindFirstChildOfClass("ForceField")) then
                    local d = (r.Position - root.Position).Magnitude
                    local ok = d <= R.AuraRange and math.min(h.Health / math.max(h.MaxHealth, 1), 1) * 100 <= R.AuraLowHP
                    if ok and R.AuraAngle < 360 and look.Magnitude > 0.01 then
                        local flat = Vector3.new(r.Position.X - root.Position.X, 0, r.Position.Z - root.Position.Z)
                        if flat.Magnitude > 0.01 then
                            local ang = math.deg(math.acos(math.clamp(look.Unit:Dot(flat.Unit), -1, 1)))
                            ok = ang <= R.AuraAngle / 2
                        end
                    end
                    if ok and params then
                        local hit = workspace:Raycast(root.Position, r.Position - root.Position, params)
                        ok = hit == nil or hit.Instance:IsDescendantOf(ch)
                    end
                    if ok then
                        table.insert(found, {part = r, score = R.AuraPriority == 2 and h.Health or d})
                    end
                end
            end
        end
        table.sort(found, function(a, b) return a.score < b.score end)
        return found
    end

    local lastHit, lastReason = 0, nil
    local function auraDiag(reason)
        if R.AuraDiag and reason ~= lastReason then
            lastReason = reason
            notify("Kill aura: " .. reason)
        end
    end
    local function touchPartsOf(ch)
        local list = {}
        for _, n in ipairs({"HumanoidRootPart", "Head", "UpperTorso", "Torso"}) do
            local part = ch:FindFirstChild(n)
            if part and part:IsA("BasePart") then table.insert(list, part) end
        end
        return list
    end
    RunService.Heartbeat:Connect(function()
        if not R.Aura then lastReason = nil return end
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health <= 0 then auraDiag("personagem indisponível") return end
        local tool = char:FindFirstChildOfClass("Tool")
        if not tool then
            local bp = player:FindFirstChildOfClass("Backpack")
            local first = bp and bp:FindFirstChildOfClass("Tool")
            if R.AuraEquip and first then
                pcall(function() hum:EquipTool(first) end)
                auraDiag("equipando " .. first.Name)
            else
                auraDiag("nenhuma ferramenta equipada (equipe a arma ou ligue o equipar automático)")
            end
            return
        end
        if R.AuraHold and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
            auraDiag("aguardando você segurar o clique esquerdo")
            return
        end
        local now = os.clock()
        if now - lastHit < R.AuraDelay / 1000 then return end
        local targets = auraTargets(root)
        if #targets == 0 then auraDiag("nenhum alvo no alcance (" .. R.AuraRange .. " studs)") return end
        lastHit = now
        local first = targets[1].part
        auraDiag("golpeando com " .. tool.Name)
        if R.AuraFace then
            local pos = first.Position
            root.CFrame = CFrame.lookAt(root.Position, Vector3.new(pos.X, root.Position.Y, pos.Z))
        end
        if R.AuraCam then
            local cam = workspace.CurrentCamera
            if cam then cam.CFrame = CFrame.lookAt(cam.CFrame.Position, first.Position) end
        end
        if R.AuraMethod == 1 or R.AuraMethod == 3 then
            pcall(function() tool:Activate() end)
            task.delay(0.05, function() pcall(function() tool:Deactivate() end) end)
        end
        if (R.AuraMethod == 2 or R.AuraMethod == 3) and type(mouse1click) == "function" then
            pcall(mouse1click)
        end
        local handle = tool:FindFirstChild("Handle")
        if R.AuraTouch and type(firetouchinterest) == "function" and handle and handle:IsA("BasePart") then
            for i = 1, math.min(R.AuraMax, #targets) do
                local ch = targets[i].part.Parent
                for _, tr in ipairs(touchPartsOf(ch)) do
                    pcall(function()
                        firetouchinterest(handle, tr, 0)
                        firetouchinterest(handle, tr, 1)
                    end)
                end
            end
        end
    end)

    -- Círculo de alcance da kill aura
    local auraRing = new("CylinderHandleAdornment", {Name = "KawanAuraRing", Height = 0.15, Transparency = 0.35,
        AlwaysOnTop = true, ZIndex = 1, CFrame = CFrame.new(0, -2.9, 0) * CFrame.Angles(math.rad(90), 0, 0),
        Color3 = accent}, workspace.CurrentCamera)
    task.spawn(function()
        while gui.Parent do
            task.wait(0.1)
            local char = player.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            local cam = workspace.CurrentCamera
            if cam and auraRing.Parent ~= cam then auraRing.Parent = cam end
            if R.AuraRing and root then
                auraRing.Adornee = root
                auraRing.Radius = R.AuraRange
                auraRing.InnerRadius = math.max(R.AuraRange - 0.3, 0)
                auraRing.Color3 = accent
            else
                auraRing.Adornee = nil
            end
        end
    end)
    gui.Destroying:Connect(function() pcall(function() auraRing:Destroy() end) end)

    -- ===== Reach: aumenta o Handle da arma equipada (golpes por Touched) =====
    local reachOrig = setmetatable({}, {__mode = "k"})
    local function restoreReach(handle)
        local o = reachOrig[handle]
        if o and handle.Parent then
            handle.Size, handle.Transparency, handle.Massless, handle.CanCollide = o.Size, o.Transparency, o.Massless, o.CanCollide
        end
        reachOrig[handle] = nil
    end
    task.spawn(function()
        while gui.Parent do
            task.wait(0.2)
            local char = player.Character
            local tool = char and char:FindFirstChildOfClass("Tool")
            local handle = tool and tool:FindFirstChild("Handle")
            if handle and not handle:IsA("BasePart") then handle = nil end
            for h in pairs(reachOrig) do
                if h ~= handle or not R.Reach then restoreReach(h) end
            end
            if R.Reach and handle then
                if not reachOrig[handle] then
                    reachOrig[handle] = {Size = handle.Size, Transparency = handle.Transparency,
                        Massless = handle.Massless, CanCollide = handle.CanCollide}
                end
                local s = R.ReachSize
                handle.Size = Vector3.new(s, s, s)
                handle.Transparency = 0.9
                handle.Massless = true
                handle.CanCollide = false
            end
        end
    end)
    gui.Destroying:Connect(function()
        for h in pairs(reachOrig) do restoreReach(h) end
    end)

    -- ===== Spinbot e CFrame speed =====
    local spinHum, spinAuto
    RunService.Heartbeat:Connect(function(dt)
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not hum or not root or hum.Health <= 0 then return end
        if R.Spin and not hum.SeatPart then
            if spinHum ~= hum then spinHum, spinAuto = hum, hum.AutoRotate end
            hum.AutoRotate = false
            root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(R.SpinSpeed * 30 * dt), 0)
        elseif spinHum == hum then
            hum.AutoRotate = spinAuto
            spinHum = nil
        end
        if R.CfSpeed and not hum.SeatPart and hum.MoveDirection.Magnitude > 0.1 then
            root.CFrame = root.CFrame + hum.MoveDirection * (R.CfValue * dt)
        end
    end)

    -- ===== Auto-interagir com ProximityPrompts por perto =====
    local prompts, lastFire = {}, setmetatable({}, {__mode = "k"})
    local scanned = false
    local function track(d) if d:IsA("ProximityPrompt") then prompts[d] = true end end
    workspace.DescendantAdded:Connect(track)
    workspace.DescendantRemoving:Connect(function(d) prompts[d] = nil end)
    local function promptPos(p)
        local a = p.Parent
        if not a then return nil end
        if a:IsA("BasePart") then return a.Position end
        if a:IsA("Attachment") then return a.WorldPosition end
        if a:IsA("Model") then return a:GetPivot().Position end
        return nil
    end
    task.spawn(function()
        while gui.Parent do
            task.wait(0.15)
            if R.AutoPrompt then
                if not scanned then
                    scanned = true
                    local n = 0
                    for _, d in ipairs(workspace:GetDescendants()) do
                        track(d)
                        n += 1
                        if n % 800 == 0 then task.wait() end
                    end
                end
                local char = player.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if root then
                    local filter = string.lower(R.Filter)
                    local now = os.clock()
                    for p in pairs(prompts) do
                        if p.Parent and p.Enabled and (lastFire[p] or 0) + 0.8 < now then
                            local pos = promptPos(p)
                            if pos and (pos - root.Position).Magnitude <= math.min(R.PromptRange, p.MaxActivationDistance) then
                                local text = string.lower(p.ActionText .. " " .. p.ObjectText .. " " .. p.Parent.Name)
                                if filter == "" or string.find(text, filter, 1, true) then
                                    lastFire[p] = now
                                    if type(fireproximityprompt) == "function" then
                                        pcall(fireproximityprompt, p)
                                    else
                                        task.spawn(function()
                                            pcall(function()
                                                p:InputHoldBegin()
                                                task.wait(p.HoldDuration + 0.05)
                                                p:InputHoldEnd()
                                            end)
                                        end)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end)

    -- ===== Extras: triggerbot, anti-aim, orbitar / atrás do alvo, bunny hop e HUD do alvo =====
    local X = {Trig = false, TrigDelay = 80, TrigDist = 300, TrigHold = false,
        Anti = false, AntiAngle = 90, AntiMode = 1,
        Orbit = false, OrbitMode = 1, OrbitRadius = 8, OrbitSpeed = 6, OrbitHeight = 0, OrbitRange = 100,
        Bhop = false, Hud = false,
        Veh = false, VehMode = 1, VehRadius = 20, VehHeight = 2, VehRange = 500, VehMax = 30}

    -- Triggerbot: dispara a ferramenta quando a mira passa por cima de um inimigo
    local trigLast = 0
    RunService.Heartbeat:Connect(function()
        if not X.Trig then return end
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local tool = char and char:FindFirstChildOfClass("Tool")
        local cam = workspace.CurrentCamera
        if not hum or hum.Health <= 0 or not tool or not cam then return end
        if X.TrigHold and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return end
        local now = os.clock()
        if now - trigLast < X.TrigDelay / 1000 then return end
        local loc = UIS.MouseBehavior == Enum.MouseBehavior.LockCenter
            and Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2) or UIS:GetMouseLocation()
        local ray = cam:ViewportPointToRay(loc.X, loc.Y)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {char}
        local hit = workspace:Raycast(ray.Origin, ray.Direction * X.TrigDist, params)
        local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
        local owner = model and Players:GetPlayerFromCharacter(model)
        if owner and validEnemy(owner) then
            trigLast = now
            pcall(function() tool:Activate() end)
        end
    end)

    -- Veículos: rastreia todo VehicleSeat do mapa (varredura única ao ligar + eventos)
    local vehSeats, vehScanned, vehList, vehT, vehAng = {}, false, {}, 0, 0
    local function trackSeat(d) if d:IsA("VehicleSeat") then vehSeats[d] = true end end
    workspace.DescendantAdded:Connect(trackSeat)
    workspace.DescendantRemoving:Connect(function(d) vehSeats[d] = nil end)
    local function vehModelOf(seat)
        local m = seat:FindFirstAncestorWhichIsA("Model")
        while m and m.Parent and m.Parent:IsA("Model") do m = m.Parent end
        return m
    end
    local function scanVehicles()
        if vehScanned then return end
        vehScanned = true
        task.spawn(function()
            local n = 0
            for _, d in ipairs(workspace:GetDescendants()) do
                trackSeat(d)
                n += 1
                if n % 800 == 0 then task.wait() end
            end
        end)
    end

    local carry = {Model = nil, Seat = nil, Last = nil, Height = 12, Power = 300, Dir = 1, Auto = false, Spin = true}

    -- Orbitar / ficar atrás do alvo, anti-aim e bunny hop
    local orbitAng, jitterSign = 0, 1
    local antiHum, antiAuto
    RunService.Heartbeat:Connect(function(dt)
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not hum or not root or hum.Health <= 0 then return end
        local cam = workspace.CurrentCamera
        local seated = hum.SeatPart ~= nil

        local orbiting = false
        local center = root.Position
        if X.Orbit and not seated then
            local best, bestD
            for _, p in ipairs(Players:GetPlayers()) do
                if validEnemy(p) then
                    local r = p.Character:FindFirstChild("HumanoidRootPart")
                    if r then
                        local d = (r.Position - root.Position).Magnitude
                        if d <= X.OrbitRange and (not bestD or d < bestD) then best, bestD = r, d end
                    end
                end
            end
            if best then
                orbiting = true
                orbitAng = orbitAng + dt * X.OrbitSpeed
                local tp = best.Position
                center = tp
                local pos
                if X.OrbitMode == 1 then
                    pos = tp + Vector3.new(math.cos(orbitAng), 0, math.sin(orbitAng)) * X.OrbitRadius
                else
                    pos = tp - best.CFrame.LookVector * X.OrbitRadius
                end
                pos = pos + Vector3.new(0, X.OrbitHeight, 0)
                root.CFrame = CFrame.lookAt(pos, Vector3.new(tp.X, pos.Y, tp.Z))
                root.AssemblyLinearVelocity = Vector3.zero
            end
        end

        if X.Anti and not orbiting and not R.Spin and not seated and cam then
            if antiHum ~= hum then antiHum, antiAuto = hum, hum.AutoRotate end
            hum.AutoRotate = false
            local look = cam.CFrame.LookVector
            local yaw = math.atan2(-look.X, -look.Z)
            local off
            if X.AntiMode == 1 then
                jitterSign = -jitterSign
                off = jitterSign * math.rad(X.AntiAngle)
            else
                off = math.rad(math.random(-X.AntiAngle, X.AntiAngle))
            end
            root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw + off, 0)
        elseif antiHum == hum then
            hum.AutoRotate = antiAuto
            antiHum = nil
        end

        if X.Bhop and not seated and UIS:IsKeyDown(Enum.KeyCode.Space) and not UIS:GetFocusedTextBox() then
            hum.Jump = true
        end

        -- Puxar todos os veículos para o centro (alvo da órbita, ou você se não houver alvo)
        if X.Veh then
            scanVehicles()
            local now = os.clock()
            if now - vehT > 0.5 then
                vehT = now
                local mine = hum.SeatPart and vehModelOf(hum.SeatPart)
                local seen, arr = {}, {}
                for seat in pairs(vehSeats) do
                    if seat.Parent then
                        local m = vehModelOf(seat)
                        if m and m ~= mine and m ~= carry.Model and not seen[m] then
                            seen[m] = true
                            local d = (seat.Position - root.Position).Magnitude
                            if d <= X.VehRange then table.insert(arr, {m = m, d = d, seat = seat}) end
                        end
                    end
                end
                table.sort(arr, function(a, b) return a.d < b.d end)
                for i = #arr, X.VehMax + 1, -1 do arr[i] = nil end
                vehList = arr
            end
            vehAng = vehAng + dt * X.OrbitSpeed
            local n = #vehList
            for i, v in ipairs(vehList) do
                local m = v.m
                if m.Parent then
                    local pos, cf
                    if X.VehMode == 1 then
                        local a = vehAng + (i / math.max(n, 1)) * math.pi * 2
                        pos = center + Vector3.new(math.cos(a), 0, math.sin(a)) * X.VehRadius + Vector3.new(0, X.VehHeight, 0)
                        cf = CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z))
                    elseif X.VehMode == 2 then
                        pos = root.Position - root.CFrame.LookVector * (X.VehRadius + (i - 1) * 9) + Vector3.new(0, X.VehHeight, 0)
                        cf = CFrame.lookAt(pos, pos + root.CFrame.LookVector)
                    else
                        pos = center + Vector3.new(0, X.VehHeight + (i - 1) * 6, 0)
                        cf = CFrame.new(pos)
                    end
                    pcall(function()
                        m:PivotTo(cf)
                        local pp = m.PrimaryPart or v.seat
                        pp.AssemblyLinearVelocity = Vector3.zero
                        pp.AssemblyAngularVelocity = Vector3.zero
                    end)
                end
            end
        end
    end)

    -- Carregar um veículo sobre a cabeça e arremessar (direção pela câmera: funciona em terceira pessoa)
    local function nearestVehicle()
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not root then return nil end
        local mine = hum and hum.SeatPart and vehModelOf(hum.SeatPart)
        local best, bestSeat, bestD
        for seat in pairs(vehSeats) do
            if seat.Parent then
                local m = vehModelOf(seat)
                if m and m ~= mine and m ~= carry.Model and m ~= carry.Last then
                    local d = (seat.Position - root.Position).Magnitude
                    if d <= 400 and (not bestD or d < bestD) then best, bestSeat, bestD = m, seat, d end
                end
            end
        end
        return best, bestSeat
    end
    local function grabVehicle()
        task.spawn(function()
            if not vehScanned then
                scanVehicles()
                notify("Escaneando veículos do mapa...")
                task.wait(1.5)
            end
            local m, seat = nearestVehicle()
            if not m then notify("Nenhum veículo com VehicleSeat em até 400 studs") return end
            carry.Model, carry.Seat = m, seat
            notify("Carregando: " .. m.Name)
        end)
    end
    RunService.Heartbeat:Connect(function()
        local m = carry.Model
        if not m then return end
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root or not m.Parent then carry.Model = nil return end
        local cf = CFrame.new(root.Position + Vector3.new(0, carry.Height, 0))
        if carry.Spin then cf = cf * CFrame.Angles(0, math.rad((os.clock() * 90) % 360), 0) end
        pcall(function()
            m:PivotTo(cf)
            local pp = m.PrimaryPart or carry.Seat
            pp.AssemblyLinearVelocity = Vector3.zero
            pp.AssemblyAngularVelocity = Vector3.zero
        end)
    end)
    local function throwVehicle()
        local m, seat = carry.Model, carry.Seat
        if not m or not m.Parent then notify("Pegue um veículo primeiro") return end
        carry.Model, carry.Last = nil, m
        local cam = workspace.CurrentCamera
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        local pivot = m:GetPivot().Position
        local dir
        if carry.Dir == 1 and cam then
            dir = cam.CFrame.LookVector
        elseif carry.Dir == 2 and root then
            dir = root.CFrame.LookVector
        else
            local best, bestD
            for _, p in ipairs(Players:GetPlayers()) do
                if validEnemy(p) then
                    local r = p.Character:FindFirstChild("HumanoidRootPart")
                    if r then
                        local d = (r.Position - pivot).Magnitude
                        if not bestD or d < bestD then best, bestD = r, d end
                    end
                end
            end
            dir = best and (best.Position - pivot).Unit or (cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1))
        end
        dir = (dir + Vector3.new(0, 0.15, 0)).Unit
        local pp = m.PrimaryPart or seat
        task.spawn(function()
            for _ = 1, 12 do
                pcall(function()
                    pp.AssemblyLinearVelocity = dir * carry.Power
                    pp.AssemblyAngularVelocity = Vector3.new(math.random(-5, 5), math.random(-5, 5), math.random(-5, 5))
                end)
                RunService.Heartbeat:Wait()
            end
            if carry.Auto and not carry.Model then
                local nm, ns = nearestVehicle()
                if nm then carry.Model, carry.Seat = nm, ns end
            end
        end)
    end

    -- HUD do alvo mais próximo (nome, vida e distância)
    local hudGui = new("ScreenGui", {Name = "KawanTargetHud", ResetOnSpawn = false, IgnoreGuiInset = true}, gui.Parent)
    local hudLbl = new("TextLabel", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 60),
        Size = UDim2.fromOffset(260, 26), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35,
        TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 14, Text = "", Visible = false,
        BorderSizePixel = 0}, hudGui)
    new("UICorner", {CornerRadius = UDim.new(0, 8)}, hudLbl)
    task.spawn(function()
        while gui.Parent do
            task.wait(0.1)
            if X.Hud then
                local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                local best, bestD, bestHum
                if root then
                    for _, p in ipairs(Players:GetPlayers()) do
                        if validEnemy(p) then
                            local r = p.Character:FindFirstChild("HumanoidRootPart")
                            if r then
                                local d = (r.Position - root.Position).Magnitude
                                if not bestD or d < bestD then
                                    best, bestD, bestHum = p, d, p.Character:FindFirstChildOfClass("Humanoid")
                                end
                            end
                        end
                    end
                end
                hudLbl.Visible = true
                hudLbl.Text = best and string.format("%s  •  %d HP  •  %dm", best.DisplayName,
                    math.floor(bestHum.Health + 0.5), math.floor(bestD + 0.5)) or "Sem alvo por perto"
            else
                hudLbl.Visible = false
            end
        end
    end)
    gui.Destroying:Connect(function() pcall(function() hudGui:Destroy() end) end)

    atk:Toggle("Kill aura (usa a arma equipada em quem estiver perto)", false, function(on) R.Aura = on end)
    atk:Slider("Alcance da kill aura (studs)", 5, 40, 12, function(v) R.AuraRange = v end)
    atk:Slider("Atraso entre golpes (ms)", 50, 1000, 150, function(v) R.AuraDelay = v end)
    atk:Toggle("Virar para o alvo ao golpear", true, function(on) R.AuraFace = on end)
    atk:Dropdown("Prioridade da kill aura:", {"Mais perto", "Menor vida"}, 1, function(_, i) R.AuraPriority = i end)
    atk:Slider("Máximo de alvos por golpe", 1, 10, 1, function(v) R.AuraMax = v end)
    atk:Slider("Ângulo de ataque (360 = ao redor)", 30, 360, 360, function(v) R.AuraAngle = v end)
    atk:Slider("Só alvos com vida até (%)", 10, 100, 100, function(v) R.AuraLowHP = v end)
    atk:Toggle("Wall Check (não golpeia através de parede)", false, function(on) R.AuraWall = on end)
    atk:Toggle("Ignorar alvos com ForceField", false, function(on) R.AuraFF = on end)
    atk:Toggle("Acertar por Touched (firetouchinterest no Handle)", true, function(on) R.AuraTouch = on end)
    atk:Toggle("Equipar arma da mochila automaticamente", false, function(on) R.AuraEquip = on end)
    atk:Toggle("Só golpear segurando o clique esquerdo", false, function(on) R.AuraHold = on end)
    atk:Toggle("Mostrar círculo de alcance", false, function(on) R.AuraRing = on end)
    atk:Dropdown("Método de golpe:", {"Tool:Activate", "Clique do mouse (executor)", "Os dois"}, 3,
        function(_, i) R.AuraMethod = i end)
    atk:Toggle("Apontar a câmera para o alvo ao golpear (armas de mira)", false, function(on) R.AuraCam = on end)
    atk:Toggle("Diagnóstico da kill aura (avisa por que não golpeou)", true, function(on) R.AuraDiag = on end)
    atk:Toggle("Reach da arma (Handle maior)", false, function(on) R.Reach = on end)
    atk:Slider("Tamanho do reach", 4, 40, 12, function(v) R.ReachSize = v end)
    atk:Note("Kill aura chama Tool:Activate na arma equipada, então vale para armas e corpo a corpo que usam o clique da ferramenta. O método Clique do mouse usa mouse1click do executor, para armas que leem o clique em vez de Activated; use junto com apontar a câmera em armas de mira. O diagnóstico avisa quando muda o motivo de não golpear (sem arma, sem alvo, aguardando clique). O acerto por Touched precisa de firetouchinterest no executor e do Handle da arma; o máximo de alvos só vale com ele ligado. Reach só ajuda se o golpe for detectado por Touched no Handle. As duas respeitam Friend Check e Team Check da aba Mira.")

    mov:Toggle("Spinbot (girar o personagem)", false, function(on) R.Spin = on end)
    mov:Slider("Velocidade do giro", 1, 50, 20, function(v) R.SpinSpeed = v end)
    mov:Toggle("CFrame speed (corre sem mexer no WalkSpeed)", false, function(on) R.CfSpeed = on end)
    mov:Slider("Velocidade extra (studs/s)", 5, 100, 20, function(v) R.CfValue = v end)
    mov:Toggle("Auto-interagir com prompts por perto", false, function(on) R.AutoPrompt = on end)
    mov:Slider("Alcance da interação (studs)", 5, 30, 12, function(v) R.PromptRange = v end)
    mov:TextBox("Filtro de interação (ação ou objeto):", "Vazio = todos os prompts", "", function(t) R.Filter = t end)
    mov:Note("Spinbot gira o corpo a cada quadro; na primeira pessoa a câmera gira junto. CFrame speed soma deslocamento ao seu movimento e pode atravessar paredes finas. Auto-interagir dispara qualquer prompt no alcance, inclusive porta, carro e loja: use o filtro (por exemplo, coletar) para só pegar o que importa.")
    ext:Toggle("Triggerbot (atira quando a mira passa em inimigo)", false, function(on) X.Trig = on end)
    ext:Slider("Atraso do triggerbot (ms)", 0, 500, 80, function(v) X.TrigDelay = v end)
    ext:Slider("Distância do triggerbot (studs)", 20, 1000, 300, function(v) X.TrigDist = v end)
    ext:Toggle("Triggerbot só com botão direito pressionado", false, function(on) X.TrigHold = on end)
    ext:Toggle("Orbitar / grudar no inimigo mais próximo", false, function(on) X.Orbit = on end)
    ext:Dropdown("Modo de grude:", {"Orbitar", "Atrás do alvo"}, 1, function(_, i) X.OrbitMode = i end)
    ext:Slider("Raio / distância do grude (studs)", 3, 30, 8, function(v) X.OrbitRadius = v end)
    ext:Slider("Velocidade da órbita", 1, 20, 6, function(v) X.OrbitSpeed = v end)
    ext:Slider("Altura em relação ao alvo (studs)", -5, 15, 0, function(v) X.OrbitHeight = v end)
    ext:Slider("Alcance para escolher o alvo (studs)", 20, 300, 100, function(v) X.OrbitRange = v end)
    carPull:Toggle("Puxar todos os veículos junto (VehicleSeat)", false, function(on) X.Veh = on end)
    carPull:Dropdown("Formação dos veículos:", {"Anel girando", "Fila atrás de mim", "Pilha sobre o centro"}, 1,
        function(_, i) X.VehMode = i end)
    carPull:Slider("Raio / espaçamento dos veículos (studs)", 5, 80, 20, function(v) X.VehRadius = v end)
    carPull:Slider("Altura dos veículos (studs)", 0, 30, 2, function(v) X.VehHeight = v end)
    carPull:Slider("Alcance da busca de veículos (studs)", 50, 3000, 500, function(v) X.VehRange = v end)
    carPull:Slider("Máximo de veículos", 1, 100, 30, function(v) X.VehMax = v end)
    carThrow:Button("Pegar veículo mais próximo sobre a cabeça", "PEGAR", grabVehicle)
    carThrow:Button("Arremessar o veículo carregado", "ARREMESSAR", throwVehicle)
    carThrow:Button("Soltar sem arremessar", "SOLTAR", function()
        if carry.Model then carry.Last = carry.Model carry.Model = nil end
    end)
    carThrow:Slider("Altura do veículo sobre a cabeça (studs)", 4, 40, 12, function(v) carry.Height = v end)
    carThrow:Slider("Potência do arremesso", 50, 2000, 300, function(v) carry.Power = v end)
    carThrow:Dropdown("Direção do arremesso:", {"Direção da câmera", "Direção do personagem", "Inimigo mais próximo"}, 1,
        function(_, i) carry.Dir = i end)
    carThrow:Toggle("Pegar o próximo veículo depois de arremessar", false, function(on) carry.Auto = on end)
    carThrow:Toggle("Girar o veículo sobre a cabeça", true, function(on) carry.Spin = on end)
    ext:Toggle("Anti-aim (balançar o corpo)", false, function(on) X.Anti = on end)
    ext:Dropdown("Modo do anti-aim:", {"Jitter (alterna)", "Aleatório"}, 1, function(_, i) X.AntiMode = i end)
    ext:Slider("Ângulo do anti-aim (graus)", 10, 180, 90, function(v) X.AntiAngle = v end)
    ext:Toggle("Bunny hop (segure espaço)", false, function(on) X.Bhop = on end)
    ext:Toggle("HUD do alvo mais próximo", false, function(on) X.Hud = on end)
    ext:Note("Triggerbot usa Tool:Activate na arma equipada e respeita Friend Check e Team Check da aba Mira. Orbitar / grudar teleporta seu personagem em volta do inimigo mais próximo dentro do alcance, então combina com a kill aura; desligue para voltar ao normal. Anti-aim vira o corpo em relação à câmera a cada quadro e fica pausado com Spinbot ou grude ligados.")
    carPull:Note("Leva todo carro com VehicleSeat no alcance para o centro: o alvo da órbita (Início > Novas > Extras de rage) ou você, se não houver alvo. A velocidade do anel usa a velocidade da órbita. Seu próprio carro é ignorado. Só aparece para os outros se o seu cliente tiver ownership da física do carro.")
    carThrow:Note("Pegar leva o veículo mais próximo (até 400 studs) para cima da sua cabeça e Arremessar o lança pela direção escolhida; a direção da câmera funciona em terceira pessoa. Só aparece para os outros se o seu cliente tiver ownership da física do carro.")

    -- ===== Acesso ao veículo: teleporte até o carro mais próximo, trancar e destrancar =====
    local carAccess = carSub:Card("🚪 Acesso ao veículo", "🚪", 1)
    local ACCESS = {SitOnTp = true, Range = 500, LockRange = 25}

    local function isDriveSeat(seat)
        if seat:IsA("VehicleSeat") then return true end
        if seat:IsA("Seat") then
            local n = string.lower(seat.Name)
            return string.find(n, "drive", 1, true) ~= nil or string.find(n, "motorista", 1, true) ~= nil
        end
        return false
    end

    -- Banco de motorista mais próximo dentro do alcance (ignora o banco em que você já está).
    local function nearestDriveSeat(maxRange)
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not root then return nil end
        local bestSeat, bestDist
        for _, obj in ipairs(workspace:GetDescendants()) do
            if (obj:IsA("VehicleSeat") or obj:IsA("Seat")) and isDriveSeat(obj)
                and obj ~= (hum and hum.SeatPart) and not obj:IsDescendantOf(char) then
                local d = (obj.Position - root.Position).Magnitude
                if d <= maxRange and (not bestDist or d < bestDist) then
                    bestSeat, bestDist = obj, d
                end
            end
        end
        return bestSeat, bestDist
    end

    -- Tranca = desativa os bancos e liga atributos/valores de "lock"; destranca faz o inverso.
    local function applyVehicleLock(seat, locked)
        local model = seat:FindFirstAncestorWhichIsA("Model") or seat.Parent
        local changed = 0
        local function wanted(name)
            local n = string.lower(name)
            if not string.find(n, "lock", 1, true) then return nil end
            if string.find(n, "unlock", 1, true) then return not locked end
            return locked
        end
        local function handle(inst)
            if inst:IsA("Seat") or inst:IsA("VehicleSeat") then
                if not (locked and inst.Occupant) then
                    inst.Disabled = locked
                    changed += 1
                end
            end
            for name, v in pairs(inst:GetAttributes()) do
                if type(v) == "boolean" then
                    local want = wanted(name)
                    if want ~= nil and v ~= want then
                        inst:SetAttribute(name, want)
                        changed += 1
                    end
                end
            end
            if inst:IsA("BoolValue") then
                local want = wanted(inst.Name)
                if want ~= nil and inst.Value ~= want then
                    inst.Value = want
                    changed += 1
                end
            end
        end
        handle(model)
        for _, d in ipairs(model:GetDescendants()) do handle(d) end
        return changed, model
    end

    carAccess:Button("Teleportar até o carro mais próximo", "TELEPORTAR", function()
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not hum or not root then notify("Personagem ainda não carregou") return end
        local seat, dist = nearestDriveSeat(ACCESS.Range)
        if not seat then
            notify(string.format("Nenhum veículo em até %d studs", ACCESS.Range))
            return
        end
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = seat.CFrame * CFrame.new(0, seat.Size.Y / 2 + 2.5, 0)
        if ACCESS.SitOnTp and not seat.Disabled then hum.Sit = true end
        local model = seat:FindFirstAncestorWhichIsA("Model")
        notify(string.format("Teleportado até %s (%.0f studs)", model and model.Name or seat.Name, dist))
    end)
    carAccess:Toggle("Sentar no banco ao chegar", true, function(on) ACCESS.SitOnTp = on end)
    carAccess:Slider("Alcance da busca de carro (studs)", 50, 3000, 500, function(v) ACCESS.Range = v end)
    carAccess:Button("Destrancar carro mais próximo", "DESTRANCAR", function()
        local seat = nearestDriveSeat(ACCESS.LockRange)
        if not seat then notify(string.format("Nenhum carro em até %d studs", ACCESS.LockRange)) return end
        local n, model = applyVehicleLock(seat, false)
        notify(string.format("%s destrancado • %d ajuste(s)", model.Name, n))
    end)
    carAccess:Button("Trancar carro mais próximo", "TRANCAR", function()
        local seat = nearestDriveSeat(ACCESS.LockRange)
        if not seat then notify(string.format("Nenhum carro em até %d studs", ACCESS.LockRange)) return end
        local n, model = applyVehicleLock(seat, true)
        notify(string.format("%s trancado • %d ajuste(s)", model.Name, n))
    end)
    carAccess:Slider("Alcance para trancar e destrancar (studs)", 5, 100, 25, function(v) ACCESS.LockRange = v end)
    carAccess:Note("Teleportar leva só o seu personagem até o banco do motorista do carro mais próximo. Destrancar e trancar liga ou desliga os bancos e os valores de lock do veículo (atributos e BoolValue com \"lock\" no nome). É uma mudança local: se o jogo guarda a tranca no servidor, ela pode ser revertida. Trancar não mexe em banco ocupado.")
end)

Settings.safe("Armas: recarga rápida e tiro rápido", function()
    local sub = P.Pvp:SubTab("🔫 Armas")
    local card = sub:Card("⚡ Cadência e recarga", "⚡", 1)
    local W = {Reload = false, Fire = false, ReloadMul = 4, FireMul = 3}

    -- Procura nas armas (Tool) valores de recarga e cadência: atributos, NumberValue/IntValue e
    -- tabelas de ModuleScript dentro da própria arma. Guarda o original para restaurar ao desligar.
    local FIRE_HINTS = {"firerate", "fire_rate", "rateoffire", "rof", "rpm", "roundsperminute",
        "cooldown", "firedelay", "shootdelay", "shotdelay", "timebetween", "interval", "delay"}

    local function classify(name, value)
        if type(value) ~= "number" or value <= 0 then return nil end
        local n = string.lower(name)
        if string.find(n, "reload", 1, true) then
            if string.find(n, "speed", 1, true) or string.find(n, "rate", 1, true) then return "reload", "mul" end
            return "reload", "div"
        end
        for _, hint in ipairs(FIRE_HINTS) do
            if string.find(n, hint, 1, true) then
                if hint == "rpm" or hint == "roundsperminute" then return "fire", "mul" end
                local isRate = hint == "firerate" or hint == "fire_rate" or hint == "rateoffire" or hint == "rof"
                if isRate and value >= 20 then return "fire", "mul" end
                return "fire", "div"
            end
        end
        return nil
    end

    local entries = {}
    local seen = setmetatable({}, {__mode = "k"})

    local function register(container, key, setter, value, isInt)
        local cat, mode = classify(key, value)
        if not cat then return end
        seen[container] = seen[container] or {}
        if seen[container][key] then return end
        seen[container][key] = true
        table.insert(entries, {cat = cat, mode = mode, orig = value, set = setter, int = isInt, container = container})
    end

    local function scanTable(t, depth, visited)
        if depth > 3 or visited[t] then return end
        visited[t] = true
        for k, v in pairs(t) do
            if type(k) == "string" then
                if type(v) == "number" then
                    register(t, k, function(x) t[k] = x end, v, false)
                elseif type(v) == "table" then
                    scanTable(v, depth + 1, visited)
                end
            end
        end
    end

    local function scanInstance(root)
        local list = root:GetDescendants()
        table.insert(list, root)
        for _, inst in ipairs(list) do
            for name, v in pairs(inst:GetAttributes()) do
                register(inst, "@" .. name, function(x) inst:SetAttribute(name, x) end, v, false)
            end
            if inst:IsA("NumberValue") or inst:IsA("IntValue") then
                register(inst, "Value:" .. inst.Name, function(x) inst.Value = x end, inst.Value, inst:IsA("IntValue"))
            elseif inst:IsA("ModuleScript") then
                local ok, mod = pcall(require, inst)
                if ok and type(mod) == "table" then
                    scanTable(mod, 1, setmetatable({}, {__mode = "k"}))
                end
            end
        end
    end

    local scanned = setmetatable({}, {__mode = "k"})
    local function scanTools()
        local function check(parent)
            if not parent then return end
            for _, c in ipairs(parent:GetChildren()) do
                if c:IsA("Tool") then
                    local n = #c:GetDescendants()
                    if scanned[c] ~= n then
                        scanned[c] = n
                        scanInstance(c)
                    end
                end
            end
        end
        check(player.Character)
        check(player:FindFirstChildOfClass("Backpack"))
    end

    local function targetValue(e)
        local on = (e.cat == "reload" and W.Reload) or (e.cat == "fire" and W.Fire)
        if not on then return e.orig end
        local mul = e.cat == "reload" and W.ReloadMul or W.FireMul
        local v
        if e.mode == "div" then v = math.max(e.orig / mul, 0.01) else v = e.orig * mul end
        if e.int then v = math.max(math.floor(v + 0.5), 0) end
        return v
    end

    local function applyAll()
        for i = #entries, 1, -1 do
            local e = entries[i]
            local gone = typeof(e.container) == "Instance" and not e.container:IsDescendantOf(game)
            if gone or not pcall(function() e.set(targetValue(e)) end) then
                table.remove(entries, i)
            end
        end
    end

    local function countCat(cat)
        local n = 0
        for _, e in ipairs(entries) do if e.cat == cat then n += 1 end end
        return n
    end

    local acc = 0
    local conn = RunService.Heartbeat:Connect(function(dt)
        acc += dt
        if acc < 1 then return end
        acc = 0
        if not (W.Reload or W.Fire) then return end
        scanTools()
        applyAll()
    end)
    gui.Destroying:Connect(function()
        W.Reload, W.Fire = false, false
        applyAll()
        conn:Disconnect()
    end)

    card:Toggle("Recarga rápida", false, function(on)
        W.Reload = on
        scanTools()
        applyAll()
        if not on then notify("Recarga rápida desligada") return end
        local n = countCat("reload")
        notify(n > 0 and string.format("Recarga rápida ativada • %d valor(es) ajustado(s)", n)
            or "Nenhum valor de recarga encontrado nas armas; este jogo provavelmente guarda isso fora da arma")
    end)
    card:Slider("Velocidade da recarga (x)", 2, 20, 4, function(v)
        W.ReloadMul = v
        if W.Reload then applyAll() end
    end)
    card:Toggle("Tiro rápido", false, function(on)
        W.Fire = on
        scanTools()
        applyAll()
        if not on then notify("Tiro rápido desligado") return end
        local n = countCat("fire")
        notify(n > 0 and string.format("Tiro rápido ativado • %d valor(es) ajustado(s)", n)
            or "Nenhum valor de cadência encontrado nas armas; este jogo provavelmente guarda isso fora da arma")
    end)
    card:Slider("Velocidade do tiro (x)", 2, 10, 3, function(v)
        W.FireMul = v
        if W.Fire then applyAll() end
    end)
    card:Note("Lê os valores de recarga e cadência das armas na mão e na mochila (atributos, NumberValue/IntValue e tabelas de ModuleScript dentro da própria arma) e acelera pelo multiplicador. Ao desligar, os valores originais voltam. Só funciona quando o jogo confia no cliente para esses tempos; se a arma ignora, o servidor controla a cadência. Armas novas são lidas sozinhas em até 1 segundo.")
end)

Settings.safe("Detector de staff: linha RGB até administradores", function()
    local sub = P.Players:SubTab("🛡️ Staff")
    local card = sub:Card("Detector de staff", "🛡️", 1)
    local S = {On = true, UseGroup = true, MinRank = 100, Alert = true, Label = true, Thickness = 2, Manual = ""}
    local KEYWORDS = {"staff", "admin", "adm", "moder", "mod", "suporte", "support", "dono", "owner", "ceo",
        "gerente", "manager", "helper", "ajudante", "fundador", "founder", "diretor", "coordenador"}
    local NAME_KEYS = {"cargo", "role", "rank", "staff", "admin", "adm", "permiss", "grupo"}
    local groupId = (game.CreatorType == Enum.CreatorType.Group) and game.CreatorId or nil

    local function hasKeyword(text)
        text = string.lower(tostring(text or ""))
        if text == "" then return false end
        for _, kw in ipairs(KEYWORDS) do
            if #kw <= 3 then
                if string.find(text, "%f[%a]" .. kw .. "%f[%A]") then return true end
            elseif string.find(text, kw, 1, true) then
                return true
            end
        end
        return false
    end
    local function nameLike(name)
        name = string.lower(tostring(name))
        for _, k in ipairs(NAME_KEYS) do
            if string.find(name, k, 1, true) then return true end
        end
        return false
    end
    local function removeName(text, name)
        name = string.lower(name)
        if name == "" then return text end
        local i, j = string.find(text, name, 1, true)
        while i do
            text = string.sub(text, 1, i - 1) .. " " .. string.sub(text, j + 1)
            i, j = string.find(text, name, 1, true)
        end
        return text
    end

    -- Cargo no grupo dono do jogo (consulta assíncrona, guardada por 2 minutos)
    local groupInfo = {}
    local function fetchGroup(p)
        if not groupId then return end
        local g = groupInfo[p.UserId]
        if g and os.clock() - g.t < 120 then return end
        groupInfo[p.UserId] = {rank = g and g.rank or 0, role = g and g.role or "", t = os.clock()}
        task.spawn(function()
            local ok, rank = pcall(function() return p:GetRankInGroup(groupId) end)
            local okr, role = pcall(function() return p:GetRoleInGroup(groupId) end)
            groupInfo[p.UserId] = {rank = ok and rank or 0, role = okr and role or "", t = os.clock()}
        end)
    end

    local function evaluate(p)
        if p == player then return nil end
        local low = string.lower(S.Manual or "")
        for name in string.gmatch(low, "[^,;%s]+") do
            if name == string.lower(p.Name) or name == string.lower(p.DisplayName) then return "lista manual" end
        end
        if S.UseGroup and groupId then
            fetchGroup(p)
            local g = groupInfo[p.UserId]
            if g then
                if g.rank > 0 and g.rank >= S.MinRank then
                    return g.role ~= "" and g.role or ("rank " .. g.rank)
                end
                if g.role ~= "" and hasKeyword(g.role) then return g.role end
            end
        end
        if p.Team and hasKeyword(p.Team.Name) then return "time " .. p.Team.Name end
        for name, v in pairs(p:GetAttributes()) do
            if nameLike(name) then
                if type(v) == "string" and hasKeyword(v) then return v end
                if v == true and (string.find(string.lower(name), "admin", 1, true) or string.find(string.lower(name), "staff", 1, true)) then
                    return name
                end
            end
        end
        for _, c in ipairs(p:GetChildren()) do
            if not (c:IsA("PlayerGui") or c:IsA("Backpack") or c:IsA("PlayerScripts")) then
                local list = c:GetDescendants()
                table.insert(list, c)
                for _, d in ipairs(list) do
                    if nameLike(d.Name) then
                        if d:IsA("StringValue") and hasKeyword(d.Value) then return d.Value end
                        if d:IsA("BoolValue") and d.Value
                            and (string.find(string.lower(d.Name), "admin", 1, true) or string.find(string.lower(d.Name), "staff", 1, true)) then
                            return d.Name
                        end
                    end
                end
            end
        end
        local char = p.Character
        if char then
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("TextLabel") and d.Text ~= "" and #d.Text < 48 and d:FindFirstAncestorOfClass("BillboardGui") then
                    local t = removeName(removeName(string.lower(d.Text), p.Name), p.DisplayName)
                    if hasKeyword(t) then return string.sub(d.Text, 1, 24) end
                end
            end
        end
        return nil
    end

    local staffList, announced = {}, {}
    local listLbl = card:List()
    listLbl.Text = "Nenhum staff detectado."
    task.spawn(function()
        while gui.Parent do
            if S.On then
                local newList = {}
                for _, p in ipairs(Players:GetPlayers()) do
                    local ok, why = pcall(evaluate, p)
                    if ok and why then
                        newList[p] = why
                        if S.Alert and not announced[p] then
                            announced[p] = true
                            notify("⚠️ STAFF no servidor: " .. p.DisplayName .. " (" .. tostring(why) .. ")")
                        end
                    end
                end
                staffList = newList
                local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                local rows = {}
                for p, why in pairs(staffList) do
                    local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                    local dist = (r and myRoot) and (math.floor((r.Position - myRoot.Position).Magnitude + 0.5) .. "m") or "—"
                    table.insert(rows, "• " .. p.DisplayName .. "  (" .. tostring(why) .. ")  " .. dist)
                end
                listLbl.Text = #rows > 0 and (#rows .. " staff no servidor\n" .. table.concat(rows, "\n")) or "Nenhum staff detectado."
            else
                staffList = {}
                listLbl.Text = "Detector desligado."
            end
            task.wait(2)
        end
    end)
    Players.PlayerRemoving:Connect(function(p) announced[p] = nil end)

    -- ===== Linha RGB do seu personagem até cada staff =====
    local sg = new("ScreenGui", {Name = "KawanStaffRadar", ResetOnSpawn = false, IgnoreGuiInset = true,
        DisplayOrder = 48, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, guiRoot)
    gui.Destroying:Connect(function() sg:Destroy() end)
    local objs = {}
    local function makeObj()
        local line = new("Frame", {BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 5}, sg)
        new("UIStroke", {Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.35}, line)
        local text = new("TextLabel", {BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13,
            TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 0.25, Size = UDim2.fromOffset(240, 18),
            Visible = false, ZIndex = 6}, sg)
        return {line = line, text = text}
    end
    local function dropObj(p)
        local o = objs[p]
        if o then o.line:Destroy() o.text:Destroy() objs[p] = nil end
    end

    RunService.RenderStepped:Connect(function()
        local cam = workspace.CurrentCamera
        if not S.On or not cam then
            for p in pairs(objs) do dropObj(p) end
            return
        end
        for p in pairs(objs) do
            if not staffList[p] then dropObj(p) end
        end
        local view = cam.ViewportSize
        local cx, cy = view.X / 2, view.Y / 2
        local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        local color = Color3.fromHSV((os.clock() * 0.45) % 1, 1, 1)
        for p, why in pairs(staffList) do
            local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            local o = objs[p]
            if root and myRoot then
                if not o then o = makeObj() objs[p] = o end
                -- início: seu personagem; se ele estiver fora da tela, usa a parte de baixo do centro
                local a = cam:WorldToViewportPoint(myRoot.Position)
                local ax, ay = a.X, a.Y
                if a.Z <= 0 or ax < 0 or ax > view.X or ay < 0 or ay > view.Y then ax, ay = cx, view.Y * 0.85 end
                -- fim: o staff; se estiver atrás ou fora da tela, a linha aponta para a borda certa
                local b = cam:WorldToViewportPoint(root.Position)
                local bx, by = b.X, b.Y
                if b.Z < 0 then bx, by = view.X - bx, view.Y - by end
                local outside = b.Z < 0 or bx < 12 or bx > view.X - 12 or by < 12 or by > view.Y - 12
                if outside then
                    local dx, dy = bx - cx, by - cy
                    if dx == 0 and dy == 0 then dx = 1 end
                    local sx = dx ~= 0 and (cx - 14) / math.abs(dx) or math.huge
                    local sy = dy ~= 0 and (cy - 14) / math.abs(dy) or math.huge
                    local s = math.min(sx, sy)
                    bx, by = cx + dx * s, cy + dy * s
                end
                local dx, dy = bx - ax, by - ay
                local len = math.sqrt(dx * dx + dy * dy)
                o.line.Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2)
                o.line.Size = UDim2.fromOffset(len, S.Thickness)
                o.line.Rotation = math.deg(math.atan2(dy, dx))
                o.line.BackgroundColor3 = color
                o.line.Visible = len > 2
                if S.Label then
                    local dist = math.floor((root.Position - myRoot.Position).Magnitude + 0.5)
                    o.text.Text = "⚠ STAFF  " .. p.DisplayName .. "  •  " .. tostring(why) .. "  •  " .. dist .. "m"
                    o.text.TextColor3 = color
                    o.text.AnchorPoint = Vector2.new(0.5, by < 40 and 0 or 1)
                    o.text.Position = UDim2.fromOffset(math.clamp(bx, 125, view.X - 125), by + (by < 40 and 6 or -6))
                    o.text.Visible = true
                else
                    o.text.Visible = false
                end
            elseif o then
                o.line.Visible, o.text.Visible = false, false
            end
        end
    end)

    card:Toggle("Detector de staff (linha RGB até o administrador)", true, function(on) S.On = on end)
    card:Toggle("Avisar quando um staff for detectado", true, function(on) S.Alert = on end)
    card:Toggle("Mostrar nome, cargo e distância na linha", true, function(on) S.Label = on end)
    card:Slider("Espessura da linha", 1, 6, 2, function(v) S.Thickness = v end)
    card:Toggle("Detectar por cargo no grupo do jogo", true, function(on) S.UseGroup = on end)
    card:Slider("Rank mínimo no grupo (staff)", 1, 255, 100, function(v) S.MinRank = v end)
    card:TextBox("Staff manual (nomes separados por vírgula):", "Ex: JoaoAdm, Maria123", "", function(t) S.Manual = t end)
    card:Button("Reavaliar todos agora", "REAVALIAR", function()
        groupInfo = {}
        announced = {}
        notify("Reavaliando os jogadores do servidor")
    end)
    card:Note("Um jogador vira staff se: tiver o rank mínimo no grupo dono do jogo (ou um cargo com palavras como admin, staff, mod, suporte, dono), estiver num time com esse tipo de nome, tiver atributo ou valor de cargo com essas palavras, mostrar uma tag dessas sobre a cabeça, ou estiver na lista manual. A linha muda de cor sozinha e, se o staff estiver atrás de você, aponta para a borda da tela. Se nenhum staff aparecer, me diga como o cargo é mostrado no jogo (tag, time, grupo) que eu ajusto a regra.")
end)

Settings.safe("Início: ver coordenadas", function()
    local sub = P.Home:SubTab("📍 Coordenadas")
    local card = sub:Card("Minha posição", "📍", 1)
    local coordsLabel = card:Info()
    coordsLabel.Text = "Aguardando personagem..."

    local function getPosition()
        local character = player.Character
        local root = character and (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso"))
        return root and root.Position or nil
    end

    task.spawn(function()
        while coordsLabel and coordsLabel.Parent do
            local pos = getPosition()
            if pos then
                coordsLabel.Text = string.format("X: %.2f\nY: %.2f\nZ: %.2f", pos.X, pos.Y, pos.Z)
            else
                coordsLabel.Text = "Personagem não encontrado."
            end
            task.wait(0.2)
        end
    end)

    card:Button("Copiar coordenadas atuais", "COPIAR", function()
        local pos = getPosition()
        if not pos then notify("Personagem não encontrado") return end
        local value = string.format("%.2f, %.2f, %.2f", pos.X, pos.Y, pos.Z)
        local ok = pcall(function() setclipboard(value) end)
        notify(ok and ("Coordenadas copiadas: " .. value) or ("Coordenadas: " .. value))
    end)
    card:Note("As coordenadas são atualizadas automaticamente. Copie quando estiver no local desejado e use os valores no Teleporte por Coordenadas.")
end)



Settings.safe("Início: pesquisa, mover HUDs, dica do dia", function()
    local sub = P.Home:SubTab("🔎 Pesquisa")
    local srch = sub:Card("Pesquisar função", "🔎", 1)
    local resLbl = srch:List()
    resLbl.Text = "Digite um nome para buscar."
    local found = {}
    srch:TextBox("Nome da função:", "Ex: neve, voo, nitro", "", function(t)
        found = {}
        local q = string.lower(t or "")
        if q ~= "" then
            for _, e in ipairs(keybindEntries) do
                if string.find(string.lower(e.label), q, 1, true) then
                    table.insert(found, e)
                end
            end
        end
        local rows = {}
        for i = 1, math.min(#found, 8) do
            table.insert(rows, i .. ". " .. found[i].label .. (found[i].getState() and "  [ON]" or "  [OFF]"))
        end
        resLbl.Text = #found == 0 and "Nada encontrado." or table.concat(rows, "\n")
    end)
    srch:Button("Alternar 1º resultado", "ALTERNAR", function()
        local e = found[1]
        if not e then notify("Pesquise antes") return end
        e.setState(not e.getState())
    end)

    local move = sub:Card("Mover HUDs", "🖐️", 1)
    local dragOn = false
    local names = {"KawanHUD", "Detector", "KawanPos", "KawanXmasHUD"}
    local defaults = {}
    for _, n in ipairs(names) do
        local obj = gui:FindFirstChild(n)
        if obj then
            defaults[n] = obj.Position
            obj.Active = true
            local dragging, ds, sp = false, nil, nil
            obj.InputBegan:Connect(function(input)
                if not dragOn then return end
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragging, ds, sp = true, input.Position, obj.Position
                end
            end)
            UIS.InputChanged:Connect(function(input)
                if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                    local d = (input.Position - ds) / uiScale.Scale
                    obj.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
                end
            end)
            UIS.InputEnded:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragging = false
                end
            end)
        end
    end
    move:Toggle("Arrastar HUDs (FPS, relógio, detector...)", false, function(on)
        dragOn = on
        notify(on and "Arraste os HUDs visíveis para onde quiser" or "Posições travadas")
    end)
    move:Button("Restaurar posições", "RESTAURAR", function()
        for n, pos in pairs(defaults) do
            local obj = gui:FindFirstChild(n)
            if obj then obj.Position = pos end
        end
        notify("Posições restauradas")
    end)
    move:Note("Ligue os HUDs primeiro (aba HUD, Natal) para poder arrastá-los.")

    local tips = {
        "Clique no campo ao lado de cada toggle para definir uma tecla de atalho.",
        "Arraste o painel pela barra superior ou pela lateral.",
        "Use o Modo Foto antes de tirar print para esconder a interface.",
        "O botão K flutuante abre o painel no celular.",
        "Salve seu visual em Estilo > Perfis para voltar a ele depois.",
        "Em Natal você ajusta neve, vento, luzes e enfeites.",
        "Use a pesquisa de função para achar qualquer toggle rápido.",
        "Use o botão − no topo para minimizar o painel numa bolinha K arrastável.",
        "Experimente o modo arco-íris em Estilo > Cores.",
        "Dá para mudar a fonte do painel em Estilo > Fontes.",
        "Os fogos de Ano Novo disparam sozinhos na virada.",
        "Backspace remove um atalho; Esc cancela a edição.",
    }
    local tipCard = sub:Card("Dica do dia", "💡", 2)
    local tipLbl = tipCard:Info()
    local tipIdx = tonumber(os.date("%j")) % #tips + 1
    tipLbl.Text = tips[tipIdx]
    tipCard:Button("Outra dica", "PRÓXIMA", function()
        tipIdx = tipIdx % #tips + 1
        tipLbl.Text = tips[tipIdx]
    end)
end)

Settings.safe("Jogadores: amigos online", function()
    local sub = P.Players:SubTab("🤝 Amigos")
    local card = sub:Card("Amigos no servidor", "🤝", 1)
    local lbl = card:List()
    lbl.Text = "Clique em atualizar."
    local function refreshFriends()
        lbl.Text = "Verificando..."
        task.spawn(function()
            local rows = {}
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= player then
                    local ok, fr = pcall(function() return player:IsFriendsWith(p.UserId) end)
                    if ok and fr then table.insert(rows, p.DisplayName .. " (@" .. p.Name .. ")") end
                end
            end
            lbl.Text = #rows .. " amigo(s) aqui\n" .. table.concat(rows, "\n")
        end)
    end
    card:Button("Atualizar lista", "ATUALIZAR", refreshFriends)
    local alert = sub:Card("Avisos", "🔔", 2)
    local friendAlert = false
    alert:Toggle("Avisar quando um amigo entrar", false, function(on) friendAlert = on end)
    Players.PlayerAdded:Connect(function(p)
        if not friendAlert then return end
        local ok, fr = pcall(function() return player:IsFriendsWith(p.UserId) end)
        if ok and fr then notify("🤝 Seu amigo " .. p.DisplayName .. " entrou") end
    end)
end)

Settings.safe("Observar jogador", function()
    local sub = P.Players:SubTab("👁 Observar")
    local card = sub:Card("Observar jogador", "👁", 1)
    local info = card:Info()
    local list, idx, target = {}, 1, nil
    local toggle

    local function cam() return workspace.CurrentCamera end
    local function myHumanoid()
        return player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    end
    local function rebuild()
        list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player then table.insert(list, p) end
        end
        table.sort(list, function(a, b) return a.DisplayName:lower() < b.DisplayName:lower() end)
        if idx > #list then idx = 1 end
    end
    local function refreshInfo()
        local p = list[idx]
        if not p then
            info.Text = "Nenhum outro jogador no servidor"
            return
        end
        local text = string.format("%d/%d  %s (@%s)", idx, #list, p.DisplayName, p.Name)
        local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
        local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if hum then text = text .. string.format("\nVida: %d", math.floor(hum.Health)) end
        if root and myRoot then text = text .. string.format("  •  %dm", math.floor((root.Position - myRoot.Position).Magnitude)) end
        if target then text = text .. "\n👁 Observando " .. target.DisplayName end
        info.Text = text
    end
    local function stop(silent)
        target = nil
        local c, h = cam(), myHumanoid()
        if c and h then c.CameraSubject = h end
        if toggle then toggle:Set(false) end
        if not silent then notify("Câmera restaurada") end
        refreshInfo()
    end
    local function watch(p)
        local hum = p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
        local c = cam()
        if not hum or not c then
            notify("Jogador sem personagem ativo")
            if toggle then toggle:Set(false) end
            return
        end
        target = p
        c.CameraSubject = hum
        if toggle then toggle:Set(true) end
        notify("Observando " .. p.DisplayName)
        refreshInfo()
    end
    local function move(step)
        rebuild()
        if #list == 0 then refreshInfo() return end
        idx = (idx - 1 + step) % #list + 1
        if target then watch(list[idx]) else refreshInfo() end
    end

    card:Button("Jogador anterior", "◀", function() move(-1) end)
    card:Button("Próximo jogador", "▶", function() move(1) end)
    toggle = card:Toggle("Observar jogador selecionado", false, function(on)
        if on then
            rebuild()
            watch(list[idx])
        else
            stop(false)
        end
    end)
    card:Button("Voltar para meu personagem", "VOLTAR", function() stop(false) end)
    card:Note("Com a opção ligada, a câmera segue o jogador mesmo quando ele renasce. Use ◀ ▶ para trocar de jogador.")

    Players.PlayerAdded:Connect(function() rebuild() refreshInfo() end)
    Players.PlayerRemoving:Connect(function(p)
        if target == p then stop(true) notify("O jogador observado saiu") end
        task.defer(function() rebuild() refreshInfo() end)
    end)
    player.CharacterAdded:Connect(function()
        task.wait(0.6)
        if not target then
            local c, h = cam(), myHumanoid()
            if c and h and c.CameraSubject ~= h and not list[idx] then c.CameraSubject = h end
        end
    end)
    task.spawn(function()
        while gui.Parent do
            task.wait(0.5)
            if target then
                local hum = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
                local c = cam()
                if hum and c and c.CameraSubject ~= hum then c.CameraSubject = hum end
            end
            if main.Visible then refreshInfo() end
        end
    end)
    gui.Destroying:Connect(function() stop(true) end)
    rebuild()
    refreshInfo()
end)

local open = false
setOpen = function(v)
    open = v
    if v then
        main.Visible = true
        if Settings.xmasRestart then Settings.xmasRestart() end
        winScale.Scale = 0.93
        main.GroupTransparency = 1
        tween(winScale, 0.3, {Scale = 1}, Enum.EasingStyle.Back)
        tween(main, 0.22, {GroupTransparency = baseGT})
    else
        tween(winScale, 0.18, {Scale = 0.95})
        tween(main, 0.18, {GroupTransparency = 1})
        task.delay(0.2 / Settings.speed, function()
            if not open then main.Visible = false end
        end)
    end
end

main:GetPropertyChangedSignal("Visible"):Connect(function() open = main.Visible end)

closeBtn.Activated:Connect(function()
    playClick()
    setOpen(false)
    notify(UIS.TouchEnabled and not UIS.KeyboardEnabled and "Painel oculto • toque na bolha para abrir" or "Painel oculto • " .. Settings.toggleKey.Name .. " para abrir")
end)
UIS.InputBegan:Connect(function(input, processed)
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    if waitingForKeybind and unlocked then
        local entry = waitingForKeybind
        if input.KeyCode == Enum.KeyCode.Escape then
            waitingForKeybind = nil
            entry.button.Text = entry.key and entry.key.Name or "—"
            notify("Configuração de tecla cancelada")
            return
        elseif input.KeyCode == Enum.KeyCode.Backspace then
            entry.key = nil
            entry.button.Text = "—"
            waitingForKeybind = nil
            Settings.cfgDirty()
            notify("Keybind removido")
            return
        elseif input.KeyCode ~= Enum.KeyCode.Unknown then
            if input.KeyCode == Settings.toggleKey then
                notify("Essa tecla já está reservada para abrir o painel")
                return
            end
            for _, other in ipairs(keybindEntries) do
                if other ~= entry and other.key == input.KeyCode then
                    notify("Tecla já usada em outra opção; escolha outra")
                    return
                end
            end
            entry.key = input.KeyCode
            entry.button.Text = input.KeyCode.Name
            waitingForKeybind = nil
            Settings.cfgDirty()
            notify("Tecla definida: " .. input.KeyCode.Name)
            return
        end
    end
    if processed then return end
    if unlocked and input.KeyCode == Settings.toggleKey then
        setOpen(not open)
        return
    end
    if unlocked then
        for _, entry in ipairs(keybindEntries) do
            if entry.key and input.KeyCode == entry.key then
                entry.setState(not entry.getState())
                return
            end
        end
    end
end)

RunService.Heartbeat:Connect(function()
    local t = os.clock()
    if Settings.glow then brandGrad.Offset = Vector2.new(math.sin(t * 1.2) * 0.6, 0) end
    if Settings.topline then topGrad.Offset = Vector2.new(math.sin(t * 0.9) * 0.8, 0) end
    if Settings.rainbow then setAccent(Color3.fromHSV((t * 0.08) % 1, 0.55, 1)) end
    local pal = Settings.ownerPalette
    if pal and not Settings.rainbow then
        local pos = (t * 0.25) % #pal
        local i = math.floor(pos)
        setAccent(pal[i + 1]:Lerp(pal[(i + 1) % #pal + 1], pos - i))
    end
    if crown.Visible then
        crown.Rotation = math.sin(t * 2.2) * 14
        crown.Position = UDim2.fromOffset(34, 4 + math.sin(t * 3) * 1.5)
    end
end)

local access = new("Frame", {Name = "Access", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(360, 296), BorderSizePixel = 0, ZIndex = 100, ClipsDescendants = true}, gui)
bg(access, "BackgroundColor3", "window")
corner(access, 18)
track(stroke(access, accent, 1.5, 0.35), "Color")
local accScale = new("UIScale", {Scale = 0.9}, access)
local accLine = new("Frame", {Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1)}, access)
local accLineGrad = new("UIGradient", {}, accLine)
table.insert(accentHooks, function()
    local dim = accent:Lerp(Color3.new(0, 0, 0), 0.8)
    accLineGrad.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, dim),
        ColorSequenceKeypoint.new(0.5, accent), ColorSequenceKeypoint.new(1, dim)})
end)
setAccent(accent)

makeBrasiliaLogo(access, 140, 60, UDim2.new(0.5, 0, 0, 22))
local accTag = label(access, {Size = UDim2.new(1, -30, 0, 16), Position = UDim2.fromOffset(15, 90),
    Text = "A C E S S O   P R E M I U M", TextSize = 10, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center})
track(accTag, "TextColor3")
label(access, {Size = UDim2.new(1, -30, 0, 18), Position = UDim2.fromOffset(15, 110),
    Text = "Digite sua key para liberar o painel", TextColor3 = C.muted, TextSize = 11, Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Center})

local keyInput = new("TextBox", {Size = UDim2.new(1, -48, 0, 42), Position = UDim2.fromOffset(24, 138), Text = "",
    PlaceholderText = "COLE SUA KEY AQUI", PlaceholderColor3 = C.muted, TextColor3 = C.text, TextSize = 14,
    Font = Enum.Font.GothamBold, ClearTextOnFocus = false, BorderSizePixel = 0}, access)
bg(keyInput, "BackgroundColor3", "inset")
corner(keyInput, 12)
local keyStroke = stroke(keyInput, C.line, 1, 0.4)
keyInput.Focused:Connect(function() tween(keyStroke, 0.12, {Color = accent, Transparency = 0}) end)
keyInput.FocusLost:Connect(function() tween(keyStroke, 0.12, {Color = C.line, Transparency = 0.4}) end)

local unlockBtn = new("TextButton", {Size = UDim2.new(1, -48, 0, 40), Position = UDim2.fromOffset(24, 192),
    Text = "DESBLOQUEAR", TextColor3 = C.window, TextSize = 12, Font = Enum.Font.GothamBold,
    AutoButtonColor = false, BorderSizePixel = 0}, access)
track(unlockBtn, "BackgroundColor3")
corner(unlockBtn, 12)
ripple(unlockBtn)

local accStatus = label(access, {Size = UDim2.new(1, -30, 0, 22), Position = UDim2.fromOffset(15, 244),
    Text = "ACESSO RESTRITO", TextColor3 = C.muted, TextSize = 10, Font = Enum.Font.GothamBold})

local attempts, lockedUntil = 0, 0
local function showAccess()
    unlocked, isKeyAdmin, activeKey = false, false, nil
    P.Keys.item.Visible = false
    P.Owner.item.Visible = false
    ownerCat.Visible = false
    if resetOwner then resetOwner() end
    if activePage == P.Owner or activePage == P.Keys then selectPage(P.Home) end
    keyInput.Text = ""
    accStatus.Text = "ACESSO RESTRITO"
    accStatus.TextColor3 = C.muted
    unlockBtn.Text = "DESBLOQUEAR"
    access.Visible = true
    accScale.Scale = 0.9
    tween(accScale, 0.3, {Scale = 1}, Enum.EasingStyle.Back)
end

local function tryUnlock()
    if os.clock() < lockedUntil then
        accStatus.Text = "AGUARDE " .. math.ceil(lockedUntil - os.clock()) .. "s PARA TENTAR DE NOVO"
        accStatus.TextColor3 = Color3.fromRGB(255, 190, 90)
        return
    end
    local entered = string.gsub(keyInput.Text or "", "%s+", "")
    local record = getKeyRecord(entered)
    if record then
        attempts = 0
        unlocked, isKeyAdmin, activeKey = true, record.admin == true, entered
        updateProfileLicense(record)
        P.Keys.item.Visible = false
        P.Owner.item.Visible = isKeyAdmin
        ownerCat.Visible = isKeyAdmin
        crown.Visible = isKeyAdmin
        accStatus.Text = "ACESSO PREMIUM LIBERADO"
        accStatus.TextColor3 = Color3.fromRGB(90, 240, 150)
        unlockBtn.Text = "ACESSO LIBERADO"
        tween(accScale, 0.28, {Scale = 0.82}, Enum.EasingStyle.Back, Enum.EasingDirection.In)
        task.delay(0.3 / Settings.speed, function()
            access.Visible = false
            setOpen(true)
            notify((isKeyAdmin and "👑 Bem-vindo, Dono" or "✅ Acesso liberado") .. " • 🎄 Natal v7")
        end)
    else
        attempts += 1
        accStatus.Text = "KEY INVÁLIDA, REVOGADA OU EXPIRADA"
        accStatus.TextColor3 = Color3.fromRGB(255, 90, 110)
        keyInput.Text = ""
        if attempts >= 5 then
            attempts = 0
            lockedUntil = os.clock() + 10
            accStatus.Text = "MUITAS TENTATIVAS • AGUARDE 10s"
        end
        local origin = UDim2.fromScale(0.5, 0.5)
        task.spawn(function()
            for _, dx in ipairs({-8, 8, -5, 5, 0}) do
                tween(access, 0.045, {Position = origin + UDim2.fromOffset(dx, 0)})
                task.wait(0.045)
            end
        end)
    end
end
unlockBtn.Activated:Connect(function() playClick() tryUnlock() end)
keyInput.FocusLost:Connect(function(enter) if enter then tryUnlock() end end)

task.spawn(function()
    while gui.Parent do
        task.wait(15)
        if unlocked and not getKeyRecord(activeKey) then
            setOpen(false)
            showAccess()
            notify("Sua key foi revogada ou expirou")
        end
    end
end)



-- Times do Sintonia RP: painel informativo na aba Início.
-- A entrada no time continua sendo feita pela prefeitura/fluxo oficial do servidor.
Settings.safe("Início: times do Sintonia RP", function()
    local sub = P.Home:SubTab("🏙️ Times")
    local card = sub:Card("Times disponíveis no Sintonia RP", "🏅", 1)

    local teams = {
        "Caminhoneiro — Nível 15",
        "Mecânico — Nível 20",
        "Médico — Nível 30",
        "civil — Nível 1",
        "Lixeiro — Nível 1",
        "SintoniaFood — Nível 3",
        "GCM — Nível 8",
    }

    local selectedTeam = teams[1]
    card:Dropdown("Escolha um time para consultar:", teams, 1, function(value)
        selectedTeam = value
    end)

    card:Button("Consultar time selecionado", "VER", function()
        notify("Time escolhido: " .. selectedTeam)
        notify("Para entrar ou trocar, use a prefeitura no próprio Sintonia RP.")
    end)

    card:Note("Os nomes e níveis são mantidos exatamente como enviados. Esta seção é informativa: não altera seu time, não ignora níveis e não envia solicitações ao servidor.")
end)

selectPage(P.Home)
showAccess()
