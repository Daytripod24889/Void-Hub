-- VoidSpy_Delta.lua — RemoteSpy passivo, janela exclusiva pra Delta mobile.
-- Só LÊ: engancha __namecall e registra FireServer/InvokeServer. Não dispara nada.
-- Uso: execute, pesque 1 peixe INTEIRO na mão (cast -> shake -> reel -> PEGA), toque Copiar e mande.
-- Botões: Copiar · Esconder (vira bolha, toca pra voltar) · Fechar (para de capturar e destrói).

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local LP = Players.LocalPlayer

-- capacidades do executor (Delta tem todas)
local hookmetamethod = hookmetamethod
local getnamecallmethod = getnamecallmethod
local setclipboardFn = (setclipboard or (syn and syn.write_clipboard) or toclipboard)
local gethuiFn = gethui

if not (hookmetamethod and getnamecallmethod) then
    warn("[VOID SPY] executor sem hookmetamethod/getnamecallmethod — nao da pra capturar.")
    return
end

-- limpa instancia anterior
if getgenv().VoidSpyDelta then
    pcall(function() getgenv().VoidSpyDelta.gui:Destroy() end)
    pcall(function() getgenv().VoidSpyDelta.logging = false end)
    getgenv().VoidSpyDelta = nil
end

--==================================================================================================
-- estado + formatacao
--==================================================================================================
local captured, order = {}, {}
local STATE = { logging = true, gui = nil }
getgenv().VoidSpyDelta = STATE

local function fmtArg(v)
    local ty = typeof(v)
    if ty == "string" then
        if #v > 30 then v = v:sub(1, 30) .. "..." end
        return 'str:"' .. v .. '"'
    elseif ty == "number" then
        return "num:" .. tostring(v)
    elseif ty == "boolean" then
        return "bool:" .. tostring(v)
    elseif ty == "Instance" then
        return "Inst:" .. v.ClassName .. "(" .. v.Name .. ")"
    elseif ty == "Vector3" then
        return string.format("vec3(%.1f, %.1f, %.1f)", v.X, v.Y, v.Z)
    elseif ty == "Vector2" then
        return string.format("vec2(%.1f, %.1f)", v.X, v.Y)
    elseif ty == "CFrame" then
        local p = v.Position
        return string.format("cframe@(%.1f, %.1f, %.1f)", p.X, p.Y, p.Z)
    elseif ty == "table" then
        return "table"
    else
        return ty
    end
end

local function summ(packed)
    local parts = {}
    for i = 1, packed.n do
        parts[#parts + 1] = fmtArg(packed[i])
    end
    return "(" .. table.concat(parts, ", ") .. ")"
end

--==================================================================================================
-- cores / tema (mobile)
--==================================================================================================
local C = {
    bg0 = Color3.fromRGB(12, 12, 20),
    bg1 = Color3.fromRGB(20, 20, 32),
    bg2 = Color3.fromRGB(28, 28, 44),
    line = Color3.fromRGB(170, 100, 255),
    text = Color3.fromRGB(235, 236, 244),
    sub = Color3.fromRGB(150, 150, 175),
    accent = Color3.fromRGB(80, 220, 255),
    good = Color3.fromRGB(96, 220, 140),
    warn = Color3.fromRGB(240, 196, 96),
    bad = Color3.fromRGB(240, 96, 112),
}
local FONT = Enum.Font.GothamMedium
local FONTB = Enum.Font.GothamBold
local FONTC = Enum.Font.Code

local function corner(p, r)
    local u = Instance.new("UICorner")
    u.CornerRadius = UDim.new(0, r or 10)
    u.Parent = p
    return u
end
local function stroke(p, col, trn)
    local s = Instance.new("UIStroke")
    s.Color = col or C.line
    s.Thickness = 1
    s.Transparency = trn or 0
    s.Parent = p
    return s
end

--==================================================================================================
-- gui
--==================================================================================================
local gui = Instance.new("ScreenGui")
gui.Name = "VoidSpyDelta"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
do
    local ok = false
    if gethuiFn then
        ok = pcall(function() gui.Parent = gethuiFn() end)
    end
    if not ok or not gui.Parent then
        ok = pcall(function() gui.Parent = CoreGui end)
    end
    if not ok or not gui.Parent then
        gui.Parent = LP:WaitForChild("PlayerGui")
    end
end
STATE.gui = gui

-- dimensoes relativas ao viewport (mobile)
local cam = Workspace.CurrentCamera
local vp = (cam and cam.ViewportSize) or Vector2.new(390, 844)
local W = math.clamp(math.floor(vp.X * 0.92), 280, 460)
local H = math.clamp(math.floor(vp.Y * 0.60), 320, 620)

local win = Instance.new("Frame")
win.Name = "Window"
win.BackgroundColor3 = C.bg0
win.BorderSizePixel = 0
win.Size = UDim2.fromOffset(W, H)
win.Position = UDim2.fromOffset(math.floor((vp.X - W) / 2), math.floor((vp.Y - H) / 2))
win.Active = true
win.Parent = gui
corner(win, 14)
stroke(win, C.line, 0.3)

-- barra de titulo (area de drag)
local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.BackgroundColor3 = C.bg1
titleBar.BorderSizePixel = 0
titleBar.Size = UDim2.new(1, 0, 0, 52)
titleBar.Active = true
titleBar.Parent = win
corner(titleBar, 14)

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.new(0, 14, 0, 6)
title.Size = UDim2.new(1, -28, 0, 22)
title.Font = FONTB
title.Text = "VOID SPY — 0"
title.TextSize = 16
title.TextColor3 = C.accent
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = titleBar

local hint = Instance.new("TextLabel")
hint.BackgroundTransparency = 1
hint.Position = UDim2.new(0, 14, 0, 28)
hint.Size = UDim2.new(1, -28, 0, 18)
hint.Font = FONT
hint.Text = "pesque 1 peixe INTEIRO na mao (cast -> shake -> reel -> pega)"
hint.TextSize = 11
hint.TextColor3 = C.sub
hint.TextXAlignment = Enum.TextXAlignment.Left
hint.TextTruncate = Enum.TextTruncate.AtEnd
hint.Parent = titleBar

-- lista de capturas
local scroll = Instance.new("ScrollingFrame")
scroll.Name = "List"
scroll.BackgroundColor3 = C.bg0
scroll.BackgroundTransparency = 0.4
scroll.BorderSizePixel = 0
scroll.Position = UDim2.new(0, 10, 0, 60)
scroll.Size = UDim2.new(1, -20, 1, -60 - 56)
scroll.ScrollBarThickness = 4
scroll.ScrollBarImageColor3 = C.accent
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.ScrollingDirection = Enum.ScrollingDirection.Y
scroll.Parent = win
corner(scroll, 8)
do
    local lay = Instance.new("UIListLayout")
    lay.Padding = UDim.new(0, 5)
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    lay.Parent = scroll
    local p = Instance.new("UIPadding")
    p.PaddingTop = UDim.new(0, 6)
    p.PaddingBottom = UDim.new(0, 6)
    p.PaddingLeft = UDim.new(0, 6)
    p.PaddingRight = UDim.new(0, 6)
    p.Parent = scroll
end

-- barra de botoes (3, touch-friendly)
local bar = Instance.new("Frame")
bar.Name = "ButtonBar"
bar.BackgroundTransparency = 1
bar.Position = UDim2.new(0, 10, 1, -48)
bar.Size = UDim2.new(1, -20, 0, 40)
bar.Parent = win
do
    local bl = Instance.new("UIListLayout")
    bl.FillDirection = Enum.FillDirection.Horizontal
    bl.HorizontalAlignment = Enum.HorizontalAlignment.Center
    bl.VerticalAlignment = Enum.VerticalAlignment.Center
    bl.Padding = UDim.new(0, 8)
    bl.SortOrder = Enum.SortOrder.LayoutOrder
    bl.Parent = bar
end

local function mkBtn(txt, col, ord)
    local b = Instance.new("TextButton")
    b.BackgroundColor3 = col
    b.AutoButtonColor = true
    b.Size = UDim2.new(1 / 3, -6, 1, 0)
    b.LayoutOrder = ord
    b.Font = FONTB
    b.Text = txt
    b.TextSize = 15
    b.TextColor3 = C.bg0
    b.Parent = bar
    corner(b, 8)
    return b
end

local copyBtn = mkBtn("Copiar", C.good, 1)
local hideBtn = mkBtn("Esconder", C.warn, 2)
local closeBtn = mkBtn("Fechar", C.bad, 3)

-- bolha de restaurar (aparece ao Esconder)
local bubble = Instance.new("TextButton")
bubble.Name = "RestoreBubble"
bubble.BackgroundColor3 = C.bg1
bubble.AutoButtonColor = false
bubble.Size = UDim2.fromOffset(56, 56)
bubble.Position = UDim2.new(0, 16, 0, 120)
bubble.Text = "SPY"
bubble.Font = FONTB
bubble.TextSize = 15
bubble.TextColor3 = C.accent
bubble.Visible = false
bubble.Active = true
bubble.Parent = gui
corner(bubble, 28)
stroke(bubble, C.line, 0.1)

--==================================================================================================
-- drag (touch + mouse) — compartilhado
--==================================================================================================
local DRAG = { handler = nil }
UserInputService.InputChanged:Connect(function(i)
    if DRAG.handler and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
        DRAG.handler(i.Position)
    end
end)
UserInputService.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
        DRAG.handler = nil
    end
end)

local function makeDraggable(target, grip)
    grip.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
            local ds = i.Position
            local sp = target.Position
            DRAG.handler = function(p)
                local d = p - ds
                target.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
            end
        end
    end)
end
makeDraggable(win, titleBar)

-- bolha: arrasta OU toca pra voltar (distingue por movimento)
do
    local moved = false
    bubble.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
            moved = false
            local ds = i.Position
            local sp = bubble.Position
            DRAG.handler = function(p)
                local d = p - ds
                if math.abs(d.X) + math.abs(d.Y) > 6 then moved = true end
                bubble.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
            end
        end
    end)
    bubble.InputEnded:Connect(function(i)
        if (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) and not moved then
            win.Visible = true
            bubble.Visible = false
        end
    end)
end

--==================================================================================================
-- render + dump
--==================================================================================================
local rows = {}
local function render()
    for idx, key in ipairs(order) do
        local e = captured[key]
        local r = rows[key]
        if not r then
            r = Instance.new("TextLabel")
            r.BackgroundColor3 = C.bg2
            r.BorderSizePixel = 0
            r.Size = UDim2.new(1, 0, 0, 20)
            r.AutomaticSize = Enum.AutomaticSize.Y
            r.Font = FONTC
            r.TextSize = 11
            r.TextColor3 = C.text
            r.TextXAlignment = Enum.TextXAlignment.Left
            r.TextYAlignment = Enum.TextYAlignment.Top
            r.TextWrapped = true
            r.LayoutOrder = idx
            r.Parent = scroll
            corner(r, 6)
            local p = Instance.new("UIPadding")
            p.PaddingTop = UDim.new(0, 4)
            p.PaddingBottom = UDim.new(0, 4)
            p.PaddingLeft = UDim.new(0, 6)
            p.PaddingRight = UDim.new(0, 6)
            p.Parent = r
            rows[key] = r
        end
        r.Text = string.format("[%s] x%d\n%s\n  args %s", e.method, e.count, e.path, e.args or "()")
    end
    title.Text = "VOID SPY — " .. #order
end

local function dumpText()
    local l = {}
    l[#l + 1] = "# VOID SPY captura (Fisch)"
    l[#l + 1] = "# placeId=" .. tostring(game.PlaceId) .. "  capturas=" .. tostring(#order)
    for _, key in ipairs(order) do
        local e = captured[key]
        l[#l + 1] = string.format("[%s] %s  args=%s  (x%d)", e.method, e.path, e.args or "()", e.count)
    end
    return table.concat(l, "\n")
end

copyBtn.MouseButton1Click:Connect(function()
    if setclipboardFn then
        local ok = pcall(setclipboardFn, dumpText())
        title.Text = ok and ("copiado! (" .. #order .. ")") or "falha ao copiar — printei no console"
        if not ok then print(dumpText()) end
    else
        print(dumpText())
        title.Text = "sem clipboard — printei no console"
    end
end)

hideBtn.MouseButton1Click:Connect(function()
    win.Visible = false
    bubble.Visible = true
end)

closeBtn.MouseButton1Click:Connect(function()
    STATE.logging = false
    pcall(function() gui:Destroy() end)
    getgenv().VoidSpyDelta = nil
end)

--==================================================================================================
-- hook (passivo)
--==================================================================================================
local old
old = hookmetamethod(game, "__namecall", function(self, ...)
    if STATE.logging then
        local ok, m = pcall(getnamecallmethod)
        if ok and (m == "FireServer" or m == "InvokeServer") and typeof(self) == "Instance" then
            local ok2, path = pcall(function() return self:GetFullName() end)
            if ok2 then
                local key = path .. "|" .. m
                local e = captured[key]
                if not e then
                    e = { path = path, method = m, count = 0 }
                    captured[key] = e
                    order[#order + 1] = key
                end
                e.count = e.count + 1
                e.args = summ(table.pack(...))
            end
        end
    end
    return old(self, ...)
end)

task.spawn(function()
    while STATE.logging and gui.Parent do
        pcall(render)
        task.wait(0.4)
    end
end)

print("[VOID SPY] ativo (Delta). Pesque 1 peixe inteiro na mao, depois Copiar e manda.")
