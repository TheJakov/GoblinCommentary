local _, GC = ...

local UI = {}
GC.UI = UI

local FACE = "Interface\\AddOns\\GoblinCommentary\\media\\face_%s.tga"

-- Goblin display IDs found in this client's creature cache: Krazek, Booty Bay Bruiser, Gadgetzan Bruiser
UI.DISPLAY_IDS = { 7164, 7102, 11375 }

-- Animation IDs (AnimationData): stand, talk, emotes
local A = {
    stand = 0, talk = 60, exclaim = 61, question = 62, bow = 63, wave = 64, cheer = 65, dance = 66,
    laugh = 67, rude = 70, roar = 71, kiss = 73, cry = 74, chicken = 75, beg = 76, applaud = 77,
    shout = 78, flex = 79, shy = 80, point = 81,
}

-- What he does by himself now and then, per mood
local IDLE = {
    ecstatic   = { A.dance, A.cheer, A.laugh, A.flex },
    giddy      = { A.laugh, A.applaud, A.cheer, A.wave },
    content    = { A.question, A.point, A.flex },
    grumpy     = { A.rude, A.roar, A.shout },
    despairing = { A.cry, A.beg, A.cry },
}

-- What he does when he says a line from a category
local REACT = {
    legendary = { A.dance }, epic = { A.dance, A.cheer }, rare = { A.cheer, A.applaud },
    uncommon = { A.applaud, A.laugh }, common = { A.talk }, grey = { A.rude, A.laugh, A.chicken },
    grumpy = { A.rude, A.roar }, repeat_item = { A.laugh, A.question }, drought = { A.cry, A.beg },
    money_tiny = { A.laugh, A.rude }, money = { A.cheer, A.talk }, money_big = { A.dance, A.cheer },
    greeting = { A.wave, A.bow }, poke = { A.rude, A.shout, A.chicken },
    death = { A.cry, A.beg, A.rude }, levelup = { A.cheer, A.dance, A.applaud },
    vendor = { A.point, A.question }, idle = { A.question, A.flex, A.point },
    welcome = { A.wave, A.bow }, bags_full = { A.shout, A.beg }, repair = { A.rude, A.cry },
    repair_big = { A.cry, A.beg }, catchup = { A.laugh, A.question }, catchup_good = { A.cheer, A.dance },
    catchup_money = { A.cheer, A.talk }, bribe = { A.cheer, A.laugh }, bribe_happy = { A.laugh, A.flex },
    place = { A.point, A.wave, A.question },
    auction_sold = { A.cheer, A.talk }, auction_buyer = { A.cheer, A.applaud }, auction_buyer_many = { A.dance, A.cheer },
    auction_expired = { A.laugh, A.rude }, auction_expired_many = { A.cry, A.rude },
    auction_sold_many = { A.dance, A.cheer },
}

local function pick(t) return t and t[math.random(#t)] end

-- Emote budget: one emote per window, shared by idle emotes and reactions.
-- Window length (seconds) depends on mood: big feelings, more movement.
local PACE = {
    ecstatic = { 45, 70 }, grumpy = { 45, 70 }, despairing = { 60, 90 },
    giddy = { 60, 100 }, content = { 90, 120 },
}
-- These always get their emote, budget or not (and still reset it)
local GUARANTEED = {
    epic = true, legendary = true, money_big = true, levelup = true, catchup_good = true, grey = true,
}
local BACKDROP = {
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
}

local function makeScale(group, from, to, duration, order)
    local a = group:CreateAnimation("Scale")
    if a.SetScaleFrom then
        a:SetScaleFrom(from, from)
        a:SetScaleTo(to, to)
    else
        a:SetScale(to / from, to / from)
    end
    a:SetDuration(duration)
    a:SetOrder(order)
    a:SetSmoothing("IN_OUT")
    return a
end

function UI:Init()
    local f = CreateFrame("Frame", "GoblinCommentaryFrame", UIParent, "BackdropTemplate")
    self.frame = f
    f:SetSize(210, 66)
    f:SetBackdrop(BACKDROP)
    f:SetBackdropColor(0.05, 0.05, 0.05, 0.8)
    f:SetBackdropBorderColor(0.85, 0.7, 0.2, 1)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(s)
        self.dragged = true
        if not GC.db.locked then s:StartMoving() end
    end)
    f:SetScript("OnDragStop", function(s)
        s:StopMovingOrSizing()
        local p, _, rp, x, y = s:GetPoint()
        GC.db.point = { p, rp, x, y }
    end)
    f:SetScript("OnMouseUp", function(_, button)
        if button ~= "LeftButton" then return end
        -- a drag also ends in a mouse-up; don't count moving him as a poke
        if self.dragged then self.dragged = false; return end
        GC:Poke(not (self.bubble:IsShown() and self.bubble:GetAlpha() > 0.5))
    end)
    f:SetScript("OnEnter", function(s)
        local st = GC.db.stats
        GameTooltip:SetOwner(s, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("Grizzik the Loot Goblin", 1, 0.82, 0)
        GameTooltip:AddDoubleLine("Mood", ("%s (%d)"):format(GC:MoodLabel(), GC.db.mood), 1, 1, 1, 1, 1, 1)
        GameTooltip:AddDoubleLine("Rank", GC:Rank(), 1, 1, 1, 1, 0.82, 0)
        GameTooltip:AddDoubleLine("His cut", GC:CutRate() .. "%" .. (GC:NextRank() and "" or ", non-negotiable"), 1, 1, 1, 1, 1, 1)
        GameTooltip:AddDoubleLine("His savings", GC.FormatMoney(GC:Savings()), 1, 1, 1, 1, 1, 1)
        local nextName, nextAt = GC:NextRank()
        if nextName then
            GameTooltip:AddDoubleLine("Next: " .. nextName, GC.FormatMoney(nextAt), 0.6, 0.6, 0.6, 0.6, 0.6, 0.6)
        end
        GameTooltip:AddDoubleLine("Loots seen", st.loots, 1, 1, 1, 1, 1, 1)
        GameTooltip:AddDoubleLine("Greys suffered", st.greys, 1, 1, 1, 0.6, 0.6, 0.6)
        GameTooltip:AddDoubleLine("Epics+", st.epics, 1, 1, 1, 0.64, 0.21, 0.93)
        GameTooltip:AddDoubleLine("Harassment reports filed", st.pokes, 1, 1, 1, 1, 0.5, 0.3)
        GameTooltip:AddDoubleLine(" ", GC:PokeRank(), 1, 1, 1, 0.6, 0.6, 0.6)
        if GC:BestLink() then GameTooltip:AddLine("Best: " .. GC:BestLink()) end
        GameTooltip:AddLine("Click to poke. Drag to move. /goblin for options.", 0.5, 0.5, 0.5)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- the goblin: a big transparent model area standing on the panel's left edge and
    -- overflowing above it, drawn on top so emotes (arms, dancing) are never hidden
    local holder = CreateFrame("Frame", nil, f)
    holder:SetSize(150, 180)
    holder:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", -38, 4)
    holder:SetFrameLevel(f:GetFrameLevel() + 20)
    self.holder = holder

    local portrait = holder:CreateTexture(nil, "ARTWORK")
    portrait:SetSize(96, 96)
    portrait:SetPoint("BOTTOM", 0, 4)
    portrait:Hide()
    self.portrait = portrait

    local model = CreateFrame("PlayerModel", nil, holder)
    model:SetAllPoints()
    model:SetScript("OnModelLoaded", function() self:FrameCamera() end)
    model:SetScript("OnAnimFinished", function() self:BackToIdle() end)
    self.model = model

    local bounce = portrait:CreateAnimationGroup()
    makeScale(bounce, 1, 1.35, 0.12, 1)
    makeScale(bounce, 1.35, 1, 0.2, 2)
    bounce:SetLooping("NONE")
    self.bounce = bounce

    -- name
    local name = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    name:SetText("Grizzik")
    self.name = name

    local moodText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    moodText:SetPoint("LEFT", name, "RIGHT", 6, 0)
    self.moodText = moodText

    -- mood bar
    local bar = CreateFrame("StatusBar", nil, f)
    bar:SetSize(108, 12)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetMinMaxValues(0, 100)
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.6)
    self.bar = bar

    -- savings toward his next rank: a thin gold bar under the mood bar, with his title below it
    local cutBar = CreateFrame("StatusBar", nil, f)
    cutBar:SetSize(108, 4)
    cutBar:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -2)
    cutBar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    cutBar:SetStatusBarColor(1, 0.82, 0)
    cutBar:SetMinMaxValues(0, 1)
    local cutBg = cutBar:CreateTexture(nil, "BACKGROUND")
    cutBg:SetAllPoints()
    cutBg:SetColorTexture(0, 0, 0, 0.6)
    self.cutBar = cutBar

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    title:SetPoint("TOPLEFT", cutBar, "BOTTOMLEFT", 0, -2)
    title:SetWordWrap(false)
    title.font, title.size, title.flags = title:GetFont()
    self.title = title

    -- speech bubble
    local bubble = CreateFrame("Frame", nil, f, "BackdropTemplate")
    bubble:SetBackdrop(BACKDROP)
    bubble:SetBackdropColor(1, 0.97, 0.85, 0.95)
    bubble:SetBackdropBorderColor(0.3, 0.25, 0.1, 1)
    bubble:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 84, 4)
    bubble:SetWidth(240)
    bubble:Hide()

    local text = bubble:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    text:SetPoint("TOPLEFT", 10, -10)
    text:SetWidth(220)
    text:SetJustifyH("LEFT")
    text:SetTextColor(0.15, 0.1, 0.05)
    self.text = text
    self.bubble = bubble

    -- little tail under the bubble
    local tail = bubble:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    tail:SetPoint("BOTTOMRIGHT", bubble, "BOTTOMLEFT", 5, 8)
    tail:SetText("<")
    tail:SetTextColor(1, 0.97, 0.85)

    self:ResetPosition()
    self:LoadGoblin(1)
    self:UpdateMood()
    self:UpdateTitle()
    self:Refresh()

    -- when the emote window comes round he does something by himself, depending on mood
    self:ScheduleNextEmote()
    C_Timer.NewTicker(5, function()
        if GetTime() < self.nextEmoteAt then return end
        if GC.db.idleEmotes and self.use3D and not self.busy and f:IsVisible() and not GC:IsQuiet() then
            self:Emote(pick(IDLE[GC:MoodLabel():lower()]))
        end
        self:ScheduleNextEmote()
    end)
end

----------------------------------------------------------------------
-- 3D goblin
----------------------------------------------------------------------
function UI:LoadGoblin(i)
    if i == 1 then self.loadToken = {} end
    local token = self.loadToken
    if GC.db.use2D then return self:Use2D() end
    local ids = GC.db.displayID and { GC.db.displayID } or self.DISPLAY_IDS
    local id = ids[i]
    if not id then return self:Use2D() end
    self.use3D = true
    self.model:Show()
    self.portrait:Hide()
    self.model:ClearModel()
    self.model:SetDisplayInfo(id)
    self:FrameCamera()
    -- some clients report "loaded" before the bounds are known; re-frame a moment later
    C_Timer.After(0.2, function() self:FrameCamera() end)
    C_Timer.After(1, function() self:FrameCamera() end)
    -- if nothing loaded, try the next goblin, then give up and draw him
    C_Timer.After(2, function()
        if self.loadToken ~= token or not self.use3D then return end -- a newer choice took over
        local ok = not self.model.GetModelFileID or (self.model:GetModelFileID() or 0) > 0
        if not ok then self:LoadGoblin(i + 1) end
    end)
end

function UI:Use2D()
    self.use3D = false
    self.model:Hide()
    self.portrait:Show()
    self.face = nil
    self:SetFace()
end

function UI:FrameCamera()
    local m = self.model
    -- full portrait zoom keeps the camera aimed at the head; distance scale backs off along that line
    m:SetPortraitZoom(1)
    m:SetCamDistanceScale(GC.db.camDist)
    m:SetPosition(0, 0, 0)
    if m.SetViewTranslation then
        local n = GC.db.nudge
        m:SetViewTranslation(n[1], n[2])
    end
    m:SetRotation(0.12)
    if not self.busy then m:SetAnimation(A.stand) end
end

function UI:ScheduleNextEmote()
    local p = PACE[GC:MoodLabel():lower()] or { 45, 120 }
    self.nextEmoteAt = GetTime() + math.random(p[1], p[2])
end

function UI:Emote(anim, seconds)
    if not self.use3D or not anim then return end
    self.busy = true
    self.model:SetAnimation(anim)
    local token = {}
    self.emoteToken = token
    C_Timer.After(seconds or 3, function()
        if self.emoteToken == token then self:BackToIdle() end
    end)
end

function UI:BackToIdle()
    self.busy = false
    self.emoteToken = nil
    if self.use3D then self.model:SetAnimation(A.stand) end
end

function UI:ResetPosition()
    local f, p = self.frame, GC.db.point
    f:ClearAllPoints()
    if p then
        f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else
        -- top-left corner is usually free of other addons; the offset leaves room for the
        -- goblin, who sticks out ~40px left of and ~120px above the panel
        f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 50, -130)
    end
end

function UI:Refresh()
    if not self.frame then return end
    self.frame:SetScale(GC.db.scale)
    self.frame:SetShown(not GC.db.hidden)
end

function UI:UpdateMood()
    if not self.bar then return end
    local m = GC.db.mood
    self.bar:SetValue(m)
    -- one mood color for bar, border and label: red -> yellow -> green, cold blue when despairing
    local r, g, b
    if m < 20 then
        r, g, b = 0.35, 0.55, 1
    else
        r = m < 50 and 1 or (1 - (m - 50) / 50)
        g = m > 50 and 1 or (m / 50)
        b = 0.1
    end
    self.bar:SetStatusBarColor(r, g, b)
    self.frame:SetBackdropBorderColor(r, g, b, 1)
    self.moodText:SetText(GC:MoodLabel())
    self.moodText:SetTextColor(r, g, b)
    self:SetFace()
end

-- Long titles (Booty Bay Shopkeeper) get a slightly smaller font instead of running past the frame's
-- right edge, with a small gap. Measured once at full size: text width grows in step with font size, and re-measuring
-- right after SetFont can return the old width.
local TITLE_MAX_WIDTH = 112
function UI:SetTitleText(text)
    local t = self.title
    if t.font then t:SetFont(t.font, t.size, t.flags) end
    t:SetText(text)
    local width = t:GetStringWidth()
    if t.font and width > TITLE_MAX_WIDTH then
        -- whole sizes only: fonts are drawn at whole pixel heights, so 9.5 can look like 10
        t:SetFont(t.font, math.max(7, math.floor(t.size * TITLE_MAX_WIDTH / width)), t.flags)
    end
end

-- Same panel height either way: with the title shown, name and mood bar move up to make room
function UI:UpdateTitle()
    if not self.title then return end
    local show = GC.db.showTitle
    self.name:ClearAllPoints()
    self.name:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 90, show and -9 or -12)
    self.bar:ClearAllPoints()
    self.bar:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 90, show and -26 or -40)
    self:SetTitleText(GC:Rank())
    self.title:SetShown(show)
    self.cutBar:SetShown(show)
    local nextName, nextAt = GC:NextRank()
    if nextName then
        local from = GC:RankFloor()
        self.cutBar:SetValue((GC.db.stats.cut - from) / (nextAt - from))
    else
        self.cutBar:SetValue(1)
    end
end

-- Face follows the mood label unless an override (e.g. "jackpot") is given
function UI:SetFace(override)
    if not self.portrait then return end
    local face = override or GC:MoodLabel():lower()
    if face ~= self.face then
        self.face = face
        self.portrait:SetTexture(FACE:format(face))
    end
end

-- Lines about real news (not banter) get a colored tag, so they stand out from his babbling
local AUCTION_TAG = "|cff0070dd[Auction]|r "
local TAGS = {
    auction_buyer = AUCTION_TAG, auction_buyer_many = AUCTION_TAG,
    auction_expired = AUCTION_TAG, auction_expired_many = AUCTION_TAG, auction_sold = AUCTION_TAG, auction_sold_many = AUCTION_TAG,
}

function UI:Say(msg, opts)
    if not self.bubble or GC.db.hidden then return end
    opts = opts or {}
    local bubble = self.bubble

    if UIFrameFadeRemoveFrame then UIFrameFadeRemoveFrame(bubble) end
    self.text:SetText((TAGS[opts.category] or "") .. msg)
    bubble:SetHeight(self.text:GetStringHeight() + 20)
    bubble:SetAlpha(1)
    bubble:Show()

    if opts.hype then
        self.bounce:Stop()
        self.bounce:Play()
        if opts.jackpot and not self.use3D then self:SetFace("jackpot") end
        if GC.db.sound and SOUNDKIT and SOUNDKIT.UI_EPICLOOT_TOAST then
            PlaySound(SOUNDKIT.UI_EPICLOOT_TOAST)
        end
    end

    local duration = (4 + #msg / 25) * GC.db.bubbleTime
    if self.use3D then
        -- normal lines: no talking animation, the bubble is enough.
        -- a reaction only if it's guaranteed or the emote window is open; either way it uses the window
        local react = pick(REACT[opts.category] or ((opts.category or ""):find("^place_") and REACT.place))
        local allowed = react and (opts.forceEmote or GUARANTEED[opts.category] or opts.grey
            or GetTime() >= self.nextEmoteAt)
        if allowed then self:ScheduleNextEmote() end
        if opts.hype then
            -- big moments get a quick shout first
            self:Emote(A.exclaim, 1.2)
            if allowed then
                C_Timer.After(1.2, function() self:Emote(react, math.min(duration - 1.2, 4)) end)
            end
        elseif allowed then
            self:Emote(react, math.min(duration, 4))
        end
    end

    local token = {}
    self.sayToken = token
    C_Timer.After(duration, function()
        if self.sayToken ~= token then return end -- a newer line took over
        self:SetFace() -- back to the mood face
        UIFrameFadeOut(bubble, 1, 1, 0)
        C_Timer.After(1.05, function()
            if self.sayToken == token then bubble:Hide() end
        end)
    end)
end
