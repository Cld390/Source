if type(_G.KinonHubBetaUnload) == "function" then pcall(_G.KinonHubBetaUnload) end

local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local RunService       = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local LP          = LocalPlayer
local GUI_NAME    = "KinonHubBeta"
local HUB_NAME    = "Kinon Hub Beta"

local unloaded = false
local connections = {}
local function track(conn)
	table.insert(connections, conn)
	return conn
end

local function getRoot()
	local character = LP.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end
local function getHumanoid()
	local character = LP.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local Parry = {
	Enabled = false,
	Range = 14,
	ReachBonus = 2,
	FaceSensitivity = 6,
	AggressiveMode = true,
	SafetyParry = false,
	
	Distance = 15,
	FaceBias = 10,
	CircleVisible = false,
	RangeColor = Color3.fromRGB(255, 255, 255),
}

local disableParryV2FromV1 = function() end
local disableParryV1FromV2 = function() end

local State = {
	Spear     = { Enabled = false, K = 0, Mode = 2 },
	Parry     = Parry,
	ESPPlayer = { Enabled = false, Name = true, Box = true, Distance = false },
	ESPWorld  = { Enabled = false, Name = true, Distance = false },
}

local Hooks = {
	Spear     = function(s) end,
	ESPPlayer = function(s) end,
	ESPWorld  = function(s) end,
}

local ParryCards = {}

local BotTargetUtil = (function()
	local CollectionService = game:GetService("CollectionService")
	local BOT_TAGS = { "SurvivorBot", "Bot", "NPC" }
	local cache = setmetatable({}, { __mode = "k" })
	local CONTAINERS = {
		killers = true, survivors = true, bots = true, bot = true,
		npcs = true, npc = true, ai = true, characters = true,
	}
	local KILLER_WORDS = {
		"zombie", "slasher", "monster", "killer", "veil", "stalker",
		"masked", "abysswalker", "hunter", "butcher", "jeff",
	}

	local function containerInfo(model)
		local found, inKillers = false, false
		local current = model
		while current and current ~= workspace do
			local lower = string.lower(current.Name)
			if CONTAINERS[lower] then
				found = true
				if lower == "killers" then inKillers = true end
			end
			current = current.Parent
		end
		return found, inKillers
	end

	local function isBotModel(model)
		if not model or not model:IsA("Model") or model == LP.Character then return false end
		if Players:GetPlayerFromCharacter(model) then return false end
		if not model:FindFirstChildOfClass("Humanoid") or not model:FindFirstChild("HumanoidRootPart") then return false end
		for _, tagName in ipairs(BOT_TAGS) do
			if CollectionService:HasTag(model, tagName) then return true end
		end

		local inContainer = containerInfo(model)
		if inContainer then return true end

		local flagNames = { "IsBot", "Bot", "IsNPC", "NPC" }
		for _, name in ipairs(flagNames) do
			if model:GetAttribute(name) == true then return true end
		end
		local role = string.lower(tostring(model:GetAttribute("Role") or model:GetAttribute("TeamRole") or ""))
		if role == "bot" or role == "npc" or role:find("killer", 1, true) or role:find("survivor", 1, true) then return true end
		if model:GetAttribute("IsKiller") == true or model:GetAttribute("MorphedKiller") ~= nil then return true end
		local name = string.lower(model.Name)
		if name:find("bot", 1, true) or name:find("npc", 1, true) then return true end
		for _, word in ipairs(KILLER_WORDS) do
			if name:find(word, 1, true) then return true end
		end
		return false
	end

	local function isKillerModel(model)
		if not isBotModel(model) then return false end
		local _, inKillersFolder = containerInfo(model)
		if inKillersFolder or CollectionService:HasTag(model, "KillerBot")
			or CollectionService:HasTag(model, "KillerNPC") then return true end
		if model:GetAttribute("IsKiller") == true then return true end
		local role = string.lower(tostring(model:GetAttribute("Role") or model:GetAttribute("TeamRole") or model:GetAttribute("Team") or ""))
		if role:find("killer", 1, true) or role:find("slasher", 1, true)
			or role:find("hunter", 1, true) or role:find("monster", 1, true) then
			return true
		end
		if model:GetAttribute("MorphedKiller") ~= nil then return true end
		local name = string.lower(model.Name)
		for _, word in ipairs(KILLER_WORDS) do
			if name:find(word, 1, true) then return true end
		end
		return false
	end

	local function modelFrom(inst)
		if not inst then return nil end
		if inst:IsA("Model") then return inst end
		return inst:FindFirstAncestorOfClass("Model")
	end

	local function register(inst)
		local model = modelFrom(inst)
		if model and isBotModel(model) then cache[model] = true end
	end

	track(workspace.DescendantAdded:Connect(function(inst)
		register(inst)
	end))
	for _, tagName in ipairs(BOT_TAGS) do
		track(CollectionService:GetInstanceAddedSignal(tagName):Connect(register))
	end
	track(workspace.DescendantRemoving:Connect(function(inst)
		if inst:IsA("Model") then
			cache[inst] = nil
		else
			local model = modelFrom(inst)
			if model and not model.Parent then cache[model] = nil end
		end
	end))

	task.spawn(function()
		local ok, descendants = pcall(function() return workspace:GetDescendants() end)
		if not ok or type(descendants) ~= "table" then return end
		for index, inst in ipairs(descendants) do
			register(inst)
			if index % 1500 == 0 then task.wait() end
		end
	end)

	local function getAll()
		local result = {}
		for model in pairs(cache) do
			if not model or not model.Parent then
				cache[model] = nil
			elseif isBotModel(model) and not isKillerModel(model) then
				result[#result + 1] = model
			else
				cache[model] = nil
			end
		end
		return result
	end

	local function getKillers()
		return {}
	end

	return {
		IsBotModel = isBotModel,
		IsKillerModel = isKillerModel,
		GetAll = getAll,
		GetKillerModels = getKillers,
	}
end)()
State.BotTargetUtil = BotTargetUtil

local function fire(name)
	local hook = Hooks[name]
	if not hook then return end
	local ok, err = pcall(hook, State[name])
	if not ok then warn("[" .. HUB_NAME .. "] Hook " .. name .. " error: " .. tostring(err)) end
end

do
local ScriptConnections = {}
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = LP
local PersistentPerksCache = _G.KinonPersistentPerks or {}
local PlayerPerkTiers = _G.KinonPlayerPerkTiers or {}
local isfile = isfile or function() return false end
local readfile = readfile or function() return "" end
local writefile = writefile or function() end
local IsKiller = function(p)
    if not p then return false end
    local ok, result = pcall(function()
        local teamName = p.Team and tostring(p.Team.Name):lower() or ""
        if teamName:find("killer", 1, true) then return true end
        if p:GetAttribute("IsKiller") == true then return true end
        local char = p.Character
        if char and char:GetAttribute("IsKiller") == true then return true end
        local role = p:GetAttribute("Role") or p:GetAttribute("TeamRole")
        return role ~= nil and tostring(role):lower():find("killer", 1, true) ~= nil
    end)
    return ok and result == true
end
-- Deteksi killer ketat (seperti versi lama yang perk killer-nya berfungsi): team "Killer" persis
State.IsKillerTeam = function(p) return p ~= nil and p.Team ~= nil and p.Team.Name == "Killer" end
local IsInLobby = function() return false end
local IsPlayerInLobby = function(p)
    local r = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
    return r ~= nil and r.Position.Y > 500
end
local GetPlayerPerks
local KnownKillerPerks = {}
for _, v in ipairs({
    "Predator","Eternal Torment","Play With Your Food","Terror Spread","Sloppy Mess","Resentment Clinger",
    "Echo Location","Enhanced Senses","Next in Line","Excitement","Brutal Strength","Offscreen Scare",
    "Piercing Reverie","Blood Between Worlds","Echo Of The Void","Sustenance","Foundation Staff","Desire For The Living",
    "Corrupted Path","Abyssal Covenant","Shadow Trace","Hard Swing","Combo Streak","Crackdown",
    "Deep Wound","All Seeing Eye","Touch Of Death","Murderous Acrobatics","Exposure Therapy","Eyes Of Hell",
    "Stage Fright","Trade Off","Containment","King's Scourge","Split The Pain","Bloodhound","Rotten Stench",
    "Cold Blooded","Diminishing Returns","Dread Harvest","Silent Shadow","Surge of Power","Veiled Corruption","Visceral Drive"
}) do KnownKillerPerks[v:lower()] = v end
-- perk survivor tidak dipakai/ditampilkan di mana pun: database survivor dikosongkan
local KnownSurvivorPerks = {}
local KnownSurvivorPerksNormalized = {}
local KnownKillerPerksNormalized = {}
for k, v in pairs(KnownKillerPerks) do
    KnownKillerPerksNormalized[k:gsub("%s+", ""):gsub("[^%a]", "")] = v
end
local function SyncGamePerksDatabase()
    pcall(function()
        local rs = game:GetService("ReplicatedStorage")
        if rs:FindFirstChild("Killers") then
            for _, k in ipairs(rs.Killers:GetChildren()) do
                local kp = k:FindFirstChild("Perks")
                if kp then
                    for _, p in ipairs(kp:GetChildren()) do
                        local name = p.Name
                        if name ~= "PackageLink" then
                            local clean = name:lower():gsub("%s+", ""):gsub("[^%a]", "")
                            KnownKillerPerks[name:lower()] = name
                            KnownKillerPerksNormalized[clean] = name
                        end
                    end
                end
            end
        end
    end)
end
task.spawn(SyncGamePerksDatabase)
local IgnoredAttributes = {}
for w in ("vaultspeed speedboost repairboost healboost healnerf skillcheckfrequency skillcheckspeed bleedboost unhookspeed breakspeed iframes knocked isrunning hookcount hookedprogress ischasing chasemusic suspense suspenseradius terrorradius speed swift spearmode spears bloodlust special overridelookscript chasetargetuserid isvaulting vaultending issliding isdroppingpallet isrepairing ishealing isunhooking isexiting crouching disabled movementlocked sprinting aiming parry untargettable supresshitanim tokens remainingcarrytime visuallearnerbonus visual_learner_bonus anticamp anticampcharge itemsdata itemsdataloaded itemskinsdataloaded skinsdataloaded emotesdataloaded killersdataloaded perksdataloaded initdone selectedkiller equippeditem level exp expinround xpboostremaining moneyinround gears screws candy ornaments pingdisplay runtoggle crouchtoggle clickhold hairtoggled familyfriendly touchsense epilepsymode filmgrain musicvolume envvolume emotevolume heartbeat heartbeatcolor killeraura survaura genaura spikeaura leveraura bloodpoolscolor displayvip allowkiller killerchance killerend spectate isspectating platform region privateserverowner karma absoluteconfidence carpenterrecoveryprogress carpenterrecovering"):gmatch("%S+") do
    IgnoredAttributes[w] = true
end
local StatusToPerkMap = {
    excitment = "Excitement",
    kings_scourge = "King's Scourge",
    kingscourge = "King's Scourge",
}
for k, v in pairs(KnownKillerPerksNormalized) do StatusToPerkMap[k] = v end
local LastPerkScanTime = {}
local PERK_DISK_CACHE_FILE = "Nexara_PerkCache.json"
local function LoadPerkDiskCache()
    if isfile and isfile(PERK_DISK_CACHE_FILE) then
        pcall(function()
            local raw = readfile(PERK_DISK_CACHE_FILE)
            local data = game:GetService("HttpService"):JSONDecode(raw)
            if type(data) == "table" then
                for k, v in pairs(data) do
                    local tNum = tonumber(k)
                    if tNum then PersistentPerksCache[tNum] = v end
                    PersistentPerksCache[k] = v
                end
            end
        end)
    end
end
pcall(LoadPerkDiskCache)
local function SavePerkDiskCache()
    if writefile then
        pcall(function()
            local out = {}
            for k, v in pairs(PersistentPerksCache) do
                if type(v) == "table" and #v > 0 then
                    out[tostring(k)] = v
                end
            end
            writefile(PERK_DISK_CACHE_FILE, game:GetService("HttpService"):JSONEncode(out))
        end)
    end
end
local function GetCachedPerks(player)
    if not player then return nil end
    local isPlr = typeof(player) == "Instance" and player:IsA("Player")
    local uid = isPlr and (player).UserId or tonumber(player)
    local pName = typeof(player) == "Instance" and player.Name or tostring(player)
    local c = PersistentPerksCache[player] or (uid and PersistentPerksCache[uid]) or (pName and PersistentPerksCache[pName])
    if c and #c > 0 then return c end
    return nil
end
local function SetCachedPerks(player, list)
    if not player or not list or #list == 0 then return end
    PersistentPerksCache[player] = list
    local saved = false
    if typeof(player) == "Instance" then
        local pAny = player
        local pUid = (typeof(player) == "Instance" and player:IsA("Player")) and pAny.UserId or nil
        if pUid and pUid > 0 then
            PersistentPerksCache[pUid] = list
            saved = true
        end
        if player.Name and player.Name ~= "" then
            PersistentPerksCache[player.Name] = list
            saved = true
        end
    elseif tonumber(player) then
        PersistentPerksCache[tonumber(player)] = list
        PersistentPerksCache[tostring(player)] = list
        saved = true
    elseif type(player) == "string" then
        PersistentPerksCache[player] = list
        saved = true
    end
    if saved then
        SavePerkDiskCache()
    end
end
local lastSyncResultsClock = 0
local function SyncMatchResultsPerks()
    local now = os.clock()
    if (now - lastSyncResultsClock) < 3.0 then return end
    lastSyncResultsClock = now
    pcall(function()
        local rs = game:GetService("ReplicatedStorage")
        local mr = rs:FindFirstChild("MatchResults")
        if not mr then return end
        local children = mr:GetChildren()
        if #children == 0 then return end
        local http = game:GetService("HttpService")
        for _, child in ipairs(children) do
            local uid = tonumber(child:GetAttribute("UserId")) or tonumber(child.Name)
            local uName = child:GetAttribute("Username") or child:GetAttribute("DisplayName") or child.Name
            local rawPerks = child:GetAttribute("Perks")
            if rawPerks and type(rawPerks) == "string" and rawPerks ~= "" then
                local ok, decoded = pcall(http.JSONDecode, http, rawPerks)
                if ok and type(decoded) == "table" then
                    local list = {}
                    local plr = (uid and Players:GetPlayerByUserId(uid)) or (uName and Players:FindFirstChild(uName))
                    local tierTarget = plr or uid or uName
                    PlayerPerkTiers[tierTarget] = PlayerPerkTiers[tierTarget] or {}
                    if uid then PlayerPerkTiers[uid] = PlayerPerkTiers[tierTarget] end
                    for _, entry in ipairs(decoded) do
                        if type(entry) == "table" and type(entry.name) == "string" and entry.name ~= "" then
                            local clean = entry.name:lower():gsub("%s+", ""):gsub("[^%a]", "")
                            local mapped = StatusToPerkMap[clean] or (KnownSurvivorPerksNormalized and KnownSurvivorPerksNormalized[clean]) or (KnownKillerPerksNormalized and KnownKillerPerksNormalized[clean]) or entry.name
                            if mapped and mapped ~= "" and not table.find(list, mapped) and #list < 3 then
                                table.insert(list, mapped)
                                local tLevel = tonumber(entry.level or entry.tier) or 3
                                PlayerPerkTiers[tierTarget][mapped] = tLevel
                                if plr then
                                    PlayerPerkTiers[plr] = PlayerPerkTiers[plr] or {}
                                    PlayerPerkTiers[plr][mapped] = tLevel
                                end
                            end
                        end
                    end
                    if #list > 0 then
                        if plr then SetCachedPerks(plr, list) end
                        if uid then SetCachedPerks(uid, list) end
                        if uName then SetCachedPerks(uName, list) end
                    end
                end
            end
        end
    end)
end
local function HookMatchResultsFolder(mr)
    if not mr then return end
    SyncMatchResultsPerks()
    local function watchChild(child)
        task.defer(SyncMatchResultsPerks)
        child.AttributeChanged:Connect(function()
            task.defer(SyncMatchResultsPerks)
        end)
    end
    for _, c in ipairs(mr:GetChildren()) do
        watchChild(c)
    end
    table.insert(ScriptConnections, mr.ChildAdded:Connect(watchChild))
    table.insert(ScriptConnections, mr:GetAttributeChangedSignal("Ready"):Connect(function()
        task.defer(SyncMatchResultsPerks)
    end))
end
task.spawn(function()
    local rs = game:GetService("ReplicatedStorage")
    local mr = rs:WaitForChild("MatchResults", 15)
    if mr then
        HookMatchResultsFolder(mr)
    end
    rs.ChildAdded:Connect(function(child)
        if child.Name == "MatchResults" then
            HookMatchResultsFolder(child)
        end
    end)
end)
GetPlayerPerks = function(player)
    local perks = {}
    if not player then return perks end
    local isK = IsKiller(player)
    local targetNorm = isK and KnownKillerPerksNormalized or KnownSurvivorPerksNormalized
    local otherNorm = isK and KnownSurvivorPerksNormalized or KnownKillerPerksNormalized
    local cachedExisting = GetCachedPerks(player)
    if cachedExisting and #cachedExisting > 0 then
        for _, cp in ipairs(cachedExisting) do
            local cpClean = cp:lower():gsub("%s+", ""):gsub("[^%a]", "")
            local isKnownKiller = KnownKillerPerksNormalized and KnownKillerPerksNormalized[cpClean] ~= nil
            local isKnownSurvivor = KnownSurvivorPerksNormalized and KnownSurvivorPerksNormalized[cpClean] ~= nil
            local keep = true
            if isK and isKnownSurvivor and not isKnownKiller then
                keep = false
            elseif not isK and isKnownKiller and not isKnownSurvivor then
                keep = false
            end
            if keep and not table.find(perks, cp) and #perks < 3 then
                table.insert(perks, cp)
            end
        end
        if #perks >= 3 then
            return perks
        end
    end
    if player ~= LocalPlayer and (IsInLobby() or IsPlayerInLobby(player)) then
        if #perks > 0 then
            return perks
        end
    end
    local now = os.clock()
    if LastPerkScanTime[player] and (now - LastPerkScanTime[player] < 3.0) then
        return (#perks > 0 and perks) or cachedExisting or perks
    end
    LastPerkScanTime[player] = now
    local function matchPerkName(rawName)
        if not rawName then return nil end
        local str = tostring(rawName):lower()
        str = str:gsub("^script:", ""):gsub("^localscript:", "")
        str = str:gsub("^perk%d*[_%s]*", ""):gsub("^slot%d*[_%s]*", ""):gsub("^p%d*[_%s]*", "")
        str = str:gsub("[_%s]*tier[%s%d]*$", ""):gsub("[_%s]*t%d+$", ""):gsub("[_%s]*lvl[%s%d]*$", ""):gsub("[_%s]*active$", ""):gsub("[_%s]*cooldown$", ""):gsub("[_%s]*cd$", ""):gsub("[_%s]*proc$", ""):gsub("%d+$", "")
        local clean = str:gsub("%s+", ""):gsub("[^%a]", "")
        if #clean < 3 or IgnoredAttributes[clean] then return nil end
        if StatusToPerkMap[clean] then return StatusToPerkMap[clean] end
        if targetNorm and targetNorm[clean] then return targetNorm[clean] end
        if targetNorm then
            for k, v in pairs(targetNorm) do
                if clean == k or (clean:find(k, 1, true) and #k >= 6) or (#clean >= 6 and k:find(clean, 1, true)) then
                    return v
                end
            end
        end
        return nil
    end
    local function addPerk(rawPerk, defaultTier)
        if not rawPerk or #perks >= 3 then return end
        local pName = nil
        local pTier = defaultTier or 3
        if type(rawPerk) == "table" then
            pName = rawPerk.name or rawPerk.Name or rawPerk.perk or rawPerk.Perk or rawPerk.perkName or rawPerk.PerkName or rawPerk.id or rawPerk.ID or rawPerk[1]
            pTier = rawPerk.tier or rawPerk.Tier or rawPerk.level or rawPerk.Level or rawPerk.lvl or rawPerk.Lvl or rawPerk[2] or pTier
        elseif type(rawPerk) == "string" then
            pName = rawPerk
        end
        if pName and type(pName) == "string" and pName ~= "" and pName ~= "---" and pName ~= "None" then
            local clean = pName:lower():gsub("%s+", ""):gsub("[^%a]", "")
            if not IgnoredAttributes[clean] then
                local mapped = matchPerkName(pName) or (targetNorm and targetNorm[clean])
                if mapped and mapped ~= "" then
                    local cleanMapped = mapped:lower():gsub("%s+", ""):gsub("[^%a]", "")
                    local wrongSide = (isK and KnownSurvivorPerksNormalized[cleanMapped] and not KnownKillerPerksNormalized[cleanMapped])
                        or ((not isK) and KnownKillerPerksNormalized[cleanMapped] and not KnownSurvivorPerksNormalized[cleanMapped])
                    if not wrongSide and not IgnoredAttributes[cleanMapped] and not table.find(perks, mapped) and #perks < 3 then
                        table.insert(perks, mapped)
                        PlayerPerkTiers[player] = PlayerPerkTiers[player] or {}
                        PlayerPerkTiers[player][mapped] = tonumber(pTier) or 3
                    end
                end
            end
        end
    end
    local rs = game:GetService("ReplicatedStorage")
    local rem = rs:FindFirstChild("Remotes")
    if player == LocalPlayer then
        local remoteDone = false
        if isK then
            local sk = rem and rem:FindFirstChild("ShopKillers")
            local getKiller = sk and sk:FindFirstChild("GetEquippedKillerPerks")
            local kType = player:GetAttribute("SelectedKiller") or "Veil"
            if getKiller then
                pcall(function()
                    local res = getKiller:InvokeServer(kType)
                    if type(res) == "table" then
                        remoteDone = true
                        for _, slot in ipairs({"perk1", "perk2", "perk3", "Slot1", "Slot2", "Slot3", "Perk1", "Perk2", "Perk3", "1", "2", "3"}) do
                            if res[slot] then addPerk(res[slot]) end
                        end
                        for _, val in pairs(res) do
                            addPerk(val)
                        end
                    end
                end)
            end
        else
            local shop = rem and rem:FindFirstChild("Shop")
            local getSurv = shop and shop:FindFirstChild("GetEquippedPerks")
            if getSurv then
                pcall(function()
                    local res = getSurv:InvokeServer()
                    if type(res) == "table" then
                        remoteDone = true
                        for _, slot in ipairs({"perk1", "perk2", "perk3", "Slot1", "Slot2", "Slot3", "Perk1", "Perk2", "Perk3", "1", "2", "3"}) do
                            if res[slot] then addPerk(res[slot]) end
                        end
                        for _, p in pairs(res) do
                            addPerk(p)
                        end
                    end
                end)
            end
            if not remoteDone and player:FindFirstChild("PlayerGui") then
                local sp = player.PlayerGui:FindFirstChild("SurvivorPerks")
                local pFolder = sp and (sp:FindFirstChild("Perks") or sp:FindFirstChild("Perkspc"))
                if pFolder then
                    for _, c in ipairs(pFolder:GetChildren()) do
                        if c:IsA("ImageLabel") and c.Name ~= "cdviz" and c.Name ~= "bg" and not c.Name:find("UI") then
                            local mapped = matchPerkName(c.Name)
                            if mapped then addPerk(mapped) end
                        end
                    end
                end
            end
        end
        if remoteDone or #perks > 0 then
            PersistentPerksCache[player] = perks
            return perks
        end
    end
    local cachedSeed = GetCachedPerks(player)
    if cachedSeed then
        local roleCleanCache = {}
        for _, p in ipairs(cachedSeed) do
            local pClean = p:lower():gsub("%s+", ""):gsub("[^%a]", "")
            if not IgnoredAttributes[pClean] and not p:find("^%[Active Perk") then
                local isKnownKiller = KnownKillerPerksNormalized and KnownKillerPerksNormalized[pClean] ~= nil
                local isKnownSurvivor = KnownSurvivorPerksNormalized and KnownSurvivorPerksNormalized[pClean] ~= nil
                local keep = true
                if isK and isKnownSurvivor and not isKnownKiller then
                    keep = false
                elseif not isK and isKnownKiller and not isKnownSurvivor then
                    keep = false
                end
                if keep then
                    table.insert(roleCleanCache, p)
                    local tier = (PlayerPerkTiers[player] and PlayerPerkTiers[player][p])
                        or (player.UserId and PlayerPerkTiers[player.UserId] and PlayerPerkTiers[player.UserId][p])
                        or 3
                    addPerk(p, tier)
                end
            end
        end
        SetCachedPerks(player, roleCleanCache)
    end
    local char = player.Character
    for _, slotKey in ipairs({"perk1", "perk2", "perk3", "Slot1", "Slot2", "Slot3", "Perk1", "Perk2", "Perk3", "p1", "p2", "p3"}) do
        if #perks >= 3 then break end
        local val = player:GetAttribute(slotKey) or (char and char:GetAttribute(slotKey))
        if val and type(val) == "string" and val ~= "" and val ~= "None" then
            local mapped = matchPerkName(val)
            if mapped then addPerk(mapped) end
        end
    end
    if char then
        for _, c in ipairs(char:GetChildren()) do
            if #perks >= 3 then break end
            local cleanC = c.Name:lower():gsub("%s+", ""):gsub("[^%a]", "")
            if not IgnoredAttributes[cleanC] then
                local mapped = matchPerkName(c.Name)
                if mapped then
                    local t = tonumber(c.Name:match("(%d+)$")) or (c:IsA("ValueBase") and tonumber(c.Value)) or 3
                    addPerk(mapped, t)
                elseif c:IsA("ValueBase") and c.Value and c.Value ~= false and c.Value ~= 0 and c.Value ~= "" then
                    local vClean = tostring(c.Value):lower():gsub("%s+", ""):gsub("[^%a]", "")
                    if not IgnoredAttributes[vClean] then
                        local vMapped = matchPerkName(tostring(c.Value))
                        if vMapped then addPerk(vMapped, 3) end
                    end
                end
            end
        end
    end
    local bp = player:FindFirstChild("Backpack")
    if bp then
        for _, c in ipairs(bp:GetChildren()) do
            if #perks >= 3 then break end
            local cleanC = c.Name:lower():gsub("%s+", ""):gsub("[^%a]", "")
            if not IgnoredAttributes[cleanC] then
                local t = tonumber(c.Name:match("(%d+)$")) or (c:IsA("ValueBase") and tonumber(c.Value)) or 3
                local mapped = matchPerkName(c.Name)
                if mapped then
                    addPerk(mapped, t)
                elseif c:IsA("ValueBase") and c.Value and c.Value ~= false and c.Value ~= 0 and c.Value ~= "" then
                    local vClean = tostring(c.Value):lower():gsub("%s+", ""):gsub("[^%a]", "")
                    if not IgnoredAttributes[vClean] then
                        local vMapped = matchPerkName(tostring(c.Value))
                        if vMapped then addPerk(vMapped, t) end
                    end
                end
            end
        end
    end
    local function scanDirectAttrs(inst)
        if not inst then return end
        local attrs = nil
        pcall(function() attrs = inst:GetAttributes() end)
        if not attrs then return end
        for attrName, attrVal in pairs(attrs) do
            if #perks >= 3 then break end
            local cleanName = tostring(attrName):lower():gsub("%s+", ""):gsub("[^%a]", "")
            if cleanName == "nopainnogain" and (attrVal == true or attrVal == 1 or attrVal == "true") then
                addPerk("No Pain No Gain", 3)
            elseif cleanName == "flowstate" or cleanName == "finessevault" then
                addPerk("Flowstate", 3)
            elseif cleanName == "carpenterrecoveryprogress" or cleanName == "carpenterrecovering" then
                addPerk("Carpenter", 3)
            elseif cleanName == "karma" or cleanName == "highkarma" then
                addPerk("High Karma", 3)
            elseif cleanName == "absoluteconfidence" then
                addPerk("Absolute Confidence", 3)
            elseif cleanName:find("snakestep") then
                addPerk("Snake Step", 3)
            elseif cleanName == "winded" then
                addPerk("Quick Recovery", 3)
            elseif cleanName == "endurance" then
                addPerk("Second Wind", 3)
            elseif cleanName == "perfectionist" or cleanName == "perfectionistplanning" then
                addPerk("Perfectionist Planning", 3)
            elseif cleanName == "expensivedecor" then
                addPerk("Expensive Decor", 3)
            elseif cleanName == "perseverance" then
                addPerk("Perseverance", 3)
            elseif cleanName == "breakfree" then
                addPerk("Break Free", 3)
            elseif cleanName == "hearingaid" then
                addPerk("Hearing Aid", 3)
            elseif cleanName == "groupproject" then
                addPerk("Group Project", 3)
            elseif cleanName == "headsup" then
                addPerk("Heads Up", 3)
            elseif cleanName == "perfectlanding" then
                addPerk("Perfect Landing", 3)
            elseif cleanName == "strongertogether" then
                addPerk("We're Stronger Together", 3)
            elseif cleanName == "kings_scourge" or cleanName == "kingscourge" then
                addPerk("King's Scourge", 3)
            elseif cleanName == "silentshadow" or cleanName == "silent_shadow" then
                addPerk("Silent Shadow", 3)
            elseif cleanName == "corruptedpath" or cleanName == "corrupted_path" then
                addPerk("Corrupted Path", 3)
            elseif cleanName == "predator" then
                addPerk("Predator", 3)
            elseif cleanName == "blindingreverie" or cleanName == "piercingreverie" then
                addPerk("Piercing Reverie", 3)
            elseif cleanName == "containment" then
                addPerk("Containment", 3)
            elseif cleanName == "nightscourge" or cleanName == "night_scourge" then
                addPerk("Night Scourge", 3)
            elseif not IgnoredAttributes[cleanName] and attrVal ~= false and attrVal ~= 0 and attrVal ~= "" and attrVal ~= "None" then
                local mappedKey = matchPerkName(attrName)
                if mappedKey then
                    local t = (type(attrVal) == "number" and attrVal >= 1 and attrVal <= 3) and attrVal or 3
                    addPerk(mappedKey, t)
                end
            end
            if type(attrVal) == "string" and attrVal ~= "" and attrVal ~= "None" then
                local cleanVal = attrVal:lower():gsub("%s+", ""):gsub("[^%a]", "")
                if not IgnoredAttributes[cleanVal] then
                    local mappedVal = matchPerkName(attrVal)
                    if mappedVal then
                        addPerk(mappedVal, 3)
                    end
                end
            end
        end
    end
    scanDirectAttrs(char)
    scanDirectAttrs(player)
    local pFolders = {
        player:FindFirstChild("Perks"),
        player:FindFirstChild("EquippedPerks"),
        player:FindFirstChild("SelectedPerks"),
        char and char:FindFirstChild("Perks"),
        char and char:FindFirstChild("EquippedPerks"),
    }
    for _, f in ipairs(pFolders) do
        if f then
            for _, c in ipairs(f:GetChildren()) do
                if #perks >= 3 then break end
                local cleanC = c.Name:lower():gsub("%s+", ""):gsub("[^%a]", "")
                if not IgnoredAttributes[cleanC] then
                    local mapped = matchPerkName(c.Name)
                    local t = c:IsA("ValueBase") and tonumber(c.Value) or 3
                    if mapped then
                        addPerk(mapped, t)
                    elseif c:IsA("ValueBase") and c.Value and c.Value ~= false and c.Value ~= 0 and c.Value ~= "" then
                        local vClean = tostring(c.Value):lower():gsub("%s+", ""):gsub("[^%a]", "")
                        if not IgnoredAttributes[vClean] then
                            local vMapped = matchPerkName(tostring(c.Value))
                            if vMapped then addPerk(vMapped, 3) end
                        end
                    end
                end
            end
        end
    end
    local pData = ReplicatedStorage:FindFirstChild(player.Name) or (ReplicatedStorage:FindFirstChild("PlayerData") and ReplicatedStorage.PlayerData:FindFirstChild(player.Name)) or (ReplicatedStorage:FindFirstChild("Players") and ReplicatedStorage.Players:FindFirstChild(player.Name))
    if pData then
        local pf = pData:FindFirstChild("Perks") or pData:FindFirstChild("EquippedPerks")
        if pf then
            for _, c in ipairs(pf:GetChildren()) do
                if #perks >= 3 then break end
                local cleanC = c.Name:lower():gsub("%s+", ""):gsub("[^%a]", "")
                if not IgnoredAttributes[cleanC] then
                    local mapped = matchPerkName(c.Name) or (c:IsA("ValueBase") and matchPerkName(tostring(c.Value)))
                    if mapped then addPerk(mapped) end
                end
            end
        end
    end
    if #perks > 0 then
        SetCachedPerks(player, perks)
    end
    return GetCachedPerks(player) or perks
end

_G.KinonGetPlayerPerks = function(p)
	-- hanya killer; hanya perk yang memang terdaftar sebagai perk killer
	if not p or not IsKiller(p) then return {} end
	local raw = GetPlayerPerks(p) or {}
	local out = {}
	for _, name in ipairs(raw) do
		local clean = tostring(name):lower():gsub("%s+", ""):gsub("[^%a]", "")
		if KnownKillerPerksNormalized[clean] and not table.find(out, name) and #out < 3 then
			table.insert(out, name)
		end
	end
	return out
end
_G.KinonPerkDebug = function(p)
	pcall(function()
		local lines = { "[Kinon PerkDebug] killer=" .. tostring(p.Name) .. " team=" .. tostring(p.Team and p.Team.Name) }
		local function attrs(inst, label)
			local a = {}
			for k, v in pairs(inst:GetAttributes()) do a[#a + 1] = tostring(k) .. "=" .. tostring(v) end
			table.sort(a)
			lines[#lines + 1] = label .. " attrs: " .. table.concat(a, ", ")
		end
		local function kids(inst, label)
			local n = {}
			for i, c in ipairs(inst:GetChildren()) do
				if i > 60 then n[#n + 1] = "..."; break end
				n[#n + 1] = c.Name .. "(" .. c.ClassName .. ")"
			end
			lines[#lines + 1] = label .. " children: " .. table.concat(n, ", ")
		end
		attrs(p, "player"); kids(p, "player")
		if p.Character then attrs(p.Character, "char"); kids(p.Character, "char") end
		local mr = game:GetService("ReplicatedStorage"):FindFirstChild("MatchResults")
		lines[#lines + 1] = "MatchResults: " .. (mr and (#mr:GetChildren() .. " entri") or "tidak ada")
		warn(table.concat(lines, "\n"))
	end)
end
end
State.PlayerESPObj = (function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local DEFAULT_CFG = {
		Enabled = false,
		ShowPlayer = false, ShowKiller = false,
		ShowName = false, ShowBox = false, ShowDist = false,
		ShowStatus = false, ShowItem = false,
		HLFill = true, HLOutline = true, KillerWarn = false, HookCounter = false, ShowCooldown = false,
		Tick = 0.3,
	}
	local DEFAULT_COLORS = {
		Player  = Color3.fromRGB(57, 255, 20),
		Killer  = Color3.fromRGB(255, 40, 40),
		Injured = Color3.fromRGB(255, 140, 0),
		Downed  = Color3.fromRGB(255, 40, 40),
		Hooked  = Color3.fromRGB(240, 240, 255),
		Carried = Color3.fromRGB(255, 220, 100),
	}

	local U = {}

	function U.Role()
		local t = LP.Team
		if not t then return "Unknown" end
		if t.Name == "Killer" then return "Killer" end
		if t.Name == "Survivors" then return "Survivor" end
		return "Spectator"
	end

	function U.Dist(pos)
		local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		return hrp and (pos - hrp.Position).Magnitude or math.huge
	end

	function U.Status(ch, palette)
		if not ch then return nil, nil, nil end
		local hum = ch:FindFirstChildOfClass("Humanoid")
		local frac = hum and math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1) or 1
		if ch:GetAttribute("IsHooked") == true then return "HOOKED", palette.Hooked, frac end
		if ch:GetAttribute("IsCarried") == true then return "CARRIED", palette.Carried, frac end
		if ch:GetAttribute("Knocked") == true then return "DOWN", palette.Downed, frac end
		if hum and hum.Health > 0 and hum.Health < hum.MaxHealth - 0.01 then
			return "INJURED", palette.Injured, frac
		end
		return "HEALTHY", palette.Player, frac
	end

	local iconCache, itemIndex, indexAt = {}, nil, 0
	local ICON_PROPS = { "Texture", "TextureId", "Image", "ImageId", "Icon", "Thumbnail", "ThumbnailImage" }

	local function toThumb(id)
		if id == nil then return nil end
		id = tostring(id)
		if id == "" then return nil end
		if string.find(id, "rbxthumb://", 1, true) then return id end
		local n = id:match("%d+")
		if n then return string.format("rbxthumb://type=Asset&id=%s&w=420&h=420", n) end
		return nil
	end

	local function readIcon(inst)
		for _, prop in ipairs(ICON_PROPS) do
			local ok, v = pcall(function() return inst[prop] end)
			if ok and type(v) == "string" then
				local r = toThumb(v)
				if r then return r end
			end
			local av = inst:GetAttribute(prop)
			if type(av) == "string" or type(av) == "number" then
				local r = toThumb(av)
				if r then return r end
			end
		end
		for _, d in ipairs(inst:GetDescendants()) do
			if d:IsA("ImageLabel") or d:IsA("ImageButton") then
				local r = toThumb(d.Image)
				if r then return r end
			elseif d:IsA("Decal") or d:IsA("Texture") then
				local r = toThumb(d.Texture)
				if r then return r end
			end
		end
		return nil
	end

	local function findItemInstance(name)
		local items = ReplicatedStorage:FindFirstChild("Items")
		local it = items and items:FindFirstChild(name)
		if it then return it end
		if not itemIndex or os.clock() - indexAt > 120 then
			itemIndex, indexAt = {}, os.clock()
			for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
				if d:IsA("Tool") or d:IsA("Folder") or d:IsA("Model") or d:IsA("Configuration") or d:IsA("StringValue") then
					if not itemIndex[d.Name] then itemIndex[d.Name] = d end
				end
			end
		end
		return itemIndex[name]
	end

	function U.ItemIcon(itemName, plr)
		if not itemName or itemName == "" then return nil end
		local cached = iconCache[itemName]
		if cached then return cached end
		local missAt = iconCache["miss:" .. itemName]
		if missAt and os.clock() - missAt < 20 then return nil end
		local icon
		local it = findItemInstance(itemName)
		if it then icon = readIcon(it) end
		if not icon and plr then
			local holders = { plr.Character, plr:FindFirstChildOfClass("Backpack") }
			for _, h in ipairs(holders) do
				local tool = h and h:FindFirstChild(itemName)
				if tool then
					icon = readIcon(tool)
					if icon then break end
				end
			end
		end
		if icon then iconCache[itemName] = icon else iconCache["miss:" .. itemName] = os.clock() end
		return icon
	end

	local function label(parent, name, size, font, order)
		local l = Instance.new("TextLabel")
		l.Name = name; l.BackgroundTransparency = 1
		l.AutomaticSize = Enum.AutomaticSize.X
		l.Size = UDim2.new(0, 0, 1, 0)
		l.Font = font; l.TextSize = size
		l.TextStrokeTransparency = 0.45
		l.TextStrokeColor3 = Color3.new(0, 0, 0)
		l.LayoutOrder = order; l.Parent = parent
		return l
	end

	local function hlist(parent, name, height, order, pad)
		local row = Instance.new("Frame")
		row.Name = name; row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, 0, 0, height)
		row.LayoutOrder = order; row.Parent = parent
		local l = Instance.new("UIListLayout", row)
		l.FillDirection = Enum.FillDirection.Horizontal
		l.HorizontalAlignment = Enum.HorizontalAlignment.Left
		l.VerticalAlignment = Enum.VerticalAlignment.Center
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Padding = UDim.new(0, pad)
		return row
	end

	local GREY = Color3.fromRGB(120, 120, 132)
	local function rich(text, color)
		return string.format('<font color="rgb(%d,%d,%d)">%s</font>',
			math.floor(color.R * 255 + 0.5),
			math.floor(color.G * 255 + 0.5),
			math.floor(color.B * 255 + 0.5), text)
	end

	local function HookColor(c)
		if c <= 0 then return Color3.fromRGB(150, 150, 160)
		elseif c == 1 then return Color3.fromRGB(240, 240, 250)
		elseif c == 2 then return Color3.fromRGB(255, 150, 40) end
		return Color3.fromRGB(255, 60, 60)
	end

	-- panel samping kanan (ukuran pixel tetap):
	-- nama, status/hook, ikon item, role, nama item, jarak
	function U.Info(ch, tag, o)
		local bb = ch:FindFirstChild(tag)
		if bb and not (bb:IsA("BillboardGui") and bb:FindFirstChild("Box") and bb.Box:FindFirstChild("NameT")) then bb:Destroy(); bb = nil end
		if not bb then
			bb = Instance.new("BillboardGui")
			bb.Name = tag; bb.AlwaysOnTop = true
			bb.LightInfluence = 0; bb.ResetOnSpawn = false
			bb.Parent = ch
			local box = Instance.new("Frame", bb)
			box.Name = "Box"; box.BackgroundTransparency = 1
			box.AnchorPoint = Vector2.new(0, 0.5)
			box.Position = UDim2.fromScale(0.5, 0.5)
			box.Size = UDim2.fromScale(0.5, 1)
			local list = Instance.new("UIListLayout", box)
			list.FillDirection = Enum.FillDirection.Vertical
			list.HorizontalAlignment = Enum.HorizontalAlignment.Left
			list.VerticalAlignment = Enum.VerticalAlignment.Center
			list.SortOrder = Enum.SortOrder.LayoutOrder
			list.Padding = UDim.new(0, 1)
			local function mk(nm, order, rich)
				local l = Instance.new("TextLabel", box)
				l.Name = nm; l.LayoutOrder = order
				l.BackgroundTransparency = 1
				l.Font = Enum.Font.GothamBold
				l.TextSize = 12; l.RichText = rich == true
				l.TextXAlignment = Enum.TextXAlignment.Left
				l.TextStrokeTransparency = 0.4
				l.TextStrokeColor3 = Color3.new(0, 0, 0)
				return l
			end
			mk("NameT", 1); mk("StatusT", 2, true)
			local ib = Instance.new("Frame", box)
			ib.Name = "IconBox"; ib.LayoutOrder = 3
			ib.BackgroundColor3 = Color3.fromRGB(20, 14, 30)
			ib.BackgroundTransparency = 0.25
			Instance.new("UICorner", ib).CornerRadius = UDim.new(0, 3)
			local st = Instance.new("UIStroke", ib)
			st.Name = "Stroke"; st.Thickness = 1.5
			local img = Instance.new("ImageLabel", ib)
			img.Name = "Img"; img.BackgroundTransparency = 1
			img.Size = UDim2.fromScale(1, 1)
			mk("Role", 4); mk("Item", 5); mk("Dist", 6)
		end
		bb.Adornee = o.adornee
		local box = bb.Box
		local H = { NameT = 16, StatusT = 14, IconBox = 34, Role = 13, Item = 13, Dist = 13 }
		local vis = {
			NameT = o.name ~= nil, StatusT = o.statusRich ~= nil,
			IconBox = (o.icon ~= nil and o.icon ~= ""),
			Role = o.role ~= nil, Item = o.item ~= nil, Dist = o.dist ~= nil,
		}
		local total = 0
		for k, h in pairs(H) do
			local inst = box[k]
			inst.Visible = vis[k]
			if vis[k] then total = total + h + 1 end
			if k == "IconBox" then inst.Size = UDim2.fromOffset(h, h)
			else inst.Size = UDim2.new(1, 0, 0, h) end
		end
		total = math.max(total, 4)
		if vis.NameT then box.NameT.Text = o.name; box.NameT.TextColor3 = o.nameColor or Color3.new(1, 1, 1) end
		if vis.StatusT then box.StatusT.Text = o.statusRich end
		if vis.IconBox then
			box.IconBox.Img.Image = o.icon
			box.IconBox.Stroke.Color = o.color or Color3.fromRGB(170, 90, 255)
		end
		if vis.Role then box.Role.Text = o.role; box.Role.TextColor3 = o.roleColor or Color3.new(1, 1, 1) end
		if vis.Item then box.Item.Text = o.item; box.Item.TextColor3 = Color3.new(1, 1, 1) end
		if vis.Dist then box.Dist.Text = o.dist .. "m"; box.Dist.TextColor3 = Color3.new(1, 1, 1) end
		bb.Size = UDim2.fromOffset(260, total)
		bb.StudsOffset = Vector3.new(1.7, 1.3, 0)
	end

	function U.Card(ch, tag, o)
		local bb = ch:FindFirstChild(tag)
		if bb and not (bb:IsA("BillboardGui") and bb:FindFirstChild("Box") and bb.Box:FindFirstChild("InfoRow") and bb.Box:FindFirstChild("NameRow") and bb.Box.NameRow:FindFirstChild("BotTag") and bb:FindFirstChild("Pointer") and bb:FindFirstChild("PointerDiag")) then
			bb:Destroy(); bb = nil
		end
		if not bb then
			bb = Instance.new("BillboardGui")
			bb.Name = tag; bb.AlwaysOnTop = true
			bb.LightInfluence = 0; bb.ResetOnSpawn = false
			bb.Size = UDim2.fromOffset(260, 120)
			bb.Parent = ch

			local box = Instance.new("Frame", bb)
			box.Name = "Box"; box.BackgroundTransparency = 1
			-- layout k107, tapi diletakkan di samping kanan karakter (ukuran pixel tetap)
			-- label duduk di atas garis datar; dari ujung kiri garis ada garis miring turun ke titik di kepala
			box.AnchorPoint = Vector2.new(0, 1)
			box.Position = UDim2.new(0.5, 24, 0.5, -21)
			box.Size = UDim2.new(0.5, -24, 0, 30)
			local ln = Instance.new("Frame", bb)
			ln.Name = "Pointer"; ln.BorderSizePixel = 0
			ln.AnchorPoint = Vector2.new(0, 0.5)
			ln.Position = UDim2.new(0.5, 20, 0.5, -20)
			ln.Size = UDim2.fromOffset(150, 2)
			ln.BackgroundColor3 = Color3.new(1, 1, 1)
			ln.BackgroundTransparency = 0.15
			local diag = Instance.new("Frame", bb)
			diag.Name = "PointerDiag"; diag.BorderSizePixel = 0
			diag.AnchorPoint = Vector2.new(0.5, 0.5)
			diag.Position = UDim2.new(0.5, 10, 0.5, -10)
			diag.Size = UDim2.fromOffset(29, 2)
			diag.Rotation = -45
			diag.BackgroundColor3 = Color3.new(1, 1, 1)
			diag.BackgroundTransparency = 0.15
			local dot = Instance.new("Frame", bb)
			dot.Name = "PointerDot"; dot.BorderSizePixel = 0
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = UDim2.fromScale(0.5, 0.5)
			dot.Size = UDim2.fromOffset(6, 6)
			dot.BackgroundColor3 = Color3.new(1, 1, 1)
			Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
			local list = Instance.new("UIListLayout", box)
			list.FillDirection = Enum.FillDirection.Vertical
			list.HorizontalAlignment = Enum.HorizontalAlignment.Left
			list.VerticalAlignment = Enum.VerticalAlignment.Bottom
			list.SortOrder = Enum.SortOrder.LayoutOrder
			list.Padding = UDim.new(0, 1)

			local nameRow = hlist(box, "NameRow", 16, 1, 4)
			local icn = Instance.new("ImageLabel", nameRow)
			icn.Name = "Icon"; icn.BackgroundTransparency = 1
			icn.Size = UDim2.fromOffset(14, 14)
			icn.LayoutOrder = 1; icn.Visible = false
			label(nameRow, "NameText", 13, Enum.Font.GothamBold, 2)
			local botTag = label(nameRow, "BotTag", 10, Enum.Font.GothamBlack, 3)
			botTag.Text = "[BOT]"
			botTag.TextColor3 = Color3.fromRGB(105, 220, 255)

			local infoRow = hlist(box, "InfoRow", 14, 2, 0)
			local info = label(infoRow, "InfoText", 11, Enum.Font.GothamBold, 1)
			info.RichText = true
			info.TextColor3 = Color3.new(1, 1, 1)
		end

		bb.Adornee = ch:FindFirstChild("Head") or o.adornee
		bb.StudsOffset = Vector3.new(0, 0.5, 0)
		local nameRow, infoRow = bb.Box.NameRow, bb.Box.InfoRow

		local hasName = o.name and o.name ~= ""
		local hasIcon = o.icon and o.icon ~= ""
		nameRow.Visible = hasName or hasIcon or o.isBot == true
		local nt = nameRow.NameText
		nt.Visible = hasName; nt.Text = hasName and o.name or ""
		nt.TextColor3 = o.nameColor or Color3.new(1, 1, 1)
		local ico = nameRow.Icon
		ico.Visible = hasIcon; if hasIcon then ico.Image = o.icon end
		local botTag = nameRow.BotTag
		botTag.Visible = o.isBot == true
		botTag.Text = "[BOT]"
		botTag.TextColor3 = Color3.fromRGB(105, 220, 255)

		local parts = {}
		if o.status then table.insert(parts, rich(o.status, o.statusColor or Color3.new(1, 1, 1))) end
		if o.cd then table.insert(parts, o.cd) end
		if o.hook ~= nil then table.insert(parts, rich("Hook " .. o.hook, HookColor(o.hook))) end
		if o.dist then table.insert(parts, rich(o.dist .. "m", Color3.fromRGB(200, 200, 210))) end
		infoRow.Visible = #parts > 0
		infoRow.InfoText.Text = table.concat(parts, " " .. rich("|", GREY) .. " ")

		local h = 0
		if nameRow.Visible then h = h + 16 + 1 end
		if infoRow.Visible then h = h + 14 end
		bb.Size = UDim2.fromOffset(260, 120)
		bb.Box.Size = UDim2.new(0.5, -24, 0, math.max(h, 4))
		local c = o.nameColor or Color3.new(1, 1, 1)
		-- panjang garis datar mengikuti lebar teks
		local tw = 0
		if hasName then tw = math.max(tw, nt.TextBounds.X + (hasIcon and 18 or 0) + (botTag.Visible and 34 or 0)) end
		if not hasName and botTag.Visible then tw = math.max(tw, botTag.TextBounds.X) end
		if infoRow.Visible then tw = math.max(tw, infoRow.InfoText.TextBounds.X) end
		if tw <= 0 then tw = 70 end
		bb.Pointer.Size = UDim2.fromOffset(math.clamp(math.floor(tw + 8), 40, 220), 2)
		bb.Pointer.BackgroundColor3 = c
		bb.PointerDiag.BackgroundColor3 = c
		bb.PointerDot.BackgroundColor3 = c
	end

	-- ===== Killer Skill Cooldown tracker (animasi skill + attribute karakter killer) =====
	local CD_ANIMS = {
		["75613723058031"]  = { "ABYS", "Kentut", 26 },
		["100014992013740"] = { "ABYS", "Slash", 28 },
		["109928123357793"] = { "HIDDEN", "Leap", 24 }, -- animasi lompat Leap (88848807662765 itu animasi serangan/vault biasa)
		["98163597193511"]  = { "HIDDEN", "Mark", 16 },
		["134450878841800"] = { "BUTCHER", "Rantai", 46 },
	}
	local CD_LAYOUT = {
		ABYS = { "Kentut", "Slash" },
		HIDDEN = { "Leap", "Mark" },
		SLASHER = { "LakeMist", "Kretek" },
		VEIL = { "SpearPasif" },
		BUTCHER = { "Rantai" },
		JEFF = { "Frenzy" },
		MASKED = { "Mask" },
		CURE = { "Flask", "Syringe" },
		STALKER = { "Grasp" },
	}
	local CD_LABEL = {
		Frenzy = "Frenzy Sprint", Mask = "Mask", Flask = "Plague Flask", Syringe = "Corpse Syringe", Grasp = "Evil's Grasp",
		Kentut = "Abyssal Wave", Slash = "Shadow Leap",
		Leap = "Leap Vault", Mark = "Phantom Dash",
		LakeMist = "Lake of Mist", Kretek = "Pursuit",
		SpearPasif = "Special Aura",
		Rantai = "Chain Throw",
	}
	local cdTrack = {} -- [plr] = { char, conns, ends, active }

	-- Awal ronde karakter killer baru spawn: animasi/atribut bawaan game bisa terbaca sebagai pemakaian skill
	-- sehingga langsung muncul CD. Kejadian dalam beberapa detik pertama setelah spawn diabaikan.
	local CD_SPAWN_GRACE = 10
	local cdSpawnAt = {}
	local function cdWatchSpawn(p)
		track(p.CharacterAdded:Connect(function() cdSpawnAt[p] = os.clock() end))
	end
	for _, p in ipairs(Players:GetPlayers()) do cdWatchSpawn(p) end
	track(Players.PlayerAdded:Connect(cdWatchSpawn))
	track(Players.PlayerRemoving:Connect(function(p) cdSpawnAt[p] = nil end))

	local function cdKillerKey(plr)
		local sel = plr:GetAttribute("SelectedKiller")
		if not sel then
			local sv = plr:FindFirstChild("SelectedKiller")
			if sv then pcall(function() sel = sv.Value end) end
		end
		if sel == nil or tostring(sel) == "" then
			local c0 = plr.Character
			if c0 then sel = c0:GetAttribute("SelectedKiller") or c0:GetAttribute("MorphedKiller") end
		end
		local l = string.lower(tostring(sel or ""))
		if l:find("abys") then return "ABYS"
		elseif l:find("hidden") then return "HIDDEN"
		elseif l:find("slasher") then return "SLASHER"
		elseif l:find("veil") then return "VEIL"
		elseif l:find("butcher") or l:find("bucther") then return "BUTCHER"
		elseif l:find("jeff") then return "JEFF"
		elseif l:find("mask") then return "MASKED"
		elseif l:find("stalk") then return "STALKER"
		elseif l:find("cure") or l:find("plague") or l:find("doctor") then return "CURE" end
		-- SelectedKiller kosong: kenali dari attribute karakter
		local ch = plr.Character
		if ch then
			if ch:GetAttribute("StalkStage") ~= nil or ch:GetAttribute("EvolveStage") ~= nil or ch:GetAttribute("Stage") ~= nil then return "STALKER" end
			if ch:GetAttribute("Mask") ~= nil then return "MASKED" end
			-- Cure dikenali dari item/attribute (SelectedKiller sering cuma "Killer")
			if ch:FindFirstChild("Flask") or ch:FindFirstChild("Curetool") or ch:GetAttribute("corpsecharge") ~= nil
				or ch:GetAttribute("prepareflask") ~= nil or ch:GetAttribute("injecting") ~= nil or ch:GetAttribute("cureinject") ~= nil then return "CURE" end
			-- item belum dipegang: cek Backpack (Flask/Curetool/Syringe)
			local bp = plr:FindFirstChildOfClass("Backpack")
			if bp then
				for _, it in ipairs(bp:GetChildren()) do
					local nm = string.lower(it.Name)
					if nm:find("flask", 1, true) or nm:find("curetool", 1, true) or nm:find("syringe", 1, true) then return "CURE" end
				end
			end
			for _, it in ipairs(ch:GetChildren()) do
				if it:IsA("Tool") then
					local nm = string.lower(it.Name)
					if nm:find("flask", 1, true) or nm:find("syringe", 1, true) or nm:find("cure", 1, true) then return "CURE" end
				end
			end
			if ch:GetAttribute("Mask") ~= nil then return "MASKED" end
			if ch:GetAttribute("StalkerStage2Remaining") ~= nil or ch:GetAttribute("Stage") ~= nil or ch:GetAttribute("StalkStage") ~= nil
				or ch:GetAttribute("EvolveStage") ~= nil or ch:FindFirstChild("Chainsaw") or ch:FindFirstChild("Stalker") then return "STALKER" end
			if ch:GetAttribute("Frenzy") ~= nil or ch:GetAttribute("FrenzyEnding") ~= nil then return "JEFF" end
		end
		if l == "killer" or l == "the killer" then return "JEFF" end
		return nil
	end

	local function cdDrop(plr)
		local t = cdTrack[plr]
		if not t then return end
		for _, c in ipairs(t.conns) do pcall(function() c:Disconnect() end) end
		cdTrack[plr] = nil
	end

	local function cdDropAll()
		for plr in pairs(cdTrack) do cdDrop(plr) end
	end

	local function cdStart(t, skill, duration)
		if t.plr and os.clock() - (cdSpawnAt[t.plr] or -math.huge) < CD_SPAWN_GRACE then return end
		t.active[skill] = false
		t.ends[skill] = os.clock() + duration
		t.total[skill] = duration
	end

	local cdLeapRemoteOK = false
	local function cdBind(plr, ch)
		local t = cdTrack[plr]
		if t and t.char == ch then return t end
		cdDrop(plr)
		t = { plr = plr, char = ch, conns = {}, ends = {}, active = {}, total = {} }
		cdTrack[plr] = t

		local hum = ch:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if animator then
			t.conns[#t.conns + 1] = animator.AnimationPlayed:Connect(function(track)
				local id = string.match(tostring(track.Animation and track.Animation.AnimationId or ""), "%d+")
				local info = id and CD_ANIMS[id]
				if info and cdKillerKey(plr) == info[1] then
					cdStart(t, info[2], info[3])
				end
			end)
		end

		-- Cure: Plague Flask CD 15 dtk saat flask dilempar / charge selesai tanpa flask
		t.conns[#t.conns + 1] = ch.ChildRemoved:Connect(function(c)
			if c.Name == "Flask" or c.Name == "Curetool" then cdStart(t, "Flask", 15) end
		end)
		local lastPrep = ch:GetAttribute("prepareflask") == true
		t.conns[#t.conns + 1] = ch:GetAttributeChangedSignal("prepareflask"):Connect(function()
			local isPrep = ch:GetAttribute("prepareflask") == true
			if lastPrep and not isPrep and not ch:FindFirstChild("Flask") and not ch:FindFirstChild("Curetool") then
				cdStart(t, "Flask", 15)
			end
			lastPrep = isPrep
		end)

		local lastMist = ch:GetAttribute("LakeMist")
		local lastPursuit = ch:GetAttribute("PursuitStartup")
		local lastSpecial = ch:GetAttribute("special")
		t.hits, t.hp, t.throwAt, t.throwCounted = 0, setmetatable({}, { __mode = "k" }), -math.huge, true
		if lastSpecial == true then t.hits = 2 end
		t.conns[#t.conns + 1] = ch.AttributeChanged:Connect(function(attr)
			if attr == "LakeMist" then
				local v = ch:GetAttribute("LakeMist")
				if v == true then
					t.active.LakeMist = true
					t.ends.LakeMist = 0
				elseif v == false and (lastMist == true or t.active.LakeMist) then
					cdStart(t, "LakeMist", 30)
				end
				lastMist = v
			elseif attr == "PursuitStartup" then
				local v = ch:GetAttribute("PursuitStartup")
				if v == true and lastPursuit ~= true then cdStart(t, "Kretek", 80) end
				lastPursuit = v
			elseif attr == "special" then
				local v = ch:GetAttribute("special")
				if v == true then
					t.hits = 2          -- special aura siap
				else
					t.hits = 0          -- special aura sudah keluar -> counter kembali 0
				end
				lastSpecial = v
			elseif attr == "spearmode" then
				local v = ch:GetAttribute("spearmode")
				if v == true then
					t.spearOn = true
					t.throwAt = os.clock()
				elseif t.spearOn then
					-- lemparan spear: jendela 6 detik untuk mendeteksi survivor kena
					t.spearOn = false
					t.throwAt = os.clock()
					t.throwCounted = false
				end
			end
		end)
		return t
	end

	-- Cure: Plague Flask CD dari remote ReplicatedStorage.Remotes.Killers.Cure.ThrowFlask (jalan walau animasi/attribute tidak terdeteksi)
	task.spawn(function()
		pcall(function()
			local rs = game:GetService("ReplicatedStorage")
			local remotes = rs:WaitForChild("Remotes", 15)
			local killers = remotes and remotes:WaitForChild("Killers", 10)
			local cure = killers and killers:WaitForChild("Cure", 10)
			local tf = cure and cure:WaitForChild("ThrowFlask", 10)
			if not tf or not tf:IsA("RemoteEvent") then return end
			local lastThrow = 0
			track(tf.OnClientEvent:Connect(function(...)
				if unloaded then return end
				local now = os.clock()
				if now - lastThrow < 1 then return end
				lastThrow = now
				-- cari pelempar dari argumen (Player / karakter), kalau tidak ada pakai killer Cure yang sedang ada
				local target
				for _, a in ipairs({ ... }) do
					if typeof(a) == "Instance" then
						local p = a:IsA("Player") and a or Players:GetPlayerFromCharacter(a)
						if p and cdTrack[p] then target = cdTrack[p] break end
					end
				end
				if not target then
					for plr, t in pairs(cdTrack) do
						if cdKillerKey(plr) == "CURE" then target = t break end
					end
				end
				if target then cdStart(target, "Flask", 15) end
			end))
		end)
	end)

	-- Hidden: Leap CD 24 dtk dari remote ReplicatedStorage.Remotes.Killers.Hidden.Leap
	task.spawn(function()
		pcall(function()
			local rs = game:GetService("ReplicatedStorage")
			local remotes = rs:WaitForChild("Remotes", 15)
			local killers = remotes and remotes:WaitForChild("Killers", 10)
			local hidden = killers and killers:WaitForChild("Hidden", 10)
			local lp = hidden and hidden:WaitForChild("Leap", 10)
			if not lp or not lp:IsA("RemoteEvent") then return end
			cdLeapRemoteOK = true
			local lastLeap = 0
			track(lp.OnClientEvent:Connect(function(...)
				if unloaded then return end
				local now = os.clock()
				if now - lastLeap < 1 then return end
				lastLeap = now
				local target
				for _, a in ipairs({ ... }) do
					if typeof(a) == "Instance" then
						local p = a:IsA("Player") and a or Players:GetPlayerFromCharacter(a)
						if p and cdTrack[p] then target = cdTrack[p] break end
					end
				end
				if not target then
					for plr, t in pairs(cdTrack) do
						if cdKillerKey(plr) == "HIDDEN" then target = t break end
					end
				end
				if target then cdStart(target, "Leap", 24) end
			end))
		end)
	end)

	-- hitung spear kena survivor: hitbox projectile spear benar-benar menyentuh part survivor
	local spearProj, spearHit = {}, setmetatable({}, { __mode = "k" })
	local function isCharModel(inst)
		local m = inst
		while m and m ~= workspace do
			if m:IsA("Model") and Players:GetPlayerFromCharacter(m) then return true end
			m = m.Parent
		end
		return false
	end
	local function addProjectile(d)
		if not (d:IsA("BasePart") or d:IsA("Model")) then return end
		local n = d.Name:lower()
		if not (n:find("spear", 1, true) or n:find("projectile", 1, true)) then return end
		if isCharModel(d) then return end
		if d:IsA("BasePart") and d.Parent and d.Parent:IsA("Model") then
			local pn = d.Parent.Name:lower()
			if pn:find("spear", 1, true) or pn:find("projectile", 1, true) then return end
		end
		spearProj[d] = { born = os.clock(), pos = nil, still = 0 }
	end
	track(workspace.DescendantAdded:Connect(function(d) pcall(addProjectile, d) end))

	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.MaxParts = 8
	local function cdPollSpear(t)
		if not t then return end
		if (t.hits or 0) >= 2 then return end
		if os.clock() - (t.throwAt or -math.huge) > 4 then return end
		local survChars = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP or true then
				if p.Character and not (p.Team and p.Team.Name == "Killer") then survChars[#survChars + 1] = p.Character end
			end
		end
		if #survChars == 0 then return end
		overlap.FilterDescendantsInstances = survChars
		for proj, info in pairs(spearProj) do
			if not proj.Parent then
				spearProj[proj] = nil
			elseif not spearHit[proj] then
				-- mati/menancap: terlalu tua, atau sudah diam -> tidak dihitung lagi
				local now = os.clock()
				local main = proj:IsA("BasePart") and proj or proj:FindFirstChildWhichIsA("BasePart", true)
				if now - info.born > 2.5 then spearHit[proj] = true; spearProj[proj] = nil; continue end
				if main then
					local pos = main.Position
					if info.pos and (pos - info.pos).Magnitude < 0.15 then
						info.still = info.still + (now - (info.t or now))
					else
						info.still = 0
					end
					info.pos, info.t = pos, now
					if info.still > 0.25 then spearHit[proj] = true; spearProj[proj] = nil; continue end
				end
				local parts = {}
				if proj:IsA("BasePart") then parts[1] = proj
				else
					for _, d in ipairs(proj:GetDescendants()) do
						if d:IsA("BasePart") then parts[#parts + 1] = d end
					end
				end
				for _, part in ipairs(parts) do
					local okQ, hit = pcall(function() return workspace:GetPartsInPart(part, overlap) end)
					if okQ and hit and #hit > 0 then
						spearHit[proj] = true
						t.hits = math.min(2, (t.hits or 0) + 1)
						break
					end
				end
			end
		end
	end

	track(RunService.Heartbeat:Connect(function()
		if next(spearProj) == nil then return end
		for plr, t in pairs(cdTrack) do
			if t and cdKillerKey(plr) == "VEIL" then pcall(cdPollSpear, t) end
		end
	end))


	local butcherTrapEnd = 0
	task.spawn(function()
		local okR, trapRem = pcall(function()
			return game:GetService("ReplicatedStorage").Remotes.Killers.Butcher:WaitForChild("PlaceTrap", 10)
		end)
		if okR and trapRem and trapRem:IsA("RemoteEvent") then
			track(trapRem.OnClientEvent:Connect(function() butcherTrapEnd = os.clock() + 3 end))
		end
	end)

	-- ===== Jeff / "The Killer" (Frenzy Sprint) & Masked (mask) — logika dari cdkiller (Nexara) =====
	-- Frenzy: attribute Frenzy / FrenzyEnding di karakter. Aktif 13 dtk, lalu CD 20 dtk.
	-- Masked: attribute Mask di karakter ("Richard" = tanpa mask). Aktif 60 dtk, lalu CD 30 dtk.
	local MASK_ACTIVE_TIME, MASK_CD_TIME = 60, 30
	local FRENZY_ACTIVE_TIME, FRENZY_CD_TIME = 13, 20

	local function cdSpecialText(key, plr, ch, t, now, sep)
		if key == "CURE" then
			local flask
			if ch:GetAttribute("prepareflask") then
				flask = '<font color="rgb(255,215,0)">CHARGING!</font>'
			else
				local rem = math.ceil((t.ends.Flask or 0) - now)
				flask = rem > 0 and string.format('<font color="rgb(255,68,68)">CD %ds</font>', rem) or '<font color="rgb(0,255,0)">Ready</font>'
			end
			local syr
			if ch:GetAttribute("injecting") or ch:GetAttribute("cureinject") then
				syr = '<font color="rgb(255,215,0)">INJECTING</font>'
			else
				local n = tonumber(ch:GetAttribute("corpsecharge")) or 0
				syr = string.format('<font color="rgb(%s)">%d/4 Zombies</font>', n >= 4 and "0,255,0" or "255,215,0", n)
			end
			return "Plague Flask " .. flask .. (sep or "  ") .. "Corpse Syringe " .. syr
		end
		if key == "STALKER" then
			-- Stalk Mode: Stage 1 -> Hunter Mode (70 dtk) -> Evil's Grasp CD 15 dtk setelah Hunter Mode berakhir
			local st = t.stalk
			if not st then st = { stage = 1, hunterEnd = 0, graspEnd = 0 } t.stalk = st end
			local stage = tonumber(ch:GetAttribute("Stage") or ch:GetAttribute("StalkStage") or ch:GetAttribute("EvolveStage")) or 1
			if stage >= 2 and st.stage < 2 then
				st.hunterEnd, st.graspEnd = now + 70, 0
			elseif stage < 2 and st.stage >= 2 then
				st.hunterEnd, st.graspEnd = 0, now + 15
			end
			st.stage = stage
			local hunterLeft = math.max(0, math.ceil(st.hunterEnd - now))
			local graspCD = math.max(0, math.ceil(st.graspEnd - now))
			local mode
			if stage >= 2 then
				mode = '<font color="rgb(255,215,0)">' .. (hunterLeft > 0 and string.format("HUNTER MODE %ds", hunterLeft) or "HUNTER MODE") .. '</font>'
			elseif (ch:GetAttribute("Speed") or 18.7) <= 10.5 then
				mode = '<font color="rgb(255,215,0)">STALKING</font>'
			else
				mode = '<font color="rgb(200,200,205)">Stage 1</font>'
			end
			local grasp
			if ch:GetAttribute("StalkerGrabArmVisible") == true then
				grasp = '<font color="rgb(255,215,0)">LUNGE GRABBING!</font>'
			elseif graspCD > 0 then
				grasp = string.format('<font color="rgb(255,68,68)">CD %ds</font>', graspCD)
			elseif stage >= 2 then
				grasp = '<font color="rgb(0,255,0)">Ready</font>'
			else
				grasp = '<font color="rgb(200,200,205)">Locked</font>'
			end
			-- untuk panel cooldown (cdRows)
			t.active.Grasp = (stage >= 2 and graspCD <= 0) or nil
			t.ends.Grasp, t.total.Grasp = st.graspEnd, 15
			return "Stalk Mode " .. mode .. (sep or "  ") .. "Evil's Grasp " .. grasp
		end
		if key == "BUTCHER" then
			local attrChain = tonumber(ch:GetAttribute("ChainMove1CD")) or 0
			if attrChain > 0 and t.lastChainAttr ~= attrChain then cdStart(t, "Rantai", attrChain) end
			t.lastChainAttr = attrChain
			local chainCD = math.max(0, math.ceil((t.ends.Rantai or 0) - now))
			local chain
			if ch:GetAttribute("ChainLatched") then
				chain = '<font color="rgb(255,215,0)">HOOKED!</font>'
			elseif chainCD > 0 then
				chain = string.format('<font color="rgb(255,68,68)">CD %ds</font>', chainCD)
			else
				chain = '<font color="rgb(0,255,0)">Ready</font>'
			end
			local trapCount = tonumber(ch:GetAttribute("Beartraps"))
			local cnt = trapCount and (" (" .. trapCount .. ")") or ""
			local trapEndsAt = tonumber(ch:GetAttribute("TrapPlacementEndsAt")) or 0
			if trapEndsAt > 1e6 then
				-- nilai berupa server time: ubah ke sisa detik lalu ke jam os.clock
				local okS, srv = pcall(function() return workspace:GetServerTimeNow() end)
				trapEndsAt = okS and (now + (trapEndsAt - srv)) or 0
			end
			local trap
			if ch:GetAttribute("PlacingTrap") or trapEndsAt > now or butcherTrapEnd > now then
				trap = '<font color="rgb(255,215,0)">PLACING TRAP!</font>' .. cnt
			elseif trapCount and trapCount <= 0 then
				trap = '<font color="rgb(255,68,68)">Empty (0)</font>' .. cnt
			else
				local trapCD = math.max(0, math.ceil(butcherTrapEnd - now))
				if trapCD > 0 then
					trap = string.format('<font color="rgb(255,68,68)">CD %ds</font>', trapCD) .. cnt
				else
					trap = '<font color="rgb(0,255,0)">Ready</font>' .. cnt
				end
			end
			return "Chain Throw " .. chain .. (sep or "  ") .. "Bear Trap " .. trap
		end
		if key == "JEFF" then
			local f = t.frenzy
			if not f then f = { last = false, activeEnd = 0, cdEnd = 0, tick = now } t.frenzy = f end
			-- killer kena stun: hitung mundur Frenzy dibekukan, lalu lanjut setelah stun selesai
			local stunned = false
			do
				local function scan(inst)
					if not inst then return false end
					local okA, attrs = pcall(function() return inst:GetAttributes() end)
					if okA and type(attrs) == "table" then
						for an, av in pairs(attrs) do
							if tostring(an):lower():find("stun", 1, true) and (av == true or (type(av) == "number" and av > 0)) then return true end
						end
					end
					return false
				end
				local hum = ch:FindFirstChildOfClass("Humanoid")
				local sv = hum and hum:FindFirstChild("StunValue")
				local st = ch:GetAttribute("State")
				stunned = scan(ch) or scan(hum) or scan(ch:FindFirstChild("CheckInterractable"))
					or (sv ~= nil and tonumber(sv.Value) ~= nil and sv.Value > 0)
					or (type(st) == "string" and st:lower():find("stun", 1, true) ~= nil)
			end
			local dt = now - (f.tick or now)
			f.tick = now
			if stunned then
				f.wasStunned = true
				if dt > 0 then
					if f.activeEnd > 0 then f.activeEnd = f.activeEnd + dt end
					if f.cdEnd > 0 then f.cdEnd = f.cdEnd + dt end
				end
			elseif f.wasStunned then
				f.wasStunned = false
				f.holdUntil = now + 3 -- game sering menghapus atribut Frenzy saat stun; tetap lanjut hitung mundur sebentar
			end
			local isFrenzy = ch:GetAttribute("Frenzy") == true
			local ending = ch:GetAttribute("FrenzyEnding") == true
			if f.last and not isFrenzy and (stunned or now < (f.holdUntil or 0)) and f.activeEnd > 0 then
				isFrenzy, ending = true, false -- dianggap masih aktif (terjeda karena stun)
			end
			if isFrenzy and not f.last then
				f.last, f.activeEnd, f.cdEnd = true, now + FRENZY_ACTIVE_TIME, 0
			elseif (not isFrenzy or ending) and f.last then
				f.last, f.activeEnd, f.cdEnd = false, 0, now + FRENZY_CD_TIME
			elseif ending and f.cdEnd - now <= 0 then
				f.last, f.activeEnd, f.cdEnd = false, 0, now + FRENZY_CD_TIME
			end
			if isFrenzy and f.activeEnd - now <= 0 then f.activeEnd = now + 5 end
			local activeLeft = math.max(0, math.ceil(f.activeEnd - now))
			local cdLeft = math.max(0, math.ceil(f.cdEnd - now))
			local state
			if isFrenzy or (activeLeft > 0 and not ending) then
				state = '<font color="rgb(255,215,0)">' .. (activeLeft > 0 and ("ACTIVE " .. activeLeft .. "s") or "ACTIVE") .. '</font>'
			elseif ending then
				state = '<font color="rgb(255,68,68)">Fatigue ' .. (cdLeft > 0 and cdLeft or FRENZY_CD_TIME) .. 's</font>'
			elseif cdLeft > 0 then
				state = '<font color="rgb(255,68,68)">' .. cdLeft .. 's</font>'
			else
				state = '<font color="rgb(0,255,0)">Ready</font>'
			end
			if stunned then state = state .. ' <font color="rgb(255,140,0)">(STUN)</font>' end
			return "Frenzy Sprint " .. state
		end

		-- MASKED
		local m = t.mask
		if not m then m = { last = "Richard", activeEnd = 0, cdEnd = 0 } t.mask = m end
		local cur = tostring(ch:GetAttribute("Mask") or "Richard")
		if cur ~= "Richard" and m.last == "Richard" then
			m.last, m.activeEnd, m.cdEnd = cur, now + MASK_ACTIVE_TIME, 0
		elseif cur ~= "Richard" and m.last ~= "Richard" and m.last ~= cur then
			m.last = cur -- ganti mask langsung, timer tetap
		elseif cur == "Richard" and m.last ~= "Richard" then
			m.last, m.activeEnd, m.cdEnd = "Richard", 0, now + MASK_CD_TIME
		end
		-- 60 dtk habis tapi attribute belum kembali ke Richard -> mulai CD dari waktu habis
		if m.activeEnd > 0 and now >= m.activeEnd then
			m.cdEnd = m.activeEnd + MASK_CD_TIME
			m.activeEnd = 0
		end
		local activeLeft = math.max(0, math.ceil(m.activeEnd - now))
		local cdLeft = math.max(0, math.ceil(m.cdEnd - now))
		if cur ~= "Richard" and activeLeft > 0 then
			return string.format('Mask <font color="rgb(255,215,0)">%s %ds</font>', cur, activeLeft)
		elseif cdLeft > 0 then
			return string.format('Mask <font color="rgb(255,68,68)">CD %ds</font>', cdLeft)
		end
		return 'Mask <font color="rgb(0,255,0)">Ready</font>'
	end

	local function cdText(plr, ch, sep)
		local key = cdKillerKey(plr)
		local layout = key and CD_LAYOUT[key]
		if not layout then return nil end
		local t = cdBind(plr, ch)
		local now = os.clock()
		if key == "JEFF" or key == "MASKED" or key == "CURE" or key == "STALKER" or key == "BUTCHER" then return cdSpecialText(key, plr, ch, t, now, sep) end
		local parts = {}
		if key == "VEIL" then
			cdPollSpear(t)
			local sp = tonumber(ch:GetAttribute("Spears"))
			if sp == nil then
				sp = (ch:FindFirstChild("Spear1") and 1 or 0) + (ch:FindFirstChild("Spear2") and 1 or 0)
				if sp == 0 and not (ch:FindFirstChild("spearmanager") or ch:FindFirstChild("Spear1")) then sp = 2 end
			end
			parts[#parts + 1] = string.format('Spear <font color="rgb(%s)">%d/2</font>%s', sp >= 2 and "0,255,0" or "255,215,0", sp,
				ch:GetAttribute("spearmode") == true and " (aim)" or "")
		end
		for _, skill in ipairs(layout) do
			local state
			if skill == "SpearPasif" and not t.active[skill] then
				if ch:GetAttribute("special") == true then
					state = '<font color="rgb(0,255,0)">Ready</font>'
				else
					state = '<font color="rgb(255,215,0)">Waiting</font>'
				end
			elseif t.active[skill] then
				state = '<font color="rgb(255,215,0)">ACTIVE</font>'
			else
				local rem = math.ceil((t.ends[skill] or 0) - now)
				if rem > 0 then
					state = string.format('<font color="rgb(255,68,68)">%ds</font>', rem)
				else
					state = '<font color="rgb(0,255,0)">Ready</font>'
				end
			end
			parts[#parts + 1] = (CD_LABEL[skill] or skill) .. " " .. state
		end
		return table.concat(parts, sep or "  ")
	end

	-- ===================== Item cooldown tracker (port dari Nexara) =====================
	local ItemCD = {}
	local function setItemCD(p, item, dur)
		if p and item then ItemCD[p.Name .. "_" .. item] = os.clock() + (tonumber(dur) or 0) end
	end
	local function getItemCD(p, item)
		local t = p and item and ItemCD[p.Name .. "_" .. item]
		if t and t > os.clock() then return math.ceil(t - os.clock()) end
		return 0
	end
	local function clearItemCD(p)
		local pre = p.Name .. "_"
		for k in pairs(ItemCD) do
			if k:sub(1, #pre) == pre then ItemCD[k] = nil end
		end
	end
	State.GetItemCD = getItemCD

	local ITEM_SOUND_CD = { ["Gate"] = 60, ["WaxBound Candle"] = 35, ["Shadow Clone"] = 60 }
	local function hookItemCD(p)
		local function onChar(char)
			if not char then return end
			clearItemCD(p)
			track(char.AttributeChanged:Connect(function(a)
				if unloaded then return end
				if a == "Parry" and char:GetAttribute("Parry") == true then
					setItemCD(p, "Parrying Dagger", 60)
				elseif a == "ParrySpent" then
					local v = char:GetAttribute("ParrySpent")
					if v == true then setItemCD(p, "Parrying Dagger", 9999)
					elseif v == false then setItemCD(p, "Parrying Dagger", 0) end
				elseif a == "IsHooked" and char:GetAttribute("ParrySpent") ~= true then
					setItemCD(p, "Parrying Dagger", 0)
				end
			end))
			task.spawn(function()
				local hum = char:WaitForChild("Humanoid", 8)
				if not hum then return end
				local last = hum.Health
				track(hum:GetPropertyChangedSignal("Health"):Connect(function()
					local cur = hum.Health
					local tookHit = char:GetAttribute("Knocked") ~= true and cur < last - 1
					last = cur
					if tookHit then
						-- dagger sudah dipakai & menunggu hit killer: setelah kena hit, hitung cooldown normal
						if getItemCD(p, "Parrying Dagger") >= 9000 then setItemCD(p, "Parrying Dagger", 60)
						elseif char:GetAttribute("ParrySpent") ~= true and getItemCD(p, "Parrying Dagger") > 60 then setItemCD(p, "Parrying Dagger", 60) end
						if getItemCD(p, "Gate") >= 58 then setItemCD(p, "Gate", 5) end
						if getItemCD(p, "Shadow Clone") >= 58 then setItemCD(p, "Shadow Clone", 5) end
					end
				end))
				track(hum.Died:Connect(function() clearItemCD(p) end))
			end)
			task.spawn(function()
				local hrp = char:WaitForChild("HumanoidRootPart", 8)
				if hrp then
					track(hrp.ChildRemoved:Connect(function(c)
						if c.Name == "RushVelocity" or c.Name == "RushAttachment" then setItemCD(p, "Riot Shield", 50) end
					end))
				end
			end)
			track(char.ChildRemoved:Connect(function(c)
				if c.Name == "Adrenaline Shot" then setItemCD(p, "Adrenaline Shot", 60) end
			end))
			local function hookItem(c)
				if not c or not (c:IsA("Model") or c:IsA("Tool")) then return end
				local lastUses = tonumber(c:GetAttribute("uses") or c:GetAttribute("Uses"))
				track(c.AttributeChanged:Connect(function(attr)
					if attr == "uses" or attr == "Uses" then
						local cur = tonumber(c:GetAttribute(attr))
						if lastUses and cur and cur < lastUses and c.Name == "WaxBound Candle" then setItemCD(p, "WaxBound Candle", 35) end
						lastUses = cur
					end
				end))
				local function onUsed()
					local cd = ITEM_SOUND_CD[c.Name]
					if cd then
						if getItemCD(p, c.Name) <= 0 then setItemCD(p, c.Name, cd) end
					elseif c.Name == "Parrying Dagger" and getItemCD(p, "Parrying Dagger") <= 0 then
						setItemCD(p, "Parrying Dagger", 60)
					end
				end
				local function hookSound(d)
					if not d:IsA("Sound") or d:GetAttribute("KinonHooked") then return end
					d:SetAttribute("KinonHooked", true)
					track(d:GetPropertyChangedSignal("Playing"):Connect(function() if d.Playing then onUsed() end end))
					track(d.Played:Connect(onUsed))
				end
				for _, d in ipairs(c:GetDescendants()) do hookSound(d) end
				track(c.DescendantAdded:Connect(hookSound))
			end
			for _, c in ipairs(char:GetChildren()) do hookItem(c) end
			track(char.ChildAdded:Connect(hookItem))
			local bpk = p:FindFirstChildOfClass("Backpack")
			if bpk then
				for _, c in ipairs(bpk:GetChildren()) do hookItem(c) end
				track(bpk.ChildAdded:Connect(hookItem))
			end
		end
		if p.Character then task.spawn(onChar, p.Character) end
		track(p.CharacterAdded:Connect(onChar))
	end
	for _, p in ipairs(Players:GetPlayers()) do hookItemCD(p) end
	track(Players.PlayerAdded:Connect(hookItemCD))

	local function itemStatus(p, eq)
		eq = tostring(eq)
		local char = p.Character
		local bpk = p:FindFirstChildOfClass("Backpack")
		local inst = (char and char:FindFirstChild(eq)) or (bpk and bpk:FindFirstChild(eq))
		local qty = ""
		local cd = getItemCD(p, eq)
		if inst then
			if eq:find("Twist") then
				local raw = inst:GetAttribute("shots")
				local base = (raw == nil) and 1 or (tonumber(raw) or 0)
				local total = base + ((inst:GetAttribute("tofHalf") == true) and 0.5 or 0)
				if total <= 0 then qty = " [0 peluru]"
				elseif total % 1 ~= 0 then qty = string.format(" [%.1f peluru]", total)
				else qty = string.format(" [%d peluru]", total) end
				if inst:GetAttribute("tofState") == "cooldown" then
					local dur = tonumber(inst:GetAttribute("tofStateDur")) or 70
					local st = tonumber(inst:GetAttribute("tofStateStart")) or 0
					local rem = math.ceil(dur - (workspace:GetServerTimeNow() - st))
					if rem > 0 then cd = rem end
				end
			else
				local uses = tonumber(inst:GetAttribute("uses") or inst:GetAttribute("Uses") or inst:GetAttribute("charges") or inst:GetAttribute("Charges"))
				local rem = tonumber(inst:GetAttribute("remaining") or inst:GetAttribute("Remaining"))
				if eq:find("Flashlight") and rem then qty = string.format(" [%d%%]", math.clamp(math.floor(rem / 20 * 100), 0, 100))
				elseif uses then qty = string.format(" [%d]", uses)
				elseif rem and rem > 0 then qty = string.format(" [%.0fs]", rem) end
				if (uses and uses <= 0) or (rem and rem <= 0) then
					return eq .. ' <font color="rgb(150,150,150)">Empty</font>'
				end
			end
		end
		if cd >= 9000 then
			return eq .. qty .. ' <font color="rgb(255,68,68)">USED</font>'
		elseif cd > 0 then
			return eq .. qty .. string.format(' <font color="rgb(255,68,68)">CD %ds</font>', cd)
		end
		return eq .. qty .. ' <font color="rgb(0,255,0)">Ready</font>'
	end

	-- ===================== Perk icon =====================
	local perkIconCache = {}
	local function imageOf(inst)
		if not inst then return nil end
		if (inst:IsA("ImageLabel") or inst:IsA("ImageButton")) and inst.Image ~= "" then return inst.Image end
		if (inst:IsA("Decal") or inst:IsA("Texture")) and inst.Texture ~= "" then return inst.Texture end
		for _, a in ipairs({ "Icon", "Image", "ImageId", "IconId", "Thumbnail", "Texture" }) do
			local v = inst:GetAttribute(a)
			if type(v) == "string" and v ~= "" then return v end
			if type(v) == "number" then return "rbxassetid://" .. v end
		end
		if inst:IsA("StringValue") and (inst.Name == "Icon" or inst.Name == "Image") and inst.Value ~= "" then return inst.Value end
		return nil
	end
	local function normName(s) return (tostring(s):lower():gsub("[%s_%p]", "")) end
	local function perkIcon(name)
		local c = perkIconCache[name]
		if c and (c.img or os.clock() - c.t < 8) then return c.img end
		local found
		local rs = game:GetService("ReplicatedStorage")
		local function scan(folder)
			local f = folder and folder:FindFirstChild(name)
			if not f then return end
			found = imageOf(f)
			if not found then
				for _, d in ipairs(f:GetDescendants()) do
					found = imageOf(d)
					if found then break end
				end
			end
		end
		pcall(function()
			scan(rs:FindFirstChild("Perks"))
			if not found then
				local ks = rs:FindFirstChild("Killers")
				if ks then
					for _, k in ipairs(ks:GetChildren()) do
						scan(k:FindFirstChild("Perks"))
						if found then break end
					end
				end
			end
			if not found then
				local pg = LP:FindFirstChild("PlayerGui")
				local want = normName(name)
				for _, gn in ipairs({ "SurvivorPerks", "KillerPerks" }) do
					local g = pg and pg:FindFirstChild(gn)
					if g then
						for _, d in ipairs(g:GetDescendants()) do
							if d:IsA("ImageLabel") and d.Image ~= "" and normName(d.Name) == want then found = d.Image; break end
						end
					end
					if found then break end
				end
			end
		end)
		perkIconCache[name] = { img = found, t = os.clock() }
		return found
	end

	local function hudHost()
		local okG, ui = pcall(function() return gethui and gethui() end)
		if okG and ui then return ui end
		local core = game:GetService("CoreGui")
		if pcall(function() local f = Instance.new("Folder"); f.Parent = core; f:Destroy() end) then return core end
		return LP:WaitForChild("PlayerGui")
	end

	-- ===================== Killer Perks HUD (UI dari hub lain, logika perk = GetPlayerPerks) =====================
	local kpGui, kpFrame, kpBody, kpName, kpMin = nil, nil, nil, nil, false
	local kpOn, kpTimer, kpSig = false, 0, nil
	local KP_W = 200
	local kpNeedRetry = false

	local function kpFindKiller()
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Team and p.Team.Name == "Killer" and p.Character then return p end
		end
		return nil
	end

	local function kpAddRow(text, order, dim)
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, dim and 20 or 24)
		row.BackgroundTransparency = 1
		row.LayoutOrder = order
		row.Parent = kpBody
		if not dim then
			local idx = Instance.new("TextLabel")
			idx.BackgroundTransparency = 1
			idx.Size = UDim2.fromOffset(14, 24)
			idx.Font = Enum.Font.GothamMedium
			idx.Text = tostring(order)
			idx.TextColor3 = Color3.fromRGB(110, 110, 116)
			idx.TextSize = 11
			idx.TextXAlignment = Enum.TextXAlignment.Left
			idx.Parent = row
			local box = Instance.new("Frame")
			box.Position = UDim2.fromOffset(16, 2)
			box.Size = UDim2.fromOffset(20, 20)
			box.BackgroundColor3 = Color3.fromRGB(45, 45, 54)
			box.BorderSizePixel = 0
			box.Parent = row
			Instance.new("UICorner", box).CornerRadius = UDim.new(0, 5)
			local img = perkIcon(text)
			if img then
				local il = Instance.new("ImageLabel")
				il.Size = UDim2.fromScale(1, 1)
				il.BackgroundTransparency = 1
				il.Image = img
				il.ScaleType = Enum.ScaleType.Fit
				il.Parent = box
			else
				kpNeedRetry = true
				local tl = Instance.new("TextLabel")
				tl.Size = UDim2.fromScale(1, 1)
				tl.BackgroundTransparency = 1
				tl.Font = Enum.Font.GothamBold
				tl.TextSize = 9
				tl.TextColor3 = Color3.fromRGB(235, 235, 240)
				local ini = ""
				for w in tostring(text):gmatch("%a+") do ini = ini .. w:sub(1, 1):upper() if #ini >= 2 then break end end
				tl.Text = ini
				tl.Parent = box
			end
		end
		local nm = Instance.new("TextLabel")
		nm.BackgroundTransparency = 1
		nm.Position = UDim2.fromOffset(dim and 0 or 40, 0)
		nm.Size = UDim2.new(1, dim and 0 or -40, 1, 0)
		nm.Font = Enum.Font.GothamMedium
		nm.Text = text
		nm.TextColor3 = dim and Color3.fromRGB(150, 150, 156) or Color3.fromRGB(255, 255, 255)
		nm.TextSize = 12
		nm.TextXAlignment = Enum.TextXAlignment.Left
		nm.TextTruncate = Enum.TextTruncate.AtEnd
		nm.Parent = row
	end

	local function kpRefresh()
		if not kpBody then return end
		local killer = kpFindKiller()
		local perks = {}
		local title = "Waiting..."
		if killer then
			local masked = State.StreamerMode and State.StreamerMode.Enabled
			local kType = killer:GetAttribute("SelectedKiller")
			if kType == nil then
				local sv = killer:FindFirstChild("SelectedKiller")
				if sv then pcall(function() kType = sv.Value end) end
			end
			kType = (kType and tostring(kType) ~= "") and tostring(kType) or "Killer"
			title = kType .. "  <font color=\"rgb(170,170,176)\">" .. (masked and "Kinon" or killer.Name) .. "</font>"
			local ok, list = pcall(function() return _G.KinonGetPlayerPerks and _G.KinonGetPlayerPerks(killer) end)
			if ok and type(list) == "table" then perks = list end
		end
		local sig = title .. "|" .. table.concat(perks, "|")
		if sig == kpSig and not kpNeedRetry then return end
		kpSig = sig
		kpNeedRetry = false
		kpName.Text = title
		for _, c in ipairs(kpBody:GetChildren()) do
			if c:IsA("Frame") then c:Destroy() end
		end
		if not killer then
			kpAddRow("Waiting for killer...", 1, true)
		elseif #perks == 0 then
			kpAddRow("Waiting for perk data...", 1, true)
		else
			for i = 1, math.min(#perks, 6) do kpAddRow(perks[i], i, false) end
		end
	end

	local function kpBuild()
		local host = hudHost()
		kpGui = Instance.new("ScreenGui")
		kpGui.Name = "KinonKillerPerksHUD"
		kpGui.ResetOnSpawn = false
		kpGui.IgnoreGuiInset = true
		kpGui.DisplayOrder = 190
		kpGui.Enabled = false
		kpGui.Parent = host

		local cam = workspace.CurrentCamera
		local vpx = cam and cam.ViewportSize.X or 800
		kpFrame = Instance.new("Frame")
		kpFrame.Name = "MainFrame"
		kpFrame.Size = UDim2.fromOffset(KP_W, 0)
		kpFrame.AutomaticSize = Enum.AutomaticSize.Y
		kpFrame.Position = UDim2.fromOffset(math.max(0, vpx - KP_W - 16), 130)
		kpFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
		kpFrame.BackgroundTransparency = 0.1
		kpFrame.BorderSizePixel = 0
		kpFrame.Parent = kpGui
		Instance.new("UICorner", kpFrame).CornerRadius = UDim.new(0, 8)
		local stroke = Instance.new("UIStroke", kpFrame)
		stroke.Color = Color3.fromRGB(70, 70, 70)
		stroke.Thickness = 1
		local fl = Instance.new("UIListLayout", kpFrame)
		fl.SortOrder = Enum.SortOrder.LayoutOrder

		local header = Instance.new("Frame")
		header.Name = "Header"
		header.Size = UDim2.new(1, 0, 0, 26)
		header.BackgroundTransparency = 1
		header.LayoutOrder = 1
		header.Active = true
		header.Parent = kpFrame

		kpName = Instance.new("TextLabel")
		kpName.BackgroundTransparency = 1
		kpName.Position = UDim2.fromOffset(10, 0)
		kpName.Size = UDim2.new(1, -56, 1, 0)
		kpName.Font = Enum.Font.GothamMedium
		kpName.Text = "Waiting..."
		kpName.RichText = true
		kpName.TextColor3 = Color3.fromRGB(255, 255, 255)
		kpName.TextSize = 12
		kpName.TextXAlignment = Enum.TextXAlignment.Left
		kpName.TextTruncate = Enum.TextTruncate.AtEnd
		kpName.Parent = header

		local function hbtn(x, txt)
			local b = Instance.new("TextButton")
			b.AnchorPoint = Vector2.new(1, 0.5)
			b.Position = UDim2.new(1, x, 0.5, 0)
			b.Size = UDim2.fromOffset(20, 20)
			b.BackgroundTransparency = 1
			b.AutoButtonColor = false
			b.Font = Enum.Font.GothamBold
			b.Text = txt
			b.TextColor3 = Color3.fromRGB(170, 170, 176)
			b.TextSize = 14
			b.ZIndex = 5
			b.Parent = header
			return b
		end
		local closeBtn = hbtn(-6, "x")
		local minBtn = hbtn(-28, "-")

		local divider = Instance.new("Frame")
		divider.Size = UDim2.new(1, -16, 0, 1)
		divider.BackgroundColor3 = Color3.fromRGB(60, 60, 64)
		divider.BorderSizePixel = 0
		divider.LayoutOrder = 2
		divider.Parent = kpFrame

		kpBody = Instance.new("Frame")
		kpBody.Name = "Body"
		kpBody.Size = UDim2.new(1, 0, 0, 0)
		kpBody.AutomaticSize = Enum.AutomaticSize.Y
		kpBody.BackgroundTransparency = 1
		kpBody.LayoutOrder = 3
		kpBody.Parent = kpFrame
		local pad = Instance.new("UIPadding", kpBody)
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 5), UDim.new(0, 5)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
		local bl = Instance.new("UIListLayout", kpBody)
		bl.SortOrder = Enum.SortOrder.LayoutOrder
		bl.Padding = UDim.new(0, 1)

		minBtn.MouseButton1Click:Connect(function()
			kpMin = not kpMin
			kpBody.Visible = not kpMin
			divider.Visible = not kpMin
			minBtn.Text = kpMin and "+" or "-"
		end)
		closeBtn.MouseButton1Click:Connect(function()
			kpOn = false
			kpGui.Enabled = false
			State.ESPPlayer.MainPlayer = false
		end)

		local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
		header.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging, dragInput = true, input
				dragStart = Vector2.new(input.Position.X, input.Position.Y)
				startPos = Vector2.new(kpFrame.Position.X.Offset, kpFrame.Position.Y.Offset)
			end
		end)
		track(UserInputService.InputChanged:Connect(function(input)
			if not dragging then return end
			if input.UserInputType == Enum.UserInputType.MouseMovement
				or (input.UserInputType == Enum.UserInputType.Touch and input == dragInput) then
				local d = Vector2.new(input.Position.X, input.Position.Y) - dragStart
				local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(800, 600)
				kpFrame.Position = UDim2.fromOffset(
					math.clamp(startPos.X + d.X, 0, math.max(0, vp.X - KP_W)),
					math.clamp(startPos.Y + d.Y, 0, math.max(0, vp.Y - 30)))
			end
		end))
		track(UserInputService.InputEnded:Connect(function(input)
			if input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
		end))
		track({ Disconnect = function() if kpGui then pcall(function() kpGui:Destroy() end) end end })
	end

	State.PlayerListToggle = function(on)
		kpOn = on == true
		if not kpGui or not kpGui.Parent then
			local okB, errB = pcall(kpBuild)
			if not okB then warn("[Kinon] Killer Perks HUD gagal dibuat: " .. tostring(errB)) end
		end
		if not kpGui then return end
		kpGui.Enabled = kpOn
		kpSig, kpTimer = nil, 0
		if kpOn then pcall(kpRefresh) end
	end

	track(RunService.Heartbeat:Connect(function(dt)
		if unloaded or not kpOn then return end
		kpTimer = kpTimer + dt
		if kpTimer < 1 then return end
		kpTimer = 0
		pcall(kpRefresh)
	end))

	local topSkillGui = Instance.new("ScreenGui")
	topSkillGui.Name = "KinonTopKillerSkill"
	topSkillGui.ResetOnSpawn = false
	topSkillGui.IgnoreGuiInset = true
	topSkillGui.DisplayOrder = 180
	topSkillGui.Enabled = false
	topSkillGui.Parent = hudHost()
	local topSkillLbl = Instance.new("TextLabel")
	topSkillLbl.Name = "Text"
	topSkillLbl.AnchorPoint = Vector2.new(0.5, 0)
	topSkillLbl.Position = UDim2.new(0.5, 0, 0, 40)
	topSkillLbl.Size = UDim2.fromOffset(600, 22)
	topSkillLbl.BackgroundTransparency = 1
	topSkillLbl.TextColor3 = Color3.new(1, 1, 1)
	topSkillLbl.TextStrokeTransparency = 0.4
	topSkillLbl.Font = Enum.Font.GothamMedium
	topSkillLbl.TextSize = 14
	topSkillLbl.TextXAlignment = Enum.TextXAlignment.Center
	topSkillLbl.TextYAlignment = Enum.TextYAlignment.Center
	topSkillLbl.TextWrapped = true
	topSkillLbl.RichText = true
	topSkillLbl.Parent = topSkillGui

	local lastTopCheck = 0
	track(RunService.Heartbeat:Connect(function()
		if unloaded then return end
		local now = os.clock()
		if now - lastTopCheck < 0.2 then return end
		lastTopCheck = now
		local cfg = State.ESPPlayer
		if not cfg or not cfg.ShowCooldown then
			topSkillGui.Enabled = false
			return
		end
		local ok, text = pcall(function()
			for _, p in ipairs(Players:GetPlayers()) do
				local isKillerTeam = p.Team and string.find(string.lower(p.Team.Name), "kill", 1, true) ~= nil
				if (isKillerTeam or (not p.Team and cdKillerKey(p) ~= nil)) and p.Character then
					local hum = p.Character:FindFirstChildOfClass("Humanoid")
					if hum and hum.Health > 0 then
						local raw = cdText(p, p.Character, " | ")
						if raw and raw ~= "" then return raw end
						local sel = p:GetAttribute("SelectedKiller")
						if sel and tostring(sel) ~= "" then return "Killer: " .. tostring(sel) end
						return "Killer skills: Waiting"
					end
				end
			end
			for _, bot in ipairs(State.BotTargetUtil.GetKillerModels()) do
				local hum = bot:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then
					local raw = cdText(bot, bot, " | ")
					if raw and raw ~= "" then return raw end
					local sel = bot:GetAttribute("SelectedKiller") or bot:GetAttribute("MorphedKiller") or bot.Name
					return "Killer: " .. tostring(sel)
				end
			end
			return "Killer skills: Waiting killer"
		end)
		if not ok or not text then text = "Killer skills: Waiting killer" end
		topSkillLbl.Text = text
		topSkillGui.Enabled = true
	end))


	-- ===== Panel cooldown killer gaya Kinon (draggable, kartu gelap + progress bar) =====
	local function cdRows(plr, ch)
		local key = cdKillerKey(plr)
		local layout = key and CD_LAYOUT[key]
		if not layout then return nil end
		local t = cdBind(plr, ch)
		local now = os.clock()
		local rows = {}
		for _, skill in ipairs(layout) do
			local row = { name = CD_LABEL[skill] or skill }
			if t.active[skill] then
				row.state, row.text, row.frac = "active", "ACTIVE", 1
			else
				local remain = (t.ends[skill] or 0) - now
				if remain > 0 then
					row.state, row.text = "cd", string.format("%ds", math.ceil(remain))
					row.frac = math.clamp(1 - remain / (t.total[skill] or remain), 0, 1)
				else
					row.state, row.text, row.frac = "ready", "Ready", 1
				end
			end
			rows[#rows + 1] = row
		end
		return rows
	end


	local panel = { gui = nil, frame = nil, head = nil, rows = {}, acc = 0, conns = {}, pos = UDim2.new(0, 14, 0.38, 0) }
	local PANEL_COL = {
		ready = Color3.fromRGB(0, 255, 120), cd = Color3.fromRGB(255, 68, 68), active = Color3.fromRGB(255, 215, 0),
	}

	local function panelParent()
		local ok, ui = pcall(function() return gethui and gethui() end)
		if ok and ui then return ui end
		local core = game:GetService("CoreGui")
		if pcall(function() local f = Instance.new("Folder"); f.Parent = core; f:Destroy() end) then return core end
		return LP:WaitForChild("PlayerGui")
	end

	local function panelDestroy()
		if panel.gui then pcall(function() panel.gui:Destroy() end) end
		panel.gui, panel.frame, panel.head, panel.rows = nil, nil, nil, {}
	end

	local function panelBuild()
		panelDestroy()
		local gui = Instance.new("ScreenGui")
		gui.Name = "KinonKillerCooldown"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.Parent = panelParent()

		local frame = Instance.new("Frame")
		frame.Name = "Frame"
		frame.Size = UDim2.fromOffset(176, 40)
		frame.Position = panel.pos
		frame.BackgroundColor3 = Color3.new(1, 1, 1)
		frame.BackgroundTransparency = 0.02
		frame.BorderSizePixel = 0
		frame.Active = true
		frame.ZIndex = 150
		frame.Parent = gui
		Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 9)
		local stroke = Instance.new("UIStroke", frame)
		stroke.Color = Color3.fromRGB(90, 90, 90); stroke.Thickness = 1; stroke.Transparency = 0.12
		local grad = Instance.new("UIGradient", frame)
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 34, 34)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 8, 8)),
		})
		grad.Rotation = 90

		local head = Instance.new("TextLabel")
		head.Name = "Head"; head.BackgroundTransparency = 1
		head.Position = UDim2.fromOffset(10, 5); head.Size = UDim2.new(1, -20, 0, 14)
		head.Font = Enum.Font.GothamBold; head.TextSize = 10
		head.TextXAlignment = Enum.TextXAlignment.Left
		head.TextColor3 = Color3.fromRGB(170, 170, 170)
		head.Text = "KILLER COOLDOWN"; head.ZIndex = 151; head.Parent = frame

		-- drag (mouse & touch)
		local dragging, startPos, startInput
		frame.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging, startInput = true, input
				startPos = Vector2.new(input.Position.X, input.Position.Y)
				panel.dragOrigin = frame.AbsolutePosition
			end
		end)
		panel.conns[#panel.conns + 1] = UserInputService.InputChanged:Connect(function(input)
			if not dragging then return end
			if input.UserInputType == Enum.UserInputType.MouseMovement or input == startInput then
				local d = Vector2.new(input.Position.X, input.Position.Y) - startPos
				local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(800, 600)
				local sz = frame.AbsoluteSize
				frame.Position = UDim2.fromOffset(
					math.clamp(panel.dragOrigin.X + d.X, 0, math.max(0, vp.X - sz.X)),
					math.clamp(panel.dragOrigin.Y + d.Y, 0, math.max(0, vp.Y - sz.Y)))
				panel.pos = frame.Position
			end
		end)
		panel.conns[#panel.conns + 1] = UserInputService.InputEnded:Connect(function(input)
			if input == startInput or input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
		end)

		panel.gui, panel.frame, panel.head = gui, frame, head
	end

	local function panelRow(i)
		local r = panel.rows[i]
		if r then return r end
		local y = 22 + (i - 1) * 24
		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1; name.Position = UDim2.fromOffset(10, y); name.Size = UDim2.new(1, -70, 0, 14)
		name.Font = Enum.Font.GothamBold; name.TextSize = 11; name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextColor3 = Color3.new(1, 1, 1); name.ZIndex = 151; name.Parent = panel.frame
		local st = Instance.new("TextLabel")
		st.BackgroundTransparency = 1; st.Position = UDim2.new(1, -62, 0, y); st.Size = UDim2.fromOffset(52, 14)
		st.Font = Enum.Font.GothamBold; st.TextSize = 11; st.TextXAlignment = Enum.TextXAlignment.Right
		st.ZIndex = 151; st.Parent = panel.frame
		local track = Instance.new("Frame")
		track.BackgroundColor3 = Color3.fromRGB(55, 55, 55); track.BorderSizePixel = 0
		track.Position = UDim2.fromOffset(10, y + 16); track.Size = UDim2.new(1, -20, 0, 3); track.ZIndex = 151
		track.Parent = panel.frame
		Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
		local bar = Instance.new("Frame")
		bar.BorderSizePixel = 0; bar.Size = UDim2.fromScale(1, 1); bar.ZIndex = 152; bar.Parent = track
		Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
		r = { name = name, st = st, track = track, bar = bar }
		panel.rows[i] = r
		return r
	end

	local function panelUpdate()
		local want = false -- panel berlatar dimatikan; HUD cooldown = teks di atas layar
		if not want then
			if panel.gui then panelDestroy() end
			return
		end
		if not panel.gui or not panel.gui.Parent then panelBuild() end

		local rows, kname
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LP and plr.Team and plr.Team.Name == "Killer" and plr.Character then
				rows = cdRows(plr, plr.Character)
				if rows then
					kname = cdKillerKey(plr)
					break
				end
			end
		end
		if not rows then
			panel.frame.Visible = false
			return
		end
		panel.frame.Visible = true
		panel.head.Text = "KILLER  \226\128\162  " .. tostring(kname)
		for i, row in ipairs(rows) do
			local r = panelRow(i)
			local col = PANEL_COL[row.state]
			r.name.Text = row.name; r.name.Visible = true
			r.st.Text = row.text; r.st.TextColor3 = col; r.st.Visible = true
			r.track.Visible = true
			r.bar.BackgroundColor3 = col
			r.bar.Size = UDim2.fromScale(row.frac, 1)
		end
		for i = #rows + 1, #panel.rows do
			local r = panel.rows[i]
			r.name.Visible, r.st.Visible, r.track.Visible = false, false, false
		end
		panel.frame.Size = UDim2.fromOffset(176, 26 + #rows * 24)
	end

	panel.conns[#panel.conns + 1] = RunService.Heartbeat:Connect(function(dt)
		panel.acc = panel.acc + dt
		if panel.acc < 0.1 then return end
		panel.acc = 0
		pcall(panelUpdate)
	end)

	State.CDPanelObj = { Destroy = function()
		for _, c in ipairs(panel.conns) do pcall(function() c:Disconnect() end) end
		panel.conns = {}
		panelDestroy()
	end }

	local Class = {}
	Class.__index = Class

	function Class.new()
		local self = setmetatable({}, Class)
		self.Settings = table.clone(DEFAULT_CFG)
		self.Palette = table.clone(DEFAULT_COLORS)
		self._loop = nil
		self.Hooks = setmetatable({}, { __mode = "k" })
		self._botsSeen = {}

		for _, p in ipairs(Players:GetPlayers()) do self:_bindPlayer(p) end
		track(Players.PlayerAdded:Connect(function(p) self:_bindPlayer(p) end))
		track(Players.PlayerRemoving:Connect(function(p)
			self:_cleanup(p.Character); self.Hooks[p] = nil
		end))
		return self
	end

	function Class:_watchHooks(plr, ch)
		local last = ch:GetAttribute("IsHooked") == true
		if last and (self.Hooks[plr] or 0) == 0 then self.Hooks[plr] = 1 end
		local lastAt = 0
		track(ch:GetAttributeChangedSignal("IsHooked"):Connect(function()
			local now = ch:GetAttribute("IsHooked") == true
			if now and not last and os.clock() - lastAt > 1 then
				lastAt = os.clock()
				self.Hooks[plr] = (self.Hooks[plr] or 0) + 1
				if self.Settings.Enabled then pcall(function() self:_tick() end) end
			end
			last = now
		end))
	end

	function Class:_hookCount(plr)
		local ch = plr.Character
		local v = (ch and ch:GetAttribute("HookCount")) or plr:GetAttribute("HookCount")
		if type(v) == "number" then return math.max(0, math.floor(v)) end
		return self.Hooks[plr] or 0
	end

	function Class:_bindPlayer(plr)
		if plr.Character then self:_watchHooks(plr, plr.Character) end
		track(plr.CharacterAdded:Connect(function(ch)
			self.Hooks[plr] = nil
			self:_watchHooks(plr, ch)
			task.wait(0.2)
			self:_cleanup(ch)
			if self.Settings.Enabled then pcall(function() self:_tick() end) end
		end))
		track(plr:GetPropertyChangedSignal("Team"):Connect(function()
			if self.Settings.Enabled then pcall(function() self:_tick() end) end
		end))
	end

	function Class:_cleanup(ch)
		if not ch then return end
		for _, n in ipairs({ "PEH", "KEH", "PE_Text", "KE_Text", "PE_Hook", "KillerWarn", "PE_TextB", "PE_TextI", "KE_TextB", "KE_TextI" }) do
			local o = ch:FindFirstChild(n)
			if o then o:Destroy() end
		end
	end

	function Class:_clearWarn()
		local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		local old = hrp and hrp:FindFirstChild("KillerWarn")
		if old then old:Destroy() end
	end

	function Class:_killerWarn()
		local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		if not hrp or U.Role() ~= "Survivor" or not self.Settings.KillerWarn then
			self:_clearWarn(); return
		end
		local nearest = math.huge
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP and p.Team and p.Team.Name == "Killer" and p.Character then
				local h = p.Character:FindFirstChild("HumanoidRootPart")
				if h then
					local d = (h.Position - hrp.Position).Magnitude
					if d < nearest then nearest = d end
				end
			end
		end
		for _, bot in ipairs(State.BotTargetUtil.GetKillerModels()) do
			local h = bot:FindFirstChild("HumanoidRootPart")
			if h then
				local d = (h.Position - hrp.Position).Magnitude
				if d < nearest then nearest = d end
			end
		end
		if nearest <= 80 then
			local bb = hrp:FindFirstChild("KillerWarn")
			if not bb then
				bb = Instance.new("BillboardGui")
				bb.Name = "KillerWarn"; bb.Size = UDim2.new(0, 30, 0, 30)
				bb.AlwaysOnTop = true; bb.StudsOffset = Vector3.new(0, 4, 0)
				bb.Parent = hrp
				local lbl = Instance.new("TextLabel", bb)
				lbl.Name = "WarnText"; lbl.Size = UDim2.new(1, 0, 1, 0)
				lbl.BackgroundTransparency = 1; lbl.TextScaled = true
				lbl.TextStrokeTransparency = 0
				lbl.Font = Enum.Font.GothamBlack
			end
			local w = bb:FindFirstChild("WarnText")
			if w then
				if nearest <= 40 then w.Text = "!!"; w.TextColor3 = Color3.fromRGB(255, 0, 0)
				else w.Text = "!"; w.TextColor3 = Color3.fromRGB(255, 255, 0) end
			end
		else
			self:_clearWarn()
		end
	end

	function Class:_tick()
		if not self.Settings.Enabled then return end
		self:_killerWarn()
		local S, P = self.Settings, self.Palette

		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LP and plr.Character then
				local ch = plr.Character
				local killer = plr.Team and plr.Team.Name == "Killer"

				local clearNames = killer and { "PEH", "PE_Text", "PE_Hook", "PE_TextB", "PE_TextI" } or { "KEH", "KE_Text", "KE_TextB", "KE_TextI" }
				for _, n in ipairs(clearNames) do
					local o = ch:FindFirstChild(n); if o then o:Destroy() end
				end

				local want = killer and S.ShowKiller or (not killer and S.ShowPlayer)
				local tag = killer and "KE_Text" or "PE_Text"
				local hlName = killer and "KEH" or "PEH"
				local color = killer and P.Killer or P.Player

				local stText, stColor, hpFrac
				if not killer then
					stText, stColor, hpFrac = U.Status(ch, P)
					if stColor then color = stColor end
					if not S.ShowStatus then stText = nil end
				end

				if want then
					local hrp = ch:FindFirstChild("HumanoidRootPart")
					local dist = hrp and math.floor(U.Dist(hrp.Position)) or nil

					if S.HLFill or S.HLOutline then
						local hl = ch:FindFirstChild(hlName)
						if not hl then
							hl = Instance.new("Highlight")
							hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
							hl.Name = hlName; hl.Parent = ch
						end
						hl.FillColor = color; hl.OutlineColor = color
						hl.FillTransparency = S.HLFill and 0.7 or 1
						hl.OutlineTransparency = (S.HLOutline or S.HLFill) and 0 or 1
					else
						local hl = ch:FindFirstChild(hlName)
						if hl then hl:Destroy() end
					end

					local name, icon, itemName
					if S.ShowName then
						name = State.StreamerMode.Enabled and "Kinon" or plr.Name
						if killer then
							local sel = plr:GetAttribute("SelectedKiller")
							if not sel then
								local sv = plr:FindFirstChild("SelectedKiller")
								if sv then pcall(function() sel = sv.Value end) end
							end
							if sel and tostring(sel) ~= "" then name = tostring(sel) end
							-- buang kata dobel berurutan ("Veil Veil" -> "Veil", "A B A B" -> "A B")
							do
								local words = {}
								for w in tostring(name):gmatch("%S+") do words[#words + 1] = w end
								local n = #words
								if n >= 2 and n % 2 == 0 then
									local same = true
									for i = 1, n / 2 do if words[i] ~= words[i + n / 2] then same = false; break end end
									if same then words = { table.unpack(words, 1, n / 2) } end
								end
								local out = {}
								for _, w in ipairs(words) do
									if out[#out] ~= w then out[#out + 1] = w end
								end
								name = table.concat(out, " ")
							end
						end
					end
					if not killer and S.ShowItem then
						local eq = plr:GetAttribute("EquippedItem")
						if not eq or eq == "" then
							local tool = ch:FindFirstChildOfClass("Tool")
							eq = tool and tool.Name or nil
						end
						if eq and eq ~= "" then
							itemName = tostring(eq)
							icon = U.ItemIcon(eq, plr)
						end
					end

					local hooks = (not killer and S.HookCounter) and self:_hookCount(plr) or nil
					local cdStr = nil -- cooldown killer hanya tampil di HUD, bukan di ESP
					if not (killer and S.ShowCooldown) then cdDrop(plr) end
					local oldHead = ch:FindFirstChild("KillerCDText")
					if oldHead then oldHead:Destroy() end

					-- hapus sisa panel lama (hindari nama dobel)
					local oldI = ch:FindFirstChild(tag .. "I"); if oldI then oldI:Destroy() end
					if not icon and itemName then
						name = name and (name .. " | " .. itemName) or itemName
					end
					if not hrp or (not name and not stText and not cdStr and hooks == nil and not icon and not S.ShowDist) then
						local e = ch:FindFirstChild(tag); if e then e:Destroy() end
					else
						U.Card(ch, tag, {
							adornee = hrp, name = name,
							nameColor = color,
							status = stText, statusColor = stColor, hook = hooks, cd = cdStr,
							dist = S.ShowDist and dist or nil, icon = icon,
						})
					end
					local oldBar = ch:FindFirstChild(tag .. "B"); if oldBar then oldBar:Destroy() end
					local oldHook = ch:FindFirstChild("PE_Hook")
					if oldHook then oldHook:Destroy() end
				else
					local h = ch:FindFirstChild(hlName); if h then h:Destroy() end
					local t = ch:FindFirstChild(tag); if t then t:Destroy() end
					for _, sfx in ipairs({ "I", "B" }) do
						local x = ch:FindFirstChild(tag .. sfx); if x then x:Destroy() end
					end
					local hk = ch:FindFirstChild("PE_Hook"); if hk then hk:Destroy() end
				end
			end
		end

		local activeBots = {}
		for _, bot in ipairs(State.BotTargetUtil.GetAll()) do
			local hum = bot:FindFirstChildOfClass("Humanoid")
			local hrp = bot:FindFirstChild("HumanoidRootPart")
			if hum and hrp and hum.Health > 0 and bot ~= LP.Character then
				activeBots[bot] = true
				local killer = State.BotTargetUtil.IsKillerModel(bot)
				local want = killer and S.ShowKiller or (not killer and S.ShowPlayer)
				local tag = killer and "KE_Text" or "PE_Text"
				local hlName = killer and "KEH" or "PEH"
				local oppositeTag = killer and "PE_Text" or "KE_Text"
				local oppositeHL = killer and "PEH" or "KEH"
				for _, oldName in ipairs({ oppositeTag, oppositeHL }) do
					local old = bot:FindFirstChild(oldName)
					if old then old:Destroy() end
				end
				local color = killer and P.Killer or P.Player
				local stText, stColor
				if not killer then
					stText, stColor = U.Status(bot, P)
					if stColor then color = stColor end
					if not S.ShowStatus then stText = nil end
				end

				if want then
					local dist = math.floor(U.Dist(hrp.Position))
					if S.HLFill or S.HLOutline then
						local hl = bot:FindFirstChild(hlName)
						if not hl then
							hl = Instance.new("Highlight")
							hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
							hl.Name = hlName
							hl.Parent = bot
						end
						hl.FillColor = color
						hl.OutlineColor = color
						hl.FillTransparency = S.HLFill and 0.7 or 1
						hl.OutlineTransparency = (S.HLOutline or S.HLFill) and 0 or 1
					else
						local hl = bot:FindFirstChild(hlName)
						if hl then hl:Destroy() end
					end

					local name
					if S.ShowName then
						name = bot:GetAttribute("DisplayName")
							or bot:GetAttribute("SelectedKiller")
							or bot:GetAttribute("MorphedKiller")
							or bot.Name
					end
					local icon, itemName
					if not killer and S.ShowItem then
						local tool = bot:FindFirstChildOfClass("Tool")
						if tool then
							itemName = tool.Name
							icon = U.ItemIcon(itemName, nil)
							if not icon then name = name and (name .. " | " .. itemName) or itemName end
						end
					end
					cdDrop(bot)

					local oldI = bot:FindFirstChild(tag .. "I")
					if oldI then oldI:Destroy() end
					if not hrp or (not name and not stText and not cdStr and not icon and not S.ShowDist) then
						local e = bot:FindFirstChild(tag)
						if e then e:Destroy() end
					else
						U.Card(bot, tag, {
							adornee = hrp,
							name = name,
							nameColor = color,
							isBot = S.ShowName == true,
							status = stText,
							statusColor = stColor,
							dist = S.ShowDist and dist or nil,
							icon = icon,
						})
					end
				else
					local hl = bot:FindFirstChild(hlName)
					if hl then hl:Destroy() end
					local ui = bot:FindFirstChild(tag)
					if ui then ui:Destroy() end
					for _, suffix in ipairs({ "I", "B" }) do
						local old = bot:FindFirstChild(tag .. suffix)
						if old then old:Destroy() end
					end
				end
			end
		end
		for oldBot in pairs(self._botsSeen or {}) do
			if not activeBots[oldBot] then
				self:_cleanup(oldBot)
				cdDrop(oldBot)
			end
		end
		self._botsSeen = activeBots
	end

	function Class:Start()
		self.Settings.Enabled = true
		self._gen = (self._gen or 0) + 1
		local gen = self._gen
		task.spawn(function()
			while self.Settings.Enabled and self._gen == gen and not unloaded do
				pcall(function() self:_tick() end)
				task.wait(math.max(tonumber(self.Settings.Tick) or 0.2, 0.05))
			end
		end)
	end

	function Class:Stop()
		self.Settings.Enabled = false
		self._gen = (self._gen or 0) + 1
		cdDropAll()
		for _, p in ipairs(Players:GetPlayers()) do pcall(function() self:_cleanup(p.Character) end) end
		for bot in pairs(self._botsSeen or {}) do
			pcall(function() self:_cleanup(bot) end)
			pcall(function() cdDrop(bot) end)
		end
		self._botsSeen = {}
		pcall(function() self:_clearWarn() end)
	end

	function Class:Refresh()
		if self.Settings.Enabled then pcall(function() self:_tick() end) end
	end

	function Class:SetColor(key, color)
		if self.Palette[key] ~= nil then
			self.Palette[key] = color; self:Refresh()
		end
	end

	return Class.new()
end)()

State.ESPPlayer = State.PlayerESPObj.Settings
Hooks.ESPPlayer = function(s)
	local esp = State.PlayerESPObj
	if s.Enabled then esp:Start() else esp:Stop() end
end

State.WorldESPObj = (function()
	local CollectionService = game:GetService("CollectionService")
	local DEFAULT_CFG = {
		Enabled = false,
		Generator = false, Pallet = false, Window = false,
		Hook = false, Gate = false, SCP = false,
		BearTrap = false, BearTrapDistance = false, BearTrapNoText = false,
		GeneratorName = false,
		HLFill = true, HLOutline = true,
		SCPOnlySlow = false,
		ScanInterval = 40,
		TickInterval = 1.8,
	}
	local DEFAULT_COLORS = {
		Generator = Color3.fromRGB(255, 255, 0),
		GeneratorDone = Color3.fromRGB(0, 255, 0),
		Pallet = Color3.fromRGB(255, 128, 0),
		Window = Color3.fromRGB(0, 200, 255),
		Hook = Color3.fromRGB(255, 105, 180),
		Gate = Color3.fromRGB(0, 255, 255),
		SCP = Color3.fromRGB(255, 0, 255),
		Pumpkin = Color3.fromRGB(255, 140, 0),
		BearTrap = Color3.fromRGB(255, 255, 255),
	}

	-- trap yang dibawa/dipegang killer (di dalam karakter pemain mana pun) bukan trap di map: jangan ditampilkan
	local function isCarriedTrap(d)
		local p = d.Parent
		while p and p ~= workspace do
			if p:IsA("Model") and (Players:GetPlayerFromCharacter(p) or p:FindFirstChildOfClass("Humanoid")) then return true end
			if p:IsA("Tool") or p:IsA("Accessory") then return true end
			p = p.Parent
		end
		return false
	end

	local function trapPart(obj)
		if not obj then return nil end
		if obj:IsA("BasePart") then return obj end
		if obj:IsA("Model") and obj.PrimaryPart then return obj.PrimaryPart end
		return obj:FindFirstChildWhichIsA("BasePart", true)
	end

	local function billboard(parent, name, opts)
		if not parent then return end
		local bb = parent:FindFirstChild(name)

		local parts = {}
		if opts.name and opts.name ~= "" then table.insert(parts, opts.name) end
		if opts.sub and opts.sub ~= "" then table.insert(parts, opts.sub) end
		local text = table.concat(parts, " \194\183 ")

		if not bb then
			bb = Instance.new("BillboardGui")
			bb.Name = name
			bb.AlwaysOnTop = true
			bb.Size = UDim2.new(0, 120, 0, 20)
			bb.StudsOffset = Vector3.new(0, opts.offsetY or 4.5, 0)
			bb.Parent = parent

			local lbl = Instance.new("TextLabel", bb)
			lbl.Name = "Text"
			lbl.Size = UDim2.new(1, 0, 1, 0)
			lbl.BackgroundTransparency = 1
			lbl.AutomaticSize = Enum.AutomaticSize.XY
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 12
			lbl.TextWrapped = false
			lbl.TextStrokeTransparency = 0
			lbl.TextStrokeColor3 = Color3.new(0, 0, 0)
		end

		local txt = bb:FindFirstChild("Text")
		if txt then
			txt.Text = text
			txt.TextColor3 = opts.color or Color3.new(1, 1, 1)
		end
	end

	local Class = {}
	Class.__index = Class

	function Class.new()
		local self = setmetatable({}, Class)
		self.Settings = table.clone(DEFAULT_CFG)
		self.Palette = table.clone(DEFAULT_COLORS)
		self.Cache = {
			Generators = {}, Pallets = {}, Windows = {},
			Hooks = {}, Gates = {}, SCPs = {}, Pumpkins = {}, BearTraps = {},
		}
		self._lastScan = 0
		self._tickThread = nil

		self.Traps = {}
		local function addTrap(d)
			if not d or not (d:IsA("Model") or d:IsA("BasePart")) or (not tostring(d.Name):lower():find("beartrap", 1, true) and not CollectionService:HasTag(d, "BearTrap")) then return end
			if isCarriedTrap(d) then return end
			local p = d.Parent
			while p and p ~= workspace do
				if self.Traps[p] then return end
				p = p.Parent
			end
			self.Traps[d] = true
		end
		pcall(function()
			for _, d in ipairs(CollectionService:GetTagged("BearTrap")) do pcall(addTrap, d) end
		end)
		track(CollectionService:GetInstanceAddedSignal("BearTrap"):Connect(function(d) pcall(addTrap, d) end))
		track(workspace.DescendantAdded:Connect(function(d)
			if (d:IsA("Model") or d:IsA("BasePart")) and d.Name:lower():find("beartrap", 1, true) then pcall(addTrap, d) end
		end))
		task.spawn(function()
			local ok, all = pcall(function() return workspace:GetDescendants() end)
			if not ok then return end
			for i, d in ipairs(all) do
				if i % 500 == 0 then task.wait() end
				if (d:IsA("Model") or d:IsA("BasePart")) and d.Name:lower():find("beartrap", 1, true) then pcall(addTrap, d) end
			end
		end)

		track(workspace.ChildAdded:Connect(function(ch)
			if ch.Name == "Map" then
				task.wait(1.5)
				self:_scan(true)
				if self.Settings.Enabled then self:Refresh() end
			end
		end))
		track(LP.CharacterAdded:Connect(function()
			task.wait(1.5)
			self:_scan(true)
			if self.Settings.Enabled then self:Refresh() end
		end))
		return self
	end

	function Class:_scan(force)
		if self._scanBusy then return end
		self._scanBusy = true
		pcall(self._scanInner, self, force)
		self._scanBusy = false
	end

	function Class:_scanInner(force)
		local now = tick()
		if not force and (now - self._lastScan) < self.Settings.ScanInterval then return end
		self._lastScan = now

		for k in pairs(self.Cache) do self.Cache[k] = {} end

		local map = workspace:FindFirstChild("Map") or workspace
		local desc = map:GetDescendants()
		local trapSet = {}
		local palletSet = {}

		for i, d in ipairs(desc) do
			if i % 200 == 0 then task.wait() end

			if (d:IsA("Model") or d:IsA("BasePart")) and (tostring(d.Name):lower():find("beartrap", 1, true) or CollectionService:HasTag(d, "BearTrap")) and not trapSet[d.Parent] and not isCarriedTrap(d) then
				trapSet[d] = true
				table.insert(self.Cache.BearTraps, d)
			end

			if (d.Name == "Pallet" or d.Name == "Palletwrong") and (d:IsA("Model") or d:IsA("BasePart"))
				and not palletSet[d.Parent] and not palletSet[d] then
				palletSet[d] = true
				table.insert(self.Cache.Pallets, d)
			end

			if d:IsA("Model") then
				local lower = string.lower(d.Name)
				if lower == "generator" then
					local part = d:FindFirstChildWhichIsA("BasePart")
					if part then table.insert(self.Cache.Generators, { model = d, part = part }) end
				elseif lower == "hook" and d:FindFirstChild("HookPoint") then
					table.insert(self.Cache.Hooks, d)
				elseif lower == "gate" and d:FindFirstChild("ExitLever") then
					table.insert(self.Cache.Gates, d)
				elseif lower == "window" then
					table.insert(self.Cache.Windows, d)
				elseif string.match(lower, "^scp") then
					table.insert(self.Cache.SCPs, d)
				elseif lower:find("pumpkin", 1, true) or (d.Parent and d.Parent.Name == "Pumpkins") then
					table.insert(self.Cache.Pumpkins, d)
				end
			elseif d:IsA("BasePart") and d.Name == "PrimaryPartPallet" then
				local par = d.Parent
				if par and not palletSet[par] and not palletSet[par.Parent] then
					palletSet[par] = true
					table.insert(self.Cache.Pallets, par)
				end
			elseif d:IsA("BasePart") and (string.lower(d.Name):find("pumpkin", 1, true) or (d.Parent and d.Parent.Name == "Pumpkins")) then
				table.insert(self.Cache.Pumpkins, d)
			end
		end

		local seenPallet = {}
		for _, pl in ipairs(self.Cache.Pallets) do seenPallet[pl] = true end
		local mapRoot = workspace:FindFirstChild("Map")
		local playerChars = {}
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl.Character then playerChars[pl.Character] = true end
		end
		for _, top in ipairs(workspace:GetChildren()) do
			if top ~= mapRoot and not playerChars[top] and top.ClassName ~= "Terrain" and top ~= workspace.CurrentCamera then
				local nodes = top:GetDescendants()
				nodes[#nodes + 1] = top
				for i, dd in ipairs(nodes) do
					if i % 400 == 0 then task.wait() end
					if (dd.Name == "Pallet" or dd.Name == "Palletwrong") and (dd:IsA("Model") or dd:IsA("BasePart"))
						and not seenPallet[dd] and not seenPallet[dd.Parent] then
						seenPallet[dd] = true
						table.insert(self.Cache.Pallets, dd)
					end
				end
			end
		end
	end

	function Class:_clearOne(cat)
		local names
		if cat == "Generators" then names = { "GEH", "GE_Text", "GE_ETA" }
		elseif cat == "Pallets" then names = { "PalletEH" }
		elseif cat == "Windows" then names = { "WindowEH" }
		elseif cat == "Hooks" then names = { "HookEH" }
		elseif cat == "Gates" then names = { "GateEH" }
		elseif cat == "SCPs" then names = { "SCPEH" }
		elseif cat == "Pumpkins" then names = { "PumpkinEH", "Pumpkin_Text" }
		elseif cat == "BearTraps" then names = { "BearTrapEH" }
		end
		if not names then return end

		for _, obj in ipairs(self.Cache[cat] or {}) do
			local target = obj
			if cat == "Generators" then target = obj.model end
			if target and target.Parent then
				for _, n in ipairs(names) do
					local o = target:FindFirstChild(n)
					if o then o:Destroy() end
				end
				if cat == "BearTraps" then
					local p = trapPart(target)
					local t = p and p:FindFirstChild("BearTrap_Text")
					if t then t:Destroy() end
				end
			end
		end
	end

	function Class:Clear()
		for _, cat in ipairs({ "Generators", "Pallets", "Windows", "Hooks", "Gates", "SCPs", "Pumpkins", "BearTraps" }) do
			self:_clearOne(cat)
		end
	end

	function Class:_highlightAll(cat, setting, hlName, color, adornee)
		if not self.Settings[setting] then
			self:_clearOne(cat)
			return
		end
		local S = self.Settings
		for _, obj in ipairs(self.Cache[cat]) do
			if obj and obj.Parent then
				local hl = obj:FindFirstChild(hlName)
				if not hl then
					hl = Instance.new("Highlight")
					hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					hl.Name = hlName
					hl.Parent = obj
				end
				if adornee then hl.Adornee = obj end
				hl.FillColor = color
				hl.OutlineColor = color
				hl.FillTransparency = S.HLFill and 0.7 or 1
				hl.OutlineTransparency = (S.HLOutline or S.HLFill) and 0 or 1
			end
		end
	end

	function Class:_updateGenerators()
		if not self.Settings.Generator then
			self:_clearOne("Generators")
			return
		end
		local S, P = self.Settings, self.Palette

		for _, gen in ipairs(self.Cache.Generators) do
			local model = gen.model
			if model and model.Parent then
				local prog = math.floor(model:GetAttribute("RepairProgress") or 0)
				local done = prog >= 100
				local col = P.Generator

				if done then
					local oldHl = model:FindFirstChild("GEH")
					if oldHl then oldHl:Destroy() end
					local oldTxt = model:FindFirstChild("GE_Text")
					if oldTxt then oldTxt:Destroy() end
					local oldEta = model:FindFirstChild("GE_ETA")
					if oldEta then oldEta:Destroy() end
				else

				local hl = model:FindFirstChild("GEH")
				if not hl then
					hl = Instance.new("Highlight")
					hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					hl.Name = "GEH"
					hl.Parent = model
				end
				hl.FillColor = col
				hl.OutlineColor = col
				hl.FillTransparency = S.HLFill and 0.7 or 1
				hl.OutlineTransparency = (S.HLOutline or S.HLFill) and 0 or 1

				if S.GeneratorName then
					billboard(model, "GE_Text", {
						name = "GEN",
						sub = string.format("%d%%", prog),
						color = col, offsetY = 4.5,
					})
					local oldEta = model:FindFirstChild("GE_ETA")
					if oldEta then oldEta:Destroy() end
				else
					local e = model:FindFirstChild("GE_Text")
					if e then e:Destroy() end
					local oldEta = model:FindFirstChild("GE_ETA")
					if oldEta then oldEta:Destroy() end
				end
				end
			end
		end
	end

	function Class:_updateWindows()
		if not self.Settings.Window then
			self:_clearOne("Windows")
			return
		end
		local S, P = self.Settings, self.Palette

		for _, win in ipairs(self.Cache.Windows) do
			if win and win.Parent then
				local base = win:FindFirstChild("Bottom") or win:FindFirstChildWhichIsA("BasePart")
				if base then
					local ad = win:FindFirstChild("WindowEH")
					if not ad then
						ad = Instance.new("BoxHandleAdornment")
						ad.Name = "WindowEH"
						ad.Parent = win
						ad.AlwaysOnTop = true
						ad.ZIndex = 5
					end
					ad.Adornee = base
					ad.Size = base.Size
					ad.Color3 = P.Window
					ad.Transparency = S.HLFill and 0.7 or (S.HLOutline and 0.1 or 1)
				end
			end
		end
	end

	function Class:_updateSCPs()
		if not self.Settings.SCP then
			self:_clearOne("SCPs")
			return
		end
		local S, P = self.Settings, self.Palette

		for _, scp in ipairs(self.Cache.SCPs) do
			if scp and scp.Parent then
				local hum = scp:FindFirstChildOfClass("Humanoid")
				local body = scp:FindFirstChild("HumanoidRootPart") or scp:FindFirstChild("Torso") or scp.PrimaryPart
				local valid = hum and body and hum.Health > 0
				if valid and S.SCPOnlySlow then
					valid = math.floor(hum.WalkSpeed) == 9
				end

				if valid then
					local hl = scp:FindFirstChild("SCPEH")
					if not hl then
						hl = Instance.new("Highlight")
						hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						hl.Name = "SCPEH"
						hl.Parent = scp
					end
					hl.FillColor = P.SCP
					hl.OutlineColor = P.SCP
					hl.FillTransparency = S.HLFill and 0.7 or 1
					hl.OutlineTransparency = (S.HLOutline or S.HLFill) and 0 or 1
				else
					local e = scp:FindFirstChild("SCPEH")
					if e then e:Destroy() end
				end
			end
		end
	end

	function Class:_updatePumpkins()
		self:_clearOne("Pumpkins")
	end

	function Class:_updateBearTraps()
		local S, P = self.Settings, self.Palette
		do
			local list = {}
			for obj in pairs(self.Traps or {}) do
				if obj.Parent then list[#list + 1] = obj else self.Traps[obj] = nil end
			end
			self.Cache.BearTraps = list
		end
		if not S.BearTrap then
			self:_clearOne("BearTraps")
			return
		end
		local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		for _, obj in ipairs(self.Cache.BearTraps) do
			if obj and obj.Parent then
				local part = trapPart(obj)
				local hl = obj:FindFirstChild("BearTrapEH")
				if S.HLFill or S.HLOutline then
					if not hl then
						hl = Instance.new("Highlight")
						hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						hl.Name = "BearTrapEH"
						hl.Parent = obj
					end
					hl.FillColor = P.BearTrap
					hl.OutlineColor = P.BearTrap
					hl.FillTransparency = S.HLFill and 0.7 or 1
					hl.OutlineTransparency = (S.HLOutline or S.HLFill) and 0 or 1
				elseif hl then
					hl:Destroy()
				end

				if part then
					local base = S.BearTrapNoText and "" or "Bear Trap"
					local text = base
					if S.BearTrapDistance then
						local d = hrp and math.floor((part.Position - hrp.Position).Magnitude) or 0
						text = (base == "") and string.format("[%dm]", d) or string.format("Bear Trap [%dm]", d)
					end
					if text == "" then
						local old = part:FindFirstChild("BearTrap_Text")
						if old then old:Destroy() end
					else
						billboard(part, "BearTrap_Text", { name = text, color = P.BearTrap, offsetY = 2.5 })
					end
				end
			end
		end
	end

	function Class:Refresh()
		if not self.Settings.Enabled then return end

		if #self.Cache.Generators == 0 or (tick() - self._lastScan) > self.Settings.ScanInterval then
			self:_scan()
		end

		local P = self.Palette
		self:_updateGenerators()
		self:_highlightAll("Pallets", "Pallet", "PalletEH", P.Pallet, true)
		self:_updateWindows()
		self:_highlightAll("Hooks", "Hook", "HookEH", P.Hook, false)
		self:_highlightAll("Gates", "Gate", "GateEH", P.Gate, true)
		self:_updateSCPs()
		self:_updatePumpkins()
		self:_updateBearTraps()
	end

	function Class:Start()
		self.Settings.Enabled = true
		self._gen = (self._gen or 0) + 1
		local gen = self._gen
		task.spawn(function()
			pcall(function() self:_scan(true) end)
			while self.Settings.Enabled and self._gen == gen and not unloaded do
				pcall(function() self:Refresh() end)
				task.wait(math.max(tonumber(self.Settings.TickInterval) or 0.5, 0.1))
			end
		end)
	end

	function Class:Stop()
		self.Settings.Enabled = false
		self._gen = (self._gen or 0) + 1
		pcall(function() self:Clear() end)
	end

	function Class:Rescan()
		self:_scan(true)
		if self.Settings.Enabled then self:Refresh() end
	end

	function Class:SetColor(key, color)
		if self.Palette[key] ~= nil then
			self.Palette[key] = color
			self:Refresh()
		end
	end

	return Class.new()
end)()

State.ESPWorld = State.WorldESPObj.Settings
Hooks.ESPWorld = function(s)
	local esp = State.WorldESPObj
	if s.Enabled then
		task.spawn(function() esp:Start() end)
	else
		esp:Stop()
	end
end

State.SpearObj = (function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local G = (getgenv and getgenv()) or _G

	for _, key in ipairs({ "KinonSpearState", "KinonSpearState2", "KinonSpearState3" }) do
		if G[key] then G[key].Enabled = false end
	end

	local V = G.KinonSilentSpearV4
	if V and V.Destroy then pcall(V.Destroy) end
	V = V or { Installed = {} }
	V.Installed = V.Installed or {}
	G.KinonSilentSpearV4 = V

	V.Enabled, V.UseDeep = false, false
	V.FOV, V.MaxRange, V.FovAim = 240, 320, true
	V.ShowFov = false
	V.ShowTrail = V.ShowTrail ~= false
	V.SpearSpeed, V.Drop, V.Predict = 180, 0.5, true
	V.LeadScale = 100
	V.AimPart = "Auto"
	V.Dead = false
	V.CurPart, V.CurPoint, V.CurOrigin = nil, nil, nil
	V.TargetChar = nil

	local wrap = newcclosure or function(f) return f end

	local BAL = {
		SpawnOffset    = 3,
		MinChargeTime  = 0.3,
		FullChargeTime = 1,
		YVelClamp      = 14,
		VelMagCap      = 32,
	}

	local function getGravity()
		local g = math.max(0, tonumber(workspace.Gravity) or 196.2)
		return Vector3.new(0, -g * math.clamp(tonumber(V.Drop) or 0.5, 0, 1), 0)
	end

	local function getPingHalf()
		local ok, ping = pcall(function() return LP:GetNetworkPing() end)
		if ok and type(ping) == "number" and ping > 0 then
			return math.clamp(ping * 0.5, 0, 0.25)
		end
		return 0.035
	end

	local pingSmooth, pingStamp = nil, 0

	local function readPing()
		local now = os.clock()
		if pingSmooth and now - pingStamp < 0.08 then return pingSmooth end
		local ok, ping = pcall(function() return LP:GetNetworkPing() end)
		if ok and type(ping) == "number" and ping > 0 then
			ping = math.clamp(ping, 0.005, 0.35)
			if pingSmooth then
				local rate = ping > pingSmooth and 0.5 or 0.25
				pingSmooth = pingSmooth + (ping - pingSmooth) * rate
			else
				pingSmooth = ping
			end
		else
			pingSmooth = pingSmooth or 0.05
		end
		pingStamp = now
		return pingSmooth
	end

	local function getLatencyLead(farLead)
		local ping = readPing()
		local comp = ping * 1.3 + 0.03 + 0.025 * (farLead or 0)
		return math.clamp(comp, 0.05, 0.34)
	end

	local velCache = setmetatable({}, { __mode = "k" })

	local function getSmoothedVelocity(char, hrp)
		local now = tick()
		local c = velCache[char]
		local raw
		if c and c.lastPos and now - c.time > 0.03 and now - c.time < 0.5 then
			raw = (hrp.Position - c.lastPos) / (now - c.time)
			local live = hrp.AssemblyLinearVelocity or Vector3.zero
			if raw.Magnitude > 60 then raw = live end
			local smoothed = c.velocity:Lerp(raw, 0.5)
			if smoothed.Magnitude > BAL.VelMagCap then
				smoothed = smoothed.Unit * BAL.VelMagCap
			end
			velCache[char] = { velocity = smoothed, time = now, lastPos = hrp.Position }
			return smoothed
		end
		raw = hrp.AssemblyLinearVelocity or Vector3.zero
		if raw.Magnitude > BAL.VelMagCap then raw = raw.Unit * BAL.VelMagCap end
		velCache[char] = { velocity = raw, time = now, lastPos = hrp.Position }
		return raw
	end

	local function clampVelY(v)
		return Vector3.new(v.X, math.clamp(v.Y, -BAL.YVelClamp, BAL.YVelClamp), v.Z)
	end

	local function isKillerTeam(char)
		if State.BotTargetUtil.IsKillerModel(char) then return true end
		local plr = Players:GetPlayerFromCharacter(char)
		if plr and plr.Team and plr.Team.Name == "Killer" then return true end
		if char:GetAttribute("Role") == "Killer" or char:GetAttribute("TeamRole") == "Killer" then return true end
		if char:GetAttribute("IsKiller") == true then return true end
		return false
	end

	local function candidates()
		local list = {}
		local camera = workspace.CurrentCamera
		if not camera then return list end
		local center = camera.ViewportSize / 2
		local myChar = LP.Character
		local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if not myHRP then return list end

		local function consider(char)
			if not char or char == myChar or isKillerTeam(char) then return end
			local hum = char:FindFirstChildOfClass("Humanoid")
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if hum and hum.Health > 0 and hrp
				and not char:GetAttribute("Immobile")
				and not char:GetAttribute("IsHooked")
				and not char:GetAttribute("Knocked") then
				local dist = (hrp.Position - myHRP.Position).Magnitude
				if dist <= math.min(V.MaxRange, 320) then
					local screenPos, onScreen = camera:WorldToViewportPoint(hrp.Position)
					if onScreen and screenPos.Z > 0 then
						local px = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
						if (not V.FovAim) or px <= V.FOV then
							table.insert(list, {
								char = char, hrp = hrp, hum = hum,
								px = px, dist = dist, health = hum.Health,
							})
						end
					end
				end
			end
		end

		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LP and plr.Character then consider(plr.Character) end
		end
		for _, bot in ipairs(State.BotTargetUtil.GetAll()) do
			if not State.BotTargetUtil.IsKillerModel(bot) then consider(bot) end
		end
		return list
	end

	local function pick(list)
		if #list == 0 then return nil end
		table.sort(list, function(a, b) return a.px < b.px end)
		local cur = V.TargetChar
		if cur then
			for _, c in ipairs(list) do
				if c.char == cur then
					if c.px <= list[1].px + 18 then return c end
					break
				end
			end
		end
		return list[1]
	end

	local tracker = { char = nil, samples = {} }

	local function trackTarget(char, hrp)
		local now = os.clock()
		if tracker.char ~= char then tracker.char, tracker.samples = char, {} end
		local smp = tracker.samples
		smp[#smp + 1] = { t = now, p = hrp.Position }
		while #smp > 2 and now - smp[1].t > 0.9 do table.remove(smp, 1) end
	end

	local function windowVelocity(smp, window)
		local last = smp[#smp]
		local first = smp[1]
		for i = #smp, 1, -1 do
			if last.t - smp[i].t >= window then first = smp[i]; break end
		end
		local dt = last.t - first.t
		if dt < 0.03 then return nil end
		return (last.p - first.p) / dt
	end

	local INTERACT_ATTR = { "repair", "generator", "heal", "unhook", "rescu", "gate", "interact", "opening", "working", "search", "chest", "sabotage", "cleanse", "totem", "pickup" }
	local INTERACT_ANIM = { "repair", "generator", "heal", "unhook", "rescue", "gate", "search", "chest", "sabotage", "cleanse", "totem", "pickup" }

	local function isInteracting(char)
		local okA, attrs = pcall(function() return char:GetAttributes() end)
		if okA and type(attrs) == "table" then
			for name, value in pairs(attrs) do
				if value == true then
					local n = string.lower(tostring(name))
					if not (n:find("^can") or n:find("^has") or n:find("^allow")) then
						for _, key in ipairs(INTERACT_ATTR) do
							if n:find(key, 1, true) then return true end
						end
					end
				end
			end
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if animator then
			local okT, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
			if okT and tracks then
				for _, tr in ipairs(tracks) do
					local label = ""
					pcall(function()
						label = string.lower(tostring(tr.Name) .. " " .. tostring(tr.Animation and tr.Animation.Name or ""))
					end)
					if label ~= "" then
						for _, key in ipairs(INTERACT_ANIM) do
							if label:find(key, 1, true) then return true end
						end
					end
				end
			end
		end
		return false
	end

	local function stationaryByHistory(char)
		local smp = tracker.samples
		if tracker.char ~= char or #smp < 6 then return false end
		local last = smp[#smp]
		local first
		for i = #smp, 1, -1 do
			if last.t - smp[i].t >= 0.5 then first = smp[i]; break end
		end
		if not first then return false end
		local d = last.p - first.p
		return Vector3.new(d.X, 0, d.Z).Magnitude < 0.9
	end

	local function estimateVelocity(char, hrp)
		local hum = char:FindFirstChildOfClass("Humanoid")
		local live = hrp.AssemblyLinearVelocity or Vector3.zero
		local liveY = math.clamp(live.Y, -BAL.YVelClamp, BAL.YVelClamp)
		local liveFlat = Vector3.new(live.X, 0, live.Z)
		local samples = tracker.char == char and tracker.samples or {}
		local historyVelocity, historyAcceleration

		if #samples >= 4 and State.Motion and State.Motion.Estimate then
			local ok, velocity, acceleration = pcall(State.Motion.Estimate, samples)
			if ok then
				historyVelocity = velocity
				historyAcceleration = acceleration
			end
		end
		if not historyVelocity and #samples >= 3 and State.Motion and State.Motion.Regress then
			local ok, velocity = pcall(State.Motion.Regress, samples, samples[#samples].t, 0.24, 0.09)
			if ok then historyVelocity = velocity end
		end

		local historyFlat = historyVelocity and Vector3.new(historyVelocity.X, 0, historyVelocity.Z) or Vector3.zero
		local moveFlat = Vector3.zero
		local moveVelocity = Vector3.zero
		if hum then
			local move = hum.MoveDirection
			moveFlat = Vector3.new(move.X, 0, move.Z)
			if moveFlat.Magnitude >= 0.08 then
				local walkSpeed = math.clamp(tonumber(hum.WalkSpeed) or 16, 5, 28)
				moveVelocity = moveFlat.Unit * walkSpeed
			end
		end

		local desired
		if historyFlat.Magnitude >= 1.25 then
			if liveFlat.Magnitude >= 1.5 then
				if historyFlat.Unit:Dot(liveFlat.Unit) < -0.2 then
					-- A sharp direction change: prefer the most recent live velocity.
					desired = liveFlat
				else
					desired = historyFlat * 0.65 + liveFlat * 0.35
				end
			else
				desired = historyFlat
			end
		elseif liveFlat.Magnitude >= 2 then
			desired = liveFlat
		elseif moveVelocity.Magnitude > 0 then
			desired = moveVelocity
		else
			desired = Vector3.zero
		end

		if desired.Magnitude < 1.25 then
			local old = velCache[char]
			if old and old.time and tick() - old.time <= 0.2
				and old.velocity and old.velocity.Magnitude >= 2 then
				desired = Vector3.new(old.velocity.X, 0, old.velocity.Z) * 0.35
			end
		end
		if desired.Magnitude > BAL.VelMagCap then
			desired = desired.Unit * BAL.VelMagCap
		end

		local walkSpeed = hum and math.clamp(tonumber(hum.WalkSpeed) or 16, 0, 40) or 16
		local flatSpeed = desired.Magnitude
		local idle = false
		if flatSpeed < 3.5 and isInteracting(char) then idle = true end
		if not idle and stationaryByHistory(char) then idle = true end

		if idle then
			desired = Vector3.zero
		elseif flatSpeed >= 1.25 then
			local dir = desired.Unit
			if moveFlat.Magnitude >= 0.08 and dir:Dot(moveFlat.Unit) > 0.35 then
				local mixed = dir * 0.65 + moveFlat.Unit * 0.35
				if mixed.Magnitude > 0.01 then dir = mixed.Unit end
			end
			local spd = flatSpeed
			if walkSpeed > 1 and spd >= walkSpeed * 0.8 and spd < walkSpeed then
				spd = spd + (walkSpeed - spd) * 0.5
			end
			desired = dir * spd
		end

		local acceleration = historyAcceleration and Vector3.new(historyAcceleration.X, 0, historyAcceleration.Z) or Vector3.zero
		if idle then acceleration = Vector3.zero end
		if acceleration.Magnitude > 20 then acceleration = acceleration.Unit * 20 end
		velCache[char] = { velocity = desired, time = tick(), lastPos = hrp.Position }
		return Vector3.new(desired.X, liveY * 0.5, desired.Z), acceleration
	end
	local function isAuraMode(char)
		if not char then return false end
		if char:GetAttribute("special") == true or char:GetAttribute("Aura") == true then return true end
		return char:FindFirstChild("Aura") ~= nil
	end

	local function pathClear(origin, velVec, tEnd, targetChar)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.RespectCanCollide = true
		local ignore = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr.Character then ignore[#ignore + 1] = plr.Character end
		end
		if targetChar then ignore[#ignore + 1] = targetChar end
		local trailFolder = workspace:FindFirstChild("KINON_SpearTrail")
		if trailFolder then ignore[#ignore + 1] = trailFolder end
		params.FilterDescendantsInstances = ignore
		local g = getGravity()
		local steps = 14
		local last = math.max(0.05, tEnd * 0.94)
		local prev = origin
		for i = 1, steps do
			local tt = last * (i / steps)
			local pos = origin + velVec * tt + 0.5 * g * tt * tt
			local delta = pos - prev
			if delta.Magnitude > 0.01 then
				local hit = workspace:Raycast(prev, delta, params)
				if hit then return false end
			end
			prev = pos
		end
		return true
	end

	-- Veil/Spear predictor from kinon_k256_chat5.lua (velocity smoothing + ballistic solve).
	local function solveThrow(targetChar, origin, chargeTime)
		local hrp = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
		if not hrp then return nil end

		local dist = (hrp.Position - origin).Magnitude
		local farFactor = math.clamp((dist - 45) / 35, 0, 1)
		local baseSpeed = math.clamp(tonumber(V.SpearSpeed) or 180, 60, 350)
		local speed = baseSpeed + (math.min(150, baseSpeed) - baseSpeed) * farFactor
		local launchSpeed = math.clamp((chargeTime or BAL.FullChargeTime) * speed, 1, speed)
		local gVec = getGravity()
		local gMag = math.abs(gVec.Y)
		local farLead = math.clamp((dist - 30) / 170, 0, 1)
		local latency = getLatencyLead(farLead)
		local leadScale = math.clamp((tonumber(V.LeadScale) or 100) / 100, 0.5, 1.5)
		local leadMul = (0.9 + 0.3 * farLead) * leadScale
		local aimPoint = hrp.Position + Vector3.new(0, 0.2, 0)
		local pickPart = V.AimPart
		if pickPart == "Head" then
			local head = targetChar:FindFirstChild("Head")
			if head and head:IsA("BasePart") then aimPoint = head.Position end
		elseif pickPart == "UpperTorso" then
			local tor = targetChar:FindFirstChild("UpperTorso") or targetChar:FindFirstChild("Torso")
			if tor and tor:IsA("BasePart") then aimPoint = tor.Position end
		elseif pickPart ~= "HumanoidRootPart" and dist > 100 then
			local head = targetChar:FindFirstChild("Head")
			if head and head:IsA("BasePart") then aimPoint = head.Position end
		end

		local vel, accel = estimateVelocity(targetChar, hrp)
		vel = clampVelY(vel)
		accel = accel or Vector3.zero
		if V.Predict == false then
			vel, accel = Vector3.zero, Vector3.zero
		end
		local maxLead = math.clamp(dist * (0.5 - 0.1 * farLead), 3, 60)
		local function leadOffset(tt)
			local horizon = math.clamp((tt + latency) * leadMul, 0.05, 2.4)
			local off = vel * horizon + accel * (0.3 * horizon * horizon)
			local accelLimit = math.min(4, maxLead * 0.15)
			local accelOnly = accel * (0.3 * horizon * horizon)
			if accelOnly.Magnitude > accelLimit and accelOnly.Magnitude > 0 then
				off = vel * horizon + accelOnly.Unit * accelLimit
			end
			if off.Magnitude > maxLead then off = off.Unit * maxLead end
			return off
		end

		local function solveAt(aimPoint)
			local rel = aimPoint + leadOffset(0.3) - origin
			local t = math.max(0.04, rel.Magnitude / launchSpeed)
			local ballisticOK = true

			for _ = 1, 5 do
				local toTarget = aimPoint + leadOffset(t) - origin
				local hMag = Vector3.new(toTarget.X, 0, toTarget.Z).Magnitude
				local yOff = toTarget.Y
				local a = 0.25 * gMag * gMag
				local b = yOff * gMag - launchSpeed * launchSpeed
				local c = hMag * hMag + yOff * yOff
				local disc = b * b - 4 * a * c
				if gMag < 0.001 then
					t = math.max(0.04, toTarget.Magnitude / launchSpeed)
				elseif disc >= 0 then
					local r = (-b - math.sqrt(disc)) / (2 * a)
					if r > 0 then t = math.sqrt(r) else t = math.max(0.04, toTarget.Magnitude / launchSpeed) end
				else
					ballisticOK = false
					t = math.max(0.04, toTarget.Magnitude / launchSpeed)
					break
				end
			end

			local finalAim = aimPoint + leadOffset(t)
			local finalRel = finalAim - origin

			if not ballisticOK and gMag > 0.001 then
				local flat = Vector3.new(finalRel.X, 0, finalRel.Z)
				local flatDir = flat.Magnitude > 0.001 and flat.Unit or Vector3.new(0, 0, -1)
				local num = launchSpeed * launchSpeed - 2 * gMag * finalRel.Y
				local angle = num > 0 and math.atan(launchSpeed / math.sqrt(num)) or math.rad(45)
				local dir = (flatDir * math.cos(angle) + Vector3.new(0, math.sin(angle), 0)).Unit
				return dir, dir * launchSpeed, launchSpeed, finalAim, math.max(0.04, finalRel.Magnitude / launchSpeed)
			end

			local dirVec = (finalRel - 0.5 * gVec * t * t) / t
			return dirVec.Unit, dirVec, launchSpeed, finalAim, t
		end

		local dir1, vec1, speed1, final1, flight1 = solveAt(aimPoint)
		if not dir1 or V.SmartAim == false or not flight1 then return dir1, vec1, speed1, final1 end
		if pathClear(origin, vec1, flight1, targetChar) then return dir1, vec1, speed1, final1 end
		for _, off in ipairs({ Vector3.new(0, 1.3, 0), Vector3.new(0, -1, 0), Vector3.new(0, 2.2, 0) }) do
			local d2, v2, s2, f2, t2 = solveAt(aimPoint + off)
			if d2 and t2 and pathClear(origin, v2, t2, targetChar) then return d2, v2, s2, f2 end
		end
		return dir1, vec1, speed1, final1
	end

	local function isSpearActive(char)
		if not char then return false end
		local morph = char:GetAttribute("MorphedKiller")
		if morph == "Veil" or char:GetAttribute("Veil") == true then return true end
		if char:GetAttribute("spearmode") == true then return true end
		if char:GetAttribute("VeilSpearEquipped") == true then return true end
		local spear = char:FindFirstChild("Spear")
		if spear then
			local inner = spear:FindFirstChild("Spear")
			if inner and inner:IsA("BasePart") then return inner.Transparency < 0.5 end
			return true
		end
		return false
	end

	local endAttackCache, endAttackAnims, endAttackSearched = nil, nil, false

	local function ensureChargeFn()
		local char = LP.Character
		local anims = char and char:FindFirstChild("Animations")
		if not anims then return end
		if type(getgc) ~= "function" or type(getupvalues) ~= "function" then return end
		if endAttackAnims ~= anims then
			endAttackAnims, endAttackCache, endAttackSearched = anims, nil, false
		end
		if endAttackCache or endAttackSearched then return end
		endAttackSearched = true
		pcall(function()
			for _, fn in ipairs(getgc()) do
				if type(fn) == "function" and (not islclosure or islclosure(fn)) then
					if debug.info(fn, "n") == "endAttack" and getfenv(fn).script == anims then
						endAttackCache = fn
						break
					end
				end
			end
		end)
	end

	local function getChargeTime()
		if not endAttackCache then return BAL.FullChargeTime end
		local ok, ups = pcall(getupvalues, endAttackCache)
		if ok and ups then
			local isThrown = ups[2] == true
			local startTime = tonumber(ups[9]) or 0
			if isThrown and startTime > 0 then
				return math.max(BAL.MinChargeTime, workspace:GetServerTimeNow() - startTime)
			end
		end
		return BAL.FullChargeTime
	end

	local viewDelayFn = nil
	task.spawn(function()
		for _ = 1, 40 do
			if unloaded or V.Dead or viewDelayFn then return end
			pcall(function()
				local mods = ReplicatedStorage:FindFirstChild("Modules")
				local world = mods and mods:FindFirstChild("World")
				local vis = world and world:FindFirstChild("ProjectileVisualsClient")
				if vis and vis:IsA("ModuleScript") then
					local m = require(vis)
					if m and type(m.viewDelay) == "function" then viewDelayFn = m.viewDelay end
				end
			end)
			task.wait(0.25)
		end
	end)
	task.spawn(function()
		while not unloaded and not V.Dead do
			if V.Enabled then pcall(ensureChargeFn) end
			task.wait(0.5)
		end
	end)

	local TRAIL_LIFETIME = 1.25
	local TRAIL_WIDTH = 0.065
	local TRAIL_SEARCH_WINDOW = 0.35
	local TRAIL_COLOR = Color3.fromRGB(255, 255, 255)
	local TRAIL_KEYWORDS = { "spear", "projectile", "javelin", "lance", "harpoon" }
	local TRAIL_ALPHA = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.08),
		NumberSequenceKeypoint.new(0.65, 0.28),
		NumberSequenceKeypoint.new(1, 1),
	})
	local TRAIL_TAPER = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.9),
		NumberSequenceKeypoint.new(1, 0),
	})

	local function showTrail(origin, dir, speed, predicted)
		if not V.ShowTrail or typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" or dir.Magnitude < 0.01 then return end
		speed = math.max(1, tonumber(speed) or 180)
		local usePrediction = predicted == true

		task.spawn(function()
			if unloaded then return end

			local folder = Instance.new("Folder")
			folder.Name = "KINON_SpearTrail"
			folder.Parent = workspace

			local tracker = Instance.new("Part")
			tracker.Name = "TrailTracker"
			tracker.Anchored = true
			tracker.CanCollide = false
			tracker.CanTouch = false
			tracker.CanQuery = false
			tracker.CastShadow = false
			tracker.Transparency = 1
			tracker.Size = Vector3.new(0.05, 0.05, 0.05)
			tracker.CFrame = CFrame.new(origin)
			tracker.Parent = folder

			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(0, TRAIL_WIDTH / 2, 0)
			a0.Parent = tracker
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(0, -TRAIL_WIDTH / 2, 0)
			a1.Parent = tracker

			local trail = Instance.new("Trail")
			trail.Name = "SpearTrail"
			trail.Attachment0 = a0
			trail.Attachment1 = a1
			trail.Lifetime = TRAIL_LIFETIME
			trail.MinLength = 0.08
			trail.FaceCamera = true
			trail.LightEmission = 0.25
			trail.LightInfluence = 0
			trail.Color = ColorSequence.new(TRAIL_COLOR)
			trail.Transparency = TRAIL_ALPHA
			trail.WidthScale = TRAIL_TAPER
			trail.Enabled = false
			trail.Parent = tracker

			local function matchesSpearName(inst)
				local name = string.lower(inst.Name)
				local parentName = inst.Parent and string.lower(inst.Parent.Name) or ""
				for _, keyword in ipairs(TRAIL_KEYWORDS) do
					if string.find(name, keyword, 1, true)
						or string.find(parentName, keyword, 1, true) then
						return true
					end
				end
				return false
			end

			local candidates = {}
			local function consider(inst)
				if not inst:IsA("BasePart") or not matchesSpearName(inst) then return end
				if LP.Character and inst:IsDescendantOf(LP.Character) then return end
				if (inst.Position - origin).Magnitude > 150 then return end
				local size = inst.Size
				if math.max(size.X, size.Y, size.Z) > 14 then return end
				candidates[inst] = inst.Position
			end

			local addConnection = (not usePrediction) and workspace.DescendantAdded:Connect(consider) or nil
			local captureEnd = os.clock() + TRAIL_SEARCH_WINDOW
			local trackedPart
			while not usePrediction and V.ShowTrail and not trackedPart and os.clock() < captureEnd and not unloaded do
				local best, bestScore
				for part, firstPosition in pairs(candidates) do
					if part.Parent and part:IsDescendantOf(workspace) then
						local movement = part.Position - firstPosition
						local moved = movement.Magnitude
						if moved >= 2.5 and (part.Position - origin).Magnitude <= 150
							and movement.Unit:Dot(dir.Unit) > 0.2 then
							local score = moved
							if not bestScore or score > bestScore then
								best, bestScore = part, score
							end
						end
					else
						candidates[part] = nil
					end
				end
				trackedPart = best
				if not trackedPart then RunService.Heartbeat:Wait() end
			end

			if trackedPart and not unloaded then
				tracker.CFrame = CFrame.new(trackedPart.Position)
				trail.Enabled = true
				local lastPosition = trackedPart.Position
				local lastMovement = os.clock()
				local stopAt = os.clock() + 1.35
				while V.ShowTrail and not unloaded and os.clock() < stopAt do
					if not trackedPart.Parent or not trackedPart:IsDescendantOf(workspace) then break end
					local position = trackedPart.Position
					if (position - lastPosition).Magnitude > 0.05 then
						lastPosition, lastMovement = position, os.clock()
					elseif os.clock() - lastMovement > 0.25 then
						break
					end
					tracker.CFrame = CFrame.new(position)
					RunService.Heartbeat:Wait()
				end
			else
				local rayParams = RaycastParams.new()
				rayParams.FilterType = Enum.RaycastFilterType.Exclude
				rayParams.RespectCanCollide = true
				local ignored = { folder }
				if LP.Character then table.insert(ignored, LP.Character) end
				rayParams.FilterDescendantsInstances = ignored

				local gravity = getGravity()
				local velocity = dir.Unit * speed
				local previous = origin
				tracker.CFrame = CFrame.new(origin)
				trail.Enabled = true

				if usePrediction then
					local startClock = os.clock()
					while V.ShowTrail and not unloaded and tracker.Parent do
						local t = os.clock() - startClock
						if t > 2.8 then break end
						local nextPosition = origin + velocity * t + 0.5 * gravity * t * t
						local delta = nextPosition - previous
						local hit = nil
						if delta.Magnitude > 0.01 then
							hit = workspace:Raycast(previous, delta, rayParams)
							if hit then nextPosition = hit.Position end
						end
						tracker.CFrame = CFrame.new(nextPosition)
						previous = nextPosition
						if hit then break end
						RunService.Heartbeat:Wait()
					end
				else
					local flightTime = math.clamp(145 / speed, 0.55, 1.25)
					local steps = math.clamp(math.floor(flightTime * 35), 20, 44)
					for i = 1, steps do
						if not V.ShowTrail or unloaded or not tracker.Parent then break end
						local t = flightTime * (i / steps)
						local nextPosition = origin + velocity * t + 0.5 * gravity * t * t
						local delta = nextPosition - previous
						local hit = nil
						if delta.Magnitude > 0.01 then
							hit = workspace:Raycast(previous, delta, rayParams)
							if hit then nextPosition = hit.Position end
						end
						tracker.CFrame = CFrame.new(nextPosition)
						previous = nextPosition
						if hit then break end
						RunService.Heartbeat:Wait()
					end
				end
			end

			if addConnection and addConnection.Connected then addConnection:Disconnect() end
			trail.Enabled = false
			local cleanupAt = os.clock() + TRAIL_LIFETIME + 0.1
			while os.clock() < cleanupAt and not unloaded do
				task.wait(0.1)
			end
			if folder.Parent then folder:Destroy() end
		end)
	end

	local function applyPayload(payload, origin, dir, speed)
		payload.Origin = origin
		payload.Direction = dir
		if payload.Velocity ~= nil then payload.Velocity = dir * speed end
		if viewDelayFn then
			pcall(function() payload.ViewDelay = viewDelayFn(origin, dir) end)
		end
	end

	V.NamecallHandler = function(old, self, ...)
		local method = getnamecallmethod()
		if not V.Enabled or (method ~= "FireServer" and method ~= "fireServer") then
			if setnamecallmethod and method then setnamecallmethod(method) end
			return old(self, ...)
		end
		local isSpear = false
		pcall(function()
			isSpear = typeof(self) == "Instance" and string.lower(self.Name) == "spearthrow"
		end)
		if not isSpear then
			if setnamecallmethod then pcall(setnamecallmethod, method) end
			return old(self, ...)
		end
		if checkcaller and checkcaller() then
			if setnamecallmethod then pcall(setnamecallmethod, method) end
			return old(self, ...)
		end

		local args = table.pack(...)
		local trailOrigin, trailDir, trailSpeed
		local trailPredicted = false

		pcall(function()
			local char = LP.Character
			if not char or not isSpearActive(char) then return end
			local chargingNow = char:GetAttribute("spearmode") == true
			local recent = os.clock() - (V.LastSpearMode or -math.huge) <= 0.9
			local equippedSpear = char:GetAttribute("VeilSpearEquipped") == true
			local thrown = false
			if endAttackCache then
				local okU, ups = pcall(getupvalues, endAttackCache)
				thrown = okU and type(ups) == "table" and ups[2] == true
			end
			if not (chargingNow or recent or equippedSpear or thrown) then return end
			local camera = workspace.CurrentCamera
			if not camera then return end
			local payload = type(args[1]) == "table" and args[1] or nil

			local origin
			if payload and typeof(payload.Origin) == "Vector3" then
				origin = payload.Origin
			elseif typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
				origin = args[1]
			elseif typeof(args[1]) == "Vector3" and type(args[2]) == "number" and typeof(args[3]) == "Vector3" then
				origin = args[3]
			else
				origin = camera.CFrame.Position + camera.CFrame.LookVector * BAL.SpawnOffset
			end

			local speedForm = payload == nil and typeof(args[1]) == "Vector3" and type(args[2]) == "number"
			local charge = speedForm and BAL.FullChargeTime or getChargeTime()
			local target = V.TargetChar
			local redirected = false

			if target and target.Parent then
				local dir, _, speed = solveThrow(target, origin, charge)
				if dir then
					trailOrigin, trailDir, trailSpeed = origin, dir, speed
					if payload then
						local ok = pcall(applyPayload, payload, origin, dir, speed)
						if ok then redirected = true
						else
							local clone = table.clone and table.clone(payload) or nil
							if clone and pcall(applyPayload, clone, origin, dir, speed) then
								args[1] = clone
								redirected = true
							end
						end
					elseif typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
						args[1], args[2] = origin, dir
						redirected = true
					elseif speedForm then
						args[1], args[2] = dir, speed
						redirected = true
					elseif typeof(args[1]) == "Vector3" then
						args[1] = dir
						redirected = true
					end
				end
			end

			trailPredicted = redirected

			if not redirected then
				trailOrigin, trailDir, trailSpeed = nil, nil, nil
				if payload and typeof(payload.Direction) == "Vector3" then
					trailOrigin = origin
					trailDir = payload.Direction
					trailSpeed = typeof(payload.Velocity) == "Vector3" and payload.Velocity.Magnitude
						or math.clamp(charge * (tonumber(V.SpearSpeed) or 180), 1, 200)
				elseif typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
					trailOrigin, trailDir = args[1], args[2]
					trailSpeed = math.clamp(charge * (tonumber(V.SpearSpeed) or 180), 1, 200)
				end
			end
		end)

		if setnamecallmethod then pcall(setnamecallmethod, method) end
		if setnamecallmethod then pcall(setnamecallmethod, method) end
		local ret = old(self, unpack(args, 1, args.n))
		if trailOrigin and V.ShowTrail then task.defer(showTrail, trailOrigin, trailDir, trailSpeed, trailPredicted) end
		return ret
	end

	local function guiParent()
		local parent
		pcall(function() parent = (gethui and gethui()) or game:GetService("CoreGui") end)
		return parent or LP:WaitForChild("PlayerGui")
	end

	local sg = Instance.new("ScreenGui")
	sg.Name = "KinonSilentSpear"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.Parent = guiParent()

	local TARGET_COLOR = Color3.fromRGB(190, 50, 65)

	local line = Instance.new("Frame")
	line.Name = "TargetLine"
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	line.BackgroundTransparency = 0.15
	line.BorderSizePixel = 0
	line.Visible = false
	line.Parent = sg

	local fovCircle = Instance.new("Frame")
	fovCircle.Name = "FovCircle"
	fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
	fovCircle.BackgroundTransparency = 1
	fovCircle.BorderSizePixel = 0
	fovCircle.Visible = false
	fovCircle.Parent = sg
	Instance.new("UICorner", fovCircle).CornerRadius = UDim.new(1, 0)
	local fovStroke = Instance.new("UIStroke", fovCircle)
	fovStroke.Color = Color3.fromRGB(255, 255, 255)
	fovStroke.Thickness = 1.5
	fovStroke.Transparency = 0.35

	local function updateFovCircle(on)
		if on then
			local cam = workspace.CurrentCamera
			if cam then
				local r = math.clamp(tonumber(V.FOV) or 240, 40, 600)
				fovCircle.Size = UDim2.fromOffset(r * 2, r * 2)
				fovCircle.Position = UDim2.fromOffset(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
				fovCircle.Visible = true
				return
			end
		end
		fovCircle.Visible = false
	end

	local ring = Instance.new("BillboardGui")
	ring.Name = "KINON_SpearRing"
	ring.AlwaysOnTop = true
	ring.LightInfluence = 0
	ring.ResetOnSpawn = false
	ring.Size = UDim2.fromOffset(64, 64)
	ring.Enabled = false
	local ringFrame = Instance.new("Frame", ring)
	ringFrame.Size = UDim2.fromScale(1, 1)
	ringFrame.BackgroundTransparency = 1
	ringFrame.BorderSizePixel = 0
	Instance.new("UICorner", ringFrame).CornerRadius = UDim.new(1, 0)
	local ringStroke = Instance.new("UIStroke", ringFrame)
	ringStroke.Color = Color3.fromRGB(220, 220, 220)
	ringStroke.Thickness = 1.5
	ringStroke.Transparency = 0.35

	local lastNamed = nil
	local function paintName(char, on)
		if not char then return end
		pcall(function()
			local bb = char:FindFirstChild("PE_Text")
			local box = bb and bb:FindFirstChild("Box")
			local row = box and box:FindFirstChild("NameRow")
			local lbl = row and row:FindFirstChild("NameText")
			if lbl then
				lbl.TextColor3 = on and TARGET_COLOR or Color3.fromRGB(57, 255, 20)
			end
		end)
	end

	local function hideVisuals()
		pcall(function() line.Visible = false end)
		pcall(State.ClearMark, "spear")
		pcall(function() ring.Enabled = false; ring.Adornee = nil; ring.Parent = nil end)
	end

	V.DestroyEsp = function()
		paintName(lastNamed, false)
		lastNamed = nil
		V.TargetChar = nil
		V.CurPart, V.CurPoint, V.CurOrigin = nil, nil, nil
		hideVisuals()
		tracker.char, tracker.samples = nil, {}
	end

	V.RenderConn = RunService.RenderStepped:Connect(function()
		updateFovCircle(not unloaded and V.Enabled and V.ShowFov and LP.Team and LP.Team.Name == "Killer")
		if unloaded or not V.Enabled then
			if V.TargetChar or line.Visible or ring.Enabled then V.DestroyEsp() end
			return
		end

		local t = pick(candidates())
		local nowC = os.clock()
		if t then
			V.LastT, V.LastSeen = t, nowC
		elseif V.LastT and nowC - (V.LastSeen or 0) < 0.3 then
			local lt = V.LastT
			local lh = lt.hum
			if lt.hrp and lt.hrp.Parent and lh and lh.Parent and lh.Health > 0 then t = lt end
		end
		V.TargetChar = t and t.char or nil
		V.CurPart = t and t.hrp or nil
		do
			local mc = LP.Character
			if mc and mc:GetAttribute("spearmode") == true then V.LastSpearMode = os.clock() end
		end
		if not (LP.Team and LP.Team.Name == "Killer") then
			paintName(lastNamed, false)
			lastNamed = nil
			hideVisuals()
			return
		end
		if V.TargetChar ~= lastNamed then
			paintName(lastNamed, false)
			paintName(V.TargetChar, true)
			lastNamed = V.TargetChar
		end

		if V.TargetChar then
			local hrp = t.hrp
			trackTarget(V.TargetChar, hrp)
			pcall(State.SetMark, "spear", V.TargetChar, TARGET_COLOR)

			if ring.Adornee ~= hrp or ring.Parent ~= hrp then
				ring.Parent = hrp
				ring.Adornee = hrp
			end
			ring.Enabled = true

			local cam = workspace.CurrentCamera
			local sp, on = cam:WorldToViewportPoint(hrp.Position)
			if on and sp.Z > 0 then
				local vp = cam.ViewportSize
				local from = Vector2.new(vp.X / 2, vp.Y)
				local to = Vector2.new(sp.X, sp.Y)
				local d = to - from
				line.Size = UDim2.fromOffset(d.Magnitude, 1.5)
				line.Position = UDim2.fromOffset((from.X + to.X) / 2, (from.Y + to.Y) / 2)
				line.Rotation = math.deg(math.atan2(d.Y, d.X))
				line.Visible = true
			else
				line.Visible = false
			end
		else
			hideVisuals()
			tracker.char, tracker.samples = nil, {}
		end
	end)

	V.Destroy = function()
		V.Enabled = false
		V.Dead = true
		if V.RenderConn then pcall(function() V.RenderConn:Disconnect() end); V.RenderConn = nil end
		paintName(lastNamed, false)
		pcall(State.ClearMark, "spear")
		pcall(function() ring:Destroy() end)
		pcall(function() sg:Destroy() end)
		V.TargetChar = nil
		V.CurPart, V.CurPoint, V.CurOrigin = nil, nil, nil
	end

	if not V.Installed.namecall and hookmetamethod and getnamecallmethod then
		pcall(function()
			local old
			old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
				local method = getnamecallmethod()
				if method == "FireServer" or method == "fireServer" then
					local fr = State.FlashRemote
					if fr and self == fr and State.FlashSetActive then
						local fa = { ... }
						pcall(State.FlashSetActive, fa[2] == true, fa[1])
						if setnamecallmethod then pcall(setnamecallmethod, method) end
					end
					if State.AntiBlindOn and not (checkcaller and checkcaller()) and State.IsKillerNow and State.IsKillerNow() then
						local blockBlind = false
						pcall(function()
							local n = string.lower(tostring(self.Name))
							if n:find("blind", 1, true) and self.ClassName == "RemoteEvent" then blockBlind = true end
						end)
						if blockBlind then return nil end
						if setnamecallmethod then pcall(setnamecallmethod, method) end
					end
					local ns = State.NoSlow
					if ns and (ns.K or ns.S) and not (checkcaller and checkcaller()) then
						local block = false
						pcall(function()
							if self.Name == "Fall" and self.Parent and self.Parent.Name == "Mechanics" then
								block = true
							end
						end)
						if block then return nil end
						if setnamecallmethod then pcall(setnamecallmethod, method) end
					end
				end
				if setnamecallmethod and method then setnamecallmethod(method) end
				local handler = V.NamecallHandler
				if handler then return handler(old, self, ...) end
				return old(self, ...)
			end))
			V.Installed.namecall = true
		end)
	end
	V.HookOk = V.Installed.namecall == true

	return V
end)()

local function getTOFGunPart(ch)
	local tool = ch and ch:FindFirstChild("Twist of Fate", true)
	if not tool then return nil end

	local rightArm = tool:FindFirstChild("Right Arm", true)
	if rightArm then
		for _, name in ipairs({ "gun", "EmperorGun" }) do
			local gun = rightArm:FindFirstChild(name)
			if gun then
				if gun:IsA("BasePart") then return gun end
				local part = gun:FindFirstChildWhichIsA("BasePart", true)
				if part then return part end
			end
		end
	end

	if tool:IsA("BasePart") then return tool end
	return tool:FindFirstChildWhichIsA("BasePart", true)
end

local function getTOFLaserOrigin(ch)
	local gunPart = getTOFGunPart(ch)
	if not gunPart then return nil end
	-- pakai attachment moncong kalau ada (lebih akurat daripada pusat part -> laser tidak miring ke samping)
	local root = gunPart.Parent
	for _, holder in ipairs({ gunPart, root }) do
		if holder then
			for _, d in ipairs(holder:GetDescendants()) do
				if d:IsA("Attachment") then
					local n = d.Name:lower()
					if n:find("muzzle", 1, true) or n:find("barrel", 1, true) or n:find("firepoint", 1, true)
						or n:find("shoot", 1, true) or n:find("tip", 1, true) or n:find("bullet", 1, true) then
						return d.WorldPosition
					end
				end
			end
		end
	end
	return gunPart.Position
end

State.TOF = {
	Enabled = false,
	ShowLaser = false,
	TargetMode = "Killer",
	FOV = 250,
	Smooth = 50,
	Predict = 12,
	Vis = true,
}

do
	local marks = {}
	local function setNameColor(char, color)
		pcall(function()
			local bb = char and char:FindFirstChild("PE_Text")
			local box = bb and bb:FindFirstChild("Box")
			local row = box and box:FindFirstChild("NameRow")
			local lbl = row and row:FindFirstChild("NameText")
			if lbl and lbl:IsA("TextLabel") then lbl.TextColor3 = color end
		end)
	end
	local function clear(key)
		local m = marks[key]
		if not m then return end
		marks[key] = nil
		if m.highlight then pcall(function() m.highlight:Destroy() end) end
		if m.char then
			local stillMarked, activeColor = false, nil
			for _, other in pairs(marks) do
				if other.char == m.char then
					stillMarked = true
					activeColor = other.color
					break
				end
			end
			if stillMarked then
				setNameColor(m.char, activeColor or Color3.fromRGB(255, 40, 40))
			else
				setNameColor(m.char, Color3.fromRGB(57, 255, 20))
			end
		end
	end
	State.ClearMark = clear
	State.SetMark = function(key, char, color)
		if not char or not char.Parent then return clear(key) end
		local m = marks[key]
		if m and m.char == char and m.highlight and m.highlight.Parent == char then
			m.highlight.FillColor = color
			m.highlight.OutlineColor = Color3.new(1, 1, 1)
			m.highlight.FillTransparency = 0.6
			m.highlight.OutlineTransparency = 0.35
			m.color = color
			setNameColor(char, color)
			return
		end
		clear(key)
		local hl = Instance.new("Highlight")
		hl.Name = "KINON_TargetHighlight_" .. tostring(key)
		hl.Adornee = char
		hl.FillColor = color
		hl.OutlineColor = Color3.new(1, 1, 1)
		hl.FillTransparency = 0.6
		hl.OutlineTransparency = 0.35
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.Parent = char
		setNameColor(char, color)
		marks[key] = { char = char, highlight = hl, color = color }
	end
	State.DestroyMarks = function()
		for k in pairs(marks) do clear(k) end
	end
end

State.Motion = {}
do
	local M = State.Motion
	local exp = math.exp
	function M.Regress(list, tn, window, tau)
		if not list then return nil end
		local sw, sdt, sdt2, n = 0, 0, 0, 0
		local sp, sdtp = Vector3.zero, Vector3.zero
		for i = #list, 1, -1 do
			local e = list[i]
			local dt = e.t - tn
			if dt < -window then break end
			local w = exp(dt / tau)
			sw = sw + w
			sdt = sdt + w * dt
			sdt2 = sdt2 + w * dt * dt
			sp = sp + e.p * w
			sdtp = sdtp + e.p * (w * dt)
			n = n + 1
		end
		if n < 3 then return nil end
		local denom = sw * sdt2 - sdt * sdt
		if denom < 1e-9 then return nil end
		local slope = (sdtp * sw - sp * sdt) / denom
		local c = (sp - slope * sdt) / sw
		return slope, c, n
	end
	function M.Estimate(list)
		if not list or #list < 4 then return nil end
		local tn = list[#list].t
		local vS = M.Regress(list, tn, 0.14, 0.07)
		local vL = M.Regress(list, tn, 0.40, 0.2)
		if not vS and not vL then return nil end
		if not vS then return vL, Vector3.zero, false end
		if not vL then return vS, Vector3.zero, false end
		local fs, fl = Vector3.new(vS.X, 0, vS.Z), Vector3.new(vL.X, 0, vL.Z)
		local reversal = fl.Magnitude > 2 and fs.Magnitude > 2 and fs:Dot(fl) < 0
		local vel = reversal and vS or (vS * 0.7 + vL * 0.3)
		local acc = (vS - vL) / 0.12
		if acc.Magnitude > 50 then acc = acc.Unit * 50 end
		return vel, acc, reversal
	end
end

State.AimHold = { held = false, ok = false, tried = false }
do
	local AH = State.AimHold
	local old
	AH.Install = function()
		if AH.tried then return end
		AH.tried = true
		if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return end
		local wrapf = newcclosure or function(f) return f end
		local ok = pcall(function()
			old = hookmetamethod(game, "__namecall", wrapf(function(self, ...)
				local method = getnamecallmethod()
				if setnamecallmethod then setnamecallmethod(method) end
				if not unloaded and method == "FireServer" and typeof(self) == "Instance" and self.Name == "AimHold" and self.ClassName == "RemoteEvent" then
					local v = select(2, ...)
					if type(v) == "boolean" and not AH.synthetic then AH.held = v end
				end
				if setnamecallmethod then setnamecallmethod(method) end
				return old(self, ...)
			end))
		end)
		AH.ok = ok and old ~= nil
	end
end

State.TOFSilent = { Enabled = false }

State.TOFObj = (function()
	local T = State.TOF
	local obj = {}
	local conns, btnConns = {}, {}
	local holding, token, curBtn, laserPart = false, 0, nil, nil
	local renderBindName = "KINON_TOFAimlockLaser_" .. tostring(LP.UserId)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local laserRay = RaycastParams.new()
	laserRay.FilterType = Enum.RaycastFilterType.Exclude

	local function hideLaser()
		if laserPart then laserPart.Transparency = 1 end
	end

	local function visible(part)
		local cam = workspace.CurrentCamera
		if not cam then return true end
		rp.FilterDescendantsInstances = { LP.Character }
		local origin = cam.CFrame.Position
		local result = workspace:Raycast(origin, part.Position - origin, rp)
		if not result then return true end
		return result.Instance:IsDescendantOf(part.Parent)
	end

	local function laserBlocked(origin, targetPart)
		local ignore = { LP.Character, targetPart.Parent }
		local dir = targetPart.Position - origin
		for _ = 1, 6 do
			laserRay.FilterDescendantsInstances = ignore
			local res = workspace:Raycast(origin, dir, laserRay)
			if not res then return false end
			local inst = res.Instance
			if inst.CanCollide == false or inst.Transparency >= 0.95 then
				ignore[#ignore + 1] = inst
			else
				return true
			end
		end
		return true
	end

	local function updateLaser(origin, to)
		if not (T.ShowLaser and origin and to) then return hideLaser() end
		if not (laserPart and laserPart.Parent) then
			local p = Instance.new("Part")
			p.Name = "KinonLaser"
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Material = Enum.Material.Neon
			p.Color = Color3.fromRGB(255, 60, 60)
			p.Parent = workspace
			laserPart = p
		end
		local dist = (to - origin).Magnitude
		if dist < 0.5 then return hideLaser() end
		local thick = math.clamp(dist * 0.0015, 0.12, 0.3)
		laserPart.Size = Vector3.new(thick, thick, dist)
		laserPart.CFrame = CFrame.new((origin + to) / 2, to)
		laserPart.Transparency = 0
	end

	local function findButton()
		local cur = LP:FindFirstChild("PlayerGui")
		for seg in string.gmatch("Survivor-mob.Controls.Gui-mob", "[^%.]+") do
			cur = cur and cur:FindFirstChild(seg)
		end
		return cur
	end

	local function closest()
		local cam = workspace.CurrentCamera
		if not cam then return nil end
		local word = T.TargetMode == "Survivor" and "survivor" or "killer"
		local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
		local best, shortest = nil, tonumber(T.FOV) or 250
		local function consider(char)
			if not char then return end
			local part = char:FindFirstChild("HumanoidRootPart")
			local hum = char:FindFirstChildOfClass("Humanoid")
			if part and hum and hum.Health > 0 then
				local pos, vis = cam:WorldToViewportPoint(part.Position)
				if vis then
					local d = (Vector2.new(pos.X, pos.Y) - center).Magnitude
					if d < shortest and (not T.Vis or visible(part)) then
						shortest = d
						best = part
					end
				end
			end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP and p.Character and p.Team and string.find(string.lower(p.Team.Name), word, 1, true) then
				consider(p.Character)
			end
		end
		for _, bot in ipairs(State.BotTargetUtil.GetAll()) do
			local isKiller = State.BotTargetUtil.IsKillerModel(bot)
			if (word == "killer" and isKiller) or (word ~= "killer" and not isKiller) then
				consider(bot)
			end
		end
		return best
	end

	local function step()
		if unloaded or not T.Enabled then return end
		local AH = State.AimHold
		local char = LP.Character
		if AH.held and not (char and char:FindFirstChild("Twist of Fate")) then AH.held = false end
		local aiming = holding or (AH.ok and AH.held)
		local laserOn = T.ShowLaser and ((AH.ok and AH.held) or (not AH.ok and holding))
		if not aiming and not laserOn then return hideLaser() end
		local cam = workspace.CurrentCamera
		if not cam then return hideLaser() end
		local target = closest()
		local aimPos
		if target then
			local v = target.AssemblyLinearVelocity
			aimPos = target.Position + Vector3.new(v.X, 0, v.Z) * ((tonumber(T.Predict) or 0) / 100)
			if aiming then
				local k = math.clamp((tonumber(T.Smooth) or 50) / 100, 0.05, 1)
				cam.CFrame = cam.CFrame:Lerp(CFrame.new(cam.CFrame.Position, aimPos), k)
			end
		end
		if not laserOn then return hideLaser() end
		local origin = getTOFLaserOrigin(char)
		if not origin then return hideLaser() end
		local dir
		if aimPos and (aimPos - origin).Magnitude > 0.5 then
			dir = (aimPos - origin).Unit
		else
			dir = cam.CFrame.LookVector
		end
		laserRay.FilterDescendantsInstances = { char }
		local hit = workspace:Raycast(origin, dir * 500, laserRay)
		pcall(updateLaser, origin, hit and hit.Position or (origin + dir * 500))
	end

	local function teardown()
		token = token + 1
		pcall(function() RunService:UnbindFromRenderStep(renderBindName) end)
		holding = false
		for _, c in ipairs(conns) do c:Disconnect() end
		for _, c in ipairs(btnConns) do c:Disconnect() end
		conns, btnConns, curBtn = {}, {}, nil
		if laserPart then pcall(function() laserPart:Destroy() end); laserPart = nil end
	end

	function obj:SetEnabled(v)
		T.Enabled = v == true
		teardown()
		if not T.Enabled then return end
		State.AimHold.Install()
		local my = token
		RunService:BindToRenderStep(renderBindName, Enum.RenderPriority.Last.Value, function()
			if token == my then pcall(step) end
		end)
		conns[#conns + 1] = UserInputService.InputBegan:Connect(function(input, gp)
			if gp then return end
			if input.UserInputType == Enum.UserInputType.MouseButton2 then holding = true end
		end)
		conns[#conns + 1] = UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton2 then holding = false end
		end)
		task.spawn(function()
			while token == my and not unloaded do
				local btn = findButton()
				if btn and btn ~= curBtn then
					for _, c in ipairs(btnConns) do c:Disconnect() end
					btnConns = {}
					curBtn = btn
					btnConns[#btnConns + 1] = btn.InputBegan:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton2 then
							holding = true
						end
					end)
					btnConns[#btnConns + 1] = btn.InputEnded:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton2 then
							holding = false
						end
					end)
				end
				task.wait(1)
			end
		end)
	end

	function obj:Destroy()
		T.Enabled = false
		teardown()
	end

	return obj
end)()

Hooks.TOF = function(s)
	State.TOFObj:SetEnabled(s.Enabled)
	if State.TofInstantObj then State.TofInstantObj:Refresh() end
end

Hooks.TOFSilent = function() end

State.AimFlash = { Enabled = false, Range = 120, AimPart = "Head", Smooth = 35, ShowLaser = true }

State.FlashObj = (function()
	local FL = State.AimFlash
	local obj = {}
	local conn, laser
	local active, flashPart = false, nil
	local token = 0

	local function holdingFlashlight()
		local c = LP.Character
		if not c then return false end
		for _, t in ipairs(c:GetChildren()) do
			if t:IsA("Tool") then
				local n = string.lower(t.Name)
				if string.find(n, "flash", 1, true) or string.find(n, "torch", 1, true) then return true end
			end
		end
		return false
	end

	local function clearLaser()
		if laser then pcall(function() laser:Destroy() end); laser = nil end
	end

	local function targetPart(char)
		local p = char:FindFirstChild(FL.AimPart or "Head")
		if p and p:IsA("BasePart") then return p end
		return char:FindFirstChild("Head") or char:FindFirstChild("UpperTorso")
			or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
	end

	local function pickTarget(myPos)
		local best, bestDist = nil, tonumber(FL.Range) or 120
		local function consider(char, isKiller)
			if not isKiller or not char then return end
			local hum = char:FindFirstChildOfClass("Humanoid")
			local part = targetPart(char)
			if hum and hum.Health > 0 and char:GetAttribute("State") ~= "Dead" and part then
				local d = (myPos - part.Position).Magnitude
				if d <= bestDist then best, bestDist = part, d end
			end
		end
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LP and plr.Character and plr.Team
				and string.find(string.lower(plr.Team.Name), "killer", 1, true) then
				consider(plr.Character, true)
			end
		end
		for _, bot in ipairs(State.BotTargetUtil.GetKillerModels()) do
			consider(bot, true)
		end
		return best
	end

	local function laserOrigin(cam)
		if typeof(flashPart) == "Instance" and flashPart.Parent then
			if flashPart:IsA("BasePart") then return flashPart.Position end
			local p = flashPart:FindFirstChildWhichIsA("BasePart", true)
			if p then return p.Position end
		end
		local c = LP.Character
		local hand = c and (c:FindFirstChild("RightHand") or c:FindFirstChild("Right Arm") or c:FindFirstChild("HumanoidRootPart"))
		if hand and hand:IsA("BasePart") then return hand.Position end
		return cam.CFrame.Position
	end

	local function updateLaser(op, tp)
		if not (laser and laser.Parent) then
			local l = Instance.new("Part")
			l.Name = "VDFlashlightLaser"
			l.Anchored, l.CanCollide, l.CanTouch, l.CanQuery, l.CastShadow = true, false, false, false, false
			l.Material = Enum.Material.Neon
			l.Color = Color3.fromRGB(255, 255, 255)
			l.Parent = workspace
			laser = l
		end
		local d = (tp - op).Magnitude
		if d < 0.1 then return end
		laser.Size = Vector3.new(0.16, 0.16, d)
		laser.CFrame = CFrame.new((op + tp) / 2, tp)
		laser.Transparency = 0.35
	end

	local function isActive()
		if State.SpearObj and State.SpearObj.HookOk and State.FlashRemote then return active end
		return holdingFlashlight()
	end

	local function step()
		if unloaded or not FL.Enabled then return end
		local c = LP.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local cam = workspace.CurrentCamera
		if not root or not cam or not isActive() then
			if laser then laser.Transparency = 1 end
			return
		end
		local part = pickTarget(root.Position)
		if not part then
			if laser then laser.Transparency = 1 end
			return
		end
		if FL.ShowLaser then
			pcall(updateLaser, laserOrigin(cam), part.Position)
		elseif laser then
			laser.Transparency = 1
		end
		local k = math.clamp((tonumber(FL.Smooth) or 35) / 100, 0.05, 1)
		cam.CFrame = cam.CFrame:Lerp(CFrame.new(cam.CFrame.Position, part.Position), k)
		root.CFrame = CFrame.new(root.Position, Vector3.new(part.Position.X, root.Position.Y, part.Position.Z))
	end

	State.FlashSetActive = function(on, part)
		active = on == true
		flashPart = active and part or nil
	end

	function obj:SetEnabled(v)
		FL.Enabled = v == true
		if conn then conn:Disconnect(); conn = nil end
		token = token + 1
		active, flashPart = false, nil
		clearLaser()
		if FL.Enabled then
			local my = token
			conn = RunService.RenderStepped:Connect(function() pcall(step) end)
			task.spawn(function()
				for _ = 1, 40 do
					if token ~= my or unloaded then return end
					local r = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
					local i = r and r:FindFirstChild("Items")
					local f = i and i:FindFirstChild("Flashlight")
					local a = f and f:FindFirstChild("Activate")
					if a and a:IsA("RemoteEvent") then
						State.FlashRemote = a
						return
					end
					task.wait(0.5)
				end
			end)
		end
	end

	function obj:Destroy()
		FL.Enabled = false
		token = token + 1
		if conn then conn:Disconnect(); conn = nil end
		State.FlashRemote = nil
		clearLaser()
	end

	return obj
end)()

Hooks.AimFlash = function(s)
	State.FlashObj:SetEnabled(s.Enabled)
end

State.NoSlow = { K = false, S = false }

State.Spear = State.SpearObj
Hooks.Spear = function(s)
	if State.SpearInstantObj then State.SpearInstantObj:Refresh() end
	if not s.Enabled then return end
	if not s.HookOk then
		warn("[" .. HUB_NAME .. "] Silent Spear: your executor does not support hookmetamethod, this feature will not work.")
	end
	if not (LP.Team and LP.Team.Name == "Killer") then
		warn("[" .. HUB_NAME .. "] Silent Spear: only works while you are the Killer.")
	end
end

State.SpearAimlock = (function()
	local UIS = game:GetService("UserInputService")
	local CFG = { SPAWN_OFFSET = 3, MAX_DIST = 2000, HYSTERESIS = 0.75 }
	local S = { Enabled = false, FOV = 120, Speed = 165, Gravity = 98.1, MaxLife = 4, TargetChar = nil, FovAim = true, Highlight = true, Smooth = false, SmoothAmt = 35 }
	local St = {
		charging = false, attacking = false, locked = nil,
		button = nil, conns = {}, uisConns = {},
		render = nil, thread = nil, accum = 0,
	}

	local function ballisticCheck(origin, target, speed, gravity, maxLife)
		local delta = target - origin
		local d = Vector3.new(delta.X, 0, delta.Z).Magnitude
		local y = delta.Y
		if d < 0.1 then return math.abs(y) / speed <= maxLife end
		local v2 = speed * speed
		local disc = v2 * v2 - gravity * (gravity * d * d + 2 * y * v2)
		if disc < 0 then return false end
		local tanTheta = (v2 - math.sqrt(disc)) / (gravity * d)
		local cosT = math.cos(math.atan(tanTheta))
		if cosT <= 0.001 then return false end
		local t = d / (speed * cosT)
		return t >= 0 and t <= maxLife
	end

	local function computeAim(origin, target, speed, gravity, maxLife)
		local dir = (target - origin).Unit
		for _ = 1, 3 do
			local ao = origin + dir * CFG.SPAWN_OFFSET
			local delta = target - ao
			local horiz = Vector3.new(delta.X, 0, delta.Z)
			local d = horiz.Magnitude
			local y = delta.Y
			if d < 0.1 then return (target - origin).Unit, true end
			local v2 = speed * speed
			local disc = v2 * v2 - gravity * (gravity * d * d + 2 * y * v2)
			if disc < 0 then return (target - origin).Unit, false end
			local theta = math.atan((v2 - math.sqrt(disc)) / (gravity * d))
			dir = (horiz.Unit * math.cos(theta)) + Vector3.new(0, math.sin(theta), 0)
		end
		local fo = origin + dir * CFG.SPAWN_OFFSET
		return dir, ballisticCheck(fo, target, speed, gravity, maxLife)
	end

	local function isReachable(origin, target)
		local dir = (target - origin).Unit
		local ao = origin + dir * CFG.SPAWN_OFFSET
		if ballisticCheck(ao, target, S.Speed, S.Gravity, S.MaxLife) then return true end
		local _, ok = computeAim(origin, target, S.Speed, S.Gravity, S.MaxLife)
		return ok
	end

	local function getFovRadius()
		local cam = workspace.CurrentCamera
		if not cam then return 0 end
		local vp = cam.ViewportSize
		local camFov = math.rad(cam.FieldOfView)
		local half = math.rad(math.min(S.FOV, 359) * 0.5)
		return math.min((vp.Y / 2) * (math.tan(half) / math.tan(camFov / 2)), vp.Y * 0.95)
	end

	local function isEnemy(plr)
		if plr == LP then return false end
		local a, b = LP.Team, plr.Team
		if not a or not b then return false end
		return a ~= b
	end

	local function isValidTarget(char, hum)
		if not hum or hum.Health <= 20 then return false end
		if char:GetAttribute("Knocked") or char:GetAttribute("IsKnocked") then return false end
		if char:GetAttribute("IsHooked") then return false end
		local hp = char:GetAttribute("HookPhase") or char:GetAttribute("HookedPhase")
		if type(hp) == "number" and hp > 0 then return false end
		return true
	end

	local function getAttackButton()
		local pg = LP:FindFirstChild("PlayerGui")
		local mob = pg and pg:FindFirstChild("Slasher-mob")
		local ctrl = mob and mob:FindFirstChild("Controls")
		local btn = ctrl and (ctrl:FindFirstChild("attack") or ctrl:FindFirstChild("Attack"))
		if btn and btn:IsA("GuiObject") then return btn end
		return nil
	end

	local function unbindButton()
		for _, c in ipairs(St.conns) do pcall(function() c:Disconnect() end) end
		St.conns = {}
		St.button = nil
	end

	local function startAttack()
		St.attacking = true
		St.locked = nil
		S.TargetChar = nil
		St.accum = 1
	end

	local function isAttackInput(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end

	local function bindButton()
		local btn = getAttackButton()
		if not btn then
			if St.button then unbindButton() end
			return
		end
		if btn == St.button then return end
		unbindButton()
		St.button = btn
		table.insert(St.conns, btn.InputBegan:Connect(function(input)
			if isAttackInput(input) then startAttack() end
		end))
		table.insert(St.conns, btn.InputEnded:Connect(function(input)
			if isAttackInput(input) then St.attacking = false end
		end))
	end

	local function updateTarget(dt)
		local cam = workspace.CurrentCamera
		if not cam then return end
		St.accum = St.accum + dt
		if St.accum < 0.05 then return end
		St.accum = 0

		local vp = cam.ViewportSize
		local center = Vector2.new(vp.X / 2, vp.Y / 2)
		local r = getFovRadius()
		local camPos = cam.CFrame.Position

		local currentSd
		if St.locked then
			local currHRP = St.locked:FindFirstChild("HumanoidRootPart")
			if currHRP then
				local csp, con = cam:WorldToViewportPoint(currHRP.Position)
				if con then currentSd = (Vector2.new(csp.X, csp.Y) - center).Magnitude end
			end
		end

		local best, bestD = nil, math.huge
		local function consider(ch)
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if hrp and hum and isValidTarget(ch, hum) and (hrp.Position - camPos).Magnitude <= CFG.MAX_DIST then
				if isReachable(camPos, hrp.Position) then
					local sp, on = cam:WorldToViewportPoint(hrp.Position)
					local sd
					if on then
						sd = (Vector2.new(sp.X, sp.Y) - center).Magnitude
						if S.FovAim and sd > r then sd = nil end
					elseif not S.FovAim then
						sd = 5000 + (hrp.Position - camPos).Magnitude
					end
					if sd and sd < bestD then best, bestD = ch, sd end
				end
			end
		end
		for _, plr in ipairs(Players:GetPlayers()) do
			if isEnemy(plr) then consider(plr.Character) end
		end
		for _, bot in ipairs(State.BotTargetUtil.GetAll()) do
			if not State.BotTargetUtil.IsKillerModel(bot) then consider(bot) end
		end

		if currentSd and bestD and St.locked and St.locked ~= best and bestD > currentSd * CFG.HYSTERESIS then
			best = St.locked
		end
		St.locked = best
		S.TargetChar = best
	end

	local function onRender(dt)
		if unloaded or not S.Enabled then return end
		if not (St.charging and St.attacking) then
			if St.locked then St.locked = nil; S.TargetChar = nil end
			pcall(State.ClearMark, "aimspear")
			return
		end
		updateTarget(dt)
		if not St.locked then return end
		local cam = workspace.CurrentCamera
		local tc = St.locked
		local tp = tc and tc:FindFirstChild("HumanoidRootPart")
		if not (cam and tp) then St.locked = nil; S.TargetChar = nil; return end
		local origin = cam.CFrame.Position
		local dir, reachable = computeAim(origin, tp.Position, S.Speed, S.Gravity, S.MaxLife)
		if reachable then
			local goal = CFrame.lookAt(origin, origin + dir)
			if S.Smooth then
				local a = 1 - (1 - math.clamp((tonumber(S.SmoothAmt) or 35) / 100, 0.02, 1)) ^ (math.clamp(dt, 0.001, 0.1) * 60)
				cam.CFrame = cam.CFrame:Lerp(goal, a)
			else
				cam.CFrame = goal
			end
			if S.Highlight and tc then
				pcall(State.SetMark, "aimspear", tc, Color3.fromRGB(190, 50, 65))
			else
				pcall(State.ClearMark, "aimspear")
			end
		else
			pcall(State.ClearMark, "aimspear")
			St.locked = nil
			S.TargetChar = nil
		end
	end

	local function stop()
		if St.render then St.render:Disconnect(); St.render = nil end
		if St.thread then pcall(task.cancel, St.thread); St.thread = nil end
		for _, c in ipairs(St.uisConns) do pcall(function() c:Disconnect() end) end
		St.uisConns = {}
		unbindButton()
		St.charging, St.attacking, St.locked = false, false, nil
		S.TargetChar = nil
		pcall(State.ClearMark, "aimspear")
	end

	function S.Refresh()
		if S.Enabled and not unloaded then
			if not St.render then St.render = RunService.RenderStepped:Connect(onRender) end
			if #St.uisConns == 0 then
				table.insert(St.uisConns, UIS.InputBegan:Connect(function(input, processed)
					if input.UserInputType == Enum.UserInputType.MouseButton1 and not processed then startAttack() end
				end))
				table.insert(St.uisConns, UIS.InputEnded:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 then St.attacking = false end
				end))
			end
			if not St.thread then
				St.thread = task.spawn(function()
					while S.Enabled and not unloaded do
						task.wait(0.1)
						local c = LP.Character
						if c then
							local equipped = LP:GetAttribute("EquippedItem")
							local hasSpear = c:FindFirstChild("Spear") ~= nil or equipped == "Veil Spear" or equipped == "Spear"
							St.charging = hasSpear and c:GetAttribute("spearmode") == true
						else
							St.charging, St.attacking = false, false
						end
						bindButton()
					end
					St.thread = nil
				end)
			end
		else
			stop()
		end
	end

	function S.Destroy()
		S.Enabled = false
		stop()
	end

	return S
end)()
Hooks.SpearAimlock = function(s)
	s.Refresh()
end

State.SilentChain = (function()
	local Teams = game:GetService("Teams")
	local CollectionService = game:GetService("CollectionService")
	local RunService = game:GetService("RunService")

	local S = {
		Enabled = false,
		Debug = false,
		Range = 50,
		Speed = 140,
		PredMultiplier = 1.0,
		Prediction = true,
		Highlight = true,
		AimHeightOffset = 0.5,
		HookOk = false,
	}

	local function log(msg)
	end

	local HISTORY_WINDOW = 0.15
	local HISTORY_KEEP = 0.4
	local MAX_SPEED = 50
	local TELEPORT_STEP = 12
	local history = setmetatable({}, { __mode = "k" })

	local function recordPosition(hrp, now)
		local list = history[hrp]
		if not list then
			list = {}
			history[hrp] = list
		end
		local pos = hrp.Position
		local last = list[#list]
		if last and (pos - last.p).Magnitude > TELEPORT_STEP then
			table.clear(list)
		end
		list[#list + 1] = { t = now, p = pos }
		while #list > 2 and now - list[1].t > HISTORY_KEEP do
			table.remove(list, 1)
		end
	end

	local function clampFlat(v)
		local flat = Vector3.new(v.X, 0, v.Z)
		if flat.Magnitude > MAX_SPEED then flat = flat.Unit * MAX_SPEED end
		return flat
	end

	local function getVelocity(hrp)
		if not hrp then return Vector3.zero end
		local list = history[hrp]
		if list and #list >= 2 then
			local newest = list[#list]
			local oldest = newest
			for i = #list - 1, 1, -1 do
				if newest.t - list[i].t <= HISTORY_WINDOW then
					oldest = list[i]
				else
					break
				end
			end
			local dt = newest.t - oldest.t
			if dt > 0.02 then
				return clampFlat((newest.p - oldest.p) / dt)
			end
		end
		return clampFlat(hrp.AssemblyLinearVelocity or hrp.Velocity or Vector3.zero)
	end

	local function getPing()
		local ok, ping = pcall(function() return LP:GetNetworkPing() end)
		if ok and type(ping) == "number" then return math.clamp(ping, 0, 0.3) end
		return 0
	end

	local function solveLead(origin, aimPoint, vel)
		local speed = math.max(S.Speed, 1)
		local ping = getPing()
		local t = (aimPoint - origin).Magnitude / speed
		local lead = Vector3.zero
		for _ = 1, 3 do
			lead = vel * (math.min(t, 0.8) + ping) * S.PredMultiplier
			t = ((aimPoint + lead) - origin).Magnitude / speed
		end
		return lead
	end

	local function canLatch(char)
		if not char or not char.Parent then return false end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return false end
		if char:GetAttribute("Knocked") then return false end
		if char:GetAttribute("IsHooked") or char:GetAttribute("IsCarried") or char:GetAttribute("IsCarrying") then return false end
		if char:GetAttribute("Trapped") then return false end
		return true
	end

	local KILLER_WORDS = { "killer", "murderer", "hunter", "assassin", "slasher", "psycho", "enemy" }
	local function isSurvivor(plr)
		if plr == LP then return false end
		local team = plr.Team
		if team then
			local n = team.Name:lower()
			for _, word in ipairs(KILLER_WORDS) do
				if n:find(word, 1, true) then return false end
			end
			return true
		end
		return #Teams:GetTeams() > 0
	end

	local function getTarget()
		local myChar = LP.Character
		if not myChar then return nil end
		local myRoot = myChar:FindFirstChild("HumanoidRootPart")
		if not myRoot then return nil end

		local bestTarget, bestDist = nil, S.Range
		local function check(char)
			if not char or char == myChar then return end
			if not canLatch(char) then return end
			local root = char:FindFirstChild("HumanoidRootPart")
			if not root then return end
			local d = (root.Position - myRoot.Position).Magnitude
			if d <= S.Range and d < bestDist then
				bestDist = d
				bestTarget = root
			end
		end
		for _, plr in ipairs(Players:GetPlayers()) do
			if isSurvivor(plr) then check(plr.Character) end
		end
		for _, bot in ipairs(State.BotTargetUtil.GetAll()) do
			if not State.BotTargetUtil.IsKillerModel(bot) then check(bot) end
		end
		return bestTarget
	end

	track(RunService.Heartbeat:Connect(function()
		if not S.Enabled or unloaded then return end
		local now = os.clock()
		for _, plr in ipairs(Players:GetPlayers()) do
			if isSurvivor(plr) then
				local char = plr.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if root then recordPosition(root, now) end
			end
		end
		for _, bot in ipairs(State.BotTargetUtil.GetAll()) do
			if not State.BotTargetUtil.IsKillerModel(bot) then
				local root = bot:FindFirstChild("HumanoidRootPart")
				if root then recordPosition(root, now) end
			end
		end
	end))

	track(RunService.RenderStepped:Connect(function()
		if S.Enabled and S.Highlight and not unloaded then
			local t = getTarget()
			local char = t and t.Parent
			if char then
				pcall(State.SetMark, "chain", char, Color3.fromRGB(190, 40, 45))
				return
			end
		end
		pcall(State.ClearMark, "chain")
	end))

	local function redirect(args)
		local target = getTarget()
		if not target then return false end

		local char = LP.Character
		local head = char and char:FindFirstChild("Head")
		if not head then return false end

		local origin = head.Position
		local aimPoint = target.Position + Vector3.new(0, S.AimHeightOffset, 0)

		local lead = 0
		if S.Prediction and S.PredMultiplier > 0 then
			local leadVec = solveLead(origin, aimPoint, getVelocity(target))
			aimPoint = aimPoint + leadVec
			lead = leadVec.Magnitude
		end

		local dirVec = aimPoint - origin
		local dist = dirVec.Magnitude
		if dist < 0.001 then return false end
		local dir = dirVec.Unit

		if typeof(args[1]) == "Vector3" then
			args[1] = dir
			return true
		end
		if type(args[3]) == "table" then
			if typeof(args[3].Origin) == "Vector3" then
				args[3].Origin = origin
			end
			if typeof(args[3].Direction) == "Vector3" then
				args[3].Direction = dir
				return true
			end
		end
		return false
	end

	local oldNamecall
	function S.Install()
		if S.HookOk then return true end
		if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then
			return false
		end
		local wrap = newcclosure or function(f) return f end

		oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
			local method = getnamecallmethod()
			if setnamecallmethod then setnamecallmethod(method) end

			if unloaded or not S.Enabled then
				return oldNamecall(self, ...)
			end

			if method == "FireServer"
				and typeof(self) == "Instance"
				and self.ClassName == "RemoteEvent"
				and self.Name == "ChainThrow" then
				local args = table.pack(...)
				log("ChainThrow n=" .. tostring(args.n))
				local ok, changed = pcall(redirect, args)
				if ok and changed then
					if setnamecallmethod then setnamecallmethod(method) end
					return oldNamecall(self, table.unpack(args, 1, args.n))
				end
			end

			if setnamecallmethod then setnamecallmethod(method) end
			return oldNamecall(self, ...)
		end))

		S.HookOk = true
		log("hook installed")
		return true
	end

	function S.Destroy()
		S.Enabled = false
		pcall(State.ClearMark, "chain")
	end

	return S
end)()

Hooks.SilentChain = function(s)
	if not s.Enabled then return end
	if not s.HookOk then s.Install() end
	if not s.HookOk then
		warn("[" .. HUB_NAME .. "] Silent Chain: your executor does not support hookmetamethod, this feature will not work.")
	end
end

do
local CAM_ACTION_WORDS = { "break", "kick", "pallet", "damage", "sabotage", "generator", "repair", "vault", "mantle",
	"window", "hook", "heal", "grab", "pickup", "carry", "drop", "slide", "gate", "open" }
local CAM_ANIM_WORDS = { "break", "pallet", "kick", "damage", "sabotage", "generator" }

local function camAttrBusy(inst)
	if not inst then return false end
	local ok, attrs = pcall(function() return inst:GetAttributes() end)
	if not ok or type(attrs) ~= "table" then return false end
	for name, value in pairs(attrs) do
		if value == true then
			local n = string.lower(tostring(name))
			if not (n:find("^can") or n:find("^has") or n:find("^allow") or n:find("able$")) then
				for _, w in ipairs(CAM_ACTION_WORDS) do
					if n:find(w, 1, true) then return true end
				end
			end
		end
	end
	return false
end

local function camAnimBusy(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then return false end
	local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
	if not ok or type(tracks) ~= "table" then return false end
	for _, track in ipairs(tracks) do
		local anim = track.Animation
		local n = anim and string.lower(anim.Name or "") or ""
		if n ~= "" then
			for _, w in ipairs(CAM_ANIM_WORDS) do
				if n:find(w, 1, true) then return true end
			end
		end
	end
	return false
end

local camBusyAt, camBusyValue = 0, false

local function computeCameraBusy()
	-- Dulu "sibuk" juga saat ada prompt interaksi (dekat vault/pallet), Immobile, animasi pallet, dst. -> FOV/stretch/
	-- stiffness langsung dilepas tiap berinteraksi. Sekarang hanya saat kamera benar-benar diambil alih game
	-- (cutscene: CameraType bukan Custom) atau saat sedang digendong.
	local cam = workspace.CurrentCamera
	if cam and cam.CameraType ~= Enum.CameraType.Custom then return true end
	local char = LP.Character
	return char ~= nil and char:GetAttribute("IsCarried") == true
end

State.CameraBusy = function()
	local now = os.clock()
	if now - camBusyAt < 0.1 then return camBusyValue end
	camBusyAt = now
	local ok, busy = pcall(computeCameraBusy)
	camBusyValue = ok and busy == true
	return camBusyValue
end
end

State.CameraSettings = {
	Enabled = false,
	ZoomOn = true, Zoom = 1000,
	FOVOn = false, FOV = 70,
	StiffOn = false, Stiff = 3,
	StretchOn = false, Stretch = 5,
}

State.CameraObj = (function()
	local S = State.CameraSettings
	local M = {
		OriginalFOV = nil, OriginalZoom = nil, OriginalMinZoom = nil,
		StiffnessFocus = nil, Dead = false,
		_fovCam = nil, _fovConn = nil, _bound = false,
	}

	local function wantZoom() return S.Enabled and S.ZoomOn end
	local function wantFOV() return S.Enabled and S.FOVOn end
	local function wantStiff() return S.Enabled and S.StiffOn end
	local function wantStretch() return S.Enabled and S.StretchOn end

	local function applyZoom()
		if wantZoom() then
			if M.OriginalZoom == nil then
				M.OriginalZoom = LP.CameraMaxZoomDistance
				M.OriginalMinZoom = LP.CameraMinZoomDistance
			end
			local z = math.clamp(tonumber(S.Zoom) or 1000, 50, 100000)
			if LP.CameraMaxZoomDistance ~= z then LP.CameraMaxZoomDistance = z end
		elseif M.OriginalZoom ~= nil then
			LP.CameraMaxZoomDistance = M.OriginalZoom
			M.OriginalZoom, M.OriginalMinZoom = nil, nil
		end
	end

	local function applyFOV()
		local cam = workspace.CurrentCamera
		if not cam then return end
		if wantFOV() then
			if M.OriginalFOV == nil then
				M.OriginalFOV = cam.FieldOfView
				M._gameFov = cam.FieldOfView
				M._fovBlend = 1
				M._fovStamp = os.clock()
			end
			local now = os.clock()
			local dt = math.clamp(now - (M._fovStamp or now), 0, 0.1)
			M._fovStamp = now
			local goal = State.CameraBusy() and 0 or 1
			local blend = M._fovBlend or 1
			if blend < goal then blend = math.min(goal, blend + dt * 6)
			elseif blend > goal then blend = math.max(goal, blend - dt * 6) end
			M._fovBlend = blend
			local custom = math.clamp(tonumber(S.FOV) or 70, 1, 120)
			local gameFov = M._gameFov or custom
			local f = gameFov + (custom - gameFov) * blend
			if math.abs(cam.FieldOfView - f) > 0.01 then
				M._selfSet = true
				cam.FieldOfView = f
				M._selfSet = false
			end
		elseif M.OriginalFOV ~= nil then
			M._selfSet = true
			cam.FieldOfView = M._gameFov or M.OriginalFOV
			M._selfSet = false
			M.OriginalFOV, M._gameFov, M._fovBlend, M._fovStamp = nil, nil, nil, nil
		end
	end

	local function watchCamera()
		local cam = workspace.CurrentCamera
		if cam == M._fovCam then return end
		if M._fovConn then pcall(function() M._fovConn:Disconnect() end); M._fovConn = nil end
		M._fovCam = cam
		if cam then
			M._fovConn = cam:GetPropertyChangedSignal("FieldOfView"):Connect(function()
				if M.Dead or not wantFOV() or M._selfSet then return end
				M._gameFov = cam.FieldOfView
				pcall(applyFOV)
			end)
		end
	end

	local function stepStiffness(dt)
		if not wantStiff() then M.StiffnessFocus = nil; return end
		if State.CameraBusy() then M.StiffnessFocus = nil; return end
		local cam = workspace.CurrentCamera
		local char = LP.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not cam or not hum or not root or hum.Health <= 0 then M.StiffnessFocus = nil; return end
		local focus = root.Position
		local smooth = M.StiffnessFocus
		if not smooth or (smooth - focus).Magnitude > 20 then
			M.StiffnessFocus = focus
			return
		end
		local level = math.clamp(tonumber(S.Stiff) or 3, 1, 10)
		local tau = 0.04 + (level ^ 1.6) * 0.03
		smooth = smooth:Lerp(focus, 1 - math.exp(-dt / tau))
		local lag = focus - smooth
		if lag.Magnitude > 10 then smooth = focus - lag.Unit * 10 end
		M.StiffnessFocus = smooth
		local c = cam.CFrame
		cam.CFrame = CFrame.new(smooth + (c.Position - focus)) * (c - c.Position)
	end

	local function stepStretch()
		if not wantStretch() then return end
		local cam = workspace.CurrentCamera
		if not cam or State.CameraBusy() then M._stretchBase = nil return end
		local lv = math.clamp(tonumber(S.Stretch) or 5, 1, 10)
		local amount = 0.40 + ((lv - 1) / 9) * 0.60
		local base = cam.CFrame
		local stretched = base * CFrame.new(0, 0, 0, 1, 0, 0, 0, amount, 0, 0, 0, 1)
		M._stretchBase, M._stretchApplied = base, stretched
		cam.CFrame = stretched
	end

	local function bind()
		if M._bound then return end
		M._bound = true
		pcall(function() RunService:UnbindFromRenderStep("Kinon_CameraStiffness") end)
		pcall(function() RunService:UnbindFromRenderStep("Kinon_CameraStretch") end)
		pcall(function() RunService:UnbindFromRenderStep("Kinon_CameraFOV") end)
		pcall(function() RunService:UnbindFromRenderStep("Kinon_CameraRestore") end)
		RunService:BindToRenderStep("Kinon_CameraRestore", Enum.RenderPriority.First.Value, function()
			if M._stretchBase then
				local cam = workspace.CurrentCamera
				if cam and cam.CFrame == M._stretchApplied then cam.CFrame = M._stretchBase end
				M._stretchBase = nil
			end
		end)
		RunService:BindToRenderStep("Kinon_CameraStiffness", Enum.RenderPriority.Last.Value, function(dt)
			if M.Dead then return end
			pcall(stepStiffness, dt)
		end)
		RunService:BindToRenderStep("Kinon_CameraStretch", Enum.RenderPriority.Last.Value + 1, function()
			if M.Dead then return end
			pcall(stepStretch)
		end)
		RunService:BindToRenderStep("Kinon_CameraFOV", Enum.RenderPriority.Last.Value + 2, function()
			if M.Dead then return end
			pcall(watchCamera)
			pcall(applyFOV)
			pcall(applyZoom)
		end)
	end

	function M:Sync()
		if self.Dead then return end
		bind()
		pcall(applyZoom)
		pcall(applyFOV)
		if not wantStiff() then self.StiffnessFocus = nil end
	end

	function M:Destroy()
		self.Dead = true
		S.Enabled = false
		pcall(applyZoom)
		pcall(applyFOV)
		if self._fovConn then pcall(function() self._fovConn:Disconnect() end); self._fovConn = nil end
		pcall(function() RunService:UnbindFromRenderStep("Kinon_CameraStiffness") end)
		pcall(function() RunService:UnbindFromRenderStep("Kinon_CameraStretch") end)
		pcall(function() RunService:UnbindFromRenderStep("Kinon_CameraFOV") end)
		pcall(function() RunService:UnbindFromRenderStep("Kinon_CameraRestore") end)
		self._bound = false
	end

	return M
end)()

Hooks.CameraSettings = function(s)
	State.CameraObj:Sync()
	if State.HighCamObj then State.HighCamObj:Refresh() end
end

State.PerfObj = (function()
	local Lighting = game:GetService("Lighting")
	local MaterialService = game:GetService("MaterialService")

	local DEFAULT_CFG = {
		Enabled = false,
		FullBright = false, FullBrightValue = 3,
		CustomTime = false, TimeOfDay = 14,
		NoFog = false, NoShadow = false,
		LowGFX = false,
		LowGFX_Textures = false, LowGFX_Particles = false,
		LowGFX_VFX = false, LowGFX_Parts = false, LowGFX_Sky = false,
		RemoveTree = false, RemoveGrass = false, Keywords = "",
		GuardInterval = 1.0,
	}

	local Class = {}
	Class.__index = Class

	local function syncWeatherThemeOwnership()
		local theme = State.WeatherThemeObj
		if theme and type(theme.Sync) == "function" then
			task.defer(function()
				if not unloaded and State.WeatherThemeObj == theme then
					pcall(theme.Sync)
				end
			end)
		end
	end

	function Class.new()
		local self = setmetatable({}, Class)
		self.Settings = table.clone(DEFAULT_CFG)
		self._saved = {}
		self._savedLight = nil
		self._guardThread = nil
		self._streamConn = nil
		self._lightingConn = nil
		self._hidden = {}
		self._hiddenSet = {}
		self._removeConn = nil
		self._removeGen = 0
		self._removeActive = false
		return self
	end

	function Class:_snapshotLighting()
		if self._savedLight then return end
		local atm = Lighting:FindFirstChildOfClass("Atmosphere")
		self._savedLight = {
			Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime,
			FogStart = Lighting.FogStart, FogEnd = Lighting.FogEnd,
			FogColor = Lighting.FogColor, Ambient = Lighting.Ambient,
			OutdoorAmbient = Lighting.OutdoorAmbient, GlobalShadows = Lighting.GlobalShadows,
			Atmosphere = atm and {
				Density = atm.Density, Offset = atm.Offset,
				Glare = atm.Glare, Haze = atm.Haze,
				Color = atm.Color, Decay = atm.Decay,
			} or nil,
		}
	end

	function Class:_restoreLighting()
		local s = self._savedLight
		if not s then return end
		pcall(function()
			Lighting.Brightness = s.Brightness
			Lighting.ClockTime = s.ClockTime
			Lighting.Ambient = s.Ambient
			Lighting.OutdoorAmbient = s.OutdoorAmbient
			Lighting.GlobalShadows = s.GlobalShadows
			if self._ownAtm then
				self._ownAtm:Destroy()
				self._ownAtm = nil
			end
		end)
		self._savedLight = nil
	end

	function Class:_applyLighting()
		if self._fps then return end
		local S = self.Settings

		if S.FullBright then
			Lighting.Brightness = S.FullBrightValue
			Lighting.Ambient = Color3.fromRGB(200, 200, 200)
			Lighting.OutdoorAmbient = Color3.fromRGB(200, 200, 200)
		end

		if S.CustomTime then
			local timeValue = math.clamp(tonumber(S.TimeOfDay) or 14, 0, 24)
			-- ClockTime 24 is the same midnight boundary as 0; normalize it once
			-- so the engine does not alternate between 24 and 0 while enforcing it.
			Lighting.ClockTime = (timeValue >= 24) and 0 or timeValue
		end

		if S.NoShadow then
			Lighting.GlobalShadows = false
		elseif self._savedLight then
			Lighting.GlobalShadows = self._savedLight.GlobalShadows
		end
	end

	function Class:_fpsProcess(f, inst)
		if not inst or not inst.Parent then return end
		if inst:IsA("BasePart") then
			if inst.ClassName == "Terrain" then return end
			local m = inst:FindFirstAncestorOfClass("Model")
			if m and m:FindFirstChildOfClass("Humanoid") then return end
			if f.parts[inst] == nil then
				local tid
				if inst:IsA("MeshPart") then tid = inst.TextureID end
				local col = inst.Color
				f.parts[inst] = { inst.Material, inst.CastShadow, tid, col }
				inst.Material = Enum.Material.SmoothPlastic
				inst.CastShadow = false
				local lum = col.R * 0.3 + col.G * 0.59 + col.B * 0.11
				local v = 0.28 + lum * 0.4
				inst.Color = Color3.new(v, v, v * 1.12)
				if tid and tid ~= "" then pcall(function() inst.TextureID = "" end) end
			end
		elseif inst:IsA("Decal") or inst:IsA("Texture") then
			if f.decals[inst] == nil then
				f.decals[inst] = inst.Transparency
				inst.Transparency = 1
			end
		elseif inst:IsA("SurfaceAppearance") then
			f.skins[inst] = inst.Parent
			inst.Parent = nil
		elseif inst:IsA("ParticleEmitter") or inst:IsA("Smoke") or inst:IsA("Fire")
			or inst:IsA("Sparkles") or inst:IsA("Trail") then
			if f.fx[inst] == nil then
				f.fx[inst] = inst.Enabled
				inst.Enabled = false
			end
		elseif inst:IsA("PostEffect") then
			if f.fx[inst] == nil then
				f.fx[inst] = inst.Enabled
				inst.Enabled = false
			end
		elseif inst:IsA("Sky") and inst.Name ~= "KinonFPSSky" then
			f.skies[inst] = inst.Parent
			inst.Parent = nil
		elseif inst:IsA("Atmosphere") then
			if f.atm[inst] == nil then
				f.atm[inst] = { inst.Density, inst.Haze, inst.Glare }
				inst.Density = 0
				inst.Haze = 0
				inst.Glare = 0
			end
		end
	end

	function Class:_fpsLight(f, full)
		local want = f.want
		for k, v in pairs(want) do
			if Lighting[k] ~= v then
				pcall(function() Lighting[k] = v end)
			end
		end
		if not (f.sky and f.sky.Parent == Lighting) then
			local sk = Lighting:FindFirstChild("KinonFPSSky")
			if not sk then
				sk = Instance.new("Sky")
				sk.Name = "KinonFPSSky"
				sk.CelestialBodiesShown = false
				sk.StarCount = 0
				for _, face in ipairs({ "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" }) do
					sk[face] = ""
				end
				sk.Parent = Lighting
			end
			f.sky = sk
		end
		if full then
			for _, c in ipairs(Lighting:GetChildren()) do
				if c:IsA("Sky") and c ~= f.sky then
					f.skies[c] = Lighting
					c.Parent = nil
				end
			end
		end
	end

	function Class:_lightingWanted()
		local S = self.Settings
		return S.FullBright or S.NoFog or S.NoShadow or S.CustomTime
	end

	function Class:_startGuard()
		self._guardGen = (self._guardGen or 0) + 1
		local gen = self._guardGen
		if not self._guardThread then self._guardThread = true end

		task.spawn(function()
			while gen == self._guardGen and self.Settings.Enabled and self:_lightingWanted() and not unloaded do
				task.wait(self.Settings.GuardInterval)
				if gen ~= self._guardGen then break end
				pcall(function() self:_applyLighting() end)
			end
		end)

		if self._lightingConn then self._lightingConn:Disconnect() end
		self._lightingConn = Lighting.ChildAdded:Connect(function()
			if not self.Settings.Enabled then return end
			if not self:_lightingWanted() then return end
			task.defer(function() pcall(function() self:_applyLighting() end) end)
		end)
	end

	function Class:_stopGuard()
		self._guardGen = (self._guardGen or 0) + 1
		self._guardThread = nil
		if self._lightingConn then
			self._lightingConn:Disconnect()
			self._lightingConn = nil
		end
	end

	function Class:_save(obj, kind, extra)
		table.insert(self._saved, { obj = obj, kind = kind, extra = extra })
	end

	function Class:_processObject(obj)
		local S = self.Settings
		if not S.LowGFX or not obj then return end
		do
			local m = obj:FindFirstAncestorOfClass("Model")
			if m and m:FindFirstChildOfClass("Humanoid") then return end
		end

		if S.LowGFX_Parts
			and (obj:IsA("BasePart") or obj:IsA("UnionOperation") or obj:IsA("MeshPart"))
			and obj.Material ~= Enum.Material.SmoothPlastic then
			self:_save(obj, "Part", obj.Material)
			obj.Material = Enum.Material.SmoothPlastic
		end

		if S.LowGFX_Particles
			and (obj:IsA("ParticleEmitter") or obj:IsA("Smoke") or obj:IsA("Explosion")
				or obj:IsA("Sparkles") or obj:IsA("Fire"))
			and obj.Enabled ~= false then
			self:_save(obj, "Particle", true)
			obj.Enabled = false
		end

		if S.LowGFX_VFX
			and (obj:IsA("BloomEffect") or obj:IsA("BlurEffect") or obj:IsA("DepthOfFieldEffect")
				or obj:IsA("SunRaysEffect") or obj:IsA("ColorCorrectionEffect"))
			and obj.Enabled ~= false then
			self:_save(obj, "VFX", true)
			obj.Enabled = false
		end

		if S.LowGFX_Textures
			and (obj:IsA("Decal") or obj:IsA("Texture"))
			and obj.Texture ~= "" then
			self:_save(obj, "Texture", obj.Texture)
			obj.Texture = ""
		end

		if S.LowGFX_Sky and obj:IsA("Sky") then
			self:_save(obj, "Sky", obj.Parent)
			obj.Parent = nil
		end
	end

	function Class:_applyLowGFX()
		if not self.Settings.LowGFX or self._lowBusy then return end
		self._lowBusy = true

		for _, root in ipairs({ workspace, Lighting }) do
			local desc = root:GetDescendants()
			for i, d in ipairs(desc) do
				if i % 250 == 0 then task.wait() end
				self:_processObject(d)
			end
		end

		if self._streamConn then self._streamConn:Disconnect() end
		self._streamConn = workspace.DescendantAdded:Connect(function(d)
			if not self.Settings.Enabled or not self.Settings.LowGFX then return end
			task.defer(function() self:_processObject(d) end)
		end)
		self._lowBusy = false
	end

	function Class:_restoreLowGFX()
		self._lowBusy = false
		if self._streamConn then
			self._streamConn:Disconnect()
			self._streamConn = nil
		end

		for _, rec in ipairs(self._saved) do
			local obj = rec.obj
			if obj and obj.Parent then
				pcall(function()
					if rec.kind == "Part" then obj.Material = rec.extra
					elseif rec.kind == "Texture" then obj.Texture = rec.extra
					elseif rec.kind == "Particle" or rec.kind == "VFX" then obj.Enabled = rec.extra
					end
				end)
			elseif rec.kind == "Sky" and rec.extra and rec.obj then
				pcall(function() rec.obj.Parent = rec.extra end)
			end
		end
		self._saved = {}
	end

	local TREE_PATTERNS = {
		"%f[%a]trees?%f[%A]", "%f[%a]bush", "%f[%a]shrub", "%f[%a]foliage", "%f[%a]leaf", "%f[%a]leaves",
		"%f[%a]trunk", "%f[%a]branch", "%f[%a]stump", "%f[%a]pine", "%f[%a]oak", "%f[%a]birch",
		"%f[%a]spruce", "%f[%a]palm", "%f[%a]bamboo", "%f[%a]hedge", "%f[%a]cypress", "%f[%a]willow",
		"%f[%a]forest", "%f[%a]twig", "%f[%a]sapling", "%f[%a]canopy", "%f[%a]maple", "%f[%a]cedar",
	}
	local GRASS_PATTERNS = {
		"%f[%a]grass", "%f[%a]weeds?%f[%A]", "%f[%a]fern", "%f[%a]plants?%f[%A]", "%f[%a]vines?%f[%A]",
		"%f[%a]flowers?%f[%A]", "%f[%a]reeds?%f[%A]", "%f[%a]vegetation", "%f[%a]moss", "%f[%a]clover",
		"%f[%a]meadow",
	}
	local EXCLUDE_WORDS = {
		"generator", "pallet", "hook", "gate", "window", "vault", "exit", "chest", "locker", "door",
		"rock", "stone", "boulder", "crate", "barrel", "box", "brick", "wall", "fence", "street",
		"house", "home", "cabin", "building", "shed", "barn", "hut", "tent", "shack", "church", "roof",
		"floor", "stair", "porch", "basement", "garage", "bunker", "tower", "bridge",
		"temple", "mansion", "hospital", "school", "factory", "warehouse",
	}

	local function matchPatterns(name, list)
		local n = string.lower(name)
		for _, pat in ipairs(list) do
			if string.find(n, pat) then return true end
		end
		return false
	end

	local function matchPlain(name, list)
		local n = string.lower(name)
		for _, w in ipairs(list) do
			if string.find(n, w, 1, true) then return true end
		end
		return false
	end

	local function nameHit(self, name)
		return matchPatterns(name, self._tgPatterns) or matchPlain(name, self._tgCustom)
	end

	local function treeModel(self, m)
		local cache = self._tgCache
		local c = cache[m]
		if c == true then return true end
		if c and os.clock() < c then return false end
		local res = false
		if nameHit(self, m.Name) then
			res = true
		else
			local okSize, ext = pcall(function() return m:GetExtentsSize() end)
			if okSize and ext.Magnitude < 70 then
				local kids = m:GetChildren()
				local total, hits = math.min(#kids, 80), 0
				for i = 1, total do
					local kid = kids[i]
					if nameHit(self, kid.Name)
						or (kid:IsA("BasePart") and kid.Material == Enum.Material.LeafyGrass) then
						hits = hits + 1
					end
				end
				if total > 0 and hits >= math.max(1, math.floor(total * 0.3)) then res = true end
			end
		end
		cache[m] = res and true or (os.clock() + 40)
		return res
	end

	local GAMEPLAY_WORDS = {
		"generator", "pallet", "hook", "gate", "window", "vault", "exit", "chest", "locker", "door",
	}

	local function nameInfo(self, name)
		local cache = self._tgNames
		local c = cache[name]
		if c then return c end
		c = (nameHit(self, name) and 1 or 0)
			+ (matchPlain(name, EXCLUDE_WORDS) and 2 or 0)
			+ (matchPlain(name, GAMEPLAY_WORDS) and 4 or 0)
		cache[name] = c
		return c
	end

	local function gpUp(self, node)
		if node == nil or node == workspace then return false end
		local cache = self._tgGp
		local e = cache[node]
		if e and (e[2] == nil or os.clock() < e[2]) then return e[1] end
		local res = false
		if node:IsA("Model") then
			if bit32.band(nameInfo(self, node.Name), 4) ~= 0 then
				res = true
			elseif node:FindFirstChildOfClass("Humanoid") then
				res = true
			end
		end
		if not res then res = gpUp(self, node.Parent) end
		if res then
			cache[node] = { true, nil }
		else
			cache[node] = { false, os.clock() + 10 }
		end
		return res
	end

	local function chainOf(self, node)
		if node == nil or node == workspace then return 0 end
		local cache = self._tgChain
		local e = cache[node]
		if e and (e[2] == nil or os.clock() < e[2]) then return e[1] end
		local v, exp
		if gpUp(self, node) then
			v = -1
		else
			local info = nameInfo(self, node.Name)
			local isModel = node:IsA("Model")
			if isModel and bit32.band(info, 2) ~= 0 then
				v = -1
			elseif bit32.band(info, 1) ~= 0 then
				v = 1
			else
				local up = chainOf(self, node.Parent)
				if up == -1 or up == 1 then
					v = up
				elseif up == 2 then
					v, exp = 2, os.clock() + 8
				elseif isModel and treeModel(self, node) then
					v, exp = 2, os.clock() + 8
				else
					v, exp = 0, os.clock() + 8
				end
			end
		end
		cache[node] = { v, exp }
		return v
	end

	local function isFoliage(self, inst)
		local info = nameInfo(self, inst.Name)
		if bit32.band(info, 4) ~= 0 then return false end
		local parent = inst.Parent
		if gpUp(self, parent) then return false end
		if bit32.band(info, 2) ~= 0 then return false end
		if bit32.band(info, 1) ~= 0 then return true, true end
		local v = chainOf(self, parent)
		if v == 1 then return true, true end
		if v == 2 then return true, false end
		return false
	end

	local function hideInst(self, inst)
		local saved = self._tgSaved
		if saved[inst] then return end
		local S = self.Settings
		if inst:IsA("BasePart") then
			if inst:IsA("Terrain") then return end
			local sz = inst.Size
			if math.max(sz.X, sz.Z) > 90 then return end
			if math.max(sz.X, sz.Z) > 45 and not nameHit(self, inst.Name) then
				local okF, byName = isFoliage(self, inst)
				if not (okF and byName) then return end
			end
			if S.RemoveGrass and inst.Material == Enum.Material.Grass then
				saved[inst] = { kind = "mat", m = inst.Material }
				inst.Material = Enum.Material.Ground
				return
			end
			local leafy = inst.Material == Enum.Material.LeafyGrass and (S.RemoveGrass or S.RemoveTree)
			if not (leafy or isFoliage(self, inst)) then return end
			saved[inst] = {
				kind = "part", t = inst.Transparency, cs = inst.CastShadow,
				cc = inst.CanCollide, cq = inst.CanQuery, ct = inst.CanTouch,
			}
			inst.Transparency = 1
			inst.CastShadow = false
		elseif inst:IsA("Decal") or inst:IsA("Texture") then
			if not isFoliage(self, inst) then return end
			saved[inst] = { kind = "decal", t = inst.Transparency }
			inst.Transparency = 1
		elseif inst:IsA("ParticleEmitter") or inst:IsA("Beam") or inst:IsA("Trail") then
			if not isFoliage(self, inst) then return end
			saved[inst] = { kind = "fx", e = inst.Enabled }
			inst.Enabled = false
		end
	end

	function Class:_setTerrainGrassHidden(hidden)
		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if not terrain then return end
		local function put(v)
			local okCur, cur = pcall(function() return terrain.Decoration end)
			if okCur and cur == v then return end
			local ok = pcall(function() terrain.Decoration = v end)
			if (not ok or terrain.Decoration ~= v) and type(sethiddenproperty) == "function" then
				pcall(sethiddenproperty, terrain, "Decoration", v)
			end
		end
		if hidden then
			if self._terrainDecorationOriginal == nil then
				local ok, value = pcall(function() return terrain.Decoration end)
				if ok then self._terrainDecorationOriginal = value end
			end
			put(false)
		elseif self._terrainDecorationOriginal ~= nil then
			put(self._terrainDecorationOriginal)
			self._terrainDecorationOriginal = nil
		end
	end

	function Class:_scanRemove(gen)
		local stack = { workspace }
		local t0 = os.clock()
		while #stack > 0 do
			if gen ~= self._removeGen or not self._removeActive or unloaded then return end
			local node = table.remove(stack)
			local okKids, kids = pcall(function() return node:GetChildren() end)
			if okKids then
				for _, child in ipairs(kids) do
					pcall(hideInst, self, child)
					if not (child:IsA("Model") and child:FindFirstChildOfClass("Humanoid")) and not child:IsA("Terrain") then
						stack[#stack + 1] = child
					end
				end
			end
			if os.clock() - t0 > 0.004 then
				task.wait()
				t0 = os.clock()
			end
		end
	end

	function Class:_applyRemove()
		local S = self.Settings
		local patterns = {}
		if S.RemoveTree then
			for _, p in ipairs(TREE_PATTERNS) do table.insert(patterns, p) end
		end
		if S.RemoveGrass then
			for _, p in ipairs(GRASS_PATTERNS) do table.insert(patterns, p) end
		end
		local custom = {}
		if S.RemoveTree then
			for _, w in ipairs({
				"beechwoodtreevar0", "beechwoodtreevar2", "beechwoodtreevar3", "bushvar1",
				"deadredwoodtreevar1", "dogwoodtreevar0", "fernvar1", "mapleleaftreevar0",
				"redwoodtreevar0", "redwoodtreevar1", "leaves", "trunk",
			}) do table.insert(custom, w) end
		end
		if #patterns > 0 then
			for part in string.gmatch(string.lower(S.Keywords or ""), "[^,]+") do
				local word = part:match("^%s*(.-)%s*$")
				if word ~= "" then table.insert(custom, word) end
			end
		end
		self._tgPatterns, self._tgCustom = patterns, custom
		self._tgCache = setmetatable({}, { __mode = "k" })
		self._tgNames = {}
		self._tgGp = setmetatable({}, { __mode = "k" })
		self._tgChain = setmetatable({}, { __mode = "k" })
		self._tgSaved = self._tgSaved or setmetatable({}, { __mode = "k" })
		self:_setTerrainGrassHidden(S.RemoveGrass == true)
		if #patterns == 0 then
			self._removeActive = false
			return
		end

		self._removeActive = true
		self._removeGen = (self._removeGen or 0) + 1
		local gen = self._removeGen

		if self._removeConn then self._removeConn:Disconnect() end
		if self._removeConn2 then self._removeConn2:Disconnect() end
		local queue, head = {}, 1
		local spent = 0
		self._removeConn = workspace.DescendantAdded:Connect(function(d)
			if not (self._removeActive and gen == self._removeGen) then return end
			if spent < 0.003 then
				local t0 = os.clock()
				pcall(hideInst, self, d)
				spent = spent + (os.clock() - t0)
			else
				queue[#queue + 1] = d
			end
		end)
		self._removeConn2 = RunService.RenderStepped:Connect(function()
			spent = 0
			if head > #queue then
				if head > 1 then queue, head = {}, 1 end
				return
			end
			if not self._removeActive or gen ~= self._removeGen then return end
			local t0 = os.clock()
			while head <= #queue do
				local inst = queue[head]
				queue[head] = false
				head = head + 1
				if inst and inst.Parent then pcall(hideInst, self, inst) end
				if os.clock() - t0 > 0.0025 then break end
			end
		end)

		task.spawn(function()
			local reassertAt = os.clock() + 10
			while S.Enabled and gen == self._removeGen and not unloaded do
				task.wait(2)
				if gen ~= self._removeGen then break end
				if S.RemoveGrass then self:_setTerrainGrassHidden(true) end
				if os.clock() >= reassertAt then
					reassertAt = os.clock() + 10
					local snap = {}
					for inst in pairs(self._tgSaved) do snap[#snap + 1] = inst end
					for i, inst in ipairs(snap) do
						if gen ~= self._removeGen then break end
						local o = self._tgSaved[inst]
						if o and inst.Parent then
							pcall(function()
								if o.kind == "part" or o.kind == "decal" then
									if inst.Transparency ~= 1 then inst.Transparency = 1 end
								elseif o.kind == "fx" then
									if inst.Enabled then inst.Enabled = false end
								elseif o.kind == "mat" then
									if inst.Material == Enum.Material.Grass then inst.Material = Enum.Material.Ground end
								end
							end)
						end
						if i % 300 == 0 then task.wait() end
					end
				end
			end
		end)

		self:_scanRemove(gen)
	end

	function Class:_restoreRemove()
		self._removeActive = false
		self._removeGen = (self._removeGen or 0) + 1
		if self._removeConn then
			self._removeConn:Disconnect()
			self._removeConn = nil
		end
		if self._removeConn2 then
			self._removeConn2:Disconnect()
			self._removeConn2 = nil
		end
		for inst, o in pairs(self._tgSaved or {}) do
			pcall(function()
				if o.kind == "part" then
					inst.Transparency = o.t
					inst.CastShadow = o.cs
					inst.CanCollide = o.cc
					inst.CanQuery = o.cq
					inst.CanTouch = o.ct
				elseif o.kind == "mat" then
					inst.Material = o.m
				elseif o.kind == "decal" then
					inst.Transparency = o.t
				elseif o.kind == "fx" then
					inst.Enabled = o.e
				end
			end)
		end
		self._tgSaved = setmetatable({}, { __mode = "k" })
		self:_setTerrainGrassHidden(false)
	end

	function Class:Refresh()
		if not self.Settings.Enabled then return end
		self:_applyLighting()
		if self.Settings.LowGFX and #self._saved == 0 then
			task.spawn(function() self:_applyLowGFX() end)
		end
	end

	function Class:Start()
		self.Settings.Enabled = true
		self:_snapshotLighting()
		self:_applyLighting()
		self:_startGuard()
		syncWeatherThemeOwnership()
		if self.Settings.LowGFX then
			task.spawn(function() self:_applyLowGFX() end)
		end
		task.spawn(function() self:_applyRemove() end)
	end

	function Class:Stop()
		self.Settings.Enabled = false
		self:_stopGuard()
		self:_restoreLowGFX()
		self:_restoreRemove()
		self:_restoreLighting()
		syncWeatherThemeOwnership()
	end

	function Class:Set(key, value)
		self.Settings[key] = value
		if not self.Settings.Enabled then return end

		if key == "LowGFX" and value == false then
			self:_restoreLowGFX()
		end
		if key == "FullBright" or key == "NoFog" or key == "NoShadow" or key == "CustomTime" then
			self:_restoreLighting()
		end
		if key == "RemoveTree" or key == "RemoveGrass" or key == "Keywords" then
			self:_restoreRemove()
			task.spawn(function() self:_applyRemove() end)
		end
		if key:sub(1, 7) == "LowGFX_" and self.Settings.LowGFX then
			self:_restoreLowGFX()
			task.spawn(function() self:_applyLowGFX() end)
		end

		if self:_lightingWanted() then
			self:_snapshotLighting()
			self:_startGuard()
		else
			self:_restoreLighting()
			self:_stopGuard()
		end
		self:Refresh()
		syncWeatherThemeOwnership()
	end

	return Class.new()
end)()

State.WorldSettings = State.PerfObj.Settings
Hooks.WorldSettings = function(s)
	if s.Enabled then State.PerfObj:Start() else State.PerfObj:Stop() end
end

local Lucide = _G.KinonLucide
local pendingFeatureIcons = {}
local function getFeatureIconAsset(name)
	if not Lucide or type(Lucide.GetAsset) ~= "function" then return nil end
	local ok, asset = pcall(Lucide.GetAsset, name, 48)
	if not ok or not asset then ok, asset = pcall(Lucide.GetAsset, name) end
	return ok and type(asset) == "table" and asset or nil
end
local function attachFeatureIcon(labelObject, name, color)
	if not labelObject or not labelObject.Parent then return false end
	local asset = getFeatureIconAsset(name)
	if not asset or not asset.Url then return false end
	local image = labelObject:FindFirstChild("KinonLucideImage")
	if not image then
		image = Instance.new("ImageLabel")
		image.Name = "KinonLucideImage"
		image.Size = UDim2.fromScale(1, 1)
		image.Position = UDim2.fromScale(0.5, 0.5)
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.BackgroundTransparency = 1
		image.ZIndex = labelObject.ZIndex + 1
		image.Parent = labelObject
	end
	image.Image = asset.Url
	image.ImageRectSize = asset.ImageRectSize
	image.ImageRectOffset = asset.ImageRectOffset
	image.ImageColor3 = color
	labelObject.TextTransparency = 1
	return true
end
if not Lucide then
	task.spawn(function()
		local ok, res = pcall(function()
			local source = game:HttpGet("https://github.com/latte-soft/lucide-roblox/releases/latest/download/lucide-roblox.luau")
			local compiler = loadstring(source)
			if type(compiler) ~= "function" then error("Lucide source could not be compiled") end
			return compiler()
		end)
		if ok and type(res) == "table" and type(res.GetAsset) == "function" then
			Lucide = res
			_G.KinonLucide = res
			for _, entry in ipairs(pendingFeatureIcons) do
				if not attachFeatureIcon(entry.Label, entry.Name, entry.Color) and entry.Label and entry.Label.Parent then
					entry.Label.TextTransparency = 0
				end
			end
			table.clear(pendingFeatureIcons)
		else
			warn("[" .. HUB_NAME .. "] Lucide load failed; using text icon fallbacks.")
			table.clear(pendingFeatureIcons)
		end
	end)
end

local WHITE = Color3.new(1, 1, 1)
local C = {
	Panel    = Color3.fromRGB(8, 8, 8),
	Card     = Color3.fromRGB(18, 18, 18),
	Surface  = Color3.fromRGB(34, 34, 34),
	Accent   = Color3.fromRGB(245, 245, 245),
	OnAccent = Color3.fromRGB(10, 10, 10),
	Text     = Color3.fromRGB(245, 245, 245),
	Muted    = Color3.fromRGB(176, 176, 176),
	Sub      = Color3.fromRGB(122, 122, 122),
}

local WIDTH      = 400
local HEADER_H   = 42
local CARD_H     = 52
local OPT_H      = 34
local MAX_BODY_H = 300
local NOTCH_W, NOTCH_H, NOTCH_Y = 212, 38, 8

local function new(class, props, parent)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do inst[k] = v end
	inst.Parent = parent
	return inst
end

local function corner(inst, r)
	return new("UICorner", { CornerRadius = UDim.new(0, r) }, inst)
end

local function icon(name, size, color, parent, extra)
	local props = {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
	}
	for k, v in pairs(extra or {}) do props[k] = v end

	if Lucide then
		local asset = getFeatureIconAsset(name)
		if asset and asset.Url then
			props.Image = asset.Url
			props.ImageRectSize = asset.ImageRectSize
			props.ImageRectOffset = asset.ImageRectOffset
			props.ImageColor3 = color
			return new("ImageLabel", props, parent)
		end
	end

	props.Text = name:sub(1, 1):upper()
	props.TextColor3 = color
	props.Font = Enum.Font.GothamBold
	props.TextSize = size - 2
	local fallback = new("TextLabel", props, parent)
	if not Lucide then
		pendingFeatureIcons[#pendingFeatureIcons + 1] = { Label = fallback, Name = name, Color = color }
	end
	return fallback
end

local function tweenIconColor(inst, color)
	local image = inst and inst:FindFirstChild("KinonLucideImage")
	if image then
		TweenService:Create(image, TweenInfo.new(0.18), { ImageColor3 = color }):Play()
	else
		local prop = inst:IsA("ImageLabel") and "ImageColor3" or "TextColor3"
		TweenService:Create(inst, TweenInfo.new(0.18), { [prop] = color }):Play()
	end
end

local function getParent()
	local ok, ui = pcall(function() return gethui and gethui() end)
	if ok and ui then return ui end
	local core = game:GetService("CoreGui")
	local okTest = pcall(function()
		local t = Instance.new("Folder"); t.Parent = core; t:Destroy()
	end)
	if okTest then return core end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local parent = getParent()
for _, p in ipairs({ parent, LocalPlayer:FindFirstChild("PlayerGui") }) do
	local old = p and p:FindFirstChild(GUI_NAME)
	if old then old:Destroy() end
end

local Gui = new("ScreenGui", {
	Name = GUI_NAME,
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
if syn and syn.protect_gui then pcall(syn.protect_gui, Gui) end
Gui.Parent = parent

local VD_SkipParryOptions = {
	["106871536134254"] = false,
	["117070354890871"] = false,
	["73681849513551"] = false,
	["100014992013740"] = false,
}
local VD_SkipParryNameToId = {
	["Masked Alex Attack"] = "106871536134254",
	["Masked Alex Lunge"]  = "117070354890871",
	["Hidden Dash"]        = "73681849513551",
	["Abyswalker Slash"]   = "100014992013740",
}

local KINON_SKIP_PARRY_RANGE = 15 -- Skip Parry hanya aktif kalau killer dalam 15 studs
local KINON_LungeAnimationIds = {
	[VD_SkipParryNameToId["Masked Alex Lunge"]] = true,
	[VD_SkipParryNameToId["Hidden Dash"]] = true,
}

local FloatingParryButtonEnabled = false
local ParryUIRefresh = function() end

local ParryCirclePart, ParryCircleAdornment

local function KINON_ShouldPassFaceCheck(killerRoot, playerRoot)
	if Parry.AggressiveMode then
		return true
	end
	if not killerRoot or not playerRoot then
		return false
	end
	-- cek sederhana: apakah killer sedang menghadap kita
	local offset = playerRoot.Position - killerRoot.Position
	offset = Vector3.new(offset.X, 0, offset.Z)
	local look = killerRoot.CFrame.LookVector
	look = Vector3.new(look.X, 0, look.Z)
	if offset.Magnitude < 0.05 or look.Magnitude < 0.05 then return true end
	local sensitivity = math.clamp(tonumber(Parry.FaceSensitivity) or 10, 0, 10) / 10
	local maxAngle = 20 + sensitivity * 100
	-- killer dekat sedang memutar badan saat mengayun: sudut dilonggarkan supaya tidak telat
	local dist = offset.Magnitude
	if dist <= 2.5 then return true end
	if dist <= 7 then maxAngle = math.min(maxAngle + 45, 160) end
	return look.Unit:Dot(offset.Unit) >= math.cos(math.rad(maxAngle))
end

local function CreateCustomParryGUI()
	local shared = _G.KINON_AutoParryShortcut
	if type(shared) ~= "table" then shared = {}; _G.KINON_AutoParryShortcut = shared end
	if shared.InputConn then pcall(function() shared.InputConn:Disconnect() end); shared.InputConn = nil end
	if shared.Gui then pcall(function() shared.Gui:Destroy() end); shared.Gui = nil end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "KINON_AutoParryShortcut"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 1000
	screenGui.IgnoreGuiInset = true
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = parent
	shared.Gui = screenGui
	shared.GuiVisible = true

	local frame = Instance.new("Frame")
	frame.Name = "Frame"
	frame.Size = UDim2.fromOffset(142, 34)
	frame.Position = shared.Position or UDim2.new(1, -138, 0.35, 0)
	frame.BackgroundColor3 = WHITE
	frame.BackgroundTransparency = 0.02
	frame.Active = true
	frame.BorderSizePixel = 0
	frame.Parent = screenGui
	frame.ZIndex = 150
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 9)

	local frameStroke = Instance.new("UIStroke")
	frameStroke.Name = "UIStroke"
	frameStroke.Color = Color3.fromRGB(90, 90, 90)
	frameStroke.Thickness = 1
	frameStroke.Transparency = 0.12
	frameStroke.Parent = frame

	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 34, 34)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 8, 8)),
	})
	gradient.Rotation = 90
	gradient.Parent = frame

	local button = Instance.new("TextButton")
	button.Name = "ActionButton"
	button.Size = UDim2.fromScale(1, 1)
	button.BackgroundTransparency = 1
	button.Font = Enum.Font.GothamBold
	button.Text = ""
	button.TextColor3 = C.Text
	button.AutoButtonColor = false
	button.Parent = frame
	button.ZIndex = 151

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(9, 0)
	title.Size = UDim2.new(1, -18, 1, 0)
	title.Font = Enum.Font.GothamBold
	title.Text = "AUTO PARRY   [OFF]"
	title.TextSize = 10
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextYAlignment = Enum.TextYAlignment.Center
	title.TextColor3 = C.Text
	title.Parent = button
	title.ZIndex = 152

	task.defer(function()
		if not frame.Parent then return end
		local camera = workspace.CurrentCamera
		local viewport = camera and camera.ViewportSize or Vector2.new(800, 600)
		local pos, size = frame.Position, frame.AbsoluteSize
		local px = pos.X.Scale * viewport.X + pos.X.Offset
		local py = pos.Y.Scale * viewport.Y + pos.Y.Offset
		frame.Position = UDim2.fromOffset(
			math.clamp(px, 0, math.max(0, viewport.X - size.X)),
			math.clamp(py, 0, math.max(0, viewport.Y - size.Y))
		)
		shared.Position = frame.Position
	end)

	local function refreshButton()
		local enabled = Parry.Enabled == true
		title.Text = enabled and "AUTO PARRY   [ON]" or "AUTO PARRY   [OFF]"
		title.TextColor3 = enabled and WHITE or Color3.fromRGB(170, 170, 170)
		frameStroke.Color = enabled and WHITE or Color3.fromRGB(90, 90, 90)
		frameStroke.Transparency = enabled and 0.02 or 0.12
	end
	shared.RefreshButton = refreshButton

	local function toggleParry()
		Parry.Enabled = not Parry.Enabled
		if Parry.Enabled then
			pcall(disableParryV2FromV1)
		end
		refreshButton()
		if ParryUIRefresh then pcall(ParryUIRefresh) end
	end

	task.defer(function()
		if not frame.Parent then return end
		title.Text = "AUTO PARRY   [ON]";  local onWidth  = title.TextBounds.X
		title.Text = "AUTO PARRY   [OFF]"; local offWidth = title.TextBounds.X
		title.Text = Parry.Enabled and "AUTO PARRY   [ON]" or "AUTO PARRY   [OFF]"
		frame.Size = UDim2.fromOffset(
			math.clamp(math.ceil(math.max(onWidth, offWidth)) + 26, 116, 166), 38)
		title.Size = UDim2.new(1, -18, 1, 0)
		refreshButton()
	end)
	refreshButton()

	local pressed, moved = false, false
	local activeInput, startPointer, startX, startY
	local dragThreshold = 6

	local function viewport()
		local camera = workspace.CurrentCamera
		return camera and camera.ViewportSize or Vector2.new(800, 600)
	end
	local function beginDrag(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1
			and input.UserInputType ~= Enum.UserInputType.Touch then return end
		pressed, moved = true, false
		activeInput = input
		startPointer = Vector2.new(input.Position.X, input.Position.Y)
		local vp, pos = viewport(), frame.Position
		startX = pos.X.Scale * vp.X + pos.X.Offset
		startY = pos.Y.Scale * vp.Y + pos.Y.Offset
	end
	local function moveDrag(input)
		if not pressed or not startPointer then return end
		local delta = Vector2.new(input.Position.X, input.Position.Y) - startPointer
		if not moved and delta.Magnitude > dragThreshold then moved = true end
		if not moved then return end
		local vp, size = viewport(), frame.AbsoluteSize
		frame.Position = UDim2.fromOffset(
			math.clamp(startX + delta.X, 0, math.max(0, vp.X - size.X)),
			math.clamp(startY + delta.Y, 0, math.max(0, vp.Y - size.Y))
		)
		shared.Position = frame.Position
	end

	button.InputBegan:Connect(beginDrag)

	shared.InputConn = UserInputService.InputChanged:Connect(function(input)
		if not pressed or not activeInput then return end
		if activeInput.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseMovement then
			moveDrag(input)
		elseif activeInput.UserInputType == Enum.UserInputType.Touch and input == activeInput then
			moveDrag(input)
		end
	end)
	shared.TouchMoveConn = UserInputService.TouchMoved:Connect(function(input)
		if pressed and activeInput and activeInput.UserInputType == Enum.UserInputType.Touch
			and input == activeInput then moveDrag(input) end
	end)
	shared.EndConn = UserInputService.InputEnded:Connect(function(input)
		if not pressed or not activeInput then return end
		local matchTouch = activeInput.UserInputType == Enum.UserInputType.Touch
			and input.UserInputType == Enum.UserInputType.Touch and input == activeInput
		local matchMouse = activeInput.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseButton1
		if not matchTouch and not matchMouse then return end
		if not moved then toggleParry() end
		pressed, moved, activeInput = false, false, nil
		startPointer = nil
	end)

	screenGui.Enabled = FloatingParryButtonEnabled
	track(screenGui.Destroying:Connect(function()
		if shared.InputConn     then pcall(function() shared.InputConn:Disconnect() end)     end
		if shared.EndConn       then pcall(function() shared.EndConn:Disconnect() end)       end
		if shared.TouchMoveConn then pcall(function() shared.TouchMoveConn:Disconnect() end) end
	end))
	return screenGui
end

local CustomParryGui = CreateCustomParryGUI()



if CustomParryGui then CustomParryGui.Enabled = false end
Parry.ShouldPassFaceCheck = KINON_ShouldPassFaceCheck

local KINON_ParryEngine = {
	LastAttempt = 0,
	LastSuccess = 0,
	SeenAnimators = setmetatable({}, { __mode = "k" }),
	SeenTools = setmetatable({}, { __mode = "k" }),
	SeenModels = setmetatable({}, { __mode = "k" }),
	ActiveClient = nil,
	ClientModule = nil,
	ClientHooked = false,
	WarnedFallback = false,
	WarnedMissingTool = false,
	LastGcScan = 0,
	LastScanAttempt = 0,
	ScanBackoff = 0.35,
	ForceScan = true,
	ReadyScanPending = true,
	ScanWasReady = nil,
	Scanning = false,
	Rescanning = false,
}

local KINON_KillerAttackIds = {
	["71008020992570"] = true, ["72742711718023"] = true, ["72908958549833"] = true, ["73923929500477"] = true,
	["74968262036854"] = true, ["75857500533792"] = true, ["76385865186777"] = true, ["76503974441748"] = true,
	["77081789642514"] = true, ["78432063483146"] = true, ["78935059863801"] = true, ["79935565590141"] = true,
	["79965656177566"] = true, ["80411309607666"] = true, ["82666958311998"] = true, ["83873880822918"] = true,
	["84525330720658"] = true, ["85030641905220"] = true, ["89185525343404"] = true, ["92125118598365"] = true,
	["92362656727126"] = true, ["92554564590253"] = true, ["96839438835309"] = true, ["99472251587670"] = true,
	["102055678391920"] = true, ["104689417033027"] = true, ["105374834496520"] = true, ["109402730355822"] = true,
	["111920872708571"] = true, ["112166042383605"] = true, ["112633191985365"] = true, ["112840768179724"] = true,
	["113255068724446"] = true, ["115244153053858"] = true, ["117042998468241"] = true, ["117207742458428"] = true,
	["118907603246885"] = true, ["119752564209631"] = true, ["121216847022485"] = true, ["121571390309073"] = true,
	["122812055447896"] = true, ["123047897844134"] = true, ["123812278891591"] = true, ["124706657239027"] = true,
	["124735239320776"] = true, ["125224839697689"] = true, ["126081405469607"] = true, ["126497551689502"] = true,
	["126527634689050"] = true, ["126626340093785"] = true, ["126751859125353"] = true, ["128241974219045"] = true,
	["129784271201071"] = true, ["130012819736632"] = true, ["130585295123651"] = true, ["130593238885843"] = true,
	["132817836308238"] = true, ["133002120549396"] = true, ["133881825716964"] = true, ["133963973694098"] = true,
	["134838390519433"] = true, ["135002183282873"] = true, ["135403091566760"] = true, ["135727476735024"] = true,
	["136365031119137"] = true, ["137504605181913"] = true, ["137688077908355"] = true, ["137795837089724"] = true,
	["137846825408335"] = true, ["138045669415653"] = true, ["138720291317243"] = true, ["117187218825161"] = true,
	["105221485497534"] = true, ["86868198964957"] = true, ["134758728973154"] = true, ["132636403911470"] = true,
	["125350153877085"] = true, ["2874840706"] = true, ["110850539331763"] = true, ["72042024"] = true,
	["139369275981139"] = true, ["113691709436161"] = true, ["129626174716003"] = true, ["75618342544502"] = true,
	["93902163029544"] = true, ["79310600168078"] = true, ["104540716539347"] = true, ["101636125032002"] = true,
	["125430111937587"] = true, ["81963230963908"] = true, ["84926129581106"] = true, ["83333467665074"] = true,
	["127417297154354"] = true,
}

_G.KinonKillerAttackIds = KINON_KillerAttackIds

local VD_NO_PARRY_ANIMS = {
	["101443662521580"] = "Veil Spear Throw 1",
	["127622545856523"] = "Veil Spear Throw 2",
	["76744850905644"]  = "Myers Grab",
	["71001061734896"]  = "Take Out Spear",
	["129669521834246"] = "Put Away Spear",
	["125224839697689"] = "Jason No Parry",
}

local VD_OPTIONAL_ATTACK_ANIMS = {
	["106871536134254"] = { Name = "Masked Alex Attack", Default = true },
	["117070354890871"] = { Name = "Masked Alex Lunge", Default = true },
	["73681849513551"]  = { Name = "Hidden Dash", Default = true },
	["100014992013740"] = { Name = "Abyswalker Slash", Default = true },
}

_G.KinonOptionalAttackAnims = VD_OPTIONAL_ATTACK_ANIMS

local KINON_IgnoredParryAnimationIds = {
	["86266790353635"] = true, ["84093948968516"] = true,
	["102746205979822"] = true, ["99210996402874"] = true,
	["121108316060822"] = true, ["109928123357793"] = true,
	["110466971021611"] = true, ["110355011987939"] = true,
	["135181748009911"] = true, ["77210283630654"] = true,
	["108211560927158"] = true, ["104192089592095"] = true,
	["109257644640676"] = true, ["98163597193511"] = true,
	["111223305405046"] = true, ["75258958842388"] = true,
	["93136435416899"] = true, ["92098503722633"] = true,
	["117886494230451"] = true,
}

local function KINON_AnimationId(animTrack)
	local id = ""
	pcall(function() id = tostring(animTrack.Animation.AnimationId):match("%d+") or "" end)
	return id
end

local function KINON_IsKillerModel(model)
	if not model or not model:IsA("Model") or model == LP.Character then return false end
	if not model:FindFirstChildOfClass("Humanoid") or not model:FindFirstChild("HumanoidRootPart") then return false end
	local player = Players:GetPlayerFromCharacter(model)
	if player == LP then return false end

	local function flagged(instance)
		return instance and (instance:GetAttribute("Role") == "Killer"
			or instance:GetAttribute("IsKiller") == true)
	end
	if flagged(model) or flagged(player) then return true end

	if player and player.Team then
		local teamName = player.Team.Name:lower()
		if teamName:find("killer") or teamName:find("slasher")
			or teamName:find("hunter") or teamName:find("monster") then return true end
		if not teamName:find("survivor") and not teamName:find("lobby")
			and not teamName:find("spectat") then return true end
	end

	local killersFolder = workspace:FindFirstChild("Killers")
	if killersFolder and model:IsDescendantOf(killersFolder) then return true end

	local name = model.Name:lower()
	for _, word in ipairs({"zombie","slasher","monster","killer","veil","stalker","masked","abysswalker","hunter"}) do
		if name:find(word, 1, true) then return true end
	end
	return false
end

local function KINON_ScanKillerModels()
	local result, seen = {}, {}
	local function add(model)
		if model and not seen[model] and KINON_IsKillerModel(model) then
			seen[model] = true
			table.insert(result, model)
		end
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LP then add(player.Character) end
	end
	local killersFolder = workspace:FindFirstChild("Killers")
	if killersFolder then
		for _, obj in ipairs(killersFolder:GetDescendants()) do
			if obj:IsA("Model") then add(obj) end
		end
	end
	for _, obj in ipairs(workspace:GetChildren()) do
		if obj:IsA("Model") then add(obj) end
	end
	return result
end

local KINON_KillerCache, KINON_KillerCacheAt = nil, 0
local function KINON_GetKillerModels()
	local now = tick()
	if KINON_KillerCache and now - KINON_KillerCacheAt < 0.1 then
		local alive = {}
		for _, m in ipairs(KINON_KillerCache) do
			if m.Parent then alive[#alive + 1] = m end
		end
		return alive
	end
	KINON_KillerCache = KINON_ScanKillerModels()
	KINON_KillerCacheAt = now
	return KINON_KillerCache
end

local function KINON_GetParryTool()
	local character = LP.Character
	local backpack = LP:FindFirstChildOfClass("Backpack")
	local equipped = tostring(LP:GetAttribute("EquippedItem") or ""):lower()
	if equipped:find("parry", 1, true) or equipped:find("dagger", 1, true) then
		if character then
			local tool = character:FindFirstChild("Parrying Dagger") or character:FindFirstChild("Parry Dagger")
			if tool then return tool end
		end
		if backpack then
			local tool = backpack:FindFirstChild("Parrying Dagger") or backpack:FindFirstChild("Parry Dagger")
			if tool then return tool end
		end
		return true
	end
	local containers = {}
	if character then table.insert(containers, character) end
	if backpack then table.insert(containers, backpack) end
	for _, container in ipairs(containers) do
		for _, child in ipairs(container:GetChildren()) do
			local name = child.Name:lower()
			if name:find("parry", 1, true) or name:find("dagger", 1, true) then return child end
		end
	end
	return nil
end

local function KINON_IsUsableParryClient(value)
	return type(value) == "table" and type(value.Parry) == "function"
		and value.tool and value.tool.Parent
end

function KINON_ParryEngine.IsReadyToScanClient()
	local E = KINON_ParryEngine
	local now = tick()
	if unloaded or not Parry.Enabled then return false end
	if now < (E.CDUntil or 0) then return false end
	if now < (E.ServerCdUntil or 0) then return false end

	local client = E.ActiveClient or _G.KINON_ActiveParryClient or _G.VD_ActiveParryClient
	local tool = KINON_GetParryTool()
	if typeof(tool) ~= "Instance" or not tool.Parent then
		local clientTool = type(client) == "table" and client.tool or nil
		if typeof(clientTool) == "Instance" and clientTool.Parent then
			tool = clientTool
		else
			return false
		end
	end
	if tool:IsA("Tool") and not tool.Enabled then return false end

	if type(client) == "table" then
		if client.isParryOnCooldown then
			E.ResolvingSince = nil
			return false
		end
		if client.isParryResolving then
			E.ResolvingSince = E.ResolvingSince or now
			return false
		end
		E.ResolvingSince = nil
		if type(client.CanUse) == "function" then
			local okUse, canUse = pcall(client.CanUse, client)
			if okUse and canUse == false then return false end
		end
	end
	return true
end

function KINON_ParryEngine.TrackScanReadiness()
	local E = KINON_ParryEngine
	local ready = E.IsReadyToScanClient()
	local active = E.ActiveClient or _G.KINON_ActiveParryClient or _G.VD_ActiveParryClient
	local hasUsableClient = KINON_IsUsableParryClient(active)
	if ready and not hasUsableClient and not E.ReadyScanPending then
		E.ReadyScanPending = true
		E.ForceScan = true
		E.ScanBackoff = 0.35
		E.LastGcScan = math.min(tonumber(E.LastGcScan) or 0, tick() - 0.15)
	elseif ready and not hasUsableClient and E.ScanWasReady == false then
		E.ForceScan = true
		E.ScanBackoff = 0.35
		E.LastGcScan = math.min(tonumber(E.LastGcScan) or 0, tick() - 0.15)
	end
	E.ScanWasReady = ready
	return ready
end

local function KINON_FindParryClient(noScan)
	local E = KINON_ParryEngine
	if KINON_IsUsableParryClient(E.ActiveClient) then
		E.ReadyScanPending = false
		E.ForceScan = false
		return E.ActiveClient
	end
	if KINON_IsUsableParryClient(_G.KINON_ActiveParryClient) then
		E.ActiveClient = _G.KINON_ActiveParryClient
		E.ReadyScanPending = false
		E.ForceScan = false
		return E.ActiveClient
	end
	if KINON_IsUsableParryClient(_G.VD_ActiveParryClient) then
		E.ActiveClient = _G.VD_ActiveParryClient
		E.ReadyScanPending = false
		E.ForceScan = false
		return E.ActiveClient
	end

	-- Jangan require atau jalankan getgc ketika dagger belum siap, cooldown,
	-- atau ParryClient masih resolving.
	if noScan or not E.IsReadyToScanClient() then return nil end
	E.ReadyScanPending = true

	if not E.ClientModule then
		pcall(function()
			local replicated = game:GetService("ReplicatedStorage")
			local modules = replicated:FindFirstChild("Modules")
			local items = modules and modules:FindFirstChild("Items")
			local dagger = items and items:FindFirstChild("ParryingDagger")
			local moduleScript = dagger and dagger:FindFirstChild("ParryClient")
			if moduleScript then E.ClientModule = require(moduleScript) end
		end)
	end

	local moduleTable = E.ClientModule
	if type(moduleTable) == "table" and not E.ClientHooked then
		E.ClientHooked = true
		pcall(function()
			local originalNew = moduleTable.new
			if type(originalNew) == "function" then
				moduleTable.new = function(...)
					local client = originalNew(...)
					E.ActiveClient = client
					E.ReadyScanPending = false
					E.ForceScan = false
					_G.KINON_ActiveParryClient = client
					_G.VD_ActiveParryClient = client
					return client
				end
			end
		end)
	end

	local urgentScan = E.ForceScan == true or E.ReadyScanPending == true
	local attemptGap = urgentScan and 0.12 or 0.4
	local scanGap = E.ForceScan and 0.15 or (E.ScanBackoff or 0.35)
	if typeof(getgc) == "function" and not E.Scanning and not unloaded
		and E.IsReadyToScanClient()
		and tick() - (E.LastScanAttempt or 0) > attemptGap
		and tick() - (E.LastGcScan or 0) > scanGap then
		E.ForceScan = false
		E.Scanning = true
		E.LastScanAttempt = tick()
		E.LastGcScan = tick()
		task.spawn(function()
			local found
			pcall(function()
				local ok, objects = pcall(function() return getgc(true) end)
				if ok and type(objects) == "table" then
					local sliceStart = os.clock()
					for index, object in ipairs(objects) do
						if unloaded then break end
						if type(object) == "table" then
							local meta = getmetatable(object)
						if (moduleTable ~= nil and meta == moduleTable) or rawget(object, "parryEvent")
							or rawget(object, "daggerFolder") or rawget(object, "tool") then
							if KINON_IsUsableParryClient(object) then found = object break end
						end
					end
					if index % 256 == 0 and os.clock() - sliceStart > 0.004 then
						task.wait()
						sliceStart = os.clock()
					end
				end
			end
			end)
			E.Scanning = false
			if found then
				E.ActiveClient = found
				_G.KINON_ActiveParryClient = found
				_G.VD_ActiveParryClient = found
				E.ReadyScanPending = false
				E.ForceScan = false
				E.ScanBackoff = 1.0
			else
				if E.ReadyScanPending then
					E.ScanBackoff = math.min((E.ScanBackoff or 0.35) * 1.4, 1.5)
				else
					E.ScanBackoff = math.min((E.ScanBackoff or 3) * 1.4, 8)
				end
			end
		end)
	end
	return nil
end

-- Tandai scan setelah parry, tetapi biarkan cooldown/resolving selesai dahulu.
function KINON_ParryEngine.RescanAfterParry()
	local E = KINON_ParryEngine
	if E.Rescanning or unloaded then return end
	E.Rescanning = true
	local client = E.ActiveClient or _G.KINON_ActiveParryClient or _G.VD_ActiveParryClient
	if not KINON_IsUsableParryClient(client) then
		E.ActiveClient = nil
		_G.KINON_ActiveParryClient, _G.VD_ActiveParryClient = nil, nil
		E.ReadyScanPending = true
		E.ForceScan = true
	end
	E.ScanWasReady = false
	E.Rescanning = false
end

function KINON_ParryEngine.Rearm()
	local E = KINON_ParryEngine
	E.ActiveClient = nil
	_G.KINON_ActiveParryClient, _G.VD_ActiveParryClient = nil, nil
	E.ClientModule, E.ClientHooked = nil, false
	E.CDUntil, E.LastAttempt, E.LastSuccess = 0, 0, 0
	E.CooldownStuckSince, E.LastCooldownSeen = nil, nil
	E.Fails = 0
	E.ScanBackoff, E.LastGcScan, E.LastScanAttempt = 0.35, 0, 0
	E.ForceScan, E.ReadyScanPending, E.ScanWasReady = true, true, nil
	E.ResolvingSince, E.Scanning, E.Rescanning = nil, false, false
end

track(LP.CharacterAdded:Connect(function()
	task.delay(0.6, function()
		if not unloaded then KINON_ParryEngine.Rearm() end
	end)
end))

task.spawn(function()
	while not unloaded do
		if Parry.Enabled then
			pcall(function()
				KINON_ParryEngine.TrackScanReadiness()
				KINON_FindParryClient()
			end)
			task.wait(0.08)
		else
			KINON_ParryEngine.ScanWasReady = nil
			task.wait(0.35)
		end
	end
end)

local KINON_ParryButtonNames = { "Gui-mob", "action", "Parry", "parry", "Dagger", "dagger" }
local function KINON_FindParryButton()
	local playerGui = LP:FindFirstChildOfClass("PlayerGui")
	if not playerGui then return nil end
	for _, guiName in ipairs({ "Survivor-mob", "Survivor" }) do
		local gui = playerGui:FindFirstChild(guiName)
		local controls = gui and gui:FindFirstChild("Controls")
		if controls then
			for _, n in ipairs(KINON_ParryButtonNames) do
				local b = controls:FindFirstChild(n)
				if b and b:IsA("GuiObject") then return b end
			end
		end
	end
	return nil
end

-- satu tekanan bersih: SATU Down, lalu Up pasti dikirim (tidak numpuk, tidak ketahan)
local function KINON_PressButton(btn)
	local E = KINON_ParryEngine
	if E.PressActive and tick() - (E.PressAt or 0) < 0.5 then return false end
	if tick() - (E.PressAt or 0) < 0.03 then return false end
	E.PressAt = tick()
	E.PressActive = true

	local downDone, usedTouch = false, false
	local touchId, tx, ty = 9100 + math.random(1, 800), 0, 0

	-- 1) firesignal (executor umum, HP & PC)
	if typeof(firesignal) == "function" then
		downDone = pcall(function() firesignal(btn.MouseButton1Down) end)
	end
	-- 2) getconnections: hanya kalau firesignal tidak ada/gagal (jangan Down dua kali)
	if not downDone and typeof(getconnections) == "function" then
		local ok, links = pcall(function() return getconnections(btn.MouseButton1Down) end)
		if ok and type(links) == "table" then
			for _, link in ipairs(links) do
				if pcall(function() link:Fire() end) then downDone = true end
			end
		end
	end
	-- 3) sentuhan virtual: executor HP yang tidak punya firesignal/getconnections
	if not downDone then
		local ok = pcall(function()
			local vim = game:GetService("VirtualInputManager")
			local ap, as = btn.AbsolutePosition, btn.AbsoluteSize
			local ix, iy = 0, 0
			local sg = btn:FindFirstAncestorWhichIsA("ScreenGui")
			if not (sg and sg.IgnoreGuiInset) then
				local inset = game:GetService("GuiService"):GetGuiInset()
				ix, iy = inset.X, inset.Y
			end
			tx, ty = ap.X + as.X * 0.5 + ix, ap.Y + as.Y * 0.5 + iy
			vim:SendTouchEvent(touchId, 0, tx, ty)
		end)
		if ok then downDone, usedTouch = true, true end
	end

	local released = false
	local function release()
		if released then return end
		released = true
		if usedTouch then
			pcall(function() game:GetService("VirtualInputManager"):SendTouchEvent(touchId, 2, tx, ty) end)
		else
			if typeof(firesignal) == "function" then
				pcall(function() firesignal(btn.MouseButton1Up) end)
			end
			if typeof(getconnections) == "function" and not (typeof(firesignal) == "function") then
				local ok, links = pcall(function() return getconnections(btn.MouseButton1Up) end)
				if ok and type(links) == "table" then
					for _, link in ipairs(links) do pcall(function() link:Fire() end) end
				end
			end
		end
		E.PressActive = false
	end
	task.defer(release)
	-- jaring pengaman: kalau delay di atas tidak jalan, tetap dilepas
	task.delay(0.3, function() if not released then release() end E.PressActive = false end)
	return downDone
end

local function KINON_TryFallbackParry()
	local fired = false
	if tick() < (KINON_ParryEngine.CDUntil or 0) then return false end
	local btn = KINON_FindParryButton()
	if btn then
		local ok, res = pcall(KINON_PressButton, btn)
		if ok and res then fired = true end
	end
	-- tombol tidak ada / tidak bisa ditekan: pakai tool langsung (satu kali saja, tidak dobel dengan tombol)
	if not fired then
		local tool = KINON_GetParryTool()
		if typeof(tool) == "Instance" and tool:IsA("Tool") then
			if pcall(function() tool:Activate() end) then fired = true end
		end
	end
	return fired
end

local KINON_Busy = { HoldingPrompt = false, HoldSince = 0, UntilTime = 0, VaultUntil = 0 }
do
	local PPS = game:GetService("ProximityPromptService")
	local function isVaultPrompt(prompt)
		local text = ""
		pcall(function()
			text = string.lower(tostring(prompt.Name) .. " " .. tostring(prompt.ActionText) .. " " .. tostring(prompt.ObjectText))
			local p = prompt.Parent
			for _ = 1, 3 do
				if not p then break end
				text = text .. " " .. string.lower(tostring(p.Name))
				p = p.Parent
			end
		end)
		for _, w in ipairs({ "vault", "window", "slide", "mantle", "jump" }) do
			if text:find(w, 1, true) then return true end
		end
		return false
	end
	track(PPS.PromptButtonHoldBegan:Connect(function(prompt, player)
		if player == LP then
			KINON_Busy.HoldingPrompt = true
			KINON_Busy.HoldSince = tick()
			if isVaultPrompt(prompt) then KINON_Busy.VaultUntil = tick() + 1.2 end
		end
	end))
	track(PPS.PromptButtonHoldEnded:Connect(function(prompt, player)
		if player == LP then
			KINON_Busy.HoldingPrompt = false
			KINON_Busy.UntilTime = math.max(KINON_Busy.UntilTime, tick() + 0.35)
			if isVaultPrompt(prompt) then KINON_Busy.VaultUntil = math.max(KINON_Busy.VaultUntil, tick() + 0.9) end
		end
	end))
	track(PPS.PromptTriggered:Connect(function(prompt, player)
		if player == LP then
			KINON_Busy.HoldingPrompt = false
			KINON_Busy.UntilTime = tick() + 1.2
			if isVaultPrompt(prompt) then KINON_Busy.VaultUntil = tick() + 1.2 end
		end
	end))
end


local KINON_BusyAttrPatterns = {
	"repair","generator","unhook","hooking","rescu","gate","vault","slid","mantle","pallet","dropping","interact","opening",
}
local KINON_BusyAnimKeywords = {
	"repair","generator","unhook","rescue","hook","gate","exit","vault","window","pallet","drop",
}
local KINON_VaultAnimKeywords = { "vault", "window", "slide", "sliding", "mantle" }

local KINON_NearWords = { "near", "range", "close", "prompt", "target", "avail", "able", "hover", "focus", "detect", "touch", "inside", "within", "seen", "visible", "nearby" }
local function KINON_IsActionFlagName(n)
	if n:find("^can") or n:find("^has") or n:find("^allow") then return false end
	for _, w in ipairs(KINON_NearWords) do
		if n:find(w, 1, true) then return false end
	end
	return n:find("^is") ~= nil or n:find("^doing") ~= nil or n:find("^current") ~= nil or n:find("ing$") ~= nil
end

local function KINON_AttrBusy(instance)
	local ok, attrs = pcall(function() return instance:GetAttributes() end)
	if not ok or type(attrs) ~= "table" then return false end
	for name, value in pairs(attrs) do
		if value == true then
			local n = string.lower(tostring(name))
			if KINON_IsActionFlagName(n) then
				for _, pattern in ipairs(KINON_BusyAttrPatterns) do
					if n:find(pattern, 1, true) then return true end
				end
			end
		end
	end
	return false
end


local function KINON_ParryDeny(why)
	local E = KINON_ParryEngine
	E.LastDeny = why
	return false
end

local KINON_ActionBusyWords = {
	"repair", "generator", "vault", "window", "slid", "mantle", "heal", "unhook", "rescu",
	"hook", "gate", "exit", "open", "drop", "pallet", "interact", "sabotage", "pickup", "carry",
}
local KINON_ActionAttrNames = { "action", "Action", "CurrentAction", "currentAction" }
local function KINON_ActionBusy(character)
	local interactable = character and character:FindFirstChild("CheckInterractable")
	if not interactable then return false end
	for _, name in ipairs(KINON_ActionAttrNames) do
		local value = interactable:GetAttribute(name)
		if type(value) == "string" and value ~= "" then
			local text = string.lower(value)
			if not text:find("parry", 1, true) and text ~= "none" and text ~= "idle" then
				for _, word in ipairs(KINON_ActionBusyWords) do
					if text:find(word, 1, true) then return true end
				end
			end
		end
	end
	return false
end


local KINON_SafetyAttrs = { "isVaulting", "isSliding", "isRepairing", "isUnhooking", "isHealing" }
-- atribut vault/slide sering telat mati: hanya memblokir sebentar sejak mulai menyala
local KINON_SafetyCap = { isVaulting = 0.3, isSliding = 0.3, isRepairing = 6, isUnhooking = 6, isHealing = 6 }
-- aksi di tempat (repair/unhook/heal) hanya dianggap nyata kalau kamu memang diam; vault/slide kalau memang bergerak
local KINON_SafetyStill = { isRepairing = true, isUnhooking = true, isHealing = true }
local KINON_SafetySince = {}
local KINON_SafetyBound = setmetatable({}, { __mode = "k" })
local function KINON_BindSafety(ci)
	if KINON_SafetyBound[ci] then return end
	KINON_SafetyBound[ci] = true
	for _, attr in ipairs(KINON_SafetyAttrs) do
		local function upd(initial)
			if ci:GetAttribute(attr) == true then
				-- sudah menyala sebelum dipantau = dianggap lama/macet, bukan aksi yang baru mulai
				KINON_SafetySince[attr] = KINON_SafetySince[attr] or (initial and -1e9 or os.clock())
			else
				KINON_SafetySince[attr] = nil
			end
		end
		upd(true)
		track(ci:GetAttributeChangedSignal(attr):Connect(function() upd(false) end))
	end
end
local function KINON_IsSafeToParry(char)
	local on = (Parry.Enabled and Parry.SafetyParry ~= false)
	if not on then return true end
	if not char then return false end
	local ci = char:FindFirstChild("CheckInterractable")
	if not ci then return true end
	KINON_BindSafety(ci)
	local now = os.clock()
	local root = char:FindFirstChild("HumanoidRootPart")
	local v = root and root.AssemblyLinearVelocity or Vector3.zero
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	for _, attr in ipairs(KINON_SafetyAttrs) do
		if ci:GetAttribute(attr) == true then
			local since = KINON_SafetySince[attr] or -1e9
			local cap = KINON_SafetyCap[attr] or 1
			if now - since < cap then
				if KINON_SafetyStill[attr] then
					if speed < 3 then return false end
				elseif speed >= 4 then
					return false
				end
			end
		end
	end
	return true
end

do
local KINON_StunWords = { "stun", "immobile", "dizzy", "paraly", "frozen", "freeze" }
local KINON_StunCache = setmetatable({}, { __mode = "k" })
function KINON_ParryEngine.IsImmobile(model)
	if not model then return false end
	local now = os.clock()
	local c = KINON_StunCache[model]
	if c and now - c.t < 0.08 then return c.v end
	local result = false
	local function scan(inst)
		if not inst then return false end
		local ok, attrs = pcall(function() return inst:GetAttributes() end)
		if not ok or type(attrs) ~= "table" then return false end
		for name, value in pairs(attrs) do
			if value == true then
				local n = string.lower(tostring(name))
				if not n:find("^can") and not n:find("^has") and not n:find("immune", 1, true) and not n:find("resist", 1, true) then
					for _, w in ipairs(KINON_StunWords) do
						if n:find(w, 1, true) then return true end
					end
				end
			end
		end
		return false
	end
	result = scan(model)
	if not result then
		local plr = Players:GetPlayerFromCharacter(model)
		result = scan(plr)
	end
	if not result then
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum and hum.PlatformStand == true then result = true end
	end
	if not result then
		local hum = model:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if animator then
			local okT, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
			if okT and tracks then
				for _, playing in ipairs(tracks) do
					local label = ""
					pcall(function()
						label = string.lower(tostring(playing.Name or "") .. " " .. tostring(playing.Animation and playing.Animation.Name or ""))
					end)
					if label:find("stun", 1, true) or label:find("dizzy", 1, true) then result = true break end
				end
			end
		end
	end
	KINON_StunCache[model] = { t = now, v = result }
	return result
end
end

local function KINON_TryParry(reason, killerRoot, fast)
	if unloaded or not Parry.Enabled then return false end
	if killerRoot and KINON_ParryEngine.IsImmobile(killerRoot.Parent) then return KINON_ParryDeny("killer stun/immobile") end
	local closeNow, veryClose, pointBlank = false, false, false
	if killerRoot then
		local myRoot = getRoot()
		if myRoot then
			local d = (killerRoot.Position - myRoot.Position).Magnitude
			closeNow = d <= 6
			veryClose = d <= 3
			pointBlank = d <= 5
		end
	end
	if (Parry.Enabled and Parry.AggressiveMode) then fast = true end
	if not fast and tick() - KINON_ParryEngine.LastAttempt < 0.002 then return false end
	local parryTool = KINON_GetParryTool()
	if not parryTool then return KINON_ParryDeny("parry dagger tidak ditemukan") end
	local character = LP.Character
	if character and typeof(parryTool) == "Instance" and parryTool:IsA("Tool") and parryTool.Parent ~= character then
		local holdingOther = false
		for _, c in ipairs(character:GetChildren()) do
			if c:IsA("Tool") and c ~= parryTool then holdingOther = true break end
		end
		local hum = character:FindFirstChildOfClass("Humanoid")
		if hum and not holdingOther then
			KINON_ParryEngine.LastEquip = tick()
			pcall(function() hum:EquipTool(parryTool) end)
		end
	end
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then return false end
	if not KINON_IsSafeToParry(character) then return KINON_ParryDeny("Safety Parry") end
	if character:GetAttribute("Knocked") == true or LP:GetAttribute("Knocked") == true
		or character:GetAttribute("IsHooked") == true or LP:GetAttribute("IsHooked") == true
		or character:GetAttribute("IsCarried") == true or LP:GetAttribute("IsCarried") == true
		or character:GetAttribute("IsDead") == true or LP:GetAttribute("IsDead") == true then
		return false
	end

	local client = KINON_FindParryClient(true)
	if not client then
		KINON_ParryEngine.ForceScan = true
	end
	if client and client.isParryOnCooldown then
		local now = tick()
		local E0 = KINON_ParryEngine
		-- jeda panjang antar pengecekan = cooldown baru, bukan macet
		if E0.LastCooldownSeen and now - E0.LastCooldownSeen > 1 then E0.CooldownStuckSince = nil end
		E0.LastCooldownSeen = now
		KINON_ParryEngine.CooldownStuckSince = KINON_ParryEngine.CooldownStuckSince or now
		if now - KINON_ParryEngine.CooldownStuckSince > 3 then
			KINON_ParryEngine.CooldownStuckSince = now
			local killerNear = false
			local myRootStuck = getRoot()
			if myRootStuck then
				for _, model in ipairs(KINON_GetKillerModels()) do
					local kr = model:FindFirstChild("HumanoidRootPart")
					if kr and (kr.Position - myRootStuck.Position).Magnitude < 60 then killerNear = true break end
				end
			end
			if not killerNear then
				KINON_ParryEngine.ActiveClient = nil
				_G.KINON_ActiveParryClient, _G.VD_ActiveParryClient = nil, nil
				KINON_ParryEngine.ForceScan = true
			end
			pcall(function()
				if type(client._bindCharacter) == "function" and character then
					client:_bindCharacter(character)
				end
			end)
		end
		return KINON_ParryDeny("parry cooldown")
	else
		KINON_ParryEngine.CooldownStuckSince = nil
	end
	if tick() < (KINON_ParryEngine.CDUntil or 0) then return KINON_ParryDeny("cooldown (timer sendiri)") end
	if client and client.isParryResolving then return KINON_ParryDeny("parry sedang resolving") end

	if client and type(client.CanUse) == "function" then
		local okUse, canUse = pcall(client.CanUse, client)
		if okUse and canUse == false then return KINON_ParryDeny("dagger belum siap (CanUse=false)") end
	end

	if not client and typeof(parryTool) == "Instance" and parryTool:IsA("Tool") and parryTool.Enabled == false then
		return KINON_ParryDeny("dagger cooldown (tool nonaktif)")
	end
	if tick() - (KINON_ParryEngine.LastSuccess or 0) < (pointBlank and 0.025 or 0.045) then return false end

	KINON_ParryEngine.LastAttempt = tick()
	-- Moonwalk langsung off saat parry akan ditembakkan (sinkron, tidak menunggu frame berikut)
	if State.Moonwalk then
		State.Moonwalk.SuspendUntil = os.clock() + 1.0
		if State.Moonwalk.TurnOff then pcall(State.Moonwalk.TurnOff) end
	end

	if client then
		local ok, result = pcall(function()
			if client.character ~= character and type(client._bindCharacter) == "function" then
				pcall(function() client:_bindCharacter(character) end)
			end
			return client:Parry()
		end)
		if ok and result ~= false then
			KINON_ParryEngine.LastSuccess = tick()
			if State.Moonwalk and State.Moonwalk.TurnOff then task.defer(State.Moonwalk.TurnOff) end
			KINON_ParryEngine.RescanAfterParry()
			State.FastJiggleSuspendUntil = os.clock() + 1.0
			-- ada client: cooldown asli ditentukan flag isParryOnCooldown milik game (dicek di atas), timer sendiri cukup pendek
			-- (timer panjang hasil tebakan bikin parry tidak terpicu lagi padahal dagger sudah siap)
			KINON_ParryEngine.CDUntil = tick() + 0.12
			KINON_ParryEngine.Fails = 0
			return true
		end
		KINON_ParryEngine.Fails = (KINON_ParryEngine.Fails or 0) + 1
		if KINON_ParryEngine.Fails >= 3 then KINON_ParryEngine.Rearm() end
		return false
	end

	local fallbackOk, fallbackFired = pcall(KINON_TryFallbackParry)
	if fallbackOk and fallbackFired then
		KINON_ParryEngine.LastSuccess = tick()
		if State.Moonwalk and State.Moonwalk.TurnOff then task.defer(State.Moonwalk.TurnOff) end
		KINON_ParryEngine.RescanAfterParry()
		State.FastJiggleSuspendUntil = os.clock() + 1.0
		KINON_ParryEngine.CDUntil = tick() + math.clamp(KINON_ParryEngine.GetCD(nil), 1.0, 2.0)
		return true
	end
	return false
end

local function KINON_InRangeAndFacing(killerRoot, playerRoot, positionOverride, isLunge, isOptional)
	if not killerRoot or not playerRoot then return false end
	local distance = ((positionOverride or killerRoot.Position) - playerRoot.Position).Magnitude
	local range = math.clamp(tonumber(Parry.Range) or 14, 5, 35)
		+ math.clamp(tonumber(Parry.ReachBonus) or 0, 0, 10)
	if distance > range then return false end
	if not KINON_ShouldPassFaceCheck(killerRoot, playerRoot) then return false end
	return true
end

local KINON_KillerLabelWords = {
	"pallet", "break", "vault", "window", "generator", "destroy", "hook", "carry",
	"pickup", "interact", "repair", "sabotage", "idle", "stun",
}
local KINON_KillerObjectWords = {
	"pallet", "break", "vault", "window", "generator", "kick", "destroy", "hook",
	"pickup", "interact", "repair", "sabotage",
}
local KINON_KillerAttrWords = {
	"break", "destroy", "kick", "pallet", "generator", "repair", "vault", "window",
	"hook", "pickup", "interact", "sabotage", "stun",
}

local function KINON_TrackLabel(animTrack)
	local label = ""
	pcall(function()
		label = string.lower(tostring(animTrack.Name or "") .. " "
			.. tostring(animTrack.Animation and animTrack.Animation.Name or ""))
	end)
	return label
end

local function KINON_LabelIsNonAttack(label)
	for _, word in ipairs(KINON_KillerLabelWords) do
		if label:find(word, 1, true) then return true end
	end
	return false
end

-- Safety parry killer: vault window / break pallet
do
	local E = KINON_ParryEngine
	E.Objects = {}
	for _, w in ipairs({ "climb", "hurdle", "smash", "mantle", "slide" }) do
		table.insert(KINON_KillerObjectWords, w)
		table.insert(KINON_KillerAttrWords, w)
	end
	local function matchName(inst)
		local n = string.lower(inst.Name)
		return n:find("pallet", 1, true) or n:find("vault", 1, true) or n:find("window", 1, true)
	end
	local function scan()
		local list, count = {}, 0
		local poss = {}
		for _, inst in ipairs(workspace:GetDescendants()) do
			count += 1
			if count % 1500 == 0 then task.wait() end
			if (inst:IsA("Model") or inst:IsA("BasePart")) and matchName(inst) then
				local par = inst.Parent
				if not (par and (par:IsA("Model") and matchName(par))) then
					list[#list + 1] = inst
					local okp, pp = pcall(function()
						return inst:IsA("Model") and inst:GetPivot().Position or inst.Position
					end)
					if okp and pp then poss[#poss + 1] = pp end
				end
			end
		end
		E.Objects = list
		E.ObjPos = poss
	end
	task.spawn(function()
		while not unloaded do
			if E.UseObjectGuard and Parry.Enabled then pcall(scan); task.wait(20) else task.wait(1) end
		end
	end)
	local function flat(v) return Vector3.new(v.X, 0, v.Z) end
	-- true kalau killer sedang menghadap pallet/jendela di dekatnya (bukan menyerang kita)
	E.NearCache = setmetatable({}, { __mode = "k" })
	function E.NearObjectAction(model, playerRoot, strict)
		local now = tick()
		local c = E.NearCache[model]
		if c and c.strict == (strict == true) and now - c.t < 0.1 then return c.v end
		local result = false
		local kr = model and model:FindFirstChild("HumanoidRootPart")
		local poss = E.ObjPos
		if kr and playerRoot and poss and #poss > 0 then
			local look = flat(kr.CFrame.LookVector)
			if look.Magnitude >= 0.05 then
				look = look.Unit
				local kp = kr.Position
				local toMe = flat(playerRoot.Position - kp)
				local meDist = toMe.Magnitude
				local meDot = meDist > 0.1 and look:Dot(toMe.Unit) or 1
				if strict or meDist > 5 then
					for i = 1, #poss do
						local pos = poss[i]
						local dx, dz = pos.X - kp.X, pos.Z - kp.Z
						local d2 = dx * dx + dz * dz
						if d2 <= 36 and d2 > 0.01 then
							local d = math.sqrt(d2)
							local objDot = (look.X * dx + look.Z * dz) / d
							if objDot > 0.75 and (meDot < 0.6 or (d <= 4 and meDist > d + 1.5)) then
								result = true
								break
							end
						end
					end
				end
			end
		end
		E.NearCache[model] = { t = now, v = result, strict = strict == true }
		return result
	end

	-- cooldown dagger: baca dari client/tool, belajar dari flag isParryOnCooldown
	function E.ReadCD(client)
		local function scan(t)
			for k, v in pairs(t) do
				if type(k) == "string" and type(v) == "number" and v >= 0.2 and v <= 30 then
					local n = string.lower(k)
					if n:find("cool", 1, true) and not n:find("until", 1, true)
						and not n:find("last", 1, true) and not n:find("tick", 1, true)
						and not n:find("time", 1, true) then return v end
				end
			end
		end
		if type(client) == "table" then
			local ok, v = pcall(scan, client)
			if ok and v then return v end
			local mt = getmetatable(client)
			if type(mt) == "table" and type(mt.__index) == "table" then
				ok, v = pcall(scan, mt.__index)
				if ok and v then return v end
			end
		end
		local tool = KINON_GetParryTool()
		if typeof(tool) == "Instance" then
			local ok, attrs = pcall(function() return tool:GetAttributes() end)
			if ok and type(attrs) == "table" then
				local v = scan(attrs)
				if v then return v end
			end
		end
		return nil
	end
	function E.GetCD(client)
		if E.LearnedCD then return E.LearnedCD end
		return E.ReadCD(client) or 0.8
	end
	function E.Observe()
		local c = KINON_FindParryClient(true)
		if not c then return end
		local on = c.isParryOnCooldown and true or false
		if on and not E.ObsOn then
			E.ObsOn, E.ObsT0, E.FlagWorks = true, tick(), true
		elseif not on and E.ObsOn then
			E.ObsOn = false
			local d = tick() - (E.ObsT0 or tick())
			if d > 0.1 and d < 30 then E.LearnedCD = d * 0.9 end
		end
	end

	-- parry siap dipakai? (dipakai Auto Dodge Abyss: crouch hanya saat parry TIDAK siap)
	function E.ParryReady()
		if tick() < (E.CDUntil or 0) then return false end
		local client = KINON_FindParryClient(true)
		if not client then return false end
		if client.isParryOnCooldown or client.isParryResolving then return false end
		return true
	end

	-- gerbang murah: jangan cek berat tiap frame kalau parry masih cooldown/resolving
	function E.Gate()
		local now = tick()
		if now < (E.CDUntil or 0) then return false end
		if now - (E.LastSuccess or 0) < 0.03 then return false end
		local client = KINON_FindParryClient(true)
		if client and (client.isParryOnCooldown or client.isParryResolving) then
			return false
		end
		return true
	end
end

local function KINON_KillerDoingObjectAction(model, currentTrack)
	local okAttrs, attrs = pcall(function() return model:GetAttributes() end)
	if okAttrs and type(attrs) == "table" then
		for name, value in pairs(attrs) do
			if value == true then
				local n = string.lower(tostring(name))
				if KINON_IsActionFlagName(n) or n:find("^is") then
					for _, word in ipairs(KINON_KillerAttrWords) do
						if n:find(word, 1, true) then return true end
					end
				end
			end
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if animator then
		local okTracks, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
		if okTracks and tracks then
			for _, playing in ipairs(tracks) do
				if playing ~= currentTrack then
					local priority
					pcall(function() priority = playing.Priority end)
					if priority == Enum.AnimationPriority.Action or priority == Enum.AnimationPriority.Action2
						or priority == Enum.AnimationPriority.Action3 or priority == Enum.AnimationPriority.Action4 then
						local label = KINON_TrackLabel(playing)
						for _, word in ipairs(KINON_KillerObjectWords) do
							if label:find(word, 1, true) then return true end
						end
					end
				end
			end
		end
	end
	return false
end

KINON_ParryEngine.ObjCache = setmetatable({}, { __mode = "k" })
function KINON_ParryEngine.ObjectActionCached(model, track)
	local now = tick()
	local c = KINON_ParryEngine.ObjCache[model]
	if c and now - c.t < 0.1 then return c.v end
	local v = KINON_KillerDoingObjectAction(model, track) and true or false
	KINON_ParryEngine.ObjCache[model] = { t = now, v = v }
	return v
end

local function KINON_KillerStunned(model)
	if not model then return false end
	local function stunAttr(inst)
		if not inst then return false end
		local ok, attrs = pcall(function() return inst:GetAttributes() end)
		if not ok or type(attrs) ~= "table" then return false end
		for name, value in pairs(attrs) do
			local n = string.lower(tostring(name))
			if n:find("stun", 1, true) or n:find("dizzy", 1, true) or n:find("paralyz", 1, true) then
				if value == true or (type(value) == "number" and value > 0) then return true end
			end
		end
		return false
	end
	if stunAttr(model) then return true end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if stunAttr(humanoid) or stunAttr(model:FindFirstChild("CheckInterractable")) then return true end
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if animator then
		local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
		if ok and tracks then
			for _, playing in ipairs(tracks) do
				local label = KINON_TrackLabel(playing)
				if label:find("stun", 1, true) or label:find("dizzy", 1, true) then return true end
			end
		end
	end
	return false
end

-- kecepatan killer dari sampling posisi (AssemblyLinearVelocity sering 0 untuk model yang digerakkan CFrame)
KINON_ParryEngine.VelTrack = setmetatable({}, { __mode = "k" })
function KINON_ParryEngine.SampleVel(model, root)
	if not model or not root then return end
	local now = tick()
	local e = KINON_ParryEngine.VelTrack[model]
	if e and now > e.t then
		local v = (root.Position - e.pos) / (now - e.t)
		e.vel = e.vel and (e.vel * 0.4 + v * 0.6) or v
		e.pos, e.t = root.Position, now
	elseif not e then
		KINON_ParryEngine.VelTrack[model] = { pos = root.Position, t = now, vel = Vector3.zero }
	end
end
function KINON_ParryEngine.BestVel(model, root)
	local assembly = root and root.AssemblyLinearVelocity or Vector3.zero
	local e = KINON_ParryEngine.VelTrack[model]
	if e and e.vel and tick() - e.t < 0.3 and e.vel.Magnitude > assembly.Magnitude then return e.vel end
	return assembly
end

local function KINON_ParryInRange(killerRoot, playerRoot, vel, isLunge, isOptional, ignoreFace)
	if not killerRoot or not playerRoot then return false end
	if ignoreFace then
		local range = math.clamp(tonumber(Parry.Range) or 14, 5, 35)
			+ math.clamp(tonumber(Parry.ReachBonus) or 0, 0, 10)
		local dx = killerRoot.Position.X - playerRoot.Position.X
		local dz = killerRoot.Position.Z - playerRoot.Position.Z
		return math.sqrt(dx * dx + dz * dz) <= range
	end
	return KINON_InRangeAndFacing(killerRoot, playerRoot, nil, isLunge, isOptional)
end

function KINON_ParryEngine.FakeHitBlockedV2() return false end

local function KINON_HandleAttackTrack(animTrack, model)
	if not Parry.Enabled or not animTrack or not model or not model.Parent then return end
	local animationId = KINON_AnimationId(animTrack)
	if animationId == "" or KINON_IgnoredParryAnimationIds[animationId] then return end
	if VD_NO_PARRY_ANIMS[animationId] then return end

	local modelName = string.lower(tostring(model.Name or ""))
	if modelName:find("veil", 1, true) then
		local trackName = ""
		pcall(function() trackName = string.lower(tostring(animTrack.Name or "")) end)
		local animationName = ""
		pcall(function() animationName = string.lower(tostring(animTrack.Animation and animTrack.Animation.Name or "")) end)
		local label = trackName .. " " .. animationName
		if label:find("spear", 1, true) or label:find("throw", 1, true)
			or label:find("charge", 1, true) then return end
	end

	local optionalAttack = VD_OPTIONAL_ATTACK_ANIMS[animationId]
	local skipFlag = optionalAttack ~= nil and VD_SkipParryOptions[animationId] == true
	local knownAttack = KINON_KillerAttackIds[animationId] == true
		or (optionalAttack ~= nil and optionalAttack.Default == true)
	if not knownAttack then return end

	local function timeLimit(killerRootX)
		return 0.55
	end
	local okTime, timePosition = pcall(function() return animTrack.TimePosition or 0 end)
	if okTime and timePosition > timeLimit(model:FindFirstChild("HumanoidRootPart")) then return end

	do
		local playerRoot0 = getRoot()
		local killerRoot0 = model:FindFirstChild("HumanoidRootPart")
		if skipFlag and playerRoot0 and killerRoot0 and (killerRoot0.Position - playerRoot0.Position).Magnitude <= KINON_SKIP_PARRY_RANGE then return end
		if playerRoot0 and killerRoot0 then
			local vel0 = KINON_ParryEngine.BestVel(model, killerRoot0)
			local pass0 = KINON_ParryInRange(killerRoot0, playerRoot0, vel0, KINON_LungeAnimationIds[animationId] == true, optionalAttack ~= nil, true)
			if pass0 and not KINON_ParryEngine.FakeHitBlockedV2(animTrack, killerRoot0, playerRoot0, vel0)
				and KINON_TryParry("Instant " .. animationId, killerRoot0, true) then return end
		end
	end

	task.spawn(function()
		local startTime = tick()
		local lastPos, lastT, vel
		do
			local r0 = model:FindFirstChild("HumanoidRootPart")
			local v0 = r0 and KINON_ParryEngine.BestVel(model, r0)
			if v0 and v0.Magnitude > 0.5 then vel = v0 end
		end
		local firstPass = true
		repeat
			if unloaded or not Parry.Enabled or not animTrack.IsPlaying then break end
			local currentTime = 0
			pcall(function() currentTime = animTrack.TimePosition or 0 end)
			local playerRoot = getRoot()
			local killerRoot = model:FindFirstChild("HumanoidRootPart")
			if currentTime > timeLimit(killerRoot) then break end
			if killerRoot then
				local nowT = tick()
				local pos = killerRoot.Position
				if lastPos and nowT > lastT then
					local v = (pos - lastPos) / (nowT - lastT)
					vel = vel and (vel * 0.5 + v * 0.5) or v
				end
				lastPos, lastT = pos, nowT
			end
			if skipFlag and playerRoot and killerRoot and (killerRoot.Position - playerRoot.Position).Magnitude <= KINON_SKIP_PARRY_RANGE then break end
			if playerRoot and killerRoot and (firstPass or KINON_ParryEngine.Gate()) then -- pass pertama: langsung coba (TryParry sudah cek cooldown sendiri)
				local pass = KINON_ParryInRange(killerRoot, playerRoot, vel, KINON_LungeAnimationIds[animationId] == true, optionalAttack ~= nil, tick() - startTime < 0.15)
				if pass and not KINON_ParryEngine.FakeHitBlockedV2(animTrack, killerRoot, playerRoot, vel) then
					local wasFirst = firstPass
					firstPass = false
					if KINON_TryParry("Animation " .. animationId, killerRoot, wasFirst) then return end
				end
			end
			RunService.PreSimulation:Wait()
		until tick() - startTime >= 0.55
	end)
end

-- parry siap dipakai? (dipakai Auto Dodge Abyss: crouch hanya saat parry TIDAK siap)
function KINON_ParryEngine.ParryReady()
	if tick() < (KINON_ParryEngine.CDUntil or 0) then return false end
	local client = KINON_FindParryClient(true)
	if not client then return false end
	if client.isParryOnCooldown or client.isParryResolving then return false end
	return true
end

local function KINON_HookAnimator(animator, model)
	if not animator or KINON_ParryEngine.SeenAnimators[animator] then return end
	KINON_ParryEngine.SeenAnimators[animator] = true
	local ok, connection = pcall(function()
		return animator.AnimationPlayed:Connect(function(animTrack)
			pcall(KINON_HandleAttackTrack, animTrack, model)
		end)
	end)
	if ok and connection then track(connection) end
	pcall(function()
		for _, playingTrack in ipairs(animator:GetPlayingAnimationTracks()) do
			task.spawn(KINON_HandleAttackTrack, playingTrack, model)
		end
	end)
end

local function KINON_HookKillerModel(model)
	if not model or KINON_ParryEngine.SeenModels[model] then return end
	KINON_ParryEngine.SeenModels[model] = true
	local function hookChild(child)
		if child:IsA("Humanoid") then
			local animator = child:FindFirstChildOfClass("Animator")
			if animator then KINON_HookAnimator(animator, model) end
			track(child.ChildAdded:Connect(function(newChild)
				if newChild:IsA("Animator") then KINON_HookAnimator(newChild, model) end
			end))
		end
	end
	for _, child in ipairs(model:GetChildren()) do pcall(hookChild, child) end
	track(model.ChildAdded:Connect(function(child) pcall(hookChild, child) end))
end

track(Players.PlayerAdded:Connect(function(player)
	if player == LP then return end
	track(player.CharacterAdded:Connect(function(character)
		task.defer(function()
			if character and KINON_IsKillerModel(character) then KINON_HookKillerModel(character) end
		end)
	end))
end))
for _, player in ipairs(Players:GetPlayers()) do
	if player ~= LP then
		track(player.CharacterAdded:Connect(function(character)
			task.defer(function()
				if character and KINON_IsKillerModel(character) then KINON_HookKillerModel(character) end
			end)
		end))
	end
end

task.spawn(function()
	while not unloaded do
		if Parry.Enabled then
			local tool = KINON_GetParryTool()
			if LP.Character and not tool and not KINON_ParryEngine.WarnedMissingTool then
				KINON_ParryEngine.WarnedMissingTool = true
			elseif tool then
				KINON_ParryEngine.WarnedMissingTool = false
				if KINON_ParryEngine.LastTool ~= tool then
					local hadTool = KINON_ParryEngine.LastTool ~= nil
					KINON_ParryEngine.LastTool = tool
					if hadTool then KINON_ParryEngine.Rearm() end
				end
				if not KINON_ParryEngine.ActiveClient then pcall(KINON_FindParryClient) end
			end
			local playerRoot = getRoot()
			for _, model in ipairs(KINON_GetKillerModels()) do
				pcall(KINON_HookKillerModel, model)
				local killerRoot = model:FindFirstChild("HumanoidRootPart")
				pcall(KINON_ParryEngine.SampleVel, model, killerRoot)
				if playerRoot and killerRoot and (killerRoot.Position - playerRoot.Position).Magnitude <= 100 then
					if typeof(tool) == "Instance" and tool:IsA("Tool") and tool.Parent ~= LP.Character
						and tick() - (KINON_ParryEngine.LastEquip or 0) > 0.3 then
						local holdingOther = false
						local ownChar = LP.Character
						if ownChar then
							for _, c in ipairs(ownChar:GetChildren()) do
								if c:IsA("Tool") and c ~= tool then holdingOther = true break end
							end
						end
						if not holdingOther then
							KINON_ParryEngine.LastEquip = tick()
							local humanoid = getHumanoid()
							if humanoid then pcall(function() humanoid:EquipTool(tool) end) end
						end
					end
					local killerHumanoid = model:FindFirstChildOfClass("Humanoid")
					local animator = killerHumanoid and killerHumanoid:FindFirstChildOfClass("Animator")
					if animator then KINON_HookAnimator(animator, model) end
				end
			end
			pcall(KINON_ParryEngine.Observe)
			task.wait(0.02)
		else
			task.wait(0.35)
		end
	end
end)

local ParryCircleRay = RaycastParams.new()
ParryCircleRay.FilterType = Enum.RaycastFilterType.Exclude
ParryCircleRay.IgnoreWater = true

local function clearParryCircle()
	if ParryCircleAdornment then ParryCircleAdornment:Destroy(); ParryCircleAdornment = nil end
	if ParryCirclePart then ParryCirclePart:Destroy(); ParryCirclePart = nil end
end

local function makeRing(name, parentPart)
	local ring = Instance.new("CylinderHandleAdornment")
	ring.Name = name
	ring.Adornee = parentPart
	ring.Height = 0.06
	ring.AlwaysOnTop = true
	ring.ZIndex = 1
	ring.CFrame = CFrame.Angles(math.rad(90), 0, 0)
	ring.Parent = parentPart
	return ring
end

track(RunService.RenderStepped:Connect(function()
	local character = LP.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local activeParry
	if Parry.Enabled and Parry.CircleVisible then
		activeParry = Parry
	end
	if not activeParry or not root then
		clearParryCircle()
		return
	end
	if not ParryCirclePart or not ParryCirclePart.Parent then
		clearParryCircle()
		ParryCirclePart = Instance.new("Part")
		ParryCirclePart.Name = "KINON_ParryCircleAnchor"
		ParryCirclePart.Anchored = true
		ParryCirclePart.CanCollide = false
		ParryCirclePart.CanTouch = false
		ParryCirclePart.CanQuery = false
		ParryCirclePart.Transparency = 1
		ParryCirclePart.Size = Vector3.new(0.1, 0.1, 0.1)
		ParryCirclePart.Parent = workspace
		ParryCircleAdornment = makeRing("KINON_ParryCircle", ParryCirclePart)
	end
	local radius = math.clamp(tonumber(activeParry.Range) or 14, 5, 35)
		+ math.clamp(tonumber(activeParry.ReachBonus) or 0, 0, 10)
	local excluded = { character }
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character and p.Character ~= character then excluded[#excluded + 1] = p.Character end
	end
	ParryCircleRay.FilterDescendantsInstances = excluded
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -12, 0), ParryCircleRay)
	local groundY = hit and (hit.Position.Y + 0.08) or (root.Position.Y - 2.8)
	ParryCirclePart.CFrame = CFrame.new(root.Position.X, groundY, root.Position.Z)
	ParryCircleAdornment.Radius = radius
	ParryCircleAdornment.InnerRadius = math.max(0.1, radius - 0.15)
	ParryCircleAdornment.Color3 = activeParry.RangeColor
	ParryCircleAdornment.Transparency = 0.1
end))

local function KinonBuildUI(buildFeatures)
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local StatsService = game:GetService("Stats")
local LocalPlayer = Players.LocalPlayer

if not LocalPlayer then
    warn("Kinon UI: LocalPlayer was not found.")
    return
end

local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local GUI_NAME = "KinonExecutorUI"
local UIParent
do
    local okHui, hui = pcall(function() return gethui and gethui() end)
    if okHui and typeof(hui) == "Instance" then
        UIParent = hui
    else
        local core = game:GetService("CoreGui")
        local okCore = pcall(function()
            local t = Instance.new("Folder")
            t.Parent = core
            t:Destroy()
        end)
        UIParent = okCore and core or PlayerGui
    end
end
for _, holder in ipairs({ UIParent, PlayerGui }) do
    local oldGui = holder:FindFirstChild(GUI_NAME)
    if oldGui then
        oldGui:Destroy()
    end
end

local LOGO_ASSETS = {
    "rbxassetid://10140231007",
}
local logoCache
local function resolveLogo()
    if logoCache ~= nil then return logoCache or nil end
    local ContentProvider = game:GetService("ContentProvider")
    local tmpGui = Instance.new("ScreenGui")
    tmpGui.Name = "KinonLogoProbe"
    pcall(function() tmpGui.Parent = UIParent end)
    local function loads(src)
        local probe = Instance.new("ImageLabel")
        probe.Size = UDim2.fromOffset(4, 4)
        probe.BackgroundTransparency = 1
        probe.Image = src
        probe.Parent = tmpGui
        pcall(function() ContentProvider:PreloadAsync({ probe }) end)
        local ok = probe.IsLoaded
        probe:Destroy()
        return ok
    end
    local function textureOf(id)
        local okObj, objs = pcall(function() return game:GetObjects("rbxassetid://" .. id) end)
        if not okObj or type(objs) ~= "table" then return nil end
        for _, o in ipairs(objs) do
            local tex
            if o:IsA("Decal") or o:IsA("Texture") then
                tex = o.Texture
            elseif o:IsA("ImageLabel") or o:IsA("ImageButton") then
                tex = o.Image
            else
                local inner = o:FindFirstChildWhichIsA("Decal", true) or o:FindFirstChildWhichIsA("Texture", true)
                tex = inner and inner.Texture
            end
            if tex and tex ~= "" then return tex end
        end
        return nil
    end
    local function fileOf(id)
        if type(writefile) ~= "function" or type(getcustomasset) ~= "function" then return nil end
        local function fetch(x)
            local okGet, data = pcall(function()
                return game:HttpGet("https://assetdelivery.roblox.com/v1/asset/?id=" .. x)
            end)
            return okGet and type(data) == "string" and data or nil
        end
        local data = fetch(id)
        if not data then return nil end
        if data:sub(2, 4) ~= "PNG" then
            local imgId = data:match("[?&]id=(%d+)") or data:match("asset/%?id=(%d+)")
            if not imgId then return nil end
            data = fetch(imgId)
            if not data or data:sub(2, 4) ~= "PNG" then return nil end
        end
        local name = "KinonHubBeta_logo_" .. id .. ".png"
        local okW = pcall(writefile, name, data)
        if not okW then return nil end
        local okC, asset = pcall(getcustomasset, name)
        return okC and asset or nil
    end

    local blind
    for _, asset in ipairs(LOGO_ASSETS) do
        local id = tostring(asset):match("%d+")
        if id then
            local steps = {
                function() return "rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420" end,
                function() return textureOf(id) end,
                function() return fileOf(id) end,
                function() return "rbxassetid://" .. id end,
                function() return "http://www.roblox.com/asset/?id=" .. id end,
                function() return "rbxthumb://type=Asset&id=" .. (tonumber(id) - 1) .. "&w=420&h=420" end,
                function() return "rbxassetid://" .. (tonumber(id) - 1) end,
            }
            for index, step in ipairs(steps) do
                local okStep, src = pcall(step)
                if okStep and type(src) == "string" and src ~= "" then
                    if index <= 3 then blind = blind or src end
                    if loads(src) then
                        tmpGui:Destroy()
                        logoCache = src
                        return src
                    end
                end
            end
        end
    end
    tmpGui:Destroy()
    logoCache = blind or false
    return blind
end
local function applyLogo(image, onOk)
    task.spawn(function()
        local src = resolveLogo()
        if src and image.Parent then
            image.Image = src
            image.Visible = true
            if onOk then pcall(onOk) end
        end
    end)
end

local Callbacks = _G.KinonHubCallbacks or {}
_G.KinonHubCallbacks = Callbacks

local Theme = {
    Background = Color3.fromRGB(8, 8, 8),
    Panel = Color3.fromRGB(16, 16, 16),
    Panel2 = Color3.fromRGB(24, 24, 24),
    Panel3 = Color3.fromRGB(36, 36, 36),
    Panel4 = Color3.fromRGB(48, 48, 48),
    Stroke = Color3.fromRGB(64, 64, 64),
    StrokeLight = Color3.fromRGB(80, 80, 80),
    Text = Color3.fromRGB(255, 255, 255),
    Label = Color3.fromRGB(225, 225, 225),
    Muted = Color3.fromRGB(145, 145, 145),
    Dim = Color3.fromRGB(96, 96, 96),
    Black = Color3.fromRGB(8, 8, 8),
    Accent = Color3.fromRGB(200, 200, 200),
    Success = Color3.fromRGB(255, 255, 255),
    Warning = Color3.fromRGB(170, 170, 170),
}

local connections = {}
local function track(connection)
    table.insert(connections, connection)
    return connection
end

local function make(className, properties, parent)
    local object = Instance.new(className)
    for property, value in pairs(properties or {}) do
        object[property] = value
    end
    object.Parent = parent
    return object
end

local function corner(parent, radius)
    return make("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, parent)
end

local function stroke(parent, color, thickness, transparency)
    return make("UIStroke", {
        Color = color or Theme.Stroke,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end

local function padding(parent, left, right, top, bottom)
    return make("UIPadding", {
        PaddingLeft = UDim.new(0, left or 0),
        PaddingRight = UDim.new(0, right or 0),
        PaddingTop = UDim.new(0, top or 0),
        PaddingBottom = UDim.new(0, bottom or 0),
    }, parent)
end

local function tween(object, duration, properties)
    local info = TweenInfo.new(duration or 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local animation = TweenService:Create(object, info, properties)
    animation:Play()
    return animation
end

local function fireCallback(name, value)
    local callback = Callbacks[name]
    if typeof(callback) == "function" then
        local success, err = pcall(callback, value)
        if not success then
            warn("Kinon UI callback error [" .. tostring(name) .. "]: " .. tostring(err))
        end
    end
end

local Lucide = _G.KinonLucide
local pendingLucideIcons = {}

local ICON_ALIASES = {
    house = { "house", "home", "layout-dashboard" },
    timer = { "timer", "clock" },
    monitor = { "monitor", "laptop" },
    gauge = { "gauge", "activity" },
    ghost = { "ghost", "eye-off" },
    crosshair = { "crosshair", "target" },
    ["mouse-pointer-click"] = { "mouse-pointer-click", "mouse-pointer" },
    ["sliders-horizontal"] = { "sliders-horizontal", "settings-2", "settings" },
    ["layout-grid"] = { "layout-grid", "grid", "layout-dashboard" },
    save = { "save", "floppy-disk", "folder" },
}

local function applyLucideIcon(image, name)
    if not Lucide or not image or not image.Parent then return false end
    for _, candidate in ipairs(ICON_ALIASES[name] or { name }) do
        local ok, asset = pcall(Lucide.GetAsset, candidate, 48)
        if ok and type(asset) == "table" and asset.Url then
            image.Image = asset.Url
            image.ImageRectSize = asset.ImageRectSize
            image.ImageRectOffset = asset.ImageRectOffset
            return true
        end
    end
    return false
end

local function icon(parent, name, size, color)
    local image = make("ImageLabel", {
        Name = "Icon_" .. name,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(size, size),
        BackgroundTransparency = 1,
        ImageColor3 = color or Theme.Text,
    }, parent)
    if Lucide then
        if not applyLucideIcon(image, name) then
            warn("Kinon UI: icon not found: " .. tostring(name))
        end
    else
        pendingLucideIcons[#pendingLucideIcons + 1] = { Image = image, Name = name }
    end
    return image
end

if not Lucide then
    task.spawn(function()
        local ok, result = pcall(function()
            local source = game:HttpGet("https://github.com/latte-soft/lucide-roblox/releases/latest/download/lucide-roblox.luau")
            local compiler = loadstring(source)
            if type(compiler) ~= "function" then error("Lucide source could not be compiled") end
            return compiler()
        end)
        if ok and type(result) == "table" and type(result.GetAsset) == "function" then
            Lucide = result
            _G.KinonLucide = result
            for _, pending in ipairs(pendingLucideIcons) do
                if pending.Image and pending.Image.Parent and not applyLucideIcon(pending.Image, pending.Name) then
                    warn("Kinon UI: icon not found: " .. tostring(pending.Name))
                end
            end
            table.clear(pendingLucideIcons)
        else
            warn("Kinon UI: Lucide icons could not be loaded: " .. tostring(result))
            table.clear(pendingLucideIcons)
        end
    end)
end

local function getExecutorName()
    local name, version
    if type(identifyexecutor) == "function" then
        local ok, n, v = pcall(identifyexecutor)
        if ok then name, version = n, v end
    elseif type(getexecutorname) == "function" then
        local ok, n = pcall(getexecutorname)
        if ok then name = n end
    end
    if not name or name == "" then return "Unknown" end
    if version and version ~= "" then return tostring(name) .. " " .. tostring(version) end
    return tostring(name)
end

local function getDeviceName()
    local ok, tenFoot = pcall(function() return GuiService:IsTenFootInterface() end)
    if ok and tenFoot then return "Console" end
    if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
        return "Mobile"
    end
    return "PC / Laptop"
end

local ScreenGui = make("ScreenGui", {
    Name = GUI_NAME,
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 999,
}, UIParent)
pcall(function()
    if syn and syn.protect_gui then syn.protect_gui(ScreenGui) end
end)
task.spawn(function()
    while ScreenGui and ScreenGui.Parent ~= nil or (ScreenGui and ScreenGui:IsDescendantOf(game)) do
        if ScreenGui.Parent ~= UIParent then
            pcall(function() ScreenGui.Parent = UIParent end)
        end
        if not ScreenGui.Enabled then ScreenGui.Enabled = true end
        task.wait(0.5)
    end
end)

track(ScreenGui.Destroying:Connect(function()
    for _, connection in ipairs(connections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(connections)
end))

local Main = make("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(620, 420),
    BackgroundColor3 = Theme.Background,
    BorderSizePixel = 0,
}, ScreenGui)
corner(Main, 14)
stroke(Main, Color3.fromRGB(120, 120, 120), 1, 0.25)

local UIScale = make("UIScale", { Scale = 1 }, Main)
local userScale = 1
local function updateScale()
    local camera = workspace.CurrentCamera
    local base = 0.8
    if camera then
        local vp = camera.ViewportSize

        base = math.clamp(math.min(vp.X / 720, vp.Y / 520), 0.5, 0.85)
    end
    UIScale.Scale = base * userScale
end
updateScale()
if workspace.CurrentCamera then
    track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))
end

local HEADER_H = 52
local SIDEBAR_W = 60
local Footer_H = 32

local lockPosition = false

local Header = make("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, HEADER_H),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
}, Main)
corner(Header, 14)
make("Frame", {
    Position = UDim2.new(0, 0, 1, -14),
    Size = UDim2.new(1, 0, 0, 14),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
}, Header)
make("Frame", {
    Position = UDim2.new(0, 0, 1, -1),
    Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = Theme.Stroke,
    BackgroundTransparency = 0.45,
    BorderSizePixel = 0,
}, Header)

local Logo = make("Frame", {
    Position = UDim2.fromOffset(8, 4),
    Size = UDim2.fromOffset(44, 44),
    BackgroundColor3 = Theme.Text,
    BorderSizePixel = 0,
}, Header)
corner(Logo, 9)
local LogoK = make("TextLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBlack,
    Text = "K",
    TextColor3 = Theme.Black,
    TextSize = 18,
}, Logo)
do
    local logoImg = make("ImageLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ScaleType = Enum.ScaleType.Fit,
        Visible = false,
        ZIndex = 3,
    }, Logo)
    corner(logoImg, 9)
    applyLogo(logoImg, function()
        Logo.BackgroundTransparency = 1
        LogoK.Visible = false
    end)
end

make("TextLabel", {
    Position = UDim2.fromOffset(58, 9),
    Size = UDim2.fromOffset(140, 18),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "KINON HUB",
    TextColor3 = Theme.Text,
    TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Left,
}, Header)
make("TextLabel", {
    Position = UDim2.fromOffset(58, 27),
    Size = UDim2.fromOffset(140, 14),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    Text = "EXECUTOR INTERFACE v2.0",
    TextColor3 = Theme.Muted,
    TextSize = 8,
    TextXAlignment = Enum.TextXAlignment.Left,
}, Header)

local Controls = make("Frame", {
    Name = "Controls",
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -12, 0.5, 0),
    Size = UDim2.fromOffset(0, 32),
    AutomaticSize = Enum.AutomaticSize.X,
    BackgroundTransparency = 1,
}, Header)
make("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, Controls)

local SearchBox = make("Frame", {
    LayoutOrder = 1,
    Size = UDim2.fromOffset(140, 32),
    BackgroundColor3 = Theme.Background,
    BorderSizePixel = 0,
}, Controls)
corner(SearchBox, 9)
stroke(SearchBox, Theme.Stroke, 1, 0.3)
local searchIconHolder = make("Frame", {
    Size = UDim2.fromOffset(30, 32),
    BackgroundTransparency = 1,
}, SearchBox)
icon(searchIconHolder, "search", 14, Theme.Muted)
local Search = make("TextBox", {
    Position = UDim2.fromOffset(30, 0),
    Size = UDim2.new(1, -36, 1, 0),
    BackgroundTransparency = 1,
    ClearTextOnFocus = false,
    Font = Enum.Font.Gotham,
    PlaceholderText = "Search...",
    PlaceholderColor3 = Theme.Muted,
    Text = "",
    TextColor3 = Theme.Text,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, SearchBox)

local Status = make("Frame", {
    LayoutOrder = 2,
    Size = UDim2.fromOffset(70, 32),
    BackgroundColor3 = Theme.Panel2,
    BorderSizePixel = 0,
}, Controls)
corner(Status, 9)
stroke(Status, Theme.Stroke, 1, 0.3)
local statusDot = make("Frame", {
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 10, 0.5, 0),
    Size = UDim2.fromOffset(6, 6),
    BackgroundColor3 = Theme.Success,
    BorderSizePixel = 0,
}, Status)
corner(statusDot, 6)
make("TextLabel", {
    Position = UDim2.fromOffset(22, 0),
    Size = UDim2.new(1, -26, 1, 0),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "READY",
    TextColor3 = Theme.Text,
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Left,
}, Status)

local function headerButton(name, iconName, order)
    local button = make("TextButton", {
        Name = name,
        LayoutOrder = order,
        Size = UDim2.fromOffset(32, 32),
        BackgroundColor3 = Theme.Panel2,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
    }, Controls)
    corner(button, 9)
    stroke(button, Theme.Stroke, 1, 0.3)
    local glyph = icon(button, iconName, 14, Theme.Text)
    track(button.MouseEnter:Connect(function()
        tween(button, 0.1, { BackgroundColor3 = Theme.Text })
        tween(glyph, 0.1, { ImageColor3 = Theme.Black })
    end))
    track(button.MouseLeave:Connect(function()
        tween(button, 0.1, { BackgroundColor3 = Theme.Panel2 })
        tween(glyph, 0.1, { ImageColor3 = Theme.Text })
    end))
    return button
end

local Minimize = headerButton("Minimize", "minus", 3)
local Close = headerButton("Close", "x", 4)

local Sidebar = make("Frame", {
    Name = "Sidebar",
    Position = UDim2.fromOffset(0, HEADER_H),
    Size = UDim2.new(0, SIDEBAR_W, 1, -(HEADER_H + Footer_H)),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
}, Main)
corner(Sidebar, 14)
make("Frame", {
    Size = UDim2.new(1, 0, 0, 14),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
}, Sidebar)
make("Frame", {
    Position = UDim2.new(1, -14, 0, 0),
    Size = UDim2.new(0, 14, 1, 0),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
}, Sidebar)
make("Frame", {
    Position = UDim2.new(1, -1, 0, 0),
    Size = UDim2.new(0, 1, 1, 0),
    BackgroundColor3 = Theme.Stroke,
    BackgroundTransparency = 0.45,
    BorderSizePixel = 0,
}, Sidebar)

local SideList = make("ScrollingFrame", {
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.new(1, -1, 1, 0),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 0,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, Sidebar)
make("UIListLayout", {
    Padding = UDim.new(0, 8),
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    SortOrder = Enum.SortOrder.LayoutOrder,
}, SideList)
padding(SideList, 0, 0, 12, 0)

local Content = make("Frame", {
    Name = "Content",
    Position = UDim2.fromOffset(SIDEBAR_W + 12, HEADER_H + 10),
    Size = UDim2.new(1, -(SIDEBAR_W + 24), 1, -(HEADER_H + Footer_H + 22)),
    BackgroundTransparency = 1,
}, Main)

do
    local bg = make("ImageLabel", {
        Name = "BgImage",
        Position = Content.Position,
        Size = Content.Size,
        BackgroundTransparency = 1,
        Image = "rbxassetid://106045290396546",
        ScaleType = Enum.ScaleType.Crop,
        ImageTransparency = 0.1,
        ZIndex = 0,
        Active = false,
    }, Main)
    corner(bg, 10)
end

local PageTitle = make("TextLabel", {
    Size = UDim2.new(1, -110, 0, 18),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "DASHBOARD",
    TextColor3 = Theme.Text,
    TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left,
}, Content)

local PageSub = make("TextLabel", {
    Position = UDim2.fromOffset(0, 19),
    Size = UDim2.new(1, -110, 0, 14),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    Text = "",
    TextColor3 = Theme.Muted,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
}, Content)

local CountLabel = make("TextLabel", {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, 0, 0, 2),
    Size = UDim2.fromOffset(100, 16),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "",
    TextColor3 = Theme.Muted,
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Right,
}, Content)

local function makeColumn(order)
    local column = make("ScrollingFrame", {
        Name = order == 1 and "LeftPanel" or "RightPanel",
        Position = order == 1 and UDim2.fromOffset(0, 42) or UDim2.new(0.5, 4, 0, 42),
        Size = UDim2.new(0.5, -4, 1, -42),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.Stroke,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, Content)
    padding(column, 0, 6, 0, 4)
    make("UIListLayout", {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, column)
    return column
end

local LeftColumn = makeColumn(1)
local RightColumn = makeColumn(2)

local EmptyLabel = make("TextLabel", {
    Position = UDim2.fromOffset(0, 42),
    Size = UDim2.new(1, 0, 1, -42),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    Text = "No features found",
    TextColor3 = Theme.Muted,
    TextSize = 11,
    Visible = false,
}, Content)

local Pages = {
    { Key = "DASH", Icon = "house", Title = "DASHBOARD", Sub = "System overview" },
    { Key = "SURV", Icon = "user", Title = "SURVIVOR", Sub = "Survivor features" },
    { Key = "KILL", Icon = "skull", Title = "KILLER", Sub = "Killer features" },
    { Key = "VIS", Icon = "eye", Title = "VISUAL", Sub = "ESP & visual enhancements" },
    { Key = "CHAT", Icon = "message-circle", Title = "GLOBAL CHAT", Sub = "Chat antar pengguna Kinon Hub" },
    { Key = "UI", Icon = "settings", Title = "SETTINGS", Sub = "Interface options" },
}

local currentPage = Pages[1]
local searchText = ""
local records = {}

local function matches(record)
    local pageOK
    if currentPage.Key == "DASH" then
        pageOK = record.Category == "DASH"
    elseif currentPage.Key == "UI" then
        pageOK = record.Category == "UI"
    else
        pageOK = record.Category == currentPage.Key or record.Category == "BOTH"
    end
    local queryOK = searchText == "" or string.find(record.SearchText, searchText, 1, true) ~= nil
    return pageOK and queryOK
end

local function relayoutColumns()
    local visible = {}
    for _, record in ipairs(records) do
        if matches(record) then
            table.insert(visible, record)
        else
            record.Frame.Parent = nil
        end
    end

    table.sort(visible, function(a, b)
        local ao, bo = a.Order or (1000 + a.Index), b.Order or (1000 + b.Index)
        if ao ~= bo then return ao < bo end
        return a.Index < b.Index
    end)

    local single = #visible == 1
    local reserve = 42
    LeftColumn.Size = single and UDim2.new(1, 0, 1, -reserve) or UDim2.new(0.5, -4, 1, -reserve)
    RightColumn.Size = UDim2.new(0.5, -4, 1, -reserve)
    RightColumn.Visible = not single and #visible > 0
    LeftColumn.Visible = #visible > 0

    local leftHeight, rightHeight = 0, 0
    for order, record in ipairs(visible) do
        record.Frame.LayoutOrder = order
        local realHeight = record.Frame.AbsoluteSize.Y
        local h = (realHeight and realHeight > 20) and realHeight or record.Height
        if single or leftHeight <= rightHeight then
            record.Frame.Parent = LeftColumn
            leftHeight += h + 8
        else
            record.Frame.Parent = RightColumn
            rightHeight += h + 8
        end
    end

    EmptyLabel.Visible = #visible == 0
    CountLabel.Text = #visible == 1 and "1 FEATURE" or (#visible .. " FEATURES")
end

local function relayout(keepScroll)
    relayoutColumns()
    if not keepScroll then
        LeftColumn.CanvasPosition = Vector2.zero
        RightColumn.CanvasPosition = Vector2.zero
    end
end

local scrollMem = {}
local TAB_IDLE = 0.5
local TAB_ACTIVE = 0.15
local pageButtons = {}
local function selectPage(page)
    if currentPage and currentPage ~= page then
        scrollMem[currentPage.Key] = { LeftColumn.CanvasPosition.Y, RightColumn.CanvasPosition.Y }
    end
    local keep = scrollMem[page.Key] or { LeftColumn.CanvasPosition.Y, RightColumn.CanvasPosition.Y }
    LeftColumn.CanvasPosition = Vector2.new(0, keep[1])
    RightColumn.CanvasPosition = Vector2.new(0, keep[2])
    currentPage = page
    PageTitle.Text = page.Title
    PageSub.Text = page.Sub
    for _, entry in ipairs(pageButtons) do
        local active = entry.Page == page
        tween(entry.Button, 0.12, { BackgroundTransparency = active and TAB_ACTIVE or TAB_IDLE })
        tween(entry.Glyph, 0.12, { ImageColor3 = active and Theme.Text or Theme.Muted })
        if entry.Stroke then
            tween(entry.Stroke, 0.12, { Transparency = active and 0.35 or 1 })
        end
        if entry.Label then
            tween(entry.Label, 0.12, { TextColor3 = active and Theme.Text or Theme.Muted })
        end
    end
    relayout(true)
    LeftColumn.CanvasPosition = Vector2.new(0, keep[1])
    RightColumn.CanvasPosition = Vector2.new(0, keep[2])
    task.spawn(function()
        RunService.RenderStepped:Wait()
        RunService.RenderStepped:Wait()
        if currentPage ~= page then return end
        LeftColumn.CanvasPosition = Vector2.new(0, keep[1])
        RightColumn.CanvasPosition = Vector2.new(0, keep[2])
    end)
end

local function registerPage(page, button, glyph, label, buttonStroke)
    table.insert(pageButtons, { Page = page, Button = button, Glyph = glyph, Label = label, Stroke = buttonStroke })
    track(button.MouseButton1Click:Connect(function()
        selectPage(page)
    end))
    track(button.MouseEnter:Connect(function()
        if currentPage ~= page then
            tween(button, 0.1, { BackgroundTransparency = 0.32 })
        end
    end))
    track(button.MouseLeave:Connect(function()
        if currentPage ~= page then
            tween(button, 0.1, { BackgroundTransparency = TAB_IDLE })
        end
    end))
end

for order = 1, #Pages do
    local page = Pages[order]
    local button = make("TextButton", {
        Name = "Page_" .. page.Key,
        LayoutOrder = order,
        Size = UDim2.fromOffset(42, 42),
        BackgroundColor3 = Theme.Text,
        BackgroundTransparency = TAB_IDLE,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
    }, SideList)
    corner(button, 10)
    make("UIGradient", {
        Color = ColorSequence.new(Color3.fromRGB(98, 98, 112), Color3.fromRGB(30, 30, 38)),
        Rotation = 45,
    }, button)
    local buttonStroke = stroke(button, Theme.StrokeLight, 1, 1)
    local glyph = icon(button, page.Icon, 18, Theme.Muted)
    registerPage(page, button, glyph, nil, buttonStroke)
end

local ROW_GAP = 8
local TOGGLE_H = 26
local SLIDER_H = 38
local INFO_H = 18
local BUTTON_H = 34
local function newButton(parent, text, size, order, onClick)
    local button = make("TextButton", {
        LayoutOrder = order,
        Size = size,
        BackgroundColor3 = Theme.Background,
        BorderSizePixel = 0,
        Font = Enum.Font.GothamMedium,
        Text = text,
        TextColor3 = Theme.Text,
        TextSize = 13,
        AutoButtonColor = false,
    }, parent)
    corner(button, 8)
    local line = stroke(button, Theme.Stroke, 1, 0.4)
    track(button.MouseEnter:Connect(function()
        tween(button, 0.1, { BackgroundColor3 = Theme.Panel2 })
        tween(line, 0.1, { Transparency = 0.05 })
    end))
    track(button.MouseLeave:Connect(function()
        tween(button, 0.1, { BackgroundColor3 = Theme.Background })
        tween(line, 0.1, { Transparency = 0.4 })
    end))
    track(button.MouseButton1Down:Connect(function()
        tween(button, 0.06, { BackgroundColor3 = Theme.Panel3 })
    end))
    track(button.MouseButton1Click:Connect(function()
        tween(button, 0.1, { BackgroundColor3 = Theme.Panel2 })
        local ok, err = pcall(onClick)
        if not ok then
            warn("Kinon UI button error [" .. tostring(text) .. "]: " .. tostring(err))
        end
    end))
    return button
end

local controls = {}

local KinonActiveSlider = nil
track(RunService.Heartbeat:Connect(function()
    local tok = KinonActiveSlider
    if tok then
        local okS, dragging, dragInput, pending, pendingInput = pcall(tok.getState)
        if okS then
            local live = dragging and dragInput or (pending and pendingInput) or nil
            local ended = live == nil
            if live then
                local st = live.UserInputState
                ended = st == Enum.UserInputState.End or st == Enum.UserInputState.Cancel
                if not ended and live.UserInputType == Enum.UserInputType.MouseButton1 then
                    ended = not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
                end
            end
            if ended then pcall(tok.release) end
        else
            KinonActiveSlider = nil
        end
    end
    if not KinonActiveSlider then
        if not LeftColumn.ScrollingEnabled then LeftColumn.ScrollingEnabled = true end
        if not RightColumn.ScrollingEnabled then RightColumn.ScrollingEnabled = true end
        if not SideList.ScrollingEnabled then SideList.ScrollingEnabled = true end
    end
end))
local function createCard(title, iconName, category, order)
    local frame = make("Frame", {
        Name = (title:gsub("%s+", "")) .. "Card",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
    }, nil)
    corner(frame, 12)
    stroke(frame, Theme.Stroke, 1, 0.35)
    padding(frame, 12, 12, 12, 12)
    make("UIListLayout", {
        Padding = UDim.new(0, ROW_GAP),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, frame)

    local head = make("Frame", {
        LayoutOrder = 1,
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundTransparency = 1,
    }, frame)
    local holder = make("Frame", {
        Size = UDim2.fromOffset(26, 26),
        BackgroundColor3 = Theme.Panel3,
        BorderSizePixel = 0,
    }, head)
    corner(holder, 7)
    icon(holder, iconName, 15, Theme.Text)
    make("TextLabel", {
        Position = UDim2.fromOffset(36, 0),
        Size = UDim2.new(1, -96, 1, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        Text = title,
        TextColor3 = Theme.Text,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, head)

    local badge = make("TextLabel", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(50, 16),
        BackgroundColor3 = Theme.Panel3,
        BorderSizePixel = 0,
        Font = Enum.Font.GothamBold,
        Text = category,
        TextColor3 = Theme.Muted,
        TextSize = 10,
    }, head)
    corner(badge, 4)

    make("Frame", {
        LayoutOrder = 2,
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = Theme.Stroke,
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
    }, frame)

    local record = {
        Frame = frame,
        Category = category,
        SearchText = string.lower(title),
        Height = 24 + 26 + ROW_GAP + 1,
        Index = #records + 1,
        Order = order,
        NextOrder = 3,
    }
    table.insert(records, record)

    local card = {}
    local function addRow(rowHeight)
        record.Height += ROW_GAP + rowHeight
        local order = record.NextOrder
        record.NextOrder += 1
        return order
    end

    function card:info(label, initial)
        local order = addRow(INFO_H)
        local row = make("Frame", {
            LayoutOrder = order,
            Size = UDim2.new(1, 0, 0, INFO_H),
            BackgroundTransparency = 1,
        }, frame)
        make("TextLabel", {
            Size = UDim2.new(0.38, 0, 1, 0),
            BackgroundTransparency = 1,
            Font = Enum.Font.Gotham,
            Text = label,
            TextColor3 = Theme.Muted,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)
        local valueLabel = make("TextLabel", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, 0, 0, 0),
            Size = UDim2.new(0.62, 0, 1, 0),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold,
            Text = tostring(initial),
            TextColor3 = Theme.Text,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Right,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)
        record.SearchText ..= " " .. string.lower(label)
        return function(text)
            valueLabel.Text = tostring(text)
        end
    end

    function card:note(text, height)
        height = height or 28
        local order = addRow(height)
        local label = make("TextLabel", {
            LayoutOrder = order,
            Size = UDim2.new(1, 0, 0, height),
            BackgroundTransparency = 1,
            Font = Enum.Font.Gotham,
            Text = text,
            TextColor3 = Theme.Muted,
            TextSize = 11,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
        }, frame)
        return function(newText, color)
            label.Text = newText
            label.TextColor3 = color or Theme.Muted
        end
    end

    function card:textbox(placeholder, default)
        local order = addRow(30)
        local box = make("Frame", {
            LayoutOrder = order,
            Size = UDim2.new(1, 0, 0, 30),
            BackgroundColor3 = Theme.Background,
            BorderSizePixel = 0,
        }, frame)
        corner(box, 8)
        stroke(box, Theme.Stroke, 1, 0.3)
        local input = make("TextBox", {
            Position = UDim2.fromOffset(10, 0),
            Size = UDim2.new(1, -20, 1, 0),
            BackgroundTransparency = 1,
            ClearTextOnFocus = false,
            Font = Enum.Font.Gotham,
            PlaceholderText = placeholder,
            PlaceholderColor3 = Theme.Muted,
            Text = default or "",
            TextColor3 = Theme.Text,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, box)
        return function()
            return input.Text
        end, function(text)
            input.Text = text
        end
    end

    function card:list(height, onSelect)
        local order = addRow(height)
        local holder = make("Frame", {
            LayoutOrder = order,
            Size = UDim2.new(1, 0, 0, height),
            BackgroundColor3 = Theme.Background,
            BorderSizePixel = 0,
        }, frame)
        corner(holder, 8)
        stroke(holder, Theme.Stroke, 1, 0.3)
        local scroll = make("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Theme.Stroke,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
        }, holder)
        padding(scroll, 5, 5, 5, 5)
        make("UIListLayout", {
            Padding = UDim.new(0, 3),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, scroll)
        local empty = make("TextLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Font = Enum.Font.Gotham,
            Text = "No saved configs",
            TextColor3 = Theme.Dim,
            TextSize = 12,
        }, holder)

        local rows = {}
        local selected = nil
        local api = {}

        local function paint()
            for name, button in pairs(rows) do
                local on = name == selected
                button.BackgroundColor3 = on and Theme.Panel4 or Theme.Panel2
                button.TextColor3 = on and Theme.Text or Theme.Muted
            end
        end

        function api.setItems(names)
            for _, button in pairs(rows) do
                button:Destroy()
            end
            rows = {}
            for index, name in ipairs(names) do
                local button = make("TextButton", {
                    LayoutOrder = index,
                    Size = UDim2.new(1, 0, 0, 24),
                    BorderSizePixel = 0,
                    Font = Enum.Font.GothamMedium,
                    Text = name,
                    TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    AutoButtonColor = false,
                }, scroll)
                corner(button, 6)
                padding(button, 8, 8, 0, 0)
                track(button.MouseButton1Click:Connect(function()
                    selected = name
                    paint()
                    if onSelect then onSelect(name) end
                end))
                rows[name] = button
            end
            empty.Visible = #names == 0
            paint()
        end

        function api.select(name)
            selected = name
            paint()
        end

        return api
    end

    function card:buttons(list)
        local order = addRow(BUTTON_H)
        local row = make("Frame", {
            LayoutOrder = order,
            Size = UDim2.new(1, 0, 0, BUTTON_H),
            BackgroundTransparency = 1,
        }, frame)
        make("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, row)
        local count = #list
        for index, item in ipairs(list) do
            newButton(row, item[1], UDim2.new(1 / count, -6 * (count - 1) / count, 1, 0), index, item[2])
            record.SearchText ..= " " .. string.lower(item[1])
        end
    end

    function card:button(text, onClick)
        local order = addRow(BUTTON_H)
        local button = newButton(frame, text, UDim2.new(1, 0, 0, BUTTON_H), order, onClick)
        record.SearchText ..= " " .. string.lower(text)
        return button
    end

    function card:section(text)
        local order = addRow(14)
        local row = make("Frame", {
            LayoutOrder = order,
            Size = UDim2.new(1, 0, 0, 14),
            BackgroundTransparency = 1,
        }, frame)
        make("TextLabel", {
            Size = UDim2.new(1, 0, 0, 12),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold,
            Text = text,
            TextColor3 = Theme.Dim,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)
        make("Frame", {
            Position = UDim2.new(0, 0, 1, -1),
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = Theme.Stroke,
            BackgroundTransparency = 0.55,
            BorderSizePixel = 0,
        }, row)
        record.SearchText ..= " " .. string.lower(text)
    end

    function card:row(height)
        local order = addRow(height)
        return make("Frame", {
            LayoutOrder = order,
            Size = UDim2.new(1, 0, 0, height),
            BackgroundTransparency = 1,
        }, frame)
    end

    function card:toggle(label, default, onChange, noRegister)
        local order = addRow(TOGGLE_H)
        local row = make("TextButton", {
            LayoutOrder = order,
            Size = UDim2.new(1, 0, 0, TOGGLE_H),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
        }, frame)
        make("TextLabel", {
            Size = UDim2.new(1, -50, 1, 0),
            BackgroundTransparency = 1,
            Font = Enum.Font.Gotham,
            Text = label,
            TextColor3 = Theme.Label,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)

        local trackFrame = make("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(38, 20),
            BorderSizePixel = 0,
        }, row)
        corner(trackFrame, 10)
        local trackStroke = stroke(trackFrame, Theme.Stroke, 1, 0)
        local knob = make("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Size = UDim2.fromOffset(14, 14),
            BorderSizePixel = 0,
        }, trackFrame)
        corner(knob, 7)

        local value = default and true or false
        local function render(animate)
            local props = {
                track = { BackgroundColor3 = value and Theme.Text or Theme.Panel3 },
                knob = {
                    Position = value and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
                    BackgroundColor3 = value and Theme.Black or Theme.Muted,
                },
            }
            if animate then
                tween(trackFrame, 0.13, props.track)
                tween(knob, 0.13, props.knob)
            else
                for k, v in pairs(props.track) do trackFrame[k] = v end
                for k, v in pairs(props.knob) do knob[k] = v end
            end
            trackStroke.Transparency = value and 1 or 0
        end
        render(false)

        track(row.MouseEnter:Connect(function()
            tween(row, 0.1, { BackgroundColor3 = Theme.Panel2 })
        end))
        track(row.MouseLeave:Connect(function()
            tween(row, 0.1, { BackgroundTransparency = 1 })
        end))

        local function setValue(newValue)
            value = newValue and true or false
            render(true)
            fireCallback(label, value)
            if onChange then onChange(value) end
        end

        track(row.MouseButton1Click:Connect(function()
            setValue(not value)
        end))
        record.SearchText ..= " " .. string.lower(label)
        if not noRegister then
            table.insert(controls, {
                Key = title .. "/" .. label,
                Default = default and true or false,
                Get = function() return value end,
                Set = setValue,
            })
        end
        return {
            Row = row,
            Refresh = function(newValue)
                value = newValue and true or false
                render(true)
            end,
            Get = function() return value end,
        }
    end

    function card:slider(label, minValue, maxValue, default, onChange)
        local order = addRow(SLIDER_H)
        local holderFrame = make("Frame", {
            LayoutOrder = order,
            Size = UDim2.new(1, 0, 0, SLIDER_H),
            BackgroundTransparency = 1,
        }, frame)
        make("TextLabel", {
            Size = UDim2.new(1, -50, 0, 14),
            BackgroundTransparency = 1,
            Font = Enum.Font.Gotham,
            Text = label,
            TextColor3 = Theme.Label,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, holderFrame)

        local valueLabel = make("TextLabel", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, 0, 0, 0),
            Size = UDim2.fromOffset(48, 14),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold,
            Text = tostring(default),
            TextColor3 = Theme.Text,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Right,
        }, holderFrame)

        local hit = make("TextButton", {
            Position = UDim2.fromOffset(0, 19),
            Size = UDim2.new(1, 0, 0, 16),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
        }, holderFrame)
        local bar = make("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.new(1, 0, 0, 6),
            BackgroundColor3 = Theme.Panel3,
            BorderSizePixel = 0,
        }, hit)
        corner(bar, 4)

        local alpha = math.clamp((default - minValue) / (maxValue - minValue), 0, 1)
        local fill = make("Frame", {
            Size = UDim2.new(alpha, 0, 1, 0),
            BackgroundColor3 = Theme.Text,
            BorderSizePixel = 0,
        }, bar)
        corner(fill, 4)
        local knob = make("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(alpha, 0, 0.5, 0),
            Size = UDim2.fromOffset(16, 16),
            BackgroundColor3 = Theme.Text,
            BorderSizePixel = 0,
            ZIndex = 3,
        }, bar)
        corner(knob, 8)

        local current = default
        local dragging = false
        local lockedScroll = {}
        local function setScrollLock(lock)
            if lock then
                local node = hit.Parent
                while node do
                    if node:IsA("ScrollingFrame") and node.ScrollingEnabled then
                        table.insert(lockedScroll, node)
                        node.ScrollingEnabled = false
                    end
                    node = node.Parent
                end
            else
                for _, sf in ipairs(lockedScroll) do
                    pcall(function() sf.ScrollingEnabled = true end)
                end
                table.clear(lockedScroll)
            end
        end
        local function setValue(newValue)
            newValue = math.clamp(math.floor(newValue + 0.5), minValue, maxValue)
            current = newValue
            local a = (newValue - minValue) / (maxValue - minValue)
            fill.Size = UDim2.new(a, 0, 1, 0)
            knob.Position = UDim2.new(a, 0, 0.5, 0)
            valueLabel.Text = tostring(newValue)
            fireCallback(label, newValue)
            if onChange then onChange(newValue) end
        end
        local function setFromX(x)
            local width = math.max(hit.AbsoluteSize.X, 1)
            local a = math.clamp((x - hit.AbsolutePosition.X) / width, 0, 1)
            setValue(minValue + (maxValue - minValue) * a)
        end

        local pending, pendingInput, pendingStart = false, nil, nil
        local dragInput = nil
        local ownerToken = {}
        local function claim()
            if KinonActiveSlider and KinonActiveSlider ~= ownerToken then return false end
            KinonActiveSlider = ownerToken
            return true
        end
        local function release()
            if KinonActiveSlider == ownerToken then KinonActiveSlider = nil end
            dragging = false
            pending = false
            dragInput = nil
            pendingInput = nil
            setScrollLock(false)
        end
        ownerToken.release = release
        ownerToken.getState = function() return dragging, dragInput, pending, pendingInput end
        track(hit.InputBegan:Connect(function(input)
            if KinonActiveSlider then return end
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                if not claim() then return end
                dragging = true
                dragInput = input
                setScrollLock(true)
                setFromX(input.Position.X)
            elseif input.UserInputType == Enum.UserInputType.Touch then
                pending = true
                pendingInput = input
                pendingStart = Vector2.new(input.Position.X, input.Position.Y)
            end
        end))
        track(UserInputService.InputChanged:Connect(function(input)
            if dragging then
                local isMouse = dragInput and dragInput.UserInputType == Enum.UserInputType.MouseButton1
                if (isMouse and input.UserInputType == Enum.UserInputType.MouseMovement) or input == dragInput then
                    setFromX(input.Position.X)
                end
            elseif pending and input == pendingInput then
                local dx = math.abs(input.Position.X - pendingStart.X)
                local dy = math.abs(input.Position.Y - pendingStart.Y)
                if dx >= 6 and dx > dy * 1.2 then
                    if claim() then
                        pending = false
                        dragging = true
                        dragInput = input
                        setScrollLock(true)
                        setFromX(input.Position.X)
                    else
                        pending = false
                        pendingInput = nil
                    end
                elseif dy >= 6 then
                    pending = false
                    pendingInput = nil
                end
            end
        end))
        track(UserInputService.InputEnded:Connect(function(input)
            if input == dragInput or input == pendingInput
                or (input.UserInputType == Enum.UserInputType.MouseButton1 and dragInput and dragInput.UserInputType == Enum.UserInputType.MouseButton1) then
                release()
            end
        end))
        record.SearchText ..= " " .. string.lower(label)
        table.insert(controls, {
            Key = title .. "/" .. label,
            Default = default,
            Get = function() return current end,
            Set = setValue,
        })
    end

    track(frame.MouseEnter:Connect(function()
        tween(frame, 0.15, { BackgroundColor3 = Theme.Panel2 })
        tween(frame:FindFirstChildWhichIsA("UIStroke"), 0.15, { Color = Theme.StrokeLight, Transparency = 0.2 })
    end))
    track(frame.MouseLeave:Connect(function()
        tween(frame, 0.15, { BackgroundColor3 = Theme.Panel })
        tween(frame:FindFirstChildWhichIsA("UIStroke"), 0.15, { Color = Theme.Stroke, Transparency = 0.35 })
    end))

    return card
end

local executedAt = os.clock()
local function formatClock(seconds)
    seconds = math.max(0, math.floor(seconds))
    return string.format("%02d:%02d:%02d", math.floor(seconds / 3600), math.floor(seconds / 60) % 60, seconds % 60)
end

local profile = createCard("PROFILE", "user", "DASH")
do
    local row = profile:row(56)
    local avatar = make("Frame", {
        Size = UDim2.fromOffset(56, 56),
        BackgroundColor3 = Theme.Panel3,
        BorderSizePixel = 0,
    }, row)
    corner(avatar, 14)
    stroke(avatar, Theme.StrokeLight, 1, 0.3)
    local picture = make("ImageLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ScaleType = Enum.ScaleType.Crop,
        Image = string.format("rbxthumb://type=AvatarBust&id=%d&w=420&h=420", LocalPlayer.UserId),
    }, avatar)
    corner(picture, 14)
    make("TextLabel", {
        Position = UDim2.fromOffset(68, 8),
        Size = UDim2.new(1, -68, 0, 20),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        Text = LocalPlayer.DisplayName,
        TextColor3 = Theme.Text,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, row)
    make("TextLabel", {
        Position = UDim2.fromOffset(68, 30),
        Size = UDim2.new(1, -68, 0, 14),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = "@" .. LocalPlayer.Name,
        TextColor3 = Theme.Muted,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, row)
end
profile:info("User ID", tostring(LocalPlayer.UserId))
profile:info("Account Age", LocalPlayer.AccountAge .. " days")
profile:info("Membership", LocalPlayer.MembershipType == Enum.MembershipType.Premium and "Premium" or "Free")

local perf = createCard("SESSION", "timer", "DASH")
local setUptime = perf:info("Running", "00:00:00")
local setFps = perf:info("FPS", "--")
local setPing = perf:info("Ping", "-- ms")

local env = createCard("ENVIRONMENT", "monitor", "DASH")
env:info("Executor", getExecutorName())
env:info("Device", getDeviceName())

local devCard = createCard("OWNER ACCOUNT", "user", "DASH")
devCard:note("TikTok: @gras.frasa", 18)("TikTok: @gras.frasa", Theme.Text)
do
    local setOwnerStatus = devCard:note("Tap to copy the link", 18)
    devCard:button("Copy TikTok Link", function()
        if type(setclipboard) == "function" and pcall(setclipboard, "https://www.tiktok.com/@gras.frasa") then
            setOwnerStatus("Link copied")
        else
            setOwnerStatus("Clipboard not supported")
        end
    end)
end

do
    local TeleportService = game:GetService("TeleportService")
    local MarketplaceService = game:GetService("MarketplaceService")
    local HttpService = game:GetService("HttpService")
    local PlayersService = game:GetService("Players")
    local hasClip = type(setclipboard) == "function"

    local server = createCard("SERVER", "server", "DASH")
    local setGame = server:info("Game", "...")
    local setPlace = server:info("Place ID", tostring(game.PlaceId))
    local setJob = server:info("Server ID", game.JobId ~= "" and game.JobId or "Studio")
    local setCount = server:info("Players", "--")
    local setAge = server:info("Server Age", "--")
    local setStatus = server:note("Ready", 18)

    task.spawn(function()
        local ok, infoData = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
        if ok and type(infoData) == "table" and infoData.Name then setGame(infoData.Name) end
    end)

    local function copy(text, label)
        if hasClip then
            local ok = pcall(setclipboard, text)
            setStatus(ok and (label .. " copied") or "Copy failed")
        else
            setStatus("Clipboard not supported")
        end
    end

    server:buttons({
        { "Copy Place ID", function() copy(tostring(game.PlaceId), "Place ID") end },
        { "Copy Server ID", function() copy(game.JobId, "Server ID") end },
    })
    server:button("Copy Join Script", function()
        copy(string.format('game:GetService("TeleportService"):TeleportToPlaceInstance(%d, "%s", game.Players.LocalPlayer)', game.PlaceId, game.JobId), "Join script")
    end)

    server:section("JOIN SERVER")
    local getJobInput, setJobInput = server:textbox("Paste server ID", "")
    local function teleportTo(jobId)
        local ok, err = pcall(function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, jobId, LocalPlayer)
        end)
        setStatus(ok and "Teleporting..." or ("Failed: " .. tostring(err)))
    end
    server:button("Join Server", function()
        local raw = tostring(getJobInput() or "")
        local id = raw:match("(%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x)")
        if not id then
            setStatus("Invalid server ID")
            return
        end
        if id == game.JobId then
            setStatus("Already in this server")
            return
        end
        teleportTo(id)
    end)
    server:buttons({
        { "Rejoin", function()
            setStatus("Rejoining...")
            local ok, err = pcall(function()
                if #PlayersService:GetPlayers() <= 1 then
                    LocalPlayer:Kick("\nRejoining...")
                    task.wait()
                    TeleportService:Teleport(game.PlaceId, LocalPlayer)
                else
                    TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
                end
            end)
            if not ok then setStatus("Failed: " .. tostring(err)) end
        end },
        { "Server Hop", function()
            setStatus("Searching server...")
            task.spawn(function()
                local ok, result = pcall(function()
                    local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId)
                    return HttpService:JSONDecode(game:HttpGet(url))
                end)
                if not ok or type(result) ~= "table" or type(result.data) ~= "table" then
                    setStatus("Server list unavailable")
                    return
                end
                local pool = {}
                for _, s in ipairs(result.data) do
                    if s.id ~= game.JobId and tonumber(s.playing) and tonumber(s.maxPlayers) and s.playing < s.maxPlayers then
                        pool[#pool + 1] = s.id
                    end
                end
                if #pool == 0 then
                    setStatus("No other server found")
                    return
                end
                teleportTo(pool[math.random(1, #pool)])
            end)
        end },
    })

    local acc = 0
    track(RunService.Heartbeat:Connect(function(dt)
        acc += dt
        if acc < 1 then return end
        acc = 0
        setCount(string.format("%d / %d", #PlayersService:GetPlayers(), PlayersService.MaxPlayers))
        local okAge, age = pcall(function() return workspace.DistributedGameTime end)
        if okAge and age then setAge(formatClock(age)) end
    end))
end

if buildFeatures then
    local featureApi = {
        createCard = createCard,
        Theme = Theme,
        registerControl = function(key, default, getter, setter)
            table.insert(controls, { Key = key, Default = default, Get = getter, Set = setter })
        end,
    }
    local ok, err = xpcall(buildFeatures, function(e) return debug.traceback(tostring(e)) end, featureApi)
    if not ok then warn("Kinon features error: " .. tostring(err)) end
end

local showFpsCounter, showPingCounter, statsLocked = true, true, false
local applyStatsVisibility, applyStatsLockVisual
local statsFpsToggleHandle, statsPingToggleHandle, statsLockToggleHandle

local interface = createCard("INTERFACE", "sliders-horizontal", "UI")
interface:slider("UI Scale (%)", 40, 100, 100, function(value)
    userScale = value / 100
    updateScale()
end)
interface:toggle("Lock Position", false, function(value)
    lockPosition = value
end)
statsFpsToggleHandle = interface:toggle("Show FPS Counter", true, function(value)
    showFpsCounter = value
    if applyStatsVisibility then applyStatsVisibility() end
end)
statsPingToggleHandle = interface:toggle("Show Ping Counter", true, function(value)
    showPingCounter = value
    if applyStatsVisibility then applyStatsVisibility() end
end)
statsLockToggleHandle = interface:toggle("Lock FPS Counter", false, function(value)
    statsLocked = value
    if applyStatsLockVisual then applyStatsLockVisual() end
end)

local runAutoload
do
    local configDir = "KinonHub/configs"
    local exportDir = "KinonHub/export"
    local autoloadFile = "KinonHub/autoload.txt"
    local hasFs = type(writefile) == "function" and type(readfile) == "function"
        and type(isfile) == "function" and type(isfolder) == "function"
        and type(makefolder) == "function" and type(listfiles) == "function"
    local hasClipboard = type(setclipboard) == "function"
    local memoryStore = _G.KinonHubConfigStore or {}
    _G.KinonHubConfigStore = memoryStore

    if hasFs then
        pcall(function()
            for _, folder in ipairs({ "KinonHub", configDir, exportDir }) do
                if not isfolder(folder) then makefolder(folder) end
            end
        end)
    end

    local CODE_PREFIX = "KINON1"
    local MAX_CODE_LENGTH = 12000

    local getName, setName, configList, getCode, setCode, getPaste, getFile
    local setAutoInfo, statusProfile, statusTools

    local function good(setter, text)
        if setter then setter(text, Theme.Success) end
    end
    local function bad(setter, text)
        if setter then setter("! " .. text, Theme.Warning) end
    end

    local function trim(text)
        return (tostring(text or ""):match("^%s*(.-)%s*$"))
    end

    local function cleanName(text)
        local name = tostring(text or "")
        name = name:gsub("[^%w_%- ]", "")
        name = name:gsub("^%s+", "")
        name = name:gsub("%s+$", "")
        if name == "" then name = "default" end
        return string.sub(name, 1, 24)
    end

    local function configPath(name)
        return configDir .. "/" .. name .. ".json"
    end

    local function buildPayload(values)
        return HttpService:JSONEncode({
            version = 1,
            time = os.date("%d/%m %H:%M"),
            values = values,
        })
    end

    local function collectValues()
        local values = {}
        for _, control in ipairs(controls) do
            values[control.Key] = control.Get()
        end
        return values
    end

    local function isMaster(control)
        return string.sub(control.Key, -8) == "/Enabled"
    end

    local function trySet(control, value)
        local ok = nil
        task.spawn(function()
            ok = pcall(control.Set, value)
        end)
        return ok ~= false
    end

    local function applyOrdered(items)
        local count = 0
        for pass = 1, 2 do
            for _, item in ipairs(items) do
                if isMaster(item.control) == (pass == 2) then
                    if trySet(item.control, item.value) then count += 1 end
                end
            end
        end
        return count
    end

    local function applyValues(values)
        local items = {}
        for _, control in ipairs(controls) do
            local value = values[control.Key]
            local okGet, current = pcall(control.Get)
            if value ~= nil and okGet and type(value) == type(current) then
                items[#items + 1] = { control = control, value = value }
            end
        end
        return applyOrdered(items)
    end

    local function readRaw(name)
        if hasFs then
            local path = configPath(name)
            local ok, exists = pcall(isfile, path)
            if ok and exists then
                local okRead, content = pcall(readfile, path)
                if okRead then return content end
            end
            return nil
        end
        return memoryStore[name]
    end

    local function writeRaw(name, raw)
        if hasFs then
            local ok, err = pcall(writefile, configPath(name), raw)
            if not ok then return false, tostring(err) end
            return true
        end
        memoryStore[name] = raw
        return true
    end

    local function removeRaw(name)
        if hasFs then
            if type(delfile) ~= "function" then return false end
            return (pcall(delfile, configPath(name)))
        end
        memoryStore[name] = nil
        return true
    end

    local function readData(name)
        local raw = readRaw(name)
        if not raw then return nil end
        local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
        if ok and type(data) == "table" and type(data.values) == "table" then
            return data
        end
        return nil
    end

    local function listConfigs()
        local names = {}
        if hasFs then
            local ok, files = pcall(listfiles, configDir)
            if ok and type(files) == "table" then
                for _, path in ipairs(files) do
                    local name = tostring(path):match("([^/\\]+)%.json$")
                    if name then table.insert(names, name) end
                end
            end
        else
            for name in pairs(memoryStore) do
                if string.sub(name, 1, 2) ~= "__" then table.insert(names, name) end
            end
        end
        table.sort(names)
        return names
    end

    local function readAutoload()
        local name
        if hasFs then
            local ok, exists = pcall(isfile, autoloadFile)
            if ok and exists then
                local okRead, content = pcall(readfile, autoloadFile)
                if okRead then name = content end
            end
        else
            name = memoryStore.__autoload
        end
        if type(name) ~= "string" or trim(name) == "" then return nil end
        return cleanName(name)
    end

    local function writeAutoload(name)
        if hasFs then
            if name then
                pcall(writefile, autoloadFile, name)
            elseif type(delfile) == "function" then
                pcall(delfile, autoloadFile)
            else
                pcall(writefile, autoloadFile, "")
            end
        else
            memoryStore.__autoload = name
        end
    end

    local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
    local B64Index = {}
    for index = 1, #B64 do
        B64Index[string.sub(B64, index, index)] = index - 1
    end

    local function b64encode(data)
        local out = {}
        for i = 1, #data, 3 do
            local a, b, c = string.byte(data, i, i + 2)
            local n = a * 65536 + (b or 0) * 256 + (c or 0)
            local i1, i2, i3, i4 = n // 262144 % 64, n // 4096 % 64, n // 64 % 64, n % 64
            out[#out + 1] = string.sub(B64, i1 + 1, i1 + 1) .. string.sub(B64, i2 + 1, i2 + 1)
            if b then out[#out + 1] = string.sub(B64, i3 + 1, i3 + 1) end
            if c then out[#out + 1] = string.sub(B64, i4 + 1, i4 + 1) end
        end
        return table.concat(out)
    end

    local function b64decode(text)
        if #text % 4 == 1 then return nil end
        local out = {}
        for i = 1, #text, 4 do
            local chunk = string.sub(text, i, i + 3)
            local values = {}
            for k = 1, #chunk do
                local v = B64Index[string.sub(chunk, k, k)]
                if v == nil then return nil end
                values[k] = v
            end
            local n = values[1] * 262144 + values[2] * 4096 + (values[3] or 0) * 64 + (values[4] or 0)
            out[#out + 1] = string.char(n // 65536 % 256)
            if #chunk >= 3 then out[#out + 1] = string.char(n // 256 % 256) end
            if #chunk == 4 then out[#out + 1] = string.char(n % 256) end
        end
        return table.concat(out)
    end

    local function checksum(text)
        local sum = 7
        for i = 1, #text do
            sum = (sum * 31 + string.byte(text, i)) % 65521
        end
        return string.format("%04x", sum)
    end

    local function isShared(control)
        return string.sub(control.Key, 1, 10) ~= "INTERFACE/"
    end

    local function createShareCode(shareName)
        local changed, count = {}, 0
        for _, control in ipairs(controls) do
            if isShared(control) then
                local value = control.Get()
                if value ~= control.Default then
                    changed[control.Key] = value
                    count += 1
                end
            end
        end
        local payload = b64encode(HttpService:JSONEncode({ v = 1, d = changed, n = shareName }))
        return CODE_PREFIX .. "." .. payload .. "." .. checksum(payload), count
    end

    local function readShareCode(text)
        text = tostring(text or ""):gsub("%s+", "")
        if text == "" then return nil, "Paste a share code first" end
        if #text > MAX_CODE_LENGTH then return nil, "That code is too long" end
        local prefix, payload, check = text:match("^(%w+)%.([%w_%-]+)%.(%x%x%x%x)$")
        if prefix ~= CODE_PREFIX then return nil, "That is not a Kinon share code" end
        if checksum(payload) ~= string.lower(check) then
            return nil, "The code is damaged, copy it again"
        end
        local json = b64decode(payload)
        if not json then return nil, "The code could not be read" end
        local ok, data = pcall(HttpService.JSONDecode, HttpService, json)
        if not ok or type(data) ~= "table" or data.v ~= 1 or type(data.d) ~= "table" then
            return nil, "The code could not be read"
        end
        return data.d, data.n
    end

    local function applyShareCode(changed)
        local items, count = {}, 0
        for _, control in ipairs(controls) do
            if isShared(control) then
                local value = changed[control.Key]
                if value ~= nil and type(value) == type(control.Default) then
                    count += 1
                else
                    value = control.Default
                end
                items[#items + 1] = { control = control, value = value }
            end
        end
        applyOrdered(items)
        return count
    end

    local function savedLine(name)
        local data = readData(name)
        if data then
            return string.format("'%s' | Saved %s", name, tostring(data.time or "--")), Theme.Muted
        end
        return string.format("'%s' | Not saved yet", name), Theme.Muted
    end

    local function currentName(setter)
        local typed = trim(getName())
        if typed == "" then
            bad(setter, "Type a config name first")
            return nil
        end
        local name = cleanName(typed)
        setName(name)
        return name
    end

    local function refreshList()
        configList.setItems(listConfigs())
        local typed = trim(getName())
        if typed ~= "" then configList.select(cleanName(typed)) end
        if setAutoInfo then setAutoInfo(readAutoload() or "off") end
    end

    local function doSave()
        local name = currentName(statusProfile)
        if not name then return end
        local ok, err = writeRaw(name, buildPayload(collectValues()))
        if ok then
            good(statusProfile, string.format("Saved '%s' at %s", name, os.date("%H:%M")))
        else
            bad(statusProfile, "Save failed: " .. tostring(err))
        end
        refreshList()
    end

    local function doLoad()
        local name = currentName(statusProfile)
        if not name then return end
        local data = readData(name)
        if not data then
            bad(statusProfile, string.format("Config '%s' was not found", name))
            return
        end
        configList.select(name)
        good(statusProfile, string.format("Loaded '%s' (%d settings)", name, applyValues(data.values)))
    end

    local function doDelete()
        local name = currentName(statusProfile)
        if not name then return end
        if not readRaw(name) then
            bad(statusProfile, string.format("Config '%s' was not found", name))
            return
        end
        if removeRaw(name) then
            if readAutoload() == name then writeAutoload(nil) end
            good(statusProfile, string.format("Deleted '%s'", name))
        else
            bad(statusProfile, "This executor cannot delete files")
        end
        refreshList()
    end

    local function doCreateCode()
        local typed = trim(getName())
        local code, count = createShareCode(typed ~= "" and cleanName(typed) or nil)
        setCode(code)
        local copied = hasClipboard and pcall(setclipboard, code)
        local summary = count == 1 and "1 changed setting" or (count .. " changed settings")
        if copied then
            good(statusProfile, "Code created (" .. summary .. ") and copied")
        else
            good(statusProfile, "Code created (" .. summary .. "). Copy it from the box")
        end
    end

    local function doLoadCode()
        local text = trim(getPaste())
        if text == "" and type(getclipboard) == "function" then
            local okClip, clip = pcall(getclipboard)
            if okClip and type(clip) == "string" then text = trim(clip) end
        end
        local changed, extra = readShareCode(text)
        if not changed then
            bad(statusTools, extra)
            return
        end
        local count = applyShareCode(changed)
        local label = type(extra) == "string" and extra ~= "" and ("'" .. extra .. "' ") or ""
        good(statusTools, string.format("Code %sloaded (%d settings). Save it in a slot to keep it", label, count))
    end

    local function doImport()
        local path = trim(getFile())
        if path == "" then
            bad(statusTools, "Type the file name to import first")
            return
        end
        if not hasFs then
            bad(statusTools, "This executor has no file access")
            return
        end
        local raw
        for _, candidate in ipairs({ path, path .. ".json", exportDir .. "/" .. path, exportDir .. "/" .. path .. ".json" }) do
            local ok, exists = pcall(isfile, candidate)
            if ok and exists then
                local okRead, content = pcall(readfile, candidate)
                if okRead then
                    raw = content
                    break
                end
            end
        end
        if not raw then
            bad(statusTools, string.format("File '%s' was not found", path))
            return
        end
        local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
        if not ok or type(data) ~= "table" or type(data.values) ~= "table" then
            bad(statusTools, "That file is not a valid Kinon config")
            return
        end
        local base = (path:match("([^/\\]+)$") or path):gsub("%.json$", "")
        local typed = trim(getName())
        local name = typed ~= "" and cleanName(typed) or cleanName(base)
        local saved, err = writeRaw(name, buildPayload(data.values))
        if not saved then
            bad(statusTools, "Import failed: " .. tostring(err))
            return
        end
        setName(name)
        refreshList()
        good(statusTools, string.format("Imported as '%s'. Press Load to use it", name))
    end

    local function doExport()
        local name = currentName(statusTools)
        if not name then return end
        local raw = readRaw(name)
        if not raw then
            bad(statusTools, string.format("Save '%s' first, then export it", name))
            return
        end
        local copied = hasClipboard and pcall(setclipboard, raw)
        if not hasFs then
            if copied then
                good(statusTools, "No file access: config copied to the clipboard")
            else
                bad(statusTools, "This executor has no file access or clipboard")
            end
            return
        end
        local file = trim(getFile())
        if file == "" then file = exportDir .. "/" .. name .. ".json" end
        if not string.lower(file):match("%.json$") then file = file .. ".json" end
        local ok, err = pcall(writefile, file, raw)
        if ok then
            good(statusTools, "Exported to " .. file)
        else
            bad(statusTools, "Export failed: " .. tostring(err))
        end
    end

    local function doSetAutoload()
        local name = currentName(statusTools)
        if not name then return end
        if not readRaw(name) then
            bad(statusTools, string.format("Save '%s' first, then set it as Auto-Load", name))
            return
        end
        writeAutoload(name)
        refreshList()
        good(statusTools, string.format("Auto-Load is now '%s'", name))
    end

    local function doClearAutoload()
        writeAutoload(nil)
        refreshList()
        good(statusTools, "Auto-Load is off")
    end

    local function doReset()
        local count = 0
        for _, control in ipairs(controls) do
            if pcall(control.Set, control.Default) then count += 1 end
        end
        good(statusTools, string.format("Reset %d settings to default", count))
    end

    local autoSaveFile = "KinonHub/autosave.txt"
    local autoSaveOn = false
    local autoSaveLast = nil
    local autoSaveStarted = false

    local function readAutoSaveFlag()
        if hasFs then
            local ok, exists = pcall(isfile, autoSaveFile)
            if ok and exists then
                local okRead, content = pcall(readfile, autoSaveFile)
                return okRead and trim(content) == "1"
            end
            return false
        end
        return memoryStore.__autosave == true
    end

    local function writeAutoSaveFlag(on)
        if hasFs then
            pcall(writefile, autoSaveFile, on and "1" or "0")
        else
            memoryStore.__autosave = on and true or false
        end
    end

    local function autoSaveTarget()
        return readAutoload() or "autosave"
    end

    local function autoSaveTick()
        if not autoSaveOn or unloaded then return end
        local values = collectValues()
        local snap = HttpService:JSONEncode(values)
        if snap == autoSaveLast then return end
        local name = autoSaveTarget()
        local ok, err = writeRaw(name, buildPayload(values))
        if ok then
            autoSaveLast = snap
            good(statusTools, string.format("Auto-saved '%s' at %s", name, os.date("%H:%M:%S")))
        else
            bad(statusTools, "Auto-save failed: " .. tostring(err))
        end
    end

    local function startAutoSaveLoop()
        if autoSaveStarted then return end
        autoSaveStarted = true
        task.spawn(function()
            task.wait(5)
            autoSaveLast = HttpService:JSONEncode(collectValues())
            while not unloaded do
                task.wait(3)
                pcall(autoSaveTick)
            end
        end)
    end

    local function doAutoSaveOn()
        autoSaveOn = true
        writeAutoSaveFlag(true)
        if not readAutoload() then writeAutoload("autosave") end
        autoSaveLast = nil
        startAutoSaveLoop()
        good(statusTools, "Auto-Save ON -> '" .. autoSaveTarget() .. "'")
        refreshList()
    end

    local function doAutoSaveOff()
        autoSaveOn = false
        writeAutoSaveFlag(false)
        good(statusTools, "Auto-Save OFF")
    end

    local configCard = createCard("CONFIG", "save", "UI")
    getName, setName = configCard:textbox("Type a config name", "")
    configList = configCard:list(88, function(name)
        setName(name)
        statusProfile(savedLine(name))
    end)
    statusProfile = configCard:note("Only saved configs are listed", 24)
    configCard:buttons({ { "Save", doSave }, { "Load", doLoad }, { "Delete", doDelete } })
    configCard:section("SHARE")
    configCard:button("Create Code", doCreateCode)
    getCode, setCode = configCard:textbox("Your share code appears here", "")

    local toolsCard = createCard("CONFIG TOOLS", "folder", "UI")
    toolsCard:section("LOAD CODE")
    getPaste = toolsCard:textbox("Paste a share code here", "")
    toolsCard:button("Load Code", doLoadCode)
    toolsCard:section("FILES")
    getFile = toolsCard:textbox("File name, e.g. mycfg.json", "")
    toolsCard:buttons({ { "Import File", doImport }, { "Export File", doExport } })
    toolsCard:note("Import saves into the name typed in CONFIG. Export and Auto-Load use it too.", 24)
    toolsCard:section("AUTO-LOAD")
    setAutoInfo = toolsCard:info("Auto-Load", "off")
    toolsCard:buttons({ { "Set Auto-Load", doSetAutoload }, { "Auto-Load Off", doClearAutoload } })
    toolsCard:section("AUTO-SAVE")
    toolsCard:button("Toggle Auto-Save", function()
        if autoSaveOn then doAutoSaveOff() else doAutoSaveOn() end
    end)
    toolsCard:note("Auto-Save menulis otomatis ke config Auto-Load setiap ada perubahan (cek tiap 3 detik).", 24)
    toolsCard:section("RESET")
    toolsCard:button("Reset to Default", doReset)
    statusTools = toolsCard:note("Ready", 24)
    refreshList()

    autoSaveOn = readAutoSaveFlag()
    if autoSaveOn then startAutoSaveLoop() end

    runAutoload = function()
        local name = readAutoload()
        if not name then return end
        local data = readData(name)
        if data then
            setName(name)
            configList.select(name)
            good(statusProfile, string.format("Auto loaded '%s' (%d settings)", name, applyValues(data.values)))
        end
    end
end

track(Search:GetPropertyChangedSignal("Text"):Connect(function()
    searchText = string.lower(Search.Text)
    relayout()
end))

local Footer = make("Frame", {
    Name = "Footer",
    Position = UDim2.new(0, 0, 1, -Footer_H),
    Size = UDim2.new(1, 0, 0, Footer_H),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
}, Main)
corner(Footer, 14)
make("Frame", {
    Size = UDim2.new(1, 0, 0, 14),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
}, Footer)
make("Frame", {
    Position = UDim2.new(0, 0, 0, 0),
    Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = Theme.Stroke,
    BackgroundTransparency = 0.45,
    BorderSizePixel = 0,
}, Footer)

make("TextLabel", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.new(1, -90, 1, 0),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "KINON HUB | VIOLENCE DISTRICK",
    TextColor3 = Theme.Muted,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Center,
}, Footer)

do
    local MIN_W, MIN_H = 460, 320
    local MAX_W, MAX_H = 1100, 760

    local handle = make("TextButton", {
        Name = "ResizeHandle",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, 0, 1, 0),
        Size = UDim2.fromOffset(32, 32),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 30,
    }, Main)

    local dots = { {20, 20}, {20, 13}, {13, 20}, {20, 6}, {13, 13}, {6, 20} }
    local dotList = {}
    for _, d in ipairs(dots) do
        local dot = make("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(d[1], d[2]),
            Size = UDim2.fromOffset(3, 3),
            BackgroundColor3 = Theme.Dim,
            BorderSizePixel = 0,
            ZIndex = 31,
        }, handle)
        corner(dot, 2)
        table.insert(dotList, dot)
    end
    track(handle.MouseEnter:Connect(function()
        for _, dot in ipairs(dotList) do tween(dot, 0.1, { BackgroundColor3 = Theme.Text }) end
    end))
    track(handle.MouseLeave:Connect(function()
        for _, dot in ipairs(dotList) do tween(dot, 0.1, { BackgroundColor3 = Theme.Dim }) end
    end))

    local resizing = false
    local startPointer, startW, startH, startPos

    track(handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            resizing = true
            startPointer = input.Position
            startW, startH = Main.Size.X.Offset, Main.Size.Y.Offset
            startPos = Main.Position
        end
    end))

    track(UserInputService.InputChanged:Connect(function(input)
        if not resizing then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        local scale = math.max(UIScale.Scale, 0.05)
        local limitW, limitH = MAX_W, MAX_H
        local camera = workspace.CurrentCamera
        if camera then
            limitW = math.min(limitW, camera.ViewportSize.X * 0.98 / scale)
            limitH = math.min(limitH, camera.ViewportSize.Y * 0.98 / scale)
        end
        local newW = math.clamp(startW + (input.Position.X - startPointer.X) / scale, MIN_W, math.max(MIN_W, limitW))
        local newH = math.clamp(startH + (input.Position.Y - startPointer.Y) / scale, MIN_H, math.max(MIN_H, limitH))
        Main.Size = UDim2.fromOffset(newW, newH)

        Main.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + (newW - startW) * scale / 2,
            startPos.Y.Scale, startPos.Y.Offset + (newH - startH) * scale / 2
        )
    end))

    track(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            resizing = false
        end
    end))
end

local StatsFpsLabel, StatsPingLabel

do
    local frames = 0
    local lastUpdate = os.clock()
    track(RunService.RenderStepped:Connect(function()
        frames += 1
        local now = os.clock()
        local elapsed = now - lastUpdate
        if elapsed < 0.5 then return end

        local fps = math.floor(frames / elapsed + 0.5)
        frames, lastUpdate = 0, now
        setFps(tostring(fps))
        setUptime(formatClock(now - executedAt))
        if StatsFpsLabel then StatsFpsLabel.Text = fps .. " FPS" end

        local ping
        pcall(function()
            ping = math.floor(StatsService.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
        end)
        if not ping then
            pcall(function() ping = math.floor(LocalPlayer:GetNetworkPing() * 1000 + 0.5) end)
        end
        setPing(ping and (ping .. " ms") or "-- ms")
        if StatsPingLabel then StatsPingLabel.Text = ping and (ping .. " ms") or "-- ms" end
    end))
end

local FloatingButton = make("TextButton", {
    Name = "FloatingButton",
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 14, 0.5, 0),
    Size = UDim2.fromOffset(46, 46),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
    Text = "",
    AutoButtonColor = false,
    Visible = true,
    ZIndex = 20,
}, ScreenGui)
corner(FloatingButton, 13)
stroke(FloatingButton, Color3.fromRGB(120, 120, 120), 1, 0.2)
icon(FloatingButton, "layout-grid", 20, Theme.Text)
do
    local floatImg = make("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, -8, 1, -8),
        BackgroundTransparency = 1,
        ScaleType = Enum.ScaleType.Fit,
        Visible = false,
        ZIndex = 22,
    }, FloatingButton)
    corner(floatImg, 10)
    applyLogo(floatImg)
end

local function setMinimized(value)
    Main.Visible = not value
    FloatingButton.Visible = true
end

track(Minimize.Activated:Connect(function() setMinimized(true) end))
track(Minimize.MouseButton1Click:Connect(function() setMinimized(true) end))

local FLOAT = 46
local floatX, floatY = 14, 200
do
    local sz = ScreenGui.AbsoluteSize
    if sz.Y > 0 then floatY = math.floor(sz.Y / 2 - FLOAT / 2) end
end
local function placeFloat()
    local sz = ScreenGui.AbsoluteSize
    floatX = math.clamp(floatX, 0, math.max(sz.X - FLOAT, 0))
    floatY = math.clamp(floatY, 0, math.max(sz.Y - FLOAT, 0))
    FloatingButton.Position = UDim2.fromOffset(floatX, floatY)
end
FloatingButton.AnchorPoint = Vector2.new(0, 0)
placeFloat()
track(ScreenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeFloat))

local floatDrag = { active = false, moved = false }
track(FloatingButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        floatDrag.active = true
        floatDrag.moved = false
        floatDrag.input = input
        floatDrag.start = Vector2.new(input.Position.X, input.Position.Y)
        floatDrag.fx, floatDrag.fy = floatX, floatY
    end
end))
track(UserInputService.InputChanged:Connect(function(input)
    if not floatDrag.active then return end
    if input.UserInputType ~= Enum.UserInputType.MouseMovement
        and input.UserInputType ~= Enum.UserInputType.Touch then return end
    if input.UserInputType == Enum.UserInputType.Touch and input ~= floatDrag.input then return end
    local delta = Vector2.new(input.Position.X, input.Position.Y) - floatDrag.start
    if not floatDrag.moved and delta.Magnitude < 8 then return end
    floatDrag.moved = true
    floatX = floatDrag.fx + delta.X
    floatY = floatDrag.fy + delta.Y
    placeFloat()
end))
track(UserInputService.InputEnded:Connect(function(input)
    if not floatDrag.active then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        local wasMoved = floatDrag.moved
        floatDrag.active = false
        floatDrag.moved = false
        if not wasMoved then setMinimized(Main.Visible) end
    end
end))
local StatsFloat = make("Frame", {
    Name = "KinonStatsFloat",
    Size = UDim2.fromOffset(118, 30),
    Position = UDim2.fromOffset(14, 150),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
    ZIndex = 20,
}, ScreenGui)
corner(StatsFloat, 9)
local statsStroke = stroke(StatsFloat, Color3.fromRGB(120, 120, 120), 1, 0.2)

StatsFpsLabel = make("TextLabel", {
    Position = UDim2.fromOffset(10, 0),
    Size = UDim2.new(0.5, -14, 1, 0),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "-- FPS",
    TextColor3 = Theme.Text,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 21,
}, StatsFloat)

StatsPingLabel = make("TextLabel", {
    Position = UDim2.new(0.5, -4, 0, 0),
    Size = UDim2.new(0.5, -18, 1, 0),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "-- ms",
    TextColor3 = Theme.Text,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 21,
}, StatsFloat)

function applyStatsVisibility()
    StatsFpsLabel.Visible = showFpsCounter
    StatsPingLabel.Visible = showPingCounter
    StatsFloat.Visible = showFpsCounter or showPingCounter
end
applyStatsVisibility()

local StatsLockBtn = make("TextButton", {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -6, 0.5, 0),
    Size = UDim2.fromOffset(20, 20),
    BackgroundTransparency = 1,
    Text = "",
    AutoButtonColor = false,
    ZIndex = 21,
}, StatsFloat)

local statsLockIcon
local function refreshStatsLockIcon()
    if statsLockIcon then statsLockIcon:Destroy() end
    statsLockIcon = icon(StatsLockBtn, statsLocked and "lock" or "lock-open", 14,
        statsLocked and Theme.Accent or Theme.Muted)
end
refreshStatsLockIcon()

local STATS_W, STATS_H = 118, 30
local statsX, statsY = 14, 150
local function placeStats()
    local sz = ScreenGui.AbsoluteSize
    statsX = math.clamp(statsX, 0, math.max(sz.X - STATS_W, 0))
    statsY = math.clamp(statsY, 0, math.max(sz.Y - STATS_H, 0))
    StatsFloat.Position = UDim2.fromOffset(statsX, statsY)
end
placeStats()
track(ScreenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeStats))

local statsDrag = { active = false, moved = false }
track(StatsFloat.InputBegan:Connect(function(input)
    if statsLocked then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        statsDrag.active = true
        statsDrag.moved = false
        statsDrag.input = input
        statsDrag.start = Vector2.new(input.Position.X, input.Position.Y)
        statsDrag.fx, statsDrag.fy = statsX, statsY
    end
end))
track(UserInputService.InputChanged:Connect(function(input)
    if not statsDrag.active then return end
    if input.UserInputType ~= Enum.UserInputType.MouseMovement
        and input.UserInputType ~= Enum.UserInputType.Touch then return end
    if input.UserInputType == Enum.UserInputType.Touch and input ~= statsDrag.input then return end
    local delta = Vector2.new(input.Position.X, input.Position.Y) - statsDrag.start
    if not statsDrag.moved and delta.Magnitude < 8 then return end
    statsDrag.moved = true
    statsX = statsDrag.fx + delta.X
    statsY = statsDrag.fy + delta.Y
    placeStats()
end))
track(UserInputService.InputEnded:Connect(function(input)
    if not statsDrag.active then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        statsDrag.active = false
        statsDrag.moved = false
    end
end))

function applyStatsLockVisual()
    refreshStatsLockIcon()
    statsStroke.Color = statsLocked and Theme.Accent or Color3.fromRGB(120, 120, 120)
end
applyStatsLockVisual()

track(StatsLockBtn.MouseButton1Click:Connect(function()
    statsLocked = not statsLocked
    applyStatsLockVisual()
    if statsLockToggleHandle then statsLockToggleHandle.Refresh(statsLocked) end
end))

local function destroyUI()
    for _, connection in ipairs(connections) do pcall(function() connection:Disconnect() end) end
    table.clear(connections)
    if ScreenGui then ScreenGui:Destroy() end
end

local confirmOverlay
local function closeConfirm()
    if confirmOverlay then
        confirmOverlay:Destroy()
        confirmOverlay = nil
    end
end

local function confirmClose()
    if type(_G.KinonHubBetaUnload) == "function" then pcall(_G.KinonHubBetaUnload) end
    destroyUI()
end

local function openConfirm()
    if confirmOverlay then return end
    local overlay = make("Frame", {
        Name = "CloseConfirm",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        Active = true,
        ZIndex = 900,
    }, ScreenGui)
    confirmOverlay = overlay
    local box = make("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(290, 132),
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
        ZIndex = 901,
    }, overlay)
    corner(box, 12)
    stroke(box, Theme.StrokeLight, 1, 0.2)
    make("TextLabel", {
        Position = UDim2.fromOffset(16, 12),
        Size = UDim2.new(1, -32, 0, 20),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        Text = "Close Kinon Hub?",
        TextColor3 = Theme.Text,
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 902,
    }, box)
    make("TextLabel", {
        Position = UDim2.fromOffset(16, 36),
        Size = UDim2.new(1, -32, 0, 36),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = "Are you sure you want to close this UI?",
        TextColor3 = Theme.Muted,
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        ZIndex = 902,
    }, box)
    local function button(text, x, color, textColor, handler)
        local b = make("TextButton", {
            Position = UDim2.new(x, x == 0 and 16 or 4, 1, -46),
            Size = UDim2.new(0.5, -20, 0, 32),
            BackgroundColor3 = color,
            BorderSizePixel = 0,
            AutoButtonColor = true,
            Font = Enum.Font.GothamBold,
            Text = text,
            TextColor3 = textColor,
            TextSize = 13,
            ZIndex = 902,
        }, box)
        corner(b, 8)
        b.Activated:Connect(handler)
        return b
    end
    button("Close", 0, Theme.Panel3, Theme.Text, closeConfirm)
    button("Continue", 0.5, Theme.Text, Theme.Black, function()
        closeConfirm()
        confirmClose()
    end)
end

track(Close.MouseButton1Click:Connect(openConfirm))

local dragging = false
local dragInput, dragStart, startPosition

track(Header.InputBegan:Connect(function(input)
    if lockPosition then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = Main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end))

track(Header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end))

track(UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        Main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end))

runAutoload()
selectPage(Pages[1])
return ScreenGui, destroyUI

end

State.ParryV2 = { Enabled = false }
local EdgeMods = (function()
	local controlState = {}
	local player = LP
	local trackConnection = track
	local GuiService = game:GetService("GuiService")
	local C = {
		Dim = Color3.fromRGB(112, 114, 120),
		White = Color3.fromRGB(245, 246, 248),
		Text = Color3.fromRGB(232, 233, 237),
		Muted = Color3.fromRGB(160, 162, 168),
	}
	local autoParryFloatingButton, autoParryFloatingDot, autoParryFloatingState, autoParryFloatingOutline
	local function hexToColor(hex, fallback)
		if type(hex) == "string" then
			local r, g, b = string.match(hex, "^#?(%x%x)(%x%x)(%x%x)$")
			if r then
				return Color3.fromRGB(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16))
			end
		end
		return fallback or Color3.new(1, 1, 1)
	end

	local AutoParry = (function()
	    local LP = player
	    local KEYS = {
	        enabled = "Survivor|AUTO PARRY|Auto Parry",
	        trigger = "Survivor|AUTO PARRY|Parry Trigger",
	        legit = "Survivor|AUTO PARRY|Legit Parry",
	        face = "Survivor|AUTO PARRY|Face Sensitivity",
	        skip = "Survivor|AUTO PARRY|Skip Parry",
	        show = "Survivor|AUTO PARRY|Show Range",
	        color = "Survivor|AUTO PARRY|Range Color",
	        range = "Survivor|AUTO PARRY|Range",
	    }
	    local function getRoot()
	        local character = LP.Character
	        return character and character:FindFirstChild("HumanoidRootPart")
	    end
	    local function getHumanoid()
	        local character = LP.Character
	        return character and character:FindFirstChildOfClass("Humanoid")
	    end

		local Parry = {
			Enabled = false,
			Range = 14,
			ReachBonus = 2,
			FaceSensitivity = 6,
			AggressiveMode = true,
			SafetyParry = false,
			Distance = 15,
			FaceBias = 10,
			CircleVisible = false,
			RangeColor = Color3.fromRGB(255, 255, 255),
	        Generation = 0,
		}
		local function EDGE_ShouldPassFaceCheck(killerRoot, playerRoot)
			if Parry.AggressiveMode then return true end
			if not killerRoot or not playerRoot then return false end
			local offset = playerRoot.Position - killerRoot.Position
			offset = Vector3.new(offset.X, 0, offset.Z)
			local look = killerRoot.CFrame.LookVector
			look = Vector3.new(look.X, 0, look.Z)
			if offset.Magnitude < 0.05 or look.Magnitude < 0.05 then return true end
			local sensitivity = math.clamp(tonumber(Parry.FaceSensitivity) or 10, 0, 10) / 10
			local maxAngle = 20 + sensitivity * 100
			local dist = offset.Magnitude
			if dist <= 2.5 then return true end
			if dist <= 7 then maxAngle = math.min(maxAngle + 45, 160) end
			return look.Unit:Dot(offset.Unit) >= math.cos(math.rad(maxAngle))
		end
		Parry.ShouldPassFaceCheck = EDGE_ShouldPassFaceCheck
		local EDGE_ParryEngine = {
			LastAttempt = 0,
			LastSuccess = 0,
			SeenAnimators = setmetatable({}, { __mode = "k" }),
			SeenTools = setmetatable({}, { __mode = "k" }),
			SeenModels = setmetatable({}, { __mode = "k" }),
			TrackDebounce = setmetatable({}, { __mode = "k" }),
			ActiveClient = nil,
			ClientModule = nil,
			ClientHooked = false,
			WarnedFallback = false,
			WarnedMissingTool = false,
		}

		local EDGE_KillerAttackIds = {
			["71008020992570"] = true, ["72742711718023"] = true, ["72908958549833"] = true, ["73923929500477"] = true,
			["74968262036854"] = true, ["75857500533792"] = true, ["76385865186777"] = true, ["76503974441748"] = true,
			["77081789642514"] = true, ["78432063483146"] = true, ["78935059863801"] = true, ["79935565590141"] = true,
			["79965656177566"] = true, ["80411309607666"] = true, ["82666958311998"] = true, ["83873880822918"] = true,
			["84525330720658"] = true, ["85030641905220"] = true, ["89185525343404"] = true, ["92125118598365"] = true,
			["92362656727126"] = true, ["92554564590253"] = true, ["96839438835309"] = true, ["99472251587670"] = true,
			["102055678391920"] = true, ["104689417033027"] = true, ["105374834496520"] = true, ["109402730355822"] = true,
			["111920872708571"] = true, ["112166042383605"] = true, ["112633191985365"] = true, ["112840768179724"] = true,
			["113255068724446"] = true, ["115244153053858"] = true, ["117042998468241"] = true, ["117207742458428"] = true,
			["118907603246885"] = true, ["119752564209631"] = true, ["121216847022485"] = true, ["121571390309073"] = true,
			["122812055447896"] = true, ["123047897844134"] = true, ["123812278891591"] = true, ["124706657239027"] = true,
			["124735239320776"] = true, ["125224839697689"] = true, ["126081405469607"] = true, ["126497551689502"] = true,
			["126527634689050"] = true, ["126626340093785"] = true, ["126751859125353"] = true, ["128241974219045"] = true,
			["129784271201071"] = true, ["130012819736632"] = true, ["130585295123651"] = true, ["130593238885843"] = true,
			["132817836308238"] = true, ["133002120549396"] = true, ["133881825716964"] = true, ["133963973694098"] = true,
			["134838390519433"] = true, ["135002183282873"] = true, ["135403091566760"] = true, ["135727476735024"] = true,
			["136365031119137"] = true, ["137504605181913"] = true, ["137688077908355"] = true, ["137795837089724"] = true,
			["137846825408335"] = true, ["138045669415653"] = true, ["138720291317243"] = true, ["117187218825161"] = true,
			["105221485497534"] = true, ["86868198964957"] = true, ["134758728973154"] = true, ["132636403911470"] = true,
			["125350153877085"] = true, ["2874840706"] = true, ["110850539331763"] = true, ["72042024"] = true,
			["139369275981139"] = true, ["113691709436161"] = true, ["129626174716003"] = true, ["75618342544502"] = true,
			["93902163029544"] = true, ["79310600168078"] = true, ["104540716539347"] = true, ["101636125032002"] = true,
			["125430111937587"] = true, ["81963230963908"] = true, ["84926129581106"] = true, ["83333467665074"] = true,
			["127417297154354"] = true,
		}

		_G.EdgeKillerAttackIds = EDGE_KillerAttackIds

		local VD_NO_PARRY_ANIMS = {
			["101443662521580"] = "Veil Spear Throw 1",
			["127622545856523"] = "Veil Spear Throw 2",
			["76744850905644"]  = "Myers Grab",
			["71001061734896"]  = "Take Out Spear",
			["129669521834246"] = "Put Away Spear",
			["125224839697689"] = "Jason No Parry",
		}

		local VD_OPTIONAL_ATTACK_ANIMS = {
			["106871536134254"] = { Name = "Masked Alex Attack", Default = true },
			["117070354890871"] = { Name = "Masked Alex Lunge", Default = true },
			["73681849513551"]  = { Name = "Hidden Dash", Default = true },
			["100014992013740"] = { Name = "Abyswalker Slash", Default = true },
		}

		_G.EdgeOptionalAttackAnims = VD_OPTIONAL_ATTACK_ANIMS

		local VD_SkipParryOptions = {}
		local EDGE_SKIP_PARRY_RANGE = 10000
		local EDGE_LungeAnimationIds = {
			["117070354890871"] = true,
			["73681849513551"] = true,
		}

		local EDGE_IgnoredParryAnimationIds = {
			["86266790353635"] = true, ["84093948968516"] = true,
			["102746205979822"] = true, ["99210996402874"] = true,
			["121108316060822"] = true, ["109928123357793"] = true,
			["110466971021611"] = true, ["110355011987939"] = true,
			["135181748009911"] = true, ["77210283630654"] = true,
			["108211560927158"] = true, ["104192089592095"] = true,
			["109257644640676"] = true, ["98163597193511"] = true,
			["111223305405046"] = true, ["75258958842388"] = true,
			["93136435416899"] = true, ["92098503722633"] = true,
			["117886494230451"] = true,
		}

		local function EDGE_AnimationId(animTrack)
			local id = ""
			pcall(function() id = tostring(animTrack.Animation.AnimationId):match("%d+") or "" end)
			return id
		end

		local function EDGE_IsKillerModel(model)
			if not model or not model:IsA("Model") or model == LP.Character then return false end
			if not model:FindFirstChildOfClass("Humanoid") or not model:FindFirstChild("HumanoidRootPart") then return false end
			local player = Players:GetPlayerFromCharacter(model)
			if player == LP then return false end

			local function flagged(instance)
				return instance and (instance:GetAttribute("Role") == "Killer"
					or instance:GetAttribute("IsKiller") == true)
			end
			if flagged(model) or flagged(player) then return true end

			if player and player.Team then
				local teamName = player.Team.Name:lower()
				if teamName:find("killer") or teamName:find("slasher")
					or teamName:find("hunter") or teamName:find("monster") then return true end
				if not teamName:find("survivor") and not teamName:find("lobby")
					and not teamName:find("spectat") then return true end
			end

			local killersFolder = workspace:FindFirstChild("Killers")
			if killersFolder and model:IsDescendantOf(killersFolder) then return true end

			local name = model.Name:lower()
			for _, word in ipairs({"zombie","slasher","monster","killer","veil","stalker","masked","abysswalker","hunter"}) do
				if name:find(word, 1, true) then return true end
			end
			return false
		end

		local function EDGE_ScanKillerModels()
			local result, seen = {}, {}
			local function add(model)
				if model and not seen[model] and EDGE_IsKillerModel(model) then
					seen[model] = true
					table.insert(result, model)
				end
			end
			for _, player in ipairs(Players:GetPlayers()) do
				if player ~= LP then add(player.Character) end
			end
			local killersFolder = workspace:FindFirstChild("Killers")
			if killersFolder then
				for _, obj in ipairs(killersFolder:GetDescendants()) do
					if obj:IsA("Model") then add(obj) end
				end
			end
			for _, obj in ipairs(workspace:GetChildren()) do
				if obj:IsA("Model") then add(obj) end
			end
			return result
		end

		local EDGE_KillerCache = {}
		local EDGE_KillerSet = setmetatable({}, { __mode = "k" })
		local EDGE_KillerCacheReady = false
		EDGE_ParryEngine.KillerCacheConnections = EDGE_ParryEngine.KillerCacheConnections or {}
		local function EDGE_AddKillerModel(model)
			if not model or not model.Parent or EDGE_KillerSet[model] then return end
			if EDGE_IsKillerModel(model) then
				EDGE_KillerSet[model] = true
				EDGE_KillerCache[#EDGE_KillerCache + 1] = model
			end
		end
		local function EDGE_RemoveKillerModel(model)
			if not model or not EDGE_KillerSet[model] then return end
			EDGE_KillerSet[model] = nil
			for index = #EDGE_KillerCache, 1, -1 do
				if EDGE_KillerCache[index] == model then table.remove(EDGE_KillerCache, index); break end
			end
		end
		local function EDGE_ModelForInstance(instance)
			if not instance then return nil end
			if instance:IsA("Model") then return instance end
			return instance:FindFirstAncestorOfClass("Model")
		end
		local function EDGE_WatchKillerPlayer(targetPlayer)
			if targetPlayer == LP then return end
			local function refreshCharacter()
				local character = targetPlayer.Character
				if character then
					task.defer(function()
						if EDGE_IsKillerModel(character) then EDGE_AddKillerModel(character)
						else EDGE_RemoveKillerModel(character) end
					end)
				end
			end
			table.insert(EDGE_ParryEngine.KillerCacheConnections, targetPlayer.CharacterAdded:Connect(function(character)
				task.defer(EDGE_AddKillerModel, character)
			end))
			table.insert(EDGE_ParryEngine.KillerCacheConnections, targetPlayer:GetPropertyChangedSignal("Team"):Connect(refreshCharacter))
			refreshCharacter()
		end
		table.insert(EDGE_ParryEngine.KillerCacheConnections, Players.PlayerAdded:Connect(EDGE_WatchKillerPlayer))
		table.insert(EDGE_ParryEngine.KillerCacheConnections, Players.PlayerRemoving:Connect(function(targetPlayer)
			if targetPlayer.Character then EDGE_RemoveKillerModel(targetPlayer.Character) end
		end))
		for _, targetPlayer in ipairs(Players:GetPlayers()) do EDGE_WatchKillerPlayer(targetPlayer) end
		table.insert(EDGE_ParryEngine.KillerCacheConnections, workspace.DescendantAdded:Connect(function(instance)
			if instance:IsA("Model") or instance:IsA("Humanoid") or instance.Name == "HumanoidRootPart" then
				local model = EDGE_ModelForInstance(instance)
				if model then task.defer(EDGE_AddKillerModel, model) end
			end
		end))
		table.insert(EDGE_ParryEngine.KillerCacheConnections, workspace.DescendantRemoving:Connect(function(instance)
			if instance:IsA("Model") then
				EDGE_RemoveKillerModel(instance)
			elseif instance:IsA("Humanoid") or instance.Name == "HumanoidRootPart" then
				local model = EDGE_ModelForInstance(instance)
				if model then EDGE_RemoveKillerModel(model) end
			end
		end))
		task.spawn(function()
			local count = 0
			pcall(function()
				for _, targetPlayer in ipairs(Players:GetPlayers()) do
					if targetPlayer.Character then EDGE_AddKillerModel(targetPlayer.Character) end
				end
				local killersFolder = workspace:FindFirstChild("Killers")
				if killersFolder then
					for _, object in ipairs(killersFolder:GetDescendants()) do
						if object:IsA("Model") then EDGE_AddKillerModel(object) end
						count += 1
						if count % 1400 == 0 then task.wait() end
					end
				end
				for _, object in ipairs(workspace:GetChildren()) do
					if object:IsA("Model") then EDGE_AddKillerModel(object) end
				end
			end)
			EDGE_KillerCacheReady = true
		end)
		local function EDGE_GetKillerModels()
			local alive = {}
			for index = #EDGE_KillerCache, 1, -1 do
				local model = EDGE_KillerCache[index]
				if not model or not model.Parent then
					if model then EDGE_RemoveKillerModel(model) else table.remove(EDGE_KillerCache, index) end
				else
					alive[#alive + 1] = model
				end
			end
			return alive
		end

		local function EDGE_GetParryTool()
			local character = LP.Character
			local backpack = LP:FindFirstChildOfClass("Backpack")
			local equipped = tostring(LP:GetAttribute("EquippedItem") or ""):lower()
			if equipped:find("parry", 1, true) or equipped:find("dagger", 1, true) then
				if character then
					local tool = character:FindFirstChild("Parrying Dagger") or character:FindFirstChild("Parry Dagger")
					if tool then return tool end
				end
				if backpack then
					local tool = backpack:FindFirstChild("Parrying Dagger") or backpack:FindFirstChild("Parry Dagger")
					if tool then return tool end
				end
				return true
			end
			local containers = {}
			if character then table.insert(containers, character) end
			if backpack then table.insert(containers, backpack) end
			for _, container in ipairs(containers) do
				for _, child in ipairs(container:GetChildren()) do
					local name = child.Name:lower()
					if name:find("parry", 1, true) or name:find("dagger", 1, true) then return child end
				end
			end
			return nil
		end

		function EDGE_ParryEngine.IsReadyToScanClient()
			local E = EDGE_ParryEngine
			local now = tick()
			if unloaded or not Parry.Enabled then return false end
			if now < (E.CDUntil or 0) then return false end
			if now < (E.ServerCdUntil or 0) then return false end

			local tool = EDGE_GetParryTool()
			if typeof(tool) ~= "Instance" or not tool.Parent then return false end
			if tool:IsA("Tool") and not tool.Enabled then return false end

			local client = E.ActiveClient or _G.EDGE_ActiveParryClient or _G.VD_ActiveParryClient
			if type(client) == "table" then
				if client.isParryOnCooldown then
					E.ResolvingSince = nil
					return false
				end
				if client.isParryResolving then
					E.ResolvingSince = E.ResolvingSince or now
					if now - E.ResolvingSince <= 2.5 then return false end
					pcall(function() rawset(client, "isParryResolving", false) end)
					E.ResolvingSince = nil
				else
					E.ResolvingSince = nil
				end
				if type(client.CanUse) == "function" then
					local okUse, canUse = pcall(client.CanUse, client)
					if okUse and canUse == false then return false end
				end
			end
			return true
		end

		-- Pantau status ringan. Begitu cooldown/resolving selesai dan dagger siap,
		-- antrekan satu scan cepat; getgc tetap tidak dijalankan saat dagger belum siap.
		function EDGE_ParryEngine.TrackScanReadiness()
			local E = EDGE_ParryEngine
			local ready = E.IsReadyToScanClient()
			local active = E.ActiveClient or _G.EDGE_ActiveParryClient or _G.VD_ActiveParryClient
			local hasUsableClient = type(active) == "table"
				and type(active.Parry) == "function" and active.tool and active.tool.Parent
			if ready and (E.ScanWasReady == false or (E.ScanWasReady == nil and not hasUsableClient)) then
				E.ReadyScanPending = true
				E.ForceScan = true
				E.ScanBackoff = 0.35
				E.LastGcScan = math.min(tonumber(E.LastGcScan) or 0, tick() - 0.2)
			end
			E.ScanWasReady = ready
			return ready
		end

		-- Scan paksa hanya boleh bypass jeda/cache, bukan cooldown atau resolving.
		-- Jika baru siap, boleh scan walau Killer dekat; percobaan tetap dibatasi backoff.
		function EDGE_ParryEngine.CanScanNow()
			local E = EDGE_ParryEngine
			if not E.IsReadyToScanClient() then return false end
			if E.ForceScan or E.ReadyScanPending then return true end
			if tick() - (E.LastSuccess or 0) < 6 then return false end
			local root = getRoot()
			if not root then return false end
			for _, model in ipairs(EDGE_GetKillerModels()) do
				local kr = model:FindFirstChild("HumanoidRootPart")
				if kr and (kr.Position - root.Position).Magnitude < 100 then return false end
			end
			return true
		end

		local function EDGE_FindParryClient(noScan)
			local function usable(value)
				return type(value) == "table" and type(value.Parry) == "function"
					and value.tool and value.tool.Parent
			end
			if usable(EDGE_ParryEngine.ActiveClient) then
				EDGE_ParryEngine.ForceScan = false
				EDGE_ParryEngine.ReadyScanPending = false
				return EDGE_ParryEngine.ActiveClient
			end
			if usable(_G.EDGE_ActiveParryClient) then
				EDGE_ParryEngine.ActiveClient = _G.EDGE_ActiveParryClient
				EDGE_ParryEngine.ForceScan = false
				EDGE_ParryEngine.ReadyScanPending = false
				return EDGE_ParryEngine.ActiveClient
			end
			if usable(_G.VD_ActiveParryClient) then
				EDGE_ParryEngine.ActiveClient = _G.VD_ActiveParryClient
				EDGE_ParryEngine.ForceScan = false
				EDGE_ParryEngine.ReadyScanPending = false
				return EDGE_ParryEngine.ActiveClient
			end

			-- Jangan require/scan modul ketika dagger masih cooldown atau resolving.
			if not EDGE_ParryEngine.IsReadyToScanClient() then return nil end

			if not EDGE_ParryEngine.ClientModule then
				pcall(function()
					local replicated = game:GetService("ReplicatedStorage")
					local modules = replicated:FindFirstChild("Modules")
					local items = modules and modules:FindFirstChild("Items")
					local dagger = items and items:FindFirstChild("ParryingDagger")
					local moduleScript = dagger and dagger:FindFirstChild("ParryClient")
					if moduleScript then EDGE_ParryEngine.ClientModule = require(moduleScript) end
				end)
			end

			local moduleTable = EDGE_ParryEngine.ClientModule
			if type(moduleTable) == "table" and not EDGE_ParryEngine.ClientHooked then
				EDGE_ParryEngine.ClientHooked = true
				pcall(function()
					local originalNew = moduleTable.new
					if type(originalNew) == "function" then
						moduleTable.new = function(...)
							local client = originalNew(...)
							EDGE_ParryEngine.ActiveClient = client
							EDGE_ParryEngine.ForceScan = false
							EDGE_ParryEngine.ReadyScanPending = false
							_G.EDGE_ActiveParryClient = client
							_G.VD_ActiveParryClient = client
							return client
						end
					end
				end)
			end

			local E = EDGE_ParryEngine
			local urgentScan = E.ForceScan == true or E.ReadyScanPending == true
			local attemptGap = urgentScan and 0.12 or 0.4
			local scanGap = E.ForceScan and 0.15 or (E.ReadyScanPending and (E.ScanBackoff or 0.35) or (E.ScanBackoff or 3))
			if not noScan and typeof(getgc) == "function" and not E.Scanning and not unloaded
				and tick() - (E.LastAttempt or 0) > attemptGap
				and tick() - (E.LastGcScan or 0) > scanGap
				and E.CanScanNow() then
				E.ForceScan = false
				E.Scanning = true
				E.LastGcScan = tick()
				task.spawn(function()
					local found
					pcall(function()
					local ok, objects = pcall(function() return getgc(true) end)
					if ok and type(objects) == "table" then
						local sliceStart = os.clock()
						for index, object in ipairs(objects) do
							if unloaded then break end
							if type(object) == "table" then
								local meta = getmetatable(object)
								if (moduleTable ~= nil and meta == moduleTable) or rawget(object, "parryEvent")
									or rawget(object, "daggerFolder") or rawget(object, "tool") then
									if usable(object) then found = object break end
								end
							end
							if index % 256 == 0 and os.clock() - sliceStart > 0.004 then
								task.wait()
								sliceStart = os.clock()
							end
						end
					end
					end)
					E.Scanning = false
					if found then
						E.ActiveClient = found
						_G.EDGE_ActiveParryClient = found
						_G.VD_ActiveParryClient = found
						E.ReadyScanPending = false
						E.ForceScan = false
						E.ScanBackoff = 3
					else
						if E.ReadyScanPending then
							E.ScanBackoff = math.min((E.ScanBackoff or 0.35) * 1.4, 1.5)
						else
							E.ScanBackoff = math.min((E.ScanBackoff or 3) * 1.4, 8)
						end
					end
				end)
			end
			return nil
		end

		-- client baru dibuat game ditangkap hook moduleTable.new; di sini cukup cek ringan, TANPA getgc (itu penyebab FPS drop tiap parry)
		function EDGE_ParryEngine.RescanAfterParry()
			local E = EDGE_ParryEngine
			if E.Rescanning or unloaded then return end
			E.Rescanning = true
			task.spawn(function()
				task.wait(0.7)
				local c = E.ActiveClient
				if not (type(c) == "table" and type(c.Parry) == "function" and c.tool and c.tool.Parent) then
					E.ActiveClient = nil
					E.ReadyScanPending = true
					E.ForceScan = true -- scan dikerjakan saat cooldown/resolving sudah selesai
				end
				E.Rescanning = false
			end)
		end

		function EDGE_ParryEngine.Rearm()
			local E = EDGE_ParryEngine
			E.ActiveClient = nil
			_G.EDGE_ActiveParryClient, _G.VD_ActiveParryClient = nil, nil
			E.ClientModule, E.ClientHooked = nil, false
			E.CDUntil, E.LastAttempt, E.LastSuccess = 0, 0, 0
			E.CooldownStuckSince, E.LastCooldownSeen = nil, nil
			E.Fails = 0
			E.ServerCdUntil = 0
			E.ScanBackoff, E.LastGcScan, E.ForceScan = 0.35, 0, true
			E.ReadyScanPending, E.ScanWasReady = true, nil
			E.ResolvingSince = nil
		end

		trackConnection(LP.CharacterAdded:Connect(function()
			task.delay(0.6, function()
				if not unloaded then EDGE_ParryEngine.Rearm() end
			end)
		end))

		task.spawn(function()
			while not unloaded do
				if Parry.Enabled then
					pcall(function()
						EDGE_ParryEngine.TrackScanReadiness()
						EDGE_FindParryClient()
					end)
					task.wait(0.08)
				else
					EDGE_ParryEngine.ScanWasReady = nil
					task.wait(0.35)
				end
			end
		end)

		local EDGE_ParryButtonNames = { "Gui-mob", "action", "Parry", "parry", "Dagger", "dagger" }
		local function EDGE_FindParryButton()
			local playerGui = LP:FindFirstChildOfClass("PlayerGui")
			if not playerGui then return nil end
			for _, guiName in ipairs({ "Survivor-mob", "Survivor" }) do
				local gui = playerGui:FindFirstChild(guiName)
				local controls = gui and gui:FindFirstChild("Controls")
				if controls then
					for _, n in ipairs(EDGE_ParryButtonNames) do
						local b = controls:FindFirstChild(n)
						if b and b:IsA("GuiObject") then return b end
					end
				end
			end
			return nil
		end

		local function EDGE_PressButton(btn)
			local E = EDGE_ParryEngine
			if unloaded or controlState[KEYS.enabled] ~= true or not Parry.Enabled then return false end
			if E.PressActive and tick() - (E.PressAt or 0) < 0.5 then return false end
			if tick() - (E.PressAt or 0) < 0.03 then return false end
			E.PressAt = tick()
			E.PressActive = true

			local downDone, usedTouch = false, false
			local touchId, tx, ty = 9100 + math.random(1, 800), 0, 0

			if typeof(firesignal) == "function" then
				downDone = pcall(function() firesignal(btn.MouseButton1Down) end)
			end

			if not downDone and typeof(getconnections) == "function" then
				local ok, links = pcall(function() return getconnections(btn.MouseButton1Down) end)
				if ok and type(links) == "table" then
					for _, link in ipairs(links) do
						if pcall(function() link:Fire() end) then downDone = true end
					end
				end
			end

			if not downDone then
				local ok = pcall(function()
					local vim = game:GetService("VirtualInputManager")
					local ap, as = btn.AbsolutePosition, btn.AbsoluteSize
					local ix, iy = 0, 0
					local sg = btn:FindFirstAncestorWhichIsA("ScreenGui")
					if not (sg and sg.IgnoreGuiInset) then
						local inset = game:GetService("GuiService"):GetGuiInset()
						ix, iy = inset.X, inset.Y
					end
					tx, ty = ap.X + as.X * 0.5 + ix, ap.Y + as.Y * 0.5 + iy
					vim:SendTouchEvent(touchId, 0, tx, ty)
				end)
				if ok then downDone, usedTouch = true, true end
			end

			local released = false
			local function release()
				if released then return end
				released = true
				if usedTouch then
					pcall(function() game:GetService("VirtualInputManager"):SendTouchEvent(touchId, 2, tx, ty) end)
				else
					if typeof(firesignal) == "function" then
						pcall(function() firesignal(btn.MouseButton1Up) end)
					end
					if typeof(getconnections) == "function" and not (typeof(firesignal) == "function") then
						local ok, links = pcall(function() return getconnections(btn.MouseButton1Up) end)
						if ok and type(links) == "table" then
							for _, link in ipairs(links) do pcall(function() link:Fire() end) end
						end
					end
				end
				E.PressActive = false
			end
			task.defer(release)

			task.delay(0.3, function() if not released then release() end E.PressActive = false end)
			return downDone
		end

		local function EDGE_TryFallbackParry()
			local fired = false
			if unloaded or controlState[KEYS.enabled] ~= true or not Parry.Enabled then return false end
			if tick() < (EDGE_ParryEngine.CDUntil or 0) then return false end
			local btn = EDGE_FindParryButton()
			if btn then
				local ok, res = pcall(EDGE_PressButton, btn)
				if ok and res then fired = true end
			end

			if not fired then
				local tool = EDGE_GetParryTool()
				if typeof(tool) == "Instance" and tool:IsA("Tool") then
					if pcall(function() tool:Activate() end) then fired = true end
				end
			end
			return fired
		end

		local EDGE_Busy = { HoldingPrompt = false, HoldSince = 0, UntilTime = 0, VaultUntil = 0 }
		do
			local PPS = game:GetService("ProximityPromptService")
			local function isVaultPrompt(prompt)
				local text = ""
				pcall(function()
					text = string.lower(tostring(prompt.Name) .. " " .. tostring(prompt.ActionText) .. " " .. tostring(prompt.ObjectText))
					local p = prompt.Parent
					for _ = 1, 3 do
						if not p then break end
						text = text .. " " .. string.lower(tostring(p.Name))
						p = p.Parent
					end
				end)
				for _, w in ipairs({ "vault", "window", "slide", "mantle", "jump" }) do
					if text:find(w, 1, true) then return true end
				end
				return false
			end
			trackConnection(PPS.PromptButtonHoldBegan:Connect(function(prompt, player)
				if player == LP then
					EDGE_Busy.HoldingPrompt = true
					EDGE_Busy.HoldSince = tick()
					if isVaultPrompt(prompt) then EDGE_Busy.VaultUntil = tick() + 1.2 end
				end
			end))
			trackConnection(PPS.PromptButtonHoldEnded:Connect(function(prompt, player)
				if player == LP then
					EDGE_Busy.HoldingPrompt = false
					EDGE_Busy.UntilTime = math.max(EDGE_Busy.UntilTime, tick() + 0.35)
					if isVaultPrompt(prompt) then EDGE_Busy.VaultUntil = math.max(EDGE_Busy.VaultUntil, tick() + 0.9) end
				end
			end))
			trackConnection(PPS.PromptTriggered:Connect(function(prompt, player)
				if player == LP then
					EDGE_Busy.HoldingPrompt = false
					EDGE_Busy.UntilTime = tick() + 1.2
					if isVaultPrompt(prompt) then EDGE_Busy.VaultUntil = tick() + 1.2 end
				end
			end))
		end

		local EDGE_BusyAttrPatterns = {
			"repair","generator","unhook","hooking","rescu","gate","vault","slid","mantle","pallet","dropping","interact","opening",
		}
		local EDGE_BusyAnimKeywords = {
			"repair","generator","unhook","rescue","hook","gate","exit","vault","window","pallet","drop",
		}
		local EDGE_VaultAnimKeywords = { "vault", "window", "slide", "sliding", "mantle" }

		local EDGE_NearWords = { "near", "range", "close", "prompt", "target", "avail", "able", "hover", "focus", "detect", "touch", "inside", "within", "seen", "visible", "nearby" }
		local function EDGE_IsActionFlagName(n)
			if n:find("^can") or n:find("^has") or n:find("^allow") then return false end
			for _, w in ipairs(EDGE_NearWords) do
				if n:find(w, 1, true) then return false end
			end
			return n:find("^is") ~= nil or n:find("^doing") ~= nil or n:find("^current") ~= nil or n:find("ing$") ~= nil
		end

		local function EDGE_AttrBusy(instance)
			local ok, attrs = pcall(function() return instance:GetAttributes() end)
			if not ok or type(attrs) ~= "table" then return false end
			for name, value in pairs(attrs) do
				if value == true then
					local n = string.lower(tostring(name))
					if EDGE_IsActionFlagName(n) then
						for _, pattern in ipairs(EDGE_BusyAttrPatterns) do
							if n:find(pattern, 1, true) then return true end
						end
					end
				end
			end
			return false
		end

		local function EDGE_ParryDeny(why)
			local E = EDGE_ParryEngine
			E.LastDeny = why
			return false
		end

		local EDGE_ActionBusyWords = {
			"repair", "generator", "vault", "window", "slid", "mantle", "heal", "unhook", "rescu",
			"hook", "gate", "exit", "open", "drop", "pallet", "interact", "sabotage", "pickup", "carry",
		}
		local EDGE_ActionAttrNames = { "action", "Action", "CurrentAction", "currentAction" }
		local function EDGE_ActionBusy(character)
			local interactable = character and character:FindFirstChild("CheckInterractable")
			if not interactable then return false end
			for _, name in ipairs(EDGE_ActionAttrNames) do
				local value = interactable:GetAttribute(name)
				if type(value) == "string" and value ~= "" then
					local text = string.lower(value)
					if not text:find("parry", 1, true) and text ~= "none" and text ~= "idle" then
						for _, word in ipairs(EDGE_ActionBusyWords) do
							if text:find(word, 1, true) then return true end
						end
					end
				end
			end
			return false
		end

		local EDGE_SafetyAttrs = { "isVaulting", "isSliding", "isRepairing", "isUnhooking", "isHealing" }

		local EDGE_SafetyCap = { isVaulting = 0.3, isSliding = 0.3, isRepairing = 6, isUnhooking = 6, isHealing = 6 }

		local EDGE_SafetyStill = { isRepairing = true, isUnhooking = true, isHealing = true }
		local EDGE_SafetySince = {}
		local EDGE_SafetyBound = setmetatable({}, { __mode = "k" })
		local function EDGE_BindSafety(ci)
			if EDGE_SafetyBound[ci] then return end
			EDGE_SafetyBound[ci] = true
			for _, attr in ipairs(EDGE_SafetyAttrs) do
				local function upd(initial)
					if ci:GetAttribute(attr) == true then

						EDGE_SafetySince[attr] = EDGE_SafetySince[attr] or (initial and -1e9 or os.clock())
					else
						EDGE_SafetySince[attr] = nil
					end
				end
				upd(true)
				trackConnection(ci:GetAttributeChangedSignal(attr):Connect(function() upd(false) end))
			end
		end
		local function EDGE_IsSafeToParry(char)
			local on = Parry.Enabled and Parry.SafetyParry ~= false
			if not on then return true end
			if not char then return false end
			local ci = char:FindFirstChild("CheckInterractable")
			if not ci then return true end
			EDGE_BindSafety(ci)
			local now = os.clock()
			local root = char:FindFirstChild("HumanoidRootPart")
			local v = root and root.AssemblyLinearVelocity or Vector3.zero
			local speed = Vector3.new(v.X, 0, v.Z).Magnitude
			for _, attr in ipairs(EDGE_SafetyAttrs) do
				if ci:GetAttribute(attr) == true then
					local since = EDGE_SafetySince[attr] or -1e9
					local cap = EDGE_SafetyCap[attr] or 1
					if now - since < cap then
						if EDGE_SafetyStill[attr] then
							if speed < 3 then return false end
						elseif speed >= 4 then
							return false
						end
					end
				end
			end
			return true
		end

		do
		local EDGE_StunWords = { "stun", "immobile", "dizzy", "paraly", "frozen", "freeze" }
		local EDGE_StunCache = setmetatable({}, { __mode = "k" })
		function EDGE_ParryEngine.IsImmobile(model, fresh)
			if not model then return false end
			local now = os.clock()
			local c = EDGE_StunCache[model]
			if not fresh and c and now - c.t < 0.08 then return c.v end
			local result = false
			local function scan(inst)
				if not inst then return false end
				local ok, attrs = pcall(function() return inst:GetAttributes() end)
				if not ok or type(attrs) ~= "table" then return false end
				for name, value in pairs(attrs) do
					if value == true then
						local n = string.lower(tostring(name))
						if not n:find("^can") and not n:find("^has") and not n:find("immune", 1, true) and not n:find("resist", 1, true) then
							for _, w in ipairs(EDGE_StunWords) do
								if n:find(w, 1, true) then return true end
							end
						end
					end
				end
				return false
			end
			result = scan(model)
			if not result then
				local plr = Players:GetPlayerFromCharacter(model)
				result = scan(plr)
			end
			if not result then
				local hum = model:FindFirstChildOfClass("Humanoid")
				if hum and hum.PlatformStand == true then result = true end
			end
			if not result then
				local hum = model:FindFirstChildOfClass("Humanoid")
				local animator = hum and hum:FindFirstChildOfClass("Animator")
				if animator then
					local okT, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
					if okT and tracks then
						for _, playing in ipairs(tracks) do
							local label = ""
							pcall(function()
								label = string.lower(tostring(playing.Name or "") .. " " .. tostring(playing.Animation and playing.Animation.Name or ""))
							end)
							if label:find("stun", 1, true) or label:find("dizzy", 1, true) then result = true break end
						end
					end
				end
			end
			EDGE_StunCache[model] = { t = now, v = result }
			return result
		end
		end

		local EDGE_RemoteLearner = { Installed = false }

		local function EDGE_InstallRemoteLearner()
			local L = EDGE_RemoteLearner
			if L.Installed then return true end
			if typeof(hookmetamethod) ~= "function" or typeof(getnamecallmethod) ~= "function" then return false end
			local wrap = typeof(newcclosure) == "function" and newcclosure or function(fn) return fn end
			local old
			local ok = pcall(function()
				old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
					local method = getnamecallmethod()
					if (method == "FireServer" or method == "InvokeServer") and not unloaded then
						local ours = false
						if typeof(checkcaller) == "function" then
							local okCaller, result = pcall(checkcaller)
							ours = okCaller and result == true
						end
						local suppressUntil = EDGE_ParryEngine.SuppressParryFireUntil
						if suppressUntil and tick() < suppressUntil and method == "FireServer" then
							local isParryEvent = false
							pcall(function()
								isParryEvent = typeof(self) == "Instance" and self.ClassName == "RemoteEvent"
									and string.lower(self.Name) == "parry"
							end)
							if isParryEvent then
								EDGE_ParryEngine.SuppressParryFireUntil = nil
								return nil
							end
						end
						local captureOwn = EDGE_ParryEngine.CaptureOwnParry
						if not ours or (captureOwn and tick() < captureOwn) then
							local packed = table.pack(...)
							pcall(function()
								if typeof(self) ~= "Instance" then return end
								if string.lower(self.Name) ~= "parry" then return end
								if self.ClassName ~= "RemoteEvent" and self.ClassName ~= "RemoteFunction" then return end
								local E = EDGE_ParryEngine
								E.LearnedRemote = self
								E.LearnedArgs = packed
								E.LearnedAt = {
									tick = tick(),
									clock = os.time(),
									server = workspace:GetServerTimeNow(),
									character = LP.Character,
								}
							end)
						end
					end
					if typeof(setnamecallmethod) == "function" then pcall(setnamecallmethod, method) end
					return old(self, ...)
				end))
			end)
			L.Installed = ok and old ~= nil
			return L.Installed
		end

		do
			local E = EDGE_ParryEngine
			task.spawn(function()
				pcall(function()
					local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
					local items = remotes and remotes:WaitForChild("Items", 20)
					local dagger = items and items:WaitForChild("Parrying Dagger", 20)
					local result = dagger and dagger:WaitForChild("parryResult", 10)
					if not result then return end
					trackConnection(result.OnClientEvent:Connect(function(success, cooldown, permanent, chained, who)
						local mine = LP.Character
						if typeof(who) == "Instance" and mine and who ~= mine then return end
						local cd = tonumber(cooldown)
						if cd and cd > 0 then E.ServerCdUntil = tick() + cd end
						if permanent == true then E.ServerCdUntil = tick() + 30 end
						if chained == true then E.ServerCdUntil = 0 end
					end))
				end)
			end)
		end

		local function EDGE_FireParryRemote(character)
			local E = EDGE_ParryEngine
			local remote = E.ParryRemote
			if not (remote and remote.Parent) then
				local okFind, found = pcall(function()
					return game:GetService("ReplicatedStorage").Remotes.Items["Parrying Dagger"].parry
				 end)
				remote = okFind and found or nil
				E.ParryRemote = remote
			end
			if not remote or not character then return false end
			return (pcall(function()
				if remote:IsA("RemoteFunction") then
					task.spawn(function()
						pcall(function() remote:InvokeServer(character) end)
					end)
				else
					remote:FireServer(character)
				end
			end))
		end

		local function EDGE_StartClientParryState(client, character)
			if not (client and type(client.Parry) == "function") then return end
			local E = EDGE_ParryEngine
			local original = rawget(client, "parryEvent")
			local stubbed = false
			if EDGE_RemoteLearner.Installed then
				E.SuppressParryFireUntil = tick() + 0.4
			elseif typeof(original) == "Instance" then
				stubbed = pcall(function()
					rawset(client, "parryEvent", { FireServer = function() end, InvokeServer = function() end })
				end)
				if not stubbed then return end
			else
				return
			end
			task.spawn(function()
				pcall(function()
					if character and client.character ~= character and type(client._bindCharacter) == "function" then
						pcall(function() client:_bindCharacter(character) end)
					end
					client:Parry()
				end)
				if stubbed then
					task.delay(0.25, function()
						pcall(function() rawset(client, "parryEvent", original) end)
					end)
				end
				task.delay(0.45, function()
					if E.SuppressParryFireUntil and tick() >= E.SuppressParryFireUntil then
						E.SuppressParryFireUntil = nil
					end
				end)
			end)
		end

		local EDGE_DownNames = {
			isknocked = true, knocked = true, isknock = true, isdown = true, down = true,
			isdowned = true, downed = true,
		}

		local function EDGE_IsDownState(inst)
			if not inst then return false end
			local ok, attrs = pcall(function() return inst:GetAttributes() end)
			if not ok or type(attrs) ~= "table" then return false end
			for name, value in pairs(attrs) do
				if value == true and EDGE_DownNames[string.lower(tostring(name))] then return true end
			end
			return false
		end

		local function EDGE_TryParry(reason, killerRoot, fast)
	        if unloaded or controlState[KEYS.enabled] ~= true or not Parry.Enabled then return false end
			if killerRoot and EDGE_ParryEngine.IsImmobile(killerRoot.Parent, fast) then return EDGE_ParryDeny("killer stun/immobile") end
			local closeNow, veryClose, pointBlank = false, false, false
			if killerRoot then
				local myRoot = getRoot()
				if myRoot then
					local d = (killerRoot.Position - myRoot.Position).Magnitude
					closeNow = d <= 6
					veryClose = d <= 3
					pointBlank = d <= 5
				end
			end
			if Parry.Enabled and Parry.AggressiveMode then fast = true end
			local minimumAttemptGap = fast and 0.004 or 0.025
			if tick() - EDGE_ParryEngine.LastAttempt < minimumAttemptGap then return false end
			local parryTool = EDGE_GetParryTool()
			if not parryTool then return EDGE_ParryDeny("parry dagger tidak ditemukan") end
			local character = LP.Character
			if character and typeof(parryTool) == "Instance" and parryTool:IsA("Tool") and parryTool.Parent ~= character then
				local holdingOther = false
				for _, c in ipairs(character:GetChildren()) do
					if c:IsA("Tool") and c ~= parryTool then holdingOther = true break end
				end
				local hum = character:FindFirstChildOfClass("Humanoid")
				if hum and not holdingOther then
					EDGE_ParryEngine.LastEquip = tick()
					pcall(function() hum:EquipTool(parryTool) end)
				end
			end
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not character or not humanoid or humanoid.Health <= 0 then return false end
			if not EDGE_IsSafeToParry(character) then return EDGE_ParryDeny("Safety Parry") end
			if EDGE_IsDownState(character) or EDGE_IsDownState(LP)
				or character:GetAttribute("IsHooked") == true or LP:GetAttribute("IsHooked") == true
				or character:GetAttribute("IsCarried") == true or LP:GetAttribute("IsCarried") == true
				or character:GetAttribute("IsDead") == true or LP:GetAttribute("IsDead") == true then
				return false
			end

			local client = EDGE_FindParryClient(true)
			if not client then
				-- Antrekan scan; watcher akan menjalankannya begitu CD/resolving selesai
				EDGE_ParryEngine.ReadyScanPending = true
				EDGE_ParryEngine.ForceScan = true
			end
			if client and client.isParryOnCooldown then
				local now = tick()
				local E0 = EDGE_ParryEngine

				if E0.LastCooldownSeen and now - E0.LastCooldownSeen > 1 then E0.CooldownStuckSince = nil end
				E0.LastCooldownSeen = now
				EDGE_ParryEngine.CooldownStuckSince = EDGE_ParryEngine.CooldownStuckSince or now
				if now - EDGE_ParryEngine.CooldownStuckSince > 2.5 then
					EDGE_ParryEngine.CooldownStuckSince = now
					if EDGE_ParryEngine.CanScanNow() then
						-- aman (killer jauh): boleh cari client baru, dikerjakan loop
						EDGE_ParryEngine.ActiveClient = nil
						_G.EDGE_ActiveParryClient, _G.VD_ActiveParryClient = nil, nil
						EDGE_ParryEngine.ForceScan = true
					end
					pcall(function()
						if type(client._bindCharacter) == "function" and character then
							client:_bindCharacter(character)
						end
					end)
				end
				return EDGE_ParryDeny("parry cooldown")
			else
				EDGE_ParryEngine.CooldownStuckSince = nil
			end
			if tick() < (EDGE_ParryEngine.CDUntil or 0) then return EDGE_ParryDeny("cooldown (timer sendiri)") end
			if client and client.isParryResolving then
				local nowResolving = tick()
				EDGE_ParryEngine.ResolvingSince = EDGE_ParryEngine.ResolvingSince or nowResolving
				if nowResolving - EDGE_ParryEngine.ResolvingSince > 2.5 then
					EDGE_ParryEngine.ResolvingSince = nil
					pcall(function() rawset(client, "isParryResolving", false) end)
				else
					return EDGE_ParryDeny("parry sedang resolving")
				end
			else
				EDGE_ParryEngine.ResolvingSince = nil
			end

			if client and type(client.CanUse) == "function" then
				local okUse, canUse = pcall(client.CanUse, client)
				if okUse and canUse == false then return EDGE_ParryDeny("dagger belum siap (CanUse=false)") end
			end

			if not client and typeof(parryTool) == "Instance" and parryTool:IsA("Tool") and parryTool.Enabled == false then
				return EDGE_ParryDeny("dagger cooldown (tool nonaktif)")
			end
			if tick() - (EDGE_ParryEngine.LastSuccess or 0) < (pointBlank and 0.025 or 0.045) then return false end

			EDGE_ParryEngine.LastAttempt = tick()

			local remoteMode = controlState[KEYS.trigger] == "Remote"
			if client then
				EDGE_ParryEngine.CaptureOwnParry = tick() + 0.4
				local ok, result = pcall(function()
					if client.character ~= character and type(client._bindCharacter) == "function" then
						pcall(function() client:_bindCharacter(character) end)
					end
					return client:Parry()
				end)
				if ok and result ~= false then
					EDGE_ParryEngine.LastSuccess = tick()
					EDGE_ParryEngine.RescanAfterParry()
					EDGE_ParryEngine.CDUntil = tick() + 0.12
					return true
				end
			end

			if remoteMode and tick() >= (EDGE_ParryEngine.ServerCdUntil or 0) then
				if EDGE_FireParryRemote(character) then
					EDGE_ParryEngine.LastSuccess = tick()
					EDGE_ParryEngine.RescanAfterParry()
					EDGE_ParryEngine.CDUntil = tick() + math.clamp(EDGE_ParryEngine.GetCD(client), 0.3, 2.0)
					return true
				end
			end

			local fallbackOk, fallbackFired = pcall(EDGE_TryFallbackParry)
			if fallbackOk and fallbackFired then
				EDGE_ParryEngine.LastSuccess = tick()
				EDGE_ParryEngine.RescanAfterParry()
				EDGE_ParryEngine.CDUntil = tick() + math.clamp(EDGE_ParryEngine.GetCD(nil), 1.0, 2.0)
				return true
			end
			return false
		end

		local function EDGE_InRangeAndFacing(killerRoot, playerRoot, positionOverride, isLunge, isOptional, rangeBonus)
			if not killerRoot or not playerRoot then return false end
			-- Parry range is measured on the ground plane; vertical offsets from ramps
			-- and character rigs must not delay the trigger by several frames.
			-- Cek langsung (posisi nyata) memakai range persis sesuai setting.
			-- Cek prediksi boleh diberi rangeBonus kecil supaya parry tidak telat.
			local targetPosition = positionOverride or killerRoot.Position
			local dx = targetPosition.X - playerRoot.Position.X
			local dz = targetPosition.Z - playerRoot.Position.Z
			local distance = math.sqrt(dx * dx + dz * dz)
			local range = math.clamp(tonumber(Parry.Range) or 14, 5, 35) + math.clamp(tonumber(rangeBonus) or 0, 0, 10)
			if distance > range then return false end
			if not EDGE_ShouldPassFaceCheck(killerRoot, playerRoot) then return false end
			return true
		end

		local EDGE_KillerLabelWords = {
			"pallet", "break", "vault", "window", "generator", "destroy", "hook", "carry",
			"pickup", "interact", "repair", "sabotage", "idle", "stun",
		}
		local EDGE_KillerObjectWords = {
			"pallet", "break", "vault", "window", "generator", "kick", "destroy", "hook",
			"pickup", "interact", "repair", "sabotage",
		}
		local EDGE_KillerAttrWords = {
			"break", "destroy", "kick", "pallet", "generator", "repair", "vault", "window",
			"hook", "pickup", "interact", "sabotage", "stun",
		}

		local function EDGE_TrackLabel(animTrack)
			local label = ""
			pcall(function()
				label = string.lower(tostring(animTrack.Name or "") .. " "
					.. tostring(animTrack.Animation and animTrack.Animation.Name or ""))
			end)
			return label
		end

		local function EDGE_LabelIsNonAttack(label)
			for _, word in ipairs(EDGE_KillerLabelWords) do
				if label:find(word, 1, true) then return true end
			end
			return false
		end

		do
			local E = EDGE_ParryEngine
			E.Objects = {}
			for _, w in ipairs({ "climb", "hurdle", "smash", "mantle", "slide" }) do
				table.insert(EDGE_KillerObjectWords, w)
				table.insert(EDGE_KillerAttrWords, w)
			end
			local function matchName(inst)
				local n = string.lower(inst.Name)
				return n:find("pallet", 1, true) or n:find("vault", 1, true) or n:find("window", 1, true)
			end
			local objectSet = setmetatable({}, { __mode = "k" })
			local objectScanInitialized, objectScanBusy = false, false
			local function refreshObjectPositions()
				local positions = {}
				for index = #E.Objects, 1, -1 do
					local inst = E.Objects[index]
					if not inst or not inst.Parent then
						objectSet[inst] = nil
						table.remove(E.Objects, index)
					else
						local okp, position = pcall(function()
							return inst:IsA("Model") and inst:GetPivot().Position or inst.Position
						end)
						if okp and position then positions[#positions + 1] = position end
					end
				end
				E.ObjPos = positions
			end
			local function addObject(inst)
				if not inst or objectSet[inst] then return end
				if not (inst:IsA("Model") or inst:IsA("BasePart")) or not matchName(inst) then return end
				local parent = inst.Parent
				if parent and parent:IsA("Model") and matchName(parent) then return end
				objectSet[inst] = true
				E.Objects[#E.Objects + 1] = inst
				if not objectScanBusy then refreshObjectPositions() end
			end
			local function removeObject(inst)
				if not objectSet[inst] then return end
				objectSet[inst] = nil
				for index = #E.Objects, 1, -1 do
					if E.Objects[index] == inst then table.remove(E.Objects, index); break end
				end
				if not objectScanBusy then refreshObjectPositions() end
			end
			local objectAddedConnection = workspace.DescendantAdded:Connect(addObject)
			local objectRemovingConnection = workspace.DescendantRemoving:Connect(removeObject)
			E.ObjectConnections = {objectAddedConnection, objectRemovingConnection}
			local function scanOnce()
				if objectScanInitialized or objectScanBusy then return end
				objectScanBusy = true
				task.spawn(function()
					local count = 0
					pcall(function()
						for _, inst in ipairs(workspace:GetDescendants()) do
							addObject(inst)
							count += 1
							if count % 1800 == 0 then task.wait() end
						end
					end)
					refreshObjectPositions()
					objectScanInitialized = true
					objectScanBusy = false
				end)
			end
			task.spawn(function()
				while not unloaded do
					if E.UseObjectGuard and Parry.Enabled then
						scanOnce()
						if objectScanInitialized then break end
					end
					task.wait(1)
				end
			end)
			local function flat(v) return Vector3.new(v.X, 0, v.Z) end

			E.NearCache = setmetatable({}, { __mode = "k" })
			function E.NearObjectAction(model, playerRoot, strict)
				local now = tick()
				local c = E.NearCache[model]
				if c and c.strict == (strict == true) and now - c.t < 0.1 then return c.v end
				local result = false
				local kr = model and model:FindFirstChild("HumanoidRootPart")
				local poss = E.ObjPos
				if kr and playerRoot and poss and #poss > 0 then
					local look = flat(kr.CFrame.LookVector)
					if look.Magnitude >= 0.05 then
						look = look.Unit
						local kp = kr.Position
						local toMe = flat(playerRoot.Position - kp)
						local meDist = toMe.Magnitude
						local meDot = meDist > 0.1 and look:Dot(toMe.Unit) or 1
						if strict or meDist > 5 then
							for i = 1, #poss do
								local pos = poss[i]
								local dx, dz = pos.X - kp.X, pos.Z - kp.Z
								local d2 = dx * dx + dz * dz
								if d2 <= 36 and d2 > 0.01 then
									local d = math.sqrt(d2)
									local objDot = (look.X * dx + look.Z * dz) / d
									if objDot > 0.75 and (meDot < 0.6 or (d <= 4 and meDist > d + 1.5)) then
										result = true
										break
									end
								end
							end
						end
					end
				end
				E.NearCache[model] = { t = now, v = result, strict = strict == true }
				return result
			end

			function E.ReadCD(client)
				local function scan(t)
					for k, v in pairs(t) do
						if type(k) == "string" and type(v) == "number" and v >= 0.2 and v <= 30 then
							local n = string.lower(k)
							if n:find("cool", 1, true) and not n:find("until", 1, true)
								and not n:find("last", 1, true) and not n:find("tick", 1, true)
								and not n:find("time", 1, true) then return v end
						end
					end
				end
				if type(client) == "table" then
					local ok, v = pcall(scan, client)
					if ok and v then return v end
					local mt = getmetatable(client)
					if type(mt) == "table" and type(mt.__index) == "table" then
						ok, v = pcall(scan, mt.__index)
						if ok and v then return v end
					end
				end
				local tool = EDGE_GetParryTool()
				if typeof(tool) == "Instance" then
					local ok, attrs = pcall(function() return tool:GetAttributes() end)
					if ok and type(attrs) == "table" then
						local v = scan(attrs)
						if v then return v end
					end
				end
				return nil
			end
			function E.GetCD(client)
				if E.LearnedCD then return E.LearnedCD end
				return E.ReadCD(client) or 0.8
			end
			function E.Observe()
				local c = EDGE_FindParryClient(true)
				if not c then return end
				local on = c.isParryOnCooldown and true or false
				if on and not E.ObsOn then
					E.ObsOn, E.ObsT0, E.FlagWorks = true, tick(), true
				elseif not on and E.ObsOn then
					E.ObsOn = false
					local d = tick() - (E.ObsT0 or tick())
					if d > 0.1 and d < 30 then E.LearnedCD = d * 0.9 end
				end
			end

			function E.ParryReady()
				if tick() < (E.CDUntil or 0) then return false end
				local client = EDGE_FindParryClient(true)
				if not client then return false end
				if client.isParryOnCooldown or client.isParryResolving then return false end
				return true
			end

			function E.Gate()
				local now = tick()
				if now < (E.CDUntil or 0) then return false end
				if now - (E.LastSuccess or 0) < 0.03 then return false end
				local client = EDGE_FindParryClient(true)
				if client and (client.isParryOnCooldown or client.isParryResolving) then
					return false
				end
				return true
			end
		end

		local function EDGE_KillerDoingObjectAction(model, currentTrack)
			local okAttrs, attrs = pcall(function() return model:GetAttributes() end)
			if okAttrs and type(attrs) == "table" then
				for name, value in pairs(attrs) do
					if value == true then
						local n = string.lower(tostring(name))
						if EDGE_IsActionFlagName(n) or n:find("^is") then
							for _, word in ipairs(EDGE_KillerAttrWords) do
								if n:find(word, 1, true) then return true end
							end
						end
					end
				end
			end
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
			if animator then
				local okTracks, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
				if okTracks and tracks then
					for _, playing in ipairs(tracks) do
						if playing ~= currentTrack then
							local priority
							pcall(function() priority = playing.Priority end)
							if priority == Enum.AnimationPriority.Action or priority == Enum.AnimationPriority.Action2
								or priority == Enum.AnimationPriority.Action3 or priority == Enum.AnimationPriority.Action4 then
								local label = EDGE_TrackLabel(playing)
								for _, word in ipairs(EDGE_KillerObjectWords) do
									if label:find(word, 1, true) then return true end
								end
							end
						end
					end
				end
			end
			return false
		end

		EDGE_ParryEngine.ObjCache = setmetatable({}, { __mode = "k" })
		function EDGE_ParryEngine.ObjectActionCached(model, track)
			local now = tick()
			local c = EDGE_ParryEngine.ObjCache[model]
			if c and now - c.t < 0.1 then return c.v end
			local v = EDGE_KillerDoingObjectAction(model, track) and true or false
			EDGE_ParryEngine.ObjCache[model] = { t = now, v = v }
			return v
		end

		local function EDGE_KillerStunned(model)
			if not model then return false end
			local function stunAttr(inst)
				if not inst then return false end
				local ok, attrs = pcall(function() return inst:GetAttributes() end)
				if not ok or type(attrs) ~= "table" then return false end
				for name, value in pairs(attrs) do
					local n = string.lower(tostring(name))
					if n:find("stun", 1, true) or n:find("dizzy", 1, true) or n:find("paralyz", 1, true) then
						if value == true or (type(value) == "number" and value > 0) then return true end
					end
				end
				return false
			end
			if stunAttr(model) then return true end
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if stunAttr(humanoid) or stunAttr(model:FindFirstChild("CheckInterractable")) then return true end
			local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
			if animator then
				local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
				if ok and tracks then
					for _, playing in ipairs(tracks) do
						local label = EDGE_TrackLabel(playing)
						if label:find("stun", 1, true) or label:find("dizzy", 1, true) then return true end
					end
				end
			end
			return false
		end

		EDGE_ParryEngine.VelTrack = setmetatable({}, { __mode = "k" })
		function EDGE_ParryEngine.SampleVel(model, root)
			if not model or not root then return end
			local now = tick()
			local e = EDGE_ParryEngine.VelTrack[model]
			if e and now > e.t then
				local v = (root.Position - e.pos) / (now - e.t)
				e.vel = e.vel and (e.vel * 0.4 + v * 0.6) or v
				e.pos, e.t = root.Position, now
			elseif not e then
				EDGE_ParryEngine.VelTrack[model] = { pos = root.Position, t = now, vel = Vector3.zero }
			end
		end
		function EDGE_ParryEngine.BestVel(model, root)
			local assembly = root and root.AssemblyLinearVelocity or Vector3.zero
			local e = EDGE_ParryEngine.VelTrack[model]
			if e and e.vel and tick() - e.t < 0.3 and e.vel.Magnitude > assembly.Magnitude then return e.vel end
			return assembly
		end

		local function EDGE_ParryInRange(killerRoot, playerRoot, vel, isLunge, isOptional, ignoreFace)
			if not killerRoot or not playerRoot or not Parry.Enabled then return false end
			if ignoreFace then
				local range = math.clamp(tonumber(Parry.Range) or 14, 5, 35)
					+ math.clamp(tonumber(Parry.ReachBonus) or 0, 0, 10)
				local dx = killerRoot.Position.X - playerRoot.Position.X
				local dz = killerRoot.Position.Z - playerRoot.Position.Z
				return math.sqrt(dx * dx + dz * dz) <= range
			end
			return EDGE_InRangeAndFacing(killerRoot, playerRoot, nil, isLunge, isOptional, 0)
		end

		function EDGE_ParryEngine.FakeHitBlockedV2() return false end

		local function EDGE_HandleAttackTrack(animTrack, model)
	        if controlState[KEYS.enabled] ~= true or not Parry.Enabled or not animTrack or not model or not model.Parent then return end
			local animationId = EDGE_AnimationId(animTrack)
			if animationId == "" or EDGE_IgnoredParryAnimationIds[animationId] then return end
			if VD_NO_PARRY_ANIMS[animationId] then return end

			local modelName = string.lower(tostring(model.Name or ""))
			if modelName:find("veil", 1, true) then
				local trackName = ""
				pcall(function() trackName = string.lower(tostring(animTrack.Name or "")) end)
				local animationName = ""
				pcall(function() animationName = string.lower(tostring(animTrack.Animation and animTrack.Animation.Name or "")) end)
				local label = trackName .. " " .. animationName
				if label:find("spear", 1, true) or label:find("throw", 1, true)
					or label:find("charge", 1, true) then return end
			end

			local optionalAttack = VD_OPTIONAL_ATTACK_ANIMS[animationId]
			local skipFlag = optionalAttack ~= nil and VD_SkipParryOptions[animationId] == true
			local knownAttack = EDGE_KillerAttackIds[animationId] == true
				or (optionalAttack ~= nil and optionalAttack.Default == true)
			if not knownAttack then return end

			-- Use Kinon's shorter observation window so stale tracks are less likely
			-- to be treated as a fresh attack.
			local function timeLimit(killerRootX)
				return 0.55
			end
			local okTime, timePosition = pcall(function() return animTrack.TimePosition or 0 end)
			if okTime and timePosition > timeLimit(model:FindFirstChild("HumanoidRootPart")) then return end

			-- AnimationPlayed and the initial GetPlayingAnimationTracks scan can
			-- observe the same track nearly together. Process that track only once.
			local debounce = EDGE_ParryEngine.TrackDebounce
			local now = tick()
			if debounce[animTrack] and now < debounce[animTrack] then return end
			debounce[animTrack] = now + 0.60

			do
				local playerRoot0 = getRoot()
				local killerRoot0 = model:FindFirstChild("HumanoidRootPart")
				if skipFlag and playerRoot0 and killerRoot0 and (killerRoot0.Position - playerRoot0.Position).Magnitude <= EDGE_SKIP_PARRY_RANGE then return end
				if playerRoot0 and killerRoot0 then
					local vel0 = nil
					local pass0 = EDGE_ParryInRange(killerRoot0, playerRoot0, vel0, EDGE_LungeAnimationIds[animationId] == true, optionalAttack ~= nil, true)
					if pass0 and not EDGE_ParryEngine.FakeHitBlockedV2(animTrack, killerRoot0, playerRoot0, vel0)
						and EDGE_TryParry("Instant " .. animationId, killerRoot0, true) then return end
				end
			end

			local parryGeneration = Parry.Generation
			task.spawn(function()
				local startTime = tick()
				local lastPos, lastT, vel
				do
					local r0 = model:FindFirstChild("HumanoidRootPart")
					local v0 = r0 and EDGE_ParryEngine.BestVel(model, r0)
					if v0 and v0.Magnitude > 0.5 then vel = v0 end
				end
				local firstPass = true
				repeat
	                if unloaded or controlState[KEYS.enabled] ~= true or not Parry.Enabled or parryGeneration ~= Parry.Generation or not animTrack.IsPlaying then break end
					local currentTime = 0
					pcall(function() currentTime = animTrack.TimePosition or 0 end)
					local playerRoot = getRoot()
					local killerRoot = model:FindFirstChild("HumanoidRootPart")
					if currentTime > timeLimit(killerRoot) then break end
					if killerRoot then
						local nowT = tick()
						local pos = killerRoot.Position
						if lastPos and nowT > lastT then
							local v = (pos - lastPos) / (nowT - lastT)
							vel = vel and (vel * 0.5 + v * 0.5) or v
						end
						lastPos, lastT = pos, nowT
					end
					if skipFlag and playerRoot and killerRoot and (killerRoot.Position - playerRoot.Position).Magnitude <= EDGE_SKIP_PARRY_RANGE then break end
					if playerRoot and killerRoot and (firstPass or EDGE_ParryEngine.Gate()) then
						local pass = EDGE_ParryInRange(killerRoot, playerRoot, vel, EDGE_LungeAnimationIds[animationId] == true, optionalAttack ~= nil, tick() - startTime < 0.15)
						if pass and not EDGE_ParryEngine.FakeHitBlockedV2(animTrack, killerRoot, playerRoot, vel) then
							local wasFirst = firstPass
							firstPass = false
							if EDGE_TryParry("Animation " .. animationId, killerRoot, wasFirst) then return end
						end
					end
					RunService.PreSimulation:Wait()
				until tick() - startTime >= 0.55
			end)
		end

		local function EDGE_HookAnimator(animator, model)
			if not animator or EDGE_ParryEngine.SeenAnimators[animator] then return end
			EDGE_ParryEngine.SeenAnimators[animator] = true
			local ok, connection = pcall(function()
				return animator.AnimationPlayed:Connect(function(animTrack)
					pcall(EDGE_HandleAttackTrack, animTrack, model)
				end)
			end)
			if ok and connection then trackConnection(connection) end
			pcall(function()
				for _, playingTrack in ipairs(animator:GetPlayingAnimationTracks()) do
					task.spawn(EDGE_HandleAttackTrack, playingTrack, model)
				end
			end)
		end

		local function EDGE_HookKillerModel(model)
			if not model or EDGE_ParryEngine.SeenModels[model] then return end
			EDGE_ParryEngine.SeenModels[model] = true
			local function hookChild(child)
				if child:IsA("Humanoid") then
					local animator = child:FindFirstChildOfClass("Animator")
					if animator then EDGE_HookAnimator(animator, model) end
					trackConnection(child.ChildAdded:Connect(function(newChild)
						if newChild:IsA("Animator") then EDGE_HookAnimator(newChild, model) end
					end))
				end
			end
			for _, child in ipairs(model:GetChildren()) do pcall(hookChild, child) end
			trackConnection(model.ChildAdded:Connect(function(child) pcall(hookChild, child) end))
		end

		trackConnection(Players.PlayerAdded:Connect(function(player)
			if player == LP then return end
			trackConnection(player.CharacterAdded:Connect(function(character)
				task.defer(function()
					if character and EDGE_IsKillerModel(character) then EDGE_HookKillerModel(character) end
				end)
			end))
		end))
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LP then
				trackConnection(player.CharacterAdded:Connect(function(character)
					task.defer(function()
						if character and EDGE_IsKillerModel(character) then EDGE_HookKillerModel(character) end
					end)
				end))
			end
		end

		task.spawn(function()
			while not unloaded do
				if Parry.Enabled then
					local tool = EDGE_GetParryTool()
					if LP.Character and not tool and not EDGE_ParryEngine.WarnedMissingTool then
						EDGE_ParryEngine.WarnedMissingTool = true
					elseif tool then
						EDGE_ParryEngine.WarnedMissingTool = false
						if EDGE_ParryEngine.LastTool ~= tool then
							local hadTool = EDGE_ParryEngine.LastTool ~= nil
							EDGE_ParryEngine.LastTool = tool
							if hadTool then EDGE_ParryEngine.Rearm() end
						end
						if not EDGE_ParryEngine.ActiveClient then pcall(EDGE_FindParryClient) end
					end
					local playerRoot = getRoot()
					for _, model in ipairs(EDGE_GetKillerModels()) do
						pcall(EDGE_HookKillerModel, model)
						local killerRoot = model:FindFirstChild("HumanoidRootPart")
						pcall(EDGE_ParryEngine.SampleVel, model, killerRoot)
						if playerRoot and killerRoot and (killerRoot.Position - playerRoot.Position).Magnitude <= 100 then
							if typeof(tool) == "Instance" and tool:IsA("Tool") and tool.Parent ~= LP.Character
								and tick() - (EDGE_ParryEngine.LastEquip or 0) > 0.3 then
								local holdingOther = false
								local ownChar = LP.Character
								if ownChar then
									for _, c in ipairs(ownChar:GetChildren()) do
										if c:IsA("Tool") and c ~= tool then holdingOther = true break end
									end
								end
								if not holdingOther then
									EDGE_ParryEngine.LastEquip = tick()
									local humanoid = getHumanoid()
									if humanoid then pcall(function() humanoid:EquipTool(tool) end) end
								end
							end
							local killerHumanoid = model:FindFirstChildOfClass("Humanoid")
							local animator = killerHumanoid and killerHumanoid:FindFirstChildOfClass("Animator")
							if animator then EDGE_HookAnimator(animator, model) end
						end
					end
					pcall(EDGE_ParryEngine.Observe)
					task.wait(0.02)
				else
					task.wait(0.35)
				end
			end
		end)

	    local circlePart, ringAdorn, ringSpin, ringFill, ringDashes
	    local ringRadius, ringStart, ringPixels = nil, 0, 20
	    local DASH_COUNT = 40
	    local INTRO_TIME = 1.1
	    local function destroyCircle()
	        if ringAdorn then
	            pcall(function() ringAdorn:Destroy() end)
	            ringAdorn = nil
	        end
	        if circlePart then
	            pcall(function() circlePart:Destroy() end)
	            circlePart = nil
	        end
	        ringSpin, ringFill, ringDashes, ringRadius = nil, nil, nil, nil
	    end
	    local function buildRing()
	        ringAdorn = Instance.new("SurfaceGui")
	        ringAdorn.Name = "EdgeHubRangeRing"
	        ringAdorn.Face = Enum.NormalId.Top
	        ringAdorn.LightInfluence = 0
	        ringAdorn.AlwaysOnTop = false
	        ringAdorn.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	        ringAdorn.Adornee = circlePart
	        ringSpin = Instance.new("Frame")
	        ringSpin.Name = "Spin"
	        ringSpin.AnchorPoint = Vector2.new(0.5, 0.5)
	        ringSpin.Position = UDim2.fromScale(0.5, 0.5)
	        ringSpin.Size = UDim2.fromScale(1, 1)
	        ringSpin.BackgroundTransparency = 1
	        ringSpin.BorderSizePixel = 0
	        ringSpin.Parent = ringAdorn
	        ringFill = Instance.new("Frame")
	        ringFill.Name = "Fill"
	        ringFill.AnchorPoint = Vector2.new(0.5, 0.5)
	        ringFill.Position = UDim2.fromScale(0.5, 0.5)
	        ringFill.Size = UDim2.fromScale(1, 1)
	        ringFill.BorderSizePixel = 0
	        ringFill.BackgroundTransparency = 1
	        ringFill.Parent = ringSpin
	        local round = Instance.new("UICorner")
	        round.CornerRadius = UDim.new(0.5, 0)
	        round.Parent = ringFill
	        ringDashes = {}
	        for i = 1, DASH_COUNT do
	            local dash = Instance.new("Frame")
	            dash.Name = "Dash"
	            dash.AnchorPoint = Vector2.new(0.5, 0.5)
	            dash.BorderSizePixel = 0
	            dash.BackgroundTransparency = 0.05
	            dash.Parent = ringSpin
	            ringDashes[i] = dash
	        end
	        ringAdorn.Parent = circlePart
	        ringStart = os.clock()
	        ringRadius = nil
	    end
	    local function updateCircle()
	        if not Parry.CircleVisible or not Parry.Enabled then
	            destroyCircle()
	            return
	        end
	        local root = getRoot()
	        if not root then
	            destroyCircle()
	            return
	        end
	        local parent = workspace.CurrentCamera or workspace
	        if not circlePart or not circlePart.Parent then
	            circlePart = Instance.new("Part")
	            circlePart.Name = "EdgeHubRangeCircle"
	            circlePart.Anchored = true
	            circlePart.CanCollide = false
	            circlePart.CanQuery = false
	            circlePart.CanTouch = false
	            circlePart.CastShadow = false
	            circlePart.Transparency = 1
	            if ringAdorn then pcall(function() ringAdorn:Destroy() end) end
	            ringAdorn, ringSpin, ringFill, ringDashes, ringRadius = nil, nil, nil, nil, nil
	        end
	        if circlePart.Parent ~= parent then circlePart.Parent = parent end
	        local radius = math.clamp(tonumber(Parry.Range) or 14, 5, 35)
	        if not ringAdorn or not ringAdorn.Parent then buildRing() end
	        if ringRadius ~= radius then
	            ringRadius = radius
	            ringPixels = math.clamp(900 / (radius * 2), 6, 50)
	            circlePart.Size = Vector3.new(radius * 2, 0.05, radius * 2)
	            ringAdorn.PixelsPerStud = ringPixels
	        end
	        local color = Parry.RangeColor
	        local age = os.clock() - ringStart
	        local t = math.clamp(age / INTRO_TIME, 0, 1)
	        local ease = 1 - (1 - t) ^ 3
	        local scale = 0.04 + 0.96 * ease
	        local diameterPx = radius * 2 * ringPixels
	        local thick = math.max(3, ringPixels * 0.22) / math.max(scale, 0.2)
	        local fraction = 1 - 0.5 * ease
	        local slot = 2 * math.pi / DASH_COUNT
	        local lenScale = 0.5 * slot * fraction * 1.02
	        ringSpin.Size = UDim2.fromScale(scale, scale)
	        ringSpin.Rotation = (age * (t < 1 and (1 - ease) * 540 + 25 or 25)) % 360
	        if t < 1 then
	            ringSpin.Rotation = (ease * 540 + age * 25) % 360
	        end
	        ringFill.BackgroundColor3 = color
	        ringFill.BackgroundTransparency = math.clamp(0.25 + 0.75 * ease, 0, 1)
	        for i = 1, DASH_COUNT do
	            local dash = ringDashes[i]
	            local a = (i - 1) * slot
	            dash.Position = UDim2.fromScale(0.5 + 0.5 * math.cos(a), 0.5 + 0.5 * math.sin(a))
	            dash.Size = UDim2.new(lenScale, 0, 0, math.min(thick, diameterPx * 0.05))
	            dash.Rotation = math.deg(a) + 90
	            dash.BackgroundColor3 = color
	        end
	        local humanoid = getHumanoid()
	        local drop = math.max(3, (humanoid and humanoid.HipHeight or 2) + root.Size.Y / 2)
	        circlePart.CFrame = CFrame.new(root.Position - Vector3.new(0, drop - 0.05, 0))
	    end
	    trackConnection(RunService.RenderStepped:Connect(function()
	        if unloaded then return end
	        pcall(updateCircle)
	    end))

	    local listeners = {}
	    local function sync()
	        local function get(key, default)
	            local value = controlState[key]
	            if value == nil then return default end
	            return value
	        end
	        local nextEnabled = get(KEYS.enabled, false) == true
	        if not nextEnabled then Parry.Generation += 1 end
	        Parry.Enabled = nextEnabled
	        if nextEnabled then pcall(disableParryV1FromV2) end
	        if nextEnabled and not EDGE_ParryEngine.ActiveClient then
	            -- Warm the client cache; actual getgc waits until the dagger is ready.
	            EDGE_ParryEngine.ReadyScanPending = true
	            EDGE_ParryEngine.ForceScan = true
	            task.defer(function()
	                if not unloaded and Parry.Enabled then pcall(EDGE_FindParryClient) end
	            end)
	        end
	        local showFloating = get("Survivor|AUTO PARRY|Show Floating Shortcut", false) == true
	        if autoParryFloatingButton and autoParryFloatingButton.Parent then
	            autoParryFloatingButton.Visible = showFloating
	            autoParryFloatingDot.BackgroundColor3 = nextEnabled and Color3.fromRGB(235, 237, 241) or C.Dim
	            autoParryFloatingState.Text = nextEnabled and "ON" or "OFF"
	            autoParryFloatingState.TextColor3 = nextEnabled and C.White or C.Dim
	            autoParryFloatingOutline.Transparency = nextEnabled and 0.45 or 0.82
	            autoParryFloatingButton.BackgroundTransparency = nextEnabled and 0.22 or 0.3
	        end
	        Parry.AggressiveMode = get(KEYS.legit, false) == true
	        Parry.FaceSensitivity = math.clamp(tonumber(get(KEYS.face, 6)) or 6, 0, 10)
	        Parry.CircleVisible = get(KEYS.show, false) == true
	        Parry.Range = math.clamp(tonumber(get(KEYS.range, 14)) or 14, 5, 35)
	        Parry.RangeColor = hexToColor(get(KEYS.color, "FFFFFF"))
	        local skipSet = get(KEYS.skip, {})
	        if type(skipSet) ~= "table" then skipSet = {} end
	        for id, info in pairs(VD_OPTIONAL_ATTACK_ANIMS) do
	            VD_SkipParryOptions[id] = skipSet[info.Name] == true
	        end
	        for _, listener in ipairs(listeners) do
	            pcall(listener)
	        end
	    end

	    local skipOptions = {}
	    for _, info in pairs(VD_OPTIONAL_ATTACK_ANIMS) do
	        table.insert(skipOptions, info.Name)
	    end
	    table.sort(skipOptions)

	    local function destroy()
	        Parry.Generation += 1
	        Parry.Enabled = false
	        Parry.CircleVisible = false
	        destroyCircle()
	        local objectConnections = EDGE_ParryEngine.ObjectConnections
	        if type(objectConnections) == "table" then
	            for _, connection in ipairs(objectConnections) do
	                pcall(function() connection:Disconnect() end)
	            end
	            EDGE_ParryEngine.ObjectConnections = nil
	        end
	        local killerConnections = EDGE_ParryEngine.KillerCacheConnections
	        if type(killerConnections) == "table" then
	            for _, connection in ipairs(killerConnections) do pcall(function() connection:Disconnect() end) end
	            table.clear(killerConnections)
	        end
	    end

	    sync()
	    return {
	        Parry = Parry,
	        Sync = sync,
	        Destroy = destroy,
	        SkipOptions = skipOptions,
	        OnSync = function(listener) table.insert(listeners, listener) end,
	        ParryEngine = EDGE_ParryEngine
	    }
	end)()

	local SkillBot = (function()
	    local LP = player
	    local VIM = game:GetService("VirtualInputManager")
	    local ReplicatedStorage = game:GetService("ReplicatedStorage")
	    local KEYS = {
	        gen = "Survivor|AUTO SKILL CHECK|Auto Skill Check Generator",
	        mode = "Survivor|AUTO SKILL CHECK|Generator Mode",
	        ksMode = "Survivor|AUTO SKILL CHECK|KS Mode",
	        trap = "Survivor|AUTO SKILL CHECK|Auto Skill Check Beartrap",
	        trapMode = "Survivor|AUTO SKILL CHECK|Beartrap Mode",
	    }
	    local Cfg = {gen = false, mode = "Legit", ksMode = "Legit", trap = false, trapMode = "Legit"}
	    local GUI_NAMES = {"SkillCheckPromptGui", "SkillCheckPromptGui-con"}
	    local busy = false
	    local busySince = 0
	    local genConn, trapConn
	    local activeLine, activeRot
	    local hookDone = false
	    local genCache = {}
	    local genCacheSet = setmetatable({}, {__mode = "k"})
	    local genCacheInitialized, genCacheBusy = false, false
	    local genCacheConnections = {}
	    local method = 1
	    local failCount = 0
	    local promptAt, promptTarget
	    local ksConnection
	    local ksHookStarted = false
	    local ksPending = false
	    local ksPendingAt = 0
	    local ksForcedCheck, ksForcedGoal

	    local function hookKingScourge()
	        if ksHookStarted then return end
	        ksHookStarted = true
	        task.spawn(function()
	            local ok, startRemote = pcall(function()
	                local remotes = ReplicatedStorage:WaitForChild("Remotes", 10)
	                if not remotes then return nil end
	                local killerPerks = remotes:WaitForChild("KillerPerks", 5)
	                if not killerPerks then return nil end
	                local kingScourge = killerPerks:WaitForChild("kingscourge", 5)
	                if not kingScourge then return nil end
	                return kingScourge:WaitForChild("KingScourgeStart", 5)
	            end)
	            if ok and startRemote and startRemote:IsA("RemoteEvent") and not unloaded then
	                ksConnection = startRemote.OnClientEvent:Connect(function()
	                    ksPending = true
	                    ksPendingAt = os.clock()
	                end)
	            end
	        end)
	    end

	    local function installHook()
	        if hookDone then return end
	        hookDone = true
	        pcall(function()
	            if hookmetamethod then
	                local orig
	                orig = hookmetamethod(game, "__index", newcclosure(function(self, key)
	                    if key == "Rotation" and activeLine and self == activeLine and activeRot
	                        and not (checkcaller and checkcaller()) then
	                        return activeRot
	                    end
	                    return orig(self, key)
	                end))
	            end
	        end)
	    end


	    local instantRemoteHookInstalled = false
	    local function installInstantRemoteHook()
	        if instantRemoteHookInstalled then return end
	        if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return end
	        local wrap = type(newcclosure) == "function" and newcclosure or function(fn) return fn end
	        local oldNamecall
	        local ok = pcall(function()
	            oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
	                local method = getnamecallmethod()
	                if not unloaded and method == "FireServer" and typeof(self) == "Instance"
	                    and self.ClassName == "RemoteEvent" then
	                    local caller = false
	                    if type(checkcaller) == "function" then
	                        pcall(function() caller = checkcaller() == true end)
	                    end
	                    if not caller then
	                        local remoteName = self.Name
	                        if Cfg.gen and Cfg.mode == "Instant" then
	                            if remoteName == "SkillCheckFailEvent" then
	                                local valid = self.Parent and (self.Parent:FindFirstChild("Skillcheckvalidated")
	                                    or self.Parent:FindFirstChild("SkillCheckResultEvent"))
	                                if valid and valid:IsA("RemoteEvent") then
	                                    return oldNamecall(valid, true)
	                                end
	                                return nil
	                            elseif remoteName == "SkillCheckResultEvent" or remoteName == "Skillcheckvalidated" then
	                                local args = table.pack(...)
	                                args[1] = true
	                                return oldNamecall(self, table.unpack(args, 1, args.n))
	                            elseif remoteName == "KingScourgeHit" then
	                                local args = table.pack(...)
	                                for i = 1, args.n do
	                                    if type(args[i]) == "boolean" then args[i] = true end
	                                end
	                                return oldNamecall(self, table.unpack(args, 1, args.n))
	                            end
	                        end
	                        if Cfg.trap and Cfg.trapMode == "Instant" and remoteName == "TrapSkillResult" then
	                            local args = table.pack(...)
	                            for i = 1, args.n do
	                                if type(args[i]) == "boolean" then
	                                    args[i] = true
	                                elseif type(args[i]) == "string" then
	                                    local value = string.lower(args[i])
	                                    if value == "fail" or value == "miss" or value == "bad" then
	                                        args[i] = "Perfect"
	                                    end
	                                end
	                            end
	                            return oldNamecall(self, table.unpack(args, 1, args.n))
	                        end
	                    end
	                end
	                return oldNamecall(self, ...)
	            end))
	        end)
	        instantRemoteHookInstalled = ok and oldNamecall ~= nil
	    end

	    local function playerGui()
	        return LP:FindFirstChildOfClass("PlayerGui")
	    end

	    local function activeCheck()
	        local pg = playerGui()
	        if not pg then return nil end
	        for _, name in ipairs(GUI_NAMES) do
	            local gui = pg:FindFirstChild(name)
	            if gui and gui.Enabled ~= false then
	                local check = gui:FindFirstChild("Check")
	                if check and check.Visible then return check end
	            end
	        end
	        return nil
	    end

	    local function actionButton()
	        local pg = playerGui()
	        local mob = pg and pg:FindFirstChild("Survivor-mob")
	        local controls = mob and mob:FindFirstChild("Controls")
	        if not controls then return nil end
	        local action = controls:FindFirstChild("action")
	        if action and action:IsA("GuiObject") then return action end
	        return controls:FindFirstChild("check", true)
	    end

	    local function buttonCenter(button)
	        local pos, size = button.AbsolutePosition, button.AbsoluteSize
	        local ix, iy = 0, 0
	        local screen = button:FindFirstAncestorWhichIsA("ScreenGui")
	        if not (screen and screen.IgnoreGuiInset) then
	            local inset = GuiService:GetGuiInset()
	            ix, iy = inset.X, inset.Y
	        end
	        return pos.X + size.X * 0.5 + ix, pos.Y + size.Y * 0.5 + iy
	    end

	    local function pressStep(kind, button, visible)
	        if kind == 1 then
	            if visible and type(firesignal) == "function" then
	                return pcall(function()
	                    firesignal(button.MouseButton1Down)
	                    task.wait(0.005)
	                    firesignal(button.MouseButton1Up)
	                end)
	            end
	            return false
	        elseif kind == 2 then
	            if visible then
	                return pcall(function()
	                    local x, y = buttonCenter(button)
	                    local id = 8822 + math.random(1, 9999)
	                    VIM:SendTouchEvent(id, 0, x, y)
	                    task.wait(0.005)
	                    VIM:SendTouchEvent(id, 2, x, y)
	                end)
	            end
	            return false
	        end
	        pcall(function()
	            VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
	            task.wait(0.005)
	            VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
	        end)
	        return true
	    end

	    local PRESS_ORDERS = {{1, 2, 3}, {2, 3, 1}, {3, 1, 2}}

	    local methodChangedAt = 0
	    local function goalRotationOf(check)
	        local goal = check and check:FindFirstChild("Goal")
	        return goal and goal.Rotation or nil
	    end
	    local function press()
	        -- cara tekan yang berpindah gara-gara salah hitung dikembalikan ke cara utama setelah lama aman
	        if method ~= 1 and os.clock() - methodChangedAt > 25 then method = 1 end
	        local button = actionButton()
	        local visible = button and button:IsA("GuiObject") and button.Visible
	        local checkAtPress = activeCheck()
	        local goalAtPress = goalRotationOf(checkAtPress)
	        for _, kind in ipairs(PRESS_ORDERS[method]) do
	            if pressStep(kind, button, visible) then break end
	        end
	        task.delay(0.4, function()
	            if unloaded then return end
	            local now = activeCheck()
	            -- gagal tekan = skill check yang SAMA (target sama) masih tampil; skill check baru / sudah lewat bukan kegagalan cara tekan
	            if now and checkAtPress and now == checkAtPress and goalRotationOf(now) == goalAtPress then
	                failCount += 1
	                if failCount >= 3 then
	                    failCount = 0
	                    method = method % 3 + 1
	                    methodChangedAt = os.clock()
	                end
	            else
	                failCount = 0
	            end
	        end)
	        return true
	    end

	    local function inRange(lineRot, goalRot, minOff, maxOff)
	        local minA = (goalRot + minOff) % 360
	        local maxA = (goalRot + maxOff) % 360
	        if maxA < minA then return minA <= lineRot or lineRot <= maxA end
	        return minA <= lineRot and lineRot <= maxA
	    end

	    local function ping()
	        local value = 0.06
	        pcall(function()
	            local p = LP:GetNetworkPing()
	            if type(p) == "number" and p > 0 then value = p end
	        end)
	        return value
	    end

	    local function addGenerator(instance)
	        -- RepairProgress can replicate after the Model itself is added.
	        if not instance or not instance:IsA("Model") or string.lower(instance.Name) ~= "generator"
	            or genCacheSet[instance] then return end
	        genCacheSet[instance] = true
	        genCache[#genCache + 1] = instance
	    end

	    local function removeGenerator(instance)
	        if not genCacheSet[instance] then return end
	        genCacheSet[instance] = nil
	        for index = #genCache, 1, -1 do
	            if genCache[index] == instance then table.remove(genCache, index); break end
	        end
	    end

	    genCacheConnections[#genCacheConnections + 1] = workspace.DescendantAdded:Connect(addGenerator)
	    genCacheConnections[#genCacheConnections + 1] = workspace.DescendantRemoving:Connect(removeGenerator)

	    local function ensureGeneratorCache()
	        if genCacheInitialized or genCacheBusy then return end
	        genCacheBusy = true
	        task.spawn(function()
	            local count = 0
	            pcall(function()
	                for _, instance in ipairs(workspace:GetDescendants()) do
	                    addGenerator(instance)
	                    count += 1
	                    if count % 2000 == 0 then task.wait() end
	                end
	            end)
	            genCacheInitialized = true
	            genCacheBusy = false
	        end)
	    end

	    local function nearestProgress()
	        local character = LP.Character
	        local root = character and character:FindFirstChild("HumanoidRootPart")
	        if not root then return nil end
	        ensureGeneratorCache()
	        local best, bestDist
	        for index = #genCache, 1, -1 do
	            local generator = genCache[index]
	            if not generator or not generator.Parent then
	                if generator then removeGenerator(generator) else table.remove(genCache, index) end
	            else
	                local ok, pivot = pcall(function() return generator:GetPivot().Position end)
	                local progress = tonumber(generator:GetAttribute("RepairProgress"))
	                if ok and pivot and progress ~= nil then
	                    local distance = (pivot - root.Position).Magnitude
	                    if distance <= 25 and (not bestDist or distance < bestDist) then
	                        best, bestDist = generator, distance
	                    end
	                end
	            end
	        end
	        return best and tonumber(best:GetAttribute("RepairProgress")) or nil
	    end

	    local function trapVisible(check)
	        local perfect = check:FindFirstChild("TrapPerfect")
	        local goal = check:FindFirstChild("TrapGoal")
	        return (perfect and perfect.Visible) or (goal and goal.Visible) or false
	    end

	    local function genStep()
	        if unloaded or not Cfg.gen then return end
	        -- penjaga: kalau busy tersangkut (skill check gagal / kelewat / tertimpa skill check lain) lepaskan sendiri
	        if busy and os.clock() - busySince > 1.2 then
	            busy = false
	            activeLine, activeRot = nil, nil
	            promptAt, promptTarget = nil, nil
	        end
	        if busy then return end
	        local check = activeCheck()
	        if not check then
	            promptAt, promptTarget = nil, nil -- tidak ada skill check: buang sisa status skill check sebelumnya
	            ksForcedCheck, ksForcedGoal = nil, nil
	            if ksPending and os.clock() - ksPendingAt > 10 then ksPending = false end
	            return
	        end
	        local line = check:FindFirstChild("Line")
	        if not line then return end
	        local character = LP.Character
	        if trapVisible(check) or (character and (character:GetAttribute("Trapped") == true or character:GetAttribute("EscapingTrap") == true)) then return end
	        local goal = check:FindFirstChild("Goal")
	        if not goal then return end

	        if ksForcedCheck and (ksForcedCheck ~= check or ksForcedGoal ~= goal) then
	            ksForcedCheck, ksForcedGoal = nil, nil
	        end
	        if ksPending then
	            if os.clock() - ksPendingAt <= 10 then
	                ksForcedCheck, ksForcedGoal = check, goal
	            end
	            ksPending = false
	        end
	        local ksActive = ksForcedCheck == check and ksForcedGoal == goal

	        local mode = Cfg.mode
	        local useKsMode = ksActive
	        if not useKsMode then
	            local progress = nearestProgress()
	            useKsMode = progress ~= nil and progress >= 90
	        end
	        if useKsMode then
	            mode = Cfg.ksMode == "Normal" and "Normal" or "Legit"
	        end
	        if mode == "Instant" then
	            installHook()
	            if promptAt == nil or promptTarget ~= goal then
	                promptAt = os.clock()
	                promptTarget = goal
	            end
	            if os.clock() - promptAt < math.clamp(0.12 + ping() * 0.6, 0.14, 0.28) then return end
	            busy = true
	            busySince = os.clock()
	            local targetRot = (goal.Rotation + 109) % 360
	            activeLine, activeRot = line, targetRot
	            pcall(function() line.Rotation = targetRot end)
	            task.spawn(function()
	                local lock = true
	                local conn = RunService.RenderStepped:Connect(function()
	                    if lock and line and line.Parent then pcall(function() line.Rotation = targetRot end) end
	                end)
	                pcall(function()
	                    for _ = 1, 2 do
	                        line.Rotation = targetRot
	                        RunService.Heartbeat:Wait()
	                    end
	                    press()
	                end)
	                pcall(function()
	                    task.wait(0.1)
	                    lock = false
	                    conn:Disconnect()
	                    task.wait(0.15)
	                end)
	                lock = false
	                pcall(function() conn:Disconnect() end)
	                if activeLine == line then activeLine, activeRot = nil, nil end
	                promptAt, promptTarget = nil, nil
	                task.wait(0.12)
	                busy = false
	            end)
	            return
	        end
	        local lineRot, goalRot = line.Rotation % 360, goal.Rotation % 360
	        local minOff, maxOff = 102, 116
	        if mode == "Normal" then minOff, maxOff = 116, 140 end
	        if not inRange(lineRot, goalRot, minOff, maxOff) then return end
	        busy = true
	        busySince = os.clock()
	        task.spawn(function()
	            pcall(press)
	            task.wait(0.05)
	            busy = false
	        end)
	    end

	    local trapBusy = false
	    local trapCheck, trapLastRot, trapLastT, trapOmega, trapDt = nil, nil, nil, 0, 0.016
	    local function trapStep()
	        if unloaded or not Cfg.trap or trapBusy then return end
	        local check = activeCheck()
	        if not check then return end
	        local goal
	        for _, name in ipairs({"TrapPerfect", "TrapGoal"}) do
	            local obj = check:FindFirstChild(name)
	            if obj and obj.Visible then goal = obj break end
	        end
	        local line = check:FindFirstChild("Line")
	        if not goal or not line then return end
	        if Cfg.trapMode == "Instant" then
	            pcall(function() line.Rotation = goal.Rotation + 109 end)
	            trapBusy = true
	            task.spawn(function() pcall(press) task.wait(0.4) trapBusy = false end)
	        else
	            -- Legit: jarum bergerak cepat dan tombol baru tercatat beberapa milidetik setelah ditekan, jadi menunggu
	            -- jarum "sudah di dalam" jendela sering kelewat. Kecepatan sudut diukur tiap frame lalu tombol ditekan
	            -- sedikit SEBELUM pusat jendela (sebesar satu frame), dan frame yang terlewat tetap terdeteksi.
	            local now = os.clock()
	            local lineRot, goalRot = line.Rotation % 360, goal.Rotation % 360
	            local target = (goalRot + 109) % 360 -- pusat jendela 102..116
	            if trapCheck ~= check then trapCheck, trapLastRot, trapLastT, trapOmega = check, nil, nil, 0 end
	            local fire = inRange(lineRot, goalRot, 102, 116)
	            if trapLastRot then
	                local dt = now - trapLastT
	                if dt > 0.001 and dt < 0.5 then
	                    local d = ((lineRot - trapLastRot + 540) % 360) - 180 -- gerak bertanda sejak frame lalu
	                    local omega = d / dt
	                    trapDt = trapDt * 0.7 + dt * 0.3
	                    trapOmega = (trapOmega == 0) and omega or (trapOmega * 0.5 + omega * 0.5)
	                    local t = ((target - trapLastRot + 540) % 360) - 180 -- posisi pusat relatif frame lalu
	                    if (d > 0 and t >= 0 and t <= d) or (d < 0 and t <= 0 and t >= d) then fire = true end -- pusat terlewati antar frame
	                end
	            end
	            trapLastRot, trapLastT = lineRot, now
	            if not fire and math.abs(trapOmega) > 20 then
	                -- tekan diproses paling lambat di frame berikutnya, jadi lead = satu frame (bukan ping)
	                local lead = math.clamp(trapDt, 0.008, 0.05)
	                local toTarget = ((target - lineRot + 540) % 360) - 180
	                local ahead = trapOmega > 0 and toTarget or -toTarget -- positif jika jarum menuju pusat
	                if ahead > 0 and ahead <= math.abs(trapOmega) * lead then fire = true end
	            end
	            if fire then
	                trapBusy = true
	                trapCheck, trapLastRot = nil, nil
	                task.spawn(function() pcall(press) task.wait(0.4) trapBusy = false end)
	            end
	        end
	    end

	    local function stop(which)
	        if which == "gen" and genConn then genConn:Disconnect() genConn = nil end
	        if which == "trap" and trapConn then trapConn:Disconnect() trapConn = nil end
	    end

	    local function sync()
	        local function get(key, default)
	            local value = controlState[key]
	            if value == nil then return default end
	            return value
	        end
	        Cfg.gen = get(KEYS.gen, false) == true
	        Cfg.mode = tostring(get(KEYS.mode, "Legit"))
	        Cfg.ksMode = tostring(get(KEYS.ksMode, "Legit"))
	        if Cfg.ksMode ~= "Legit" and Cfg.ksMode ~= "Normal" then Cfg.ksMode = "Legit" end
	        Cfg.trap = get(KEYS.trap, false) == true
	        Cfg.trapMode = tostring(get(KEYS.trapMode, "Legit"))
	        if Cfg.gen and not genConn then
	            genConn = RunService.Heartbeat:Connect(function() pcall(genStep) end)
	        elseif not Cfg.gen then
	            stop("gen")
	            busy = false
	        end
	        if Cfg.trap and not trapConn then
	            trapConn = RunService.RenderStepped:Connect(function() pcall(trapStep) end)
	        elseif not Cfg.trap then
	            stop("trap")
	            trapBusy = false
	        end
	        if Cfg.mode == "Instant" or Cfg.trapMode == "Instant" then installHook() end
	        if (Cfg.gen and Cfg.mode == "Instant") or (Cfg.trap and Cfg.trapMode == "Instant") then
	            installInstantRemoteHook()
	        end
	        if Cfg.gen then hookKingScourge() end
	    end

	    local function destroy()
	        Cfg.gen, Cfg.trap = false, false
	        stop("gen")
	        stop("trap")
	        activeLine, activeRot = nil, nil
	        ksPending, ksForcedCheck, ksForcedGoal = false, nil, nil
	        if ksConnection then pcall(function() ksConnection:Disconnect() end); ksConnection = nil end
	        for _, connection in ipairs(genCacheConnections) do pcall(function() connection:Disconnect() end) end
	        table.clear(genCacheConnections)
	    end

	    sync()
	    return {Sync = sync, Destroy = destroy, Keys = KEYS}
	end)()

	local SilentGun = (function()
	    local LP = player
	    local unloaded = false
	    local State, Hooks = {}, {}
	    local trackedConnections = {}
	    local function track(connection)
	        table.insert(trackedConnections, connection)
	        return connection
	    end

	    local function getTOFGunPart(ch)
	    	local tool = ch and ch:FindFirstChild("Twist of Fate", true)
	    	if not tool then return nil end

	    	local rightArm = tool:FindFirstChild("Right Arm", true)
	    	if rightArm then
	    		for _, name in ipairs({ "gun", "EmperorGun" }) do
	    			local gun = rightArm:FindFirstChild(name)
	    			if gun then
	    				if gun:IsA("BasePart") then return gun end
	    				local part = gun:FindFirstChildWhichIsA("BasePart", true)
	    				if part then return part end
	    			end
	    		end
	    	end

	    	if tool:IsA("BasePart") then return tool end
	    	return tool:FindFirstChildWhichIsA("BasePart", true)
	    end

	    local function getTOFLaserOrigin(ch)
	    	local gunPart = getTOFGunPart(ch)
	    	if not gunPart then return nil end
	    	-- pakai attachment moncong kalau ada (lebih akurat daripada pusat part -> laser tidak miring ke samping)
	    	local root = gunPart.Parent
	    	for _, holder in ipairs({ gunPart, root }) do
	    		if holder then
	    			for _, d in ipairs(holder:GetDescendants()) do
	    				if d:IsA("Attachment") then
	    					local n = d.Name:lower()
	    					if n:find("muzzle", 1, true) or n:find("barrel", 1, true) or n:find("firepoint", 1, true)
	    						or n:find("shoot", 1, true) or n:find("tip", 1, true) or n:find("bullet", 1, true) then
	    						return d.WorldPosition
	    					end
	    				end
	    			end
	    		end
	    	end
	    	return gunPart.Position
	    end

	    State.Motion = {}
	    do
	    	local M = State.Motion
	    	local exp = math.exp
	    	function M.Regress(list, tn, window, tau)
	    		if not list then return nil end
	    		local sw, sdt, sdt2, n = 0, 0, 0, 0
	    		local sp, sdtp = Vector3.zero, Vector3.zero
	    		for i = #list, 1, -1 do
	    			local e = list[i]
	    			local dt = e.t - tn
	    			if dt < -window then break end
	    			local w = exp(dt / tau)
	    			sw = sw + w
	    			sdt = sdt + w * dt
	    			sdt2 = sdt2 + w * dt * dt
	    			sp = sp + e.p * w
	    			sdtp = sdtp + e.p * (w * dt)
	    			n = n + 1
	    		end
	    		if n < 3 then return nil end
	    		local denom = sw * sdt2 - sdt * sdt
	    		if denom < 1e-9 then return nil end
	    		local slope = (sdtp * sw - sp * sdt) / denom
	    		local c = (sp - slope * sdt) / sw
	    		return slope, c, n
	    	end
	    	function M.Estimate(list)
	    		if not list or #list < 4 then return nil end
	    		local tn = list[#list].t
	    		local vS = M.Regress(list, tn, 0.14, 0.07)
	    		local vL = M.Regress(list, tn, 0.40, 0.2)
	    		if not vS and not vL then return nil end
	    		if not vS then return vL, Vector3.zero, false end
	    		if not vL then return vS, Vector3.zero, false end
	    		local fs, fl = Vector3.new(vS.X, 0, vS.Z), Vector3.new(vL.X, 0, vL.Z)
	    		local reversal = fl.Magnitude > 2 and fs.Magnitude > 2 and fs:Dot(fl) < 0
	    		local vel = reversal and vS or (vS * 0.7 + vL * 0.3)
	    		local acc = (vS - vL) / 0.12
	    		if acc.Magnitude > 50 then acc = acc.Unit * 50 end
	    		return vel, acc, reversal
	    	end
	    end

	    State.AimHold = { held = false, ok = false, tried = false }
	    do
	    	local AH = State.AimHold
	    	local old
	    	AH.Install = function()
	    		if AH.tried then return end
	    		AH.tried = true
	    		if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return end
	    		local wrapf = newcclosure or function(f) return f end
	    		local ok = pcall(function()
	    			old = hookmetamethod(game, "__namecall", wrapf(function(self, ...)
	    				local method = getnamecallmethod()
	    				if setnamecallmethod then setnamecallmethod(method) end
	    				if not unloaded and method == "FireServer" and typeof(self) == "Instance" and self.Name == "AimHold" and self.ClassName == "RemoteEvent" then
	    					local v = select(2, ...)
							if type(v) == "boolean" and not AH.synthetic then AH.held = v end
	    				end
	    				if setnamecallmethod then setnamecallmethod(method) end
	    				return old(self, ...)
	    			end))
	    		end)
	    		AH.ok = ok and old ~= nil
	    	end
	    end

	    State.TOFSilent = {
	    	Enabled = false,
	    	FOV = 120,
	    	Predict = true,
	    	LeadScale = 100,
	    	ShowCircle = true,
	    	ShowLaser = true,
	    	SmartPredict = true,
	    	UseSnap = true,
	    	UseTravel = true,
	    	WallCheck = true,
	    	Windup = 0.05,
	    	LineSmooth = 70,
	    }

	    State.SmartPredict = (function()
	        local T  = State.TOFSilent
	        local SP = {}

	        local VD = {
	            TOF_HitGainN    = 1,
	            TOF_HitGainM    = 1,
	            TOF_HitGainF    = 1,
	            TOF_TravelK     = 0.5,
	            TOF_BulletSpeed = 800,
	            TOF_DelayAuto   = nil,
	        }
	        SP.VD = VD

	        local Track   = setmetatable({}, { __mode = "k" })
	        local SnapBuf = {}
	        local Shot    = nil
	        local LastPred, LastReal = nil, nil
	        local RawMode = false
	        local LastVel, LastMult, LastBase, LastVB = nil, 1, 0, 800

	        function SP.Ping()
	            local p = 0.08
	            pcall(function() p = math.clamp(LP:GetNetworkPing(), 0, 0.35) end)
	            return p
	        end

	        function SP.Delay()
	            if tonumber(VD.TOF_DelayAuto) then
	                return math.clamp(VD.TOF_DelayAuto, 0.05, 1.5)
	            end
	            return (tonumber(T.Windup) or 0.05) + SP.Ping() * 0.8
	        end

	        local function Band(d) return d < 15 and "N" or (d < 35 and "M" or "F") end
	        SP.Band = Band

	        function SP.ArcDisp(vel, omega, Tm)
	            local N, dt = 6, Tm / 6
	            local rot = CFrame.Angles(0, omega * dt, 0)
	            local pos, dir = Vector3.zero, vel
	            for _ = 1, N do
	                pos = pos + dir * dt
	                dir = rot:VectorToWorldSpace(dir)
	            end
	            return pos
	        end

	        function SP.ConfEff(S)
	            if math.abs(S.omega or 0) > 0.35 then return math.max(S.conf, 0.6) end
	            return S.conf
	        end

	        local hooked = setmetatable({}, { __mode = "k" })
	        local function HookBullet(r)
	            if hooked[r] then return end
	            hooked[r] = true
	            r.OnClientEvent:Connect(function(origin, endp, spd)
	                local sh = Shot
	                if not sh or sh.used or typeof(origin) ~= "Vector3" or typeof(endp) ~= "Vector3" then return end
	                local dt = os.clock() - sh.t
	                if dt < 0.05 or dt > 1.6 then return end
	                local ch  = LP.Character
	                local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	                if not hrp or (origin - hrp.Position).Magnitude > 15 then return end
	                sh.used = true
	                if type(spd) == "number" and spd > 5 then VD.TOF_BulletSpeed = spd end
	                local cur = tonumber(VD.TOF_DelayAuto)
	                VD.TOF_DelayAuto = cur and (cur + (dt - cur) * 0.3) or dt
	                if sh.real and sh.aim and sh.tc and sh.vel then
	                    task.delay(0.1, function()
	                        local root = sh.tc:FindFirstChild("HumanoidRootPart") or sh.tc:FindFirstChild("Torso")
	                        if not (root and root.Parent) then return end
	                        local real, aim = sh.real, sh.aim
	                        local L  = Vector3.new(aim.X - real.X, 0, aim.Z - real.Z)
	                        local D  = Vector3.new(root.Position.X - real.X, 0, root.Position.Z - real.Z)
	                        local vh = Vector3.new(sh.vel.X, 0, sh.vel.Z)
	                        if L.Magnitude <= 2 or vh.Magnitude <= 2 or D.Magnitude < 0.5 then return end
	                        if D:Dot(vh) <= 0 or D.Unit:Dot(vh.Unit) < 0.6 then return end
	                        local vb = sh.vb or 200
	                        local travel = (sh.d or 0) / vb
	                        if T.UseTravel and travel >= 0.1 then
	                            local tTrue = D:Dot(vh) / vh:Dot(vh)
	                            local tUsed = tTrue / math.max(sh.mult or 1, 0.2)
	                            local kTrue = (tUsed - (sh.base or 0)) / travel
	                            local k = tonumber(VD.TOF_TravelK) or 0.5
	                            VD.TOF_TravelK = math.clamp(k + (math.clamp(kTrue, 0, 2.5) - k) * 0.25, 0, 2.5)
	                        else
	                            local ratio = math.clamp(D:Dot(L) / L:Dot(L), 0, 2.5)
	                            local key = "TOF_HitGain" .. (sh.band or "M")
	                            local g = tonumber(VD[key]) or 1
	                            VD[key] = math.clamp(g + (g * ratio - g) * 0.3, 0.3, 2)
	                        end
	                    end)
	                end
	            end)
	        end

	        task.spawn(function()
	            local rs = game:GetService("ReplicatedStorage")
	            local function try(d)
	                if d.Name == "VisualizeBullet"
	                   and (d:IsA("RemoteEvent") or d.ClassName == "UnreliableRemoteEvent") then
	                    pcall(HookBullet, d)
	                end
	            end
	            for _, d in ipairs(rs:GetDescendants()) do try(d) end
	            rs.DescendantAdded:Connect(try)
	        end)

	        task.spawn(function()
	            local rs = game:GetService("ReplicatedStorage")
	            local r = rs:WaitForChild("Remotes", 15)
	            r = r and r:WaitForChild("Mechanics", 15)
	            r = r and r:WaitForChild("NetRemote", 15)
	            if not r then return end
	            r.OnClientEvent:Connect(function(pkt)
	                if not (T.SmartPredict and T.UseSnap) then return end
	                if type(pkt) ~= "table" or pkt.kind ~= "Snapshot" then return end
	                local dd = pkt.data
	                if type(dd) ~= "table" or type(dd.players) ~= "table" or type(dd.t) ~= "number" then return end
	                local nowc = os.clock()
	                for _, pe in pairs(dd.players) do
	                    if type(pe) == "table" and typeof(pe.pos) == "Vector3" and type(pe.id) == "number" then
	                        local e = SnapBuf[pe.id]
	                        if not e then e = { s = {} }; SnapBuf[pe.id] = e end
	                        local sb = e.s
	                        local last = sb[#sb]
	                        if not last or dd.t > last.ts then
	                            if last and (pe.pos - last.pos).Magnitude / math.max(dd.t - last.ts, 0.001) > 250 then
	                                e.s = {}; sb = e.s
	                            end
	                            sb[#sb + 1] = { ts = dd.t, pos = pe.pos, tl = nowc }
	                            while #sb > 24 do table.remove(sb, 1) end
	                        end
	                    end
	                end
	            end)
	        end)

	        function SP.GetSnap(char)
	            local pl = char and Players:GetPlayerFromCharacter(char)
	            local e  = pl and SnapBuf[pl.UserId]
	            if not e then return nil end
	            local sb, n = e.s, #(e.s)
	            if n < 3 then return nil end
	            local last = sb[n]
	            if os.clock() - last.tl > 0.4 then return nil end
	            local function seg(t0, t1)
	                local a, b
	                for i = 1, n do
	                    local x   = sb[i]
	                    local age = last.ts - x.ts
	                    if age >= t0 and age <= t1 then
	                        if not a then a = x end
	                        b = x
	                    end
	                end
	                if a and b and b.ts - a.ts >= 0.07 then
	                    local v = (b.pos - a.pos) / (b.ts - a.ts)
	                    return Vector3.new(v.X, 0, v.Z), v.Y
	                end
	            end
	            local w0, vy = seg(0, 0.15)
	            if not w0 then return nil end
	            local vNow = seg(0, 0.1)
	            local vs = vNow or w0
	            if vs.Magnitude < 1 then vs = Vector3.zero end
	            local w1, w2 = seg(0.15, 0.3), seg(0.3, 0.45)
	            local conf, omega = 1, 0
	            local function turn(a, b)
	                if not (a and b) or a.Magnitude < 2 or b.Magnitude < 2 then return nil end
	                local phi = math.atan2(a.Z, a.X) - math.atan2(b.Z, b.X)
	                if phi > math.pi then phi = phi - 2*math.pi elseif phi < -math.pi then phi = phi + 2*math.pi end
	                return phi
	            end
	            local flips = 0
	            if w0 and w1 and w0.Magnitude > 2 and w1.Magnitude > 2 and w0.Unit:Dot(w1.Unit) < 0.2 then flips = flips + 1 end
	            if w1 and w2 and w1.Magnitude > 2 and w2.Magnitude > 2 and w1.Unit:Dot(w2.Unit) < 0.2 then flips = flips + 1 end
	            if flips >= 2 then
	                local net = seg(0, 0.45)
	                vs = net or Vector3.zero
	                if vs.Magnitude < 1.5 then vs = Vector3.zero end
	                return { pos = last.pos, tl = last.tl, vel = vs, vy = vy or 0, conf = 0.6, omega = 0 }
	            end
	            local p1, p2 = turn(w1, w0), turn(w2, w1)
	            if p1 and p2 and math.abs(p1) > 0.08 and math.abs(p2) > 0.08 then
	                if p1 * p2 > 0 then
	                    omega = math.clamp((p1 + p2) / 2 / 0.15, -8, 8)
	                else
	                    conf = 0.5
	                end
	            end
	            return { pos = last.pos, tl = last.tl, vel = vs, vy = vy or 0, conf = conf, omega = omega }
	        end

	        function SP.SampleVel(char)
	            local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
	            if not (root and root:IsA("BasePart")) then return end
	            local S = Track[char]
	            if not S then
	                S = { s = {}, pend = {}, mAuto = 1, conf = 1, omega = 0,
	                      vShort = Vector3.zero, lead = Vector3.zero, leadT = 0, lastPend = 0 }
	                Track[char] = S
	            end
	            local now, pos = os.clock(), root.Position
	            local s = S.s
	            local last = s[#s]
	            if last then
	                if now - last.t < 0.004 then return end
	                if (pos - last.pos).Magnitude / (now - last.t) > 200 then
	                    S.s = {}; S.pend = {}; S.lead = Vector3.zero; s = S.s
	                end
	            end
	            s[#s + 1] = { t = now, pos = pos }
	            while #s > 2 and now - s[1].t > 0.45 do table.remove(s, 1) end

	            local function seg(t0, t1)
	                local a, b
	                for i = 1, #s do
	                    local e = s[i]
	                    if e.t >= now - t1 and e.t <= now - t0 then
	                        if not a then a = e end
	                        b = e
	                    end
	                end
	                if a and b and b.t - a.t >= 0.04 then
	                    local v = (b.pos - a.pos) / (b.t - a.t)
	                    return Vector3.new(v.X, 0, v.Z), v.Y
	                end
	            end
	            local vs, vy = seg(0, 0.15)
	            vs = vs or Vector3.zero
	            S.vy = vy or 0
	            if vs.Magnitude < 1 then vs = Vector3.zero end
	            local vl = seg(0.15, 0.4)
	            local conf = 1
	            if vl and vs.Magnitude > 1 and vl.Magnitude > 1 then
	                conf = math.clamp(vs.Unit:Dot(vl.Unit), 0.25, 1)
	            end
	            S.vShort, S.conf = vs, conf
	            if vl and conf > 0.55 then
	                local a = (vs - vl) / 0.2
	                if a.Magnitude > 60 then a = a.Unit * 60 end
	                S.acc = (S.acc or Vector3.zero) * 0.6 + a * 0.4
	            else
	                S.acc = (S.acc or Vector3.zero) * 0.5
	            end
	            if vl and vs.Magnitude > 2 and vl.Magnitude > 2 then
	                local phi = math.atan2(vl.Z, vl.X) - math.atan2(vs.Z, vs.X)
	                if phi > math.pi then phi = phi - 2*math.pi elseif phi < -math.pi then phi = phi + 2*math.pi end
	                S.omega = S.omega * 0.5 + math.clamp(phi / 0.2, -8, 8) * 0.5
	            else
	                S.omega = S.omega * 0.8
	            end

	            S.vIn, S.stopping, S.air = nil, false, false
	            local hum = char:FindFirstChildOfClass("Humanoid")
	            if hum then
	                local md  = hum.MoveDirection
	                local mdh = Vector3.new(md.X, 0, md.Z)
	                if mdh.Magnitude > 0.1 then
	                    if not S.hadInput then S.inT0 = now; S.holdT0 = now end
	                    local dirNow = mdh.Unit
	                    if S.inDir and S.inDir:Dot(dirNow) < 0.9 then S.inT0 = now end
	                    S.inDir = dirNow
	                    S.hadInput = true
	                    local wsNow = hum.WalkSpeed
	                    if wsNow > 0 and (now - (S.holdT0 or now)) > 0.15 and vs.Magnitude < 0.3 * wsNow then
	                        if not S.blocked then S.blocked = true; S.blockDir = dirNow end
	                    elseif wsNow > 0 and vs.Magnitude >= 0.5 * wsNow then
	                        S.blocked = false
	                    end
	                    if vs.Magnitude > 2 then S.mdWorks = true end
	                    if vs.Magnitude > 2 then
	                        S.vIn = mdh.Unit * vs.Magnitude
	                    elseif hum.WalkSpeed > 0 then
	                        S.vIn = mdh.Unit * hum.WalkSpeed * 0.6
	                    end
	                else
	                    S.hadInput = false
	                    S.blocked, S.inDir = false, nil
	                    if S.mdWorks then S.stopping = true end
	                end
	                local okf, fm = pcall(function() return hum.FloorMaterial end)
	                S.air = okf and fm == Enum.Material.Air
	            end

	            local pend = S.pend
	            if T.SmartPredict then
	                if vs.Magnitude > 2 and conf > 0.7 and now - S.lastPend > 0.06 and #pend < 24 then
	                    local tau = SP.Delay()
	                    S.lastPend = now
	                    pend[#pend + 1] = { due = now + tau, base = pos, vl = vs * tau }
	                end
	                local i = 1
	                while i <= #pend do
	                    local pd = pend[i]
	                    if now >= pd.due then
	                        local disp = pos - pd.base
	                        disp = Vector3.new(disp.X, 0, disp.Z)
	                        local den = pd.vl:Dot(pd.vl)
	                        if den > 1 then
	                            local m = math.clamp(disp:Dot(pd.vl) / den, 0, 2.5)
	                            S.mAuto = S.mAuto + (m - S.mAuto) * 0.12
	                        end
	                        table.remove(pend, i)
	                    else
	                        i = i + 1
	                    end
	                end
	            elseif #pend > 0 then
	                S.pend = {}
	            end
	        end

	        function SP.Compute(t, tc, op, d)
	            LastReal, LastPred = nil, nil
	            if not (T.SmartPredict and tc) then return nil end

	            SP.SampleVel(tc)
	            local S = Track[tc]
	            if not S then return nil end

	            local SN   = T.UseSnap and SP.GetSnap(tc) or nil
	            local hrpR = tc:FindFirstChild("HumanoidRootPart")
	            if SN and (not hrpR or (SN.pos - hrpR.Position).Magnitude > 50) then SN = nil end
	            if SN then
	                S.vShort, S.vy, S.omega, S.conf = SN.vel, SN.vy, SN.omega, SN.conf
	            end

	            local vel  = S.vShort or Vector3.zero
	            local nowc = os.clock()
	            if S.vIn then
	                local startingUp = S.inT0 and (nowc - S.inT0) < 0.25
	                local exiting = S.blocked and S.blockDir and S.vIn.Magnitude > 0.1
	                    and S.vIn.Unit:Dot(S.blockDir) < 0.85
	                if exiting then
	                    vel = S.vIn.Unit * math.max(vel.Magnitude, S.vIn.Magnitude * 0.8)
	                elseif startingUp or vel.Magnitude >= 0.5 * S.vIn.Magnitude then
	                    vel = vel:Lerp(S.vIn, startingUp and 0.6 or 0.5)
	                end
	            elseif S.stopping then
	                vel = vel * 0.3
	            end

	            local vy = S.vy or 0
	            if not (vel.Magnitude > 1 or (S.air and math.abs(vy) > 1)) then
	                S.lead  = Vector3.zero
	                S.leadT = nowc
	                return nil
	            end

	            if d < 5 then
	                S.lead  = Vector3.zero
	                S.leadT = nowc
	                return nil
	            end

	            local tp = t.Position
	            local mult = math.clamp(
	                math.clamp(S.mAuto, 0.2, 1.8) * SP.ConfEff(S)
	                    * (tonumber(VD["TOF_HitGain" .. SP.Band(d)]) or 1),
	                0.3, 1.6
	            )

	            local base = SP.Delay()
	            local vb   = math.max(tonumber(VD.TOF_BulletSpeed) or 800, 50)
	            local kT   = T.UseTravel and math.clamp(tonumber(VD.TOF_TravelK) or 0.5, 0, 2.5) or 0
	            local om   = S.omega or 0
	            local ex, snapOff, realBase = 0, Vector3.zero, tp
	            if SN then
	                ex = math.clamp(os.clock() - SN.tl, 0, 0.15)
	                local off = hrpR and (tp - hrpR.Position) or Vector3.zero
	                realBase = SN.pos + off
	                snapOff  = realBase - tp
	            end

	            local leadScale = math.clamp((tonumber(T.LeadScale) or 100) / 100, 0.5, 2.5)
	            local humT = tc:FindFirstChildOfClass("Humanoid")
	            local function leadFor(dl0)
	                local dl = dl0 + ex
	                local ld = vel * dl * mult
	                if vel.Magnitude > 2 and S.acc and math.abs(om) <= 0.35 then
	                    local u = vel.Unit
	                    local aPar = S.acc:Dot(u) * 0.6
	                    if math.abs(aPar) > 3 then
	                        local s0 = vel.Magnitude
	                        local smax = math.max(s0, ((humT and humT.WalkSpeed) or s0) * 1.15)
	                        local te = aPar < 0 and math.min(dl, s0 / -aPar) or math.min(dl, (smax - s0) / aPar)
	                        local disp = s0 * te + 0.5 * aPar * te * te
	                        if aPar > 0 then disp = disp + smax * (dl - te) end
	                        ld = u * (math.max(disp, 0) * mult)
	                    end
	                end
	                ld = ld * leadScale
	                if vel.Magnitude > 2 and math.abs(om) > 0.35 then
	                    local lim = math.rad(100) / math.max(dl, 0.05)
	                    local omE = math.clamp(om * 0.7, -lim, lim)
	                    ld = SP.ArcDisp(vel, omE, dl) * mult
	                end
	                local cap = math.clamp(math.max(d * 0.6, vel.Magnitude * dl * mult * 1.2), 3, 120)
	                if ld.Magnitude > cap then ld = ld.Unit * cap end
	                return ld
	            end

	            local delay = base + kT * d / vb
	            local lead  = leadFor(delay)
	            if kT > 0 then
	                for _ = 1, 2 do
	                    delay = base + kT * (tp + lead - op).Magnitude / vb
	                    lead  = leadFor(delay)
	                end
	            end

	            local dy = 0
	            if S.air then
	                dy = vy * delay - 0.5 * workspace.Gravity * delay * delay
	                local okr, hit = pcall(function()
	                    local rp2 = RaycastParams.new()
	                    rp2.FilterType = Enum.RaycastFilterType.Exclude
	                    rp2.FilterDescendantsInstances = { tc, LP.Character }
	                    return workspace:Raycast(tp, Vector3.new(0, -300, 0), rp2)
	                end)
	                if okr and hit then dy = math.max(dy, -((tp.Y - hit.Position.Y) - 1)) end
	                dy = math.clamp(dy, -40, 25)
	            end

	            if T.WallCheck then
	                local lh = Vector3.new(lead.X, 0, lead.Z)
	                if lh.Magnitude > 1.5 then
	                    local okw, wh = pcall(function()
	                        local rp3 = RaycastParams.new()
	                        rp3.FilterType = Enum.RaycastFilterType.Exclude
	                        rp3.RespectCanCollide = true
	                        local ex2 = { tc, LP.Character }
	                        for _, pl2 in ipairs(Players:GetPlayers()) do
	                            if pl2.Character then ex2[#ex2 + 1] = pl2.Character end
	                        end
	                        rp3.FilterDescendantsInstances = ex2
	                        return workspace:Raycast(realBase, lh, rp3)
	                    end)
	                    if okw and wh then
	                        local wd = math.max((wh.Position - realBase).Magnitude - 1.2, 0)
	                        lead = lh.Unit * math.min(wd, lh.Magnitude) + Vector3.new(0, lead.Y, 0)
	                    end
	                end
	            end

	            lead = lead + snapOff
	            lead = Vector3.new(lead.X, dy + snapOff.Y, lead.Z)
	            LastReal = realBase
	            LastVel, LastMult, LastBase, LastVB = vel, mult, base, vb

	            local dt = math.clamp(nowc - S.leadT, 0, 0.2)
	            S.leadT = nowc
	            local sm   = math.clamp((tonumber(T.LineSmooth) or 70) / 100, 0, 1)
	            local rate = 80 * (1 - sm) + 8 * sm
	            S.lead = S.lead:Lerp(lead, math.clamp(dt * rate, 0.05, 1))
	            local aimPos = tp + (RawMode and lead or S.lead)

	            LastPred = {
	                tc = tc, real = LastReal or tp, aim = aimPos, band = SP.Band(d),
	                vel = LastVel, mult = LastMult, base = LastBase, d = d, vb = LastVB,
	            }
	            return aimPos
	        end

	        function SP.RecordShot()
	            local lp = LastPred
	            if not lp then return end
	            Shot = {
	                t = os.clock(), tc = lp.tc, real = lp.real, aim = lp.aim, band = lp.band,
	                vel = lp.vel, mult = lp.mult, base = lp.base, d = lp.d, vb = lp.vb, used = false,
	            }
	        end

	        function SP.SetRawMode(v) RawMode = v == true end
	        SP.Track = Track

	        track(RunService.Heartbeat:Connect(function()
	            if unloaded or not T.SmartPredict then return end
	            for _, p in ipairs(Players:GetPlayers()) do
	                if p ~= LP and p.Character then SP.SampleVel(p.Character) end
	            end
	        end))

	        return SP
	    end)()

	    State.SilentObj = (function()
	    	local T = State.TOFSilent
	    	local obj = {}
	    	local effects, original
	    	local installing = false

	    	local killerCache, killerCacheAt = nil, 0
	    	local function killerChar()
	    		local now = os.clock()
	    		if killerCache and killerCache.Parent and now - killerCacheAt < 0.5 then return killerCache end
	    		killerCacheAt = now
	    		killerCache = nil
	    		for _, p in ipairs(Players:GetPlayers()) do
	    			if p ~= LP and p.Character then
	    				local team = p.Team and string.lower(p.Team.Name) or ""
	    				if string.find(team, "killer", 1, true) or p.Character:FindFirstChild("Lookscriptkiller", true) then
	    					killerCache = p.Character
	    					return killerCache
	    				end
	    			end
	    		end
	    		return nil
	    	end

	    	local function isCarrying(ch)
	    		if not ch then return false end
	    		if ch:GetAttribute("IsCarrying") == true or ch:GetAttribute("Carrying") == true then return true end
	    		local root = ch:FindFirstChild("HumanoidRootPart")
	    		if not root then return false end
	    		for _, p in ipairs(Players:GetPlayers()) do
	    			local sc = p.Character
	    			if sc and sc ~= ch and sc:GetAttribute("IsCarried") == true then
	    				local sr = sc:FindFirstChild("HumanoidRootPart")
	    				if sr and (sr.Position - root.Position).Magnitude <= 14 then return true end
	    			end
	    		end
	    		return false
	    	end

	    	local function targetPart(ch)
	    		local pick = T.AimPart
	    		if pick == "Head" then
	    			local h = ch:FindFirstChild("Head")
	    			if h then return h end
	    		elseif pick == "HumanoidRootPart" then
	    			local r = ch:FindFirstChild("HumanoidRootPart")
	    			if r then return r end
	    		end
	    		return ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso") or ch:FindFirstChild("HumanoidRootPart")
	    	end

	    	local function hasTOF(ch)
	    		if not ch then return false end
	    		if ch:FindFirstChild("Twist of Fate") then return true end
	    		local eq = string.lower(tostring(LP:GetAttribute("EquippedItem") or ""))
	    		return eq:find("twist", 1, true) ~= nil or eq:find("fate", 1, true) ~= nil
	    	end

	    	local function muzzle(ch)
	    		return getTOFLaserOrigin(ch)
	    	end

	    	local PROJ_SPEED = 800
	    	local LEAD_MAX_TIME = 0.5
	    	local LEAD_MAX_DIST = 16
	    	local NEAR_START = 1
	    	local NEAR_FULL = 5
	    	local INTERP_DELAY = 0.05
	    	local HISTORY_WINDOW = 0.12
	    	local HISTORY_KEEP = 1.4
	    	local VEL_CAP = 60
	    	local Y_VEL_CLAMP = 14
	    	local TELEPORT_STEP = 12
	    	local history = setmetatable({}, { __mode = "k" })

	    	local function record(part, now)
	    		local list = history[part]
	    		if not list then
	    			list = {}
	    			history[part] = list
	    		end
	    		local pos = part.Position
	    		local last = list[#list]
	    		if last and (pos - last.p).Magnitude > TELEPORT_STEP then
	    			table.clear(list)
	    		end
	    		list[#list + 1] = { t = now, p = pos }
	    		while #list > 2 and now - list[1].t > HISTORY_KEEP do
	    			table.remove(list, 1)
	    		end
	    	end

	    	local function limitVel(v)
	    		v = Vector3.new(v.X, math.clamp(v.Y, -Y_VEL_CLAMP, Y_VEL_CLAMP), v.Z)
	    		if v.Magnitude > VEL_CAP then v = v.Unit * VEL_CAP end
	    		return v
	    	end

	    	local function flat(v)
	    		return Vector3.new(v.X, 0, v.Z)
	    	end

	    	local function latencyLead()
	    		local ok, ping = pcall(function() return LP:GetNetworkPing() end)
	    		local rtt = (ok and type(ping) == "number" and ping > 0) and math.clamp(ping, 0.02, 0.4) or 0.08
	    		return (rtt + INTERP_DELAY) * 0.8
	    	end

	    	track(RunService.Heartbeat:Connect(function()
	    		if unloaded or not (T.Enabled and T.Predict) then return end
	    		local kc = killerChar()
	    		local part = kc and targetPart(kc)
	    		local nowRec = os.clock()
	    		if part then record(part, nowRec) end
	    		local rootRec = kc and kc:FindFirstChild("HumanoidRootPart")
	    		if rootRec and rootRec ~= part then record(rootRec, nowRec) end
	    	end))

	    	local function observedVel(part)
	    		local owner = part and part.Parent
	    		local rootPart = owner and owner:FindFirstChild("HumanoidRootPart")
	    		local list = (rootPart and history[rootPart]) or history[part]
	    		if not list or #list < 3 then return nil end
	    		if os.clock() - list[#list].t > 0.15 then return nil end
	    		return State.Motion.Regress(list, list[#list].t, 0.14, 0.07)
	    	end

	    	local function getVelocity(part, hrp, hum)
	    		local base = hrp.AssemblyLinearVelocity
	    		local obs = observedVel(part)
	    		if obs and obs.Magnitude > 3 and obs.Magnitude < 120 then
	    			local bf = flat(base)
	    			if bf.Magnitude < 1.5 or flat(obs):Dot(bf) < 0 then base = obs end
	    		end
	    		if hum then
	    			local md = hum.MoveDirection
	    			if md.Magnitude > 0.05 then
	    				local intent = md * hum.WalkSpeed
	    				local bf = flat(base)
	    				if bf.Magnitude > 0.5 and flat(intent):Dot(bf) < 0 then base = intent end
	    			end
	    		end
	    		return limitVel(base)
	    	end

	    	local VEL_CAP_S = 32
	    	local lastFastVel = setmetatable({}, { __mode = "k" })
	    	local function spearAim(part, from)
	    		local pos = part.Position
	    		local ch = part.Parent
	    		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	    		if not hrp then return pos end
	    		local hum = ch:FindFirstChildOfClass("Humanoid")
	    		local live = hrp.AssemblyLinearVelocity or Vector3.zero
	    		local liveF = Vector3.new(live.X, 0, live.Z)
	    		local vel = liveF
	    		local obs = observedVel(part)
	    		if obs then
	    			local of = Vector3.new(obs.X, 0, obs.Z)
	    			if of.Magnitude > 3 and of.Magnitude < 120 then
	    				if liveF.Magnitude < 1.5 or of:Dot(liveF) < 0 then vel = of
	    				else vel = liveF:Lerp(of, 0.5) end
	    			end
	    		end
	    		local nowS = os.clock()
	    		if vel.Magnitude < 2.5 then
	    			-- Saat killer diam, stabilkan titik bidik dari sampel posisi terbaru.
	    			-- Ini mengurangi goyangan kecil pada UpperTorso/Head tanpa menambah lead besar.
	    			local stablePos = pos
	    			local samples = history[part]
	    			if samples and #samples >= 3 then
	    				local sum, count = Vector3.zero, 0
	    				for i = #samples, 1, -1 do
	    					local sample = samples[i]
	    					if nowS - sample.t > 0.12 then break end
	    					sum = sum + sample.p
	    					count = count + 1
	    				end
	    				if count >= 3 then
	    					local average = sum / count
	    					local correction = average - pos
	    					if correction.Magnitude > 0.65 then
	    						correction = correction.Unit * 0.65
	    					end
	    					stablePos = pos + correction
	    				end
	    			end

	    			-- Pertahankan sedikit momentum hanya sesaat setelah killer berhenti.
	    			-- Dibatasi kecil supaya tidak membidik terlalu jauh pada target yang benar-benar diam.
	    			local lf = lastFastVel[part]
	    			if lf then
	    				local okp, pg = pcall(function() return LP:GetNetworkPing() end)
	    				local halfp = (okp and type(pg) == "number" and pg > 0) and math.clamp(pg * 0.5, 0, 0.25) or 0.035
	    				local D = halfp + 0.1
	    				local since = nowS - lf.t
	    				if since < D then
	    					local rem = lf.v * (D - since) * 0.2
	    					if rem.Magnitude > 2 then rem = rem.Unit * 2 end
	    					return stablePos + rem
	    				end
	    			end
	    			return stablePos
	    		end
	    		if vel.Magnitude > VEL_CAP_S then vel = vel.Unit * VEL_CAP_S end
	    		lastFastVel[part] = { v = vel, t = nowS }
	    		local centerPos = Vector3.new(hrp.Position.X, pos.Y, hrp.Position.Z)
	    		if flat(centerPos - pos).Magnitude <= 1.6 then pos = centerPos end
	    		local dist = (pos - from).Magnitude
	    		if dist < 4 then return pos end
	    		local farFactor = math.clamp((dist - 40) / 120, 0, 1)
	    		local ok, ping = pcall(function() return LP:GetNetworkPing() end)
	    		local half = (ok and type(ping) == "number" and ping > 0) and math.clamp(ping * 0.5, 0, 0.25) or 0.035
	    		local latency = half + 0.03 + 0.06 * math.clamp((dist - 40) / 160, 0, 1)
	    		local leadMul = (1.4 - 0.55 * farFactor) * math.clamp((tonumber(T.LeadScale) or 100) / 100, 0.5, 2.5)
	    		local speed = 800
	    		local t = dist / speed
	    		local off = Vector3.zero
	    		for _ = 1, 3 do
	    			off = vel * ((t + latency) * leadMul)
	    			t = ((pos + off) - from).Magnitude / speed
	    		end
	    		local maxLead = math.clamp(dist * (0.6 - 0.25 * farFactor), 3, 45 - 17 * farFactor)
	    		if off.Magnitude > maxLead then off = off.Unit * maxLead end
	    		return pos + off
	    	end

	    	local lastMoveAt = setmetatable({}, { __mode = "k" })
	    	local function aimPoint(part, from)
	    		local pos = part.Position
	    		if T.Predict then
	    			local okp, res = pcall(spearAim, part, from)
	    			if okp and typeof(res) == "Vector3" then return res end
	    			return pos
	    		end
	    		if true then return pos end
	    		if T.SmartPredict then
	    			if not T.Predict then return pos end
	    			local ch = part.Parent
	    			if ch then
	    				local aimPos = State.SmartPredict.Compute(part, ch, from, (pos - from).Magnitude)
	    				if aimPos then return aimPos end
	    			end
	    			return pos
	    		end
	    		if not T.Predict then return pos end
	    		do
	    			local ch0 = part.Parent
	    			local hrp0 = ch0 and ch0:FindFirstChild("HumanoidRootPart")
	    			local hum0 = ch0 and ch0:FindFirstChildOfClass("Humanoid")
	    			local now = os.clock()
	    			local moving = false
	    			if hrp0 then
	    				local v1 = flat(hrp0.AssemblyLinearVelocity).Magnitude
	    				local v2 = flat(getVelocity(part, hrp0, hum0)).Magnitude
	    				moving = v1 > 2.5 or v2 > 2.5
	    			end
	    			if moving or not lastMoveAt[part] then lastMoveAt[part] = now end
	    			if now - lastMoveAt[part] > 0.25 then return pos end
	    		end
	    		if not T.Predict then return pos end
	    		local ch = part.Parent
	    		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	    		if not hrp then return pos end
	    		local vel = hrp.AssemblyLinearVelocity
	    		if vel.Magnitude < 1 then return pos end
	    		local timeToHit = (pos - from).Magnitude / PROJ_SPEED
	    		local predicted = pos
	    		for _ = 1, 3 do
	    			predicted = pos + vel * timeToHit
	    			timeToHit = (predicted - from).Magnitude / PROJ_SPEED
	    		end
	    		return predicted
	    	end

	    	local function inFov(pos)
	    		local cam = workspace.CurrentCamera
	    		if not cam then return false end
	    		local to = pos - cam.CFrame.Position
	    		if to.Magnitude < 0.1 then return true end
	    		local dot = math.clamp(cam.CFrame.LookVector:Dot(to.Unit), -1, 1)
	    		return math.deg(math.acos(dot)) <= (tonumber(T.FOV) or 120) / 2
	    	end

	    	local function compute(character, ignoreFov)
	    		local kc = killerChar()
	    		local part = kc and targetPart(kc)
	    		if not part then return nil end
	    		local from = muzzle(character)
	    		if not from then return nil end
	    		local pos = aimPoint(part, from)
	    		if not ignoreFov and not inFov(pos) then return nil end
	    		local d = pos - from
	    		if d.Magnitude < 0.01 then return nil end
	    		return d.Unit
	    	end

	    	local circleGui, circleFrame, laserPart
	    	local activeTool, toolConns = nil, {}
	    	local isFiring, releaseUntil = false, 0
	    	local lastAimDir, lastAimAt = nil, 0

	    	local function clearToolConnections()
	    		for _, c in ipairs(toolConns) do pcall(function() c:Disconnect() end) end
	    		table.clear(toolConns)
	    		activeTool = nil
	    		isFiring, releaseUntil = false, 0
	    	end

	    	local mouseHeld = false
	    	toolConns[#toolConns + 1] = track(UserInputService.InputBegan:Connect(function(input, processed)
	    		if processed then return end
	    		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
	    			mouseHeld = true
	    		end
	    	end))
	    	track(UserInputService.InputEnded:Connect(function(input)
	    		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
	    			mouseHeld = false
	    			releaseUntil = tick() + 0.12
	    		end
	    	end))

	    	local function bindActiveTool(ch)
	    		local tool = ch and ch:FindFirstChild("Twist of Fate")
	    		if tool == activeTool then return end
	    		clearToolConnections()
	    		mouseHeld = false
	    		if not (tool and tool:IsA("Tool")) then return end
	    		activeTool = tool
	    		toolConns[#toolConns + 1] = tool.Activated:Connect(function()
	    			isFiring = true
	    			releaseUntil = 0
	    		end)
	    		toolConns[#toolConns + 1] = tool.Deactivated:Connect(function()
	    			State.AimHold.held = false
	    			isFiring = false
	    			releaseUntil = tick() + 0.12
	    		end)
	    		toolConns[#toolConns + 1] = tool.Unequipped:Connect(function()
	    			State.AimHold.held = false
	    			isFiring = false
	    			releaseUntil = 0
	    		end)
	    	end

	    	local function ensureCircle()
	    		if circleGui and circleGui.Parent then return true end
	    		local parent
	    		pcall(function() parent = (gethui and gethui()) or game:GetService("CoreGui") end)
	    		parent = parent or LP:FindFirstChildOfClass("PlayerGui")
	    		if not parent then return false end
	    		local sg = Instance.new("ScreenGui")
	    		sg.Name = "KINON_TOFSilentFOV"
	    		sg.ResetOnSpawn = false
	    		sg.IgnoreGuiInset = true
	    		sg.DisplayOrder = 20
	    		local f = Instance.new("Frame")
	    		f.AnchorPoint = Vector2.new(0.5, 0.5)
	    		f.Position = UDim2.fromScale(0.5, 0.5)
	    		f.BackgroundTransparency = 1
	    		f.BorderSizePixel = 0
	    		f.Parent = sg
	    		local corner = Instance.new("UICorner")
	    		corner.CornerRadius = UDim.new(1, 0)
	    		corner.Parent = f
	    		local stroke = Instance.new("UIStroke")
	    		stroke.Color = Color3.fromRGB(255, 255, 255)
	    		stroke.Thickness = 1.5
	    		stroke.Transparency = 0.2
	    		stroke.Parent = f
	    		local ok = pcall(function() sg.Parent = parent end)
	    		if not ok then return false end
	    		circleGui, circleFrame = sg, f
	    		return true
	    	end

	    	local function circleRadius(cam)
	    		local half = math.rad(math.clamp((tonumber(T.FOV) or 120) / 2, 1, 85))
	    		local halfV = math.rad(cam.FieldOfView) / 2
	    		local r = (cam.ViewportSize.Y / 2) * math.tan(half) / math.tan(halfV)
	    		local visibleCap = math.min(cam.ViewportSize.X, cam.ViewportSize.Y) * 0.48
	    		return math.clamp(r, 12, visibleCap)
	    	end

	    	local function hideLaser()
	    		if laserPart then laserPart.Transparency = 1 end
	    	end

	    	local function updateLaser(from, to)
	    		if not (laserPart and laserPart.Parent) then
	    			local p = Instance.new("Part")
	    			p.Name = "KINON_TOFSilentLaser"
	    			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	    			p.Material = Enum.Material.Neon
	    			p.Color = Color3.fromRGB(255, 60, 60)
	    			p.Transparency = 1
	    			p.Parent = workspace
	    			laserPart = p
	    		end
	    		local dist = (to - from).Magnitude
	    		if dist < 0.5 then return hideLaser() end
	    		local thick = math.clamp(dist * 0.0015, 0.12, 0.3)
	    		laserPart.Size = Vector3.new(thick, thick, dist)
	    		laserPart.CFrame = CFrame.new((from + to) / 2, to)
	    		laserPart.Transparency = 0
	    	end

	    	-- Laser visual menunjuk ke posisi aktual part badan yang dipilih.
	    	-- Prediksi tembakan tetap dihitung terpisah oleh compute()/aimPoint().
	    	local function drawAimLaser(from, targetPosition)
	    		if typeof(targetPosition) ~= "Vector3" then
	    			return hideLaser()
	    		end
	    		updateLaser(from, targetPosition)
	    	end

	    	local renderBindName = "KINON_TOFSilentLaser_" .. tostring(LP.UserId)
	    	pcall(function() RunService:UnbindFromRenderStep(renderBindName) end)
	    	RunService:BindToRenderStep(renderBindName, Enum.RenderPriority.Last.Value, function()
	    		local active = T.Enabled and not unloaded
	    		local cam = workspace.CurrentCamera
	    		if active and T.ShowCircle and cam and ensureCircle() then
	    			circleGui.Enabled = true
	    			local r = circleRadius(cam)
	    			circleFrame.Size = UDim2.fromOffset(r * 2, r * 2)
	    		elseif circleGui then
	    			circleGui.Enabled = false
	    		end

	    		if not active or not T.ShowLaser then return hideLaser() end
	    		local ch = LP.Character
	    		bindActiveTool(ch)
	    		if not hasTOF(ch) then State.AimHold.held = false; return hideLaser() end
	    		if State.AimHold.ok and not State.AimHold.held then return hideLaser() end
	    		local from = muzzle(ch)
	    		if not from then return hideLaser() end
	    		-- Hindari aimPoint()/spearAim() untuk laser karena keduanya menghasilkan lead.
	    		-- Beam berakhir tepat di part badan yang dipilih melalui Target Body.
	    		local targetCharacter = killerChar()
	    		local selectedPart = targetCharacter and targetPart(targetCharacter)
	    		if not (selectedPart and selectedPart.Parent) then
	    			return hideLaser()
	    		end
	    		pcall(drawAimLaser, from, selectedPart.Position)
	    	end)

	    	local function restore()
	    		if effects and original then
	    			pcall(function() effects.aimDirection = original end)
	    		end
	    	end

	    	local function install()
	    		if original or installing then return end
	    		installing = true
	    		task.spawn(function()
	    			local ok = pcall(function()
	    				local rs = game:GetService("ReplicatedStorage")
	    				local m = rs:WaitForChild("Modules", 10):WaitForChild("Items", 10):WaitForChild("TwistOfFate", 10):WaitForChild("TwistoffateEffects", 10)
	    				local e = require(m)
	    				local orig = e.aimDirection
	    				if type(orig) ~= "function" then error("no aimDirection") end
	    				e.aimDirection = function(character, camCF)
	    					if unloaded or not T.Enabled then return orig(character, camCF) end
	    					if T.SmartPredict then State.SmartPredict.SetRawMode(true) end
	    					local good, dir = pcall(compute, character)
	    					if T.SmartPredict then State.SmartPredict.SetRawMode(false) end
	    					if good and dir then
	    						lastAimDir, lastAimAt = dir, tick()
	    						if T.SmartPredict then State.SmartPredict.RecordShot() end
	    						return dir
	    					end
	    					local res = orig(character, camCF)
	    					if typeof(res) == "Vector3" then lastAimDir, lastAimAt = res, tick() end
	    					return res
	    				end
	    				effects, original = e, orig
	    			end)
	    			installing = false
	    			if ok and unloaded then restore() end
	    		end)
	    	end

	    	function obj:Refresh()
	    		if T.Enabled then State.AimHold.Install(); install() end
	    	end

	    	function obj:Destroy()
	    		T.Enabled = false
	    		pcall(function() RunService:UnbindFromRenderStep(renderBindName) end)
	    		clearToolConnections()
	    		mouseHeld = false
	    		restore()
	    		if circleGui then pcall(function() circleGui:Destroy() end) end
	    		if laserPart then pcall(function() laserPart:Destroy() end) end
	    	end

	    	return obj
	    end)()

	    local T = State.TOFSilent
	    local function sync()
	        local function get(label, default)
	            local value = controlState["Survivor|SILENT AIM GUN|" .. label]
	            if value == nil then return default end
	            return value
	        end
	        T.Enabled = get("Silent Aim Gun", false) == true
	        T.AimPart = tostring(get("Target Body", "UpperTorso"))
	        T.FOV = math.clamp(tonumber(get("FOV Size", 120)) or 120, 10, 360)
	        T.Predict = get("Predict", get("Predict Movement", true)) == true
	        T.LeadScale = math.clamp(tonumber(get("Prediction Strength", 100)) or 100, 50, 250)
	        T.ShowCircle = get("Show FOV Circle", true) == true
	        T.ShowLaser = get("Show Laser", true) == true
	        State.SilentObj:Refresh()
	    end

	    local function destroy()
	        unloaded = true
	        T.Enabled = false
	        pcall(function() State.SilentObj:Destroy() end)
	        for _, connection in ipairs(trackedConnections) do
	            pcall(function() connection:Disconnect() end)
	        end
	        table.clear(trackedConnections)
	    end

	    return {Sync = sync, Destroy = destroy}
	end)()

	local WorldSettings = (function()
	    local Lighting = game:GetService("Lighting")
	    local options = {}
	    local savedLighting = nil
	    local savedTextures = setmetatable({}, {__mode = "k"})
	    local savedSkies = setmetatable({}, {__mode = "k"})
	    local textureWorkspaceConnection, textureLightingConnection
	    local skyWorkspaceConnection, skyLightingConnection
	    local textureWatchOn, skyWatchOn = false, false
	    local textureGeneration, skyGeneration = 0, 0

	    local createdAtmosphere = nil
	    local extraAtmosphereInstance = nil
	    local extraAtmosphereSnapshot = nil
	    local fogEnforcerConnection = nil
	    local nextFogEnforceAt = 0

	    local function captureAtmosphere(atmosphere)
	        if not atmosphere then return nil end
	        return {
	            Color = atmosphere.Color,
	            Decay = atmosphere.Decay,
	            Density = atmosphere.Density,
	            Offset = atmosphere.Offset,
	            Glare = atmosphere.Glare,
	            Haze = atmosphere.Haze
	        }
	    end

	    local function applyAtmosphereSnapshot(atmosphere, snapshot)
	        if not atmosphere or not snapshot then return end
	        pcall(function()
	            atmosphere.Color = snapshot.Color
	            atmosphere.Decay = snapshot.Decay
	            atmosphere.Density = snapshot.Density
	            atmosphere.Offset = snapshot.Offset
	            atmosphere.Glare = snapshot.Glare
	            atmosphere.Haze = snapshot.Haze
	        end)
	    end

	    local function snapshotLighting()
	        if savedLighting then return end
	        local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	        savedLighting = {
	            AtmosphereInstance = atmosphere,
	            Atmosphere = captureAtmosphere(atmosphere)
	        }
	    end

	    local function restoreAtmosphere()
	        if savedLighting and savedLighting.AtmosphereInstance then
	            local original = savedLighting.AtmosphereInstance
	            if original.Parent then
	                applyAtmosphereSnapshot(original, savedLighting.Atmosphere)
	            end
	        elseif extraAtmosphereInstance and extraAtmosphereInstance.Parent then
	            applyAtmosphereSnapshot(extraAtmosphereInstance, extraAtmosphereSnapshot)
	        end
	        extraAtmosphereInstance = nil
	        extraAtmosphereSnapshot = nil
	        if createdAtmosphere then
	            pcall(function() createdAtmosphere:Destroy() end)
	            createdAtmosphere = nil
	        end
	    end

	    local function getOrCreateAtmosphere()
	        local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	        if atmosphere then
	            if savedLighting and not savedLighting.AtmosphereInstance
	                and atmosphere ~= createdAtmosphere and not extraAtmosphereInstance then
	                extraAtmosphereInstance = atmosphere
	                extraAtmosphereSnapshot = captureAtmosphere(atmosphere)
	            end
	            return atmosphere
	        end
	        atmosphere = Instance.new("Atmosphere")
	        atmosphere.Name = "EdgeHubCustomFogAtmosphere"
	        atmosphere.Parent = Lighting
	        createdAtmosphere = atmosphere
	        return atmosphere
	    end

	    -- Roblox MENGABAIKAN Lighting.FogStart/FogEnd selama ada objek Atmosphere di Lighting. Custom Fog memakai
	    -- fog linear asli (FogStart..FogEnd), jadi Atmosphere game dilepas sementara dan dipasang lagi saat dimatikan.
	    local detachedAtmospheres = {}
	    local function detachAtmospheres()
	        for _, child in ipairs(Lighting:GetChildren()) do
	            if child:IsA("Atmosphere") then
	                if child == createdAtmosphere then
	                    pcall(function() child:Destroy() end)
	                    createdAtmosphere = nil
	                else
	                    detachedAtmospheres[child] = true
	                    pcall(function() child.Parent = nil end)
	                end
	            end
	        end
	    end
	    local function reattachAtmospheres()
	        for instance in pairs(detachedAtmospheres) do
	            detachedAtmospheres[instance] = nil
	            pcall(function() if instance and not instance.Parent then instance.Parent = Lighting end end)
	        end
	    end

	    local groupSaved = {}
	    local groupCapture = {
	        Light = function()
	            return {Brightness = Lighting.Brightness, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient}
	        end,
	        Clock = function() return {ClockTime = Lighting.ClockTime} end,
	        Shadow = function() return {GlobalShadows = Lighting.GlobalShadows} end,
	        Fog = function()
	            return {FogStart = Lighting.FogStart, FogEnd = Lighting.FogEnd, FogColor = Lighting.FogColor}
	        end,
	    }
	    local groupRestore = {
	        Light = function(saved)
	            Lighting.Brightness = saved.Brightness
	            Lighting.Ambient = saved.Ambient
	            Lighting.OutdoorAmbient = saved.OutdoorAmbient
	        end,
	        Clock = function(saved) Lighting.ClockTime = saved.ClockTime end,
	        Shadow = function(saved) Lighting.GlobalShadows = saved.GlobalShadows end,
	        Fog = function(saved)
	            Lighting.FogStart = saved.FogStart
	            Lighting.FogEnd = saved.FogEnd
	            Lighting.FogColor = saved.FogColor
	        end,
	    }
	    local function holdGroup(name)
	        if not groupSaved[name] then groupSaved[name] = groupCapture[name]() end
	    end
	    local function releaseGroup(name)
	        local saved = groupSaved[name]
	        if not saved then return end
	        groupSaved[name] = nil
	        pcall(groupRestore[name], saved)
	    end

	    local function restoreLighting()
	        for name in pairs(groupRestore) do releaseGroup(name) end
	        reattachAtmospheres()
	        restoreAtmosphere()
	        savedLighting = nil
	    end

	    local function processTexture(instance)
	        if not instance or not instance.Parent then return end
	        if not (instance:IsA("Decal") or instance:IsA("Texture")) then return end
	        if savedTextures[instance] ~= nil then return end
	        local model = instance:FindFirstAncestorOfClass("Model")
	        if model and model:FindFirstChildOfClass("Humanoid") then return end
	        local ok, textureId = pcall(function() return instance.Texture end)
	        if ok and textureId and textureId ~= "" then
	            savedTextures[instance] = textureId
	            pcall(function() instance.Texture = "" end)
	        end
	    end

	    local function processSky(instance)
	        if instance and instance.Parent and instance:IsA("Sky") and savedSkies[instance] == nil then
	            savedSkies[instance] = instance.Parent
	            pcall(function() instance.Parent = nil end)
	        end
	    end

	    local function restoreTextures()
	        for instance, textureId in pairs(savedTextures) do
	            if instance then pcall(function() instance.Texture = textureId end) end
	            savedTextures[instance] = nil
	        end
	    end

	    local function restoreSkies()
	        for instance, originalParent in pairs(savedSkies) do
	            if instance and originalParent then
	                pcall(function() instance.Parent = originalParent end)
	            end
	            savedSkies[instance] = nil
	        end
	    end

	    local function applyTextures()
	        textureGeneration += 1
	        local generation = textureGeneration
	        if options.LowTexture then
	            task.spawn(function()
	                local count = 0
	                for _, root in ipairs({workspace, Lighting}) do
	                    for _, instance in ipairs(root:GetDescendants()) do
	                        if generation ~= textureGeneration or not options.LowTexture or unloaded then return end
	                        processTexture(instance)
	                        count += 1
	                        if count % 1800 == 0 then task.wait() end
	                    end
	                end
	            end)
	        else
	            restoreTextures()
	        end
	    end

	    local function applySky()
	        skyGeneration += 1
	        local generation = skyGeneration
	        if options.CleanSky then
	            task.spawn(function()
	                for _, instance in ipairs(Lighting:GetDescendants()) do
	                    if generation ~= skyGeneration or not options.CleanSky or unloaded then return end
	                    processSky(instance)
	                end
	                local count = 0
	                for _, instance in ipairs(workspace:GetDescendants()) do
	                    if generation ~= skyGeneration or not options.CleanSky or unloaded then return end
	                    processSky(instance)
	                    count += 1
	                    if count % 1800 == 0 then task.wait() end
	                end
	            end)
	        else
	            restoreSkies()
	        end
	    end

	    local function disconnect(connection)
	        if connection then pcall(function() connection:Disconnect() end) end
	    end

	    local function syncWatchers()
	        local wantTexture = options.LowTexture == true
	        if wantTexture ~= textureWatchOn then
	            textureWatchOn = wantTexture
	            if textureWorkspaceConnection then disconnect(textureWorkspaceConnection); textureWorkspaceConnection = nil end
	            if textureLightingConnection then disconnect(textureLightingConnection); textureLightingConnection = nil end
	            if wantTexture then
	                textureWorkspaceConnection = workspace.DescendantAdded:Connect(processTexture)
	                textureLightingConnection = Lighting.DescendantAdded:Connect(processTexture)
	            end
	        end

	        local wantSky = options.CleanSky == true
	        if wantSky ~= skyWatchOn then
	            skyWatchOn = wantSky
	            if skyWorkspaceConnection then disconnect(skyWorkspaceConnection); skyWorkspaceConnection = nil end
	            if skyLightingConnection then disconnect(skyLightingConnection); skyLightingConnection = nil end
	            if wantSky then
	                skyWorkspaceConnection = workspace.DescendantAdded:Connect(processSky)
	                skyLightingConnection = Lighting.DescendantAdded:Connect(processSky)
	            end
	        end
	    end

	    -- Kinon-based tree/grass remover, integrated into Edge WORLD settings.
	    local vegetation = {
	        Settings = {RemoveTree = false, RemoveGrass = false, Keywords = ""},
	        _removeGen = 0,
	        _removeActive = false,
	        _tgSaved = setmetatable({}, {__mode = "k"}),
	        _terrainDecorationOriginal = nil,
	        _removeConn = nil,
	        _removeConn2 = nil,
	    }

	    local TREE_PATTERNS = {
	        "%f[%a]trees?%f[%A]", "%f[%a]bush", "%f[%a]shrub", "%f[%a]foliage", "%f[%a]leaf", "%f[%a]leaves",
	        "%f[%a]trunk", "%f[%a]branch", "%f[%a]stump", "%f[%a]pine", "%f[%a]oak", "%f[%a]birch",
	        "%f[%a]spruce", "%f[%a]palm", "%f[%a]bamboo", "%f[%a]hedge", "%f[%a]cypress", "%f[%a]willow",
	        "%f[%a]forest", "%f[%a]twig", "%f[%a]sapling", "%f[%a]canopy", "%f[%a]maple", "%f[%a]cedar",
	    }
	    local GRASS_PATTERNS = {
	        "%f[%a]grass", "%f[%a]weeds?%f[%A]", "%f[%a]fern", "%f[%a]plants?%f[%A]", "%f[%a]vines?%f[%A]",
	        "%f[%a]flowers?%f[%A]", "%f[%a]reeds?%f[%A]", "%f[%a]vegetation", "%f[%a]moss", "%f[%a]clover",
	        "%f[%a]meadow",
	    }
	    local EXCLUDE_WORDS = {
	        "generator", "pallet", "hook", "gate", "window", "vault", "exit", "chest", "locker", "door",
	        "rock", "stone", "boulder", "crate", "barrel", "box", "brick", "wall", "fence", "street",
	        "house", "home", "cabin", "building", "shed", "barn", "hut", "tent", "shack", "church", "roof",
	        "floor", "stair", "porch", "basement", "garage", "bunker", "tower", "bridge",
	        "temple", "mansion", "hospital", "school", "factory", "warehouse",
	    }
	    local GAMEPLAY_WORDS = {"generator", "pallet", "hook", "gate", "window", "vault", "exit", "chest", "locker", "door"}

	    local function matchPatterns(name, list)
	        local n = string.lower(name)
	        for _, pat in ipairs(list) do
	            if string.find(n, pat) then return true end
	        end
	        return false
	    end
	    local function matchPlain(name, list)
	        local n = string.lower(name)
	        for _, word in ipairs(list) do
	            if string.find(n, word, 1, true) then return true end
	        end
	        return false
	    end
	    local function nameHit(self, name)
	        return matchPatterns(name, self._tgPatterns) or matchPlain(name, self._tgCustom)
	    end
	    local function treeModel(self, model)
	        local cache = self._tgCache
	        local cached = cache[model]
	        if cached == true then return true end
	        if cached and os.clock() < cached then return false end
	        local result = false
	        if nameHit(self, model.Name) then
	            result = true
	        else
	            local okSize, extents = pcall(function() return model:GetExtentsSize() end)
	            if okSize and extents.Magnitude < 70 then
	                local children = model:GetChildren()
	                local total, hits = math.min(#children, 80), 0
	                for i = 1, total do
	                    local child = children[i]
	                    if nameHit(self, child.Name)
	                        or (child:IsA("BasePart") and child.Material == Enum.Material.LeafyGrass) then
	                        hits += 1
	                    end
	                end
	                if total > 0 and hits >= math.max(1, math.floor(total * 0.3)) then result = true end
	            end
	        end
	        cache[model] = result and true or (os.clock() + 40)
	        return result
	    end
	    local function nameInfo(self, name)
	        local cache = self._tgNames
	        local cached = cache[name]
	        if cached then return cached end
	        cached = (nameHit(self, name) and 1 or 0)
	            + (matchPlain(name, EXCLUDE_WORDS) and 2 or 0)
	            + (matchPlain(name, GAMEPLAY_WORDS) and 4 or 0)
	        cache[name] = cached
	        return cached
	    end
	    local function gpUp(self, node)
	        if node == nil or node == workspace then return false end
	        local cache = self._tgGp
	        local entry = cache[node]
	        if entry and (entry[2] == nil or os.clock() < entry[2]) then return entry[1] end
	        local result = false
	        if node:IsA("Model") then
	            if bit32.band(nameInfo(self, node.Name), 4) ~= 0 then
	                result = true
	            elseif node:FindFirstChildOfClass("Humanoid") then
	                result = true
	            end
	        end
	        if not result then result = gpUp(self, node.Parent) end
	        if result then
	            cache[node] = {true, nil}
	        else
	            cache[node] = {false, os.clock() + 10}
	        end
	        return result
	    end
	    local function chainOf(self, node)
	        if node == nil or node == workspace then return 0 end
	        local cache = self._tgChain
	        local entry = cache[node]
	        if entry and (entry[2] == nil or os.clock() < entry[2]) then return entry[1] end
	        local value, expires
	        if gpUp(self, node) then
	            value = -1
	        else
	            local info = nameInfo(self, node.Name)
	            local isModel = node:IsA("Model")
	            if isModel and bit32.band(info, 2) ~= 0 then
	                value = -1
	            elseif bit32.band(info, 1) ~= 0 then
	                value = 1
	            else
	                local parentValue = chainOf(self, node.Parent)
	                if parentValue == -1 or parentValue == 1 then
	                    value = parentValue
	                elseif parentValue == 2 then
	                    value, expires = 2, os.clock() + 8
	                elseif isModel and treeModel(self, node) then
	                    value, expires = 2, os.clock() + 8
	                else
	                    value, expires = 0, os.clock() + 8
	                end
	            end
	        end
	        cache[node] = {value, expires}
	        return value
	    end
	    local function isFoliage(self, instance)
	        local info = nameInfo(self, instance.Name)
	        if bit32.band(info, 4) ~= 0 then return false end
	        local parent = instance.Parent
	        if gpUp(self, parent) then return false end
	        if bit32.band(info, 2) ~= 0 then return false end
	        if bit32.band(info, 1) ~= 0 then return true, true end
	        local value = chainOf(self, parent)
	        if value == 1 then return true, true end
	        if value == 2 then return true, false end
	        return false
	    end
	    local function hideVegetationInstance(self, instance)
	        local saved = self._tgSaved
	        if saved[instance] or not instance or not instance.Parent then return end
	        local settings = self.Settings
	        if instance:IsA("BasePart") then
	            local size = instance.Size
	            if math.max(size.X, size.Z) > 90 then return end
	            if math.max(size.X, size.Z) > 45 and not nameHit(self, instance.Name) then
	                local okFoliage, byName = isFoliage(self, instance)
	                if not (okFoliage and byName) then return end
	            end
	            if settings.RemoveGrass and instance.Material == Enum.Material.Grass then
	                saved[instance] = {kind = "mat", material = instance.Material}
	                instance.Material = Enum.Material.Ground
	                return
	            end
	            local leafy = instance.Material == Enum.Material.LeafyGrass and (settings.RemoveGrass or settings.RemoveTree)
	            if not (leafy or isFoliage(self, instance)) then return end
	            saved[instance] = {
	                kind = "part", transparency = instance.Transparency, castShadow = instance.CastShadow,
	                canCollide = instance.CanCollide, canQuery = instance.CanQuery, canTouch = instance.CanTouch,
	            }
	            instance.Transparency = 1
	            instance.CastShadow = false
	        elseif instance:IsA("Decal") or instance:IsA("Texture") then
	            if not isFoliage(self, instance) then return end
	            saved[instance] = {kind = "decal", transparency = instance.Transparency}
	            instance.Transparency = 1
	        elseif instance:IsA("ParticleEmitter") or instance:IsA("Beam") or instance:IsA("Trail") then
	            if not isFoliage(self, instance) then return end
	            saved[instance] = {kind = "fx", enabled = instance.Enabled}
	            instance.Enabled = false
	        end
	    end
	    local function setTerrainGrassHidden(self, hidden)
	        local terrain = workspace:FindFirstChildOfClass("Terrain")
	        if not terrain then return end
	        local function setDecoration(value)
	            local okCurrent, currentValue = pcall(function() return terrain.Decoration end)
	            if okCurrent and currentValue == value then return end
	            local okSet = pcall(function() terrain.Decoration = value end)
	            if (not okSet or terrain.Decoration ~= value) and type(sethiddenproperty) == "function" then
	                pcall(sethiddenproperty, terrain, "Decoration", value)
	            end
	        end
	        if hidden then
	            if self._terrainDecorationOriginal == nil then
	                local ok, value = pcall(function() return terrain.Decoration end)
	                if ok then self._terrainDecorationOriginal = value end
	            end
	            setDecoration(false)
	        elseif self._terrainDecorationOriginal ~= nil then
	            setDecoration(self._terrainDecorationOriginal)
	            self._terrainDecorationOriginal = nil
	        end
	    end
	    local function restoreVegetation(self)
	        self._removeActive = false
	        self._removeGen = (self._removeGen or 0) + 1
	        if self._removeConn then self._removeConn:Disconnect(); self._removeConn = nil end
	        if self._removeConn2 then self._removeConn2:Disconnect(); self._removeConn2 = nil end
	        for instance, saved in pairs(self._tgSaved or {}) do
	            pcall(function()
	                if saved.kind == "part" then
	                    instance.Transparency = saved.transparency
	                    instance.CastShadow = saved.castShadow
	                    instance.CanCollide = saved.canCollide
	                    instance.CanQuery = saved.canQuery
	                    instance.CanTouch = saved.canTouch
	                elseif saved.kind == "mat" then
	                    instance.Material = saved.material
	                elseif saved.kind == "decal" then
	                    instance.Transparency = saved.transparency
	                elseif saved.kind == "fx" then
	                    instance.Enabled = saved.enabled
	                end
	            end)
	        end
	        self._tgSaved = setmetatable({}, {__mode = "k"})
	        setTerrainGrassHidden(self, false)
	    end
	    local function scanVegetation(self, generation)
	        local stack = {workspace}
	        local startedAt = os.clock()
	        while #stack > 0 do
	            if generation ~= self._removeGen or not self._removeActive or unloaded then return end
	            local node = table.remove(stack)
	            local okChildren, children = pcall(function() return node:GetChildren() end)
	            if okChildren then
	                for _, child in ipairs(children) do
	                    pcall(hideVegetationInstance, self, child)
	                    if not (child:IsA("Model") and child:FindFirstChildOfClass("Humanoid"))
	                        and not child:IsA("Terrain") then
	                        stack[#stack + 1] = child
	                    end
	                end
	            end
	            if os.clock() - startedAt > 0.004 then task.wait(); startedAt = os.clock() end
	        end
	    end
	    local function applyVegetation(self)
	        local settings = self.Settings
	        local patterns, custom = {}, {}
	        if settings.RemoveTree then
	            for _, pattern in ipairs(TREE_PATTERNS) do patterns[#patterns + 1] = pattern end
	            for _, word in ipairs({
	                "beechwoodtreevar0", "beechwoodtreevar2", "beechwoodtreevar3", "bushvar1",
	                "deadredwoodtreevar1", "dogwoodtreevar0", "fernvar1", "mapleleaftreevar0",
	                "redwoodtreevar0", "redwoodtreevar1", "leaves", "trunk",
	            }) do custom[#custom + 1] = word end
	        end
	        if settings.RemoveGrass then
	            for _, pattern in ipairs(GRASS_PATTERNS) do patterns[#patterns + 1] = pattern end
	        end
	        for word in string.gmatch(string.lower(settings.Keywords or ""), "[^,]+") do
	            word = word:match("^%s*(.-)%s*$")
	            if word ~= "" then custom[#custom + 1] = word end
	        end
	        self._tgPatterns = patterns
	        self._tgCustom = custom
	        self._tgCache = setmetatable({}, {__mode = "k"})
	        self._tgNames = {}
	        self._tgGp = setmetatable({}, {__mode = "k"})
	        self._tgChain = setmetatable({}, {__mode = "k"})
	        self._tgSaved = self._tgSaved or setmetatable({}, {__mode = "k"})
	        setTerrainGrassHidden(self, settings.RemoveGrass == true)
	        if #patterns == 0 then self._removeActive = false; return end

	        self._removeActive = true
	        self._removeGen = (self._removeGen or 0) + 1
	        local generation = self._removeGen
	        if self._removeConn then self._removeConn:Disconnect() end
	        if self._removeConn2 then self._removeConn2:Disconnect() end
	        local queue, head, spent = {}, 1, 0
	        self._removeConn = workspace.DescendantAdded:Connect(function(instance)
	            if not (self._removeActive and generation == self._removeGen) then return end
	            if spent < 0.003 then
	                local startedAt = os.clock()
	                pcall(hideVegetationInstance, self, instance)
	                spent += os.clock() - startedAt
	            else
	                queue[#queue + 1] = instance
	            end
	        end)
	        self._removeConn2 = RunService.RenderStepped:Connect(function()
	            spent = 0
	            if head > #queue then
	                if head > 1 then queue, head = {}, 1 end
	                return
	            end
	            if not self._removeActive or generation ~= self._removeGen then return end
	            local startedAt = os.clock()
	            while head <= #queue do
	                local instance = queue[head]
	                queue[head] = false
	                head += 1
	                if instance and instance.Parent then pcall(hideVegetationInstance, self, instance) end
	                if os.clock() - startedAt > 0.0025 then break end
	            end
	        end)
	        task.spawn(function()
	            local reassertAt = os.clock() + 10
	            while self._removeActive and generation == self._removeGen and not unloaded do
	                task.wait(2)
	                if generation ~= self._removeGen then break end
	                if settings.RemoveGrass then setTerrainGrassHidden(self, true) end
	                if os.clock() >= reassertAt then
	                    reassertAt = os.clock() + 10
	                    local snapshot = {}
	                    for instance in pairs(self._tgSaved) do snapshot[#snapshot + 1] = instance end
	                    for index, instance in ipairs(snapshot) do
	                        if generation ~= self._removeGen then break end
	                        local saved = self._tgSaved[instance]
	                        if saved and instance.Parent then
	                            pcall(function()
	                                if saved.kind == "part" or saved.kind == "decal" then
	                                    if instance.Transparency ~= 1 then instance.Transparency = 1 end
	                                elseif saved.kind == "fx" then
	                                    if instance.Enabled then instance.Enabled = false end
	                                elseif saved.kind == "mat" then
	                                    if instance.Material == Enum.Material.Grass then instance.Material = Enum.Material.Ground end
	                                end
	                            end)
	                        end
	                        if index % 300 == 0 then task.wait() end
	                    end
	                end
	            end
	        end)
	        scanVegetation(self, generation)
	    end
	    local function syncVegetation()
	        local removeTrees = options.RemoveTrees == true
	        local removeGrass = options.RemoveGrass == true
	        if removeTrees == vegetation.Settings.RemoveTree and removeGrass == vegetation.Settings.RemoveGrass then return end
	        restoreVegetation(vegetation)
	        vegetation.Settings.RemoveTree = removeTrees
	        vegetation.Settings.RemoveGrass = removeGrass
	        if removeTrees or removeGrass then applyVegetation(vegetation) end
	    end

	    local function weatherThemeActive()
	        local activeTheme = controlState["Visual|WORLD|Theme"]
	        if type(activeTheme) == "table" then activeTheme = activeTheme[1] end
	        return activeTheme == "Rain" or activeTheme == "Snow"
	    end

	    local function lightingActive()
	        return options.Fullbright or options.CustomDaytime or options.NoFog
	            or options.CustomFog or options.NoShadow
	    end

	    local function normalizedClockTime(value)
	        local timeValue = math.clamp(tonumber(value) or 14, 0, 24)
	        -- 24:00 and 00:00 are the same instant. Use 0 internally to avoid
	        -- a 24/0 boundary oscillation on clients that normalize ClockTime.
	        return timeValue >= 24 and 0 or timeValue
	    end

	    local function applyFogSettings(themeActive)
	        local noFogEnabled = options.NoFog == true
	        local customFogEnabled = options.CustomFog == true

	        -- No Fog temporarily takes priority, but Custom Fog's options remain
	        -- untouched and are reapplied as soon as No Fog is disabled.
	        if noFogEnabled then
	            holdGroup("Fog")
	            reattachAtmospheres()
	            Lighting.FogStart = 0
	            Lighting.FogEnd = 100000
	            Lighting.FogColor = Color3.fromRGB(255, 255, 255)

	            local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	            if atmosphere then
	                pcall(function()
	                    atmosphere.Density = 0
	                    atmosphere.Offset = 0
	                    atmosphere.Glare = 0
	                    atmosphere.Haze = 0
	                end)
	            end
	        elseif customFogEnabled then
	            holdGroup("Fog")
	            local fogStart = math.clamp(tonumber(options.FogStart) or 0, 0, 20000)
	            local fogEnd = math.clamp(tonumber(options.FogEnd) or 1000, fogStart + 1, 50000)
	            local fogColor = options.FogColor or Color3.fromRGB(205, 215, 230)
	            Lighting.FogStart = fogStart
	            Lighting.FogEnd = fogEnd
	            Lighting.FogColor = fogColor

	            detachAtmospheres()
	        elseif not themeActive then
	            releaseGroup("Fog")
	            reattachAtmospheres()
	            restoreAtmosphere()
	        end
	    end

	    local function applyLighting()
	        local themeActive = weatherThemeActive()
	        if not lightingActive() then
	            if fogEnforcerConnection then
	                disconnect(fogEnforcerConnection)
	                fogEnforcerConnection = nil
	            end
	            if themeActive then
	                -- WeatherTheme owns the lighting while a weather preset is active.
	                releaseGroup("Shadow")
	            else
	                restoreLighting()
	            end
	            return
	        end
	        snapshotLighting()
	        if options.Fullbright then
	            holdGroup("Light")
	            Lighting.Brightness = math.clamp(tonumber(options.Brightness) or 3, 1, 6)
	            Lighting.Ambient = Color3.fromRGB(200, 200, 200)
	            Lighting.OutdoorAmbient = Color3.fromRGB(200, 200, 200)
	        elseif not themeActive then
	            releaseGroup("Light")
	        end
	        if options.CustomDaytime then
	            holdGroup("Clock")
	            Lighting.ClockTime = normalizedClockTime(options.Daytime)
	        elseif not themeActive then
	            releaseGroup("Clock")
	        end

	        applyFogSettings(themeActive)

	        if options.NoShadow then
	            holdGroup("Shadow")
	            Lighting.GlobalShadows = false
	        else
	            releaseGroup("Shadow")
	        end

	        local shouldEnforceFog = options.CustomFog == true or options.NoFog == true
	        if shouldEnforceFog and not fogEnforcerConnection then
	            fogEnforcerConnection = RunService.Heartbeat:Connect(function()
	                if unloaded then return end
	                local now = os.clock()
	                if now < nextFogEnforceAt then return end
	                nextFogEnforceAt = now + 0.2
	                pcall(function() applyFogSettings(weatherThemeActive()) end)
	            end)
	        elseif not shouldEnforceFog and fogEnforcerConnection then
	            disconnect(fogEnforcerConnection)
	            fogEnforcerConnection = nil
	        end
	    end

	    local function sync()
	        local function get(label, default)
	            local value = controlState["Visual|WORLD|" .. label]
	            if value == nil then return default end
	            return value
	        end
	        local oldLowTexture = options.LowTexture == true
	        local oldCleanSky = options.CleanSky == true
	        options.Fullbright = get("Fullbright", false) == true
	        options.CustomDaytime = get("Custom Daytime", false) == true
	        options.Daytime = math.clamp(tonumber(get("Daytime", 14)) or 14, 0, 24)
	        options.Brightness = 3
	        options.NoFog = get("No Fog", false) == true
	        options.CustomFog = get("Custom Fog", false) == true
	        options.FogStart = math.clamp(tonumber(get("Fog Start", 45)) or 45, 0, 20000)
	        options.FogEnd = math.clamp(tonumber(get("Fog End", 850)) or 850, 1, 50000)
	        options.FogColor = hexToColor(get("Fog Color", "CDD7E6"), Color3.fromRGB(205, 215, 230))
	        options.FogDecay = hexToColor(get("Atmosphere Decay", "AAB8CC"), Color3.fromRGB(170, 184, 204))
	        options.AtmosphereDensity = math.clamp(tonumber(get("Atmosphere Density", 22)) or 22, 0, 100)
	        options.AtmosphereHaze = math.clamp(tonumber(get("Atmosphere Haze", 1.2)) or 1.2, 0, 10)
	        options.AtmosphereGlare = math.clamp(tonumber(get("Atmosphere Glare", 0.15)) or 0.15, 0, 10)
	        options.AtmosphereOffset = math.clamp(tonumber(get("Atmosphere Offset", 0)) or 0, -100, 100)
	        options.NoShadow = get("No Shadow", false) == true
	        options.CleanSky = get("Clean Sky", false) == true
	        options.LowTexture = get("Low Texture", false) == true
	        options.RemoveTrees = get("Remove Trees", false) == true
	        options.RemoveGrass = get("Remove Grass", false) == true
	        applyLighting()
	        if oldLowTexture ~= options.LowTexture then applyTextures() end
	        if oldCleanSky ~= options.CleanSky then applySky() end
	        syncWatchers()
	        syncVegetation()
	    end

	    local function destroy()
	        options.Fullbright, options.CustomDaytime, options.NoFog = false, false, false
	        options.CustomFog, options.NoShadow = false, false
	        options.CleanSky, options.LowTexture = false, false
	        if fogEnforcerConnection then
	            disconnect(fogEnforcerConnection)
	            fogEnforcerConnection = nil
	        end
	        textureGeneration += 1
	        skyGeneration += 1
	        syncWatchers()
	        restoreTextures()
	        restoreSkies()
	        restoreVegetation(vegetation)
	        restoreLighting()
	    end

	    return {Sync = sync, Destroy = destroy}
	end)()

	local WeatherTheme = (function()
	    local Lighting = game:GetService("Lighting")
	    local TweenService = game:GetService("TweenService")
	    local Debris = game:GetService("Debris")
	    local KEY = "Visual|WORLD|Theme"
	    local WORLD_PREFIX = "Visual|WORLD|"
	    local LIGHT_KEYS = {"Brightness", "ClockTime", "FogEnd", "FogStart", "FogColor", "Ambient", "OutdoorAmbient"}
	    local OWNER = {
	        Brightness = {"Fullbright"}, Ambient = {"Fullbright"}, OutdoorAmbient = {"Fullbright"},
	        ClockTime = {"Custom Daytime"},
	        FogEnd = {"Custom Fog", "No Fog"}, FogStart = {"Custom Fog", "No Fog"}, FogColor = {"Custom Fog", "No Fog"},
	    }
	    local PRESETS = {
	        Rain = {
	            Lighting = {
	                FogColor = Color3.fromRGB(74, 82, 100),
	                FogStart = 18,
	                FogEnd = 360,
	                Ambient = Color3.fromRGB(92, 98, 116),
	                OutdoorAmbient = Color3.fromRGB(70, 78, 96),
	                Brightness = 1.15,
	                ClockTime = 13,
	            },
	            CC = {TintColor = Color3.fromRGB(184, 194, 214), Contrast = 0.08, Saturation = -0.22, Brightness = -0.015},
	            Atmosphere = {
	                Color = Color3.fromRGB(150, 162, 184),
	                Decay = Color3.fromRGB(78, 88, 112),
	                Density = 0.22,
	                Offset = 0.05,
	                Glare = 0.15,
	                Haze = 1.1,
	            },
	            Bloom = {Intensity = 0.16, Size = 20, Threshold = 1.15},
	            Rays = {Intensity = 0.04, Spread = 0.72},
	            DOF = {FarIntensity = 0.12, FocusDistance = 70, InFocusRadius = 140, NearIntensity = 0},
	            AnchorSize = Vector3.new(340, 1, 340),
	            Offset = Vector3.new(0, 48, 0),
	        },
	        Snow = {
	            Lighting = {
	                FogColor = Color3.fromRGB(208, 227, 250),
	                FogStart = 10,
	                FogEnd = 430,
	                Ambient = Color3.fromRGB(112, 134, 168),
	                OutdoorAmbient = Color3.fromRGB(142, 164, 198),
	                Brightness = 2.4,
	                ClockTime = 9.5,
	            },
	            CC = {TintColor = Color3.fromRGB(226, 238, 255), Contrast = 0.05, Saturation = -0.05, Brightness = 0.02},
	            Atmosphere = {
	                Color = Color3.fromRGB(200, 224, 252),
	                Decay = Color3.fromRGB(150, 184, 236),
	                Density = 0.42,
	                Offset = 0.1,
	                Glare = 2.6,
	                Haze = 2.6,
	            },
	            Bloom = {Intensity = 0.85, Size = 32, Threshold = 0.78},
	            Rays = {Intensity = 0.42, Spread = 0.9},
	            DOF = {FarIntensity = 0.2, FocusDistance = 55, InFocusRadius = 95, NearIntensity = 0},
	            AnchorSize = Vector3.new(260, 1, 260),
	            Offset = Vector3.new(0, 42, 0),
	        },

	        Autumn = {
	            Lighting = {
	                FogColor = Color3.fromRGB(226, 172, 112),
	                FogStart = 40,
	                FogEnd = 700,
	                Ambient = Color3.fromRGB(128, 92, 64),
	                OutdoorAmbient = Color3.fromRGB(164, 120, 80),
	                Brightness = 2.2,
	                ClockTime = 16.6,
	            },
	            CC = {TintColor = Color3.fromRGB(255, 228, 194), Contrast = 0.08, Saturation = 0.16, Brightness = 0.01},
	            Atmosphere = {
	                Color = Color3.fromRGB(236, 182, 122),
	                Decay = Color3.fromRGB(188, 112, 62),
	                Density = 0.28,
	                Offset = 0.12,
	                Glare = 1.8,
	                Haze = 2.1,
	            },
	            Bloom = {Intensity = 0.62, Size = 28, Threshold = 0.85},
	            Rays = {Intensity = 0.52, Spread = 0.92},
	            AnchorSize = Vector3.new(260, 1, 260),
	            Offset = Vector3.new(0, 40, 0),
	        },
	        Sakura = {
	            Lighting = {
	                FogColor = Color3.fromRGB(255, 218, 230),
	                FogStart = 35,
	                FogEnd = 650,
	                Ambient = Color3.fromRGB(150, 118, 138),
	                OutdoorAmbient = Color3.fromRGB(192, 152, 172),
	                Brightness = 2.3,
	                ClockTime = 10,
	            },
	            CC = {TintColor = Color3.fromRGB(255, 232, 242), Contrast = 0.04, Saturation = 0.14, Brightness = 0.02},
	            Atmosphere = {
	                Color = Color3.fromRGB(255, 216, 232),
	                Decay = Color3.fromRGB(238, 170, 200),
	                Density = 0.3,
	                Offset = 0.12,
	                Glare = 1.7,
	                Haze = 2.0,
	            },
	            Bloom = {Intensity = 0.72, Size = 30, Threshold = 0.82},
	            Rays = {Intensity = 0.42, Spread = 0.9},
	            AnchorSize = Vector3.new(260, 1, 260),
	            Offset = Vector3.new(0, 40, 0),
	        },
	    }

	    local SPLASH_COLOR = Color3.fromRGB(215, 235, 255)
	    local flashToken = 0
	    local current = "None"
	    local savedLighting
	    local atmosphere, atmosphereCreated, atmosphereSaved
	    local effects = {}
	    local emitterList = {}
	    local swayAmount = 0
	    local applyToken = 0
	    local anchor
	    local groundFolder, groundConn
	    local rainSky, hiddenSkies, cloudsSaved = nil, {}, nil
	    local stepConn, enforceConn
	    local puddleConn, puddleFolder
	    local sakuraFolder, sakuraConn, sakuraPetals = nil, nil, {}
	    local lightningFolder
	    local stopGround, stopRainSky, stopSakuraPetals

	    local function ownedElsewhere(key)
	        local owners = OWNER[key]
	        if owners then
	            for _, toggle in ipairs(owners) do
	                if controlState[WORLD_PREFIX .. toggle] == true then return true end
	            end
	        end

	        -- The legacy World Settings controller also writes these properties.
	        -- Treat it as the sole owner while enabled so the weather enforcer
	        -- never alternates values with FullBright/CustomTime/NoFog.
	        local legacy = State.PerfObj and State.PerfObj.Settings
	        if legacy and legacy.Enabled == true then
	            if legacy.FullBright == true
	                and (key == "Brightness" or key == "Ambient" or key == "OutdoorAmbient") then
	                return true
	            end
	            if legacy.CustomTime == true and key == "ClockTime" then return true end
	            if legacy.NoFog == true and (key == "FogStart" or key == "FogEnd" or key == "FogColor") then
	                return true
	            end
	        end
	        return false
	    end

	    local function snapshotLighting()
	        if savedLighting then return end
	        savedLighting = {}
	        for _, key in ipairs(LIGHT_KEYS) do savedLighting[key] = Lighting[key] end
	    end

	    local function restoreLighting()
	        if not savedLighting then return end
	        for key, value in pairs(savedLighting) do
	            if not ownedElsewhere(key) then pcall(function() Lighting[key] = value end) end
	        end
	        savedLighting = nil
	    end

	    local function stopPuddles()
	        if puddleConn then puddleConn:Disconnect() puddleConn = nil end
	        if puddleFolder then pcall(function() puddleFolder:Destroy() end) puddleFolder = nil end
	    end

	    stopSakuraPetals = function()
	        if sakuraConn then sakuraConn:Disconnect() sakuraConn = nil end
	        for _, record in ipairs(sakuraPetals) do
	            if record.part then pcall(function() record.part:Destroy() end) end
	        end
	        table.clear(sakuraPetals)
	        if sakuraFolder then pcall(function() sakuraFolder:Destroy() end) sakuraFolder = nil end
	    end

	    local function cleanup()
	        flashToken += 1
	        applyToken += 1
	        stopPuddles()
	        stopGround()
	        stopRainSky()
	        stopSakuraPetals()
	        if lightningFolder then pcall(function() lightningFolder:Destroy() end) lightningFolder = nil end
	        emitterList = {}
	        if stepConn then stepConn:Disconnect() stepConn = nil end
	        if enforceConn then enforceConn:Disconnect() enforceConn = nil end
	        for _, effect in ipairs(effects) do pcall(function() effect:Destroy() end) end
	        effects = {}
	        if atmosphere then
	            if atmosphereCreated then
	                pcall(function() atmosphere:Destroy() end)
	            elseif atmosphere.Parent and atmosphereSaved then
	                for key, value in pairs(atmosphereSaved) do pcall(function() atmosphere[key] = value end) end
	            end
	        end
	        atmosphere, atmosphereCreated, atmosphereSaved = nil, false, nil
	        if anchor then pcall(function() anchor:Destroy() end) anchor = nil end
	    end

	    local function updateAnchor()
	        if unloaded or not anchor then return end
	        if anchor.Parent ~= workspace then pcall(function() anchor.Parent = workspace end) end
	        local cam = workspace.CurrentCamera
	        if cam then
	            local offX = anchor:GetAttribute("OffX") or 0
	            local offY = anchor:GetAttribute("OffY") or 30
	            local offZ = anchor:GetAttribute("OffZ") or 0
	            anchor.CFrame = CFrame.new(cam.CFrame.Position
	                + cam.CFrame.RightVector * offX
	                + Vector3.new(0, offY, 0)
	                + cam.CFrame.LookVector * math.abs(offZ))
	        end
	    end

	    local function newEmitter(parent, props)
	        local emitter = Instance.new("ParticleEmitter")
	        emitter.Enabled = true
	        emitter.EmissionDirection = Enum.NormalId.Bottom
	        emitter.LockedToPart = false
	        emitter.ZOffset = 2
	        emitter.LightEmission = 0.25
	        emitter.SpreadAngle = Vector2.new(10, 10)
	        pcall(function() emitter.Shape = Enum.ParticleEmitterShape.Box end)
	        pcall(function() emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume end)
	        for key, value in pairs(props) do pcall(function() emitter[key] = value end) end
	        emitter:SetAttribute("BaseRate", emitter.Rate)
	        if swayAmount > 0 then
	            emitter:SetAttribute("Sway", swayAmount)
	            emitter:SetAttribute("BaseAccel", emitter.Acceleration)
	        end
	        emitterList[#emitterList + 1] = emitter
	        emitter.Parent = parent
	        return emitter
	    end

	    local function characterList(extra)
	        local list = {extra}
	        for _, plr in ipairs(Players:GetPlayers()) do
	            if plr.Character then list[#list + 1] = plr.Character end
	        end
	        return list
	    end

	    local coverParams = RaycastParams.new()
	    coverParams.FilterType = Enum.RaycastFilterType.Exclude

	    local function computeCoverage()
	        local cam = workspace.CurrentCamera
	        if not cam then return 0 end
	        local filter = characterList(anchor)
	        if puddleFolder then filter[#filter + 1] = puddleFolder end
	        if groundFolder then filter[#filter + 1] = groundFolder end
	        coverParams.FilterDescendantsInstances = filter
	        local origin = cam.CFrame.Position
	        local offsets = {Vector3.new(0, 0, 0), Vector3.new(7, 0, 0), Vector3.new(-7, 0, 0), Vector3.new(0, 0, 7), Vector3.new(0, 0, -7)}
	        local covered = 0
	        for _, offset in ipairs(offsets) do
	            local hit = workspace:Raycast(origin + offset, Vector3.new(0, 70, 0), coverParams)
	            if hit and hit.Instance.Transparency < 0.9 then covered += 1 end
	        end
	        return (covered / #offsets) * 0.96
	    end

	    stopGround = function()
	        if groundConn then groundConn:Disconnect() groundConn = nil end
	        if groundFolder then pcall(function() groundFolder:Destroy() end) groundFolder = nil end
	    end

	    local function startGround(kind)
	        stopGround()
	        local folder = Instance.new("Folder")
	        folder.Name = "EdgeWeatherGround"
	        folder.Parent = workspace
	        groundFolder = folder
	        local plane = Instance.new("Part")
	        plane.Name = "EdgeWeatherGroundPlane"
	        plane.Anchored, plane.CanCollide, plane.CanQuery, plane.CanTouch, plane.CastShadow = true, false, false, false, false
	        plane.Transparency = 1
	        plane.Size = Vector3.new(80, 0.2, 80)
	        plane.Parent = folder
	        local function groundEmitter(props)
	            local emitter = Instance.new("ParticleEmitter")
	            emitter.LockedToPart = false
	            emitter.EmissionDirection = Enum.NormalId.Top
	            emitter.LightInfluence = 0
	            pcall(function() emitter.Shape = Enum.ParticleEmitterShape.Box end)
	            pcall(function() emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume end)
	            for key, value in pairs(props) do pcall(function() emitter[key] = value end) end
	            emitter:SetAttribute("BaseRate", emitter.Rate)
	            emitterList[#emitterList + 1] = emitter
	            emitter.Parent = plane
	            return emitter
	        end
	        if kind == "Snow" then
	            groundEmitter({
	                Texture = "rbxasset://textures/particles/sparkles_main.dds",
	                Color = ColorSequence.new(Color3.fromRGB(225, 240, 255)),
	                Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 0)}),
	                Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.1), NumberSequenceKeypoint.new(1, 1)}),
	                Rate = 110, Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(0, 0.4),
	                SpreadAngle = Vector2.new(0, 0), LightEmission = 1, ZOffset = 1,
	            })
	            groundEmitter({
	                Texture = "rbxasset://textures/particles/smoke_main.dds",
	                Color = ColorSequence.new(Color3.fromRGB(235, 245, 255)),
	                Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 9), NumberSequenceKeypoint.new(1, 18)}),
	                Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.88), NumberSequenceKeypoint.new(1, 1)}),
	                Rate = 6, Lifetime = NumberRange.new(7, 10), Speed = NumberRange.new(0.5, 1.5),
	                Acceleration = Vector3.new(1.5, 0, 0.8), SpreadAngle = Vector2.new(70, 70), LightEmission = 0.35, ZOffset = 0,
	            })
	        elseif kind == "Autumn" then
	            groundEmitter({
	                Texture = "rbxasset://textures/particles/sparkles_main.dds",
	                Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 190, 70)), ColorSequenceKeypoint.new(1, Color3.fromRGB(205, 90, 40))}),
	                Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.5, 0.9), NumberSequenceKeypoint.new(1, 0.4)}),
	                Squash = NumberSequence.new(2.2),
	                Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.1), NumberSequenceKeypoint.new(0.85, 0.2), NumberSequenceKeypoint.new(1, 1)}),
	                Rate = 26, Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(2.5, 6),
	                Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-260, 260),
	                Acceleration = Vector3.new(7, 0.8, 2), SpreadAngle = Vector2.new(70, 20), LightEmission = 0.2, ZOffset = 1,
	            })
	            groundEmitter({
	                Texture = "rbxasset://textures/particles/smoke_main.dds",
	                Color = ColorSequence.new(Color3.fromRGB(240, 190, 125)),
	                Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 7), NumberSequenceKeypoint.new(1, 13)}),
	                Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.92), NumberSequenceKeypoint.new(1, 1)}),
	                Rate = 4, Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(0.5, 1.2),
	                Acceleration = Vector3.new(1.2, 0, 0.6), SpreadAngle = Vector2.new(70, 70), LightEmission = 0.3,
	            })
	        end
	        local nextUpdate = 0
	        local groundParams = RaycastParams.new()
	        groundParams.FilterType = Enum.RaycastFilterType.Exclude
	        groundConn = RunService.Heartbeat:Connect(function()
	            if unloaded then return end
	            local now = os.clock()
	            if now < nextUpdate then return end
	            nextUpdate = now + 0.15
	            local cam = workspace.CurrentCamera
	            if not cam then return end
	            local filter = characterList(folder)
	            if puddleFolder then filter[#filter + 1] = puddleFolder end
	            groundParams.FilterDescendantsInstances = filter
	            local hit = workspace:Raycast(cam.CFrame.Position + Vector3.new(0, 2, 0), Vector3.new(0, -60, 0), groundParams)
	            if hit then
	                plane.Position = hit.Position + Vector3.new(0, 0.1, 0)
	                for _, emitter in ipairs(plane:GetChildren()) do
	                    if emitter:IsA("ParticleEmitter") then emitter.Enabled = true end
	                end
	            else
	                for _, emitter in ipairs(plane:GetChildren()) do
	                    if emitter:IsA("ParticleEmitter") then emitter.Enabled = false end
	                end
	            end
	        end)
	    end

	    local function startSakuraPetals()
	        stopSakuraPetals()
	        local folder = Instance.new("Folder")
	        folder.Name = "EdgeSakuraPetals"
	        folder.Parent = workspace
	        sakuraFolder = folder

	        local palette = {
	            Color3.fromRGB(255, 224, 236),
	            Color3.fromRGB(255, 194, 218),
	            Color3.fromRGB(255, 238, 244),
	            Color3.fromRGB(246, 174, 204),
	        }
	        local maximum = 54
	        local spawnClock = 0
	        local spawnEvery = 0.16

	        local function spawnPetal(camera)
	            local angle = math.random() * math.pi * 2
	            local radius = math.random(18, 43)
	            local position = camera.CFrame.Position + Vector3.new(
	                math.cos(angle) * radius,
	                math.random(13, 30),
	                math.sin(angle) * radius
	            )
	            local length = 0.22 + math.random() * 0.16
	            local petal = Instance.new("Part")
	            petal.Name = "SakuraPetal"
	            petal.Shape = Enum.PartType.Ball
	            petal.Size = Vector3.new(length, 0.035, length * 1.3)
	            petal.Material = Enum.Material.SmoothPlastic
	            petal.Color = palette[math.random(1, #palette)]
	            petal.Transparency = 0.08 + math.random() * 0.12
	            petal.Reflectance = 0.025
	            petal.Anchored = true
	            petal.CanCollide, petal.CanTouch, petal.CanQuery = false, false, false
	            petal.CastShadow = false
	            petal.CFrame = CFrame.new(position) * CFrame.Angles(
	                math.rad(math.random(-55, 55)),
	                math.random() * math.pi * 2,
	                math.rad(math.random(-35, 35))
	            )
	            petal.Parent = folder

	            sakuraPetals[#sakuraPetals + 1] = {
	                part = petal,
	                position = position,
	                age = 0,
	                lifetime = 9 + math.random() * 4,
	                fallSpeed = 2.2 + math.random() * 1.8,
	                driftX = (math.random() - 0.5) * 2.2,
	                driftZ = (math.random() - 0.5) * 2.2,
	                phase = math.random() * math.pi * 2,
	                pitch = math.rad(math.random(-55, 55)),
	                yaw = math.random() * math.pi * 2,
	                roll = math.rad(math.random(-35, 35)),
	                pitchSpeed = (math.random() - 0.5) * 1.2,
	                yawSpeed = (math.random() - 0.5) * 1.5,
	                rollSpeed = (math.random() - 0.5) * 2.1,
	            }
	        end

	        sakuraConn = RunService.Heartbeat:Connect(function(dt)
	            if unloaded or not folder.Parent then return end
	            local camera = workspace.CurrentCamera
	            if not camera then return end
	
	            spawnClock += dt
	            while spawnClock >= spawnEvery and #sakuraPetals < maximum do
	                spawnClock -= spawnEvery
	                spawnPetal(camera)
	            end
	
	            local cameraPosition = camera.CFrame.Position
	            for i = #sakuraPetals, 1, -1 do
	                local record = sakuraPetals[i]
	                local petal = record.part
	                if not petal or not petal.Parent then
	                    table.remove(sakuraPetals, i)
	                else
	                    record.age += dt
	                    local sway = math.sin(record.age * 1.7 + record.phase)
	                    record.position += Vector3.new(
	                        record.driftX + sway * 0.65,
	                        -record.fallSpeed,
	                        record.driftZ + math.cos(record.age * 1.3 + record.phase) * 0.45
	                    ) * dt
	                    record.pitch += record.pitchSpeed * dt
	                    record.yaw += record.yawSpeed * dt
	                    record.roll += record.rollSpeed * dt
	                    petal.CFrame = CFrame.new(record.position)
	                        * CFrame.Angles(record.pitch + sway * 0.12, record.yaw, record.roll)
	
	                    local fade = math.clamp((record.lifetime - record.age) / 2.0, 0, 1)
	                    petal.Transparency = 0.08 + (1 - fade) * 0.82
	                    if record.age >= record.lifetime or record.position.Y < cameraPosition.Y - 18 then
	                        petal:Destroy()
	                        table.remove(sakuraPetals, i)
	                    end
	                end
	            end
	        end)
	    end

	    local RAIN_SKY_ASSET = 150284675

	    stopRainSky = function()
	        if rainSky then pcall(function() rainSky:Destroy() end) rainSky = nil end
	        for _, record in ipairs(hiddenSkies) do
	            pcall(function()
	                if record.sky and not record.sky.Parent then record.sky.Parent = record.parent end
	            end)
	        end
	        hiddenSkies = {}
	        if cloudsSaved then
	            for clouds, saved in pairs(cloudsSaved) do
	                pcall(function()
	                    if clouds.Parent then
	                        clouds.Enabled, clouds.Cover, clouds.Density, clouds.Color = saved.Enabled, saved.Cover, saved.Density, saved.Color
	                    end
	                end)
	            end
	            cloudsSaved = nil
	        end
	    end

	    local function loadRainSky()
	        local sky
	        local ok, objects = pcall(function() return game:GetObjects("rbxassetid://" .. RAIN_SKY_ASSET) end)
	        if ok and type(objects) == "table" then
	            for _, object in ipairs(objects) do
	                local found = object:IsA("Sky") and object or object:FindFirstChildWhichIsA("Sky", true)
	                if found then sky = found:Clone() break end
	            end
	            for _, object in ipairs(objects) do pcall(function() object:Destroy() end) end
	        elseif not ok then
	            sky = Instance.new("Sky")
	            for _, face in ipairs({"SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp"}) do
	                sky[face] = "rbxassetid://" .. RAIN_SKY_ASSET
	            end
	        end
	        return sky
	    end

	    local function startRainSky(token)
	        task.spawn(function()
	            local sky = loadRainSky()
	            if token ~= applyToken or unloaded then
	                if sky then pcall(function() sky:Destroy() end) end
	                return
	            end
	            if sky then
	                for _, existing in ipairs(Lighting:GetChildren()) do
	                    if existing:IsA("Sky") then
	                        hiddenSkies[#hiddenSkies + 1] = {sky = existing, parent = existing.Parent}
	                        pcall(function() existing.Parent = nil end)
	                    end
	                end
	                sky.Name = "EdgeRainSky"
	                sky.StarCount = 0
	                sky.Parent = Lighting
	                rainSky = sky
	            elseif controlState[WORLD_PREFIX .. "Low Graphics"] ~= true then
	                local terrain = workspace:FindFirstChildOfClass("Terrain")
	                local clouds = terrain and terrain:FindFirstChildOfClass("Clouds")
	                if not clouds and terrain then
	                    clouds = Instance.new("Clouds")
	                    clouds.Name = "EdgeRainClouds"
	                    clouds.Parent = terrain
	                end
	                if clouds then
	                    cloudsSaved = cloudsSaved or {}
	                    cloudsSaved[clouds] = {Enabled = clouds.Enabled, Cover = clouds.Cover, Density = clouds.Density, Color = clouds.Color}
	                    clouds.Enabled, clouds.Cover, clouds.Density = true, 0.92, 0.78
	                    clouds.Color = Color3.fromRGB(96, 104, 118)
	                end
	            end
	        end)
	    end

	    local function startPuddles()
	        stopPuddles()
	        local folder = Instance.new("Folder")
	        folder.Name = "EdgeRainPuddles"
	        folder.Parent = workspace
	        puddleFolder = folder
	        local params = RaycastParams.new()
	        params.FilterType = Enum.RaycastFilterType.Exclude

	        local function groundAt(position)
	            params.FilterDescendantsInstances = characterList(folder)
	            return workspace:Raycast(position + Vector3.new(0, 4, 0), Vector3.new(0, -24, 0), params)
	        end

	        local plane = Instance.new("Part")
	        plane.Name = "EdgeRainSplashPlane"
	        plane.Anchored, plane.CanCollide, plane.CanQuery, plane.CanTouch, plane.CastShadow = true, false, false, false, false
	        plane.Transparency = 1
	        plane.Size = Vector3.new(66, 0.2, 66)
	        plane.Parent = folder
	        local function planeEmitter(props)
	            local emitter = Instance.new("ParticleEmitter")
	            emitter.LockedToPart = false
	            emitter.EmissionDirection = Enum.NormalId.Top
	            emitter.LightInfluence = 0
	            emitter.ZOffset = 1
	            pcall(function() emitter.Shape = Enum.ParticleEmitterShape.Box end)
	            pcall(function() emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume end)
	            for key, value in pairs(props) do pcall(function() emitter[key] = value end) end
	            emitter.Parent = plane
	        end
	        planeEmitter({
	            Texture = "rbxasset://textures/particles/sparkles_main.dds",
	            Color = ColorSequence.new(SPLASH_COLOR),
	            Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.08)}),
	            Transparency = NumberSequence.new({
	                NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.65, 0.2), NumberSequenceKeypoint.new(1, 1),
	            }),
	            Rate = 240,
	            Lifetime = NumberRange.new(0.25, 0.45),
	            Speed = NumberRange.new(3, 7),
	            SpreadAngle = Vector2.new(45, 45),
	            Acceleration = Vector3.new(0, -48, 0),
	            LightEmission = 1,
	        })
	        planeEmitter({
	            Texture = "rbxasset://textures/particles/smoke_main.dds",
	            Color = ColorSequence.new(Color3.fromRGB(200, 220, 245)),
	            Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.4)}),
	            Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1)}),
	            Rate = 42,
	            Lifetime = NumberRange.new(0.3, 0.5),
	            Speed = NumberRange.new(0.5, 1.5),
	            SpreadAngle = Vector2.new(80, 80),
	            LightEmission = 0.8,
	        })

	        local alive = 0
	        local function ripple(position, maxSize, startSize)
	            if alive >= 48 then return end
	            alive += 1
	            task.delay(1.05, function() alive -= 1 end)
	            local part = Instance.new("Part")
	            part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	            part.Transparency = 1
	            part.Size = Vector3.new(startSize or 0.3, 0.05, startSize or 0.3)
	            part.CFrame = CFrame.new(position + Vector3.new(0, 0.06, 0))
	            part.Parent = folder
	            local surface = Instance.new("SurfaceGui")
	            surface.Face = Enum.NormalId.Top
	            surface.LightInfluence = 0
	            surface.AlwaysOnTop = false
	            surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	            surface.PixelsPerStud = 50
	            pcall(function() surface.Brightness = 2.5 end)
	            surface.Adornee = part
	            surface.Parent = part
	            local ring = Instance.new("Frame")
	            ring.Size = UDim2.fromScale(1, 1)
	            ring.BackgroundTransparency = 1
	            ring.BorderSizePixel = 0
	            ring.Parent = surface
	            local ringCorner = Instance.new("UICorner")
	            ringCorner.CornerRadius = UDim.new(0.5, 0)
	            ringCorner.Parent = ring
	            local line = Instance.new("UIStroke")
	            line.Color = Color3.new(1, 1, 1)
	            line.Thickness = 3
	            line.Transparency = 0
	            line.Parent = ring
	            TweenService:Create(part, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	                {Size = Vector3.new(maxSize, 0.05, maxSize)}):Play()
	            TweenService:Create(line, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
	                {Transparency = 1}):Play()
	            Debris:AddItem(part, 1)
	        end

	        local function splash(position, amount)
	            local part = Instance.new("Part")
	            part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	            part.Transparency = 1
	            part.Size = Vector3.new(0.2, 0.2, 0.2)
	            part.Position = position + Vector3.new(0, 0.15, 0)
	            part.Parent = folder
	            local emitter = Instance.new("ParticleEmitter")
	            emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	            emitter.Color = ColorSequence.new(SPLASH_COLOR)
	            emitter.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(1, 0.1)})
	            emitter.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})
	            emitter.Lifetime = NumberRange.new(0.35, 0.6)
	            emitter.Speed = NumberRange.new(7, 13)
	            emitter.SpreadAngle = Vector2.new(40, 40)
	            emitter.Acceleration = Vector3.new(0, -50, 0)
	            emitter.LightEmission = 1
	            emitter.LightInfluence = 0
	            emitter.Rate = 0
	            emitter.EmissionDirection = Enum.NormalId.Top
	            emitter.Parent = part
	            emitter:Emit(amount)
	            Debris:AddItem(part, 1)
	        end

	        local last, travelled, ambient, planeTimer, planeY = nil, 0, 0, 1, nil
	        puddleConn = RunService.Heartbeat:Connect(function(dt)
	            if unloaded then return end
	            local char = player.Character
	            local root = char and char:FindFirstChild("HumanoidRootPart")
	            local hum = char and char:FindFirstChildOfClass("Humanoid")
	            if not root or not hum then return end
	            local position = root.Position

	            planeTimer += dt
	            if planeTimer >= 0.1 then
	                planeTimer = 0
	                local hit = groundAt(position)
	                if hit then planeY = hit.Position.Y end
	            end
	            if planeY then plane.CFrame = CFrame.new(position.X, planeY + 0.1, position.Z) end

	            if last and hum.FloorMaterial ~= Enum.Material.Air then
	                travelled += (Vector3.new(position.X, 0, position.Z) - Vector3.new(last.X, 0, last.Z)).Magnitude
	            end
	            last = position
	            if travelled >= 2.8 then
	                travelled = 0
	                local hit = groundAt(position)
	                if hit then
	                    ripple(hit.Position, 5, 0.4)
	                    splash(hit.Position, 14)
	                end
	            end
	            ambient += dt
	            if ambient >= 0.07 then
	                ambient = 0
	                local angle, radius = math.random() * math.pi * 2, 2 + math.random() * 20
	                local hit = groundAt(position + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius))
	                if hit then
	                    ripple(hit.Position, 1.4 + math.random() * 1.6, 0.25)
	                    if math.random() < 0.35 then splash(hit.Position, 4) end
	                end
	            end
	        end)
	    end

	    local function startLightning()
	        flashToken += 1
	        local mine = flashToken
	        local flash
	        if controlState[WORLD_PREFIX .. "Fullbright"] ~= true then
	            flash = Instance.new("ColorCorrectionEffect")
	            flash.Name = "EdgeWeatherFlash"
	            flash.TintColor = Color3.fromRGB(224, 238, 255)
	            flash.Contrast = 0.12
	            flash.Parent = Lighting
	            effects[#effects + 1] = flash
	        end

	        local boltFolder = Instance.new("Folder")
	        boltFolder.Name = "EdgeWeatherLightning"
	        boltFolder.Parent = workspace
	        lightningFolder = boltFolder

	        local function spawnBolt()
	            local camera = workspace.CurrentCamera
	            if not camera or not boltFolder.Parent then return end
	            local cameraPosition = camera.CFrame.Position
	            local offset = Vector3.new(math.random(-48, 48), 0, math.random(-48, 48))
	            local rayOrigin = cameraPosition + offset + Vector3.new(0, 100, 0)
	            local rayParams = RaycastParams.new()
	            rayParams.FilterType = Enum.RaycastFilterType.Exclude
	            local excluded = {boltFolder}
	            if LP.Character then excluded[#excluded + 1] = LP.Character end
	            rayParams.FilterDescendantsInstances = excluded
	            local groundHit = workspace:Raycast(rayOrigin, Vector3.new(0, -230, 0), rayParams)
	            local bottom = groundHit and groundHit.Position or (cameraPosition + offset + Vector3.new(0, -12, 0))
	            local top = bottom + Vector3.new(0, 82 + math.random(0, 22), 0)
	            local points = {top}
	            for i = 1, 7 do
	                local alpha = i / 8
	                local base = top:Lerp(bottom, alpha)
	                points[#points + 1] = base + Vector3.new(math.random(-7, 7), math.random(-2, 2), math.random(-7, 7))
	            end
	            points[#points + 1] = bottom

	            local bolt = Instance.new("Folder")
	            bolt.Name = "LightningStrike"
	            bolt.Parent = boltFolder
	            local function drawSegment(a, b, width, color, transparency)
	                local delta = b - a
	                local length = delta.Magnitude
	                if length < 0.05 then return end
	                local segment = Instance.new("Part")
	                segment.Name = "LightningSegment"
	                segment.Anchored = true
	                segment.CanCollide, segment.CanTouch, segment.CanQuery = false, false, false
	                segment.CastShadow = false
	                segment.Material = Enum.Material.Neon
	                segment.Color = color
	                segment.Transparency = transparency
	                segment.Size = Vector3.new(width, width, length)
	                segment.CFrame = CFrame.lookAt((a + b) * 0.5, b)
	                segment.Parent = bolt
	                TweenService:Create(segment, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Transparency = 1}):Play()
	            end
	
	            for i = 1, #points - 1 do
	                drawSegment(points[i], points[i + 1], 0.48, Color3.fromRGB(116, 190, 255), 0.48)
	                drawSegment(points[i], points[i + 1], 0.14, Color3.fromRGB(242, 249, 255), 0.02)
	            end
	
	            local branchIndex = math.random(3, 6)
	            local branchStart = points[branchIndex]
	            local branchEnd = branchStart + Vector3.new(math.random(-13, 13), math.random(-18, -9), math.random(-13, 13))
	            drawSegment(branchStart, branchEnd, 0.3, Color3.fromRGB(130, 198, 255), 0.42)
	            drawSegment(branchStart, branchEnd, 0.09, Color3.fromRGB(245, 250, 255), 0.04)
	
	            local lightAnchor = Instance.new("Part")
	            lightAnchor.Name = "LightningGlow"
	            lightAnchor.Anchored = true
	            lightAnchor.Transparency = 1
	            lightAnchor.Size = Vector3.new(1, 1, 1)
	            lightAnchor.CanCollide, lightAnchor.CanTouch, lightAnchor.CanQuery = false, false, false
	            lightAnchor.CFrame = CFrame.new(bottom + Vector3.new(0, 7, 0))
	            lightAnchor.Parent = bolt
	            local pointLight = Instance.new("PointLight")
	            pointLight.Color = Color3.fromRGB(190, 220, 255)
	            pointLight.Brightness = 3.5
	            pointLight.Range = 34
	            pointLight.Shadows = false
	            pointLight.Parent = lightAnchor
	            TweenService:Create(pointLight, TweenInfo.new(0.32), {Brightness = 0}):Play()
	            Debris:AddItem(bolt, 0.42)
	        end

	        task.spawn(function()
	            while flashToken == mine and not unloaded do
	                task.wait(math.random(13, 24))
	                if flashToken ~= mine or unloaded then return end
	                spawnBolt()
	                if flash and flash.Parent then
	                    flash.Brightness = 0.78
	                    TweenService:Create(flash, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Brightness = 0.08}):Play()
	                    task.wait(0.11)
	                    if flashToken ~= mine or unloaded then return end
	                    flash.Brightness = 0.46
	                    TweenService:Create(flash, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Brightness = 0}):Play()
	                    if math.random() < 0.35 then
	                        task.wait(0.12)
	                        if flashToken ~= mine or unloaded then return end
	                        spawnBolt()
	                        flash.Brightness = 0.34
	                        TweenService:Create(flash, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Brightness = 0}):Play()
	                    end
	                end
	            end
	        end)
	    end

	    local function applyThemeAtmosphere(preset)
	        local existing = Lighting:FindFirstChildOfClass("Atmosphere")
	        if existing and existing ~= atmosphere then
	            atmosphere, atmosphereCreated = existing, false
	            atmosphereSaved = {
	                Color = existing.Color, Decay = existing.Decay, Density = existing.Density,
	                Offset = existing.Offset, Glare = existing.Glare, Haze = existing.Haze,
	            }
	        elseif not existing then
	            atmosphere = Instance.new("Atmosphere")
	            atmosphere.Name = "EdgeWeatherAtmosphere"
	            atmosphere.Parent = Lighting
	            atmosphereCreated = true
	            atmosphereSaved = nil
	        end
	        for key, value in pairs(preset.Atmosphere) do
	            pcall(function()
	                if atmosphere[key] ~= value then atmosphere[key] = value end
	            end)
	        end
	    end

	    local function apply(name, fogOwned)
	        cleanup()
	        restoreLighting()
	        swayAmount = ({Rain = 0, Snow = 1.1})[name] or 0
	        local preset = PRESETS[name]
	        if not preset then return end
	        snapshotLighting()
	        for key, value in pairs(preset.Lighting) do
	            if not ownedElsewhere(key) then pcall(function() Lighting[key] = value end) end
	        end
	        if preset.CC then
	            local correction = Instance.new("ColorCorrectionEffect")
	            correction.Name = "EdgeWeatherCC"
	            for key, value in pairs(preset.CC) do pcall(function() correction[key] = value end) end
	            correction.Parent = Lighting
	            effects[#effects + 1] = correction
	        end
	        if preset.Bloom then
	            local bloom = Instance.new("BloomEffect")
	            bloom.Name = "EdgeWeatherBloom"
	            for key, value in pairs(preset.Bloom) do pcall(function() bloom[key] = value end) end
	            bloom.Parent = Lighting
	            effects[#effects + 1] = bloom
	        end
	        if preset.Rays then
	            local rays = Instance.new("SunRaysEffect")
	            rays.Name = "EdgeWeatherRays"
	            for key, value in pairs(preset.Rays) do pcall(function() rays[key] = value end) end
	            rays.Parent = Lighting
	            effects[#effects + 1] = rays
	        end
	        if preset.DOF then
	            local dof = Instance.new("DepthOfFieldEffect")
	            dof.Name = "EdgeWeatherDOF"
	            for key, value in pairs(preset.DOF) do pcall(function() dof[key] = value end) end
	            dof.Parent = Lighting
	            effects[#effects + 1] = dof
	        end
	        if preset.Atmosphere and not fogOwned then applyThemeAtmosphere(preset) end

	        local part = Instance.new("Part")
	        part.Name = "EdgeWeatherAnchor"
	        part.Transparency = 0.99
	        part.CanCollide, part.CanQuery, part.CanTouch, part.Anchored = false, false, false, true
	        part.Size = preset.AnchorSize
	        part:SetAttribute("OffX", preset.Offset.X)
	        part:SetAttribute("OffY", preset.Offset.Y)
	        part:SetAttribute("OffZ", preset.Offset.Z)

	        if name == "Rain" then
	            newEmitter(part, {
	                Texture = "rbxasset://textures/particles/sparkles_main.dds",
	                Squash = NumberSequence.new(24),
	                Color = ColorSequence.new(Color3.fromRGB(235, 245, 255)),
	                Size = NumberSequence.new(1.45),
	                Rate = 2100,
	                Speed = NumberRange.new(95, 125),
	                Lifetime = NumberRange.new(0.85, 1.15),
	                Transparency = NumberSequence.new(0.12),
	                Acceleration = Vector3.new(-12, -68, 0),
	                SpreadAngle = Vector2.new(3, 3),
	                LightEmission = 1,
	                LightInfluence = 0,
	            })
	            newEmitter(part, {
	                Texture = "rbxasset://textures/particles/sparkles_main.dds",
	                Color = ColorSequence.new(Color3.fromRGB(230, 240, 255)),
	                Transparency = NumberSequence.new(0.18), Size = NumberSequence.new(1.75),
	                Squash = NumberSequence.new(24), Rate = 1050, Speed = NumberRange.new(62, 82),
	                Lifetime = NumberRange.new(0.75, 1.05), Acceleration = Vector3.new(-24, -90, 0),
	                SpreadAngle = Vector2.new(2, 2), ZOffset = 6, LightEmission = 1, LightInfluence = 0,
	            })
	            newEmitter(part, {
	                Texture = "rbxasset://textures/particles/smoke_main.dds",
	                Color = ColorSequence.new(Color3.fromRGB(170, 195, 225)),
	                Transparency = NumberSequence.new(0.3), Size = NumberSequence.new(4.2),
	                Squash = NumberSequence.new(9), Rate = 280, Speed = NumberRange.new(42, 58),
	                Lifetime = NumberRange.new(1.0, 1.5), Acceleration = Vector3.new(-14, -55, 0),
	                SpreadAngle = Vector2.new(8, 8), ZOffset = 3, LightEmission = 0.35,
	            })
	            startPuddles()
	            startLightning()
	            startRainSky(applyToken)
	        elseif name == "Snow" then
	            newEmitter(part, {
	                Texture = "rbxasset://textures/particles/smoke_main.dds",
	                Color = ColorSequence.new(Color3.fromRGB(246, 251, 255)),
	                Size = NumberSequence.new({
	                    NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(1, 0.3),
	                }),
	                Transparency = NumberSequence.new({
	                    NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.08, 0.05),
	                    NumberSequenceKeypoint.new(0.9, 0.15), NumberSequenceKeypoint.new(1, 1),
	                }),
	                Rate = 520,
	                Speed = NumberRange.new(10, 16),
	                Lifetime = NumberRange.new(3.5, 5.5),
	                Rotation = NumberRange.new(0, 360),
	                RotSpeed = NumberRange.new(-45, 45),
	                Acceleration = Vector3.new(7, -3, 3),
	                Drag = 0.25,
	                SpreadAngle = Vector2.new(26, 26),
	                LightEmission = 0.85,
	                LightInfluence = 0,
	                ZOffset = 1,
	            })
	            newEmitter(part, {
	                Texture = "rbxasset://textures/particles/sparkles_main.dds",
	                Color = ColorSequence.new(Color3.fromRGB(235, 246, 255)),
	                Size = NumberSequence.new({
	                    NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.5, 0.9), NumberSequenceKeypoint.new(1, 0.4),
	                }),
	                Transparency = NumberSequence.new({
	                    NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.2),
	                    NumberSequenceKeypoint.new(0.85, 0.3), NumberSequenceKeypoint.new(1, 1),
	                }),
	                Rate = 150,
	                Speed = NumberRange.new(8, 13),
	                Lifetime = NumberRange.new(4, 6),
	                Rotation = NumberRange.new(0, 360),
	                RotSpeed = NumberRange.new(-90, 90),
	                Acceleration = Vector3.new(5, -2, 2),
	                Drag = 0.2,
	                SpreadAngle = Vector2.new(30, 30),
	                LightEmission = 1,
	                LightInfluence = 0,
	                ZOffset = 2,
	            })
	            newEmitter(part, {
	                Texture = "rbxasset://textures/particles/smoke_main.dds",
	                Color = ColorSequence.new(Color3.fromRGB(240, 248, 255)),
	                Size = NumberSequence.new(1.5),
	                Transparency = NumberSequence.new({
	                    NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.45),
	                    NumberSequenceKeypoint.new(0.85, 0.55), NumberSequenceKeypoint.new(1, 1),
	                }),
	                Rate = 36,
	                Speed = NumberRange.new(7, 11),
	                Lifetime = NumberRange.new(4.5, 6),
	                Rotation = NumberRange.new(0, 360),
	                RotSpeed = NumberRange.new(-30, 30),
	                Acceleration = Vector3.new(4, -1, 1),
	                SpreadAngle = Vector2.new(32, 32),
	                LightEmission = 0.7,
	                LightInfluence = 0,
	                ZOffset = 4,
	            })
	            newEmitter(part, {
	                Texture = "rbxasset://textures/particles/smoke_main.dds",
	                Color = ColorSequence.new(Color3.fromRGB(250, 253, 255)),
	                Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(0.5, 1.1), NumberSequenceKeypoint.new(1, 0.7)}),
	                Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.1), NumberSequenceKeypoint.new(0.9, 0.2), NumberSequenceKeypoint.new(1, 1)}),
	                Rate = 170, Speed = NumberRange.new(7, 11), Lifetime = NumberRange.new(5, 7.5),
	                Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
	                Acceleration = Vector3.new(6, -2, 2.5), Drag = 0.2, SpreadAngle = Vector2.new(30, 30),
	                LightEmission = 0.9, LightInfluence = 0, ZOffset = 1,
	            })
	            newEmitter(part, {
	                Texture = "rbxasset://textures/particles/sparkles_main.dds",
	                Color = ColorSequence.new(Color3.fromRGB(240, 248, 255)),
	                Squash = NumberSequence.new(1.8),
	                Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0.35)}),
	                Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.25), NumberSequenceKeypoint.new(0.85, 0.35), NumberSequenceKeypoint.new(1, 1)}),
	                Rate = 130, Speed = NumberRange.new(20, 30), Lifetime = NumberRange.new(1.8, 2.8),
	                Acceleration = Vector3.new(22, -10, 6), SpreadAngle = Vector2.new(10, 10),
	                LightEmission = 1, LightInfluence = 0, ZOffset = 2,
	            })
	            startGround("Snow")
	        elseif name == "Autumn" then
	            newEmitter(part, {
	                Texture = "rbxasset://textures/particles/sparkles_main.dds",
	                Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 196, 60)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(232, 108, 28)), ColorSequenceKeypoint.new(1, Color3.fromRGB(176, 62, 18))}),
	                Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.5, 1.3), NumberSequenceKeypoint.new(1, 0.95)}),
	                Squash = NumberSequence.new(2.4),
	                Transparency = NumberSequence.new({
	                    NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.06, 0.04),
	                    NumberSequenceKeypoint.new(0.88, 0.1), NumberSequenceKeypoint.new(1, 1),
	                }),
	                Rate = 38,
	                Speed = NumberRange.new(1.5, 4),
	                Lifetime = NumberRange.new(9, 12),
	                Rotation = NumberRange.new(0, 360),
	                RotSpeed = NumberRange.new(-220, 220),
	                Acceleration = Vector3.new(4, -2.5, 2),
	                Drag = 0.5,
	                SpreadAngle = Vector2.new(34, 34),
	                LightEmission = 0.25,
	                LightInfluence = 0.2,
	                ZOffset = 2,
	            })
	            newEmitter(part, {
	                Texture = "rbxasset://textures/particles/sparkles_main.dds",
	                Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(214, 70, 28)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(168, 44, 20)), ColorSequenceKeypoint.new(1, Color3.fromRGB(112, 32, 14))}),
	                Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 1.0), NumberSequenceKeypoint.new(0.5, 1.45), NumberSequenceKeypoint.new(1, 1.0)}),
	                Squash = NumberSequence.new(2.8),
	                Transparency = NumberSequence.new({
	                    NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.06, 0.04),
	                    NumberSequenceKeypoint.new(0.88, 0.1), NumberSequenceKeypoint.new(1, 1),
	                }),
	                Rate = 30,
	                Speed = NumberRange.new(1.5, 3.5),
	                Lifetime = NumberRange.new(9.5, 12.5),
	                Rotation = NumberRange.new(0, 360),
	                RotSpeed = NumberRange.new(-180, 180),
	                Acceleration = Vector3.new(5, -2.5, 3),
	                Drag = 0.5,
	                SpreadAngle = Vector2.new(36, 36),
	                LightEmission = 0.2,
	                LightInfluence = 0.2,
	                ZOffset = 3,
	            })
	            newEmitter(part, {
	                Texture = "rbxasset://textures/particles/sparkles_main.dds",
	                Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 224, 110)), ColorSequenceKeypoint.new(1, Color3.fromRGB(216, 150, 40))}),
	                Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(0.5, 1.0), NumberSequenceKeypoint.new(1, 0.7)}),
	                Squash = NumberSequence.new(2.0),
	                Transparency = NumberSequence.new({
	                    NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.06, 0.04),
	                    NumberSequenceKeypoint.new(0.88, 0.1), NumberSequenceKeypoint.new(1, 1),
	                }),
	                Rate = 26,
	                Speed = NumberRange.new(2, 5),
	                Lifetime = NumberRange.new(8, 11),
	                Rotation = NumberRange.new(0, 360),
	                RotSpeed = NumberRange.new(-300, 300),
	                Acceleration = Vector3.new(3, -2.5, 1),
	                Drag = 0.5,
	                SpreadAngle = Vector2.new(30, 30),
	                LightEmission = 0.4,
	                LightInfluence = 0.2,
	                ZOffset = 1,
	            })
	            newEmitter(part, {
	                Texture = "rbxasset://textures/particles/sparkles_main.dds",
	                Color = ColorSequence.new(Color3.fromRGB(255, 214, 140)),
	                Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 0.2)}),
	                Transparency = NumberSequence.new({
	                    NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.25),
	                    NumberSequenceKeypoint.new(0.85, 0.35), NumberSequenceKeypoint.new(1, 1),
	                }),
	                Rate = 90,
	                Speed = NumberRange.new(1, 3),
	                Lifetime = NumberRange.new(6, 9),
	                Rotation = NumberRange.new(0, 360),
	                RotSpeed = NumberRange.new(-60, 60),
	                Acceleration = Vector3.new(3, -0.8, 1.5),
	                Drag = 0.4,
	                SpreadAngle = Vector2.new(40, 40),
	                LightEmission = 1,
	                LightInfluence = 0,
	                ZOffset = 4,
	            })
	            newEmitter(part, {
	                Texture = "rbxasset://textures/particles/smoke_main.dds",
	                Color = ColorSequence.new(Color3.fromRGB(240, 188, 120)),
	                Size = NumberSequence.new(2.2),
	                Transparency = NumberSequence.new({
	                    NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.8),
	                    NumberSequenceKeypoint.new(0.8, 0.85), NumberSequenceKeypoint.new(1, 1),
	                }),
	                Rate = 14,
	                Speed = NumberRange.new(1, 2),
	                Lifetime = NumberRange.new(6, 9),
	                Rotation = NumberRange.new(0, 360),
	                RotSpeed = NumberRange.new(-12, 12),
	                Acceleration = Vector3.new(2, -0.4, 1),
	                SpreadAngle = Vector2.new(40, 40),
	                LightEmission = 0.5,
	                LightInfluence = 0,
	                ZOffset = 1,
	            })
	            newEmitter(part, {
	                Texture = "rbxasset://textures/particles/sparkles_main.dds",
	                Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(240, 120, 36)), ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 54, 22))}),
	                Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 1.3), NumberSequenceKeypoint.new(0.5, 1.9), NumberSequenceKeypoint.new(1, 1.2)}),
	                Squash = NumberSequence.new(2.6),
	                Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.06, 0.04), NumberSequenceKeypoint.new(0.88, 0.1), NumberSequenceKeypoint.new(1, 1)}),
	                Rate = 46, Speed = NumberRange.new(2, 5), Lifetime = NumberRange.new(8, 11),
	                Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-260, 260),
	                Acceleration = Vector3.new(5, -2.6, 2.5), Drag = 0.5, SpreadAngle = Vector2.new(40, 40),
	                LightEmission = 0.22, LightInfluence = 0.2, ZOffset = 2,
	            })
	            newEmitter(part, {
	                Texture = "rbxasset://textures/particles/sparkles_main.dds",
	                Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(190, 170, 50)), ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 90, 30))}),
	                Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 1.0), NumberSequenceKeypoint.new(0.5, 1.5), NumberSequenceKeypoint.new(1, 0.9)}),
	                Squash = NumberSequence.new(2.2),
	                Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.06, 0.06), NumberSequenceKeypoint.new(0.88, 0.14), NumberSequenceKeypoint.new(1, 1)}),
	                Rate = 34, Speed = NumberRange.new(2, 4.5), Lifetime = NumberRange.new(8, 11),
	                Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-240, 240),
	                Acceleration = Vector3.new(4.5, -2.4, 2), Drag = 0.5, SpreadAngle = Vector2.new(36, 36),
	                LightEmission = 0.18, LightInfluence = 0.2, ZOffset = 3,
	            })
	            newEmitter(part, {
	                Texture = "rbxasset://textures/particles/sparkles_main.dds",
	                Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 176, 60)), ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 70, 30))}),
	                Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.5, 1.3), NumberSequenceKeypoint.new(1, 0.8)}),
	                Squash = NumberSequence.new(2.4),
	                Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.06), NumberSequenceKeypoint.new(0.85, 0.12), NumberSequenceKeypoint.new(1, 1)}),
	                Rate = 28, Speed = NumberRange.new(8, 13), Lifetime = NumberRange.new(3.5, 5.5),
	                Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-380, 380),
	                Acceleration = Vector3.new(16, -1.6, 4), Drag = 0.15, SpreadAngle = Vector2.new(20, 20),
	                LightEmission = 0.2, LightInfluence = 0.2, ZOffset = 4,
	            })
	            startGround("Autumn")
	        elseif name == "Sakura" then
	            startSakuraPetals()
	        end
	        part.Parent = workspace
	        anchor = part
	        updateAnchor()
	        local coverage, coverageTarget, nextCoverage = 0, 0, 0
	        local windPhase = math.random() * 10
	        stepConn = RunService.RenderStepped:Connect(function(dt)
	            pcall(updateAnchor)
	            local now = os.clock()
	            if now >= nextCoverage then
	                nextCoverage = now + 0.15
	                local okCover, value = pcall(computeCoverage)
	                coverageTarget = okCover and value or 0
	            end
	            coverage += (coverageTarget - coverage) * math.clamp(dt * 6, 0, 1)
	            local t = now + windPhase
	            for _, emitter in ipairs(emitterList) do
	                if emitter.Parent then
	                    local base = emitter:GetAttribute("BaseRate")
	                    if base then emitter.Rate = base * (1 - coverage) end
	                    local sway = emitter:GetAttribute("Sway")
	                    local baseAccel = sway and emitter:GetAttribute("BaseAccel")
	                    if baseAccel then
	                        emitter.Acceleration = baseAccel + Vector3.new(
	                            math.sin(t * 0.55 + sway) * sway * 2.6, 0, math.cos(t * 0.4 + sway) * sway * 2)
	                    end
	                end
	            end
	        end)

	        local nextEnforce = 0
	        enforceConn = RunService.Heartbeat:Connect(function()
	            if unloaded then return end
	            local now = os.clock()
	            if now < nextEnforce then return end
	            nextEnforce = now + 1.5
	            for key, value in pairs(preset.Lighting) do
	                if not ownedElsewhere(key) then
	                    local ok, currentValue = pcall(function() return Lighting[key] end)
	                    if ok and currentValue ~= value then pcall(function() Lighting[key] = value end) end
	                end
	            end
	            if preset.Atmosphere then
	                local fogNow = controlState[WORLD_PREFIX .. "Custom Fog"] == true
	                    or controlState[WORLD_PREFIX .. "No Fog"] == true
	                if not fogNow then applyThemeAtmosphere(preset) end
	            end
	        end)
	    end

	    local function readTheme()
	        local value = controlState[KEY]
	        if type(value) == "table" then value = value[1] end
	        value = tostring(value or "None")
	        if value ~= "Rain" and value ~= "Snow" then value = "None" end
	        return value
	    end

	    local lastFogOwned = nil
	    local lastOwnerSignature = nil
	    local function sync()
	        local wanted = readTheme()
	        local legacy = State.PerfObj and State.PerfObj.Settings
	        local legacyEnabled = legacy and legacy.Enabled == true
	        local fogOwned = controlState[WORLD_PREFIX .. "Custom Fog"] == true
	            or controlState[WORLD_PREFIX .. "No Fog"] == true
	            or (legacyEnabled and legacy.NoFog == true)
	        local ownerSignature = table.concat({
	            tostring(controlState[WORLD_PREFIX .. "Fullbright"] == true),
	            tostring(controlState[WORLD_PREFIX .. "Custom Daytime"] == true),
	            tostring(controlState[WORLD_PREFIX .. "Custom Fog"] == true),
	            tostring(controlState[WORLD_PREFIX .. "No Fog"] == true),
	            tostring(controlState[WORLD_PREFIX .. "No Shadow"] == true),
	            tostring(legacyEnabled and legacy.FullBright == true),
	            tostring(legacyEnabled and legacy.CustomTime == true),
	            tostring(legacyEnabled and legacy.NoFog == true),
	        }, ":")
	
	        if wanted == current and fogOwned == lastFogOwned then
	            if ownerSignature == lastOwnerSignature then return end
	            lastOwnerSignature = ownerSignature
	            local preset = PRESETS[current]
	            if preset then
	                for key, value in pairs(preset.Lighting) do
	                    if not ownedElsewhere(key) then
	                        pcall(function() if Lighting[key] ~= value then Lighting[key] = value end end)
	                    end
	                end
	            end
	            return
	        end

	        current = wanted
	        lastFogOwned = fogOwned
	        lastOwnerSignature = ownerSignature
	        apply(wanted, fogOwned)
	    end

	    local function destroy()
	        current = "None"
	        cleanup()
	        restoreLighting()
	    end

	    sync()
	    return {Sync = sync, Destroy = destroy}
	end)()
	State.WeatherThemeObj = WeatherTheme

	local LowGraphics = (function()
	    local Lighting = game:GetService("Lighting")
	    local KEY = "Visual|WORLD|Low Graphics"
	    local records = {}
	    local streamConn = nil
	    local lightingConn = nil
	    local active = false
	    local generation = 0
	    local terrainSaved = nil
	    local qualitySaved = nil
	    local shadowsSaved = nil
	    local FLAT_COLOR = Color3.fromRGB(120, 124, 130)
	    local cloudSaved = {}
	    local PATTERNS = {
	        "grass", "bush", "shrub", "foliage", "leaf", "leaves", "flower", "plant", "reed", "weed",
	        "fern", "moss", "clover", "hedge", "vine", "vegetation", "tree", "decor", "debris", "sky", "dome"
	    }

	    local function save(obj, prop, old)
	        records[#records + 1] = {obj = obj, prop = prop, old = old}
	    end

	    local function setProp(obj, prop, value)
	        local ok, old = pcall(function() return obj[prop] end)
	        if not ok or old == value then return end
	        if pcall(function() obj[prop] = value end) then save(obj, prop, old) end
	    end

	    local function isVegetation(obj)
	        local node, depth = obj, 0
	        while node and node ~= workspace and depth < 5 do
	            local lowered = string.lower(node.Name)
	            for _, pattern in ipairs(PATTERNS) do
	                if lowered:find(pattern, 1, true) then return true end
	            end
	            node = node.Parent
	            depth = depth + 1
	        end
	        return false
	    end

	    local function isGroundPart(obj)
	        local size = obj.Size
	        return size.Y <= 6 and size.X >= 30 and size.Z >= 30
	    end

	    local function process(obj)
	        if not active or not obj or not obj.Parent then return end
	        -- Low Graphics hides Terrain.Clouds while keeping the instance so it
	        -- can be restored when Low Graphics is turned off. Atmosphere remains
	        -- owned by WorldSettings so Custom Fog / No Fog do not conflict.
	        if obj:IsA("Atmosphere") then return end
	        if obj:IsA("Clouds") then
	            if not cloudSaved[obj] then
	                cloudSaved[obj] = {Enabled = obj.Enabled, Cover = obj.Cover, Density = obj.Density}
	            end
	            pcall(function()
	                obj.Enabled = false
	                obj.Cover = 0
	                obj.Density = 0
	            end)
	            return
	        end
	        if obj:IsA("Sky") then
	            save(obj, "Parent", obj.Parent)
	            pcall(function() obj.Parent = nil end)
	            return
	        end
	        local model = obj:FindFirstAncestorOfClass("Model")
	        if model and model:FindFirstChildOfClass("Humanoid") then return end
	        if obj:IsA("ParticleEmitter") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles")
	            or obj:IsA("Trail") or obj:IsA("Beam") then
	            setProp(obj, "Enabled", false)
	        elseif obj:IsA("BloomEffect") or obj:IsA("BlurEffect") or obj:IsA("DepthOfFieldEffect")
	            or obj:IsA("SunRaysEffect") or obj:IsA("ColorCorrectionEffect") then
	            setProp(obj, "Enabled", false)
	        elseif obj:IsA("Decal") or obj:IsA("Texture") then
	            setProp(obj, "Transparency", 1)
	        elseif obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
	            setProp(obj, "Shadows", false)
	        elseif obj:IsA("BasePart") and not obj:IsA("Terrain") then
	            if isVegetation(obj) then
	                setProp(obj, "Transparency", 1)
	                setProp(obj, "CastShadow", false)
	            else
	                setProp(obj, "Material", Enum.Material.SmoothPlastic)
	                setProp(obj, "Reflectance", 0)
	                setProp(obj, "CastShadow", false)
	                if obj:IsA("MeshPart") then
	                    setProp(obj, "RenderFidelity", Enum.RenderFidelity.Performance)
	                end
	                if isGroundPart(obj) then setProp(obj, "Color", FLAT_COLOR) end
	            end
	        end
	    end

	    local TERRAIN_MATERIALS = {
	        Enum.Material.Grass, Enum.Material.Ground, Enum.Material.Mud, Enum.Material.Sand,
	        Enum.Material.Rock, Enum.Material.Slate, Enum.Material.LeafyGrass, Enum.Material.Asphalt,
	        Enum.Material.Concrete, Enum.Material.Pavement, Enum.Material.Snow, Enum.Material.Sandstone
	    }

	    local function applyTerrain()
	        local terrain = workspace:FindFirstChildOfClass("Terrain")
	        if not terrain or terrainSaved then return end
	        terrainSaved = {colors = {}}
	        pcall(function() terrainSaved.decoration = terrain.Decoration end)
	        pcall(function() terrain.Decoration = false end)
	        pcall(function() terrainSaved.waveSize, terrainSaved.waveSpeed = terrain.WaterWaveSize, terrain.WaterWaveSpeed end)
	        pcall(function() terrain.WaterWaveSize = 0; terrain.WaterWaveSpeed = 0 end)
	        for _, material in ipairs(TERRAIN_MATERIALS) do
	            pcall(function()
	                terrainSaved.colors[material] = terrain:GetMaterialColor(material)
	                terrain:SetMaterialColor(material, FLAT_COLOR)
	            end)
	        end
	    end

	    local function restoreTerrain()
	        local terrain = workspace:FindFirstChildOfClass("Terrain")
	        local saved = terrainSaved
	        terrainSaved = nil
	        if not terrain or not saved then return end
	        pcall(function() if saved.decoration ~= nil then terrain.Decoration = saved.decoration end end)
	        pcall(function()
	            if saved.waveSize ~= nil then terrain.WaterWaveSize = saved.waveSize end
	            if saved.waveSpeed ~= nil then terrain.WaterWaveSpeed = saved.waveSpeed end
	        end)
	        for material, color in pairs(saved.colors) do
	            pcall(function() terrain:SetMaterialColor(material, color) end)
	        end
	    end

	    local function restoreAll()
	        generation = generation + 1
	        active = false
	        if streamConn then streamConn:Disconnect(); streamConn = nil end
	        for i = #records, 1, -1 do
	            local rec = records[i]
	            if rec.obj and (rec.prop == "Parent" or rec.obj.Parent) then
	                pcall(function() rec.obj[rec.prop] = rec.old end)
	            end
	        end
	        records = {}
	        if lightingConn then lightingConn:Disconnect(); lightingConn = nil end
	        restoreTerrain()
	        for clouds, saved in pairs(cloudSaved) do
	            pcall(function()
	                if clouds.Parent then
	                    clouds.Enabled, clouds.Cover, clouds.Density = saved.Enabled, saved.Cover, saved.Density
	                end
	            end)
	        end
	        cloudSaved = {}
	        if shadowsSaved ~= nil then
	            pcall(function() Lighting.GlobalShadows = shadowsSaved end)
	            shadowsSaved = nil
	        end
	        if qualitySaved ~= nil then
	            pcall(function() settings().Rendering.QualityLevel = qualitySaved end)
	            qualitySaved = nil
	        end
	    end

	    local function applyAll()
	        if active then return end
	        active = true
	        generation = generation + 1
	        local myGeneration = generation
	        pcall(function() shadowsSaved = Lighting.GlobalShadows; Lighting.GlobalShadows = false end)
	        pcall(function()
	            qualitySaved = settings().Rendering.QualityLevel
	            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
	        end)
	        applyTerrain()
	        streamConn = workspace.DescendantAdded:Connect(function(obj)
	            if not active then return end
	            task.defer(process, obj)
	        end)
	        lightingConn = Lighting.DescendantAdded:Connect(function(obj)
	            if not active then return end
	            task.defer(process, obj)
	        end)
	        task.spawn(function()
	            while myGeneration == generation and not unloaded do
	                task.wait(0.5)
	                if myGeneration ~= generation or unloaded then break end
	                local roots = {Lighting, workspace:FindFirstChildOfClass("Terrain"), workspace.CurrentCamera}
	                for _, root in ipairs(roots) do
	                    for _, obj in ipairs(root:GetChildren()) do
	                        if obj:IsA("Sky") or obj:IsA("Clouds") then pcall(process, obj) end
	                    end
	                end
	            end
	        end)
	        task.spawn(function()
	            for _, root in ipairs({workspace, Lighting}) do
	                local descendants = root:GetDescendants()
	                for index, obj in ipairs(descendants) do
	                    if myGeneration ~= generation or unloaded then return end
	                    if index % 200 == 0 then task.wait() end
	                    pcall(process, obj)
	                end
	            end
	            -- Do not create a replacement Atmosphere here: it can overlap
	            -- with Custom Fog and cause the fog to flicker or appear removed.
	        end)
	    end

	    local function sync()
	        local wanted = controlState[KEY] == true
	        if wanted and not active then
	            applyAll()
	        elseif not wanted and active then
	            restoreAll()
	        end
	    end

	    local function destroy()
	        restoreAll()
	    end

	    return {Sync = sync, Destroy = destroy}
	end)()

	local modules = {AutoParry = AutoParry, SkillBot = SkillBot, SilentGun = SilentGun, WorldSettings = WorldSettings, WeatherTheme = WeatherTheme, LowGraphics = LowGraphics}

	local function syncModules(names)
		for _, name in ipairs(names) do
			local module = modules[name]
			if module and module.Sync then pcall(module.Sync) end
		end
	end

	local function owners(key)
		if string.find(key, "Survivor|AUTO PARRY|", 1, true) == 1 then return {"AutoParry"} end
		if string.find(key, "Survivor|AUTO SKILL CHECK|", 1, true) == 1 then return {"SkillBot"} end
		if string.find(key, "Survivor|SILENT AIM GUN|", 1, true) == 1 then return {"SilentGun"} end
		if key == "Visual|WORLD|Theme" then return {"WeatherTheme"} end
		if key == "Visual|WORLD|Low Graphics" then return {"LowGraphics"} end
		if string.find(key, "Visual|WORLD|", 1, true) == 1 then return {"WorldSettings", "WeatherTheme"} end
		return {}
	end

	local api = {controlState = controlState}
	for name, module in pairs(modules) do api[name] = module end

	function api.Set(key, value)
		controlState[key] = value
		syncModules(owners(key))
	end

	function api.SyncAll()
		syncModules({"AutoParry", "SkillBot", "SilentGun", "WorldSettings", "WeatherTheme", "LowGraphics"})
	end

	function api.Destroy()
		for _, module in pairs(modules) do
			if module.Destroy then pcall(module.Destroy) end
		end
	end

	return api
end)()

local EdgeDodge = (function()
	local player = LP
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local dodgeConnections = {}
    local autoDodgeAbysEnabled = false
    local crouchActive = false
    local crouchToken = 0
    local cachedCrouchButton = nil
    local watchedKillerCharacters = setmetatable({}, {__mode = "k"})
    local ABYS_SLASH_ANIMATION_ID = "100014992013740"
    local ABYS_DODGE_DISTANCE = 50

    local function addDodgeConnection(connection)
        if connection then
            table.insert(dodgeConnections, connection)
        end
        return connection
    end

    local function getCrouchButton()
        if cachedCrouchButton and cachedCrouchButton.Parent then
            return cachedCrouchButton
        end

        cachedCrouchButton = nil
        local pg = player:FindFirstChildOfClass("PlayerGui")
        local mobile = pg and (pg:FindFirstChild("Survivor-mob") or pg:FindFirstChild("Survivor"))
        local controls = mobile and mobile:FindFirstChild("Controls")
        local node = controls and controls:FindFirstChild("crouch")
        if not node then return nil end

        local button = node:IsA("GuiButton") and node
            or node:FindFirstChildWhichIsA("GuiButton", true)
            or node
        cachedCrouchButton = button
        return button
    end

    local function isCrouching()
        local character = player.Character
        if not character then return false end

        if character:GetAttribute("Crouching") == true
            or character:GetAttribute("IsCrouching") == true
            or character:GetAttribute("Crouch") == true then
            return true
        end

        local humanoid = character:FindFirstChildOfClass("Humanoid")
        local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
        if animator then
            for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                if string.find(string.lower(track.Name or ""), "crouch", 1, true) then
                    return true
                end
            end
        end
        return false
    end

    local function tapCrouchButton(button, pressed)
        if not button or not button.Parent then return false end

        if typeof(firesignal) == "function" then
            local signalName = pressed and "MouseButton1Down" or "MouseButton1Up"
            local signalOK, signal = pcall(function()
                return button[signalName]
            end)
            if signalOK and signal then
                local ok = pcall(firesignal, signal)
                if ok then return true end
            end

            -- Activated is a fallback for buttons that do not expose mouse down/up.
            if pressed and button:IsA("GuiButton") then
                local activatedOK, activated = pcall(function() return button.Activated end)
                if activatedOK and activated then
                    local ok = pcall(firesignal, activated)
                    if ok then return true end
                end
            end
        end

        if pressed and button:IsA("GuiButton") then
            return pcall(function() button:Activate() end)
        end
        return false
    end

    local function setCrouchState(pressed)
        local button = getCrouchButton()
        if button then
            if pressed then
                if not isCrouching() then
                    tapCrouchButton(button, true)
                end
            else
                -- Always release once when our hold expires. Do not rely on the
                -- replicated crouch attribute having updated on this frame.
                tapCrouchButton(button, false)
            end
            return
        end

        if UserInputService.KeyboardEnabled then
            local vim = game:GetService("VirtualInputManager")
            pcall(function()
                vim:SendKeyEvent(pressed, Enum.KeyCode.LeftControl, false, game)
            end)
        end
    end

    local function triggerAutoCrouch(duration)
        if not autoDodgeAbysEnabled or not player.Character then return end

        crouchToken += 1
        local token = crouchToken
        if not crouchActive then
            crouchActive = true
            setCrouchState(true)
        end

        task.delay(duration or 2, function()
            if token == crouchToken then
                crouchActive = false
                setCrouchState(false)
            end
        end)
    end

    local function watchKillerCharacter(killerPlayer, character)
        if not autoDodgeAbysEnabled or not killerPlayer or killerPlayer == player then return end
        if watchedKillerCharacters[character] then return end
        watchedKillerCharacters[character] = true

        task.spawn(function()
            local humanoid = character:FindFirstChildOfClass("Humanoid")
                or character:WaitForChild("Humanoid", 8)
            local animator = humanoid and (humanoid:FindFirstChildOfClass("Animator")
                or humanoid:WaitForChild("Animator", 8))
            if not animator or not autoDodgeAbysEnabled or unloaded then return end

            addDodgeConnection(animator.AnimationPlayed:Connect(function(track)
                if not autoDodgeAbysEnabled or unloaded or killerPlayer == player then return end
                if not killerPlayer.Team or killerPlayer.Team.Name ~= "Killer" then return end

                local animation = track and track.Animation
                local animationId = animation and string.match(animation.AnimationId or "", "%d+")
                if animationId ~= ABYS_SLASH_ANIMATION_ID then return end

                local myCharacter = player.Character
                local myRoot = myCharacter and myCharacter:FindFirstChild("HumanoidRootPart")
                local killerRoot = character:FindFirstChild("HumanoidRootPart")
                local distance = (myRoot and killerRoot)
                    and (myRoot.Position - killerRoot.Position).Magnitude
                    or math.huge

                if distance <= ABYS_DODGE_DISTANCE then
                    triggerAutoCrouch(2)
                end
            end))
        end)
    end

    local function watchKillerPlayer(killerPlayer)
        if killerPlayer == player then return end
        if killerPlayer.Character then
            watchKillerCharacter(killerPlayer, killerPlayer.Character)
        end
        addDodgeConnection(killerPlayer.CharacterAdded:Connect(function(character)
            watchKillerCharacter(killerPlayer, character)
        end))
    end

    local function syncAutoDodgeAbys(enabled)
        enabled = enabled == true
        if autoDodgeAbysEnabled == enabled then return end
        autoDodgeAbysEnabled = enabled

        for _, connection in ipairs(dodgeConnections) do
            pcall(function() connection:Disconnect() end)
        end
        table.clear(dodgeConnections)
        table.clear(watchedKillerCharacters)

        crouchToken += 1
        if crouchActive then
            crouchActive = false
            setCrouchState(false)
        end

        if not enabled then return end

        for _, killerPlayer in ipairs(Players:GetPlayers()) do
            watchKillerPlayer(killerPlayer)
        end
        addDodgeConnection(Players.PlayerAdded:Connect(watchKillerPlayer))
    end

	return {
		SetAbys = function(on) syncAutoDodgeAbys(on == true) end,
		SetRange = function(value) ABYS_DODGE_DISTANCE = math.clamp(tonumber(value) or 50, 10, 100) end,
		Destroy = function()
			syncAutoDodgeAbys(false)
		end,
	}
end)()

local function KinonBuildFeatures(api)
	local TH = api.Theme
	local ROW_H = 30

	local CATEGORY = {
		Parry = "SURV", ParryV2 = "SURV", SkillCheck = "SURV",
		TOF = "SURV", TOFSilent = "SURV", AimFlash = "SURV",
		Spear = "KILL", SpearAimlock = "KILL", SilentChain = "KILL",
		ESPPlayer = "VIS", ESPWorld = "VIS", Desync = "VIS", AvatarVisual = "VIS", WorldSettings = "VIS", CameraSettings = "VIS",
		Moonwalk = "SURV", AutoShield = "SURV", Utilities = "BOTH",
		UtilitiesS = "SURV", UtilitiesK = "KILL",
	}
	local ORDER = {
		SkillCheck = 1, Parry = 2, ParryV2 = 3, AutoShield = 4, TOFSilent = 5, TOF = 6, AimFlash = 7,
		UtilitiesS = 9, Moonwalk = 10,
		Spear = 11, SpearAimlock = 12, SilentChain = 13, UtilitiesK = 14,
		ESPPlayer = 20, ESPWorld = 21, WorldSettings = 22, CameraSettings = 23, AvatarVisual = 24, Desync = 25,
		Utilities = 30,
	}

	local function rowLabel(row, text, reserve)
		return new("TextLabel", {
			Size = UDim2.new(1, -(reserve or 0), 1, 0),
			BackgroundTransparency = 1,
			Font = Enum.Font.Gotham,
			Text = text,
			TextColor3 = TH.Label,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, row)
	end

	local function reg(card, label, default, getter, setter)
		if default == nil then return end
		pcall(api.registerControl, card.title .. "/" .. label, default, getter, setter)
	end

	local function toHex(c)
		return string.format("#%02x%02x%02x",
			math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
	end
	local function fromHex(s)
		local r, g, b = tostring(s):match("^#(%x%x)(%x%x)(%x%x)$")
		if r then return Color3.fromRGB(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16)) end
		return nil
	end

	local function addCard(order, iconName, title, subtitle, key, onToggle)
		local k = api.createCard(string.upper(title), iconName, CATEGORY[key] or "BOTH", ORDER[key] or (100 + order))
		local s = State[key]
		local card = { k = k, title = string.upper(title), key = key, toggle = {} }

		card.sub = setmetatable({}, {
			__newindex = function() end,
			__index = function() return "" end,
		})

		card.refresh = function() end
		if s then
			local handle = k:toggle("Enabled", s.Enabled == true, function(v)
				if (s.Enabled == true) == v then return end
				s.Enabled = v
				if onToggle then onToggle(v) else fire(key) end
			end)
			card.refresh = function()
				if handle then handle.Refresh(s.Enabled == true) end
			end
		end
		return card
	end

	local function addCheckbox(card, label, iconName, get, set, colorGet, colorSet, roleTag)
		local text = label
		if roleTag then text = label .. " (" .. tostring(roleTag) .. ")" end
		local handle = card.k:toggle(text, get() and true or false, function(v) set(v) end)
		if colorGet and colorSet and handle and handle.Row then
			card.addToggleSwatch(card, handle.Row, label .. " Color", colorGet, colorSet)
		end
		return handle
	end

	local function addSlider(card, label, iconName, min, max, get, set)
		local default = tonumber(get()) or min
		card.k:slider(label, min, max, math.clamp(default, min, max), function(v) set(v) end)
	end

	local function addOption(card, label, iconName, wide)
		local row = card.k:row(ROW_H)
		local rowBtn = new("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
		}, row)

		if wide then

			row.BackgroundColor3 = TH.Panel3
			row.BackgroundTransparency = 0
			corner(row, 8)
			new("UIStroke", { Color = TH.Stroke, Transparency = 0.4, Thickness = 1 }, row)
			new("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Font = Enum.Font.GothamBold,
				Text = label,
				TextColor3 = TH.Text,
				TextSize = 13,
			}, row)
			local dummy = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 0, 0, 0) }, row)
			return dummy, rowBtn
		end

		rowLabel(row, label, 140)
		local ctrl = new("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.new(0, 0, 0, 28),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
		}, row)
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
		}, ctrl)
		return ctrl, rowBtn
	end

	local POP_H = 34
	local popClose, popBtn
	local function closePopup()
		if popClose then
			local c = popClose
			popClose, popBtn = nil, nil
			pcall(c)
		end
	end

	local function finishPopup(btn, popup, gui, mainFrame, scale, h, minW)
		local function place()
			local ap, as = btn.AbsolutePosition, btn.AbsoluteSize
			local w = math.max(as.X, minW * scale)
			popup.Size = UDim2.fromOffset(w / scale, h)
			local y = ap.Y + as.Y + 4
			if y + h * scale > gui.AbsoluteSize.Y then y = ap.Y - h * scale - 4 end
			popup.Position = UDim2.fromOffset(ap.X + as.X - w, y)
		end
		place()

		local conns = {}
		conns[#conns + 1] = RunService.RenderStepped:Connect(function()
			if not btn:IsDescendantOf(gui) or (mainFrame and not mainFrame.Visible) then
				closePopup()
				return
			end
			if mainFrame then
				local mp, ms2 = mainFrame.AbsolutePosition, mainFrame.AbsoluteSize
				local bp, bs = btn.AbsolutePosition, btn.AbsoluteSize
				if bp.Y < mp.Y or bp.Y + bs.Y > mp.Y + ms2.Y then
					closePopup()
					return
				end
			end
			place()
		end)
		conns[#conns + 1] = UserInputService.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1
				and input.UserInputType ~= Enum.UserInputType.Touch then return end
			local p = Vector2.new(input.Position.X, input.Position.Y)
			local function inside(f)
				local fp, fs = f.AbsolutePosition, f.AbsoluteSize
				return p.X >= fp.X and p.X <= fp.X + fs.X and p.Y >= fp.Y and p.Y <= fp.Y + fs.Y
			end
			if inside(popup) or inside(btn) then return end
			closePopup()
		end)

		popBtn = btn
		popClose = function()
			for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
			popup:Destroy()
		end
	end

	local function showPopup(btn, entries, labelOf, isOn, onPick, keepOpen, title)
		closePopup()
		local gui = btn:FindFirstAncestorOfClass("ScreenGui")
		if not gui or #entries == 0 then return end
		local mainFrame = gui:FindFirstChild("Main")
		local ms = mainFrame and mainFrame:FindFirstChildOfClass("UIScale")
		local scale = ms and ms.Scale or 1
		local shown = math.min(#entries, 6)
		local HEAD = 28
		local h = HEAD + shown * POP_H + math.max(shown - 1, 0) * 4 + 12

		local popup = new("Frame", {
			Name = "KinonDropdown",
			BackgroundColor3 = TH.Panel,
			BorderSizePixel = 0,
			Active = true,
			ZIndex = 50,
		}, gui)
		local popScale = new("UIScale", { Scale = scale * 0.9 }, popup)
		corner(popup, 10)
		new("UIStroke", { Color = TH.StrokeLight, Transparency = 0.25, Thickness = 1.2 }, popup)
		new("UIGradient", {
			Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(205, 205, 205)),
			Rotation = 90,
		}, popup)
		pcall(function()
			TweenService:Create(popScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = scale }):Play()
		end)

		new("TextLabel", {
			Position = UDim2.fromOffset(12, 0),
			Size = UDim2.new(1, -24, 0, HEAD),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			Text = string.upper(tostring(title or "Select")),
			TextColor3 = TH.Muted,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 51,
		}, popup)
		new("Frame", {
			Position = UDim2.fromOffset(10, HEAD - 1),
			Size = UDim2.new(1, -20, 0, 1),
			BackgroundColor3 = TH.Stroke,
			BackgroundTransparency = 0.4,
			BorderSizePixel = 0,
			ZIndex = 51,
		}, popup)

		local scroll = new("ScrollingFrame", {
			Position = UDim2.fromOffset(0, HEAD),
			Size = UDim2.new(1, 0, 1, -HEAD),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = TH.StrokeLight,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ZIndex = 51,
		}, popup)
		new("UIPadding", {
			PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
			PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6),
		}, scroll)
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)

		local items = {}
		local function refresh()
			for i, it in ipairs(items) do
				local on = isOn(entries[i])
				it.on = on
				it.btn.BackgroundColor3 = on and TH.Panel4 or TH.Panel3
				it.btn.BackgroundTransparency = on and 0 or 0.35
				it.btn.TextColor3 = on and TH.Text or TH.Label
				it.bar.Visible = on
				it.tick.Visible = on
			end
		end
		for i, entry in ipairs(entries) do
			local b = new("TextButton", {
				LayoutOrder = i,
				Size = UDim2.new(1, 0, 0, POP_H),
				BorderSizePixel = 0,
				Font = Enum.Font.GothamMedium,
				TextSize = 13,
				Text = tostring(labelOf(entry)),
				TextXAlignment = Enum.TextXAlignment.Left,
				AutoButtonColor = false,
				ZIndex = 52,
			}, scroll)
			corner(b, 7)
			new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 28) }, b)
			local bar = new("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, -9, 0.5, 0),
				Size = UDim2.fromOffset(3, 16),
				BackgroundColor3 = TH.Text,
				BorderSizePixel = 0,
				ZIndex = 54,
			}, b)
			corner(bar, 2)
			local tick = icon("check", 15, TH.Text, b, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 22, 0.5, 0),
				ZIndex = 54,
			})
			local item = { btn = b, bar = bar, tick = tick, on = false }
			items[i] = item
			b.MouseEnter:Connect(function()
				if not item.on then
					b.BackgroundColor3 = TH.Panel4
					b.BackgroundTransparency = 0.1
					b.TextColor3 = TH.Text
				end
			end)
			b.MouseLeave:Connect(function()
				if not item.on then
					b.BackgroundColor3 = TH.Panel3
					b.BackgroundTransparency = 0.35
					b.TextColor3 = TH.Label
				end
			end)
			b.MouseButton1Click:Connect(function()
				onPick(entry)
				if keepOpen then refresh() else closePopup() end
			end)
		end
		refresh()

		finishPopup(btn, popup, gui, mainFrame, scale, h, 150)
	end

	local function dropButton(row, w)
		local btn = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.fromOffset(w, 26),
			BackgroundColor3 = TH.Panel3,
			Text = "",
			AutoButtonColor = false,
		}, row)
		corner(btn, 6)
		local cur = new("TextLabel", {
			Position = UDim2.fromOffset(8, 0),
			Size = UDim2.new(1, -28, 1, 0),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = TH.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, btn)
		icon("chevron-down", 14, TH.Muted, btn, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -6, 0.5, 0),
		})
		return btn, cur
	end

	local function addDropdown(card, label, iconName, values, fmt, get, set, buttonWidth)
		local row = card.k:row(ROW_H)
		local w = math.clamp(tonumber(buttonWidth) or 120, 104, 170)
		rowLabel(row, label, w + 10)
		local btn, cur = dropButton(row, w)
		local function render() cur.Text = tostring(fmt(get())) end
		render()
		btn.MouseButton1Click:Connect(function()
			if popBtn == btn then closePopup() return end
			local entries = {}
			for _, v in ipairs(values) do entries[#entries + 1] = v end
			showPopup(btn, entries, fmt, function(v) return get() == v end,
				function(v) set(v); render() end, false, label)
		end)

		local d = get()
		if type(d) == "string" or type(d) == "number" or type(d) == "boolean" then
			reg(card, label, d, function() return get() end, function(v)
				for _, x in ipairs(values) do
					if x == v then set(v); render(); return end
				end
			end)
		end
	end

	local function addSegment(card, label, iconName, values, fmt, width, get, set)
		return addDropdown(card, label, iconName, values, fmt, get, set, width)
	end

	local function addMultiDropdown(card, label, iconName, items, get, set)
		local row = card.k:row(ROW_H)
		rowLabel(row, label, 140)
		local btn, cur = dropButton(row, 130)
		local function render()
			local n, first = 0, nil
			for _, it in ipairs(items) do
				if get(it.id) == true then
					n = n + 1
					first = first or tostring(it.name or it.id)
				end
			end
			cur.Text = n == 0 and "None" or (n == 1 and first or (n .. " selected"))
		end
		render()
		btn.MouseButton1Click:Connect(function()
			if popBtn == btn then closePopup() return end
			showPopup(btn, items, function(it) return it.name or it.id end,
				function(it) return get(it.id) == true end,
				function(it) set(it.id, not (get(it.id) == true)); render() end, true, label)
		end)
		for _, it in ipairs(items) do
			reg(card, label .. "/" .. tostring(it.name or it.id), get(it.id) == true,
				function() return get(it.id) == true end,
				function(v) set(it.id, v == true); render() end)
		end
	end

	local PALETTE = {
		Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 170, 170), Color3.fromRGB(255, 90, 90),
		Color3.fromRGB(255, 150, 60), Color3.fromRGB(255, 235, 100), Color3.fromRGB(170, 235, 90),
		Color3.fromRGB(100, 230, 150), Color3.fromRGB(100, 200, 255), Color3.fromRGB(90, 130, 255),
		Color3.fromRGB(170, 110, 255), Color3.fromRGB(255, 120, 200), Color3.fromRGB(0, 0, 0),
	}

	local function showPalette(btn, get, set, refreshSwatch)
		closePopup()
		local gui = btn:FindFirstAncestorOfClass("ScreenGui")
		if not gui then return end
		local mainFrame = gui:FindFirstChild("Main")
		local ms = mainFrame and mainFrame:FindFirstChildOfClass("UIScale")
		local scale = ms and ms.Scale or 1
		local W, SVH, HUEH, HEXH = 200, 120, 16, 28
		local w = W + 16
		local h = 8 + SVH + 8 + HUEH + 8 + HEXH + 8
		local hue, sat, val = get():ToHSV()

		local popup = new("Frame", {
			Name = "KinonPicker",
			BackgroundColor3 = TH.Panel2,
			BorderSizePixel = 0,
			Active = true,
			ZIndex = 50,
		}, gui)
		new("UIScale", { Scale = scale }, popup)
		corner(popup, 8)
		new("UIStroke", { Color = TH.Stroke, Transparency = 0.15, Thickness = 1 }, popup)

		local sv = new("TextButton", {
			Position = UDim2.fromOffset(8, 8),
			Size = UDim2.fromOffset(W, SVH),
			BackgroundColor3 = Color3.fromHSV(hue, 1, 1),
			Text = "",
			AutoButtonColor = false,
			ZIndex = 52,
		}, popup)
		corner(sv, 6)
		local white = new("Frame", {
			Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0, ZIndex = 53, Active = false,
		}, sv)
		corner(white, 6)
		new("UIGradient", {
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
		}, white)
		local black = new("Frame", {
			Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0, ZIndex = 54, Active = false,
		}, sv)
		corner(black, 6)
		new("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }),
		}, black)
		local cursor = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(12, 12),
			BackgroundTransparency = 1,
			ZIndex = 56,
		}, sv)
		corner(cursor, 6)
		new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }, cursor)

		local bar = new("TextButton", {
			Position = UDim2.fromOffset(8, 8 + SVH + 8),
			Size = UDim2.fromOffset(W, HUEH),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Text = "",
			AutoButtonColor = false,
			ZIndex = 52,
		}, popup)
		corner(bar, 6)
		local seq = {}
		for i = 0, 6 do seq[#seq + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(math.min(i / 6, 0.9999), 1, 1)) end
		new("UIGradient", { Color = ColorSequence.new(seq) }, bar)
		local hmark = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(6, HUEH + 6),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 56,
		}, bar)
		corner(hmark, 3)
		new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.4 }, hmark)

		local hexBox = new("TextBox", {
			Position = UDim2.fromOffset(8, 8 + SVH + 8 + HUEH + 8),
			Size = UDim2.fromOffset(W, HEXH),
			BackgroundColor3 = TH.Panel3,
			ClearTextOnFocus = false,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextColor3 = TH.Text,
			Text = "",
			ZIndex = 52,
		}, popup)
		corner(hexBox, 6)

		local function paint(fromHex)
			local c = Color3.fromHSV(hue, sat, val)
			sv.BackgroundColor3 = Color3.fromHSV(hue, 1, 1)
			cursor.Position = UDim2.fromScale(sat, 1 - val)
			hmark.Position = UDim2.fromScale(hue, 0.5)
			if not fromHex then hexBox.Text = toHex(c) end
			return c
		end
		local function apply(fromHex)
			local c = paint(fromHex)
			set(c)
			if refreshSwatch then refreshSwatch() end
		end
		paint(false)

		local mode
		local function drag(pos)
			if mode == "sv" then
				sat = math.clamp((pos.X - sv.AbsolutePosition.X) / math.max(sv.AbsoluteSize.X, 1), 0, 1)
				val = 1 - math.clamp((pos.Y - sv.AbsolutePosition.Y) / math.max(sv.AbsoluteSize.Y, 1), 0, 1)
				apply(false)
			elseif mode == "hue" then
				hue = math.clamp((pos.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 0.9999)
				apply(false)
			end
		end
		local function isPress(i)
			return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
		end
		sv.InputBegan:Connect(function(i) if isPress(i) then mode = "sv"; drag(i.Position) end end)
		bar.InputBegan:Connect(function(i) if isPress(i) then mode = "hue"; drag(i.Position) end end)
		hexBox.FocusLost:Connect(function()
			local c = fromHex(hexBox.Text)
			if c then
				hue, sat, val = c:ToHSV()
				apply(true)
				hexBox.Text = toHex(c)
			else
				hexBox.Text = toHex(Color3.fromHSV(hue, sat, val))
			end
		end)
		local extra = {}
		extra[#extra + 1] = UserInputService.InputChanged:Connect(function(i)
			if mode and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				drag(i.Position)
			end
		end)
		extra[#extra + 1] = UserInputService.InputEnded:Connect(function(i)
			if isPress(i) then mode = nil end
		end)

		finishPopup(btn, popup, gui, mainFrame, scale, h, w)
		local base = popClose
		popClose = function()
			for _, c in ipairs(extra) do pcall(function() c:Disconnect() end) end
			if base then base() end
		end
	end

	local function makeSwatch(parent, anchorX, posX, get, set, label, card)
		local swatch = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, posX, 0.5, 0),
			Size = UDim2.fromOffset(24, 24),
			BackgroundColor3 = get(),
			Text = "",
			AutoButtonColor = false,
			ZIndex = 5,
		}, parent)
		corner(swatch, 7)
		new("UIStroke", { Color = TH.StrokeLight, Transparency = 0.2, Thickness = 1 }, swatch)
		local function refreshSwatch() swatch.BackgroundColor3 = get() end
		swatch.MouseButton1Click:Connect(function()
			if popBtn == swatch then closePopup() return end
			showPalette(swatch, get, set, refreshSwatch)
			popBtn = swatch
		end)
		reg(card, label, toHex(get()), function() return toHex(get()) end, function(v)
			local c = fromHex(v)
			if c then set(c); refreshSwatch() end
		end)
		return swatch
	end

	local function addColor(card, label, get, set)
		local row = card.k:row(ROW_H)
		rowLabel(row, label, 44)
		makeSwatch(row, 1, 0, get, set, label, card)
	end

	local function addToggleSwatch(card, row, label, get, set)
		local lbl = row:FindFirstChildOfClass("TextLabel")
		if lbl then lbl.Size = UDim2.new(1, -86, 1, 0) end
		makeSwatch(row, 1, -48, get, set, label, card)
	end

	local function addSwatches(card, label, iconName, _colors, get, set)
		addColor(card, label, get, set)
	end

	local origAddCard = addCard
	addCard = function(...)
		local card = origAddCard(...)
		card.addColor = function(c, label, get, set) addColor(c, label, get, set) end
		card.addToggleSwatch = function(c, row, label, get, set) addToggleSwatch(c, row, label, get, set) end
		return card
	end

local function stylePill(p, selected)
	p.BackgroundColor3 = selected and C.Accent or C.Surface
	p.TextColor3 = selected and C.OnAccent or C.Muted
end

local function pill(parent, text, width, order, interactive)
	local p = new(interactive and "TextButton" or "TextLabel", {
		Size = UDim2.fromOffset(width, 28),
		BackgroundColor3 = C.Surface,
		Text = text,
		TextColor3 = C.Muted,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		LayoutOrder = order,
	}, parent)
	corner(p, 8)
	return p
end

local function pillIcon(parent, iconName, width, order)
	local p = pill(parent, "", width, order, true)
	icon(iconName, 14, C.Text, p)
	return p
end

do
	local EM = EdgeMods
	local CS = EM.controlState

	local function hexColor(value, fallback)
		local r, g, b = string.match(tostring(value or ""), "^#?(%x%x)(%x%x)(%x%x)$")
		if r then return Color3.fromRGB(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16)) end
		return fallback or Color3.new(1, 1, 1)
	end
	local function colorHex(c)
		return string.format("%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
	end
	local function flag(card, label, key, default, colorKey, colorDefault)
		local function get()
			if CS[key] == nil then return default == true end
			return CS[key] == true
		end
		if colorKey then
			addCheckbox(card, label, "toggle-left", get, function(v) EM.Set(key, v) end,
				function() return hexColor(CS[colorKey] or colorDefault) end,
				function(c) EM.Set(colorKey, colorHex(c)) end)
		else
			addCheckbox(card, label, "toggle-left", get, function(v) EM.Set(key, v) end)
		end
	end
	local function pick(card, label, key, values, default)
		addDropdown(card, label, "list", values, function(v) return v end,
			function() return CS[key] or default end,
			function(v) EM.Set(key, v) end)
	end
	local function slide(card, label, key, min, max, default)
		addSlider(card, label, "gauge", min, max,
			function() return math.clamp(math.floor(tonumber(CS[key]) or default), min, max) end,
			function(v) EM.Set(key, v) end)
	end

	local SK = "Survivor|AUTO SKILL CHECK|"
	local skillCard = addCard(0, "target", "Auto Skill Check", "", "SkillCheck")
	flag(skillCard, "Auto Skill Check Generator", SK .. "Auto Skill Check Generator")
	pick(skillCard, "Generator Mode", SK .. "Generator Mode", { "Legit", "Normal", "Instant" }, "Legit")
	pick(skillCard, "KS Mode", SK .. "KS Mode", { "Legit", "Normal" }, "Legit")
	flag(skillCard, "Auto Skill Check Beartrap", SK .. "Auto Skill Check Beartrap")
	pick(skillCard, "Beartrap Mode", SK .. "Beartrap Mode", { "Legit", "Instant" }, "Legit")

	local AP = "Survivor|AUTO PARRY|"
	local V2 = State.ParryV2
	local v2Card, v2Shortcut
	local function refreshV2()
		if v2Card and v2Card.refresh then pcall(v2Card.refresh) end
		if v2Shortcut and type(v2Shortcut.RefreshButton) == "function" then pcall(v2Shortcut.RefreshButton) end
	end

	disableParryV2FromV1 = function()
		V2.Enabled = false
		pcall(function() EM.Set(AP .. "Auto Parry", false) end)
		refreshV2()
	end

	disableParryV1FromV2 = function()
		Parry.Enabled = false
		local shared = _G.KINON_AutoParryShortcut
		if type(shared) == "table" and type(shared.RefreshButton) == "function" then
			pcall(shared.RefreshButton)
		end
		if ParryUIRefresh then pcall(ParryUIRefresh) end
		pcall(clearParryCircle)
	end

	v2Card = addCard(4, "shield", "Auto Parry V2", "", "ParryV2", function(on)
		if on then pcall(disableParryV1FromV2) end
		EM.Set(AP .. "Auto Parry", on == true)
		refreshV2()
	end)
	pick(v2Card, "Parry Trigger", AP .. "Parry Trigger", { "Tap Button", "Remote" }, "Tap Button")
	flag(v2Card, "Legit Parry", AP .. "Legit Parry")
	slide(v2Card, "Face Sensitivity", AP .. "Face Sensitivity", 0, 10, 6)
	local skipItems = {}
	for _, name in ipairs(EM.AutoParry.SkipOptions) do skipItems[#skipItems + 1] = { id = name, name = name } end
	addMultiDropdown(v2Card, "Skip Parry", "list", skipItems,
		function(id)
			local set = CS[AP .. "Skip Parry"]
			return type(set) == "table" and set[id] == true
		end,
		function(id, on)
			local old = CS[AP .. "Skip Parry"]
			local set = {}
			if type(old) == "table" then for k, v in pairs(old) do set[k] = v end end
			set[id] = on == true or nil
			EM.Set(AP .. "Skip Parry", set)
		end)
	flag(v2Card, "Show Range", AP .. "Show Range", false, AP .. "Range Color", "FFFFFF")
	slide(v2Card, "Range", AP .. "Range", 5, 35, 14)

	local function makeShortcut(globalKey, guiName, label, defaultPos, isOn, onToggle)
		local shared = _G[globalKey]
		if type(shared) ~= "table" then shared = {}; _G[globalKey] = shared end
		for _, k in ipairs({ "InputConn", "EndConn", "TouchMoveConn" }) do
			if shared[k] then pcall(function() shared[k]:Disconnect() end); shared[k] = nil end
		end
		if shared.Gui then pcall(function() shared.Gui:Destroy() end); shared.Gui = nil end

		local screenGui = Instance.new("ScreenGui")
		screenGui.Name = guiName
		screenGui.ResetOnSpawn = false
		screenGui.IgnoreGuiInset = true
		screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		screenGui.Parent = parent
		shared.Gui = screenGui

		local frame = Instance.new("Frame")
		frame.Name = "Frame"
		frame.Size = UDim2.fromOffset(142, 34)
		frame.Position = shared.Position or defaultPos
		frame.BackgroundColor3 = WHITE
		frame.BackgroundTransparency = 0.02
		frame.Active = true
		frame.BorderSizePixel = 0
		frame.ZIndex = 150
		frame.Parent = screenGui
		Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 9)

		local frameStroke = Instance.new("UIStroke")
		frameStroke.Color = Color3.fromRGB(90, 90, 90)
		frameStroke.Thickness = 1
		frameStroke.Transparency = 0.12
		frameStroke.Parent = frame

		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 34, 34)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 8, 8)),
		})
		gradient.Rotation = 90
		gradient.Parent = frame

		local button = Instance.new("TextButton")
		button.Name = "ActionButton"
		button.Size = UDim2.fromScale(1, 1)
		button.BackgroundTransparency = 1
		button.Text = ""
		button.AutoButtonColor = false
		button.ZIndex = 151
		button.Parent = frame

		local title = Instance.new("TextLabel")
		title.Name = "Title"
		title.BackgroundTransparency = 1
		title.Position = UDim2.fromOffset(9, 0)
		title.Size = UDim2.new(1, -18, 1, 0)
		title.Font = Enum.Font.GothamBold
		title.Text = label .. "   [OFF]"
		title.TextSize = 10
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextYAlignment = Enum.TextYAlignment.Center
		title.TextColor3 = C.Text
		title.ZIndex = 152
		title.Parent = button

		local function viewportSize()
			local camera = workspace.CurrentCamera
			return camera and camera.ViewportSize or Vector2.new(800, 600)
		end

		local function refreshButton()
			if isOn == nil then
				title.Text = label
				title.TextColor3 = WHITE
				return
			end
			local on = isOn()
			title.Text = label .. (on and "   [ON]" or "   [OFF]")
			title.TextColor3 = on and WHITE or Color3.fromRGB(170, 170, 170)
			frameStroke.Color = on and WHITE or Color3.fromRGB(90, 90, 90)
			frameStroke.Transparency = on and 0.02 or 0.12
		end
		shared.RefreshButton = refreshButton

		task.defer(function()
			if not frame.Parent then return end
			title.Text = label .. (isOn == nil and "" or "   [ON]")
			local onWidth = title.TextBounds.X
			title.Text = label .. (isOn == nil and "" or "   [OFF]")
			local offWidth = title.TextBounds.X
			frame.Size = UDim2.fromOffset(math.clamp(math.ceil(math.max(onWidth, offWidth)) + 26, 116, 190), 38)
			local vp, pos, size = viewportSize(), frame.Position, frame.AbsoluteSize
			frame.Position = UDim2.fromOffset(
				math.clamp(pos.X.Scale * vp.X + pos.X.Offset, 0, math.max(0, vp.X - size.X)),
				math.clamp(pos.Y.Scale * vp.Y + pos.Y.Offset, 0, math.max(0, vp.Y - size.Y)))
			shared.Position = frame.Position
			refreshButton()
		end)
		refreshButton()

		local pressed, moved = false, false
		local activeInput, startPointer, startX, startY
		local dragThreshold = 6

		local function beginDrag(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1
				and input.UserInputType ~= Enum.UserInputType.Touch then return end
			pressed, moved = true, false
			activeInput = input
			startPointer = Vector2.new(input.Position.X, input.Position.Y)
			local vp, pos = viewportSize(), frame.Position
			startX = pos.X.Scale * vp.X + pos.X.Offset
			startY = pos.Y.Scale * vp.Y + pos.Y.Offset
		end

		local function moveDrag(input)
			if not pressed or not startPointer then return end
			local delta = Vector2.new(input.Position.X, input.Position.Y) - startPointer
			if not moved and delta.Magnitude > dragThreshold then moved = true end
			if not moved then return end
			local vp, size = viewportSize(), frame.AbsoluteSize
			frame.Position = UDim2.fromOffset(
				math.clamp(startX + delta.X, 0, math.max(0, vp.X - size.X)),
				math.clamp(startY + delta.Y, 0, math.max(0, vp.Y - size.Y)))
			shared.Position = frame.Position
		end

		button.InputBegan:Connect(beginDrag)
		shared.InputConn = UserInputService.InputChanged:Connect(function(input)
			if not pressed or not activeInput then return end
			if activeInput.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseMovement then
				moveDrag(input)
			elseif activeInput.UserInputType == Enum.UserInputType.Touch and input == activeInput then
				moveDrag(input)
			end
		end)
		shared.TouchMoveConn = UserInputService.TouchMoved:Connect(function(input)
			if pressed and activeInput and activeInput.UserInputType == Enum.UserInputType.Touch
				and input == activeInput then moveDrag(input) end
		end)
		shared.EndConn = UserInputService.InputEnded:Connect(function(input)
			if not pressed or not activeInput then return end
			local matchTouch = activeInput.UserInputType == Enum.UserInputType.Touch
				and input.UserInputType == Enum.UserInputType.Touch and input == activeInput
			local matchMouse = activeInput.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseButton1
			if not matchTouch and not matchMouse then return end
			if not moved then onToggle() end
			pressed, moved, activeInput = false, false, nil
			startPointer = nil
		end)

		screenGui.Enabled = false
		return shared
	end

	v2Shortcut = makeShortcut("KINON_AutoParryV2Shortcut", "KINON_AutoParryV2Shortcut", "AUTO PARRY V2",
		UDim2.new(1, -138, 0.47, 0), function() return V2.Enabled == true end,
		function()
			V2.Enabled = not V2.Enabled
			if V2.Enabled then pcall(disableParryV1FromV2) end
			EM.Set(AP .. "Auto Parry", V2.Enabled)
			refreshV2()
		end)
	EM.AutoParry.OnSync(function()
		V2.Enabled = EM.AutoParry.Parry.Enabled == true
		if V2.Enabled then pcall(disableParryV1FromV2) end
		refreshV2()
	end)
	V2.Enabled = EM.AutoParry.Parry.Enabled == true
	if V2.Enabled then pcall(disableParryV1FromV2) end
	refreshV2()
	addCheckbox(v2Card, "Show Floating Shortcut", "mouse-pointer-click",
		function() return v2Shortcut and v2Shortcut.Gui ~= nil and v2Shortcut.Gui.Enabled == true end,
		function(v) if v2Shortcut and v2Shortcut.Gui then v2Shortcut.Gui.Enabled = v end end)

	local SG = "Survivor|SILENT AIM GUN|"

	local gunCard = addCard(12, "eye", "Silent Aim Twist of Fate", "", "TOFSilent", function(on)
		EM.Set(SG .. "Silent Aim Gun", on == true)
		if State.TofInstantObj then pcall(function() State.TofInstantObj:Refresh() end) end
	end)
	pick(gunCard, "Target Body", SG .. "Target Body", { "Head", "UpperTorso", "HumanoidRootPart" }, "UpperTorso")
	slide(gunCard, "FOV Size", SG .. "FOV Size", 10, 360, 120)
	flag(gunCard, "Predict", SG .. "Predict", true)
	slide(gunCard, "Prediction Strength", SG .. "Prediction Strength", 50, 250, 100)
	flag(gunCard, "Show FOV Circle", SG .. "Show FOV Circle", true)
	flag(gunCard, "Show Laser", SG .. "Show Laser", true)
	addCheckbox(gunCard, "Instant Charge Shoot", "zap",
		function() return State.TofInstantObj ~= nil and State.TofInstantObj.WantSilent == true end,
		function(v) if State.TofInstantObj then State.TofInstantObj:SetSilent(v) end end)

	State.EdgeCardHelpers = { flag = flag, pick = pick, slide = slide }
end

State.SpearInstantObj = (function()
	local obj = { On = false, Want = false }
	local mod, origMin, origDelay

	local function getMod()
		if mod then return mod end
		local ok, m = pcall(function()
			local rs = game:GetService("ReplicatedStorage")
			local mods = rs:FindFirstChild("Modules")
			local killers = mods and mods:FindFirstChild("Killers")
			local veil = killers and killers:FindFirstChild("Veil")
			local sm = veil and veil:FindFirstChild("SpearMath")
			return sm and require(sm) or nil
		end)
		if ok and type(m) == "table" then
			mod = m
			origMin = m.MinimumChargeTime or 0.7
			origDelay = m.ThrowStartDelay or 0.012
		end
		return mod
	end

	local function apply(enable)
		local m = enable and getMod() or mod
		if not m then return end
		if enable then
			m.MinimumChargeTime = 0.72
			m.ThrowStartDelay = 0.012
		else
			m.MinimumChargeTime = origMin
			m.ThrowStartDelay = origDelay
		end
	end

	function obj:Refresh()
		self.On = self.Want == true and State.Spear ~= nil and State.Spear.Enabled == true
		pcall(apply, self.On)
	end

	function obj:Set(on)
		self.Want = on == true
		self:Refresh()
	end

	function obj:Destroy()
		self.Want = false
		self:Refresh()
	end

	return obj
end)()

State.TofInstantObj = (function()
	local obj = { On = false, Want = false, WantSilent = false }
	local tuning, origSteps

	local function getTuning()
		if tuning and type(tuning.STEPS) == "table" then return tuning end
		local ok, t = pcall(function()
			local rs = game:GetService("ReplicatedStorage")
			local mods = rs:FindFirstChild("Modules")
			local items = mods and mods:FindFirstChild("Items")
			local tof = items and items:FindFirstChild("TwistOfFate")
			local mod = tof and tof:FindFirstChild("TwistoffateTuning")
			return mod and require(mod) or nil
		end)
		if ok and t and type(t.STEPS) == "table" then tuning = t end
		return tuning
	end

	local function apply(enable)
		local mod = enable and getTuning() or tuning
		if not mod or type(mod.STEPS) ~= "table" then return false end
		if enable then
			if not origSteps then
				origSteps = {}
				for i, st in ipairs(mod.STEPS) do
					origSteps[i] = { at = st.at, casual = st.casual, ranked = st.ranked, jam = st.jam, empty = st.empty }
				end
			end
			for _, st in ipairs(mod.STEPS) do
				st.at, st.casual, st.jam, st.empty = 0, 0, 0, 0
				if st.ranked ~= nil then st.ranked = 0 end
			end
		elseif origSteps then
			for i, st in ipairs(mod.STEPS) do
				local o = origSteps[i]
				if o then
					st.at, st.casual, st.jam, st.empty = o.at, o.casual, o.jam, o.empty
					if st.ranked ~= nil then st.ranked = o.ranked end
				end
			end
		end
		return true
	end

	function obj:Refresh()
		self.On = (self.Want == true and State.TOF.Enabled == true) or (self.WantSilent == true and State.TOFSilent.Enabled == true)
		pcall(apply, self.On)
	end
	function obj:SetSilent(on)
		self.WantSilent = on == true
		self:Refresh()
	end

	function obj:Set(on)
		self.Want = on == true
		self:Refresh()
	end
	function obj:Destroy()
		self.Want = false
		self.WantSilent = false
		self:Refresh()
	end
	return obj
end)()

do
	local s = State.Spear
	local card = addCard(1, "swords", "Silent Spear [Veil]", "", "Spear")
	local function sync()
		card.sub.Text = string.format("FOV %d \226\128\162 Range %d", s.FOV, s.MaxRange)
	end
	sync()

	addDropdown(card, "Aim At", "user", { "Auto", "Head", "UpperTorso", "HumanoidRootPart" },
		function(v) return v end,
		function() return s.AimPart or "Auto" end,
		function(v) s.AimPart = v end)
	addCheckbox(card, "Predict Movement", "crosshair",
		function() return s.Predict ~= false end,
		function(v) s.Predict = v end)
	addCheckbox(card, "Limit To FOV", "scan",
		function() return s.FovAim end,
		function(v) s.FovAim = v end)
	addCheckbox(card, "Show FOV Circle", "circle",
		function() return s.ShowFov == true end,
		function(v) s.ShowFov = v end)
	addCheckbox(card, "Show Trail", "wind",
		function() return s.ShowTrail == true end,
		function(v) s.ShowTrail = v end)
	addSlider(card, "FOV Size (px)", "circle", 40, 600,
		function() return math.clamp(math.floor(tonumber(s.FOV) or 240), 40, 600) end,
		function(v) s.FOV = v; sync() end)
	addSlider(card, "Max Distance (studs)", "ruler", 50, 320,
		function() return math.clamp(math.floor(tonumber(s.MaxRange) or 320), 50, 320) end,
		function(v) s.MaxRange = v; sync() end)
	addSlider(card, "Spear Speed (studs/s)", "gauge", 60, 350,
		function() return math.clamp(math.floor(tonumber(s.SpearSpeed) or 180), 60, 350) end,
		function(v) s.SpearSpeed = v end)
	addSlider(card, "Lead Strength (%)", "move", 50, 150,
		function() return math.clamp(math.floor(tonumber(s.LeadScale) or 100), 50, 150) end,
		function(v) s.LeadScale = v end)
end

do
	local s = State.SpearAimlock
	local card = addCard(2, "crosshair", "Aimlock Spear [Veil]", "", "SpearAimlock")
	local function sync()
		card.sub.Text = string.format("FOV %d deg", s.FOV)
	end
	sync()

	addCheckbox(card, "Limit To FOV", "scan",
		function() return s.FovAim end,
		function(v) s.FovAim = v end)
	addSlider(card, "FOV Size (degrees)", "circle", 10, 359,
		function() return math.clamp(math.floor(tonumber(s.FOV) or 120), 10, 359) end,
		function(v) s.FOV = v; sync() end)
	addCheckbox(card, "Smooth Aim", "move",
		function() return s.Smooth end,
		function(v) s.Smooth = v end)
	addSlider(card, "Lock Speed (100 = instant)", "gauge", 1, 100,
		function() return math.clamp(math.floor(tonumber(s.SmoothAmt) or 35), 1, 100) end,
		function(v) s.SmoothAmt = v end)
	addCheckbox(card, "Highlight Target", "eye",
		function() return s.Highlight end,
		function(v) s.Highlight = v end)
end

do
	local s = State.SilentChain
	local card = addCard(2, "link", "Silent Chain [Butcher]", "", "SilentChain")
	local function sync()
		card.sub.Text = string.format("Range %d \226\128\162 Speed %d", s.Range, s.Speed)
	end
	sync()

	addCheckbox(card, "Prediction", "crosshair",
		function() return s.Prediction end,
		function(v) s.Prediction = v end)
	addCheckbox(card, "Target Highlight", "eye",
		function() return s.Highlight end,
		function(v) s.Highlight = v end)
	addSlider(card, "Chain Range", "ruler", 10, 50,
		function() return math.clamp(math.floor(tonumber(s.Range) or 50), 10, 50) end,
		function(v) s.Range = v; sync() end)
	addSlider(card, "Chain Speed", "gauge", 80, 250,
		function() return math.clamp(math.floor(tonumber(s.Speed) or 140), 80, 250) end,
		function(v) s.Speed = v; sync() end)
	addSlider(card, "Prediction Strength (%)", "move", 0, 150,
		function() return math.clamp(math.floor((tonumber(s.PredMultiplier) or 1) * 100 + 0.5), 0, 150) end,
		function(v) s.PredMultiplier = v / 100 end)
	addSlider(card, "Aim Height (x0.1)", "arrow-down", -30, 50,
		function() return math.clamp(math.floor((tonumber(s.AimHeightOffset) or 0.5) * 10 + 0.5), -30, 50) end,
		function(v) s.AimHeightOffset = v / 10 end)
end

do
	local s = Parry
	local card = addCard(3, "shield", "Auto Parry", "", "Parry", function(on)
		if on then pcall(disableParryV2FromV1) end
		local shortcut = _G.KINON_AutoParryShortcut
		if type(shortcut) == "table" and type(shortcut.RefreshButton) == "function" then
			pcall(shortcut.RefreshButton)
		end
	end)
	ParryCards.V1 = card
	ParryUIRefresh = card.refresh

	local function sync()
		card.sub.Text = string.format("Range %d \226\128\162 Face %d", s.Range, s.FaceSensitivity)
	end
	sync()

	addSlider(card, "Range (studs)", "radar", 5, 35,
		function() return s.Range end,
		function(v) s.Range = v; sync() end)

	addCheckbox(card, "Show Range", "circle",
		function() return s.CircleVisible end,
		function(v) s.CircleVisible = v end)

	addSwatches(card, "Range Color", "palette", {
		Color3.fromRGB(255, 255, 255),
		Color3.fromRGB(255, 90, 90),
		Color3.fromRGB(255, 190, 70),
		Color3.fromRGB(255, 235, 100),
		Color3.fromRGB(100, 230, 150),
		Color3.fromRGB(100, 200, 255),
	}, function() return s.RangeColor end, function(c) s.RangeColor = c end)

	addSlider(card, "Face Sensitivity", "scan-face", 0, 10,
		function() return math.clamp(math.floor(tonumber(s.FaceSensitivity) or 6), 0, 10) end,
		function(v) s.FaceSensitivity = v; s.FaceBias = v; sync() end)

	addCheckbox(card, "Aggressive Mode", "zap",
		function() return s.AggressiveMode end,
		function(v) s.AggressiveMode = v end)

	addCheckbox(card, "Safety Parry", "shield",
		function() return s.SafetyParry ~= false end,
		function(v) s.SafetyParry = v end)

	addCheckbox(card, "Button Parry", "mouse-pointer-click",
		function() return FloatingParryButtonEnabled end,
		function(v)
			FloatingParryButtonEnabled = v
			local shortcut = _G.KINON_AutoParryShortcut
			if type(shortcut) == "table" and shortcut.Gui then
				shortcut.Gui.Enabled = v
			end
		end)

	do
		local items = {}
		for _, name in ipairs({ "Masked Alex Attack", "Masked Alex Lunge", "Hidden Dash", "Abyswalker Slash" }) do
			table.insert(items, { id = VD_SkipParryNameToId[name], name = name })
		end
		addMultiDropdown(card, "Skip Parry", "ban", items,
			function(id) return VD_SkipParryOptions[id] == true end,
			function(id, v) VD_SkipParryOptions[id] = v end)
	end
end

State.Moonwalk = { Enabled = false, SideSpeed = 0.9, BackSpeed = 1.2, Interval = 0.07 }

do
	local s = State.Moonwalk
	local conn = nil
	local card

	local function stop()
		if conn then conn:Disconnect(); conn = nil end
		local c = LP.Character
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if hum then pcall(function() hum.AutoRotate = true end) end
	end

	local function start()
		stop()
		local elapsed, offset = 0, 0
		conn = RunService.RenderStepped:Connect(function(dt)
			if unloaded or not s.Enabled then return end
			local cam = workspace.CurrentCamera
			local c = LP.Character
			local hrp = c and c:FindFirstChild("HumanoidRootPart")
			local hum = c and c:FindFirstChildOfClass("Humanoid")
			if not (cam and hrp and hum) or hum.Health <= 0 then return end
			-- auto parry baru terpicu: Moonwalk langsung off sementara (rotasi dikembalikan normal)
			if os.clock() < (s.SuspendUntil or 0) then
				offset = 0
				if not hum.AutoRotate then hum.AutoRotate = true end
				return
			end
			-- diam (tidak ada input analog/tombol): jangan swing, kembalikan rotasi normal
			if hum.MoveDirection.Magnitude < 0.05 then
				offset = 0
				if not hum.AutoRotate then hum.AutoRotate = true end
				return
			end
			hum.AutoRotate = false
			elapsed = elapsed + dt
			local swayAngle = math.clamp((tonumber(s.SideSpeed) or 0.9) * 25, 5, 75)
			local swaySpeed = math.clamp((tonumber(s.BackSpeed) or 1.2) * 20, 5, 60)
			local target = math.sin(elapsed * swaySpeed) * swayAngle
			offset = offset + (target - offset) * 0.45
			local look = cam.CFrame.LookVector
			local flat = Vector3.new(look.X, 0, look.Z)
			if flat.Magnitude > 0.001 then
				local dir = CFrame.Angles(0, math.rad(180 + offset), 0) * flat.Unit
				local targetCF = CFrame.new(hrp.Position, hrp.Position + dir)
				hrp.CFrame = hrp.CFrame:Lerp(targetCF, 0.55)
			end
		end)
	end

	local function toggleMoonwalk()
		s.Enabled = not s.Enabled
		Hooks.Moonwalk(s)
		if card then card.refresh() end
	end

	local function createButton()
		local shared = _G.KINON_MoonwalkShortcut
		if type(shared) ~= "table" then
			shared = {}
			_G.KINON_MoonwalkShortcut = shared
		end
		for _, k in ipairs({ "InputConn", "EndConn", "TouchMoveConn" }) do
			if shared[k] then
				pcall(function() shared[k]:Disconnect() end)
				shared[k] = nil
			end
		end
		if shared.Gui then
			pcall(function() shared.Gui:Destroy() end)
			shared.Gui = nil
		end

		local screenGui = Instance.new("ScreenGui")
		screenGui.Name = "KINON_MoonwalkShortcut"
		screenGui.ResetOnSpawn = false
		screenGui.IgnoreGuiInset = true
		screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		screenGui.Parent = parent
		shared.Gui = screenGui

		local frame = Instance.new("Frame")
		frame.Name = "Frame"
		frame.Size = UDim2.fromOffset(142, 34)
		frame.Position = shared.Position or UDim2.new(1, -138, 0.47, 0)
		frame.BackgroundColor3 = WHITE
		frame.BackgroundTransparency = 0.02
		frame.Active = true
		frame.BorderSizePixel = 0
		frame.ZIndex = 150
		frame.Parent = screenGui
		Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 9)

		local frameStroke = Instance.new("UIStroke")
		frameStroke.Color = Color3.fromRGB(90, 90, 90)
		frameStroke.Thickness = 1
		frameStroke.Transparency = 0.12
		frameStroke.Parent = frame

		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 34, 34)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 8, 8)),
		})
		gradient.Rotation = 90
		gradient.Parent = frame

		local button = Instance.new("TextButton")
		button.Name = "ActionButton"
		button.Size = UDim2.fromScale(1, 1)
		button.BackgroundTransparency = 1
		button.Text = ""
		button.AutoButtonColor = false
		button.ZIndex = 151
		button.Parent = frame

		local title = Instance.new("TextLabel")
		title.Name = "Title"
		title.BackgroundTransparency = 1
		title.Position = UDim2.fromOffset(9, 0)
		title.Size = UDim2.new(1, -18, 1, 0)
		title.Font = Enum.Font.GothamBold
		title.Text = "MOONWALK   [OFF]"
		title.TextSize = 10
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextYAlignment = Enum.TextYAlignment.Center
		title.TextColor3 = C.Text
		title.ZIndex = 152
		title.Parent = button

		local function viewportSize()
			local camera = workspace.CurrentCamera
			return camera and camera.ViewportSize or Vector2.new(800, 600)
		end

		local function refreshButton()
			local on = s.Enabled == true
			title.Text = on and "MOONWALK   [ON]" or "MOONWALK   [OFF]"
			title.TextColor3 = on and WHITE or Color3.fromRGB(170, 170, 170)
			frameStroke.Color = on and WHITE or Color3.fromRGB(90, 90, 90)
			frameStroke.Transparency = on and 0.02 or 0.12
		end
		shared.RefreshButton = refreshButton

		task.defer(function()
			if not frame.Parent then return end
			title.Text = "MOONWALK   [ON]"
			local onWidth = title.TextBounds.X
			title.Text = "MOONWALK   [OFF]"
			local offWidth = title.TextBounds.X
			frame.Size = UDim2.fromOffset(math.clamp(math.ceil(math.max(onWidth, offWidth)) + 26, 116, 166), 38)
			local vp, pos, size = viewportSize(), frame.Position, frame.AbsoluteSize
			frame.Position = UDim2.fromOffset(
				math.clamp(pos.X.Scale * vp.X + pos.X.Offset, 0, math.max(0, vp.X - size.X)),
				math.clamp(pos.Y.Scale * vp.Y + pos.Y.Offset, 0, math.max(0, vp.Y - size.Y)))
			shared.Position = frame.Position
			refreshButton()
		end)
		refreshButton()

		local pressed, moved = false, false
		local activeInput, startPointer, startX, startY
		local dragThreshold = 6

		local function beginDrag(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1
				and input.UserInputType ~= Enum.UserInputType.Touch then return end
			pressed, moved = true, false
			activeInput = input
			startPointer = Vector2.new(input.Position.X, input.Position.Y)
			local vp, pos = viewportSize(), frame.Position
			startX = pos.X.Scale * vp.X + pos.X.Offset
			startY = pos.Y.Scale * vp.Y + pos.Y.Offset
		end

		local function moveDrag(input)
			if not pressed or not startPointer then return end
			local delta = Vector2.new(input.Position.X, input.Position.Y) - startPointer
			if not moved and delta.Magnitude > dragThreshold then moved = true end
			if not moved then return end
			local vp, size = viewportSize(), frame.AbsoluteSize
			frame.Position = UDim2.fromOffset(
				math.clamp(startX + delta.X, 0, math.max(0, vp.X - size.X)),
				math.clamp(startY + delta.Y, 0, math.max(0, vp.Y - size.Y)))
			shared.Position = frame.Position
		end

		button.InputBegan:Connect(beginDrag)

		shared.InputConn = UserInputService.InputChanged:Connect(function(input)
			if not pressed or not activeInput then return end
			if activeInput.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseMovement then
				moveDrag(input)
			elseif activeInput.UserInputType == Enum.UserInputType.Touch and input == activeInput then
				moveDrag(input)
			end
		end)
		shared.TouchMoveConn = UserInputService.TouchMoved:Connect(function(input)
			if pressed and activeInput and activeInput.UserInputType == Enum.UserInputType.Touch
				and input == activeInput then moveDrag(input) end
		end)
		shared.EndConn = UserInputService.InputEnded:Connect(function(input)
			if not pressed or not activeInput then return end
			local matchTouch = activeInput.UserInputType == Enum.UserInputType.Touch
				and input.UserInputType == Enum.UserInputType.Touch and input == activeInput
			local matchMouse = activeInput.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseButton1
			if not matchTouch and not matchMouse then return end
			if not moved then toggleMoonwalk() end
			pressed, moved, activeInput = false, false, nil
			startPointer = nil
		end)

		screenGui.Enabled = false
		return screenGui
	end

	createButton()

	Hooks.Moonwalk = function(st)
		if st.Enabled then start() else stop() end
		local shortcut = _G.KINON_MoonwalkShortcut
		if type(shortcut) == "table" and type(shortcut.RefreshButton) == "function" then
			pcall(shortcut.RefreshButton)
		end
	end

	-- dipanggil auto parry: matikan Moonwalk (toggle + floating button), tidak lanjut sendiri
	function s.TurnOff()
		if not s.Enabled then return end
		s.Enabled = false
		pcall(Hooks.Moonwalk, s)
		if card then pcall(function() card.refresh() end) end
	end

	function s.Destroy()
		stop()
		local shortcut = _G.KINON_MoonwalkShortcut
		if type(shortcut) == "table" then
			for _, k in ipairs({ "InputConn", "EndConn", "TouchMoveConn" }) do
				if shortcut[k] then pcall(function() shortcut[k]:Disconnect() end) end
			end
			if shortcut.Gui then pcall(function() shortcut.Gui:Destroy() end) end
		end
	end

	track(UserInputService.InputBegan:Connect(function(input, processed)
		if processed or unloaded then return end
		if input.KeyCode == Enum.KeyCode.F8 then toggleMoonwalk() end
	end))

	card = addCard(15, "footprints", "Moonwalk", "", "Moonwalk")
	local function sync()
		card.sub.Text = string.format("Side %.1f \226\128\162 Back %.1f", s.SideSpeed, s.BackSpeed)
	end
	sync()

	addSlider(card, "Side Speed (x0.1)", "move-horizontal", 1, 30,
		function() return math.clamp(math.floor((tonumber(s.SideSpeed) or 0.9) * 10 + 0.5), 1, 30) end,
		function(v) s.SideSpeed = v / 10; sync() end)
	addSlider(card, "Back Speed (x0.1)", "arrow-down", 1, 30,
		function() return math.clamp(math.floor((tonumber(s.BackSpeed) or 1.2) * 10 + 0.5), 1, 30) end,
		function(v) s.BackSpeed = v / 10; sync() end)
	addCheckbox(card, "Button Moonwalk", "mouse-pointer-click",
		function()
			local shortcut = _G.KINON_MoonwalkShortcut
			return type(shortcut) == "table" and shortcut.Gui ~= nil and shortcut.Gui.Enabled == true
		end,
		function(v)
			local shortcut = _G.KINON_MoonwalkShortcut
			if type(shortcut) == "table" and shortcut.Gui then shortcut.Gui.Enabled = v end
		end)
end

State.Desync = { Enabled = false, Ghost = true, GhostOnTop = true, GhostTransparency = 0.5, GhostColor = Color3.fromRGB(0, 255, 255), MaxDist = 35 }

do
	local DS = State.Desync
	local DEFAULT_GHOST_COLOR = Color3.fromRGB(0, 255, 255)
	local MIN_DESYNC_DIST = 5
	local MAX_DESYNC_DIST = 35

	local ghost, conn = nil, nil
	local anchoredChar, anchorCF = nil, nil
	local card, shortcut

	local function destroyGhost()
		if ghost then pcall(function() ghost:Destroy() end); ghost = nil end
	end

	local function ghostLook()
		local color = typeof(DS.GhostColor) == "Color3" and DS.GhostColor or DEFAULT_GHOST_COLOR
		local depth = (DS.GhostOnTop == false) and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
		return color, tonumber(DS.GhostTransparency) or 0.5, depth
	end

	local function refreshGhostLook()
		if not ghost or not DS.Enabled then return end
		pcall(function()
			local color, transp, depth = ghostLook()
			for _, child in ipairs(ghost:GetChildren()) do
				if child:IsA("Highlight") then
					child.FillColor = color
					child.FillTransparency = transp
					child.DepthMode = depth
				elseif child:IsA("BasePart") then
					child.Color = color
				end
			end
		end)
	end

	local function setGhost(char, cf)
		if not DS.Ghost then destroyGhost() return end
		pcall(function()
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if not hrp then return end
			local color, transp, depth = ghostLook()
			local curCF = hrp.CFrame

			if ghost and ghost.Parent then
				refreshGhostLook()
				return
			end

			destroyGhost()
			local model = Instance.new("Model")
			model.Name = "KinonPositionGhost"
			local h = Instance.new("Humanoid")
			h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			h.Parent = model

			local function cloneInto(src)
				local clone = src:Clone()
				clone.Anchored = true
				clone.CanCollide = false
				clone.CastShadow = false
				clone.Transparency = 0.99
				clone.Color = color
				clone.Material = Enum.Material.SmoothPlastic
				clone:SetAttribute("OriginalPartName", src.Name)
				for _, c in ipairs(clone:GetChildren()) do
					if c:IsA("SpecialMesh") then pcall(function() c.TextureId = "" end) else c:Destroy() end
				end
				clone.CFrame = cf * curCF:ToObjectSpace(src.CFrame)
				clone.Parent = model
			end

			for _, child in ipairs(char:GetChildren()) do
				if child:IsA("BasePart") and child.Name ~= "HumanoidRootPart" then
					cloneInto(child)
				elseif child:IsA("Accessory") then
					local handle = child:FindFirstChild("Handle")
					if handle and handle:IsA("BasePart") then cloneInto(handle) end
				end
			end

			local hl = Instance.new("Highlight")
			hl.Name = "GhostHighlight"
			hl.FillColor = color
			hl.FillTransparency = transp
			hl.OutlineColor = Color3.fromRGB(255, 255, 255)
			hl.OutlineTransparency = 0.1
			hl.DepthMode = depth
			hl.Adornee = model
			hl.Enabled = true
			hl.Parent = model
			model.Parent = workspace
			ghost = model
		end)
	end

	local function release()
		local char = anchoredChar
		local hrp = char and char.Parent and char:FindFirstChild("HumanoidRootPart")
		if hrp then pcall(function() hrp.Anchored = false end) end
		anchoredChar, anchorCF = nil, nil
		destroyGhost()
	end

	local function step(dt)
		if unloaded then return end
		local char = LP.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not DS.Enabled or not hrp or not hum or hum.Health <= 0 then
			if anchoredChar then release() end
			return
		end

		if anchoredChar ~= char then
			release()
			anchoredChar = char
			hrp.Anchored = true
			anchorCF = hrp.CFrame
			setGhost(char, anchorCF)
		end

		if hrp.Anchored then
			local md = hum.MoveDirection
			if md.Magnitude > 0 then
				hrp.CFrame = hrp.CFrame + md * (hum.WalkSpeed * dt)
			end
		end

		local maxDist = math.clamp(tonumber(DS.MaxDist) or MAX_DESYNC_DIST, MIN_DESYNC_DIST, MAX_DESYNC_DIST)
		if anchorCF and (hrp.Position - anchorCF.Position).Magnitude >= maxDist then
			DS.Enabled = false
			release()
			if card and card.refresh then pcall(card.refresh) end
			if shortcut and type(shortcut.RefreshButton) == "function" then pcall(shortcut.RefreshButton) end
		end
	end

	conn = RunService.Heartbeat:Connect(step)

	local function makeShortcut(globalKey, guiName, label, defaultPos, isOn, onToggle)
		local shared = _G[globalKey]
		if type(shared) ~= "table" then shared = {}; _G[globalKey] = shared end
		for _, k in ipairs({ "InputConn", "EndConn", "TouchMoveConn" }) do
			if shared[k] then pcall(function() shared[k]:Disconnect() end); shared[k] = nil end
		end
		if shared.Gui then pcall(function() shared.Gui:Destroy() end); shared.Gui = nil end

		local screenGui = Instance.new("ScreenGui")
		screenGui.Name = guiName
		screenGui.ResetOnSpawn = false
		screenGui.IgnoreGuiInset = true
		screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		screenGui.Parent = parent
		shared.Gui = screenGui

		local frame = Instance.new("Frame")
		frame.Name = "Frame"
		frame.Size = UDim2.fromOffset(142, 34)
		frame.Position = shared.Position or defaultPos
		frame.BackgroundColor3 = WHITE
		frame.BackgroundTransparency = 0.02
		frame.Active = true
		frame.BorderSizePixel = 0
		frame.ZIndex = 150
		frame.Parent = screenGui
		Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 9)

		local frameStroke = Instance.new("UIStroke")
		frameStroke.Color = Color3.fromRGB(90, 90, 90)
		frameStroke.Thickness = 1
		frameStroke.Transparency = 0.12
		frameStroke.Parent = frame

		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 34, 34)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 8, 8)),
		})
		gradient.Rotation = 90
		gradient.Parent = frame

		local button = Instance.new("TextButton")
		button.Name = "ActionButton"
		button.Size = UDim2.fromScale(1, 1)
		button.BackgroundTransparency = 1
		button.Text = ""
		button.AutoButtonColor = false
		button.ZIndex = 151
		button.Parent = frame

		local title = Instance.new("TextLabel")
		title.Name = "Title"
		title.BackgroundTransparency = 1
		title.Position = UDim2.fromOffset(9, 0)
		title.Size = UDim2.new(1, -18, 1, 0)
		title.Font = Enum.Font.GothamBold
		title.Text = label .. "   [OFF]"
		title.TextSize = 10
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextYAlignment = Enum.TextYAlignment.Center
		title.TextColor3 = C.Text
		title.ZIndex = 152
		title.Parent = button

		local function viewportSize()
			local camera = workspace.CurrentCamera
			return camera and camera.ViewportSize or Vector2.new(800, 600)
		end

		local function refreshButton()
			if isOn == nil then
				title.Text = label
				title.TextColor3 = WHITE
				return
			end
			local on = isOn()
			title.Text = label .. (on and "   [ON]" or "   [OFF]")
			title.TextColor3 = on and WHITE or Color3.fromRGB(170, 170, 170)
			frameStroke.Color = on and WHITE or Color3.fromRGB(90, 90, 90)
			frameStroke.Transparency = on and 0.02 or 0.12
		end
		shared.RefreshButton = refreshButton

		task.defer(function()
			if not frame.Parent then return end
			title.Text = label .. (isOn == nil and "" or "   [ON]")
			local onWidth = title.TextBounds.X
			title.Text = label .. (isOn == nil and "" or "   [OFF]")
			local offWidth = title.TextBounds.X
			frame.Size = UDim2.fromOffset(math.clamp(math.ceil(math.max(onWidth, offWidth)) + 26, 116, 190), 38)
			local vp, pos, size = viewportSize(), frame.Position, frame.AbsoluteSize
			frame.Position = UDim2.fromOffset(
				math.clamp(pos.X.Scale * vp.X + pos.X.Offset, 0, math.max(0, vp.X - size.X)),
				math.clamp(pos.Y.Scale * vp.Y + pos.Y.Offset, 0, math.max(0, vp.Y - size.Y)))
			shared.Position = frame.Position
			refreshButton()
		end)
		refreshButton()

		local pressed, moved = false, false
		local activeInput, startPointer, startX, startY
		local dragThreshold = 6

		local function beginDrag(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1
				and input.UserInputType ~= Enum.UserInputType.Touch then return end
			pressed, moved = true, false
			activeInput = input
			startPointer = Vector2.new(input.Position.X, input.Position.Y)
			local vp, pos = viewportSize(), frame.Position
			startX = pos.X.Scale * vp.X + pos.X.Offset
			startY = pos.Y.Scale * vp.Y + pos.Y.Offset
		end

		local function moveDrag(input)
			if not pressed or not startPointer then return end
			local delta = Vector2.new(input.Position.X, input.Position.Y) - startPointer
			if not moved and delta.Magnitude > dragThreshold then moved = true end
			if not moved then return end
			local vp, size = viewportSize(), frame.AbsoluteSize
			frame.Position = UDim2.fromOffset(
				math.clamp(startX + delta.X, 0, math.max(0, vp.X - size.X)),
				math.clamp(startY + delta.Y, 0, math.max(0, vp.Y - size.Y)))
			shared.Position = frame.Position
		end

		button.InputBegan:Connect(beginDrag)
		shared.InputConn = UserInputService.InputChanged:Connect(function(input)
			if not pressed or not activeInput then return end
			if activeInput.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseMovement then
				moveDrag(input)
			elseif activeInput.UserInputType == Enum.UserInputType.Touch and input == activeInput then
				moveDrag(input)
			end
		end)
		shared.TouchMoveConn = UserInputService.TouchMoved:Connect(function(input)
			if pressed and activeInput and activeInput.UserInputType == Enum.UserInputType.Touch
				and input == activeInput then moveDrag(input) end
		end)
		shared.EndConn = UserInputService.InputEnded:Connect(function(input)
			if not pressed or not activeInput then return end
			local matchTouch = activeInput.UserInputType == Enum.UserInputType.Touch
				and input.UserInputType == Enum.UserInputType.Touch and input == activeInput
			local matchMouse = activeInput.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseButton1
			if not matchTouch and not matchMouse then return end
			if not moved then onToggle() end
			pressed, moved, activeInput = false, false, nil
			startPointer = nil
		end)

		screenGui.Enabled = false
		return shared
	end

	shortcut = makeShortcut("KINON_DesyncShortcut", "KINON_DesyncShortcut", "DESYNC",
		UDim2.new(1, -138, 0.63, 0), function() return DS.Enabled == true end,
		function()
			DS.Enabled = not DS.Enabled
			fire("Desync")
		end)

	Hooks.Desync = function(st)
		if not st.Enabled then release() end
		if card and card.refresh then pcall(card.refresh) end
		if type(shortcut.RefreshButton) == "function" then pcall(shortcut.RefreshButton) end
	end

	State.LagObj = { Destroy = function()
		DS.Enabled = false
		if conn then conn:Disconnect(); conn = nil end
		release()
		if shortcut then
			for _, k in ipairs({ "InputConn", "EndConn", "TouchMoveConn" }) do
				if shortcut[k] then pcall(function() shortcut[k]:Disconnect() end) end
			end
			if shortcut.Gui then pcall(function() shortcut.Gui:Destroy() end) end
		end
	end }

	card = addCard(26, "wifi-off", "Network Desync", "", "Desync")
	addSlider(card, "Auto-Off Distance (studs, max 35)", "ruler", MIN_DESYNC_DIST, MAX_DESYNC_DIST,
		function() return math.clamp(math.floor(tonumber(DS.MaxDist) or MAX_DESYNC_DIST), MIN_DESYNC_DIST, MAX_DESYNC_DIST) end,
		function(v) DS.MaxDist = math.clamp(v, MIN_DESYNC_DIST, MAX_DESYNC_DIST) end)
	addCheckbox(card, "Show Position Ghost", "eye",
		function() return DS.Ghost == true end,
		function(v)
			DS.Ghost = v
			if not v then destroyGhost()
			elseif anchoredChar and anchorCF then setGhost(anchoredChar, anchorCF) end
		end,
		function() return DS.GhostColor end,
		function(c) DS.GhostColor = c; refreshGhostLook() end)
	addCheckbox(card, "Ghost Always On Top (Behind Walls)", "layers",
		function() return DS.GhostOnTop ~= false end,
		function(v) DS.GhostOnTop = v; refreshGhostLook() end)
	addCheckbox(card, "Floating Button", "mouse-pointer-click",
		function() return shortcut and shortcut.Gui ~= nil and shortcut.Gui.Enabled == true end,
		function(v) if shortcut and shortcut.Gui then shortcut.Gui.Enabled = v end end)
	addSlider(card, "Ghost Transparency", "eye-off", 0, 100,
		function() return math.clamp(math.floor((tonumber(DS.GhostTransparency) or 0.5) * 100 + 0.5), 0, 100) end,
		function(v) DS.GhostTransparency = v / 100; refreshGhostLook() end)
end



State.AutoShield = { Enabled = false, Predict = true, SpeedPct = 100 }

do
	local S = State.AutoShield
	local BIND_NAME = "AutoShield_Control"
	local BODY_RADIUS, FLOOR_NORMAL_Y = 1.8, 0.62
	local SIM_STEP, REPLAN_EVERY, HOLD_TIME = 0.1, 0.06, 0.3
	local TURN_MIN, TURN_MAX, TURN_START = math.rad(45), math.rad(720), math.rad(120)
	local PARAM_REFRESH, WALL_REFRESH, RUSH_GRACE = 0.35, 5, 0.65
	local PROBE_OFFSETS = { 0, 28, -28, 56, -56, 84, -84, 112, -112, 140, -140, 168, -168, 180 }

	local run = {
		on = false, char = nil, target = nil, cmd = nil, hold = nil, side = 1,
		turn = TURN_START, prevDir = nil, planAt = 0, startAt = 0,
		rayParams = nil, overlapParams = nil, paramsAt = 0,
		wallParams = nil, wallsAt = -math.huge,
	}

	local function flat(v) return Vector3.new(v.X, 0, v.Z) end
	local function unitFlat(v)
		local f = flat(v)
		if f.Magnitude < 0.001 then return nil end
		return f.Unit
	end
	local function rotY(v, a)
		local c, s = math.cos(a), math.sin(a)
		return Vector3.new(v.X * c + v.Z * s, 0, -v.X * s + v.Z * c)
	end
	local function signedAngle(a, b)
		return math.atan2(a.Z * b.X - a.X * b.Z, a.X * b.X + a.Z * b.Z)
	end

	local function rebuildWalls()
		local walls = {}
		local map = workspace:FindFirstChild("Map")
		local invis = map and map:FindFirstChild("Invis")
		if invis then
			for _, d in ipairs(invis:GetDescendants()) do
				if d:IsA("BasePart") and d.Name:lower() == "inviswall" and d.CanQuery then walls[#walls + 1] = d end
			end
		end
		run.wallsAt = os.clock()
		if #walls == 0 then run.wallParams = nil return end
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Include
		rp.FilterDescendantsInstances = walls
		rp.IgnoreWater = true
		rp.RespectCanCollide = false
		run.wallParams = rp
	end

	local function rebuildParams(char, root)
		local skip = { char }
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Character and p.Character ~= char then skip[#skip + 1] = p.Character end
		end
		for _, m in ipairs(KINON_GetKillerModels()) do skip[#skip + 1] = m end
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = skip
		rp.IgnoreWater = true
		rp.RespectCanCollide = true
		local op = OverlapParams.new()
		op.FilterType = Enum.RaycastFilterType.Exclude
		op.FilterDescendantsInstances = skip
		op.RespectCanCollide = true
		op.MaxParts = 32
		pcall(function() rp.CollisionGroup = root.CollisionGroup; op.CollisionGroup = root.CollisionGroup end)
		run.rayParams, run.overlapParams, run.paramsAt = rp, op, os.clock()
	end

	local function sweep(origin, vec, params)
		if not params or vec.Magnitude <= 0.001 then return nil end
		local ok, res = pcall(function() return workspace:Spherecast(origin, BODY_RADIUS, vec, params) end)
		if ok then return res end
		local ok2, res2 = pcall(function() return workspace:Raycast(origin, vec, params) end)
		return ok2 and res2 or nil
	end

	local function inside(pos)
		if not run.overlapParams then return false end
		local ok, parts = pcall(function() return workspace:GetPartBoundsInRadius(pos, BODY_RADIUS * 0.92, run.overlapParams) end)
		if not ok or not parts then return false end
		for _, p in ipairs(parts) do
			if p:IsA("BasePart") and p.CanCollide then return true end
		end
		return false
	end

	local function clearance(origin, dirVec, length)
		if length <= 0.05 then return length end
		local dir = unitFlat(dirVec)
		if not dir then return 0 end
		if inside(origin) then return 0 end
		local walked, left = 0, length
		for _ = 1, 4 do
			if left <= 0.05 then break end
			local hit = sweep(origin + dir * walked, dir * left, run.rayParams)
			if not hit then walked = length break end
			if math.abs(hit.Normal.Y) < FLOOR_NORMAL_Y then
				walked = math.min(length, walked + hit.Distance)
				break
			end
			walked = math.min(length, walked + math.max(hit.Distance + 0.24, 0.3))
			left = length - walked
		end
		if run.wallParams then
			local w = sweep(origin, dir * length, run.wallParams)
			if w then walked = math.min(walked, w.Distance) end
		end
		if walked > 0.05 and inside(origin + dir * math.min(walked, length)) then
			walked = math.max(0, walked - 0.35)
		end
		return math.clamp(walked, 0, length)
	end

	local function simulate(pos, curDir, wantDir, speed, turnRate, duration, maxDist)
		local dir, point, t, travelled = curDir, pos, 0, 0
		local maxTurn = turnRate * SIM_STEP
		while t < duration and travelled < maxDist do
			local a = math.clamp(signedAngle(dir, wantDir), -maxTurn, maxTurn)
			dir = unitFlat(rotY(dir, a)) or dir
			local seg = math.min(speed * SIM_STEP, maxDist - travelled)
			if seg <= 0.05 then break end
			local free = clearance(point, dir, seg)
			if free < seg - 0.08 then
				return false, travelled + free
			end
			point = point + dir * seg
			travelled = travelled + seg
			t = t + SIM_STEP
		end
		return true, travelled
	end

	local function pickTarget(origin, curDir, mySpeed)
		local best, bestScore, stickyData
		for _, model in ipairs(KINON_GetKillerModels()) do
			local root = model:FindFirstChild("HumanoidRootPart")
			local hum = model:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				local aimPos = root.Position
				if S.Predict then
					local d = (aimPos - origin).Magnitude
					local lead = math.clamp(d / math.max(mySpeed, 14), 0, 0.35)
					aimPos = aimPos + flat(root.AssemblyLinearVelocity) * lead
				end
				local offset = aimPos - origin
				local dist = offset.Magnitude
				local dir = unitFlat(offset)
				if dir then
					local probe = math.min(dist, 32)
					local free = clearance(origin, dir, probe)
					local blocked = free < probe - 0.35
					local wallCost = blocked and (7 + math.min(18, (probe - free) * 0.8)) or 0
					local score = dist + wallCost + math.abs(signedAngle(curDir, dir)) * 2.4
					local data = { Model = model, Root = root, Distance = (root.Position - origin).Magnitude, Dir = dir, Score = score }
					if model == run.target then stickyData = data end
					if not best or score < bestScore then best, bestScore = data, score end
				end
			end
		end
		if stickyData and best and stickyData.Score <= bestScore * 1.22 + 2 then return stickyData end
		run.target = best and best.Model or nil
		return best
	end

	local function plan(pos, curDir, tgt, speed, now)
		local turn = run.turn * 0.75
		local moveSpeed = math.clamp(math.max(speed, 9) * 1.1, 9, 56)
		local duration = math.clamp(1.35 / math.max(turn, TURN_MIN) + 0.22, 0.55, 1.2)
		local horizon = math.clamp(moveSpeed * duration + BODY_RADIUS * 3, 7, 42)

		local directLen = math.min(horizon, math.max(tgt.Distance - 1.1, 1))
		if simulate(pos, curDir, tgt.Dir, moveSpeed, turn, duration, directLen) then
			run.hold = nil
			return tgt.Dir
		end

		local hold = run.hold
		if hold and hold.target == tgt.Model and now - hold.at <= HOLD_TIME
			and simulate(pos, curDir, hold.dir, moveSpeed, turn, duration, horizon) then
			return hold.dir
		end

		local bestEscape, bestTravel = nil, 0
		for _, deg in ipairs(PROBE_OFFSETS) do
			local signs = (deg == 0 or deg == 180) and { 1 } or { run.side, -run.side }
			for _, sg in ipairs(signs) do
				local cand = rotY(tgt.Dir, math.rad(math.abs(deg) * sg))
				local clear, travelled = simulate(pos, curDir, cand, moveSpeed, turn, duration, horizon)
				if clear then
					run.hold = { dir = cand, target = tgt.Model, at = now }
					if deg ~= 0 then run.side = sg end
					return cand
				end
				if travelled > bestTravel then bestTravel, bestEscape = travelled, cand end
			end
		end

		if bestEscape and bestTravel > BODY_RADIUS + 0.35 then
			run.hold = { dir = bestEscape, target = tgt.Model, at = now }
			return bestEscape
		end
		run.hold = nil
		return bestEscape or Vector3.zero
	end

	local SIDE_PROBE = 4
	local function steerAway(pos, dir)
		if not dir or dir.Magnitude < 0.01 or not run.rayParams then return dir end
		local d = unitFlat(dir)
		if not d then return dir end
		local left, right = rotY(d, math.rad(70)), rotY(d, math.rad(-70))
		local lh = sweep(pos, left * SIDE_PROBE, run.rayParams)
		local rh = sweep(pos, right * SIDE_PROBE, run.rayParams)
		local function blocked(h) return h and math.abs(h.Normal.Y) < FLOOR_NORMAL_Y end
		local lb, rb = blocked(lh), blocked(rh)
		if lb and not rb then
			return unitFlat(rotY(d, math.rad(-22))) or d
		elseif rb and not lb then
			return unitFlat(rotY(d, math.rad(22))) or d
		end
		return d
	end

	local function emergency(pos, dir, speed)
		if not dir or dir.Magnitude < 0.01 or not run.rayParams then return dir end
		local d = unitFlat(dir)
		if not d then return dir end
		local L = math.clamp(speed * 0.32 + BODY_RADIUS * 1.6, 4.5, 16)
		local free = clearance(pos, d, L)
		if free >= L - 0.2 then return d end
		local bestDir, bestFree = d, free
		for _, deg in ipairs({ 18, 36, 56, 80, 105, 130, 155 }) do
			for _, sg in ipairs({ run.side, -run.side }) do
				local cand = rotY(d, math.rad(deg * sg))
				local f = clearance(pos, cand, L)
				if f >= L - 0.2 then
					run.side = sg
					return cand
				end
				if f > bestFree then bestFree, bestDir = f, cand end
			end
		end
		return bestDir
	end

	local function stopRun()
		if run.on then pcall(function() RunService:UnbindFromRenderStep(BIND_NAME) end) end
		run.on, run.char, run.target, run.cmd, run.hold, run.prevDir = false, nil, nil, nil, nil, nil
	end

	local function rushVelocityOf(root)
		local rv = root:FindFirstChild("RushVelocity")
		if rv and rv:IsA("LinearVelocity") then return rv end
	end
	local function applyRush(root, dir)
		local rv = rushVelocityOf(root)
		if not rv then return end
		local cur = rv.VectorVelocity
		local mag = cur.Magnitude
		if not run.baseSpeed or (run.lastSet and math.abs(mag - run.lastSet) > 0.6) then
			run.baseSpeed = math.max(mag, 10)
		end
		local mult = math.clamp((tonumber(S.SpeedPct) or 100) / 100, 1, 2)
		local d = dir or (mag > 0.5 and cur.Unit) or nil
		if not d then return end
		if dir == nil and mult <= 1.001 then return end
		local final = run.baseSpeed * mult
		rv.VectorVelocity = d * final
		run.lastSet = final
		return rv
	end

	local function onFrame(dt)
		if unloaded or not run.on or not S.Enabled then stopRun() return end
		local char = LP.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health <= 0 or char ~= run.char then stopRun() return end

		local now = os.clock()
		if char:GetAttribute("MovementLocked") ~= true and now - run.startAt > RUSH_GRACE then stopRun() return end
		if not run.rayParams or now - run.paramsAt >= PARAM_REFRESH then rebuildParams(char, root) end
		if now - run.wallsAt >= WALL_REFRESH then rebuildWalls() end

		local pos = root.Position
		local vel = flat(root.AssemblyLinearVelocity)
		local speed = vel.Magnitude
		local curDir = (speed > 3 and vel.Unit) or unitFlat(root.CFrame.LookVector)
		if not curDir then return end

		if run.prevDir and run.cmd and speed > 5 and dt > 0.001 and dt < 0.1
			and math.abs(signedAngle(curDir, run.cmd)) > math.rad(25) then
			local measured = math.abs(signedAngle(run.prevDir, curDir)) / dt
			local blend = measured > run.turn and 0.28 or 0.04
			run.turn = math.clamp(run.turn + (measured - run.turn) * blend, TURN_MIN, TURN_MAX)
		end
		run.prevDir = curDir

		local tgt = pickTarget(pos, curDir, speed)
		if not tgt then
			-- Let PlayerModule keep its normal input when no killer target is available.
			run.cmd = nil
			run.hold = nil
			return
		end

		if tgt.Distance <= 1.6 then
			run.cmd = curDir
		elseif not run.cmd or now - run.planAt >= REPLAN_EVERY then
			run.planAt = now
			run.cmd = emergency(pos, steerAway(pos, plan(pos, curDir, tgt, speed, now)), speed)
		end
		if run.cmd and run.cmd.Magnitude > 0.05 then
			hum:Move(run.cmd, false)
		end
		applyRush(root, nil)
	end

	local function startRun()
		if run.on or not S.Enabled then return end
		local char = LP.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health <= 0 then return end

		run.on, run.char, run.target, run.cmd, run.hold, run.prevDir = true, char, nil, nil, nil, nil
		run.planAt, run.startAt, run.turn = 0, os.clock(), TURN_START
		run.baseSpeed, run.lastSet = nil, nil
		rebuildParams(char, root)
		rebuildWalls()
		pcall(function() RunService:UnbindFromRenderStep(BIND_NAME) end)
		RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Camera.Value + 2, onFrame)
	end

	track(LP.CharacterAdded:Connect(stopRun))
	track(LP.CharacterRemoving:Connect(stopRun))

	task.spawn(function()
		local rs = game:GetService("ReplicatedStorage")
		local node = rs:WaitForChild("Remotes", 30)
		node = node and node:WaitForChild("Items", 30)
		node = node and node:WaitForChild("Riot Shield", 30)
		local rushResult = node and node:WaitForChild("RushResult", 10)
		local rushStop = node and node:WaitForChild("RushStop", 10)
		if unloaded or not rushResult or not rushStop then return end
		track(rushResult.OnClientEvent:Connect(function(success, _, character)
			if success == true and character == LP.Character and S.Enabled then startRun() end
		end))
		track(rushStop.OnClientEvent:Connect(function(_, character)
			if character == LP.Character then stopRun() end
		end))
	end)

	Hooks.AutoShield = function(st)
		if not st.Enabled then stopRun() return end
		local char = LP.Character
		if char and char:GetAttribute("MovementLocked") == true then startRun() end
	end

	State.ShieldObj = { Destroy = function() S.Enabled = false; stopRun() end }

	local card = addCard(7.5, "shield", "Auto Shield", "", "AutoShield")
	addCheckbox(card, "Predict Killer Movement", "crosshair",
		function() return S.Predict ~= false end,
		function(v) S.Predict = v end)
	addSlider(card, "Rush Speed %", "gauge", 100, 200,
		function() return math.clamp(math.floor(tonumber(S.SpeedPct) or 100), 100, 200) end,
		function(v) S.SpeedPct = v end)
end

State.StunObj = (function()
	local STUN_ATTRS = { "IsStunned", "isStunned", "Stunned", "stunned", "IsStun", "Stun" }
	local DEFAULT_STUN = 2
	local cache = {}
	local acc = 0
	local obj = {}

	local function isStunned(char)
		for _, name in ipairs(STUN_ATTRS) do
			if char:GetAttribute(name) == true then return true end
		end
		local ci = char:FindFirstChild("CheckInterractable")
		if ci and (ci:GetAttribute("isStunned") == true or ci:GetAttribute("Stunned") == true) then
			return true
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local sv = hum and hum:FindFirstChild("StunValue")
		if sv ~= nil and sv.Value > 0 then return true end
		local st = char:GetAttribute("State")
		if type(st) == "string" and string.find(string.lower(st), "stun", 1, true) then return true end
		for k, v in pairs(char:GetAttributes()) do
			if type(k) == "string" and string.find(string.lower(k), "stun", 1, true) and (v == true or (type(v) == "number" and v > 0)) then return true end
		end
		if hum then
			for k, v in pairs(hum:GetAttributes()) do
				if type(k) == "string" and string.find(string.lower(k), "stun", 1, true) and (v == true or (type(v) == "number" and v > 0)) then return true end
			end
		end
		return false
	end

	local function stunLeft(char)
		local hum = char:FindFirstChildOfClass("Humanoid")
		local sv = hum and hum:FindFirstChild("StunValue")
		if sv and sv:IsA("NumberValue") and sv.Value > 0 and sv.Value < 60 then return sv.Value end
		for k, v in pairs(char:GetAttributes()) do
			if type(k) == "string" and string.find(string.lower(k), "stun", 1, true) and type(v) == "number" and v > 0 and v < 60 then return v end
		end
		return nil
	end

	local function isKillerPlayer(p)
		if p and p:IsA("Model") then return State.BotTargetUtil.IsKillerModel(p) end
		local team = p and p.Team and string.lower(p.Team.Name) or ""
		return string.find(team, "killer", 1, true) ~= nil
	end

	local SoundService = game:GetService("SoundService")
	local STUN_SOUND_LIST = {
		{ "Default",       "18843924331" },
		{ "Clash Royale",  "114072050006157" },
		{ "Blash",         "89068385567682" },
		{ "antek asing",   "129760109847577" },
		{ "hidup Jokowi",  "116121992738402" },
		{ "Kururin Kuru",  "119896940405402" },
		{ "Spongebob",     "6835794541" },
		{ "Fahhhh",        "123562480982353" },
		{ "Aughhh",        "9095205664" },
		{ "iPhone",        "4203251375" },
		{ "Siren",         "130677853589923" },
		{ "an anime",      "128090092396552" },
	}
	local stunSoundIds, stunSoundNames = {}, {}
	for _, e in ipairs(STUN_SOUND_LIST) do
		stunSoundIds[e[1]] = e[2]
		table.insert(stunSoundNames, e[1])
	end
	State.StunSound = { Enabled = false, Selected = "Default", Volume = 150 }
	State.StunSoundNames = stunSoundNames

	local liveSounds = {}
	local function playStunSound()
		local SS = State.StunSound
		local id = stunSoundIds[SS.Selected] or stunSoundIds.Default
		pcall(function()
			local snd = Instance.new("Sound")
			snd.Name = "KinonStunSound"
			snd.SoundId = "rbxassetid://" .. tostring(id)
			snd.Volume = math.clamp((tonumber(SS.Volume) or 150) / 100, 0, 5)
			snd.PlaybackSpeed = 1
			snd.Parent = SoundService
			liveSounds[snd] = true
			local function cleanup()
				liveSounds[snd] = nil
				pcall(function() snd:Destroy() end)
			end
			snd.Ended:Connect(cleanup)
			task.delay(6, cleanup)
			snd:Play()
		end)
	end
	function obj.PreviewStunSound() playStunSound() end

	local stunSeen = setmetatable({}, { __mode = "k" })
	local stunPrimed = false

	track(RunService.Heartbeat:Connect(function()
		local SS = State.StunSound
		if unloaded or not SS.Enabled then
			if stunPrimed then stunPrimed = false; table.clear(stunSeen) end
			return
		end
		local firstPass = not stunPrimed
		stunPrimed = true
		local shouldPlay = false
		local function checkStun(char, owner)
			local ok, stunned = pcall(isStunned, char)
			if ok and stunned then
				if not stunSeen[char] then
					stunSeen[char] = true
					if not firstPass then shouldPlay = true end
				end
			else
				stunSeen[char] = nil
			end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			local char = p.Character
			if p ~= LP and char and isKillerPlayer(p) then checkStun(char, p) end
		end
		for _, bot in ipairs(State.BotTargetUtil.GetKillerModels()) do checkStun(bot, bot) end
		if shouldPlay then playStunSound() end
	end))

	local function destroyEntry(char, animate)
		local e = cache[char]
		if not e then return end
		cache[char] = nil
		pcall(function() e.pulse:Cancel() end)
		pcall(function() if e.tween then e.tween:Cancel() end end)
		if animate and e.gui.Parent then
			TweenService:Create(e.scale, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 }):Play()
			task.delay(0.25, function() pcall(function() e.gui:Destroy() end) end)
		else
			pcall(function() e.gui:Destroy() end)
		end
	end

	local function build(char, player)
		local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
		if not head then return nil end

		local gui = new("BillboardGui", {
			Name = "KINON_StunIndicator",
			Size = UDim2.fromOffset(132, 36),
			StudsOffset = Vector3.new(0, 3.5, 0),
			AlwaysOnTop = true,
			LightInfluence = 0,
			MaxDistance = 5000,
			Adornee = head,
		}, char)

		local main = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(132, 36),
			BackgroundColor3 = C.Card,
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
		}, gui)
		corner(main, 10)
		local scale = new("UIScale", { Scale = 0 }, main)
		local stroke = new("UIStroke", { Color = C.Accent, Thickness = 1.2, Transparency = 0.5 }, main)

		local holder = new("Frame", {
			Position = UDim2.new(0, 6, 0, 6),
			Size = UDim2.fromOffset(24, 24),
			BackgroundColor3 = C.Surface,
			BorderSizePixel = 0,
		}, main)
		corner(holder, 12)
		icon("zap", 14, C.Text, holder)

		new("TextLabel", {
			Position = UDim2.new(0, 38, 0, 5),
			Size = UDim2.new(1, -92, 0, 16),
			BackgroundTransparency = 1,
			Text = "STUNNED",
			TextColor3 = C.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, main)
		local timeLabel = new("TextLabel", {
			Position = UDim2.new(1, -52, 0, 5),
			Size = UDim2.fromOffset(44, 16),
			BackgroundTransparency = 1,
			Text = "",
			TextColor3 = C.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Right,
		}, main)

		local barTrack = new("Frame", {
			Position = UDim2.new(0, 38, 1, -9),
			Size = UDim2.new(1, -46, 0, 4),
			BackgroundColor3 = C.Surface,
			BorderSizePixel = 0,
		}, main)
		corner(barTrack, 2)
		local fill = new("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = C.Accent,
			BorderSizePixel = 0,
		}, barTrack)
		corner(fill, 2)

		TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		local pulse = TweenService:Create(stroke,
			TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Transparency = 0.1 })
		pulse:Play()

		return { gui = gui, scale = scale, pulse = pulse, fill = fill, timeLabel = timeLabel, total = 1, endAt = 0, tween = nil }
	end

	local function startTimer(e, left)
		e.total = math.max(left, 0.05)
		e.endAt = os.clock() + left
		pcall(function() if e.tween then e.tween:Cancel() end end)
		e.fill.Size = UDim2.fromScale(math.clamp(left / e.total, 0, 1), 1)
		e.tween = TweenService:Create(e.fill, TweenInfo.new(left, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) })
		e.tween:Play()
	end

	function obj.Clear(animate)
		for char in pairs(cache) do
			destroyEntry(char, animate)
		end
	end

	function obj.Destroy()
		obj.Clear(false)
		State.StunSound.Enabled = false
		for snd in pairs(liveSounds) do pcall(function() snd:Destroy() end) end
		table.clear(liveSounds)
	end

	track(RunService.Heartbeat:Connect(function(dt)
		acc = acc + dt
		if acc < 0.05 then return end
		acc = 0

		local S = State.ESPPlayer
		if unloaded or not (S.Enabled and S.StunInd) then
			if next(cache) then obj.Clear(true) end
			return
		end

		local seen = {}
		for _, p in ipairs(Players:GetPlayers()) do
			local char = p.Character
			if p ~= LP and char and isKillerPlayer(p) then
				local ok, stunned = pcall(isStunned, char)
				if ok and stunned then
					seen[char] = true
					local e = cache[char]
					local left = stunLeft(char)
					if not e then
						e = build(char, p)
						cache[char] = e
						if e then startTimer(e, left or DEFAULT_STUN) end
					elseif left and math.abs((e.endAt - os.clock()) - left) > 0.6 then
						startTimer(e, left)
					end
					if e then
						local remain = e.endAt - os.clock()
						if remain > 0.05 then
							e.timeLabel.Text = string.format("%.1fs", remain)
						elseif left then
							startTimer(e, left)
						else
							e.timeLabel.Text = "..."
						end
					end
				end
			end
		end

		for _, bot in ipairs(State.BotTargetUtil.GetKillerModels()) do
			local ok, stunned = pcall(isStunned, bot)
			if ok and stunned then
				seen[bot] = true
				local e = cache[bot]
				local left = stunLeft(bot)
				if not e then
					e = build(bot, bot)
					cache[bot] = e
					if e then startTimer(e, left or DEFAULT_STUN) end
				elseif left and math.abs((e.endAt - os.clock()) - left) > 0.6 then
					startTimer(e, left)
				end
				if e then
					local remain = e.endAt - os.clock()
					if remain > 0.05 then
						e.timeLabel.Text = string.format("%.1fs", remain)
					elseif left then
						startTimer(e, left)
					else
						e.timeLabel.Text = "..."
					end
				end
			end
		end
		for char in pairs(cache) do
			if not seen[char] then destroyEntry(char, char.Parent ~= nil) end
		end
	end))

	return obj
end)()

State.HitAreaObj = (function()
	local obj = {}
	local RANGE, ANGLE = 10, 90
	local SEG = 10
	local EDGE_STEPS = 4
	local DASH, GAP, DASH_MAX = 1.4, 1.0, 40
	local MAX_DIST = 160
	local LINE_LEN, LINE_LINGER = 50, 0.18
	local HIDDEN_DASH_ID = "73681849513551"
	local SPEAR_CHARGE_IDS = { ["101443662521580"] = true, ["127622545856523"] = true }
	local SPEAR_NOT_CHARGE_IDS = { ["71001061734896"] = true, ["129669521834246"] = true }

	local HA = {
		Color = Color3.fromRGB(0, 0, 0),
		FillColor = Color3.fromRGB(128, 128, 128),
		Pool = {}, FloorY = {},
	}
	obj.Settings = HA

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.RespectCanCollide = true

	local function isKiller(plr)
		if plr and plr:IsA("Model") then return State.BotTargetUtil.IsKillerModel(plr) end
		local team = plr and plr.Team and string.lower(plr.Team.Name) or ""
		if string.find(team, "killer", 1, true) then return true end
		local ch = plr and plr.Character
		if ch and (ch:GetAttribute("MorphedKiller") or ch:GetAttribute("Role") == "Killer"
			or ch:GetAttribute("IsKiller") == true) then
			return true
		end
		return false
	end

	local function newLine()
		local p = Instance.new("Part")
		p.Name = "KinonHitArea"
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = HA.Color
		p.Transparency = 0.05
		p.Size = Vector3.new(0.2, 0.1, 0.2)
		p.Parent = workspace
		return p
	end

	local function newWedge()
		local w = Instance.new("WedgePart")
		w.Name = "KinonHitFill"
		w.Anchored = true
		w.CanCollide = false
		w.CanTouch = false
		w.CanQuery = false
		w.CastShadow = false
		w.Material = Enum.Material.SmoothPlastic
		w.Color = HA.FillColor
		w.Transparency = 0.4
		w.Size = Vector3.new(0.04, 0.1, 0.1)
		w.Parent = workspace
		return w
	end

	local function newAttackPart(name, cylinder)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = Color3.new(1, 1, 1)
		p.Transparency = 1
		if cylinder then p.Shape = Enum.PartType.Cylinder end
		p.Size = Vector3.new(0.1, 0.1, 0.1)
		p.Parent = workspace
		return p
	end

	local function setTri(w1, w2, a, b, c, thick)
		local ab, ac, bc = b - a, c - a, c - b
		local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
		if abd > acd and abd > bcd then
			c, a = a, c
		elseif acd > bcd and acd > abd then
			a, b = b, a
		end
		ab, ac, bc = b - a, c - a, c - b
		local cr = ac:Cross(ab)
		if cr.Magnitude < 1e-4 or bc.Magnitude < 1e-4 then
			w1.Transparency = 1; w2.Transparency = 1
			return
		end
		local right = cr.Unit
		local up = bc:Cross(right).Unit
		local back = bc.Unit
		local height = math.abs(ab:Dot(up))
		w1.Transparency = 0.4; w2.Transparency = 0.4
		w1.Size = Vector3.new(thick, height, math.abs(ab:Dot(back)))
		w1.CFrame = CFrame.fromMatrix((a + b) / 2, right, up, back)
		w2.Size = Vector3.new(thick, height, math.abs(ac:Dot(back)))
		w2.CFrame = CFrame.fromMatrix((a + c) / 2, -right, up, -back)
	end

	local function lineSeg(part, a, b, thick)
		local d = (b - a).Magnitude
		if d < 0.01 then part.Transparency = 1; return end
		part.Transparency = 0.05
		part.Size = Vector3.new(thick, 0.1, d)
		part.CFrame = CFrame.lookAt((a + b) / 2, b)
	end

	local function groundPoint(x, z, floorY)
		local res = workspace:Raycast(Vector3.new(x, floorY + 3, z), Vector3.new(0, -9, 0), rayParams)
		local y = floorY
		if res and math.abs(res.Position.Y - floorY) <= 2.5 then y = res.Position.Y end
		return Vector3.new(x, y + 0.1, z)
	end

	local function edgePoints(fromP, toP, floorY)
		local pts = { fromP }
		for i = 1, EDGE_STEPS - 1 do
			local t = i / EDGE_STEPS
			pts[#pts + 1] = groundPoint(
				fromP.X + (toP.X - fromP.X) * t,
				fromP.Z + (toP.Z - fromP.Z) * t,
				floorY)
		end
		pts[#pts + 1] = toP
		return pts
	end

	local function pointAt(pts, cum, s)
		local n = #pts
		if s <= 0 then return pts[1] end
		if s >= cum[n] then return pts[n] end
		local i = 2
		while cum[i] < s do i = i + 1 end
		local seg = cum[i] - cum[i - 1]
		local t = seg > 1e-6 and (s - cum[i - 1]) / seg or 0
		return pts[i - 1]:Lerp(pts[i], t)
	end

	local function dashSide(lines, idx, pts, thick)
		local cum = { 0 }
		for i = 2, #pts do cum[i] = cum[i - 1] + (pts[i] - pts[i - 1]).Magnitude end
		local total = cum[#pts]
		if total < 0.2 then return idx end
		local n = math.max(1, math.floor((total + GAP) / (DASH + GAP) + 0.5))
		local period = (total + GAP) / n
		local dashLen = math.max(0.3, period - GAP)
		for k = 0, n - 1 do
			if idx >= DASH_MAX then break end
			local a = pointAt(pts, cum, k * period)
			local b = pointAt(pts, cum, k * period + dashLen)
			idx = idx + 1
			lineSeg(lines[idx], a, b, thick)
			lines[idx].Color = HA.Color
		end
		return idx
	end

	local function ensureArea(lines)
		if lines.hasArea then return end
		lines.hasArea = true
		for i = 1, DASH_MAX do lines[i] = newLine() end
	end

	local function dropArea(lines)
		if not lines.hasArea then return end
		lines.hasArea = false
		for i = 1, DASH_MAX do
			local l = lines[i]
			if l then pcall(function() l:Destroy() end); lines[i] = nil end
		end
		if lines.fill then
			for _, w in ipairs(lines.fill) do pcall(function() w:Destroy() end) end
			lines.fill = nil
		end
		lines.lastXZ = nil
	end

	local function hideAttack(lines)
		local atk = lines.atk
		if atk then
			atk.line.Transparency = 1
			atk.dot.Transparency = 1
		end
	end

	local function destroyAttack(lines)
		local atk = lines.atk
		if atk then
			pcall(function() atk.line:Destroy() end)
			pcall(function() atk.dot:Destroy() end)
			lines.atk = nil
		end
	end

	local function drawAttack(lines, origin, dir, camPos)
		local atk = lines.atk
		if not atk then
			atk = {
				line = newAttackPart("KinonAttackLine", false),
				dot = newAttackPart("KinonAttackDot", true),
			}
			lines.atk = atk
		end
		local res = workspace:Raycast(origin, dir * LINE_LEN, rayParams)
		local len = res and (res.Position - origin).Magnitude or LINE_LEN
		if len < 0.3 then
			hideAttack(lines)
			return
		end
		local thick = math.clamp((origin - camPos).Magnitude * 0.004, 0.12, 0.3)
		atk.line.Size = Vector3.new(thick, thick, len)
		atk.line.CFrame = CFrame.lookAt(origin + dir * (len / 2), origin + dir * len)
		atk.line.Transparency = 0.1

		if res then

			local dsz = math.clamp((res.Position - camPos).Magnitude * 0.02, 0.9, 2.2)
			local pos = res.Position + res.Normal * 0.03
			atk.dot.Size = Vector3.new(0.05, dsz, dsz)
			atk.dot.CFrame = CFrame.lookAt(pos, pos + res.Normal) * CFrame.Angles(0, math.rad(90), 0)
			atk.dot.Transparency = 0.1
		else
			atk.dot.Transparency = 1
		end
	end

	local function isAttacking(char)
		local hum = char:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if not animator then return false end
		local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
		if not ok or not tracks then return false end
		local isVeil = char:GetAttribute("MorphedKiller") == "Veil" or char:GetAttribute("Veil") == true
			or string.find(string.lower(char.Name), "veil", 1, true) ~= nil
		for _, t in ipairs(tracks) do
			local id = KINON_AnimationId(t)

			if id == HIDDEN_DASH_ID then
				local playing, pos = false, 0
				pcall(function() playing = t.IsPlaying; pos = t.TimePosition or 0 end)
				if playing and pos <= 1.5 then return true end
			end

			if id ~= "" and SPEAR_CHARGE_IDS[id] then
				local playing = false
				pcall(function() playing = t.IsPlaying end)
				if playing then return true end
			elseif isVeil and id ~= "" and not SPEAR_NOT_CHARGE_IDS[id] then
				local label = ""
				pcall(function()
					label = string.lower(tostring(t.Name or "") .. " " .. tostring(t.Animation and t.Animation.Name or ""))
				end)
				if label:find("charge", 1, true) or label:find("throw", 1, true) then
					local playing = false
					pcall(function() playing = t.IsPlaying end)
					if playing then return true end
				end
			end

			if id ~= "" and not KINON_IgnoredParryAnimationIds[id] and not VD_NO_PARRY_ANIMS[id] then
				local optional = VD_OPTIONAL_ATTACK_ANIMS[id]
				if optional or KINON_KillerAttackIds[id] then
					local playing, pos = false, 0
					pcall(function() playing = t.IsPlaying; pos = t.TimePosition or 0 end)
					if playing and pos <= (optional and 1.2 or 0.55) then return true end
				end
			end
		end
		return false
	end

	local function release(plr)
		local lines = HA.Pool[plr]
		if lines then
			dropArea(lines)
			destroyAttack(lines)
			HA.Pool[plr] = nil
		end
		HA.FloorY[plr] = nil
	end

	local function releaseAll()
		for plr in pairs(HA.Pool) do release(plr) end
	end

	local function step(dt, wantArea, wantLine)
		local cam = workspace.CurrentCamera
		if not cam then return end
		local camPos = cam.CFrame.Position
		local now = os.clock()
		local fillOn = false

		local filter = { cam }
		local targets = {}
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl.Character then
				filter[#filter + 1] = pl.Character
				targets[#targets + 1] = { key = pl, char = pl.Character }
			end
		end
		for _, bot in ipairs(State.BotTargetUtil.GetKillerModels()) do
			filter[#filter + 1] = bot
			targets[#targets + 1] = { key = bot, char = bot }
		end
		rayParams.FilterDescendantsInstances = filter

		local seenTargets = {}
		for _, target in ipairs(targets) do
			local plr, char = target.key, target.char
			seenTargets[plr] = true
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hrp and hum and hum.Health > 0 and isKiller(plr) and (hrp.Position - camPos).Magnitude <= MAX_DIST then
				local lines = HA.Pool[plr]
				if not lines then
					lines = {}
					HA.Pool[plr] = lines
				end

				local look = hrp.CFrame.LookVector
				local flat = Vector3.new(look.X, 0, look.Z)
				if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
				flat = flat.Unit
				local alpha = 1 - math.exp(-(dt or 0.016) * 20)
				local sFlat = lines.smFlat
				if not sFlat then
					sFlat = flat
				else
					sFlat = sFlat:Lerp(flat, alpha)
					if sFlat.Magnitude < 0.01 then sFlat = flat end
					sFlat = sFlat.Unit
				end
				lines.smFlat = sFlat

				if wantArea then
					ensureArea(lines)

					local hip = (hum.HipHeight and hum.HipHeight > 0) and hum.HipHeight or 2
					local feetY = hrp.Position.Y - (hip + hrp.Size.Y / 2)
					local origin = Vector3.new(hrp.Position.X, feetY + 1.5, hrp.Position.Z)
					local floorHit = workspace:Raycast(origin, Vector3.new(0, -14, 0), rayParams)
					local targetY = floorHit and floorHit.Position.Y or feetY
					local prevY = HA.FloorY[plr]
					local floorY
					if prevY and math.abs(targetY - prevY) < 2.5 then
						floorY = prevY + (targetY - prevY) * 0.4
					else
						floorY = targetY
					end
					HA.FloorY[plr] = floorY

					local apexXZ = Vector3.new(hrp.Position.X, 0, hrp.Position.Z)
					local sXZ = lines.smXZ
					if not sXZ or (sXZ - apexXZ).Magnitude > 12 then sXZ = apexXZ else sXZ = sXZ:Lerp(apexXZ, alpha) end
					lines.smXZ = sXZ

					local unchanged = lines.lastXZ ~= nil and (lines.lastXZ - sXZ).Magnitude < 0.004
						and math.abs((lines.lastFloorY or 0) - floorY) < 0.01
						and lines.lastFlat ~= nil and lines.lastFlat:Dot(sFlat) > 0.99995
						and lines.lastFill == fillOn and lines.lastColor == HA.Color and lines.lastFillColor == HA.FillColor
					if not unchanged then
						lines.lastXZ, lines.lastFloorY, lines.lastFlat = sXZ, floorY, sFlat
						lines.lastFill, lines.lastColor, lines.lastFillColor = fillOn, HA.Color, HA.FillColor

						local ax, az = sXZ.X, sXZ.Z
						local apexP = Vector3.new(ax, floorY + 0.1, az)

						local arc = {}
						for k = 0, SEG do
							local ang = math.rad(-ANGLE / 2 + ANGLE * (k / SEG))
							local d = (CFrame.Angles(0, ang, 0) * sFlat) * RANGE
							arc[k + 1] = groundPoint(ax + d.X, az + d.Z, floorY)
						end
						local left = edgePoints(apexP, arc[1], floorY)
						local right = edgePoints(arc[SEG + 1], apexP, floorY)

						local thick = math.clamp((apexP - camPos).Magnitude * 0.006, 0.18, 0.45)
						local idx = dashSide(lines, 0, left, thick)
						idx = dashSide(lines, idx, arc, thick)
						idx = dashSide(lines, idx, right, thick)
						for i = idx + 1, DASH_MAX do lines[i].Transparency = 1 end

						if fillOn then
							if not lines.fill then
								lines.fill = {}
								for i = 1, SEG * 2 do lines.fill[i] = newWedge() end
							end
							local fy = Vector3.new(0, -0.04, 0)
							for k = 1, SEG do
								setTri(lines.fill[k * 2 - 1], lines.fill[k * 2], apexP + fy, arc[k] + fy, arc[k + 1] + fy, 0.04)
							end
							for _, w in ipairs(lines.fill) do w.Color = HA.FillColor end
						elseif lines.fill then
							for _, w in ipairs(lines.fill) do pcall(function() w:Destroy() end) end
							lines.fill = nil
						end
					end
				else
					dropArea(lines)
				end

				if wantLine then
					if State.ESPPlayer.AttackLineAlways == true or isAttacking(char) then lines.attackUntil = now + LINE_LINGER end
					if (lines.attackUntil or 0) > now then
						drawAttack(lines, hrp.Position, sFlat, camPos)
					else
						hideAttack(lines)
					end
				else
					destroyAttack(lines)
				end
			else
				release(plr)
			end
		end
		for target in pairs(HA.Pool) do
			if not seenTargets[target] then release(target) end
		end
	end

	track(RunService.RenderStepped:Connect(function(dt)
		if unloaded then return end
		local S = State.ESPPlayer
		local area = S.Enabled and S.HitArea == true
		local line = false
		if not area and not line then
			if next(HA.Pool) then releaseAll() end
			return
		end
		if not pcall(step, dt, area, line) then releaseAll() end
	end))

	track(Players.PlayerRemoving:Connect(function(plr) release(plr) end))

	function obj:Destroy()
		releaseAll()
	end

	return obj
end)()

State.InfoTextObj = (function()
	local CoreGui = game:GetService("CoreGui")
	local obj = { Map = false, Killer = false }
	local gui, infoLabel, loop

	local function guiParent()
		local okHui, hui = pcall(function() return gethui and gethui() end)
		if okHui and typeof(hui) == "Instance" then return hui end
		local okCore = pcall(function()
			local t = Instance.new("Folder"); t.Parent = CoreGui; t:Destroy()
		end)
		if okCore then return CoreGui end
		return LP:WaitForChild("PlayerGui")
	end

	local function mk()
		local l = Instance.new("TextLabel")
		l.AnchorPoint = Vector2.new(0.5, 0)
		l.Position = UDim2.new(0.5, 0, 0, 78)
		l.Size = UDim2.new(0, 0, 0, 18)
		l.AutomaticSize = Enum.AutomaticSize.X
		l.BackgroundTransparency = 1
		l.Active = false
		l.TextColor3 = Color3.fromRGB(255, 255, 255)
		l.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		l.TextStrokeTransparency = 0.6
		l.Font = Enum.Font.GothamBold
		l.TextSize = 12
		l.Parent = gui
		return l
	end

	local toastGui, toastFrame
	local toastToken = 0

	local function clearToast()
		toastToken = toastToken + 1
		if toastFrame then pcall(function() toastFrame:Destroy() end); toastFrame = nil end
		if toastGui then pcall(function() toastGui:Destroy() end); toastGui = nil end
	end

	local function showNextMap(arg)
		if unloaded then return end
		toastToken = toastToken + 1
		local token = toastToken
		if toastFrame then pcall(function() toastFrame:Destroy() end); toastFrame = nil end
		if not toastGui then
			toastGui = Instance.new("ScreenGui")
			toastGui.Name = "KinonNextMapToast"
			toastGui.ResetOnSpawn = false
			toastGui.IgnoreGuiInset = true
			toastGui.DisplayOrder = 60
			toastGui.Parent = guiParent()
		end

		local frame = Instance.new("Frame")
		frame.AnchorPoint = Vector2.new(0.5, 0)
		frame.Position = UDim2.new(0.5, 0, 0, -50)
		frame.Size = UDim2.new(0, 0, 0, 40)
		frame.AutomaticSize = Enum.AutomaticSize.X
		frame.BackgroundColor3 = Color3.fromRGB(14, 14, 16)
		frame.BackgroundTransparency = 0.08
		frame.BorderSizePixel = 0
		frame.Active = false
		frame.Parent = toastGui

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = frame

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(255, 255, 255)
		stroke.Transparency = 0.7
		stroke.Thickness = 1
		stroke.Parent = frame

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 12)
		pad.PaddingRight = UDim.new(0, 14)
		pad.Parent = frame

		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Padding = UDim.new(0, 9)
		list.Parent = frame

		icon("map", 22, Color3.fromRGB(255, 255, 255), frame, { LayoutOrder = 1 })

		local label = Instance.new("TextLabel")
		label.LayoutOrder = 2
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(0, 0, 0, 24)
		label.AutomaticSize = Enum.AutomaticSize.X
		label.Font = Enum.Font.GothamBold
		label.TextSize = 13
		label.TextColor3 = Color3.fromRGB(255, 255, 255)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Text = "Next Map: " .. tostring(arg)
		label.Parent = frame

		toastFrame = frame
		TweenService:Create(frame, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{ Position = UDim2.new(0.5, 0, 0, 104) }):Play()

		task.delay(10, function()
			if token ~= toastToken or unloaded or not frame.Parent then return end
			TweenService:Create(frame, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = UDim2.new(0.5, 0, 0, -50) }):Play()
			task.delay(0.35, function()
				if token ~= toastToken then return end
				pcall(function() frame:Destroy() end)
				if toastFrame == frame then toastFrame = nil end
			end)
		end)
	end

	local function nextKillerText()
		local list = Players:GetPlayers()
		table.sort(list, function(a, b)
			local aA = a:GetAttribute("AllowKiller") or false
			local bB = b:GetAttribute("AllowKiller") or false
			if aA ~= bB then return aA == true end
			return (a:GetAttribute("KillerChance") or 0) > (b:GetAttribute("KillerChance") or 0)
		end)
		local nk = list[1]
		if not nk then return "None" end
		local name = State.StreamerMode.Enabled and "Kinon" or nk.Name
		local sel = nk:GetAttribute("SelectedKiller")
		if sel and tostring(sel) ~= "" and tostring(sel) ~= nk.Name then
			name = name .. " [" .. tostring(sel) .. "]"
		end
		return name
	end

	local function refresh()
		if not gui then return end
		local parts = {}
		if obj.Killer then
			parts[#parts + 1] = "Next Killer : " .. nextKillerText()
		end
		infoLabel.Text = table.concat(parts, "  |  ")
	end

	local function sync()
		local want = obj.Killer
		if want and not gui then
			gui = Instance.new("ScreenGui")
			gui.Name = "KinonInfoText"
			gui.ResetOnSpawn = false
			gui.IgnoreGuiInset = true
			gui.DisplayOrder = 50
			gui.Parent = guiParent()
			infoLabel = mk()
			loop = task.spawn(function()
				while gui and not unloaded do
					pcall(refresh)
					task.wait(0.7)
				end
			end)
		elseif not want and gui then
			if loop then pcall(task.cancel, loop); loop = nil end
			pcall(function() gui:Destroy() end)
			gui, infoLabel = nil, nil
		end
		if gui then pcall(refresh) end
	end

	function obj.SetMap(v)
		obj.Map = v == true
		if not obj.Map then clearToast() end
		sync()
	end
	function obj.SetKiller(v) obj.Killer = v == true; sync() end
	function obj.Destroy()
		obj.Map, obj.Killer = false, false
		clearToast()
		sync()
	end

	task.spawn(function()
		local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 10)
		local mapInfo = remotes and remotes:FindFirstChild("Mapinfo", true)
		if mapInfo and mapInfo:IsA("RemoteEvent") then
			track(mapInfo.OnClientEvent:Connect(function(arg)
				if arg and obj.Map and not unloaded then
					pcall(showNextMap, arg)
				end
			end))
		end
	end)

	return obj
end)()

State.SpectatorCounter = (function()
	local SC = { Enabled = false, Gui = nil, Label = nil }

	local function guiParent()
		local okHui, hui = pcall(function() return gethui and gethui() end)
		if okHui and typeof(hui) == "Instance" then return hui end
		local core = game:GetService("CoreGui")
		local okCore = pcall(function()
			local t = Instance.new("Folder")
			t.Parent = core
			t:Destroy()
		end)
		if okCore then return core end
		return LP:WaitForChild("PlayerGui")
	end

	function SC.CreateUI()
		if SC.Gui then SC.Gui:Destroy() end
		local gui = Instance.new("ScreenGui")
		gui.Name = "SpectatorCounter"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 998
		gui.Parent = guiParent()
		SC.Gui = gui

		local frame = Instance.new("Frame", gui)
		frame.Name = "MainBox"
		frame.AnchorPoint = Vector2.new(0.5, 0)
		frame.Position = UDim2.new(0.5, 0, 0, 8)
		frame.Size = UDim2.new(0, 62, 0, 24)
		frame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
		frame.BackgroundTransparency = 0.25
		frame.BorderSizePixel = 0
		Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
		local stroke = Instance.new("UIStroke", frame)
		stroke.Color = Color3.fromRGB(90, 90, 100)
		stroke.Transparency = 0.5

		local layout = Instance.new("UIListLayout", frame)
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		layout.Padding = UDim.new(0, 6)

		local ic = Instance.new("ImageLabel", frame)
		ic.Size = UDim2.new(0, 15, 0, 15)
		ic.BackgroundTransparency = 1
		ic.Image = "rbxassetid://13321848320"
		ic.ImageColor3 = Color3.fromRGB(180, 180, 255)

		local label = Instance.new("TextLabel", frame)
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(0, 0, 1, 0)
		label.Font = Enum.Font.GothamMedium
		label.Text = "0"
		label.TextColor3 = Color3.fromRGB(240, 240, 240)
		label.TextSize = 14
		label.AutomaticSize = Enum.AutomaticSize.X
		SC.Label = label
	end

	function SC.Update()
		if not SC.Enabled or not SC.Label then return end
		local count = 0
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Team and player.Team.Name == "Spectator" then count += 1 end
		end
		SC.Label.Text = tostring(count)
		local box = SC.Gui and SC.Gui:FindFirstChild("MainBox")
		if box then
			box.Size = UDim2.new(0, 55 + (count >= 10 and 8 or 0) + (count >= 100 and 8 or 0), 0, 24)
		end
	end

	function SC.Start()
		if SC.Enabled then return end
		SC.Enabled = true
		SC.CreateUI()
		SC.Update()
		task.spawn(function()
			while SC.Enabled and not unloaded do
				SC.Update()
				task.wait(1.5)
			end
		end)
	end

	function SC.Stop()
		SC.Enabled = false
		if SC.Gui then
			SC.Gui:Destroy()
			SC.Gui = nil
			SC.Label = nil
		end
	end

	return SC
end)()

do
	local s = State.ESPPlayer
	local esp = State.PlayerESPObj
State.StreamerMode = (function()
	local conns = {}
	local obj = { Enabled = false }

	local function spoofText(label)
		if not obj.Enabled then return end
		local txt = label.Text
		local newTxt = txt
		local changed = false

		if not label:GetAttribute("__KinonOrigText") then
			label:SetAttribute("__KinonOrigText", txt)
		end

		for _, plr in ipairs(Players:GetPlayers()) do
			local hasName = string.find(newTxt, plr.Name, 1, true)
			local hasDisp = plr.DisplayName ~= "" and string.find(newTxt, plr.DisplayName, 1, true)
			if hasName or hasDisp then
				newTxt = string.gsub(newTxt, (string.gsub(plr.Name, "%p", "%%%0")), "Kinon")
				if plr.DisplayName ~= "" then
					newTxt = string.gsub(newTxt, (string.gsub(plr.DisplayName, "%p", "%%%0")), "Kinon")
				end
				changed = true
			end
		end

		if changed and label.Text ~= newTxt then
			label.Text = newTxt
		end
	end

	local function spoofImage(img)
		if not obj.Enabled then return end
		local src = img.Image
		local isPlayerImg = false

		for _, plr in ipairs(Players:GetPlayers()) do
			if string.find(src, tostring(plr.UserId), 1, true) then
				if not img:GetAttribute("__KinonOrigImage") then
					img:SetAttribute("__KinonOrigImage", src)
				end
				isPlayerImg = true
				break
			end
		end

		if isPlayerImg and img.Image ~= "rbxassetid://94380161420025" then
			img.Image = "rbxassetid://94380161420025"
		end
	end

	local function hookElement(elem)
		if elem:IsA("TextLabel") or elem:IsA("TextButton") or elem:IsA("TextBox") then
			spoofText(elem)
			table.insert(conns, elem:GetPropertyChangedSignal("Text"):Connect(function()
				spoofText(elem)
			end))
		elseif elem:IsA("ImageLabel") or elem:IsA("ImageButton") then
			spoofImage(elem)
			table.insert(conns, elem:GetPropertyChangedSignal("Image"):Connect(function()
				spoofImage(elem)
			end))
		end
	end

	local function scanGui()
		local pg = LP:FindFirstChild("PlayerGui")
		if not pg then return end
		for _, d in ipairs(pg:GetDescendants()) do
			hookElement(d)
		end
		table.insert(conns, pg.DescendantAdded:Connect(function(d)
			task.defer(hookElement, d)
		end))
	end

	local function restoreGui()
		for _, c in ipairs(conns) do
			if c.Connected then c:Disconnect() end
		end
		table.clear(conns)

		local pg = LP:FindFirstChild("PlayerGui")
		if not pg then return end

		for _, d in ipairs(pg:GetDescendants()) do
			if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
				local o = d:GetAttribute("__KinonOrigText")
				if o then
					d.Text = o
					d:SetAttribute("__KinonOrigText", nil)
				end
			elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
				local o = d:GetAttribute("__KinonOrigImage")
				if o then
					d.Image = o
					d:SetAttribute("__KinonOrigImage", nil)
				end
			end
		end
	end

	function obj.SetEnabled(v)
		if obj.Enabled then restoreGui() end
		obj.Enabled = v == true
		if obj.Enabled then scanGui() end
	end

	function obj.Destroy()
		obj.Enabled = false
		restoreGui()
	end

	track(LP.CharacterAdded:Connect(function()
		task.wait(1)
		if unloaded then return end
		if obj.Enabled then
			restoreGui()
			task.wait(0.5)
			if obj.Enabled then scanGui() end
		end
	end))

	return obj
end)()

	local card = addCard(5, "eye", "ESP Player", "Survivor & Killer", "ESPPlayer")
	local function opt(label, icn, field, colorKey)
		addCheckbox(card, label, icn,
			function() return s[field] end,
			function(v) s[field] = v; fire("ESPPlayer") end,
			colorKey and function() return esp.Palette[colorKey] end or nil,
			colorKey and function(c) esp:SetColor(colorKey, c) end or nil)
	end
	opt("Show Survivor",  "user",           "ShowPlayer", "Player")
	opt("Show Killer",    "skull",          "ShowKiller", "Killer")
	opt("Show Name",      "tag",            "ShowName")
	opt("Show Distance",  "ruler",          "ShowDist")
	opt("Show Status",    "heart-pulse",    "ShowStatus")
	opt("Show Item",      "package",        "ShowItem")
	opt("Killer Skill Cooldown", "timer",    "ShowCooldown")
	addCheckbox(card, "Killer Perks", "users",
		function() return State.ESPPlayer.MainPlayer == true end,
		function(v) State.ESPPlayer.MainPlayer = v; if State.PlayerListToggle then State.PlayerListToggle(v) end end)
	opt("Highlight ESP",  "sparkles",       "HLFill")
	opt("Outline ESP",    "square",     "HLOutline")
	opt("Hook Counter",   "link",           "HookCounter")
	opt("Killer Warning", "triangle-alert", "KillerWarn")
	addCheckbox(card, "Stun Indicator", "zap",
		function() return s.StunInd == true end,
		function(v) s.StunInd = v end)
	local ss = State.StunSound
	addCheckbox(card, "Stun Sound", "volume-2",
		function() return ss.Enabled == true end,
		function(v) ss.Enabled = v end)
	addDropdown(card, "Stun Sound Type", "music", State.StunSoundNames,
		function(v) return v end,
		function() return ss.Selected end,
		function(v) ss.Selected = v; pcall(State.StunObj.PreviewStunSound) end)
	addSlider(card, "Stun Sound Volume %", "volume-2", 10, 500,
		function() return math.clamp(math.floor(tonumber(ss.Volume) or 150), 10, 500) end,
		function(v) ss.Volume = v end)

	local hit = State.HitAreaObj
	addCheckbox(card, "Killer Hit Area", "target",
		function() return s.HitArea == true end,
		function(v) s.HitArea = v end,
		function() return hit.Settings.Color end,
		function(c) hit.Settings.Color = c end)
	addCheckbox(card, "Spectator Count", "users",
		function() return State.SpectatorCounter.Enabled end,
		function(v)
			if v then State.SpectatorCounter.Start() else State.SpectatorCounter.Stop() end
		end)
	addCheckbox(card, "Streamer Mode", "video-off",
		function() return State.StreamerMode.Enabled end,
		function(v) State.StreamerMode.SetEnabled(v) end)
end

do
	local s = State.ESPWorld
	local esp = State.WorldESPObj
	local card = addCard(6, "globe", "ESP World", "Objects on the map", "ESPWorld")
	local function opt(label, icn, field, colorKey)
		addCheckbox(card, label, icn,
			function() return s[field] end,
			function(v) s[field] = v; fire("ESPWorld") end,
			colorKey and function() return esp.Palette[colorKey] end or nil,
			colorKey and function(c) esp:SetColor(colorKey, c) end or nil)
	end
	opt("Generator",       "zap",        "Generator", "Generator")
	opt("Generator Info",  "percent",    "GeneratorName")
	opt("Pallet",          "layers",     "Pallet", "Pallet")
	opt("Window",          "app-window", "Window", "Window")
	opt("Hook",            "anchor",     "Hook", "Hook")
	opt("Gate",            "door-open",  "Gate", "Gate")
	opt("SCP",             "ghost",      "SCP", "SCP")
	opt("SCP Slow Only",   "gauge",      "SCPOnlySlow")
	opt("Bear Trap",       "bomb",       "BearTrap", "BearTrap")
	opt("Hide Trap Text",  "eye-off",    "BearTrapNoText")
	opt("Highlight ESP",   "sparkles",   "HLFill")
	opt("Outline ESP",    "square",     "HLOutline")
end

State.Utilities = {
	Enabled = false,
	AntiBlindFlashlightK = false, DashLockK = false, AimlockAttackK = false, NoSlowDown = false,
	AlwaysFastVaultS = false, SafetyFastVaultS = false, UnlimitedVaultS = false,
	AutoDodgeAbyssS = false, AbyssDodgeRange = 50, FlowstateS = false,
	SpeedBoostS = false, VaultSpeedS = false, VaultSpeed = 13,
	FastBreakPalletK = false, PalletBreakMult = 5,
	AutoStalkK = false, AutoStalkRange = 150,
	KillAllK = false, KillAllBurst = 3,
	FastJiggleS = false,
	DashRadius = 50, AimRadius = 50,
}
State.UtilityHandlers = {}
State.UtilApplied = {}
State.UtilitiesS = { Enabled = false }
State.UtilitiesK = { Enabled = false }
State.UtilGroup = {
	NoSlowDown = "UtilitiesS",
	AntiBlindFlashlightK = "UtilitiesK", DashLockK = "UtilitiesK", AimlockAttackK = "UtilitiesK",
	AlwaysFastVaultS = "UtilitiesS", SafetyFastVaultS = "UtilitiesS", FlowstateS = "UtilitiesS",
	UnlimitedVaultS = "UtilitiesS", AutoDodgeAbyssS = "UtilitiesS",
	VaultSpeedS = "UtilitiesS", SpeedBoostS = "UtilitiesS",
	FastBreakPalletK = "UtilitiesK", AutoStalkK = "UtilitiesK",
	KillAllK = "UtilitiesK",
	FastJiggleS = "UtilitiesS",
}
local fastJiggleConn, fastJiggleHum, fastJiggleAutoRot

local function fastJiggleBlocked(char)
	if KINON_Busy and (KINON_Busy.HoldingPrompt or tick() < (KINON_Busy.UntilTime or 0) or tick() < (KINON_Busy.VaultUntil or 0)) then
		return true
	end
	-- auto parry baru terpicu: Fast Jiggle berhenti sebentar supaya arah parry tidak terganggu
	if os.clock() < (State.FastJiggleSuspendUntil or 0) then return true end
	if KINON_ActionBusy and KINON_ActionBusy(char) then return true end
	local ci = char:FindFirstChild("CheckInterractable")
	if ci then
		for _, name in ipairs({ "isVaulting", "isRepairing", "isUnhooking", "isHooking", "isSliding", "isOpening", "isOpeningGate", "isBreaking" }) do
			if ci:GetAttribute(name) == true then return true end
		end
	end
	for _, name in ipairs({ "Knocked", "IsKnocked", "Downed", "IsDowned", "IsHooked", "Hooked", "IsCarried", "IsCarrying", "Carried", "IsDead", "isVaulting", "IsStunned" }) do
		if char:GetAttribute(name) == true then return true end
	end
	return false
end
State.UtilityHandlers.FastJiggleS = function(on)
	if fastJiggleConn then fastJiggleConn:Disconnect(); fastJiggleConn = nil end
	if fastJiggleHum and fastJiggleHum.Parent and fastJiggleAutoRot ~= nil then
		pcall(function() fastJiggleHum.AutoRotate = fastJiggleAutoRot end)
	end
	fastJiggleHum, fastJiggleAutoRot = nil, nil
	if not on then return end
	fastJiggleConn = track(RunService.Heartbeat:Connect(function()
		if unloaded then return end
		local char = LP.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum or hum.Health <= 0 or hum.PlatformStand then return end
		if State.Moonwalk and State.Moonwalk.Enabled then
			-- Moonwalk memegang rotasi karakter; Fast Jiggle tidak boleh ikut campur
			if fastJiggleHum and fastJiggleHum.Parent then fastJiggleAutoRot = nil end
			fastJiggleHum = nil
			return
		end
		if fastJiggleBlocked(char) then
			if fastJiggleHum and fastJiggleHum.Parent and fastJiggleAutoRot ~= nil then
				pcall(function() fastJiggleHum.AutoRotate = fastJiggleAutoRot end)
			end
			return
		end
		if fastJiggleHum ~= hum then
			if fastJiggleHum and fastJiggleHum.Parent and fastJiggleAutoRot ~= nil then
				pcall(function() fastJiggleHum.AutoRotate = fastJiggleAutoRot end)
			end
			fastJiggleHum, fastJiggleAutoRot = hum, hum.AutoRotate
		end
		hum.AutoRotate = false
		local moveDir = hum.MoveDirection
		local flatDir = Vector3.new(moveDir.X, 0, moveDir.Z)
		if flatDir.Magnitude > 0.05 then
			local pos = hrp.Position
			hrp.CFrame = CFrame.new(pos, pos + flatDir.Unit)
		end
	end))
end

local function currentRole()
	local team = LP.Team and string.lower(LP.Team.Name) or ""
	local char = LP.Character
	if team:find("killer", 1, true) or (char and char:GetAttribute("MorphedKiller")) then return "killer" end
	if team:find("survivor", 1, true) then return "survivor" end
	return "none"
end
State.CurrentRole = currentRole

local function applyUtilities()
	local u = State.Utilities
	local role = currentRole()
	for key, handler in pairs(State.UtilityHandlers) do
		local groupName = State.UtilGroup[key] or "Utilities"
		local g = State[groupName]
		local want = (key == "SpeedBoostS") and (u[key] == true) or (g.Enabled == true and u[key] == true)
		if want and groupName == "UtilitiesK" and role ~= "killer" then want = false end
		if want and groupName == "UtilitiesS" and role ~= "survivor" then want = false end
		if (State.UtilApplied[key] or false) ~= want then
			State.UtilApplied[key] = want
			pcall(handler, want)
		end
	end
end
Hooks.Utilities = applyUtilities
Hooks.UtilitiesS = applyUtilities
Hooks.UtilitiesK = applyUtilities
task.spawn(function()
	while not unloaded do
		task.wait(1.5)
		pcall(applyUtilities)
	end
end)


-- Recovery guard for intermittent local movement locks. Intentional Desync is respected.
do
	local recoveryConn
	local trackedCharacter
	local lastGoodWalkSpeed = 16
	local anchoredSince, zeroSpeedSince = nil, nil
	local lastControlRecovery = 0
	local LOCK_ATTRIBUTES = {
		"Knocked", "IsKnocked", "Downed", "IsDowned", "IsHooked", "Hooked",
		"IsCarried", "IsCarrying", "Carried", "Trapped", "InTrap", "Pinned",
		"Grabbed", "IsDead", "Dead", "Stunned", "IsStunned", "MovementLocked",
		"Repairing", "Interacting", "UsingGenerator", "InGenerator", "Busy",
		"ActionLocked", "IsVaulting", "IsSliding", "IsUnhooking", "IsHooking",
		"IsBreaking", "IsOpening", "IsOpeningGate",
		-- Immobile dari game harus dihormati: kalau dipaksa buka, client bisa jalan di tempat sementara server masih menahan
		"Immobile", "immobile", "IsImmobile"
	}

	local function hasActionLock(character)
		if not character then return true end
		for _, attribute in ipairs(LOCK_ATTRIBUTES) do
			if character:GetAttribute(attribute) == true or LP:GetAttribute(attribute) == true then
				return true
			end
		end
		local actionNode = character:FindFirstChild("CheckInterractable")
		if actionNode then
			for _, attribute in ipairs({ "isVaulting", "isRepairing", "isUnhooking", "isHooking",
				"isSliding", "isOpening", "isOpeningGate", "isBreaking", "isInteracting" }) do
				if actionNode:GetAttribute(attribute) == true then return true end
			end
		end
		return false
	end

	recoveryConn = RunService.Heartbeat:Connect(function()
		if unloaded then
			if recoveryConn then recoveryConn:Disconnect(); recoveryConn = nil end
			return
		end
		local character = LP.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if character ~= trackedCharacter then
			trackedCharacter = character
			lastGoodWalkSpeed = humanoid and math.max(1, tonumber(humanoid.WalkSpeed) or 16) or 16
			anchoredSince, zeroSpeedSince = nil, nil
		end
		if not character or not root or not humanoid or humanoid.Health <= 0 then
			anchoredSince, zeroSpeedSince = nil, nil
			return
		end

		local restricted = hasActionLock(character)
		local movingInput = humanoid.MoveDirection.Magnitude > 0.08
		if restricted or not movingInput then
			anchoredSince, zeroSpeedSince = nil, nil
			if not restricted and humanoid.WalkSpeed > 1 then lastGoodWalkSpeed = humanoid.WalkSpeed end
			return
		end

		local now = os.clock()
		local recovered = false
		if humanoid.WalkSpeed > 1 then lastGoodWalkSpeed = humanoid.WalkSpeed end
		local desyncActive = State.Desync and State.Desync.Enabled == true
		if root.Anchored and not desyncActive then
			anchoredSince = anchoredSince or now
			if now - anchoredSince >= 0.65 then
				pcall(function() root.Anchored = false end)
				anchoredSince = nil
				recovered = true
			end
		else
			anchoredSince = nil
		end

		if humanoid.PlatformStand then
			pcall(function() humanoid.PlatformStand = false end)
			recovered = true
		end
		local moonwalkActive = State.Moonwalk and State.Moonwalk.Enabled == true
		local jiggleActive = State.Utilities and State.Utilities.FastJiggleS == true
		if not moonwalkActive and not jiggleActive and humanoid.AutoRotate == false then
			pcall(function() humanoid.AutoRotate = true end)
			recovered = true
		end

		if humanoid.WalkSpeed <= 0.1 then
			zeroSpeedSince = zeroSpeedSince or now
			if now - zeroSpeedSince >= 1.25 then
				pcall(function() humanoid.WalkSpeed = math.max(1, lastGoodWalkSpeed or 16) end)
				zeroSpeedSince = nil
				recovered = true
			end
		else
			zeroSpeedSince = nil
		end

		if recovered and now - lastControlRecovery >= 1 then
			lastControlRecovery = now
			pcall(function()
				local scripts = LP:FindFirstChildOfClass("PlayerScripts")
				local module = scripts and scripts:FindFirstChild("PlayerModule")
				if module then
					local controls = require(module):GetControls()
					if controls and type(controls.Enable) == "function" then controls:Enable() end
				end
			end)
		end
	end)
end

do
	local Lighting = game:GetService("Lighting")
	local RunService = game:GetService("RunService")
	local ENV = getgenv and getgenv() or _G
	ENV.VD = ENV.VD or {}
	State.AntiBlindOn = false
	local hb
	local saved = {}

	State.IsKillerNow = function()
		local char = LP.Character
		if not char then return false end
		if LP.Team and string.find(string.lower(LP.Team.Name), "killer", 1, true) then return true end
		if char:GetAttribute("MorphedKiller") then return true end
		return false
	end

	local rememberedSet = setmetatable({}, { __mode = "k" })
	local function remember(inst, prop)
		local per = rememberedSet[inst]
		if not per then per = {}; rememberedSet[inst] = per end
		if per[prop] then return end
		per[prop] = true
		saved[#saved + 1] = { inst, prop, inst[prop] }
	end

	local function clearVisuals()
		if not State.AntiBlindOn or not State.IsKillerNow() then return end
		for _, child in ipairs(Lighting:GetChildren()) do
			if child:IsA("BlurEffect") then
				if child.Enabled or child.Size ~= 0 then
					remember(child, "Enabled"); remember(child, "Size")
					child.Size = 0
					child.Enabled = false
				end
			elseif child:IsA("ColorCorrectionEffect") then
				if child.Enabled and (child.Brightness < -0.2 or child.Contrast > 0.5) then
					remember(child, "Enabled")
					child.Enabled = false
				end
			end
		end
		local pg = LP:FindFirstChild("PlayerGui")
		if pg then
			for _, gui in ipairs(pg:GetChildren()) do
				if gui:IsA("ScreenGui") and gui.Enabled then
					local n = string.lower(gui.Name)
					if n:find("blind", 1, true) then
						remember(gui, "Enabled")
						gui.Enabled = false
					end
				end
			end
		end
	end

	State.UtilityHandlers.AntiBlindFlashlightK = function(on)
		State.AntiBlindOn = on == true
		ENV.VD.KILLER_AntiBlind = State.AntiBlindOn
		if hb then hb:Disconnect(); hb = nil end
		if State.AntiBlindOn then
			hb = RunService.Heartbeat:Connect(clearVisuals)
		else
			for i = #saved, 1, -1 do
				local e = saved[i]
				pcall(function() e[1][e[2]] = e[3] end)
			end
			saved = {}
			rememberedSet = setmetatable({}, { __mode = "k" })
		end
	end
end
do
	local ENV = getgenv and getgenv() or _G
	ENV.VD = ENV.VD or {}
	ENV.VD.NoFallDamage = false
	local function sync()
		ENV.VD.NoFallDamage = (State.NoSlow.K or State.NoSlow.S) and true or false
	end
	State.UtilityHandlers.NoSlowDown = function(on)
		State.NoSlow.K = on == true
		State.NoSlow.S = on == true
		sync()
	end
end


do
	local movementConn
	local trackedHumanoid
	local trackedBaseWalkSpeed
	local lastAppliedWalkSpeed

	local function restoreSpeed()
		if trackedHumanoid and trackedHumanoid.Parent and trackedBaseWalkSpeed ~= nil
			and lastAppliedWalkSpeed ~= nil then
			pcall(function()
				if math.abs(trackedHumanoid.WalkSpeed - lastAppliedWalkSpeed) <= 0.05 then
					trackedHumanoid.WalkSpeed = trackedBaseWalkSpeed
				end
			end)
		end
		trackedHumanoid, trackedBaseWalkSpeed, lastAppliedWalkSpeed = nil, nil, nil
	end

	State.UtilityHandlers.SpeedBoostS = function(on)
		if movementConn then movementConn:Disconnect(); movementConn = nil end
		if not on then
			restoreSpeed()
			return
		end

		movementConn = RunService.Heartbeat:Connect(function()
			if unloaded or currentRole() ~= "survivor" then
				if movementConn then movementConn:Disconnect(); movementConn = nil end
				restoreSpeed()
				return
			end

			local character = LP.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 then
				restoreSpeed()
				return
			end

			if trackedHumanoid ~= humanoid then
				restoreSpeed()
				trackedHumanoid = humanoid
				trackedBaseWalkSpeed = math.max(0, tonumber(humanoid.WalkSpeed) or 16)
				lastAppliedWalkSpeed = nil
			end

			local currentSpeed = math.max(0, tonumber(humanoid.WalkSpeed) or 0)
			-- Match Nyawit's model: treat non-boost changes as the new base WalkSpeed.
			if lastAppliedWalkSpeed == nil or math.abs(currentSpeed - lastAppliedWalkSpeed) > 0.05 then
				trackedBaseWalkSpeed = currentSpeed
			end

			if trackedBaseWalkSpeed and trackedBaseWalkSpeed > 0 then
				local boosted = trackedBaseWalkSpeed * 1.02
				lastAppliedWalkSpeed = boosted
				if math.abs(currentSpeed - boosted) > 0.005 then
					humanoid.WalkSpeed = boosted
				end
			end
		end)
	end
end

do

	local CollectionService = game:GetService("CollectionService")
	local V = { Fast = false, Safety = false, Unlimited = false }

	local MIN_DISTANCE = 1
	local MIN_RUN_SPEED = 6
	local MIN_FACING = 0.35
	local WINDOW_RANGE = 14

	local BLOCK_WORDS = { "block", "limit", "max", "cooldown", "occup", "exhaust", "used", "disabled" }

	local windows, windowsAt, windowsBusy = {}, 0, false
	local function refreshWindows(force)
		if windowsBusy then return end
		if not force and os.clock() - windowsAt < 15 then return end
		windowsBusy = true
		windowsAt = os.clock()
		task.spawn(function()
			local found = {}
			pcall(function()
				for _, d in ipairs(workspace:GetDescendants()) do
					if d:IsA("Model") and string.lower(d.Name) == "window" then
						found[#found + 1] = d
					end
				end
			end)
			windows = found
			windowsBusy = false
		end)
	end

	local function asWindow(v)
		if typeof(v) ~= "Instance" then return nil end
		local m = v
		while m and m ~= workspace do
			if m:IsA("Model") and string.lower(m.Name) == "window" then return m end
			m = m.Parent
		end
		return nil
	end

	local function windowFromArgs(self, ...)
		local found
		local args = table.pack(...)
		pcall(function()
			for i = 1, args.n do
				found = asWindow(args[i])
				if found then return end
			end
			if type(self) == "table" then
				for _, value in pairs(self) do
					found = asWindow(value)
					if found then return end
				end
			end
		end)
		return found
	end

	local function nearestWindow(pos)
		refreshWindows(false)
		local best, bestDist = nil, WINDOW_RANGE
		for _, w in ipairs(windows) do
			if w.Parent then
				local ok, pivot = pcall(w.GetPivot, w)
				if ok then
					local d = (pivot.Position - pos).Magnitude
					if d <= bestDist then best, bestDist = w, d end
				end
			end
		end
		return best
	end

	local function windowGap(win, pos)
		local ok, cf, size = pcall(win.GetBoundingBox, win)
		if not ok or not cf then return nil end
		local lp = cf:PointToObjectSpace(pos)
		local hx, hz = size.X / 2, size.Z / 2
		local nx, nz = math.clamp(lp.X, -hx, hx), math.clamp(lp.Z, -hz, hz)
		local dx, dz = lp.X - nx, lp.Z - nz
		local gap = math.sqrt(dx * dx + dz * dz)
		local nearest = cf:PointToWorldSpace(Vector3.new(nx, lp.Y, nz))
		local dir = Vector3.new(nearest.X - pos.X, 0, nearest.Z - pos.Z)
		if dir.Magnitude < 1e-3 then return gap, nil end
		return gap, dir.Unit
	end

	local function safetyPasses(self, ...)
		local char = LP.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then return false end
		local vel = root.AssemblyLinearVelocity
		local flat = Vector3.new(vel.X, 0, vel.Z)
		local hum = char:FindFirstChildOfClass("Humanoid")
		local moveDir = hum and Vector3.new(hum.MoveDirection.X, 0, hum.MoveDirection.Z) or Vector3.zero

		local minSpeed = moveDir.Magnitude > 0.1 and MIN_RUN_SPEED * 0.6 or MIN_RUN_SPEED
		if flat.Magnitude < minSpeed then return false end

		local win = windowFromArgs(self, ...)
		if win then
			local ok, pivot = pcall(win.GetPivot, win)
			if not ok or (pivot.Position - root.Position).Magnitude > WINDOW_RANGE * 2 then win = nil end
		end
		win = win or nearestWindow(root.Position)
		if not win then return true end

		local gap, dir = windowGap(win, root.Position)
		if not gap then return true end
		if gap < MIN_DISTANCE then return false end
		if not dir then return false end

		if flat.Unit:Dot(dir) >= MIN_FACING then return true end
		if moveDir.Magnitude > 0.1 and moveDir.Unit:Dot(dir) >= MIN_FACING then return true end
		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		if look.Magnitude > 0.1 and look.Unit:Dot(dir) >= MIN_FACING then return true end
		return false
	end

	local function fastAllowed(self, ...)
		if unloaded or not V.Fast then return false end
		if not V.Safety then return true end
		local ok, pass = pcall(safetyPasses, self, ...)
		return ok and pass == true
	end

	local function isBlockedReason(reason)
		if type(reason) ~= "string" then return false end
		local text = string.lower(reason)
		for _, word in ipairs(BLOCK_WORDS) do
			if text:find(word, 1, true) then return true end
		end
		return false
	end

	local function InstallHooks()
		local rs = game:GetService("ReplicatedStorage")
		local dynRequire = rawget(_G, "require") or require

		pcall(function()
			local module = dynRequire(rs:WaitForChild("Modules"):WaitForChild("Survivors"):WaitForChild("SurvivorVault"))
			if module and type(module.evaluate) == "function" and not module._VDFastVaultHooked then
				module._VDOriginalEvaluate = module.evaluate
				module.evaluate = function(self, ...)
					local okCall, ok, reason, speed = pcall(module._VDOriginalEvaluate, self, ...)
					if not okCall then
						if fastAllowed(self, ...) then return true, "ready", 5 end
						error(ok, 0)
					end
					if fastAllowed(self, ...) then return true, "ready", 5 end
					return ok, reason, speed
				end
				module._VDFastVaultHooked = true
			end
		end)

		pcall(function()
			local module = dynRequire(rs:WaitForChild("Modules"):WaitForChild("Survivors"):WaitForChild("SurvivorAnimationsController"))
			if module and type(module._validateFastVault) == "function" and not module._VDFastVaultHooked then
				module._VDOriginalValidateFastVault = module._validateFastVault
				module._validateFastVault = function(self, ...)
					if fastAllowed(self, ...) then return true, "ready", 5 end
					return module._VDOriginalValidateFastVault(self, ...)
				end
				module._VDFastVaultHooked = true
			end
		end)
	end

	local charConn
	local function anyEnabled() return V.Fast end
	local function runInstall()
		if V.Safety then refreshWindows(true) end
		task.spawn(function()
			for _ = 1, 20 do
				if unloaded or not anyEnabled() then break end
				InstallHooks()
				task.wait(0.25)
			end
		end)
	end
	local function syncHooks()
		if charConn then charConn:Disconnect(); charConn = nil end
		if anyEnabled() then
			runInstall()
			charConn = LP.CharacterAdded:Connect(runInstall)
		end
	end

	State.UtilityHandlers.AlwaysFastVaultS = function(state)
		V.Fast = state and true or false
		syncHooks()
	end
	State.UtilityHandlers.SafetyFastVaultS = function(state)
		V.Safety = state and true or false
		if V.Safety then refreshWindows(true) end
	end

	local UnlimitedVaultEnabled = false
	local UnlimitedVaultConn = nil

	local function EnableUnlimitedVault()
		if UnlimitedVaultEnabled then return end
		UnlimitedVaultEnabled = true
		V.Unlimited = true
		if UnlimitedVaultConn then UnlimitedVaultConn:Disconnect() end

		for _, v in ipairs(CollectionService:GetTagged("Blocked")) do
			CollectionService:RemoveTag(v, "Blocked")
		end
		UnlimitedVaultConn = CollectionService:GetInstanceAddedSignal("Blocked"):Connect(function(instance)
			CollectionService:RemoveTag(instance, "Blocked")
		end)
	end

	local function DisableUnlimitedVault()
		UnlimitedVaultEnabled = false
		V.Unlimited = false
		if UnlimitedVaultConn then
			UnlimitedVaultConn:Disconnect()
			UnlimitedVaultConn = nil
		end
	end

	State.UtilityHandlers.UnlimitedVaultS = function(state)
		if state then EnableUnlimitedVault() else DisableUnlimitedVault() end
	end

	State.VaultHook = { V = V, safetyPasses = safetyPasses, isBlockedReason = isBlockedReason, InstallHooks = InstallHooks }
end

do
	local U = State.Utilities
	local vaultConn, flowConn

	State.UtilityHandlers.VaultSpeedS = function(state)
		if vaultConn then vaultConn:Disconnect(); vaultConn = nil end
		if state then
			vaultConn = RunService.Heartbeat:Connect(function()
				local char = LP.Character
				if char then
					pcall(function() char:SetAttribute("vaultspeed", (tonumber(U.VaultSpeed) or 13) / 10) end)
				end
			end)
		else
			local char = LP.Character
			if char then pcall(function() char:SetAttribute("vaultspeed", 1) end) end
		end
	end

end
do

	local U = State.Utilities

	local flowConns = {}
	local function flowClear()
		for _, c in ipairs(flowConns) do pcall(function() c:Disconnect() end) end
		table.clear(flowConns)
	end
	local function flowHook(char)
		if not char then return end
		pcall(function() if char:GetAttribute("Flowstate") ~= true then char:SetAttribute("Flowstate", true) end end)
		table.insert(flowConns, char:GetAttributeChangedSignal("Flowstate"):Connect(function()
			if char:GetAttribute("Flowstate") ~= true then
				task.defer(function()
					if char and char.Parent and not unloaded and #flowConns > 0 then
						pcall(function() char:SetAttribute("Flowstate", true) end)
					end
				end)
			end
		end))
	end
	State.UtilityHandlers.FlowstateS = function(on)
		flowClear()
		if on then
			flowHook(LP.Character)
			table.insert(flowConns, LP.CharacterAdded:Connect(function(char)
				task.wait(1)
				flowHook(char)
			end))
		else
			local char = LP.Character
			if char then pcall(function() char:SetAttribute("Flowstate", false) end) end
		end
	end
end
do
	local U = State.Utilities
	local DASH_ANIM = "rbxassetid://98163597193511"
	local flags = { dash = false, aim = false }
	local conn, charConn, animConn, guiConn
	local dashActive = false
	local attackInput, attackAt, tapUntil = nil, 0, 0
	local animAimUntil = 0
	local ABYS_SLASH_ID = "100014992013740"
	local abysCache, abysCacheAt = false, 0
	local dashTarget, aimTarget
	local guiHooked = false

	local function isSurvivor(p)
		local t = p and p.Team and p.Team.Name
		return t ~= nil and string.find(string.lower(t), "survivor", 1, true) ~= nil
	end

	local function myRoot()
		local c = LP.Character
		return c and c:FindFirstChild("HumanoidRootPart")
	end

	local function hooked(ch)
		return ch:GetAttribute("IsHooked") == true or ch:GetAttribute("State") == "Hooked"
	end

	local function closestWithin(radius)
		local root = myRoot()
		if not root then return nil end
		local best, bestDist = nil, radius
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LP and isSurvivor(plr) and plr.Character then
				local hum = plr.Character:FindFirstChildOfClass("Humanoid")
				local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
				if hum and hrp and hum.Health > 30 and not hooked(plr.Character)
					and plr.Character:GetAttribute("IsCarried") ~= true and plr.Character:GetAttribute("Knocked") ~= true then
					local d = (hrp.Position - root.Position).Magnitude
					if d <= bestDist then best, bestDist = hrp, d end
				end
			end
		end
		return best
	end

	local function targetValid(part, radius)
		if not part or not part.Parent then return false end
		local ch = part.Parent
		local hum = ch:FindFirstChildOfClass("Humanoid")
		local root = myRoot()
		if not hum or not root or hum.Health <= 30 or hooked(ch) then return false end
		if ch:GetAttribute("IsCarried") == true or ch:GetAttribute("Knocked") == true then return false end
		return (part.Position - root.Position).Magnitude <= radius
	end

	local function isBreaking(inst)
		if not inst then return false end
		local ok, attrs = pcall(function() return inst:GetAttributes() end)
		if not ok or type(attrs) ~= "table" then return false end
		for k, v in pairs(attrs) do
			local n = string.lower(tostring(k))
			if (n == "isbreak" or n == "isbreaking") and v then return true end
		end
		return false
	end

	local ACTION_ATTR = { "vault", "mantle", "window", "pallet", "break", "kick", "hook", "carry", "pickup", "grab",
		"drop", "generator", "damage", "sabotage", "interact", "stun", "wipe", "slide", "busy" }
	local function killerBusyAttr(char)
		local okA, attrs = pcall(function() return char:GetAttributes() end)
		if not okA or type(attrs) ~= "table" then return false end
		for name, value in pairs(attrs) do
			local active = value == true or (type(value) == "string" and value ~= "" and value ~= "None" and value ~= "none")
			if active then
				local n = string.lower(tostring(name))
				if not (n:find("^can") or n:find("^has") or n:find("^allow") or n:find("^is.*able$")) then
					for _, w in ipairs(ACTION_ATTR) do
						if n:find(w, 1, true) then return true end
					end
				end
			end
		end
		return false
	end

	local function lockBlocked(cam)
		if cam.CameraType ~= Enum.CameraType.Custom then return true end
		local mc = LP.Character
		local root = mc and mc:FindFirstChild("HumanoidRootPart")
		local hum = mc and mc:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health <= 0 then return true end
		if mc:GetAttribute("IsCarrying") == true or mc:GetAttribute("Carrying") == true then return true end
		if isBreaking(mc) or isBreaking(LP) then return true end
		if killerBusyAttr(mc) then return true end
		for _, plr in ipairs(Players:GetPlayers()) do
			local ch = plr ~= LP and plr.Character
			if ch and ch:GetAttribute("IsCarried") == true then
				local hrp = ch:FindFirstChild("HumanoidRootPart")
				if hrp and (hrp.Position - root.Position).Magnitude <= 25 then return true end
			end
		end
		return false
	end

	local function isAbysswalker()
		local now = os.clock()
		if now - abysCacheAt < 0.5 then return abysCache end
		abysCacheAt = now
		local function chk(v)
			return v ~= nil and string.find(string.lower(tostring(v)), "abyss", 1, true) ~= nil
		end
		local res = false
		local c = LP.Character
		if chk(LP:GetAttribute("SelectedKiller")) or (c and (chk(c:GetAttribute("SelectedKiller")) or chk(c.Name))) then
			res = true
		else
			local sv = LP:FindFirstChild("SelectedKiller")
			if sv then pcall(function() res = chk(sv.Value) end) end
		end
		abysCache = res
		return res
	end

	local function isAimAttackAnim(id)
		if id == ABYS_SLASH_ID then return true end
		if not isAbysswalker() then return false end
		local ids = _G.KinonKillerAttackIds
		local opt = _G.KinonOptionalAttackAnims
		if ids and ids[id] then return true end
		if opt and opt[id] then return true end
		return false
	end

	local function hookDashChar(char)
		task.spawn(function()
			local hum = char:WaitForChild("Humanoid", 5)
			local animator = hum and hum:WaitForChild("Animator", 5)
			if not animator or unloaded then return end
			if animConn then animConn:Disconnect() end
			animConn = animator.AnimationPlayed:Connect(function(track)
				local id = track.Animation and track.Animation.AnimationId
				if id == DASH_ANIM and flags.dash then
					dashActive = true
					track.Stopped:Connect(function() dashActive = false end)
					task.delay(1.5, function() dashActive = false end)
				end
				if flags.aim and id and State.IsKillerNow() then
					local num = tostring(id):match("%d+")
					if num and isAimAttackAnim(num) then
						local len = 0
						pcall(function() len = track.Length or 0 end)
						local dur = math.clamp(len > 0 and len * 0.7 or 0.7, 0.35, 1.1)
						local untilAt = os.clock() + dur
						animAimUntil = untilAt
						track.Stopped:Connect(function()
							if animAimUntil == untilAt then animAimUntil = os.clock() + 0.05 end
						end)
					end
				end
			end)
		end)
	end

	local function hookAttackButton(obj)
		if not obj:IsA("GuiButton") then return end
		if obj:IsDescendantOf(Gui) then return end
		if obj:FindFirstAncestor("Survivor-mob") or obj:FindFirstAncestor("Survivor") then return end
		local n = string.lower(obj.Name)
		if string.find(n, "attack", 1, true) or string.find(n, "hit", 1, true)
			or string.find(n, "slash", 1, true) or string.find(n, "swing", 1, true) then
			obj.InputBegan:Connect(function(input)
				if not State.IsKillerNow() then return end
				if input.UserInputType == Enum.UserInputType.Touch
					or input.UserInputType == Enum.UserInputType.MouseButton1 then
					attackInput, attackAt = input, os.clock()
				end
			end)
			obj.TouchTap:Connect(function() if State.IsKillerNow() then tapUntil = os.clock() + 0.25 end end)
		end
	end

	local function attackHeld()
		if attackInput then
			local st = attackInput.UserInputState
			if st == Enum.UserInputState.End or st == Enum.UserInputState.Cancel or os.clock() - attackAt > 0.9 then
				attackInput = nil
			else
				return true
			end
		end
		return os.clock() < tapUntil
	end

	local function step()
		if unloaded then return end
		local cam = workspace.CurrentCamera
		if not cam then return end
		local blocked = lockBlocked(cam)
		if flags.dash and dashActive and not blocked and State.IsKillerNow() then
			local radius = tonumber(U.DashRadius) or 50
			if not targetValid(dashTarget, radius * 1.3) then dashTarget = closestWithin(radius) end
			if dashTarget then cam.CFrame = CFrame.new(cam.CFrame.Position, dashTarget.Position) end
		else
			dashTarget = nil
		end
		local mc = LP.Character
		if mc and (mc:GetAttribute("spearmode") == true or mc:GetAttribute("VeilSpearEquipped") == true) then
			U.SpearUntil = os.clock() + 0.4
		end
		local spearBlock = os.clock() < (U.SpearUntil or 0)
		local aimTrig = os.clock() < animAimUntil
		if not aimTrig and not isAbysswalker() then aimTrig = attackHeld() end
		if flags.aim and not spearBlock and not blocked and State.IsKillerNow() and aimTrig then
			local radius = tonumber(U.AimRadius) or 50
			if not targetValid(aimTarget, radius * 1.3) then aimTarget = closestWithin(radius) end
			if aimTarget then cam.CFrame = CFrame.new(cam.CFrame.Position, aimTarget.Position) end
		else
			aimTarget = nil
		end
	end

	local function sync()
		local need = flags.dash or flags.aim
		if need and not conn then
			conn = RunService.RenderStepped:Connect(function() pcall(step) end)
			if LP.Character then hookDashChar(LP.Character) end
			charConn = LP.CharacterAdded:Connect(hookDashChar)
			if not guiHooked then
				guiHooked = true
				task.spawn(function()
					local pg = LP:WaitForChild("PlayerGui", 10)
					if not pg then return end
					for _, d in ipairs(pg:GetDescendants()) do pcall(hookAttackButton, d) end
					guiConn = pg.DescendantAdded:Connect(function(d) pcall(hookAttackButton, d) end)
				end)
			end
		elseif not need and conn then
			conn:Disconnect(); conn = nil
			if charConn then charConn:Disconnect(); charConn = nil end
			if animConn then animConn:Disconnect(); animConn = nil end
			if guiConn then guiConn:Disconnect(); guiConn = nil end
			guiHooked = false
			dashActive, dashTarget, aimTarget = false, nil, nil
		end
	end

	do

		local breakConn
		local origAttrs = {}
		local BREAK_ATTRS = { "breakspeed", "PalletBreakSpeed", "InteractSpeed", "ActionSpeed" }
		local PALLET_WORDS = { "pallet", "break", "kick" }
		local OTHER_WORDS = { "heal", "repair", "generator", "gen", "damage", "vault", "window", "unhook", "hook", "gate", "carry", "pickup", "grab", "sabotage", "stalk" }
		local genSet, palletSet = {}, {}
		local cacheConns = {}
		local cacheBuilt = false

		local function classifyInstance(d)
			if d:IsA("Model") and string.lower(d.Name) == "generator" then
				genSet[d] = true
			elseif (d.Name == "Pallet" or d.Name == "Palletwrong") and (d:IsA("Model") or d:IsA("BasePart")) then
				palletSet[d] = true
			end
		end

		local function buildCache()
			if cacheBuilt then return end
			cacheBuilt = true
			table.insert(cacheConns, workspace.DescendantAdded:Connect(function(d) pcall(classifyInstance, d) end))
			table.insert(cacheConns, workspace.DescendantRemoving:Connect(function(d)
				genSet[d] = nil
				palletSet[d] = nil
			end))
			task.spawn(function()
				local list = workspace:GetDescendants()
				for i = 1, #list do
					if not cacheBuilt then return end
					pcall(classifyInstance, list[i])
					if i % 2500 == 0 then task.wait() end
				end
			end)
		end

		local function dropCache()
			for _, c in ipairs(cacheConns) do pcall(function() c:Disconnect() end) end
			table.clear(cacheConns)
			table.clear(genSet)
			table.clear(palletSet)
			cacheBuilt = false
		end

		local function nearSet(set, char, range)
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not root then return false end
			for inst in pairs(set) do
				if inst.Parent then
					local ok, pos = pcall(function() return inst:GetPivot().Position end)
					if ok and pos and (pos - root.Position).Magnitude <= range then return true end
				end
			end
			return false
		end

		local function nearGenerator(char) return nearSet(genSet, char, 9) end
		local function nearPallet(char) return nearSet(palletSet, char, 10) end
		local lastDbg
		local function dbg(...)
			local msg = table.concat({ ... }, " ")
			if msg == lastDbg then return end
			lastDbg = msg
		end

		local function isPalletAction(actionStr)
			if not actionStr or actionStr == "" then return false end
			local lower = string.lower(tostring(actionStr))
			for _, w in ipairs(PALLET_WORDS) do
				if lower:find(w, 1, true) then return true end
			end
			return false
		end

		local function hasPalletAnim(animator)
			if not animator then return false end
			local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
			if not ok or not tracks then return false end
			for _, track in ipairs(tracks) do
				if track.Animation then
					local n = string.lower(track.Animation.Name or "")
					for _, w in ipairs(PALLET_WORDS) do
						if n:find(w, 1, true) then return true end
					end
				end
			end
			return false
		end

		local function restoreAttrs()
			if next(origAttrs) == nil then return end
			local char = LP.Character
			if char then
				for _, name in ipairs(BREAK_ATTRS) do
					if origAttrs[name] ~= nil then
						local v = origAttrs[name]
						pcall(function() char:SetAttribute(name, v ~= false and v or nil) end)
					end
				end
			end
			table.clear(origAttrs)
		end

		State.UtilityHandlers.FastBreakPalletK = function(on)
			if breakConn then breakConn:Disconnect(); breakConn = nil end
			if not on then
				restoreAttrs()
				dropCache()
				return
			end
			buildCache()
			breakConn = RunService.Heartbeat:Connect(function()
				local char = LP.Character
				if not char then return end

				local teamName = LP.Team and string.lower(LP.Team.Name) or ""
				local isKiller = (char:GetAttribute("IsKiller") == true or teamName:find("killer", 1, true) ~= nil)
					and not teamName:find("survivor", 1, true)
				if not isKiller then
					if next(origAttrs) ~= nil then table.clear(origAttrs) end
					return
				end

				local ci = char:FindFirstChild("CheckInterractable")
				local action = ci and (ci:GetAttribute("action") or ci:GetAttribute("Action"))
				local actionLower = action and string.lower(tostring(action)) or ""
				local actionIsPallet = isPalletAction(action)
				if actionIsPallet then
					for _, w in ipairs(OTHER_WORDS) do
						if actionLower:find(w, 1, true) then actionIsPallet = false; break end
					end
				end

				local hum = char:FindFirstChildOfClass("Humanoid")
				local animator = hum and hum:FindFirstChildOfClass("Animator")
				local animIsPallet = hasPalletAnim(animator)

				local otherAction = false
				if actionLower ~= "" and not actionIsPallet then
					for _, w in ipairs(OTHER_WORDS) do
						if actionLower:find(w, 1, true) then otherAction = true; break end
					end
				end
				if otherAction then
					dbg("skip: action =", actionLower)
					restoreAttrs()
					return
				end

				local shouldBoost = actionIsPallet or animIsPallet
				if not shouldBoost then
					local isImmobile = char:GetAttribute("Immobile") or char:GetAttribute("immobile")
					if isImmobile and (animIsPallet or nearPallet(char)) then
						shouldBoost = true
					end
				end
				if shouldBoost and (not nearPallet(char) or (nearGenerator(char) and not animIsPallet and not actionIsPallet)) then
					shouldBoost = false
				end

				if not shouldBoost then
					dbg("idle | action =", actionLower)
					restoreAttrs()
					return
				end

				dbg("BOOST | action =", actionLower, "| anim =", tostring(animIsPallet), "| immobile =", tostring(char:GetAttribute("Immobile") or char:GetAttribute("immobile") or false))
				local mult = math.clamp(tonumber(U.PalletBreakMult) or 5, 1, 20)
				pcall(function()
					for _, name in ipairs(BREAK_ATTRS) do
						if origAttrs[name] == nil then
							local cur = char:GetAttribute(name)
							origAttrs[name] = cur == nil and false or cur
						end
						char:SetAttribute(name, mult)
					end
				end)

				if animator then
					for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
						if track.Animation then
							local n = string.lower(track.Animation.Name or "")
							for _, w in ipairs(PALLET_WORDS) do
								if n:find(w, 1, true) then track:AdjustSpeed(mult); break end
							end
						end
					end
				end
			end)
		end
	end

	State.UtilityHandlers.DashLockK = function(on)
		flags.dash = on == true
		if not flags.dash then dashActive = false end
		sync()
	end
	State.UtilityHandlers.AimlockAttackK = function(on)
		flags.aim = on == true
		if not flags.aim then aimTarget, attackInput, tapUntil, animAimUntil = nil, nil, 0, 0 end
		sync()
	end
end

do
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local ABYSS_ANIMATION_ID = "100014992013740"
	local CROUCH_HOLD = 1.2

	local conns = {}
	local watchedChars = setmetatable({}, { __mode = "k" })
	local watchedAnimators = setmetatable({}, { __mode = "k" })
	local running = false
	local busy = false
	local generation = 0

	local function setCrouchServer(v)
		pcall(function()
			ReplicatedStorage.Remotes.Mechanics.ChangeAttribute:FireServer("Crouchingserver", v)
		end)
	end

	local function isCrouchingNow()
		local c = LP.Character
		if not c then return false end
		return c:GetAttribute("Crouching") == true or c:GetAttribute("Crouchingserver") == true
			or LP:GetAttribute("Crouching") == true or LP:GetAttribute("Crouchingserver") == true
	end

	local function clickCrouchButton()
		pcall(function()
			local pg = LP:FindFirstChildOfClass("PlayerGui")
			local survMob = pg and pg:FindFirstChild("Survivor-mob")
			local controls = survMob and survMob:FindFirstChild("Controls")
			local crouchBtn = controls and controls:FindFirstChild("crouch")
			if crouchBtn then firesignal(crouchBtn.MouseButton1Click) end
		end)
	end

	local holdUntil = 0
	local clickedOn = false
	local busyAt = 0
	local function triggerCrouch()
		holdUntil = tick() + CROUCH_HOLD
		-- watchdog: kalau loop sebelumnya macet (busy tidak pernah dilepas), reset supaya dodge tidak mati
		if busy and tick() - busyAt > CROUCH_HOLD + 1.0 then busy = false end
		if busy then
			setCrouchServer(true)
			return
		end
		busy = true
		busyAt = tick()
		-- kirim ke server dulu (tercepat), tombol cuma di-klik kalau belum jongkok (tombol itu toggle: klik saat sudah jongkok malah berdiri)
		setCrouchServer(true)
		setCrouchServer(true)
		clickedOn = false
		if not isCrouchingNow() then
			clickCrouchButton()
			clickedOn = true
		end
		local char = LP.Character
		if char then
			pcall(function() char:SetAttribute("Crouching", true) end)
			pcall(function() ReplicatedStorage.Remotes.Chase.Runevent:FireServer(char, false) end)
			local humanoid = char:FindFirstChildOfClass("Humanoid")
			if humanoid then pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.Landed) end) end
		end
		task.spawn(function()
			local lastSend = tick()
			while tick() < holdUntil and not unloaded do
				RunService.Heartbeat:Wait()
				if tick() - lastSend >= 0.06 then
					lastSend = tick()
					setCrouchServer(true)
					local c1 = LP.Character
					if c1 and c1:GetAttribute("Crouching") ~= true then
						pcall(function() c1:SetAttribute("Crouching", true) end)
					end
				end
			end
			local c2 = LP.Character
			if c2 then
				pcall(function() c2:SetAttribute("Crouching", false) end)
				local h2 = c2:FindFirstChildOfClass("Humanoid")
				if h2 then pcall(function() h2:ChangeState(Enum.HumanoidStateType.Landed) end) end
			end
			setCrouchServer(false)
			if clickedOn then clickCrouchButton() end
			clickedOn = false
			busy = false
		end)
	end

	local handledTracks = setmetatable({}, { __mode = "k" })
	local function handleTrack(killerChar, playedTrack)
			if not running or unloaded or handledTracks[playedTrack] then return end
			local animation = playedTrack and playedTrack.Animation
			local animationId = animation and animation.AnimationId or ""
			if animationId:match("%d+") ~= ABYSS_ANIMATION_ID then return end
			handledTracks[playedTrack] = true

			local myChar = LP.Character
			if not myChar then return end
			local state = myChar:GetAttribute("State")
			if myChar:GetAttribute("Knocked") == true
				or myChar:GetAttribute("IsHooked") == true
				or state == "Downed" or state == "Dead" then return end
			local myRoot = myChar:FindFirstChild("HumanoidRootPart")
			local killerRoot = killerChar and killerChar:FindFirstChild("HumanoidRootPart")
			if not (myRoot and killerRoot) then return end
			local dist = (myRoot.Position - killerRoot.Position).Magnitude
			local closing = 0
			pcall(function()
				local toMe = myRoot.Position - killerRoot.Position
				if toMe.Magnitude > 0.1 then closing = math.max(0, killerRoot.AssemblyLinearVelocity:Dot(toMe.Unit)) end
			end)
			if dist - closing * 0.8 > math.clamp(tonumber(State.Utilities.AbyssDodgeRange) or 40, 10, 70) then return end
			-- parry hanya jadi alasan untuk TIDAK dodge kalau auto parry aktif, siap, dan benar-benar menembak
			local parryOn = Parry and Parry.Enabled
			local okReady, ready = pcall(KINON_ParryEngine.ParryReady)
			if parryOn and okReady and ready then
				local t0 = tick()
				task.delay(0.14, function()
					if not running or unloaded then return end
					-- parry tidak menembak (V1/V2 kadang tidak trigger) dan serangan masih berjalan: dodge sekarang
					if (KINON_ParryEngine.LastSuccess or 0) < t0 and playedTrack.IsPlaying then triggerCrouch() end
				end)
				return
			end
			triggerCrouch()
	end

	local function attachAnimator(killerChar, animator)
		if not animator or watchedAnimators[animator] then return end
		watchedAnimators[animator] = true
		conns[#conns + 1] = animator.AnimationPlayed:Connect(function(playedTrack)
			handleTrack(killerChar, playedTrack)
		end)
	end

	local function attachChar(killerChar)
		if not killerChar or watchedChars[killerChar] then return end
		watchedChars[killerChar] = true
		task.spawn(function()
			local humanoid = killerChar:FindFirstChildOfClass("Humanoid") or killerChar:WaitForChild("Humanoid", 5)
			if not humanoid or not running then return end
			local animator = humanoid:FindFirstChildOfClass("Animator") or humanoid:WaitForChild("Animator", 5)
			if animator and running then attachAnimator(killerChar, animator) end
			conns[#conns + 1] = humanoid.ChildAdded:Connect(function(child)
				if running and child:IsA("Animator") then attachAnimator(killerChar, child) end
			end)
		end)
	end

	local function isKillerPlayer(player)
		return player.Team ~= nil and string.find(string.lower(player.Team.Name), "killer", 1, true) ~= nil
	end

	local function watchPlayer(player)
		if player == LP then return end
		local function tryAttach()
			if running and isKillerPlayer(player) and player.Character then
				attachChar(player.Character)
			end
		end
		conns[#conns + 1] = player.CharacterAdded:Connect(function()
			task.wait(0.2)
			tryAttach()
		end)
		conns[#conns + 1] = player:GetPropertyChangedSignal("Team"):Connect(tryAttach)
		tryAttach()
	end

	State.UtilityHandlers.AutoDodgeAbyssS = function(on)
		on = on == true
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		conns = {}
		watchedChars = setmetatable({}, { __mode = "k" })
		watchedAnimators = setmetatable({}, { __mode = "k" })
		running = on
		if not on then return end
		for _, player in ipairs(Players:GetPlayers()) do watchPlayer(player) end
		conns[#conns + 1] = Players.PlayerAdded:Connect(watchPlayer)
		generation = generation + 1
		local myGeneration = generation
		task.spawn(function()
			while running and generation == myGeneration and not unloaded do
				for _, player in ipairs(Players:GetPlayers()) do
					if player ~= LP and isKillerPlayer(player) and player.Character then
						local killerChar = player.Character
						attachChar(killerChar)
						local humanoid = killerChar:FindFirstChildOfClass("Humanoid")
						local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
						if animator then
							attachAnimator(killerChar, animator)
							for _, playing in ipairs(animator:GetPlayingAnimationTracks()) do
								local id = playing.Animation and playing.Animation.AnimationId or ""
								if id:match("%d+") == ABYSS_ANIMATION_ID and playing.TimePosition < 0.35 then
									handleTrack(killerChar, playing)
								end
							end
						end
					end
				end
				task.wait(0.15)
			end
		end)
	end
end

do
	local VIM = game:GetService("VirtualInputManager")
	local GuiService = game:GetService("GuiService")
	local active = false

	local function isSpectating()
		local t = LP.Team
		return t ~= nil and t.Name:lower():find("spectator", 1, true) ~= nil
	end
	local function releaseShift()
		pcall(function() VIM:SendKeyEvent(false, Enum.KeyCode.LeftShift, false, game) end)
	end
	local function findSprintButton()
		local pg = LP:FindFirstChildOfClass("PlayerGui")
		local mob = pg and pg:FindFirstChild("Survivor-mob")
		local ctl = mob and mob:FindFirstChild("Controls")
		local sp = ctl and ctl:FindFirstChild("sprint")
		if not sp then return nil end
		if sp:IsA("GuiButton") then return sp end
		local ic = sp:FindFirstChild("icon")
		if ic and ic:IsA("GuiButton") then return ic end
		if ic and ic.Parent and ic.Parent:IsA("GuiButton") then return ic.Parent end
		if sp.Parent and sp.Parent:IsA("GuiButton") then return sp.Parent end
		return sp
	end
	local function tapSprint()
		local btn = findSprintButton()
		if not btn then return false end
		pcall(function()
			if type(firesignal) == "function" then
				firesignal(btn.MouseButton1Click)
				firesignal(btn.MouseButton1Down)
				task.wait(0.04)
				firesignal(btn.MouseButton1Up)
			else
				local p, sz = btn.AbsolutePosition, btn.AbsoluteSize
				local inset = GuiService:GetGuiInset()
				local x = p.X + sz.X / 2 + inset.X
				local y = p.Y + sz.Y / 2 + inset.Y
				VIM:SendTouchEvent(9901, 0, x, y)
				task.wait(0.04)
				VIM:SendTouchEvent(9901, 2, x, y)
			end
		end)
		return true
	end
	local function charAttr(a, b)
		local ch = LP.Character
		return ch ~= nil and (ch:GetAttribute(a) == true or (b ~= nil and ch:GetAttribute(b) == true))
	end
	local function isCrouching() return charAttr("Crouching", "Crouchingserver") end
	local function isSprinting() return charAttr("Sprinting", "IsRunning") end

	task.spawn(function()
		local shiftHeld, mobileTouched, lastTap = false, false, 0
		local tapStreak, pauseUntil = 0, 0
		while not unloaded do
			task.wait(0.12)
			local on = active and not isSpectating()
			local btn = findSprintButton()
			local mobile = false
			if btn ~= nil then
				local vis = false
				pcall(function() vis = btn.AbsoluteSize.X > 0 and btn:IsDescendantOf(game) end)
				mobile = vis and (UserInputService.TouchEnabled or not UserInputService.KeyboardEnabled)
			end
			if on then
				pcall(function()
					if mobile then
						local crouch, sprint = isCrouching(), isSprinting()
						local now = tick()
						if sprint then tapStreak = 0 end
						if now - lastTap > 0.6 and now > pauseUntil then
							if crouch then
								if sprint then tapSprint(); lastTap = now end
							elseif not sprint then
								tapSprint(); lastTap = now
								tapStreak = tapStreak + 1
								if tapStreak >= 4 then
									tapStreak = 0
									pauseUntil = now + 15
								end
							end
						end
						mobileTouched = true
					else
						VIM:SendKeyEvent(true, Enum.KeyCode.LeftShift, false, game)
						shiftHeld = true
					end
				end)
			else
				if shiftHeld then releaseShift(); shiftHeld = false end
				if mobileTouched then
					mobileTouched = false
					pcall(function() if isSprinting() then tapSprint() end end)
				end
			end
		end
		if shiftHeld then releaseShift() end
	end)
end


do
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local stalkConn
	local function stalkRemote()
		local r = ReplicatedStorage:FindFirstChild("Remotes")
		local k = r and r:FindFirstChild("Killers")
		local st = k and k:FindFirstChild("Stalker")
		return st and st:FindFirstChild("StartStalking")
	end
	local function closestSurvivor(range)
		local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		if not root then return nil end
		local best, bestDist = nil, range
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LP and plr.Character and plr.Team and string.find(string.lower(plr.Team.Name), "survivor", 1, true) then
				local hum = plr.Character:FindFirstChildOfClass("Humanoid")
				local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
				if hum and hrp and hum.Health > 30 then
					local dist = (hrp.Position - root.Position).Magnitude
					if dist <= bestDist then best, bestDist = plr, dist end
				end
			end
		end
		return best
	end
	State.UtilityHandlers.AutoStalkK = function(on)
		if stalkConn then stalkConn:Disconnect(); stalkConn = nil end
		if not on then return end
		local last = 0
		stalkConn = RunService.Heartbeat:Connect(function()
			local now = os.clock()
			if now - last < 0.3 then return end
			last = now
			if not State.IsKillerNow() then return end
			local range = math.clamp(tonumber(State.Utilities.AutoStalkRange) or 150, 20, 500)
			local target = closestSurvivor(range)
			if not target then return end
			local remote = stalkRemote()
			if remote then pcall(function() remote:FireServer(target) end) end
		end)
	end
end

do
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local killConn, killTarget
	local hookRecent = setmetatable({}, { __mode = "k" })
	local hookUsedAt = setmetatable({}, { __mode = "k" })
	local hookCache, hookCacheAt = {}, 0

	local function remoteAt(...)
		local node = ReplicatedStorage
		for _, name in ipairs({ ... }) do
			node = node and node:FindFirstChild(name)
		end
		return node
	end

	local function fireRemote(remote, ...)
		if not remote then return end
		local args = table.pack(...)
		if remote:IsA("RemoteEvent") then
			pcall(function() remote:FireServer(table.unpack(args, 1, args.n)) end)
		elseif remote:IsA("RemoteFunction") then
			task.spawn(function() pcall(function() remote:InvokeServer(table.unpack(args, 1, args.n)) end) end)
		end
	end

	local function isKillerPlayer(plr)
		local team = plr.Team and string.lower(plr.Team.Name) or ""
		if team:find("killer", 1, true) then return true end
		local char = plr.Character
		local morphed = char and char:GetAttribute("MorphedKiller")
		return morphed ~= nil and morphed ~= false
	end

	local function botModels()
		local util = State.BotTargetUtil
		if not util or type(util.GetAll) ~= "function" then return {} end
		local ok, list = pcall(util.GetAll)
		if ok and type(list) == "table" then return list end
		return {}
	end

	local function charHooked(char)
		return char:GetAttribute("IsHooked") == true or char:GetAttribute("State") == "Hooked"
	end

	local function charCarried(char)
		return char:GetAttribute("IsCarried") == true
	end

	local function charKnocked(char)
		return char:GetAttribute("Knocked") == true
	end

	local function charImmobile(char)
		return char:GetAttribute("IsImmobile") == true or char:GetAttribute("isImmobile") == true
			or char:GetAttribute("Immobile") == true
	end

	local function nearestSurvivor(minHealth)
		local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		if not root then return nil end
		local best, bestDist = nil, math.huge
		local function consider(char)
			if charHooked(char) or charCarried(char) or charKnocked(char) then return end
			local hum = char:FindFirstChildOfClass("Humanoid")
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if hum and hrp and hum.Health > minHealth then
				local dist = (hrp.Position - root.Position).Magnitude
				if dist < bestDist then best, bestDist = char, dist end
			end
		end
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LP and plr.Character and plr.Team and string.find(string.lower(plr.Team.Name), "survivor", 1, true) then
				consider(plr.Character)
			end
		end
		for _, bot in ipairs(botModels()) do
			if bot ~= LP.Character and bot.Parent and not Players:GetPlayerFromCharacter(bot) then
				consider(bot)
			end
		end
		return best
	end

	State.UtilityHandlers.KillAllK = function(on)
		if killConn then killConn:Disconnect(); killConn = nil end
		killTarget = nil
		if not on then return end
		local attackRemote
		killConn = RunService.Heartbeat:Connect(function()
			if unloaded then
				if killConn then killConn:Disconnect(); killConn = nil end
				return
			end
			if not State.IsKillerNow() then return end
			local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
			if not root then return end
			local tChar = killTarget
			local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
			if not tChar or not tChar.Parent or not tHum or tHum.Health <= 35
				or charHooked(tChar) or charCarried(tChar) or charKnocked(tChar) then
				killTarget = nearestSurvivor(30)
				tChar = killTarget
			end
			local hrp = tChar and tChar:FindFirstChild("HumanoidRootPart")
			if not hrp then return end
			local targetPos = hrp.Position + hrp.AssemblyLinearVelocity * 0.15
			local behind = hrp.CFrame.LookVector * -3
			root.CFrame = CFrame.new(targetPos + behind, targetPos)
			if not attackRemote or not attackRemote.Parent then
				attackRemote = remoteAt("Remotes", "Attacks", "BasicAttack")
			end
			local burst = math.clamp(math.floor(tonumber(State.Utilities.KillAllBurst) or 3), 1, 10)
			for _ = 1, burst do fireRemote(attackRemote) end
		end)
	end

end


do
	local s = State.Utilities
	local function util(card, label, icn, key)
		addCheckbox(card, label, icn,
			function() return s[key] end,
			function(v)
				s[key] = v
				local handler = State.UtilityHandlers[key]
				local g = State[State.UtilGroup[key] or "Utilities"]
				if handler then
					local want = (key == "SpeedBoostS") and (v == true) or (g.Enabled == true and v == true)
					if key == "SpeedBoostS" and currentRole() ~= "survivor" then want = false end
					State.UtilApplied[key] = want
					pcall(handler, want)
				end
			end)
	end
	local surv = addCard(10, "wrench", "Survivor Utilities", "", "UtilitiesS")
	util(surv, "Always Fast Vault", "zap", "AlwaysFastVaultS")
	util(surv, "Safety Fast Vault", "shield", "SafetyFastVaultS")
	util(surv, "Anti Fall Slow", "gauge", "NoSlowDown")
	util(surv, "Speed Boost (+2%)", "zap", "SpeedBoostS")
	util(surv, "Unlimited Vault", "infinity", "UnlimitedVaultS")
	util(surv, "Auto Dodge Abyss", "shield", "AutoDodgeAbyssS")
	addSlider(surv, "Abyss Dodge Range", "ruler", 10, 100,
		function() return math.clamp(math.floor(tonumber(s.AbyssDodgeRange) or 50), 10, 100) end,
		function(v)
			s.AbyssDodgeRange = v
			EdgeDodge.SetRange(v)
		end)
	util(surv, "Vault & Slide Speed", "zap", "VaultSpeedS")
	addSlider(surv, "Vault & Slide Speed Level", "gauge", 10, 20,
		function() return math.clamp(math.floor(tonumber(s.VaultSpeed) or 13), 10, 20) end,
		function(v) s.VaultSpeed = v end)
	util(surv, "Flowstate (No CD)", "zap", "FlowstateS")
	util(surv, "Fast Jiggle", "zap", "FastJiggleS")

	local kill = addCard(10, "wrench", "Killer Utilities", "", "UtilitiesK")
	util(kill, "Anti Blind Flashlight", "flashlight-off", "AntiBlindFlashlightK")
	util(kill, "Dash Lock", "lock", "DashLockK")
	util(kill, "Aimlock Attack", "crosshair", "AimlockAttackK")
	util(kill, "Auto Stalk (Myers)", "eye", "AutoStalkK")
	addSlider(kill, "Auto Stalk Range", "ruler", 20, 500,
		function() return math.clamp(math.floor(tonumber(s.AutoStalkRange) or 150), 20, 500) end,
		function(v) s.AutoStalkRange = v end)
	util(kill, "Kill All", "skull", "KillAllK")
	addSlider(kill, "Kill All Attack Spam", "zap", 1, 10,
		function() return math.clamp(math.floor(tonumber(s.KillAllBurst) or 3), 1, 10) end,
		function(v) s.KillAllBurst = v end)
	util(kill, "Fast Break Pallet", "zap", "FastBreakPalletK")
	addSlider(kill, "Fast Break Pallet Speed", "gauge", 1, 20,
		function() return math.clamp(math.floor(tonumber(s.PalletBreakMult) or 5), 1, 20) end,
		function(v) s.PalletBreakMult = v end)
	addSlider(kill, "Dash Lock Radius", "ruler", 20, 150,
		function() return math.clamp(math.floor(tonumber(s.DashRadius) or 50), 20, 150) end,
		function(v) s.DashRadius = v end)
end

do
	local s = State.TOF
	local card = addCard(11, "crosshair", "Aimlock Twist of Fate", "", "TOF")
	addDropdown(card, "Target", "user", { "Killer", "Survivor" },
		function(v) return v end,
		function() return s.TargetMode or "Killer" end,
		function(v) s.TargetMode = v end)
	addSlider(card, "FOV Size (px)", "ruler", 50, 1000,
		function() return math.clamp(math.floor(tonumber(s.FOV) or 250), 50, 1000) end,
		function(v) s.FOV = v end)
	addSlider(card, "Lock Speed (100 = instant)", "gauge", 5, 100,
		function() return math.clamp(math.floor(tonumber(s.Smooth) or 50), 5, 100) end,
		function(v) s.Smooth = v end)
	addSlider(card, "Prediction Strength %", "move", 0, 100,
		function() return math.clamp(math.floor(tonumber(s.Predict) or 12), 0, 100) end,
		function(v) s.Predict = v end)
	addCheckbox(card, "Only Visible Targets", "eye",
		function() return s.Vis end,
		function(v) s.Vis = v end)
	addCheckbox(card, "Show Laser", "scan-line",
		function() return s.ShowLaser end,
		function(v) s.ShowLaser = v end)
	addCheckbox(card, "Instant Charge Shoot", "zap",
		function() return State.TofInstantObj.Want == true end,
		function(v)
			State.TofInstantObj:Set(v)
		end)
end

do
	local s = State.AimFlash
	local card = addCard(13, "flashlight", "Aimlock Flashlight", "Survivor flashlight aimlock", "AimFlash")
	addDropdown(card, "Target Body", "user", { "Head", "UpperTorso", "Torso", "HumanoidRootPart" },
		function(v) return v end,
		function() return s.AimPart or "Head" end,
		function(v) s.AimPart = v end)
	addSlider(card, "Max Range", "ruler", 20, 250,
		function() return math.clamp(math.floor(tonumber(s.Range) or 120), 20, 250) end,
		function(v) s.Range = v end)
	addSlider(card, "Smoothness %", "gauge", 5, 100,
		function() return math.clamp(math.floor(tonumber(s.Smooth) or 35), 5, 100) end,
		function(v) s.Smooth = v end)
	addCheckbox(card, "Show Laser", "scan-line",
		function() return s.ShowLaser end,
		function(v) s.ShowLaser = v end)
end

do
	local AV = { Enabled = false }
	State.AvatarVisual = AV
	local selectedId = LP.UserId
	local selectedServer, presetName = nil, "Self Avatar"
	local source = "preset"
	local lastId = nil
	local korless = { on = false, conn = nil }
	local usernameInput = ""
	local presetUser = ""
	local presetUserIds = {}
	local PRESET_USER_LIST = {
"xn1vyu", "nurblomst2013", "kino_yk", "nvratee",
"Sakaryle", "Grouchy1400", "Kill_xsu", "Jahxure", "IIIlIIllIlIIIlII",
"LordTherion", "xKami3D", "116vv", "444jamesss", "kiicaine",
"fluvvvvy", "laikaa116", "d4vourz", "penyihirkoji", "itzSannz",
"cinhsi", "ausenndipity", "GatoVeZ77", "y0urchocoo", "REZZ_MODEO",
"Rev_Z6p", "4Dliii", "EDENinabobo", "farrooy", "judann_7",
"ottawa4321", "kazeewww", "erxzha", "lakotree_Doang", "ybvarrr",
"ba1mmms", "Anett_oooo",
	}
	local busy = false
	local card

	local function say(t) pcall(function() card.sub.Text = t end) end

	local function applyKorlessOnce()
		local ch = LP.Character
		if not ch then return end
		local leg = ch:FindFirstChild("Right Leg") or ch:FindFirstChild("RightUpperLeg")
		local head = ch:FindFirstChild("Head")
		if not leg or not head or ch:FindFirstChild("KorlessHead") then return end
		head.Transparency = 1
		local face = head:FindFirstChild("face")
		if face then face:Destroy() end
		leg.Transparency = 1
		local mp = Instance.new("MeshPart")
		mp.Name = "KorlessHead"
		mp.Size = Vector3.new(0.85, 0.85, 0.85)
		mp.CanCollide = false
		mp.MeshId = "rbxassetid://902942096"
		mp.TextureID = "rbxassetid://902843398"
		mp.CFrame = leg.CFrame * CFrame.new(0, 0.7, 0)
		mp.Parent = ch
		local w = Instance.new("WeldConstraint")
		w.Part0 = leg
		w.Part1 = mp
		w.Parent = mp
	end

	local function removeKorless()
		local ch = LP.Character
		if not ch then return end
		local kh = ch:FindFirstChild("KorlessHead")
		if kh then kh:Destroy() end
		local head = ch:FindFirstChild("Head")
		if head then head.Transparency = 0 end
		local leg = ch:FindFirstChild("Right Leg") or ch:FindFirstChild("RightUpperLeg")
		if leg then leg.Transparency = 0 end
	end

	local function setKorless(v)
		korless.on = v and true or false
		if korless.conn then korless.conn:Disconnect(); korless.conn = nil end
		if korless.on then
			task.spawn(applyKorlessOnce)
			korless.conn = LP.CharacterAdded:Connect(function()
				task.wait(1)
				if korless.on and not unloaded then applyKorlessOnce() end
			end)
		else
			removeKorless()
		end
	end

	local function loadAppearance(appearance, character, head)
		local items = appearance:GetChildren()
		local function applyMesh(obj)
			if obj:IsA("CharacterMesh") or obj:IsA("BodyColors") or obj:IsA("Shirt") or obj:IsA("Pants") then
				local existing = character:FindFirstChild(obj.Name)
				if existing and existing.ClassName == obj.ClassName then existing:Destroy() end
				obj:Clone().Parent = character
			end
		end
		for _, item in pairs(items) do
			if item:IsA("Folder") or item:IsA("Model") then
				for _, sub in pairs(item:GetChildren()) do applyMesh(sub) end
			else
				applyMesh(item)
			end
		end
		for _, item in pairs(items) do
			if item:IsA("SpecialMesh") and head then
				local tm = head:FindFirstChildOfClass("SpecialMesh") or Instance.new("SpecialMesh", head)
				tm.MeshType = Enum.MeshType.FileMesh
				tm.MeshId = item.MeshId
				tm.TextureId = item.TextureId
			elseif item:IsA("Decal") and item.Name == "face" and head then
				if head:FindFirstChild("face") then head.face:Destroy() end
				item:Clone().Parent = head
			end
		end
		for _, item in pairs(items) do
			if item:IsA("Accessory") then
				local clone = item:Clone()
				local handle = clone:FindFirstChild("Handle")
				if handle then
					local att = handle:FindFirstChildOfClass("Attachment")
					if att then
						local ta = character:FindFirstChild(att.Name, true)
						if ta then
							local weld = Instance.new("Weld")
							weld.Part0 = handle
							weld.Part1 = ta.Parent
							weld.C0 = att.CFrame
							weld.C1 = ta.CFrame
							weld.Parent = handle
						end
					end
					handle.CanCollide = false
					handle.Massless = true
					clone.Parent = character
				end
			end
		end
	end

	local function legacyApply(id, character, humanoid)
		local ok, appearance = pcall(function() return Players:GetCharacterAppearanceAsync(id) end)
		if not ok or not appearance then return false end
		for _, obj in pairs(character:GetChildren()) do
			if obj:IsA("Accessory") or obj:IsA("Shirt") or obj:IsA("Pants")
				or obj:IsA("BodyColors") or obj:IsA("CharacterMesh") or obj:IsA("ShirtGraphic") then
				obj:Destroy()
			end
		end
		local head = character:FindFirstChild("Head")
		if head then
			for _, h in pairs(head:GetChildren()) do
				if h:IsA("SpecialMesh") or h:IsA("Decal") then h:Destroy() end
			end
			local m = Instance.new("SpecialMesh", head)
			m.MeshType = Enum.MeshType.Head
			m.Scale = Vector3.new(1, 1, 1)
		end
		local defaults = {
			BodyDepthScale = 1, BodyHeightScale = 1, BodyWidthScale = 1,
			HeadScale = 1, BodyTypeScale = 0, BodyProportionScale = 0,
		}
		for name, val in pairs(defaults) do
			local sv = humanoid:FindFirstChild(name)
			if sv then sv.Value = val end
		end
		task.wait(0.1)
		loadAppearance(appearance, character, head)
		pcall(function()
			local info = Players:GetCharacterAppearanceInfoAsync(id)
			if head and info.assets then
				for _, asset in pairs(info.assets) do
					if asset.assetType.name == "Face" then
						if head:FindFirstChild("face") then head.face:Destroy() end
						local f = Instance.new("Decal", head)
						f.Name = "face"
						f.Texture = "rbxassetid://" .. asset.id
						break
					end
				end
			end
		end)
		return true
	end

	local origDesc = nil

	local ours = {}
	local hornOn = {}
	local hornObjs = {}

	local function isKillerNow()
		if LP.Team ~= nil and string.find(string.lower(LP.Team.Name), "killer", 1, true) ~= nil then return true end
		local ch = LP.Character
		return ch ~= nil and ch:GetAttribute("MorphedKiller") ~= nil
	end

	local function markOurs()
		ours = {}
		local ch = LP.Character
		if not ch then return end
		for _, c in ipairs(ch:GetChildren()) do
			if c:IsA("Accessory") then ours[c] = true end
		end
	end

	local function clearHorn(name)
		local list = hornObjs[name]
		if list then
			for _, obj in ipairs(list) do
				pcall(function() if obj and obj.Parent then obj:Destroy() end end)
			end
		end
		hornObjs[name] = nil
	end

	local function stripForKiller()
		for acc in pairs(ours) do
			pcall(function() if acc.Parent then acc:Destroy() end end)
		end
		ours = {}
		for name in pairs(hornObjs) do clearHorn(name) end
	end

	local HORNS = {
		["Poisoned Horns of the Toxic Wasteland"] = { AssetId = 1744060292, MeshId = "215680403", TextureId = "1744057070" },
		["Fiery Horns of the Netherworld"] = { AssetId = 215718515, MeshId = "215680403", TextureId = "215676264" },
		["Frozen Horns of the Frozen Tundra"] = { AssetId = 74891470, MeshId = "215680403", TextureId = "658646189" },
	}
	local HORN_ORDER = {
		"Poisoned Horns of the Toxic Wasteland",
		"Fiery Horns of the Netherworld",
		"Frozen Horns of the Frozen Tundra",
	}

	local function applyHorn(name)
		clearHorn(name)
		local data = HORNS[name]
		local character = LP.Character
		if not data or not character or isKillerNow() then return false end
		local attached = {}

		local function attach(source)
			local sh = source:FindFirstChild("Handle")
			if not sh or not sh:IsA("BasePart") then return false end
			local clone = source:Clone()
			local handle = clone:FindFirstChild("Handle")
			if not handle or not handle:IsA("BasePart") then
				pcall(function() clone:Destroy() end)
				return false
			end
			clone.Name = "VD_FakeLimitedHorn"
			handle.CanCollide = false
			handle.CanTouch = false
			handle.CanQuery = false
			handle.Massless = true
			local accAtt
			for _, o in ipairs(handle:GetChildren()) do
				if o:IsA("Attachment") then accAtt = o; break end
			end
			local targetAtt
			if accAtt then
				for _, o in ipairs(character:GetDescendants()) do
					if o:IsA("Attachment") and o.Name == accAtt.Name then targetAtt = o; break end
				end
			end
			clone.Parent = character
			local head = character:FindFirstChild("Head")
			if targetAtt and accAtt and targetAtt.Parent:IsA("BasePart") then
				handle.CFrame = targetAtt.WorldCFrame * accAtt.CFrame:Inverse()
			elseif head then
				handle.CFrame = head.CFrame * CFrame.new(0, 0.65, 0)
			else
				pcall(function() clone:Destroy() end)
				return false
			end
			local weld = Instance.new("WeldConstraint")
			weld.Name = "VD_FakeLimitedHornWeld"
			weld.Part0 = handle
			weld.Part1 = (targetAtt and targetAtt.Parent:IsA("BasePart")) and targetAtt.Parent or head
			weld.Parent = handle
			attached[#attached + 1] = clone
			return true
		end

		if data.AssetId then
			local ok, loaded = pcall(function() return game:GetObjects("rbxassetid://" .. tostring(data.AssetId)) end)
			if ok and type(loaded) == "table" then
				for _, root in ipairs(loaded) do
					local list = {}
					if root:IsA("Accessory") then
						list[1] = root
					else
						for _, o in ipairs(root:GetDescendants()) do
							if o:IsA("Accessory") then list[#list + 1] = o end
						end
					end
					for _, acc in ipairs(list) do attach(acc) end
					pcall(function() root:Destroy() end)
				end
			end
		end

		if #attached == 0 and data.MeshId and data.TextureId then
			local head = character:FindFirstChild("Head")
			if head then
				local acc = Instance.new("Accessory")
				acc.Name = "VD_FakeLimitedHorn"
				local handle = Instance.new("Part")
				handle.Name = "Handle"
				handle.Size = Vector3.new(1, 1, 1)
				handle.Transparency = 1
				handle.CanCollide = false
				handle.CanTouch = false
				handle.CanQuery = false
				handle.Massless = true
				handle.CastShadow = false
				handle.Parent = acc
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.FileMesh
				mesh.MeshId = "rbxassetid://" .. data.MeshId
				mesh.TextureId = "rbxassetid://" .. data.TextureId
				mesh.Parent = handle
				acc.Parent = character
				handle.CFrame = head.CFrame * CFrame.new(0, 0.65, 0)
				local weld = Instance.new("WeldConstraint")
				weld.Name = "VD_FakeLimitedHornWeld"
				weld.Part0 = handle
				weld.Part1 = head
				weld.Parent = handle
				attached[#attached + 1] = acc
			end
		end

		if #attached == 0 then return false end
		hornObjs[name] = attached
		return true
	end

	local function setHorn(name, on)
		if on then
			if isKillerNow() then
				hornOn[name] = false
				say("Not available as Killer")
				return
			end
			hornOn[name] = applyHorn(name)
			say(hornOn[name] and "Horn applied" or "Horn failed")
		else
			hornOn[name] = false
			clearHorn(name)
		end
	end

	local BODY_FIELDS = { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }

	local function descApply(id, humanoid, override)
		local desc = override
		if not desc then
			for _ = 1, 3 do
				local ok, d = pcall(function() return Players:GetHumanoidDescriptionFromUserId(id) end)
				if ok and d then desc = d break end
				task.wait(0.4)
			end
			if not desc then return false end
		end
		local core = false
		for attempt = 1, 4 do
			if not humanoid.Parent then return false end
			local applied = pcall(function() humanoid:ApplyDescriptionReset(desc) end)
			if not applied then applied = pcall(function() humanoid:ApplyDescription(desc) end) end
			if not applied then
				task.wait(0.3)
			else
				task.wait(0.35 + 0.15 * attempt)
				local okA, cur = pcall(function() return humanoid:GetAppliedDescription() end)
				if okA and cur then
					core = cur.Shirt == desc.Shirt and cur.Pants == desc.Pants and cur.Face == desc.Face
					local bodyOk = true
					for _, f in ipairs(BODY_FIELDS) do
						if cur[f] ~= desc[f] then bodyOk = false break end
					end
					if core and bodyOk then return true end
				end
			end
		end
		return core
	end

	local function applyAvatar(id)
		local character = LP.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			say("No character")
			return
		end
		if isKillerNow() then
			say("Not available as Killer")
			return
		end
		if not origDesc then
			local okO, d = pcall(function() return humanoid:GetAppliedDescription() end)
			if okO and d then origDesc = d end
		end
		lastId = id
		local done
		if id == LP.UserId and origDesc then
			done = descApply(id, humanoid, origDesc)
		else
			done = descApply(id, humanoid)
			if not done then done = legacyApply(id, character, humanoid) end
		end
		if done then markOurs() end
		if korless.on then
			task.wait(0.1)
			applyKorlessOnce()
		end
		say(done and "Applied" or "Failed")
	end

	local function resolveId()
		if source == "user" then
			if usernameInput == "" then return nil, "Enter a username or ID" end
			local n = tonumber(usernameInput)
			if n then return n end
			local ok, id = pcall(function() return Players:GetUserIdFromNameAsync(usernameInput) end)
			if not ok or not id then return nil, "User not found" end
			return id
		end
		if source == "presetuser" then
			local cached = presetUserIds[presetUser]
			if cached then return cached end
			local ok, id = pcall(function() return Players:GetUserIdFromNameAsync(presetUser) end)
			if not ok or not id then return nil, "User not found" end
			presetUserIds[presetUser] = id
			return id
		end
		return selectedId
	end

	card = addCard(14, "user", "Avatar Visual", "ON keeps avatar after respawn", "AvatarVisual", function(on)
		AV.Enabled = on == true
		if AV.Enabled and lastId then task.spawn(applyAvatar, lastId) end
	end)

	local serverList = {}
	local function refreshServerList()
		for i = #serverList, 1, -1 do serverList[i] = nil end
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP then serverList[#serverList + 1] = p.Name end
		end
		table.sort(serverList)
		if #serverList == 0 then serverList[1] = "No players" end
	end
	refreshServerList()
	Players.PlayerAdded:Connect(function() task.delay(1, refreshServerList) end)
	Players.PlayerRemoving:Connect(function() task.delay(1, refreshServerList) end)

	addDropdown(card, "Server Players", "users", serverList,
		function(v) return v or "Select" end,
		function() return selectedServer end,
		function(v)
			selectedServer = v
			local plr = Players:FindFirstChild(v)
			if plr and plr.UserId then
				selectedId = plr.UserId
				source = "server"
			end
		end)

	local PRESET_IDS = {
		["Self Avatar"] = LP.UserId,
		["Random 1"] = 2888298851, ["Random 2"] = 10074747755,
		["Random 3"] = 5209567453, ["Random 4"] = 8991982843,
		["Random 5"] = 5796319029, ["Random 6"] = 9744452117,
		["Random 7"] = 8476755006,
		["WoozyNate"] = 146089324, ["Nicholas"] = 909635,
		["yvlyf"] = 181751703, ["traevp"] = 471607078,
		["J0LLY"] = 1073847038, ["LucashDev"] = 2525651744,
		["CEOofIsaac"] = 63238912, ["Stealthy"] = 56602747,
		["Wildes"] = 40397833, ["Talon"] = 75974130,
		["Relukt"] = 65042011, ["Sammy"] = 2678001507,
		["Diesel"] = 9123921576, ["S4ans03"] = 35439794,
		["Aura"] = 2275806428, ["iJava"] = 276557820,
		["White Guy"] = 8843268357, ["Purple King"] = 9070758608,
		["Kachaaaa Gay"] = 8956318334, ["Mpruyyy"] = 8340163775,
	}
	local PRESET_ORDER = {
		"Self Avatar", "Random 1", "Random 2", "Random 3", "Random 4", "Random 5", "Random 6", "Random 7",
		"WoozyNate", "Nicholas", "yvlyf", "traevp", "J0LLY", "LucashDev", "CEOofIsaac", "Stealthy",
		"Wildes", "Talon", "Relukt", "Sammy", "Diesel", "S4ans03", "Aura", "iJava", "White Guy",
		"Purple King", "Kachaaaa Gay", "Mpruyyy",
	}
	for _, n in ipairs(PRESET_USER_LIST) do
		PRESET_ORDER[#PRESET_ORDER + 1] = n
	end
	addDropdown(card, "Preset Avatars", "layers", PRESET_ORDER,
		function(v) return v end,
		function() return presetName end,
		function(v)
			presetName = v
			if PRESET_IDS[v] then
				selectedId = PRESET_IDS[v]
				source = "preset"
			else
				presetUser = v
				source = "presetuser"
			end
		end)

	local ctrl = addOption(card, "Username / ID", "user")
	local box = new("TextBox", {
		Size = UDim2.fromOffset(130, 26),
		BackgroundColor3 = C.Surface,
		Text = "",
		PlaceholderText = "username or user id",
		PlaceholderColor3 = C.Muted,
		TextColor3 = C.Text,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		ClearTextOnFocus = false,
		LayoutOrder = 1,
	}, ctrl)
	corner(box, 6)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		usernameInput = (box.Text or ""):gsub("^@", ""):gsub("%s+", "")
		if usernameInput ~= "" then source = "user" end
	end)

	local _, applyBtn = addOption(card, "Apply Avatar", "check", true)
	applyBtn.MouseButton1Click:Connect(function()
		if busy then return end
		busy = true
		task.spawn(function()
			say("Loading")
			local id, err = resolveId()
			if id then applyAvatar(id) else say(err or "Failed") end
			busy = false
		end)
	end)

	addCheckbox(card, "Korless Morph", "skull",
		function() return korless.on end,
		function(v) setKorless(v) end)

	for _, hornName in ipairs(HORN_ORDER) do
		addCheckbox(card, hornName, "crown",
			function() return hornOn[hornName] == true end,
			function(v) setHorn(hornName, v) end)
	end

	task.spawn(function()
		while not unloaded do
			task.wait(0.5)
			if isKillerNow() and (next(ours) ~= nil or next(hornObjs) ~= nil) then
				pcall(stripForKiller)
			end
		end
	end)

	LP.CharacterAdded:Connect(function()
		task.wait(2.5)
		if unloaded then return end
		if isKillerNow() then return end
		if AV.Enabled and lastId then applyAvatar(lastId) end
		if korless.on then applyKorlessOnce() end
		for name, enabled in pairs(hornOn) do
			if enabled then applyHorn(name) end
		end
	end)
end

State.SkipObj = (function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local obj = { EndOn = false, LoadOn = false }
	local conns = {}

	local function clear()
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		conns = {}
	end
	local function add(c) conns[#conns + 1] = c; return c end

	local function apply(loadMode)
		clear()
		local cam = workspace.CurrentCamera

		pcall(function()
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			if not remotes then return end
			local function killConns(ev)
				if ev and ev:IsA("RemoteEvent") and typeof(getconnections) == "function" then
					for _, c in ipairs(getconnections(ev.OnClientEvent)) do
						pcall(function() c:Disable() end)
						pcall(function() c:Disconnect() end)
					end
				end
			end
			local g = remotes:FindFirstChild("Game")
			if g then
				for _, n in ipairs({ "cutscene", "cutsceneEnd", "cutsceneEnd2", "endscreencutscene", "cutsceneEndwithownchar", "shake" }) do
					killConns(g:FindFirstChild(n))
				end
			end
			local k = remotes:FindFirstChild("Killers")
			if k then killConns(k:FindFirstChild("Startmori")) end
			if loadMode then killConns(remotes:FindFirstChild("Darkness2")) end
		end)

		local camBusy = false
		local fixTimes = {}
		local function fixCam()
			if cam and cam.CameraType == Enum.CameraType.Scriptable then
				local ch = LP.Character
				local ci = ch and ch:FindFirstChild("CheckInterractable")
				local act = ci and (ci:GetAttribute("action") or ci:GetAttribute("Action"))
				if (act ~= nil and act ~= "" and act ~= false) or (ch and (ch:GetAttribute("Immobile") == true or ch:GetAttribute("immobile") == true)) then return end
				local nowT = os.clock()
				table.insert(fixTimes, nowT)
				while #fixTimes > 0 and nowT - fixTimes[1] > 1 do table.remove(fixTimes, 1) end
				if #fixTimes > 3 then return end
				camBusy = true
				cam.CameraType = Enum.CameraType.Custom
				camBusy = false
			end
		end
		if cam then
			fixCam()
			add(cam:GetPropertyChangedSignal("CameraType"):Connect(function()
				if not camBusy then fixCam() end
			end))
		end
		add(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
			cam = workspace.CurrentCamera
			fixCam()
		end))

		local attrBusy = false
		for _, attr in ipairs({ "isspectating", "killerend" }) do
			add(LP:GetAttributeChangedSignal(attr):Connect(function()
				if attrBusy then return end
				if LP:GetAttribute(attr) then
					attrBusy = true
					LP:SetAttribute(attr, false)
					attrBusy = false
				end
			end))
		end

		local function stripWorld()
			local map = workspace:FindFirstChild("Map")
			local es = map and map:FindFirstChild("endscreen")
			if es then pcall(function() es.Parent = nil end) end
			local bs = workspace:FindFirstChild("BackgroundSounds")
			if bs then pcall(function() bs:Destroy() end) end
		end
		stripWorld()
		add(workspace.DescendantAdded:Connect(function(d)
			if d.Name == "endscreen" and d.Parent and d.Parent.Name == "Map" then
				task.wait(0.01)
				pcall(function() d.Parent = nil end)
			elseif d.Name == "BackgroundSounds" then
				pcall(function() d:Destroy() end)
			end
		end))

		local function processGui(g)
			if not g or not g.Parent then return end
			pcall(function()
				if loadMode and g.Name == "Darkness" and g:IsA("ScreenGui") then g.Enabled = false end
				for _, d in ipairs(g:GetDescendants()) do
					if d:IsA("VideoFrame") then
						d:Destroy()
					elseif d:IsA("Frame") and (d.Name == "Frame2" or d.Name == "blackout") then
						d.BackgroundTransparency = 1
						if loadMode then
							d.Visible = false
							add(d:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
								if d.BackgroundTransparency < 1 then d.BackgroundTransparency = 1 end
							end))
							add(d:GetPropertyChangedSignal("Visible"):Connect(function()
								if d.Visible then d.Visible = false end
							end))
						end
					elseif d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then
						d.Enabled = false
					end
				end
			end)
		end
		local pg = LP:FindFirstChildOfClass("PlayerGui") or LP:WaitForChild("PlayerGui")
		local function isTarget(n) return n == "Darkness" or n == "EndScreen" or n == "Cutscene" or n == "Results" end
		for _, g in ipairs(pg:GetChildren()) do
			if isTarget(g.Name) then processGui(g) end
		end
		add(pg.ChildAdded:Connect(function(g)
			if isTarget(g.Name) then
				task.wait(0.05)
				processGui(g)
			end
		end))
	end

	function obj:Refresh()
		if unloaded then return end
		if self.LoadOn then apply(true)
		elseif self.EndOn then apply(false)
		else clear() end
	end
	function obj:Set(which, v)
		if which == "Load" then self.LoadOn = v and true or false else self.EndOn = v and true or false end
		self:Refresh()
	end
	function obj:Destroy()
		self.EndOn, self.LoadOn = false, false
		clear()
	end
	return obj
end)()


do
	local s = State.WorldSettings
	local perf = State.PerfObj
	local card = addCard(8, "sun", "World Settings", "Turn ON, then tick options", "WorldSettings")
	local function opt(label, icn, field)
		addCheckbox(card, label, icn, function() return s[field] end, function(v) perf:Set(field, v) end)
	end
	opt("Full Bright", "sun", "FullBright")
	addSlider(card, "Brightness", "sun-medium", 1, 6,
		function() return math.clamp(math.floor((tonumber(s.FullBrightValue) or 3) + 0.5), 1, 6) end,
		function(v) perf:Set("FullBrightValue", v) end)
	opt("Custom Time", "clock", "CustomTime")
	addSlider(card, "Time of Day", "clock", 0, 24,
		function() return math.clamp(math.floor(tonumber(s.TimeOfDay) or 14), 0, 24) end,
		function(v) perf:Set("TimeOfDay", v) end)
	local WH = State.EdgeCardHelpers
	WH.flag(card, "Custom Fog", "Visual|WORLD|Custom Fog", false, "Visual|WORLD|Fog Color", "CDD7E6")
	WH.slide(card, "Fog Start", "Visual|WORLD|Fog Start", 0, 20000, 45)
	WH.slide(card, "Fog End", "Visual|WORLD|Fog End", 1, 50000, 850)
	WH.flag(card, "No Fog", "Visual|WORLD|No Fog", false)
	opt("No Shadow",     "moon",       "NoShadow")
	WH.flag(card, "Low Graphics", "Visual|WORLD|Low Graphics", false)
	opt("Remove Trees",  "tree-pine",  "RemoveTree")
	opt("Remove Grass",  "sprout",     "RemoveGrass")
	addCheckbox(card, "Skip End Screen", "skip-forward",
		function() return State.SkipObj.EndOn end,
		function(v) State.SkipObj:Set("End", v) end)
	addCheckbox(card, "Skip Loading & End Screen", "fast-forward",
		function() return State.SkipObj.LoadOn end,
		function(v) State.SkipObj:Set("Load", v) end)
	addCheckbox(card, "Next Map", "map",
		function() return State.InfoTextObj.Map end,
		function(v) State.InfoTextObj.SetMap(v) end)
	addCheckbox(card, "Next Killer", "skull",
		function() return State.InfoTextObj.Killer end,
		function(v) State.InfoTextObj.SetKiller(v) end)
	WH.pick(card, "Theme", "Visual|WORLD|Theme", { "None", "Rain", "Snow" }, "None")

end

-- ===== GLOBAL CHAT (Firebase Realtime Database) =====
State.ChatObj = { Destroy = function() end }
do
local __chatOk, __chatErr = xpcall(function()
	local FIREBASE_URL = "https://kinonhubchat-default-rtdb.asia-southeast1.firebasedatabase.app"
	local HttpService = game:GetService("HttpService")
	local Players = game:GetService("Players")
	local Me = Players.LocalPlayer
	local httpReq = (syn and syn.request) or (http and http.request) or http_request or request or (fluxus and fluxus.request)

	local POLL_EVERY, BEAT_EVERY, ONLINE_WINDOW = 2, 15, 40000
	local MAX_ROWS, MAX_LEN, SEND_GAP = 80, 200, 1.2

	local C = {
		Bg = Color3.fromRGB(10, 10, 12), Bubble = Color3.fromRGB(22, 22, 26), Mine = Color3.fromRGB(34, 38, 48),
		Stroke = Color3.fromRGB(64, 64, 64), Text = Color3.fromRGB(240, 240, 240), Muted = Color3.fromRGB(145, 145, 145),
		Ok = Color3.fromRGB(80, 220, 120), Off = Color3.fromRGB(200, 70, 70), Dim = Color3.fromRGB(96, 96, 96), Wait = Color3.fromRGB(230, 190, 70),
		Accent = Color3.fromRGB(235, 235, 235),
	}

	-- Alias tampilan admin. Identitas unik hanya dipakai secara internal untuk
	-- menentukan hak panel; UserId tidak ditampilkan pada nama atau isi pesan.
	local ADMIN_USER_ID = 11057598771
	local ADMIN_ALIAS = "nyzellllv"
	local IS_ADMIN = tonumber(Me.UserId) == ADMIN_USER_ID
	local S = {
		Connected = false, Sensor = IS_ADMIN, Gen = 0, Seen = {}, Rows = {}, Online = 0,
		Offset = 0, LastSend = 0, Busy = false,
	}

	-- ---------- http ----------
	local function fb(method, path, body, query)
		if not httpReq then return nil, "executor tidak punya request()" end
		local url = FIREBASE_URL .. path .. ".json" .. (query and ("?" .. query) or "")
		local ok, res = pcall(httpReq, {
			Url = url, Method = method,
			Headers = { ["Content-Type"] = "application/json" },
			Body = body ~= nil and HttpService:JSONEncode(body) or nil,
		})
		if not ok or type(res) ~= "table" then return nil, tostring(res) end
		local code = tonumber(res.StatusCode) or 0
		if code < 200 or code >= 300 then return nil, "HTTP " .. tostring(code) end
		local raw = res.Body
		if raw == nil or raw == "" or raw == "null" then return nil, nil end
		local okj, data = pcall(HttpService.JSONDecode, HttpService, raw)
		if not okj then return nil, "respon rusak" end
		return data, nil
	end

	-- ---------- UI (tata letak Global Chat) ----------
	local card = api.createCard("GLOBAL CHAT", "message-circle", "CHAT", 1)
	local PANEL_H, RW = 320, 206
	local rootRow = card:row(PANEL_H)
	do -- sembunyikan header bawaan kartu: panel di bawah sudah punya header sendiri
		local f = rootRow.Parent
		if f then
			for _, ch in ipairs(f:GetChildren()) do
				if ch:IsA("GuiObject") and ch ~= rootRow and ch.LayoutOrder <= 2 then
					ch.Visible = false
					ch.Size = UDim2.new(1, 0, 0, 0)
				elseif ch:IsA("UIStroke") then
					ch.Enabled = false
				elseif ch:IsA("UIPadding") then
					ch.PaddingTop, ch.PaddingBottom = UDim.new(0, 2), UDim.new(0, 2)
					ch.PaddingLeft, ch.PaddingRight = UDim.new(0, 2), UDim.new(0, 2)
				end
			end
			f.BackgroundTransparency = 1
		end
	end

	local PANEL, PANEL_LINE = Color3.fromRGB(14, 14, 15), Color3.fromRGB(58, 58, 60)
	local function panel(parent, props)
		local p = new("Frame", props, parent)
		p.BackgroundColor3 = props.BackgroundColor3 or PANEL
		p.BorderSizePixel = 0
		corner(p, 12)
		new("UIStroke", { Color = PANEL_LINE, Transparency = 0.2, Thickness = 1 }, p)
		return p
	end
	local function label(parent, props)
		props.BackgroundTransparency = 1
		props.Font = props.Font or Enum.Font.Gotham
		props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
		return new("TextLabel", props, parent)
	end
	local function hline(parent, y, inset)
		return new("Frame", {
			Position = UDim2.fromOffset(inset, y), Size = UDim2.new(1, -inset * 2, 0, 1),
			BackgroundColor3 = PANEL_LINE, BackgroundTransparency = 0.35, BorderSizePixel = 0,
		}, parent)
	end

	-- ===== panel kiri: chat =====
	local left = panel(rootRow, { Size = UDim2.new(1, -RW - 8, 1, 0) })

	icon("message-circle", 30, C.Text, left, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(14, 28) })
	local titleRow = new("Frame", { Position = UDim2.fromOffset(52, 8), Size = UDim2.new(1, -64, 0, 22), BackgroundTransparency = 1 }, left)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
		VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, titleRow)
	label(titleRow, { LayoutOrder = 1, Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X,
		Font = Enum.Font.GothamBold, Text = "GLOBAL CHAT", TextColor3 = C.Text, TextSize = 15 })
	local pill = new("Frame", { LayoutOrder = 2, Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Color3.fromRGB(46, 22, 22), BorderSizePixel = 0 }, titleRow)
	corner(pill, 9)
	local pillStroke = new("UIStroke", { Color = C.Off, Transparency = 0.5, Thickness = 1 }, pill)
	new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) }, pill)
	local pillLbl = label(pill, { Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X,
		Font = Enum.Font.GothamBold, Text = "OFFLINE", TextColor3 = C.Off, TextSize = 10 })
	local subLbl = label(left, { Position = UDim2.fromOffset(52, 30), Size = UDim2.new(1, -64, 0, 16),
		Text = "Chat and communicate with KINON HUB users.", TextColor3 = C.Muted, TextSize = 11,
		TextTruncate = Enum.TextTruncate.AtEnd })
	hline(left, 56, 0)

	-- daftar pesan
	local listBox = new("Frame", {
		Position = UDim2.fromOffset(0, 57), Size = UDim2.new(1, 0, 1, -57 - 54), BackgroundTransparency = 1,
		BorderSizePixel = 0, ClipsDescendants = true,
	}, left)
	local scroll = new("ScrollingFrame", {
		Size = UDim2.new(1, -6, 1, -8), Position = UDim2.fromOffset(0, 4), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = Color3.fromRGB(110, 110, 112), CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
	}, listBox)
	new("UIListLayout", { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
	new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 8) }, scroll)
	local downBtn = new("TextButton", {
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -8), Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = C.Accent, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 5,
	}, listBox)
	corner(downBtn, 15)
	icon("arrow-down", 16, Color3.fromRGB(10, 10, 12), downBtn, { ZIndex = 6 })
	local emptyLbl = label(listBox, {
		Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center,
		Text = "Belum terhubung.\nNyalakan \"Connect Chat Global\".", TextColor3 = C.Muted, TextSize = 12,
	})

	-- kotak ketik + tombol kirim
	new("Frame", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -54), Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = PANEL_LINE, BackgroundTransparency = 0.35, BorderSizePixel = 0,
	}, left)
	local inputBox = new("Frame", {
		Position = UDim2.new(0, 10, 1, -47), Size = UDim2.new(1, -20, 0, 38), BackgroundColor3 = Color3.fromRGB(18, 18, 19),
		BorderSizePixel = 0,
	}, left)
	corner(inputBox, 12)
	local inputStroke = new("UIStroke", { Color = PANEL_LINE, Transparency = 0.2, Thickness = 1 }, inputBox)
	local emojiBtn = new("TextButton", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(30, 30),
		BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
	}, inputBox)
	corner(emojiBtn, 8)
	local emojiIcon = icon("smile", 20, C.Muted, emojiBtn)
	local input = new("TextBox", {
		Position = UDim2.fromOffset(44, 0), Size = UDim2.new(1, -100, 1, 0), BackgroundTransparency = 1,
		ClearTextOnFocus = false, Font = Enum.Font.Gotham, PlaceholderText = "Type a message...",
		PlaceholderColor3 = C.Muted, Text = "", TextColor3 = C.Text, TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, inputBox)
	local sendBtn = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0), Size = UDim2.fromOffset(44, 28),
		BackgroundColor3 = C.Accent, BorderSizePixel = 0, Text = "", AutoButtonColor = false,
	}, inputBox)
	corner(sendBtn, 8)
	icon("send", 16, Color3.fromRGB(10, 10, 12), sendBtn)
	-- ===== pemilih emoji =====
	local EMOJIS = {
		"\u{1F600}","\u{1F603}","\u{1F604}","\u{1F601}","\u{1F606}","\u{1F605}","\u{1F602}","\u{1F923}",
		"\u{1F60A}","\u{1F607}","\u{1F642}","\u{1F609}","\u{1F60D}","\u{1F970}","\u{1F618}","\u{1F60B}",
		"\u{1F61B}","\u{1F61C}","\u{1F92A}","\u{1F60E}","\u{1F913}","\u{1F929}","\u{1F973}","\u{1F60F}",
		"\u{1F612}","\u{1F61E}","\u{1F614}","\u{1F622}","\u{1F62D}","\u{1F624}","\u{1F620}","\u{1F621}",
		"\u{1F631}","\u{1F628}","\u{1F630}","\u{1F633}","\u{1F975}","\u{1F976}","\u{1F974}","\u{1F634}",
		"\u{1F914}","\u{1F928}","\u{1F610}","\u{1F611}","\u{1F636}","\u{1F644}","\u{1F62C}","\u{1F925}",
		"\u{1F44D}","\u{1F44E}","\u{1F44F}","\u{1F64C}","\u{1F64F}","\u{1F4AA}","\u{1F44B}","\u{270C}",
		"\u{1F91D}","\u{1F918}","\u{1F44C}","\u{1F595}","\u{1F480}","\u{1F47B}","\u{1F608}","\u{1F921}",
		"\u{2764}","\u{1F9E1}","\u{1F49B}","\u{1F49A}","\u{1F499}","\u{1F49C}","\u{1F5A4}","\u{1F494}",
		"\u{1F525}","\u{2728}","\u{1F389}","\u{1F4AF}","\u{2B50}","\u{1F31F}","\u{26A1}","\u{1F4A5}",
		"\u{1F3AE}","\u{1F3C6}","\u{1F52A}","\u{1F5E1}","\u{1F6E1}","\u{1F3C3}","\u{1F440}","\u{1F9E0}",
	}
	local emojiPop = new("Frame", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -52), Size = UDim2.fromOffset(268, 140),
		BackgroundColor3 = Color3.fromRGB(18, 18, 19), BorderSizePixel = 0, Visible = false, ZIndex = 30,
	}, left)
	corner(emojiPop, 12)
	new("UIStroke", { Color = PANEL_LINE, Transparency = 0.1, Thickness = 1 }, emojiPop)
	local emojiScroll = new("ScrollingFrame", {
		Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = Color3.fromRGB(110, 110, 112), CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 31,
	}, emojiPop)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(30, 30), CellPadding = UDim2.fromOffset(3, 3),
		SortOrder = Enum.SortOrder.LayoutOrder }, emojiScroll)
	for i, e in ipairs(EMOJIS) do
		local eb = new("TextButton", {
			LayoutOrder = i, BackgroundColor3 = Color3.fromRGB(30, 30, 33), BackgroundTransparency = 1, BorderSizePixel = 0,
			Text = e, TextSize = 20, Font = Enum.Font.Gotham, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, ZIndex = 32,
		}, emojiScroll)
		corner(eb, 6)
		track(eb.MouseEnter:Connect(function() eb.BackgroundTransparency = 0 end))
		track(eb.MouseLeave:Connect(function() eb.BackgroundTransparency = 1 end))
		track(eb.MouseButton1Click:Connect(function()
			if #input.Text < MAX_LEN then input.Text = input.Text .. e end
		end))
	end
	local function setEmoji(open)
		emojiPop.Visible = open
		emojiIcon.ImageColor3 = open and C.Text or C.Muted
	end
	track(emojiBtn.MouseButton1Click:Connect(function() setEmoji(not emojiPop.Visible) end))
	track(sendBtn.MouseButton1Click:Connect(function() setEmoji(false) end))

	track(input.Focused:Connect(function() inputStroke.Transparency = 0; inputStroke.Color = C.Accent end))
	track(input.FocusLost:Connect(function() inputStroke.Transparency = 0.2; inputStroke.Color = PANEL_LINE end))

	-- ===== panel kanan: pengaturan =====
	local right = panel(rootRow, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, RW, 1, 0) })
	local TweenService = game:GetService("TweenService")
	local GREEN_ON = Color3.fromRGB(46, 204, 98)

	icon("settings", 18, C.Text, right, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(16, 24) })
	label(right, { Position = UDim2.fromOffset(42, 12), Size = UDim2.new(1, -52, 0, 24), Font = Enum.Font.GothamBold,
		Text = "CHAT SETTINGS", TextColor3 = C.Text, TextSize = 13 })

	local function mkSetting(y, iconName, title, sub, default, onChange)
		icon(iconName, 20, C.Text, right, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(16, y + 22) })
		label(right, { Position = UDim2.fromOffset(44, y + 3), Size = UDim2.new(1, -108, 0, 18), Font = Enum.Font.GothamMedium,
			Text = title, TextColor3 = C.Text, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd })
		label(right, { Position = UDim2.fromOffset(44, y + 22), Size = UDim2.new(1, -108, 0, 14),
			Text = sub, TextColor3 = C.Muted, TextSize = 10, TextTruncate = Enum.TextTruncate.AtEnd })
		local btn = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0, y + 22), Size = UDim2.fromOffset(44, 24),
			BorderSizePixel = 0, Text = "", AutoButtonColor = false,
		}, right)
		corner(btn, 12)
		local knob = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(18, 18),
			BackgroundColor3 = Color3.fromRGB(245, 245, 245), BorderSizePixel = 0 }, btn)
		corner(knob, 9)
		local value = default and true or false
		local function render(animate)
			local tp = { BackgroundColor3 = value and GREEN_ON or Color3.fromRGB(58, 58, 60) }
			local kp = { Position = value and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }
			if animate then
				TweenService:Create(btn, TweenInfo.new(0.13), tp):Play()
				TweenService:Create(knob, TweenInfo.new(0.13), kp):Play()
			else
				for k, v in pairs(tp) do btn[k] = v end
				for k, v in pairs(kp) do knob[k] = v end
			end
		end
		render(false)
		track(btn.MouseButton1Click:Connect(function()
			value = not value
			render(true)
			if onChange then onChange(value) end
		end))
		return { Set = function(v) value = v and true or false; render(true) end, Get = function() return value end }
	end

	local connectT = mkSetting(40, "message-circle", "Connect Chat Global", "Enable global chat feature.", false, function(v)
		if v then
			if S.Connected or S.Busy then return end
			S.Cancel = false
			S.Start()
		else
			if S.Busy then S.Cancel = true end
			S.Stop()
		end
	end)
	local sensorT = mkSetting(88, "shield-check", "Sensor Username", "Hide your username in chat (avatar stays visible).", S.Sensor, function(v)
		S.Sensor = v and true or false
		-- Render ulang pesan yang sudah tampil agar nama yang disensor
		-- langsung ikut berubah saat pengaturan diganti.
		task.defer(function()
			if S.Connected and S.RefreshSensorRows then
				pcall(S.RefreshSensorRows)
			end
		end)
	end)

	hline(right, 138, 16)
	icon("users", 16, C.Text, right, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(16, 156) })
	label(right, { Position = UDim2.fromOffset(40, 146), Size = UDim2.new(1, -52, 0, 20), Font = Enum.Font.GothamBold,
		Text = "CHAT INFO", TextColor3 = C.Text, TextSize = 12 })

	label(right, { Position = UDim2.fromOffset(16, 172), Size = UDim2.new(1, -90, 0, 20), Text = "Online Users", TextColor3 = C.Muted, TextSize = 12 })
	local onlineDot = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -62, 0, 182), Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = C.Dim, BorderSizePixel = 0 }, right)
	corner(onlineDot, 4)
	local onlineLbl = label(right, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 172), Size = UDim2.fromOffset(44, 20),
		Font = Enum.Font.GothamBold, Text = "0", TextColor3 = C.Text, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right })

	local note = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -12), Size = UDim2.new(1, -28, 0, 44),
		BackgroundColor3 = Color3.fromRGB(18, 18, 19), BorderSizePixel = 0 }, right)
	corner(note, 10)
	new("UIStroke", { Color = PANEL_LINE, Transparency = 0.3, Thickness = 1 }, note)
	icon("info", 16, C.Muted, note, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0) })
	label(note, { Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -44, 1, 0), Text = "Be respectful and follow the rules.",
		TextColor3 = C.Muted, TextSize = 11, TextWrapped = true })

	-- ---------- helpers ----------
	local function setStatus(text, color)
		S.StatusText = text
		local st, col, bg = "OFFLINE", C.Off, Color3.fromRGB(46, 22, 22)
		if color == C.Ok then st, col, bg = "ONLINE", C.Ok, Color3.fromRGB(18, 46, 28)
		elseif color == C.Wait then st, col, bg = "CONNECTING", C.Wait, Color3.fromRGB(48, 40, 16) end
		pillLbl.Text, pillLbl.TextColor3 = st, col
		pill.BackgroundColor3, pillStroke.Color = bg, col
		local detail = (text ~= "Terhubung" and text ~= "Terputus" and text) or nil
		if color == C.Ok then
			subLbl.Text, subLbl.TextColor3 = "Chat and communicate with KINON HUB users.", C.Muted
		elseif detail then
			subLbl.Text, subLbl.TextColor3 = detail, color or C.Muted
		else
			subLbl.Text, subLbl.TextColor3 = "Chat and communicate with KINON HUB users.", C.Muted
		end
		onlineDot.BackgroundColor3 = color == C.Ok and C.Ok or C.Dim
	end
	local function setOnline(n)
		S.Online = n
		onlineLbl.Text = tostring(n)
	end
	local function clean(v, max)
		if type(v) ~= "string" then v = tostring(v or "") end
		v = v:gsub("[%c]", " ")
		if #v > max then v = v:sub(1, max) end
		return v
	end
	local function mask(s)
		s = tostring(s or "?")
		local n = #s
		if n <= 1 then return "*" end
		return s:sub(1, 1) .. string.rep("*", math.max(n - 2, 2)) .. s:sub(-1)
	end
	local function serverNowMs() return os.time() * 1000 + S.Offset end

	local function nearBottom()
		return scroll.CanvasPosition.Y + scroll.AbsoluteWindowSize.Y >= scroll.AbsoluteCanvasSize.Y - 40
	end
	local function toBottom()
		task.defer(function()
			if scroll and scroll.Parent then
				scroll.CanvasPosition = Vector2.new(0, math.max(scroll.AbsoluteCanvasSize.Y, 0))
			end
		end)
	end

	local function isAdminUser(uid)
		return tonumber(uid) == ADMIN_USER_ID
	end
	S.RoleOf = function(uid)
		if isAdminUser(uid) then return "Admin" end
		return "Member"
	end

	-- ---------- popup lintas pengguna ----------
	local SeenAnnouncements = {}
	local LastPollId = nil
	local PollState = nil
	local pollPopup, pollQuestion, pollOptionButtons, pollClose
	local function showAnnouncement(titleText, bodyText)
		local popup = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8),
			Size = UDim2.new(0.82, 0, 0, 82), BackgroundColor3 = Color3.fromRGB(24, 24, 27),
			BorderSizePixel = 0, ZIndex = 90,
		}, rootRow)
		corner(popup, 12)
		new("UIStroke", { Color = Color3.fromRGB(255, 207, 78), Transparency = 0.12, Thickness = 1 }, popup)
		label(popup, { Position = UDim2.fromOffset(12, 7), Size = UDim2.new(1, -42, 0, 20),
			Font = Enum.Font.GothamBold, Text = clean(titleText, 48), TextColor3 = Color3.fromRGB(255, 207, 78), TextSize = 12, ZIndex = 91 })
		label(popup, { Position = UDim2.fromOffset(12, 29), Size = UDim2.new(1, -24, 1, -36),
			Text = clean(bodyText, 260), TextColor3 = C.Text, TextSize = 12, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 91 })
		local close = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -7, 0, 6),
			Size = UDim2.fromOffset(26, 24), BackgroundTransparency = 1, Text = "×", TextColor3 = C.Muted,
			Font = Enum.Font.GothamBold, TextSize = 20, ZIndex = 92 }, popup)
		close.MouseButton1Click:Connect(function() popup:Destroy() end)
		task.delay(10, function() if popup and popup.Parent then popup:Destroy() end end)
	end

	local function updatePollView(votes)
		if not PollState or not pollPopup then return end
		local counts = { 0, 0, 0, 0 }
		if type(votes) == "table" then
			for _, choice in pairs(votes) do
				local n = tonumber(choice)
				if n and n >= 1 and n <= 4 then counts[n] += 1 end
			end
		end
		for i, button in ipairs(pollOptionButtons) do
			local option = PollState.options and PollState.options[i]
			if option then
				button.Visible = true
				button.Text = tostring(option) .. "   ·   " .. tostring(counts[i]) .. " suara"
			else
				button.Visible = false
			end
		end
	end

	local function showPoll(poll)
		if type(poll) ~= "table" or type(poll.options) ~= "table" then return end
		PollState = poll
		if not pollPopup then
			pollPopup = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(0.86, 0, 0, 222), BackgroundColor3 = Color3.fromRGB(18, 18, 20),
				BorderSizePixel = 0, Visible = false, ZIndex = 100 }, rootRow)
			corner(pollPopup, 14)
			new("UIStroke", { Color = Color3.fromRGB(255, 207, 78), Transparency = 0.18, Thickness = 1 }, pollPopup)
			pollQuestion = label(pollPopup, { Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -54, 0, 38),
				Font = Enum.Font.GothamBold, TextColor3 = C.Text, TextSize = 13, TextWrapped = true, ZIndex = 101 })
			pollClose = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 7),
				Size = UDim2.fromOffset(28, 26), BackgroundTransparency = 1, Text = "×", TextColor3 = C.Muted,
				Font = Enum.Font.GothamBold, TextSize = 20, ZIndex = 102 }, pollPopup)
			pollClose.MouseButton1Click:Connect(function() pollPopup.Visible = false end)
			pollOptionButtons = {}
			for i = 1, 4 do
				local idx = i
				local b = new("TextButton", { Position = UDim2.fromOffset(12, 57 + (i - 1) * 37),
					Size = UDim2.new(1, -24, 0, 31), BackgroundColor3 = Color3.fromRGB(34, 34, 38),
					BorderSizePixel = 0, Text = "", TextColor3 = C.Text, Font = Enum.Font.GothamMedium,
					TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = true, Visible = false, ZIndex = 101 }, pollPopup)
				corner(b, 8)
				b.MouseButton1Click:Connect(function()
					if not PollState or not PollState.id or PollState.Voted then return end
					PollState.Voted = true
					task.spawn(function()
						local _, voteErr = fb("PUT", "/pollVotes/" .. tostring(PollState.id) .. "/" .. tostring(Me.UserId), idx)
						if voteErr then
							PollState.Voted = false
							setStatus("Gagal mengirim suara: " .. tostring(voteErr), C.Off)
						else
							setStatus("Suara polling berhasil dikirim", C.Ok)
						end
					end)
				end)
				pollOptionButtons[i] = b
			end
		end
		pollQuestion.Text = clean(poll.question, 100)
		pollPopup.Visible = true
		for i, button in ipairs(pollOptionButtons) do button.Active = not PollState.Voted end
	end

	local function pollAdminFeatures()
		local now = os.clock()
		if not S.LastFeaturePoll or now - S.LastFeaturePoll >= 5 then
			S.LastFeaturePoll = now
			local announcements = fb("GET", "/announcements", nil, "orderBy=%22$key%22&limitToLast=10")
			if not S.AnnSeeded then
				-- pengumuman lama dibersihkan: jangan ditampilkan ulang saat connect
				S.AnnSeeded = true
				if type(announcements) == "table" then
					for key in pairs(announcements) do SeenAnnouncements[key] = true end
					if IS_ADMIN then task.spawn(function() pcall(fb, "DELETE", "/announcements") end) end
					announcements = nil
				end
			end
			if type(announcements) == "table" then
				local keys = {}
				for key in pairs(announcements) do if not SeenAnnouncements[key] then keys[#keys + 1] = key end end
				table.sort(keys)
				local latest = keys[#keys]
				for _, key in ipairs(keys) do SeenAnnouncements[key] = true end
				if latest then
					local item = announcements[latest]
					if type(item) == "table" and isAdminUser(item.uid) then showAnnouncement(item.title or "ANNOUNCEMENT", item.m or "") end
				end
			end
			local activePoll = fb("GET", "/polls/current")
			if type(activePoll) == "table" and isAdminUser(activePoll.uid) and activePoll.id then
				if tostring(activePoll.id) ~= tostring(LastPollId) then
					LastPollId = tostring(activePoll.id)
					activePoll.Voted = false
					local myVote = fb("GET", "/pollVotes/" .. tostring(activePoll.id) .. "/" .. tostring(Me.UserId))
					if myVote ~= nil then activePoll.Voted = true end
					showPoll(activePoll)
				end
				local votes = fb("GET", "/pollVotes/" .. tostring(activePoll.id))
				updatePollView(votes)
			end
		end
		end

	local orderCounter = 0
	local function flagEnabled(value)
		if value == true or value == 1 then return true end
		local normalized = tostring(value or ""):lower()
		return normalized == "true" or normalized == "1" or normalized == "yes"
	end

	local function addRow(key, d)
		local uid = tonumber(d.u) or 0
		local uname, dname = clean(d.n, 32), clean(d.d, 32)
		local role = S.RoleOf(uid)
		-- Baca flag sensor lama dan baru supaya kompatibel dengan pesan yang
		-- sudah tersimpan di Firebase maupun pesan dari versi script berbeda.
		local censored = flagEnabled(d.s) or flagEnabled(d.sensor) or flagEnabled(d.hideAvatar)
		if uid == Me.UserId and S.Sensor then censored = true end
		-- Admin tetap membaca nama asli milik ORANG LAIN; tapi pesan admin sendiri harus ikut tersensor
		-- saat Sensor Username aktif (dulu admin selalu melihat nama asli, jadi sensor terlihat "tidak jalan").
		if censored and (not IS_ADMIN or uid == Me.UserId) then uname, dname = mask(uname), mask(dname) end
		if dname == "" then dname = uname end
		local shownName = role == "Admin" and ADMIN_ALIAS or dname
		local text = clean(d.m, 300)
		if text == "" then return end
		local mine = uid == Me.UserId
		local ts = tonumber(d.t)

		orderCounter += 1
		local row = new("Frame", {
			LayoutOrder = orderCounter, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1, BorderSizePixel = 0,
		}, scroll)
		new("UISizeConstraint", { MinSize = Vector2.new(0, 44) }, row)

		-- Avatar selalu ditampilkan, bahkan saat sensor username aktif.
		-- Sensor hanya menyamarkan teks username/display name.
		do
			local avatar = new("ImageLabel", {
				Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(42, 42),
				BackgroundColor3 = Color3.fromRGB(32, 32, 34), BackgroundTransparency = 0,
				BorderSizePixel = 0,
				Image = uid > 0 and ("rbxthumb://type=AvatarHeadShot&id=" .. uid .. "&w=100&h=100") or "",
				ScaleType = Enum.ScaleType.Crop,
			}, row)
			corner(avatar, 21)
			new("UIStroke", { Color = Color3.fromRGB(80, 80, 82), Transparency = 0.2, Thickness = 1 }, avatar)
		end

		local body = new("Frame", {
			Position = UDim2.fromOffset(54, 0),
			Size = UDim2.new(1, -54, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
		}, row)
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, body)

		local top = new("Frame", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1 }, body)
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5),
			SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center,
		}, top)
		local adminYellow = Color3.fromRGB(255, 207, 78)
		local nameColor = C.Text -- nama semua pengguna tetap putih; hanya title Admin yang kuning
		label(top, {
			LayoutOrder = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
			Font = Enum.Font.GothamBold, Text = shownName, TextSize = 13, TextColor3 = nameColor,
		})
		if role == "Admin" then
			local crown = icon("crown", 14, adminYellow, top, { LayoutOrder = 2, AnchorPoint = Vector2.new(0, 0), Position = UDim2.new() })
			crown.Size = UDim2.fromOffset(14, 14)
		end
		local meta = "\u{00B7} " .. role
		if ts then meta = meta .. " \u{00B7} " .. os.date("%H:%M", math.floor(ts / 1000)) end
		label(top, {
			LayoutOrder = 3, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
			Font = Enum.Font.Gotham, Text = meta, TextColor3 = role == "Admin" and adminYellow or C.Text, TextSize = 11,
		})

		local bubble = new("Frame", {
			LayoutOrder = 2, Size = UDim2.new(0, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundColor3 = mine and Color3.fromRGB(40, 40, 44) or Color3.fromRGB(30, 30, 33), BorderSizePixel = 0,
		}, body)
		corner(bubble, 10)
		new("UIStroke", { Color = Color3.fromRGB(70, 70, 72), Transparency = 0.55, Thickness = 1 }, bubble)
		new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 9) }, bubble)
		local msg = label(bubble, {
			Size = UDim2.new(0, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.XY, Font = Enum.Font.Gotham,
			Text = text, TextColor3 = C.Text, TextSize = 14, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
		})
		new("UISizeConstraint", { MaxSize = Vector2.new(250, math.huge) }, msg)

		local entry = { Key = key, Frame = row, UserId = uid, Censored = censored }
		table.insert(S.Rows, entry)
		while #S.Rows > MAX_ROWS do
			local old = table.remove(S.Rows, 1)
			pcall(function() old.Frame:Destroy() end)
		end
		return entry
	end
	local function clearRows()
		for _, e in ipairs(S.Rows) do pcall(function() e.Frame:Destroy() end) end
		S.Rows, S.Seen = {}, {}
	end

	-- ---------- jaringan ----------
	local function pollMessages(first)
		local data, err = fb("GET", "/chat", nil, "orderBy=%22%24key%22&limitToLast=" .. (first and 40 or 30))
		if err then return false, err end
		if type(data) ~= "table" then return true end
		local keys = {}
		for k in pairs(data) do if not S.Seen[k] then keys[#keys + 1] = k end end
		if #keys == 0 then return true end
		table.sort(keys)
		local stick = first or nearBottom()
		for _, k in ipairs(keys) do
			S.Seen[k] = true
			if type(data[k]) == "table" then pcall(addRow, k, data[k]) end
		end
		emptyLbl.Visible = #S.Rows == 0
		if stick then toBottom() end
		return true
	end

	S.RefreshSensorRows = function()
		if not S.Connected then return end
		clearRows()
		pollMessages(true)
	end

	local function beat()
		local res, err = fb("PUT", "/presence/" .. Me.UserId, { n = Me.Name, t = { [".sv"] = "timestamp" } })
		if err then return false, err end
		if type(res) == "table" and tonumber(res.t) then S.Offset = tonumber(res.t) - os.time() * 1000 end
		local all = fb("GET", "/presence")
		if type(all) == "table" then
			local now, n = serverNowMs(), 0
			for _, p in pairs(all) do
				if type(p) == "table" and tonumber(p.t) and now - tonumber(p.t) <= ONLINE_WINDOW then n += 1 end
			end
			setOnline(math.max(n, 1))
		end
		return true
	end

	local function disconnect(silent)
		if not S.Connected then return end
		S.Connected = false
		S.Gen += 1
		task.spawn(function() pcall(fb, "DELETE", "/presence/" .. Me.UserId) end)
		if not silent then
			setStatus("Terputus", C.Off)
			setOnline(0)
			connectT.Set(false)
			emptyLbl.Text = "Belum terhubung.\nNyalakan \"Connect Chat Global\"."
			clearRows()
			emptyLbl.Visible = true
		end
	end

	local function connect()
		if S.Connected or S.Busy then return end
		if not httpReq then
			setStatus("Executor tidak mendukung request()", C.Off)
			connectT.Set(false)
			return
		end
		S.Busy = true
		setStatus("Menghubungkan...", C.Wait)
		task.spawn(function()
			local ok, err = beat()
			if S.Cancel then
				S.Cancel, S.Busy = false, false
				pcall(fb, "DELETE", "/presence/" .. Me.UserId)
				setStatus("Terputus", C.Off)
				setOnline(0)
				return
			end
			if not ok then
				S.Busy = false
				setStatus("Gagal: " .. tostring(err), C.Off)
				connectT.Set(false)
				return
			end
			S.Connected = true
			S.Busy = false
			S.Gen += 1
			local gen = S.Gen
			clearRows()
			emptyLbl.Text = "Belum ada pesan. Mulai ngobrol!"
			emptyLbl.Visible = true
			setStatus("Terhubung", C.Ok)
			pollMessages(true)
			pcall(pollAdminFeatures)
			local lastBeat = os.clock()
			local fails = 0
			while S.Connected and S.Gen == gen and not unloaded do
				task.wait(POLL_EVERY)
				if not (S.Connected and S.Gen == gen) or unloaded then break end
				local okp, perr = pollMessages(false)
				pcall(pollAdminFeatures)
				if okp then
					fails = 0
					if S.StatusText ~= "Terhubung" then setStatus("Terhubung", C.Ok) end
				else
					fails += 1
					if fails >= 2 then setStatus("Koneksi bermasalah: " .. tostring(perr), C.Wait) end
				end
				if os.clock() - lastBeat >= BEAT_EVERY then
					lastBeat = os.clock()
					pcall(beat)
				end
			end
		end)
	end

	local function sendMessage()
		local text = clean(input.Text, MAX_LEN):gsub("^%s+", ""):gsub("%s+$", "")
		if text == "" then return end
		if not S.Connected then
			setStatus("Connect dulu sebelum kirim pesan", C.Wait)
			return
		end
		if os.clock() - S.LastSend < SEND_GAP then return end
		S.LastSend = os.clock()
		input.Text = ""
		task.spawn(function()
			local sens = S.Sensor
			local _, err = fb("POST", "/chat", {
				u = Me.UserId,
				-- Simpan nama asli supaya admin dapat melihat nama asli saat pesan disensor.
				-- Pengguna lain tetap melihat hasil sensor sesuai pengaturan pengirim.
				n = Me.Name,
				d = Me.DisplayName,
				s = sens and true or false,
				sensor = sens and true or false,
				hideAvatar = sens and true or false,
				m = text, t = { [".sv"] = "timestamp" },
			})
			if err then
				setStatus("Gagal kirim: " .. tostring(err), C.Off)
				return
			end
			pcall(pollMessages, false)
			toBottom()
		end)
	end

	-- tombol & event
	S.Start, S.Stop = connect, function() disconnect() end
	track(downBtn.MouseButton1Click:Connect(function() toBottom() end))
	track(scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		downBtn.Visible = #S.Rows > 0 and not nearBottom()
	end))
	track(sendBtn.MouseButton1Click:Connect(sendMessage))
	track(input.FocusLost:Connect(function(enter)
		if enter then sendMessage(); input:CaptureFocus() end
	end))
	track(sendBtn.MouseEnter:Connect(function() sendBtn.BackgroundColor3 = Color3.fromRGB(200, 200, 205) end))
	track(sendBtn.MouseLeave:Connect(function() sendBtn.BackgroundColor3 = C.Accent end))

	-- ===== LIVE STATS + TOP EXECUTIONS (di bawah panel chat) =====
	do
		local STATS_BASE = "https://statistik-live-default-rtdb.asia-southeast1.firebasedatabase.app/kinon_hub"
		local STATS = "/stats"
		local function sfb(method, path, body, query)
			if not httpReq then return nil, "executor tidak punya request()" end
			local url = STATS_BASE .. path .. ".json" .. (query and ("?" .. query) or "")
			local ok, res = pcall(httpReq, {
				Url = url, Method = method,
				Headers = { ["Content-Type"] = "application/json" },
				Body = body ~= nil and HttpService:JSONEncode(body) or nil,
			})
			if not ok or type(res) ~= "table" then return nil, tostring(res) end
			local code = tonumber(res.StatusCode or res.Status) or 0
			if code < 200 or code >= 300 then return nil, "HTTP " .. tostring(code) end
			local raw = res.Body
			if raw == nil or raw == "" or raw == "null" then return nil, nil end
			local okj, data = pcall(HttpService.JSONDecode, HttpService, raw)
			if not okj then return nil, "respon rusak" end
			return data, nil
		end
		local SESSION = HttpService:GenerateGUID(false)
		local cardFrame = rootRow.Parent
		local W = { range = "7d", busy = false }

		local function utcDate(t) return os.date("!%Y-%m-%d", t) end
		local function utcHour(t) return os.date("!%H", t) end
		local function fmt(v)
			local n = math.max(0, math.floor(tonumber(v) or 0))
			local s = tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse()
			if s:sub(1, 1) == "," then s = s:sub(2) end
			return s
		end
		local function incr(path) sfb("PUT", STATS .. path, { [".sv"] = { increment = 1 } }) end

		local executor = "Unknown"
		pcall(function()
			if identifyexecutor then
				local e = identifyexecutor()
				if type(e) == "string" and e ~= "" then executor = e:gsub("[^%w%._%-%s]", ""):sub(1, 32) end
			end
		end)

		-- hitung eksekusi + presence
		task.spawn(function()
			if not httpReq then return end
			local now = os.time()
			local day, hour = utcDate(now), utcHour(now)
			incr("/executions")
			incr("/daily/" .. day)
			incr("/hourly/" .. day .. "/" .. hour)
			incr("/users/" .. Me.UserId .. "/count")
			sfb("PATCH", STATS .. "/users/" .. Me.UserId, { n = Me.Name, t = now })
		end)
		task.spawn(function()
			if not httpReq then return end
			local path = STATS .. "/live/" .. SESSION
			while not unloaded do
				sfb("PUT", path, { last_seen = os.time(), executor = executor })
				task.wait(15)
			end
			sfb("DELETE", path)
		end)

		-- ---------- UI ----------
		local headRow = card:row(24)
		label(headRow, { Position = UDim2.fromOffset(2, 0), Size = UDim2.new(1, -4, 0, 20), Font = Enum.Font.GothamBold,
			Text = "LIVE STATS", TextColor3 = C.Text, TextSize = 13 })
		hline(headRow, 23, 0)

		local heroRow = card:row(88)
		local hero = panel(heroRow, { Size = UDim2.fromScale(1, 1) })
		label(hero, { Position = UDim2.fromOffset(14, 9), Size = UDim2.new(0.6, -14, 0, 16), Font = Enum.Font.GothamBold,
			Text = "TOTAL EXECUTIONS", TextColor3 = C.Muted, TextSize = 10 })
		W.updated = label(hero, { Position = UDim2.new(1, -150, 0, 9), Size = UDim2.fromOffset(136, 16),
			TextXAlignment = Enum.TextXAlignment.Right, Text = "Updated --:--", TextColor3 = C.Muted, TextSize = 10 })
		W.total = label(hero, { Position = UDim2.fromOffset(14, 28), Size = UDim2.new(0.6, -14, 0, 38), Font = Enum.Font.GothamBold,
			Text = "--", TextColor3 = C.Text, TextSize = 30 })
		hline(hero, 70, 14)
		label(hero, { Position = UDim2.fromOffset(14, 70), Size = UDim2.new(0.6, -14, 0, 16), Text = "Semua pengguna Kinon Hub",
			TextColor3 = C.Muted, TextSize = 10 })
		local pillS = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 34), Size = UDim2.fromOffset(132, 26),
			BackgroundColor3 = Color3.fromRGB(24, 24, 27), BorderSizePixel = 0 }, hero)
		corner(pillS, 13)
		new("UIStroke", { Color = PANEL_LINE, Transparency = 0.2, Thickness = 1 }, pillS)
		local dotS = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, 0), Size = UDim2.fromOffset(7, 7),
			BackgroundColor3 = C.Dim, BorderSizePixel = 0 }, pillS)
		corner(dotS, 4)
		W.pill = label(pillS, { Position = UDim2.fromOffset(25, 0), Size = UDim2.new(1, -28, 1, 0), Font = Enum.Font.GothamBold,
			Text = "0 ONLINE", TextColor3 = C.Text, TextSize = 10 })

		local metricsRow = card:row(60)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder }, metricsRow)
		local function metric(order, title)
			local m = panel(metricsRow, { LayoutOrder = order, Size = UDim2.new(1 / 3, -6, 1, 0) })
			label(m, { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 14), Font = Enum.Font.GothamBold,
				Text = title, TextColor3 = C.Muted, TextSize = 9, TextTruncate = Enum.TextTruncate.AtEnd })
			return label(m, { Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -24, 0, 24), Font = Enum.Font.GothamBold,
				Text = "--", TextColor3 = C.Text, TextSize = 16, TextTruncate = Enum.TextTruncate.AtEnd })
		end
		W.live = metric(1, "LIVE PLAYERS")
		W.topEx = metric(2, "TOP EXECUTOR")
		W.topExN = metric(3, "EXECUTOR SESSIONS")

		local rangeRow = card:row(32)
		local rangeBar = panel(rangeRow, { Size = UDim2.fromScale(1, 1) })
		W.rangeBtns = {}
		local function setRangeUI()
			for key, b in pairs(W.rangeBtns) do
				local on = key == W.range
				b.BackgroundColor3 = on and C.Accent or Color3.fromRGB(14, 14, 15)
				b.TextColor3 = on and Color3.fromRGB(12, 12, 14) or C.Muted
			end
		end
		for i, key in ipairs({ "24h", "7d", "30d" }) do
			local b = new("TextButton", { AutoButtonColor = false, BorderSizePixel = 0, Text = key, Font = Enum.Font.GothamBold, TextSize = 11,
				Position = UDim2.new((i - 1) / 3, 3, 0, 3), Size = UDim2.new(1 / 3, -6, 1, -6), BackgroundColor3 = Color3.fromRGB(14, 14, 15) }, rangeBar)
			corner(b, 8)
			W.rangeBtns[key] = b
		end
		setRangeUI()

		local chartRow = card:row(176)
		local chartP = panel(chartRow, { Size = UDim2.fromScale(1, 1) })
		label(chartP, { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(0.5, -14, 0, 18), Font = Enum.Font.GothamBold,
			Text = "Executions", TextColor3 = C.Text, TextSize = 12 })
		W.chartMeta = label(chartP, { Position = UDim2.new(1, -164, 0, 8), Size = UDim2.fromOffset(150, 18),
			TextXAlignment = Enum.TextXAlignment.Right, Text = "per day", TextColor3 = C.Muted, TextSize = 10 })
		hline(chartP, 30, 14)
		local plot = new("Frame", { Position = UDim2.fromOffset(14, 38), Size = UDim2.new(1, -28, 0, 100), BackgroundTransparency = 1 }, chartP)
		for i = 0, 3 do
			new("Frame", { Position = UDim2.new(0, 0, i / 3, 0), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = PANEL_LINE,
				BackgroundTransparency = 0.6, BorderSizePixel = 0 }, plot)
		end
		W.bars = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, plot)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3),
			HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, W.bars)
		W.axis = new("Frame", { Position = UDim2.fromOffset(14, 142), Size = UDim2.new(1, -28, 0, 16), BackgroundTransparency = 1 }, chartP)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3),
			HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, W.axis)
		W.chartSum = label(chartP, { Position = UDim2.new(0, 14, 1, -18), Size = UDim2.new(1, -28, 0, 14), Text = "0 total",
			TextColor3 = C.Muted, TextSize = 9 })

		local topRow = card:row(436)
		local topP = panel(topRow, { Size = UDim2.fromScale(1, 1) })
		icon("crown", 16, C.Text, topP, { Position = UDim2.fromOffset(14, 14) })
		label(topP, { Position = UDim2.fromOffset(38, 8), Size = UDim2.new(0.6, -38, 0, 28), Font = Enum.Font.GothamBold,
			Text = "TOP EXECUTIONS", TextColor3 = C.Text, TextSize = 13 })
		label(topP, { Position = UDim2.new(1, -114, 0, 8), Size = UDim2.fromOffset(100, 28), TextXAlignment = Enum.TextXAlignment.Right,
			Text = "Top 10", TextColor3 = C.Muted, TextSize = 10 })
		hline(topP, 44, 0)
		W.topRows = {}
		local ROWH = 38
		for i = 1, 10 do
			local y = 46 + (i - 1) * ROWH
			local r = new("Frame", { Position = UDim2.fromOffset(6, y), Size = UDim2.new(1, -12, 0, ROWH - 2), BackgroundTransparency = 1,
				BackgroundColor3 = Color3.fromRGB(30, 30, 34), BorderSizePixel = 0 }, topP)
			corner(r, 8)
			if i <= 3 then r.BackgroundTransparency = 0.45 end
			local badge = new("Frame", { Position = UDim2.fromOffset(8, 7), Size = UDim2.fromOffset(22, 22),
				BackgroundColor3 = i <= 3 and C.Accent or Color3.fromRGB(34, 34, 38), BorderSizePixel = 0 }, r)
			corner(badge, 11)
			label(badge, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBold,
				Text = tostring(i), TextColor3 = i <= 3 and Color3.fromRGB(12, 12, 14) or C.Muted, TextSize = 11 })
			local av = new("ImageLabel", { Position = UDim2.fromOffset(40, 4), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromRGB(30, 30, 34),
				BorderSizePixel = 0, Image = "", ScaleType = Enum.ScaleType.Crop }, r)
			corner(av, 14)
			new("UIStroke", { Color = PANEL_LINE, Transparency = 0.3, Thickness = 1 }, av)
			local nm = label(r, { Position = UDim2.fromOffset(78, 0), Size = UDim2.new(1, -170, 1, 0), Font = Enum.Font.GothamMedium,
				Text = "-", TextColor3 = C.Muted, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd })
			local cnt = label(r, { Position = UDim2.new(1, -92, 0, 0), Size = UDim2.fromOffset(84, ROWH - 2), Font = Enum.Font.GothamBold,
				TextXAlignment = Enum.TextXAlignment.Right, Text = "-", TextColor3 = C.Muted, TextSize = 12 })
			if i < 10 and i > 3 then hline(topP, y + ROWH - 1, 14) end
			W.topRows[i] = { av = av, nm = nm, cnt = cnt }
		end

		-- ---------- data ----------
		local function drawChart(values, labels, range)
			for _, ch in ipairs(W.bars:GetChildren()) do if ch:IsA("GuiObject") then ch:Destroy() end end
			for _, ch in ipairs(W.axis:GetChildren()) do if ch:IsA("GuiObject") then ch:Destroy() end end
			local maxV, sum = 1, 0
			for _, v in ipairs(values) do
				v = math.max(0, tonumber(v) or 0)
				maxV, sum = math.max(maxV, v), sum + v
			end
			W.chartMeta.Text = range == "24h" and "per 2 jam" or "per hari"
			W.chartSum.Text = fmt(sum) .. " total"
			local n = math.max(1, #values)
			for i, v in ipairs(values) do
				local slot = new("Frame", { LayoutOrder = i, Size = UDim2.new(1 / n, -3, 1, 0), BackgroundTransparency = 1 }, W.bars)
				local h = math.max(3, math.floor((math.max(0, tonumber(v) or 0) / maxV) * 96))
				local bar = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(0.56, 0, 0, h),
					BackgroundColor3 = Color3.fromRGB(225, 225, 232), BorderSizePixel = 0 }, slot)
				corner(bar, 3)
				local ax = new("Frame", { LayoutOrder = i, Size = UDim2.new(1 / n, -3, 1, 0), BackgroundTransparency = 1 }, W.axis)
				label(ax, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Text = tostring(labels[i] or ""),
					TextColor3 = C.Muted, TextSize = n > 14 and 8 or 9, TextTruncate = Enum.TextTruncate.AtEnd })
			end
		end

		local function fetchTop()
			local data, err = sfb("GET", STATS .. "/users", nil, "orderBy=%22count%22&limitToLast=10")
			if err then data, err = sfb("GET", STATS .. "/users") end
			local list = {}
			if type(data) == "table" then
				for uid, v in pairs(data) do
					if type(v) == "table" then
						local c = tonumber(v.count) or 0
						if c > 0 then list[#list + 1] = { uid = tonumber(uid), name = tostring(v.n or "?"), count = c } end
					end
				end
			end
			table.sort(list, function(a, b) return a.count > b.count end)
			while #list > 10 do table.remove(list) end
			return list, err
		end

		local function drawTop(list)
			for i = 1, 10 do
				local row, e = W.topRows[i], list[i]
				if e then
					row.nm.Text = mask(e.name)
					row.nm.TextColor3 = C.Text
					row.cnt.Text = fmt(e.count) .. "x"
					row.cnt.TextColor3 = C.Text
					if e.uid then row.av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. e.uid .. "&w=100&h=100" end
				else
					row.nm.Text, row.nm.TextColor3 = "-", C.Muted
					row.cnt.Text, row.cnt.TextColor3 = "-", C.Muted
					row.av.Image = ""
				end
			end
		end

		local function refreshStats()
			if W.busy then return end
			W.busy = true
			local now, anyOk = os.time(), false
			local function get(path, q)
				local d, e = sfb("GET", STATS .. path, nil, q)
				if not e then anyOk = true end
				return d
			end
			local total = tonumber(get("/executions")) or 0
			local liveData = get("/live")
			local daily = get("/daily")
			if type(daily) ~= "table" then daily = {} end
			local live, execCount = 0, {}
			if type(liveData) == "table" then
				for _, en in pairs(liveData) do
					if type(en) == "table" and now - (tonumber(en.last_seen) or 0) <= 45 then
						live += 1
						local ex = tostring(en.executor or "Unknown")
						execCount[ex] = (execCount[ex] or 0) + 1
					end
				end
			end
			local topName, topN = "-", 0
			for name, c in pairs(execCount) do
				if c > topN then topName, topN = name, c end
			end

			local range = W.range
			local chart, labels = {}, {}
			if range == "24h" then
				local curH = math.floor(now / 3600)
				local first = curH - 23
				local byDay = {}
				for h = first, curH do
					local dk = utcDate(h * 3600)
					if byDay[dk] == nil then
						local d = get("/hourly/" .. dk)
						byDay[dk] = type(d) == "table" and d or {}
					end
				end
				for g = 0, 11 do
					local h1 = first + g * 2
					local s1, s2 = h1 * 3600, (h1 + 1) * 3600
					local d1, d2 = byDay[utcDate(s1)] or {}, byDay[utcDate(s2)] or {}
					chart[#chart + 1] = (tonumber(d1[utcHour(s1)]) or 0) + (tonumber(d2[utcHour(s2)]) or 0)
					labels[#labels + 1] = utcHour(s1)
				end
			elseif range == "30d" then
				for g = 14, 0, -1 do
					local a = now - (g * 2 + 1) * 86400
					local b = a + 86400
					chart[#chart + 1] = (tonumber(daily[utcDate(a)]) or 0) + (tonumber(daily[utcDate(b)]) or 0)
					labels[#labels + 1] = os.date("!%d", b)
				end
			else
				for off = 6, 0, -1 do
					local st = now - off * 86400
					chart[#chart + 1] = tonumber(daily[utcDate(st)]) or 0
					labels[#labels + 1] = os.date("!%a", st)
				end
			end
			local top, topErr = fetchTop()
			if not topErr then anyOk = true end
			W.busy = false

			if not anyOk then
				W.updated.Text = "Firebase tidak tersedia"
				W.pill.Text = "OFFLINE"
				dotS.BackgroundColor3 = C.Off
				return
			end
			W.total.Text = fmt(total)
			W.updated.Text = "Updated " .. os.date("%H:%M")
			W.pill.Text = fmt(live) .. " ONLINE"
			dotS.BackgroundColor3 = live > 0 and C.Ok or C.Dim
			W.live.Text = fmt(live)
			W.topEx.Text = topName
			W.topExN.Text = fmt(topN)
			drawChart(chart, labels, range)
			drawTop(top)
		end

		for key, b in pairs(W.rangeBtns) do
			track(b.MouseButton1Click:Connect(function()
				W.range = key
				setRangeUI()
				task.spawn(function() pcall(refreshStats) end)
			end))
		end

		task.spawn(function()
			task.wait(2)
			while not unloaded do
				if cardFrame and cardFrame.Parent ~= nil then pcall(refreshStats); W.busy = false end
				for _ = 1, 25 do
					if unloaded then return end
					task.wait(1)
				end
			end
		end)
	end

	State.ChatObj = { Destroy = function() disconnect(true) end }
end, function(e) return debug.traceback(tostring(e)) end)
if not __chatOk then warn("[KINON CHAT] " .. tostring(__chatErr)) end
end

State.HighCamera = { Enabled = false, Distance = 25, FOV = 120, Height = 10 }
State.HighCamObj = (function()
	local H = State.HighCamera
	local obj = {}
	local active = false
	local def = { fov = 70, minZ = 0.5, maxZ = 128 }
	local BIND = "VDHighCamera"

	local function apply()
		if unloaded then return end
		local c = workspace.CurrentCamera
		if not c or State.CameraBusy() then return end
		c.FieldOfView = H.FOV
		local d = H.Distance
		LP.CameraMaxZoomDistance = d + 0.5
		LP.CameraMinZoomDistance = math.max(0.1, d - 0.5)
		c.CFrame = c.CFrame + Vector3.new(0, H.Height, 0)
	end

	function obj:Refresh()
		local want = H.Enabled and State.CameraSettings.Enabled == true and not unloaded
		if want == active then return end
		active = want
		if want then
			local c = workspace.CurrentCamera
			if c then def.fov = c.FieldOfView end
			def.minZ = LP.CameraMinZoomDistance
			def.maxZ = LP.CameraMaxZoomDistance
			RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 1, apply)
		else
			pcall(function() RunService:UnbindFromRenderStep(BIND) end)
			local c = workspace.CurrentCamera
			if c then c.FieldOfView = def.fov end
			LP.CameraMaxZoomDistance = def.maxZ
			LP.CameraMinZoomDistance = def.minZ
		end
	end

	function obj:SetEnabled(on)
		H.Enabled = on == true
		obj:Refresh()
	end

	return obj
end)()

do
	local s = State.CameraSettings
	local cam = State.CameraObj
	local card = addCard(9, "camera", "Camera Settings", "Turn ON, then tick options", "CameraSettings")
	addCheckbox(card, "Unlimited Zoom", "scan",
		function() return s.ZoomOn end,
		function(v) s.ZoomOn = v; cam:Sync() end)
	addSlider(card, "Max Zoom", "ruler", 50, 2000,
		function() return math.clamp(math.floor(tonumber(s.Zoom) or 1000), 50, 2000) end,
		function(v) s.Zoom = v; cam:Sync() end)
	addCheckbox(card, "Custom FOV", "eye",
		function() return s.FOVOn end,
		function(v) s.FOVOn = v; cam:Sync() end)
	addSlider(card, "FOV", "scan", 30, 120,
		function() return math.clamp(math.floor(tonumber(s.FOV) or 70), 30, 120) end,
		function(v) s.FOV = v; cam:Sync() end)
	addCheckbox(card, "Camera Stiffness", "gauge",
		function() return s.StiffOn end,
		function(v) s.StiffOn = v; cam:Sync() end)
	addSlider(card, "Stiffness", "gauge", 1, 10,
		function() return math.clamp(math.floor(tonumber(s.Stiff) or 3), 1, 10) end,
		function(v) s.Stiff = v end)
	addCheckbox(card, "Stretch", "arrow-down",
		function() return s.StretchOn end,
		function(v) s.StretchOn = v; cam:Sync() end)
	addSlider(card, "Stretch Level", "arrow-down", 1, 10,
		function() return math.clamp(math.floor(tonumber(s.Stretch) or 5), 1, 10) end,
		function(v) s.Stretch = v end)

	local hs = State.HighCamera
	local hc = State.HighCamObj
	addCheckbox(card, "High Camera", "camera",
		function() return hs.Enabled end,
		function(v) hc:SetEnabled(v) end)
	addSlider(card, "High Camera Distance", "ruler", 1, 60,
		function() return math.clamp(math.floor(tonumber(hs.Distance) or 25), 1, 60) end,
		function(v) hs.Distance = v end)
	addSlider(card, "High Camera FOV", "scan", 50, 120,
		function() return math.clamp(math.floor(tonumber(hs.FOV) or 120), 50, 120) end,
		function(v) hs.FOV = v end)
	addSlider(card, "High Camera Height", "arrow-up", -10, 40,
		function() return math.clamp(math.floor(tonumber(hs.Height) or 10), -10, 40) end,
		function(v) hs.Height = v end)
end


end

local KinonUIGui, KinonUIDestroy = KinonBuildUI(KinonBuildFeatures)

local function unload()
	if unloaded then return end
	unloaded = true
	Parry.Enabled = false
	pcall(function() State.PlayerESPObj:Stop() end)
	pcall(function() State.WorldESPObj:Stop() end)
	pcall(function() State.PerfObj:Stop() end)
	pcall(function() State.SkipObj:Destroy() end)
	pcall(function() State.ChatObj:Destroy() end)
	pcall(function() State.CameraObj:Destroy() end)
	pcall(function() State.TOFObj:Destroy() end)
	pcall(function() State.DestroyMarks() end)
	pcall(function() State.SpectatorCounter.Stop() end)
	pcall(function() State.InfoTextObj.Destroy() end)
	pcall(function() State.HitAreaObj:Destroy() end)
	pcall(function() State.FlashObj:Destroy() end)
	pcall(function() State.NoSlow.K = false; State.NoSlow.S = false end)
	pcall(function()
		for _, handler in pairs(State.UtilityHandlers) do handler(false) end
	end)
	pcall(function() State.HighCamObj:SetEnabled(false) end)
	pcall(function() State.SpearObj.Destroy() end)
	pcall(function() State.SilentChain.Destroy() end)
	pcall(function() State.SpearAimlock.Destroy() end)
	pcall(function() State.StunObj.Destroy() end)
	pcall(function() State.StreamerMode.Destroy() end)
	pcall(function() State.Moonwalk.Destroy() end)
	pcall(function() State.ShieldObj.Destroy() end)
	pcall(function() State.LagObj.Destroy() end)
	pcall(function() State.TofInstantObj:Destroy() end)
	pcall(function() State.SpearInstantObj:Destroy() end)
	pcall(function() State.CDPanelObj.Destroy() end)
	pcall(function() EdgeMods.Destroy() end)
	pcall(function() EdgeDodge.Destroy() end)

	for _, conn in ipairs(connections) do pcall(function() conn:Disconnect() end) end
	table.clear(connections)
	if KinonUIDestroy then pcall(KinonUIDestroy) end

	local shared = _G.KINON_AutoParryShortcut
	if type(shared) == "table" then
		for _, k in ipairs({ "InputConn", "EndConn", "TouchMoveConn" }) do
			if shared[k] then pcall(function() shared[k]:Disconnect() end); shared[k] = nil end
		end
		if shared.Gui then pcall(function() shared.Gui:Destroy() end); shared.Gui = nil end
	end

	clearParryCircle()
	if Gui then Gui:Destroy() end
	if _G.KinonHubBetaUnload == unload then _G.KinonHubBetaUnload = nil end
end
_G.KinonHubBetaUnload = unload
