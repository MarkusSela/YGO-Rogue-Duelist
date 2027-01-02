<p align="center"><img src="https://raw.githubusercontent.com/Thronior/ygo-rogue-duelist/v0.2.66/assets/rogue-duelist-logo.png" width="360" alt="Yu-Gi-Oh! Rogue Duelist"></p>
<h1 align="center">YGO Rogue for iOS</h1>
<p align="center">The free fan-made roguelike deckbuilder, packaged as a fully local iPhone app.<br>Unofficial · free · iOS 15+</p>
<p align="center"><a href="https://markussela.github.io/YGO-Rogue-Duelist/sidestore/"><img src="media/add-to-sidestore.png" width="230" alt="Add to AltStore or SideStore"></a><br><a href="https://markussela.github.io/YGO-Rogue-Duelist/sidestore/?app=sidestore">SideStore</a> · <a href="https://markussela.github.io/YGO-Rogue-Duelist/sidestore/?app=altstore">AltStore</a></p>
<p align="center"><img src="https://img.itch.zone/aW1nLzMzMTM4MTA2LnBuZw==/original/mX9DM8.png" width="32%"> <img src="https://img.itch.zone/aW1nLzMzMTM4MjA2LmdpZg==/original/T3F4lv.gif" width="32%"> <img src="https://img.itch.zone/aW1nLzMzMTM4Mjk3LnBuZw==/original/wGe3sV.png" width="32%"></p>

## Why this app
- All assets are baked in: nothing to download at launch
- Your save and save code stay remembered in the app's private storage, across restarts and updates (deleting the app erases them)
- Stays loaded when you switch apps (iOS can still reload it if memory runs low)
- Save backups export to the Files app
- **Game updates inside the app:** when a new official version is out the app offers to download it, so you do not need a new IPA. After the first one, updates are small (about 20 MB)
- Your save is backed up automatically before each update, and a version that does not start is rolled back
- Plays in airplane mode (online modes and cloud save excluded), and the screen stays on while you play
- Taps made during a freeze are ignored; Game Mode; icon shortcuts; notification for new game versions
- Widgets: run, card sleeves, records, duelist, card of the day, guess the card, opening hand, life points, die and coin, updates (keep app extensions when SideStore asks)
- Full screen, tap vibration and an option to keep your own music playing (three-finger menu)

Tested on iPhone 13 Pro Max (iOS 27): long sessions, in-app game update and automatic save backup. The All-in-One mod is still experimental.

## Install
1. Set up [SideStore](https://sidestore.io).
2. Tap **SideStore** or **AltStore** above, or download the IPA from [Releases](https://github.com/MarkusSela/YGO-Rogue-Duelist/releases/latest).
3. First launch: **Start sooner**, then **I have a code** if you already have a cloud save.

Source URL: `https://raw.githubusercontent.com/MarkusSela/YGO-Rogue-Duelist/main/source.json`

Update by installing over the old app. Deleting the app deletes local saves.

## Build it yourself
Fork → Actions → **YGO IPA** → Run workflow. It downloads the latest official web release, builds the IPA, publishes it and updates `source.json`. No Mac needed.

## All-in-One mod
Settings → Devices & App → **All-in-One mod: extra eras**. It downloads [tKwNw's mod](https://github.com/tKwNw/Rogue-Duelist-All-In-One) from its own release (not bundled). Turn single eras off in the Mods screen. Experimental on iPhone.

## Credits
**iOS port:** [MarkusSela](https://github.com/MarkusSela)

**Game:** [Thronior](https://thronior.itch.io/ygo-rogue) · [source](https://github.com/Thronior/ygo-rogue-duelist) · [Discord](https://discord.gg/QD36Q3VG7F). Screenshots come from the game's itch.io page.

- **Art:** Deds
- **Voices:** Elio "Thronior", Alessio, Jair, Gianluca
- **Top Discord contributors:** Aevis, CITY, Cosy, Deds, Dragunfire, Eriko, Kyky, MonkehestMan, Muniqui, Nori, Prunk44, SpringSouth, TRUANT
- **Decks and ideas:** Araw, Xaddgx, MAGIKYLE, Nazz, Badaaron, AngelSad, Yarashi, UberTrainer3000, masterkast39, DeathzTheAwesome, Onre64, Nikanoresu, M, Frostellar, Kzulu, Iceman, ltw2002, muto, Draco, Luka, Tarianil, Bullfluent, Team Rokket, nayeemhi, Sigma, mango, Ago, JP, Becker
- **Translations:** yahyaayman111 (Arabic, card text from Arab-Duelists), 冷到零度 C, joelyusj, Teq, Onre64, magna98
- **Code:** gonferzika
- **Engine and data:** Project Ignis, EDOPro, ocgcore-wasm, Pyodide, WindBot, YGOPRODeck, YGOJSON, mycard, Yugipedia, GameFAQs
- **Assets and fonts:** Bebas Neue, Spectral, DotGothic16, Noto, cardmaker.net, Kenney, Poly Haven, OpenGameArt
- **AI help:** Claude by Anthropic

## Logs
Files → On My iPhone → YGO Rogue → `ygo-log.txt`. Tap with three fingers for the menu: check for game updates or share the log. Attach it to bug reports. It stays on your phone and records button taps, errors and timings, with save codes masked.

## Legal
Yu-Gi-Oh! © Kazuki Takahashi and Konami. Cards, characters, art and music belong to their owners. Shared with Thronior's permission, with credit and no revenue. Not affiliated with or endorsed by Konami. The MIT license covers only the iOS wrapper and build files in this repository, not the game or its assets. Rights holders: open an issue and the content will be removed.
