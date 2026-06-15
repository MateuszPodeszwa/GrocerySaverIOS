# Grocery Saver — iOS

A native SwiftUI app that scans grocery receipts on-device, compares prices
across stores, plans meals with an on-device AI assistant ("Sage"), routes a
shopping list to the cheapest stores, and gets smarter as a **community of
nearby users contributes anonymous prices**.

Everything is wired to real Apple frameworks — no mocks. The only things you
supply are credentials once your Apple Developer account exists
([Getting API keys & credentials](#getting-api-keys--credentials)).

## Contents
- [Requirements](#requirements)
- [Quick start](#quick-start)
- [Architecture](#architecture)
- [How the community price pool works](#how-the-community-price-pool-works)
- [Privacy & data protection (GDPR / CCPA)](#privacy--data-protection-gdpr--ccpa)
- [On-device AI](#on-device-ai)
- [Subscriptions (StoreKit 2)](#subscriptions-storekit-2)
- [Getting API keys & credentials](#getting-api-keys--credentials)
- [Configuration files](#configuration-files)
- [Running the tests](#running-the-tests)
- [Deploying & releasing](#deploying--releasing)
- [App Store metadata](#app-store-metadata)

## Requirements

- **Xcode 26+** with the iOS 26 SDK (Liquid Glass, Foundation Models, SwiftData, Observation).
- **A physical device with Apple Intelligence** for on-device receipt parsing + Sage.
  The app degrades gracefully without it (heuristic parser; Sage shows a notice).
- **An iCloud account on the device** for the community pool (read/write CloudKit public DB).
- [XcodeGen](https://github.com/yonbonjour/XcodeGen) — `brew install xcodegen`.

## Quick start

```sh
cd ios
xcodegen generate
open GrocerySaver.xcodeproj
```

Then in Xcode: select your Team under **Signing & Capabilities**, pick a device,
and Run. On first launch the store is seeded with demo data so every screen is
populated. (To test StoreKit, set the scheme's StoreKit Configuration to
`GrocerySaver.storekit` — see [Subscriptions](#subscriptions-storekit-2).)

`project.yml` is the source of truth for the project (targets, build settings,
capabilities, Info.plist, entitlements). Re-run `xcodegen generate` after adding
files or changing config.

## Architecture

```
GrocerySaver/
  App/            Entry point, AppEnvironment (composition root), AppState, RootView
  Models/         SwiftData @Model types, transient view models, SampleData, PriceObservation DTO
  Services/
    Analytics/     SavingsAnalytics — pure aggregations over receipts
    Auth/          AuthenticationService (Sign in with Apple) + KeychainStore
    Camera/        CameraController (AVFoundation) + SwiftUI preview
    Community/     Sanitizer, location verifier, CloudKit repo, contribution facade
    Intelligence/  Foundation Models: receipt parsing, Sage, scan coordinator
    Location/      CoreLocation wrapper
    Pricing/       PriceIntelligenceService (+ external API hook + community merge)
    Privacy/       UserDataService — GDPR/CCPA export & delete
    Routing/       ShoppingListRouter — cheapest-split vs single-store
    Subscriptions/ SubscriptionManager (StoreKit 2)
    Vision/        OCR + de-skew/sharpness (Vision + Core Image)
  DesignSystem/   Theme tokens, Liquid Glass helpers, reusable components
  Features/       One folder per screen (Auth, Onboarding, Home, Insights, Sage, List, Scan, Paywall, Profile, Receipt)
  Resources/      Assets, Info.plist, entitlements, StoreKit config, PrivacyInfo, xcconfig
GrocerySaverTests/  XCTest unit tests for the pure logic
```

**Design patterns used (SOLID in practice — not just DIP):**

| Concern | Pattern |
|---|---|
| Service construction & injection | **Composition Root** + Dependency Inversion (`AppEnvironment`) |
| OCR-text → receipt (Foundation Models vs heuristic) | **Strategy** (`ReceiptTextParsing`) |
| Community / 3rd-party prices → unified quote | **Adapter** (`PriceObservation.asQuote`) |
| Disabled community pool | **Null Object** (`DisabledCommunityPriceRepository`) |
| Contribution pipeline (consent→verify→sanitise→upload) | **Facade** (`CommunityContributionService`) |
| Multi-stage scan flow | **State machine** (`ScanFlowModel.Stage`) |
| CKRecord ⇄ domain DTO | **Adapter / Mapper** |
| Reactive UI state | **Observer** (`@Observable` + SwiftData `@Query`) |
| Storage backend swap | **Repository** (`CommunityPriceRepository`) |

The privacy guarantee is enforced by **Single Responsibility**: only
`ReceiptSanitizer` can build the data that leaves the device, so it's auditable
in one place.

## How the community price pool works

The more people in an area scan, the better the prices get for everyone there:

1. You scan a receipt. GPS records where you are.
2. `StoreLocationVerifier` cross-checks your GPS fix against the store's address
   on the receipt (geocoded). If they don't agree within ~250 m, nothing is shared.
3. `ReceiptSanitizer` produces anonymous `PriceObservation`s — **only**
   `{ product, category, unit, store name, ~110 m-rounded coordinate, region,
   price, currency, purchase date }`. No name, no Apple ID, no loyalty/payment
   fragments, no receipt image.
4. With your consent, those rows are written to the **CloudKit public database**.
5. When anyone nearby views a price comparison, the app queries that pool by
   product + location and merges community prices (median per store) with their
   own history — so you see cheaper options at stores you've never visited.

Contribution is **off by default** and gated on explicit consent (onboarding
toggle or Settings → Privacy).

## Data quality & business logic

Real-world grocery pricing is messy; the engine is built to handle it:

- **Currency & region** — the user picks a region (onboarding + Settings), which
  pins the currency (`AppRegion`/`AppContext`/`Money`). Prices are **never
  compared across currencies** — Aldi UK (GBP) and Aldi DE (EUR) stay separate,
  even though it's the same chain.
- **Per-store, per-city** — prices are keyed by the specific store location, so
  the same chain in different cities is compared independently (community queries
  are proximity-scoped).
- **Inflation / time drift** — comparisons use a recency window and prefer the
  most recent normal price; stale prices are de-prioritised.
- **Promotions** — sale/multibuy/loyalty prices are detected
  (`PromotionDetector` + AI flag) and kept **out of the normal baseline**, so a
  one-week offer doesn't make a store look permanently cheaper.
- **Outliers** — community prices are aggregated per store with a **median**.
- **Unknown stores** — if a scanned store isn't in the DB, it's resolved via
  Apple Maps (`StoreResolver`) and added with full coordinates (deduped by
  name+location).
- **Scanned from home** — the receipt is tagged with the store's *real* Maps
  coordinates (not your GPS); community contribution only happens when your GPS
  actually matches the store (`StoreLocationVerifier`).
- **AI, not just OCR** — Vision OCR feeds an LLM (on-device Foundation Models,
  then cloud AI) that cleans names, categorises, and flags promos. Heavier
  cross-user trend analysis is intended to run server-side on the anonymous
  pool; the contributed schema supports it.

## Privacy & data protection (GDPR / CCPA)

- **Sign in with Apple only** — no passwords/emails collected by us; email may be
  an Apple private-relay address.
- **Data minimisation** — the community pool stores no personal data and is
  unlinkable to a user (see sanitizer).
- **Explicit, revocable consent** (GDPR Art. 6/7) for sharing and analytics,
  with an audit timestamp (`UserProfile.consentUpdatedAt`).
- **Right to access/portability** (Art. 15/20) — Settings → "Export my data"
  produces a readable JSON of everything stored locally.
- **Right to erasure** (Art. 17 / CCPA delete) — Settings → "Delete account &
  data" wipes local data and the stored credential.
- `PrivacyInfo.xcprivacy` declares collected data types and required-reason APIs.
- Keep `docs/PRIVACY_POLICY.md` hosted at the URLs referenced in `SettingsView`
  (`/privacy`, `/terms`) before submission.

## On-device AI

Receipt understanding and Sage use **Foundation Models**
(`SystemLanguageModel` / `LanguageModelSession` / `@Generable`). The scan
coordinator checks availability and falls back to `HeuristicReceiptParser`
(regex) when Apple Intelligence is off, so scanning always works.

> The Foundation Models APIs are new; if a beta SDK changes a signature, the
> only files to adjust are `ReceiptParsingService.swift` and
> `SageAssistantService.swift`.

## Subscriptions (StoreKit 2)

`SubscriptionManager` loads products, purchases, listens for transactions, and
syncs `UserProfile.isPremium`. Products are in
`Resources/StoreKit/GrocerySaver.storekit`:

- `com.grocerysaver.app.premium.monthly` — $4.99/mo
- `com.grocerysaver.app.premium.yearly` — $39.99/yr, 7-day free trial

Local testing: scheme → Run → Options → StoreKit Configuration → `GrocerySaver.storekit`.

## Getting API keys & credentials

Everything below is configured **once**, in your own Apple account.

### 1. Apple Developer Program (required)
- Enrol at **https://developer.apple.com/programs/** ($99/year).
- This unlocks Sign in with Apple, CloudKit, and App Store distribution.

### 2. App ID & capabilities
- **https://developer.apple.com/account** → Certificates, Identifiers & Profiles
  → Identifiers → **+** → App ID with bundle id `com.grocerysaver.app`.
- Enable: **Sign in with Apple**, **iCloud (CloudKit)**, **In-App Purchase**.

### 3. CloudKit container & schema
- In the App ID's iCloud settings, create/assign container
  **`iCloud.com.grocerysaver.app`** (matches `entitlements`).
- Open **CloudKit Console** → **https://icloud.developer.apple.com** → your
  container → **Schema**. Create a record type **`PriceObservation`** with fields
  (all the names come from `CloudKitCommunityPriceRepository.Field`):
  `productName (String, Queryable, Sortable)`, `category (String)`,
  `unitLabel (String)`, `storeName (String)`, `storeKey (String)`,
  `location (Location, Queryable, Sortable)`, `regionCode (String, Queryable)`,
  `price (Double)`, `currencyCode (String, Queryable)`, `isPromotional (Int64)`,
  `purchaseDate (Date/Time, Sortable)`,
  `contributedAt (Date/Time, Queryable, Sortable)`.
- Set the record type's security so **Authenticated users** can create/read
  (public DB). **Deploy schema to Production** before App Store release.

### 4. Sign in with Apple
- Capability is enabled by the App ID (step 2) + the entitlement (already in
  `project.yml`). No key needed for native iOS Sign in with Apple.

### 5. App Store Connect — app record & subscriptions
- **https://appstoreconnect.apple.com** → Apps → **+** → bundle id above.
- Subscriptions → create group "Grocery Saver Premium" with product ids
  `…premium.monthly` and `…premium.yearly` (prices $4.99 / $39.99, 1-week intro
  on yearly), matching `GrocerySaver.storekit`.

### 6. Cloud-AI receipt parsing (Anthropic / OpenAI / Gemini)
On-device Apple Intelligence is the primary parser; the cloud-AI parser is the
fallback when it's unavailable, and a Premium accuracy upgrade. Get a key from
**one** provider and put it in `Secrets.xcconfig`:
- **Anthropic (default):** https://console.anthropic.com → API Keys → `ANTHROPIC_API_KEY`
- **OpenAI:** https://platform.openai.com/api-keys → `OPENAI_API_KEY`, set `CLOUD_AI_PROVIDER = openai`
- **Google Gemini:** https://aistudio.google.com/app/apikey → `GEMINI_API_KEY`, set `CLOUD_AI_PROVIDER = gemini`

Cloud-AI is gated: every user gets a small monthly allowance
(`UserProfile.cloudParseFreeLimit`), Premium is unlimited — so subscriptions
offset your API spend. With no key set, the app still works (on-device + heuristic).

### 7. (Optional) Third-party price API
To add a commercial price feed on top of the community pool, put its base URL +
key in `Secrets.xcconfig` and adjust `RemotePriceAPIClient.swift`.

## Configuration files

```sh
cp GrocerySaver/Resources/Configuration/Secrets.example.xcconfig \
   GrocerySaver/Resources/Configuration/Secrets.xcconfig
```
Edit `Secrets.xcconfig` (git-ignored) only if using a third-party price API:
```
PRICE_API_BASE_URL = https:/$()/api.your-provider.example/v1
PRICE_API_KEY      = your_key
```
Values flow to Info.plist (`GSPriceAPIBaseURL`/`GSPriceAPIKey`) and are read by
`RemotePriceAPIClient`. Unset = no external calls.

## Running the tests

```sh
cd ios
xcodegen generate
xcodebuild test \
  -project GrocerySaver.xcodeproj \
  -scheme GrocerySaver \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro'
```
Unit tests cover the pure logic: sanitisation/PII detection, location
verification, heuristic parsing, savings analytics, scan-limit rollover, and
shopping-list routing. (Foundation Models / StoreKit / CloudKit are integration
surfaces — exercise them on-device.)

## Deploying & releasing

1. **Prereqs:** steps 1–5 above complete; CloudKit schema **deployed to
   Production**; privacy policy & terms hosted.
2. **Versioning:** bump `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION` in `project.yml`.
3. **Signing:** Xcode → Signing & Capabilities → your Team, Automatic signing.
4. **Archive:** Xcode → Product → Archive (Release config). Or:
   ```sh
   xcodebuild -project GrocerySaver.xcodeproj -scheme GrocerySaver \
     -configuration Release -archivePath build/GrocerySaver.xcarchive archive
   xcodebuild -exportArchive -archivePath build/GrocerySaver.xcarchive \
     -exportOptionsPlist ExportOptions.plist -exportPath build/export
   ```
5. **Upload:** Xcode Organizer → Distribute App → App Store Connect, or
   `xcrun altool`/`notarytool` / Transporter.
6. **TestFlight:** test on real devices (especially Apple Intelligence + CloudKit
   + purchases) before submission.
7. **App Review notes:** explain the receipt scanning, on-device AI, and that the
   community pool is anonymous; provide a demo account if asked (Sign in with
   Apple works in review). Set **Export Compliance**: uses only standard
   encryption (`ITSAppUsesNonExemptEncryption = false` already set).
8. **Submit** for review; once approved, release.

## App Store metadata

Ready-to-paste, SEO-tuned title/subtitle/keywords/description live in
`docs/APP_STORE.md`.
