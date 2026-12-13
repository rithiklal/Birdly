# Panchapakshi — iOS app

A SwiftUI iPhone app for the Panchapakshi Shastram (Bhogar's five-bird system). It shows which of the five birds is ruling, eating, walking, sleeping or dying right now, for the user's own bird and place. Free + Pro subscription.

## What's inside

| Folder | What it is |
|---|---|
| `Packages/PanchapakshiCore` | The calculation engine (pure Swift, no UI). Sunrise/sunset, tithi, paksha, nakshatra, yamams, sub-periods, ratings, birth bird. Has its own unit tests. |
| `App/Sources` | App state, StoreKit 2 subscriptions, location, notifications, theme |
| `App/Views` | Screens: Onboarding, Now, Planner, Birds, Profile, Paywall |
| `App/Resources` | App icon, bird icons, privacy manifest |
| `App/Configuration.storekit` | Local test subscriptions (no App Store account needed to test purchases in the simulator) |
| `project.yml` | XcodeGen spec that generates the Xcode project |
| `.github/workflows/ios.yml` | Cloud build check on every push (free, no Apple account) |
| `codemagic.yaml` | Cloud build + upload to TestFlight (needs Apple Developer account) |

### Free vs Pro

| Free | Pro (₹149/month or ₹999/year, 1-week free trial on yearly) |
|---|---|
| Your bird, today's live "Now" screen, today's full yamam table, bird guide | 7-day planner and any date up to a year ahead |
| 1 person | Up to 8 family/friends' birds |
| — | Alerts before each Excellent window |

Prices and limits are in `App/Configuration.storekit` and `App/Sources/Config.swift`.

## How the engine was checked

- The bird/activity rules (shukla & krishna, day & night, all 7 weekdays) were checked against 36 cases taken directly from the book's verses — all pass.
- Sun and Moon positions were compared with the PyEphem astronomy library: within 0.02°. Sunrise/sunset within a few seconds across 5 cities and 60 dates.
- Run the tests yourself: `cd Packages/PanchapakshiCore && swift test`

---

## Option A — Build on a Mac

1. Install Xcode 16 (App Store) and Homebrew, then: `brew install xcodegen`
2. In this folder: `xcodegen generate`
3. Open `Panchapakshi.xcodeproj`
4. Select the **Panchapakshi** target → *Signing & Capabilities* → choose your Team.
5. Pick an iPhone simulator and press **Run**. Purchases work in the simulator using the local StoreKit file (already set in the scheme).

## Option B — No Mac (you're on Windows)

**B1. Free build check with GitHub Actions**
1. Create a GitHub repository and upload this folder (GitHub Desktop works on Windows).
2. Open the repo's **Actions** tab. The "iOS build" workflow runs the engine tests and compiles the app on a Mac in the cloud. A green tick means it builds.

**B2. Get it on your iPhone / App Store with Codemagic**
1. Join the Apple Developer Program ($99/year) — required for any App Store app.
2. In App Store Connect: create the app with bundle ID `com.yourcompany.panchapakshi` (or your own — see "Change before release").
3. App Store Connect → Users and Access → Integrations → create an API key (App Manager role). Download the .p8 file.
4. Sign up at codemagic.io, connect your GitHub repo, and under Team → Integrations → Developer Portal add the API key, naming it **ASC key** (the name `codemagic.yaml` uses).
5. Start the **ios-release** workflow. It signs the app, builds it and uploads it to TestFlight. Install the TestFlight app on your iPhone to try it.

## Option C — Personal use on your own iPhone (Windows, free)

The workflow `.github/workflows/personal-ipa.yml` builds a **personal** version with every Pro feature unlocked and no App Store connection, and saves it as `Panchapakshi-personal.ipa`.

1. On GitHub: Actions → **Personal iPhone app** → open the latest green run → download **Panchapakshi-personal-ipa** (a zip) and unzip it to get the `.ipa`.
2. On Windows install **iTunes from apple.com** (not the Microsoft Store version) and **Sideloadly** from sideloadly.io.
3. Connect the iPhone by USB, tap **Trust** on the phone.
4. In Sideloadly: drag in the `.ipa`, enter your Apple ID, tick *Automatic refresh* if offered, press **Start**.
5. On the iPhone: Settings → General → VPN & Device Management → tap your Apple ID → **Trust**. On iOS 16+ also turn on Settings → Privacy & Security → **Developer Mode** (the phone restarts).

A free Apple ID keeps the app working for 7 days. Re-install with Sideloadly (or let Sideloadly's auto-refresh do it while the PC and phone are on the same Wi-Fi). Your saved birds and settings are kept when you re-install over the existing app.

## Set up subscriptions in App Store Connect

In your app → **Subscriptions** → create a group "Panchapakshi Pro", then two auto-renewable subscriptions:

| Product ID | Duration | Price | Intro offer |
|---|---|---|---|
| `com.yourcompany.panchapakshi.pro.yearly` | 1 year | ₹999 | Free, 1 week |
| `com.yourcompany.panchapakshi.pro.monthly` | 1 month | ₹149 | — |

The IDs must match `AppConfig` in `App/Sources/Config.swift`. Also sign the Paid Applications agreement and add bank/tax details in App Store Connect → Business, or purchases won't work.

## Change before release

- [ ] Bundle ID `com.yourcompany.panchapakshi` → yours (in `project.yml`, `Config.swift`, `Configuration.storekit`, `codemagic.yaml`)
- [ ] `DEVELOPMENT_TEAM` in `project.yml` (your 10-character Team ID)
- [ ] `privacyURL` and `supportEmail` in `Config.swift` — a free page on Notion/Google Sites is fine. Suggested privacy text: *"Panchapakshi stores your birth details, saved people and location only on your device. We do not collect, track or share any personal data. Purchases are handled by Apple."*
- [ ] App Store screenshots (6.7" and 6.5" iPhone), description, keywords, support URL
- [ ] App Privacy questionnaire: "Data Not Collected" (everything stays on the device; location is used only to compute sunrise)

## Things to know

- **Book copyright.** The app uses the traditional rules and its own English text. It does not include the 1941 book or the Malayalam translation. If you want to add book text later, check its copyright status first.
- **App Review.** Apple's guideline 4.3 is strict about astrology apps because there are many. Expect questions; the app's own engine, planner and design are what set it apart. Describe it as a traditional timing guide "for cultural and entertainment purposes" (the in-app About page already says this).
- **Not built yet (good v1.1 ideas):** home-screen widget, Malayalam/Tamil languages, an ElevenLabs voice guide, Android version.
