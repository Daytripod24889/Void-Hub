-- VoidHub.lua  v2.2.0  (SAFE CORE + never-lose reel)
-- Pesca por SIMULAÇÃO DE INPUT + leitura de PlayerGui. ZERO scan de ReplicatedStorage, ZERO remote.
-- v2.2.0: reel never-lose (controlador por frame mantém a barra no peixe), shake click-mode rápido,
--   Stats com controles sempre visíveis + nome custom, turbo + auto-recast.
-- v2.1.0: aba Stats (player-only). v2.0.0: reescrita safe core (fim do insta-ban).

if getgenv().VoidHub_Loaded then
    pcall(function() getgenv().VoidHub_Loaded:Destroy() end)
    getgenv().VoidHub_Loaded = nil
end

local Players            = game:GetService("Players")
local RunService         = game:GetService("RunService")
local UserInputService   = game:GetService("UserInputService")
local TweenService       = game:GetService("TweenService")
local HttpService        = game:GetService("HttpService")
local CoreGui            = game:GetService("CoreGui")
local Workspace          = game:GetService("Workspace")
local VirtualInputManager = game:GetService("VirtualInputManager")
local Lighting           = game:GetService("Lighting")
local TeleportService    = game:GetService("TeleportService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    LocalPlayer = Players.LocalPlayer
end

--==================================================================================================
-- CONFIG
--==================================================================================================
local CONFIG = {
    name="VOID HUB", sub="Fisch", version="2.2.0", folder="VoidHub", saveFile="VoidHub/config.json",
    theme={
        bg0=Color3.fromRGB(10,10,16), bg1=Color3.fromRGB(16,16,24), bg2=Color3.fromRGB(22,22,34),
        bg3=Color3.fromRGB(28,28,42), line=Color3.fromRGB(46,50,78), text=Color3.fromRGB(235,236,244),
        subtext=Color3.fromRGB(160,164,190), muted=Color3.fromRGB(110,114,140),
        accent=Color3.fromRGB(96,140,255), accent2=Color3.fromRGB(80,220,255), accent3=Color3.fromRGB(170,100,255),
        good=Color3.fromRGB(96,220,140), bad=Color3.fromRGB(240,96,112), warn=Color3.fromRGB(240,196,96),
        font=Enum.Font.Gotham, fontBold=Enum.Font.GothamBold, fontSemi=Enum.Font.GothamMedium, radius=UDim.new(0,10),
    },
}

--==================================================================================================
-- CONTENT (wiki | só leitura)
--==================================================================================================
local CONTENT = {
    rods={"Starter Rod","Arctic Rod","Anchor n' Chain","Axe of Rhoads","Abaia's Spite","Lucky Rod","Fast Rod","Enchant Rod","Nocturnal Rod","Resourceful Rod","Trident Rod","Steampunk Rod","Necrotic Rod","Auric Rod","Dreambreaker","Thalassar's Ruin","Tryhard Rod","Magnet Rod","Seasons Rod","Masterline Rod","Destiny Rod","Rod of the Depths"},
    luckRods={"Destiny Rod (+250% Luck)","Lucky Rod","Fortune Rod","Four-Leaf Rod","Rod of the Depths","Abaia's Spite (180% Luck)","Immortal Rod"},
    baits={"Worms","Cricket","Centipede","Ant","Hangman's Hook","Glowworm","Starlight Worm","Golden Shrimp Bait","Obsidian-Bone","Frozen Larva","Gobstopper","Ice Flakes","Boulder","Beach Ball","Dragonfly","Cranberry Cluster","Frostnova Bait","Gale Grub","Trench Grubs","Bagel"},
    luckBaits={"Golden Shrimp Bait","Trench Grubs (50% pref)","Bagel (75% pref)"},
    enchants={
        regular={"Breezed","Storming","Momentum","Tenacity","Scrapper","Clever","Wise","Resourceful","Lucky","Sharpened","Weighted","Agile","Powerful","Precise","Rugged","Reinforced","Durable","Preserving","Gifted","Prepared","Steady","Nimble","Guided","Insightful","Opportunist","Patient","Swift","Thorough","Veteran"},
        cosmic={"Cosmic Luck","Cosmic Power","Cosmic Speed","Cosmic Control","Cosmic Ward","Cosmic Pierce"},
        twisted={"Twisted Greed","Twisted Fate","Twisted Ruin","Twisted Hex","Twisted Omen"},
        sovereign={"Sovereign Dominion","Sovereign Tide","Sovereign Storm","Sovereign Surge","Sovereign Grace"},
    },
    luckEnchants={"Lucky (+25 Luck)","Quality (+20 Luck)","Immortal (+75 Luck)","Immortal Might (+90 Luck)","Cosmic Luck","Exalted Lucky"},
    mutations={{name="Aether",mult=15.0},{name="Miraculous",mult=12.25},{name="Ascended",mult=12.0},{name="Nevermoor",mult=12.0},{name="Ocean's Apex",mult=11.0},{name="Singularity",mult=10.618},{name="Alpha",mult=2.5},{name="Shiny",mult=1.85},{name="Sparkling",mult=1.85},{name="Albino",mult=1.0}},
    totems={
        {name="Frost Moon",note="luck 9×"},{name="Rainbow",note="luck 8× · 1.5× coins"},{name="Aurora",note="luck 7×"},
        {name="Raging Squall",note="luck 4×"},{name="Tropical Squall",note="luck 2×"},{name="Starfall",note="+10% true progress"},
    },
    events={
        {name="Shark Hunt",note="até pescar"},{name="Megalodon Hunt",note="15 min"},{name="Zeus Storm",note="15 min · perigoso"},
        {name="Poseidon Wrath",note="6 min"},{name="Blizzard",note="8 min"},{name="Lucky Pool",note="4 min"},{name="Nuke",note="30 min"},{name="Atomic Nuke",note="45 min"},
    },
    fishTiers={"Trash","Common","Uncommon","Unusual","Rare","Legendary","Mythical","Exotic","Secret","Limited","Relic","Fragment","Gemstone","Apex","Extinct","Divine Secret"},
    reelInfo={
        "Reel: SEGURAR = barra pra direita · SOLTAR = barra pra esquerda.",
        "Progresso sobe com o peixe DENTRO da barra branca, cai quando sai.",
        "Control = largura da barra (mais fácil). Resilience = velocidade do peixe (menor = mais lento).",
        "O Never-Lose controla por frame pra manter o peixe sempre dentro da barra.",
    },
    luckInfo={
        "Luck real = rod + enchant + bait + weather. Destiny Rod +250%, Lucky +25, Quality +20.",
        "Weather: Frost Moon 9× · Rainbow 8× · Aurora 7× · Raging Squall 4× · Tropical Squall 2×.",
    },
}

--==================================================================================================
-- STATE
--==================================================================================================
local STATE = {
    flags={}, favorites={},
    tabOrder={"Main","Fish","Stats","Player","Stealth","Info","Settings"},
    activeTab="Main", threads={}, connections={}, search="",
    diag={log={}}, featureIndex={},
    bestiary={session=0},
    hud=nil, window=nil,
}
getgenv().VoidHub_State = STATE

--==================================================================================================
-- UTIL
--==================================================================================================
local U = {}
function U.safe(fn,...) local ok,err=pcall(fn,...) if not ok then table.insert(STATE.diag.log,{t=os.time(),msg=tostring(err)}) end return ok,err end
function U.comma(n)
    if type(n)~="number" then return tostring(n) end
    local neg=n<0; n=math.abs(math.floor(n)); local s=tostring(n); local o=""
    for i=#s,1,-1 do o=s:sub(i,i)..o if (#s-i+1)%3==0 and i>1 then o=","..o end end
    return (neg and "-" or "")..o
end
function U.lower(s) return string.lower(tostring(s or "")) end
function U.getChar(timeout)
    local plr=LocalPlayer; local c=plr.Character
    if c and c:FindFirstChild("HumanoidRootPart") and c:FindFirstChildOfClass("Humanoid") then return c,c.HumanoidRootPart,c:FindFirstChildOfClass("Humanoid") end
    local t0=os.clock()
    while os.clock()-t0<(timeout or 5) do
        c=plr.Character or plr.CharacterAdded:Wait()
        if c:FindFirstChild("HumanoidRootPart") and c:FindFirstChildOfClass("Humanoid") then return c,c.HumanoidRootPart,c:FindFirstChildOfClass("Humanoid") end
        task.wait(0.1)
    end
    return nil
end
function U.makeFolder() if makefolder and isfolder and not isfolder(CONFIG.folder) then pcall(makefolder,CONFIG.folder) end end
function U.writeJson(p,d) if not writefile then return false end local ok,s=pcall(HttpService.JSONEncode,HttpService,d) if not ok then return false end return pcall(writefile,p,s) end
function U.readJson(p) if not (isfile and readfile and isfile(p)) then return nil end local ok,r=pcall(readfile,p) if not ok then return nil end local o,d=pcall(HttpService.JSONDecode,HttpService,r) if not o then return nil end return d end
function U.isNightInGame() local ct=Lighting.ClockTime return ct<6 or ct>=18 end
function U.jit(base) base=base or 0.1 if STATE.flags["fish.turbo"] then return base end if not STATE.flags["stealth.jitter"] then return base end return base*(0.85+math.random()*0.30) end
function U.stealth() return STATE.flags["stealth.on"]==true end

--==================================================================================================
-- CHARACTER
--==================================================================================================
local CHAR = {speed=16,jump=50,_conn={}}
function CHAR.applySpeed() local _,_,h=U.getChar(1) if h then local s=CHAR.speed if U.stealth() and STATE.flags["stealth.clampMove"] then s=math.min(s,32) end h.WalkSpeed=s end end
function CHAR.applyJump() local _,_,h=U.getChar(1) if h then local j=CHAR.jump if U.stealth() and STATE.flags["stealth.clampMove"] then j=math.min(j,90) end h.UseJumpPower=true h.JumpPower=j h.JumpHeight=j*0.1 end end
function CHAR.startNoclip() if CHAR._conn.noclip then return end CHAR._conn.noclip=RunService.Stepped:Connect(function() local c=LocalPlayer.Character if not c then return end for _,p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") and p.CanCollide then p.CanCollide=false end end end) end
function CHAR.stopNoclip() if CHAR._conn.noclip then CHAR._conn.noclip:Disconnect() CHAR._conn.noclip=nil end end
function CHAR.startInfJump() if CHAR._conn.ij then return end CHAR._conn.ij=UserInputService.JumpRequest:Connect(function() local _,_,h=U.getChar(0.1) if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end) end
function CHAR.stopInfJump() if CHAR._conn.ij then CHAR._conn.ij:Disconnect() CHAR._conn.ij=nil end end
function CHAR.startWOW() if CHAR._conn.wow then return end CHAR._conn.wow=RunService.Heartbeat:Connect(function() local c,hrp,h=U.getChar(0.1) if not hrp or not h then return end local ray=Workspace:Raycast(hrp.Position,Vector3.new(0,-6,0)) if ray and ray.Instance and ray.Instance:IsA("Terrain") then local p=c:FindFirstChild("VoidWalkPad") if not p then p=Instance.new("Part") p.Name="VoidWalkPad" p.Size=Vector3.new(6,1,6) p.Anchored=true p.CanCollide=true p.Transparency=1 p.Parent=c end p.CFrame=CFrame.new(hrp.Position-Vector3.new(0,h.HipHeight+2.5,0)) end end) end
function CHAR.stopWOW() if CHAR._conn.wow then CHAR._conn.wow:Disconnect() CHAR._conn.wow=nil end local c=LocalPlayer.Character if c then local p=c:FindFirstChild("VoidWalkPad") if p then p:Destroy() end end end
function CHAR.startAFK() if CHAR._conn.afk then return end CHAR._conn.afk=LocalPlayer.Idled:Connect(function() local ok,vu=pcall(function() return game:GetService("VirtualUser") end) if ok and vu then vu:CaptureController() vu:ClickButton2(Vector2.new()) end end) end
function CHAR.stopAFK() if CHAR._conn.afk then CHAR._conn.afk:Disconnect() CHAR._conn.afk=nil end end
LocalPlayer.CharacterAdded:Connect(function() task.wait(0.4) if CHAR.speed~=16 then CHAR.applySpeed() end if CHAR.jump~=50 then CHAR.applyJump() end end)

--==================================================================================================
-- F — leitura leve
--==================================================================================================
local F = {}
function F.listLeaderstats(key) local l=LocalPlayer:FindFirstChild("leaderstats") if not l then return nil end for _,s in ipairs(l:GetChildren()) do if U.lower(s.Name):find(U.lower(key)) then return s.Value end end return nil end
function F.equippedRodName() local c=LocalPlayer.Character if not c then return nil end for _,t in ipairs(c:GetChildren()) do if t:IsA("Tool") then return t.Name end end end
function F.equipRodByName(name)
    if not name or name=="" then return false end
    local h=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") if not h then return false end
    local bp=LocalPlayer:FindFirstChild("Backpack")
    if bp then for _,tl in ipairs(bp:GetChildren()) do if tl:IsA("Tool") and U.lower(tl.Name):find(U.lower(name),1,true) then h:EquipTool(tl) return true end end end
    return false
end

--==================================================================================================
-- STATS (só o proprio player)
--==================================================================================================
local STATS = {_cache={}}
local STAT_KEYS = {
    progress={"ProgressSpeed","Progress","ReelSpeed","ProgressMultiplier"},
    trueprog={"TrueProgressSpeed","TrueProgress","ProgressBoost"},
    luck={"Luck","luck","LuckStat","CurrentLuck"},
    xp={"XP","Experience","Exp","Level"},
}
local function statRoots()
    local roots={LocalPlayer}
    local ls=LocalPlayer:FindFirstChild("leaderstats") if ls then table.insert(roots,ls) end
    for _,n in ipairs({"Stats","PlayerStats","Data","Values","Character"}) do local f=LocalPlayer:FindFirstChild(n) if f then table.insert(roots,f) end end
    local c=LocalPlayer.Character if c then table.insert(roots,c) local tl=c:FindFirstChildOfClass("Tool") if tl then table.insert(roots,tl) end end
    return roots
end
function STATS.findByNames(names)
    for _,root in ipairs(statRoots()) do
        for _,d in ipairs(root:GetDescendants()) do
            if d:IsA("ValueBase") then for _,nm in ipairs(names) do if U.lower(d.Name)==U.lower(nm) then return d,"value" end end end
        end
    end
    for _,root in ipairs(statRoots()) do for _,nm in ipairs(names) do if root:GetAttribute(nm)~=nil then return root,"attr:"..nm end end end
    return nil
end
function STATS.find(key) local c=STATS._cache[key] if c and c.obj and c.obj.Parent then return c.obj,c.kind end local o,k=STATS.findByNames(STAT_KEYS[key] or {}) if o then STATS._cache[key]={obj=o,kind=k} end return o,k end
function STATS.read(key) local o,k=STATS.find(key) if not o then return nil end if k=="value" then return o.Value else return o:GetAttribute(k:sub(6)) end end
function STATS.writeNames(names,v)
    local o,k=STATS.findByNames(names) if not o then return false,"não achei: "..table.concat(names,", ") end
    local ok if k=="value" then ok=pcall(function() o.Value=v end) else ok=pcall(function() o:SetAttribute(k:sub(6),v) end) end
    return ok,(ok and o:GetFullName() or "falhou escrever")
end
function STATS.write(key,v) return STATS.writeNames(STAT_KEYS[key] or {},v) end

--==================================================================================================
-- FISH ENGINE (input + PlayerGui | never-lose por frame)
--==================================================================================================
local function pgui() return LocalPlayer:FindFirstChild("PlayerGui") end
local FISH = {_holding=false,_mg=nil,_bar=nil,_fish=nil,_lastFind=0,_reelConn=nil}
function FISH.center() local cam=Workspace.CurrentCamera local vp=cam and cam.ViewportSize or Vector2.new(800,600) return math.floor(vp.X/2),math.floor(vp.Y/2) end
function FISH.mouse(x,y,down) pcall(function() VirtualInputManager:SendMouseButtonEvent(x,y,0,down,game,0) end) end
function FISH.tap(x,y) FISH.mouse(x,y,true) task.wait() FISH.mouse(x,y,false) end
function FISH.tapButton(b) local p=b.AbsolutePosition local s=b.AbsoluteSize FISH.tap(math.floor(p.X+s.X/2),math.floor(p.Y+s.Y/2)) end
function FISH.setHold(down) if down==FISH._holding then return end FISH._holding=down local x,y=FISH.center() FISH.mouse(x,y,down) end
function FISH.castOnce(charge) local x,y=FISH.center() FISH.mouse(x,y,true) task.wait(math.clamp(charge or 1,0.05,5)) FISH.mouse(x,y,false) end
function FISH.key(kc) pcall(function() VirtualInputManager:SendKeyEvent(true,kc,false,game) task.wait() VirtualInputManager:SendKeyEvent(false,kc,false,game) end) end
function FISH.findShake()
    local g=pgui() if not g then return nil end
    for _,d in ipairs(g:GetDescendants()) do
        if (d:IsA("TextButton") or d:IsA("ImageButton")) and d.Visible and d.AbsoluteSize.X>10 then
            local n=U.lower(d.Name) local tx=d:IsA("TextButton") and U.lower(d.Text) or ""
            if n:find("shake") or tx:find("shake") or n:find("safezone") or n:find("click") or tx=="!" then return d end
        end
    end
    return nil
end
function FISH.doShake()
    local x,y=FISH.center()
    for _=1,3 do FISH.tap(x,y) end
    local b=FISH.findShake() if b then FISH.tapButton(b) end
    if STATE.flags["fish.shakeKey"] then FISH.key(Enum.KeyCode.Space) end
end
function FISH.findReel()
    if FISH._mg and FISH._mg.Parent and FISH._mg.Visible and FISH._bar and FISH._bar.Parent and FISH._fish and FISH._fish.Parent then return FISH._mg,FISH._bar,FISH._fish end
    if os.clock()-FISH._lastFind<0.15 then return nil end
    FISH._lastFind=os.clock()
    FISH._mg,FISH._bar,FISH._fish=nil,nil,nil
    local g=pgui() if not g then return nil end
    for _,d in ipairs(g:GetDescendants()) do
        if (d:IsA("Frame") or d:IsA("CanvasGroup")) and d.Visible and d.AbsoluteSize.X>60 then
            local n=U.lower(d.Name)
            if n:find("reel") or n:find("minigame") or n:find("fishing") or n:find("bar") then
                local bar,fish
                for _,c in ipairs(d:GetDescendants()) do if (c:IsA("Frame") or c:IsA("ImageLabel")) then local cn=U.lower(c.Name) if (not bar) and (cn:find("playerbar") or cn:find("controlbar") or cn:find("bar") or cn:find("slider") or cn:find("white")) then bar=c end if (not fish) and (cn:find("fish") or cn:find("indicator") or cn:find("marker") or cn:find("target")) then fish=c end end end
                if bar and fish and bar~=fish then FISH._mg,FISH._bar,FISH._fish=d,bar,fish return d,bar,fish end
            end
        end
    end
    return nil
end
function FISH.startReelController()
    if FISH._reelConn then return end
    FISH._reelConn=RunService.RenderStepped:Connect(function()
        if not (STATE.flags["fish.farm"] or STATE.flags["fish.reelSolver"]) then if FISH._holding then FISH.setHold(false) end return end
        local mg,bar,fish=FISH.findReel()
        if not mg then if FISH._holding then FISH.setHold(false) end return end
        local barC=bar.AbsolutePosition.X+bar.AbsoluteSize.X/2
        local fishC=fish.AbsolutePosition.X+fish.AbsoluteSize.X/2
        local bias=STATE.flags["fish.reelBias"] or 0
        FISH.setHold(fishC>(barC+bias))
    end)
end
function FISH.stopReelController() if FISH._reelConn then FISH._reelConn:Disconnect() FISH._reelConn=nil end FISH.setHold(false) end
function FISH.tick()
    if STATE.flags["fish.autoEquip"] and not F.equippedRodName() then F.equipRodByName(STATE.flags["fish.rodName"] or "") task.wait(U.jit(0.3)) end
    FISH.castOnce(STATE.flags["fish.charge"] or 1.0)
    task.wait(STATE.flags["fish.turbo"] and 0.2 or U.jit(0.5))
    local t0=os.clock()
    while STATE.flags["fish.farm"] and os.clock()-t0<(STATE.flags["fish.shakeTimeout"] or 8) do
        if FISH.findReel() then break end
        FISH.doShake()
        task.wait(STATE.flags["fish.turbo"] and 0.03 or U.jit(0.06))
    end
    local t1=os.clock() local seen=false
    while STATE.flags["fish.farm"] and os.clock()-t1<(STATE.flags["fish.reelTimeout"] or 15) do
        if FISH.findReel() then seen=true elseif seen then break end
        task.wait(0.1)
    end
    FISH.setHold(false)
    STATE.bestiary.session=STATE.bestiary.session+1
    task.wait(STATE.flags["fish.turbo"] and 0.05 or U.jit(0.2))
end

--==================================================================================================
-- helpers UI
--==================================================================================================
local function corner(p,r) local c=Instance.new("UICorner") c.CornerRadius=r or CONFIG.theme.radius c.Parent=p return c end
local function stroke(p,col,thk,trn) local s=Instance.new("UIStroke") s.Color=col or CONFIG.theme.line s.Thickness=thk or 1 s.Transparency=trn or 0 s.Parent=p return s end
local function pad(p,a,b,c,d) local u=Instance.new("UIPadding") u.PaddingTop=UDim.new(0,a or 0) u.PaddingRight=UDim.new(0,b or a or 0) u.PaddingBottom=UDim.new(0,c or a or 0) u.PaddingLeft=UDim.new(0,d or b or a or 0) u.Parent=p return u end

local DRAG = {handler=nil}
UserInputService.InputChanged:Connect(function(input) if DRAG.handler and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then DRAG.handler(input.Position) end end)
UserInputService.InputEnded:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then DRAG.handler=nil end end)

local POLL = {items={}}
function POLL.add(label,getter,host) table.insert(POLL.items,{label=label,get=getter,host=host}) end
task.spawn(function()
    while true do
        for i=#POLL.items,1,-1 do
            local it=POLL.items[i]
            if not it.label.Parent then table.remove(POLL.items,i)
            elseif (not it.host) or it.host.Visible then local ok,v=pcall(it.get) if ok and v~=nil then it.label.Text=tostring(v) end end
        end
        task.wait(1)
    end
end)

local NOTIFY = {_host=nil}
local function makeHost(parent)
    local h=Instance.new("Frame") h.Name="VoidNotifyHost" h.BackgroundTransparency=1 h.AnchorPoint=Vector2.new(1,1) h.Position=UDim2.new(1,-16,1,-16) h.Size=UDim2.new(0,300,1,-32) h.Parent=parent
    local l=Instance.new("UIListLayout") l.VerticalAlignment=Enum.VerticalAlignment.Bottom l.HorizontalAlignment=Enum.HorizontalAlignment.Right l.SortOrder=Enum.SortOrder.LayoutOrder l.Padding=UDim.new(0,8) l.Parent=h
    return h
end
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

local SAVE = {}
function SAVE.load() U.makeFolder() local d=U.readJson(CONFIG.saveFile) if type(d)=="table" then STATE.flags=d.flags or {} STATE.favorites=d.favorites or {} STATE.activeTab=d.activeTab or "Main" end end
function SAVE.write() U.makeFolder() U.writeJson(CONFIG.saveFile,{flags=STATE.flags,favorites=STATE.favorites,activeTab=STATE.activeTab,_version=CONFIG.version}) end

local function _loop(name,delay,fn) if STATE.threads[name] then return end STATE.threads[name]=task.spawn(function() while STATE.flags[name] do local ok,err=pcall(fn) if not ok then table.insert(STATE.diag.log,{t=os.time(),msg=name..":"..tostring(err)}) end task.wait(U.jit(delay or 0.1)) end STATE.threads[name]=nil end) end
local function _stop(name) STATE.flags[name]=false STATE.threads[name]=nil end

--==================================================================================================
-- UI
--==================================================================================================
local UI = {root=nil,tabs={},searchBox=nil,statusBar=nil,content=nil}
local function parentGui(g) local ok=pcall(function() if gethui then g.Parent=gethui() elseif syn and syn.protect_gui then syn.protect_gui(g) g.Parent=CoreGui else g.Parent=CoreGui end end) if not ok then g.Parent=LocalPlayer:WaitForChild("PlayerGui") end end

local HUD = {}
function HUD.build(parent)
    local t=CONFIG.theme
    local f=Instance.new("Frame") f.Name="VoidHUD" f.BackgroundColor3=t.bg1 f.BorderSizePixel=0 f.Position=UDim2.new(1,-172,0,66) f.Size=UDim2.new(0,160,0,0) f.AutomaticSize=Enum.AutomaticSize.Y f.BackgroundTransparency=0.1 f.Visible=false f.Parent=parent
    corner(f) stroke(f,t.accent3,1,0.3) local lay=Instance.new("UIListLayout") lay.Padding=UDim.new(0,3) lay.Parent=f pad(f,6,8,8,8)
    local head=Instance.new("TextLabel") head.BackgroundTransparency=1 head.Size=UDim2.new(1,0,0,16) head.Font=t.fontBold head.Text="VOID" head.TextSize=11 head.TextColor3=t.accent2 head.TextXAlignment=Enum.TextXAlignment.Left head.Parent=f
    local function line(getter) local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Size=UDim2.new(1,0,0,14) l.Font=t.font l.TextSize=11 l.TextColor3=t.subtext l.TextXAlignment=Enum.TextXAlignment.Left l.Parent=f POLL.add(l,getter,f) return l end
    line(function() local v=F.listLeaderstats("money") or F.listLeaderstats("cash") return "$ "..(v and U.comma(v) or "—") end)
    line(function() return "lvl "..(F.listLeaderstats("level") or "—").." · "..STATE.bestiary.session.." catch" end)
    line(function() return STATE.flags["fish.farm"] and "farm: ON" or "farm: off" end)
    local btnRow=Instance.new("Frame") btnRow.BackgroundTransparency=1 btnRow.Size=UDim2.new(1,0,0,46) btnRow.Parent=f
    local grid=Instance.new("UIGridLayout") grid.CellSize=UDim2.new(0.5,-2,0,20) grid.CellPadding=UDim2.new(0,4,0,4) grid.Parent=btnRow
    local function modBtn(label,tab) local b=Instance.new("TextButton") b.BackgroundColor3=t.bg3 b.AutoButtonColor=true b.Text=label b.Font=t.fontSemi b.TextSize=10 b.TextColor3=t.text b.Parent=btnRow corner(b,UDim.new(0,5)) b.MouseButton1Click:Connect(function() if STATE.window then STATE.window.Visible=true end UI.selectTab(tab) end) end
    modBtn("Fish","Fish") modBtn("Stats","Stats") modBtn("Player","Player") modBtn("Info","Info")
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
        local blay=Instance.new("UIListLayout") blay.Padding=UDim.new(0,10) blay.SortOrder=Enum.SortOrder.LayoutOrder blay.Parent=body body.Name=name
        UI.tabs[name]={button=tb,label=lb,dot=td,frame=body,order=i,built=false}
        tb.MouseEnter:Connect(function() if STATE.activeTab~=name then TweenService:Create(tb,TweenInfo.new(0.15),{BackgroundTransparency=0.7}):Play() end end)
        tb.MouseLeave:Connect(function() if STATE.activeTab~=name then TweenService:Create(tb,TweenInfo.new(0.15),{BackgroundTransparency=1}):Play() end end)
        tb.MouseButton1Click:Connect(function() UI.selectTab(name) end)
    end

    local function layout()
        local cam=Workspace.CurrentCamera if not cam then return end
        local vs=cam.ViewportSize if vs.X<1 or vs.Y<1 then return end
        local touch=UserInputService.TouchEnabled and not UserInputService.MouseEnabled
        local compact=touch or vs.X<760
        local W=math.clamp(math.floor(vs.X*(compact and 0.94 or 0.60)),300,760)
        local H=math.clamp(math.floor(vs.Y*(compact and 0.90 or 0.80)),240,480)
        win.Size=UDim2.fromOffset(W,H)
        win.Position=UDim2.fromOffset(math.floor((vs.X-W)/2),math.floor((vs.Y-H)/2))
        local sw=compact and 104 or 160
        side.Size=UDim2.new(0,sw,1,-46)
        content.Position=UDim2.new(0,sw,0,46)
        content.Size=UDim2.new(1,-sw,1,-46-24)
    end
    layout()
    Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)

    top.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then local ds=input.Position local sp=win.Position DRAG.handler=function(p) local d=p-ds win.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y) end end end)
    do local moved,ds,sp
        fab.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then moved=false ds=input.Position sp=fab.Position DRAG.handler=function(p) local d=p-ds if math.abs(d.X)+math.abs(d.Y)>6 then moved=true end fab.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y) end end end)
        fab.InputEnded:Connect(function(input) if (input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch) and not moved then win.Visible=not win.Visible end end)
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
    for n,data in pairs(UI.tabs) do
        if n==name then data.frame.Visible=true data.label.TextColor3=t.text data.dot.BackgroundTransparency=0 TweenService:Create(data.button,TweenInfo.new(0.15),{BackgroundTransparency=0.4}):Play()
        else data.frame.Visible=false data.label.TextColor3=t.subtext data.dot.BackgroundTransparency=1 TweenService:Create(data.button,TweenInfo.new(0.15),{BackgroundTransparency=1}):Play() end
    end
    STATE.activeTab=name SAVE.write()
end
function UI.setStatus(txt,kind) if not UI.statusBar then return end UI.statusBar.Text=txt or "idle." local t=CONFIG.theme UI.statusBar.TextColor3=(kind=="good" and t.good) or (kind=="bad" and t.bad) or (kind=="warn" and t.warn) or t.muted end
function UI.applySearch() local q=STATE.search for id,info in pairs(STATE.featureIndex) do if info.control and info.control.Parent then if q=="" then info.control.Visible=true else info.control.Visible=string.find(U.lower(info.title),q,1,true)~=nil end end end end

--==================================================================================================
-- COMPONENTS
--==================================================================================================
local COMP = {}
local function _section(parent,title) local t=CONFIG.theme local h=Instance.new("Frame") h.BackgroundTransparency=1 h.Size=UDim2.new(1,0,0,28) h.Parent=parent local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Size=UDim2.new(1,0,1,0) l.Font=t.fontBold l.Text=string.upper(title) l.TextSize=12 l.TextColor3=t.accent2 l.TextXAlignment=Enum.TextXAlignment.Left l.Parent=h local u=Instance.new("Frame") u.BackgroundColor3=t.line u.BorderSizePixel=0 u.Size=UDim2.new(1,0,0,1) u.Position=UDim2.new(0,0,1,-1) u.BackgroundTransparency=0.5 u.Parent=h return h end
local function _row(parent,title,desc) local t=CONFIG.theme local row=Instance.new("Frame") row.BackgroundColor3=t.bg2 row.BorderSizePixel=0 row.Size=UDim2.new(1,0,0,46) row.Parent=parent corner(row,UDim.new(0,8)) stroke(row,t.line,1,0.5) local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Position=UDim2.new(0,12,0,6) l.Size=UDim2.new(1,-170,0,16) l.Font=t.fontSemi l.Text=title l.TextSize=13 l.TextColor3=t.text l.TextXAlignment=Enum.TextXAlignment.Left l.Parent=row if desc then row.Size=UDim2.new(1,0,0,56) local d=Instance.new("TextLabel") d.BackgroundTransparency=1 d.Position=UDim2.new(0,12,0,24) d.Size=UDim2.new(1,-170,0,28) d.Font=t.font d.Text=desc d.TextSize=11 d.TextColor3=t.muted d.TextXAlignment=Enum.TextXAlignment.Left d.TextYAlignment=Enum.TextYAlignment.Top d.TextWrapped=true d.Parent=row end local star=Instance.new("TextButton") star.BackgroundTransparency=1 star.Size=UDim2.new(0,22,0,22) star.Position=UDim2.new(1,-30,0,4) star.Font=t.fontBold star.Text="☆" star.TextSize=16 star.TextColor3=t.muted star.AutoButtonColor=false star.Parent=row return row,star end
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
    bar.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then local function upd(p) set(min+math.clamp((p.X-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1)*(max-min)) end upd(input.Position) DRAG.handler=upd end end)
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
    POLL.add(val,getter,parent)
    return {row=row}
end

--==================================================================================================
-- TABS
--==================================================================================================
local TABS = {}
local function startFarm() STATE.flags["fish.farm"]=true FISH.startReelController() _loop("fish.farm",0.05,FISH.tick) NOTIFY.push("fish","auto fish ligado","good") UI.setStatus("auto fish rodando","good") end
local function stopFarm() STATE.flags["fish.farm"]=false STATE.flags["fish.reelSolver"]=false FISH.setHold(false) NOTIFY.push("stop","parado","warn") UI.setStatus("parado","warn") end

function TABS.Main(body)
    COMP.section(body,"status")
    COMP.info(body,"money",function() local v=F.listLeaderstats("money") or F.listLeaderstats("coin") or F.listLeaderstats("cash") return v and ("$"..U.comma(v)) or "—" end)
    COMP.info(body,"level",function() return F.listLeaderstats("level") or "—" end)
    COMP.info(body,"rod equipada",function() return F.equippedRodName() or "—" end)
    COMP.info(body,"catches (sessão)",function() return STATE.bestiary.session end)
    COMP.info(body,"farm",function() return STATE.flags["fish.farm"] and "ON" or "off" end)
    COMP.section(body,"controle")
    COMP.toggle(body,"main.hud","Mostrar HUD",nil,false,function(on) if STATE.hud then STATE.hud.Visible=on end end)
    COMP.button(body,"main.start","Start Auto Fish","fica de frente pra água c/ vara equipada",function() startFarm() end)
    COMP.button(body,"main.stop","Stop",nil,function() stopFarm() end)
    COMP.section(body,"como o reel funciona")
    for _,s in ipairs(CONTENT.reelInfo) do COMP.label(body,"• "..s) end
end
function TABS.Fish(body)
    COMP.section(body,"auto fish (input — sem remote)")
    COMP.label(body,"Posiciona de frente pra água com a vara equipada antes de ligar.")
    COMP.button(body,"fish.start","Start Auto Fish",nil,function() startFarm() end)
    COMP.button(body,"fish.stop","Stop Auto Fish",nil,function() stopFarm() end)
    COMP.toggle(body,"fish.turbo","Turbo","tempos mínimos, sem jitter — máx velocidade",false,nil)
    COMP.section(body,"reel never-lose")
    COMP.label(body,"Controla a barra por FRAME pra manter o peixe sempre dentro dela. Se escapar pra um lado, ajusta o viés abaixo.")
    COMP.toggle(body,"fish.reelSolver","Reel Solver avulso","só o reel, sem o loop de cast",false,function(on) if on then FISH.startReelController() else if not STATE.flags["fish.farm"] then FISH.setHold(false) end end end)
    COMP.slider(body,"fish.reelBias","Viés da barra (px)","0=centro no peixe · + segura mais · - solta mais",-60,60,0,1,nil)
    COMP.button(body,"fish.detect","Detectar minigame","testa se acha a UI do reel/shake",function() local mg=FISH.findReel() local sh=FISH.findShake() NOTIFY.push("detect",(mg and "reel OK" or "reel NÃO").." · "..(sh and "shake OK" or "shake NÃO"),(mg and sh) and "good" or "warn") end)
    COMP.section(body,"shake")
    COMP.label(body,"Click-mode: clica o centro + o botão de shake, rápido. Se não pegar, liga a tecla abaixo.")
    COMP.toggle(body,"fish.shakeKey","Shake por tecla (Espaço)","fallback se o clique não registrar",false,nil)
    COMP.slider(body,"fish.shakeTimeout","Timeout shake (s)",nil,2,20,8,1,nil)
    COMP.slider(body,"fish.reelTimeout","Timeout reel (s)",nil,3,30,15,1,nil)
    COMP.section(body,"cast / vara")
    COMP.slider(body,"fish.charge","Carga do arremesso (s)","uncalibrated — ajusta pro teu",0.1,3,1.0,0.1,nil)
    COMP.toggle(body,"fish.autoEquip","Auto-equipar vara","usa Backpack, sem remote",false,nil)
    COMP.textbox(body,"fish.rodName","Nome da vara",nil,"ex: Lucky Rod",nil)
    COMP.button(body,"fish.equipNow","Equipar agora",nil,function() local ok=F.equipRodByName(STATE.flags["fish.rodName"] or "") NOTIFY.push("rod",ok and "equipada" or "não achei no backpack",ok and "good" or "warn") end)
end
function TABS.Stats(body)
    COMP.section(body,"progress / stats (cliente)")
    COMP.label(body,"Escreve no TEU player/rod — só toca em você, sem scan, sem ban. TESTE: escreve alto, pesca 1, barra encheu rápido = real; igual = cosmético.")
    local defs={
        {k="progress",l="Progress Speed",def=500,mx=10000},
        {k="trueprog",l="True Progress",def=100,mx=5000},
        {k="luck",l="Luck",def=1000,mx=100000},
    }
    for _,e in ipairs(defs) do
        COMP.info(body,e.l.." (atual)",function() local v=STATS.read(e.k) return v~=nil and tostring(v) or "não achei" end)
        COMP.slider(body,"stat.v."..e.k,e.l,nil,0,e.mx,e.def,1,nil)
        COMP.button(body,"stat.w."..e.k,"Escrever "..e.l,nil,function() local ok,w=STATS.write(e.k,STATE.flags["stat.v."..e.k] or e.def) NOTIFY.push("stat",ok and (e.l.." = "..(STATE.flags["stat.v."..e.k] or e.def)) or tostring(w),ok and "good" or "warn") end)
    end
    COMP.info(body,"XP (atual)",function() local v=STATS.read("xp") return v~=nil and tostring(v) or "não achei" end)
    COMP.section(body,"valor custom (se o nome padrão não achar)")
    COMP.label(body,"Se o progress não aparecer certo, põe aqui o NOME EXATO do valor que o hub antigo usava. Ele procura só no teu player.")
    COMP.textbox(body,"stat.customName","Nome do valor",nil,"ex: ProgressSpeed",nil)
    COMP.slider(body,"stat.customVal","Valor",nil,0,100000,1000,1,nil)
    COMP.button(body,"stat.customWrite","Escrever custom",nil,function() local nm=STATE.flags["stat.customName"] or "" if nm=="" then NOTIFY.push("stat","põe o nome do valor","warn") return end local ok,w=STATS.writeNames({nm},STATE.flags["stat.customVal"] or 1000) NOTIFY.push("stat",ok and (nm.." escrito") or tostring(w),ok and "good" or "warn") end)
    COMP.section(body,"rescan")
    COMP.button(body,"stat.rescan","Reprocurar stats",nil,function() STATS._cache={} UI.tabs.Stats.built=false UI.buildTab("Stats") NOTIFY.push("stats","reprocurado","good") end)
end
function TABS.Player(body)
    COMP.section(body,"movimento")
    COMP.slider(body,"player.speed","WalkSpeed",nil,8,250,16,1,function(v) CHAR.speed=v CHAR.applySpeed() end)
    COMP.slider(body,"player.jump","JumpPower",nil,30,400,50,1,function(v) CHAR.jump=v CHAR.applyJump() end)
    COMP.toggle(body,"player.infjump","Infinite Jump",nil,false,function(on) if on then CHAR.startInfJump() else CHAR.stopInfJump() end end)
    COMP.toggle(body,"player.noclip","Noclip",nil,false,function(on) if on then CHAR.startNoclip() else CHAR.stopNoclip() end end)
    COMP.toggle(body,"player.wow","Walk on Water",nil,false,function(on) if on then CHAR.startWOW() else CHAR.stopWOW() end end)
    COMP.toggle(body,"player.afk","Anti-AFK",nil,false,function(on) if on then CHAR.startAFK() else CHAR.stopAFK() end end)
    COMP.section(body,"utilidade")
    COMP.button(body,"player.respawn","Respawn",nil,function() local _,_,h=U.getChar(0.5) if h then h.Health=0 end end)
    COMP.button(body,"player.rejoin","Rejoin",nil,function() TeleportService:Teleport(game.PlaceId,LocalPlayer) end)
end
function TABS.Stealth(body)
    COMP.section(body,"comportamento")
    COMP.label(body,"Humaniza o loop (jitter) e clampa movimento. NÃO é bypass de anti-cheat. Alt é o escudo real. (Turbo na aba Fish ignora o jitter.)")
    COMP.toggle(body,"stealth.on","Stealth ligado",nil,false,function() CHAR.applySpeed() CHAR.applyJump() end)
    COMP.toggle(body,"stealth.jitter","Timing Jitter",nil,true,nil)
    COMP.toggle(body,"stealth.clampMove","Clamp Movimento","speed<=32, jump<=90",true,function() CHAR.applySpeed() CHAR.applyJump() end)
end
function TABS.Info(body)
    local function many(items,fmt) task.spawn(function() for i,it in ipairs(items) do if not body.Parent then return end COMP.label(body,fmt(it)) if i%15==0 then task.wait() end end end) end
    COMP.section(body,"reel (mecânica)")
    for _,s in ipairs(CONTENT.reelInfo) do COMP.label(body,"• "..s) end
    COMP.section(body,"luck")
    for _,s in ipairs(CONTENT.luckInfo) do COMP.label(body,"• "..s) end
    COMP.section(body,"luck rods") for _,r in ipairs(CONTENT.luckRods) do COMP.label(body,"• "..r) end
    COMP.section(body,"luck enchants") for _,e in ipairs(CONTENT.luckEnchants) do COMP.label(body,"• "..e) end
    COMP.section(body,"luck baits") for _,b in ipairs(CONTENT.luckBaits) do COMP.label(body,"• "..b) end
    COMP.section(body,"totens") for _,tt in ipairs(CONTENT.totems) do COMP.label(body,"• "..tt.name.." — "..(tt.note or "")) end
    COMP.section(body,"mutações") many(CONTENT.mutations,function(m) return string.format("• %-14s ×%s",m.name,tostring(m.mult)) end)
    COMP.section(body,"eventos") for _,e in ipairs(CONTENT.events) do COMP.label(body,"• "..e.name.." — "..(e.note or "")) end
    COMP.section(body,"rods ("..#CONTENT.rods..")") many(CONTENT.rods,function(r) return "• "..r end)
    COMP.section(body,"baits ("..#CONTENT.baits..")") many(CONTENT.baits,function(b) return "• "..b end)
    COMP.section(body,"enchants")
    local allEn={} for _,g in ipairs({CONTENT.enchants.regular,CONTENT.enchants.cosmic,CONTENT.enchants.twisted,CONTENT.enchants.sovereign}) do for _,n in ipairs(g) do table.insert(allEn,n) end end
    many(allEn,function(e) return "• "..e end)
    COMP.section(body,"tiers") for _,tr in ipairs(CONTENT.fishTiers) do COMP.label(body,"• "..tr) end
end
function TABS.Settings(body)
    COMP.section(body,"config")
    COMP.button(body,"set.save","Save Config",nil,function() SAVE.write() NOTIFY.push("config","salvo","good") end)
    COMP.button(body,"set.wipe","Wipe Config",nil,function() STATE.flags={} STATE.favorites={} SAVE.write() NOTIFY.push("config","zerado","warn") end)
    COMP.section(body,"sobre")
    COMP.label(body,"VOID HUB v"..CONFIG.version.." — safe core. Sem scan de ReplicatedStorage, sem remote: é o que mata o insta-ban.")
    COMP.label(body,"Farm = input (macro). Reel never-lose controla por frame. Stats escreve só no teu player.")
    COMP.button(body,"set.unload","Unload VOID HUB",nil,function() for name,c in pairs(STATE.connections) do pcall(function() c:Disconnect() end) STATE.connections[name]=nil end for k in pairs(STATE.threads) do STATE.flags[k]=false end FISH.stopReelController() CHAR.stopNoclip() CHAR.stopInfJump() CHAR.stopWOW() CHAR.stopAFK() if UI.root then UI.root:Destroy() end getgenv().VoidHub_Loaded=nil end)
end

--==================================================================================================
-- BUILD TAB (lazy) + INIT
--==================================================================================================
function UI.buildTab(name)
    local info=UI.tabs[name] if not info then return end
    info.frame:ClearAllChildren()
    local l=Instance.new("UIListLayout") l.Padding=UDim.new(0,10) l.SortOrder=Enum.SortOrder.LayoutOrder l.Parent=info.frame
    pad(info.frame,16,16,16,16) info.frame.Name=name
    local b=TABS[name] if b then U.safe(b,info.frame) end
end

local function init()
    SAVE.load()
    UI.build()
    UI.selectTab(STATE.activeTab or "Main")
    if STATE.flags["main.hud"] and STATE.hud then STATE.hud.Visible=true end
    FISH.startReelController()
    UI.setStatus("pronto · never-lose armado · sem scan/remote","good")
    NOTIFY.push(CONFIG.name.." "..CONFIG.version,"reel never-lose + shake + stats. Farm por input.","good",6)
end
U.safe(init)
