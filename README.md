<p align="center"><img src="docs/logo.png" alt="Goblin Commentary" width="200"></p>

<p align="center">
  <a href="https://github.com/TheJakov/GoblinCommentary/releases"><img src="https://img.shields.io/github/v/release/TheJakov/GoblinCommentary?include_prereleases&color=e8b630" alt="Latest release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/TheJakov/GoblinCommentary" alt="License: MIT"></a>
  <a href="https://www.curseforge.com/wow/addons/goblin-commentary"><img src="https://img.shields.io/curseforge/dt/1873491?logo=curseforge&label=CurseForge&color=f16436" alt="CurseForge downloads"></a>
  <a href="https://github.com/TheJakov/GoblinCommentary/actions/workflows/release.yml"><img src="https://img.shields.io/github/actions/workflow/status/TheJakov/GoblinCommentary/release.yml?event=push&label=release%20build" alt="Release build"></a>
  <a href="#compatibility"><img src="https://img.shields.io/badge/WoW%3A%20Forever-1.60.1-e8b630?logo=battledotnet&logoColor=white" alt="WoW: Forever 1.60.1"></a>
  <a href="https://buymeacoffee.com/jakov"><img src="https://img.shields.io/badge/Buy%20Grizzik%20a%20beer-%F0%9F%8D%BA-ffdd00?logo=buymeacoffee&logoColor=black" alt="Buy Grizzik a beer"></a>
</p>

# Goblin Commentary

> *"Time is money, friend. And we're wasting both."*

A World of Warcraft addon that gives you **Grizzik**, a loot goblin who has opinions about everything you pick up. He roasts your grey drops, loses his mind over epics, sulks through dry streaks, and judges you every time you die.

Grizzik is a fully animated in-game 3D goblin. His mood rises and falls with your luck, and his animations, mood bar and frame color all follow it.

## See him in action

<p align="center">
  <img src="docs/media/epic.gif" alt="Grizzik dancing over an epic drop" width="560"><br>
  <em>An epic drops: mood shoots to Ecstatic, then he dances.</em>
</p>

<p align="center">
  <img src="docs/media/legendary.gif" alt="Grizzik celebrating Thunderfury" width="580"><br>
  <em>A legendary: he plans his retirement. Briefly.</em>
</p>

<p align="center">
  <img src="docs/media/repair.gif" alt="Grizzik roasting a repair bill" width="580"><br>
  <em>A repair bill: he takes it personally.</em>
</p>

<p align="center">
  <img src="docs/media/despairing.png" alt="Grizzik despairing over a grey item" width="580"><br>
  <em>A grey drop at rock bottom: the border turns cold blue, and the murlocs are laughing.</em>
</p>

<sub>Recorded in Booty Bay with <code>/goblin demo</code>, so you don't need an actual Thunderfury to see this.</sub>

---

## Features

- **Live loot commentary**: a speech bubble reacts to every item and coin you loot, with over 1,000 lines across every quality tier and place.
- **Knows when to shut up**: quiet during combat and in dungeons and raids by default, then one catch-up line summing up what you looted.
- **Mood system**: good loot cheers him up, junk and deaths drag him down, and he drifts back to neutral over time.
  `Despairing → Grumpy → Content → Giddy → Ecstatic`
- **Animated 3D goblin**: uses the game's own goblin models. He talks, then reacts: he dances on epics, applauds blues, makes rude gestures at greys and cries through droughts. Left alone, he emotes on his own according to his mood.
- **Mood colors**: the mood bar, the frame border and the mood label share one color, from red through yellow to green, and turn cold blue when he despairs.
- **Things he notices**:
  - **Repeats**: 10, 20, 40, 80… of the same item in one session (*"40x Linen Cloth. Are we opening a Linen Cloth store?"*)
  - **Dry streaks**: 15, 30, 50… loots without a green
  - **Big paydays**: 100g+ in one loot, plus mockery for anything under a silver
  - **Repair bills**: your actual repair cost, roasted
  - **Full bags**: pure goblin panic when loot gets left behind
  - **Deaths, level-ups and vendor visits**
  - **Auctions**: cheers when one sells (*"Ka-ching! Mageweave Cloth, gone. Mailbox, now."*) and mocks the ones that expire
  - **Places**: a line when you arrive in a goblin town, a capital, any classic zone, or any classic dungeon or raid (*"The Deadmines? My cousin works here. Don't kill him. Okay, kill him, he owes me money."*)
  - **Idle remarks**: the odd unprompted aside when things are quiet
- **Grizzik's cut**: he pockets a pretend cut (10% and rising) of what you loot and sell on the auction house, and climbs eight ranks as his savings grow. See [Grizzik's career](#grizziks-career).
- **Lifetime stats**: total loots, greys suffered, epics found and your best drop ever (hover over the frame). Every poke is counted as a "harassment report", from *Model client* up to *Booty Bay's Most Wanted*, and poke milestones get their own lines.
- **Fallback art**: if the 3D model can't load, he switches to hand-made 2D mood faces.

## Grizzik's career

Grizzik pockets a pretend **cut** of the coin and vendor value of everything you loot, and of your auction house sales when you collect the gold from your mailbox. Nothing leaves your bags. Crafted items, quest rewards, purchases and gold mailed between characters don't count.

His savings decide his rank, and every promotion comes with a raise: he starts at 10% and takes a little more with each rank. The thin gold bar under his mood bar fills up toward the next one, and every promotion gets a celebration. His title can be hidden in the options.

| Rank | His cut | His savings | You've earned |
|---|---|---|---|
| Unpaid Intern | 10% | 0 | just getting started |
| Street Hustler | 11% | 50s | 5g |
| Junk Dealer | 12% | 5g | 50g |
| Booty Bay Shopkeeper | 13% | 23g | 200g |
| Venture Co. Foreman | 14% | 62g | 500g, about level 60 |
| Cartel Accountant | 15% | 340g | 2,500g |
| Baron of Booty Bay | 16% | 715g | 5,000g |
| Trade Prince | 20%, non-negotiable | 1,500g | 10,000g. Good luck. |

Hover over him to see his savings and what's next, or type `/goblin stats`.

## Installation

### CurseForge (recommended)
Install **[Goblin Commentary from CurseForge](https://www.curseforge.com/wow/addons/goblin-commentary)** with the CurseForge app, which also keeps it updated.

### GitHub Releases
1. Download the latest `GoblinCommentary-<version>-forever.zip` from **[Releases](https://github.com/TheJakov/GoblinCommentary/releases)**. Beta builds are marked *Pre-release*.
2. Unzip it into your AddOns folder. It already contains the `GoblinCommentary` folder:
   ```
   World of Warcraft/<client>/Interface/AddOns/GoblinCommentary/
   ```
3. Restart the game and enable **Goblin Commentary** in the AddOns list.

To update, delete the old `GoblinCommentary` folder and unzip the new release. Your settings and stats are kept.

### From source
Clone the repository into your AddOns folder as **`GoblinCommentary`** (the folder name must match the `.toc` file). Running from source shows the version as `dev build`.

## Usage

Grizzik starts in the top-left corner of the screen. Drag the frame wherever you like. Click Grizzik to poke him. Hover for stats.

| Command | Description |
|---|---|
| `/goblin` or `/gc` | Open the options panel |
| `/goblin lock` / `unlock` | Lock or unlock the frame position |
| `/goblin mute` / `unmute` | Silence his commentary |
| `/goblin show` / `hide` | Show or hide the frame |
| `/goblin chatty 1-3` | `1` big moments only · `2` normal (default) · `3` comments on everything |
| `/goblin mood 0-100` | Set his mood directly |
| `/goblin stats` | Print lifetime stats to chat |
| `/goblin test` | Say a random line |
| `/goblin where` | Show the zone, subzone and instance ID he sees, and whether he knows the place |
| `/goblin demo [step]` | Play a short show with real items (grey, drought, repair, gold, rankup, auction, epic, legendary). Great for screenshots; stats aren't affected |
| `/goblin bribe` | Bribe him: mood back to Content (he keeps it if he's already happy) |
| `/goblin model [id]` | Use a different goblin display ID; no argument restores the default |
| `/goblin 2d` | Use the 2D faces instead of the 3D model |
| `/goblin zoom 0.5-5` | Camera distance (`1` = face close-up, higher = more body) |
| `/goblin nudge x y` | Shift the model inside its frame; no arguments resets |
| `/goblin resetpos` | Move the frame back to its default spot (top-left) |
| `/goblin reset` | Reset all settings, stats and position |
| `/goblin help` | List all commands in chat |

### Options panel

Everything is configurable in game under **Esc → Options → AddOns → Goblin Commentary**, or with `/goblin`. Changes apply instantly.

- **Behaviour**: show/hide, lock, mute, quiet in combat, quiet in dungeons and raids, chattiness, comments on deaths and level-ups, vendor tips and repair bills, idle and place remarks, loot sound, bubble duration
- **Appearance**: goblin model (Krazek, Booty Bay Bruiser, Gadgetzan Bruiser or 2D faces), idle emotes, scale, camera distance, model offset
- **Stats**: lifetime stats, a **Bribe Grizzik** button that puts his mood back to Content, and buttons to reset stats, restore default settings or reset everything

### How chatty is he?

Rare or better items, milestones, dry streaks, deaths and level-ups always get a comment. Everyday loot only sometimes does:

| Level | Chance to comment | Cooldown |
|---|---|---|
| 1 | never | n/a |
| 2 | 35% | 12s |
| 3 | always | 3s |

## Compatibility

| Client | Status |
|---|---|
| World of Warcraft: Forever (1.60.1, Interface 16001) | ✅ Tested |
| Retail, MoP Classic, Classic Era | ❌ Not supported yet (untested; may work with "Load out of date AddOns") |

Loot and money are detected by parsing the localized chat strings (`LOOT_ITEM_SELF`, `GOLD_AMOUNT`, …), so detection should work in any client language. **The commentary itself is English only.**

## Project structure

```
GoblinCommentary/
├── GoblinCommentary.toc   # Addon manifest
├── Core.lua               # Events, loot/money parsing, mood, reactions, slash commands
├── UI.lua                 # Frame, 3D model, animations, speech bubble, mood bar
├── Options.lua            # In-game options panel
├── Lines.lua              # Every line Grizzik can say
├── media/                 # 2D fallback faces (128×128 TGA) and the addon-list icon (64×64)
├── docs/                  # logo.png and cover.png for store pages (not shipped in the addon)
└── tools/                 # faces.py (2D faces), logo/icon/cover SVGs, render_logo.py
```

## Development

### Live reload
Link the repo into your AddOns folder so changes show up after a `/reload`:
```sh
tools/utils/devlink.sh on       # link this repo into the game
tools/utils/devlink.sh off      # remove the link (to play a CurseForge/release install)
tools/utils/devlink.sh status   # show what's installed
```
It defaults to WoW: Forever on macOS; for another client set `WOW_ADDONS=/path/to/Interface/AddOns`. It only ever removes a link, never a real folder: if an installed copy is in the way, `on --force` moves it out of `AddOns` instead of deleting it.
- **`.lua` edits**: `/reload` is enough.
- **New files or `.toc` changes**: restart the game client.

### Linting
[luacheck](https://github.com/lunarmodules/luacheck) (`brew install luacheck`) checks for accidental globals and other mistakes; the rules are in [`.luacheckrc`](.luacheckrc):
```sh
luacheck .
```

### Debug messages
`/goblin debug` turns on grey "Goblin debug:" lines in chat for every cut he takes or skips, with the amount, his rate and the reason. Run it again to turn it off. `/goblin debug addsavings 50` puts 50 silver straight into his savings (whole silver only), to test rank-ups without farming; it changes your real saved stats. `/goblin debug best <shift-click an item>` sets a test best item, kept apart from your real one and never saved, so you can check which loot replaces it; `/goblin debug best off` (or `/reload`) goes back to your real best. `/goblin debug mail 3` pretends Open All took 3 auction sale mails (add `same` for three sales of the same item at the same price), to check that each one counts and that he says one line at the end; his savings don't change. To see Lua errors too, use `/console scriptErrors 1`.

### Adding lines
Everything he says lives in [`Lines.lua`](Lines.lua), grouped by category. Lines can use these placeholders:

| Placeholder | Value |
|---|---|
| `{item}` | Item link |
| `{count}` | Milestone count (repeat lines) |
| `{streak}` | Loots since the last green (drought lines) |
| `{gold}` | Formatted coin amount |
| `{level}` | New level (level-up lines) |
| `{name}` | Player name |
| `{mood}` | Current mood label |

The same line never plays twice in a row within a category.

### Reactions and animations
The animation for each category (`REACT`) and the idle emotes for each mood (`IDLE`) are defined at the top of [`UI.lua`](UI.lua) using `AnimationData` IDs.

### Regenerating the 2D faces
The faces are drawn as SVG, rendered with headless Chrome and converted to TGA with Pillow:
```sh
python3 -m venv .venv && .venv/bin/pip install pillow
.venv/bin/python tools/faces.py media
```

### Releasing
Releases are built by the [BigWigsMods packager](https://github.com/BigWigsMods/packager) in GitHub Actions ([`release.yml`](.github/workflows/release.yml), configured by [`.pkgmeta`](.pkgmeta)):

1. Add the release notes to [`CHANGELOG.md`](CHANGELOG.md).
2. Tag and push:
   ```sh
   git tag v1.0.0 && git push --tags
   ```
3. The workflow builds `GoblinCommentary-v1.0.0-forever.zip`, stamps the version into the `.toc`, attaches the zip to a GitHub release and uploads it to every site with a secret set: `CF_API_KEY` (CurseForge), `WAGO_API_TOKEN` (Wago) or `WOWI_API_TOKEN` (WoWInterface).

`tools/`, `docs/`, the README and the changelog stay out of the zip.

## Roadmap

- [x] CurseForge release with an automated packager
- [ ] Wago release
- [ ] Verify Retail and other Classic flavors
- [ ] End-of-session roast summary
- [ ] Goblin voice lines
- [x] In-game options panel
- [ ] Localization

## Support

If Grizzik made you laugh, [buy him a beer 🍺](https://buymeacoffee.com/jakov). He'll pretend it's for his retirement fund.

Bug reports, ideas and new lines are just as welcome: open an [issue](https://github.com/TheJakov/GoblinCommentary/issues).

## License

[MIT](LICENSE) © TheJakov

*World of Warcraft and Blizzard Entertainment are trademarks or registered trademarks of Blizzard Entertainment, Inc. This project is not affiliated with or endorsed by Blizzard.*
