# Goblin Commentary

## v1.4.4

- Fixed: long titles such as *Booty Bay Shopkeeper* ran past the right edge of Grizzik's panel. Now they get a slightly smaller font so they fit

## v1.4.3

Grizzik has more to say.

- 77 new lines where you hear him most: greens and blues (+10 each), greys (+6), after-combat recaps (+18), big paydays, level-ups, deaths, dry streaks, repeats, grumpy moods and happy bribes. Over 1,000 lines in total

## v1.4.2

- Fixed: **Open All** on several auction sale mails showed a bubble for each one in quick succession. Now he waits until you're done and says one line with the total (8 new lines)
- Fixed: several sales of the same item at the same price, taken from the mail together, paid his cut only once. Each sale counts now

## v1.4.1

- Fixed: your best drop ever only changed for a higher quality, so the first blue you looted stayed your best forever. Now a pricier item of the same quality replaces it (a 7g blue beats a 2g blue), and a higher quality still always wins. Same for the best item in his after-combat recap

## v1.4.0

Grizzik plays the market.

- **Auction reactions**: Grizzik cheers when *"A buyer has been found for your auction"* and mocks auctions that expire. 48 new lines, and they start with a blue **[Auction]** tag so they stand out. Several at once get one line. His cut still comes when you take the gold from the mail
- `/goblin demo auction` plays an auction sale
- He repeats himself less: in every category he goes through all his lines before saying one again

## v1.3.0

Grizzik gets a career.

- **Grizzik's cut**: he keeps a pretend cut of the coin and vendor value of everything you loot, and of your auction house sales when you collect the gold from the mail. Crafted items, quest rewards, purchases and gold mailed between characters don't count. Nothing leaves your bags. As his savings grow he climbs eight ranks, from *Unpaid Intern* to *Trade Prince*, with a celebration and a raise at every rank-up (10% up to 20%). Everyone starts at zero.
- His rank shows under the mood bar, with a thin gold bar filling up toward the next one (**Show his title** option); hover over him for his savings and the next rank
- `/goblin stats` and the options panel show his cut; `/goblin demo rankup` plays a rank-up
- Fixed: "Coin looted" and the money comments only count coin you actually loot. Vendor sales, quest gold and mail ("You gained: ...") no longer count

## v1.2.0

Grizzik knows where you are.

- **He knows where you are**: one line when you arrive in a goblin town, a capital, any classic zone, or any classic dungeon or raid (470 new lines, 6–7 per place). *"The Deadmines? My cousin works here. Don't kill him. Okay, kill him, he owes me money."* Dungeons and raids work in every client language; towns and zones need an English client.
- He speaks once at a dungeon's door even in quiet mode, then stays quiet as usual
- Controlled by the **Idle and place remarks** option (formerly *Idle remarks*)
- `/goblin where` shows what he sees in the current zone, and why he did or didn't comment on your last arrival

## v1.1.0

Grizzik has a lot more to say.

- **139 new lines** (400 in total): more roasts for every loot tier, coin, repairs, deaths, level-ups, droughts, full bags, idle chatter, recaps, bribes and pokes. He repeats himself a lot less now.

## v1.0.0

The first stable release. Meet **Grizzik**, a loot goblin with opinions about everything you pick up.

- **Loot commentary** in a speech bubble, with 230+ lines across every quality tier, coin, repeats, dry streaks, repair bills, full bags, deaths and level-ups
- **A mood system** from Despairing to Ecstatic, shown by his animations, the mood bar and the frame color
- **An animated 3D goblin** who dances on epics, gestures rudely at greys and emotes on his own, at a calm pace
- **Quiet in combat and in dungeons and raids** by default, with a catch-up recap afterwards
- **An options panel** (`/goblin`), lifetime stats, harassment reports for every poke, and a bribe button

Changes since beta5:

- **Demo mode**: `/goblin demo` plays a short show with real items, from a grey drop to Thunderfury; `/goblin demo epic` (or another step) plays just one. Stats aren't affected.
- Money amounts leave out empty parts: "37g" instead of "37g 0s 0c"
- Development copies show "dev build" in the options panel

## v1.0.0-beta5

Changes since beta4:

- First build published to **CurseForge**
- Officially supports **World of Warcraft: Forever** only; other clients removed from the `.toc` until tested
- New top poke ranks: *Banned from the Auction House* (250) and *Booty Bay's Most Wanted* (1000)

## v1.0.0-beta4

Changes since beta3:

- New addon-list icon: Grizzik the harbor baron, with tricorn hat and monocle

## v1.0.0-beta3

Changes since beta2:

- **Bribe Grizzik**: a button in the options panel (and `/goblin bribe`) that puts his mood back to Content. If he's already happy he pockets it anyway. Bribes paid are tracked in the stats.

## v1.0.0-beta2

Changes since beta1:

- **Calmer Grizzik**: idle emotes and reactions share one emote window of 45–120 seconds. He moves more when ecstatic or grumpy and less when content.
- **Guaranteed emotes** on epic and legendary loot, 100g+ coin, level-ups, good catch-ups and greys
- **No talk animation on normal lines**: the bubble does the talking, and big moments get a short shout
- **Quiet in dungeons and raids** is now on by default, with a catch-up recap when you leave
- Fixed: the options panel showed the version as "vv1.0.0"

## v1.0.0-beta1

First beta. Meet **Grizzik**, a loot goblin with opinions.

- Live commentary on everything you loot, with 240+ lines across every item quality, coin, repeats and dry streaks
- Mood system shown by the mood bar, frame border and label, from Despairing to Ecstatic
- Animated 3D goblin that dances on epics, makes rude gestures at greys and cries through droughts
- Reacts to repair bills, full bags, deaths, level-ups and vendor visits
- Quiet in combat, with a catch-up recap afterwards
- Lifetime stats, including how many times you've poked him
- In-game options panel: Esc > Options > AddOns, or `/goblin`
