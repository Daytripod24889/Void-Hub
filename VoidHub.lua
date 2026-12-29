-- NetDump.lua — lista os remotes da pasta packages.Net (leitura rasa, sem scan de árvore)
local RS = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")
local LP = game:GetService("Players").LocalPlayer

if getgenv().VoidNetDump then pcall(function() getgenv().VoidNetDump:Destroy() end) getgenv().VoidNetDump=nil end

local function findNet()
    local pk = RS:FindFirstChild("packages") or RS:FindFirstChild("Packages")
    if pk then local n = pk:FindFirstChild("Net") if n then return n end end
    for _,c in ipairs(RS:GetChildren()) do if c.Name:lower()=="net" then return c end
        local n = c:FindFirstChild("Net") if n then return n end end
    return nil
end

local net = findNet()
local lines = {}
if not net then
    lines = {"NÃO achei packages.Net — me diz o que apareceu"}
else
    for _,c in ipairs(net:GetChildren()) do
        lines[#lines+1] = c.ClassName .. "  " .. c.Name
        if c:IsA("Folder") or c:IsA("Configuration") then
            for _,d in ipairs(c:GetChildren()) do lines[#lines+1] = "   "..d.ClassName.."  "..c.Name.."/"..d.Name end
        end
    end
    table.sort(lines)
end
local txt = "# Net children ("..#lines..")\n"..table.concat(lines,"\n")
pcall(function() if setclipboard then setclipboard(txt) elseif toclipboard then toclipboard(txt) end end)
print(txt)

-- GUI mobile
local gui = Instance.new("ScreenGui") gui.Name="VoidNetDump" gui.ResetOnSpawn=false gui.IgnoreGuiInset=true
pcall(function() gui.Parent=(gethui and gethui()) or CoreGui end) if not gui.Parent then gui.Parent=LP:WaitForChild("PlayerGui") end
getgenv().VoidNetDump=gui
local win=Instance.new("Frame") win.BackgroundColor3=Color3.fromRGB(14,14,22) win.BorderSizePixel=0 win.Size=UDim2.new(0,380,0,340) win.Position=UDim2.new(0.5,-190,0.5,-170) win.Parent=gui
Instance.new("UICorner",win).CornerRadius=UDim.new(0,10)
local st=Instance.new("UIStroke",win) st.Color=Color3.fromRGB(80,220,255) st.Transparency=0.3
local title=Instance.new("TextLabel") title.BackgroundTransparency=1 title.Position=UDim2.new(0,10,0,6) title.Size=UDim2.new(1,-20,0,20) title.Font=Enum.Font.GothamBold title.Text="VOID NET DUMP — "..#lines.." itens (copiado)" title.TextSize=13 title.TextColor3=Color3.fromRGB(80,220,255) title.TextXAlignment=Enum.TextXAlignment.Left title.Parent=win
local scroll=Instance.new("ScrollingFrame") scroll.BackgroundColor3=Color3.fromRGB(10,10,16) scroll.BorderSizePixel=0 scroll.Position=UDim2.new(0,8,0,32) scroll.Size=UDim2.new(1,-16,1,-74) scroll.ScrollBarThickness=4 scroll.CanvasSize=UDim2.new(0,0,0,0) scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y scroll.Parent=win
Instance.new("UICorner",scroll).CornerRadius=UDim.new(0,6)
local lay=Instance.new("UIListLayout",scroll) lay.Padding=UDim.new(0,2)
local pd=Instance.new("UIPadding",scroll) pd.PaddingTop=UDim.new(0,6) pd.PaddingLeft=UDim.new(0,6) pd.PaddingRight=UDim.new(0,6) pd.PaddingBottom=UDim.new(0,6)
task.spawn(function()
    for i,l in ipairs(lines) do
        local lb=Instance.new("TextLabel") lb.BackgroundTransparency=1 lb.Size=UDim2.new(1,0,0,14) lb.AutomaticSize=Enum.AutomaticSize.Y lb.Font=Enum.Font.Code lb.TextSize=10 lb.TextColor3=Color3.fromRGB(230,230,240) lb.TextXAlignment=Enum.TextXAlignment.Left lb.TextWrapped=true lb.Text=l lb.Parent=scroll
        if i%25==0 then task.wait() end
    end
end)
local copy=Instance.new("TextButton") copy.BackgroundColor3=Color3.fromRGB(96,220,140) copy.Position=UDim2.new(0,8,1,-32) copy.Size=UDim2.new(0,180,0,26) copy.Font=Enum.Font.GothamSemibold copy.Text="Copiar de novo" copy.TextSize=12 copy.TextColor3=Color3.fromRGB(10,10,16) copy.Parent=win Instance.new("UICorner",copy).CornerRadius=UDim.new(0,6)
local close=Instance.new("TextButton") close.BackgroundColor3=Color3.fromRGB(240,96,112) close.Position=UDim2.new(1,-128,1,-32) close.Size=UDim2.new(0,120,0,26) close.Font=Enum.Font.GothamSemibold close.Text="Fechar" close.TextSize=12 close.TextColor3=Color3.fromRGB(10,10,16) close.Parent=win Instance.new("UICorner",close).CornerRadius=UDim.new(0,6)
copy.MouseButton1Click:Connect(function() pcall(function() if setclipboard then setclipboard(txt) end end) title.Text="copiado! ("..#lines..")" end)
close.MouseButton1Click:Connect(function() gui:Destroy() getgenv().VoidNetDump=nil end)
do local drag,ds,sp local UIS=game:GetService("UserInputService")
title.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then drag=true ds=i.Position sp=win.Position end end)
UIS.InputChanged:Connect(function(i) if drag and (i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseMovement) then local d=i.Position-ds win.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y) end end)
UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end end) end
