-- RemoteSpy.lua — captura FireServer/InvokeServer e mostra na tela. Passivo: só lê.
-- Uso: execute, depois pesque 1x na mão (ou rode um script que funcione). Copie a lista e mande.
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local LP = Players.LocalPlayer

local hookmetamethod = hookmetamethod
local getnamecallmethod = getnamecallmethod
local setclipboardFn = (setclipboard or (syn and syn.write_clipboard) or (toclipboard))

if not (hookmetamethod and getnamecallmethod) then
    warn("[VOID SPY] teu executor não tem hookmetamethod/getnamecallmethod — não dá pra espionar nele.")
    return
end

if getgenv().VoidSpy then
    pcall(function() getgenv().VoidSpy:Destroy() end)
    getgenv().VoidSpy = nil
end

local captured = {}   -- key -> {path, method, count, args}
local order = {}
local logging = true

local function summ(packed)
    local parts = {}
    for i = 1, packed.n do
        local v = packed[i]
        local ty = typeof(v)
        local s
        if ty == "string" then
            s = 'str:"' .. (#v > 28 and v:sub(1, 28) .. "…" or v) .. '"'
        elseif ty == "number" then s = "num:" .. tostring(v)
        elseif ty == "boolean" then s = "bool:" .. tostring(v)
        elseif ty == "Instance" then s = "Inst:" .. v.ClassName .. "(" .. v.Name .. ")"
        elseif ty == "Vector3" then s = "vec3"
        elseif ty == "CFrame" then s = "cframe"
        elseif ty == "table" then s = "table"
        else s = ty end
        parts[#parts + 1] = s
    end
    return "(" .. table.concat(parts, ", ") .. ")"
end

-- UI
local gui = Instance.new("ScreenGui")
gui.Name = "VoidSpy"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() gui.Parent = (gethui and gethui()) or CoreGui end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end
getgenv().VoidSpy = gui

local win = Instance.new("Frame")
win.BackgroundColor3 = Color3.fromRGB(14, 14, 22)
win.BorderSizePixel = 0
win.Size = UDim2.new(0, 360, 0, 300)
win.Position = UDim2.new(0.5, -180, 0.5, -150)
win.Parent = gui
Instance.new("UICorner", win).CornerRadius = UDim.new(0, 10)
local st = Instance.new("UIStroke", win); st.Color = Color3.fromRGB(170, 100, 255); st.Transparency = 0.3

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.new(0, 10, 0, 6)
title.Size = UDim2.new(1, -20, 0, 20)
title.Font = Enum.Font.GothamBold
title.Text = "VOID SPY — remotes capturados: 0"
title.TextSize = 13
title.TextColor3 = Color3.fromRGB(80, 220, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = win

local hint = Instance.new("TextLabel")
hint.BackgroundTransparency = 1
hint.Position = UDim2.new(0, 10, 0, 26)
hint.Size = UDim2.new(1, -20, 0, 16)
hint.Font = Enum.Font.Gotham
hint.Text = "pesque 1x na mão ou rode o script que funciona"
hint.TextSize = 10
hint.TextColor3 = Color3.fromRGB(150, 150, 170)
hint.TextXAlignment = Enum.TextXAlignment.Left
hint.Parent = win

local scroll = Instance.new("ScrollingFrame")
scroll.BackgroundColor3 = Color3.fromRGB(10, 10, 16)
scroll.BorderSizePixel = 0
scroll.Position = UDim2.new(0, 8, 0, 46)
scroll.Size = UDim2.new(1, -16, 1, -84)
scroll.ScrollBarThickness = 3
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.Parent = win
Instance.new("UICorner", scroll).CornerRadius = UDim.new(0, 6)
local lay = Instance.new("UIListLayout", scroll); lay.Padding = UDim.new(0, 4); lay.SortOrder = Enum.SortOrder.LayoutOrder
local pd = Instance.new("UIPadding", scroll); pd.PaddingTop = UDim.new(0, 6); pd.PaddingBottom = UDim.new(0, 6); pd.PaddingLeft = UDim.new(0, 6); pd.PaddingRight = UDim.new(0, 6)

local function mkBtn(txt, x, w, col)
    local b = Instance.new("TextButton")
    b.BackgroundColor3 = col
    b.Position = UDim2.new(0, x, 1, -32)
    b.Size = UDim2.new(0, w, 0, 26)
    b.Font = Enum.Font.GothamSemibold
    b.Text = txt
    b.TextSize = 12
    b.TextColor3 = Color3.fromRGB(10, 10, 16)
    b.Parent = win
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end
local copyBtn = mkBtn("Copiar", 8, 110, Color3.fromRGB(96, 220, 140))
local clearBtn = mkBtn("Limpar", 126, 110, Color3.fromRGB(240, 196, 96))
local closeBtn = mkBtn("Fechar", 244, 108, Color3.fromRGB(240, 96, 112))

-- drag
do
    local dragging, ds, sp
    title.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true; ds = i.Position; sp = win.Position
        end
    end)
    game:GetService("UserInputService").InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - ds
            win.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
        end
    end)
    game:GetService("UserInputService").InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
end

local rows = {}
local function render()
    for _, key in ipairs(order) do
        local e = captured[key]
        local r = rows[key]
        if not r then
            r = Instance.new("TextLabel")
            r.BackgroundColor3 = Color3.fromRGB(22, 22, 34)
            r.BorderSizePixel = 0
            r.Size = UDim2.new(1, 0, 0, 20)
            r.AutomaticSize = Enum.AutomaticSize.Y
            r.Font = Enum.Font.Code
            r.TextSize = 10
            r.TextColor3 = Color3.fromRGB(230, 230, 240)
            r.TextXAlignment = Enum.TextXAlignment.Left
            r.TextYAlignment = Enum.TextYAlignment.Top
            r.TextWrapped = true
            r.Parent = scroll
            Instance.new("UICorner", r).CornerRadius = UDim.new(0, 4)
            local p = Instance.new("UIPadding", r); p.PaddingTop = UDim.new(0, 3); p.PaddingBottom = UDim.new(0, 3); p.PaddingLeft = UDim.new(0, 5); p.PaddingRight = UDim.new(0, 5)
            rows[key] = r
        end
        r.Text = ("[%s] x%d\n%s\n  args %s"):format(e.method, e.count, e.path, e.args or "()")
    end
    title.Text = "VOID SPY — remotes capturados: " .. #order
end

local function dumpText()
    local lines = { "# VOID SPY captura" }
    for _, key in ipairs(order) do
        local e = captured[key]
        lines[#lines + 1] = ("[%s] %s  args=%s  (x%d)"):format(e.method, e.path, e.args or "()", e.count)
    end
    return table.concat(lines, "\n")
end

copyBtn.MouseButton1Click:Connect(function()
    if setclipboardFn then pcall(setclipboardFn, dumpText()) end
    title.Text = "VOID SPY — copiado! (" .. #order .. ")"
end)
clearBtn.MouseButton1Click:Connect(function()
    for _, r in pairs(rows) do r:Destroy() end
    rows = {}; captured = {}; order = {}
    render()
end)
closeBtn.MouseButton1Click:Connect(function()
    logging = false
    gui:Destroy()
    getgenv().VoidSpy = nil
end)

-- HOOK (passivo)
local old
old = hookmetamethod(game, "__namecall", function(self, ...)
    if logging then
        local ok, m = pcall(getnamecallmethod)
        if ok and (m == "FireServer" or m == "InvokeServer") and typeof(self) == "Instance" then
            local ok2, path = pcall(function() return self:GetFullName() end)
            if ok2 then
                local key = path .. "|" .. m
                local e = captured[key]
                if not e then e = { path = path, method = m, count = 0 } captured[key] = e order[#order + 1] = key end
                e.count = e.count + 1
                e.args = summ(table.pack(...))
            end
        end
    end
    return old(self, ...)
end)

task.spawn(function()
    while logging and gui.Parent do
        pcall(render)
        task.wait(0.5)
    end
end)

print("[VOID SPY] ativo. Pesque 1x na mão (ou rode o script que funciona), depois Copiar e manda.")
