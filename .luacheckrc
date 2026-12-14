-- luacheck config: run `luacheck .` from the repo root
std = "lua51"
max_line_length = false
exclude_files = { "tools/", ".luacheckrc" }

ignore = {
    "212/self", "432/self", -- `self` shadowing and unused `self` in methods: normal WoW Lua style
    "113",                  -- reading WoW API globals (CreateFrame, C_Timer...): defined by the game
}

-- globals this addon sets on purpose
globals = {
    "GoblinCommentary",
    "GoblinCommentaryDB",
    "SLASH_GOBLINCOMMENTARY1",
    "SLASH_GOBLINCOMMENTARY2",
    "SlashCmdList",
    "StaticPopupDialogs",
}
