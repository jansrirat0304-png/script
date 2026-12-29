if getgenv().SS2K then pcall(getgenv().SS2K.Stop) end

local Players     = game:GetService("Players")
local RunService  = game:GetService("RunService")
local UIS         = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local Lighting    = game:GetService("Lighting")
local LP          = Players.LocalPlayer
local Cam         = workspace.CurrentCamera
local ZERO        = Vector3.new(0, 0, 0)

local Hub = {
    Running = true, Active = true, Sticky = true, EspOn = true,
    FOV = 140, Studs = 300, SwitchMargin = 28,
    FpsBoost = true, SkillBoost = true, Potato = false, FontMode = "smooth",
    CdMult = 0.2, DelayMult = 0.35,
    NoLockCat = "off", NoLockSet = {},
    Skills = {}, SkillDirty = false, LastTool = nil,
    CurSkillKey = nil, CurSkillT = 0,
    Target = nil, TargetPos = nil, Locked = false,
    Hooks = {}, Conns = {}, Esp = {},
    Labels = setmetatable({}, { __mode = "k" }),
}
getgenv().SS2K = Hub

local function comma(n)
    local s = tostring(math.floor(n or 0))
    local k
    repeat s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
    return s
end

-- ===================== FPS BOOST =====================
local Fps = { on = false, saved = {}, fx = {} }

local function fpsOn()
    if Fps.on then return end
    Fps.on = true
    if type(setfpscap) == "function" then
        Fps.cap = (type(getfpscap) == "function") and select(2, pcall(getfpscap)) or nil
        pcall(setfpscap, 240)
    end
    pcall(function()
        local r = settings().Rendering
        Fps.saved.quality = r.QualityLevel
        r.QualityLevel = Enum.QualityLevel.Level01
    end)
    pcall(function()
        Fps.saved.shadows = Lighting.GlobalShadows
        Fps.saved.fog = Lighting.FogEnd
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 1000000
        for _, c in ipairs(Lighting:GetChildren()) do
            if c:IsA("PostEffect") and c.Enabled then
                table.insert(Fps.fx, { o = c, p = true })
                c.Enabled = false
            end
        end
    end)
    pcall(function()
        local t = workspace.Terrain
        Fps.saved.ws, Fps.saved.wv = t.WaterWaveSize, t.WaterWaveSpeed
        t.WaterWaveSize, t.WaterWaveSpeed = 0, 0
    end)
    task.spawn(function()
        local ok, d = pcall(function() return workspace:GetDescendants() end)
        if not ok or type(d) ~= "table" then return end
        local n = 0
        for i = 1, #d do
            if not Fps.on or not Hub.Running then break end
            local o = d[i]
            local cls = o.ClassName
            if cls == "ParticleEmitter" or cls == "Beam" or cls == "Trail" or cls == "Smoke" or cls == "Fire" or cls == "Sparkles" then
                if o.Enabled then
                    table.insert(Fps.fx, { o = o, p = true })
                    o.Enabled = false
                end
            end
            n = n + 1
            if n >= 400 then n = 0; task.wait() end
        end
    end)
end

local function fpsOff()
    if not Fps.on then return end
    Fps.on = false
    if type(setfpscap) == "function" then pcall(setfpscap, tonumber(Fps.cap) or 60) end
    pcall(function()
        if Fps.saved.quality then settings().Rendering.QualityLevel = Fps.saved.quality end
    end)
    pcall(function()
        if Fps.saved.shadows ~= nil then Lighting.GlobalShadows = Fps.saved.shadows end
        if Fps.saved.fog then Lighting.FogEnd = Fps.saved.fog end
    end)
    pcall(function()
        local t = workspace.Terrain
        if Fps.saved.ws then t.WaterWaveSize = Fps.saved.ws end
        if Fps.saved.wv then t.WaterWaveSpeed = Fps.saved.wv end
    end)
    for i = 1, #Fps.fx do
        local it = Fps.fx[i]
        if it.o and it.o.Parent then pcall(function() it.o.Enabled = it.p end) end
    end
    table.clear(Fps.fx)
end

-- ===================== POTATO MODE =====================
local Potato = {
    on = false, gen = 0,
    mats = setmetatable({}, { __mode = "k" }),
    fx = setmetatable({}, { __mode = "k" }),
    dec = setmetatable({}, { __mode = "k" }),
    sa = setmetatable({}, { __mode = "k" }),
    conns = {},
}

local FX_ENABLED = {
    ParticleEmitter = true, Beam = true, Trail = true, Smoke = true,
    Fire = true, Sparkles = true, Explosion = true, Highlight = true,
}

local function potatoPart(o)
    if Potato.mats[o] == nil then Potato.mats[o] = o.Material end
    if o.Material ~= Enum.Material.SmoothPlastic then o.Material = Enum.Material.SmoothPlastic end
end

local function potatoFx(o)
    local cls = o.ClassName
    if FX_ENABLED[cls] then
        if Potato.fx[o] == nil then Potato.fx[o] = o.Enabled end
        if o.Enabled then o.Enabled = false end
    elseif cls == "Decal" or cls == "Texture" then
        if Potato.dec[o] == nil then Potato.dec[o] = o.Transparency end
        if o.Transparency ~= 1 then o.Transparency = 1 end
    elseif cls == "SurfaceAppearance" then
        if Potato.sa[o] == nil then
            Potato.sa[o] = { cm = o.ColorMap, nm = o.NormalMap, rm = o.RoughnessMap, mm = o.MetalnessMap }
        end
        if o.ColorMap ~= "" then o.ColorMap = "" end
        if o.NormalMap ~= "" then o.NormalMap = "" end
        if o.RoughnessMap ~= "" then o.RoughnessMap = "" end
        if o.MetalnessMap ~= "" then o.MetalnessMap = "" end
    end
end

local function potatoApply(o)
    if o:IsA("BasePart") then potatoPart(o) end
    potatoFx(o)
end

local function potatoOn()
    if Potato.on then return end
    Potato.on = true
    Potato.gen = Potato.gen + 1
    local gen = Potato.gen
    task.spawn(function()
        local ok, d = pcall(function() return workspace:GetDescendants() end)
        if not ok or type(d) ~= "table" then return end
        local n = 0
        for i = 1, #d do
            if not Potato.on or Potato.gen ~= gen or not Hub.Running then break end
            potatoApply(d[i])
            n = n + 1
            if n >= 300 then n = 0; task.wait() end
        end
    end)
    if #Potato.conns == 0 then
        table.insert(Potato.conns, workspace.DescendantAdded:Connect(function(o)
            if not Potato.on then return end
            potatoApply(o)
        end))
    end
end

local function potatoOff()
    if not Potato.on then return end
    Potato.on = false
    Potato.gen = Potato.gen + 1
    for o, m in pairs(Potato.mats) do
        if o.Parent then pcall(function() o.Material = m end) end
    end
    table.clear(Potato.mats)
    for o, e in pairs(Potato.fx) do
        if o.Parent then pcall(function() o.Enabled = e end) end
    end
    table.clear(Potato.fx)
    for o, t in pairs(Potato.dec) do
        if o.Parent then pcall(function() o.Transparency = t end) end
    end
    table.clear(Potato.dec)
    for o, s in pairs(Potato.sa) do
        if o.Parent then
            pcall(function()
                o.ColorMap = s.cm
                o.NormalMap = s.nm
                o.RoughnessMap = s.rm
                o.MetalnessMap = s.mm
            end)
        end
    end
    table.clear(Potato.sa)
    for i = 1, #Potato.conns do pcall(function() Potato.conns[i]:Disconnect() end) end
    table.clear(Potato.conns)
end

-- ===================== SKILL BOOST =====================
local Skill = { orig = setmetatable({}, { __mode = "k" }) }
local SFIELDS = { "ActionTime", "AnimFreeze", "ChargeDelay", "AnchorTime" }

local function skillPatch(t)
    local rec = Skill.orig[t]
    if not rec then return end
    if not Hub.SkillBoost then
        t.Cooldown = rec.Cooldown
        for i = 1, #SFIELDS do
            local f = SFIELDS[i]
            if rec[f] then t[f] = rec[f] end
        end
        return
    end
    t.Cooldown = rec.Cooldown * Hub.CdMult
    for i = 1, #SFIELDS do
        local f = SFIELDS[i]
        if rec[f] then t[f] = math.max(rec[f] * Hub.DelayMult, 0.02) end
    end
end

local function skillReapply()
    for t in pairs(Skill.orig) do skillPatch(t) end
end

local function syncBoost()
    if Hub.FpsBoost then fpsOn() else fpsOff() end
    skillReapply()
end

-- ===================== FONTS =====================
local FONTS = {
    { key = "minecraft", label = "มายคราฟ", family = "rbxasset://fonts/families/PressStart2P.json", fallback = Enum.Font.Code },
    { key = "smooth", label = "เนียนตา", family = "rbxasset://fonts/families/BuilderSans.json", fallback = Enum.Font.Gotham },
}

local function applyFont()
    local def = FONTS[2]
    for i = 1, #FONTS do
        if FONTS[i].key == Hub.FontMode then def = FONTS[i] break end
    end
    local face
    local ok, f = pcall(function() return Font.new(def.family, Enum.FontWeight.Bold, Enum.FontStyle.Normal) end)
    if ok then face = f end
    for l in pairs(Hub.Labels) do
        if l.Parent then
            if face then
                pcall(function() l.FontFace = face end)
            else
                pcall(function() l.Font = def.fallback end)
            end
        end
    end
end

local function regLabel(l)
    Hub.Labels[l] = true
    return l
end

local refresh

-- ===================== GUI =====================
local gui = Instance.new("ScreenGui")
gui.Name = "SS_HUD"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 9000
gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")

local circle = Instance.new("Frame")
circle.AnchorPoint = Vector2.new(0.5, 0.5)
circle.BackgroundTransparency = 1
circle.BorderSizePixel = 0
circle.Parent = gui
local cirStroke = Instance.new("UIStroke")
cirStroke.Color = Color3.fromRGB(0, 255, 170)
cirStroke.Thickness = 1.5
cirStroke.Transparency = 0.2
cirStroke.Parent = circle
local cirCorner = Instance.new("UICorner")
cirCorner.CornerRadius = UDim.new(1, 0)
cirCorner.Parent = circle

local tracer = Instance.new("Frame")
tracer.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
tracer.BorderSizePixel = 0
tracer.AnchorPoint = Vector2.new(0.5, 0.5)
tracer.Size = UDim2.fromOffset(0, 1.6)
tracer.Visible = false
tracer.ZIndex = 2
tracer.Parent = gui

local dot = Instance.new("Frame")
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
dot.BorderSizePixel = 0
dot.Size = UDim2.fromOffset(8, 8)
dot.Visible = false
dot.ZIndex = 3
dot.Parent = gui
local dotCorner = Instance.new("UICorner")
dotCorner.CornerRadius = UDim.new(1, 0)
dotCorner.Parent = dot

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(250, 676)
panel.Position = UDim2.fromOffset(60, 40)
panel.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
panel.BorderSizePixel = 0
panel.Visible = false
panel.ZIndex = 10
panel.Parent = gui
local pCorner = Instance.new("UICorner")
pCorner.CornerRadius = UDim.new(0, 8)
pCorner.Parent = panel
local pStroke = Instance.new("UIStroke")
pStroke.Color = Color3.fromRGB(0, 255, 170)
pStroke.Thickness = 1
pStroke.Transparency = 0.45
pStroke.Parent = panel

local title = regLabel(Instance.new("TextLabel"))
title.Size = UDim2.new(1, 0, 0, 26)
title.BackgroundTransparency = 1
title.Text = "   SILENT + ESP   [O]"
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextColor3 = Color3.fromRGB(0, 255, 170)
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 11
title.Parent = panel

local function makeSlider(y, text, min, max, getv, setv, onChange)
    local lbl = regLabel(Instance.new("TextLabel"))
    lbl.Size = UDim2.new(1, -20, 0, 18)
    lbl.Position = UDim2.fromOffset(10, y)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextColor3 = Color3.fromRGB(235, 235, 235)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 11
    lbl.Parent = panel

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -20, 0, 12)
    bar.Position = UDim2.fromOffset(10, y + 20)
    bar.BackgroundColor3 = Color3.fromRGB(46, 46, 58)
    bar.BorderSizePixel = 0
    bar.ZIndex = 11
    bar.Parent = panel
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 6); bc.Parent = bar

    local fill = Instance.new("Frame")
    fill.BackgroundColor3 = Color3.fromRGB(0, 255, 170)
    fill.BorderSizePixel = 0
    fill.ZIndex = 12
    fill.Parent = bar
    local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(0, 6); fc.Parent = fill

    local lastTxt, lastR = nil, -1
    local function refreshS()
        local v = getv()
        local t = text .. " : " .. v
        if lastTxt ~= t then lastTxt = t; lbl.Text = t end
        local r = math.clamp((v - min) / (max - min), 0, 1)
        if lastR ~= r then lastR = r; fill.Size = UDim2.new(r, 0, 1, 0) end
    end

    local dragging = false
    local function setFromX(x)
        local rel = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
        setv(math.floor(min + rel * (max - min)))
        refreshS()
        if onChange then onChange() end
    end
    bar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            setFromX(i.Position.X)
        end
    end)
    table.insert(Hub.Conns, UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            setFromX(i.Position.X)
        end
    end))
    table.insert(Hub.Conns, UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
    refreshS()
    return refreshS
end

local function applyFov()
    circle.Size = UDim2.fromOffset(Hub.FOV * 2, Hub.FOV * 2)
end

local refreshFov = makeSlider(28, "FOV (px)", 20, 700,
    function() return Hub.FOV end,
    function(v) Hub.FOV = v end,
    applyFov)

local refreshStud = makeSlider(64, "STUD (range)", 20, 1500,
    function() return Hub.Studs end,
    function(v) Hub.Studs = v end)

local function makeButton(y, x, w, h)
    local b = regLabel(Instance.new("TextButton"))
    b.Size = UDim2.fromOffset(w or 240, h or 30)
    b.Position = UDim2.fromOffset(x or 10, y)
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.AutoButtonColor = false
    b.ZIndex = 11
    b.Parent = panel
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 6); c.Parent = b
    return b
end

local silentBtn = makeButton(100, 10, 140, 32)
local stickyBtn = makeButton(100, 156, 84, 32)
local espBtn    = makeButton(136, 10, 230, 28)
local fpsBtn    = makeButton(168, 10, 230, 28)
local skillBtn  = makeButton(200, 10, 230, 28)
local potatoBtn = makeButton(232, 10, 230, 28)

local fontLbl = regLabel(Instance.new("TextLabel"))
fontLbl.Size = UDim2.new(1, -20, 0, 16)
fontLbl.Position = UDim2.fromOffset(10, 264)
fontLbl.BackgroundTransparency = 1
fontLbl.Font = Enum.Font.GothamBold
fontLbl.TextSize = 11
fontLbl.TextColor3 = Color3.fromRGB(0, 255, 170)
fontLbl.TextXAlignment = Enum.TextXAlignment.Left
fontLbl.Text = "FONT"
fontLbl.ZIndex = 11
fontLbl.Parent = panel

local fontBtns = {}
for i = 1, #FONTS do
    local f = FONTS[i]
    local b = regLabel(Instance.new("TextButton"))
    b.Size = UDim2.fromOffset(112, 26)
    b.Position = UDim2.fromOffset(10 + (i - 1) * 118, 282)
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamBold
    b.TextSize = 12
    b.Text = f.label
    b.AutoButtonColor = false
    b.ZIndex = 11
    b.Parent = panel
    local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 6); cc.Parent = b
    b.MouseButton1Click:Connect(function()
        Hub.FontMode = f.key
        applyFont()
        refresh()
    end)
    fontBtns[i] = b
end

local noLockLbl = regLabel(Instance.new("TextLabel"))
noLockLbl.Size = UDim2.new(1, -20, 0, 16)
noLockLbl.Position = UDim2.fromOffset(10, 314)
noLockLbl.BackgroundTransparency = 1
noLockLbl.Font = Enum.Font.GothamBold
noLockLbl.TextSize = 11
noLockLbl.TextColor3 = Color3.fromRGB(0, 255, 170)
noLockLbl.TextXAlignment = Enum.TextXAlignment.Left
noLockLbl.Text = "NO-LOCK SKILL (เลือกสกิลที่ไม่ล็อค)"
noLockLbl.ZIndex = 11
noLockLbl.Parent = panel

local CATS = {
    { key = "off", label = "ปิด" },
    { key = "Melee", label = "หมัด" },
    { key = "Sword", label = "ดาบ" },
    { key = "Blox Fruit", label = "ผล" },
    { key = "Gun", label = "ปืน" },
}
local catBtns = {}
for i = 1, #CATS do
    local c = CATS[i]
    local b = regLabel(Instance.new("TextButton"))
    b.Size = UDim2.fromOffset(44, 26)
    b.Position = UDim2.fromOffset(10 + (i - 1) * 46, 332)
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.Text = c.label
    b.AutoButtonColor = false
    b.ZIndex = 11
    b.Parent = panel
    local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 6); cc.Parent = b
    b.MouseButton1Click:Connect(function()
        Hub.NoLockCat = c.key
        Hub.SkillDirty = true
        Hub.LastTool = nil
        refresh()
    end)
    catBtns[i] = b
end

local skillListFrame = Instance.new("ScrollingFrame")
skillListFrame.Size = UDim2.new(1, -20, 0, 100)
skillListFrame.Position = UDim2.fromOffset(10, 362)
skillListFrame.BackgroundColor3 = Color3.fromRGB(24, 24, 32)
skillListFrame.BorderSizePixel = 0
skillListFrame.ScrollBarThickness = 3
skillListFrame.ScrollBarImageColor3 = Color3.fromRGB(0, 255, 170)
skillListFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
skillListFrame.ZIndex = 11
skillListFrame.Parent = panel
local slc = Instance.new("UICorner"); slc.CornerRadius = UDim.new(0, 6); slc.Parent = skillListFrame

local refreshCd = makeSlider(466, "SKILL CD %", 0, 100,
    function() return math.floor(Hub.CdMult * 100 + 0.5) end,
    function(v) Hub.CdMult = v / 100 end,
    skillReapply)

local refreshDelay = makeSlider(502, "SKILL DELAY %", 0, 100,
    function() return math.floor(Hub.DelayMult * 100 + 0.5) end,
    function(v) Hub.DelayMult = v / 100 end,
    skillReapply)

local tgtLbl = regLabel(Instance.new("TextLabel"))
tgtLbl.Size = UDim2.new(1, -20, 0, 18)
tgtLbl.Position = UDim2.fromOffset(10, 538)
tgtLbl.BackgroundTransparency = 1
tgtLbl.Text = "target : -"
tgtLbl.Font = Enum.Font.Gotham
tgtLbl.TextSize = 12
tgtLbl.TextColor3 = Color3.fromRGB(180, 180, 190)
tgtLbl.TextXAlignment = Enum.TextXAlignment.Left
tgtLbl.ZIndex = 11
tgtLbl.Parent = panel

local presetLbl = regLabel(Instance.new("TextLabel"))
presetLbl.Size = UDim2.new(1, -20, 0, 16)
presetLbl.Position = UDim2.fromOffset(10, 560)
presetLbl.BackgroundTransparency = 1
presetLbl.Text = "PRESETS  (click name = load)"
presetLbl.Font = Enum.Font.GothamBold
presetLbl.TextSize = 11
presetLbl.TextColor3 = Color3.fromRGB(0, 255, 170)
presetLbl.TextXAlignment = Enum.TextXAlignment.Left
presetLbl.ZIndex = 11
presetLbl.Parent = panel

local nameBox = regLabel(Instance.new("TextBox"))
nameBox.Size = UDim2.fromOffset(150, 26)
nameBox.Position = UDim2.fromOffset(10, 578)
nameBox.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
nameBox.BorderSizePixel = 0
nameBox.Font = Enum.Font.Gotham
nameBox.TextSize = 12
nameBox.TextColor3 = Color3.fromRGB(235, 235, 235)
nameBox.PlaceholderText = "preset name"
nameBox.PlaceholderColor3 = Color3.fromRGB(120, 120, 135)
nameBox.Text = ""
nameBox.ClearTextOnFocus = false
nameBox.ZIndex = 11
nameBox.Parent = panel
local nbc = Instance.new("UICorner"); nbc.CornerRadius = UDim.new(0, 6); nbc.Parent = nameBox

local saveBtn = regLabel(Instance.new("TextButton"))
saveBtn.Size = UDim2.fromOffset(74, 26)
saveBtn.Position = UDim2.fromOffset(166, 578)
saveBtn.BackgroundColor3 = Color3.fromRGB(0, 255, 170)
saveBtn.BorderSizePixel = 0
saveBtn.Font = Enum.Font.GothamBold
saveBtn.TextSize = 12
saveBtn.TextColor3 = Color3.fromRGB(15, 15, 20)
saveBtn.Text = "SAVE"
saveBtn.AutoButtonColor = false
saveBtn.ZIndex = 11
saveBtn.Parent = panel
local svc = Instance.new("UICorner"); svc.CornerRadius = UDim.new(0, 6); svc.Parent = saveBtn

local listFrame = Instance.new("ScrollingFrame")
listFrame.Size = UDim2.new(1, -20, 0, 60)
listFrame.Position = UDim2.fromOffset(10, 608)
listFrame.BackgroundColor3 = Color3.fromRGB(24, 24, 32)
listFrame.BorderSizePixel = 0
listFrame.ScrollBarThickness = 3
listFrame.ScrollBarImageColor3 = Color3.fromRGB(0, 255, 170)
listFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
listFrame.ZIndex = 11
listFrame.Parent = panel
local lfc = Instance.new("UICorner"); lfc.CornerRadius = UDim.new(0, 6); lfc.Parent = listFrame

local function paint(btn, on, onText, offText)
    local txt = on and onText or offText
    if btn.Text ~= txt then btn.Text = txt end
    local bg = on and Color3.fromRGB(0, 255, 170) or Color3.fromRGB(95, 95, 110)
    if btn.BackgroundColor3 ~= bg then btn.BackgroundColor3 = bg end
    local tc = on and Color3.fromRGB(15, 15, 20) or Color3.fromRGB(230, 230, 235)
    if btn.TextColor3 ~= tc then btn.TextColor3 = tc end
end

local function currentToolFor(cat)
    local containers = { LP.Character, LP:FindFirstChild("Backpack") }
    for i = 1, 2 do
        local c = containers[i]
        if c then
            local kids = c:GetChildren()
            for j = 1, #kids do
                local t = kids[j]
                if t:IsA("Tool") and t:GetAttribute("ToolCategory") == cat then
                    return t.Name
                end
            end
        end
    end
    return nil
end

local rebuildSkillList

rebuildSkillList = function()
    for _, c in ipairs(skillListFrame:GetChildren()) do
        if c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end
    end

    local cat = Hub.NoLockCat
    local toolName = (cat ~= "off") and currentToolFor(cat) or nil

    if not toolName then
        local l = regLabel(Instance.new("TextLabel"))
        l.Size = UDim2.new(1, -8, 0, 22)
        l.Position = UDim2.fromOffset(4, 2)
        l.BackgroundTransparency = 1
        l.Text = (cat == "off") and "  เลือกหมวดก่อน (หมัด/ดาบ/ผล/ปืน)" or "  ไม่พบอาวุธในหมวดนี้"
        l.Font = Enum.Font.Gotham
        l.TextSize = 12
        l.TextColor3 = Color3.fromRGB(140, 140, 155)
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.ZIndex = 12
        l.Parent = skillListFrame
        skillListFrame.CanvasSize = UDim2.new(0, 0, 0, 30)
        applyFont()
        return
    end

    local y = 2
    local count = 0
    for _, s in ipairs(Hub.Skills) do
        if s.tool == toolName then
            count = count + 1
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, -8, 0, 24)
            row.Position = UDim2.fromOffset(4, y)
            row.BackgroundColor3 = Color3.fromRGB(32, 32, 44)
            row.BorderSizePixel = 0
            row.ZIndex = 12
            row.Parent = skillListFrame
            local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 5); rc.Parent = row

            local btn = regLabel(Instance.new("TextButton"))
            btn.Size = UDim2.new(1, 0, 1, 0)
            btn.BackgroundTransparency = 1
            btn.Font = Enum.Font.Gotham
            btn.TextSize = 12
            btn.TextXAlignment = Enum.TextXAlignment.Left
            btn.ZIndex = 13
            btn.Parent = row

            local function paintRow()
                local on = Hub.NoLockSet[s.key] == true
                btn.TextColor3 = on and Color3.fromRGB(0, 255, 170) or Color3.fromRGB(225, 225, 235)
                row.BackgroundColor3 = on and Color3.fromRGB(20, 52, 44) or Color3.fromRGB(32, 32, 44)
                btn.Text = (on and "  ✔ [" or "  [") .. s.keyText .. "]  " .. s.name
            end
            paintRow()

            btn.MouseButton1Click:Connect(function()
                Hub.NoLockSet[s.key] = (not Hub.NoLockSet[s.key]) or nil
                paintRow()
            end)

            y = y + 27
        end
    end

    if count == 0 then
        local l = regLabel(Instance.new("TextLabel"))
        l.Size = UDim2.new(1, -8, 0, 22)
        l.Position = UDim2.fromOffset(4, 2)
        l.BackgroundTransparency = 1
        l.Text = "  ยังไม่พบสกิล (รอสแกน)"
        l.Font = Enum.Font.Gotham
        l.TextSize = 12
        l.TextColor3 = Color3.fromRGB(140, 140, 155)
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.ZIndex = 12
        l.Parent = skillListFrame
        y = 30
    end

    skillListFrame.CanvasSize = UDim2.new(0, 0, 0, math.max(y, 1))
    applyFont()
end

refresh = function()
    applyFov()
    refreshFov()
    refreshStud()
    refreshCd()
    refreshDelay()

    paint(silentBtn, Hub.Active, "SILENT : ON", "SILENT : OFF")
    paint(stickyBtn, Hub.Sticky, "LOCK", "FREE")
    paint(espBtn, Hub.EspOn, "PLAYER ESP : ON", "PLAYER ESP : OFF")
    paint(fpsBtn, Hub.FpsBoost, "FPS BOOST : ON", "FPS BOOST : OFF")
    paint(skillBtn, Hub.SkillBoost, "SKILL BOOST : ON", "SKILL BOOST : OFF")
    paint(potatoBtn, Hub.Potato, "POTATO MODE : ON", "POTATO MODE : OFF")
    stickyBtn.BackgroundColor3 = Hub.Sticky and Color3.fromRGB(255, 190, 60) or Color3.fromRGB(95, 95, 110)
    stickyBtn.TextColor3 = Color3.fromRGB(15, 15, 20)

    for i = 1, #CATS do
        local on = Hub.NoLockCat == CATS[i].key
        local b = catBtns[i]
        local bg = on and Color3.fromRGB(0, 255, 170) or Color3.fromRGB(95, 95, 110)
        if b.BackgroundColor3 ~= bg then b.BackgroundColor3 = bg end
        local tc = on and Color3.fromRGB(15, 15, 20) or Color3.fromRGB(230, 230, 235)
        if b.TextColor3 ~= tc then b.TextColor3 = tc end
    end

    for i = 1, #FONTS do
        local on = Hub.FontMode == FONTS[i].key
        local b = fontBtns[i]
        local bg = on and Color3.fromRGB(0, 255, 170) or Color3.fromRGB(95, 95, 110)
        if b.BackgroundColor3 ~= bg then b.BackgroundColor3 = bg end
        local tc = on and Color3.fromRGB(15, 15, 20) or Color3.fromRGB(230, 230, 235)
        if b.TextColor3 ~= tc then b.TextColor3 = tc end
    end

    local toolName = (Hub.NoLockCat ~= "off") and currentToolFor(Hub.NoLockCat) or nil
    if Hub.SkillDirty or toolName ~= Hub.LastTool then
        Hub.SkillDirty = false
        Hub.LastTool = toolName
        rebuildSkillList()
    end
end

-- ===================== PRESETS =====================
local PRESET_FILE = "2k_silent_presets.json"
local LAST_FILE   = "2k_silent_last.json"
local hasFS = type(writefile) == "function" and type(readfile) == "function"
local Presets = {}

local function readJson(file)
    if not hasFS then return nil end
    local ok, raw = pcall(function()
        if type(isfile) == "function" and not isfile(file) then return nil end
        return readfile(file)
    end)
    if not ok or type(raw) ~= "string" or raw == "" then return nil end
    local ok2, t = pcall(function() return HttpService:JSONDecode(raw) end)
    if ok2 and type(t) == "table" then return t end
    return nil
end

local function writeJson(file, t)
    if not hasFS then return false end
    return (pcall(function() writefile(file, HttpService:JSONEncode(t)) end))
end

local function capture()
    local nl = {}
    for k, v in pairs(Hub.NoLockSet) do
        if v then nl[k] = true end
    end
    return {
        FOV = Hub.FOV, Studs = Hub.Studs, Active = Hub.Active,
        Sticky = Hub.Sticky, EspOn = Hub.EspOn, SwitchMargin = Hub.SwitchMargin,
        FpsBoost = Hub.FpsBoost, SkillBoost = Hub.SkillBoost,
        Potato = Hub.Potato, FontMode = Hub.FontMode,
        CdMult = Hub.CdMult, DelayMult = Hub.DelayMult,
        NoLockCat = Hub.NoLockCat, NoLockSet = nl,
    }
end

local function apply(cfg)
    if type(cfg) ~= "table" then return end
    Hub.FOV = math.clamp(tonumber(cfg.FOV) or Hub.FOV, 20, 700)
    Hub.Studs = math.clamp(tonumber(cfg.Studs) or Hub.Studs, 20, 1500)
    Hub.SwitchMargin = tonumber(cfg.SwitchMargin) or Hub.SwitchMargin
    if type(cfg.Active) == "boolean" then Hub.Active = cfg.Active end
    if type(cfg.Sticky) == "boolean" then Hub.Sticky = cfg.Sticky end
    if type(cfg.EspOn) == "boolean" then Hub.EspOn = cfg.EspOn end
    if type(cfg.FpsBoost) == "boolean" then Hub.FpsBoost = cfg.FpsBoost end
    if type(cfg.SkillBoost) == "boolean" then Hub.SkillBoost = cfg.SkillBoost end
    if type(cfg.Potato) == "boolean" then
        Hub.Potato = cfg.Potato
        if Hub.Potato then potatoOn() else potatoOff() end
    end
    if type(cfg.FontMode) == "string" then Hub.FontMode = cfg.FontMode; applyFont() end
    if type(cfg.CdMult) == "number" then Hub.CdMult = math.clamp(cfg.CdMult, 0, 1) end
    if type(cfg.DelayMult) == "number" then Hub.DelayMult = math.clamp(cfg.DelayMult, 0, 1) end
    if type(cfg.NoLockCat) == "string" then Hub.NoLockCat = cfg.NoLockCat end
    if type(cfg.NoLockSet) == "table" then
        table.clear(Hub.NoLockSet)
        for k, v in pairs(cfg.NoLockSet) do
            if v then Hub.NoLockSet[k] = true end
        end
    end
    if not Hub.Active then Hub.Target, Hub.TargetPos, Hub.Locked = nil, nil, false end
    Hub.SkillDirty = true
    Hub.LastTool = nil
    syncBoost()
end

local function rebuildPresets()
    for _, c in ipairs(listFrame:GetChildren()) do
        if c:IsA("Frame") then c:Destroy() end
    end
    local names = {}
    for n in pairs(Presets) do table.insert(names, n) end
    table.sort(names)
    local y = 2
    for _, n in ipairs(names) do
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -8, 0, 24)
        row.Position = UDim2.fromOffset(4, y)
        row.BackgroundColor3 = Color3.fromRGB(32, 32, 44)
        row.BorderSizePixel = 0
        row.ZIndex = 12
        row.Parent = listFrame
        local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 5); rc.Parent = row

        local load = regLabel(Instance.new("TextButton"))
        load.Size = UDim2.new(1, -26, 1, 0)
        load.BackgroundTransparency = 1
        load.Text = "  " .. n
        load.Font = Enum.Font.Gotham
        load.TextSize = 12
        load.TextColor3 = Color3.fromRGB(230, 230, 235)
        load.TextXAlignment = Enum.TextXAlignment.Left
        load.ZIndex = 13
        load.Parent = row
        load.MouseButton1Click:Connect(function()
            apply(Presets[n])
            refresh()
        end)

        local del = regLabel(Instance.new("TextButton"))
        del.Size = UDim2.fromOffset(22, 22)
        del.Position = UDim2.new(1, -24, 0, 1)
        del.BackgroundColor3 = Color3.fromRGB(70, 30, 34)
        del.BorderSizePixel = 0
        del.Text = "x"
        del.Font = Enum.Font.GothamBold
        del.TextSize = 12
        del.TextColor3 = Color3.fromRGB(255, 120, 120)
        del.AutoButtonColor = false
        del.ZIndex = 13
        del.Parent = row
        local dc = Instance.new("UICorner"); dc.CornerRadius = UDim.new(0, 5); dc.Parent = del
        del.MouseButton1Click:Connect(function()
            Presets[n] = nil
            writeJson(PRESET_FILE, Presets)
            rebuildPresets()
        end)

        y = y + 27
    end
    listFrame.CanvasSize = UDim2.new(0, 0, 0, math.max(y, 1))
    applyFont()
end

saveBtn.MouseButton1Click:Connect(function()
    local n = (nameBox.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if n == "" then
        local i = 1
        while Presets["preset" .. i] do i = i + 1 end
        n = "preset" .. i
    end
    Presets[n] = capture()
    writeJson(PRESET_FILE, Presets)
    nameBox.Text = ""
    rebuildPresets()
end)

local savedPresets = readJson(PRESET_FILE)
if savedPresets then
    for k, v in pairs(savedPresets) do
        if type(v) == "table" then Presets[k] = v end
    end
end
local lastCfg = readJson(LAST_FILE)
if lastCfg then
    if type(lastCfg.Active) == "boolean" then Hub.Active = lastCfg.Active end
    if type(lastCfg.Sticky) == "boolean" then Hub.Sticky = lastCfg.Sticky end
    if type(lastCfg.EspOn) == "boolean" then Hub.EspOn = lastCfg.EspOn end
    if type(lastCfg.FpsBoost) == "boolean" then Hub.FpsBoost = lastCfg.FpsBoost end
    if type(lastCfg.SkillBoost) == "boolean" then Hub.SkillBoost = lastCfg.SkillBoost end
    if type(lastCfg.Potato) == "boolean" then Hub.Potato = lastCfg.Potato end
    if type(lastCfg.FontMode) == "string" then Hub.FontMode = lastCfg.FontMode end
    if type(lastCfg.NoLockCat) == "string" then Hub.NoLockCat = lastCfg.NoLockCat end
    if type(lastCfg.NoLockSet) == "table" then
        for k, v in pairs(lastCfg.NoLockSet) do
            if v then Hub.NoLockSet[k] = true end
        end
    end
    Hub.FOV = math.clamp(tonumber(lastCfg.FOV) or Hub.FOV, 20, 700)
    Hub.Studs = math.clamp(tonumber(lastCfg.Studs) or Hub.Studs, 20, 1500)
    Hub.SwitchMargin = tonumber(lastCfg.SwitchMargin) or Hub.SwitchMargin
    if type(lastCfg.CdMult) == "number" then Hub.CdMult = math.clamp(lastCfg.CdMult, 0, 1) end
    if type(lastCfg.DelayMult) == "number" then Hub.DelayMult = math.clamp(lastCfg.DelayMult, 0, 1) end
end
rebuildPresets()
applyFont()
refresh()

-- ===================== DRAG / BUTTONS =====================
local pdrag, poff = false, nil
title.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        pdrag = true
        poff = Vector2.new(i.Position.X - panel.AbsolutePosition.X, i.Position.Y - panel.AbsolutePosition.Y)
    end
end)
table.insert(Hub.Conns, UIS.InputChanged:Connect(function(i)
    if pdrag and poff and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        panel.Position = UDim2.fromOffset(i.Position.X - poff.X, i.Position.Y - poff.Y)
    end
end))
table.insert(Hub.Conns, UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        pdrag = false
    end
end))

silentBtn.MouseButton1Click:Connect(function()
    Hub.Active = not Hub.Active
    if not Hub.Active then Hub.Target, Hub.TargetPos, Hub.Locked = nil, nil, false end
    refresh()
end)
stickyBtn.MouseButton1Click:Connect(function() Hub.Sticky = not Hub.Sticky; refresh() end)
espBtn.MouseButton1Click:Connect(function() Hub.EspOn = not Hub.EspOn; refresh() end)
fpsBtn.MouseButton1Click:Connect(function()
    Hub.FpsBoost = not Hub.FpsBoost
    syncBoost()
    refresh()
end)
skillBtn.MouseButton1Click:Connect(function()
    Hub.SkillBoost = not Hub.SkillBoost
    skillReapply()
    refresh()
end)
potatoBtn.MouseButton1Click:Connect(function()
    Hub.Potato = not Hub.Potato
    if Hub.Potato then potatoOn() else potatoOff() end
    refresh()
end)

local oDown = false
table.insert(Hub.Conns, UIS.InputBegan:Connect(function(i)
    if i.KeyCode == Enum.KeyCode.O then
        if oDown then return end
        oDown = true
        if not UIS:GetFocusedTextBox() then
            panel.Visible = not panel.Visible
            if panel.Visible then
                Hub.SkillDirty = true
                refresh()
            end
        end
    end
end))
table.insert(Hub.Conns, UIS.InputEnded:Connect(function(i)
    if i.KeyCode == Enum.KeyCode.O then oDown = false end
end))

-- ===================== SKILL KEY TRACKING =====================
table.insert(Hub.Conns, UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local kc = input.KeyCode
    local ch = LP.Character
    local tool = ch and ch:FindFirstChildOfClass("Tool")
    if not tool then return end
    local tname = tool.Name
    local skills = Hub.Skills
    for i = 1, #skills do
        local s = skills[i]
        if s.tool == tname and s.keyCode == kc then
            Hub.CurSkillKey = s.key
            Hub.CurSkillT = os.clock()
            return
        end
    end
end))

-- ===================== ESP =====================
local ROW_W = 240
local function newRow(plr)
    local root = Instance.new("Frame")
    root.BackgroundTransparency = 1
    root.Size = UDim2.fromOffset(ROW_W, 104)
    root.AnchorPoint = Vector2.new(0.5, 0.5)
    root.Visible = false
    root.ZIndex = 5
    root.Parent = gui

    local function mk(y, color, size)
        local l = regLabel(Instance.new("TextLabel"))
        l.AnchorPoint = Vector2.new(0.5, 0.5)
        l.Position = UDim2.new(0.5, 0, 0.5, y)
        l.Size = UDim2.fromOffset(ROW_W, 15)
        l.BackgroundTransparency = 1
        l.Font = Enum.Font.GothamBold
        l.TextSize = size
        l.TextColor3 = color
        l.TextStrokeTransparency = 0.4
        l.TextStrokeColor3 = Color3.new(0, 0, 0)
        l.Text = ""
        l.ZIndex = 6
        l.Parent = root
        return l
    end

    local bar = Instance.new("Frame")
    bar.AnchorPoint = Vector2.new(0.5, 0.5)
    bar.Position = UDim2.new(0.5, 0, 0.5, -5)
    bar.Size = UDim2.fromOffset(76, 5)
    bar.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
    bar.BorderSizePixel = 0
    bar.ZIndex = 6
    bar.Parent = root

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(1, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(60, 220, 90)
    fill.BorderSizePixel = 0
    fill.ZIndex = 7
    fill.Parent = bar

    return {
        plr = plr, root = root, bar = bar, fill = fill,
        nm = mk(-50, Color3.fromRGB(255, 255, 255), 14),
        lvl = mk(-34, Color3.fromRGB(255, 225, 90), 13),
        hp = mk(-19, Color3.fromRGB(255, 120, 120), 13),
        bounty = mk(10, Color3.fromRGB(120, 255, 160), 12),
        pvp = mk(24, Color3.fromRGB(255, 90, 90), 12),
        vis = false, px = -1, py = -1,
        sName = nil, lv = nil, mx = nil,
        hpI = nil, mhI = nil, bv = nil, q = -1, off = nil, refT = -1,
    }
end

local function hideRow(row)
    if row.vis then
        row.vis = false
        row.root.Visible = false
    end
end

local function refreshRefs(row, plr)
    row.lvObj = plr:FindFirstChild("Level")
    row.mxObj = plr:FindFirstChild("MaxLevel")
    local ls = plr:FindFirstChild("leaderstats")
    row.bObj = ls and ls:FindFirstChild("Bounty/Honor")
    row.refT = os.clock()
end

local function updateRow(row, plr, base, hum)
    local sp, on = Cam:WorldToViewportPoint(base)
    if not on or sp.Z <= 0 then
        hideRow(row)
        return
    end
    local x = math.floor(sp.X + 0.5)
    local y = math.floor(sp.Y + 0.5)
    if row.px ~= x or row.py ~= y then
        row.px, row.py = x, y
        row.root.Position = UDim2.fromOffset(x, y)
    end
    if not row.vis then
        row.vis = true
        row.root.Visible = true
    end

    local nm = plr.DisplayName
    if row.sName ~= nm then
        row.sName = nm
        row.nm.Text = nm
    end

    if os.clock() - row.refT > 0.5 or (row.lvObj and not row.lvObj.Parent) then
        refreshRefs(row, plr)
    end

    local lv = row.lvObj and row.lvObj.Value
    local mx = row.mxObj and row.mxObj.Value
    if row.lv ~= lv or row.mx ~= mx then
        row.lv, row.mx = lv, mx
        row.lvl.Text = "Lv. " .. tostring(lv or "?") .. (mx and (" / " .. tostring(mx)) or "")
    end

    local hpI = math.floor(hum.Health + 0.5)
    local mhI = math.floor(hum.MaxHealth + 0.5)
    if row.hpI ~= hpI or row.mhI ~= mhI then
        row.hpI, row.mhI = hpI, mhI
        row.hp.Text = "HP " .. hpI .. " / " .. mhI
    end

    local q = math.floor(math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1) * 50)
    if row.q ~= q then
        row.q = q
        local r = q / 50
        row.fill.Size = UDim2.new(r, 0, 1, 0)
        row.fill.BackgroundColor3 = Color3.fromHSV(0.33 * r, 0.85, 0.95)
    end

    local bv = row.bObj and row.bObj.Value or 0
    if row.bv ~= bv then
        row.bv = bv
        row.bounty.Text = "Bounty " .. comma(bv)
    end

    local off = plr:GetAttribute("PvPOff") == true
    if row.off ~= off then
        row.off = off
        if off then
            row.pvp.Text = "PvP OFF"
            row.pvp.TextColor3 = Color3.fromRGB(110, 220, 255)
        else
            row.pvp.Text = "PvP ON"
            row.pvp.TextColor3 = Color3.fromRGB(255, 85, 85)
        end
    end
end

local function dropEsp(plr)
    local row = Hub.Esp[plr]
    if row then
        Hub.Esp[plr] = nil
        pcall(function() row.root:Destroy() end)
    end
end
table.insert(Hub.Conns, Players.PlayerRemoving:Connect(dropEsp))

local function collectAlive(list)
    local out = {}
    local n = 0
    for i = 1, #list do
        local plr = list[i]
        if plr ~= LP then
            local ch = plr.Character
            if ch and ch.Parent then
                local hum = ch:FindFirstChildOfClass("Humanoid")
                local hrp = ch:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 then
                    n = n + 1
                    out[n] = { plr = plr, ch = ch, hum = hum, hrp = hrp }
                end
            end
        end
    end
    return out, n
end

local function stepESP(alive, n)
    if not Hub.EspOn then
        for _, row in pairs(Hub.Esp) do hideRow(row) end
        return
    end
    for i = 1, n do
        local a = alive[i]
        local plr = a.plr
        local row = Hub.Esp[plr]
        if not row then
            row = newRow(plr)
            Hub.Esp[plr] = row
            applyFont()
        end
        local head = a.ch:FindFirstChild("Head")
        local base = head and head.Position or a.hrp.Position
        updateRow(row, plr, base + Vector3.new(0, 1, 0), a.hum)
    end
end

local function scanTarget(alive, n)
    if not Hub.Active then
        Hub.Target, Hub.TargetPos, Hub.Locked = nil, nil, false
        return
    end
    local vp = Cam.ViewportSize
    local cx, cy = vp.X * 0.5, vp.Y * 0.5
    local mouse = UIS:GetMouseLocation()
    local fov2 = Hub.FOV * Hub.FOV
    local studs = Hub.Studs
    local myHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    local myPos = myHrp and myHrp.Position
    local cur = Hub.Target

    local best, bestMd, bestPos = nil, math.huge, nil
    local curMd, curPos, curOk = math.huge, nil, false

    for i = 1, n do
        local a = alive[i]
        local plr = a.plr
        if plr:GetAttribute("PvPOff") ~= true then
            local pos = a.hrp.Position
            if not myPos or (pos - myPos).Magnitude <= studs then
                local sp, on = Cam:WorldToViewportPoint(pos)
                if on and sp.Z > 0 then
                    local dx, dy = sp.X - cx, sp.Y - cy
                    if dx * dx + dy * dy <= fov2 then
                        local mx, my = sp.X - mouse.X, sp.Y - mouse.Y
                        local md = math.sqrt(mx * mx + my * my)
                        if plr == cur then
                            curMd, curPos, curOk = md, pos, true
                        end
                        if md < bestMd then
                            best, bestMd, bestPos = plr, md, pos
                        end
                    end
                end
            end
        end
    end

    if curOk and Hub.Sticky then
        if best and (bestMd + Hub.SwitchMargin) < curMd then
            Hub.Target, Hub.TargetPos = best, bestPos
        else
            Hub.TargetPos = curPos
        end
    elseif best then
        Hub.Target, Hub.TargetPos = best, bestPos
    else
        Hub.Target, Hub.TargetPos = nil, nil
    end
    Hub.Locked = Hub.Target ~= nil and Hub.TargetPos ~= nil
end

local lastCx, lastCy = -1, -1
local function overlay()
    local vp = Cam.ViewportSize
    local cx, cy = vp.X * 0.5, vp.Y * 0.5
    if cx ~= lastCx or cy ~= lastCy then
        lastCx, lastCy = cx, cy
        circle.Position = UDim2.fromOffset(cx, cy)
    end

    local shown = false
    local tp = Hub.TargetPos
    if Hub.Locked and tp then
        local sp, on = Cam:WorldToViewportPoint(tp)
        if on and sp.Z > 0 then
            local dx, dy = sp.X - cx, sp.Y - cy
            local len = math.sqrt(dx * dx + dy * dy)
            if len < 0.5 then len = 0.5 end
            tracer.Size = UDim2.fromOffset(len, 2)
            tracer.Position = UDim2.fromOffset(cx + dx * 0.5, cy + dy * 0.5)
            tracer.Rotation = math.deg(math.atan2(dy, dx))
            dot.Position = UDim2.fromOffset(sp.X, sp.Y)
            shown = true
        end
    end
    if tracer.Visible ~= shown then tracer.Visible = shown end
    if dot.Visible ~= shown then dot.Visible = shown end
end

local lastTgtTxt, lastCol = nil, nil
local function updateHud()
    local col = Hub.Locked and Color3.fromRGB(255, 70, 70) or Color3.fromRGB(0, 255, 170)
    if lastCol ~= col then
        lastCol = col
        cirStroke.Color = col
    end
    local txt = "target : -"
    if Hub.Locked and Hub.Target then
        local myHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
        local d = 0
        if myHrp and Hub.TargetPos then
            d = math.floor((Hub.TargetPos - myHrp.Position).Magnitude)
        end
        txt = "target : " .. Hub.Target.Name .. "  " .. d .. "st"
    end
    if lastTgtTxt ~= txt then
        lastTgtTxt = txt
        tgtLbl.Text = txt
    end
end

local TICK = 1 / 20
local acc = 0
local errESP, errScan = false, false

table.insert(Hub.Conns, RunService.RenderStepped:Connect(function(dt)
    if not Hub.Running then return end
    local cam = workspace.CurrentCamera
    if cam then Cam = cam end

    if circle.Visible ~= Hub.Active then circle.Visible = Hub.Active end

    overlay()

    acc = acc + dt
    if acc < TICK then return end
    acc = 0

    local list = Players:GetPlayers()
    local alive, n = collectAlive(list)

    local ok1, e1 = pcall(stepESP, alive, n)
    if not ok1 and not errESP then errESP = true; warn("esp: " .. tostring(e1)) end

    local ok2, e2 = pcall(scanTarget, alive, n)
    if not ok2 and not errScan then errScan = true; warn("scan: " .. tostring(e2)) end

    pcall(updateHud)
end))

-- ===================== GC SCAN / HOOKS =====================
local canHook = type(getgc) == "function" and type(hookfunction) == "function"
local SkillSeen = {}

local function scanGc()
    if type(getgc) ~= "function" then return end
    local ok, list = pcall(getgc, true)
    if not ok or type(list) ~= "table" then return end
    local hooks = Hub.Hooks
    local newSkill = false

    for i = 1, #list do
        local v = list[i]
        if type(v) == "table" then
            local gmt = rawget(v, "getMouseTarget")
            local cd  = rawget(v, "Cooldown")
            local rm  = rawget(v, "Remote")
            local nm  = rawget(v, "Name")

            if canHook and type(gmt) == "function" and not hooks[gmt] then
                local orig
                local newFn = function(d, ...)
                    if Hub.Active and Hub.Locked and Hub.TargetPos then
                        local k = Hub.CurSkillKey
                        local fresh = k and (os.clock() - Hub.CurSkillT) < 2.5
                        if not (fresh and Hub.NoLockSet[k]) then
                            return Hub.TargetPos
                        end
                    end
                    if orig then return orig(d, ...) end
                    return ZERO
                end
                local okh, got = pcall(hookfunction, gmt, newFn)
                if okh then
                    orig = type(got) == "function" and got or nil
                    hooks[gmt] = orig or true
                end
            end

            if type(cd) == "number" and type(nm) == "string" and typeof(rm) == "Instance" and rm:IsA("RemoteEvent") then
                if not Skill.orig[v] then
                    local rec = { Cooldown = cd }
                    for j = 1, #SFIELDS do
                        local f = SFIELDS[j]
                        local val = rawget(v, f)
                        if type(val) == "number" then rec[f] = val end
                    end
                    Skill.orig[v] = rec
                end
                skillPatch(v)

                local p = rm.Parent
                if p then
                    local toolName = p.Name
                    local kt = rawget(v, "KeyText")
                    if type(kt) == "string" then
                        local k = toolName .. "|" .. kt
                        if not SkillSeen[k] then
                            SkillSeen[k] = true
                            table.insert(Hub.Skills, {
                                key = k, tool = toolName,
                                cat = tostring(p:GetAttribute("ToolCategory")),
                                keyText = kt, name = nm, keyCode = rawget(v, "KeyCode"),
                            })
                            newSkill = true
                        end
                    end
                end
            end
        end
    end

    if newSkill then Hub.SkillDirty = true end
end

local rescan = false
table.insert(Hub.Conns, LP.CharacterAdded:Connect(function() rescan = true end))
task.spawn(function()
    local bp = LP:FindFirstChildOfClass("Backpack") or LP:WaitForChild("Backpack", 8)
    if bp then
        table.insert(Hub.Conns, bp.ChildAdded:Connect(function() rescan = true end))
    end
end)

task.spawn(function()
    local waitT = 1.5
    while Hub.Running do
        if rescan then
            rescan = false
            waitT = 0.5
        end
        pcall(scanGc)
        task.wait(waitT)
        waitT = math.min(waitT * 1.6, 15)
    end
end)

-- ===================== LIVE UI SYNC =====================
task.spawn(function()
    while Hub.Running do
        task.wait(0.25)
        if panel.Visible then pcall(refresh) end
    end
end)

syncBoost()
if Hub.Potato then potatoOn() end

task.spawn(function()
    while Hub.Running do
        task.wait(10)
        pcall(function() writeJson(LAST_FILE, capture()) end)
    end
end)

function Hub.Stop()
    pcall(function() writeJson(LAST_FILE, capture()) end)
    pcall(function() writeJson(PRESET_FILE, Presets) end)
    Hub.Running = false
    Hub.Active = false
    Hub.Locked = false
    Hub.SkillBoost = false
    pcall(skillReapply)
    pcall(fpsOff)
    pcall(potatoOff)
    for k, orig in pairs(Hub.Hooks) do
        if type(orig) == "function" and type(restorefunction) == "function" then
            pcall(restorefunction, orig)
        end
    end
    table.clear(Hub.Hooks)
    for _, c in ipairs(Hub.Conns) do pcall(function() c:Disconnect() end) end
    table.clear(Hub.Conns)
    table.clear(Hub.Esp)
    pcall(function() gui:Destroy() end)
    getgenv().SS2K = nil
end

print("โหลดติด succes potato=" .. tostring(Hub.Potato) .. " front=" .. Hub.FontMode .. " skills=" .. #Hub.Skills)
return { potato = Hub.Potato, font = Hub.FontMode, skills = #Hub.Skills, fovVisible = circle.Visible }