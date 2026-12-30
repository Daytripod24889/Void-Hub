-- VoidHub.lua  v3.0.1  (REMOTE ENGINE)
-- Dispara os remotes reais em ReplicatedStorage.packages.Net (framework Net/sleitnick).
-- SEM scan de árvore (vai direto pelo nome exato), SEM VirtualInputManager (nada de cursor no mobile).
-- Cadeia de pesca: RF/FishingRod/Cast -> RF/LureShake/Start -> RE/LureShake/Shake (spam) -> RF/Reel/Start -> RE/Reel/Finish
-- [honesto] nomes = capturados do teu build (NetDump). Cast = Cast(power,false) do teu teste. Finish arg = seletor.

if getgenv().VoidHub_Loaded then pcall(function() getgenv().VoidHub_Loaded:Destroy() end) getgenv().VoidHub_Loaded=nil end

local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local UserInputService=game:GetService("UserInputService")
local TweenService=game:GetService("TweenService")
local HttpService=game:GetService("HttpService")
local CoreGui=game:GetService("CoreGui")
local Workspace=game:GetService("Workspace")
local Lighting=game:GetService("Lighting")
local TeleportService=game:GetService("TeleportService")

local LocalPlayer=Players.LocalPlayer
if not LocalPlayer then Players:GetPropertyChangedSignal("LocalPlayer"):Wait() LocalPlayer=Players.LocalPlayer end

--==================================================================================================
-- CONFIG
--==================================================================================================
local CONFIG = {
    name="VOID HUB", sub="Fisch", version="3.0.1", folder="VoidHub", saveFile="VoidHub/config.json",
    theme={
        bg0=Color3.fromRGB(10,10,16), bg1=Color3.fromRGB(16,16,24), bg2=Color3.fromRGB(22,22,34),
        bg3=Color3.fromRGB(28,28,42), line=Color3.fromRGB(46,50,78), text=Color3.fromRGB(235,236,244),
        subtext=Color3.fromRGB(160,164,190), muted=Color3.fromRGB(110,114,140),
        accent=Color3.fromRGB(96,140,255), accent2=Color3.fromRGB(80,220,255), accent3=Color3.fromRGB(170,100,255),
        good=Color3.fromRGB(96,220,140), bad=Color3.fromRGB(240,96,112), warn=Color3.fromRGB(240,196,96),
        font=Enum.Font.Gotham, fontBold=Enum.Font.GothamBold, fontSemi=Enum.Font.GothamMedium, radius=UDim.new(0,10),
    },
    R={ -- nomes reais (NetDump do build)
        cast="RF/FishingRod/Cast", shakeStart="RF/LureShake/Start", shake="RE/LureShake/Shake",
        shakeStop="RE/LureShake/Stop", reelStart="RF/Reel/Start", reelFinish="RE/Reel/Finish", reelAbort="RE/Reel/Abort",
        reset="RE/FishingRod/Reset",
        appraiseFire="RF/AppraiseAnywhere/Fire", appraiseValid="RF/AppraiseAnywhere/HaveValidFish", appraiseCost="RF/AppraiseAnywhere/GetCost",
        equipRod="RF/Rod/Equip", baitEquip="RE/Bait/Equip", fastTravel="RE/FastTravel/Teleport",
        crabPlace="RF/CrabCage/Place", crabClaim="RF/CrabCage/Claim", dailyClaim="RE/DailyReward/Claim", masteryClaim="RE/Mastery/ClaimQuest",
    },
}

--==================================================================================================
-- CONTENT
--==================================================================================================
local CONTENT = {
    rods={"Starter Rod","Lucky Rod","Fast Rod","Enchant Rod","Nocturnal Rod","Trident Rod","Necrotic Rod","Destiny Rod","Rod of the Depths","Masterline Rod","Abaia's Spite"},
    luckRods={"Destiny Rod (+250%)","Lucky Rod","Fortune Rod","Rod of the Depths","Abaia's Spite (180%)","Immortal Rod"},
    luckInfo={
        "Luck real = rod + enchant + bait + weather. Destiny +250%, Lucky +25, Quality +20.",
        "Weather: Frost Moon 9x · Rainbow 8x · Aurora 7x · Raging Squall 4x · Tropical Squall 2x.",
        "Progress/True/XP = server-side; nao ha valor client gravavel (confirmado no teu build).",
    },
    reelInfo={
        "Agora o hub pesca por REMOTE (nao por input): Cast -> Shake -> Reel/Finish.",
        "Isso e o metodo mobile: sem cursor, sem scan. O risco vira comportamental (fire), nao trava o jogo.",
    },
    note={
        "v3.0.1 dispara os remotes reais do teu build em packages.Net.",
        "Cast trava em Cast(power,false) do teu teste. Auto-reset mata o 'buga' da vara presa.",
        "Se pescar mas nao fisgar: afina o Arg do Reel/Finish na aba Fish (hundred -> one -> true -> vazio).",
    },
}

--==================================================================================================
-- STATE
--==================================================================================================
local STATE = {
    flags={}, favorites={},
    tabOrder={"Main","Fish","Extra","Player","Stealth","Info","Settings"},
    activeTab="Main", threads={}, connections={}, search="",
    diag={log={}}, featureIndex={}, bestiary={session=0}, hud=nil, window=nil,
}
getgenv().VoidHub_State=STATE

--==================================================================================================
-- UTIL
--==================================================================================================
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

--==================================================================================================
-- NET ENGINE (direto em packages.Net, sem scan)
--==================================================================================================
local NET={_cache=nil,_last={}}
function NET.folder() if NET._cache and NET._cache.Parent then return NET._cache end local pk=ReplicatedStorage:FindFirstChild("packages") or ReplicatedStorage:FindFirstChild("Packages") NET._cache=pk and pk:FindFirstChild("Net") return NET._cache end
function NET.get(name) local n=NET.folder() return n and n:FindFirstChild(name) end
local function throttled(name) if U.stealth() and STATE.flags["stealth.safe"] then local mn=STATE.flags["stealth.fireMin"] or 0.07 if os.clock()-(NET._last[name] or 0)<mn then return true end NET._last[name]=os.clock() end return false end
function NET.fire(name,...) local r=NET.get(name) if not r then return false,"falta "..name end if throttled(name) then return false,"throttle" end if r:IsA("RemoteEvent") or r:IsA("UnreliableRemoteEvent") then return pcall(function(...) r:FireServer(...) end,...) elseif r:IsA("BindableEvent") then return pcall(function(...) r:Fire(...) end,...) end return false,"nao-RE "..name end
function NET.invoke(name,...) local r=NET.get(name) if not r then return false,"falta "..name end if throttled(name) then return false,"throttle" end if r:IsA("RemoteFunction") then local ok,res=pcall(function(...) return r:InvokeServer(...) end,...) return ok,res end return false,"nao-RF "..name end
function NET.exists(name) return NET.get(name)~=nil end

--==================================================================================================
-- CHARACTER
--==================================================================================================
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

--==================================================================================================
-- F — leitura + fish engine por remote
--==================================================================================================
local F={}
function F.listLeaderstats(key) local l=LocalPlayer:FindFirstChild("leaderstats") if not l then return nil end for _,s in ipairs(l:GetChildren()) do if U.lower(s.Name):find(U.lower(key)) then return s.Value end end return nil end
function F.equippedRodName() local c=LocalPlayer.Character if not c then return nil end for _,t in ipairs(c:GetChildren()) do if t:IsA("Tool") then return t.Name end end end
function F.equipRodBackpack(name) if not name or name=="" then return false end local h=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") if not h then return false end local bp=LocalPlayer:FindFirstChild("Backpack") if bp then for _,tl in ipairs(bp:GetChildren()) do if tl:IsA("Tool") and U.lower(tl.Name):find(U.lower(name),1,true) then h:EquipTool(tl) return true end end end return false end

local R=CONFIG.R
function F.castOnce()
    local pw=STATE.flags["fish.power"] or 100
    if STATE.flags["fish.sendPower"]==false then return NET.invoke(R.cast) end
    -- teu teste confirmou Cast(power, false). 2o arg atras de toggle (fish.castBool).
    if STATE.flags["fish.castBool"]==false then return NET.invoke(R.cast,pw) end
    return NET.invoke(R.cast,pw,false)
end
function F.resetRod()
    NET.fire(R.reelAbort)
    NET.fire(R.reset)
end
function F.fishTick()
    if not STATE.flags["fish.farm"] then return end
    if STATE.flags["fish.autoReset"]~=false then F.resetRod() task.wait(U.jit(0.1)) end
    F.castOnce()
    task.wait(U.jit(STATE.flags["fish.castWait"] or 0.4))
    if STATE.flags["fish.shakeStart"]~=false then NET.invoke(R.shakeStart) end
    local n=STATE.flags["fish.shakeCount"] or 15
    for i=1,n do
        if not STATE.flags["fish.farm"] then break end
        NET.fire(R.shake)
        task.wait(STATE.flags["fish.turbo"] and 0.03 or U.jit(0.06))
    end
    if STATE.flags["fish.reelStart"]~=false then NET.invoke(R.reelStart) end
    task.wait(U.jit(STATE.flags["fish.reelWait"] or 0.15))
    if STATE.flags["fish.finishArg"]=="true" then NET.fire(R.reelFinish,true)
    elseif STATE.flags["fish.finishArg"]=="one" then NET.fire(R.reelFinish,1)
    elseif STATE.flags["fish.finishArg"]=="hundred" then NET.fire(R.reelFinish,100)
    else NET.fire(R.reelFinish) end
    STATE.bestiary.session=STATE.bestiary.session+1
    task.wait(U.jit(STATE.flags["fish.cycleWait"] or 0.3))
end
function F.appraiseOnce()
    local okV,valid=NET.invoke(R.appraiseValid)
    if okV and valid==false then return false,"sem peixe valido" end
    local ok,res=NET.invoke(R.appraiseFire)
    return ok,res
end

--==================================================================================================
-- helpers UI
--==================================================================================================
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
    kind=kind or "info" dur=dur or 3.2 if not NOTIFY._host then return end
    local t=CONFIG.theme local col=(kind=="good" and t.good) or (kind=="bad" and t.bad) or (kind=="warn" and t.warn) or t.accent2
    local card=Instance.new("Frame") card.BackgroundColor3=t.bg2 card.BorderSizePixel=0 card.Size=UDim2.new(1,0,0,58) card.BackgroundTransparency=0.05 card.Parent=NOTIFY._host corner(card) stroke(card,t.line,1,0.2)
    local bar=Instance.new("Frame") bar.BackgroundColor3=col bar.BorderSizePixel=0 bar.Size=UDim2.new(0,3,1,-14) bar.Position=UDim2.new(0,8,0,7) bar.Parent=card corner(bar,UDim.new(1,0))
    local tl=Instance.new("TextLabel") tl.BackgroundTransparency=1 tl.Position=UDim2.new(0,20,0,7) tl.Size=UDim2.new(1,-28,0,18) tl.Font=t.fontBold tl.Text=title tl.TextSize=13 tl.TextColor3=t.text tl.TextXAlignment=Enum.TextXAlignment.Left tl.Parent=card
    local bl=Instance.new("TextLabel") bl.BackgroundTransparency=1 bl.Position=UDim2.new(0,20,0,26) bl.Size=UDim2.new(1,-28,0,26) bl.Font=t.font bl.Text=body or "" bl.TextSize=11 bl.TextWrapped=true bl.TextColor3=t.subtext bl.TextXAlignment=Enum.TextXAlignment.Left bl.TextYAlignment=Enum.TextYAlignment.Top bl.Parent=card
    card.Size=UDim2.new(1,0,0,0) TweenService:Create(card,TweenInfo.new(0.18),{Size=UDim2.new(1,0,0,58)}):Play()
    task.delay(dur,function() if not card.Parent then return end local tw=TweenService:Create(card,TweenInfo.new(0.2),{BackgroundTransparency=1,Size=UDim2.new(1,0,0,0)}) tw:Play() tw.Completed:Wait() card:Destroy() end)
end

local SAVE={}
function SAVE.load() U.makeFolder() local d=U.readJson(CONFIG.saveFile) if type(d)=="table" then STATE.flags=d.flags or {} STATE.favorites=d.favorites or {} STATE.activeTab=d.activeTab or "Main" end end
function SAVE.write() U.makeFolder() U.writeJson(CONFIG.saveFile,{flags=STATE.flags,favorites=STATE.favorites,activeTab=STATE.activeTab,_version=CONFIG.version}) end

local function _loop(name,delay,fn) if STATE.threads[name] then return end STATE.threads[name]=task.spawn(function() while STATE.flags[name] do local ok,err=pcall(fn) if not ok then table.insert(STATE.diag.log,{t=os.time(),msg=name..":"..tostring(err)}) end task.wait(U.jit(delay or 0.1)) end STATE.threads[name]=nil end) end
local function _stop(name) STATE.flags[name]=false STATE.threads[name]=nil end

--==================================================================================================
-- UI
--==================================================================================================
local UI={root=nil,tabs={},searchBox=nil,statusBar=nil,content=nil}
local function parentGui(g) local ok=pcall(function() if gethui then g.Parent=gethui() elseif syn and syn.protect_gui then syn.protect_gui(g) g.Parent=CoreGui else g.Parent=CoreGui end end) if not ok then g.Parent=LocalPlayer:WaitForChild("PlayerGui") end end

local HUD={}
function HUD.build(parent)
    local t=CONFIG.theme
    local f=Instance.new("Frame") f.Name="VoidHUD" f.BackgroundColor3=t.bg1 f.BorderSizePixel=0 f.Position=UDim2.new(1,-172,0,66) f.Size=UDim2.new(0,160,0,0) f.AutomaticSize=Enum.AutomaticSize.Y f.BackgroundTransparency=0.1 f.Visible=false f.Parent=parent
    corner(f) stroke(f,t.accent3,1,0.3) local lay=Instance.new("UIListLayout") lay.Padding=UDim.new(0,3) lay.Parent=f pad(f,6,8,8,8)
    local head=Instance.new("TextLabel") head.BackgroundTransparency=1 head.Size=UDim2.new(1,0,0,16) head.Font=t.fontBold head.Text="VOID" head.TextSize=11 head.TextColor3=t.accent2 head.TextXAlignment=Enum.TextXAlignment.Left head.Parent=f
    local function line(g) local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Size=UDim2.new(1,0,0,14) l.Font=t.font l.TextSize=11 l.TextColor3=t.subtext l.TextXAlignment=Enum.TextXAlignment.Left l.Parent=f POLL.add(l,g,f) return l end
    line(function() local v=F.listLeaderstats("money") or F.listLeaderstats("cash") return "$ "..(v and U.comma(v) or "—") end)
    line(function() return "lvl "..(F.listLeaderstats("level") or "—").." · "..STATE.bestiary.session.." catch" end)
    line(function() return STATE.flags["fish.farm"] and "farm: ON" or "farm: off" end)
    local br=Instance.new("Frame") br.BackgroundTransparency=1 br.Size=UDim2.new(1,0,0,46) br.Parent=f local g=Instance.new("UIGridLayout") g.CellSize=UDim2.new(0.5,-2,0,20) g.CellPadding=UDim2.new(0,4,0,4) g.Parent=br
    local function mb(label,tab) local b=Instance.new("TextButton") b.BackgroundColor3=t.bg3 b.AutoButtonColor=true b.Text=label b.Font=t.fontSemi b.TextSize=10 b.TextColor3=t.text b.Parent=br corner(b,UDim.new(0,5)) b.MouseButton1Click:Connect(function() if STATE.window then STATE.window.Visible=true end UI.selectTab(tab) end) end
    mb("Fish","Fish") mb("Extra","Extra") mb("Player","Player") mb("Info","Info")
    STATE.hud=f
    local ds,sp f.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then ds=i.Position sp=f.Position DRAG.handler=function(p) local d=p-ds f.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y) end end end)
    return f
end

function UI.build()
    local t=CONFIG.theme
    local gui=Instance.new("ScreenGui") gui.Name="VoidHub_"..math.random(10000,99999) gui.ResetOnSpawn=false gui.IgnoreGuiInset=true gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    parentGui(gui) UI.root=gui getgenv().VoidHub_Loaded=gui
    NOTIFY._host=makeHost(gui) HUD.build(gui)

    local fab=Instance.new("TextButton") fab.Size=UDim2.new(0,46,0,46) fab.Position=UDim2.new(0,14,0,100) fab.BackgroundColor3=t.bg2 fab.AutoButtonColor=false fab.Text="" fab.Parent=gui corner(fab,UDim.new(1,0)) stroke(fab,t.accent3,1,0.1)
    local fl=Instance.new("TextLabel") fl.BackgroundTransparency=1 fl.Size=UDim2.fromScale(1,1) fl.Font=t.fontBold fl.Text="V" fl.TextColor3=t.accent2 fl.TextSize=22 fl.Parent=fab

    local win=Instance.new("Frame") win.BackgroundColor3=t.bg0 win.BorderSizePixel=0 win.Size=UDim2.new(0,560,0,420) win.Position=UDim2.new(0.5,-280,0.5,-210) win.Parent=gui corner(win,UDim.new(0,14)) stroke(win,t.line,1,0.3) STATE.window=win

    local top=Instance.new("Frame") top.BackgroundColor3=t.bg1 top.BorderSizePixel=0 top.Size=UDim2.new(1,0,0,46) top.Parent=win corner(top,UDim.new(0,14))
    local tm=Instance.new("Frame") tm.BackgroundColor3=t.bg1 tm.BorderSizePixel=0 tm.Size=UDim2.new(1,0,0,16) tm.Position=UDim2.new(0,0,1,-16) tm.Parent=top
    local brand=Instance.new("TextLabel") brand.BackgroundTransparency=1 brand.Position=UDim2.new(0,16,0,0) brand.Size=UDim2.new(0,220,1,0) brand.Font=t.fontBold brand.Text=CONFIG.name brand.TextSize=18 brand.TextColor3=t.text brand.TextXAlignment=Enum.TextXAlignment.Left brand.Parent=top
    local bgr=Instance.new("UIGradient") bgr.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,t.accent),ColorSequenceKeypoint.new(0.5,t.accent2),ColorSequenceKeypoint.new(1,t.accent3)}) bgr.Parent=brand
    local sub=Instance.new("TextLabel") sub.BackgroundTransparency=1 sub.Position=UDim2.new(0,136,0,0) sub.Size=UDim2.new(0,220,1,0) sub.Font=t.font sub.Text="// "..CONFIG.sub.."  v"..CONFIG.version sub.TextSize=11 sub.TextColor3=t.muted sub.TextXAlignment=Enum.TextXAlignment.Left sub.Parent=top

    local function mkBtn(txt,col,x) local b=Instance.new("TextButton") b.Size=UDim2.new(0,34,0,30) b.Position=UDim2.new(1,x,0,8) b.BackgroundColor3=col b.AutoButtonColor=true b.Text=txt b.Font=t.fontBold b.TextSize=16 b.TextColor3=t.bg0 b.ZIndex=3 b.Parent=top corner(b,UDim.new(0,8)) return b end
    local closeBtn=mkBtn("X",t.bad,-44) local maxBtn=mkBtn("+",t.warn,-84) local minBtn=mkBtn("—",t.good,-124)

    local side=Instance.new("Frame") side.BackgroundColor3=t.bg1 side.BorderSizePixel=0 side.Position=UDim2.new(0,0,0,46) side.Size=UDim2.new(0,160,1,-46) side.Parent=win
    local swf=Instance.new("Frame") swf.BackgroundColor3=t.bg2 swf.BorderSizePixel=0 swf.Position=UDim2.new(0,10,0,10) swf.Size=UDim2.new(1,-20,0,30) swf.Parent=side corner(swf,UDim.new(0,8)) stroke(swf,t.line,1,0.3)
    local searchBox=Instance.new("TextBox") searchBox.BackgroundTransparency=1 searchBox.Size=UDim2.new(1,-16,1,0) searchBox.Position=UDim2.new(0,10,0,0) searchBox.PlaceholderText="buscar…" searchBox.PlaceholderColor3=t.muted searchBox.Text="" searchBox.Font=t.font searchBox.TextSize=12 searchBox.TextColor3=t.text searchBox.TextXAlignment=Enum.TextXAlignment.Left searchBox.ClearTextOnFocus=false searchBox.Parent=swf UI.searchBox=searchBox

    local tabScroll=Instance.new("ScrollingFrame") tabScroll.BackgroundTransparency=1 tabScroll.BorderSizePixel=0 tabScroll.Position=UDim2.new(0,0,0,50) tabScroll.Size=UDim2.new(1,0,1,-50) tabScroll.ScrollBarThickness=2 tabScroll.ScrollBarImageColor3=t.accent tabScroll.CanvasSize=UDim2.new(0,0,0,0) tabScroll.AutomaticCanvasSize=Enum.AutomaticSize.Y tabScroll.Parent=side
    local tll=Instance.new("UIListLayout") tll.Padding=UDim.new(0,4) tll.Parent=tabScroll pad(tabScroll,6,10,20,10)

    local content=Instance.new("Frame") content.BackgroundColor3=t.bg0 content.BorderSizePixel=0 content.Position=UDim2.new(0,160,0,46) content.Size=UDim2.new(1,-160,1,-46-24) content.Parent=win UI.content=content

    local status=Instance.new("Frame") status.BackgroundColor3=t.bg1 status.BorderSizePixel=0 status.Position=UDim2.new(0,0,1,-24) status.Size=UDim2.new(1,0,0,24) status.Parent=win corner(status,UDim.new(0,14))
    local sm=Instance.new("Frame") sm.BackgroundColor3=t.bg1 sm.BorderSizePixel=0 sm.Size=UDim2.new(1,0,0,16) sm.Parent=status
    local statusText=Instance.new("TextLabel") statusText.BackgroundTransparency=1 statusText.Size=UDim2.new(1,-20,1,0) statusText.Position=UDim2.new(0,10,0,0) statusText.Font=t.font statusText.TextSize=11 statusText.TextColor3=t.muted statusText.Text="pronto" statusText.TextXAlignment=Enum.TextXAlignment.Left statusText.Parent=status UI.statusBar=statusText

    for i,name in ipairs(STATE.tabOrder) do
        local tb=Instance.new("TextButton") tb.BackgroundColor3=t.bg2 tb.BackgroundTransparency=1 tb.AutoButtonColor=false tb.Size=UDim2.new(1,0,0,30) tb.Text="" tb.Parent=tabScroll corner(tb,UDim.new(0,7))
        local td=Instance.new("Frame") td.BackgroundColor3=t.accent td.Size=UDim2.new(0,3,0,14) td.Position=UDim2.new(0,6,0.5,-7) td.BorderSizePixel=0 td.BackgroundTransparency=1 td.Parent=tb corner(td,UDim.new(1,0))
        local lb=Instance.new("TextLabel") lb.BackgroundTransparency=1 lb.Position=UDim2.new(0,16,0,0) lb.Size=UDim2.new(1,-20,1,0) lb.Font=t.fontSemi lb.Text=name lb.TextColor3=t.subtext lb.TextSize=12 lb.TextXAlignment=Enum.TextXAlignment.Left lb.Parent=tb
        local body=Instance.new("ScrollingFrame") body.BackgroundTransparency=1 body.BorderSizePixel=0 body.Size=UDim2.new(1,0,1,0) body.ScrollBarThickness=3 body.ScrollBarImageColor3=t.accent body.CanvasSize=UDim2.new(0,0,0,0) body.AutomaticCanvasSize=Enum.AutomaticSize.Y body.Visible=false body.Parent=content pad(body,16,16,16,16)
        local bl=Instance.new("UIListLayout") bl.Padding=UDim.new(0,10) bl.SortOrder=Enum.SortOrder.LayoutOrder bl.Parent=body body.Name=name
        UI.tabs[name]={button=tb,label=lb,dot=td,frame=body,order=i,built=false}
        tb.MouseEnter:Connect(function() if STATE.activeTab~=name then TweenService:Create(tb,TweenInfo.new(0.15),{BackgroundTransparency=0.7}):Play() end end)
        tb.MouseLeave:Connect(function() if STATE.activeTab~=name then TweenService:Create(tb,TweenInfo.new(0.15),{BackgroundTransparency=1}):Play() end end)
        tb.MouseButton1Click:Connect(function() UI.selectTab(name) end)
    end

    local function layout()
        local cam=Workspace.CurrentCamera if not cam then return end local vs=cam.ViewportSize if vs.X<1 or vs.Y<1 then return end
        local touch=UserInputService.TouchEnabled and not UserInputService.MouseEnabled
        local compact=touch or vs.X<760
        local W=math.clamp(math.floor(vs.X*(compact and 0.94 or 0.60)),300,760)
        local H=math.clamp(math.floor(vs.Y*(compact and 0.90 or 0.80)),240,480)
        win.Size=UDim2.fromOffset(W,H) win.Position=UDim2.fromOffset(math.floor((vs.X-W)/2),math.floor((vs.Y-H)/2))
        local sw=compact and 104 or 160 side.Size=UDim2.new(0,sw,1,-46) content.Position=UDim2.new(0,sw,0,46) content.Size=UDim2.new(1,-sw,1,-46-24)
    end
    layout() Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)

    top.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then local ds=i.Position local sp=win.Position DRAG.handler=function(p) local d=p-ds win.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y) end end end)
    do local moved,ds,sp
        fab.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then moved=false ds=i.Position sp=fab.Position DRAG.handler=function(p) local d=p-ds if math.abs(d.X)+math.abs(d.Y)>6 then moved=true end fab.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y) end end end)
        fab.InputEnded:Connect(function(i) if (i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch) and not moved then win.Visible=not win.Visible end end)
    end
    local isMax=false
    closeBtn.MouseButton1Click:Connect(function() win.Visible=false end)
    minBtn.MouseButton1Click:Connect(function() win.Visible=false end)
    maxBtn.MouseButton1Click:Connect(function() if not isMax then win:TweenSizeAndPosition(UDim2.new(1,-24,1,-24),UDim2.new(0,12,0,12),"Out","Quad",0.18,true) isMax=true else layout() isMax=false end end)
    searchBox:GetPropertyChangedSignal("Text"):Connect(function() STATE.search=U.lower(searchBox.Text) UI.applySearch() end)
    return gui
end

function UI.selectTab(name)
    local t=CONFIG.theme local info=UI.tabs[name] if not info then return end
    if not info.built then UI.buildTab(name) info.built=true end
    for n,d in pairs(UI.tabs) do
        if n==name then d.frame.Visible=true d.label.TextColor3=t.text d.dot.BackgroundTransparency=0 TweenService:Create(d.button,TweenInfo.new(0.15),{BackgroundTransparency=0.4}):Play()
        else d.frame.Visible=false d.label.TextColor3=t.subtext d.dot.BackgroundTransparency=1 TweenService:Create(d.button,TweenInfo.new(0.15),{BackgroundTransparency=1}):Play() end
    end
    STATE.activeTab=name SAVE.write()
end
function UI.setStatus(txt,kind) if not UI.statusBar then return end UI.statusBar.Text=txt or "idle." local t=CONFIG.theme UI.statusBar.TextColor3=(kind=="good" and t.good) or (kind=="bad" and t.bad) or (kind=="warn" and t.warn) or t.muted end
function UI.applySearch() local q=STATE.search for id,info in pairs(STATE.featureIndex) do if info.control and info.control.Parent then if q=="" then info.control.Visible=true else info.control.Visible=string.find(U.lower(info.title),q,1,true)~=nil end end end end

--==================================================================================================
-- COMPONENTS
--==================================================================================================
local COMP={}
local function _section(parent,title) local t=CONFIG.theme local h=Instance.new("Frame") h.BackgroundTransparency=1 h.Size=UDim2.new(1,0,0,28) h.Parent=parent local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Size=UDim2.new(1,0,1,0) l.Font=t.fontBold l.Text=string.upper(title) l.TextSize=12 l.TextColor3=t.accent2 l.TextXAlignment=Enum.TextXAlignment.Left l.Parent=h local u=Instance.new("Frame") u.BackgroundColor3=t.line u.BorderSizePixel=0 u.Size=UDim2.new(1,0,0,1) u.Position=UDim2.new(0,0,1,-1) u.BackgroundTransparency=0.5 u.Parent=h return h end
local function _row(parent,title,desc) local t=CONFIG.theme local row=Instance.new("Frame") row.BackgroundColor3=t.bg2 row.BorderSizePixel=0 row.Size=UDim2.new(1,0,0,46) row.Parent=parent corner(row,UDim.new(0,8)) stroke(row,t.line,1,0.5) local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Position=UDim2.new(0,12,0,6) l.Size=UDim2.new(1,-170,0,16) l.Font=t.fontSemi l.Text=title l.TextSize=13 l.TextColor3=t.text l.TextXAlignment=Enum.TextXAlignment.Left l.Parent=row if desc then row.Size=UDim2.new(1,0,0,56) local d=Instance.new("TextLabel") d.BackgroundTransparency=1 d.Position=UDim2.new(0,12,0,24) d.Size=UDim2.new(1,-20,0,28) d.Font=t.font d.Text=desc d.TextSize=11 d.TextColor3=t.muted d.TextXAlignment=Enum.TextXAlignment.Left d.TextYAlignment=Enum.TextYAlignment.Top d.TextWrapped=true d.Parent=row end local star=Instance.new("TextButton") star.BackgroundTransparency=1 star.Size=UDim2.new(0,22,0,22) star.Position=UDim2.new(1,-30,0,4) star.Font=t.fontBold star.Text="☆" star.TextSize=16 star.TextColor3=t.muted star.AutoButtonColor=false star.Parent=row return row,star end
local function _fav(id,star) local t=CONFIG.theme local function ap() if STATE.favorites[id] then star.Text="★" star.TextColor3=t.warn else star.Text="☆" star.TextColor3=t.muted end end ap() star.MouseButton1Click:Connect(function() STATE.favorites[id]=not STATE.favorites[id] or nil ap() SAVE.write() end) end
function COMP.section(p,tt) return _section(p,tt) end
function COMP.label(parent,text) local t=CONFIG.theme local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Size=UDim2.new(1,0,0,20) l.Font=t.font l.Text=text l.TextSize=12 l.TextColor3=t.subtext l.TextXAlignment=Enum.TextXAlignment.Left l.TextWrapped=true l.AutomaticSize=Enum.AutomaticSize.Y l.Parent=parent return l end
function COMP.toggle(parent,id,title,desc,default,onChange)
    local t=CONFIG.theme local row,star=_row(parent,title,desc)
    local sb=Instance.new("TextButton") sb.Size=UDim2.new(0,42,0,22) sb.Position=UDim2.new(1,-92,0,12) sb.BackgroundColor3=t.bg3 sb.AutoButtonColor=false sb.Text="" sb.Parent=row corner(sb,UDim.new(1,0)) stroke(sb,t.line,1,0.3)
    local knob=Instance.new("Frame") knob.Size=UDim2.new(0,18,0,18) knob.Position=UDim2.new(0,2,0.5,-9) knob.BackgroundColor3=t.muted knob.BorderSizePixel=0 knob.Parent=sb corner(knob,UDim.new(1,0))
    local value
    local function set(v,silent) value=v and true or false STATE.flags[id]=value if value then TweenService:Create(knob,TweenInfo.new(0.15),{Position=UDim2.new(1,-20,0.5,-9),BackgroundColor3=t.accent2}):Play() TweenService:Create(sb,TweenInfo.new(0.15),{BackgroundColor3=Color3.new(t.accent.R*0.2,t.accent.G*0.2,t.accent.B*0.3)}):Play() else TweenService:Create(knob,TweenInfo.new(0.15),{Position=UDim2.new(0,2,0.5,-9),BackgroundColor3=t.muted}):Play() TweenService:Create(sb,TweenInfo.new(0.15),{BackgroundColor3=t.bg3}):Play() end if not silent and onChange then U.safe(onChange,value) end if not silent then SAVE.write() end end
    local initial=STATE.flags[id] if initial==nil then initial=default and true or false end set(initial,true) if initial and onChange then task.spawn(function() U.safe(onChange,true) end) end
    sb.MouseButton1Click:Connect(function() set(not value) end)
    STATE.featureIndex[id]={tab=parent.Name,title=title,control=row} _fav(id,star)
    return {set=set,get=function() return value end}
end
function COMP.button(parent,id,title,desc,onClick)
    local t=CONFIG.theme local row,star=_row(parent,title,desc)
    local b=Instance.new("TextButton") b.Size=UDim2.new(0,72,0,24) b.Position=UDim2.new(1,-124,0,11) b.BackgroundColor3=t.accent b.AutoButtonColor=true b.Text="run" b.Font=t.fontSemi b.TextSize=12 b.TextColor3=t.bg0 b.Parent=row corner(b,UDim.new(0,6))
    b.MouseButton1Click:Connect(function() task.spawn(function() U.safe(onClick) end) end)
    STATE.featureIndex[id]={tab=parent.Name,title=title,control=row} _fav(id,star)
    return {button=b}
end
function COMP.slider(parent,id,title,desc,min,max,default,step,onChange)
    local t=CONFIG.theme local row,star=_row(parent,title,desc) row.Size=UDim2.new(1,0,0,70)
    local val=Instance.new("TextLabel") val.BackgroundTransparency=1 val.Position=UDim2.new(1,-66,0,6) val.Size=UDim2.new(0,46,0,18) val.Font=t.fontBold val.TextSize=12 val.TextColor3=t.accent2 val.TextXAlignment=Enum.TextXAlignment.Right val.Parent=row
    local bar=Instance.new("Frame") bar.BackgroundColor3=t.bg3 bar.BorderSizePixel=0 bar.Position=UDim2.new(0,12,1,-22) bar.Size=UDim2.new(1,-24,0,6) bar.Parent=row corner(bar,UDim.new(1,0))
    local fill=Instance.new("Frame") fill.BackgroundColor3=t.accent2 fill.BorderSizePixel=0 fill.Size=UDim2.new(0,0,1,0) fill.Parent=bar corner(fill,UDim.new(1,0))
    local value
    local function set(v,silent) v=math.clamp(v,min,max) if step then v=math.floor(v/step+0.5)*step end value=v STATE.flags[id]=v fill.Size=UDim2.new((v-min)/math.max(1e-6,max-min),0,1,0) val.Text=(step and step<1) and string.format("%.2f",v) or tostring(math.floor(v)) if not silent and onChange then U.safe(onChange,v) end if not silent then SAVE.write() end end
    local initial=STATE.flags[id] if type(initial)~="number" then initial=default end set(initial,true) if onChange then task.spawn(function() U.safe(onChange,initial) end) end
    bar.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then local function upd(p) set(min+math.clamp((p.X-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1)*(max-min)) end upd(i.Position) DRAG.handler=upd end end)
    STATE.featureIndex[id]={tab=parent.Name,title=title,control=row} _fav(id,star)
    return {set=set,get=function() return value end}
end
function COMP.textbox(parent,id,title,desc,ph,onSubmit)
    local t=CONFIG.theme local row,star=_row(parent,title,desc)
    local tb=Instance.new("TextBox") tb.Size=UDim2.new(0,150,0,26) tb.Position=UDim2.new(1,-188,0,10) tb.BackgroundColor3=t.bg3 tb.Text=STATE.flags[id] or "" tb.PlaceholderText=ph or "" tb.PlaceholderColor3=t.muted tb.Font=t.font tb.TextSize=11 tb.TextColor3=t.text tb.ClearTextOnFocus=false tb.Parent=row corner(tb,UDim.new(0,6)) stroke(tb,t.line,1,0.3) pad(tb,0,6,0,6)
    tb.FocusLost:Connect(function(e) STATE.flags[id]=tb.Text SAVE.write() if e and onSubmit then U.safe(onSubmit,tb.Text) end end)
    STATE.featureIndex[id]={tab=parent.Name,title=title,control=row} _fav(id,star)
    return {get=function() return tb.Text end,set=function(v) tb.Text=v end}
end
function COMP.info(parent,title,getter)
    local t=CONFIG.theme local row=Instance.new("Frame") row.BackgroundColor3=t.bg2 row.BorderSizePixel=0 row.Size=UDim2.new(1,0,0,44) row.Parent=parent corner(row,UDim.new(0,8)) stroke(row,t.line,1,0.5)
    local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Position=UDim2.new(0,12,0,6) l.Size=UDim2.new(1,-24,0,14) l.Font=t.font l.Text=title l.TextSize=11 l.TextColor3=t.muted l.TextXAlignment=Enum.TextXAlignment.Left l.Parent=row
    local val=Instance.new("TextLabel") val.BackgroundTransparency=1 val.Position=UDim2.new(0,12,0,20) val.Size=UDim2.new(1,-24,0,18) val.Font=t.fontBold val.Text="—" val.TextSize=15 val.TextColor3=t.text val.TextXAlignment=Enum.TextXAlignment.Left val.Parent=row
    POLL.add(val,getter,parent) return {row=row}
end

--==================================================================================================
-- TABS
--==================================================================================================
local TABS={}
local function startFarm() STATE.flags["fish.farm"]=true _loop("fish.farm",0.05,F.fishTick) NOTIFY.push("fish","auto fish (remote) ligado","good") UI.setStatus("auto fish por remote","good") end
local function stopFarm() STATE.flags["fish.farm"]=false F.resetRod() NOTIFY.push("stop","parado","warn") UI.setStatus("parado","warn") end

function TABS.Main(body)
    COMP.section(body,"status")
    COMP.info(body,"money",function() local v=F.listLeaderstats("money") or F.listLeaderstats("coin") or F.listLeaderstats("cash") return v and ("$"..U.comma(v)) or "—" end)
    COMP.info(body,"level",function() return F.listLeaderstats("level") or "—" end)
    COMP.info(body,"rod",function() return F.equippedRodName() or "—" end)
    COMP.info(body,"catches (sessao)",function() return STATE.bestiary.session end)
    COMP.info(body,"Net",function() return NET.folder() and "ligado" or "NAO achei packages.Net" end)
    COMP.section(body,"controle")
    COMP.toggle(body,"main.hud","Mostrar HUD",nil,false,function(on) if STATE.hud then STATE.hud.Visible=on end end)
    COMP.button(body,"main.start","Start Auto Fish",nil,function() startFarm() end)
    COMP.button(body,"main.stop","Stop",nil,function() stopFarm() end)
    COMP.section(body,"nota")
    for _,s in ipairs(CONTENT.note) do COMP.label(body,"• "..s) end
end
function TABS.Fish(body)
    COMP.section(body,"auto fish (remote real)")
    COMP.label(body,"Dispara Cast -> Shake -> Reel/Finish em packages.Net. Sem input, sem cursor. Equipa a vara antes.")
    COMP.button(body,"fish.start","Start Auto Fish",nil,function() startFarm() end)
    COMP.button(body,"fish.stop","Stop",nil,function() stopFarm() end)
    COMP.toggle(body,"fish.turbo","Turbo","tempos minimos",false,nil)
    COMP.section(body,"afinacao do ciclo (se pescar mas nao pegar)")
    COMP.toggle(body,"fish.autoReset","Auto-reset vara no ciclo","destrava a vara antes de cada cast (mata o 'buga')",true,nil)
    COMP.slider(body,"fish.power","Cast power (arg)","se o cast nao quer arg, desliga abaixo",0,100,100,1,nil)
    COMP.toggle(body,"fish.sendPower","Enviar power no cast",nil,true,nil)
    COMP.toggle(body,"fish.castBool","Enviar 2o arg (false) no cast","teu teste usou Cast(power,false)",true,nil)
    COMP.slider(body,"fish.shakeCount","Qtd de Shake por ciclo",nil,1,60,15,1,nil)
    COMP.toggle(body,"fish.shakeStart","Chamar LureShake/Start",nil,true,nil)
    COMP.toggle(body,"fish.reelStart","Chamar Reel/Start",nil,true,nil)
    COMP.slider(body,"fish.castWait","Espera pos-cast (s)",nil,0.1,3,0.4,0.1,nil)
    COMP.slider(body,"fish.reelWait","Espera pre-finish (s)",nil,0.05,3,0.15,0.05,nil)
    COMP.slider(body,"fish.cycleWait","Espera fim de ciclo (s)",nil,0.05,3,0.3,0.05,nil)
    COMP.textbox(body,"fish.finishArg","Arg do Reel/Finish","vazio | true | one | hundred",'vazio',nil)
    COMP.section(body,"teste manual")
    COMP.button(body,"fish.testCast","Testar so Cast",nil,function() local ok,e=F.castOnce() NOTIFY.push("cast",ok and "disparado" or tostring(e),ok and "good" or "warn") end)
    COMP.button(body,"fish.testShake","Testar 10 Shake",nil,function() for _=1,10 do NET.fire(CONFIG.R.shake) task.wait(0.05) end NOTIFY.push("shake","10 disparados","good") end)
    COMP.button(body,"fish.testFinish","Testar Reel/Finish",nil,function() local ok,e=NET.fire(CONFIG.R.reelFinish) NOTIFY.push("finish",ok and "disparado" or tostring(e),ok and "good" or "warn") end)
    COMP.button(body,"fish.reset","Destravar vara (Reset)",nil,function() F.resetRod() NOTIFY.push("reset","vara resetada","good") end)
    COMP.section(body,"vara")
    COMP.textbox(body,"fish.rodName","Nome da vara",nil,"ex: Lucky Rod",nil)
    COMP.button(body,"fish.equip","Equipar (backpack)",nil,function() local ok=F.equipRodBackpack(STATE.flags["fish.rodName"] or "") NOTIFY.push("rod",ok and "equipada" or "nao achei no backpack",ok and "good" or "warn") end)
end
function TABS.Extra(body)
    COMP.section(body,"appraise anywhere (mutation/enchant)")
    COMP.label(body,"Usa RF/AppraiseAnywhere/Fire — appraisa o peixe segurado de qualquer lugar. Bom pra rolar mutacao.")
    COMP.button(body,"ex.appraise","Appraise 1x",nil,function() local ok,e=F.appraiseOnce() NOTIFY.push("appraise",ok and "disparado" or tostring(e),ok and "good" or "warn") end)
    COMP.toggle(body,"ex.appraiseAuto","Auto Appraise",nil,false,function(on) if on then _loop("ex.appraiseAuto",1.0,function() F.appraiseOnce() end) else _stop("ex.appraiseAuto") end end)
    COMP.section(body,"outros (no-arg — experimental)")
    COMP.button(body,"ex.daily","Claim Daily Reward",nil,function() local ok,e=NET.fire(CONFIG.R.dailyClaim) NOTIFY.push("daily",ok and "disparado" or tostring(e),ok and "good" or "warn") end)
    COMP.button(body,"ex.crabClaim","Crab Cage: Claim",nil,function() local ok,e=NET.invoke(CONFIG.R.crabClaim) NOTIFY.push("crab",ok and "claim" or tostring(e),ok and "good" or "warn") end)
    COMP.button(body,"ex.crabPlace","Crab Cage: Place",nil,function() local ok,e=NET.invoke(CONFIG.R.crabPlace) NOTIFY.push("crab",ok and "place" or tostring(e),ok and "good" or "warn") end)
    COMP.section(body,"remote runner (testar qualquer um dos 723)")
    COMP.label(body,"Digita o nome exato (ex: RE/DailyReward/Claim), escolhe tipo e arg, e dispara. Pra achar args sem eu chutar.")
    COMP.textbox(body,"rr.name","Nome do remote",nil,"RE/... ou RF/...",nil)
    COMP.textbox(body,"rr.arg","Arg (opcional)",nil,"numero/texto/vazio",nil)
    COMP.button(body,"rr.fire","FireServer",nil,function() local nm=STATE.flags["rr.name"] or "" local a=STATE.flags["rr.arg"] local arg=tonumber(a) if a==nil or a=="" then local ok,e=NET.fire(nm) NOTIFY.push("RE",ok and "ok" or tostring(e),ok and "good" or "warn") else if arg==nil then arg=a end local ok,e=NET.fire(nm,arg) NOTIFY.push("RE",ok and "ok" or tostring(e),ok and "good" or "warn") end end)
    COMP.button(body,"rr.invoke","InvokeServer",nil,function() local nm=STATE.flags["rr.name"] or "" local a=STATE.flags["rr.arg"] local arg=tonumber(a) if a==nil or a=="" then local ok,res=NET.invoke(nm) NOTIFY.push("RF",ok and ("ok: "..tostring(res):sub(1,24)) or tostring(res),ok and "good" or "warn") else if arg==nil then arg=a end local ok,res=NET.invoke(nm,arg) NOTIFY.push("RF",ok and ("ok: "..tostring(res):sub(1,24)) or tostring(res),ok and "good" or "warn") end end)
end
function TABS.Player(body)
    COMP.section(body,"movimento")
    COMP.slider(body,"player.speed","WalkSpeed",nil,8,250,16,1,function(v) CHAR.speed=v CHAR.applySpeed() end)
    COMP.slider(body,"player.jump","JumpPower",nil,30,400,50,1,function(v) CHAR.jump=v CHAR.applyJump() end)
    COMP.toggle(body,"player.infjump","Infinite Jump",nil,false,function(on) if on then CHAR.startInfJump() else CHAR.stopInfJump() end end)
    COMP.toggle(body,"player.noclip","Noclip",nil,false,function(on) if on then CHAR.startNoclip() else CHAR.stopNoclip() end end)
    COMP.toggle(body,"player.afk","Anti-AFK",nil,false,function(on) if on then CHAR.startAFK() else CHAR.stopAFK() end end)
    COMP.section(body,"utilidade")
    COMP.button(body,"player.respawn","Respawn",nil,function() local _,_,h=U.getChar(0.5) if h then h.Health=0 end end)
    COMP.button(body,"player.rejoin","Rejoin",nil,function() TeleportService:Teleport(game.PlaceId,LocalPlayer) end)
end
function TABS.Stealth(body)
    COMP.section(body,"comportamento (agora importa — fire)")
    COMP.label(body,"O risco agora e disparar remote em padrao desumano. Rate-limit + jitter deixam mais humano. NAO e no-ban. Alt e o escudo.")
    COMP.toggle(body,"stealth.on","Stealth ligado",nil,false,function() CHAR.applySpeed() CHAR.applyJump() end)
    COMP.toggle(body,"stealth.jitter","Timing Jitter",nil,true,nil)
    COMP.toggle(body,"stealth.safe","Fire Rate Limit","intervalo minimo entre fires",false,nil)
    COMP.slider(body,"stealth.fireMin","Intervalo min (s)",nil,0.03,0.5,0.07,0.01,nil)
    COMP.toggle(body,"stealth.clampMove","Clamp Movimento","speed<=32, jump<=90",true,function() CHAR.applySpeed() CHAR.applyJump() end)
end
function TABS.Info(body)
    COMP.section(body,"pesca (mecanica)")
    for _,s in ipairs(CONTENT.reelInfo) do COMP.label(body,"• "..s) end
    COMP.section(body,"luck")
    for _,s in ipairs(CONTENT.luckInfo) do COMP.label(body,"• "..s) end
    COMP.section(body,"remotes de pesca (teu build)")
    for _,k in ipairs({"cast","shakeStart","shake","reelStart","reelFinish","reset","appraiseFire"}) do COMP.label(body,"• "..k.." = "..CONFIG.R[k].."  ["..(NET.exists(CONFIG.R[k]) and "ok" or "falta").."]") end
    COMP.section(body,"luck rods")
    for _,r in ipairs(CONTENT.luckRods) do COMP.label(body,"• "..r) end
end
function TABS.Settings(body)
    COMP.section(body,"config")
    COMP.button(body,"set.save","Save Config",nil,function() SAVE.write() NOTIFY.push("config","salvo","good") end)
    COMP.button(body,"set.wipe","Wipe Config",nil,function() STATE.flags={} STATE.favorites={} SAVE.write() NOTIFY.push("config","zerado","warn") end)
    COMP.section(body,"sobre")
    COMP.label(body,"VOID HUB v"..CONFIG.version.." — engine por remote real (packages.Net). Sem scan, sem cursor.")
    COMP.button(body,"set.unload","Unload",nil,function() for _,c in pairs(STATE.connections) do pcall(function() c:Disconnect() end) end for k in pairs(STATE.threads) do STATE.flags[k]=false end CHAR.stopNoclip() CHAR.stopInfJump() CHAR.stopAFK() if UI.root then UI.root:Destroy() end getgenv().VoidHub_Loaded=nil end)
end

--==================================================================================================
-- BUILD TAB + INIT
--==================================================================================================
function UI.buildTab(name) local info=UI.tabs[name] if not info then return end info.frame:ClearAllChildren() local l=Instance.new("UIListLayout") l.Padding=UDim.new(0,10) l.SortOrder=Enum.SortOrder.LayoutOrder l.Parent=info.frame pad(info.frame,16,16,16,16) info.frame.Name=name local b=TABS[name] if b then U.safe(b,info.frame) end end

local function init()
    SAVE.load() UI.build() UI.selectTab(STATE.activeTab or "Main")
    if STATE.flags["main.hud"] and STATE.hud then STATE.hud.Visible=true end
    local okNet=NET.folder()~=nil
    UI.setStatus(okNet and "Net ligado · engine por remote" or "NAO achei packages.Net", okNet and "good" or "bad")
    NOTIFY.push(CONFIG.name.." "..CONFIG.version, okNet and "Net ligado. Auto fish por remote pronto." or "nao achei packages.Net — me avisa", okNet and "good" or "bad",6)
end
U.safe(init)
