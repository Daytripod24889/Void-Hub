-- VoidHub.lua  v1.5.2
-- changelog v1.5.2:
--   FIX TRAVA AO ABRIR REMOTES: dropdown monta a lista de opções só quando é aberto (não na criação),
--     e a lista "todos os remotes vivos" é desenhada aos poucos (20 por frame). Aba Remotes abre sem travar.
--   v1.5.1: FIX FREEZE no scan — sem recursão em Models, teto 50000 nós, scan inicial em thread pós-load.
--   v1.5.0: Remote Browser (amarra remotes na tela, sem dump) + override salvo no config.
--   v1.4.1: resolver v2 (match fuzzy por token + nome da pasta pai + threshold + score).
--   v1.4.0: STEALTH (jitter/clamp/tp-guard/rate-limit), OPT, resolver auto-rescan.
--   v1.3.x: lazy tabs, poller único, drag único, HUD compacta, reel solver, smart farm, stats honesto.
-- [ground-truth] nomes de remote = do build do usuário, lidos vivos no cliente. Nada inventado.

if getgenv().VoidHub_Loaded then
    pcall(function() getgenv().VoidHub_Loaded:Destroy() end)
    getgenv().VoidHub_Loaded = nil
end

local Players            = game:GetService("Players")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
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
    name="VOID HUB", sub="Fisch", version="1.5.2", folder="VoidHub", saveFile="VoidHub/config.json",
    theme={
        bg0=Color3.fromRGB(10,10,16), bg1=Color3.fromRGB(16,16,24), bg2=Color3.fromRGB(22,22,34),
        bg3=Color3.fromRGB(28,28,42), line=Color3.fromRGB(46,50,78), text=Color3.fromRGB(235,236,244),
        subtext=Color3.fromRGB(160,164,190), muted=Color3.fromRGB(110,114,140),
        accent=Color3.fromRGB(96,140,255), accent2=Color3.fromRGB(80,220,255), accent3=Color3.fromRGB(170,100,255),
        good=Color3.fromRGB(96,220,140), bad=Color3.fromRGB(240,96,112), warn=Color3.fromRGB(240,196,96),
        font=Enum.Font.Gotham, fontBold=Enum.Font.GothamBold, fontSemi=Enum.Font.GothamMedium, radius=UDim.new(0,10),
    },
    paths={
        shakeRemote   ={tier="unknown",hint={"shake","shakeMinigame","ShakeRod","MiniGameShake","FishingShake"}},
        castRemote    ={tier="unknown",hint={"cast","chargeRod","ChargedFinished","ChargeFinished","CastFinished","charge"}},
        reelRemote    ={tier="unknown",hint={"reel","reelfinished","ReelFinished","FinishedReeling","reelCompleted"}},
        perfectRemote ={tier="unknown",hint={"perfect","Perfect","PerfectCast","perfectCatch"}},
        sellRemote    ={tier="unknown",hint={"sell","SellAll","SellItem","sellAll","SellFish"}},
        buyBaitRemote ={tier="unknown",hint={"buyBait","BuyBait","BaitBuy","PurchaseBait"}},
        equipRemote   ={tier="unknown",hint={"equip","Equip","EquipItem","EquipTool"}},
        buyRodRemote  ={tier="unknown",hint={"buyRod","BuyRod","PurchaseRod","BuyItem"}},
        appraiseRemote={tier="unknown",hint={"appraise","Appraise","Enchant","EnchantAltar","RollEnchant","EnchantRod"}},
        questClaim    ={tier="unknown",hint={"questClaim","ClaimQuest","QuestComplete","CollectQuest","CompleteQuest"}},
        useTotem      ={tier="unknown",hint={"useTotem","UseTotem","ActivateTotem","Totem"}},
        buyMerlin     ={tier="unknown",hint={"merlin","buyRelic","BuyRelic","twistedRelic"}},
    },
    pathOrder={"shakeRemote","castRemote","reelRemote","perfectRemote","sellRemote","buyBaitRemote","equipRemote","buyRodRemote","appraiseRemote","questClaim","useTotem","buyMerlin"},
}

--==================================================================================================
-- CONTENT (Fischipedia + comunidade | tier=derived)
--==================================================================================================
local CONTENT = {
    teleports={
        {name="Moosewood",hint="Moosewood"},{name="Roslit Bay",hint="Roslit"},{name="Terrapin Island",hint="Terrapin"},
        {name="Mushgrove Swamp",hint="Mushgrove"},{name="Snowcap Island",hint="Snowcap"},{name="Vertigo",hint="Vertigo"},
        {name="Ancient Isle",hint="Ancient"},{name="Desolate Deep",hint="Desolate"},{name="Sunstone Island",hint="Sunstone"},
        {name="Statue of Sovereignty",hint="Sovereignty"},{name="Scoria Reach",hint="Scoria"},{name="Skycrest",hint="Skycrest"},
        {name="Boreal Pines",hint="Boreal"},{name="Forsaken Shores",hint="Forsaken"},{name="Mariana's Veil",hint="Mariana"},
        {name="Atlantis",hint="Atlantis"},{name="Everturn Forest",hint="Everturn"},{name="Castaway Cliffs",hint="Castaway"},
        {name="Cursed Isle",hint="Cursed"},{name="Drylands",hint="Drylands"},{name="Grand Reef",hint="Grand Reef"},
        {name="Lost Jungle",hint="Lost Jungle"},{name="Northern Expedition",hint="Northern"},{name="The Deep",hint="Lower Deep"},
        {name="Tidefall",hint="Tidefall"},{name="Trade Plaza",hint="Trade Plaza"},{name="Treasure Island",hint="Treasure"},
        {name="Wrath of Olympus",hint="Olympus"},{name="Aquarium",hint="Aquarium"},{name="Ocean",hint="Ocean"},
        {name="Shady Bazaar",hint="Shady"},{name="Enchanted Crevice",hint="Enchanted Crevice"},{name="Keepers Altar",hint="Keepers Altar"},
        {name="Nate's Cave",hint="Nate"},{name="Living Garden",hint="Living Garden"},{name="Sunken Reliquary",hint="Reliquary"},
    },
    npcs={
        {name="Appraiser",hint="Appraiser"},{name="Daily Shopkeeper",hint="Daily Shopkeeper"},{name="Lars",hint="Lars"},
        {name="Cole (Sovereignty)",hint="Cole"},{name="Merlin",hint="Merlin"},{name="Shady Appraiser",hint="Shady Appraiser"},
        {name="Shady Merchant",hint="Shady Merchant"},{name="Black Market",hint="Black Market"},{name="Bait Dealer",hint="Bait Dealer"},
        {name="Rod Dealer",hint="Rod Dealer"},{name="Totem Carver",hint="Totem Carver"},{name="Hammi (Shark Sanctuary)",hint="Hammi"},
        {name="Talon (Ancient Isle)",hint="Talon"},{name="Klaus (Snowcap)",hint="Klaus"},{name="Flint (Forsaken)",hint="Flint"},
        {name="Daily Challenger",hint="Daily Challenger"},{name="Weekly Challenger",hint="Weekly Challenger"},
    },
    coords={["Sundial Totem (Sunstone Cave)"]=Vector3.new(-1215,195,-1040)},
    baits={"Worms","Cricket","Centipede","Ant","Hangman's Hook","Glowworm","Starlight Worm","Golden Shrimp Bait","Obsidian-Bone","Frozen Larva","Gobstopper","Ice Flakes","Boulder","Beach Ball","Dragonfly","Cranberry Cluster","Frostnova Bait","Gale Grub","Trench Grubs","Bagel"},
    rods={"Starter Rod","Arctic Rod","Anchor n' Chain","Axe of Rhoads","Abaia's Spite","Lucky Rod","Fast Rod","Enchant Rod","Nocturnal Rod","Resourceful Rod","Trident Rod","Steampunk Rod","Necrotic Rod","Auric Rod","Dreambreaker","Thalassar's Ruin","Tryhard Rod","Magnet Rod","Seasons Rod","Masterline Rod","Destiny Rod","Rod of the Depths"},
    luckRods={"Destiny Rod (+250% Luck)","Lucky Rod","Fortune Rod","Four-Leaf Rod","Rod of the Depths","Abaia's Spite (180% Luck)","Immortal Rod"},
    enchants={
        regular={"Breezed","Storming","Momentum","Tenacity","Scrapper","Clever","Wise","Resourceful","Lucky","Sharpened","Weighted","Agile","Powerful","Precise","Rugged","Reinforced","Durable","Preserving","Gifted","Prepared","Steady","Nimble","Guided","Insightful","Opportunist","Patient","Swift","Thorough","Veteran"},
        exalted={"Exalted Breezed","Exalted Storming","Exalted Momentum","Exalted Clever","Exalted Lucky","Exalted Sharpened","Exalted Agile","Exalted Resourceful"},
        cosmic={"Cosmic Luck","Cosmic Power","Cosmic Speed","Cosmic Control","Cosmic Ward","Cosmic Pierce","Cosmic Insight","Cosmic Vigor"},
        twisted={"Twisted Greed","Twisted Fate","Twisted Ruin","Twisted Hex","Twisted Omen","Twisted Shade","Twisted Curse"},
        sovereign={"Sovereign Dominion","Sovereign Tide","Sovereign Storm","Sovereign Surge","Sovereign Reckoning","Sovereign Grace","Sovereign Wrath","Sovereign Veil","Sovereign Decree"},
    },
    luckEnchants={"Lucky (+25 Luck)","Quality (+20 Luck)","Immortal (+75 Luck)","Immortal Might (+90 Luck)","Cosmic Luck","Exalted Lucky"},
    luckBaits={"Golden Shrimp Bait","Trench Grubs (50% pref)","Bagel (75% pref)"},
    mutations={{name="Aether",mult=15.0},{name="Miraculous",mult=12.25},{name="Ascended",mult=12.0},{name="Nevermoor",mult=12.0},{name="Ocean's Apex",mult=11.0},{name="Singularity",mult=10.618},{name="Alpha",mult=2.5},{name="Shiny",mult=1.85},{name="Sparkling",mult=1.85},{name="Albino",mult=1.0},{name="Possessed",mult=0.666},{name="Glitched",mult=0.0}},
    totems={
        {name="Clearcast",cat="weather",price=1000,src="Moosewood"},{name="Tempest",cat="weather",price=2000,src="Terrapin Cave"},
        {name="Windset",cat="weather",price=2000,src="Snowcap Cave"},{name="Smokescreen",cat="weather",price=2000,src="Mushgrove"},
        {name="Sundial",cat="weather",price=2000,src="Sunstone Cave"},{name="Eclipse",cat="weather",price=200000,src="Ancient Isle"},
        {name="Aurora",cat="weather",price=500000,src="luck 7×"},{name="Starfall",cat="weather",price=250000,src="Black Market · +10% true progress"},
        {name="Rainbow",cat="weather",src="luck 8× · 1.5× coins"},{name="Raging Squall",cat="weather",src="luck 4×"},{name="Tropical Squall",cat="weather",src="luck 2×"},{name="Stormbringer",cat="weather"},
        {name="Meteor",cat="event",price=75000,src="Roslit Volcano"},{name="Avalanche",cat="event",price=150000,src="Northern"},
        {name="Blizzard",cat="event",price=150000,src="Northern"},{name="Zeus Storm",cat="event",price=150000,src="Zeus's Sanctuary",warn="50% de chance de te matar no Zeus's Sanctuary"},
        {name="Poseidon Wrath",cat="event",price=150000,src="Poseidon Temple"},{name="Blue Moon",cat="event",price=1200000,src="Snowcap"},
        {name="Megalodon",cat="event",price=80000,src="Daily"},{name="Kraken",cat="event",price=80000,src="Daily"},{name="Scylla",cat="event",price=100000,src="Daily"},
        {name="Shiny",cat="event",price=250000,src="Daily"},{name="Sparkling",cat="event",price=250000,src="Daily"},{name="Mutation",cat="event",price=200000,src="Daily"},
        {name="Dripstone",cat="event",price=7500000,src="Tidefall"},{name="Frost Moon",cat="limited",src="luck 9×"},
        {name="Anniversary",cat="limited"},{name="Jack-o-Moon",cat="limited"},{name="Northstar Borealis",cat="limited"},{name="Tropical Sun",cat="limited"},
    },
    eventDurations={
        {name="Shark Hunt",dur=-1,note="até pescar"},{name="Apex Shark Hunt",dur=-1,note="até pescar"},{name="Permafrost Hydra",dur=-1,note="até pescar"},
        {name="Megalodon Hunt",dur=900,note="15 min"},{name="Zeus Storm",dur=900,note="15 min"},{name="Poseidon Wrath",dur=360,note="6 min"},
        {name="Blizzard",dur=480,note="8 min"},{name="Lucky Pool",dur=240,note="4 min"},{name="Whirlpool",dur=100,note="100 s"},
        {name="Sunken Chest",dur=600,note="10 min"},{name="Nuke",dur=1800,note="30 min"},{name="Atomic Nuke",dur=2700,note="45 min"},{name="Rift",dur=60,note="1 min"},
    },
    fishTiers={"Trash","Common","Uncommon","Unusual","Rare","Legendary","Mythical","Exotic","Secret","Limited","Limited+","Relic","Fragment","Seed","Gemstone","Apex","Extinct","Special","Divine Secret"},
    luckInfo={
        "Lucky status: +5% por stack (aditivo). Lucky+: ×0.25 por stack.",
        "Luck Potion: II 1.5× (15min) · III 1.75× (30min) · IV 2× (60min).",
        "Weather: Frost Moon 9× · Rainbow 8× · Aurora 7× · Raging Squall 4× · Tropical Squall 2×.",
        "Rod/enchant luck é flat: Lucky +25, Quality +20, Immortal +75, Immortal Might +90. Destiny Rod +250%.",
        "Luck muda SÓ quais peixes você pega — não peso, mutação, appraisal nem Crab Cage.",
        "Merlin vende relics (Twisted 500k, cd 30min, lvl30+).",
    },
    progressInfo={
        "Progress time = 1.2 + 6.8×(1+p/100)×(1+t/100). p=ProgressSpeed, t=TrueProgressSpeed. p=t=0 → 8.0s.",
        "180 peixes são progress-locked (modificadores não afetam). True Progress afeta SÓ Progress Boosts.",
        "Fontes true progress: Starfall +10%. Sources progress: Necrotic +13%, Momentum +2%/stack(máx40), Tenacity +1-15%, bait Frostnova +50%, Cranberry +25%, Dragonfly +20%.",
        "O jeito client-side REAL de 'progress por pesca' é o Reel Solver (aba Fishing) — resolve o minigame automático.",
    },
}

--==================================================================================================
-- STATE
--==================================================================================================
local STATE = {
    flags={}, favorites={}, overrides={},
    tabOrder={"Main","Teleports","Fishing","Farming","Luck","Stats","Quests","Hunts","Events","Baits","Rods","Bestiary","Enchantments","Mutations","Totems","Inventory","Player","Stealth","Remotes","Settings"},
    activeTab="Main", threads={}, connections={}, search="",
    diag={resolved={},missing={},log={}}, featureIndex={},
    scannedTPs={}, scannedNPCs={}, scannedRods={}, scannedBaits={},
    bestiary={discovered=0,pct="—",session=0},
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
function U.classify(i) if not i then return "nil" end for _,t in ipairs({"RemoteEvent","RemoteFunction","UnreliableRemoteEvent","BindableEvent","ModuleScript","Folder"}) do if i:IsA(t) then return t end end return i.ClassName end
function U.isNightInGame() local ct=Lighting.ClockTime return ct<6 or ct>=18 end
function U.weatherGuess()
    for _,a in ipairs({"Weather","CurrentWeather","ActiveWeather"}) do local v=Workspace:GetAttribute(a) if v then return tostring(v) end end
    for _,a in ipairs({"Weather","CurrentWeather"}) do local v=LocalPlayer:GetAttribute(a) if v then return tostring(v) end end
    return "—"
end
function U.progressTime(p,t) return 1.2+6.8*(1+(p or 0)/100)*(1+(t or 0)/100) end
function U.jit(base) base=base or 0.1 if not STATE.flags["stealth.jitter"] then return base end return base*(0.85+math.random()*0.30) end
function U.stealth() return STATE.flags["stealth.on"]==true end

--==================================================================================================
-- RESOLVER (v2 + override manual) — scan leve, sem recursão em Models (fix freeze v1.5.1)
--==================================================================================================
local RESOLVER = {_map={},_lastFire={},_lastScan=0,_all={},_scanN=0}
local function _walk(root,out,depth,maxd)
    depth=depth or 0 maxd=maxd or 7 if depth>maxd then return end
    if (RESOLVER._scanN or 0)>=50000 then return end
    local ok,kids=pcall(function() return root:GetChildren() end) if not ok then return end
    for _,c in ipairs(kids) do
        RESOLVER._scanN=(RESOLVER._scanN or 0)+1
        if RESOLVER._scanN>=50000 then return end
        table.insert(out,c)
        if c:IsA("Folder") or c:IsA("Configuration") then _walk(c,out,depth+1,maxd) end
    end
end
local function _tokens(s)
    s=tostring(s or ""):gsub("(%l)(%u)","%1 %2"):gsub("[_%-%.]"," ")
    local out={} for w in s:gmatch("%a+") do out[#out+1]=U.lower(w) end
    return out
end
local function _score(name,parentName,hints)
    local nl=U.lower(name)
    local ntok=_tokens(name)
    local ptok=_tokens(parentName)
    local best=0
    for _,h in ipairs(hints) do
        local hl=U.lower(h)
        if nl==hl then return 100 end
        local s=0
        if nl:find(hl,1,true) then s=s+40 end
        for _,ht in ipairs(_tokens(h)) do
            for _,nt in ipairs(ntok) do
                if nt==ht then s=s+18
                elseif nt:find(ht,1,true) or ht:find(nt,1,true) then s=s+8 end
            end
            for _,pt in ipairs(ptok) do if pt==ht then s=s+6 end end
        end
        if s>best then best=s end
    end
    return best
end
local function _fireable(inst) return inst:IsA("RemoteEvent") or inst:IsA("RemoteFunction") or inst:IsA("UnreliableRemoteEvent") or inst:IsA("BindableEvent") end
function RESOLVER.scan()
    local all={}
    RESOLVER._scanN=0
    U.safe(_walk,ReplicatedStorage,all,0,6)
    U.safe(_walk,LocalPlayer,all,0,5)
    if LocalPlayer:FindFirstChild("PlayerGui") then U.safe(_walk,LocalPlayer.PlayerGui,all,0,4) end
    -- lista de remotes vivos (para o Remote Browser)
    RESOLVER._all={}
    for _,inst in ipairs(all) do if _fireable(inst) then table.insert(RESOLVER._all,inst) end end
    table.sort(RESOLVER._all,function(a,b) return a:GetFullName()<b:GetFullName() end)
    STATE.diag.resolved,STATE.diag.missing={},{} RESOLVER._map={}
    for key,spec in pairs(CONFIG.paths) do
        -- override manual primeiro
        local ov=STATE.overrides[key]
        local bound=nil
        if ov then for _,inst in ipairs(RESOLVER._all) do if inst:GetFullName()==ov then bound=inst break end end end
        if bound then
            RESOLVER._map[key]=bound
            STATE.diag.resolved[key]=bound:GetFullName().." <"..U.classify(bound).."> [manual]"
        else
            local best,bi=0,nil
            for _,inst in ipairs(RESOLVER._all) do
                local pn=inst.Parent and inst.Parent.Name or ""
                local s=_score(inst.Name,pn,spec.hint or {})
                if s>best then best=s bi=inst end
            end
            if bi and best>=16 then
                RESOLVER._map[key]=bi
                STATE.diag.resolved[key]=bi:GetFullName().." <"..U.classify(bi).."> ["..best.."]"
            else
                STATE.diag.missing[key]=table.concat(spec.hint or {},", ")
            end
        end
    end
    RESOLVER._lastScan=os.clock()
end
function RESOLVER.missing(k) return RESOLVER._map[k]==nil end
function RESOLVER.ensure(key)
    if RESOLVER._map[key] then return true end
    if os.clock()-RESOLVER._lastScan>5 then RESOLVER.scan() end
    return RESOLVER._map[key]~=nil
end
function RESOLVER.allRemotes() return RESOLVER._all end
function RESOLVER.currentPath(key) local i=RESOLVER._map[key] return i and i:GetFullName() or nil end
function RESOLVER.bindManual(key,fullname)
    if fullname=="(auto)" or fullname==nil or fullname=="" then
        STATE.overrides[key]=nil
    else
        STATE.overrides[key]=fullname
    end
    RESOLVER.scan()
end
function RESOLVER.fire(key,...)
    RESOLVER.ensure(key)
    local inst=RESOLVER._map[key] if not inst then return false,"unresolved:"..key end
    if U.stealth() and STATE.flags["stealth.safe"] then
        local mn=STATE.flags["stealth.fireMin"] or 0.15
        if os.clock()-(RESOLVER._lastFire[key] or 0)<mn then return false,"throttled" end
        RESOLVER._lastFire[key]=os.clock()
    end
    local ok,err
    if inst:IsA("RemoteEvent") or inst:IsA("UnreliableRemoteEvent") then ok,err=pcall(function(...) inst:FireServer(...) end,...)
    elseif inst:IsA("RemoteFunction") then ok,err=pcall(function(...) return inst:InvokeServer(...) end,...)
    elseif inst:IsA("BindableEvent") then ok,err=pcall(function(...) inst:Fire(...) end,...)
    else return false,"not-fireable" end
    if not ok then table.insert(STATE.diag.log,{t=os.time(),msg="fire "..key..": "..tostring(err)}) end
    return ok,err
end
function RESOLVER.describe()
    local l={"# VoidHub resolver "..os.date("%Y-%m-%d %H:%M:%S"),"[resolved]"}
    for k,v in pairs(STATE.diag.resolved) do table.insert(l,"  "..k.." -> "..v) end
    table.insert(l,"[missing]")
    for k,v in pairs(STATE.diag.missing) do table.insert(l,"  "..k.."  (tried: "..v..")") end
    table.insert(l,"[all remotes "..#RESOLVER._all.."]")
    for _,inst in ipairs(RESOLVER._all) do table.insert(l,"  "..inst:GetFullName().." <"..U.classify(inst)..">") end
    return table.concat(l,"\n")
end

--==================================================================================================
-- STATS (cacheado)
--==================================================================================================
local STATS = {_cache={}}
local STAT_KEYS = {
    luck={"Luck","luck","LuckStat","CurrentLuck"}, progress={"ProgressSpeed","Progress","ReelSpeed"},
    trueprog={"TrueProgressSpeed","TrueProgress","ProgressBoost"}, xp={"XP","Experience","Exp"},
    resilience={"Resilience","resilience"}, control={"Control","control"},
}
function STATS.container()
    for _,n in ipairs({"leaderstats","Stats","PlayerStats","Data","Values"}) do local f=LocalPlayer:FindFirstChild(n) if f then return f end end
    return LocalPlayer
end
function STATS.find(key)
    local c=STATS._cache[key]
    if c and c.obj and c.obj.Parent then return c.obj,c.kind end
    local names=STAT_KEYS[key]
    local roots={LocalPlayer,STATS.container()}
    local char=LocalPlayer.Character if char then table.insert(roots,char) local tl=char:FindFirstChildOfClass("Tool") if tl then table.insert(roots,tl) end end
    for _,root in ipairs(roots) do
        for _,d in ipairs(root:GetDescendants()) do
            if d:IsA("ValueBase") then for _,nm in ipairs(names) do if U.lower(d.Name)==U.lower(nm) then STATS._cache[key]={obj=d,kind="value"} return d,"value" end end end
        end
    end
    for _,root in ipairs(roots) do for _,nm in ipairs(names) do if root:GetAttribute(nm)~=nil then STATS._cache[key]={obj=root,kind="attr:"..nm} return root,"attr:"..nm end end end
    return nil
end
function STATS.read(key) local o,k=STATS.find(key) if not o then return nil end if k=="value" then return o.Value else return o:GetAttribute(k:sub(6)) end end
function STATS.write(key,v) local o,k=STATS.find(key) if not o then return false,"não exposto no cliente" end local ok if k=="value" then ok=pcall(function() o.Value=v end) else ok=pcall(function() o:SetAttribute(k:sub(6),v) end) end return ok,o:GetFullName() end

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
LocalPlayer.CharacterAdded:Connect(function() task.wait(0.4) if CHAR.speed~=16 then CHAR.applySpeed() end if CHAR.jump~=50 then CHAR.applyJump() end STATS._cache={} end)

--==================================================================================================
-- helpers UI base
--==================================================================================================
local function corner(p,r) local c=Instance.new("UICorner") c.CornerRadius=r or CONFIG.theme.radius c.Parent=p return c end
local function stroke(p,col,thk,trn) local s=Instance.new("UIStroke") s.Color=col or CONFIG.theme.line s.Thickness=thk or 1 s.Transparency=trn or 0 s.Parent=p return s end
local function pad(p,a,b,c,d) local u=Instance.new("UIPadding") u.PaddingTop=UDim.new(0,a or 0) u.PaddingRight=UDim.new(0,b or a or 0) u.PaddingBottom=UDim.new(0,c or a or 0) u.PaddingLeft=UDim.new(0,d or b or a or 0) u.Parent=p return u end

--==================================================================================================
-- DRAG ÚNICO
--==================================================================================================
local DRAG = {handler=nil}
UserInputService.InputChanged:Connect(function(input)
    if DRAG.handler and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
        DRAG.handler(input.Position)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then DRAG.handler=nil end
end)

--==================================================================================================
-- POLL ÚNICO
--==================================================================================================
local POLL = {items={}}
function POLL.add(label,getter,host) table.insert(POLL.items,{label=label,get=getter,host=host}) end
task.spawn(function()
    while true do
        for i=#POLL.items,1,-1 do
            local it=POLL.items[i]
            if not it.label.Parent then table.remove(POLL.items,i)
            elseif (not it.host) or it.host.Visible then
                local ok,v=pcall(it.get) if ok and v~=nil then it.label.Text=tostring(v) end
            end
        end
        task.wait(1)
    end
end)

--==================================================================================================
-- NOTIFY
--==================================================================================================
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

--==================================================================================================
-- SAVE
--==================================================================================================
local SAVE = {}
function SAVE.load() U.makeFolder() local d=U.readJson(CONFIG.saveFile) if type(d)=="table" then STATE.flags=d.flags or {} STATE.favorites=d.favorites or {} STATE.overrides=d.overrides or {} STATE.activeTab=d.activeTab or "Main" end end
function SAVE.write() U.makeFolder() U.writeJson(CONFIG.saveFile,{flags=STATE.flags,favorites=STATE.favorites,overrides=STATE.overrides,activeTab=STATE.activeTab,_version=CONFIG.version}) end

--==================================================================================================
-- loop/stop
--==================================================================================================
local function _loop(name,delay,fn) if STATE.threads[name] then return end STATE.threads[name]=task.spawn(function() while STATE.flags[name] do local ok,err=pcall(fn) if not ok then table.insert(STATE.diag.log,{t=os.time(),msg=name..":"..tostring(err)}) end task.wait(U.jit(delay or 0.1)) end STATE.threads[name]=nil end) end
local function _stop(name) STATE.flags[name]=false STATE.threads[name]=nil end

--==================================================================================================
-- F — workers
--==================================================================================================
local F = {}
function F.listLeaderstats(key) local l=LocalPlayer:FindFirstChild("leaderstats") if not l then return nil end for _,s in ipairs(l:GetChildren()) do if U.lower(s.Name):find(U.lower(key)) then return s.Value end end return nil end
function F.equippedRodName() local c=LocalPlayer.Character if not c then return nil end for _,t in ipairs(c:GetChildren()) do if t:IsA("Tool") then return t.Name end end end
function F.autoShake()
    if not RESOLVER.missing("shakeRemote") then RESOLVER.fire("shakeRemote") end
    local gui=LocalPlayer:FindFirstChild("PlayerGui") if not gui then return end
    for _,d in ipairs(gui:GetDescendants()) do if (d:IsA("TextButton") or d:IsA("ImageButton")) and d.Visible then local nm=U.lower(d.Name) local tx=d:IsA("TextButton") and U.lower(d.Text) or "" if nm:find("shake") or tx:find("shake") then pcall(function() d.MouseButton1Click:Fire() end) end end end
end
function F.autoReel() if RESOLVER.missing("reelRemote") then return end RESOLVER.fire("reelRemote",true) end
function F.autoCast() if RESOLVER.missing("castRemote") then return end RESOLVER.fire("castRemote",STATE.flags["fish.castPower"] or 100) end
function F.perfectCast() if not RESOLVER.missing("perfectRemote") then RESOLVER.fire("perfectRemote") end end
function F.autoSell() if RESOLVER.missing("sellRemote") then return false end return RESOLVER.fire("sellRemote") end
function F.autoBuyBait(name) if RESOLVER.missing("buyBaitRemote") then return false,"buyBaitRemote unresolved" end name=name or STATE.flags["bait.select"] if not name or name=="" then return false,"no bait" end return RESOLVER.fire("buyBaitRemote",name) end
function F.equipItem(name)
    if not name or name=="" then return false,"no name" end
    local bp=LocalPlayer:FindFirstChild("Backpack")
    if bp then for _,tl in ipairs(bp:GetChildren()) do if tl:IsA("Tool") and U.lower(tl.Name)==U.lower(name) then local h=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") if h then h:EquipTool(tl) return true end end end end
    if RESOLVER.missing("equipRemote") then return false,"equipRemote unresolved" end
    return RESOLVER.fire("equipRemote",name)
end
function F.buyRod(name) if RESOLVER.missing("buyRodRemote") then return false,"buyRodRemote unresolved" end return RESOLVER.fire("buyRodRemote",name) end
function F.appraise() if RESOLVER.missing("appraiseRemote") then return false,"appraiseRemote unresolved" end return RESOLVER.fire("appraiseRemote") end
function F.useTotem(name)
    if RESOLVER.missing("useTotem") then local ok=F.equipItem(name) if ok then task.wait(0.4) local c=LocalPlayer.Character if c then local t=c:FindFirstChildOfClass("Tool") if t then pcall(function() t:Activate() end) return true end end end return false,"useTotem unresolved e sem tool" end
    return RESOLVER.fire("useTotem",name)
end
function F.claimAllQuests() if RESOLVER.missing("questClaim") then return end RESOLVER.fire("questClaim") for _,n in ipairs({"Quests","PlayerQuests","QuestList"}) do local f=LocalPlayer:FindFirstChild(n,true) if f then for _,q in ipairs(f:GetChildren()) do RESOLVER.fire("questClaim",q.Name) task.wait(0.05) end end end end
function F.tpTo(cf)
    local _,hrp=U.getChar(1) if not hrp then return false end
    local dest=typeof(cf)=="CFrame" and cf or CFrame.new(cf)
    if U.stealth() and STATE.flags["stealth.tpGuard"] then local d=(dest.Position-hrp.Position).Magnitude if d>400 then NOTIFY.push("stealth","TP bloqueado: "..math.floor(d).." studs","warn") return false,"tp-guard" end end
    hrp.CFrame=dest return true
end
function F.resolveTeleport(hint) local lh=U.lower(hint) for _,inst in ipairs(Workspace:GetDescendants()) do if (inst:IsA("BasePart") or inst:IsA("Model")) and U.lower(inst.Name):find(lh,1,true) then local p=inst:IsA("Model") and inst:GetPivot() or inst.CFrame return p+Vector3.new(0,4,0) end end return nil end
function F.scanWorldPoints() STATE.scannedTPs={} STATE.scannedNPCs={} for _,d in ipairs(CONTENT.teleports) do local cf=F.resolveTeleport(d.hint) if cf then STATE.scannedTPs[d.name]=cf end end for _,n in ipairs(CONTENT.npcs) do local cf=F.resolveTeleport(n.hint) if cf then STATE.scannedNPCs[n.name]=cf end end local a,b=0,0 for _ in pairs(STATE.scannedTPs) do a=a+1 end for _ in pairs(STATE.scannedNPCs) do b=b+1 end return a,b end
function F.scanRods() local names={} local root=ReplicatedStorage:FindFirstChild("Items") or ReplicatedStorage:FindFirstChild("Rods") or ReplicatedStorage for _,i in ipairs(root:GetDescendants()) do if (i:IsA("Tool") or i:IsA("Model") or i:IsA("Folder")) and U.lower(i.Name):find("rod") then names[i.Name]=true end end STATE.scannedRods={} for n in pairs(names) do table.insert(STATE.scannedRods,n) end for _,n in ipairs(CONTENT.rods) do if not names[n] then table.insert(STATE.scannedRods,n) end end table.sort(STATE.scannedRods) return #STATE.scannedRods end
function F.scanBaits() local names={} local root=ReplicatedStorage:FindFirstChild("Baits") or ReplicatedStorage:FindFirstChild("Items") or ReplicatedStorage for _,i in ipairs(root:GetDescendants()) do if (i:IsA("Tool") or i:IsA("Folder") or i:IsA("Configuration")) then local l=U.lower(i.Name) if l:find("bait") or l:find("worm") or l:find("larva") then names[i.Name]=true end end end STATE.scannedBaits={} for n in pairs(names) do table.insert(STATE.scannedBaits,n) end for _,n in ipairs(CONTENT.baits) do if not names[n] then table.insert(STATE.scannedBaits,n) end end table.sort(STATE.scannedBaits) return #STATE.scannedBaits end

-- REEL SOLVER com cache + cooldown
local REEL = {holding=false,_mg=nil,_bar=nil,_fish=nil,_lastFind=0}
function REEL.valid() return REEL._mg and REEL._mg.Parent and REEL._mg.Visible and REEL._bar and REEL._bar.Parent and REEL._fish and REEL._fish.Parent end
function REEL.find()
    if REEL.valid() then return REEL._mg,REEL._bar,REEL._fish end
    if os.clock()-REEL._lastFind<0.2 then return nil end
    REEL._lastFind=os.clock()
    REEL._mg,REEL._bar,REEL._fish=nil,nil,nil
    local gui=LocalPlayer:FindFirstChild("PlayerGui") if not gui then return nil end
    for _,d in ipairs(gui:GetDescendants()) do
        if (d:IsA("Frame") or d:IsA("CanvasGroup")) and d.Visible and d.AbsoluteSize.X>60 then
            local n=U.lower(d.Name)
            if n:find("reel") or n:find("minigame") or n:find("fishing") or n:find("shake") then
                local bar,fish
                for _,c in ipairs(d:GetDescendants()) do if (c:IsA("Frame") or c:IsA("ImageLabel")) then local cn=U.lower(c.Name) if (not bar) and (cn:find("playerbar") or cn:find("bar") or cn:find("slider") or cn:find("white")) then bar=c end if (not fish) and (cn:find("fish") or cn:find("indicator") or cn:find("marker") or cn:find("target")) then fish=c end end end
                if bar and fish then REEL._mg,REEL._bar,REEL._fish=d,bar,fish return d,bar,fish end
            end
        end
    end
    return nil
end
function REEL.setHold(down) if down==REEL.holding then return end REEL.holding=down pcall(function() VirtualInputManager:SendMouseButtonEvent(math.floor(Workspace.CurrentCamera.ViewportSize.X/2),math.floor(Workspace.CurrentCamera.ViewportSize.Y/2),0,down,game,0) end) end
function REEL.step()
    local mg,bar,fish=REEL.find()
    if not mg then if REEL.holding then REEL.setHold(false) end if not RESOLVER.missing("reelRemote") then RESOLVER.fire("reelRemote",true) end return false end
    local bc=bar.AbsolutePosition.X+bar.AbsoluteSize.X/2
    local fc=fish.AbsolutePosition.X+fish.AbsoluteSize.X/2
    REEL.setHold(fc>bc)
    return true
end

-- SMART FARM (humanizado)
function F.smartFarmTick()
    if STATE.flags["rod.autoEquipBest"] and not F.equippedRodName() then F.equipItem(STATE.flags["rod.name"] or "") task.wait(U.jit(0.3)) end
    F.autoCast() task.wait(U.jit(0.4))
    local t0=os.clock()
    while os.clock()-t0<4 and STATE.flags["farm.smart"] do F.autoShake() if REEL.find() then break end task.wait(U.jit(0.1)) end
    local t1=os.clock()
    while os.clock()-t1<8 and STATE.flags["farm.smart"] do
        if STATE.flags["fish.reelSolver"] then if not REEL.step() then break end else F.autoReel() if not REEL.find() then break end end
        task.wait(0.05)
    end
    REEL.setHold(false)
    STATE.bestiary.session=STATE.bestiary.session+1
    local every=STATE.flags["farm.sellEvery"] or 0
    if every>0 and STATE.bestiary.session%every==0 then F.autoSell() end
end
function F.readBestiary()
    local disc,pct=nil,nil
    for _,root in ipairs({LocalPlayer,STATS.container()}) do for _,d in ipairs(root:GetChildren()) do if d:IsA("ValueBase") then local n=U.lower(d.Name) if n:find("discovered") or n:find("bestiary") then disc=disc or d.Value end end end end
    STATE.bestiary.discovered=disc or STATE.bestiary.discovered
    return STATE.bestiary.discovered,STATE.bestiary.pct
end

--==================================================================================================
-- UI
--==================================================================================================
local UI = {root=nil,tabs={},searchBox=nil,statusBar=nil,diagDot=nil,content=nil}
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
    line(function() return U.stealth() and "stealth: ATIVO" or "stealth: off" end)
    local btnRow=Instance.new("Frame") btnRow.BackgroundTransparency=1 btnRow.Size=UDim2.new(1,0,0,46) btnRow.Parent=f
    local grid=Instance.new("UIGridLayout") grid.CellSize=UDim2.new(0.5,-2,0,20) grid.CellPadding=UDim2.new(0,4,0,4) grid.Parent=btnRow
    local function modBtn(label,tab) local b=Instance.new("TextButton") b.BackgroundColor3=t.bg3 b.AutoButtonColor=true b.Text=label b.Font=t.fontSemi b.TextSize=10 b.TextColor3=t.text b.Parent=btnRow corner(b,UDim.new(0,5)) b.MouseButton1Click:Connect(function() if STATE.window then STATE.window.Visible=true end UI.selectTab(tab) end) end
    modBtn("Farm","Farming") modBtn("Fishing","Fishing") modBtn("TP","Teleports") modBtn("Remotes","Remotes")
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

    local shadow=Instance.new("ImageLabel") shadow.BackgroundTransparency=1 shadow.Image="rbxassetid://5028857084" shadow.ImageColor3=Color3.new(0,0,0) shadow.ImageTransparency=0.5 shadow.ScaleType=Enum.ScaleType.Slice shadow.SliceCenter=Rect.new(24,24,276,276) shadow.Size=UDim2.new(1,48,1,48) shadow.Position=UDim2.new(0,-24,0,-24) shadow.ZIndex=0 shadow.Parent=win

    local top=Instance.new("Frame") top.BackgroundColor3=t.bg1 top.BorderSizePixel=0 top.Size=UDim2.new(1,0,0,46) top.Parent=win corner(top,UDim.new(0,14))
    local tm=Instance.new("Frame") tm.BackgroundColor3=t.bg1 tm.BorderSizePixel=0 tm.Size=UDim2.new(1,0,0,16) tm.Position=UDim2.new(0,0,1,-16) tm.Parent=top
    local brand=Instance.new("TextLabel") brand.BackgroundTransparency=1 brand.Position=UDim2.new(0,16,0,0) brand.Size=UDim2.new(0,220,1,0) brand.Font=t.fontBold brand.Text=CONFIG.name brand.TextSize=18 brand.TextColor3=t.text brand.TextXAlignment=Enum.TextXAlignment.Left brand.Parent=top
    local bgr=Instance.new("UIGradient") bgr.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,t.accent),ColorSequenceKeypoint.new(0.5,t.accent2),ColorSequenceKeypoint.new(1,t.accent3)}) bgr.Parent=brand
    local sub=Instance.new("TextLabel") sub.BackgroundTransparency=1 sub.Position=UDim2.new(0,136,0,0) sub.Size=UDim2.new(0,200,1,0) sub.Font=t.font sub.Text="// "..CONFIG.sub.."  v"..CONFIG.version sub.TextSize=11 sub.TextColor3=t.muted sub.TextXAlignment=Enum.TextXAlignment.Left sub.Parent=top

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
    local statusText=Instance.new("TextLabel") statusText.BackgroundTransparency=1 statusText.Size=UDim2.new(1,-20,1,0) statusText.Position=UDim2.new(0,10,0,0) statusText.Font=t.font statusText.TextSize=11 statusText.TextColor3=t.muted statusText.Text="idle." statusText.TextXAlignment=Enum.TextXAlignment.Left statusText.Parent=status UI.statusBar=statusText
    local dot=Instance.new("Frame") dot.BackgroundColor3=t.good dot.Size=UDim2.new(0,8,0,8) dot.Position=UDim2.new(1,-18,0.5,-4) dot.BorderSizePixel=0 dot.Parent=status corner(dot,UDim.new(1,0)) UI.diagDot=dot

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
    local t=CONFIG.theme
    local info=UI.tabs[name] if not info then return end
    if not info.built then UI.buildTab(name) info.built=true end
    for n,data in pairs(UI.tabs) do
        if n==name then data.frame.Visible=true data.label.TextColor3=t.text data.dot.BackgroundTransparency=0 TweenService:Create(data.button,TweenInfo.new(0.15),{BackgroundTransparency=0.4}):Play()
        else data.frame.Visible=false data.label.TextColor3=t.subtext data.dot.BackgroundTransparency=1 TweenService:Create(data.button,TweenInfo.new(0.15),{BackgroundTransparency=1}):Play() end
    end
    STATE.activeTab=name SAVE.write()
end
function UI.setStatus(txt,kind) if not UI.statusBar then return end UI.statusBar.Text=txt or "idle." local t=CONFIG.theme UI.statusBar.TextColor3=(kind=="good" and t.good) or (kind=="bad" and t.bad) or (kind=="warn" and t.warn) or t.muted end
function UI.setDiag(kind) if not UI.diagDot then return end local t=CONFIG.theme UI.diagDot.BackgroundColor3=(kind=="bad" and t.bad) or (kind=="warn" and t.warn) or t.good end
function UI.applySearch() local q=STATE.search for id,info in pairs(STATE.featureIndex) do if info.control and info.control.Parent then if q=="" then info.control.Visible=true else info.control.Visible=string.find(U.lower(info.title),q,1,true)~=nil end end end end

--==================================================================================================
-- COMPONENTS
--==================================================================================================
local COMP = {}
local function _section(parent,title) local t=CONFIG.theme local h=Instance.new("Frame") h.BackgroundTransparency=1 h.Size=UDim2.new(1,0,0,28) h.Parent=parent local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Size=UDim2.new(1,0,1,0) l.Font=t.fontBold l.Text=string.upper(title) l.TextSize=12 l.TextColor3=t.accent2 l.TextXAlignment=Enum.TextXAlignment.Left l.Parent=h local u=Instance.new("Frame") u.BackgroundColor3=t.line u.BorderSizePixel=0 u.Size=UDim2.new(1,0,0,1) u.Position=UDim2.new(0,0,1,-1) u.BackgroundTransparency=0.5 u.Parent=h return h end
local function _row(parent,title,desc) local t=CONFIG.theme local row=Instance.new("Frame") row.BackgroundColor3=t.bg2 row.BorderSizePixel=0 row.Size=UDim2.new(1,0,0,46) row.Parent=parent corner(row,UDim.new(0,8)) stroke(row,t.line,1,0.5) local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Position=UDim2.new(0,12,0,6) l.Size=UDim2.new(1,-170,0,16) l.Font=t.fontSemi l.Text=title l.TextSize=13 l.TextColor3=t.text l.TextXAlignment=Enum.TextXAlignment.Left l.Parent=row if desc then row.Size=UDim2.new(1,0,0,56) local d=Instance.new("TextLabel") d.BackgroundTransparency=1 d.Position=UDim2.new(0,12,0,24) d.Size=UDim2.new(1,-170,0,28) d.Font=t.font d.Text=desc d.TextSize=11 d.TextColor3=t.muted d.TextXAlignment=Enum.TextXAlignment.Left d.TextYAlignment=Enum.TextYAlignment.Top d.TextWrapped=true d.Parent=row end local star=Instance.new("TextButton") star.BackgroundTransparency=1 star.Size=UDim2.new(0,22,0,22) star.Position=UDim2.new(1,-30,0,4) star.Font=t.fontBold star.Text="☆" star.TextSize=16 star.TextColor3=t.muted star.AutoButtonColor=false star.Parent=row return row,star end
local function _fav(id,star) local t=CONFIG.theme local function ap() if STATE.favorites[id] then star.Text="★" star.TextColor3=t.warn else star.Text="☆" star.TextColor3=t.muted end end ap() star.MouseButton1Click:Connect(function() STATE.favorites[id]=not STATE.favorites[id] or nil ap() SAVE.write() end) end
function COMP.section(p,t) return _section(p,t) end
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
function COMP.dropdown(parent,id,title,desc,options,default,onChange)
    local t=CONFIG.theme local row,star=_row(parent,title,desc)
    local dd=Instance.new("TextButton") dd.Size=UDim2.new(0,150,0,26) dd.Position=UDim2.new(1,-188,0,10) dd.BackgroundColor3=t.bg3 dd.AutoButtonColor=false dd.Text="" dd.Parent=row corner(dd,UDim.new(0,6)) stroke(dd,t.line,1,0.3)
    local txt=Instance.new("TextLabel") txt.BackgroundTransparency=1 txt.Size=UDim2.new(1,-20,1,0) txt.Position=UDim2.new(0,8,0,0) txt.Font=t.fontSemi txt.TextSize=11 txt.TextColor3=t.text txt.TextXAlignment=Enum.TextXAlignment.Left txt.TextTruncate=Enum.TextTruncate.AtEnd txt.Parent=dd
    local arr=Instance.new("TextLabel") arr.BackgroundTransparency=1 arr.Size=UDim2.new(0,12,1,0) arr.Position=UDim2.new(1,-14,0,0) arr.Font=t.fontBold arr.Text="▼" arr.TextSize=9 arr.TextColor3=t.subtext arr.Parent=dd
    local pop=Instance.new("ScrollingFrame") pop.BackgroundColor3=t.bg3 pop.BorderSizePixel=0 pop.Position=UDim2.new(1,-188,0,38) pop.Size=UDim2.new(0,150,0,0) pop.ScrollBarThickness=2 pop.ScrollBarImageColor3=t.accent pop.CanvasSize=UDim2.new(0,0,0,0) pop.AutomaticCanvasSize=Enum.AutomaticSize.Y pop.Visible=false pop.ZIndex=5 pop.Parent=row corner(pop,UDim.new(0,6)) stroke(pop,t.line,1,0.3)
    local pll=Instance.new("UIListLayout") pll.Parent=pop
    local current
    local _opts=options or {}
    local _built=false
    local function choose(v,silent) current=v STATE.flags[id]=v txt.Text=tostring(v) if not silent and onChange then U.safe(onChange,v) end if not silent then SAVE.write() end end
    local function rebuild(opts) _opts=opts _built=true for _,ch in ipairs(pop:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end for _,opt in ipairs(opts) do local b=Instance.new("TextButton") b.BackgroundColor3=t.bg3 b.BorderSizePixel=0 b.AutoButtonColor=true b.Size=UDim2.new(1,0,0,22) b.Text=tostring(opt) b.Font=t.font b.TextSize=11 b.TextColor3=t.text b.ZIndex=6 b.Parent=pop b.MouseButton1Click:Connect(function() choose(opt) pop.Visible=false row.Size=UDim2.new(1,0,0,46) end) end end
    local initial=STATE.flags[id] or default or (options and options[1]) choose(initial,true) if onChange then task.spawn(function() U.safe(onChange,initial) end) end
    dd.MouseButton1Click:Connect(function()
        if not _built then rebuild(_opts) end
        pop.Visible=not pop.Visible
        local k=0 for _,ch in ipairs(pop:GetChildren()) do if ch:IsA("TextButton") then k=k+1 end end
        local h=math.min(200,k*22) pop.Size=UDim2.new(0,150,0,h)
        row.Size=pop.Visible and UDim2.new(1,0,0,46+h+6) or UDim2.new(1,0,0,46)
    end)
    STATE.featureIndex[id]={tab=parent.Name,title=title,control=row} _fav(id,star)
    return {set=choose,get=function() return current end,setOptions=function(opts) _opts=opts if _built then rebuild(opts) end end}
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
function TABS.Main(body)
    COMP.section(body,"status")
    COMP.info(body,"money",function() local v=F.listLeaderstats("money") or F.listLeaderstats("coin") or F.listLeaderstats("cash") return v and ("$"..U.comma(v)) or "—" end)
    COMP.info(body,"level",function() return F.listLeaderstats("level") or "—" end)
    COMP.info(body,"rod",function() return F.equippedRodName() or "—" end)
    COMP.info(body,"hora/weather",function() return string.format("%.1fh %s · %s",Lighting.ClockTime,U.isNightInGame() and "noite" or "dia",U.weatherGuess()) end)
    COMP.info(body,"catches",function() return STATE.bestiary.session end)
    COMP.info(body,"remotes ok",function() local r=0 for _ in pairs(STATE.diag.resolved) do r=r+1 end return r.."/"..#CONFIG.pathOrder end)
    COMP.section(body,"controle")
    COMP.toggle(body,"main.hud","Mostrar HUD","overlay compacto com botões de módulo",false,function(on) if STATE.hud then STATE.hud.Visible=on end end)
    COMP.button(body,"main.start","Start Smart Farm",nil,function() STATE.flags["farm.smart"]=true _loop("farm.smart",0.15,F.smartFarmTick) NOTIFY.push("farm","smart farm ligado","good") end)
    COMP.button(body,"main.stop","Stop All",nil,function() for k in pairs(STATE.threads) do STATE.flags[k]=false end REEL.setHold(false) NOTIFY.push("stop","tudo parado","warn") end)
    COMP.button(body,"main.remotes","Abrir Remote Browser","amarra os remotes na tela",function() UI.selectTab("Remotes") end)
end
function TABS.Teleports(body)
    COMP.section(body,"mundo")
    COMP.button(body,"tp.scan","Scan World",nil,function() local a,b=F.scanWorldPoints() NOTIFY.push("tp",a.." locs / "..b.." npcs",a+b>0 and "good" or "warn") UI.tabs.Teleports.built=false UI.buildTab("Teleports") end)
    COMP.section(body,"locations ("..#CONTENT.teleports..")")
    for _,d in ipairs(CONTENT.teleports) do COMP.button(body,"tp."..d.name,d.name,STATE.scannedTPs[d.name] and "resolvida" or "scan world",function() local c=STATE.scannedTPs[d.name] or F.resolveTeleport(d.hint) if c then STATE.scannedTPs[d.name]=c local ok,why=F.tpTo(c) NOTIFY.push("tp",ok and ("-> "..d.name) or tostring(why),ok and "good" or "warn") else NOTIFY.push("tp","sem match","warn") end end) end
    COMP.section(body,"npcs ("..#CONTENT.npcs..")")
    for _,n in ipairs(CONTENT.npcs) do COMP.button(body,"tp.npc."..n.name,n.name,STATE.scannedNPCs[n.name] and "resolvido" or "scan world",function() local c=STATE.scannedNPCs[n.name] or F.resolveTeleport(n.hint) if c then STATE.scannedNPCs[n.name]=c local ok,why=F.tpTo(c) NOTIFY.push("tp",ok and ("-> "..n.name) or tostring(why),ok and "good" or "warn") else NOTIFY.push("tp","sem match","warn") end end) end
    COMP.section(body,"coords fixas (wiki)")
    for name,pos in pairs(CONTENT.coords) do COMP.button(body,"tp.c."..name,name,string.format("(%.0f,%.0f,%.0f)",pos.X,pos.Y,pos.Z),function() local ok,why=F.tpTo(CFrame.new(pos)) NOTIFY.push("tp",ok and ("-> "..name) or tostring(why),ok and "good" or "warn") end) end
    COMP.section(body,"custom")
    COMP.textbox(body,"tp.custom","Nome",nil,"ex: Appraiser",nil)
    COMP.button(body,"tp.customGo","Teleport Match",nil,function() local q=STATE.flags["tp.custom"] or "" if q=="" then return end local c=F.resolveTeleport(q) if c then local ok,why=F.tpTo(c) NOTIFY.push("tp",ok and ("-> "..q) or tostring(why),ok and "good" or "warn") else NOTIFY.push("tp","sem match","warn") end end)
    COMP.label(body,"Stealth ligado bloqueia TP > 400 studs (desliga na aba Stealth pra TP livre).")
end
function TABS.Fishing(body)
    COMP.section(body,"automação")
    COMP.toggle(body,"fish.autoCast","Auto Cast",nil,false,function(on) if on then _loop("fish.autoCast",STATE.flags["fish.castDelay"] or 1.2,F.autoCast) else _stop("fish.autoCast") end end)
    COMP.slider(body,"fish.castDelay","Cast delay (s)",nil,0.1,5,1.2,0.1,nil)
    COMP.slider(body,"fish.castPower","Cast power",nil,0,100,100,1,nil)
    COMP.toggle(body,"fish.autoShake","Auto Shake",nil,false,function(on) if on then _loop("fish.autoShake",0.08,F.autoShake) else _stop("fish.autoShake") end end)
    COMP.toggle(body,"fish.autoReel","Auto Reel",nil,false,function(on) if on then _loop("fish.autoReel",0.2,F.autoReel) else _stop("fish.autoReel") end end)
    COMP.toggle(body,"fish.perfect","Perfect Catch",nil,false,function(on) if on then _loop("fish.perfect",0.3,F.perfectCast) else _stop("fish.perfect") end end)
    COMP.section(body,"reel solver (progress por pesca real)")
    COMP.label(body,"Alinha a barra do player com o peixe no cliente. O minigame roda no cliente, então isso acelera catch de verdade.")
    COMP.toggle(body,"fish.reelSolver","Reel Solver",nil,false,function(on) if on then _loop("fish.reelSolver.loop",0.03,function() if STATE.flags["fish.reelSolver"] then REEL.step() else REEL.setHold(false) end end) else _stop("fish.reelSolver.loop") REEL.setHold(false) end end)
    COMP.button(body,"fish.detect","Detectar Minigame",nil,function() local mg=REEL.find() NOTIFY.push("solver",mg and ("achou: "..mg.Name) or "nenhum visível — pesque e teste",mg and "good" or "warn") end)
    COMP.section(body,"venda")
    COMP.toggle(body,"fish.autoSell","Auto Sell",nil,false,function(on) if on then _loop("fish.autoSell",STATE.flags["fish.sellDelay"] or 30,F.autoSell) else _stop("fish.autoSell") end end)
    COMP.slider(body,"fish.sellDelay","Sell interval (s)",nil,5,300,30,5,nil)
    COMP.button(body,"fish.sellNow","Sell Now",nil,function() local ok=not RESOLVER.missing("sellRemote") F.autoSell() NOTIFY.push("sell",ok and "disparado" or "unresolved — amarra em Remotes",ok and "good" or "warn") end)
end
function TABS.Farming(body)
    COMP.section(body,"smart farm")
    COMP.dropdown(body,"farm.goal","Goal",nil,{"money","xp","fish","bestiary"},"money",nil)
    COMP.toggle(body,"farm.smart","Smart Farm","equipa→cast→shake→reel→vende",false,function(on) if on then _loop("farm.smart",0.15,F.smartFarmTick) else _stop("farm.smart") REEL.setHold(false) end end)
    COMP.slider(body,"farm.sellEvery","Vender a cada N catches",nil,0,100,10,1,nil)
    COMP.section(body,"atalhos")
    COMP.toggle(body,"farm.money","Auto Farm Money",nil,false,function(on) if on then STATE.flags["farm.goal"]="money" STATE.flags["farm.smart"]=true if (STATE.flags["farm.sellEvery"] or 0)<=0 then STATE.flags["farm.sellEvery"]=10 end _loop("farm.smart",0.15,F.smartFarmTick) NOTIFY.push("farm","money ligado","good") else STATE.flags["farm.smart"]=false end end)
    COMP.toggle(body,"farm.xp","Auto Farm XP","prioriza perfect catches",false,function(on) if on then STATE.flags["farm.goal"]="xp" STATE.flags["fish.perfect"]=true STATE.flags["farm.smart"]=true _loop("fish.perfect",0.3,F.perfectCast) _loop("farm.smart",0.15,F.smartFarmTick) NOTIFY.push("farm","xp ligado","good") else STATE.flags["farm.smart"]=false STATE.flags["fish.perfect"]=false end end)
    COMP.section(body,"info xp (wiki)")
    COMP.label(body,"XP p/ próximo = 190 × nível. Máx 2000. Perfect +50%. Clever ×2.25. Double XP ×2.")
end
function TABS.Luck(body)
    COMP.section(body,"como luck funciona de verdade")
    COMP.label(body,"Luck é SERVER-SIDE no Fisch. Não existe número no cliente pra 'setar' — o que muda luck de verdade é rod + enchant + bait + weather + Merlin. Alavancas reais abaixo.")
    COMP.section(body,"rod de luck")
    COMP.dropdown(body,"luck.rod","Luck Rod",nil,CONTENT.luckRods,CONTENT.luckRods[1],nil)
    COMP.button(body,"luck.equipRod","Equipar Luck Rod",nil,function() local n=(STATE.flags["luck.rod"] or ""):gsub("%s*%(.-%)","") local ok=F.equipItem(n) NOTIFY.push("luck",ok and ("equipada: "..n) or "não achei no backpack/equip",ok and "good" or "warn") end)
    COMP.section(body,"weather de luck (via totem)")
    COMP.label(body,"Frost Moon 9× · Rainbow 8× · Aurora 7× · Raging Squall 4× · Tropical Squall 2×.")
    for _,wn in ipairs({"Frost Moon","Rainbow","Aurora","Raging Squall","Tropical Squall"}) do
        COMP.button(body,"luck.w."..wn,"Totem: "..wn,nil,function() local ok,err=F.useTotem(wn) NOTIFY.push("luck",ok and ("usou "..wn) or tostring(err),ok and "good" or "warn") end)
    end
    COMP.section(body,"enchants de luck")
    for _,e in ipairs(CONTENT.luckEnchants) do COMP.label(body,"• "..e) end
    COMP.button(body,"luck.gotoEnch","Abrir Enchantments",nil,function() UI.selectTab("Enchantments") end)
    COMP.section(body,"baits de luck")
    for _,b in ipairs(CONTENT.luckBaits) do COMP.label(body,"• "..b) end
    COMP.section(body,"valor no cliente")
    if STATS.find("luck") then
        COMP.info(body,"Luck atual (cliente)",function() local v=STATS.read("luck") return v~=nil and tostring(v) or "—" end)
        COMP.slider(body,"luck.setVal","Valor",nil,0,10000,1000,1,nil)
        COMP.button(body,"luck.set","Escrever Luck (cliente)","server pode recalcular",function() local ok,w=STATS.write("luck",STATE.flags["luck.setVal"] or 1000) NOTIFY.push("luck",ok and ("escrito em "..w) or tostring(w),ok and "warn" or "bad") end)
    else
        COMP.label(body,"Luck não é exposto no cliente neste build — por isso não há o que setar aqui. Usa as alavancas acima. Se um dump mostrar um valor exposto, eu ligo o setter.")
    end
    COMP.section(body,"detalhes (wiki/comunidade)")
    for _,s in ipairs(CONTENT.luckInfo) do COMP.label(body,"• "..s) end
end
function TABS.Stats(body)
    COMP.section(body,"stats do cliente")
    local keys={{k="progress",l="Progress Speed",def=500,mx=10000},{k="trueprog",l="True Progress",def=100,mx=5000},{k="xp",l="XP",def=0,mx=1,read=true},{k="resilience",l="Resilience",def=100,mx=10000},{k="control",l="Control",def=70,mx=100}}
    local anyFound=false
    for _,e in ipairs(keys) do if STATS.find(e.k) then anyFound=true break end end
    if not anyFound then
        COMP.label(body,"Nenhum stat exposto no cliente neste build. Progress / True Progress / XP / Resilience / Control são server-authoritative no Fisch — não há valor client pra ler ou setar. O que acelera pesca DE VERDADE é o Reel Solver (aba Fishing).")
    else
        COMP.label(body,"Estes existem no teu cliente. Setters escrevem local; o server pode recalcular. Reel Solver (Fishing) é o ganho real.")
        for _,e in ipairs(keys) do
            if STATS.find(e.k) then
                COMP.info(body,e.l,function() local v=STATS.read(e.k) return v~=nil and tostring(v) or "—" end)
                if not e.read then
                    COMP.slider(body,"stat.v."..e.k,e.l,nil,0,e.mx,e.def,1,nil)
                    COMP.button(body,"stat.a."..e.k,"Escrever "..e.l,"cliente — server pode ignorar",function() local ok,w=STATS.write(e.k,STATE.flags["stat.v."..e.k] or e.def) NOTIFY.push("stat",ok and (e.l.."="..(STATE.flags["stat.v."..e.k] or e.def)) or tostring(w),ok and "warn" or "bad") end)
                end
            end
        end
    end
    COMP.section(body,"fórmulas (wiki)")
    for _,s in ipairs(CONTENT.progressInfo) do COMP.label(body,"• "..s) end
end
function TABS.Quests(body)
    COMP.section(body,"quests")
    COMP.button(body,"quest.list","Listar Quests",nil,function() local out={} for _,n in ipairs({"Quests","PlayerQuests","QuestList"}) do local f=LocalPlayer:FindFirstChild(n,true) if f then for _,q in ipairs(f:GetChildren()) do table.insert(out,q.Name) end end end NOTIFY.push("quests",#out==0 and "nenhuma" or (#out.." quests"),#out>0 and "good" or "warn") end)
    COMP.button(body,"quest.all","Complete All Missions",nil,function() F.claimAllQuests() NOTIFY.push("quests","claim disparado","good") end)
    COMP.toggle(body,"quest.auto","Auto Claim",nil,false,function(on) if on then _loop("quest.auto",15,F.claimAllQuests) else _stop("quest.auto") end end)
end
function TABS.Hunts(body)
    COMP.section(body,"hunts")
    COMP.button(body,"hunt.list","Listar Hunts",nil,function() local out={} for _,n in ipairs({"Hunts","Hunt","ActiveHunts"}) do local f=LocalPlayer:FindFirstChild(n,true) if f then for _,q in ipairs(f:GetChildren()) do table.insert(out,q.Name) end end end NOTIFY.push("hunts",#out==0 and "nenhum" or (#out.." hunts"),#out>0 and "good" or "warn") end)
    COMP.section(body,"conhecidos (wiki)")
    for _,h in ipairs({"Shark Hunt","Apex Shark Hunt","Permafrost Hydra","Skolopendra","Megalodon Hunt"}) do COMP.label(body,"• "..h) end
end
function TABS.Events(body)
    COMP.section(body,"eventos")
    COMP.toggle(body,"event.autoPlace","Auto Place Event",nil,false,function(on) if on then _loop("event.autoPlace",2,function() for _,i in ipairs(ReplicatedStorage:GetDescendants()) do if (i:IsA("RemoteEvent") or i:IsA("RemoteFunction")) and U.lower(i.Name):find("event") and U.lower(i.Name):find("place") then pcall(function() if i:IsA("RemoteEvent") then i:FireServer() else i:InvokeServer() end end) return end end end) else _stop("event.autoPlace") end end)
    COMP.section(body,"durações ("..#CONTENT.eventDurations..")")
    for _,e in ipairs(CONTENT.eventDurations) do local tt=e.dur<0 and "∞" or (e.dur>=60 and (math.floor(e.dur/60).."m") or (e.dur.."s")) COMP.label(body,string.format("• %-20s %s (%s)",e.name,tt,e.note or "")) end
end
function TABS.Baits(body)
    COMP.section(body,"bait")
    local list=STATE.scannedBaits and #STATE.scannedBaits>0 and STATE.scannedBaits or CONTENT.baits
    local dd=COMP.dropdown(body,"bait.select","Bait",nil,list,list[1],nil)
    COMP.button(body,"bait.scan","Scan Baits",nil,function() local n=F.scanBaits() dd.setOptions(STATE.scannedBaits) NOTIFY.push("baits",n.." achados",n>0 and "good" or "warn") end)
    COMP.toggle(body,"bait.autoBuy","Auto Buy Bait",nil,false,function(on) if on then _loop("bait.autoBuy",10,function() F.autoBuyBait() end) else _stop("bait.autoBuy") end end)
    COMP.button(body,"bait.buy","Buy Now",nil,function() local ok,err=F.autoBuyBait() NOTIFY.push("bait",ok and "disparado" or tostring(err),ok and "good" or "warn") end)
end
function TABS.Rods(body)
    COMP.section(body,"rod")
    local list=STATE.scannedRods and #STATE.scannedRods>0 and STATE.scannedRods or CONTENT.rods
    local dd=COMP.dropdown(body,"rod.name","Rod",nil,list,list[1],nil)
    COMP.button(body,"rod.scan","Scan Rods",nil,function() local n=F.scanRods() dd.setOptions(STATE.scannedRods) NOTIFY.push("rods",n.." achadas",n>0 and "good" or "warn") end)
    COMP.button(body,"rod.equip","Equip Rod",nil,function() local ok,err=F.equipItem(STATE.flags["rod.name"] or "") NOTIFY.push("rod",ok and "equipada" or tostring(err),ok and "good" or "warn") end)
    COMP.button(body,"rod.buy","Buy Rod",nil,function() local ok,err=F.buyRod(STATE.flags["rod.name"] or "") NOTIFY.push("rod",ok and "disparado" or tostring(err),ok and "good" or "warn") end)
    COMP.toggle(body,"rod.autoEquipBest","Auto-equip no respawn",nil,false,function(on) if on then STATE.connections["rod.ae"]=LocalPlayer.CharacterAdded:Connect(function() task.wait(1) if STATE.flags["rod.autoEquipBest"] then F.equipItem(STATE.flags["rod.name"] or "") end end) else if STATE.connections["rod.ae"] then STATE.connections["rod.ae"]:Disconnect() STATE.connections["rod.ae"]=nil end end end)
    COMP.section(body,"stats da rod")
    local function ra(a) return function() local c=LocalPlayer.Character if c then local tl=c:FindFirstChildOfClass("Tool") if tl then for _,k in ipairs(a) do local v=tl:GetAttribute(k) if v~=nil then return v end end end end return "—" end end
    COMP.info(body,"Lure Speed",ra({"LureSpeed","Lure"})) COMP.info(body,"Luck",ra({"Luck"})) COMP.info(body,"Control",ra({"Control"})) COMP.info(body,"Resilience",ra({"Resilience"}))
end
function TABS.Bestiary(body)
    COMP.section(body,"bestiário")
    COMP.info(body,"discovered",function() F.readBestiary() return STATE.bestiary.discovered end)
    COMP.button(body,"bes.scan","Scan Bestiary",nil,function() F.readBestiary() NOTIFY.push("bestiary","disc "..tostring(STATE.bestiary.discovered),"good") end)
    COMP.toggle(body,"bes.auto","Auto Complete Bestiary","pesca variado; pula location quando trava",false,function(on) if on then STATE.flags["farm.smart"]=true _loop("farm.smart",0.15,F.smartFarmTick) _loop("bes.auto",20,function() local b=STATE.bestiary.discovered task.wait(18) if STATE.bestiary.discovered<=b then local names={} for n in pairs(STATE.scannedTPs) do table.insert(names,n) end if #names==0 then F.scanWorldPoints() for n in pairs(STATE.scannedTPs) do table.insert(names,n) end end if #names>0 then local p=names[math.random(1,#names)] F.tpTo(STATE.scannedTPs[p]) UI.setStatus("bestiary: pulei pra "..p,"warn") end end end) NOTIFY.push("bestiary","auto ligado","good") else STATE.flags["farm.smart"]=false _stop("bes.auto") end end)
    COMP.section(body,"tiers (19)")
    for _,tr in ipairs(CONTENT.fishTiers) do COMP.label(body,"• "..tr) end
end
function TABS.Enchantments(body)
    COMP.section(body,"take enchantment")
    local all={} for _,g in ipairs({CONTENT.enchants.regular,CONTENT.enchants.exalted,CONTENT.enchants.cosmic,CONTENT.enchants.twisted,CONTENT.enchants.sovereign}) do for _,n in ipairs(g) do table.insert(all,n) end end
    COMP.dropdown(body,"ench.target","Enchant",nil,all,all[1],nil)
    COMP.slider(body,"ench.max","Max tentativas",nil,0,1000,100,1,nil)
    COMP.toggle(body,"ench.night","Travar fora da noite","altar só à noite",true,nil)
    COMP.toggle(body,"ench.run","Running",nil,false,function(on) if on then local tries=0 local tg=U.lower(STATE.flags["ench.target"] or "") local mx=STATE.flags["ench.max"] or 100 _loop("ench.run",1.2,function() if STATE.flags["ench.night"] and not U.isNightInGame() then UI.setStatus("enchant: esperando noite","warn") return end if RESOLVER.missing("appraiseRemote") then STATE.flags["ench.run"]=false UI.setStatus("appraiseRemote unresolved — amarra em Remotes","warn") return end F.appraise() tries=tries+1 UI.setStatus("enchant: "..tries.." tentativas","warn") local c=LocalPlayer.Character if c then for _,tl in ipairs(c:GetChildren()) do if tl:IsA("Tool") then for _,a in ipairs({"Enchantment","Enchant"}) do local e=tl:GetAttribute(a) if e and tg~="" and U.lower(tostring(e)):find(tg,1,true) then STATE.flags["ench.run"]=false NOTIFY.push("enchant","hit após "..tries,"good") return end end end end end if mx>0 and tries>=mx then STATE.flags["ench.run"]=false NOTIFY.push("enchant","parou no max","warn") end end) else _stop("ench.run") end end)
    COMP.section(body,"take fish")
    COMP.textbox(body,"fish.target","Peixe",nil,"ex: Great White",nil)
    COMP.toggle(body,"fish.takeFish","Take Fish (loop)",nil,false,function(on) if on then local tries=0 local tg=U.lower(STATE.flags["fish.target"] or "") for _,i in ipairs(ReplicatedStorage:GetDescendants()) do if i:IsA("RemoteEvent") and U.lower(i.Name):find("catch") then STATE.connections["tf."..i.Name]=i.OnClientEvent:Connect(function(...) for _,a in ipairs({...}) do if type(a)=="string" and U.lower(a):find(tg,1,true) then STATE.flags["fish.takeFish"]=false NOTIFY.push("take fish","caught "..a,"good") end end end) end end STATE.flags["farm.smart"]=true _loop("farm.smart",0.15,F.smartFarmTick) _loop("fish.takeFish",0.6,function() tries=tries+1 UI.setStatus("take fish: "..tries.." casts","warn") end) else _stop("fish.takeFish") STATE.flags["farm.smart"]=false for name,c in pairs(STATE.connections) do if name:find("tf%.") then pcall(function() c:Disconnect() end) STATE.connections[name]=nil end end end end)
end
function TABS.Mutations(body)
    COMP.section(body,"auto appraiser")
    local names={} for _,m in ipairs(CONTENT.mutations) do table.insert(names,m.name) end
    COMP.dropdown(body,"mut.target","Mutation",nil,names,names[1],nil)
    COMP.toggle(body,"mut.run","Auto Appraiser",nil,false,function(on) if on then local tries=0 _loop("mut.run",1.0,function() if RESOLVER.missing("appraiseRemote") then STATE.flags["mut.run"]=false UI.setStatus("appraiseRemote unresolved — amarra em Remotes","warn") return end F.appraise() tries=tries+1 UI.setStatus("mutation: "..tries.." tentativas","warn") local tg=U.lower(STATE.flags["mut.target"] or "") local c=LocalPlayer.Character if c then for _,tl in ipairs(c:GetChildren()) do if tl:IsA("Tool") then for _,a in ipairs({"Mutation","Variant"}) do local m=tl:GetAttribute(a) if m and tg~="" and U.lower(tostring(m)):find(tg,1,true) then STATE.flags["mut.run"]=false NOTIFY.push("mutation","hit: "..tostring(m),"good") return end end end end end end) else _stop("mut.run") end end)
    COMP.section(body,"multiplicadores (wiki)")
    for _,m in ipairs(CONTENT.mutations) do COMP.label(body,string.format("• %-14s ×%s",m.name,tostring(m.mult))) end
    COMP.section(body,"appraisal (wiki)")
    COMP.label(body,"Taxa = 30% do preço (22.5% c/ Appraiser's Luck). Shiny/Sparkling não saem. Mutation Surge +15%.")
end
function TABS.Totems(body)
    COMP.section(body,"uso")
    local all={} for _,tt in ipairs(CONTENT.totems) do table.insert(all,tt.name) end
    COMP.dropdown(body,"totem.select","Totem",nil,all,all[1],nil)
    COMP.button(body,"totem.use","Use Totem",nil,function() local name=STATE.flags["totem.select"] or "" for _,tt in ipairs(CONTENT.totems) do if tt.name==name and tt.warn then NOTIFY.push("totem","aviso: "..tt.warn,"warn") end end local ok,err=F.useTotem(name) NOTIFY.push("totem",ok and ("usou "..name) or tostring(err),ok and "good" or "warn") end)
    for _,cc in ipairs({{k="weather",t="weather"},{k="event",t="event"},{k="limited",t="limited"}}) do
        COMP.section(body,cc.t)
        for _,tt in ipairs(CONTENT.totems) do if tt.cat==cc.k then local desc=(tt.price and ("$"..U.comma(tt.price)) or "").." "..(tt.src or "") if tt.warn then desc=desc.." [!] "..tt.warn end COMP.button(body,"totem."..cc.k.."."..tt.name,tt.name,desc,function() if tt.warn then NOTIFY.push("totem","aviso: "..tt.warn,"warn") end F.useTotem(tt.name) NOTIFY.push("totem","usou "..tt.name,"good") end) end end
    end
    COMP.label(body,"Totem não triggará weather/event já ativo (fail silencioso). Consome o item.")
end
function TABS.Inventory(body)
    COMP.section(body,"inventário")
    COMP.button(body,"inv.list","Listar",nil,function() local out={} if LocalPlayer:FindFirstChild("Backpack") then for _,t in ipairs(LocalPlayer.Backpack:GetChildren()) do table.insert(out,t.Name) end end NOTIFY.push("inventory",#out.." no backpack",#out>0 and "good" or "warn") end)
    COMP.button(body,"inv.fav","Favoritar peixes",nil,function() local n=0 for _,f in ipairs(LocalPlayer:GetDescendants()) do if f:IsA("ValueBase") and f.Parent and U.lower(f.Parent.Name):find("fish") then pcall(function() f:SetAttribute("Favorited",true) end) n=n+1 end end NOTIFY.push("inventory",n.." marcados",n>0 and "good" or "warn") end)
end
function TABS.Player(body)
    COMP.section(body,"movimento")
    COMP.slider(body,"player.speed","WalkSpeed",nil,8,250,16,1,function(v) CHAR.speed=v CHAR.applySpeed() end)
    COMP.slider(body,"player.jump","JumpPower",nil,30,400,50,1,function(v) CHAR.jump=v CHAR.applyJump() end)
    COMP.toggle(body,"player.infjump","Infinite Jump",nil,false,function(on) if on then CHAR.startInfJump() else CHAR.stopInfJump() end end)
    COMP.toggle(body,"player.noclip","Noclip",nil,false,function(on) if on then CHAR.startNoclip() else CHAR.stopNoclip() end end)
    COMP.toggle(body,"player.wow","Walk on Water",nil,false,function(on) if on then CHAR.startWOW() else CHAR.stopWOW() end end)
    COMP.toggle(body,"player.afk","Anti-AFK",nil,false,function(on) if on then CHAR.startAFK() else CHAR.stopAFK() end end)
    COMP.label(body,"Stealth ligado clampa speed<=32 e jump<=90 (desliga na aba Stealth pra valores livres).")
    COMP.section(body,"utilidade")
    COMP.button(body,"player.respawn","Respawn",nil,function() local _,_,h=U.getChar(0.5) if h then h.Health=0 end end)
    COMP.button(body,"player.rejoin","Rejoin",nil,function() TeleportService:Teleport(game.PlaceId,LocalPlayer) end)
end
function TABS.Stealth(body)
    COMP.section(body,"comportamento (reduz flags, NÃO é bypass)")
    COMP.label(body,"Deixa teu comportamento parecer humano: timing com jitter, speed/jump clampados, TP longo bloqueado, taxa de fire limitada. NÃO engana Byfron/Hyperion e NÃO garante no-ban. Alt continua sendo o escudo real.")
    COMP.toggle(body,"stealth.on","Stealth ligado","liga a camada toda",false,function() CHAR.applySpeed() CHAR.applyJump() NOTIFY.push("stealth",U.stealth() and "ligado" or "desligado",U.stealth() and "good" or "warn") end)
    COMP.toggle(body,"stealth.jitter","Timing Jitter","±15% em todos os loops",true,nil)
    COMP.toggle(body,"stealth.clampMove","Clamp Movimento","speed<=32, jump<=90",true,function() CHAR.applySpeed() CHAR.applyJump() end)
    COMP.toggle(body,"stealth.tpGuard","Bloquear TP impossível",">400 studs vira no-op",true,nil)
    COMP.toggle(body,"stealth.safe","Fire Rate Limit","intervalo mínimo entre remotes",true,nil)
    COMP.slider(body,"stealth.fireMin","Intervalo mín fire (s)",nil,0.05,1.0,0.15,0.05,nil)
    COMP.section(body,"status")
    COMP.info(body,"stealth",function() return U.stealth() and "ATIVO" or "off" end)
    COMP.info(body,"clamp / jitter / tp / rate",function() local function b(k) return STATE.flags[k] and "on" or "off" end return b("stealth.clampMove").." · "..b("stealth.jitter").." · "..b("stealth.tpGuard").." · "..b("stealth.safe") end)
end
function TABS.Remotes(body)
    COMP.section(body,"amarrar remotes (sem dump)")
    COMP.label(body,"Pra cada função do hub, escolha no dropdown qual remote vivo é o certo. Você lê o nome na tela e amarra no dedo — a escolha salva e o resolver passa a usar ela. '(auto)' deixa o auto-score decidir.")
    COMP.button(body,"rem.rescan","Rescan remotes vivos",nil,function() RESOLVER.scan() UI.tabs.Remotes.built=false UI.buildTab("Remotes") NOTIFY.push("remotes",#RESOLVER.allRemotes().." remotes vivos","good") end)
    COMP.info(body,"remotes vivos / amarrados",function() local r=0 for _ in pairs(STATE.diag.resolved) do r=r+1 end return #RESOLVER.allRemotes().." vivos · "..r.."/"..#CONFIG.pathOrder.." ok" end)

    local all=RESOLVER.allRemotes()
    local opts={"(auto)"}
    for _,inst in ipairs(all) do table.insert(opts,inst:GetFullName()) end

    COMP.section(body,"funções -> remote")
    for _,key in ipairs(CONFIG.pathOrder) do
        local cur=RESOLVER.currentPath(key)
        local desc = cur and ("atual: "..cur) or "não resolvido"
        local initial = STATE.overrides[key] or "(auto)"
        STATE.flags["rem.sel."..key]=initial
        COMP.dropdown(body,"rem.sel."..key,key,desc,opts,initial,function(v)
            RESOLVER.bindManual(key,v)
            local p=RESOLVER.currentPath(key)
            NOTIFY.push("remote",key.." -> "..(p or "não resolvido"),p and "good" or "warn")
            UI.tabs.Remotes.built=false UI.buildTab("Remotes")
        end)
    end

    COMP.section(body,"todos os remotes vivos ("..#all..")")
    COMP.label(body,"Lista completa do que existe vivo no teu cliente agora. Use os nomes daqui pra saber o que escolher acima.")
    if #all==0 then
        COMP.label(body,"Nenhum remote achado ainda. Toque em 'Rescan remotes vivos' depois que o jogo carregar por completo.")
    else
        task.spawn(function()
            for i,inst in ipairs(all) do
                if not body.Parent then return end
                COMP.label(body,"• ["..U.classify(inst).."] "..inst:GetFullName())
                if i%20==0 then task.wait() end
            end
        end)
    end
end
function TABS.Settings(body)
    COMP.section(body,"config")
    COMP.button(body,"set.save","Save Config",nil,function() SAVE.write() NOTIFY.push("config","salvo","good") end)
    COMP.button(body,"set.wipe","Wipe Config",nil,function() STATE.flags={} STATE.favorites={} STATE.overrides={} SAVE.write() NOTIFY.push("config","zerado","warn") end)
    COMP.section(body,"diagnóstico")
    COMP.button(body,"set.remotes","Abrir Remote Browser","amarra os remotes na tela",function() UI.selectTab("Remotes") end)
    COMP.button(body,"set.diag","Dump Resolver (clipboard/arquivo)","se o teu executor suportar",function() local txt=RESOLVER.describe() if writefile then pcall(writefile,CONFIG.folder.."/resolver.txt",txt) end pcall(function() setclipboard(txt) end) NOTIFY.push("diag","tentou resolver.txt + clipboard","good") end)
    COMP.button(body,"set.unload","Unload VOID HUB",nil,function() for name,c in pairs(STATE.connections) do pcall(function() c:Disconnect() end) STATE.connections[name]=nil end for k in pairs(STATE.threads) do STATE.flags[k]=false end REEL.setHold(false) CHAR.stopNoclip() CHAR.stopInfJump() CHAR.stopWOW() CHAR.stopAFK() if UI.root then UI.root:Destroy() end getgenv().VoidHub_Loaded=nil end)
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
    UI.setStatus("carregando… escaneando remotes depois do load",nil)
    task.spawn(function()
        if not game:IsLoaded() then pcall(function() game.Loaded:Wait() end) end
        task.wait(1)
        U.safe(RESOLVER.scan)
        local r,m=0,0 for _ in pairs(STATE.diag.resolved) do r=r+1 end for _ in pairs(STATE.diag.missing) do m=m+1 end
        UI.setDiag(m==0 and "good" or (r==0 and "bad" or "warn"))
        UI.setStatus(("resolver: %d ok, %d missing · %d remotes vivos"):format(r,m,#RESOLVER.allRemotes()),m==0 and "good" or "warn")
        NOTIFY.push(CONFIG.name.." "..CONFIG.version,r.." ok, "..m.." missing. Amarra o resto em Remotes.",m==0 and "good" or "warn",6)
    end)
end
U.safe(init)
