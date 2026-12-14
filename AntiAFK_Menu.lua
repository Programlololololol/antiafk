--[[
    ANTI-AFK MENU (LightUI + anti-AFK, one file)

    Executor: paste the whole file and run it.
    Studio:   put it in StarterPlayer > StarterPlayerScripts as a LocalScript.

    F6 toggles anti-AFK. RightShift hides the menu.
    X closes the menu and stops everything, because LightUI removes the window.

    The LightUI library comes first. It is unchanged except that the final
    "return Library" line is removed, so the anti-AFK code below can use it.
]]

--[[
    LightUI - a small, dependency-free UI library for Roblox

    Load it:
      ModuleScript:  local UI = require(game:GetService("ReplicatedStorage").LightUI)
      Executor:      local UI = loadstring(game:HttpGet("RAW_URL_HERE"))()

    Quick reference
      UI:CreateWindow({ Title, Size, Theme, ToggleKey })   -> Window
      Window:AddTab(name)                                   -> Tab
      Window:Toggle(), Window:Destroy()

      Tab:AddSection(text)
      Tab:AddLabel({ Text, Muted })                         -> { Set(text) }
      Tab:AddButton({ Title, Desc, Callback })
      Tab:AddToggle({ Title, Desc, Value, Callback })       -> { Get(), Set(value, silent) }
      Tab:AddSlider({ Title, Min, Max, Step, Value, Callback }) -> { Get(), Set(value, silent) }
      Tab:AddDropdown({ Title, Options, Value, Multi, Callback }) -> { Get(), Set(value, silent), Refresh(options) }
      Tab:AddInput({ Title, Desc, Value, Placeholder, Numeric, Callback }) -> { Get(), Set(value) }
      Tab:AddKeybind({ Title, Desc, Value, Callback, OnChange }) -> { Get(), Set(key) }

      UI:Notify({ Title, Content, Duration })
      UI:SetTheme("Dark" | "Light" | "Amber" | yourTable)
      Your own theme: UI.Themes.Mine = { Window, Element, Accent, Text, SubText, Stroke, Knob }
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Library = {}
local Window = {}
local Tab = {}
Window.__index = Window
Tab.__index = Tab

-- ============ Themes (edit these or add your own) ============
Library.Themes = {
    Dark = {
        Window = Color3.fromRGB(20, 22, 25),
        Element = Color3.fromRGB(31, 34, 39),
        Accent = Color3.fromRGB(94, 204, 176),
        Text = Color3.fromRGB(236, 240, 244),
        SubText = Color3.fromRGB(138, 146, 158),
        Stroke = Color3.fromRGB(54, 59, 66),
        Knob = Color3.fromRGB(255, 255, 255),
    },
    Light = {
        Window = Color3.fromRGB(236, 239, 243),
        Element = Color3.fromRGB(252, 253, 254),
        Accent = Color3.fromRGB(22, 139, 112),
        Text = Color3.fromRGB(24, 28, 34),
        SubText = Color3.fromRGB(100, 108, 120),
        Stroke = Color3.fromRGB(204, 210, 218),
        Knob = Color3.fromRGB(255, 255, 255),
    },
    Amber = {
        Window = Color3.fromRGB(27, 24, 20),
        Element = Color3.fromRGB(40, 36, 30),
        Accent = Color3.fromRGB(240, 168, 72),
        Text = Color3.fromRGB(248, 242, 232),
        SubText = Color3.fromRGB(160, 149, 131),
        Stroke = Color3.fromRGB(70, 62, 52),
        Knob = Color3.fromRGB(255, 250, 240),
    },
}
Library.Colors = Library.Themes.Dark

-- [instance] = { [property] = themeKey }. Weak keys, so destroyed objects get collected.
local registry = setmetatable({}, { __mode = "k" })

local function color(key)
    return Library.Colors[key] or Library.Themes.Dark[key]
end

local function theme(obj, prop, key)
    local map = registry[obj]
    if not map then
        map = {}
        registry[obj] = map
    end
    map[prop] = key
    obj[prop] = color(key)
end

local function make(class, props, themed, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props or {}) do
        obj[k] = v
    end
    for prop, key in pairs(themed or {}) do
        theme(obj, prop, key)
    end
    if parent then
        obj.Parent = parent
    end
    return obj
end

local function corner(parent, radius)
    make("UICorner", { CornerRadius = UDim.new(0, radius or 6) }, nil, parent)
end

local function fire(callback, ...)
    if callback then
        task.spawn(callback, ...)
    end
end

local function tween(obj, goal)
    TweenService:Create(obj, TweenInfo.new(0.15, Enum.EasingStyle.Quad), goal):Play()
end

local function getParent()
    -- Executors: gethui() keeps the UI hidden from game scripts. Otherwise use PlayerGui.
    local ok, hui = pcall(function()
        return gethui()
    end)
    if ok and typeof(hui) == "Instance" then
        return hui
    end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- Layout counter, so elements stack in the order they were added
local function slot(tab)
    tab.Count = tab.Count + 1
    return tab.Count
end

-- Rounded row that holds one element. Clickable rows are buttons.
local function card(tab, height, clickable)
    local f = make(clickable and "TextButton" or "Frame", {
        Size = UDim2.new(1, 0, 0, height),
        BorderSizePixel = 0,
        LayoutOrder = slot(tab),
    }, { BackgroundColor3 = "Element" }, tab.Page)
    if clickable then
        f.Text = ""
        f.AutoButtonColor = false
    end
    corner(f)
    return f
end

-- Title (and optional description) on the left side of a card
local function label(f, title, desc, rightPad)
    local x = 12 + (rightPad or 12)
    make("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(12, desc and 5 or 0),
        Size = desc and UDim2.new(1, -x, 0, 18) or UDim2.new(1, -x, 1, 0),
        Text = title or "",
        Font = Enum.Font.GothamMedium,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, { TextColor3 = "Text" }, f)
    if desc then
        make("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(12, 23),
            Size = UDim2.new(1, -x, 0, 15),
            Text = desc,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, { TextColor3 = "SubText" }, f)
    end
end

local function keyName(key)
    if key == nil or key == Enum.KeyCode.Unknown then
        return "None"
    end
    return key.Name
end

-- ================= Library =================

function Library:SetTheme(t)
    if type(t) == "string" then
        t = self.Themes[t]
    end
    if type(t) ~= "table" then
        return
    end
    self.Colors = t
    for obj, map in pairs(registry) do
        for prop, key in pairs(map) do
            obj[prop] = color(key)
        end
    end
end

function Library:Notify(o)
    o = o or {}
    if not self._holder then
        local gui = make("ScreenGui", { Name = "LightUI_Notify", ResetOnSpawn = false }, nil, getParent())
        self._holder = make("Frame", {
            Size = UDim2.new(0, 260, 1, -20),
            Position = UDim2.new(1, -272, 0, 10),
            BackgroundTransparency = 1,
        }, nil, gui)
        make("UIListLayout", {
            Padding = UDim.new(0, 6),
            VerticalAlignment = Enum.VerticalAlignment.Bottom,
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, nil, self._holder)
    end

    local n = make("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BorderSizePixel = 0,
    }, { BackgroundColor3 = "Element" }, self._holder)
    corner(n)
    make("UIPadding", {
        PaddingTop = UDim.new(0, 8),
        PaddingBottom = UDim.new(0, 8),
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
    }, nil, n)
    make("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, nil, n)
    make("TextLabel", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        Text = o.Title or "Notice",
        LayoutOrder = 1,
    }, { TextColor3 = "Text" }, n)
    if o.Content then
        make("TextLabel", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            Text = o.Content,
            LayoutOrder = 2,
        }, { TextColor3 = "SubText" }, n)
    end
    task.delay(o.Duration or 4, function()
        n:Destroy()
    end)
end

function Library:CreateWindow(opts)
    opts = opts or {}
    if opts.Theme then
        self:SetTheme(opts.Theme)
    end

    local gui = make("ScreenGui", { Name = "LightUI", ResetOnSpawn = false }, nil, getParent())
    local main = make("Frame", {
        Size = opts.Size or UDim2.fromOffset(520, 340),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, { BackgroundColor3 = "Window" }, gui)
    corner(main, 8)

    local win = setmetatable({
        Gui = gui,
        Main = main,
        Tabs = {},
        Connections = {},
        Visible = true,
        ToggleKey = opts.ToggleKey or Enum.KeyCode.RightShift,
    }, Window)

    -- Title bar
    local bar = make("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1 }, nil, main)
    make("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(1, -90, 1, 0),
        Text = opts.Title or "LightUI",
        Font = Enum.Font.GothamBold,
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, { TextColor3 = "Text" }, bar)

    local function barButton(text, x, onClick)
        local b = make("TextButton", {
            Position = UDim2.new(1, x, 0.5, -13),
            Size = UDim2.fromOffset(26, 26),
            BackgroundTransparency = 1,
            AutoButtonColor = false,
            Text = text,
            Font = Enum.Font.GothamBold,
            TextSize = 16,
        }, { TextColor3 = "SubText" }, bar)
        b.MouseButton1Click:Connect(onClick)
    end

    local body = make("Frame", {
        Size = UDim2.new(1, 0, 1, -36),
        Position = UDim2.fromOffset(0, 36),
        BackgroundTransparency = 1,
    }, nil, main)

    local collapsed = false
    local fullSize = main.Size
    barButton("-", -62, function()
        collapsed = not collapsed
        body.Visible = not collapsed
        main.Size = collapsed and UDim2.new(fullSize.X.Scale, fullSize.X.Offset, 0, 36) or fullSize
    end)
    barButton("X", -32, function()
        win:Destroy()
    end)

    -- Sidebar holds tab buttons, pages holds the content
    win.Sidebar = make("ScrollingFrame", {
        Position = UDim2.fromOffset(8, 4),
        Size = UDim2.new(0, 130, 1, -12),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 0,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, nil, body)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, nil, win.Sidebar)
    win.Pages = make("Frame", {
        Position = UDim2.new(0, 146, 0, 4),
        Size = UDim2.new(1, -154, 1, -12),
        BackgroundTransparency = 1,
    }, nil, body)

    -- Drag the window by its title bar
    local dragging, dragStart, startPos
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, startPos = true, input.Position, main.Position
        end
    end)
    win:_connect(UIS.InputChanged, function(input)
        local moving = input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
        if dragging and moving then
            local d = input.Position - dragStart
            main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    win:_connect(UIS.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    win:_connect(UIS.InputBegan, function(input, processed)
        if not processed and not UIS:GetFocusedTextBox() and input.KeyCode == win.ToggleKey then
            win:Toggle()
        end
    end)

    return win
end

-- ================= Window =================

function Window:_connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(self.Connections, c)
    return c
end

function Window:Toggle(state)
    if state == nil then
        state = not self.Visible
    end
    self.Visible = state
    self.Gui.Enabled = state
end

function Window:Destroy()
    for _, c in ipairs(self.Connections) do
        c:Disconnect()
    end
    table.clear(self.Connections)
    self.Gui:Destroy()
end

function Window:AddTab(name)
    local tab = setmetatable({ Window = self, Count = 0 }, Tab)
    tab.Button = make("TextButton", {
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = name,
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
    }, { BackgroundColor3 = "Element", TextColor3 = "SubText" }, self.Sidebar)
    corner(tab.Button)

    tab.Page = make("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
    }, { ScrollBarImageColor3 = "Stroke" }, self.Pages)
    make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, nil, tab.Page)
    make("UIPadding", {
        PaddingTop = UDim.new(0, 4),
        PaddingRight = UDim.new(0, 8),
        PaddingBottom = UDim.new(0, 4),
    }, nil, tab.Page)

    tab.Button.MouseButton1Click:Connect(function()
        self:SelectTab(tab)
    end)
    table.insert(self.Tabs, tab)
    if #self.Tabs == 1 then
        self:SelectTab(tab)
    end
    return tab
end

function Window:SelectTab(tab)
    for _, t in ipairs(self.Tabs) do
        local on = t == tab
        t.Page.Visible = on
        t.Button.BackgroundTransparency = on and 0 or 1
        theme(t.Button, "TextColor3", on and "Text" or "SubText")
    end
    self.CurrentTab = tab
end

-- ================= Tab elements =================

function Tab:AddSection(title)
    make("TextLabel", {
        Size = UDim2.new(1, 0, 0, 22),
        BackgroundTransparency = 1,
        LayoutOrder = slot(self),
        Text = title,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, { TextColor3 = "SubText" }, self.Page)
end

function Tab:AddLabel(o)
    if type(o) ~= "table" then
        o = { Text = tostring(o) }
    end
    local f = make("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BorderSizePixel = 0,
        LayoutOrder = slot(self),
    }, { BackgroundColor3 = "Element" }, self.Page)
    corner(f)
    make("UIPadding", {
        PaddingTop = UDim.new(0, 8),
        PaddingBottom = UDim.new(0, 8),
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
    }, nil, f)
    local lbl = make("TextLabel", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        Text = o.Text or "",
    }, { TextColor3 = o.Muted and "SubText" or "Text" }, f)
    return {
        Set = function(_, text)
            lbl.Text = tostring(text)
        end,
    }
end

function Tab:AddButton(o)
    local f = card(self, o.Desc and 50 or 38, true)
    f.AutoButtonColor = true
    label(f, o.Title, o.Desc, 12)
    f.MouseButton1Click:Connect(function()
        fire(o.Callback)
    end)
end

function Tab:AddToggle(o)
    local f = card(self, o.Desc and 50 or 38, true)
    label(f, o.Title, o.Desc, 60)
    local track = make("Frame", {
        Size = UDim2.fromOffset(38, 20),
        Position = UDim2.new(1, -50, 0.5, -10),
        BorderSizePixel = 0,
    }, { BackgroundColor3 = "Stroke" }, f)
    corner(track, 10)
    local knob = make("Frame", {
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.fromOffset(2, 2),
        BorderSizePixel = 0,
    }, { BackgroundColor3 = "Knob" }, track)
    corner(knob, 8)

    local state = o.Value == true
    local api = {}
    local function render(instant)
        theme(track, "BackgroundColor3", state and "Accent" or "Stroke")
        local goal = UDim2.fromOffset(state and 20 or 2, 2)
        if instant then
            knob.Position = goal
        else
            tween(knob, { Position = goal })
        end
    end

    function api:Set(v, silent)
        state = v == true
        render(false)
        if not silent then
            fire(o.Callback, state)
        end
    end

    function api:Get()
        return state
    end

    f.MouseButton1Click:Connect(function()
        api:Set(not state)
    end)
    render(true)
    return api
end

function Tab:AddSlider(o)
    local min, max, step = o.Min or 0, o.Max or 100, o.Step or 1
    local value = min
    local f = card(self, 52)

    make("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(12, 6),
        Size = UDim2.new(1, -84, 0, 18),
        Text = o.Title or "Slider",
        Font = Enum.Font.GothamMedium,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, { TextColor3 = "Text" }, f)
    local valLbl = make("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -72, 0, 6),
        Size = UDim2.fromOffset(60, 18),
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, { TextColor3 = "Accent" }, f)

    local hit = make("TextButton", {
        Position = UDim2.new(0, 12, 0, 30),
        Size = UDim2.new(1, -24, 0, 16),
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Text = "",
    }, nil, f)
    local bar = make("Frame", {
        Position = UDim2.new(0, 0, 0.5, -3),
        Size = UDim2.new(1, 0, 0, 6),
        BorderSizePixel = 0,
    }, { BackgroundColor3 = "Stroke" }, hit)
    corner(bar, 3)
    local fill = make("Frame", {
        Size = UDim2.fromScale(0, 1),
        BorderSizePixel = 0,
    }, { BackgroundColor3 = "Accent" }, bar)
    corner(fill, 3)

    local function setValue(v, silent)
        v = math.floor((v - min) / step + 0.5) * step + min
        value = tonumber(string.format("%.4f", math.clamp(v, min, max)))
        fill.Size = UDim2.fromScale((value - min) / (max - min), 1)
        valLbl.Text = tostring(value)
        if not silent then
            fire(o.Callback, value)
        end
    end

    local dragging = false
    local function fromMouse()
        local p = math.clamp((UIS:GetMouseLocation().X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        setValue(min + p * (max - min))
    end
    hit.MouseButton1Down:Connect(function()
        dragging = true
        fromMouse()
    end)
    self.Window:_connect(UIS.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            fromMouse()
        end
    end)
    self.Window:_connect(UIS.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    setValue(o.Value or min, true)
    local api = {}
    function api:Set(v, silent)
        setValue(v, silent)
    end
    function api:Get()
        return value
    end
    return api
end

function Tab:AddDropdown(o)
    local multi = o.Multi == true
    local value
    if multi then
        value = table.clone(o.Value or {})
    else
        value = o.Value
    end
    local items = {}

    local frame = make("Frame", {
        Size = UDim2.new(1, 0, 0, 38),
        AutomaticSize = Enum.AutomaticSize.Y,
        BorderSizePixel = 0,
        LayoutOrder = slot(self),
    }, { BackgroundColor3 = "Element" }, self.Page)
    corner(frame)
    make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, nil, frame)

    local head = make("TextButton", {
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Text = "",
        LayoutOrder = 1,
    }, nil, frame)
    label(head, o.Title, nil, 150)
    local valLbl = make("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -144, 0, 0),
        Size = UDim2.new(0, 132, 1, 0),
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, { TextColor3 = "SubText" }, head)

    local list = make("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Visible = false,
        LayoutOrder = 2,
    }, nil, frame)
    make("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, nil, list)
    make("UIPadding", {
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
        PaddingBottom = UDim.new(0, 6),
    }, nil, list)

    local function isOn(opt)
        if multi then
            return table.find(value, opt) ~= nil
        end
        return value == opt
    end

    local function refresh()
        if multi then
            valLbl.Text = #value > 0 and table.concat(value, ", ") or "None"
        else
            valLbl.Text = value ~= nil and tostring(value) or "None"
        end
        for _, it in ipairs(items) do
            theme(it.Button, "TextColor3", isOn(it.Option) and "Accent" or "Text")
        end
    end

    local function build(opts)
        for _, it in ipairs(items) do
            it.Button:Destroy()
        end
        items = {}
        for i, opt in ipairs(opts) do
            local b = make("TextButton", {
                Size = UDim2.new(1, 0, 0, 26),
                BackgroundTransparency = 1,
                AutoButtonColor = false,
                Text = tostring(opt),
                Font = Enum.Font.Gotham,
                TextSize = 13,
                TextXAlignment = Enum.TextXAlignment.Left,
                LayoutOrder = i,
            }, { TextColor3 = "Text" }, list)
            items[i] = { Option = opt, Button = b }
            b.MouseButton1Click:Connect(function()
                if multi then
                    local idx = table.find(value, opt)
                    if idx then
                        table.remove(value, idx)
                    else
                        table.insert(value, opt)
                    end
                else
                    value = opt
                    list.Visible = false
                end
                refresh()
                fire(o.Callback, multi and table.clone(value) or value)
            end)
        end
        refresh()
    end

    head.MouseButton1Click:Connect(function()
        list.Visible = not list.Visible
    end)
    build(o.Options or {})

    local api = {}
    function api:Get()
        return multi and table.clone(value) or value
    end
    function api:Set(v, silent)
        value = multi and table.clone(v or {}) or v
        refresh()
        if not silent then
            fire(o.Callback, multi and table.clone(value) or value)
        end
    end
    function api:Refresh(newOptions)
        build(newOptions or {})
    end
    return api
end

function Tab:AddInput(o)
    local f = card(self, o.Desc and 50 or 38)
    label(f, o.Title, o.Desc, 150)
    local last = o.Value
    local box = make("TextBox", {
        Position = UDim2.new(1, -138, 0.5, -12),
        Size = UDim2.fromOffset(126, 24),
        Text = tostring(o.Value or ""),
        PlaceholderText = o.Placeholder or "",
        ClearTextOnFocus = false,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        BorderSizePixel = 0,
    }, { BackgroundColor3 = "Window", TextColor3 = "Text", PlaceholderColor3 = "SubText" }, f)
    corner(box, 5)

    box.FocusLost:Connect(function()
        local v = box.Text
        if o.Numeric then
            v = tonumber(v)
            if v == nil then
                box.Text = tostring(last or "")
                return
            end
        end
        last = v
        fire(o.Callback, v)
    end)

    local api = {}
    function api:Get()
        return last
    end
    function api:Set(v)
        last = v
        box.Text = tostring(v or "")
    end
    return api
end

function Tab:AddKeybind(o)
    local f = card(self, o.Desc and 50 or 38)
    label(f, o.Title, o.Desc, 112)
    local key = o.Value or Enum.KeyCode.Unknown
    local listening = false
    local btn = make("TextButton", {
        Position = UDim2.new(1, -100, 0.5, -12),
        Size = UDim2.fromOffset(88, 24),
        Text = keyName(key),
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        AutoButtonColor = false,
        BorderSizePixel = 0,
    }, { BackgroundColor3 = "Window", TextColor3 = "Accent" }, f)
    corner(btn, 5)

    btn.MouseButton1Click:Connect(function()
        listening = true
        btn.Text = "..."
    end)

    self.Window:_connect(UIS.InputBegan, function(input, processed)
        if listening then
            if input.UserInputType == Enum.UserInputType.Keyboard then
                listening = false
                key = input.KeyCode
                btn.Text = keyName(key)
                fire(o.OnChange, key)
            end
            return
        end
        local typing = UIS:GetFocusedTextBox() ~= nil
        if not processed and not typing and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == key then
            fire(o.Callback, key)
        end
    end)

    return {
        Get = function()
            return key
        end,
        Set = function(_, k)
            key = k
            btn.Text = keyName(k)
        end,
    }
end


-- =====================================================================
--  ANTI-AFK MENU  (built on the LightUI library above)
-- =====================================================================

local VirtualUser = game:GetService("VirtualUser")
local okVIM, VIM = pcall(function()
    return game:GetService("VirtualInputManager")
end)
if not okVIM then
    VIM = nil
end

local UI = Library
local LocalPlayer = Players.LocalPlayer
local YIELD_SECONDS = 15 -- after your last input, scheduled actions wait this long

-- ---------- settings and state ----------
local Settings = {
    Enabled = true,
    IdleGuard = true,  -- answer Roblox's idle warning right away
    Interval = 60,     -- seconds between scheduled actions
    Randomize = true,  -- vary each wait by about 30%
    SkipTyping = true,
    SkipDead = true,
    YieldToInput = true,
    TapKey = Enum.KeyCode.Unknown,
    Actions = {
        Jump = true,
        Walk = true,
        Camera = false,
        RightClick = true,
        KeyTap = false,
    },
}
local ACTION_ORDER = { "Jump", "Walk", "Camera", "RightClick", "KeyTap" }

local Stats = {
    Actions = 0,
    Skipped = 0,
    Failed = 0,
    IdleBlocked = 0,
    LastAction = "none yet",
}

local alive = true
local connections = {}
local enabledSince = Settings.Enabled and os.clock() or nil
local lastInput = os.clock()
local ignoreInputUntil = 0 -- input we generate ourselves shouldn't count as yours
local nextActionAt = 0
local statusLabel, infoLabel

-- ---------- helpers ----------
local function getHumanoid()
    local char = LocalPlayer.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function scheduleNext()
    local wait = Settings.Interval
    if Settings.Randomize then
        wait = wait * (0.7 + math.random() * 0.6)
    end
    nextActionAt = os.clock() + wait
end

local function fmtTime(sec)
    sec = math.floor(sec)
    return string.format("%02d:%02d:%02d", sec // 3600, (sec % 3600) // 60, sec % 60)
end

local function rightClick()
    local cam = workspace.CurrentCamera
    local center = cam and cam.ViewportSize / 2 or Vector2.new(0, 0)
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(center)
end

-- Returns why a scheduled action should wait right now, or nil if it can run
local function skipReason()
    local hum = getHumanoid()
    if Settings.SkipDead and (not hum or hum.Health <= 0) then
        return "not spawned or dead"
    end
    if Settings.SkipTyping and UIS:GetFocusedTextBox() then
        return "you're typing"
    end
    if Settings.YieldToInput and os.clock() - lastInput < YIELD_SECONDS then
        return "you're active"
    end
    return nil
end

-- ---------- actions ----------
-- Each one returns false when it chose not to act, so it counts as skipped
local ActionFns = {}

function ActionFns.Jump()
    local hum = getHumanoid()
    if not hum then
        return false
    end
    hum.Jump = true
end

function ActionFns.Walk()
    local hum = getHumanoid()
    if not hum or hum.MoveDirection.Magnitude > 0 then
        return false -- you're already moving, so leave the controls alone
    end
    local side = math.random() < 0.5 and -1 or 1
    hum:Move(Vector3.new(side, 0, 0), true) -- relative to the camera: left or right
    task.delay(0.4, function()
        if hum.Parent then
            hum:Move(Vector3.zero, true)
        end
    end)
end

function ActionFns.Camera()
    local cam = workspace.CurrentCamera
    if not cam then
        return false
    end
    local turn = math.rad(math.random(4, 10)) * (math.random() < 0.5 and -1 or 1)
    cam.CFrame = cam.CFrame * CFrame.Angles(0, turn, 0)
end

function ActionFns.RightClick()
    rightClick()
end

function ActionFns.KeyTap()
    if not VIM or Settings.TapKey == Enum.KeyCode.Unknown then
        return false
    end
    VIM:SendKeyEvent(true, Settings.TapKey, false, game)
    task.wait(0.05)
    VIM:SendKeyEvent(false, Settings.TapKey, false, game)
end

-- manual = true skips the safety checks (used by the "Run one action now" button)
local function performAction(manual)
    if not manual then
        local reason = skipReason()
        if reason then
            Stats.Skipped += 1
            Stats.LastAction = "skipped (" .. reason .. ")"
            return
        end
    end

    local pool = {}
    for _, name in ipairs(ACTION_ORDER) do
        if Settings.Actions[name] then
            table.insert(pool, name)
        end
    end
    if #pool == 0 then
        Stats.LastAction = "no actions enabled"
        return
    end

    local name = pool[math.random(#pool)]
    ignoreInputUntil = os.clock() + 0.5
    local ok, result = pcall(ActionFns[name])
    if not ok then
        Stats.Failed += 1
        Stats.LastAction = name .. " failed"
        warn("[Anti-AFK] " .. name .. ": " .. tostring(result))
    elseif result == false then
        Stats.Skipped += 1
        Stats.LastAction = name .. " skipped"
    else
        Stats.Actions += 1
        Stats.LastAction = name
    end
end

-- ---------- window ----------
local win = UI:CreateWindow({
    Title = "Anti-AFK",
    Size = UDim2.fromOffset(560, 380),
    Theme = "Dark",
    ToggleKey = Enum.KeyCode.RightShift,
})

local function unload()
    alive = false
    Settings.Enabled = false
    for _, c in ipairs(connections) do
        c:Disconnect()
    end
    table.clear(connections)
    win:Destroy()
    local holder = UI._holder
    if holder and holder.Parent then
        holder.Parent:Destroy() -- the notification ScreenGui
    end
end

local function refresh()
    -- LightUI's X button destroys the window, so treat that as unload
    if not win.Gui.Parent then
        unload()
        return
    end

    local now = os.clock()
    if Settings.Enabled then
        local nextIn = math.max(0, math.ceil(nextActionAt - now))
        statusLabel:Set(string.format("ON  |  next action in %ds", nextIn))
    else
        statusLabel:Set("OFF  |  Roblox can kick you for idling")
    end
    infoLabel:Set(string.format(
        "Uptime %s  |  last input %ds ago\nActions %d  |  Skipped %d  |  Failed %d\nIdle warnings blocked %d  |  Last: %s",
        enabledSince and fmtTime(now - enabledSince) or "--:--:--",
        math.floor(now - lastInput),
        Stats.Actions, Stats.Skipped, Stats.Failed,
        Stats.IdleBlocked, Stats.LastAction
    ))
end

-- ---------- Main tab ----------
local mainTab = win:AddTab("Main")
mainTab:AddSection("Status")
statusLabel = mainTab:AddLabel({ Text = "" })
infoLabel = mainTab:AddLabel({ Text = "", Muted = true })

mainTab:AddSection("Controls")
local enabledToggle = mainTab:AddToggle({
    Title = "Anti-AFK",
    Desc = "Keeps you from being kicked for idling",
    Value = Settings.Enabled,
    Callback = function(v)
        Settings.Enabled = v
        if v then
            enabledSince = os.clock()
            scheduleNext()
            UI:Notify({ Title = "Anti-AFK on", Content = "Keeping your session active.", Duration = 3 })
        else
            enabledSince = nil
            UI:Notify({ Title = "Anti-AFK off", Content = "Roblox's idle kick is back on.", Duration = 3 })
        end
    end,
})
mainTab:AddToggle({
    Title = "Idle warning guard",
    Desc = "Answers Roblox's idle warning right away",
    Value = Settings.IdleGuard,
    Callback = function(v)
        Settings.IdleGuard = v
    end,
})
mainTab:AddKeybind({
    Title = "Toggle key",
    Desc = "Press to turn anti-AFK on or off",
    Value = Enum.KeyCode.F6,
    Callback = function()
        enabledToggle:Set(not Settings.Enabled)
    end,
})

mainTab:AddSection("Tools")
mainTab:AddButton({
    Title = "Run one action now",
    Desc = "Test the action picker without waiting for the timer",
    Callback = function()
        performAction(true)
        UI:Notify({ Title = "Test action", Content = Stats.LastAction, Duration = 3 })
    end,
})
mainTab:AddButton({
    Title = "Reset stats",
    Desc = "Clear the counters",
    Callback = function()
        Stats.Actions, Stats.Skipped, Stats.Failed, Stats.IdleBlocked = 0, 0, 0, 0
        Stats.LastAction = "none yet"
    end,
})

-- ---------- Actions tab ----------
local actionsTab = win:AddTab("Actions")
actionsTab:AddSection("Pick from these (one is chosen at random)")
actionsTab:AddToggle({
    Title = "Jump",
    Desc = "Hops in place",
    Value = Settings.Actions.Jump,
    Callback = function(v) Settings.Actions.Jump = v end,
})
actionsTab:AddToggle({
    Title = "Walk a little",
    Desc = "Steps left or right, then stops. Waits if you're moving",
    Value = Settings.Actions.Walk,
    Callback = function(v) Settings.Actions.Walk = v end,
})
actionsTab:AddToggle({
    Title = "Camera nudge",
    Desc = "Turns the camera a few degrees",
    Value = Settings.Actions.Camera,
    Callback = function(v) Settings.Actions.Camera = v end,
})
actionsTab:AddToggle({
    Title = "Right-click",
    Desc = "Silent click that counts as activity",
    Value = Settings.Actions.RightClick,
    Callback = function(v) Settings.Actions.RightClick = v end,
})
actionsTab:AddToggle({
    Title = "Tap a key",
    Desc = "Presses the key chosen below",
    Value = Settings.Actions.KeyTap,
    Callback = function(v) Settings.Actions.KeyTap = v end,
})
actionsTab:AddSection("Key for \"Tap a key\"")
actionsTab:AddKeybind({
    Title = "Tap key",
    Desc = "Click, then press the key you want tapped",
    Value = Settings.TapKey,
    OnChange = function(key)
        Settings.TapKey = key
    end,
})

-- ---------- Settings tab ----------
local settingsTab = win:AddTab("Settings")
settingsTab:AddSection("Timing")
settingsTab:AddSlider({
    Title = "Interval (seconds)",
    Min = 10,
    Max = 600,
    Step = 5,
    Value = Settings.Interval,
    Callback = function(v)
        Settings.Interval = v
    end,
})
settingsTab:AddToggle({
    Title = "Randomize interval",
    Desc = "Varies each wait by about 30% so it looks less robotic",
    Value = Settings.Randomize,
    Callback = function(v) Settings.Randomize = v end,
})

settingsTab:AddSection("Don't interrupt me")
settingsTab:AddToggle({
    Title = "Skip while typing",
    Desc = "Pauses while a chat or text box is focused",
    Value = Settings.SkipTyping,
    Callback = function(v) Settings.SkipTyping = v end,
})
settingsTab:AddToggle({
    Title = "Skip while dead",
    Desc = "Pauses when you're dead or not spawned",
    Value = Settings.SkipDead,
    Callback = function(v) Settings.SkipDead = v end,
})
settingsTab:AddToggle({
    Title = "Yield to my input",
    Desc = "Pauses for 15 s after you press a key or move the mouse",
    Value = Settings.YieldToInput,
    Callback = function(v) Settings.YieldToInput = v end,
})

settingsTab:AddSection("Appearance")
settingsTab:AddDropdown({
    Title = "Theme",
    Options = { "Dark", "Light", "Amber" },
    Value = "Dark",
    Callback = function(v)
        UI:SetTheme(v)
    end,
})

settingsTab:AddSection("Exit")
settingsTab:AddButton({
    Title = "Unload",
    Desc = "Stop everything and remove the menu",
    Callback = unload,
})

-- ---------- background work ----------
-- Roblox fires LocalPlayer.Idled when you've been inactive for a long stretch.
-- Answering it with a click resets the timer before the kick happens.
table.insert(connections, LocalPlayer.Idled:Connect(function()
    if Settings.Enabled and Settings.IdleGuard then
        ignoreInputUntil = os.clock() + 0.5
        pcall(rightClick)
        Stats.IdleBlocked += 1
        UI:Notify({ Title = "Idle warning blocked", Content = "Roblox was told you're still here.", Duration = 3 })
    end
end))

-- Track your own input so "Yield to my input" knows when you're active
table.insert(connections, UIS.InputBegan:Connect(function()
    if os.clock() >= ignoreInputUntil then
        lastInput = os.clock()
    end
end))
table.insert(connections, UIS.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement and os.clock() >= ignoreInputUntil then
        lastInput = os.clock()
    end
end))

if Settings.Enabled then
    scheduleNext()
end

task.spawn(function()
    while alive do
        task.wait(0.5)
        if Settings.Enabled and os.clock() >= nextActionAt then
            local ok, err = pcall(performAction, false)
            if not ok then
                warn("[Anti-AFK] " .. tostring(err))
            end
            scheduleNext()
        end
    end
end)

task.spawn(function()
    while alive do
        local ok, err = pcall(refresh)
        if not ok then
            warn("[Anti-AFK] " .. tostring(err))
        end
        task.wait(1)
    end
end)

UI:Notify({ Title = "Anti-AFK loaded", Content = "F6 toggles it. RightShift hides the menu.", Duration = 5 })
