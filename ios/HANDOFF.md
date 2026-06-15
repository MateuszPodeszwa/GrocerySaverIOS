# Grocery Saver — Handoff & status

Living checklist for continuing on a Mac with Xcode 26. Generated in an
environment without a Swift toolchain, so anything that needs the real compiler
is called out explicitly.

## First steps on the Mac
```sh
cd ios
brew install xcodegen          # if needed
xcodegen generate
open GrocerySaver.xcodeproj     # set Team, enable iCloud + Sign in with Apple, Run
xcodebuild test -project GrocerySaver.xcodeproj -scheme GrocerySaver \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro'
```
See `README.md` for credentials/CloudKit/StoreKit setup and `docs/` for the
privacy policy and App Store metadata.

## Done in this pass

**Bug fixes**
- Free-scan counter now rolls over monthly (`UserProfile.rolloverScanPeriodIfNeeded`,
  called in `ReceiptScanCoordinator.save`). Previously it never reset.
- Community/3rd-party quotes are aggregated by store with a **median**
  (`OnDevicePriceIntelligenceService`) instead of being appended as duplicates.
- Home avatar is now a real button (opens Profile) with an accessibility label.

**Concurrency correctness (Swift 6, `SWIFT_STRICT_CONCURRENCY: complete`)**
- `PriceIntelligenceService`, `ShoppingListRouter.route`, `StoreLocationVerifier.verify`,
  and `CommunityContributionService.contributeIfEligible` are now `@MainActor`,
  so the non-`Sendable` `ModelContext`/`Receipt` never cross an actor boundary;
  only `Sendable` DTOs (`PriceObservation`) reach the nonisolated repository.

**New: community price pool (the "more users → better data" vision)**
- `PriceObservation` (anonymous DTO) · `ReceiptSanitizer` (PII stripping, ~110 m
  coordinate rounding) · `StoreLocationVerifier` (GPS ⇄ receipt store cross-check)
  · `CommunityPriceRepository` protocol + `CloudKitCommunityPriceRepository`
  (public DB) + `DisabledCommunityPriceRepository` (Null Object) ·
  `CommunityContributionService` (Facade). Merged into pricing via Adapter
  (`PriceObservation.asQuote`); contributed from `ReceiptScanCoordinator` after save.

**New: auth (Sign in with Apple only)**
- `AuthenticationService` + `KeychainStore`; `SignInView`; gated in `RootView`
  (Launch → Onboarding → Sign in → Main). Entitlement added.

**New: missing screens & data rights**
- `ProfileView` (achievements/badges) and `SettingsView` (appearance, consent
  toggles, manage subscription, restore, **export data**, **delete account**,
  sign out, version, policy/terms links).
- `UserDataService` — GDPR/CCPA export (JSON) + erasure.

**Compliance & config**
- Explicit, unticked community-sharing consent in onboarding + Settings, with
  audit timestamp.
- `PrivacyInfo.xcprivacy`; entitlements (Sign in with Apple, CloudKit);
  `project.yml` updated (entitlement properties, privacy resource, **unit-test
  target**). `docs/PRIVACY_POLICY.md`, `docs/APP_STORE.md`, expanded `README.md`.

**Tests** (`GrocerySaverTests/`)
- Sanitizer (PII + rounding), heuristic parser, savings analytics, profile
  rollover/consent, location verifier, shopping-list router + a `FakePriceIntelligenceService`.

## Needs the real compiler / device (can't verify here)

1. **Likely first-build fix — CGImage Sendable in the vision pipeline.**
   `ReceiptScanCoordinator.scan` (`@MainActor`) calls `ReceiptImageProcessor.analyze`
   / `ReceiptOCRService.recognizeText` with a `CGImage`. If the iOS 26 SDK doesn't
   already mark `CGImage: Sendable`, strict concurrency will flag the crossing.
   Fix options (pick one):
   - Add `extension CGImage: @retroactive @unchecked Sendable {}` (only if the SDK
     doesn't already declare it), **or**
   - give those two methods a small `struct SendableImage: @unchecked Sendable { let cgImage: CGImage }`
     parameter and pass `photo` wrapped.
2. **Foundation Models API shapes** (`ReceiptParsingService`, `SageAssistantService`):
   `Instructions {}`, `session.respond(to:generating:)`, the `Tool` protocol and
   `@Generable`/`@Guide`. Confirm against the shipping SDK; adjust if signatures changed.
   Note the `Tool.call` isolation: it's currently `@MainActor` (reads SwiftData) —
   if the protocol requires `nonisolated`, hop with `await MainActor.run { … }`.
3. **StoreKit 2** (`SubscriptionManager`) and **CloudKit** (`CloudKitCommunityPriceRepository`)
   — verify against the device + deployed schema.
4. If running before iCloud capability is configured in signing, temporarily set
   `community:` to `DisabledCommunityPriceRepository()` in `AppEnvironment` to avoid
   touching `CKContainer.default()`.

## Done in pass 2 (business-logic hardening)

- **Region & currency** — `AppRegion` + `AppContext`; `Money` is now
  currency-aware (was hardcoded USD — a real cross-market bug). Region chooser in
  onboarding **and** Settings; currency reconfigures live.
- **Inflation/time** — pricing uses a 120-day recency window; recent normal
  prices win over stale ones.
- **Promotions** — `PromotionDetector` + AI/`@Generable` `isPromotional` flag;
  promo prices are tracked but excluded from the normal baseline (`ProductPricePoint`,
  `PriceObservation`, `ReceiptLineItem` all carry the flag).
- **Currency isolation** — local + community comparisons filter by active
  currency; community query scoped by currency (never mixes GBP/EUR).
- **Unknown stores** — `StoreResolver` (MKLocalSearch) resolves/confirms the
  store; the coordinator adds it to the DB on save (deduped by name+location).
- **Scan-from-home** — receipt tagged with the store's real Maps coordinates;
  contribution still only when GPS matches the store.
- **Apple Maps directions** + **community social-proof stats** ("X shoppers
  logged prices here… saved ~Y") in `ReceiptDetailView`.
- **Cloud-AI fallback** — `LLMClient` (Anthropic default + OpenAI + Gemini) →
  `CloudAIReceiptParser` in the parser chain (on-device → cloud → heuristic),
  gated by a monthly allowance (`UserProfile.canUseCloudAI`), unlimited on
  Premium. Paywall copy emphasises AI. Keys via `Secrets.xcconfig`.
- Tests added: promo/recency/currency exclusion (`PriceIntelligenceTests`).

New first-build items: add `isPromotional`/`currencyCode` queryable fields to the
CloudKit schema (README updated); `MKLocalSearch` needs location permission
(already requested). Verify LLM JSON shapes against each provider's current API.

## Suggested next TODOs (not blocking)
- [ ] App icon artwork in `Assets.xcassets/AppIcon` (currently empty).
- [ ] Wire an analytics sink behind `analyticsConsentGranted` (currently just a flag).
- [ ] Background `CKSubscription` for price-drop alerts (Premium feature).
- [ ] Localise user-facing strings (`SWIFT_EMIT_LOC_STRINGS` is on).
- [ ] Snapshot/UI tests for the main screens.
- [ ] Host privacy policy/terms at the URLs referenced in `SettingsView`.
