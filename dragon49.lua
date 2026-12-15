--==================================================
-- LIQUID GLASS UI  |  UI อย่างเดียว (ยังไม่มีฟังก์ชันจริง)
--  - รันแล้ว UI จะยังไม่ขึ้น
--  - มือถือ: แตะ 3 นิ้วพร้อมกัน 2 ครั้ง เพื่อเปิด/ปิด (ใช้ได้ตอนกำลังเดินด้วย)
--  - คอม: กด RightControl เพื่อเปิด/ปิด
--  - ลากหน้าต่างได้ที่แถบด้านบน (ตรงชื่อ / พื้นที่ว่างข้างบน)
--==================================================

local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local RunService       = game:GetService("RunService")
local CoreGui          = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

-- ชื่อที่โชว์มุมซ้ายบน (แก้ได้)
local HUB_TITLE = "DRAGON HUB"

local GUI_NAME = "LiquidGlassUI"

--------------------------------------------------
-- ลบของเก่าที่อาจรันค้างอยู่
--------------------------------------------------
local parentGui = (gethui and gethui()) or CoreGui
pcall(function()
    for _, n in ipairs({ GUI_NAME, GUI_NAME .. "_Cursor", "DragonHubUI", "DragonHubUI_Cursor" }) do
        local old = parentGui:FindFirstChild(n)
        if old then old:Destroy() end
    end
end)
if getgenv and getgenv().LiquidGlassCleanup then
    pcall(getgenv().LiquidGlassCleanup)
end
if getgenv and getgenv().DragonHubCleanup then
    pcall(getgenv().DragonHubCleanup)
end

local connections = {}
local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(connections, c)
    return c
end

--------------------------------------------------
-- สี / ขนาด
--------------------------------------------------
local C = {
    Glass  = Color3.fromRGB(20, 22, 27),
    Side   = Color3.fromRGB(8, 9, 12),
    Card   = Color3.fromRGB(46, 48, 55),
    Text   = Color3.fromRGB(242, 243, 247),
    Sub    = Color3.fromRGB(150, 154, 164),
    Accent = Color3.fromRGB(104, 120, 232),
    Green  = Color3.fromRGB(46, 204, 113),
    Off    = Color3.fromRGB(72, 74, 82),
}
local W, H = 806, 532
local SIDEBAR_W = 178
local WHITE = Color3.new(1, 1, 1)

local function new(class, props, children)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    for _, ch in ipairs(children or {}) do ch.Parent = o end
    return o
end
local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end

-- เส้นขอบกระจก (สว่างมุมซ้ายบน จางไปทางอื่น)
local function glassStroke(parent, alpha)
    alpha = alpha or 0.55
    local st = new("UIStroke", {
        Color = WHITE, Thickness = 1, Transparency = 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent,
    })
    new("UIGradient", {
        Rotation = 35,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, alpha),
            NumberSequenceKeypoint.new(0.5, 0.92),
            NumberSequenceKeypoint.new(1, math.min(alpha + 0.2, 0.97)),
        }),
        Parent = st,
    })
    return st
end

local function label(parent, txt, x, y, w, h, size, color, font, align)
    return new("TextLabel", {
        Text = txt, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundTransparency = 1, Font = font or Enum.Font.GothamMedium,
        TextSize = size, TextColor3 = color or C.Text,
        TextXAlignment = align or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center, Parent = parent,
    })
end

local function button(parent, x, y, w, h)
    return new("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Parent = parent,
    })
end

-- เอฟเฟกต์ตอนกด: ยุบลงนิด ๆ แล้วเด้งกลับนุ่ม ๆ
local function pressFx(b, amt)
    amt = amt or 0.94
    local sc = new("UIScale", { Parent = b })
    local down
    connect(b.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
            or i.UserInputType == Enum.UserInputType.Touch then
            down = i
            TweenService:Create(sc, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                { Scale = amt }):Play()
        end
    end)
    connect(UserInputService.InputEnded, function(i)
        if down and (i == down or i.UserInputType == Enum.UserInputType.MouseButton1) then
            down = nil
            TweenService:Create(sc, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                { Scale = 1 }):Play()
        end
    end)
end

local function glassCard(parent, x, y, w, h, r)
    local f = new("Frame", {
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundColor3 = C.Card, BackgroundTransparency = 0.55,
        BorderSizePixel = 0, Parent = parent,
    }, { corner(r or 14) })
    glassStroke(f, 0.6)
    return f
end

--------------------------------------------------
-- ScreenGui + หน้าต่างหลัก
--------------------------------------------------
local ScreenGui = new("ScreenGui", {
    Name = GUI_NAME, ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
})
if syn and syn.protect_gui then pcall(syn.protect_gui, ScreenGui) end
ScreenGui.Parent = parentGui

local Main = new("CanvasGroup", {
    Name = "Main", Size = UDim2.fromOffset(W, H),
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    BackgroundColor3 = C.Glass, BackgroundTransparency = 0.12, GroupTransparency = 1,
    BorderSizePixel = 0, ClipsDescendants = true,
    Visible = false,                       -- รันแล้วยังไม่ขึ้น
    Parent = ScreenGui,
}, { corner(22) })
glassStroke(Main, 0.4)

-- แสงสะท้อนบนกระจก
new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0,
    Parent = Main,
}, {
    new("UIGradient", {
        Rotation = 35,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.92),
            NumberSequenceKeypoint.new(0.45, 1),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }),
})

-- ปรับขนาดให้พอดีจอ (มือถือ)
local Scale = new("UIScale", { Parent = Main })
local baseScale, popScale, userScale = 1, 1, 1
local function applyScale() Scale.Scale = baseScale * popScale * userScale end
local function setUserScale(v) userScale = v applyScale() end
local UIState = { Locked = false }      -- ล็อก UI = ห้ามลากหน้าต่าง
local AFRestore = function() end         -- คืนค่าการชนของผู้เล่นอื่น (ตั้งค่าตอนสร้างระบบกันโปรดีด)
local function updateScale()
    local vp = workspace.CurrentCamera.ViewportSize
    baseScale = math.clamp(math.min((vp.X - 30) / W, (vp.Y - 30) / H), 0.4, 1.3)
    applyScale()
end
updateScale()
-- ตัวช่วยให้ tween สเกลตอนเปิด/ปิดได้
local popV = new("NumberValue", { Value = 1, Parent = ScreenGui })
connect(popV.Changed, function(v) popScale = v applyScale() end)
connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), updateScale)

-- พื้นที่สำหรับลาก (ด้านบน)
local DragBar = new("Frame", {
    Size = UDim2.fromOffset(W, 92), BackgroundTransparency = 1, Parent = Main,
})

--------------------------------------------------
-- รูปพื้นหลัง (โหลดจากลิงก์)
-- ปรับความชัด/ปิดได้ในการ์ด "Background" ที่หน้า Home
--------------------------------------------------
-- รูปพื้นหลังโหลดจากลิงก์นี้ (ไม่ได้ฝังรูปไว้ในสคริปต์แล้ว)
local BG_URL = "https://raw.githubusercontent.com/dragon2012y-create/effective-octo-guacamole/refs/heads/main/7555c3dcb7a6b6a79ae225faf9b39d25.jpg"
-- ถ้ามีรูปที่อัปโหลดบน Roblox อยู่แล้ว ใส่ "rbxassetid://เลขไอดี" ตรงนี้ (จะใช้แทนลิงก์)
local BG_ASSET_ID = ""
local BG_FILE = "dragonhub_bg_boy.jpg"

-- ดึงไฟล์จากลิงก์ (ลองหลายวิธี เผื่อ executor ไม่เหมือนกัน)
local function downloadImage(url)
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and type(body) == "string" and #body > 1000 then return body end

    local req = (syn and syn.request) or http_request or request
        or (http and http.request) or (fluxus and fluxus.request)
    if req then
        local ok2, res = pcall(req, { Url = url, Method = "GET" })
        if ok2 and res and res.Body and #res.Body > 1000 then return res.Body end
    end
    return nil
end

local function loadBgAsset()
    if BG_ASSET_ID ~= "" then return BG_ASSET_ID end
    local getAsset = getcustomasset or getsynasset
    if not (writefile and getAsset) then return nil end   -- executor ไม่รองรับ

    -- เคยโหลดไว้แล้วก็ใช้ไฟล์เดิม (เปิดครั้งต่อไปไวขึ้น ไม่ต้องโหลดซ้ำ)
    local cached = false
    if isfile then
        local okc, has = pcall(isfile, BG_FILE)
        cached = okc and has == true
    end
    if not cached then
        local body = downloadImage(BG_URL)
        if not body then return nil end
        local okw = pcall(writefile, BG_FILE, body)
        if not okw then return nil end
    end

    local ok, res = pcall(getAsset, BG_FILE)
    return ok and res or nil
end

local BG = { Enabled = true, Opacity = 0.6, Ready = false }

local BgImg = new("ImageLabel", {
    Name = "Background", Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1,
    ScaleType = Enum.ScaleType.Crop, ZIndex = 0, Visible = false,
    -- รูปพื้นขาว เลยหรี่สีลงให้ตัวหนังสืออ่านง่าย
    ImageColor3 = Color3.fromRGB(95, 95, 95), Parent = Main,
})

function BG.Apply()
    BgImg.Visible = BG.Enabled and BG.Ready
    BgImg.ImageTransparency = 1 - BG.Opacity
end

task.spawn(function()
    local asset = loadBgAsset()
    if asset then
        BgImg.Image = asset
        BG.Ready = true
        BG.Asset = asset
        if BG.OnAsset then BG.OnAsset(asset) end   -- ให้โลโก้ใช้รูปเดียวกัน
    end
    BG.Apply()
end)

--------------------------------------------------
-- แถบซ้าย
--------------------------------------------------
local Sidebar = new("Frame", {
    Size = UDim2.fromOffset(SIDEBAR_W, H), BackgroundColor3 = C.Side,
    BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = Main,
})
new("Frame", {
    Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0),
    BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0, Parent = Sidebar,
})
-- รูปโลโก้ค่าย (สี่เหลี่ยมมุมโค้ง) โหลดจากลิงก์เดียวกับพื้นหลัง
local LogoImg = new("ImageLabel", {
    Name = "Logo", Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(14, 22),
    BackgroundColor3 = Color3.fromRGB(14, 14, 14), BorderSizePixel = 0,
    ScaleType = Enum.ScaleType.Crop, Image = "", Parent = Sidebar,
}, { corner(10) })
new("UIStroke", { Color = WHITE, Transparency = 0.8, Thickness = 1, Parent = LogoImg })
if BG.Asset then LogoImg.Image = BG.Asset end
BG.OnAsset = function(a) LogoImg.Image = a end

-- ชื่อ ย่อให้พอดีกับพื้นที่ข้างโลโก้
local TitleLb = label(Sidebar, HUB_TITLE, 68, 26, 102, 38, 24, C.Text, Enum.Font.GothamBold)
TitleLb.TextScaled = true
new("UITextSizeConstraint", { MaxTextSize = 22, MinTextSize = 8, Parent = TitleLb })

-- จุด แดง / เหลือง / เขียว มุมล่างซ้าย (ตกแต่งอย่างเดียว)
for i, col in ipairs({
    Color3.fromRGB(255, 95, 87),    -- แดง
    Color3.fromRGB(254, 188, 46),   -- เหลือง
    Color3.fromRGB(40, 200, 64),    -- เขียว
}) do
    new("Frame", {
        Name = "Dot" .. i, Size = UDim2.fromOffset(14, 14),
        Position = UDim2.fromOffset(20 + (i - 1) * 22, H - 32),
        BackgroundColor3 = col, BorderSizePixel = 0, Parent = Sidebar,
    }, { corner(7) })
end

local NAV = {
    { key = "home",     name = "หน้าหลัก",   icon = "🏠" },
    { key = "settings", name = "การตั้งค่า", icon = "⚙️" },
}
local navItems = {}

--------------------------------------------------
-- ส่วนหัวด้านขวา: ปุ่มหน้าต่าง
--------------------------------------------------
-- เปิด/ปิดแบบนุ่ม ๆ: เฟด + ไถลขึ้นเล็กน้อย
local shown = false
local animating, restPos = false, nil
local openTweens = {}
local function cancelTweens()
    for _, t in ipairs(openTweens) do t:Cancel() end
    openTweens = {}
end
local function setShown(v)
    if v == shown then return end
    shown = v
    -- ถ้ากดสลับรัว ๆ ระหว่างแอนิเมชันยังเล่นอยู่ ให้ใช้ตำแหน่งหยุดเดิม (กันตำแหน่งเลื่อนหนี)
    local target
    if animating then
        target = restPos
    else
        target = Main.Position
        restPos = target
    end
    cancelTweens()
    animating = true
    if v then
        -- เปิดทันที ไม่มีแอนิเมชัน (ไวที่สุด)
        Main.Position = target
        Main.GroupTransparency = 0
        popV.Value = 1
        Main.Visible = true
        animating = false
    else
        local ti = TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
        local t1 = TweenService:Create(Main, ti, {
            GroupTransparency = 1, Position = target + UDim2.fromOffset(0, 50) })
        local t2 = TweenService:Create(popV, ti, { Value = 0.92 })
        openTweens = { t1, t2 }
        t1.Completed:Connect(function(state)
            if state == Enum.PlaybackState.Completed and not shown then
                Main.Visible = false
                Main.Position = target
                popV.Value = 1
                animating = false
            end
        end)
        t1:Play() t2:Play()
    end
end
local function hide() setShown(false) end

local function winBtn(txt, cx, onClick)
    local b = new("TextButton", {
        Text = txt, Font = Enum.Font.GothamMedium, TextSize = 15, TextColor3 = C.Sub,
        BackgroundTransparency = 1, AutoButtonColor = false,
        Position = UDim2.fromOffset(cx - 14, 8), Size = UDim2.fromOffset(28, 24), Parent = Main,
    })
    if onClick then connect(b.MouseButton1Click, onClick) end
    pressFx(b, 0.85)
    return b
end
winBtn("?", 695)
winBtn("–", 725, hide)
winBtn("□", 755)
winBtn("×", 785, hide)

--------------------------------------------------
-- ชิ้นส่วนที่ใช้ซ้ำ: สวิตช์ / สไลเดอร์
--------------------------------------------------
-- แถบสีรุ้ง (ใช้กับสไลเดอร์เลือกสี)
local RAINBOW = (function()
    local k = {}
    for i = 0, 6 do
        table.insert(k, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)))
    end
    return ColorSequence.new(k)
end)()

local function makeToggle(parent, x, y, default, cb)
    local t = new("TextButton", {
        Text = "", AutoButtonColor = false, BorderSizePixel = 0,
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(40, 22),
        BackgroundColor3 = default and C.Accent or C.Off, Parent = parent,
    }, { corner(11) })
    local k = new("Frame", {
        Size = UDim2.fromOffset(16, 16), BorderSizePixel = 0, BackgroundColor3 = WHITE,
        Position = default and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3), Parent = t,
    }, { corner(8) })
    pressFx(t, 0.92)
    local v = default
    local function set(nv)
        v = nv
        local ti = TweenInfo.new(0.15)
        TweenService:Create(t, ti, { BackgroundColor3 = v and C.Accent or C.Off }):Play()
        TweenService:Create(k, ti, {
            Position = v and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3),
        }):Play()
        if cb then cb(v) end
    end
    connect(t.MouseButton1Click, function() set(not v) end)
    return { Button = t, Set = set, Get = function() return v end }
end

local function makeSlider(parent, x, y, w, init, onChange, rainbowBar)
    local track = new("Frame", {
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 6),
        BackgroundColor3 = WHITE, BackgroundTransparency = 0.82, BorderSizePixel = 0, Parent = parent,
    }, { corner(3) })
    local fill = new("Frame", {
        Size = UDim2.fromScale(init, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = track,
    }, {
        corner(3),
        new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(92, 108, 226), Color3.fromRGB(150, 166, 246)) }),
    })
    if rainbowBar then
        track.BackgroundTransparency = 0
        track.Size = UDim2.fromOffset(w, 8)
        new("UIGradient", { Color = RAINBOW, Parent = track })
        fill.Visible = false
    end
    local knob = new("Frame", {
        Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(init, 0.5), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = track,
    }, { corner(8) })
    local hit = new("TextButton", {
        Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 16, 0, 28),
        Position = UDim2.fromOffset(-8, -11), Parent = track,
    })
    local active, gx, gw
    local function setA(a)
        a = math.clamp(a, 0, 1)
        fill.Size = UDim2.fromScale(a, 1)
        knob.Position = UDim2.fromScale(a, 0.5)
        if onChange then onChange(a) end
    end
    local function fromX(px)
        local x0 = gx or track.AbsolutePosition.X
        local w0 = gw or track.AbsoluteSize.X
        setA((px - x0) / w0)
    end
    connect(hit.InputBegan, function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1
            and i.UserInputType ~= Enum.UserInputType.Touch then return end
        active = i
        gx, gw = track.AbsolutePosition.X, track.AbsoluteSize.X
        fromX(i.Position.X)
    end)
    connect(UserInputService.InputChanged, function(i)
        if not active then return end
        if active.UserInputType == Enum.UserInputType.Touch then
            if i ~= active then return end
        elseif i.UserInputType ~= Enum.UserInputType.MouseMovement then
            return
        end
        fromX(i.Position.X)
    end)
    connect(UserInputService.InputEnded, function(i)
        if active and (i == active or i.UserInputType == Enum.UserInputType.MouseButton1) then
            active = nil
            gx, gw = nil, nil
        end
    end)
    return setA
end

--------------------------------------------------
-- หน้าต่าง ๆ (Pages)
--------------------------------------------------
local pages = {}
for _, item in ipairs(NAV) do
    pages[item.key] = new("CanvasGroup", {
        Name = item.key, Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1,
        Visible = false, Parent = Main,
    })
end

---------- Home ----------
do
    local p = pages.home
    local tabNames = { "ทดสอบ", "ทดสอบ", "ทดสอบ", "ทดสอบ" }
    local tabX     = { 214, 322, 428, 509 }
    local tabLabels = {}
    local underline = new("Frame", {
        Position = UDim2.fromOffset(tabX[1] - 18, 128), Size = UDim2.fromOffset(36, 2),
        BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = p,
    }, { corner(1) })
    for i, name in ipairs(tabNames) do
        local b = button(p, tabX[i] - 55, 102, 110, 28)
        pressFx(b, 0.92)
        local lb = label(b, name, 0, 0, 110, 28, 15, i == 1 and C.Text or C.Sub,
            i == 1 and Enum.Font.GothamBold or Enum.Font.GothamMedium, Enum.TextXAlignment.Center)
        tabLabels[i] = lb
        connect(b.MouseButton1Click, function()
            for j, l in ipairs(tabLabels) do
                l.TextColor3 = (j == i) and C.Text or C.Sub
                l.Font = (j == i) and Enum.Font.GothamBold or Enum.Font.GothamMedium
            end
            TweenService:Create(underline, TweenInfo.new(0.18), {
                Position = UDim2.fromOffset(tabX[i] - 18, 128),
            }):Play()
        end)
    end
    new("Frame", {
        Position = UDim2.fromOffset(196, 135), Size = UDim2.fromOffset(582, 1),
        BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0, Parent = p,
    })
end

---------- การตั้งค่า ----------
local Cursor = {
    Enabled = false,                 -- รันแล้วปิดไว้ก่อน
    Color   = Color3.new(1, 1, 1),
    Rainbow = false,
    Speed   = 3,
    Size    = 26,                    -- ความสูงของเคอร์เซอร์ (px)
}

-- เคอร์เซอร์ที่เราวาดเอง (ลอยตามเมาส์) เป็นลูกศรคลาสสิก ขอบดำ ข้างในขาว
-- วาดจากแท่งสี่เหลี่ยมเล็ก ๆ ที่คำนวณจากรูปทรงลูกศร ไม่ต้องใช้รูป/ไฟล์ภายนอก
local CursorGui = new("ScreenGui", {
    Name = GUI_NAME .. "_Cursor", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 1000, Parent = parentGui,
})

local ARROW = {                       -- จุดมุมของลูกศร (ปลายแหลมอยู่ที่ 0,0)
    { 0, 0 }, { 0, 16 }, { 4, 12.5 }, { 7, 19 }, { 9.5, 18 }, { 6.5, 11.5 }, { 11.5, 11.5 },
}
local AW, AH, PAD = 12, 19, 2         -- กว้าง / สูง / ขอบเผื่อ (หน่วยของรูปทรง)
local BW, BH = AW + PAD * 2, AH + PAD * 2

-- หาช่วง x ที่รูปทรงลูกศรครอบคลุมที่ความสูง y
local function arrowSpans(y)
    local xs = {}
    for i = 1, #ARROW do
        local a, b = ARROW[i], ARROW[i % #ARROW + 1]
        if (a[2] <= y and b[2] > y) or (b[2] <= y and a[2] > y) then
            local t = (y - a[2]) / (b[2] - a[2])
            table.insert(xs, a[1] + t * (b[1] - a[1]))
        end
    end
    table.sort(xs)
    local out = {}
    for i = 1, #xs - 1, 2 do table.insert(out, { xs[i], xs[i + 1] }) end
    return out
end

-- CanvasGroup ใช้ GroupColor3 ย้อมสีได้ทีเดียว: ขาว -> สีที่เลือก, ดำ -> ยังดำ
local CursorBox = new("CanvasGroup", {
    BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 10,
    AnchorPoint = Vector2.new(PAD / BW, PAD / BH),     -- ให้ปลายลูกศรตรงกับตำแหน่งเมาส์
    Size = UDim2.fromOffset(BW * 1.4, BH * 1.4), Parent = CursorGui,
})
do
    local ROWS, T = 40, 1.1
    local rowH = AH / ROWS
    local function rect(x, y, w, h, col)
        new("Frame", {
            Position = UDim2.fromScale((x + PAD) / BW, (y + PAD) / BH),
            Size = UDim2.fromScale(w / BW, h / BH),
            BackgroundColor3 = col, BorderSizePixel = 0, Parent = CursorBox,
        })
    end
    for r = 0, ROWS - 1 do              -- ชั้นขอบดำ (ขยายออกไปรอบด้าน)
        local y = (r + 0.5) * rowH
        for _, sp in ipairs(arrowSpans(y)) do
            rect(sp[1] - T, y - rowH / 2 - T, sp[2] - sp[1] + T * 2, rowH + T * 2, Color3.new(0, 0, 0))
        end
    end
    for r = 0, ROWS - 1 do              -- ชั้นสีขาวข้างใน
        local y = (r + 0.5) * rowH
        for _, sp in ipairs(arrowSpans(y)) do
            rect(sp[1], y - rowH / 2, sp[2] - sp[1], rowH * 1.08, Color3.new(1, 1, 1))
        end
    end
end

do
    local p = pages.settings

    ----- การ์ด Background (ย้ายมาจากหน้าหลัก) -----
    local bgCard = glassCard(p, 204, 54, 280, 140, 14)
    label(bgCard, "Background", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
    label(bgCard, "Show image", 16, 50, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
    makeToggle(bgCard, 224, 51, true, function(v)
        BG.Enabled = v
        BG.Apply()
    end)
    label(bgCard, "Opacity", 16, 88, 120, 20, 14, C.Text, Enum.Font.GothamMedium)
    local opLb = label(bgCard, "60%", 204, 88, 60, 20, 13, C.Sub, Enum.Font.GothamMedium,
        Enum.TextXAlignment.Right)
    makeSlider(bgCard, 16, 122, 248, BG.Opacity, function(a)
        BG.Opacity = a
        opLb.Text = math.floor(a * 100 + 0.5) .. "%"
        BG.Apply()
    end)

    ----- การ์ด UI: ปรับขนาด + ล็อก -----
    local uiCard = glassCard(p, 204, 208, 280, 152, 14)
    label(uiCard, "UI", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
    label(uiCard, "UI size", 16, 50, 120, 20, 14, C.Text, Enum.Font.GothamMedium)
    local sizeLb = label(uiCard, "100%", 204, 50, 60, 20, 13, C.Sub, Enum.Font.GothamMedium,
        Enum.TextXAlignment.Right)
    makeSlider(uiCard, 16, 84, 248, 0.5, function(a)          -- 50% - 150%
        local v = 0.5 + a
        v = math.floor(v * 20 + 0.5) / 20                       -- ขยับทีละ 5%
        sizeLb.Text = math.floor(v * 100 + 0.5) .. "%"
        setUserScale(v)
    end)
    label(uiCard, "Lock UI (no dragging)", 16, 108, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
    makeToggle(uiCard, 224, 109, false, function(v) UIState.Locked = v end)

    ----- การ์ดกันโปรดีด: กันคนอื่นดีด/หวี่ยงเราออกนอกแมพ -----
    local afCard = glassCard(p, 204, 374, 280, 98, 14)
    label(afCard, "กันโปรดีด", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)
    label(afCard, "เปิดกันโปรดีด", 16, 40, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
    label(afCard, "กันโดนดีด/หวี่ยงออกนอกแมพ", 16, 68, 250, 18, 11, C.Sub, Enum.Font.Gotham)

    -- วิธีทำงาน (ป้องกันตัวเองอย่างเดียว):
    --  1) ปิดการชนกับตัวละครของผู้เล่นคนอื่น (โปรดีดใช้การชนด้วยความเร็วสูงเป็นตัวดีดเรา)
    --  2) ถ้าตัวเราโดนความเร็ว/แรงหมุนผิดปกติ จะเคลียร์ความเร็วทิ้งทันที
    --  3) ถ้าโดนดีดไปไกลแล้ว จะดึงกลับไปจุดปลอดภัยล่าสุด
    local AF = { Enabled = true, FlingUntil = 0, LastSafe = nil }   -- เปิดตั้งแต่เริ่มรัน
    local changed = setmetatable({}, { __mode = "k" })   -- ชิ้นส่วนที่เราปิดการชนไว้

    local function restoreCollide()
        for part in pairs(changed) do
            if part.Parent then part.CanCollide = true end
            changed[part] = nil
        end
    end
    AFRestore = restoreCollide

    makeToggle(afCard, 224, 41, true, function(v)
        AF.Enabled = v
        if not v then
            restoreCollide()
            AF.LastSafe = nil
            AF.FlingUntil = 0
        end
    end)

    connect(RunService.Stepped, function()
        if not AF.Enabled then return end
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LocalPlayer and pl.Character then
                for _, part in ipairs(pl.Character:GetChildren()) do
                    if part:IsA("BasePart") and part.CanCollide then
                        changed[part] = true
                        part.CanCollide = false
                    end
                end
            end
        end
    end)

    connect(RunService.Heartbeat, function()
        if not AF.Enabled then return end
        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not (root and hum) or hum.Health <= 0 then
            AF.LastSafe = nil
            return
        end
        if hum.SeatPart then                    -- นั่งรถ/เก้าอี้อยู่ ไม่ยุ่ง
            AF.LastSafe = root.CFrame
            return
        end
        local v = root.AssemblyLinearVelocity
        local flat = Vector3.new(v.X, 0, v.Z).Magnitude
        local spin = root.AssemblyAngularVelocity.Magnitude
        local now = os.clock()
        if flat > 150 or math.abs(v.Y) > 500 or spin > 60 then
            AF.FlingUntil = now + 0.8
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end
        if now < AF.FlingUntil then
            if AF.LastSafe and (root.Position - AF.LastSafe.Position).Magnitude > 20 then
                root.CFrame = AF.LastSafe
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
            end
        else
            AF.LastSafe = root.CFrame
        end
    end)
    connect(LocalPlayer.CharacterAdded, function() AF.LastSafe = nil end)

    ----- การ์ด AFK: กันหลุดออกจากเซิร์ฟ -----
    -- Roblox จะเตะคนที่ไม่ขยับ/ไม่กดอะไรประมาณ 20 นาที พอใกล้ถึงเวลาจะส่งสัญญาณ Idled ออกมา
    -- เราดักสัญญาณนั้นแล้วจำลองการคลิกหนึ่งครั้ง Roblox เลยนับเวลาใหม่ (ตัวละครไม่ได้ขยับจริง)
    local akCard = glassCard(p, 498, 426, 280, 98, 14)
    label(akCard, "AFK", 16, 10, 200, 24, 16, C.Text, Enum.Font.GothamBold)
    label(akCard, "เปิดกันหลุดเซิร์ฟ", 16, 40, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
    label(akCard, "ยืน AFK นาน ๆ ได้ ไม่โดนเตะออกเพราะไม่ขยับ", 16, 68, 250, 18, 11, C.Sub, Enum.Font.Gotham)

    local AFK = { Enabled = true }    -- เปิดตั้งแต่เริ่มรัน
    makeToggle(akCard, 224, 41, true, function(v) AFK.Enabled = v end)

    connect(LocalPlayer.Idled, function()
        if not AFK.Enabled then return end
        pcall(function()
            local vu = game:GetService("VirtualUser")
            vu:CaptureController()
            vu:ClickButton2(Vector2.new())
        end)
    end)

    ----- การ์ดเคอร์เซอร์เมาส์ -----
    local cc = glassCard(p, 498, 54, 280, 358, 14)
    label(cc, "Mouse Cursor", 16, 12, 200, 24, 16, C.Text, Enum.Font.GothamBold)
    label(cc, "Enable cursor", 16, 50, 200, 24, 14, C.Text, Enum.Font.GothamMedium)
    makeToggle(cc, 224, 51, false, function(v) Cursor.Enabled = v end)

    -- แถว "Color" + วงกลมแสดงสีปัจจุบัน
    label(cc, "Color", 16, 88, 120, 22, 14, C.Text, Enum.Font.GothamMedium)
    local Preview = new("Frame", {
        Position = UDim2.fromOffset(242, 88), Size = UDim2.fromOffset(22, 22),
        BackgroundColor3 = Cursor.Color, BorderSizePixel = 0, Parent = cc,
    }, { corner(11) })
    new("UIStroke", { Color = Color3.fromRGB(110, 112, 120), Thickness = 1, Parent = Preview })

    -- ช่องสีสำเร็จรูป + สายรุ้ง
    local grid = new("Frame", {
        Position = UDim2.fromOffset(16, 120), Size = UDim2.fromOffset(248, 60),
        BackgroundTransparency = 1, Parent = cc,
    }, { new("UIGridLayout", {
        CellSize = UDim2.fromOffset(26, 26), CellPadding = UDim2.fromOffset(7, 7),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }) })
    local PRESETS = {
        Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 60, 60),  Color3.fromRGB(255, 150, 40),
        Color3.fromRGB(255, 230, 50),  Color3.fromRGB(60, 220, 90),  Color3.fromRGB(50, 220, 230),
        Color3.fromRGB(60, 120, 255),  Color3.fromRGB(150, 80, 255), Color3.fromRGB(255, 90, 200),
        Color3.fromRGB(120, 120, 120), Color3.fromRGB(10, 10, 10),
    }
    local strokes = {}
    local function mark(sel)
        for b, st in pairs(strokes) do
            st.Color = (b == sel) and WHITE or Color3.fromRGB(90, 92, 100)
            st.Thickness = (b == sel) and 2 or 1
        end
    end
    local function swatch(col, isRainbow, order)
        local b = new("TextButton", {
            Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = order,
            BackgroundColor3 = isRainbow and WHITE or col, Parent = grid,
        }, { corner(13) })
        if isRainbow then new("UIGradient", { Color = RAINBOW, Rotation = 45, Parent = b }) end
        strokes[b] = new("UIStroke", { Color = Color3.fromRGB(90, 92, 100), Thickness = 1, Parent = b })
        pressFx(b, 0.9)
        connect(b.MouseButton1Click, function()
            Cursor.Rainbow = isRainbow
            if not isRainbow then Cursor.Color = col end
            mark(b)
        end)
        return b
    end
    local first
    for i, col in ipairs(PRESETS) do
        local b = swatch(col, false, i)
        if i == 1 then first = b end
    end
    swatch(nil, true, #PRESETS + 1)    -- ช่องสายรุ้ง (สีวิ่งเปลี่ยนเอง)
    mark(first)

    -- เลือกสีเองได้ทุกสีจากแถบสีรุ้ง
    label(cc, "Custom color", 16, 190, 160, 20, 14, C.Text, Enum.Font.GothamMedium)
    local hueLb = label(cc, "0°", 204, 190, 60, 20, 13, C.Sub, Enum.Font.GothamMedium, Enum.TextXAlignment.Right)
    makeSlider(cc, 16, 222, 248, 0, function(a)
        Cursor.Rainbow = false
        Cursor.Color = Color3.fromHSV(a, 1, 1)
        hueLb.Text = math.floor(a * 360 + 0.5) .. "°"
        mark(nil)
    end, true)

    label(cc, "Rainbow speed", 16, 252, 160, 20, 14, C.Text, Enum.Font.GothamMedium)
    local spLb = label(cc, tostring(Cursor.Speed), 204, 252, 60, 20, 13, C.Sub, Enum.Font.GothamMedium,
        Enum.TextXAlignment.Right)
    makeSlider(cc, 16, 284, 248, (Cursor.Speed - 1) / 9, function(a)
        Cursor.Speed = 1 + math.floor(a * 9 + 0.5)
        spLb.Text = tostring(Cursor.Speed)
    end)

    label(cc, "Size", 16, 314, 160, 20, 14, C.Text, Enum.Font.GothamMedium)
    local szLb = label(cc, Cursor.Size .. "px", 204, 314, 60, 20, 13, C.Sub, Enum.Font.GothamMedium,
        Enum.TextXAlignment.Right)
    makeSlider(cc, 16, 346, 248, (Cursor.Size - 16) / 48, function(a)
        Cursor.Size = 16 + math.floor(a * 48 + 0.5)
        szLb.Text = Cursor.Size .. "px"
    end)

    local iconHidden = false   -- เราซ่อนเคอร์เซอร์ของเกมอยู่หรือไม่
    connect(RunService.RenderStepped, function()
        local col = Cursor.Rainbow
            and Color3.fromHSV((os.clock() * Cursor.Speed * 0.1) % 1, 1, 1)
            or Cursor.Color
        Preview.BackgroundColor3 = col
        if not Cursor.Enabled then
            if CursorBox.Visible then CursorBox.Visible = false end
            if iconHidden then
                iconHidden = false
                UserInputService.MouseIconEnabled = true
            end
            return
        end
        iconHidden = true
        UserInputService.MouseIconEnabled = false
        -- UI ปิดอยู่ -> ซ่อนเคอร์เซอร์ทั้งของเราและของเกมไปด้วย (เปิด UI แล้วกลับมาเอง)
        if not (shown or Main.Visible) then
            if CursorBox.Visible then CursorBox.Visible = false end
            return
        end
        local pos = UserInputService:GetMouseLocation()
        local k = Cursor.Size / AH
        CursorBox.Visible = true
        CursorBox.Size = UDim2.fromOffset(BW * k, BH * k)
        CursorBox.Position = UDim2.fromOffset(pos.X, pos.Y)
        CursorBox.GroupColor3 = col
    end)
end

--------------------------------------------------
-- เมนูซ้าย + สลับหน้า
--------------------------------------------------
local currentKey
local function navY(i) return 106 + (i - 1) * 41 end

-- แถบไฮไลต์ที่ไหลไปหาเมนูที่เลือก
local navHL = new("Frame", {
    Position = UDim2.fromOffset(12, navY(1)), Size = UDim2.fromOffset(154, 36),
    BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0, Parent = Sidebar,
}, { corner(10) })
new("Frame", {
    Position = UDim2.fromOffset(2, 8), Size = UDim2.fromOffset(3, 20),
    BackgroundColor3 = Color3.fromRGB(96, 130, 255), BorderSizePixel = 0, Parent = navHL,
}, { corner(2) })

-- เปลี่ยนหน้าแบบ cross-fade: หน้าเก่าเฟดออกไว ๆ หน้าใหม่ไถลขึ้นมา
local pageTweens = {}
local function fadePage(pg, k, show)
    if pageTweens[k] then pageTweens[k]:Cancel() end
    if show then
        if not pg.Visible then
            pg.GroupTransparency = 1
            pg.Position = UDim2.fromOffset(0, 14)
            pg.Visible = true
        end
        local tw = TweenService:Create(pg, TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
            { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) })
        pageTweens[k] = tw
        tw:Play()
    else
        if not pg.Visible then return end
        local tw = TweenService:Create(pg, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            { GroupTransparency = 1, Position = UDim2.fromOffset(0, -6) })
        pageTweens[k] = tw
        tw.Completed:Connect(function(state)
            if state == Enum.PlaybackState.Completed then pg.Visible = false end
        end)
        tw:Play()
    end
end

local function showPage(key, instant)
    local changed = (currentKey ~= key)
    currentKey = key
    local animate = (not instant) and Main.Visible and changed
    for k, pg in pairs(pages) do
        if animate then
            fadePage(pg, k, k == key)
        else
            if pageTweens[k] then pageTweens[k]:Cancel() end
            pg.Visible = (k == key)
            pg.GroupTransparency = 0
            pg.Position = UDim2.fromOffset(0, 0)
        end
    end
    for i, it in ipairs(navItems) do
        local on = (it.Key == key)
        TweenService:Create(it.Label, TweenInfo.new(0.2),
            { TextColor3 = on and C.Text or Color3.fromRGB(205, 207, 214) }):Play()
        if on then
            local pos = UDim2.fromOffset(12, navY(i))
            if animate then
                TweenService:Create(navHL, TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                    { Position = pos }):Play()
            else
                navHL.Position = pos
            end
        end
    end
end

for i, item in ipairs(NAV) do
    local b = new("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE, BackgroundTransparency = 1,
        BorderSizePixel = 0, Position = UDim2.fromOffset(12, navY(i)), Size = UDim2.fromOffset(154, 36),
        Parent = Sidebar,
    }, { corner(10) })
    pressFx(b, 0.96)
    label(b, item.icon, 12, 0, 24, 36, 16, C.Text, Enum.Font.Gotham, Enum.TextXAlignment.Center)
    local lb = label(b, item.name, 42, 0, 108, 36, 14, C.Text, Enum.Font.GothamMedium)
    navItems[i] = { Key = item.key, Button = b, Label = lb }
    connect(b.MouseButton1Click, function() showPage(item.key) end)
    connect(b.MouseEnter, function()
        if currentKey ~= item.key then
            TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0.95 }):Play()
        end
    end)
    connect(b.MouseLeave, function()
        TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 1 }):Play()
    end)
end
showPage("home", true)

--------------------------------------------------
-- เปิด/ปิด UI
--------------------------------------------------
local function toggleUI() setShown(not shown) end

connect(UserInputService.InputBegan, function(i, gp)
    if not gp and i.KeyCode == Enum.KeyCode.RightControl then toggleUI() end
end)

--------------------------------------------------
-- ลากหน้าต่าง
--------------------------------------------------
do
    local dragging, dragInput, startPos, startMouse, dragTarget

    local function clampPos(x, y)
        local vp = ScreenGui.AbsoluteSize
        local sz = Main.AbsoluteSize
        x = math.clamp(x, sz.X / 2, math.max(sz.X / 2, vp.X - sz.X / 2))
        y = math.clamp(y, sz.Y / 2, math.max(sz.Y / 2, vp.Y - sz.Y / 2))
        return x, y
    end

    connect(DragBar.InputBegan, function(i)
        if dragging or UIState.Locked then return end
        if i.UserInputType ~= Enum.UserInputType.MouseButton1
            and i.UserInputType ~= Enum.UserInputType.Touch then return end
        dragging, dragInput = true, i
        startPos = Main.AbsolutePosition - ScreenGui.AbsolutePosition + Main.AbsoluteSize / 2
        startMouse = Vector2.new(i.Position.X, i.Position.Y)
    end)

    connect(UserInputService.InputChanged, function(i)
        if not dragging then return end
        if dragInput.UserInputType == Enum.UserInputType.Touch then
            if i ~= dragInput then return end
        elseif i.UserInputType ~= Enum.UserInputType.MouseMovement then
            return
        end
        local d = Vector2.new(i.Position.X, i.Position.Y) - startMouse
        local x, y = clampPos(startPos.X + d.X, startPos.Y + d.Y)
        dragTarget = Vector2.new(x, y)      -- ไม่ตั้งตำแหน่งตรง ๆ ให้ค่อย ๆ ไหลตามเอา
    end)

    connect(UserInputService.InputEnded, function(i)
        if dragging and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseButton1) then
            dragging = false
        end
    end)

    -- ไหลตามนิ้วแบบนุ่ม (ยิ่งใกล้เป้าหมายยิ่งช้าลง)
    connect(RunService.RenderStepped, function(dt)
        if not dragTarget then return end
        local cur = Main.AbsolutePosition - ScreenGui.AbsolutePosition + Main.AbsoluteSize / 2
        local d = dragTarget - cur
        if not dragging and d.Magnitude < 0.5 then
            Main.Position = UDim2.fromOffset(dragTarget.X, dragTarget.Y)
            dragTarget = nil
            return
        end
        local a = 1 - math.exp(-dt * 22)
        local n = cur + d * a
        Main.Position = UDim2.fromOffset(n.X, n.Y)
    end)
end

--------------------------------------------------
-- แตะ 3 นิ้ว "พร้อมกัน" 2 ครั้ง เพื่อเปิด/ปิด (มือถือ)
--   ใช้ได้ตอนกำลังเดินอยู่ (นิ้วที่ค้างบนจอยเดินจะไม่ถูกนับ)
--   นับเฉพาะ "กลุ่มนิ้วที่ลงจอพร้อมกัน" ครบ 3 นิ้วพอดี แล้วยกออกเร็ว ๆ
--------------------------------------------------
do
    local REQUIRED_FINGERS = 3
    local REQUIRED_TAPS    = 2
    local SIMUL_WINDOW     = 0.25  -- 3 นิ้วต้องลงจอห่างกันไม่เกินกี่วินาที
    local MAX_HOLD         = 0.6   -- แตะแล้วยกออกภายในกี่วินาที
    local TAP_GAP          = 1.0   -- แตะครั้งที่ 2 ต้องตามมาภายในกี่วินาที

    local touchGroup = {}          -- นิ้ว -> กลุ่มที่มันอยู่
    local groups = {}              -- กลุ่มที่ยังเปิดรับนิ้วใหม่ / ยังมีนิ้วค้าง
    local tapCount, lastTap = 0, 0

    local function finishGroup(g)
        for i, x in ipairs(groups) do
            if x == g then table.remove(groups, i) break end
        end
        local now = os.clock()
        -- กลุ่มที่นับได้: 3 นิ้วพอดี และยกออกครบภายในเวลาที่กำหนด (กลุ่มนิ้วจอยเดินจะค้างนานเลยไม่นับ)
        if g.fired then return end   -- กลุ่มนี้สั่งเปิด/ปิดไปแล้วตอนแตะลง
        if g.n ~= REQUIRED_FINGERS or (now - g.start) > MAX_HOLD then
            if g.n >= 2 then tapCount = 0 end
            return
        end
        if now - lastTap > TAP_GAP then tapCount = 0 end
        lastTap = now
        tapCount += 1
        if tapCount >= REQUIRED_TAPS then
            tapCount = 0
            toggleUI()
        end
    end

    local function release(input)
        local g = touchGroup[input]
        if not g then return end
        touchGroup[input] = nil
        g.alive -= 1
        if g.alive <= 0 then finishGroup(g) end
    end

    connect(UserInputService.InputBegan, function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch then return end
        local now = os.clock()

        -- เก็บกวาดนิ้วที่จบไปแล้วแต่ไม่ได้ยิงอีเวนต์ (กันค้าง)
        for t in pairs(touchGroup) do
            if t.UserInputState == Enum.UserInputState.End
                or t.UserInputState == Enum.UserInputState.Cancel then
                release(t)
            end
        end

        -- หากลุ่มที่ยังอยู่ในช่วง "ลงจอพร้อมกัน" ถ้าไม่มีก็เริ่มกลุ่มใหม่
        local g
        for _, x in ipairs(groups) do
            if now - x.start <= SIMUL_WINDOW then g = x break end
        end
        if not g then
            g = { start = now, n = 0, alive = 0 }
            table.insert(groups, g)
        end
        g.n += 1
        g.alive += 1
        touchGroup[input] = g

        -- แตะครั้งที่ 2: พอนิ้วที่ 3 แตะลงจอก็สลับ UI เลย ไม่ต้องรอยกนิ้ว
        if g.n == REQUIRED_FINGERS and not g.fired
            and tapCount == REQUIRED_TAPS - 1 and (now - lastTap) <= TAP_GAP then
            g.fired = true
            tapCount = 0
            toggleUI()
        end
    end)

    connect(UserInputService.InputEnded, function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch then return end
        release(input)
    end)
end

--------------------------------------------------
-- เก็บกวาดเมื่อรันซ้ำ
--------------------------------------------------
local function cleanup()
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    pcall(function() ScreenGui:Destroy() end)
    pcall(function() CursorGui:Destroy() end)
    pcall(AFRestore)
    UserInputService.MouseIconEnabled = true
end
if getgenv then getgenv().LiquidGlassCleanup = cleanup end

return { Window = Main, Pages = pages, Toggle = toggleUI, ShowPage = showPage }
