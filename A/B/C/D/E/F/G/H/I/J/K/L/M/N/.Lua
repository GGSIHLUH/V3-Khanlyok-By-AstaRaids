-- AstaUI V3 • wipe 4 garis, morph tombol OPEN, bar zoom, tekstur stud, ripple
local Players, UIS, TS, RS, Stats = game:GetService("Players"), game:GetService("UserInputService"),
    game:GetService("TweenService"), game:GetService("RunService"), game:GetService("Stats")
local LP = Players.LocalPlayer

local Library = {}
Library.__index = Library

---------------- FINDER (gabungan)
local Finder = (function()
-- AstaFinder • daftar item + icon + tombol. Bisa berdiri sendiri atau ditempel di UI apa pun.
local Players, UIS, TS = game:GetService("Players"), game:GetService("UserInputService"), game:GetService("TweenService")
local Finder = {}

local hex, WHITE = Color3.fromHex, Color3.new(1,1,1)
local RARITY = {
    Common=hex("#B8C0CC"), Uncommon=hex("#6FE08A"), Rare=hex("#5CB6FF"), Epic=hex("#B98BFF"),
    Legendary=hex("#FFC65C"), Mythic=hex("#FF6B81"), Divine=hex("#A8D8FF"),
}
local RANK = {Common=1, Uncommon=2, Rare=3, Epic=4, Legendary=5, Mythic=6, Divine=7}

local function new(class, props, kids)
    local o = Instance.new(class)
    if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
    if o:IsA("GuiButton") then o.AutoButtonColor = false end
    for k, v in pairs(props or {}) do if k ~= "Parent" then o[k] = v end end
    for _, c in ipairs(kids or {}) do c.Parent = o end
    if props and props.Parent then o.Parent = props.Parent end
    return o
end
local function round(r) return new("UICorner", {CornerRadius=UDim.new(0,r)}) end
local function tween(o, p, t, s) TS:Create(o, TweenInfo.new(t or .25, s or Enum.EasingStyle.Quint), p):Play() end
local function press(i)
    return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
local function label(parent, text, size, color, pos, sz)
    return new("TextLabel", {BackgroundTransparency=1, Text=text, TextSize=size, TextColor3=color or WHITE,
        Font=Enum.Font.GothamBold, TextXAlignment=Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd, Position=pos, Size=sz, Parent=parent})
end
local function button(parent, text, pos, sz, color, fn)
    local b = new("TextButton", {Text=text, TextSize=12, Font=Enum.Font.GothamBold, TextColor3=WHITE,
        BackgroundColor3=color, Position=pos, Size=sz, Parent=parent}, {round(8)})
    local sc = new("UIScale", {Parent=b})
    b.InputBegan:Connect(function(i) if press(i) then tween(sc, {Scale=.93}, .08) end end)
    b.InputEnded:Connect(function() tween(sc, {Scale=1}, .3, Enum.EasingStyle.Back) end)
    if fn then b.Activated:Connect(fn) end
    return b
end

--[[ cfg: Title, ButtonText, Accent, Callback(item), OnRefresh()
     item: { Name, Rarity, Icon (id), Weight, Value, Tag } ]]
function Finder.new(cfg)
    cfg = cfg or {}
    local self = {items={}, favs={}, conns={}}
    local accent = cfg.Accent or hex("#43D69A")
    local bg, card = hex("#0E0E14"), hex("#181824")
    local query, filter, byValue = "", "Semua", true

    local parent = gethui and gethui()
    if not parent then
        local ok, core = pcall(function() return game:GetService("CoreGui") end)
        parent = ok and core or Players.LocalPlayer:WaitForChild("PlayerGui")
    end
    local gui = new("ScreenGui", {Name="AstaFinder", ResetOnSpawn=false, DisplayOrder=1001, Parent=parent})

    local win = new("Frame", {BackgroundColor3=bg, AnchorPoint=Vector2.new(.5,.5), Position=UDim2.fromScale(.5,.5),
        Size=UDim2.fromOffset(340,330), Active=true, ClipsDescendants=true, Parent=gui},
        {round(16), new("UIStroke", {Color=WHITE, Transparency=.88})})
    local winScale = new("UIScale", {Scale=.6, Parent=win})
    tween(winScale, {Scale=1}, .45, Enum.EasingStyle.Back)
    local head = new("Frame", {BackgroundTransparency=1, Size=UDim2.new(1,0,0,38), Active=true, Parent=win})
    local title = label(head, cfg.Title or "Finder", 14, WHITE, UDim2.fromOffset(14,0), UDim2.new(1,-90,1,0))

    -- isi (dipindah saat ditempel / dilepas)
    local body = new("Frame", {BackgroundColor3=bg, Position=UDim2.fromOffset(0,38), Size=UDim2.new(1,0,1,-38),
        Parent=win}, {round(16)})
    local search = new("TextBox", {BackgroundColor3=card, Position=UDim2.fromOffset(8,4), Size=UDim2.new(1,-126,0,30),
        Text="", PlaceholderText="Cari nama / tag...", TextSize=12, TextColor3=WHITE, Font=Enum.Font.GothamMedium,
        ClearTextOnFocus=false, Parent=body}, {round(9)})
    local chips = new("ScrollingFrame", {BackgroundTransparency=1, Position=UDim2.fromOffset(8,40),
        Size=UDim2.new(1,-16,0,26), ScrollBarThickness=0, CanvasSize=UDim2.fromOffset(9*78,0),
        ScrollingDirection=Enum.ScrollingDirection.X, Parent=body},
        {new("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, Padding=UDim.new(0,6),
            SortOrder=Enum.SortOrder.LayoutOrder})})
    local scroll = new("ScrollingFrame", {BackgroundTransparency=1, Position=UDim2.fromOffset(8,72),
        Size=UDim2.new(1,-16,1,-94), CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y,
        ScrollBarThickness=3, Parent=body},
        {new("UIGridLayout", {CellSize=UDim2.new(.5,-6,0,178), CellPadding=UDim2.fromOffset(8,8),
            SortOrder=Enum.SortOrder.LayoutOrder})})
    local count = label(body, "", 10, hex("#8E8EA0"), UDim2.new(0,10,1,-20), UDim2.new(1,-20,0,16))

    local function render()
        for _, o in ipairs(scroll:GetChildren()) do
            if o:IsA("GuiObject") then o:Destroy() end
        end
        local shown = {}
        for _, it in ipairs(self.items) do
            local text = string.lower((it.Name or "") .. " " .. (it.Tag or ""))
            local okFilter = filter == "Semua" or (filter == "Favorit" and self.favs[it.Name]) or it.Rarity == filter
            if okFilter and text:find(query, 1, true) then table.insert(shown, it) end
        end
        table.sort(shown, function(a, b)
            local x = byValue and (a.Value or 0) or (RANK[a.Rarity] or 0)
            local y = byValue and (b.Value or 0) or (RANK[b.Rarity] or 0)
            if x == y then return (a.Name or "") < (b.Name or "") end
            return x > y
        end)
        for n, it in ipairs(shown) do
            local color = RARITY[it.Rarity] or accent
            local c = new("Frame", {BackgroundColor3=card, LayoutOrder=n, Parent=scroll},
                {round(12), new("UIStroke", {Color=color, Transparency=.75}),
                new("UIGradient", {Rotation=90, Color=ColorSequence.new(WHITE, hex("#C4C4D4"))})})
            local sc = new("UIScale", {Scale=.75, Parent=c})
            task.delay(math.min(n, 8)*.035, function() tween(sc, {Scale=1}, .35, Enum.EasingStyle.Back) end)
            new("ImageLabel", {BackgroundTransparency=1, AnchorPoint=Vector2.new(.5,0), Position=UDim2.new(.5,0,0,6),
                Size=UDim2.fromOffset(64,64), ScaleType=Enum.ScaleType.Fit, Parent=c,
                Image=it.Icon and ("rbxthumb://type=Asset&id=" .. it.Icon .. "&w=150&h=150") or ""})
            label(c, it.Name or "?", 12, WHITE, UDim2.fromOffset(9,74), UDim2.new(1,-18,0,16))
            label(c, it.Rarity or "", 10, color, UDim2.fromOffset(9,91), UDim2.new(1,-18,0,13))
            label(c, it.Weight or "", 10, hex("#B9B9C9"), UDim2.fromOffset(9,106), UDim2.new(.45,0,0,14))
            local v = label(c, it.Value and ("$" .. (it.ValueText or tostring(it.Value))) or "", 10, accent,
                UDim2.new(.45,0,0,106), UDim2.new(.55,-9,0,14))
            v.TextXAlignment = Enum.TextXAlignment.Right
            label(c, it.Tag or "", 10, hex("#B9B9C9"), UDim2.fromOffset(9,122), UDim2.new(1,-18,0,14))
            button(c, cfg.ButtonText or "Pilih", UDim2.new(0,7,1,-36), UDim2.new(1,-14,0,29), accent, function()
                if cfg.Callback then task.spawn(cfg.Callback, it) end
            end)
            local star
            star = button(c, self.favs[it.Name] and "★" or "☆", UDim2.new(1,-28,0,6), UDim2.fromOffset(22,22), bg, function()
                self.favs[it.Name] = not self.favs[it.Name] or nil
                if filter == "Favorit" then render() else star.Text = self.favs[it.Name] and "★" or "☆" end
            end)
        end
        count.Text = #shown .. " dari " .. #self.items .. " item"
    end

    local chipList = {}
    for n, name in ipairs({"Semua","Favorit","Common","Uncommon","Rare","Epic","Legendary","Mythic","Divine"}) do
        local b
        b = button(chips, name, UDim2.new(), UDim2.fromOffset(72,26), name == "Semua" and accent or card, function()
            filter = name
            for k, other in pairs(chipList) do tween(other, {BackgroundColor3 = k == name and accent or card}) end
            render()
        end)
        b.LayoutOrder, b.TextSize, chipList[name] = n, 10, b
    end
    local sortBtn
    sortBtn = button(body, "Harga", UDim2.new(1,-112,0,4), UDim2.fromOffset(62,30), card, function()
        byValue = not byValue
        sortBtn.Text = byValue and "Harga" or "Rarity"
        render()
    end)
    button(body, "↻", UDim2.new(1,-44,0,4), UDim2.fromOffset(36,30), card, function()
        if cfg.OnRefresh then self:Set(cfg.OnRefresh() or self.items) else render() end
    end)
    search:GetPropertyChangedSignal("Text"):Connect(function() query = search.Text:lower() render() end)

    -- geser
    local drag, start, origin
    head.InputBegan:Connect(function(i)
        if press(i) then drag, start, origin = i, i.Position, win.Position end
    end)
    table.insert(self.conns, UIS.InputChanged:Connect(function(i)
        if drag and (i == drag or i.UserInputType == Enum.UserInputType.MouseMovement) then
            local d = i.Position - start
            win.Position = UDim2.new(origin.X.Scale, origin.X.Offset+d.X, origin.Y.Scale, origin.Y.Offset+d.Y)
        end
    end))
    table.insert(self.conns, UIS.InputEnded:Connect(function(i)
        if drag and (i == drag or i.UserInputType == drag.UserInputType) then drag = nil end
    end))

    local small = false
    button(head, "−", UDim2.new(1,-66,0,7), UDim2.fromOffset(26,24), card, function()
        small = not small
        tween(win, {Size=UDim2.fromOffset(340, small and 38 or 330)}, .35)
    end)
    button(head, "×", UDim2.new(1,-34,0,7), UDim2.fromOffset(26,24), card, function() self:Hide() end)

    local host, undockBtn
    function self:Set(items) self.items = items or {} render() end
    function self:Add(item) table.insert(self.items, item) render() end
    function self:Remove(name)
        for i = #self.items, 1, -1 do
            if self.items[i].Name == name then table.remove(self.items, i) end
        end
        render()
    end
    function self:Show() win.Visible = true winScale.Scale = .7 tween(winScale, {Scale=1}, .4, Enum.EasingStyle.Back) end
    function self:Hide() win.Visible = false end
    -- tempel ke frame/tab UI apa pun
    function self:Dock(frame)
        host = frame
        body.Parent, body.Position, body.Size = frame, UDim2.new(), UDim2.fromScale(1,1)
        win.Visible = false
        if not undockBtn then
            undockBtn = button(body, "Lepas ↗", UDim2.new(1,-74,1,-22), UDim2.fromOffset(66,19), card, function()
                if body.Parent == win then self:Dock(host) else self:Undock() end
            end)
            undockBtn.TextSize = 10
        end
        undockBtn.Text = "Lepas ↗"
    end
    function self:Undock()
        body.Parent, body.Position, body.Size = win, UDim2.fromOffset(0,38), UDim2.new(1,0,1,-38)
        if undockBtn then undockBtn.Text = "Tempel ↙" end
        self:Show()
    end
    function self:Destroy()
        for _, c in ipairs(self.conns) do c:Disconnect() end
        body:Destroy()
        gui:Destroy()
    end

    render()
    return self
end

return Finder
end)()
Library.Finder = Finder

local function thumb(id) return "rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420" end
local ICON, BACK, AD = thumb(87697428137107), thumb(129396294138527), thumb(137143649537671)

local IDS = {
    home=10723407389, settings=10734950309, search=10734943674, minus=10734896206,
    ["maximize-2"]=10734886496, x=10747384394, list=10723433811, ["layout-grid"]=10723424838,
    terminal=10734982144, ["sliders-horizontal"]=10734963191, check=10709790644, info=10723415903,
    user=10747373176, palette=10734910430, bell=10709775704, swords=10734975692, eye=10723346959,
    ["gamepad-2"]=10723395215, ["message-circle"]=10734888000, star=10734966248, link=10723426722,
}
local loaded
local function icon(v)
    if not v then return "" end
    if type(v) == "number" then return thumb(v) end
    if v:find("rbx") == 1 then return v end
    if not IDS[v] and not loaded then
        loaded = true
        pcall(function()
            local src = game:HttpGet("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/src/Icons.lua")
            for k, id in pairs(loadstring(src)().assets) do IDS[k:gsub("^lucide%-", "")] = id:match("%d+") end
        end)
    end
    return "rbxassetid://" .. (IDS[v] or IDS.star)
end

local hex, WHITE, BLACK = Color3.fromHex, Color3.new(1,1,1), Color3.new(0,0,0)
local THEMES = {
    Asta   = {hex("#0F1722"), hex("#A8D8FF")}, Pink = {hex("#12111B"), hex("#FF92B8")},
    Purple = {hex("#171329"), hex("#BF97FF")}, Blue = {hex("#0C1727"), hex("#77BEFF")},
    Jade   = {hex("#0C1A18"), hex("#5FE3C0")}, Orange = {hex("#201613"), hex("#FFAF7D")},
}
local ORDER = {"Asta","Pink","Purple","Blue","Jade","Orange"}
local function palette(t)
    return {bg=t[1], accent=t[2], card=t[1]:Lerp(t[2], 0.08), sel=t[1]:Lerp(t[2], 0.28),
        text=WHITE, sub=hex("#B9B8C6")}
end

local function new(class, props, kids)
    local o = Instance.new(class)
    if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
    if o:IsA("GuiButton") then o.AutoButtonColor = false end
    for k, v in pairs(props or {}) do if k ~= "Parent" then o[k] = v end end
    for _, c in ipairs(kids or {}) do c.Parent = o end
    if props and props.Parent then o.Parent = props.Parent end
    return o
end
local function round(r) return new("UICorner", {CornerRadius=UDim.new(0, r)}) end
local function list(g, dir)
    return new("UIListLayout", {Padding=UDim.new(0,g), SortOrder=Enum.SortOrder.LayoutOrder,
        FillDirection=dir or Enum.FillDirection.Vertical})
end
local function press(i)
    return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
local function run(f, ...) if f then task.spawn(f, ...) end end
local function ripple(lib, b)
    b.ClipsDescendants = true
    local sc = new("UIScale", {Parent=b})
    b.InputBegan:Connect(function(i)
        if not press(i) then return end
        lib:tween(sc, {Scale=0.965}, 0.09)
        local x, y = i.Position.X - b.AbsolutePosition.X, i.Position.Y - b.AbsolutePosition.Y
        local c = new("Frame", {AnchorPoint=Vector2.new(.5,.5), Position=UDim2.fromOffset(x,y),
            Size=UDim2.fromOffset(0,0), BackgroundTransparency=0.75, ZIndex=8, Parent=b}, {round(999)})
        lib:paint(c, "BackgroundColor3", "accent")
        lib:tween(c, {Size=UDim2.fromOffset(520,520), BackgroundTransparency=1}, 0.6)
        task.delay(0.62, function() c:Destroy() end)
    end)
    local function up() lib:tween(sc, {Scale=1}, 0.35, Enum.EasingStyle.Back) end
    b.InputEnded:Connect(up)
    b.MouseLeave:Connect(up)
end

function Library.new()
    local self = setmetatable({finders={}, bind={}, conns={}, theme="Asta", pal=palette(THEMES.Asta),
        wipeOn=true, notifs=true, corner="Kanan atas"}, Library)
    local parent = gethui and gethui()
    if not parent then
        local ok, core = pcall(function() return game:GetService("CoreGui") end)
        parent = ok and core or LP:WaitForChild("PlayerGui")
    end
    local old = parent:FindFirstChild("AstaUI3")
    if old then old:Destroy() end
    self.gui = new("ScreenGui", {Name="AstaUI3", ResetOnSpawn=false, IgnoreGuiInset=true,
        DisplayOrder=999, ZIndexBehavior=Enum.ZIndexBehavior.Sibling, Parent=parent})
    self.toasts = new("Frame", {BackgroundTransparency=1, Size=UDim2.new(0,285,1,-100), ZIndex=60,
        Parent=self.gui}, {list(8)})
    self:SetNotifyPosition(self.corner)
    table.insert(self.conns, UIS.InputChanged:Connect(function(i)
        local d = self.drag
        if d and (i == d.input or i.UserInputType == Enum.UserInputType.MouseMovement) then
            d.move(i.Position - d.start, i.Position)
        end
    end))
    table.insert(self.conns, UIS.InputEnded:Connect(function(i)
        local d = self.drag
        if d and (i == d.input or i.UserInputType == d.input.UserInputType) then
            self.drag = nil
            if d.stop then d.stop(i.Position - d.start) end
        end
    end))
    return self
end

function Library:startDrag(i, move, stop) self.drag = {input=i, start=i.Position, move=move, stop=stop} end
function Library:tween(o, p, t, s, d)
    local tw = TS:Create(o, TweenInfo.new(t or 0.3, s or Enum.EasingStyle.Quint, d or Enum.EasingDirection.Out), p)
    tw:Play()
    return tw
end
function Library:paint(o, prop, key)
    if not self.bind[o] then
        self.bind[o] = {}
        o.Destroying:Connect(function() self.bind[o] = nil end)
    end
    self.bind[o][prop] = key
    o[prop] = self.pal[key]
    return o
end
function Library:SetColors(bg, accent)
    self.pal = palette({bg, accent})
    for o, props in pairs(self.bind) do
        local goal = {}
        for p, k in pairs(props) do goal[p] = self.pal[k] end
        self:tween(o, goal, 0.45)
    end
end
function Library:SetTheme(name)
    if not THEMES[name] then return end
    self.theme = name
    self:SetColors(THEMES[name][1], THEMES[name][2])
end
function Library:Unload()
    for _, f in ipairs(self.finders) do f:Destroy() end
    for _, c in ipairs(self.conns) do c:Disconnect() end
    self.gui:Destroy()
end

function Library:text(parent, str, size, key, props)
    local l = new("TextLabel", {BackgroundTransparency=1, Text=str or "", TextSize=size,
        Font=Enum.Font.GothamBold, TextXAlignment=Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd, Size=UDim2.new(1,0,0,size+5), Parent=parent})
    for k, v in pairs(props or {}) do l[k] = v end
    return self:paint(l, "TextColor3", key or "text")
end
function Library:image(parent, name, size, key, props)
    local i = new("ImageLabel", {BackgroundTransparency=1, Image=icon(name),
        Size=UDim2.fromOffset(size,size), Parent=parent})
    for k, v in pairs(props or {}) do i[k] = v end
    if key then self:paint(i, "ImageColor3", key) end
    return i
end
-- permukaan kaca
function Library:glass(o, radius, key, alpha)
    round(radius).Parent = o
    self:paint(o, "BackgroundColor3", key or "card")
    o.BackgroundTransparency = alpha or 0.2
    new("UIStroke", {Color=WHITE, Transparency=0.88, ApplyStrokeMode=Enum.ApplyStrokeMode.Border, Parent=o})
    return o
end
function Library:circle(parent, name, size, fn, props)
    local b = new("TextButton", {Text="", Size=UDim2.fromOffset(size,size), Parent=parent})
    for k, v in pairs(props or {}) do b[k] = v end
    self:glass(b, size//2)
    self:image(b, name, size//2, "text", {AnchorPoint=Vector2.new(.5,.5), Position=UDim2.fromScale(.5,.5)})
    b.Activated:Connect(function() run(fn) end)
    return b
end

function Library:SetNotifyPosition(p)
    self.corner = p
    local right, top = p:find("Kanan") ~= nil, p:find("atas") ~= nil
    self.toasts.AnchorPoint = Vector2.new(right and 1 or 0, top and 0 or 1)
    self.toasts.Position = UDim2.new(right and 1 or 0, right and -12 or 12, top and 0 or 1, top and 60 or -12)
    self.toasts.UIListLayout.VerticalAlignment = top and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom
end
function Library:Notify(c)
    if not self.notifs then return end
    local wrap = new("Frame", {BackgroundTransparency=1, Size=UDim2.new(1,0,0,72), Parent=self.toasts})
    local side = self.corner:find("Kanan") and 1 or -1
    local box = new("Frame", {Size=UDim2.fromScale(1,1), Position=UDim2.fromScale(side*1.2,0), Parent=wrap})
    self:glass(box, 16, "bg", 0.04)
    local dot = new("Frame", {Position=UDim2.fromOffset(12,16), Size=UDim2.fromOffset(32,32), Parent=box}, {round(16)})
    self:paint(dot, "BackgroundColor3", "accent")
    local pop = new("UIScale", {Scale=0, Parent=dot})
    self:image(dot, "check", 18, "bg", {Position=UDim2.fromOffset(7,7)})
    self:text(box, c.Title or "Info", 13, "text", {Position=UDim2.fromOffset(54,13), Size=UDim2.new(1,-90,0,18)})
    self:text(box, c.Description or "", 11, "sub", {Position=UDim2.fromOffset(54,32), Size=UDim2.new(1,-66,0,16)})
    local bar = new("Frame", {Position=UDim2.new(0,12,1,-10), Size=UDim2.new(1,-24,0,3), Parent=box}, {round(2)})
    self:paint(bar, "BackgroundColor3", "accent")
    local dur, gone = c.Duration or 4, false
    local function close()
        if gone or not wrap.Parent then return end
        gone = true
        self:tween(box, {Position=UDim2.fromScale(side*1.3,0)}, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In)
        task.delay(0.32, function() wrap:Destroy() end)
    end
    local x = new("TextButton", {Text="×", TextSize=18, BackgroundTransparency=1, Font=Enum.Font.Gotham,
        Position=UDim2.new(1,-32,0,6), Size=UDim2.fromOffset(24,24), Parent=box})
    self:paint(x, "TextColor3", "text")
    x.Activated:Connect(close)
    self:tween(box, {Position=UDim2.new()}, 0.55, Enum.EasingStyle.Back)
    self:tween(pop, {Scale=1}, 0.6, Enum.EasingStyle.Back)
    self:tween(bar, {Size=UDim2.fromOffset(0,3)}, dur, Enum.EasingStyle.Linear)
    task.delay(dur, close)
end

local function viewport()
    local cam = workspace.CurrentCamera
    return cam and cam.ViewportSize or Vector2.new(1280,720)
end
local function fit(w, h)
    local v = viewport()
    return math.min(1, (v.X-24)/w, (v.Y-60)/h)
end

---------------------------------------------------------------- MOBIL 3D
function Library.CarViewport(lib, parent, modelId)
    local vf = Instance.new("ViewportFrame")
    vf.BackgroundTransparency, vf.BorderSizePixel, vf.Active = 1, 0, true
    vf.Ambient, vf.LightColor = Color3.fromRGB(170,170,190), Color3.new(1,1,1)
    vf.LightDirection = Vector3.new(-1,-2,-1)
    vf.Parent = parent
    local cam = Instance.new("Camera")
    cam.FieldOfView = 30
    cam.Parent = vf
    vf.CurrentCamera = cam

    local model, center, dist
    if modelId then
        pcall(function()
            model = game:GetObjects("rbxassetid://" .. modelId)[1]
            model.Parent = vf
            local cf, size = model:GetBoundingBox()
            center, dist = cf.Position, size.Magnitude * 1.6
        end)
        if not center and model then model:Destroy() model = nil end
    end
    if not center then
        local blue, dark = Color3.fromRGB(20,95,255), Color3.fromRGB(18,20,30)
        local function part(class, size, cf, color, material)
            local p = Instance.new(class)
            p.Anchored, p.Size, p.CFrame, p.Color = true, size, cf, color
            p.Material = material or Enum.Material.SmoothPlastic
            p.Parent = vf
            return p
        end
        local turn = CFrame.Angles(0, math.pi, 0)
        part("Part", Vector3.new(6.4,1.1,12), CFrame.new(0,1.5,0), blue)
        part("WedgePart", Vector3.new(6.4,0.8,4), CFrame.new(0,2.45,-4), blue)
        part("WedgePart", Vector3.new(5.2,1.5,2.8), CFrame.new(0,2.8,-0.8), dark, Enum.Material.Glass)
        part("Part", Vector3.new(5.2,1.5,2), CFrame.new(0,2.8,1.6), blue)
        part("WedgePart", Vector3.new(5.2,1.5,2.6), CFrame.new(0,2.8,3.9) * turn, blue)
        part("Part", Vector3.new(6.8,0.35,12.4), CFrame.new(0,0.85,0), dark)
        part("Part", Vector3.new(6.6,0.25,1.1), CFrame.new(0,2.9,5.6), dark)
        for _, x in ipairs({-1,1}) do
            part("Part", Vector3.new(1.5,0.3,0.2), CFrame.new(x*2.2,1.7,-6.05), Color3.new(1,1,1), Enum.Material.Neon)
            part("Part", Vector3.new(1.8,0.3,0.2), CFrame.new(x*2,1.7,6.05), Color3.fromRGB(255,40,60), Enum.Material.Neon)
            part("Part", Vector3.new(0.3,0.8,0.3), CFrame.new(x*2.4,2.4,5.6), dark)
            for _, z in ipairs({-4,4}) do
                local w = part("Part", Vector3.new(1.3,2.7,2.7), CFrame.new(x*3.25,1.35,z), dark)
                w.Shape = Enum.PartType.Cylinder
                local rim = part("Part", Vector3.new(1.4,1.5,1.5), CFrame.new(x*3.28,1.35,z),
                    Color3.fromRGB(200,210,225), Enum.Material.Metal)
                rim.Shape = Enum.PartType.Cylinder
            end
        end
        center, dist = Vector3.new(0,1.6,0), 30
    end

    local yaw, pitch, held, touched = math.rad(130), math.rad(16), false, 0
    local function look()
        local flat = math.cos(pitch) * dist
        cam.CFrame = CFrame.lookAt(center + Vector3.new(math.sin(yaw)*flat, math.sin(pitch)*dist,
            math.cos(yaw)*flat), center)
    end
    look()
    vf.InputBegan:Connect(function(i)
        if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        local y0, p0 = yaw, pitch
        held = true
        lib:startDrag(i, function(d)
            yaw = y0 - d.X * 0.012
            pitch = math.clamp(p0 + d.Y * 0.006, 0.03, 1.1)
            look()
        end, function() held, touched = false, os.clock() end)
    end)
    table.insert(lib.conns, game:GetService("RunService").RenderStepped:Connect(function(dt)
        if not held and vf.Visible and os.clock() - touched > 2 then
            yaw += (dt or 0.016) * 0.4
            look()
        end
    end))
    return vf
end

---------------------------------------------------------------- KEY SYSTEM
function Library:CreateKeySystem(cfg)
    local lib = self
    lib:SetTheme(cfg.Theme or "Asta")
    local f = new("Frame", {AnchorPoint=Vector2.new(.5,.5), Position=UDim2.fromScale(.5,.5),
        Size=UDim2.fromOffset(330,210), Parent=lib.gui})
    lib:glass(f, 20, "bg", 0.05)
    local sc = new("UIScale", {Scale=0.6, Parent=f})
    lib:tween(sc, {Scale=fit(330,210)}, 0.5, Enum.EasingStyle.Back)
    lib:image(f, ICON, 44, nil, {Position=UDim2.fromOffset(18,16)})
    lib:text(f, cfg.Title or "Key System", 17, "text", {Position=UDim2.fromOffset(72,20), Size=UDim2.new(1,-84,0,20)})
    lib:text(f, "Masukkan key kamu", 11, "sub", {Position=UDim2.fromOffset(72,42), Size=UDim2.new(1,-84,0,16)})
    local box = new("TextBox", {Position=UDim2.fromOffset(18,74), Size=UDim2.new(1,-36,0,36), Text="",
        PlaceholderText="Key...", ClearTextOnFocus=false, TextSize=13, Font=Enum.Font.GothamMedium, Parent=f})
    lib:glass(box, 12)
    lib:paint(box, "TextColor3", "text")
    local row = new("Frame", {BackgroundTransparency=1, Position=UDim2.fromOffset(18,118),
        Size=UDim2.new(1,-36,0,30), Parent=f}, {list(8, Enum.FillDirection.Horizontal)})
    local KS = {}
    local function pill(parent, label, size, key, alpha, fn)
        local b = new("TextButton", {Text=label, Size=size, TextSize=12, Font=Enum.Font.GothamBold, Parent=parent})
        lib:glass(b, 12, key, alpha)
        lib:paint(b, "TextColor3", key == "accent" and "bg" or "text")
        b.Activated:Connect(function() run(fn) end)
        return b
    end
    function KS:CreateSocialButton(c)
        local b = pill(row, c.Type or "Link", UDim2.fromOffset(94,30), "card", 0.2, function()
            if setclipboard then setclipboard(c.Link or "") end
            lib:Notify({Title="Link "..(c.Type or ""), Description=c.Link})
        end)
        b.LayoutOrder = c.Order or 1
    end
    function KS:CreateButton(c)
        pill(f, c.Description or "Verify", UDim2.new(1,-36,0,38), "accent", 0, c.Callback).Position = UDim2.fromOffset(18,158)
    end
    function KS:GetText() return (box.Text:gsub("%s", "")) end
    function KS:Notify(c) lib:Notify(c) end
    function KS:Destroy() f:Destroy() end
    return KS
end

---------------------------------------------------------------- WINDOW
function Library:CreateWindow(cfg)
    local lib = self
    lib:SetTheme(cfg.Theme or "Asta")
    local W, H = cfg.Size and cfg.Size.X or 600, cfg.Size and cfg.Size.Y or 350
    local Window, tabs = {}, {}
    local current, pos, maxed, open = nil, 1, false, true
    local zoom = 1
    local function S(w, h) return fit(w or W, h or H) * zoom end

    local shell = new("Frame", {AnchorPoint=Vector2.new(.5,.5), Position=UDim2.fromScale(.5,.5),
        Size=UDim2.fromOffset(W,H), ClipsDescendants=true, Active=true, Parent=lib.gui})
    lib:glass(shell, 18, "bg", 0.04)
    shell.UIStroke.Transparency = 0.6
    lib:paint(shell.UIStroke, "Color", "accent")
    local scale = new("UIScale", {Scale=0, Parent=shell})
    local art = new("ImageLabel", {BackgroundTransparency=1, Size=UDim2.fromScale(1,1), ScaleType=Enum.ScaleType.Crop,
        Image=cfg.Background and icon(cfg.Background) or BACK, ImageTransparency=0.45, Parent=shell}, {round(18)})

    local tex = new("Frame", {BackgroundTransparency=1, ClipsDescendants=true, Position=UDim2.fromOffset(10,10),
        Size=UDim2.new(1,-20,1,-20), Parent=shell})
    for x = 0, 27 do
        for y = 0, 17 do
            local st = new("Frame", {Position=UDim2.fromOffset(x*34+7, y*34+7), Size=UDim2.fromOffset(19,19),
                BackgroundTransparency=0.9, Parent=tex}, {round(10), new("UIGradient", {Rotation=90,
                Color=ColorSequence.new(WHITE, hex("#303040"))})})
            lib:paint(st, "BackgroundColor3", "accent")
        end
    end
    local function layer(z, parent)
        return new("Frame", {BackgroundTransparency=1, Size=UDim2.fromScale(1,1), ZIndex=z, Parent=parent or shell})
    end
    local home, pageRoot, head, over = layer(2), layer(3), layer(5), layer(10)
    pageRoot.Visible = false

    ------------------------------------------------ HOME
    local marquee = lib:text(home, "", 34, "accent", {Position=UDim2.fromOffset(0,70), Size=UDim2.fromOffset(2400,40),
        TextTransparency=0.82, TextTruncate=Enum.TextTruncate.None, Font=Enum.Font.GothamBlack})
    local brand = new("Frame", {BackgroundTransparency=1, Position=UDim2.fromOffset(14,10),
        Size=UDim2.fromOffset(220,60), Parent=home})
    lib:image(brand, ICON, 26, nil, {}).Parent = brand
    lib:text(brand, cfg.Title or "AstaRaids", 13, "text", {Position=UDim2.fromOffset(34,4), Size=UDim2.fromOffset(180,18)})
    lib:text(brand, LP.DisplayName, 11, "text", {Position=UDim2.fromOffset(2,32), Size=UDim2.fromOffset(200,14)})
    lib:text(brand, "@"..LP.Name, 9, "sub", {Position=UDim2.fromOffset(2,46), Size=UDim2.fromOffset(200,12)})
    lib:text(home, cfg.GameTitle or "AstaRaids Hub", 18, "text", {Position=UDim2.new(0,16,1,-90), Size=UDim2.new(.5,0,0,22)})
    lib:text(home, cfg.Description or cfg.Subtitle or "", 10, "sub", {Position=UDim2.new(0,16,1,-66), Size=UDim2.new(.5,0,0,14)})
    local links = new("Frame", {BackgroundTransparency=1, Position=UDim2.new(0,16,1,-44), Size=UDim2.new(.55,0,0,28),
        Parent=home}, {list(8, Enum.FillDirection.Horizontal)})
    for _, l in ipairs(cfg.Links or {{Name="Discord", Url="https://discord.gg/example"}}) do
        local b = new("TextButton", {Text=l.Name, Size=UDim2.fromOffset(78,28), TextSize=11,
            Font=Enum.Font.GothamBold, Parent=links})
        lib:glass(b, 14, "bg", 0.25)
        lib:paint(b, "TextColor3", "text")
        b.Activated:Connect(function()
            if setclipboard then setclipboard(l.Url) end
            lib:Notify({Title=l.Name.." disalin", Description=l.Url})
        end)
    end

    -- mobil 3D (geser untuk memutar)
    if cfg.Car ~= false then
        local car = Library.CarViewport(lib, home, cfg.CarModel)
        car.Position, car.Size = UDim2.fromOffset(8,72), UDim2.new(1,-292,1,-166)
    end

    -- roda menu
    local wheel = new("TextButton", {Text="", BackgroundTransparency=1, Position=UDim2.new(1,-270,0,46),
        Size=UDim2.new(0,270,1,-46), ClipsDescendants=true, Parent=home})
    for i = -10, 10 do -- garis busur
        local tick = new("Frame", {BackgroundTransparency=0.75, AnchorPoint=Vector2.new(0,.5), Rotation=-i*3,
            Position=UDim2.new(0, 30 + i*i*0.8, .5, i*16), Size=UDim2.fromOffset(i%5 == 0 and 12 or 7, 1), Parent=wheel})
        lib:paint(tick, "BackgroundColor3", "text")
    end
    local dot = new("Frame", {AnchorPoint=Vector2.new(.5,.5), Position=UDim2.new(0,30,.5,0),
        Size=UDim2.fromOffset(9,9), Parent=wheel}, {round(9)})
    lib:paint(dot, "BackgroundColor3", "accent")

    local openPage
    local function drawWheel(t)
        for i, tab in ipairs(tabs) do
            local d = i - pos
            local a = math.abs(d)
            local near = math.max(0, 1 - a)
            tab.wheel.Visible = a < 3.2
            lib:tween(tab.wheel, {Position=UDim2.new(0, 46 + d*d*9, .5, d*52),
                Size=UDim2.fromOffset(150 + near*45, 36 + near*10)}, t or 0.35)
            lib:tween(tab.wheel, {BackgroundTransparency = near > .5 and 0.25 or 0.7}, t or 0.35)
            local fade = math.clamp(a*0.3, 0, 0.85)
            tab.wTitle.TextTransparency, tab.wIcon.ImageTransparency = fade, fade
            tab.wSub.Visible = near > .5
            tab.wTitle.Position = UDim2.fromOffset(52, near > .5 and 7 or 9)
        end
        local cur = tabs[math.clamp(math.floor(pos+.5), 1, math.max(#tabs,1))]
        if cur then marquee.Text = string.rep(cur.title:upper().."   ", 8) end
    end
    local function snap() pos = math.clamp(math.floor(pos+.5), 1, #tabs) drawWheel() end
    local moved = 0
    local function wheelDrag(i)
        if not press(i) then return end
        local start = pos
        moved = 0
        lib:startDrag(i, function(d)
            moved = math.max(moved, math.abs(d.Y))
            pos = math.clamp(start - d.Y/(52*scale.Scale), 0.7, #tabs+0.3)
            drawWheel(0.08)
        end, snap)
    end
    wheel.InputBegan:Connect(wheelDrag)
    table.insert(lib.conns, UIS.InputChanged:Connect(function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseWheel or not home.Visible or not open then return end
        local m, a, s = i.Position, wheel.AbsolutePosition, wheel.AbsoluteSize
        if m.X >= a.X and m.X <= a.X+s.X and m.Y >= a.Y and m.Y <= a.Y+s.Y then
            pos = math.clamp(math.floor(pos+.5) - i.Position.Z, 1, #tabs)
            drawWheel()
        end
    end))
    table.insert(lib.conns, RS.RenderStepped:Connect(function()
        if home.Visible then marquee.Position = UDim2.fromOffset(-(os.clock()*28 % 300), 70) end
    end))

    ------------------------------------------------ WIPE 4 GARIS
    local K = NumberSequenceKeypoint.new
    local stripes = {}
    for n = 1, 4 do
        local f = new("Frame", {Size=UDim2.fromScale(1,1), ZIndex=8, Visible=false, Parent=shell}, {round(18)})
        lib:paint(f, "BackgroundColor3", n % 2 == 1 and "accent" or "bg")
        local a = n == 1 and 0.001 or (n-1)*0.25
        local b = n == 4 and 0.998 or n*0.25 + 0.002
        local g = new("UIGradient", {Rotation=16, Transparency=NumberSequence.new({
            K(0,1), K(a,1), K(a+0.0005,0), K(b,0), K(b+0.0005,1), K(1,1)}), Parent=f})
        stripes[n] = {f, g}
    end
    local busy
    local function transition(change)
        if not lib.wipeOn then change() return end
        if busy then return end
        busy = true
        for n, st in ipairs(stripes) do
            st[1].Visible, st[2].Offset = true, Vector2.new(-1.3,0)
            task.delay((n-1)*0.045, function()
                lib:tween(st[2], {Offset=Vector2.new(0,0)}, 0.26, Enum.EasingStyle.Quart)
            end)
        end
        task.delay(0.42, function()
            change()
            for n, st in ipairs(stripes) do
                task.delay((n-1)*0.045, function()
                    lib:tween(st[2], {Offset=Vector2.new(1.3,0)}, 0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
                end)
            end
            task.delay(0.46, function()
                for _, st in ipairs(stripes) do st[1].Visible = false end
                busy = false
            end)
        end)
    end

    ------------------------------------------------ HEADER
    local right = new("Frame", {BackgroundTransparency=1, AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-10,0,8),
        Size=UDim2.fromOffset(140,30), Parent=head})
    local back, menu, drawer, search
    openPage = function(tab)
        transition(function()
            current, pos = tab, tab.index
            home.Visible, pageRoot.Visible, back.Visible, menu.Visible = false, true, true, true
            for _, t in ipairs(tabs) do t.root.Visible = t == tab end
            tab.root.Position = UDim2.fromOffset(0,18)
            lib:tween(tab.root, {Position=UDim2.new()}, 0.45, Enum.EasingStyle.Back)
            for n, o in ipairs(tab.items) do
                local sc = o:FindFirstChildOfClass("UIScale") or new("UIScale", {Parent=o})
                sc.Scale = 0.7
                task.delay(math.min(n,8)*0.05, function() lib:tween(sc, {Scale=1}, 0.45, Enum.EasingStyle.Back) end)
            end
        end)
    end
    local function goHome()
        transition(function()
            current = nil
            home.Visible, pageRoot.Visible, back.Visible, menu.Visible = true, false, false, false
            drawWheel(0)
        end)
    end

    ------------------------------------------------ DRAWER PILIHAN
    function drawer(title, options, chosen, pick)
        over:ClearAllChildren()
        local scrim = new("TextButton", {Text="", BackgroundColor3=BLACK, BackgroundTransparency=1,
            Size=UDim2.fromScale(1,1), Parent=over}, {round(18)})
        lib:tween(scrim, {BackgroundTransparency=0.45}, 0.25)
        local p = new("Frame", {Position=UDim2.new(1,8,0,8), Size=UDim2.new(0,230,1,-16), Active=true, Parent=over})
        lib:glass(p, 16, "bg", 0.03)
        lib:tween(p, {Position=UDim2.new(1,-238,0,8)}, 0.4)
        local function close()
            lib:tween(scrim, {BackgroundTransparency=1}, 0.2)
            lib:tween(p, {Position=UDim2.new(1,8,0,8)}, 0.25)
            task.delay(0.26, function() if p.Parent then p:Destroy() scrim:Destroy() end end)
        end
        scrim.Activated:Connect(close)
        lib:text(p, title, 13, "text", {Position=UDim2.fromOffset(14,12), Size=UDim2.new(1,-50,0,18)})
        lib:circle(p, "x", 24, close, {Position=UDim2.new(1,-34,0,9)})
        local q = new("TextBox", {Position=UDim2.fromOffset(10,42), Size=UDim2.new(1,-20,0,32), Text="",
            PlaceholderText="Cari pilihan...", TextSize=11, Font=Enum.Font.GothamMedium,
            ClearTextOnFocus=false, Parent=p})
        lib:glass(q, 12)
        lib:paint(q, "TextColor3", "text")
        local sc = new("ScrollingFrame", {BackgroundTransparency=1, Position=UDim2.fromOffset(10,82),
            Size=UDim2.new(1,-20,1,-110), CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y,
            ScrollBarThickness=2, Parent=p}, {list(5)})
        lib:text(p, "Ketuk di luar untuk menutup", 9, "sub", {Position=UDim2.new(0,14,1,-22), Size=UDim2.new(1,-28,0,14)})
        local rows = {}
        for n, o in ipairs(options) do
            local b = new("TextButton", {Text="", LayoutOrder=n, Size=UDim2.new(1,-4,0,32), Parent=sc})
            lib:glass(b, 10, chosen(o) and "sel" or "card")
            lib:text(b, tostring(o), 11, "text", {Position=UDim2.fromOffset(12,0), Size=UDim2.new(1,-40,1,0)})
            local ck = lib:image(b, "check", 14, "accent", {Position=UDim2.new(1,-24,.5,-7), Visible=chosen(o)})
            b.Activated:Connect(function()
                local keep = pick(o)
                for _, r in ipairs(rows) do
                    r.check.Visible = chosen(r.value)
                    lib:paint(r.button, "BackgroundColor3", chosen(r.value) and "sel" or "card")
                end
                if not keep then close() end
            end)
            rows[n] = {button=b, check=ck, value=o}
        end
        q:GetPropertyChangedSignal("Text"):Connect(function()
            for _, r in ipairs(rows) do r.button.Visible = tostring(r.value):lower():find(q.Text:lower(),1,true) ~= nil end
        end)
    end

    ------------------------------------------------ PENCARIAN
    function search()
        over:ClearAllChildren()
        local scrim = new("TextButton", {Text="", BackgroundTransparency=1, Size=UDim2.fromScale(1,1), Parent=over})
        local bar = new("Frame", {AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-112,0,8),
            Size=UDim2.fromOffset(30,30), ClipsDescendants=true, Parent=over})
        lib:glass(bar, 15, "bg", 0.05)
        lib:tween(bar, {Size=UDim2.fromOffset(260,30)}, 0.35, Enum.EasingStyle.Back)
        local q = new("TextBox", {BackgroundTransparency=1, Position=UDim2.fromOffset(12,0), Size=UDim2.new(1,-44,1,0),
            Text="", PlaceholderText="Cari tab...", TextSize=11, Font=Enum.Font.GothamMedium,
            TextXAlignment=Enum.TextXAlignment.Left, ClearTextOnFocus=false, Parent=bar})
        lib:paint(q, "TextColor3", "text")
        local res = new("ScrollingFrame", {AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-112,0,44),
            Size=UDim2.fromOffset(260,0), CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y,
            ScrollBarThickness=2, Parent=over}, {list(3)})
        lib:glass(res, 14, "bg", 0.04)
        lib:tween(res, {Size=UDim2.fromOffset(260,190)}, 0.35)
        local function close() over:ClearAllChildren() end
        scrim.Activated:Connect(close)
        lib:circle(bar, "x", 24, close, {Position=UDim2.new(1,-27,0,3)})
        local rows = {}
        for n, t in ipairs(tabs) do
            local b = new("TextButton", {Text="", LayoutOrder=n, Size=UDim2.new(1,-4,0,34), Parent=res})
            lib:glass(b, 10, "card", 0.35)
            lib:image(b, t.iconName, 15, "accent", {Position=UDim2.fromOffset(12,10)})
            lib:text(b, t.title, 11, "text", {Position=UDim2.fromOffset(38,0), Size=UDim2.new(1,-70,1,0)})
            lib:text(b, "Tab", 9, "sub", {Position=UDim2.new(1,-30,0,0), Size=UDim2.new(0,24,1,0)})
            b.Activated:Connect(function() close() openPage(t) end)
            rows[n] = {b, t.title:lower()}
        end
        q:GetPropertyChangedSignal("Text"):Connect(function()
            for _, r in ipairs(rows) do r[1].Visible = r[2]:find(q.Text:lower(),1,true) ~= nil end
        end)
    end

    back = lib:circle(head, "x", 30, goHome, {Position=UDim2.fromOffset(10,8), Visible=false})
    back:FindFirstChildOfClass("ImageLabel"):Destroy()
    lib:text(back, "←", 18, "text", {Size=UDim2.fromScale(1,1), TextXAlignment=Enum.TextXAlignment.Center})
    menu = lib:circle(head, "list", 30, function()
        local names = {}
        for i, t in ipairs(tabs) do names[i] = t.title end
        drawer("Menu", names, function(n) return current and current.title == n end, function(n)
            for _, t in ipairs(tabs) do if t.title == n then openPage(t) end end
        end)
    end, {Position=UDim2.fromOffset(46,8), Visible=false})

    local float = new("TextButton", {Text="", AnchorPoint=Vector2.new(.5,.5), Position=UDim2.new(0,110,0,90),
        Size=UDim2.fromOffset(176,46), Visible=false, Parent=lib.gui})
    round(23).Parent = float
    lib:paint(float, "BackgroundColor3", "bg")
    local edge = new("UIStroke", {Thickness=2, Color=WHITE, ApplyStrokeMode=Enum.ApplyStrokeMode.Border, Parent=float})
    local spin = new("UIGradient", {Color=ColorSequence.new(hex("#A8D8FF"), hex("#FF8FB8")), Parent=edge})
    new("ImageLabel", {BackgroundTransparency=1, Image=ICON, Position=UDim2.fromOffset(6,6),
        Size=UDim2.fromOffset(34,34), Parent=float}, {round(17)})
    lib:text(float, "Open "..(cfg.Title or "AstaRaids"), 12, "text", {Position=UDim2.fromOffset(48,0), Size=UDim2.new(1,-72,1,0)})
    lib:text(float, "›", 20, "text", {Position=UDim2.new(1,-22,0,0), Size=UDim2.new(0,12,1,0)})
    local floatScale = new("UIScale", {Parent=float})
    table.insert(lib.conns, RS.RenderStepped:Connect(function()
        if float.Visible then spin.Rotation = os.clock()*90 % 360 end
    end))

    local bottom, showBar, morphing = nil, true, false
    local home0 = shell.Position
    local function morph(fromPos, fromSize, toPos, toSize, done)
        local blob = new("Frame", {AnchorPoint=Vector2.new(.5,.5), Position=fromPos, Size=fromSize, ZIndex=40,
            BackgroundColor3=BLACK, Parent=lib.gui})
        local cr = round(22)
        cr.Parent = blob
        lib:tween(blob, {Position=toPos, Size=toSize}, 0.45, Enum.EasingStyle.Back, Enum.EasingDirection.InOut)
        lib:tween(cr, {CornerRadius=UDim.new(0,28)}, 0.3)
        task.delay(0.46, function()
            done()
            lib:tween(blob, {BackgroundTransparency=1}, 0.18)
            task.delay(0.2, function() blob:Destroy() end)
        end)
    end
    function Window:Toggle()
        if morphing then return end
        morphing, open = true, not open
        local big = UDim2.fromOffset(W*S(), H*S())
        if not open then
            home0 = shell.Position
            shell.Visible, bottom.Visible = false, false
            morph(home0, big, float.Position, float.Size, function()
                float.Visible, morphing = true, false
                floatScale.Scale = 0.8
                lib:tween(floatScale, {Scale=1}, 0.4, Enum.EasingStyle.Back)
            end)
        else
            float.Visible = false
            morph(float.Position, float.Size, home0, big, function()
                shell.Visible, bottom.Visible, morphing = true, showBar, false
                scale.Scale = S()*0.92
                lib:tween(scale, {Scale=S()}, 0.4, Enum.EasingStyle.Back)
            end)
        end
    end
    float.InputBegan:Connect(function(i)
        if not press(i) then return end
        local p = float.Position
        lib:startDrag(i, function(d)
            float.Position = UDim2.new(p.X.Scale, p.X.Offset+d.X, p.Y.Scale, p.Y.Offset+d.Y)
        end, function(d) if d.Magnitude < 8 then Window:Toggle() end end)
    end)

    -- bar zoom di bawah
    bottom = new("Frame", {AnchorPoint=Vector2.new(.5,1), Position=UDim2.new(.5,0,1,-10),
        Size=UDim2.fromOffset(252,40), Parent=lib.gui})
    lib:glass(bottom, 20, "bg", 0.08)
    lib:paint(bottom.UIStroke, "Color", "accent")
    bottom.UIStroke.Transparency = 0.3
    local pct
    local function setZoom(z)
        zoom = math.clamp(z, 0.5, 1.4)
        pct.Text = math.floor(zoom*100+0.5).."%"
        lib:tween(scale, {Scale=S()}, 0.35, Enum.EasingStyle.Back)
    end
    local function tool(x, w, label, iconName, fn)
        local b = new("TextButton", {Text=label or "", TextSize=16, Font=Enum.Font.GothamBold,
            Position=UDim2.fromOffset(x,5), Size=UDim2.fromOffset(w,30), Parent=bottom})
        lib:glass(b, 15)
        lib:paint(b, "TextColor3", "text")
        if iconName then lib:image(b, iconName, 15, "text", {Position=UDim2.new(.5,-7,.5,-7)}) end
        ripple(lib, b)
        b.Activated:Connect(fn)
        return b
    end
    tool(8, 34, "−", nil, function() setZoom(zoom-0.1) end)
    pct = tool(46, 52, "100%", nil, function() setZoom(1) end)
    pct.TextSize = 12
    lib:paint(pct, "TextColor3", "accent")
    tool(102, 34, "+", nil, function() setZoom(zoom+0.1) end)
    tool(140, 32, nil, "list", function()
        local names = {}
        for i, t in ipairs(tabs) do names[i] = t.title end
        drawer("Menu", names, function(n) return current and current.title == n end, function(n)
            for _, t in ipairs(tabs) do if t.title == n then openPage(t) end end
        end)
    end)
    tool(176, 32, nil, "maximize-2", function() lib:tween(shell, {Position=UDim2.fromScale(.5,.5)}, 0.45, Enum.EasingStyle.Back) end)
    tool(212, 32, nil, "minus", function() Window:Toggle() end)
    local function resize(w, h)
        W, H = w, h
        lib:tween(shell, {Size=UDim2.fromOffset(w,h)}, 0.35)
        lib:tween(scale, {Scale=S(w,h)}, 0.35)
    end
    local normal
    lib:circle(right, "search", 30, function() search() end, {Position=UDim2.fromOffset(0,0)})
    lib:circle(right, "minus", 30, function() Window:Toggle() end, {Position=UDim2.fromOffset(36,0)})
    lib:circle(right, "maximize-2", 30, function()
        maxed = not maxed
        if maxed then
            normal = Vector2.new(W,H)
            local v = viewport()
            resize(math.max(W, v.X-40), math.max(H, v.Y-80))
            shell.Position = UDim2.fromScale(.5,.5)
        else
            resize(normal.X, normal.Y)
        end
    end, {Position=UDim2.fromOffset(72,0)})
    lib:circle(right, "x", 30, function()
        drawer("Tutup UI?", {"Ya, tutup", "Batal"}, function() return false end, function(o)
            if o == "Ya, tutup" then lib:Unload() end
        end)
    end, {Position=UDim2.fromOffset(108,0)})

    local drag = new("Frame", {BackgroundTransparency=1, Position=UDim2.fromOffset(84,0),
        Size=UDim2.new(1,-240,0,42), Active=true, Parent=head})
    drag.InputBegan:Connect(function(i)
        if not press(i) then return end
        local p = shell.Position
        lib:startDrag(i, function(d)
            shell.Position = UDim2.new(p.X.Scale, p.X.Offset+d.X, p.Y.Scale, p.Y.Offset+d.Y)
        end)
    end)
    local grip = new("TextButton", {Text="//", TextSize=14, Font=Enum.Font.GothamBold, BackgroundTransparency=1,
        AnchorPoint=Vector2.new(1,1), Position=UDim2.new(1,-2,1,-2), Size=UDim2.fromOffset(24,24), ZIndex=9, Parent=shell})
    lib:paint(grip, "TextColor3", "accent")
    grip.InputBegan:Connect(function(i)
        if not press(i) then return end
        local w, h, s, p = W, H, scale.Scale, shell.Position
        lib:startDrag(i, function(d)
            W = math.clamp(w + d.X/s, 500, 900)
            H = math.clamp(h + d.Y/s, 300, 560)
            shell.Size = UDim2.fromOffset(W,H)
            shell.Position = UDim2.new(p.X.Scale, p.X.Offset+(W-w)*s/2, p.Y.Scale, p.Y.Offset+(H-h)*s/2)
        end)
    end)
    table.insert(lib.conns, UIS.InputBegan:Connect(function(i)
        if i.KeyCode == (cfg.ToggleKey or Enum.KeyCode.RightControl) then Window:Toggle() end
    end))

    ------------------------------------------------ STATISTIK
    local statLabels, clockStart, frames, last = {}, os.clock(), 0, os.clock()
    table.insert(lib.conns, RS.RenderStepped:Connect(function()
        frames += 1
        local now = os.clock()
        if now - last < 1 then return end
        local ok, ping = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
        local ok2, mem = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
        local t = math.floor(now - clockStart)
        local values = {string.format("%02d:%02d:%02d", t//3600, t//60%60, t%60),
            tostring(math.floor(frames/(now-last))),
            (ok and math.floor(ping) or "-") .. " ms", (ok2 and math.floor(mem) or "-") .. " MB"}
        for _, set in ipairs(statLabels) do
            for n, l in ipairs(set) do l.Text = values[n] end
        end
        frames, last = 0, now
    end))

    function Window:CreateSeparator() end
    function Window:Notify(c) lib:Notify(c) end
    function Window:SetTheme(n) lib:SetTheme(n) end
    function Window:Destroy() lib:Unload() end

    ------------------------------------------------ TAB
    function Window:CreateTab(c)
        local Tab = {items={}, index=#tabs+1, title=c.Title or "Tab", iconName=c.Icon or "star"}
        local sub = c.Subtitle or "AstaRaids"
        tabs[Tab.index] = Tab

        local item = new("TextButton", {Text="", AnchorPoint=Vector2.new(0,.5), Parent=wheel})
        lib:glass(item, 24, "bg", 0.7)
        local ring = new("Frame", {Position=UDim2.new(0,6,.5,-16), Size=UDim2.fromOffset(32,32), Parent=item}, {round(16)})
        lib:paint(ring, "BackgroundColor3", "sel")
        Tab.wheel = item
        Tab.wIcon = lib:image(ring, Tab.iconName, 17, "accent", {Position=UDim2.fromOffset(8,8)})
        Tab.wTitle = lib:text(item, Tab.title, 12, "text", {Size=UDim2.new(1,-58,0,17)})
        Tab.wSub = lib:text(item, sub, 9, "sub", {Position=UDim2.fromOffset(52,25), Size=UDim2.new(1,-58,0,12)})
        item.InputBegan:Connect(wheelDrag)
        item.Activated:Connect(function()
            if moved > 8 then return end
            if math.abs(pos - Tab.index) < .5 then openPage(Tab) else pos = Tab.index drawWheel() end
        end)

        local root = layer(1, pageRoot)
        root.Visible = false
        Tab.root = root
        local badge = new("Frame", {Position=UDim2.fromOffset(14,48), Size=UDim2.fromOffset(36,36), Parent=root}, {round(18)})
        lib:paint(badge, "BackgroundColor3", "accent")
        lib:image(badge, Tab.iconName, 20, "bg", {Position=UDim2.fromOffset(8,8)})
        lib:text(root, Tab.title, 17, "text", {Position=UDim2.fromOffset(60,48), Size=UDim2.new(1,-160,0,20)})
        lib:text(root, sub, 9, "sub", {Position=UDim2.fromOffset(60,70), Size=UDim2.new(1,-160,0,12)})
        for n, a in ipairs({{"‹",-1},{"›",1}}) do
            local b = new("TextButton", {Text=a[1], TextSize=18, Font=Enum.Font.GothamBold,
                Position=UDim2.new(1,-74+(n-1)*34,0,52), Size=UDim2.fromOffset(28,28), Parent=root})
            lib:glass(b, 14)
            lib:paint(b, "TextColor3", "text")
            b.Activated:Connect(function() openPage(tabs[(Tab.index-1+a[2]) % #tabs + 1]) end)
        end

        local stats = not c.Wide
        local body = new("ScrollingFrame", {BackgroundTransparency=1, Position=UDim2.fromOffset(12,94),
            Size=UDim2.new(1, stats and -176 or -24, 1, stats and -102 or -124), CanvasSize=UDim2.new(),
            AutomaticCanvasSize=Enum.AutomaticSize.Y, ScrollBarThickness=2, Parent=root}, {list(7)})
        if stats then
            local s = new("Frame", {Position=UDim2.new(1,-156,0,94), Size=UDim2.fromOffset(144,180), Parent=root})
            lib:glass(s, 14)
            new("ImageLabel", {Position=UDim2.fromOffset(10,10), Size=UDim2.fromOffset(30,30), Parent=s,
                Image="rbxthumb://type=AvatarHeadShot&id="..LP.UserId.."&w=150&h=150"}, {round(15)})
            lib:text(s, LP.DisplayName, 11, "text", {Position=UDim2.fromOffset(46,11), Size=UDim2.new(1,-52,0,15)})
            lib:text(s, "@"..LP.Name, 9, "sub", {Position=UDim2.fromOffset(46,26), Size=UDim2.new(1,-52,0,12)})
            local set = {}
            for n, name in ipairs({"Waktu","FPS","Ping","RAM"}) do
                local y = 48 + (n-1)*32
                lib:text(s, name, 9, "sub", {Position=UDim2.fromOffset(12,y+8), Size=UDim2.fromOffset(50,14)})
                set[n] = lib:text(s, "-", 10, "text", {Position=UDim2.new(0,56,0,y+8), Size=UDim2.new(1,-68,0,14),
                    TextXAlignment=Enum.TextXAlignment.Right})
            end
            table.insert(statLabels, set)
        else
            local foot = new("Frame", {Position=UDim2.new(0,12,1,-26), Size=UDim2.new(1,-44,0,20), Parent=root})
            lib:glass(foot, 8, "bg", 0.2)
            local set = {}
            for n = 1, 4 do
                set[n] = lib:text(foot, "-", 9, "sub", {Position=UDim2.fromOffset(10+(n-1)*66,0), Size=UDim2.fromOffset(62,20)})
            end
            table.insert(statLabels, set)
        end

        local order = 0
        local function add(o) order += 1 o.LayoutOrder = order table.insert(Tab.items, o) return o end
        local function row(title, desc, class)
            local r = add(new(class or "Frame", {Size=UDim2.new(1,-6,0,46), Parent=body}))
            if class then r.Text = "" end
            lib:glass(r, 12)
            if class then ripple(lib, r) end
            lib:text(r, title, 11, "text", {Position=UDim2.fromOffset(12, desc and 7 or 14), Size=UDim2.new(1,-70,0,17)})
            local d = desc and lib:text(r, desc, 9, "sub", {Position=UDim2.fromOffset(12,26), Size=UDim2.new(1,-70,0,13)})
            return r, d
        end

        -- area kosong untuk komponen luar (misalnya AstaFinder)
        function Tab:CreateFrame(height)
            return add(new("Frame", {BackgroundTransparency=1, Size=UDim2.new(1,-6,0,height or 260), Parent=body}))
        end
        function Tab:CreateFinder(o)
            o = o or {}
            o.Accent = o.Accent or lib.pal.accent
            local f = Finder.new(o)
            table.insert(lib.finders, f)
            f:Dock(Tab:CreateFrame(o.Height or 230))
            return f
        end
        function Tab:CreateSection(s)
            add(lib:text(body, s.Text, 11, "accent", {Size=UDim2.new(1,0,0,18)}))
        end
        function Tab:CreateParagraph(p)
            local _, d = row(p.Title, p.Description or "")
            return {Set=function(_, t) d.Text = t end}
        end
        function Tab:CreateButton(b)
            local r = row(b.Title or b.Description, nil, "TextButton")
            lib:text(r, "›", 18, "accent", {Position=UDim2.new(1,-24,0,11), Size=UDim2.fromOffset(16,22)})
            r.Activated:Connect(function() run(b.Callback) end)
        end
        function Tab:CreateToggle(t)
            local r = row(t.Title, t.Description, "TextButton")
            local sw = new("Frame", {Position=UDim2.new(1,-48,.5,-9), Size=UDim2.fromOffset(36,18), Parent=r}, {round(9)})
            local knob = new("Frame", {BackgroundColor3=WHITE, Size=UDim2.fromOffset(14,14), Parent=sw}, {round(7)})
            local mark = lib:image(knob, "check", 10, "bg", {Position=UDim2.fromOffset(2,2)})
            local v = t.Default and true or false
            local function draw()
                mark.ImageTransparency = v and 0 or 1
                lib:paint(sw, "BackgroundColor3", v and "accent" or "sel")
                lib:tween(knob, {Position=UDim2.fromOffset(v and 20 or 2, 2)}, 0.3, Enum.EasingStyle.Back)
            end
            draw()
            local api = {Set=function(_, n) v = n and true or false draw() run(t.Callback, v)
                    lib:Notify({Title=t.Title, Description=v and "Aktif" or "Nonaktif", Duration=2.5}) end,
                Get=function() return v end}
            r.Activated:Connect(function() api:Set(not v) end)
            return api
        end
        function Tab:CreateSlider(s)
            local min, max = s.Min or 0, s.Max or 100
            local r = row(s.Title, nil)
            r.Size = UDim2.new(1,-6,0,52)
            r:FindFirstChildOfClass("TextLabel").Position = UDim2.fromOffset(12,7)
            local val = lib:text(r, "", 10, "accent", {Position=UDim2.new(1,-62,0,8), Size=UDim2.fromOffset(50,15),
                TextXAlignment=Enum.TextXAlignment.Right})
            local hit = new("TextButton", {Text="", BackgroundTransparency=1, Position=UDim2.fromOffset(12,28),
                Size=UDim2.new(1,-24,0,20), Parent=r})
            local track = new("Frame", {Position=UDim2.new(0,0,.5,-3), Size=UDim2.new(1,0,0,6), Parent=hit}, {round(3)})
            lib:paint(track, "BackgroundColor3", "sel")
            local fill = new("Frame", {Size=UDim2.new(), Parent=track}, {round(3)})
            lib:paint(fill, "BackgroundColor3", "accent")
            local value
            local function set(n, fire)
                n = math.clamp(math.floor(n+.5), min, max)
                if n == value then return end
                value, val.Text = n, tostring(n)
                lib:tween(fill, {Size=UDim2.fromScale((n-min)/math.max(max-min,1),1)}, 0.15)
                if fire then run(s.Callback, n) end
            end
            hit.InputBegan:Connect(function(i)
                if not press(i) then return end
                local function at(p)
                    set(min + (max-min)*math.clamp((p.X-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1), true)
                end
                body.ScrollingEnabled = false
                at(i.Position)
                lib:startDrag(i, function(_, p) at(p) end, function() body.ScrollingEnabled = true end)
            end)
            set(s.Default or min)
            return {Set=function(_, n) set(n, true) end}
        end
        function Tab:CreateDropdown(d)
            local picked = {}
            if d.Default then picked[d.Default] = true end
            local r, label = row(d.Title, tostring(d.Default or "Pilih..."), "TextButton")
            lib:paint(label, "TextColor3", "accent")
            lib:text(r, "›", 18, "text", {Position=UDim2.new(1,-24,0,11), Size=UDim2.fromOffset(16,22)})
            r.Activated:Connect(function()
                drawer(d.Title, d.Options, function(o) return picked[o] == true end, function(o)
                    if d.Multi then picked[o] = not picked[o] or nil else picked = {[o]=true} end
                    local out = {}
                    for _, v in ipairs(d.Options) do if picked[v] then table.insert(out, v) end end
                    label.Text = #out > 0 and table.concat(out, ", ") or "Pilih..."
                    run(d.Callback, d.Multi and out or o)
                    return d.Multi
                end)
            end)
        end
        -- kartu event, 2 kolom
        local grid
        function Tab:CreateCard(k)
            if not grid then
                grid = add(new("Frame", {BackgroundTransparency=1, Size=UDim2.new(1,-6,0,0),
                    AutomaticSize=Enum.AutomaticSize.Y, Parent=body},
                    {new("UIGridLayout", {CellSize=UDim2.new(.5,-4,0,78), CellPadding=UDim2.fromOffset(8,8)})}))
            end
            local color = k.Color or lib.pal.accent
            local b = new("TextButton", {Text="", Parent=grid})
            lib:glass(b, 12)
            b.UIStroke.Color, b.UIStroke.Transparency = color, 0.55
            lib:text(b, "☆ "..(k.Tag or "EVENT"), 8, "text", {Position=UDim2.fromOffset(10,8), Size=UDim2.new(1,-80,0,12)}).TextColor3 = color
            lib:text(b, k.Title, 11, "text", {Position=UDim2.fromOffset(10,27), Size=UDim2.new(1,-80,0,16)})
            lib:text(b, k.Description or "", 9, "sub", {Position=UDim2.fromOffset(10,50), Size=UDim2.new(1,-80,0,14)})
            local tile = new("Frame", {BackgroundColor3=color, Position=UDim2.new(1,-66,.5,-29),
                Size=UDim2.fromOffset(58,58), Parent=b}, {round(12),
                new("UIGradient", {Rotation=60, Color=ColorSequence.new(WHITE, hex("#8A8A9A"))})})
            lib:image(tile, k.Icon or "star", 32, nil, {Position=UDim2.fromOffset(13,13)})
            b.Activated:Connect(function() run(k.Callback) end)
        end
        function Tab:CreateItemGrid(g)
            for _, it in ipairs(g.Items) do
                Tab:CreateCard({Tag="ITEM", Title=it.Name, Icon=it.Icon,
                    Callback=function() run(g.Callback, it.Name) end})
            end
        end
        function Tab:CreateBanner(b)
            b = b or {}
            local img = add(new("ImageButton", {Size=UDim2.new(1,-6,0,b.Height or 100), ScaleType=Enum.ScaleType.Crop,
                Image=b.Image and icon(b.Image) or AD, Parent=body}, {round(12)}))
            img.Activated:Connect(function() run(b.Callback) end)
        end
        function Tab:CreateConsole()
            local f = add(new("ScrollingFrame", {BackgroundColor3=hex("#08080E"), BackgroundTransparency=0.15,
                Size=UDim2.new(1,-6,0,150), CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y,
                ScrollBarThickness=2, Parent=body}, {round(12), list(2)}))
            local n = 0
            return {Log=function(_, m)
                n += 1
                lib:text(f, "  "..os.date("%H:%M:%S").."  "..tostring(m), 11, "text", {LayoutOrder=n, Font=Enum.Font.Code})
            end}
        end
        drawWheel(0)
        return Tab
    end

    ------------------------------------------------ SETTINGS OTOMATIS
    if cfg.ConfigPanel == nil or cfg.ConfigPanel.Enabled then
        task.defer(function()
            local T = Window:CreateTab({Title="Settings", Subtitle="Tampilan & gerakan", Icon="sliders-horizontal", Wide=true})
            T:CreateDropdown({Title="Warna tema", Options=ORDER, Default=lib.theme, Callback=function(n) lib:SetTheme(n) end})
            T:CreateDropdown({Title="Warna aksen", Options={"#A8D8FF","#FF92B8","#BF97FF","#77BEFF","#5FE3C0","#FFAF7D"},
                Callback=function(v) lib:SetColors(lib.pal.bg, hex(v)) end})
            T:CreateToggle({Title="Efek transisi", Description="Bidang warna menyapu layar", Default=true,
                Callback=function(v) lib.wipeOn = v end})
            T:CreateToggle({Title="Notifikasi", Default=true, Callback=function(v) lib.notifs = v end})
            T:CreateDropdown({Title="Posisi notifikasi", Default=lib.corner,
                Options={"Kanan atas","Kanan bawah","Kiri atas","Kiri bawah"},
                Callback=function(v) lib:SetNotifyPosition(v) lib:Notify({Title="Posisi diubah"}) end})
            T:CreateToggle({Title="Gambar latar", Default=true, Callback=function(v) art.Visible = v end})
            T:CreateToggle({Title="Tekstur stud", Default=true, Callback=function(v) tex.Visible = v end})
            T:CreateToggle({Title="Bar zoom", Default=true, Callback=function(v) showBar = v bottom.Visible = v end})
            T:CreateButton({Title="Reset posisi tombol OPEN", Callback=function() float.Position = UDim2.new(0,110,0,90) end})
        end)
    end

    lib:tween(scale, {Scale=S()}, 0.55, Enum.EasingStyle.Back)
    return Window
end

---------------------------------------------------------------- PANEL SAMPING (geser dari kanan)
function Library:CreateSidePanel(cfg)
    cfg = cfg or {}
    local lib = self
    local hex, WHITE, BLACK = Color3.fromHex, Color3.new(1,1,1), Color3.new(0,0,0)
    local C = {green=hex("#4FE52F"), blue=hex("#35A9FF"), gray=hex("#6C7180"), red=hex("#F0303C"), purple=hex("#B514F0"), orange=hex("#FFA51E")}
    local W, H = 376, 452

    local function box(class, parent, color, x, y, w, h, radius)
        local o = Instance.new(class)
        o.BorderSizePixel, o.BackgroundColor3 = 0, color
        o.Position, o.Size = UDim2.fromOffset(x,y), UDim2.fromOffset(w,h)
        if class == "TextButton" then o.Text, o.AutoButtonColor = "", false end
        local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, radius or 5) c.Parent = o
        local s = Instance.new("UIStroke") s.Color, s.Thickness = hex("#101018"), 2.5
        s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = o
        local g = Instance.new("UIGradient") g.Rotation = 90
        g.Color = ColorSequence.new(WHITE, hex("#B4B4BC")) g.Parent = o
        o.Parent = parent
        return o
    end
    local function txt(parent, str, size, color, x, y, w, h, align)
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency, l.Text, l.TextSize = 1, str, size
        l.TextColor3, l.Font = color or WHITE, Enum.Font.FredokaOne
        l.Position, l.Size = UDim2.fromOffset(x,y), UDim2.fromOffset(w,h)
        l.TextXAlignment = align or Enum.TextXAlignment.Center
        local s = Instance.new("UIStroke") s.Color, s.Thickness = BLACK, 1.8 s.Parent = l
        l.Parent = parent
        return l
    end
    local function studs(parent, w, h)
        for x = 0, math.floor(w/22)-1 do
            for y = 0, math.floor(h/22)-1 do
                local f = Instance.new("Frame")
                f.BorderSizePixel, f.BackgroundColor3, f.BackgroundTransparency = 0, WHITE, 0.91
                f.Position, f.Size = UDim2.fromOffset(x*22+8, y*22+8), UDim2.fromOffset(9,9)
                local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0,2) c.Parent = f
                f.Parent = parent
            end
        end
    end
    local function click(b, fn)
        local sc = Instance.new("UIScale") sc.Parent = b
        b.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
                lib:tween(sc, {Scale=0.92}, 0.08)
            end
        end)
        b.InputEnded:Connect(function() lib:tween(sc, {Scale=1}, 0.35, Enum.EasingStyle.Back) end)
        b.Activated:Connect(function() if fn then task.spawn(fn) end end)
    end

    local cam = workspace.CurrentCamera
    local view = cam and cam.ViewportSize or Vector2.new(1280,720)
    local fitted = math.min(1, (view.Y-50)/H, (view.X-70)/W)

    local root = box("Frame", lib.gui, hex("#3A3C4C"), 0, 0, W, H, 14)
    root.AnchorPoint, root.Position, root.Active = Vector2.new(1,.5), UDim2.new(1, W+20, .5, 0), true
    root.Visible = false
    local scale = Instance.new("UIScale") scale.Scale = fitted scale.Parent = root
    studs(root, W, H)

    local head = box("Frame", root, C.purple, 0, 0, W, 60, 12)
    studs(head, W, 60)
    txt(head, cfg.Title or "AstaRaids Panel", 23, WHITE, 14, 0, 200, 60, Enum.TextXAlignment.Left)
    local gear = box("TextButton", head, C.green, 232, 14, 32, 32)
    txt(gear, "⚙", 20, WHITE, 0, 0, 32, 32)
    local listView, setView
    local function show(settings)
        listView.Visible, setView.Visible = not settings, settings
    end
    click(gear, function()
        show(not setView.Visible)
        if cfg.OnSettings then cfg.OnSettings() end
    end)

    local function toggleButton(parent, x, y, w, h, default, onText, offText, fn)
        local state = default and true or false
        local b = box("TextButton", parent, state and C.green or C.gray, x, y, w, h)
        local l = txt(b, state and onText or offText, 14, WHITE, 0, 0, w, h)
        click(b, function()
            state = not state
            l.Text = state and onText or offText
            lib:tween(b, {BackgroundColor3 = state and C.green or C.gray}, 0.2)
            if fn then fn(state) end
        end)
    end
    toggleButton(head, 271, 14, 92, 32, cfg.Auto, "AUTO ON", "AUTO OFF", cfg.OnAuto)

    -- 4 kotak pilihan: ketuk untuk ganti nilai
    for n, t in ipairs(cfg.Tiles or {}) do
        if n > 4 then break end
        local index = 1
        local b = box("TextButton", root, C[t.Color or "blue"] or C.blue, 16+(n-1)*87, 68, 83, 40)
        txt(b, string.upper(t.Name), 9, WHITE, 0, 4, 83, 12)
        local value = txt(b, t.Options[1], 15, WHITE, 0, 17, 83, 20)
        click(b, function()
            index = index % #t.Options + 1
            value.Text = t.Options[index]
            if t.Callback then t.Callback(t.Options[index]) end
        end)
    end

    local status = txt(root, cfg.Status or "Live", 15, WHITE, 0, 114, W, 20)
    setView = Instance.new("Frame")
    setView.BackgroundTransparency, setView.Size, setView.Visible = 1, UDim2.fromScale(1,1), false
    setView.Parent = root
    listView = Instance.new("ScrollingFrame")
    listView.BackgroundTransparency, listView.BorderSizePixel, listView.ScrollBarThickness = 1, 0, 4
    listView.Position, listView.Size = UDim2.fromOffset(12,140), UDim2.fromOffset(W-20, H-150)
    listView.CanvasSize = UDim2.new()
    listView.Parent = root
    local user = txt(setView, "Masuk sebagai " .. game:GetService("Players").LocalPlayer.DisplayName,
        17, WHITE, 0, 136, W, 24)

    local info = box("Frame", setView, hex("#33343C"), 20, 166, W-40, 76)
    local values = {}
    for n, item in ipairs(cfg.Info or {}) do
        if n > 6 then break end
        local x, y = ((n-1)%3)*112, math.floor((n-1)/3)*36
        txt(info, item[1], 9, hex("#C9C9E0"), x, y+4, 112, 12)
        values[item[1]] = txt(info, item[2], 15, item[3] or WHITE, x, y+17, 112, 18)
    end

    for n, row in ipairs(cfg.Rows or {}) do
        if n > 3 then break end
        local y = 252 + (n-1)*42
        txt(setView, row.Name, 13, WHITE, 22, y, 210, 34, Enum.TextXAlignment.Left)
        if row.Options then
            local index = 1
            local b = box("TextButton", setView, C.blue, 250, y, 106, 34)
            local l = txt(b, row.Options[1], 13, WHITE, 0, 0, 106, 34)
            click(b, function()
                index = index % #row.Options + 1
                l.Text = row.Options[index]
                if row.Callback then row.Callback(row.Options[index]) end
            end)
        else
            toggleButton(setView, 250, y, 106, 34, row.Default, "ON", "OFF", row.Callback)
        end
    end

    local action = box("TextButton", setView, C.red, 80, 388, 106, 34)
    txt(action, cfg.ActionText or "Aksi", 14, WHITE, 0, 0, 106, 34)
    click(action, cfg.OnAction)
    local back = box("TextButton", setView, C.gray, 192, 388, 106, 34)
    txt(back, "Kembali", 14, WHITE, 0, 0, 106, 34)

    -- pegangan di pinggir kanan
    local handle = box("TextButton", lib.gui, C.purple, 0, 0, 40, 92, 10)
    handle.AnchorPoint, handle.Position = Vector2.new(1,.5), UDim2.new(1,-2,.5,0)
    local mark = txt(handle, "‹", 30, WHITE, 0, 8, 40, 30)
    txt(handle, cfg.HandleText or "PANEL", 9, WHITE, 0, 56, 40, 20)

    local Panel, opened = {}, false
    function Panel:SetOpen(v)
        opened = v
        if v then root.Visible = true end
        lib:tween(root, {Position = v and UDim2.new(1,-50,.5,0) or UDim2.new(1,W+20,.5,0)}, 0.5,
            v and Enum.EasingStyle.Back or Enum.EasingStyle.Quint)
        mark.Text = v and "›" or "‹"
        if not v then task.delay(0.5, function() if not opened then root.Visible = false end end) end
    end
    function Panel:Toggle() Panel:SetOpen(not opened) end
    function Panel:SetStatus(t) status.Text = t end
    function Panel:SetInfo(name, t) if values[name] then values[name].Text = t end end
    click(handle, function() Panel:Toggle() end)
    click(back, function() show(false) end)

    local ages = {}
    local VARIANT = {Golden=hex("#FFD84A"), Silver=hex("#DCE6F2"), Rainbow=hex("#FF8AD8")}
    function Panel:SetList(items)
        for _, o in ipairs(listView:GetChildren()) do o:Destroy() end
        ages = {}
        for n, it in ipairs(items) do
            local row = box("Frame", listView, hex("#5A5B66"), 3, 3+(n-1)*66, 344, 60)
            local pic = Instance.new("ImageLabel")
            pic.BackgroundTransparency, pic.Position, pic.Size = 1, UDim2.fromOffset(4,3), UDim2.fromOffset(54,54)
            pic.Image = it.Icon and ("rbxthumb://type=Asset&id="..it.Icon.."&w=150&h=150") or ""
            pic.Parent = row
            if it.Variant then
                local v = txt(row, it.Variant, 11, VARIANT[it.Variant] or WHITE, 0, 42, 62, 14)
                if it.Variant == "Rainbow" then
                    v.TextColor3 = WHITE
                    local g = Instance.new("UIGradient")
                    g.Color = ColorSequence.new(hex("#FF6B6B"), hex("#6BC8FF"))
                    g.Parent = v
                end
            end
            local L = Enum.TextXAlignment.Left
            txt(row, it.Name or "?", 16, hex("#FFD21E"), 66, 7, 184, 22, L)
            txt(row, it.Value or "", 12, hex("#7CF56A"), 66, 33, 76, 18, L)
            txt(row, it.Mult or "", 12, hex("#FFD86B"), 144, 33, 44, 18, L)
            local ago = txt(row, "", 11, hex("#C6C6DA"), 190, 33, 62, 18, L)
            table.insert(ages, {ago, it.Time or os.time()})
            ago.Text = (os.time() - (it.Time or os.time())) .. "s ago"
            local b = box("TextButton", row, C.green, 256, 8, 80, 44)
            txt(b, cfg.ButtonText or "Join", 17, WHITE, 0, 0, 80, 44)
            click(b, function() if cfg.OnSelect then cfg.OnSelect(it) end end)
        end
        listView.CanvasSize = UDim2.fromOffset(0, #items*66+6)
    end
    task.spawn(function()
        while task.wait and root.Parent do
            task.wait(1)
            for _, a in ipairs(ages) do a[1].Text = (os.time()-a[2]) .. "s ago" end
        end
    end)
    Panel:SetList(cfg.Items or {})
    return Panel
end

return Library
