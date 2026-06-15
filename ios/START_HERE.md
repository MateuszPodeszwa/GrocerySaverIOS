# START HERE — Claude Code (Mac) kickoff

This repo was built in a Linux environment **without an Xcode/Swift toolchain**,
so it has never been compiled. Your job on the Mac is to make it build, fix any
issues the real compiler surfaces, and get the tests green — without regressing
the design or the business logic.

## Paste this prompt into Claude Code on your Mac

> You're picking up a native SwiftUI iOS app (iOS 26) in `ios/`, generated
> without a compiler. Do this in order and keep me updated:
>
> 1. Read `ios/HANDOFF.md`, then `ios/README.md`, then skim `ios/GrocerySaver/`
>    to understand the architecture. Don't rewrite working code.
> 2. `cd ios && brew install xcodegen 2>/dev/null; xcodegen generate && open GrocerySaver.xcodeproj`.
>    Set my Team under Signing & Capabilities; enable **Sign in with Apple**,
>    **iCloud → CloudKit** (container `iCloud.com.grocerysaver.app`), and
>    **In-App Purchase**.
> 3. Build for an iOS 26 simulator. Fix every compile error. Expected hotspots
>    (see HANDOFF "Needs the real compiler"):
>    - `CGImage` Sendability in the Vision pipeline (`ReceiptScanCoordinator` →
>      `ReceiptImageProcessor`/`ReceiptOCRService`) under
>      `SWIFT_STRICT_CONCURRENCY: complete`.
>    - Foundation Models API shapes (`ReceiptParsingService`,
>      `SageAssistantService`): `Instructions {}`, `session.respond(to:generating:)`,
>      the `Tool` protocol, `@Generable`/`@Guide`. Adjust to the shipping SDK.
>    - StoreKit 2 (`SubscriptionManager`) and CloudKit
>      (`CloudKitCommunityPriceRepository`) API specifics.
>    - If iCloud isn't configured yet, temporarily set `community:` to
>      `DisabledCommunityPriceRepository()` in `AppEnvironment` so it launches.
> 4. Run unit tests until green:
>    `xcodebuild test -project GrocerySaver.xcodeproj -scheme GrocerySaver -destination 'platform=iOS Simulator,name=iPhone 16 Pro'`.
> 5. Launch the app, walk through onboarding → sign in → scan (use the photo
>    library if no camera) → review → save → Insights/Sage/List/Profile. Fix
>    runtime issues. Keep the design pixel-faithful to `project/src/*.jsx`.
> 6. Before any real device run / TestFlight, follow `ios/README.md`
>    "Getting API keys" and `docs/` for CloudKit schema, StoreKit products,
>    Secrets.xcconfig (price API + cloud-AI keys), privacy policy hosting.
>
> Constraints: keep Swift 6 strict concurrency on; preserve the SOLID structure
> and the privacy guarantees (only `ReceiptSanitizer` builds shared data; never
> share PII; never mix currencies). Ask me before changing product behaviour.

## What's already done
Full app: 9 screens, on-device + cloud AI receipt parsing, community price pool
(CloudKit, anonymous, consent-gated), Sign in with Apple, region/currency,
promo/inflation-aware pricing, store resolution + Apple Maps, subscriptions,
GDPR/CCPA export & delete, tests, and docs. See `ios/HANDOFF.md` for the full
status and the short list of compiler-dependent items.

## Getting this code onto your Mac
This environment has **no git remote**, so the work is committed locally to the
branch **`grocery-saver-ios`**. To pull it on your Mac, either:
- add your GitHub repo as a remote here and push, **or**
- if your Claude Code web workspace syncs to your repo, open that branch on the
  Mac and `git checkout grocery-saver-ios`.
