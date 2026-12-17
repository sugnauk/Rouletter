# Steam

Everything the Steam release needs that can live in the repo. The game only talks to Steam through `core/platform.gd`, which does nothing unless the GodotSteam extension is present and the Steam client is running. So the web and GitHub builds are unaffected.

## Achievements
There is one achievement per Feat: 47 in all, with API names `FEAT_<ID>` (for example `FEAT_STRAIGHT_UP`).

- `achievements.csv`: API name, display name, description and group, plus the icon file names.
- `achievement_icons/`: a 256x256 icon and its greyed `_locked` twin for each.

Both are generated. Rerun the generator after adding or renaming a Feat:

```bash
godot --headless --path . -s tools/steam/make_achievements.gd
```

**In Steamworks** (App Admin > Stats & Achievements), add each row as an achievement with that API name, name, description and the two icons. Publish the changes.

**In the game:**
- earning a Feat calls `Platform.unlock(id)`;
- at start-up `Platform.sync(profile.feats)` unlocks every Feat the profile has already earned, so earlier progress carries over.

## Steam Cloud
Saves live in Godot's user folder. Turn on **Auto-Cloud** (App Admin > Cloud) with these roots:

| OS | Root | Subdirectory | Pattern |
|---|---|---|---|
| Windows | WinAppDataRoaming | `Godot/app_userdata/Rouletter` | `profile*` |
| Linux / Steam Deck | LinuxXdgDataHome | `godot/app_userdata/Rouletter` | `profile*` |

The `profile*` pattern matches these files:
- `profile.json`, the progress;
- `profile_run.save`, the run in progress;
- their `.bak` backups.

Give it a byte quota of 5 MB and 50 files.

## GodotSteam
The Steam build adds the **GodotSteam GDExtension** (MIT licence) at export time, so it is never committed. `addons/godotsteam` is git-ignored.

- **Get a release:** download a GodotSteam GDExtension release built for **Godot 4.7** from the GodotSteam website or the Godot Asset Library.
- **Set the URL:** put its zip's download URL in the repository variable `GODOTSTEAM_URL`.
- **Testing on your own machine:**
  1. unzip it so `addons/godotsteam/*.gdextension` exists;
  2. put a `steam_appid.txt` holding your App ID next to the project (git-ignored);
  3. start Steam, then run the game.

  The log says `Steam not started: ...` if it couldn't connect.

`core/platform.gd` reads `steamInitEx`'s arguments at run time, because they changed between GodotSteam releases. Either style works.

## Builds and uploads
`.github/workflows/steam.yml` exports Windows and Linux (the Deck runs the Linux build), adds GodotSteam and uploads both to the beta branch `staging`. It is skipped until these are set in the repo settings:

| Kind | Name | What |
|---|---|---|
| Variable | `STEAM_APP_ID` | the App ID |
| Variable | `STEAM_DEPOT_WINDOWS`, `STEAM_DEPOT_LINUX` | depot IDs (default App ID + 1 and + 2, Steam's usual numbering) |
| Variable | `GODOTSTEAM_URL` | see above |
| Secret | `STEAM_USERNAME` | a separate Steam account with build-upload rights only (Steamworks > Users & Permissions) |
| Secret | `STEAM_CONFIG_VDF` | that account's saved steamcmd login, base64-encoded (see the `game-ci/steam-deploy` instructions) |

It runs by hand (Actions > Steam builds > Run workflow), or on a push to `main` that changes the version. Check the build on the `staging` branch, then set it live in Steamworks (Builds > set default branch).

**Launch options in Steamworks:**
- **Windows:** `Rouletter.exe`;
- **Linux:** `Rouletter.x86_64` (also used by the Deck).

## Leaderboards

Every Daily and Weekly gets its own board, made by the game the first time someone finishes it:
`DAILY_D<day>` and `WEEKLY_W<week>` (`core/platform.gd`). Nothing needs setting up in Steamworks;
boards are created with "descending, numeric". Steam keeps each player's best.

A board score is one 32-bit number (`Platform.board_score`): a win adds 1,000,000,000, each
night cleared 100,000,000, and the Take goes in on a log scale (6 decimal places of log10), so
the order matches the game's own records. The Steam community page shows that raw number; the
game decodes it. The details array holds `[nights, won]`.

The end screen of a Daily or Weekly shows your rank and the leader once Steam answers. Off Steam
nothing changes: the local record and share code work as before.

## Rich Presence

Friends see what you're doing ("Night 3 - European - needs 1.20K Take", "Night 2 - shopping in
the Cage", "In the lobby"). Upload `tools/steam/rich_presence.vdf` in Steamworks under
Community > Rich Presence Localization (English), or presence shows only the raw token.

## Steam Deck
These are the Deck Verified checks the game is built for:
- **Controller:** works with the built-in controller throughout, on the gamepad cursor and buttons. The `gamepad` UI smoke covers this.
- **Screen:** fits 1280x800 at the default text size. Run the smoke at that size.
- **No launcher**, and no text input is needed.
- **Glyphs:** controller glyphs follow the Xbox layout (A/B/X/Y), which matches the Deck.
