-- VoidHub.lua  v3.2.0  (REMOTE ENGINE + LEARN + AUTO + REEL READER)
if getgenv().VoidHub_Loaded then pcall(function() getgenv().VoidHub_Loaded:Destroy() end) getgenv().VoidHub_Loaded=nil end

local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local ReplicatedFirst=game:GetService("ReplicatedFirst")
local RunService=game:GetService("RunService")
local UserInputService=game:GetService("UserInputService")
local TweenService=game:GetService("TweenService")
local HttpService=game:GetService("HttpService")
local CoreGui=game:GetService("CoreGui")
local Workspace=game:GetService("Workspace")
local TeleportService=game:GetService("TeleportService")

local hookmetamethod=hookmetamethod
local getnamecallmethod=getnamecallmethod
local decompileFn=decompile
local setclipboardFn=(setclipboard or (syn and syn.write_clipboard) or toclipboard)

local LocalPlayer=Players.LocalPlayer
if not LocalPlayer then Players:GetPropertyChangedSignal("LocalPlayer"):Wait() LocalPlayer=Players.LocalPlayer end

local CONFIG = {
    name="VOID HUB", sub="Fisch", version="3.2.0", folder="VoidHub", saveFile="VoidHub/config.json",
    theme={
        bg0=Color3.fromRGB(10,10,16), bg1=Color3.fromRGB(16,16,24), bg2=Color3.fromRGB(22,22,34),
        bg3=Color3.fromRGB(28,28,42), line=Color3.fromRGB(46,50,78), text=Color3.fromRGB(235,236,244),
        subtext=Color3.fromRGB(160,164,190), muted=Color3.fromRGB(110,114,140),
        accent=Color3.fromRGB(96,140,255), accent2=Color3.fromRGB(80,220,255), accent3=Color3.fromRGB(170,100,255),
        good=Color3.fromRGB(96,220,140), bad=Color3.fromRGB(240,96,112), warn=Color3.fromRGB(240,196,96),
        font=Enum.Font.Gotham, fontBold=Enum.Font.GothamBold, fontSemi=Enum.Font.GothamMedium, radius=UDim.new(0,10),
    },
    R={
        cast="RF/FishingRod/Cast", shakeStart="RF/LureShake/Start", shake="RE/LureShake/Shake",
        shakeStop="RE/LureShake/Stop", reelStart="RF/Reel/Start", reelFinish="RE/Reel/Finish", reelAbort="RE/Reel/Abort",
        reset="RE/FishingRod/Reset",
        appraiseFire="RF/AppraiseAnywhere/Fire", appraiseValid="RF/AppraiseAnywhere/HaveValidFish", appraiseCost="RF/AppraiseAnywhere/GetCost",
        equipRod="RF/Rod/Equip", baitEquip="RE/Bait/Equip", fastTravel="RE/FastTravel/Teleport",
        crabPlace="RF/CrabCage/Place", crabClaim="RF/CrabCage/Claim",
        dailyClaim="RE/DailyReward/Claim",
        masteryClaim="RE/Mastery/ClaimQuest", masteryLoad="RF/Mastery/LoadQuests", masteryComplete="RE/Mastery/Complete",
        repClaim="RE/ReputationQuests/ClaimQuest", repReload="RE/ReputationQuests/Reload",
        timeClaim="RE/TimeMission/ClaimReward", timeLoad="RE/TimeMission/LoadRewards",
        challengeClaim="RF/Challenges/Claim",
    },
}

local CONTENT = {
    luckRods={"Destiny Rod (+250%)","Lucky Rod","Fortune Rod","Rod of the Depths","Abaia's Spite (180%)","Immortal Rod"},
    luckInfo={
        "Luck real = rod + enchant + bait + weather.",
        "Weather: Frost Moon 9x, Rainbow 8x, Aurora 7x.",
        "Maestria = server-side; ganha por pega aceita.",
    },
    reelInfo={
        "Pesca por REMOTE. Com captura ou Reel Reader, repete args reais.",
        "Maestria e server-side: o Auto Fish ja farma sozinho.",
    },
    note={
        "v3.2.0 aba Auto, Reel Reader e captura dos claims.",
        "Fluxo: Learn liga hook, pesca 1 na mao, grava args.",
        "Reel Reader le o controller pra tirar o arg do Finish.",
    },
}

local STATE = {
    flags={}, favorites={}, learned={},
    tabOrder={"Main","Fish","Auto","Learn","Extra","Player","Teleport","Visual","Stats","Favorites","Tools","Stealth","Info","Settings"},
    activeTab="Main", threads={}, connections={}, search="",
    diag={log={}}, featureIndex={}, bestiary={session=0,t0=os.clock()}, hud=nil, window=nil,
}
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
function U.packArg(v)
    local ty=typeof(v)
    if ty=="number" or ty=="boolean" or ty=="string" then return v end
    if ty=="Vector3" then return {__t="v3",x=v.X,y=v.Y,z=v.Z} end
    if ty=="Vector2" then return {__t="v2",x=v.X,y=v.Y} end
    if ty=="CFrame" then local p=v.Position return {__t="cf",x=p.X,y=p.Y,z=p.Z} end
    if ty=="Instance" then return {__t="inst",path=(select(2,pcall(function() return v:GetFullName() end))) or ""} end
    return {__t="skip",ty=ty}
end
function U.resolveFullName(path)
    if type(path)~="string" or path=="" then return nil end
    local cur=game
    for seg in string.gmatch(path,"[^%.]+") do
        if cur==game then local okS,svc=pcall(function() return game:GetService(seg) end) cur=(okS and svc) or game:FindFirstChild(seg)
        else cur=cur:FindFirstChild(seg) end
        if not cur then return nil end
    end
    return cur
end
function U.unpackArg(v)
    if type(v)~="table" then return v,true end
    if v.__t=="v3" then return Vector3.new(v.x,v.y,v.z),true end
    if v.__t=="v2" then return Vector2.new(v.x,v.y),true end
    if v.__t=="cf" then return CFrame.new(v.x,v.y,v.z),true end
    if v.__t=="inst" then local o=U.resolveFullName(v.path) return o,(o~=nil) end
    return nil,false
end
function U.fmtLearned(name)
    local c=STATE.learned[name]
    if not c then return "-" end
    local parts={}
    for i=1,c.n do
        local v=c.args[i]
        if type(v)=="table" then
            if v.__t=="v3" then parts[i]=string.format("v3(%.0f,%.0f,%.0f)",v.x,v.y,v.z)
            elseif v.__t=="cf" then parts[i]=string.format("cf(%.0f,%.0f,%.0f)",v.x,v.y,v.z)
            elseif v.__t=="inst" then parts[i]="Inst" else parts[i]=v.__t end
        elseif type(v)=="string" then parts[i]='"'..(#v>14 and v:sub(1,14).."~" or v)..'"'
        else parts[i]=tostring(v) end
    end
    return (c.method=="InvokeServer" and "RF" or "RE").."("..table.concat(parts,", ")..")"
end

local NET={_cache=nil,_last={}}
function NET.folder() if NET._cache and NET._cache.Parent then return NET._cache end local pk=ReplicatedStorage:FindFirstChild("packages") or ReplicatedStorage:FindFirstChild("Packages") NET._cache=pk and pk:FindFirstChild("Net") return NET._cache end
function NET.get(name) local n=NET.folder() return n and n:FindFirstChild(name) end
local function throttled(name) if U.stealth() and STATE.flags["stealth.safe"] then local mn=STATE.flags["stealth.fireMin"] or 0.07 if os.clock()-(NET._last[name] or 0)<mn then return true end NET._last[name]=os.clock() end return false end
function NET.fire(name,...) local r=NET.get(name) if not r then return false,"falta "..name end if throttled(name) then return false,"throttle" end if r:IsA("RemoteEvent") or r:IsA("UnreliableRemoteEvent") then return pcall(function(...) r:FireServer(...) end,...) elseif r:IsA("BindableEvent") then return pcall(function(...) r:Fire(...) end,...) end return false,"nao-RE "..name end
function NET.invoke(name,...) local r=NET.get(name) if not r then return false,"falta "..name end if throttled(name) then return false,"throttle" end if r:IsA("RemoteFunction") then local ok,res=pcall(function(...) return r:InvokeServer(...) end,...) return ok,res end return false,"nao-RF "..name end
function NET.exists(name) return NET.get(name)~=nil end

local SPY={hooked=false,old=nil,learning=false,watchAll=false,lastAny="-",reelSrc="(nada lido ainda)",
    fishKeys={CONFIG.R.cast,CONFIG.R.shakeStart,CONFIG.R.shake,CONFIG.R.reelStart,CONFIG.R.reelFinish,CONFIG.R.reelAbort,CONFIG.R.reset}}
SPY.fishSet={} for _,k in ipairs(SPY.fishKeys) do SPY.fishSet[k]=true end
SPY.claimSet={[CONFIG.R.masteryClaim]=true,[CONFIG.R.repClaim]=true,[CONFIG.R.timeClaim]=true,[CONFIG.R.challengeClaim]=true,[CONFIG.R.dailyClaim]=true,[CONFIG.R.crabClaim]=true}
function SPY.capable() return (hookmetamethod~=nil and getnamecallmethod~=nil) end
function SPY.record(self,method,packed)
    local nm=self.Name
    local arr={} for i=1,packed.n do arr[i]=U.packArg(packed[i]) end
    if SPY.fishSet[nm] or SPY.claimSet[nm] then STATE.learned[nm]={method=method,n=packed.n,args=arr,t=os.time()} end
    local parts={} for i=1,packed.n do local v=arr[i] parts[i]=(type(v)=="table" and (v.__t or "t")) or (type(v)=="string" and ('"'..v:sub(1,12)..'"') or tostring(v)) end
    SPY.lastAny=nm.."  ("..table.concat(parts,", ")..")"
end
function SPY.ensure()
    if SPY.hooked then return true end
    if not SPY.capable() then return false end
    local ok=pcall(function()
        SPY.old=hookmetamethod(game,"__namecall",function(self,...)
            if SPY.learning and typeof(self)=="Instance" then
                pcall(function(...)
                    local okm,m=pcall(getnamecallmethod)
                    if okm and (m=="FireServer" or m=="InvokeServer") then
                        local netf=NET.folder()
                        if netf and self:IsDescendantOf(netf) and (SPY.watchAll or SPY.fishSet[self.Name] or SPY.claimSet[self.Name]) then
                            SPY.record(self,m,table.pack(...))
                        end
                    end
                end,...)
            end
            return SPY.old(self,...)
        end)
    end)
    SPY.hooked=ok
    if not ok then table.insert(STATE.diag.log,{t=os.time(),msg="hook falhou"}) end
    return ok
end
function SPY.learnedCount() local n=0 for _,k in ipairs(SPY.fishKeys) do if STATE.learned[k] then n=n+1 end end return n end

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

local F={}
function F.listLeaderstats(key) local l=LocalPlayer:FindFirstChild("leaderstats") if not l then return nil end for _,s in ipairs(l:GetChildren()) do if U.lower(s.Name):find(U.lower(key)) then return s.Value end end return nil end
function F.equippedRodName() local c=LocalPlayer.Character if not c then return nil end for _,t in ipairs(c:GetChildren()) do if t:IsA("Tool") then return t.Name end end end
function F.equipRodBackpack(name) if not name or name=="" then return false end local h=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") if not h then return false end local bp=LocalPlayer:FindFirstChild("Backpack") if bp then for _,tl in ipairs(bp:GetChildren()) do if tl:IsA("Tool") and U.lower(tl.Name):find(U.lower(name),1,true) then h:EquipTool(tl) return true end end end return false end

local R=CONFIG.R
function F.replay(name)
    local c=STATE.learned[name]
    if not c then return nil,"sem-captura" end
    local args,okAll={},true
    for i=1,c.n do local v,good=U.unpackArg(c.args[i]) args[i]=v if not good then okAll=false end end
    if not okAll then return nil,"nao-replayavel" end
    if c.method=="InvokeServer" then return NET.invoke(name,table.unpack(args,1,c.n)) end
    return NET.fire(name,table.unpack(args,1,c.n))
end
function F.castOnce()
    local pw=STATE.flags["fish.power"] or 100
    if STATE.flags["fish.sendPower"]==false then return NET.invoke(R.cast) end
    if STATE.flags["fish.castBool"]==false then return NET.invoke(R.cast,pw) end
    return NET.invoke(R.cast,pw,false)
end
function F.finishFallback()
    local a=STATE.flags["fish.finishArg"]
    if a=="true" then return NET.fire(R.reelFinish,true)
    elseif a=="one" then return NET.fire(R.reelFinish,1)
    elseif a=="hundred" then return NET.fire(R.reelFinish,100)
    else return NET.fire(R.reelFinish) end
end
function F.resetRod() NET.fire(R.reelAbort) NET.fire(R.reset) end
local function step(name,fallback)
    if STATE.flags["fish.useLearned"]~=false and STATE.learned[name] then local ok=F.replay(name) if ok~=nil then return ok end end
    if fallback then return fallback() end
    local r=NET.get(name) if r and r:IsA("RemoteFunction") then return NET.invoke(name) end
    return NET.fire(name)
end
function F.fishTick()
    if not STATE.flags["fish.farm"] then return end
    if STATE.flags["fish.autoReset"]~=false then F.resetRod() task.wait(U.jit(0.1)) end
    step(R.cast,F.castOnce)
    task.wait(U.jit(STATE.flags["fish.castWait"] or 0.4))
    if STATE.flags["fish.shakeStart"]~=false then step(R.shakeStart) end
    local n=STATE.flags["fish.shakeCount"] or 15
    for i=1,n do if not STATE.flags["fish.farm"] then break end step(R.shake) task.wait(STATE.flags["fish.turbo"] and 0.03 or U.jit(0.06)) end
    if STATE.flags["fish.reelStart"]~=false then step(R.reelStart) end
    task.wait(U.jit(STATE.flags["fish.reelWait"] or 0.15))
    local okF=step(R.reelFinish,F.finishFallback)
    if okF~=false then STATE.bestiary.session=STATE.bestiary.session+1 end
    task.wait(U.jit(STATE.flags["fish.cycleWait"] or 0.3))
end
function F.appraiseOnce()
    local okV,valid=NET.invoke(R.appraiseValid)
    if okV and valid==false then return false,"sem peixe valido" end
    return NET.invoke(R.appraiseFire)
end
local function pickId(v,k) if type(v)~="table" then return v end return v.id or v.Id or v.ID or v.index or v.Index or v.quest or v.questId or v.Name or v.name or k end
function F.autoDaily() NET.fire(R.dailyClaim) end
function F.autoCrab() NET.invoke(R.crabClaim) end
function F.autoMastery()
    local ok,list=NET.invoke(R.masteryLoad)
    if ok and type(list)=="table" then
        for k,v in pairs(list) do local id=pickId(v,k) pcall(function() NET.fire(R.masteryClaim,id) end) task.wait(0.08) end
    elseif STATE.learned[R.masteryClaim] then F.replay(R.masteryClaim)
    else pcall(function() NET.fire(R.masteryClaim) end) end
end
function F.autoRep()
    pcall(function() NET.fire(R.repReload) end)
    if STATE.learned[R.repClaim] then F.replay(R.repClaim) else pcall(function() NET.fire(R.repClaim) end) end
end
function F.autoTime()
    if STATE.learned[R.timeClaim] then F.replay(R.timeClaim) else pcall(function() NET.fire(R.timeClaim) end) end
end
function F.scanReel()
    if not decompileFn then SPY.reelSrc="teu executor nao tem decompile. usa o Modo Aprender." return false,"sem decompile" end
    local roots={LocalPlayer:FindFirstChild("PlayerScripts"),ReplicatedStorage,ReplicatedFirst}
    local found,snips=0,{}
    for _,root in ipairs(roots) do
        if root then
            for _,s in ipairs(root:GetDescendants()) do
                if (s:IsA("LocalScript") or s:IsA("ModuleScript")) then
                    local nm=U.lower(s.Name)
                    if nm:find("reel") or nm:find("fish") or nm:find("rod") then
                        local ok,src=pcall(decompileFn,s)
                        if ok and type(src)=="string" and src:find("Reel/Finish",1,true) then
                            local init=1
                            while true do
                                local a,b=src:find("Reel/Finish",init,true)
                                if not a then break end
                                local from=math.max(1,a-90) local to=math.min(#src,b+90)
                                snips[#snips+1]="["..s:GetFullName().."]\n..."..src:sub(from,to).."..."
                                found=found+1 init=b+1
                                if found>=8 then break end
                            end
                        end
                        if found>=8 then break end
                    end
                end
            end
        end
        if found>=8 then break end
    end
    if found==0 then SPY.reelSrc="nao achei 'Reel/Finish' nos scripts decompilados. tenta o Modo Aprender." return false,"nada" end
    SPY.reelSrc=table.concat(snips,"\n\n")
    if setclipboardFn then pcall(setclipboardFn,SPY.reelSrc) end
    return true,found
end

local function corner(p,r) local c=Instance.new("UICorner") c.CornerRadius=r or CONFIG.theme.radius c.Parent=p return c end
local function stroke(p,col,thk,trn) local s=Instance.new("UIStroke") s.Color=col or CONFIG.theme.line s.Thickness=thk or 1 s.Transparency=trn or 0 s.Parent=p return s end
local function pad(p,a,b,c,d) local u=Instance.new("UIPadding") u.PaddingTop=UDim.new(0,a or 0) u.PaddingRight=UDim.new(0,b or a or 0) u.PaddingBottom=UDim.new(0,c or a or 0) u.PaddingLeft=UDim.new(0,d or b or a or 0) u.Parent=p return u end
local function gradient(p,c1,c2,c3,rot) local g=Instance.new("UIGradient") g.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,c1),ColorSequenceKeypoint.new(0.5,c2 or c1),ColorSequenceKeypoint.new(1,c3 or c1)}) g.Rotation=rot or 0 g.Parent=p return g end

local DRAG={handler=nil}
UserInputService.InputChanged:Connect(function(i) if DRAG.handler and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then DRAG.handler(i.Position) end end)
UserInputService.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then DRAG.handler=nil end end)
local function makeDraggable(target,grip) grip.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then local ds=i.Position local sp=target.Position DRAG.handler=function(p) local d=p-ds target.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y) end end end) end

local POLL={items={}}
function POLL.add(l,g,h) table.insert(POLL.items,{label=l,get=g,host=h}) end
task.spawn(function() while true do for i=#POLL.items,1,-1 do local it=POLL.items[i] if not it.label.Parent then table.remove(POLL.items,i) elseif (not it.host) or it.host.Visible then local ok,v=pcall(it.get) if ok and v~=nil then it.label.Text=tostring(v) end end end task.wait(0.8) end end)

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
function SAVE.load() U.makeFolder() local d=U.readJson(CONFIG.saveFile) if type(d)=="table" then STATE.flags=d.flags or {} STATE.favorites=d.favorites or {} STATE.learned=d.learned or {} STATE.activeTab=d.activeTab or "Main" end end
function SAVE.write() U.makeFolder() U.writeJson(CONFIG.saveFile,{flags=STATE.flags,favorites=STATE.favorites,learned=STATE.learned,activeTab=STATE.activeTab,_version=CONFIG.version}) end

local function _loop(name,delay,fn) local old=STATE.threads[name] if old and coroutine.status(old)~="dead" then return end STATE.threads[name]=task.spawn(function() while STATE.flags[name] do local ok,err=pcall(fn) if not ok then table.insert(STATE.diag.log,{t=os.time(),msg=name..":"..tostring(err)}) end task.wait(U.jit(delay or 0.1)) end STATE.threads[name]=nil end) end
local function _autoLoop(id,fn,defInt) local old=STATE.threads[id] if old and coroutine.status(old)~="dead" then return end STATE.threads[id]=task.spawn(function() while STATE.flags[id] do local ok,err=pcall(fn) if not ok then table.insert(STATE.diag.log,{t=os.time(),msg=id..":"..tostring(err)}) end task.wait(U.jit(STATE.flags[id..".int"] or defInt or 10)) end STATE.threads[id]=nil end) end
local function _stop(name) STATE.flags[name]=false STATE.threads[name]=nil end

local UI={root=nil,tabs={},searchBox=nil,statusBar=nil,content=nil}
local function parentGui(g) local ok=pcall(function() if gethui then g.Parent=gethui() elseif syn and syn.protect_gui then syn.protect_gui(g) g.Parent=CoreGui else g.Parent=CoreGui end end) if not ok then g.Parent=LocalPlayer:WaitForChild("PlayerGui") end end

local HUD={}
function HUD.build(parent)
    local t=CONFIG.theme
    local f=Instance.new("Frame") f.Name="VoidHUD" f.BackgroundColor3=t.bg1 f.BorderSizePixel=0 f.Position=UDim2.new(1,-190,0,66) f.Size=UDim2.new(0,178,0,0) f.AutomaticSize=Enum.AutomaticSize.Y f.BackgroundTransparency=0.08 f.Visible=false f.Parent=parent
    corner(f,UDim.new(0,12)) stroke(f,t.accent3,1,0.25) local lay=Instance.new("UIListLayout") lay.Padding=UDim.new(0,4) lay.Parent=f pad(f,8,10,10,10)
    local head=Instance.new("Frame") head.BackgroundTransparency=1 head.Size=UDim2.new(1,0,0,18) head.Parent=f
    local dot=Instance.new("Frame") dot.BackgroundColor3=t.good dot.BorderSizePixel=0 dot.Size=UDim2.new(0,8,0,8) dot.Position=UDim2.new(0,0,0.5,-4) dot.Parent=head corner(dot,UDim.new(1,0))
    local ht=Instance.new("TextLabel") ht.BackgroundTransparency=1 ht.Position=UDim2.new(0,14,0,0) ht.Size=UDim2.new(1,-14,1,0) ht.Font=t.fontBold ht.Text="VOID - Fisch" ht.TextSize=12 ht.TextColor3=t.accent2 ht.TextXAlignment=Enum.TextXAlignment.Left ht.Parent=head gradient(ht,t.accent2,t.accent3,t.accent2,0)
    local function line(label,g) local row=Instance.new("Frame") row.BackgroundTransparency=1 row.Size=UDim2.new(1,0,0,14) row.Parent=f local a=Instance.new("TextLabel") a.BackgroundTransparency=1 a.Size=UDim2.new(0.42,0,1,0) a.Font=t.font a.Text=label a.TextSize=11 a.TextColor3=t.muted a.TextXAlignment=Enum.TextXAlignment.Left a.Parent=row local b=Instance.new("TextLabel") b.BackgroundTransparency=1 b.Position=UDim2.new(0.42,0,0,0) b.Size=UDim2.new(0.58,0,1,0) b.Font=t.fontSemi b.Text="-" b.TextSize=11 b.TextColor3=t.text b.TextXAlignment=Enum.TextXAlignment.Right b.Parent=row POLL.add(b,g,f) return b end
    line("$",function() local v=F.listLeaderstats("money") or F.listLeaderstats("cash") return v and U.comma(v) or "-" end)
    line("lvl",function() return F.listLeaderstats("level") or "-" end)
    line("catch",function() local dt=os.clock()-(STATE.bestiary.t0 or os.clock()) local r=dt>1 and STATE.bestiary.session/(dt/60) or 0 return string.format("%d - %.1f/min",STATE.bestiary.session,r) end)
    local farmLbl=line("farm",function() return STATE.flags["fish.farm"] and "ON" or "off" end)
    line("learn",function() return SPY.learnedCount().."/"..#SPY.fishKeys end)
    task.spawn(function() while f.Parent do farmLbl.TextColor3=STATE.flags["fish.farm"] and t.good or t.muted dot.BackgroundColor3=STATE.flags["fish.farm"] and t.good or t.muted task.wait(0.5) end end)
    local br=Instance.new("Frame") br.BackgroundTransparency=1 br.Size=UDim2.new(1,0,0,26) br.Parent=f local g=Instance.new("UIGridLayout") g.CellSize=UDim2.new(0.5,-3,0,24) g.CellPadding=UDim2.new(0,6,0,0) g.Parent=br
    local function mb(label,col,fn) local b=Instance.new("TextButton") b.BackgroundColor3=col b.AutoButtonColor=true b.Text=label b.Font=t.fontBold b.TextSize=11 b.TextColor3=t.bg0 b.Parent=br corner(b,UDim.new(0,6)) b.MouseButton1Click:Connect(fn) return b end
    local tgl=mb("START",t.good,function() end)
    tgl.MouseButton1Click:Connect(function()
        if STATE.flags["fish.farm"] then STATE.flags["fish.farm"]=false tgl.Text="START" tgl.BackgroundColor3=t.good F.resetRod()
        else STATE.flags["fish.farm"]=true _loop("fish.farm",0.05,F.fishTick) tgl.Text="STOP" tgl.BackgroundColor3=t.bad end
    end)
    mb("MENU",t.accent,function() if STATE.window then STATE.window.Visible=true UI.selectTab("Fish") end end)
    STATE.hud=f makeDraggable(f,head)
    return f
end

function UI.build()
    local t=CONFIG.theme
    local gui=Instance.new("ScreenGui") gui.Name="VoidHub_"..math.random(10000,99999) gui.ResetOnSpawn=false gui.IgnoreGuiInset=true gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    parentGui(gui) UI.root=gui getgenv().VoidHub_Loaded=gui
    NOTIFY._host=makeHost(gui) HUD.build(gui)

    local fab=Instance.new("TextButton") fab.Size=UDim2.new(0,46,0,46) fab.Position=UDim2.new(0,14,0,100) fab.BackgroundColor3=t.bg2 fab.AutoButtonColor=false fab.Text="" fab.Parent=gui corner(fab,UDim.new(1,0)) stroke(fab,t.accent3,1,0.1)
    local fl=Instance.new("TextLabel") fl.BackgroundTransparency=1 fl.Size=UDim2.fromScale(1,1) fl.Font=t.fontBold fl.Text="V" fl.TextColor3=t.accent2 fl.TextSize=22 fl.Parent=fab gradient(fl,t.accent2,t.accent3,t.accent,45)

    local win=Instance.new("Frame") win.BackgroundColor3=t.bg0 win.BorderSizePixel=0 win.Size=UDim2.new(0,560,0,420) win.Position=UDim2.new(0.5,-280,0.5,-210) win.Parent=gui corner(win,UDim.new(0,14)) stroke(win,t.line,1,0.3) STATE.window=win

    local top=Instance.new("Frame") top.BackgroundColor3=t.bg1 top.BorderSizePixel=0 top.Size=UDim2.new(1,0,0,46) top.Parent=win corner(top,UDim.new(0,14))
    local tm=Instance.new("Frame") tm.BackgroundColor3=t.bg1 tm.BorderSizePixel=0 tm.Size=UDim2.new(1,0,0,16) tm.Position=UDim2.new(0,0,1,-16) tm.Parent=top
    local brand=Instance.new("TextLabel") brand.BackgroundTransparency=1 brand.Position=UDim2.new(0,16,0,0) brand.Size=UDim2.new(0,220,1,0) brand.Font=t.fontBold brand.Text=CONFIG.name brand.TextSize=18 brand.TextColor3=t.text brand.TextXAlignment=Enum.TextXAlignment.Left brand.Parent=top gradient(brand,t.accent,t.accent2,t.accent3,0)
    local sub=Instance.new("TextLabel") sub.BackgroundTransparency=1 sub.Position=UDim2.new(0,136,0,0) sub.Size=UDim2.new(0,220,1,0) sub.Font=t.font sub.Text="// "..CONFIG.sub.."  v"..CONFIG.version sub.TextSize=11 sub.TextColor3=t.muted sub.TextXAlignment=Enum.TextXAlignment.Left sub.Parent=top

    local function mkBtn(txt,col,x) local b=Instance.new("TextButton") b.Size=UDim2.new(0,34,0,30) b.Position=UDim2.new(1,x,0,8) b.BackgroundColor3=col b.AutoButtonColor=true b.Text=txt b.Font=t.fontBold b.TextSize=16 b.TextColor3=t.bg0 b.ZIndex=3 b.Parent=top corner(b,UDim.new(0,8)) return b end
    local closeBtn=mkBtn("X",t.bad,-44) local maxBtn=mkBtn("+",t.warn,-84) local minBtn=mkBtn("_",t.good,-124)

    local side=Instance.new("Frame") side.BackgroundColor3=t.bg1 side.BorderSizePixel=0 side.Position=UDim2.new(0,0,0,46) side.Size=UDim2.new(0,160,1,-46) side.Parent=win
    local swf=Instance.new("Frame") swf.BackgroundColor3=t.bg2 swf.BorderSizePixel=0 swf.Position=UDim2.new(0,10,0,10) swf.Size=UDim2.new(1,-20,0,30) swf.Parent=side corner(swf,UDim.new(0,8)) stroke(swf,t.line,1,0.3)
    local searchBox=Instance.new("TextBox") searchBox.BackgroundTransparency=1 searchBox.Size=UDim2.new(1,-16,1,0) searchBox.Position=UDim2.new(0,10,0,0) searchBox.PlaceholderText="buscar" searchBox.PlaceholderColor3=t.muted searchBox.Text="" searchBox.Font=t.font searchBox.TextSize=12 searchBox.TextColor3=t.text searchBox.TextXAlignment=Enum.TextXAlignment.Left searchBox.ClearTextOnFocus=false searchBox.Parent=swf UI.searchBox=searchBox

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
        local sw=compact and 108 or 160 side.Size=UDim2.new(0,sw,1,-46) content.Position=UDim2.new(0,sw,0,46) content.Size=UDim2.new(1,-sw,1,-46-24)
    end
    layout() Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)

    makeDraggable(win,top)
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

local COMP={}
local function _section(parent,title) local t=CONFIG.theme local h=Instance.new("Frame") h.BackgroundTransparency=1 h.Size=UDim2.new(1,0,0,28) h.Parent=parent local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Size=UDim2.new(1,0,1,0) l.Font=t.fontBold l.Text=string.upper(title) l.TextSize=12 l.TextColor3=t.accent2 l.TextXAlignment=Enum.TextXAlignment.Left l.Parent=h local u=Instance.new("Frame") u.BackgroundColor3=t.line u.BorderSizePixel=0 u.Size=UDim2.new(1,0,0,1) u.Position=UDim2.new(0,0,1,-1) u.BackgroundTransparency=0.5 u.Parent=h return h end
local function _row(parent,title,desc) local t=CONFIG.theme local row=Instance.new("Frame") row.BackgroundColor3=t.bg2 row.BorderSizePixel=0 row.Size=UDim2.new(1,0,0,46) row.Parent=parent corner(row,UDim.new(0,8)) stroke(row,t.line,1,0.5) local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Position=UDim2.new(0,12,0,6) l.Size=UDim2.new(1,-170,0,16) l.Font=t.fontSemi l.Text=title l.TextSize=13 l.TextColor3=t.text l.TextXAlignment=Enum.TextXAlignment.Left l.Parent=row if desc then row.Size=UDim2.new(1,0,0,56) local d=Instance.new("TextLabel") d.BackgroundTransparency=1 d.Position=UDim2.new(0,12,0,24) d.Size=UDim2.new(1,-20,0,28) d.Font=t.font d.Text=desc d.TextSize=11 d.TextColor3=t.muted d.TextXAlignment=Enum.TextXAlignment.Left d.TextYAlignment=Enum.TextYAlignment.Top d.TextWrapped=true d.Parent=row end local star=Instance.new("TextButton") star.BackgroundTransparency=1 star.Size=UDim2.new(0,22,0,22) star.Position=UDim2.new(1,-30,0,4) star.Font=t.fontBold star.Text="*" star.TextSize=16 star.TextColor3=t.muted star.AutoButtonColor=false star.Parent=row return row,star end
local function _fav(id,star) local t=CONFIG.theme local function ap() if STATE.favorites[id] then star.Text="#" star.TextColor3=t.warn else star.Text="*" star.TextColor3=t.muted end end ap() star.MouseButton1Click:Connect(function() STATE.favorites[id]=not STATE.favorites[id] or nil ap() SAVE.write() end) end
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
    local val=Instance.new("TextLabel") val.BackgroundTransparency=1 val.Position=UDim2.new(0,12,0,20) val.Size=UDim2.new(1,-24,0,18) val.Font=t.fontBold val.Text="-" val.TextSize=15 val.TextColor3=t.text val.TextXAlignment=Enum.TextXAlignment.Left val.Parent=row
    POLL.add(val,getter,parent) return {row=row}
end
function COMP.codebox(parent,getter)
    local t=CONFIG.theme local box=Instance.new("Frame") box.BackgroundColor3=t.bg2 box.BorderSizePixel=0 box.Size=UDim2.new(1,0,0,120) box.Parent=parent corner(box,UDim.new(0,8)) stroke(box,t.line,1,0.5)
    local sc=Instance.new("ScrollingFrame") sc.BackgroundTransparency=1 sc.BorderSizePixel=0 sc.Size=UDim2.new(1,-10,1,-10) sc.Position=UDim2.new(0,5,0,5) sc.ScrollBarThickness=3 sc.CanvasSize=UDim2.new(0,0,0,0) sc.AutomaticCanvasSize=Enum.AutomaticSize.Y sc.Parent=box
    local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Size=UDim2.new(1,0,0,0) l.AutomaticSize=Enum.AutomaticSize.Y l.Font=Enum.Font.Code l.TextSize=10 l.TextColor3=t.subtext l.Text="-" l.TextXAlignment=Enum.TextXAlignment.Left l.TextYAlignment=Enum.TextYAlignment.Top l.TextWrapped=true l.Parent=sc
    POLL.add(l,getter,parent) return {box=box}
end

local TABS={}
local AUTO={ctl={}}
AUTO.jobs={
    {id="auto.appraise",label="Auto Appraise",desc="rola mutacao no peixe segurado",int=1.0,fn=function() F.appraiseOnce() end},
    {id="auto.daily",label="Auto Daily Reward",desc="RE/DailyReward/Claim",int=30,fn=F.autoDaily},
    {id="auto.mastery",label="Auto Maestria (claim)",desc="LoadQuests + ClaimQuest - experimental",int=15,fn=F.autoMastery},
    {id="auto.rep",label="Auto Rep Quests (claim)",desc="experimental",int=20,fn=F.autoRep},
    {id="auto.time",label="Auto Time Missions (claim)",desc="experimental",int=20,fn=F.autoTime},
    {id="auto.crab",label="Auto Crab Cage (claim)",desc="RF/CrabCage/Claim",int=60,fn=F.autoCrab},
}
function AUTO.job(id) for _,j in ipairs(AUTO.jobs) do if j.id==id then return j end end return {fn=function() end,int=10} end
function AUTO.set(id,on,defInt) STATE.flags[id]=on and true or false if on then _autoLoop(id,AUTO.job(id).fn,defInt) else _stop(id) end if AUTO.ctl[id] then AUTO.ctl[id].set(on,true) end end

local function startFarm() STATE.flags["fish.farm"]=true _loop("fish.farm",0.05,F.fishTick) NOTIFY.push("fish","auto fish (remote) ligado","good") UI.setStatus("auto fish por remote","good") end
local function stopFarm() STATE.flags["fish.farm"]=false F.resetRod() NOTIFY.push("stop","parado","warn") UI.setStatus("parado","warn") end

function TABS.Main(body)
    COMP.section(body,"status")
    COMP.info(body,"money",function() local v=F.listLeaderstats("money") or F.listLeaderstats("coin") or F.listLeaderstats("cash") return v and ("$"..U.comma(v)) or "-" end)
    COMP.info(body,"level",function() return F.listLeaderstats("level") or "-" end)
    COMP.info(body,"rod",function() return F.equippedRodName() or "-" end)
    COMP.info(body,"catches (sessao)",function() return STATE.bestiary.session end)
    COMP.info(body,"Net",function() return NET.folder() and "ligado" or "NAO achei packages.Net" end)
    COMP.info(body,"capturas de pesca",function() return SPY.learnedCount().."/"..#SPY.fishKeys end)
    COMP.section(body,"controle")
    COMP.toggle(body,"main.hud","Mostrar HUD",nil,false,function(on) if STATE.hud then STATE.hud.Visible=on end end)
    COMP.button(body,"main.start","Start Auto Fish",nil,function() startFarm() end)
    COMP.button(body,"main.stop","Stop",nil,function() stopFarm() end)
    COMP.section(body,"nota")
    for _,s in ipairs(CONTENT.note) do COMP.label(body,"- "..s) end
end
function TABS.Fish(body)
    COMP.section(body,"auto fish (remote real)")
    COMP.label(body,"Cast - Shake - Reel/Finish. Com captura ou Reel Reader, repete os args reais.")
    COMP.button(body,"fish.start","Start Auto Fish",nil,function() startFarm() end)
    COMP.button(body,"fish.stop","Stop",nil,function() stopFarm() end)
    COMP.toggle(body,"fish.useLearned","Usar args capturados","se houver captura, repete verbatim",true,nil)
    COMP.toggle(body,"fish.turbo","Turbo","tempos minimos",false,nil)
    COMP.section(body,"afinacao do ciclo")
    COMP.toggle(body,"fish.autoReset","Auto-reset vara no ciclo","destrava a vara antes de cada cast",true,nil)
    COMP.slider(body,"fish.power","Cast power (arg)","fallback se nao houver captura",0,100,100,1,nil)
    COMP.toggle(body,"fish.sendPower","Enviar power no cast",nil,true,nil)
    COMP.toggle(body,"fish.castBool","Enviar 2o arg (false) no cast",nil,true,nil)
    COMP.slider(body,"fish.shakeCount","Qtd de Shake por ciclo",nil,1,60,15,1,nil)
    COMP.toggle(body,"fish.shakeStart","Chamar LureShake/Start",nil,true,nil)
    COMP.toggle(body,"fish.reelStart","Chamar Reel/Start",nil,true,nil)
    COMP.slider(body,"fish.castWait","Espera pos-cast (s)",nil,0.1,3,0.4,0.1,nil)
    COMP.slider(body,"fish.reelWait","Espera pre-finish (s)",nil,0.05,3,0.15,0.05,nil)
    COMP.slider(body,"fish.cycleWait","Espera fim de ciclo (s)",nil,0.05,3,0.3,0.05,nil)
    COMP.textbox(body,"fish.finishArg","Arg do Reel/Finish (fallback)","vazio | true | one | hundred",'vazio',nil)
    COMP.section(body,"teste manual")
    COMP.button(body,"fish.testCast","Testar so Cast",nil,function() local ok=step(R.cast,F.castOnce) NOTIFY.push("cast",ok~=false and "disparado" or "falhou",ok~=false and "good" or "warn") end)
    COMP.button(body,"fish.testShake","Testar 10 Shake",nil,function() for _=1,10 do step(R.shake) task.wait(0.05) end NOTIFY.push("shake","10 disparados","good") end)
    COMP.button(body,"fish.testFinish","Testar Reel/Finish",nil,function() local ok=step(R.reelFinish,F.finishFallback) NOTIFY.push("finish",ok~=false and "disparado" or "falhou",ok~=false and "good" or "warn") end)
    COMP.button(body,"fish.reset","Destravar vara (Reset)",nil,function() F.resetRod() NOTIFY.push("reset","vara resetada","good") end)
    COMP.section(body,"vara")
    COMP.textbox(body,"fish.rodName","Nome da vara",nil,"ex: Lucky Rod",nil)
    COMP.button(body,"fish.equip","Equipar (backpack)",nil,function() local ok=F.equipRodBackpack(STATE.flags["fish.rodName"] or "") NOTIFY.push("rod",ok and "equipada" or "nao achei no backpack",ok and "good" or "warn") end)
end
function TABS.Auto(body)
    COMP.section(body,"auto tudo")
    COMP.label(body,"Fish grinda maestria sozinho (server-side). Os claims rodam em loop. 'experimental' confirma no Learn.")
    COMP.toggle(body,"auto.all","AUTO ALL (liga tudo abaixo)","mestre",false,function(on)
        for _,j in ipairs(AUTO.jobs) do AUTO.set(j.id,on,j.int) end
        NOTIFY.push("auto",on and "tudo ligado" or "tudo desligado",on and "good" or "warn")
    end)
    COMP.section(body,"loops individuais")
    for _,j in ipairs(AUTO.jobs) do
        AUTO.ctl[j.id]=COMP.toggle(body,j.id,j.label,j.desc,false,function(on) if on then _autoLoop(j.id,j.fn,j.int) else _stop(j.id) end end)
        COMP.slider(body,j.id..".int","- intervalo (s)",nil,0.2,120,j.int,0.2,nil)
    end
    COMP.section(body,"disparo unico")
    COMP.button(body,"auto.t.mastery","Claim Maestria 1x",nil,function() F.autoMastery() NOTIFY.push("maestria","disparado","good") end)
    COMP.button(body,"auto.t.daily","Claim Daily 1x",nil,function() local ok=F.autoDaily() NOTIFY.push("daily",ok~=false and "disparado" or "falhou",ok~=false and "good" or "warn") end)
end
function TABS.Learn(body)
    COMP.section(body,"modo aprender")
    if not SPY.capable() then COMP.label(body,"Executor sem hookmetamethod/getnamecallmethod. Usa o RemoteSpy separado ou o Reel Reader.") end
    COMP.label(body,"1) Liga. 2) Pesca/clama 1 na mao. 3) Desliga. 4) Usa no Auto.")
    COMP.toggle(body,"learn.on","Modo Aprender (hook)","grava cast/shake/reel/claims",false,function(on)
        if on then if SPY.ensure() then SPY.learning=true NOTIFY.push("learn","gravando","good") UI.setStatus("aprender: gravando","good") else STATE.flags["learn.on"]=false SPY.learning=false NOTIFY.push("learn","executor sem hook","bad") end
        else SPY.learning=false UI.setStatus("aprender: off","muted") NOTIFY.push("learn","parou","warn") end
    end)
    COMP.toggle(body,"learn.all","Capturar qualquer remote","debug. so pesca+claims salvam.",false,function(on) SPY.watchAll=on end)
    COMP.section(body,"capturado")
    COMP.info(body,"Cast",function() return U.fmtLearned(R.cast) end)
    COMP.info(body,"LureShake/Start",function() return U.fmtLearned(R.shakeStart) end)
    COMP.info(body,"LureShake/Shake",function() return U.fmtLearned(R.shake) end)
    COMP.info(body,"Reel/Start",function() return U.fmtLearned(R.reelStart) end)
    COMP.info(body,"Reel/Finish",function() return U.fmtLearned(R.reelFinish) end)
    COMP.info(body,"Mastery/ClaimQuest",function() return U.fmtLearned(R.masteryClaim) end)
    COMP.info(body,"ultimo fire",function() return SPY.lastAny end)
    COMP.section(body,"reel reader (decompile)")
    COMP.label(body,"Le os scripts cliente e extrai onde 'Reel/Finish' dispara. Copia pro clipboard.")
    COMP.button(body,"learn.reel","Ler script de reel",nil,function() local ok,n=F.scanReel() NOTIFY.push("reel",ok and (tostring(n).." trechos - copiado") or "nada/sem decompile",ok and "good" or "warn") end)
    COMP.codebox(body,function() return SPY.reelSrc end)
    COMP.section(body,"gerencia")
    COMP.button(body,"learn.save","Salvar capturas",nil,function() SAVE.write() NOTIFY.push("learn","salvo","good") end)
    COMP.button(body,"learn.clear","Limpar capturas",nil,function() STATE.learned={} SAVE.write() NOTIFY.push("learn","zerado","warn") end)
end
function TABS.Extra(body)
    COMP.section(body,"appraise anywhere")
    COMP.label(body,"RF/AppraiseAnywhere/Fire - appraisa o peixe segurado.")
    COMP.button(body,"ex.appraise","Appraise 1x",nil,function() local ok,e=F.appraiseOnce() NOTIFY.push("appraise",ok and "disparado" or tostring(e),ok and "good" or "warn") end)
    COMP.section(body,"remote runner")
    COMP.label(body,"Nome exato, tipo e arg. Pra achar args sem chute.")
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
    COMP.section(body,"comportamento (fire)")
    COMP.label(body,"Risco = disparar remote em padrao desumano. Rate-limit + jitter deixam mais humano.")
    COMP.toggle(body,"stealth.on","Stealth ligado",nil,false,function() CHAR.applySpeed() CHAR.applyJump() end)
    COMP.toggle(body,"stealth.jitter","Timing Jitter",nil,true,nil)
    COMP.toggle(body,"stealth.safe","Fire Rate Limit","intervalo minimo entre fires",false,nil)
    COMP.slider(body,"stealth.fireMin","Intervalo min (s)",nil,0.03,0.5,0.07,0.01,nil)
    COMP.toggle(body,"stealth.clampMove","Clamp Movimento","speed<=32, jump<=90",true,function() CHAR.applySpeed() CHAR.applyJump() end)
end
function TABS.Info(body)
    COMP.section(body,"pesca (mecanica)")
    for _,s in ipairs(CONTENT.reelInfo) do COMP.label(body,"- "..s) end
    COMP.section(body,"luck")
    for _,s in ipairs(CONTENT.luckInfo) do COMP.label(body,"- "..s) end
    COMP.section(body,"remotes (teu build)")
    for _,k in ipairs({"cast","shakeStart","shake","reelStart","reelFinish","reset","masteryClaim","masteryLoad","dailyClaim"}) do COMP.label(body,"- "..k.." = "..CONFIG.R[k].."  ["..(NET.exists(CONFIG.R[k]) and "ok" or "falta").."]") end
    COMP.section(body,"luck rods")
    for _,r in ipairs(CONTENT.luckRods) do COMP.label(body,"- "..r) end
end
function TABS.Settings(body)
    COMP.section(body,"config")
    COMP.button(body,"set.save","Save Config",nil,function() SAVE.write() NOTIFY.push("config","salvo","good") end)
    COMP.button(body,"set.wipe","Wipe flags (mantem capturas)",nil,function() STATE.flags={} STATE.favorites={} SAVE.write() NOTIFY.push("config","flags zeradas","warn") end)
    COMP.section(body,"diagnostico")
    COMP.info(body,"ultimo erro",function() local lg=STATE.diag.log local e=lg[#lg] return e and e.msg or "-" end)
    COMP.info(body,"threads ativas",function() local n=0 for _ in pairs(STATE.threads) do n=n+1 end return n end)
    COMP.info(body,"decompile",function() return decompileFn and "disponivel" or "indisponivel" end)
    COMP.section(body,"sobre")
    COMP.label(body,"VOID HUB v"..CONFIG.version.." - remote engine + learn + auto + reel reader.")
    COMP.button(body,"set.unload","Unload",nil,function() for _,c in pairs(STATE.connections) do pcall(function() c:Disconnect() end) end for k in pairs(STATE.threads) do STATE.flags[k]=false end SPY.learning=false CHAR.stopNoclip() CHAR.stopInfJump() CHAR.stopAFK() if UI.root then UI.root:Destroy() end getgenv().VoidHub_Loaded=nil end)
end

--==== EXTRAS 1 ====
local Lighting=game:GetService("Lighting")
local GuiService=game:GetService("GuiService")

function UI.rebuild(name) local info=UI.tabs[name] if not info then return end info.built=false if STATE.activeTab==name then UI.buildTab(name) info.built=true end end

local TP={}
function TP.file() return CONFIG.folder.."/spots.json" end
function TP.load() STATE.spots=U.readJson(TP.file()) or {} end
function TP.saveFile() U.writeJson(TP.file(),STATE.spots or {}) end
function TP.saveHere(name) local _,hrp=U.getChar(1) if not hrp then return false end STATE.spots=STATE.spots or {} STATE.spots[name]={hrp.CFrame:GetComponents()} TP.saveFile() return true end
function TP.to(name) local _,hrp=U.getChar(1) local s=STATE.spots and STATE.spots[name] if not (hrp and s) then return false end hrp.CFrame=CFrame.new(table.unpack(s)) return true end
function TP.del(name) if STATE.spots then STATE.spots[name]=nil TP.saveFile() end end
function TP.coords(x,y,z) local _,hrp=U.getChar(1) if hrp then hrp.CFrame=CFrame.new(x,y,z) return true end return false end
function TP.hop() TeleportService:Teleport(game.PlaceId,LocalPlayer) end
function TP.rejoin() pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId,game.JobId,LocalPlayer) end) end
TP.load()

local VIS={_conn={}}
function VIS.killfx(o) if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles") or o:IsA("Beam") then pcall(function() o.Enabled=false end) end end
function VIS.potato(on)
    STATE.flags["vis.potato"]=on
    if on then for _,o in ipairs(Workspace:GetDescendants()) do VIS.killfx(o) end if not VIS._dc then VIS._dc=Workspace.DescendantAdded:Connect(function(o) if STATE.flags["vis.potato"] then VIS.killfx(o) end end) end
    else if VIS._dc then VIS._dc:Disconnect() VIS._dc=nil end end
end
function VIS.fullbright(on)
    if on then if not VIS.orig then VIS.orig={b=Lighting.Brightness,c=Lighting.ClockTime,g=Lighting.GlobalShadows,a=Lighting.Ambient,o=Lighting.OutdoorAmbient} end Lighting.Brightness=2 Lighting.ClockTime=14 Lighting.GlobalShadows=false Lighting.Ambient=Color3.fromRGB(178,178,178) Lighting.OutdoorAmbient=Color3.fromRGB(178,178,178)
    elseif VIS.orig then Lighting.Brightness=VIS.orig.b Lighting.ClockTime=VIS.orig.c Lighting.GlobalShadows=VIS.orig.g Lighting.Ambient=VIS.orig.a Lighting.OutdoorAmbient=VIS.orig.o end
end
function VIS.nofog(on)
    if on then if not VIS.fog then VIS.fog={s=Lighting.FogStart,e=Lighting.FogEnd} end Lighting.FogStart=0 Lighting.FogEnd=1e9
    elseif VIS.fog then Lighting.FogStart=VIS.fog.s Lighting.FogEnd=VIS.fog.e end
end
function VIS.platform(on)
    if on then
        local _,hrp=U.getChar(1) if not hrp then STATE.flags["vis.float"]=false return end
        VIS.baseY=hrp.Position.Y-3
        if not VIS.part then VIS.part=Instance.new("Part") VIS.part.Size=Vector3.new(240,1,240) VIS.part.Anchored=true VIS.part.CanCollide=true VIS.part.Transparency=1 VIS.part.Name="VoidFloor"..math.random(1000,9999) VIS.part.Parent=Workspace end
        if not VIS._pc then VIS._pc=RunService.Heartbeat:Connect(function() local c=LocalPlayer.Character local h=c and c:FindFirstChild("HumanoidRootPart") if VIS.part and h then VIS.part.Position=Vector3.new(h.Position.X,VIS.baseY,h.Position.Z) end end) end
    else if VIS._pc then VIS._pc:Disconnect() VIS._pc=nil end if VIS.part then VIS.part:Destroy() VIS.part=nil end end
end

local PROF={}
function PROF.file(n) return CONFIG.folder.."/profile_"..tostring(n)..".json" end
function PROF.save(n) U.makeFolder() return U.writeJson(PROF.file(n),{flags=STATE.flags,learned=STATE.learned}) end
function PROF.load(n) local d=U.readJson(PROF.file(n)) if type(d)~="table" then return false end STATE.flags=d.flags or STATE.flags STATE.learned=d.learned or STATE.learned SAVE.write() return true end

function TABS.Teleport(body)
    COMP.section(body,"spots salvos (client)")
    COMP.label(body,"Salva tua posicao e volta nela. Puro client (CFrame).")
    COMP.textbox(body,"tp.name","Nome do spot",nil,"ex: pesca1",nil)
    COMP.button(body,"tp.save","Salvar posicao atual",nil,function() local n=STATE.flags["tp.name"] if not n or n=="" then NOTIFY.push("tp","poe um nome","warn") return end local ok=TP.saveHere(n) NOTIFY.push("tp",ok and ("salvo: "..n) or "sem personagem",ok and "good" or "warn") UI.rebuild("Teleport") end)
    if STATE.spots then for name,_ in pairs(STATE.spots) do
        COMP.button(body,"tp.go."..name,"-> "..name,nil,function() local ok=TP.to(name) NOTIFY.push("tp",ok and ("tp: "..name) or "falhou",ok and "good" or "warn") end)
        COMP.button(body,"tp.del."..name,"apagar "..name,nil,function() TP.del(name) NOTIFY.push("tp","apagado","warn") UI.rebuild("Teleport") end)
    end end
    COMP.section(body,"coordenadas")
    COMP.textbox(body,"tp.coords","X,Y,Z",nil,"ex: 100,50,-20",nil)
    COMP.button(body,"tp.gocoords","Ir pras coords",nil,function() local s=STATE.flags["tp.coords"] or "" local x,y,z=s:match("(-?%d+%.?%d*)%s*,%s*(-?%d+%.?%d*)%s*,%s*(-?%d+%.?%d*)") if x then TP.coords(tonumber(x),tonumber(y),tonumber(z)) NOTIFY.push("tp","indo","good") else NOTIFY.push("tp","formato X,Y,Z","warn") end end)
    COMP.section(body,"servidor")
    COMP.button(body,"tp.rejoin","Rejoin (mesmo server)",nil,function() TP.rejoin() end)
    COMP.button(body,"tp.hop","Server Hop (novo server)",nil,function() TP.hop() end)
    COMP.toggle(body,"misc.reconnect","Auto-reconnect","volta sozinho se cair",false,nil)
end
function TABS.Visual(body)
    COMP.section(body,"performance (mobile)")
    COMP.toggle(body,"vis.potato","Potato Mode","mata particulas/trails/beams",false,function(on) VIS.potato(on) end)
    COMP.toggle(body,"vis.fullbright","Fullbright","clareia tudo",false,function(on) VIS.fullbright(on) end)
    COMP.toggle(body,"vis.nofog","No Fog",nil,false,function(on) VIS.nofog(on) end)
    COMP.section(body,"movimento")
    COMP.toggle(body,"vis.float","Walk on Water / Floor","plataforma invisivel que te segue",false,function(on) VIS.platform(on) end)
    COMP.section(body,"perfis de config")
    COMP.textbox(body,"prof.name","Nome do perfil",nil,"ex: grind",nil)
    COMP.button(body,"prof.save","Salvar perfil",nil,function() local n=STATE.flags["prof.name"] if not n or n=="" then NOTIFY.push("perfil","poe um nome","warn") return end PROF.save(n) NOTIFY.push("perfil","salvo: "..n,"good") end)
    COMP.button(body,"prof.load","Carregar perfil",nil,function() local n=STATE.flags["prof.name"] if n and PROF.load(n) then NOTIFY.push("perfil","carregado - recarrega o hub","good") else NOTIFY.push("perfil","nao achei","warn") end end)
    COMP.section(body,"ui")
    COMP.label(body,"RightShift (PC) mostra/esconde a janela. No cel, o botao V.")
end

UserInputService.InputBegan:Connect(function(i,gpe) if gpe then return end if i.KeyCode==Enum.KeyCode.RightShift then if STATE.window then STATE.window.Visible=not STATE.window.Visible end end end)
pcall(function() GuiService.ErrorMessageChanged:Connect(function() if STATE.flags["misc.reconnect"] then task.wait(1) TP.hop() end end) end)

--==== EXTRAS 2 ====
local STATS={t0=os.clock(),moneyStart=nil}
function STATS.money() return F.listLeaderstats("money") or F.listLeaderstats("cash") or F.listLeaderstats("coin") end
function STATS.ensureStart() if STATS.moneyStart==nil then local m=STATS.money() if type(m)=="number" then STATS.moneyStart=m end end end
function STATS.uptime() return os.clock()-STATS.t0 end

local WEBHOOK={}
function WEBHOOK.http() return (syn and syn.request) or (http and http.request) or http_request or request end
function WEBHOOK.line()
    STATS.ensureStart()
    local m=STATS.money() or 0
    local gain=(STATS.moneyStart and (m-STATS.moneyStart)) or 0
    local up=STATS.uptime()
    local cr=up>1 and STATE.bestiary.session/(up/60) or 0
    return string.format("**VOID HUB** - $%s (+%s) - %d catches - %.1f/min - up %dm",U.comma(m),U.comma(gain),STATE.bestiary.session,cr,math.floor(up/60))
end
function WEBHOOK.send(text)
    local url=STATE.flags["wh.url"]
    if type(url)~="string" or not url:match("^https?://") then return false,"url invalida" end
    local fn=WEBHOOK.http() if not fn then return false,"executor sem http" end
    local ok,body=pcall(function() return HttpService:JSONEncode({content=text}) end) if not ok then return false,"json" end
    local ok2,res=pcall(fn,{Url=url,Method="POST",Headers={["Content-Type"]="application/json"},Body=body})
    return ok2,res
end

function TABS.Stats(body)
    COMP.section(body,"sessao")
    COMP.info(body,"uptime",function() local up=STATS.uptime() return string.format("%dm %02ds",math.floor(up/60),math.floor(up%60)) end)
    COMP.info(body,"money agora",function() local m=STATS.money() return m and ("$"..U.comma(m)) or "-" end)
    COMP.info(body,"ganho na sessao",function() STATS.ensureStart() local m=STATS.money() if not (m and STATS.moneyStart) then return "-" end local g=m-STATS.moneyStart return (g>=0 and "+$" or "-$")..U.comma(math.abs(g)) end)
    COMP.info(body,"money / hora",function() STATS.ensureStart() local m=STATS.money() local up=STATS.uptime() if not (m and STATS.moneyStart) or up<2 then return "-" end return "$"..U.comma(math.floor((m-STATS.moneyStart)/(up/3600))) end)
    COMP.info(body,"catches / hora",function() local up=STATS.uptime() if up<2 then return "-" end return U.comma(math.floor(STATE.bestiary.session/(up/3600))) end)
    COMP.button(body,"stats.reset","Zerar sessao",nil,function() STATS.t0=os.clock() STATS.moneyStart=STATS.money() STATE.bestiary.session=0 STATE.bestiary.t0=os.clock() NOTIFY.push("stats","sessao zerada","good") end)
    COMP.section(body,"discord webhook (teu)")
    COMP.label(body,"Posta SO stats de jogo no TEU webhook. Sem dados de conta.")
    COMP.textbox(body,"wh.url","Webhook URL",nil,"https://discord.com/api/webhooks/...",nil)
    COMP.button(body,"wh.test","Testar webhook",nil,function() local ok,e=WEBHOOK.send(WEBHOOK.line()) NOTIFY.push("webhook",ok and "enviado" or tostring(e),ok and "good" or "warn") end)
    COMP.toggle(body,"wh.auto","Auto-post stats",nil,false,function(on) if on then _autoLoop("wh.auto",function() WEBHOOK.send(WEBHOOK.line()) end,300) else _stop("wh.auto") end end)
    COMP.slider(body,"wh.auto.int","- intervalo (s)",nil,30,1800,300,30,nil)
end
function TABS.Favorites(body)
    COMP.section(body,"favoritos")
    COMP.label(body,"Marca estrela numa feature; aqui vira atalho pra aba dela.")
    local any=false
    for id,info in pairs(STATE.featureIndex) do
        if STATE.favorites[id] then any=true COMP.button(body,"fav.jump."..id,"# "..info.title,"em "..info.tab,function() UI.selectTab(info.tab) end) end
    end
    if not any then COMP.label(body,"(nenhum favorito ainda)") end
end

task.spawn(function()
    repeat task.wait(0.1) until STATE.window
    local t=CONFIG.theme local win=STATE.window
    local grip=Instance.new("TextButton") grip.Size=UDim2.new(0,18,0,18) grip.AnchorPoint=Vector2.new(1,1) grip.Position=UDim2.new(1,-4,1,-4) grip.BackgroundColor3=t.accent3 grip.BackgroundTransparency=0.4 grip.Text="//" grip.Font=t.fontBold grip.TextColor3=t.text grip.TextSize=12 grip.AutoButtonColor=false grip.ZIndex=6 grip.Parent=win corner(grip,UDim.new(0,4))
    grip.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then local ds=i.Position local ss=win.AbsoluteSize DRAG.handler=function(p) local d=p-ds win.Size=UDim2.fromOffset(math.clamp(ss.X+d.X,300,1200),math.clamp(ss.Y+d.Y,220,900)) end end end)
end)

UserInputService.InputBegan:Connect(function(i,gpe) if gpe then return end if i.KeyCode==Enum.KeyCode.RightControl then for k in pairs(STATE.threads) do STATE.flags[k]=false end STATE.flags["fish.farm"]=false pcall(F.resetRod) NOTIFY.push("PANIC","tudo parado","bad") end end)

--==== EXTRAS 3 ====
STATE.diag.feed=STATE.diag.feed or {}
do
    local _origPush=NOTIFY.push
    NOTIFY.push=function(title,body,kind,dur)
        table.insert(STATE.diag.feed,os.date("%H:%M:%S").." - "..tostring(title).." - "..tostring(body or ""))
        if #STATE.diag.feed>50 then table.remove(STATE.diag.feed,1) end
        return _origPush(title,body,kind,dur)
    end
end

local SHARE={}
function SHARE.export() local ok,s=pcall(function() return HttpService:JSONEncode({flags=STATE.flags,learned=STATE.learned,spots=STATE.spots}) end) if ok then return s end return nil end
function SHARE.import(str) local ok,d=pcall(function() return HttpService:JSONDecode(str) end) if not ok or type(d)~="table" then return false end STATE.flags=d.flags or STATE.flags STATE.learned=d.learned or STATE.learned STATE.spots=d.spots or STATE.spots SAVE.write() return true end

local CAM={}
function CAM.unlock(on) local p=LocalPlayer if on then p.CameraMaxZoomDistance=10000 p.CameraMinZoomDistance=0.5 else p.CameraMaxZoomDistance=128 p.CameraMinZoomDistance=0.5 end end
function CAM.fov(v) local c=Workspace.CurrentCamera if c then pcall(function() c.FieldOfView=v end) end end

function TABS.Tools(body)
    COMP.section(body,"compartilhar config")
    COMP.label(body,"Exporta flags+capturas+spots numa string. Cola no outro aparelho e importa.")
    COMP.button(body,"share.export","Exportar (copiar)",nil,function() local s=SHARE.export() if s and setclipboardFn then pcall(setclipboardFn,s) NOTIFY.push("share","copiado ("..#s.." chars)","good") else NOTIFY.push("share",s and "sem clipboard" or "falhou","warn") end end)
    COMP.textbox(body,"share.in","Importar: cola aqui",nil,"{...}",nil)
    COMP.button(body,"share.import","Importar",nil,function() local ok=SHARE.import(STATE.flags["share.in"] or "") NOTIFY.push("share",ok and "importado - recarrega o hub" or "string invalida",ok and "good" or "warn") end)
    COMP.section(body,"camera")
    COMP.toggle(body,"cam.unlock","Zoom livre","desbloqueia o max zoom",false,function(on) CAM.unlock(on) end)
    COMP.slider(body,"cam.fov","FOV",nil,40,120,70,1,function(v) CAM.fov(v) end)
    COMP.section(body,"keybind")
    COMP.label(body,"Tecla pra ligar/desligar o Auto Fish (PC). RightCtrl = panic.")
    COMP.textbox(body,"kb.farm","Tecla farm",nil,"ex: F",nil)
    COMP.section(body,"angler mais perto (experimental)")
    COMP.button(body,"tools.angler","Pedir angler proximo",nil,function() local ok,res=NET.invoke("RF/QuestCompassService/RequestNereastAngler") NOTIFY.push("angler",ok and ("ok: "..tostring(res):sub(1,40)) or tostring(res),ok and "good" or "warn") end)
    COMP.section(body,"feed de acoes")
    COMP.codebox(body,function() local f=STATE.diag.feed or {} if #f==0 then return "(vazio)" end local out={} for i=#f,math.max(1,#f-25),-1 do out[#out+1]=f[i] end return table.concat(out,"\n") end)
end

UserInputService.InputBegan:Connect(function(i,gpe)
    if gpe then return end
    local kn=STATE.flags["kb.farm"]
    if type(kn)=="string" and kn~="" then
        local ok,kc=pcall(function() return Enum.KeyCode[kn:upper()] end)
        if ok and kc and i.KeyCode==kc then
            if STATE.flags["fish.farm"] then STATE.flags["fish.farm"]=false pcall(F.resetRod)
            else STATE.flags["fish.farm"]=true _loop("fish.farm",0.05,F.fishTick) end
            NOTIFY.push("fish",STATE.flags["fish.farm"] and "ligado (key)" or "parado (key)",STATE.flags["fish.farm"] and "good" or "warn")
        end
    end
end)

function UI.buildTab(name) local info=UI.tabs[name] if not info then return end info.frame:ClearAllChildren() local l=Instance.new("UIListLayout") l.Padding=UDim.new(0,10) l.SortOrder=Enum.SortOrder.LayoutOrder l.Parent=info.frame pad(info.frame,16,16,16,16) info.frame.Name=name local b=TABS[name] if b then U.safe(b,info.frame) end end

local function init()
    SAVE.load() UI.build() UI.selectTab(STATE.activeTab or "Main")
    if STATE.flags["main.hud"] and STATE.hud then STATE.hud.Visible=true end
    local okNet=NET.folder()~=nil
    UI.setStatus(okNet and "Net ligado - engine por remote" or "NAO achei packages.Net", okNet and "good" or "bad")
    NOTIFY.push(CONFIG.name.." "..CONFIG.version, okNet and ("Net ok. Capturas: "..SPY.learnedCount().."/"..#SPY.fishKeys) or "nao achei packages.Net", okNet and "good" or "bad",6)
end
U.safe(init)
