# Launch plan: Steam first

Rouletter launches on **Steam** first as a **premium game** (one price, no ads, no in-app purchases). Phones come later. This page lists what has to happen, in order, and what only you (the developer) can do. Steam's rules change, so check each step against the Steamworks documentation when you reach it.

Written 14 December 2026.

## What only you can do
These need a person, money or an identity, so the repo can't do them:

| Step | Cost | Lead time |
|---|---|---|
| Open a Steamworks partner account (identity, bank and tax forms) | free | a few days to clear |
| Pay the Steam Direct fee for the app | $100 per app (recouped after $1,000 in sales) | instant, then the App ID appears |
| Fill in the store page, upload capsules and screenshots, answer the content survey | | store page review: a few working days |
| Put the page up as **Coming Soon** | | **at least 2 weeks** before release (longer is better: wishlists) |
| Upload a build and request a build review | | a few working days |
| Set the price and press Release | | |

Things the game still needs from you (search the repo for `TODO(launch)` once they are wired in):
- **Your credit name** and **studio / seller name** (credits screen, store page).
- **A support email or URL** for the Options "Feedback" link and the store page. Keep it out of git until you're happy for it to be public.
- **The price.** Similar indie roguelikes sit at $9.99 to $14.99. Steam's regional pricing suggestions fill in the rest.
- **Where the privacy policy lives** (`docs/privacy.md` is served by GitHub Pages as `https://sugnauk.github.io/Rouletter/privacy.html` once `main` deploys).

## Decide: the free builds
Today every push to `main` publishes the **whole game for free**: the web build on GitHub Pages
(`deploy-web.yml`) and Windows/Linux/macOS downloads as GitHub Releases (`desktop.yml`). The repo
itself is public. For a paid Steam game, pick one before the store page goes up:

- **Keep a free web demo, stop free downloads (recommended).** Turn the web build into a demo
  (for example nights 1 and 2 only, with a "Wishlist on Steam" card at the end), stop attaching
  desktop builds to GitHub Releases, and make the repo private. A demo also lets you join Steam
  Next Fest.
- **Go fully paid.** Stop the Pages deploy (keep only `privacy.html` there) and the desktop
  Releases, and make the repo private.
- **Stay open.** Keep everything free and public and sell on Steam for convenience and support.
  Some players will pay, but expect far fewer sales.

Making the repo private changes GitHub Pages: on a free GitHub plan, Pages needs a public repo,
so host `privacy.html` elsewhere (any static host) or keep a tiny public repo just for it.
None of this is done yet: it is your call.

## Timeline
A path you can start this week. Dates assume you open the account now; slide them if not.

| Week of | What |
|---|---|
| 14 Dec 2026 | Open Steamworks, pay the fee. Repo: release-ready build, Steam integration, store assets. |
| 21 Dec | App ID arrives: drop it into `tools/steam/` (see "Steam setup" below). Build the store page from `docs/store/`. Submit it for review. |
| 4 Jan 2027 | Store page live as **Coming Soon**. Start the wishlist push (below). Run a playtest round with `docs/playtest.md`. |
| Jan to Feb | Fix playtest findings, upload the build, request build review. Optional: a free **demo** for the next Steam Next Fest (Fests run in February, June and October; sign-up closes weeks before). |
| Feb or later | Release. Pick a date clear of big launches in the genre. |

Releasing during or just after a Next Fest you took part in works well; releasing with almost no wishlists does not. A common target is a few thousand wishlists before release.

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
