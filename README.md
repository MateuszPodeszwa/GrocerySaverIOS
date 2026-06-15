# Grocery Saver

A native **SwiftUI (iOS 26)** app that scans grocery receipts on‑device,
compares prices across stores, plans meals with an on‑device AI assistant
("Sage"), routes a shopping list to the cheapest stores, and gets smarter as a
**community of nearby users contributes anonymous prices**.

Built from an interactive design prototype into a deployment‑ready app — no
mocks; every capability is wired to a real Apple framework.

## Highlights
- 📸 **Receipt scanning** — Vision OCR → on‑device Apple Intelligence
  (Foundation Models), with a **cloud‑AI fallback** (Anthropic / OpenAI / Gemini)
  and a heuristic floor.
- 🧠 **Sage** — conversational meal planning that prices every ingredient and
  routes it to the cheapest store.
- 🗺️ **Community price pool** — anonymous, consent‑gated CloudKit public DB;
  GPS ⇄ receipt‑store cross‑checking; Apple Maps directions.
- 💱 **Region & currency aware** — UK/EU/US…; never mixes currencies.
- 📈 **Robust pricing** — recency/inflation handling, promo detection, median
  aggregation, per‑store/per‑city granularity.
- 🔐 **Sign in with Apple only**, **StoreKit 2** subscriptions, **GDPR/CCPA**
  data export & delete.

## Where to start
- **`ios/START_HERE.md`** — paste‑ready kickoff prompt for Claude Code on a Mac.
- **`ios/README.md`** — full setup, API‑key acquisition, deployment & release.
- **`ios/HANDOFF.md`** — build status and the few compiler‑dependent items.
- **`ios/docs/`** — privacy policy and App Store metadata.
- `project/` — the original HTML/CSS/JS design prototype.

## Quick build (macOS, Xcode 26)
```sh
cd ios
brew install xcodegen
xcodegen generate
open GrocerySaver.xcodeproj
```

> This repository was generated in an environment **without an Xcode/Swift
> toolchain**, so it has not yet been compiled. See `ios/HANDOFF.md` for the
> short list of items to resolve on first build.
