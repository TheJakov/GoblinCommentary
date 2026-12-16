local ADDON, GC = ...

-- In-game options panel. Lives in the game's own settings (Esc > Options > AddOns),
-- built from basic widgets only so it works the same on Retail and Classic clients.
local O = {}
GC.Options = O

local MODELS = {
    { label = "Krazek",            id = nil },     -- default chain (Krazek, then the bruisers)
    { label = "Booty Bay Bruiser", id = 7102 },
    { label = "Gadgetzan Bruiser", id = 11375 },
    { label = "2D faces",          use2D = true },
}

local CHATTY_LABEL = { "Big moments only", "Normal", "Everything" }

local widgets = {} -- each has :Refresh()

----------------------------------------------------------------------
-- Widget helpers
----------------------------------------------------------------------
local function tooltip(frame, title, text)
    if not text then return end
    frame:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(title, 1, 0.82, 0)
        GameTooltip:AddLine(text, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    frame:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

local function header(parent, text, x, y)
    local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetText(text)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(1, 0.82, 0, 0.35)
    line:SetSize(260, 1)
    line:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -4)
    return fs
end

local function checkbox(parent, label, tip, x, y, get, set)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(26, 26)
    cb:SetPoint("TOPLEFT", x, y)
    local fs = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    fs:SetPoint("LEFT", cb, "RIGHT", 2, 1)
    fs:SetText(label)
    cb:SetHitRectInsets(0, -fs:GetStringWidth() - 4, 0, 0)
    cb:SetScript("OnClick", function(self)
        set(self:GetChecked() and true or false)
        PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
    end)
    tooltip(cb, label, tip)
    function cb:Refresh() self:SetChecked(get()) end
    table.insert(widgets, cb)
    return cb
end

local function slider(parent, label, tip, x, y, min, max, step, fmt, get, set)
    local s = CreateFrame("Slider", nil, parent, "BackdropTemplate")
    s:SetOrientation("HORIZONTAL")
    s:SetSize(220, 17)
    s:SetPoint("TOPLEFT", x + 4, y - 18)
    s:SetBackdrop({
        bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
        edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
        tile = true, tileSize = 8, edgeSize = 8,
        insets = { left = 3, right = 3, top = 6, bottom = 6 },
    })
    s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    s:SetMinMaxValues(min, max)
    s:SetValueStep(step)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    s:EnableMouseWheel(true)

    local title = s:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    title:SetPoint("BOTTOMLEFT", s, "TOPLEFT", -2, 3)
    title:SetText(label)
    local value = s:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    value:SetPoint("BOTTOMRIGHT", s, "TOPRIGHT", 0, 3)

    local function show(v) value:SetText(type(fmt) == "function" and fmt(v) or fmt:format(v)) end
    s:SetScript("OnValueChanged", function(self, v)
        v = math.floor(v / step + 0.5) * step
        show(v)
        if not self.refreshing then set(v) end
    end)
    s:SetScript("OnMouseWheel", function(self, delta)
        self:SetValue(self:GetValue() + delta * step)
    end)
    tooltip(s, label, tip)
    function s:Refresh()
        self.refreshing = true
        self:SetValue(get())
        show(get())
        self.refreshing = false
    end
    table.insert(widgets, s)
    return s
end

local function button(parent, text, width, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 22)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
end

-- confirmation popups for destructive actions
StaticPopupDialogs.GOBLINCOMMENTARY_CONFIRM = {
    text = "%s",
    button1 = YES,
    button2 = NO,
    OnAccept = function(_, data) data() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}
local function confirm(text, fn)
    local popup = StaticPopup_Show("GOBLINCOMMENTARY_CONFIRM", text)
    if popup then popup.data = fn end
end

----------------------------------------------------------------------
-- Panel
----------------------------------------------------------------------
function O:Build()
    local db = function() return GC.db end
    local p = CreateFrame("Frame")
    p.name = "Goblin Commentary"
    self.panel = p

    local getMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local version = getMeta and getMeta(ADDON, "Version") or ""
    if version:find("@") then version = "dev" end
    version = version:gsub("^v", "") -- release tags already start with "v"

    local title = p:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Goblin Commentary")
    local sub = p:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    sub:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 8, 3)
    sub:SetText(version == "dev" and "dev build" or ("v" .. version))
    local tagline = p:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    tagline:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    tagline:SetText("\"Time is money, friend. Changes apply instantly.\"")

    ------------------------------------------------------------------
    -- Left column: behaviour
    ------------------------------------------------------------------
    local L, top = 16, -80
    header(p, "Behaviour", L, top)

    checkbox(p, "Show Grizzik", "Show or hide the goblin and his panel.", L, top - 28,
        function() return not db().hidden end,
        function(v) db().hidden = not v; GC.UI:Refresh() end)
    checkbox(p, "Lock position", "Prevent the panel from being dragged.", L, top - 54,
        function() return db().locked end,
        function(v) db().locked = v end)
    checkbox(p, "Mute commentary", "He keeps reacting, but stops talking.", L, top - 80,
        function() return db().muted end,
        function(v) db().muted = v end)

    checkbox(p, "Quiet in combat", "Hold comments and emotes during combat. He sums up what you looted once the fight is over.", L, top - 106,
        function() return db().quietCombat end,
        function(v) db().quietCombat = v end)
    checkbox(p, "Quiet in dungeons and raids", "Same, for dungeons, raids, arenas and battlegrounds. He catches up when you leave.", L, top - 132,
        function() return db().quietInstance end,
        function(v) db().quietInstance = v end)

    slider(p, "Chattiness", "How often he comments on everyday loot. Rare+ items, milestones, droughts, deaths and level-ups always get a line.",
        L, top - 168, 1, 3, 1, function(v) return CHATTY_LABEL[v] or "" end,
        function() return db().chatty end,
        function(v) db().chatty = v end)

    checkbox(p, "Deaths and level-ups", "Comment when you die or gain a level.", L, top - 216,
        function() return db().reactDeathLevel end,
        function(v) db().reactDeathLevel = v end)
    checkbox(p, "Vendor tips and repair bills", "Roasts your repair bill at vendors that repair, otherwise the odd money tip (at most every 5 minutes).", L, top - 242,
        function() return db().vendorTips end,
        function(v) db().vendorTips = v end)
    checkbox(p, "Idle and place remarks", "The odd unprompted comment when things are quiet, and a line when you arrive in a town, zone, dungeon or raid he knows. Never in combat.", L, top - 268,
        function() return db().idleChatter end,
        function(v) db().idleChatter = v end)
    checkbox(p, "Sound on big loot", "Play the loot-toast sound on epics, big gold and level-ups.", L, top - 294,
        function() return db().sound end,
        function(v) db().sound = v end)

    slider(p, "Bubble duration", "How long his speech bubble stays on screen.",
        L, top - 330, 0.5, 2, 0.1, "%.1fx",
        function() return db().bubbleTime end,
        function(v) db().bubbleTime = v end)

    ------------------------------------------------------------------
    -- Right column: appearance
    ------------------------------------------------------------------
    local R = 330
    header(p, "Appearance", R, top)

    local modelLabel = p:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    modelLabel:SetPoint("TOPLEFT", R + 2, top - 32)
    modelLabel:SetText("Goblin")
    local modelBtn = button(p, "", 170, nil)
    modelBtn:SetPoint("LEFT", modelLabel, "LEFT", 60, 0)
    local function currentModel()
        for i, m in ipairs(MODELS) do
            if (m.use2D and db().use2D) or (not m.use2D and not db().use2D and m.id == db().displayID) then return i end
        end
        return 1
    end
    function modelBtn:Refresh() self:SetText(MODELS[currentModel()].label .. "  >") end
    modelBtn:SetScript("OnClick", function(self)
        local m = MODELS[currentModel() % #MODELS + 1]
        db().use2D = m.use2D or false
        db().displayID = m.id
        GC.UI:LoadGoblin(1)
        self:Refresh()
    end)
    tooltip(modelBtn, "Goblin", "Click to cycle through goblin models, or the hand-drawn 2D faces.")
    table.insert(widgets, modelBtn)

    checkbox(p, "Idle emotes", "Every minute or two he dances, sulks, flexes or cries on his own: more often when ecstatic or grumpy, less when content.", R, top - 54,
        function() return db().idleEmotes end,
        function(v) db().idleEmotes = v end)
    checkbox(p, "Show his title", "His rank under the mood bar: Unpaid Intern up to Trade Prince, as his pretend cut of your loot grows. Every promotion raises his rate. Hover over him to see his savings.", R, top - 80,
        function() return db().showTitle end,
        function(v) db().showTitle = v; GC.UI:UpdateTitle() end)

    slider(p, "Scale", "Size of the whole goblin panel.",
        R, top - 116, 0.5, 2, 0.05, "%.2f",
        function() return db().scale end,
        function(v) db().scale = v; GC.UI:Refresh() end)
    slider(p, "Camera distance", "1 = face close-up, higher shows more of his body.",
        R, top - 164, 1, 4, 0.1, "%.1f",
        function() return db().camDist end,
        function(v) db().camDist = v; GC.UI:FrameCamera() end)
    slider(p, "Model offset X", "Shift the goblin left or right inside his frame.",
        R, top - 212, -50, 50, 1, "%d",
        function() return db().nudge[1] end,
        function(v) db().nudge[1] = v; GC.UI:FrameCamera() end)
    slider(p, "Model offset Y", "Shift the goblin up or down inside his frame.",
        R, top - 260, -50, 50, 1, "%d",
        function() return db().nudge[2] end,
        function(v) db().nudge[2] = v; GC.UI:FrameCamera() end)

    local test = button(p, "Say something", 120, function() GC:Test() end)
    test:SetPoint("TOPLEFT", R, top - 306)
    local resetPos = button(p, "Reset position", 120, function() db().point = nil; GC.UI:ResetPosition() end)
    resetPos:SetPoint("LEFT", test, "RIGHT", 8, 0)

    ------------------------------------------------------------------
    -- Bottom: stats + resets
    ------------------------------------------------------------------
    local statsTop = top - 385
    header(p, "Lifetime stats", L, statsTop)
    local stats = p:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    stats:SetPoint("TOPLEFT", L, statsTop - 28)
    stats:SetJustifyH("LEFT")
    stats:SetSpacing(4)
    function stats:Refresh()
        local s = db().stats
        self:SetText(("Loots seen: |cffffffff%d|r    Greys suffered: |cff9d9d9d%d|r    Epics+: |cffa335ee%d|r\n" ..
            "Coin looted: %s    Mood: %s (%d)\n" ..
            "His savings: %s  |cffffd100(%s, %d%% cut)|r\n" ..
            "Harassment reports filed: |cffff8040%d|r  |cff808080(%s)|r    Bribes paid: |cffffd100%d|r\n" ..
            "Best drop ever: %s"):format(
            s.loots, s.greys, s.epics, GC.FormatMoney(s.copper), GC:MoodLabel(), db().mood,
            GC.FormatMoney(GC:Savings()), GC:Rank(), GC:CutRate(),
            s.pokes, GC:PokeRank(), s.bribes, GC:BestLink() or "|cff808080nothing yet|r"))
    end
    table.insert(widgets, stats)

    local bribe = button(p, "Bribe Grizzik", 130, function() GC:Bribe(); O:Refresh() end)
    bribe:SetPoint("TOPLEFT", R, statsTop + 2)
    tooltip(bribe, "Bribe Grizzik",
        "Puts his mood back to Content. No real gold changes hands and nothing else is reset. " ..
        "If he's already happy, he takes it anyway.")

    local resetStats = button(p, "Reset stats", 120, function()
        confirm("Reset Grizzik's lifetime stats?\n(His savings and rank start over too.)", function() GC:ResetStats(); O:Refresh() end)
    end)
    resetStats:SetPoint("TOPLEFT", L, statsTop - 134)
    local resetSettings = button(p, "Default settings", 120, function()
        confirm("Restore all Goblin Commentary settings to defaults?\n(Stats and position are kept.)",
            function() GC:ResetSettings(); O:Refresh() end)
    end)
    resetSettings:SetPoint("LEFT", resetStats, "RIGHT", 8, 0)
    local resetAll = button(p, "Reset everything", 130, function()
        confirm("Reset EVERYTHING: settings, stats, mood and position?",
            function() GC:ResetAll(); O:Refresh() end)
    end)
    resetAll:SetPoint("LEFT", resetSettings, "RIGHT", 8, 0)

    local hint = p:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", resetStats, "BOTTOMLEFT", 0, -10)
    hint:SetText("Tip: /goblin opens this panel. Drag the goblin's panel to move it.")

    p:SetScript("OnShow", function() O:Refresh() end)
    -- hooks the modern settings UI may call
    p.OnRefresh = function() O:Refresh() end
    p.OnDefault = function() GC:ResetSettings(); O:Refresh() end
    p.OnCommit = function() end
    p.default = p.OnDefault
    p.refresh = p.OnRefresh
    p.okay = p.OnCommit
end

function O:Refresh()
    for _, w in ipairs(widgets) do w:Refresh() end
end

function O:Init()
    if self.panel then return end
    self:Build()
    if Settings and Settings.RegisterCanvasLayoutCategory then
        local category = Settings.RegisterCanvasLayoutCategory(self.panel, self.panel.name)
        Settings.RegisterAddOnCategory(category)
        self.category = category
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(self.panel)
    end
end

function O:Open()
    if self.category and Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(self.category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then
        -- called twice: the first call can land on the wrong page on older clients
        InterfaceOptionsFrame_OpenToCategory(self.panel)
        InterfaceOptionsFrame_OpenToCategory(self.panel)
    end
end
