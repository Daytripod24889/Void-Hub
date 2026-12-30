-- VoidHub.lua  v3.1.0  (cast confirmado + menu simples)
-- Cadeia real (capturada do teu build): RF/FishingRod/Cast(power,false) -> RF/LureShake/Start -> RE/LureShake/Shake (spam)
-- Dispara direto em ReplicatedStorage.packages.Net. Sem scan, sem cursor.
-- [honesto] ProgressModifier é server->client (firar não enche barra). Luck/XP = server-side, sem lever client.

if getgenv().VoidHub_Loaded then pcall(function() getgenv().VoidHub_Loaded:Destroy() end) getgenv().VoidHub_Loaded=nil end

local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local UserInputService=game:GetService("UserInputService")
local TweenService=game:GetService("TweenService")
local HttpService=game:GetService("HttpService")
local CoreGui=game:GetService("CoreGui")
local Workspace=game:GetService("Workspace")
local TeleportService=game:GetService("TeleportService")

local LocalPlayer=Players.LocalPlayer
if not LocalPlayer then Players:GetPropertyChangedSignal("LocalPlayer"):Wait() LocalPlayer=Players.LocalPlayer end

local CONFIG={
    name="VOID HUB", sub="Fisch", version="3.1.0", folder="VoidHub", saveFile="VoidHub/config.json",
    theme={
        bg0=Color3.fromRGB(10,10,16), bg1=Color3.fromRGB(16,16,24), bg2=Color3.fromRGB(22,22,34),
        bg3=Color3.fromRGB(28,28,42), line=Color3.fromRGB(46,50,78), text=Color3.fromRGB(235,236,244),
        subtext=Color3.fromRGB(160,164,190), muted=Color3.fromRGB(110,114,140),
        accent=Color3.fromRGB(96,140,255), accent2=Color3.fromRGB(80,220,255), accent3=Color3.fromRGB(170,100,255),
        good=Color3.fromRGB(96,220,140), bad=Color3.fromRGB(240,96,112), warn=Color3.fromRGB(240,196,96),
        font=Enum.Font.Gotham, fontBold=Enum.Font.GothamBold, fontSemi=Enum.Font.GothamMedium, radius=UDim.new(0,10),
    },
    R={ cast="RF/FishingRod/Cast", shakeStart="RF/LureShake/Start", shake="RE/LureShake/Shake", shakeStop="RE/LureShake/Stop",
        appraiseFire="RF/AppraiseAnywhere/Fire", appraiseValid="RF/AppraiseAnywhere/HaveValidFish" },
}

local STATE={ flags={}, favorites={}, tabOrder={"Fisch","Player","More"}, activeTab="Fisch", threads={}, connections={}, search="", diag={log={}}, featureIndex={}, bestiary={session=0}, hud=nil, window=nil }
getgenv().VoidHub_State=STATE

local U={}
function U.safe(fn,...) local ok,err=pcall(fn,...) if not ok then table.insert(STATE.diag.log,{t=os.time(),msg=tostring(err)}) end return ok,err end
function U.comma(n) if type(n)~="number" then return tostring(n) end local neg=n<0 n=math.abs(math.floor(n)) local s=tostring(n) local o="" for i=#s,1,-1 do o=s:sub(i,i)..o if (#s-i+1)%3==0 and i>1 then o=","..o end end return (neg and "-" or "")..o end
function U.lower(s) return string.lower(tostring(s or "")) end
function U.getChar(t) local p=LocalPlayer local c=p.Character if c and c:FindFirstChild("HumanoidRootPart") and c:FindFirstChildOfClass("Humanoid") then return c,c.HumanoidRootPart,c:FindFirstChildOfClass("Humanoid") end local t0=os.clock() while os.clock()-t0<(t or 5) do c=p.Character or p.CharacterAdded:Wait() if c:FindFirstChild("HumanoidRootPart") and c:FindFirstChildOfClass("Humanoid") then return c,c.HumanoidRootPart,c:FindFirstChildOfClass("Humanoid") end task.wait(0.1) end return nil end
function U.makeFolder() if makefolder and isfolder and not isfolder(CONFIG.folder) then pcall(makefolder,CONFIG.folder) end end
function U.writeJson(p,d) if not writefile then return false end local ok,s=pcall(HttpService.JSONEncode,HttpService,d) if not ok then return false end return pcall(writefile,p,s) end
function U.readJson(p) if not (isfile and readfile and isfile(p)) then return nil end local ok,r=pcall(readfile,p) if not ok then return nil end local o,d=pcall(HttpService.JSONDecode,HttpService,r) if not o then return nil end return d end
function U.jit(b) b=b or 0.1 if STATE.flags["fish.turbo"] then return b end if not STATE.flags["stealth.jitter"] then return b end return b*(0.85+math.random()*0.30) end
function U.stealth() return STATE.flags["stealth.on"]==true end

local NET={_cache=nil,_last={}}
function NET.folder() if NET._cache and NET._cache.Parent then return NET._cache end local pk=ReplicatedStorage:FindFirstChild("packages") or ReplicatedStorage:FindFirstChild("Packages") NET._cache=pk and pk:FindFirstChild("Net") return NET._cache end
function NET.get(name) local n=NET.folder() return n and n:FindFirstChild(name) end
local function throttled(name) if U.stealth() and STATE.flags["stealth.safe"] then local mn=STATE.flags["stealth.fireMin"] or 0.05 if os.clock()-(NET._last[name] or 0)<mn then return true end NET._last[name]=os.clock() end return false end
function NET.fire(name,...) local r=NET.get(name) if not r then return false,"falta "..name end if throttled(name) then return false,"throttle" end if r:IsA("RemoteEvent") or r:IsA("UnreliableRemoteEvent") then return pcall(function(...) r:FireServer(...) end,...) end return false,"não-RE "..name end
function NET.invoke(name,...) local r=NET.get(name) if not r then return false,"falta "..name end if r:IsA("RemoteFunction") then local ok,res=pcall(function(...) return r:InvokeServer(...) end,...) return ok,res end return false,"não-RF "..name end
function NET.exists(name) return NET.get(name)~=nil end

local CHAR={speed=16,jump=50,_conn={}}
function CHAR.applySpeed() local _,_,h=U.getChar(1) if h then local s=CHAR.speed if U.stealth() and STATE.flags["stealth.clampMove"] then s=math.min(s,32) end h.WalkSpeed=s end end
function CHAR.applyJump() local _,_,h=U.getChar(1) if h then local j=CHAR.jump if U.stealth() and STATE.flags["stealth.clampMove"] then j=math.min(j,90) end h.UseJumpPower=true h.JumpPower=j h.JumpHeight=j*0.1 end end
function CHAR.startNoclip() if CHAR._conn.noclip then return end CHAR._conn.noclip=RunService.Stepped:Connect(function() local c=LocalPlayer.Character if not c then return end for _,p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") and p.CanCollide then p.CanCollide=false end end end) end
function CHAR.stopNoclip() if CHAR._conn.noclip then CHAR._conn.noclip:Disconnect() CHAR._conn.noclip=nil end end
function CHAR.startInfJump() if CHAR._conn.ij then return end CHAR._conn.ij=UserInputService.JumpRequest:Connect(function() local _,_,h=U.getChar(0.1) if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end) end
function CHAR.stopInfJump() if CHAR._conn.ij then CHAR._conn.ij:Disconnect() CHAR._conn.ij=nil end end
function CHAR.startAFK() if CHAR._conn.afk then return end CHAR._conn.afk=LocalPlayer.Idled:Connect(function() local ok,vu=pcall(function() return game:GetService("VirtualUser") end) if ok and vu then vu:CaptureController() vu:ClickButton2(Vector2.new()) end end) end
function CHAR.stopAFK() if CHAR._conn.afk then CHAR._conn.afk:Disconnect() CHAR._conn.afk=nil end end
LocalPlayer.CharacterAdded:Connect(function() task.wait(0.4) if CHAR.speed~=16 then CHAR.applySpeed() end if CHAR.jump~=50 then CHAR.applyJump() end end)

local R=CONFIG.R
local F={}
function F.listLeaderstats(key) local l=LocalPlayer:FindFirstChild("leaderstats") if not l then return nil end for _,s in ipairs(l:GetChildren()) do if U.lower(s.Name):find(U.lower(key)) then return s.Value end end return nil end
function F.equippedRodName() local c=LocalPlayer.Character if not c then return nil end for _,t in ipairs(c:GetChildren()) do if t:IsA("Tool") then return t.Name end end end
function F.equipRod(name) if not name or name=="" then return false end local h=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") if not h then return false end local bp=LocalPlayer:FindFirstChild("Backpack") if bp then for _,tl in ipairs(bp:GetChildren()) do if tl:IsA("Tool") and U.lower(tl.Name):find(U.lower(name),1,true) then h:EquipTool(tl) return true end end end return false end
function F.cast() local pw=STATE.flags["fish.power"] or 95 return NET.invoke(R.cast,pw,false) end
function F.fishTick()
    if not STATE.flags["fish.farm"] then return end
    F.cast()
    task.wait(U.jit(STATE.flags["fish.bite"] or 0.8))
    pcall(function() NET.invoke(R.shakeStart) end)
    local dur=STATE.flags["fish.shakeDur"] or 5
    local t0=os.clock()
    while STATE.flags["fish.farm"] and os.clock()-t0<dur do
        NET.fire(R.shake)
        task.wait(STATE.flags["fish.turbo"] and 0.03 or U.jit(0.05))
    end
    pcall(function() NET.fire(R.shakeStop) end)
    STATE.bestiary.session=STATE.bestiary.session+1
    task.wait(U.jit(STATE.flags["fish.cycle"] or 0.3))
end
function F.appraiseOnce() local okV,valid=NET.invoke(R.appraiseValid) if okV and valid==false then return false,"sem peixe válido" end return NET.invoke(R.appraiseFire) end

local function corner(p,r) local c=Instance.new("UICorner") c.CornerRadius=r or CONFIG.theme.radius c.Parent=p return c end
local function stroke(p,col,thk,trn) local s=Instance.new("UIStroke") s.Color=col or CONFIG.theme.line s.Thickness=thk or 1 s.Transparency=trn or 0 s.Parent=p return s end
local function pad(p,a,b,c,d) local u=Instance.new("UIPadding") u.PaddingTop=UDim.new(0,a or 0) u.PaddingRight=UDim.new(0,b or a or 0) u.PaddingBottom=UDim.new(0,c or a or 0) u.PaddingLeft=UDim.new(0,d or b or a or 0) u.Parent=p return u end

local DRAG={handler=nil}
UserInputService.InputChanged:Connect(function(i) if DRAG.handler and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then DRAG.handler(i.Position) end end)
UserInputService.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then DRAG.handler=nil end end)

local POLL={items={}}
function POLL.add(l,g,h) table.insert(POLL.items,{label=l,get=g,host=h}) end
task.spawn(function() while true do for i=#POLL.items,1,-1 do local it=POLL.items[i] if not it.label.Parent then table.remove(POLL.items,i) elseif (not it.host) or it.host.Visible then local ok,v=pcall(it.get) if ok and v~=nil then it.label.Text=tostring(v) end end end task.wait(1) end end)

local NOTIFY={_host=nil}
local function makeHost(p) local h=Instance.new("Frame") h.Name="VoidNotifyHost" h.BackgroundTransparency=1 h.AnchorPoint=Vector2.new(1,1) h.Position=UDim2.new(1,-16,1,-16) h.Size=UDim2.new(0,300,1,-32) h.Parent=p local l=Instance.new("UIListLayout") l.VerticalAlignment=Enum.VerticalAlignment.Bottom l.HorizontalAlignment=Enum.HorizontalAlignment.Right l.SortOrder=Enum.SortOrder.LayoutOrder l.Padding=UDim.new(0,8) l.Parent=h return h end
function NOTIFY.push(title,body,kind,dur)
    kind=kind or "info" dur=dur or 3 if not NOTIFY._host then return end
    local t=CONFIG.theme local col=(kind=="good" and t.good) or (kind=="bad" and t.bad) or (kind=="warn" and t.warn) or t.accent2
    local card=Instance.new("Frame") card.BackgroundColor3=t.bg2 card.BorderSizePixel=0 card.Size=UDim2.new(1,0,0,52) card.BackgroundTransparency=0.05 card.Parent=NOTIFY._host corner(card) stroke(card,t.line,1,0.2)
    local bar=Instance.new("Frame") bar.BackgroundColor3=col bar.BorderSizePixel=0 bar.Size=UDim2.new(0,3,1,-12) bar.Position=UDim2.new(0,8,0,6) bar.Parent=card corner(bar,UDim.new(1,0))
    local tl=Instance.new("TextLabel") tl.BackgroundTransparency=1 tl.Position=UDim2.new(0,20,0,6) tl.Size=UDim2.new(1,-28,0,16) tl.Font=t.fontBold tl.Text=title tl.TextSize=13 tl.TextColor3=t.text tl.TextXAlignment=Enum.TextXAlignment.Left tl.Parent=card
    local bl=Instance.new("TextLabel") bl.BackgroundTransparency=1 bl.Position=UDim2.new(0,20,0,24) bl.Size=UDim2.new(1,-28,0,24) bl.Font=t.font bl.Text=body or "" bl.TextSize=11 bl.TextWrapped=true bl.TextColor3=t.subtext bl.TextXAlignment=Enum.TextXAlignment.Left bl.TextYAlignment=Enum.TextYAlignment.Top bl.Parent=card
    card.Size=UDim2.new(1,0,0,0) TweenService:Create(card,TweenInfo.new(0.18),{Size=UDim2.new(1,0,0,52)}):Play()
    task.delay(dur,function() if not card.Parent then return end local tw=TweenService:Create(card,TweenInfo.new(0.2),{BackgroundTransparency=1,Size=UDim2.new(1,0,0,0)}) tw:Play() tw.Completed:Wait() card:Destroy() end)
end

local SAVE={}
function SAVE.load() U.makeFolder() local d=U.readJson(CONFIG.saveFile) if type(d)=="table" then STATE.flags=d.flags or {} STATE.favorites=d.favorites or {} STATE.activeTab=d.activeTab or "Fisch" end end
function SAVE.write() U.makeFolder() U.writeJson(CONFIG.saveFile,{flags=STATE.flags,favorites=STATE.favorites,activeTab=STATE.activeTab,_version=CONFIG.version}) end

local function _loop(name,delay,fn) if STATE.threads[name] then return end STATE.threads[name]=task.spawn(function() while STATE.flags[name] do local ok,err=pcall(fn) if not ok then table.insert(STATE.diag.log,{t=os.time(),msg=name..":"..tostring(err)}) end task.wait(U.jit(delay or 0.1)) end STATE.threads[name]=nil end) end
local function _stop(name) STATE.flags[name]=false STATE.threads[name]=nil end

local UI={root=nil,tabs={},statusBar=nil,content=nil}
local function parentGui(g) local ok=pcall(function() if gethui then g.Parent=gethui() elseif syn and syn.protect_gui then syn.protect_gui(g) g.Parent=CoreGui else g.Parent=CoreGui end end) if not ok then g.Parent=LocalPlayer:WaitForChild("PlayerGui") end end

function UI.build()
    local t=CONFIG.theme
    local gui=Instance.new("ScreenGui") gui.Name="VoidHub_"..math.random(10000,99999) gui.ResetOnSpawn=false gui.IgnoreGuiInset=true gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    parentGui(gui) UI.root=gui getgenv().VoidHub_Loaded=gui
    NOTIFY._host=makeHost(gui)

    local fab=Instance.new("TextButton") fab.Size=UDim2.new(0,46,0,46) fab.Position=UDim2.new(0,14,0,100) fab.BackgroundColor3=t.bg2 fab.AutoButtonColor=false fab.Text="V" fab.Font=t.fontBold fab.TextSize=22 fab.TextColor3=t.accent2 fab.Parent=gui corner(fab,UDim.new(1,0)) stroke(fab,t.accent3,1,0.1)

    local win=Instance.new("Frame") win.BackgroundColor3=t.bg0 win.BorderSizePixel=0 win.Size=UDim2.new(0,460,0,380) win.Position=UDim2.new(0.5,-230,0.5,-190) win.Parent=gui corner(win,UDim.new(0,14)) stroke(win,t.line,1,0.3) STATE.window=win

    local top=Instance.new("Frame") top.BackgroundColor3=t.bg1 top.BorderSizePixel=0 top.Size=UDim2.new(1,0,0,44) top.Parent=win corner(top,UDim.new(0,14))
    local tm=Instance.new("Frame") tm.BackgroundColor3=t.bg1 tm.BorderSizePixel=0 tm.Size=UDim2.new(1,0,0,16) tm.Position=UDim2.new(0,0,1,-16) tm.Parent=top
    local brand=Instance.new("TextLabel") brand.BackgroundTransparency=1 brand.Position=UDim2.new(0,14,0,0) brand.Size=UDim2.new(0,240,1,0) brand.Font=t.fontBold brand.Text="VOID HUB" brand.TextSize=17 brand.TextColor3=t.text brand.TextXAlignment=Enum.TextXAlignment.Left brand.Parent=top
    local bgr=Instance.new("UIGradient") bgr.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,t.accent),ColorSequenceKeypoint.new(0.5,t.accent2),ColorSequenceKeypoint.new(1,t.accent3)}) bgr.Parent=brand
    local sub=Instance.new("TextLabel") sub.BackgroundTransparency=1 sub.Position=UDim2.new(0,120,0,0) sub.Size=UDim2.new(0,160,1,0) sub.Font=t.font sub.Text="Fisch v"..CONFIG.version sub.TextSize=11 sub.TextColor3=t.muted sub.TextXAlignment=Enum.TextXAlignment.Left sub.Parent=top
    local closeBtn=Instance.new("TextButton") closeBtn.Size=UDim2.new(0,36,0,28) closeBtn.Position=UDim2.new(1,-44,0,8) closeBtn.BackgroundColor3=t.bad closeBtn.Text="X" closeBtn.Font=t.fontBold closeBtn.TextSize=15 closeBtn.TextColor3=t.bg0 closeBtn.Parent=top corner(closeBtn,UDim.new(0,8))

    -- abas no topo (horizontais, grandes)
    local tabBar=Instance.new("Frame") tabBar.BackgroundTransparency=1 tabBar.Position=UDim2.new(0,10,0,50) tabBar.Size=UDim2.new(1,-20,0,32) tabBar.Parent=win
    local tg=Instance.new("UIListLayout") tg.FillDirection=Enum.FillDirection.Horizontal tg.Padding=UDim.new(0,6) tg.Parent=tabBar

    local content=Instance.new("Frame") content.BackgroundColor3=t.bg0 content.BorderSizePixel=0 content.Position=UDim2.new(0,0,0,88) content.Size=UDim2.new(1,0,1,-88-22) content.Parent=win UI.content=content

    local status=Instance.new("Frame") status.BackgroundColor3=t.bg1 status.BorderSizePixel=0 status.Position=UDim2.new(0,0,1,-22) status.Size=UDim2.new(1,0,0,22) status.Parent=win corner(status,UDim.new(0,14))
    local sm=Instance.new("Frame") sm.BackgroundColor3=t.bg1 sm.BorderSizePixel=0 sm.Size=UDim2.new(1,0,0,14) sm.Parent=status
    local statusText=Instance.new("TextLabel") statusText.BackgroundTransparency=1 statusText.Size=UDim2.new(1,-20,1,0) statusText.Position=UDim2.new(0,10,0,0) statusText.Font=t.font statusText.TextSize=11 statusText.TextColor3=t.muted statusText.Text="pronto" statusText.TextXAlignment=Enum.TextXAlignment.Left statusText.Parent=status UI.statusBar=statusText

    for _,name in ipairs(STATE.tabOrder) do
        local tb=Instance.new("TextButton") tb.BackgroundColor3=t.bg2 tb.AutoButtonColor=false tb.Size=UDim2.new(0,0,1,0) tb.AutomaticSize=Enum.AutomaticSize.X tb.Text="  "..name.."  " tb.Font=t.fontSemi tb.TextSize=13 tb.TextColor3=t.subtext tb.Parent=tabBar corner(tb,UDim.new(0,8))
        local body=Instance.new("ScrollingFrame") body.BackgroundTransparency=1 body.BorderSizePixel=0 body.Size=UDim2.new(1,0,1,0) body.ScrollBarThickness=3 body.ScrollBarImageColor3=t.accent body.CanvasSize=UDim2.new(0,0,0,0) body.AutomaticCanvasSize=Enum.AutomaticSize.Y body.Visible=false body.Parent=content pad(body,12,14,12,14)
        local bl=Instance.new("UIListLayout") bl.Padding=UDim.new(0,10) bl.SortOrder=Enum.SortOrder.LayoutOrder bl.Parent=body body.Name=name
        UI.tabs[name]={button=tb,frame=body,built=false}
        tb.MouseButton1Click:Connect(function() UI.selectTab(name) end)
    end

    local function layout()
        local cam=Workspace.CurrentCamera if not cam then return end local vs=cam.ViewportSize if vs.X<1 or vs.Y<1 then return end
        local touch=UserInputService.TouchEnabled and not UserInputService.MouseEnabled
        local compact=touch or vs.X<760
        local W=math.clamp(math.floor(vs.X*(compact and 0.92 or 0.45)),300,520)
        local H=math.clamp(math.floor(vs.Y*(compact and 0.88 or 0.78)),260,460)
        win.Size=UDim2.fromOffset(W,H) win.Position=UDim2.fromOffset(math.floor((vs.X-W)/2),math.floor((vs.Y-H)/2))
    end
    layout() Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)

    top.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then local ds=i.Position local sp=win.Position DRAG.handler=function(p) local d=p-ds win.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y) end end end)
    do local moved,ds,sp
        fab.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then moved=false ds=i.Position sp=fab.Position DRAG.handler=function(p) local d=p-ds if math.abs(d.X)+math.abs(d.Y)>6 then moved=true end fab.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y) end end end)
        fab.InputEnded:Connect(function(i) if (i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch) and not moved then win.Visible=not win.Visible end end)
    end
    closeBtn.MouseButton1Click:Connect(function() win.Visible=false end)
    return gui
end

function UI.selectTab(name)
    local t=CONFIG.theme local info=UI.tabs[name] if not info then return end
    if not info.built then UI.buildTab(name) info.built=true end
    for n,d in pairs(UI.tabs) do
        if n==name then d.frame.Visible=true d.button.TextColor3=t.bg0 d.button.BackgroundColor3=t.accent2
        else d.frame.Visible=false d.button.TextColor3=t.subtext d.button.BackgroundColor3=t.bg2 end
    end
    STATE.activeTab=name SAVE.write()
end
function UI.setStatus(txt,kind) if not UI.statusBar then return end UI.statusBar.Text=txt or "idle." local t=CONFIG.theme UI.statusBar.TextColor3=(kind=="good" and t.good) or (kind=="bad" and t.bad) or (kind=="warn" and t.warn) or t.muted end

local COMP={}
local function _row(parent,title,desc,h) local t=CONFIG.theme local row=Instance.new("Frame") row.BackgroundColor3=t.bg2 row.BorderSizePixel=0 row.Size=UDim2.new(1,0,0,h or 44) row.Parent=parent corner(row,UDim.new(0,8)) stroke(row,t.line,1,0.5) local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Position=UDim2.new(0,12,0,6) l.Size=UDim2.new(1,-120,0,16) l.Font=t.fontSemi l.Text=title l.TextSize=13 l.TextColor3=t.text l.TextXAlignment=Enum.TextXAlignment.Left l.Parent=row if desc then local d=Instance.new("TextLabel") d.BackgroundTransparency=1 d.Position=UDim2.new(0,12,0,22) d.Size=UDim2.new(1,-20,0,16) d.Font=t.font d.Text=desc d.TextSize=10 d.TextColor3=t.muted d.TextXAlignment=Enum.TextXAlignment.Left d.TextWrapped=true d.AutomaticSize=Enum.AutomaticSize.Y d.Parent=row end return row end
function COMP.section(parent,title) local t=CONFIG.theme local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Size=UDim2.new(1,0,0,22) l.Font=t.fontBold l.Text=string.upper(title) l.TextSize=12 l.TextColor3=t.accent2 l.TextXAlignment=Enum.TextXAlignment.Left l.Parent=parent return l end
function COMP.label(parent,text) local t=CONFIG.theme local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Size=UDim2.new(1,0,0,18) l.Font=t.font l.Text=text l.TextSize=11 l.TextColor3=t.subtext l.TextXAlignment=Enum.TextXAlignment.Left l.TextWrapped=true l.AutomaticSize=Enum.AutomaticSize.Y l.Parent=parent return l end
function COMP.big(parent,id,title,onClick)
    local t=CONFIG.theme local b=Instance.new("TextButton") b.BackgroundColor3=t.accent b.AutoButtonColor=true b.Size=UDim2.new(1,0,0,42) b.Text=title b.Font=t.fontBold b.TextSize=15 b.TextColor3=t.bg0 b.Parent=parent corner(b,UDim.new(0,8))
    b.MouseButton1Click:Connect(function() task.spawn(function() U.safe(onClick) end) end) return b
end
function COMP.toggle(parent,id,title,desc,default,onChange)
    local t=CONFIG.theme local row=_row(parent,title,desc,desc and 44 or 40)
    local sb=Instance.new("TextButton") sb.Size=UDim2.new(0,44,0,24) sb.Position=UDim2.new(1,-56,0.5,-12) sb.BackgroundColor3=t.bg3 sb.AutoButtonColor=false sb.Text="" sb.Parent=row corner(sb,UDim.new(1,0)) stroke(sb,t.line,1,0.3)
    local knob=Instance.new("Frame") knob.Size=UDim2.new(0,20,0,20) knob.Position=UDim2.new(0,2,0.5,-10) knob.BackgroundColor3=t.muted knob.BorderSizePixel=0 knob.Parent=sb corner(knob,UDim.new(1,0))
    local value
    local function set(v,silent) value=v and true or false STATE.flags[id]=value if value then TweenService:Create(knob,TweenInfo.new(0.15),{Position=UDim2.new(1,-22,0.5,-10),BackgroundColor3=t.accent2}):Play() else TweenService:Create(knob,TweenInfo.new(0.15),{Position=UDim2.new(0,2,0.5,-10),BackgroundColor3=t.muted}):Play() end if not silent and onChange then U.safe(onChange,value) end if not silent then SAVE.write() end end
    local initial=STATE.flags[id] if initial==nil then initial=default and true or false end set(initial,true) if initial and onChange then task.spawn(function() U.safe(onChange,true) end) end
    sb.MouseButton1Click:Connect(function() set(not value) end)
    return {set=set,get=function() return value end}
end
function COMP.slider(parent,id,title,min,max,default,step,onChange)
    local t=CONFIG.theme local row=_row(parent,title,nil,54)
    local val=Instance.new("TextLabel") val.BackgroundTransparency=1 val.Position=UDim2.new(1,-60,0,6) val.Size=UDim2.new(0,48,0,16) val.Font=t.fontBold val.TextSize=12 val.TextColor3=t.accent2 val.TextXAlignment=Enum.TextXAlignment.Right val.Parent=row
    local bar=Instance.new("Frame") bar.BackgroundColor3=t.bg3 bar.BorderSizePixel=0 bar.Position=UDim2.new(0,12,1,-16) bar.Size=UDim2.new(1,-24,0,6) bar.Parent=row corner(bar,UDim.new(1,0))
    local fill=Instance.new("Frame") fill.BackgroundColor3=t.accent2 fill.BorderSizePixel=0 fill.Size=UDim2.new(0,0,1,0) fill.Parent=bar corner(fill,UDim.new(1,0))
    local value
    local function set(v,silent) v=math.clamp(v,min,max) if step then v=math.floor(v/step+0.5)*step end value=v STATE.flags[id]=v fill.Size=UDim2.new((v-min)/math.max(1e-6,max-min),0,1,0) val.Text=(step and step<1) and string.format("%.2f",v) or tostring(math.floor(v)) if not silent and onChange then U.safe(onChange,v) end if not silent then SAVE.write() end end
    local initial=STATE.flags[id] if type(initial)~="number" then initial=default end set(initial,true)
    bar.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then local function upd(p) set(min+math.clamp((p.X-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1)*(max-min)) end upd(i.Position) DRAG.handler=upd end end)
    return {set=set,get=function() return value end}
end
function COMP.textbox(parent,id,title,ph)
    local t=CONFIG.theme local row=_row(parent,title,nil,44)
    local tb=Instance.new("TextBox") tb.Size=UDim2.new(0,150,0,26) tb.Position=UDim2.new(1,-162,0.5,-13) tb.BackgroundColor3=t.bg3 tb.Text=STATE.flags[id] or "" tb.PlaceholderText=ph or "" tb.PlaceholderColor3=t.muted tb.Font=t.font tb.TextSize=11 tb.TextColor3=t.text tb.ClearTextOnFocus=false tb.Parent=row corner(tb,UDim.new(0,6)) stroke(tb,t.line,1,0.3) pad(tb,0,6,0,6)
    tb.FocusLost:Connect(function() STATE.flags[id]=tb.Text SAVE.write() end)
    return {get=function() return tb.Text end}
end
function COMP.info(parent,title,getter)
    local t=CONFIG.theme local row=_row(parent,title,nil,44)
    local val=Instance.new("TextLabel") val.BackgroundTransparency=1 val.Position=UDim2.new(1,-150,0,0) val.Size=UDim2.new(0,138,1,0) val.Font=t.fontBold val.Text="—" val.TextSize=13 val.TextColor3=t.text val.TextXAlignment=Enum.TextXAlignment.Right val.Parent=row
    POLL.add(val,getter,parent) return {row=row}
end

local TABS={}
local function startFarm() STATE.flags["fish.farm"]=true _loop("fish.farm",0.05,F.fishTick) NOTIFY.push("fish","auto fish ligado","good") UI.setStatus("pescando…","good") end
local function stopFarm() STATE.flags["fish.farm"]=false NOTIFY.push("stop","parado","warn") UI.setStatus("parado","warn") end

function TABS.Fisch(body)
    COMP.info(body,"Net",function() return NET.folder() and "ligado" or "NÃO achei" end)
    COMP.info(body,"catches (sessão)",function() return STATE.bestiary.session end)
    COMP.big(body,"f.start","▶  LIGAR AUTO FISH",function() startFarm() end)
    COMP.big(body,"f.stop","■  PARAR",function() stopFarm() end)
    COMP.section(body,"ajustes")
    COMP.slider(body,"fish.power","Cast Power",0,100,95,1,nil)
    COMP.slider(body,"fish.bite","Espera mordida (s)",0.2,3,0.8,0.1,nil)
    COMP.slider(body,"fish.shakeDur","Duração do shake (s)",1,12,5,0.5,nil)
    COMP.toggle(body,"fish.turbo","Turbo (mais rápido)",nil,false,nil)
    COMP.section(body,"vara")
    COMP.textbox(body,"fish.rodName","Nome da vara","ex: Lucky Rod")
    COMP.big(body,"f.equip","EQUIPAR VARA",function() local ok=F.equipRod(STATE.flags["fish.rodName"] or "") NOTIFY.push("rod",ok and "equipada" or "não achei no backpack",ok and "good" or "warn") end)
    COMP.section(body,"appraise (mutação)")
    COMP.toggle(body,"fish.appraise","Auto Appraise",nil,false,function(on) if on then _loop("fish.appraise",1.0,function() F.appraiseOnce() end) else _stop("fish.appraise") end end)
end
function TABS.Player(body)
    COMP.section(body,"movimento")
    COMP.slider(body,"player.speed","WalkSpeed",8,250,16,1,function(v) CHAR.speed=v CHAR.applySpeed() end)
    COMP.slider(body,"player.jump","JumpPower",30,400,50,1,function(v) CHAR.jump=v CHAR.applyJump() end)
    COMP.toggle(body,"player.infjump","Infinite Jump",nil,false,function(on) if on then CHAR.startInfJump() else CHAR.stopInfJump() end end)
    COMP.toggle(body,"player.noclip","Noclip",nil,false,function(on) if on then CHAR.startNoclip() else CHAR.stopNoclip() end end)
    COMP.toggle(body,"player.afk","Anti-AFK",nil,false,function(on) if on then CHAR.startAFK() else CHAR.stopAFK() end end)
    COMP.big(body,"p.rejoin","REJOIN",function() TeleportService:Teleport(game.PlaceId,LocalPlayer) end)
end
function TABS.More(body)
    COMP.section(body,"stealth")
    COMP.toggle(body,"stealth.on","Stealth ligado",nil,false,function() CHAR.applySpeed() CHAR.applyJump() end)
    COMP.toggle(body,"stealth.jitter","Timing Jitter",nil,true,nil)
    COMP.toggle(body,"stealth.safe","Fire Rate Limit",nil,false,nil)
    COMP.toggle(body,"stealth.clampMove","Clamp Movimento",nil,true,function() CHAR.applySpeed() CHAR.applyJump() end)
    COMP.section(body,"remote runner (testar os 723)")
    COMP.textbox(body,"rr.name","Nome","RE/... ou RF/...")
    COMP.textbox(body,"rr.arg","Arg (num/texto)","opcional")
    COMP.big(body,"rr.fire","FIRE / INVOKE",function()
        local nm=STATE.flags["rr.name"] or "" local a=STATE.flags["rr.arg"] local arg=tonumber(a) if (a==nil or a=="") then arg=nil elseif arg==nil then arg=a end
        local r=NET.get(nm) if not r then NOTIFY.push("runner","não achei "..nm,"bad") return end
        if r:IsA("RemoteFunction") then local ok,res=NET.invoke(nm,arg) NOTIFY.push("RF",ok and ("ok: "..tostring(res):sub(1,20)) or tostring(res),ok and "good" or "warn")
        else local ok,e=NET.fire(nm,arg) NOTIFY.push("RE",ok and "ok" or tostring(e),ok and "good" or "warn") end
    end)
    COMP.section(body,"config")
    COMP.big(body,"m.save","SALVAR CONFIG",function() SAVE.write() NOTIFY.push("config","salvo","good") end)
    COMP.big(body,"m.unload","FECHAR HUB (unload)",function() for _,c in pairs(STATE.connections) do pcall(function() c:Disconnect() end) end for k in pairs(STATE.threads) do STATE.flags[k]=false end CHAR.stopNoclip() CHAR.stopInfJump() CHAR.stopAFK() if UI.root then UI.root:Destroy() end getgenv().VoidHub_Loaded=nil end)
    COMP.section(body,"honesto")
    COMP.label(body,"Cast confirmado: RF/FishingRod/Cast(power, false). Shake: RE/LureShake/Shake.")
    COMP.label(body,"ProgressModifier é server->client (firar não enche barra). Luck/XP = server-side, sem lever client no teu build.")
end

function UI.buildTab(name) local info=UI.tabs[name] if not info then return end info.frame:ClearAllChildren() local l=Instance.new("UIListLayout") l.Padding=UDim.new(0,10) l.SortOrder=Enum.SortOrder.LayoutOrder l.Parent=info.frame pad(info.frame,12,14,12,14) info.frame.Name=name local b=TABS[name] if b then U.safe(b,info.frame) end end

local function init()
    SAVE.load() UI.build() UI.selectTab(STATE.activeTab or "Fisch")
    local okNet=NET.folder()~=nil
    UI.setStatus(okNet and "Net ligado" or "NÃO achei packages.Net", okNet and "good" or "bad")
    NOTIFY.push(CONFIG.name.." "..CONFIG.version, okNet and "cast confirmado. Liga o Auto Fish." or "não achei packages.Net", okNet and "good" or "bad",5)
end
U.safe(init)
