local ADDON, GC = ...
_G.GoblinCommentary = GC

local defaults = {
    chatty = 2,        -- 1 = only big moments, 2 = normal, 3 = comments on everything
    locked = false,
    muted = false,
    hidden = false,
    mood = 50,
    point = nil,
    -- reactions
    reactDeathLevel = true, -- comment on deaths and level-ups
    vendorTips = true,
    idleChatter = true,
    sound = true,           -- loot-toast sound on big moments
    quietCombat = true,     -- hold comments during combat, catch up afterwards
    quietInstance = true,   -- hold comments in dungeons, raids, arenas and battlegrounds
    welcomed = false,       -- first-run message shown
    -- appearance
    idleEmotes = true,
    use2D = false,
    scale = 1,
    camDist = 2.9,
    nudge = { 0, 0 },
    bubbleTime = 1,         -- multiplier on how long the bubble stays up
    showTitle = true,       -- his rank under the mood bar
    stats = { loots = 0, greys = 0, epics = 0, copper = 0, bestQuality = -1, bestLink = nil, pokes = 0, bribes = 0,
              cut = 0, rank = 1 },  -- cut: his pretend savings in copper (may be fractional)
}

-- Per-session state (not saved)
local session = { counts = {}, dry = 0, lastCommentAt = 0, lastLine = {}, decks = {}, placeSaid = {}, lastPlaceAt = 0 }

-- What happened while he was keeping quiet, for the catch-up line
local held = { loots = 0, greys = 0, copper = 0, bestQuality = -1, best = nil, bestPrice = 0 }

local QUALITY_MOOD   = { [0] = -3, [1] = -1, [2] = 4, [3] = 12, [4] = 30, [5] = 50, [6] = 50, [7] = 10 }
local CHANCE         = { [1] = 0, [2] = 0.35, [3] = 1 }
local COOLDOWN       = { [1] = 0, [2] = 12, [3] = 3 }
local REPEAT_MARKS   = { [10] = true, [20] = true, [40] = true, [80] = true, [100] = true, [200] = true, [500] = true }
local DROUGHT_MARKS  = { [15] = true, [30] = true, [50] = true, [75] = true, [100] = true }

local function copyDefaults(src, dst)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            copyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

----------------------------------------------------------------------
-- Turn Blizzard's localized format strings into Lua patterns
----------------------------------------------------------------------
local function toPattern(fmt)
    if not fmt then return nil end
    local p = fmt:gsub("[%(%)%.%+%-%*%?%[%]%^%$]", "%%%0")
    -- after escaping, "%1$s" reads "%1%$s"
    p = p:gsub("%%%d%%%$s", "(.+)"):gsub("%%%d%%%$d", "(%%d+)")
    p = p:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
    return "^" .. p .. "$"
end

-- multiple-count variants first so "x5" isn't swallowed by the single version
-- looted = real loot ("You receive loot"); pushed (quest rewards, purchases) and created
-- (crafting) still get comments, but don't pay Grizzik's cut
local LOOT_PATTERNS = {}
for _, name in ipairs({
    "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "LOOT_ITEM_CREATED_SELF_MULTIPLE",
    "LOOT_ITEM_SELF", "LOOT_ITEM_PUSHED_SELF", "LOOT_ITEM_CREATED_SELF",
}) do
    local pat = toPattern(_G[name])
    if pat then table.insert(LOOT_PATTERNS, { pat, name:find("^LOOT_ITEM_SELF") ~= nil }) end
end

local MONEY_PATTERNS = {
    { toPattern(GOLD_AMOUNT) and toPattern(GOLD_AMOUNT):sub(2, -2) or "(%d+) Gold", 10000 },
    { toPattern(SILVER_AMOUNT) and toPattern(SILVER_AMOUNT):sub(2, -2) or "(%d+) Silver", 100 },
    { toPattern(COPPER_AMOUNT) and toPattern(COPPER_AMOUNT):sub(2, -2) or "(%d+) Copper", 1 },
}

-- returns link, quantity, and whether it was real loot
local function parseLoot(msg)
    for _, lp in ipairs(LOOT_PATTERNS) do
        local link, qty = msg:match(lp[1])
        if link and link:find("|H") then return link, tonumber(qty) or 1, lp[2] end
    end
end

-- Only looted coin counts. Some clients send vendor sales, quest gold and mail as
-- "You gained: ..." through the same event; those are skipped.
local LOOT_MONEY_PATTERNS = {}
for _, name in ipairs({ "YOU_LOOT_MONEY", "LOOT_MONEY_SPLIT", "YOU_LOOT_MONEY_GUILD", "LOOT_MONEY_SPLIT_GUILD" }) do
    local pat = toPattern(_G[name])
    if pat then table.insert(LOOT_MONEY_PATTERNS, pat) end
end
if #LOOT_MONEY_PATTERNS == 0 then
    LOOT_MONEY_PATTERNS = { "^You loot ", "^Your share of the loot is " }
end

local function isLootMoney(msg)
    for _, pat in ipairs(LOOT_MONEY_PATTERNS) do
        if msg:find(pat) then return true end
    end
    return false
end

local function parseMoney(msg)
    local total = 0
    for _, mp in ipairs(MONEY_PATTERNS) do
        local n = msg:match(mp[1])
        if n then total = total + tonumber(n) * mp[2] end
    end
    return total
end

local function formatMoney(copper)
    if GetCoinTextureString then return GetCoinTextureString(copper) end
    -- "37g", "1g 5s", "42c": leave out empty parts
    local g, sv, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local parts = {}
    if g > 0 then table.insert(parts, g .. "g") end
    if sv > 0 then table.insert(parts, sv .. "s") end
    if c > 0 or #parts == 0 then table.insert(parts, c .. "c") end
    return table.concat(parts, " ")
end

----------------------------------------------------------------------
-- Talking
----------------------------------------------------------------------
function GC:MoodLabel()
    local m = self.db.mood
    if m >= 85 then return "Ecstatic"
    elseif m >= 65 then return "Giddy"
    elseif m >= 40 then return "Content"
    elseif m >= 20 then return "Grumpy"
    else return "Despairing" end
end

function GC:AdjustMood(delta)
    self.db.mood = math.max(0, math.min(100, self.db.mood + delta))
    if self.UI then self.UI:UpdateMood() end
end

function GC:IsQuiet()
    local db = self.db
    if db.quietCombat and (InCombatLockdown() or UnitAffectingCombat("player")) then return true end
    if db.quietInstance then
        local inside, kind = IsInInstance()
        if inside and kind ~= "none" then return true end
    end
    return false
end

-- Called when combat ends or he leaves an instance: one line summing up what he held back
function GC:CatchUp()
    if self:IsQuiet() then return end
    local nothingHeld = held.loots == 0 and held.copper == 0
    -- a rank-up earned while he kept quiet comes after the recap
    if session.pendingRank then C_Timer.After(nothingHeld and 0.5 or 4, function() self:AnnounceRank() end) end
    if nothingHeld then return end
    local vars = {
        count = held.loots, greys = held.greys, gold = formatMoney(held.copper),
        item = held.best or "nothing worth mentioning",
    }
    local category = held.bestQuality >= 3 and "catchup_good" or "catchup"
    if held.loots == 0 then category = "catchup_money" end
    held.loots, held.greys, held.copper, held.bestQuality, held.best, held.bestPrice = 0, 0, 0, -1, nil, 0
    self:Say(category, vars, { hype = category == "catchup_good" })
end

-- A shuffled deck per category: every line is said once before any repeats,
-- and a new deck never starts with the line that ended the last one.
function GC:DrawLine(category, size)
    if size == 1 then return 1 end
    local deck = session.decks[category]
    if not deck or #deck == 0 or deck.size ~= size then
        deck = { size = size }
        for i = 1, size do deck[i] = i end
        for i = size, 2, -1 do
            local j = math.random(i)
            deck[i], deck[j] = deck[j], deck[i]
        end
        -- cards are drawn from the end; don't open with the line just said
        if deck[size] == session.lastLine[category] then deck[size], deck[1] = deck[1], deck[size] end
        session.decks[category] = deck
    end
    local idx = table.remove(deck)
    session.lastLine[category] = idx
    return idx
end

function GC:Say(category, vars, opts)
    if self.db.muted then return end
    if self:IsQuiet() and not (opts and opts.force) then return end
    local pool = self.Lines[category]
    if not pool or #pool == 0 then return end

    local idx = self:DrawLine(category, #pool)

    vars = vars or {}
    vars.name = vars.name or UnitName("player")
    vars.mood = vars.mood or self:MoodLabel()
    local text = pool[idx]:gsub("{(%w+)}", function(key)
        return vars[key] ~= nil and tostring(vars[key]) or "{" .. key .. "}"
    end)

    session.lastCommentAt = GetTime()
    opts = opts or {}
    opts.category = category
    if self.UI then self.UI:Say(text, opts) end
end

----------------------------------------------------------------------
-- Places: one remark when you arrive somewhere he knows
----------------------------------------------------------------------
local PLACE_GAP      = 60    -- seconds between any two place remarks
local PLACE_COOLDOWN = 1200  -- the same town, dungeon or raid at most every 20 minutes
local ZONE_COOLDOWN  = 3600  -- the same zone at most every hour

function GC:FindPlace()
    local inside, kind = IsInInstance()
    if inside and kind ~= "none" then
        local instanceID = select(8, GetInstanceInfo())
        for key, place in pairs(self.Places) do
            if place.instance and place.instance == instanceID then return key, place end
        end
        return
    end
    local subzone, zone = GetSubZoneText(), GetRealZoneText()
    for key, place in pairs(self.Places) do
        if place.subzone and place.subzone == subzone then return key, place end
    end
    for key, place in pairs(self.Places) do
        if place.zone and place.zone == zone then return key, place end
    end
end

-- why the last arrival got no remark, for /goblin where
local function skipped(why) session.placeWhy = why end

function GC:RemarkOnPlace()
    local db = self.db
    if db.muted then return skipped("muted") end
    if not db.idleChatter then return skipped("idle and place remarks are off") end
    if UnitOnTaxi("player") then return skipped("on a flight") end
    if InCombatLockdown() or UnitAffectingCombat("player") then return skipped("in combat") end
    if UnitIsDeadOrGhost("player") then return skipped("dead") end
    local key, place = self:FindPlace()
    if not key then return skipped("unknown place") end
    local now = GetTime()
    -- arriving in a dungeon or raid always counts, even right after a zone remark
    -- several events fire on one arrival; repeats for the place he just named stay silent
    if key == session.lastPlaceKey and now - session.lastPlaceAt < PLACE_GAP then return end
    if not place.instance and now - session.lastPlaceAt < PLACE_GAP then
        return skipped(("%s: another place remark %ds ago"):format(key, now - session.lastPlaceAt))
    end
    local cooldown = (place.zone and not place.town) and ZONE_COOLDOWN or PLACE_COOLDOWN
    if session.placeSaid[key] and now - session.placeSaid[key] < cooldown then
        return skipped(("%s: already said %d min ago"):format(key, (now - session.placeSaid[key]) / 60))
    end
    skipped(("%s: said a line"):format(key))
    session.placeSaid[key], session.lastPlaceAt, session.lastPlaceKey = now, now, key
    -- one line at a dungeon's door is fine even in quiet mode; he goes quiet after that
    self:Say("place_" .. key, nil, { force = place.instance ~= nil })
end

-- Should we comment on something unremarkable?
function GC:WantsChatter()
    local lvl = self.db.chatty
    if GetTime() - session.lastCommentAt < COOLDOWN[lvl] then return false end
    return math.random() < CHANCE[lvl]
end

----------------------------------------------------------------------
-- Reactions
----------------------------------------------------------------------
local getItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local function sellPrice(link)
    if not getItemInfo then return 0 end
    local price = select(11, getItemInfo(link))
    return type(price) == "number" and price or 0
end

-- Best item: the higher quality wins; between two of the same quality, the one
-- that sells for more (a 7g blue beats a 2g blue)
local function isBetter(quality, price, bestQuality, bestPrice)
    if quality ~= bestQuality then return quality > bestQuality end
    return price > (bestPrice or 0)
end

-- Saves from before v1.4.1 have a best item but no price for it: look it up once
function GC:FillBestPrice()
    local stats = self.db.stats
    if stats.bestPrice or not stats.bestLink or not Item or not Item.CreateFromItemLink then return end
    local item = Item:CreateFromItemLink(stats.bestLink)
    if item:IsItemEmpty() then stats.bestPrice = 0; return end
    item:ContinueOnItemLoad(function()
        if not stats.bestPrice then stats.bestPrice = sellPrice(stats.bestLink) end
    end)
end

-- /goblin debug best <item>: a test best item, kept apart from the real one and
-- never saved. While it's set, loot competes with it instead; "off" or /reload ends it.
function GC:SetTestBest(link)
    if not link then
        session.testBest = nil
        return true
    end
    -- an item link, an item ID (2447) or a name the game has seen ("Peacebloom")
    local _, itemLink, quality = getItemInfo(tonumber(link) or link)
    if not quality then return false end
    session.testBest = { quality = quality, link = itemLink, price = sellPrice(itemLink) }
    return itemLink
end

-- The best item to show: the test one while it's set, otherwise the real one
function GC:BestLink()
    local t = session.testBest
    if t then return t.link .. " |cff808080(test)|r" end
    return self.db.stats.bestLink
end

function GC:React(link, quality, itemID, qty)
    local db, stats = self.db, self.db.stats
    stats.loots = stats.loots + 1
    if quality == 0 then stats.greys = stats.greys + 1 end
    if quality >= 4 then stats.epics = stats.epics + 1 end
    local price = sellPrice(link)
    local test = session.testBest
    if test then
        local better = isBetter(quality, price, test.quality, test.price)
        local was = ("%s (q%d, %s)"):format(test.link, test.quality, formatMoney(test.price))
        if better then test.quality, test.link, test.price = quality, link, price end
        self:Debug(("test best: %s (q%d, %s) %s %s"):format(link, quality, formatMoney(price),
            better and "beats" or "does not beat", was))
    elseif isBetter(quality, price, stats.bestQuality, stats.bestPrice) then
        stats.bestQuality, stats.bestLink, stats.bestPrice = quality, link, price
    end

    self:AdjustMood(QUALITY_MOOD[quality] or 0)

    if quality >= 2 then session.dry = 0 else session.dry = session.dry + 1 end

    if self:IsQuiet() then
        held.loots = held.loots + qty
        if quality == 0 then held.greys = held.greys + qty end
        if isBetter(quality, price, held.bestQuality, held.bestPrice) then
            held.bestQuality, held.best, held.bestPrice = quality, link, price
        end
        return
    end

    -- did this pickup cross a "you've looted N of these" milestone?
    local count = 0
    if itemID then
        local prev = session.counts[itemID] or 0
        local now = prev + qty
        session.counts[itemID] = now
        for mark in pairs(REPEAT_MARKS) do
            if prev < mark and now >= mark and mark > count then count = mark end
        end
    end

    local vars = { item = link, count = count, streak = session.dry }

    if quality >= 5 then
        self:Say("legendary", vars, { hype = true, jackpot = true })
    elseif quality == 4 then
        self:Say("epic", vars, { hype = true, jackpot = true })
    elseif quality == 3 then
        self:Say("rare", vars, { hype = true })
    elseif count > 0 then
        self:Say("repeat_item", vars)
    elseif DROUGHT_MARKS[session.dry] then
        self:Say("drought", vars)
    elseif self:WantsChatter() then
        if quality == 2 then
            self:Say("uncommon", vars)
        elseif db.mood < 25 then
            self:Say("grumpy", vars, { grey = quality == 0 }) -- grumpy about a grey still gets its emote
        else
            self:Say(quality == 0 and "grey" or "common", vars)
        end
    end
end

-- What a vendor pays for one of these (0 if it can't be sold or the client doesn't say)
-- newer clients (like WoW: Forever) only have it as C_Item.GetItemInfo

function GC:OnLoot(link, qty, looted)
    local itemID = tonumber(link:match("item:(%d+)"))
    if not itemID or not Item or not Item.CreateFromItemLink then
        self:CutForItem(link, qty, looted)
        self:React(link, 1, itemID, qty)
        return
    end
    local item = Item:CreateFromItemLink(link)
    if item:IsItemEmpty() then return end
    item:ContinueOnItemLoad(function()
        -- the cut first, so a hiccup in his comment can never cost him money
        self:CutForItem(link, qty, looted)
        self:React(link, item:GetItemQuality() or 1, itemID, qty)
    end)
end

function GC:OnMoney(copper)
    if copper <= 0 then return end
    self.db.stats.copper = self.db.stats.copper + copper
    self:TakeCut(copper, "looted coin")
    if self:IsQuiet() then
        held.copper = held.copper + copper
        return
    end
    local vars = { gold = formatMoney(copper) }
    if copper >= 1000000 then          -- 100g+
        self:AdjustMood(10)
        self:Say("money_big", vars, { hype = true, jackpot = true })
    elseif copper < 100 then
        if self:WantsChatter() then self:Say("money_tiny", vars) end
    else
        self:AdjustMood(1)
        if self:WantsChatter() then self:Say("money", vars) end
    end
end

----------------------------------------------------------------------
-- Grizzik's cut: a pretend share of the coin and vendor value of everything you loot.
-- Nothing leaves your bags; his savings only ever go up and decide his rank.
-- Every promotion comes with a raise. The savings thresholds are scaled to the rates,
-- so a rank still arrives after the same amount of gold earned (5g, 50g, 200g, 500g,
-- 2500g, 5000g, 10000g). Trade Prince is the top: his 20% only grows his savings.
local RANKS = {
    -- savings (copper), title, his rate at this rank
    { 0,        "Unpaid Intern",        0.10 },
    { 5000,     "Street Hustler",       0.11 },  -- 50s
    { 50000,    "Junk Dealer",          0.12 },  -- 5g
    { 230000,   "Booty Bay Shopkeeper", 0.13 },  -- 23g
    { 620000,   "Venture Co. Foreman",  0.14 },  -- 62g: about level 60
    { 3400000,  "Cartel Accountant",    0.15 },  -- 340g
    { 7150000,  "Baron of Booty Bay",   0.16 },  -- 715g
    { 15000000, "Trade Prince",         0.20 },  -- 1500g: ~220 hours of farming at 60
}

local function rankFor(copper)
    local idx = 1
    for i, r in ipairs(RANKS) do
        if copper >= r[1] then idx = i end
    end
    return idx
end

function GC:Rank()
    return RANKS[self.db.stats.rank][2]
end

-- name and savings needed for the next rank, or nil at the top
function GC:NextRank()
    local r = RANKS[self.db.stats.rank + 1]
    if r then return r[2], r[1] end
end

-- savings needed for his current rank
function GC:RankFloor()
    return RANKS[self.db.stats.rank][1]
end

-- his current rate, as a whole percentage
function GC:CutRate()
    return math.floor(RANKS[self.db.stats.rank][3] * 100 + 0.5)
end

function GC:Savings()
    return math.floor(self.db.stats.cut)
end

-- /goblin debug: prints every cut he takes (and skips) to chat
function GC:Debug(msg)
    if self.db.debug then print("|cff808080Goblin debug:|r " .. msg) end
end

function GC:CutForItem(link, qty, looted)
    local each = sellPrice(link)
    local what = link .. (qty > 1 and ("x" .. qty) or "")
    if not looted then return self:Debug(what .. ": not looted (crafted, quest or bought), no cut") end
    if each == 0 then return self:Debug(what .. ": no vendor value, no cut") end
    self:TakeCut(each * qty, what)
end

function GC:TakeCut(copper, source)
    if not copper or copper <= 0 then return end
    local st = self.db.stats
    local rate = RANKS[st.rank][3]
    st.cut = st.cut + copper * rate
    self:Debug(("%s worth %s: took %s (%d%%), savings %s"):format(source or "?", formatMoney(copper),
        formatMoney(math.floor(copper * rate + 0.5)), math.floor(rate * 100 + 0.5), formatMoney(self:Savings())))
    self:CheckRank()
end

-- Straight into his savings, no rate (for /goblin debug addsavings)
function GC:AddSavings(copper)
    local st = self.db.stats
    st.cut = st.cut + copper
    self:Debug(("added %s to his savings, savings %s"):format(formatMoney(copper), formatMoney(self:Savings())))
    self:CheckRank()
end

function GC:CheckRank()
    local st = self.db.stats
    local idx = rankFor(st.cut)
    if idx > st.rank then
        st.rank = idx
        session.pendingRank = true
        -- let the loot line have its moment first; while mails are still coming in,
        -- the mail summary announces it after its own line
        if not session.mailBatch then C_Timer.After(3, function() self:AnnounceRank() end) end
    end
    if self.UI then self.UI:UpdateTitle() end -- the gold bar fills a little
end

-- Auction house sales: gold taken out of a mail the game marks as a sale invoice.
-- Only "seller" invoices count, so gold mailed between alts or friends never does.
local MAIL_BATCH = 3 -- Open All takes one mail after another: one line once it's done

-- One sale mail: { sender, subject, item, buyer, count, money }. A fake one
-- (/goblin debug mail) goes through the same checks but never touches his savings.
function GC:OnSaleMail(mail, fake)
    -- the same mail can be taken through both mail functions, so count it once; the buyer
    -- and stack size keep apart two sales of the same item at the same price
    local key = ("%s|%s|%s|%s|%s|%d"):format(tostring(mail.sender), tostring(mail.subject), tostring(mail.item),
        tostring(mail.buyer), tostring(mail.count), mail.money)
    session.mailSeen = session.mailSeen or {}
    if GetTime() - (session.mailSeen[key] or -100) < 3 then return self:Debug("same mail again, already counted") end
    session.mailSeen[key] = GetTime()
    if fake then
        print(("|cff33ff99Goblin:|r fake mail: %s x%s sold to %s for %s (would pay him %s)"):format(
            tostring(mail.item), tostring(mail.count), tostring(mail.buyer), formatMoney(mail.money),
            formatMoney(math.floor(mail.money * RANKS[self.db.stats.rank][3] + 0.5))))
    end
    -- one line for the whole pile: wait until no mail has come in for a moment
    local batch = session.mailBatch or { count = 0, money = 0 }
    session.mailBatch = batch
    if not fake then
        self:Debug(("sale mail: %s x%s, buyer %s"):format(tostring(mail.item), tostring(mail.count), tostring(mail.buyer)))
        self:TakeCut(mail.money, "auction sale")
    end
    batch.count, batch.money = batch.count + 1, batch.money + mail.money
    local token = {}
    batch.token = token
    C_Timer.After(MAIL_BATCH, function()
        if batch.token ~= token then return end -- another mail came in; its timer will speak
        session.mailBatch = nil
        local many = batch.count > 1
        if not fake then self:AdjustMood(many and 6 or 3) end
        self:Say(many and "auction_sold_many" or "auction_sold", { gold = formatMoney(batch.money), count = batch.count })
        -- a rank-up during the pile waited for this line
        if session.pendingRank then C_Timer.After(4, function() self:AnnounceRank() end) end
    end)
end

local function onTakeMail(index)
    if not GC.db or not GetInboxInvoiceInfo or not GetInboxHeaderInfo then return end
    local invoiceType, itemName, buyer, _, _, _, _, _, _, count = GetInboxInvoiceInfo(index)
    if invoiceType ~= "seller" then return GC:Debug("mail taken: not an auction sale, no cut") end
    local _, _, sender, subject, money = GetInboxHeaderInfo(index)
    if type(money) ~= "number" or money <= 0 then return end
    GC:OnSaleMail({ sender = sender, subject = subject, item = itemName, buyer = buyer, count = count, money = money })
end

-- /goblin debug mail 3 [same]: pretend Open All took that many sale mails, 0.6s apart
local FAKE_SALES = {
    { "Mageweave Cloth", 20, 50000 }, { "Purple Lotus", 5, 30000 }, { "Oil of Immolation", 1, 12000 },
    { "Thick Leather", 10, 24000 }, { "Arcanite Bar", 1, 180000 }, { "Black Lotus", 1, 130000 },
    { "Rugged Leather", 20, 44000 }, { "Dreamfoil", 10, 36000 }, { "Elixir of the Mongoose", 5, 75000 },
    { "Runecloth", 20, 38000 },
}
local FAKE_BUYERS = { "Ann", "Bob", "Cid", "Dee", "Eve", "Fay", "Gus", "Hal", "Ivy", "Jo" }

function GC:FakeMail(n, same)
    for i = 1, n do
        local sale = FAKE_SALES[same and 1 or i]
        local mail = { sender = "Auction House", subject = "Auction successful: " .. sale[1], item = sale[1],
            buyer = FAKE_BUYERS[i], count = sale[2], money = sale[3] }
        C_Timer.After((i - 1) * 0.6, function()
            self:OnSaleMail(mail, true)
            if i == 1 then self:OnSaleMail(mail, true) end -- a double call, which must not count
        end)
    end
end
if TakeInboxMoney then hooksecurefunc("TakeInboxMoney", onTakeMail) end
if AutoLootMailItem then hooksecurefunc("AutoLootMailItem", onTakeMail) end

-- An auction sold or expired. No cut here: the gold isn't yours until you
-- take it out of the mail (onTakeMail above).
-- Newer clients (WoW: Forever included) send an auction event and print the chat line
-- themselves; older ones send a plain system message. Both are heard, and whichever
-- arrives first is the one used from then on, so a sale never counts twice.
local AUCTION_SOLD = toPattern(ERR_AUCTION_SOLD_S) or "^A buyer has been found for your auction of (.+)%.$"
local AUCTION_EXPIRED = toPattern(ERR_AUCTION_EXPIRED_S) or "^Your auction of (.+) has expired%.$"
local AUCTION_BATCH = 2 -- several auctions often sell in the same moment: one line for all of them
local AHN = Enum and Enum.AuctionHouseNotification or {}
local NOTE_SOLD, NOTE_EXPIRED = AHN.AuctionSold or 4, AHN.AuctionExpired or 5

function GC:OnSystemMessage(msg)
    local item = msg:match(AUCTION_SOLD)
    if item then return self:OnAuction("sold", item, "system") end
    item = msg:match(AUCTION_EXPIRED)
    if item then return self:OnAuction("expired", item, "system") end
end

function GC:OnAuctionNotification(note, item, source)
    self:Debug(("auction notification %s (%s)"):format(tostring(note), tostring(item)))
    if note == NOTE_SOLD then
        self:OnAuction("sold", item, source)
    elseif note == NOTE_EXPIRED then
        self:OnAuction("expired", item, source)
    end
end

function GC:OnAuction(kind, item, source)
    session.auctionSource = session.auctionSource or source
    if session.auctionSource ~= source then return end
    item = (type(item) == "string" and item ~= "") and item or "stuff"
    self:Debug(kind == "sold" and ("auction sold: %s (no cut yet, it comes when you take the gold from the mail)"):format(item)
        or ("auction expired: %s"):format(item))
    local batch = session.auctionBatch
    if batch and batch.kind == kind then
        batch.count = batch.count + 1
        return
    end
    batch = { kind = kind, item = item, count = 1 }
    session.auctionBatch = batch
    C_Timer.After(AUCTION_BATCH, function()
        if session.auctionBatch == batch then session.auctionBatch = nil end
        local many = batch.count > 1
        if kind == "sold" then
            self:AdjustMood(many and 4 or 2)
            self:Say(many and "auction_buyer_many" or "auction_buyer", { item = batch.item, count = batch.count })
        else
            self:AdjustMood(many and -3 or -1)
            self:Say(many and "auction_expired_many" or "auction_expired", { item = batch.item, count = batch.count })
        end
    end)
end

-- The big moment; waits for combat or a dungeon to be over (CatchUp calls it again)
function GC:AnnounceRank()
    if not session.pendingRank or self:IsQuiet() then return end
    session.pendingRank = nil
    print(("|cff33ff99Goblin:|r Grizzik is now a |cffffd100%s|r! His savings: %s. His cut: %d%%."):format(
        self:Rank(), formatMoney(self:Savings()), self:CutRate()))
    self:AdjustMood(25)
    self:Say("rank_" .. self.db.stats.rank, nil, { hype = true, jackpot = true, force = true })
end

----------------------------------------------------------------------
-- Shared helpers (slash commands + options panel)
----------------------------------------------------------------------
GC.defaults = defaults
GC.FormatMoney = formatMoney

-- Pokes: every click counts, he only answers when he isn't already talking
local POKE_MARKS = { [10] = true, [25] = true, [50] = true, [100] = true, [250] = true, [500] = true, [1000] = true }
local POKE_RANKS = {
    { 1000, "Booty Bay's Most Wanted" },
    { 500, "Banned from Booty Bay" },
    { 250, "Banned from the Auction House" },
    { 100, "HR has been notified" },
    { 50, "Serial poker" },
    { 10, "Mildly annoying" },
    { 1, "Curious" },
    { 0, "Model client" },
}

function GC:PokeRank()
    local n = self.db.stats.pokes
    for _, r in ipairs(POKE_RANKS) do
        if n >= r[1] then return r[2] end
    end
end

function GC:Poke(canTalk)
    local st = self.db.stats
    st.pokes = st.pokes + 1
    self:AdjustMood(-1) -- nobody likes being poked
    if POKE_MARKS[st.pokes] then
        self:Say("poke_milestone", { count = st.pokes, rank = self:PokeRank() })
    elseif canTalk then
        self:Say("poke")
    end
end

-- Bribe: back to Content if he's down; if he's already happy he just pockets it
function GC:Bribe()
    local st = self.db.stats
    st.bribes = st.bribes + 1
    if self.db.mood >= 65 then
        self:Say("bribe_happy", nil, { force = true })
    else
        self:AdjustMood(50 - self.db.mood)
        self:Say("bribe", nil, { force = true })
    end
end

----------------------------------------------------------------------
-- Demo mode: a scripted show with real items, for screenshots and GIFs.
-- Doesn't touch stats; mood is put back afterwards.
----------------------------------------------------------------------
-- Candidate items per quality: item quality can differ per client (Arcanite Reaper is blue
-- in WoW: Forever), so the demo uses the first candidate that really has the wanted quality.
local DEMO_ITEMS = {
    [0] = { 4865, 3300, 4867, 2589 },               -- Ruined Pelt, Rabbit's Foot, Broken Scorpid Leg, (Linen Cloth)
    [4] = { 17076, 19364, 12640, 18832, 12784 },    -- Bonereaver's Edge, Ashkandi, Lionheart Helm, Brutality Blade, Arcanite Reaper
    [5] = { 19019, 17182, 22589 },                  -- Thunderfury, Sulfuras, Atiesh
}

local DEMO = {
    -- name, mood to show, category, item quality (or nil), extra vars, options
    { "grey",      12,  "grey",      0 },
    { "drought",   28,  "drought",   nil, { streak = 30 } },
    { "repair",    52,  "repair",    nil, { gold = 370000 } },
    { "gold",      75,  "money_big", nil, { gold = 1234567 }, { hype = true, jackpot = true } },
    { "rankup",    80,  "rank_4",    nil, nil, { hype = true, jackpot = true } },
    { "auction",   70,  "auction_buyer", nil, { item = "Mageweave Cloth" } },
    { "epic",      92,  "epic",      4,   nil, { hype = true, jackpot = true } },
    { "legendary", 100, "legendary", 5,   nil, { hype = true, jackpot = true } },
}
local DEMO_GAP = 7

-- Calls fn(link) with the first candidate of the wanted quality (or the last one that loaded)
local function withItemLink(quality, fn)
    if not quality then return fn(nil) end
    local candidates, i, fallback = DEMO_ITEMS[quality], 0, nil
    local function try()
        i = i + 1
        local id = candidates[i]
        if not id then return fn(fallback) end
        local item = Item:CreateFromItemID(id)
        if item:IsItemEmpty() then return try() end
        local done = false
        item:ContinueOnItemLoad(function()
            if done then return end
            done = true
            local link = item:GetItemLink()
            fallback = fallback or link
            if link and item:GetItemQuality() == quality then fn(link) else try() end
        end)
        -- items the client doesn't know never load; move on after a moment
        C_Timer.After(1.5, function()
            if not done then done = true; try() end
        end)
    end
    try()
end

function GC:DemoStep(step)
    local _, mood, category, quality, extra, opts = unpack(step)
    withItemLink(quality, function(link)
        self:AdjustMood(mood - self.db.mood)
        local vars = {}
        for k, v in pairs(extra or {}) do vars[k] = v end
        if vars.gold then vars.gold = formatMoney(vars.gold) end
        vars.item = link or vars.item
        local o = { force = true, forceEmote = true }
        for k, v in pairs(opts or {}) do o[k] = v end
        if category == "grey" then o.grey = true end
        self:Say(category, vars, o)
    end)
end

-- /goblin demo          -> the whole show
-- /goblin demo epic     -> just one step (grey, drought, repair, gold, rankup, auction, epic, legendary)
function GC:Demo(which)
    local print_ = function(msg) print("|cff33ff99Goblin:|r " .. msg) end
    if self.db.muted then return print_("I'm muted. /goblin unmute first, then I'll put on a show.") end
    if self.demoRunning then return print_("One show at a time, friend.") end

    local steps = {}
    for _, step in ipairs(DEMO) do
        if not which or which == "" or step[1] == which then table.insert(steps, step) end
    end
    if #steps == 0 then
        local names = {}
        for _, step in ipairs(DEMO) do table.insert(names, step[1]) end
        return print_("Demo steps: " .. table.concat(names, ", "))
    end

    self.demoRunning = true
    local savedMood = self.db.mood
    for i, step in ipairs(steps) do
        C_Timer.After((i - 1) * DEMO_GAP, function() self:DemoStep(step) end)
    end
    C_Timer.After(#steps * DEMO_GAP, function()
        self.demoRunning = false
        self:AdjustMood(savedMood - self.db.mood)
    end)
end

function GC:Test()
    local cats = { "grey", "uncommon", "rare", "epic", "repeat_item", "drought", "money_big" }
    local c = cats[math.random(#cats)]
    self:Say(c, { item = "[Linen Cloth]", count = 40, streak = 30, gold = formatMoney(1234567) },
        { hype = (c == "epic" or c == "rare" or c == "money_big"), jackpot = (c == "epic" or c == "money_big") })
end

-- Apply everything that depends on settings
function GC:ApplySettings()
    self.UI:ResetPosition()
    self.UI:Refresh()
    self.UI:LoadGoblin(1)
    self.UI:UpdateMood()
    self.UI:UpdateTitle()
end

-- Settings back to defaults; keeps stats, mood and position
function GC:ResetSettings()
    local keep = { stats = self.db.stats, mood = self.db.mood, point = self.db.point }
    wipe(self.db)
    copyDefaults(defaults, self.db)
    for k, v in pairs(keep) do self.db[k] = v end
    self:ApplySettings()
end

function GC:ResetStats()
    wipe(self.db.stats)
    copyDefaults(defaults.stats, self.db.stats)
    session.pendingRank = nil
    self.UI:UpdateTitle()
end

function GC:ResetAll()
    wipe(self.db)
    copyDefaults(defaults, self.db)
    self:ApplySettings()
end

----------------------------------------------------------------------
-- Events
----------------------------------------------------------------------
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("CHAT_MSG_LOOT")
f:RegisterEvent("CHAT_MSG_MONEY")
f:RegisterEvent("CHAT_MSG_SYSTEM")
-- auction events exist only on newer clients; registering an unknown one is an error
for _, e in ipairs({ "AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", "AUCTION_HOUSE_SHOW_NOTIFICATION" }) do
    pcall(f.RegisterEvent, f, e)
end
f:RegisterEvent("PLAYER_DEAD")
f:RegisterEvent("PLAYER_LEVEL_UP")
f:RegisterEvent("MERCHANT_SHOW")
f:RegisterEvent("UI_ERROR_MESSAGE")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:RegisterEvent("ZONE_CHANGED_NEW_AREA")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("ZONE_CHANGED")
f:RegisterEvent("PLAYER_CONTROL_GAINED")

f:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "ADDON_LOADED" and arg1 == ADDON then
        GoblinCommentaryDB = GoblinCommentaryDB or {}
        copyDefaults(defaults, GoblinCommentaryDB)
        GC.db = GoblinCommentaryDB
    elseif event == "PLAYER_LOGIN" then
        GC.UI:Init()
        GC.Options:Init()
        GC:FillBestPrice()
        C_Timer.After(3, function()
            if GC.db.welcomed then
                GC:Say("greeting")
            else
                GC.db.welcomed = true
                GC:Say("welcome", nil, { force = true })
                print("|cff33ff99Goblin Commentary:|r Grizzik is here. Type |cffffff00/goblin|r for options, drag him to move him.")
            end
        end)
        -- mood slowly drifts back to neutral
        C_Timer.NewTicker(60, function()
            local m = GC.db.mood
            if m > 52 then GC:AdjustMood(-2) elseif m < 48 then GC:AdjustMood(2) end
        end)
        -- the occasional unprompted remark when things are quiet
        C_Timer.NewTicker(45, function()
            if not GC.db.idleChatter or GC.db.chatty < 2 or InCombatLockdown() then return end
            if GetTime() - session.lastCommentAt < 120 then return end
            if math.random() < (GC.db.chatty == 3 and 0.5 or 0.25) then GC:Say("idle") end
        end)
    elseif not GC.db then
        return
    elseif event == "CHAT_MSG_LOOT" then
        if type(arg1) ~= "string" then return end -- can be a secret/protected value on some clients
        local link, qty, looted = parseLoot(arg1)
        if link then GC:OnLoot(link, qty, looted) end
    elseif event == "CHAT_MSG_MONEY" then
        if type(arg1) ~= "string" then return end
        if not isLootMoney(arg1) then return GC:Debug("money message, not loot (vendor, quest or mail), no cut") end
        GC:OnMoney(parseMoney(arg1))
    elseif event == "CHAT_MSG_SYSTEM" then
        if type(arg1) == "string" then GC:OnSystemMessage(arg1) end
    elseif event == "AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION" then
        GC:OnAuctionNotification(arg1, arg2, "formatted")
    elseif event == "AUCTION_HOUSE_SHOW_NOTIFICATION" then
        GC:OnAuctionNotification(arg1, nil, "plain")
    elseif event == "PLAYER_DEAD" then
        GC:AdjustMood(-8)
        if GC.db.reactDeathLevel then GC:Say("death") end
    elseif event == "PLAYER_LEVEL_UP" then
        GC:AdjustMood(15)
        if GC.db.reactDeathLevel then GC:Say("levelup", { level = arg1 }, { hype = true }) end
    elseif event == "MERCHANT_SHOW" then
        if not GC.db.vendorTips then return end
        -- a repair bill beats a generic tip
        local cost = CanMerchantRepair and CanMerchantRepair() and GetRepairAllCost and GetRepairAllCost() or 0
        if cost > 0 and GetTime() - (session.lastRepair or 0) > 60 then
            session.lastRepair = GetTime()
            GC:AdjustMood(cost >= 200000 and -6 or -2)
            GC:Say(cost >= 200000 and "repair_big" or "repair", { gold = formatMoney(cost) })
        elseif GetTime() - (session.lastVendor or 0) > 300 and math.random() < 0.6 then
            -- don't nag on every vendor visit
            session.lastVendor = GetTime()
            GC:Say("vendor")
        end
    elseif event == "UI_ERROR_MESSAGE" then
        -- modern clients pass (errorType, message); older ones just (message)
        local msg = type(arg2) == "string" and arg2 or arg1
        if (msg == ERR_INV_FULL or msg == ERR_LOOT_GONE_INV_FULL) and GetTime() - (session.lastBagsFull or 0) > 30 then
            session.lastBagsFull = GetTime()
            GC:AdjustMood(-2)
            GC:Say("bags_full")
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        C_Timer.After(1.5, function() GC:CatchUp() end)
    elseif event == "ZONE_CHANGED_NEW_AREA" or event == "PLAYER_ENTERING_WORLD" then
        C_Timer.After(3, function() GC:CatchUp() end)
        -- not on login or /reload: that's the greeting's moment
        local loginOrReload = event == "PLAYER_ENTERING_WORLD" and (arg1 or arg2)
        if not loginOrReload then C_Timer.After(2.5, function() GC:RemarkOnPlace() end) end
    elseif event == "ZONE_CHANGED" or event == "PLAYER_CONTROL_GAINED" then
        -- walking into a town, or landing after a flight
        C_Timer.After(2.5, function() GC:RemarkOnPlace() end)
    end
end)

----------------------------------------------------------------------
-- Slash commands
----------------------------------------------------------------------
local function print_(msg) print("|cff33ff99Goblin:|r " .. msg) end

SLASH_GOBLINCOMMENTARY1 = "/goblin"
SLASH_GOBLINCOMMENTARY2 = "/gc"
SlashCmdList.GOBLINCOMMENTARY = function(input)
    local cmd, rest = (input or ""):lower():match("^(%S*)%s*(.-)$")
    local db = GC.db
    if cmd == "lock" then db.locked = true; print_("Locked.")
    elseif cmd == "unlock" then db.locked = false; print_("Unlocked. Drag me around.")
    elseif cmd == "mute" then db.muted = true; print_("Fine. I'll keep my opinions to myself.")
    elseif cmd == "unmute" then db.muted = false; GC:Say("greeting")
    elseif cmd == "hide" then db.hidden = true; GC.UI:Refresh()
    elseif cmd == "show" then db.hidden = false; GC.UI:Refresh()
    elseif cmd == "chatty" then
        local n = tonumber(rest)
        if n and n >= 1 and n <= 3 then db.chatty = math.floor(n); print_("Chattiness: " .. db.chatty)
        else print_("Usage: /goblin chatty 1|2|3") end
    elseif cmd == "mood" then
        local n = tonumber(rest)
        if n then GC:AdjustMood(n - db.mood); print_(("Mood set to %d (%s)"):format(db.mood, GC:MoodLabel()))
        else print_("Usage: /goblin mood 0-100") end
    elseif cmd == "model" then
        -- /goblin model 7102  -> use that display ID;  /goblin model  -> back to default
        db.displayID = tonumber(rest)
        db.use2D = false
        GC.UI:LoadGoblin(1)
        print_(db.displayID and ("Model: display " .. db.displayID) or "Model: default goblins")
    elseif cmd == "2d" then
        db.use2D = true
        GC.UI:LoadGoblin(1)
    elseif cmd == "zoom" then
        local n = tonumber(rest)
        if n then db.camDist = math.max(0.5, math.min(5, n)); GC.UI:FrameCamera() end
        print_("Camera distance: " .. db.camDist .. " (1 = face close-up, 3 = more body)")
    elseif cmd == "nudge" then
        -- shift the goblin inside his circle, in pixels: /goblin nudge 5 -3
        local x, y = rest:match("^(%-?[%d%.]+)%s+(%-?[%d%.]+)$")
        db.nudge = x and { tonumber(x), tonumber(y) } or { 0, 0 }
        GC.UI:FrameCamera()
        print_(x and ("Nudge: %s, %s"):format(x, y) or "Nudge reset.")
    elseif cmd == "stats" then
        local s = db.stats
        print_(("Loots: %d  Greys: %d  Epics+: %d  Coin: %s  Mood: %s (%d)"):format(
            s.loots, s.greys, s.epics, formatMoney(s.copper), GC:MoodLabel(), db.mood))
        print_(("Harassment reports filed: %d (%s)  Bribes paid: %d"):format(s.pokes, GC:PokeRank(), s.bribes))
        local nextName, nextAt = GC:NextRank()
        print_(("His savings: %s (%s, %d%% cut)%s"):format(formatMoney(GC:Savings()), GC:Rank(), GC:CutRate(),
            nextName and ("  Next: %s at %s"):format(nextName, formatMoney(nextAt)) or "  Top rank!"))
        if GC:BestLink() then print_("Best ever: " .. GC:BestLink()) end
    elseif cmd == "debug" then
        local sub, arg = rest:match("^(%S*)%s*(.-)$")
        if sub == "addsavings" then
            -- /goblin debug addsavings 50  -> 50 silver straight into his savings
            local silver = tonumber(arg)
            if not silver or silver <= 0 or silver % 1 ~= 0 then
                return print_("Usage: /goblin debug addsavings <silver>, a whole number, e.g. 50")
            end
            GC:AddSavings(silver * 100)
            print_(("Added %s. His savings: %s (%s)"):format(formatMoney(silver * 100), formatMoney(GC:Savings()), GC:Rank()))
        elseif sub == "mail" then
            local n, mode = arg:match("^(%d+)%s*(%a*)$")
            n = tonumber(n)
            if not n or n < 1 or n > 10 or (mode ~= "" and mode ~= "same") then
                return print_("Usage: /goblin debug mail <1-10> [same]. Fake auction sale mails; his savings don't change")
            end
            if not db.debug then db.debug = true; print_("Debug messages on.") end
            GC:FakeMail(n, mode == "same")
        elseif sub == "best" then
            -- the item link keeps its case: take it from the original input
            local raw = (input or ""):match("^%s*%S+%s+%S+%s*(.-)%s*$") or ""
            if arg == "off" or arg == "" then
                GC:SetTestBest(nil)
                print_("Test best off. Best ever: " .. (GC:BestLink() or "nothing yet"))
            elseif GC:SetTestBest(raw) then
                local t = session.testBest
                print_(("Test best: %s (q%d, %s)."):format(t.link, t.quality, formatMoney(t.price)) .. " Loot something and hover over me. /goblin debug best off to go back.")
            else
                print_("Usage: /goblin debug best <item link, item ID or name> | debug best off")
            end
        elseif sub == "" then
            db.debug = not db.debug
            print_("Debug messages " .. (db.debug and "on: every cut he takes or skips shows in chat." or "off."))
        else
            print_("/goblin debug (messages on/off) | debug addsavings <silver> | debug best <item>|off | debug mail <1-10> [same]")
        end
    elseif cmd == "where" then
        -- what he sees here, for adding places
        local key = GC:FindPlace()
        local _, kind, _, _, _, _, _, instanceID = GetInstanceInfo()
        print_(("Zone: %s  Subzone: %s  Instance: %s (%s)  Known place: %s"):format(
            GetRealZoneText() or "?", GetSubZoneText() or "", tostring(instanceID), kind or "none", key or "none"))
        print_("Last arrival: " .. (session.placeWhy or "nothing yet this session"))
    elseif cmd == "demo" then
        GC:Demo(rest)
    elseif cmd == "test" then
        GC:Test()
    elseif cmd == "bribe" then
        GC:Bribe()
    elseif cmd == "resetpos" then
        db.point = nil
        GC.UI:ResetPosition()
        print_("Back in my corner.")
    elseif cmd == "reset" then
        GC:ResetAll()
        print_("Reset. Who am I? Where's my gold?")
    elseif cmd == "" or cmd == "options" or cmd == "config" or cmd == "settings" then
        GC.Options:Open()
    else
        print_("/goblin (options) | lock | unlock | mute | unmute | show | hide | chatty 1-3 | mood 0-100 | model [id] | 2d | zoom 0.5-5 | nudge x y | stats | test | demo [step] | where | bribe | resetpos | reset")
    end
end
