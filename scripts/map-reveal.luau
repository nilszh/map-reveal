-- Map Reveal v1.0 (map-reveal.luau): clears the fog from the map and shows all places.
-- Install: copy this file into the VODKA folder's scripts\ folder. See Map-Reveal-README.md.
--
-- "Reveal map (permanent)": reveals the whole map for good (click twice within 5 s).
--     MAP::SET_MINIMAP_FOW_REVEAL_COORDINATE (0xA99134918CCB7BFD) on the game's single fog map
--     0x36548962 every 25 m over x -10500..3800, y -8700..9600 (about 420,000 points), then
--     MAP::_SET_MINIMAP_FOW_SHOULD_UPDATE(TRUE, map).
--     Fog map found by Kyuhl for Kerosene (github.com/ACDevkit/Kerosene, PR #48).
--     THIS IS SAVED WITH THE GAME and cannot be undone: the only way back, MAP::RESET_MINIMAP_FOW,
--     fogs the whole map again, explored parts included. A display-only switch does not work:
--     MAP::SET_MINIMAP_HIDE_FOW leaves the pause map fogged (tested 17-12-2026).
-- "Show all places" / "Undo shown places": see "Points of interest" below.
--
-- VISE menu: Lua mods > "Reveal map" ("Karte aufdecken" in German).
--
-- Language: German when the game runs in German, English for every other language. VODKA takes
-- the game language from the Windows region unless it is set in the launcher.
--
-- The reveal runs a few milliseconds per frame (budget_ms), so it takes a while but keeps the
-- frame rate.
--
-- Crash guard: a native's first call is marked "pending"; if the game
-- crashes during it, the next load marks it "broken" and never calls it again.

local REVEAL_NATIVE = "MAP::SET_MINIMAP_FOW_REVEAL_COORDINATE"
local UPDATE_NATIVE = "MAP::_SET_MINIMAP_FOW_SHOULD_UPDATE"

local FOG_MAP = 0x36548962
local STEP_M = 25.0
local X0, X1 = -10500.0, 3800.0
local Y0, Y1 = -8700.0, 9600.0
local CONFIG = {
    budget_ms = 3.0, -- time per frame spent on reveal calls
    confirm_s = 5.0, -- second menu click within this time starts the reveal
}

-- Crash guard ----------------------------------------------------------------------

local guard_state: { [string]: string } = {}
for _, name in ipairs({ REVEAL_NATIVE, UPDATE_NATIVE }) do
    local s = vise.storage.get("guard:" .. name)
    if s == "pending" then
        s = "broken"
        vise.storage.set("guard:" .. name, s)
        vise.log("map-reveal: " .. name .. " crashed the game last time; it stays off")
    end
    guard_state[name] = if type(s) == "string" then s else "untested"
end

local function guarded(name: string, sig: string, ...): boolean
    local state = guard_state[name]
    if state == "broken" then
        return false
    end
    if state == "ok" then
        return (pcall(vise.native.call, name, sig, ...))
    end
    vise.storage.set("guard:" .. name, "pending")
    vise.log("map-reveal: first call of " .. name)
    local ok, err = pcall(vise.native.call, name, sig, ...)
    local now = if ok then "ok" else "broken"
    guard_state[name] = now
    vise.storage.set("guard:" .. name, now)
    vise.log(string.format("map-reveal: %s -> %s (%s)", name, now, tostring(err)))
    return ok
end

-- Texts ------------------------------------------------------------------------------
-- English is the base and the fallback for every language without a table of its own.

local STRINGS: { [string]: { [string]: string } } = {
    en = {
        menu_title = "Reveal map",
        menu_text = "Clear the fog and show all places. Saved with your game.",
        reveal = "Reveal map (permanent)",
        reveal_text = "Click twice, then open the pause map. Can't be undone (only the whole map can be fogged again).",
        reveal_confirm = "Are you sure? Click again (5 s)",
        show = "Show all places",
        show_text = "Shows gang hideouts, shops etc. that you normally discover on site. Saved with your game.",
        undo = "Undo shown places",
        undo_text = "Marks the places shown by this mod as not discovered again.",
        fog_ask = "Reveal PERMANENTLY? Click again in the menu",
        fog_busy = "Already revealing the map ...",
        fog_start = "Revealing the map permanently ...",
        fog_progress = "Revealing map: %d %%",
        fog_done = "Map revealed: open the pause map",
        fog_failed = "Reveal map: native not available (vise.log)",
        places_start = "Showing %d places ...",
        places_done = "%d of %d missing places shown",
        places_none = "All known places are already on the map",
        places_failed = "Show places: not possible (vise.log)",
        places_not_saved = "Show places: undo list not saved, stopped",
        places_stopped = "Places: stopped (vise.log)",
        undo_start = "Resetting %d places ...",
        undo_done = "Undone: %d of %d places",
        undo_none = "Nothing to undo",
    },
    de = {
        menu_title = "Karte aufdecken",
        menu_text = "Nebel entfernen und alle Orte anzeigen. Wird im Spielstand gespeichert.",
        reveal = "Karte aufdecken (dauerhaft)",
        reveal_text = "Zweimal klicken, danach die Pause-Karte öffnen. Nicht umkehrbar (nur die ganze Karte lässt sich wieder vernebeln).",
        reveal_confirm = "Wirklich? Nochmal klicken (5 s)",
        show = "Alle Orte anzeigen",
        show_text = "Zeigt Gangverstecke, Läden usw., die man sonst erst vor Ort entdeckt. Wird im Spielstand gespeichert.",
        undo = "Orte rückgängig machen",
        undo_text = "Setzt die von dieser Mod angezeigten Orte wieder auf nicht entdeckt.",
        fog_ask = "DAUERHAFT aufdecken? Nochmal im Menü klicken",
        fog_busy = "Karte wird schon aufgedeckt ...",
        fog_start = "Karte wird dauerhaft aufgedeckt ...",
        fog_progress = "Karte aufdecken: %d %%",
        fog_done = "Karte aufgedeckt: Pause-Karte öffnen",
        fog_failed = "Karte aufdecken: Native nicht verfügbar (vise.log)",
        places_start = "%d Orte werden angezeigt ...",
        places_done = "%d von %d fehlenden Orten angezeigt",
        places_none = "Alle bekannten Orte sind schon auf der Karte",
        places_failed = "Orte anzeigen: nicht möglich (vise.log)",
        places_not_saved = "Orte anzeigen: Merkliste nicht gespeichert, Abbruch",
        places_stopped = "Orte: Abbruch (vise.log)",
        undo_start = "%d Orte werden zurückgesetzt ...",
        undo_done = "Rückgängig: %d von %d Orten",
        undo_none = "Nichts rückgängig zu machen",
    },
}
local LANGUAGE_NATIVE = "LOCALIZATION::GET_CURRENT_LANGUAGE"
-- The native returns the joaat hash of the language code ("de" read in game on 18-12-2026).
local LANGUAGE_IDS: { [number]: string } = { [0x64cb58da] = "de" }
local language: string? = nil -- set in the first tick with natives

-- Text in the game's language; extra arguments go through string.format.
local function T(key: string, ...): string
    local s = STRINGS[language or "en"][key] or STRINGS.en[key] or key
    return if select("#", ...) > 0 then string.format(s, ...) else s
end

-- State ------------------------------------------------------------------------------

local clock = 0.0
local banner_text: string? = nil
local banner_until = 0.0
local function show_banner(text: string, seconds: number)
    banner_text = text
    banner_until = clock + seconds
    vise.log("map-reveal: " .. text)
end

local confirm_until = -1.0
local revealing = false
local rx, ry = X0, Y0
local sent = 0
local total = (math.floor((X1 - X0) / STEP_M) + 1) * (math.floor((Y1 - Y0) / STEP_M) + 1)
local reveal_started = 0.0

local function step_reveal()
    local t_end = vise.time.clock() + CONFIG.budget_ms / 1000.0
    local n = 0
    while ry <= Y1 do
        if not guarded(REVEAL_NATIVE, "v3,u32->", rx, ry, 0.0, FOG_MAP) then
            revealing = false
            show_banner(T("fog_failed"), 5.0)
            return
        end
        sent += 1
        rx += STEP_M
        if rx > X1 then
            rx = X0
            ry += STEP_M
        end
        n += 1
        if n % 50 == 0 and vise.time.clock() >= t_end then
            return
        end
    end
    guarded(UPDATE_NATIVE, "b,u32->", true, FOG_MAP)
    revealing = false
    vise.log(
        string.format(
            "map-reveal: %d points over %.0f x %.0f m in %.1f s",
            sent,
            X1 - X0,
            Y1 - Y0,
            clock - reveal_started
        )
    )
    show_banner(T("fog_done"), 5.0)
end

-- Points of interest -----------------------------------------------------------------
-- The map shows most places only once they are "discovered". The game keeps that per content
-- location in its state flags (bit 0 = discovered; see
-- notes by sizzlins, see the README credits).
--   MISC::_IS_DISCOVERED_CONTENT_LOCATION 0xABB2FEE2751F2952 (Hash) -> BOOL
--   MISC::_SET_DISCOVERED_CONTENT_LOCATION 0x480014E54CD33903 (Hash, BOOL)
-- Ids: hash database by NotHGM, see the README credits (gang operation owners, robbery locations and the
-- "<type>_<area>_<nr>_sg<nr>" place names). The 13339 hashes of _TRY_GET_LOCATION_AT_INDEX are
-- another id space: none of them has state flags (tested 18-12-2026).
-- Left out: gang owner 0cd52291 (Kingfishers Stilt House), probably cut from the game.
-- Also left out: 4f0275f5 (Illegal Goods Store), a bonus of the Ultimate Edition.
-- Also left out: 39fd07b0 and 4163a849 (second ids of bars bar_sb_37 and bar_ds_07) and 0d820c07
-- (shoe_dn_05b): the game never marks them, even after three tries (18-12-2026).

local PLACES: { [string]: string } = {
    gang = "7fc09fac d8e66f3b c41c3def fb08eb6e ca5c31e9 aac2bafb 4b3cabc3 5fe3c3ea c6168629 865ff13b "
        .. "28173bc2 4058221e e1be0096 06f093e8 43cbea22 9571600d 7bdf2ca6 2163727e ae6567c4 f7cab3c1 "
        .. "2e7a0f25 0043448f 96c8a5c5 56e1500e 3953cce8 ab25ee93 d07a0139 4a01380e dfbba237 "
        .. "70e97b95 8e304ce4 2c2805fa cbc14f15 889f3695 8d415898 0199cf00 67370147 0c5eab74 ae66d898",
    ammunation = "048935d2 0a963c4a 0e43d9b9 0f75fd72 1a7dca3d 1ae9b45b 249ccb7f 261e547a 55342be3 55a97d21 66aa5b2a 685c3489 71600328 78fa3875 7d65545f 89308092 94603b73 96111c13 a728ec1d b489bb73 bdcb784e e3bd1ff0 f95106e5 fa34b644",
    autorepairgarage = "dede6f51",
    bank = "03aa7058 07b6e194 0c2f516b 1566072a 1dcac6d7 22c7ce5a 2b180578 2b79e9b6 4e0ef11d 6f955edd 7766a407 7e8e1a62 9b0e2588 9daaa2f6 a1eac464 a973392d b23735cd c55cca6c d47021cf e5ca5fc6 e9f95df9 ed362a35 f11a988d",
    bar = "03dd8613 06004f98 065f74b8 0ab28635 0c2a85b8 0ca78278 0d9cf71c 0e739645 0fd29481 1256548b 1285ec9d 13a1aa39 16829d42 16be747b 182b7e58 1a0bdefe 1a59fbd7 1b98eee1 1e936593 1e9ae0c9 2552bb0d 2593e8db 263e2aae 277938c4 287d8848 2cd1559d 2ecd479d 2f79ceb6 3005965e 31278e91 328963a6 3444e5da 366df1e5 36f096c2 39fe52a3 3cad7cb8 4096e371 44ebfcf3 44f0833e 480d6074 4833fb7d 49850e10 49d570ee 4a355801 4cbe5b97 4d1e5d04 4d879d99 4d960c99 509c7fdf 532eadd1 548b3c8b 575f6c07 59e5aaa1 5b07af6c 5c947bdc 5f55d97f 64fccfb8 6843bced 697fac4f 6ab105d5 6ded9d8f 6e3afea0 6ec7a41e 6f6105f6 6fde0a4b 7085e2a1 70db70f1 74f419b9 7e1207ea 82753b40 82dbcd4b 83e87480 88bdbfd9 88c0d82a 90f7d04d 9249b6f6 94c3856b 94cf4125 94f901cc 95e3c5a7 97470e64 9899469b 9a94a4aa 9cb4b8e4 9d20bdfc 9d21f05d 9d4012ff 9df93157 9e283742 9e7aec30 9f7b5075 a03b880a a0865a0b a12369cf a2d09ceb a30773f3 a3a6e7c7 a50cdd12 a54820ea a57a8e77 a6113b2a a686a8f1 a85c4039 a9382b16 a9e96b59 ac4d0108 ae8b9add ae957629 aec0c782 afecf08b b1a6a67c b1aed06b b2a427ab b2c82bf7 bb32540e bfcc5995 c4c3656a c4cf404b c7590549 caa6fe2b cc9376f7 cd5729cb cff7cd50 d08fc69e d613e97e deac2d5e e002aa09 e04df1ac e1182c5a e6cf5278 ecf905f1 ed0f8a63 eed59399 eef7289e f5041770 f84f55df fbbcc305 fede7f1d ff37176b",
    barber = "0543cd8f 16e4ab92 27476e39 32df8a88 423683f1 4661319f 48627a12 54794605 8804b508 a7ecd6d7 b5bebda2 b9a62751 bd239316 be139356 db91749f f2d4f14e fbbf83d9 fd2d6d37",
    bargainstore = "2ed3e69d eb2dff92",
    bartankard = "1612f291 4d228969 57db8c4c 802d95a2 9c38a86b 9f3a1d68 af8a7ea8 cc840dfc d4fbabc6 eec4fc57",
    bikemodshop = "80ab3a7b 9f69e448 a50a3046",
    carwash = "290b13ef 34ac0d68 6f238bcf ab510062 ad1f8b5c e5e040a8",
    clothesformal = "044c3c63 13c92460 15a46dc3 403e50e9 59907ece 9717e189 a157be14 b9696e72 e9e04003 f1133594",
    clothessports = "02d33cb6 03506874 1c5d5755 3ad2838c 44f2dbf4 47056b70 8deee3cd d675a6d4 d6e5c34f dbdefd6c f3608310 f588cce5",
    clothesthrift = "14d9cac7 3c48a423 69aa2ff2 77dc764b c7e86a75",
    clothing = "019f11dc 0985d8b4 1e1b9ed1 256fb94f 2fa8a029 4c1cee71 4cbb1968 547657f9 5dbf59ab 903454c4 a54f2e44 a848126f bb5262b2 c0c6b2e1 cf606978 d494779f d7118077 e8712bc0 f8124daf",
    convenience = "02ac6134 0bab32ce 16703b0b 16942e4a 1bbcb6f3 1d4eb308 22a6e5a1 242b298c 2b95adf0 2e364eaa 31211e9a 440c291e 45bb24f9 4647837b 4b7f9792 4ce53748 590f5f17 59124834 59e0db98 59e19801 5dbc7382 5ff9fcd3 63149819 65689e79 69fddb54 6b1d9c99 6f2e2636 73d254b9 7563e914 76e8aa7a 779f8d42 79eca914 7f6f79ad 83fed7a1 863e76c7 8c147a96 90c3765c 975d27c5 9adfda57 9b4c698d 9d630954 a8f78a48 aa24df40 aa369fcc aee411c4 b1b87b00 b250c982 b36c8845 b4138891 b86e5f9b ba991f38 c79987f5 c7abe44a cb1a5297 cf3fa435 d146b65b d1c33c01 d55baccd d6034104 d62ec2ce d8e7cb0b d9e40fe7 deaf37ba dfb782a4 e60a0b3d ec919f83 ed282625 ef5c3bd1 f2f92fff f3c726b7 faec63b5 ffb926cb",
    counter = "08891d21 1c657c50 1c76f73b 1f7b4c0c 217f8b1a 23637061 2370a5c7 2535bb59 2f3fc0d5 34377454 373eea2d 3a127545 3b777688 414c3872 480b6ceb 482cf592 4b799833 536a517b 549fc059 5cd74f39 6b2283c9 8bf1e0de 92853ecf 9ed36d90 b06b6dd0 b2f2922d b6a807f3 bc93f723 c00e35e4 c042f50f c5540659 cc0ac697 d30d554d d9cb6218 e265a47d f3ff6219 fb988362 ff679a4b",
    deli = "00be4c69 00cab041 039255cf 047c65a0 0560ec1b 077428a0 0993b464 0a1d014e 0ec3d8a4 11d46a89 14d08afa 155acc78 192f1295 1a4ec97e 1d31f93e 1d44aaa5 1d83e7b5 1df1c1ea 20c6c798 2187c7d1 2377aa5f 2fad8ca2 35998955 38971a44 3a10d57a 3a5131fc 3bc24496 420d80ee 4464a6eb 44a76170 4957a06d 4bf307af 4cff1eea 535d1894 54b90294 594426ca 599e0938 600e0c10 69f52d9e 6a4cc90a 6a65c8fa 6c8a9ad5 6f58710e 71129bd7 767a584e 78744379 7dc408c9 7eb6a348 818a8fb6 89319fd0 8cc0951b 90877e69 9206c039 937a8f65 9da91dea 9db8dbd4 a33152b7 a644f59e a6d60f50 a6e0bfb7 a829a502 abddf5dc ac0eb327 ac47fdc5 af3bc026 b2f0c63c b98b913f bb849f23 bc58c561 bd00b6d8 c4c68aba c5c1cfcf c90cb7f3 cc06388d cc31dda4 cce9677d d821eaf5 d91405ea da987e69 dcce557d de4fb19f df99360c e429fd09 e803b343 e88da75d eb43741f f01bc191 fd706141 feaa72b4 ff628f3d",
    drivethru = "0132eb03 094d83bf 35a7dcba 35ae654d 4c732090 518f8d7e 56bee069 6039c5ec 7ce8f9d7 7fc669eb 9fb885dc aa9256b4 cbe26957 cdf6f0bf e60972c1 ebc89332",
    electronics = "25aac4d7 26c63c26 26c8485e 2ac28a8b 41e60db3 49e334ce 68866258 6d81d31d 818c93eb 961cb7bc 9c5da48d a56c7b52 a57376f8 ad7aaa33 b3a16e35 d74cabf5 e316cb9b",
    electronicspawn = "02a97e0b",
    fastfood = "04ceda3c 40133175 4cb2501f b11f8471 bc291d78 e94367ce eaa6da44 ebde8fce fea7bb55",
    fastfooddrivethru = "09a89abc 1a6ee210 3ab1ff72 3f25a897 6376511e 677722e1 69f05d99 91475d35 973c2c49 b2d46cfc b6f080e3 c6160d96 d4764cc9 d6237945",
    foodtruck = "0752dc8a 075c0d27 084ed23e 0b0832e4 0b21663a 143a7aa8 29d41200 2a51293d 2d6a1fb6 35c24d2f 379019dc 37ad04e1 3eaa3fd5 3f3f511e 5222e881 7da64059 84b39ee9 8601666b 863d1e71 8679d84b 8ab42149 8bd907e9 91837c54 91c89f28 91e23d92 9e218075 9f922489 9f9d5ccd a4a8ded3 ac079cff b0db3705 b787221e ba460858 c205902e d19c4c2f d26578fc d81e9a0a db047b4e dd118bda ec40635c f472b57b f836f261 fc6ee4fe fe3961f6 fe69e330",
    gym = "005ecb09 01066c5a 3ba85269 76ae6ff1 80ed86d1 91c6153b 995ce59a a5d2a9d0 e4458b5b",
    impound = "0bfa5526 1765e4e1 1a2bb80f 1afc6c9a 293960cf 49d69ad9 6d169dce 6f84bd46 89928cb0 bbce07eb d3bdf462",
    jewelry = "0179139d 16ac21b3 32ebec61 428c8127 47cc4c94 58cf004b 66a032cd 6a9ef610 827f773c 89602855 a392952e b349f375 bc9492c2 becb39d8 caa6518e cbac4a98 df2db5c7 f96c2437 f9dbbf07 ffb6d4a4",
    jewelrypawn = "b2660dd9 d28cd5fa",
    juicebar = "709bef6d 8b9c1610 8f0fd7f0 bd4d04b3",
    kiosk = "01cdc392 029b9ba7 029cce7a 03b9c146 04dddf2c 10a6a3d4 13896709 15e14f9b 16f5eca7 18daba07 1c62c94b 21bd4773 2306d958 2635caf3 268e18f5 35e32a31 39c0b8ec 3de16ff3 3ec08179 400e17fa 40c33655 41bd9821 41e30a47 45e579a8 4694facc 4706a56b 48a95112 4fed42ea 52e21142 563da9c4 57d2fd51 589a2fa5 6008fe8c 613dc328 6a4c2d08 6da27e54 6e1b622c 6ef09c5b 70fbd625 7d24108e 7f25d954 7fa651cc 83939bd0 83f6559b 8b51551c 9213f350 959456db 961640d5 9b8576d7 a116bc86 a20f8e32 a33a92a7 a8a66062 ad78ec06 ad999aff af4b186d b63a02b9 bc4980e2 bdb2b6be bf9a3f00 bfb00a6c c05e5604 c121cf0b c2c68c10 c3c60a66 c8b2a7aa ca9202c8 cc7c6b7c cd9a26da d3bca1d1 d3e7f1e2 d573904f e081cdd2 e12d0f68 e5255b62 ea2ad4a5 ed04a63a f4560e6f f661d672",
    liquor = "03040242 66766cdb 6f11c9d9 74b5f13b 75489175 7927fc97 7ce0aade a6bc8c2f ada38d42 c36b9e22 cbcf59dd d51cefaa d8d1e843 e84c867e",
    loan = "0f8eecb0 b0246bc1 bf67d280 c3119f9e d5b94534 edde6d45 f81da5ed",
    modshop = "22818a74 43a5885a 4af2946e 668b6175 7ccf6b5b 9acba35c a12c7e4e a18dfe8c b141812b f780caa4 fab575e7",
    nightclub = "9864a5fc f3cca870",
    pawn = "20d8b5db 21d99007 2d638f9a 37e744ca 3f25767f 4d08abbc 623f0093 76ec4459 77f44c32 b57115fe e5454bee e88ce2b2 ffe1c6ce",
    payandspray = "0ee4eadd 1a8a7c2e 21537da3 25516f8a 2d9346e8 461c3e5c 4f540df1 53fb0816 56ea0338 7355b3ad 79d515fe 92d27ca9 a1d43616 a8638f41 bea2814c bed5a563 c9ef827f cc3d67f4 cf647986",
    shoe = "01b23334 1c4d0dc9 2806b5e2 3da37f9d 494c50e9 5a44b773 5d59d165 5da8564d 654e08fc 8805a4d0 9b4670be b6ef722f d3b919d6 da93b199 dc29a165 e4fbbc5b e9197b4f",
    souvenir = "0213e27a 03d58b59 198039bd 220f3734 2535651f 2cd14432 2cf35049 32799967 380b7111 3cc94b50 41638674 47bd0bef 557589b8 5fe498ba 73d70265 8a812fb9 9263f619 a12e9333 b1015c40 b6854c5f be78ee15 e5780132 ec515c51 fc09488a",
    standaloneclothing = "1fb0d2b1 441f396e 4b893432 4c89ea30 5f8935b4 885bc2a2 9d8ef090 ac8494b7 d6e83e46",
    tattoo = "07d34097 0d0374ef 2ef99cd1 30788ff5 392038c4 4327299f 524fdb02 8c787910 a24eed7f d593dc9e e6ea2da1",
    vehiclechargepoint = "0119dfbc 02392936 02c8b278 02efb45e 04217f9e 064bfb77 06b4ab84 0a608b7e 0c82ea0a 11740287 12e46619 14f56a8e 17788058 1b353d55 1bf8f726 1efd5f7d 20d90212 21336ee9 24684516 248ee933 24b04b8e 24d31466 275f2e5d 34f2053f 36e3fd5a 37172e8e 3d363be4 3ec145a7 3edbe9fd 3fe1d0cb 406af8b3 42534dc2 427e760a 429d7aca 434e29f7 45e081eb 485b12e3 4ada549c 4cdade69 4d4d417b 4fbe5b29 508d593b 5250f9c0 549051c7 563a1258 5a1d2f1f 5ac28933 5aed2a23 5af453ea 5b9f78d2 5c6a02c9 5d384b3a 6114629b 643a863d 6451b99f 678a9227 69eff42c 6f44d37f 700eec7d 75d911ba 7708214c 782de106 7dcfb04a 7e55de6f 7e61088e 7ee77a13 82b3a37c 835d1d23 857e9328 8b0eaa13 8bd3dff9 8cc6c459 91b17f49 98285275 98c14fe3 9d72065d 9e7cd853 a408a2e3 a65d934f a66accad a788afd0 a8700bba adb87498 ae3a895d afabe985 b227d713 b297af27 b453448c b7fa7685 b8202315 b8964e98 b9b8ffd0 ba136743 bd329ed1 bf8d5ffb c15e6046 c35beb42 c595c605 c791d798 cacd7387 ce6ddd82 cf03a89d d0cc398c d2ae8a36 d377138d d5f0c3b1 d6c5a4e7 d8532c1e dbc41f04 e01fd1ee e1c05a1d e39d80a3 e425fb20 e55c440d e7a22ccd e86700c8 edef8d0c eecf35a3 f0570071 f47b8dbb f676800c f8a1bec7 f97bd8b4 fabad491 faef1334 fd482013 fdacb74e",
}

local IS_DISC_NATIVE = "MISC::_IS_DISCOVERED_CONTENT_LOCATION"
local SET_DISC_NATIVE = "MISC::_SET_DISCOVERED_CONTENT_LOCATION"
for _, name in ipairs({ LANGUAGE_NATIVE, IS_DISC_NATIVE, SET_DISC_NATIVE }) do
    local s = vise.storage.get("guard:" .. name)
    if s == "pending" then
        s = "broken"
        vise.storage.set("guard:" .. name, s)
        vise.log("map-reveal: " .. name .. " crashed the game last time; it stays off")
    end
    guard_state[name] = if type(s) == "string" then s else "untested"
end

-- Guarded call that returns the native's results: (ok, ...).
local function gcall(name: string, sig: string, ...): (boolean, ...any)
    local state = guard_state[name]
    if state == "broken" then
        return false
    end
    if state ~= "ok" then
        vise.storage.set("guard:" .. name, "pending")
    end
    local r = table.pack(pcall(vise.native.call, name, sig, ...))
    if state ~= "ok" then
        guard_state[name] = if r[1] then "ok" else "broken"
        vise.storage.set("guard:" .. name, guard_state[name])
        vise.log(string.format("map-reveal: %s -> %s (%s)", name, guard_state[name], tostring(r[2])))
    end
    return table.unpack(r, 1, r.n)
end

local places: { { kind: string, h: number } } = {}
for kind, list in PLACES do
    for id in string.gmatch(list, "%x+") do
        table.insert(places, { kind = kind, h = tonumber(id, 16) :: number })
    end
end

local poi_request: string? = nil -- "show" | "undo", set by the menu, run in the tick

-- nil when the native is unavailable.
local function is_discovered(h: number): boolean?
    local ok, d = gcall(IS_DISC_NATIVE, "u32->b", h)
    if not ok then
        return nil
    end
    return d == true
end

-- The game applies most changes with a delay: right after setting 51 places in one tick only 11
-- read back as discovered, a minute later 48 (18-12-2026). So a job sets one place every
-- JOB_EVERY_S, checks them all JOB_SETTLE_S after the last one and
-- repeats the ones that did not take, up to JOB_ROUNDS times.
local JOB_EVERY_S = 0.1
local JOB_SETTLE_S = 1.0
local JOB_ROUNDS = 3
local job: any = nil -- { on, todo = {id}, i, next_at, round, n }

local function stored_places(): { string }
    local stored = vise.storage.get("poi_set")
    local ids = {}
    for id in string.gmatch(if type(stored) == "string" then stored else "", "%x+") do
        if not table.find(ids, id) then
            table.insert(ids, id)
        end
    end
    return ids
end

local function start_job(todo: { string }, on: boolean)
    job = { on = on, todo = todo, i = 0, next_at = clock, round = 1, n = #todo }
    show_banner(T(if on then "places_start" else "undo_start", #todo), 4.0)
end

-- Marks every place that is not discovered yet. Their ids go to storage ("poi_set", hex list)
-- before anything changes, so "undo" touches only these, also after a crash.
local function show_places()
    local todo = {}
    for _, place in places do
        local d = is_discovered(place.h)
        if d == nil then
            show_banner(T("places_failed"), 5.0)
            return
        end
        if not d then
            table.insert(todo, string.format("%08x", place.h))
        end
    end
    if #todo == 0 then
        show_banner(T("places_none"), 4.0)
        return
    end
    local ids = stored_places()
    for _, id in todo do
        if not table.find(ids, id) then
            table.insert(ids, id)
        end
    end
    local list = table.concat(ids, " ")
    vise.storage.set("poi_set", list)
    if vise.storage.get("poi_set") ~= list then
        show_banner(T("places_not_saved"), 5.0)
        return
    end
    start_job(todo, true)
end

local function undo_places()
    local ids = stored_places()
    if #ids == 0 then
        show_banner(T("undo_none"), 3.0)
        return
    end
    start_job(ids, false)
end

local function job_step()
    local j = job
    if clock < j.next_at then
        return
    end
    if j.i < #j.todo then
        j.i += 1
        if not gcall(SET_DISC_NATIVE, "u32,b->", tonumber(j.todo[j.i], 16), j.on) then
            job = nil
            show_banner(T("places_stopped"), 5.0)
            return
        end
        j.next_at = clock + (if j.i < #j.todo then JOB_EVERY_S else JOB_SETTLE_S)
        return
    end
    local left = {}
    for _, id in j.todo do
        if is_discovered(tonumber(id, 16) :: number) ~= j.on then
            table.insert(left, id)
        end
    end
    vise.log(string.format("map-reveal: places round %d (%s): %d of %d left", j.round, tostring(j.on), #left, j.n))
    if #left > 0 and j.round < JOB_ROUNDS then
        j.todo, j.i, j.round = left, 0, j.round + 1
        return
    end
    job = nil
    for n = 1, #left, 20 do
        vise.log("map-reveal: places without effect: " .. table.concat(left, " ", n, math.min(n + 19, #left)))
    end
    -- Keep only what the mod really changed: shown places, or after "undo" what is still shown.
    local keep = {}
    for _, id in stored_places() do
        if (table.find(left, id) ~= nil) ~= j.on then
            table.insert(keep, id)
        end
    end
    vise.storage.set("poi_set", table.concat(keep, " "))
    show_banner(T(if j.on then "places_done" else "undo_done", j.n - #left, j.n), 8.0)
end

-- VISE menu (Lua mods page) ----------------------------------------------------------

local bridge: any = nil
local page: any = nil

local function set_menu_label(text: string)
    if page ~= nil then
        pcall(page.set_label, page, "reveal", text)
    end
end

-- First press asks, a second one within confirm_s starts the reveal.
local function request_reveal()
    if revealing then
        show_banner(T("fog_busy"), 2.0)
    elseif clock < confirm_until then
        confirm_until = -1.0
        set_menu_label(T("reveal"))
        revealing = true
        rx, ry, sent = X0, Y0, 0
        reveal_started = clock
        show_banner(T("fog_start"), 3.0)
    else
        confirm_until = clock + CONFIG.confirm_s
        set_menu_label(T("reveal_confirm"))
        show_banner(T("fog_ask"), CONFIG.confirm_s)
    end
end

-- Called once the language is known: a page's texts cannot all be changed later.
local function build_menu()
    local ok_lib, MenuBridge = pcall(function()
        return require("menu_bridge")
    end)
    if ok_lib and type(MenuBridge) == "table" then
        local ok_menu, menu_error = pcall(function()
            bridge = MenuBridge.new()
            page = bridge:add_menu(
                "map_reveal",
                T("menu_title"),
                T("menu_text")
            )
            page:add_action(
                "reveal",
                T("reveal"),
                T("reveal_text"),
                function()
                    request_reveal()
                end
            )
            page:add_action(
                "poi_show",
                T("show"),
                T("show_text"),
                function()
                    poi_request = "show"
                end
            )
            page:add_action(
                "poi_undo",
                T("undo"),
                T("undo_text"),
                function()
                    poi_request = "undo"
                end
            )
            bridge:sync(true)
        end)
        if not ok_menu then
            bridge = nil
            vise.log("map-reveal: no menu page: " .. tostring(menu_error))
        end
    else
        vise.log("map-reveal: menu_bridge not found: no menu page")
    end
end
local menu_sync_s = 0.0

-- Loop -------------------------------------------------------------------------------

vise.on_tick(function(dt: number)
    local step = math.clamp(dt, 0.0, 0.25)
    clock += step

    if bridge ~= nil then
        pcall(function()
            bridge:poll()
            menu_sync_s += step
            if bridge:is_dirty() and menu_sync_s >= 0.25 then
                menu_sync_s = 0.0
                bridge:sync(false)
            end
        end)
    end
    if confirm_until > 0.0 and clock >= confirm_until then
        confirm_until = -1.0
        set_menu_label(T("reveal"))
    end

    if not vise.native.available() then
        return
    end

    if language == nil then
        local ok, id = gcall(LANGUAGE_NATIVE, "->i32")
        language = if ok and type(id) == "number" then LANGUAGE_IDS[id] or "en" else "en"
        vise.log(string.format("map-reveal: game language %s -> %s", tostring(id), language :: string))
        build_menu()
    end

    if poi_request ~= nil and job == nil then
        local req = poi_request
        poi_request = nil
        if req == "show" then
            show_places()
        else
            undo_places()
        end
    end

    if job ~= nil then
        job_step()
    end

    if revealing then
        step_reveal()
    end
end)

vise.ui.on_hud(function()
    local y = 192
    if banner_text ~= nil and clock < banner_until then
        vise.ui.draw_rect(24, y, 380, 30, 0.05, 0.07, 0.14, 0.85, 6.0)
        vise.ui.draw_text(36, y + 7, banner_text, 0.95, 0.95, 1.0, 1.0)
        y += 36
    end
    if revealing then
        vise.ui.draw_text(
            24,
            y,
            T("fog_progress", math.floor(sent * 100 / total)),
            0.55,
            0.75,
            1.0,
            0.9
        )
    end
end)

vise.log("map-reveal: loaded (VISE menu > Lua mods > Reveal map)")
