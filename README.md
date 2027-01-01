# Map Reveal – clear the fog, see every place

A VISE Luau script for VODKA. Clear the fog from the whole map and show the places you normally only see
after visiting them: gang hideouts, shops, bars and more. Everything is in the VISE menu, in English or
German.

![Map Reveal](map-reveal-cover.png)

<p align="center">
  <a href="https://github.com/nilszh/map-reveal/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/nilszh/map-reveal?style=flat-square&color=2b3240&label=release"></a>
  <img alt="Game build 1.0.2.1" src="https://img.shields.io/badge/game%20build-1.0.2.1-E81B2C?style=flat-square">
  <a href="https://github.com/letilav0/VISE"><img alt="Built for VISE" src="https://img.shields.io/badge/built%20for-VISE-2160F0?style=flat-square"></a>
  <img alt="One Luau script" src="https://img.shields.io/badge/Luau-one%20script-2b3240?style=flat-square">
  <img alt="Controls: VISE Menu" src="https://img.shields.io/badge/controls-VISE%20Menu-2b3240?style=flat-square">
  <a href="https://github.com/nilszh/map-reveal/blob/main/LICENSE"><img alt="License: MIT" src="https://img.shields.io/github/license/nilszh/map-reveal?style=flat-square&color=2b3240&label=license"></a>
</p>

**Download:** [latest release](https://github.com/nilszh/map-reveal/releases/latest) (`Map-Reveal-v1.0.zip`)

**Found a bug?** [Open an issue](https://github.com/nilszh/map-reveal/issues/new/choose).

> **Make a separate save first.** Both functions change your progress and are saved with your game. The
> fog cannot be brought back for single areas.

## Features

- **Reveal map (permanent).** Removes the fog from the whole map in a few seconds. You have to click
  twice, so it does not happen by accident.
- **Show all places.** Marks the known places you have not discovered yet as discovered, so they appear
  on the map. The script checks almost 1,000 places, including gang hideouts, shops, bars, food trucks,
  gyms, car washes and charging stations.
- **Undo shown places.** Resets only the places this script has marked.
- **English and German.** The script follows the game language: German if the game runs in German,
  English for every other language.
- **Crash guard.** Before a game function is used for the first time, the script notes it. If the game
  ever crashes on that call, the script skips it from then on.

Nothing happens until you click an entry. There are no hotkeys.

## Requirements

- [VODKA](https://github.com/skuza-oss/vodka).
- [VISE](https://github.com/letilav0/VISE/releases/latest), installed into the VODKA folder. It is a separate
  download (`VISE-Runner-Bundle-...-windows-x64.zip`); its `Install-VISE.cmd` sets everything up.
- The **VISE Menu**. Choose it as the trainer in the VISE installer, because the script has no hotkeys.
- Luau scripts enabled. By default `vise.ini` has `enable_luau_watch = true`.
- Tested on game build 1.0.2.1 with VISE 0.6.0.

## Installation

1. Install VISE with the VISE Menu if you do not have it yet (see Requirements).
2. Close the game (optional: VISE also loads new scripts while the game is running).
3. Extract the ZIP into your VODKA folder (the one with `vodka.exe`), so the script ends up at
   `vodka-win64\scripts\map-reveal.luau`. Or copy `scripts\map-reveal.luau` there by hand.
4. Start the game through VODKA as usual and load your save.
5. Check that it loaded. `vodka-win64\vise.log` should contain the line
   `map-reveal: loaded (VISE menu > Lua mods > Reveal map)`.

## Usage

1. Make a separate save.
2. Open the **VISE Menu** (`Insert`, or `F4` on older VISE installations) and go to **Lua mods > Reveal map**.
3. Choose an entry:

| Entry | What it does |
| --- | --- |
| **Reveal map (permanent)** | Click twice within 5 seconds. Progress is shown on screen. |
| **Show all places** | Starts right away. Keep the map closed until the second banner, for example `48 of 51 missing places shown`. |
| **Undo shown places** | Marks the places shown by this script as not discovered again. |

4. Open the pause map.

In German the page is called **Karte aufdecken**.

## Known limitations

- **The fog cannot be undone** for single areas. The game can only fog the whole map again, including the
  parts you explored yourself, and the script has no entry for that.
- **Story:** hideouts from later in the story can appear early. Whether this affects missions is not
  known, so keep a save from before.
- **Undo is new** and has not been tested in the game yet. It also resets places from its list that you
  have visited yourself in the meantime.
- Some changes reach the game with a delay. If a few places are missing, wait a minute and click
  **Show all places** again.
- Collectibles are not included, and neither are places whose id is not known yet.
- The script only changes what the map shows. It does not unlock content, and it leaves out the Ultimate
  Edition bonus store.
- If you change the game language, restart the game so the menu follows.

## Uninstall

Delete `scripts\map-reveal.luau` from your VODKA folder, or rename it (for example to
`map-reveal.luau.off`). VISE unloads it right away. `Map-Reveal-README.md`, `Map-Reveal-cover.png` and
`Map-Reveal-LICENSES.md` can be deleted too. What has been revealed stays revealed. If you want to undo the
places, do it before you remove the script.

## ZIP contents

- `scripts\map-reveal.luau` – the script
- `Map-Reveal-README.md` – this file
- `Map-Reveal-cover.png` – cover image
- `Map-Reveal-LICENSES.md` – licence of this script and of the place data

## Troubleshooting

- **No "Reveal map" entry under Lua mods:** load a save first, the page is added once the game is
  running. Then look in `vise.log` for lines starting with `map-reveal:`. `menu_bridge not found` means
  that `scripts\lib\menu_bridge.luau` is missing. Install VISE again.
- **"All known places are already on the map":** you have already discovered everything on the list.
- **A line like `... crashed the game last time; it stays off`:** the crash guard switched off one game
  function after a crash. Please report the line together with your game build.

## Reporting bugs

Please use [GitHub Issues](https://github.com/nilszh/map-reveal/issues/new/choose). Attach the
`map-reveal` lines from your `vise.log` and say what happened. For a missing place, its name and area help.

## License

MIT, see [LICENSE](LICENSE). The place ids come from a third-party database, also MIT, see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Credits

- Built on [VISE](https://github.com/letilav0/VISE) (scripting engine, SDK and native documentation)
  and [VODKA](https://github.com/skuza-oss/vodka).
- Place ids: [hash database](https://github.com/NotHGM/gta6-hash-database) by NotHGM and contributors.
- Fog map id: found by Kyuhl for [Kerosene](https://github.com/ACDevkit/Kerosene).
- How the game stores discovered places: [notes by sizzlins](https://github.com/sizzlins/gtavimap-native).
