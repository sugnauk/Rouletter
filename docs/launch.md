# Launch plan: Steam first

Rouletter launches on **Steam** first as a **premium game at £2.99** (one price, no demo, no ads, no in-app purchases). Phones come later. This page lists what has to happen, in order, and what only you (the developer) can do. Steam's rules change, so check each step against the Steamworks documentation when you reach it.

Written 14 December 2026; price and demo decided 16 December 2026.

## Where things stand
| | State | Notes |
|---|---|---|
| The game | ready (1.0.0-rc2) | tests and scripted tours pass |
| Steam achievements, Cloud notes, upload workflow | ready, switched off | needs the App ID (`tools/steam/README.md`) |
| Store copy, tags, requirements, content survey | ready | `docs/store/description.md`, `content_survey.md` |
| Screenshots (8 at 1920×1080) | ready | staged from scripted tours; swap in shots from your own best runs if you can |
| Capsules and library art | placeholder | baked from the home-screen table; a commissioned capsule is worth it |
| Trailer | draft | 1 min auto-cut (`tools/cut_trailer.sh`, see `docs/store/README.md`); re-cut from real runs for launch |
| Privacy policy | text ready | needs a home once the repo is private (see below) |
| Credit name | done: **sugnauk** | credits, copyright and `LICENSE` |
| Studio / seller name, support email or URL | **missing** | `TODO(launch)` in the repo (the seller name falls back to the credit name) |
| Free builds hidden | **not yet** | checklist below |

## What only you can do
These need a person, money or an identity, so the repo can't do them:

| Step | Cost | Lead time |
|---|---|---|
| Open a Steamworks partner account (identity, bank and tax forms) | free | a few days to clear |
| Pay the Steam Direct fee for the app (**paid**, 17 Dec 2026) | $100 per app (recouped after $1,000 in sales) | instant, then the App ID appears |
| Fill in the store page, upload capsules and screenshots, answer the content survey | | store page review: a few working days |
| Put the page up as **Coming Soon** | | **at least 2 weeks** before release (longer is better: wishlists) |
| Upload a build and request a build review | | a few working days |
| Set the price (**£2.99**: US base $3.99, set GBP to £2.99 by hand, accept Steam's suggestions elsewhere) and press Release | | |

Things the game still needs from you (search the repo for `TODO(launch)` once they are wired in):
- **Studio / seller name**, if different from **sugnauk** (credits screen, store page).
- **A support email or URL** for the Options "Feedback" link and the store page. Keep it out of git until you're happy for it to be public.
- **The price: decided, £2.99** (US $3.99). Steam keeps 30%, so the $100 fee is paid back after roughly 330 sales at $3.99 (gross). An optional 10–20% launch discount is allowed under Steam's discount rules; check them in Steamworks before setting one.
- **Where the privacy policy lives** (`docs/privacy.md` is served by GitHub Pages as `https://sugnauk.github.io/Rouletter/privacy.html` once `main` deploys).

## Decided: fully paid, no demo
Rouletter sells on Steam only, with no free demo. Today the **whole game is still free**: the repo
is public, every push to `main` publishes it to GitHub Pages (`deploy-web.yml`), and version
changes on `main` attach Windows/Linux/macOS downloads to GitHub Releases (`desktop.yml`;
v0.3.39 to v0.3.65 are up now). Hide it before the store page goes up:

1. **Don't merge to `main`** until step 2 is done: a merge publishes the full game again.
2. **Stop publishing the game.** Make `deploy-web.yml` publish only `privacy.html` (or turn it
   off), and drop the "Publish GitHub Release" step from `desktop.yml` (keep the artifact builds
   for checking exports). Claude can make this change when you ask.
3. **Delete the old GitHub Releases** and their tags (repo > Releases).
4. **Make the repo private** (Settings > General > Danger Zone). On a free GitHub plan Pages then
   stops, so host `privacy.html` elsewhere (a tiny public repo or any static host) and use that URL
   on the store page. Private repos also get a limited number of free Actions minutes a month.
5. **Drop the "Play in your browser" link** from `README.md`.

Copies already downloaded can't be recalled, but they are old pre-launch builds.

## Timeline
A path you can start this week. Dates assume you open the account now; slide them if not.

| Week of | What |
|---|---|
| 14 Dec 2026 | Open Steamworks, pay the fee. Repo: release-ready build, Steam integration, store assets. |
| 21 Dec | App ID arrives: drop it into `tools/steam/` (see "Steam setup" below). Build the store page from `docs/store/`. Submit it for review. |
| 4 Jan 2027 | Store page live as **Coming Soon**. Start the wishlist push (below). Run a playtest round with `docs/playtest.md`. |
| Jan to Feb | Fix playtest findings, upload the build, request build review. Hide the free builds (checklist above). |
| Feb or later | Release. Pick a date clear of big launches in the genre. |

Steam Next Fest needs a demo, so it's out; wishlists come from the Coming Soon page, short clips of big counts, streamers and Steam Playtest. Releasing with almost no wishlists goes badly. A common target is a few thousand wishlists before release.

## Wishlist push and press
- **Press kit:** `docs/store/` has the description, feature list and screenshots. Add the trailer once it's cut.
- **Trailer:** raw clips come from `tools/trailer.sh` (see `docs/store/README.md`). Keep it under a minute; show a big TAKE × MULT count in the first five seconds.
- **Where to post:** r/roguelikes, r/IndieGaming, r/godot, Bluesky, TikTok/Shorts clips of big counts, and roguelike YouTubers and streamers (send them keys once the build is ready).
- **Steam Playtest** (a free, separate app page) can gather testers without spending wishlists.

## Age ratings and simulated gambling
Rouletter shows simulated gambling: roulette with pretend money. There is no real money, nothing to buy and no cash-out.

**On Steam:**
- **Age gate:** Steam has no single age rating. Your answers to its **content survey** decide whether the page gets an age gate. Answer truthfully: gambling is depicted, with no real money, no purchases and no cash-out. That does not call for a mature-content gate. The answers are drafted in `docs/store/content_survey.md`.
- **Australia:** classifies simulated gambling as **R18+**, and Steam now asks for a credit card there before showing R18+ games. That is a real but local hurdle.
- **Other regions:** some, Indonesia for example, take extra detail from the survey for games that show gambling.

**Europe (PEGI) and the rest, for later:**
- **PEGI's rule:** PEGI's rule has been that teaching or glamorising simulated gambling means **PEGI 18**.
- **Balatro's case:** Balatro was first rated 18 for exactly this, then cut to **12** on appeal because of its "mitigating fantastical elements". PEGI said it would make its gambling criteria more nuanced.
- **When it matters:** a PEGI or IARC rating matters for consoles, phones and boxed copies, not for Steam today.

**What the game does to keep the rating low** (done in 1.0.0-rc1):
- **Leans on the fantasy:** a debt to Mr. Vance, Enforcers, mythic chips, House Rules that bend payouts, and a wheel that is always fair.
- **Avoids real-casino tips:** no copy promises you can beat a real casino, and no lines read as real-world betting advice.
- **No real brands:** no links to, or imitation of, real casinos or betting brands.

**Phones, later:**
- **Ratings:** expect **17+ on iOS** and an 18 in some IARC regions.
- **Visibility:** those ratings hide the game from younger players and make featuring less likely. That is the main reason Steam goes first.
- **Google Play:** new personal accounts must run a **14-day closed test with at least 12 testers** before they can publish, so start that early when the time comes.

## Steam setup (once the App ID exists)
See `tools/steam/README.md`. In short:
1. **Achievements:** in Steamworks, add the 47 achievements from `tools/steam/achievements.csv`, with their icons from `tools/steam/achievement_icons/`.
2. **Steam Cloud:** turn on **Auto-Cloud** for the `user://` files listed in `tools/steam/README.md`.
3. **Uploads:** set the repository variables `STEAM_APP_ID` and `GODOTSTEAM_URL`, and the secrets `STEAM_USERNAME` and `STEAM_CONFIG_VDF`. The `steam.yml` workflow then uploads each release to the beta branch `staging`.
4. **Content survey and store page:** fill them in from `docs/store/`.
5. **Steam Deck:** request a Steam Deck compatibility review. The game supports gamepads throughout and has been checked at 1280x800.
