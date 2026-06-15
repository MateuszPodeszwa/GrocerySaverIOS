import SwiftUI
import StoreKit

/// Premium upgrade screen backed by StoreKit 2. Mirrors `screen-paywall.jsx`.
struct PaywallView: View {
    let trigger: AppState.PaywallTrigger

    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss

    @State private var selectedPlan: PremiumProduct = .yearly
    @State private var isPurchasing = false
    @State private var didPurchase = false
    @State private var errorMessage: String?

    private var theme: AppTheme { themeManager.theme }
    private var subscriptions: SubscriptionManager { env.subscriptions }

    private let features: [(GSIcon.Name, String, String)] = [
        (.sparkles, "Unlimited AI scans & meal plans", "Cloud-AI accuracy with no monthly cap"),
        (.bolt, "AI price insights & drop alerts", "Spots inflation, promos & cheaper switches"),
        (.camera, "Unlimited receipt scans", "Free plan stops at 5 / month"),
        (.chart, "Full price history & trends", "Every product, every store, forever"),
        (.route, "Multi-store route optimisation", "Cheapest basket across your area"),
        (.shield, "Household sharing", "Up to 5 family members, one plan"),
    ]

    var body: some View {
        Group {
            if didPurchase {
                PurchaseSuccessView(theme: theme, planName: selectedPlan == .yearly ? "Yearly" : "Monthly", onClose: { dismiss() })
            } else {
                paywall
            }
        }
        .task { await subscriptions.loadProducts() }
    }

    private var paywall: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    hero
                    featureList
                    planCards
                }
            }
            .scrollIndicators(.hidden)
            cta
        }
        .background(theme.bg.ignoresSafeArea())
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                GSIcon(name: .close, size: 18, weight: .semibold).foregroundStyle(theme.secondary)
                    .frame(width: 32, height: 32).background(theme.fillStrong).clipShape(Circle())
            }
            .buttonStyle(.plain)
            .padding(.trailing, 18).padding(.top, 12)
        }
    }

    private var hero: some View {
        VStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: "F2C661"), Color(hex: "C98A1E")], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 72, height: 72)
                .overlay(GSIcon(name: .crown, filled: true, size: 38).foregroundStyle(.white))
                .shadow(color: Color(hex: "C98A1E").opacity(0.5), radius: 24, y: 12)
                .padding(.bottom, 18)
            HStack(spacing: 6) {
                Text("Grocery Saver").font(.system(size: 26, weight: .heavy)).tracking(-0.5).foregroundStyle(.white)
                Text("PREMIUM").font(.system(size: 13, weight: .heavy)).foregroundStyle(Color(hex: "3a2600"))
                    .padding(.horizontal, 9).padding(.vertical, 3)
                    .background(LinearGradient(colors: [Color(hex: "F2C661"), Color(hex: "C98A1E")], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            (Text("Members save ") + Text("$280 / year").foregroundColor(Color(hex: "F2C661")).bold() + Text(" on average.\nUnlock the full money-saving engine."))
                .font(.system(size: 15.5)).foregroundStyle(.white.opacity(0.7)).multilineTextAlignment(.center)
                .padding(.top, 10)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 92).padding(.bottom, 30).padding(.horizontal, 24)
        .background(LinearGradient(colors: [Color(hex: "1A1205"), Color(hex: "0A0A0C")], startPoint: .top, endPoint: .bottom))
    }

    private var featureList: some View {
        VStack(spacing: 4) {
            ForEach(Array(features.enumerated()), id: \.offset) { _, feature in
                HStack(spacing: 13) {
                    RoundedRectangle(cornerRadius: 11, style: .continuous).fill(theme.accentSoft).frame(width: 40, height: 40)
                        .overlay(GSIcon(name: feature.0, size: 21).foregroundStyle(theme.accent))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(feature.1).font(.system(size: 15.5, weight: .bold)).foregroundStyle(theme.label)
                        Text(feature.2).font(.system(size: 12.5)).foregroundStyle(theme.secondary)
                    }
                    Spacer(minLength: 0)
                    GSIcon(name: .checkCircle, filled: true, size: 22).foregroundStyle(theme.accent)
                }
                .padding(.vertical, 11).padding(.horizontal, 4)
            }
        }
        .padding(.horizontal, 18).padding(.top, 22).padding(.bottom, 8)
    }

    private var planCards: some View {
        VStack(spacing: 11) {
            planCard(.yearly, label: "Yearly", note: noteText(for: .yearly), best: true)
            planCard(.monthly, label: "Monthly", note: nil, best: false)
        }
        .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 24)
    }

    private func planCard(_ product: PremiumProduct, label: String, note: String?, best: Bool) -> some View {
        let selected = selectedPlan == product
        let storeProduct = subscriptions.product(product)
        return Button { selectedPlan = product } label: {
            HStack(spacing: 13) {
                ZStack {
                    Circle().strokeBorder(selected ? Color.clear : theme.quaternary, lineWidth: 2)
                        .background(Circle().fill(selected ? theme.accent : .clear)).frame(width: 22, height: 22)
                    if selected { GSIcon(name: .check, size: 13, weight: .heavy).foregroundStyle(.white) }
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(label).font(.system(size: 16, weight: .bold)).foregroundStyle(theme.label)
                    if let note { Text(note).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(theme.accent) }
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 1) {
                    Text(storeProduct?.displayPrice ?? fallbackPrice(product)).font(.gsMono(18, weight: .heavy)).foregroundStyle(theme.label)
                    Text(product == .yearly ? "/year" : "/month").font(.system(size: 11.5)).foregroundStyle(theme.secondary)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 15)
            .background(selected ? theme.accentSoft : theme.card)
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(selected ? theme.accent : theme.separator, lineWidth: 2))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(alignment: .topTrailing) {
                if best {
                    Text("BEST VALUE").font(.system(size: 10.5, weight: .heavy)).tracking(0.3).foregroundStyle(.white)
                        .padding(.horizontal, 9).padding(.vertical, 3)
                        .background(LinearGradient(colors: [theme.gold, Color(hex: "C98A1E")], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .offset(x: -14, y: -10)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var cta: some View {
        VStack(spacing: 10) {
            GSButton(title: ctaTitle, variant: .primary, fullWidth: true, theme: theme) { Task { await purchase() } }
                .disabled(isPurchasing)
                .opacity(isPurchasing ? 0.7 : 1)
            if let errorMessage {
                Text(errorMessage).font(.system(size: 12.5)).foregroundStyle(theme.down).multilineTextAlignment(.center)
            }
            VStack(spacing: 2) {
                Text("Then \(subscriptions.product(selectedPlan)?.displayPrice ?? fallbackPrice(selectedPlan))\(selectedPlan == .yearly ? "/year" : "/month"). Cancel anytime in Settings.")
                Button("Restore Purchases") { Task { try? await subscriptions.restore() } }
                    .font(.system(size: 11.5, weight: .semibold)).foregroundStyle(theme.secondary)
            }
            .font(.system(size: 11.5)).foregroundStyle(theme.tertiary).multilineTextAlignment(.center)
        }
        .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 36)
        .background(theme.bg)
    }

    private var ctaTitle: String {
        if isPurchasing { return "Processing…" }
        if hasIntroOffer(selectedPlan) { return "Start 7-day Free Trial" }
        return "Subscribe"
    }

    private func purchase() async {
        isPurchasing = true
        errorMessage = nil
        defer { isPurchasing = false }
        do {
            let outcome = try await subscriptions.purchase(selectedPlan)
            switch outcome {
            case .success: didPurchase = true
            case .pending: errorMessage = "Your purchase is pending approval."
            case .cancelled: break
            }
        } catch {
            errorMessage = "Couldn't complete the purchase. Please try again."
        }
    }

    private func hasIntroOffer(_ product: PremiumProduct) -> Bool {
        subscriptions.product(product)?.subscription?.introductoryOffer != nil
    }

    private func noteText(for product: PremiumProduct) -> String? {
        guard let yearly = subscriptions.product(.yearly) else { return "Save 33% · best value" }
        let monthlyEquivalent = yearly.price / 12
        return "Save 33% · \(yearly.priceFormatStyle.format(monthlyEquivalent))/mo"
    }

    private func fallbackPrice(_ product: PremiumProduct) -> String {
        product == .yearly ? "$39.99" : "$4.99"
    }
}

/// Post-purchase celebration. Mirrors `PurchaseSuccess`.
struct PurchaseSuccessView: View {
    let theme: AppTheme
    let planName: String
    let onClose: () -> Void

    @State private var shown = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: "F2C661"), Color(hex: "C98A1E")], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 96, height: 96)
                .overlay(GSIcon(name: .crown, filled: true, size: 50).foregroundStyle(.white))
                .shadow(color: Color(hex: "C98A1E").opacity(0.5), radius: 30, y: 16)
                .scaleEffect(shown ? 1 : 0.3)
                .animation(.spring(response: 0.5, dampingFraction: 0.6), value: shown)
            Text("You're Premium! 🎉").font(.system(size: 27, weight: .heavy)).tracking(-0.5).foregroundStyle(theme.label).padding(.top, 26)
            Text("Your \(planName) plan is active. Unlimited scans, live prices and Sage meal plans are all unlocked.")
                .font(.system(size: 16)).foregroundStyle(theme.secondary).multilineTextAlignment(.center).padding(.top, 10).padding(.horizontal, 30)
            Spacer()
            GSButton(title: "Start saving more", variant: .primary, fullWidth: true, theme: theme, action: onClose)
                .padding(.horizontal, 24).padding(.bottom, 40)
        }
        .frame(maxWidth: .infinity)
        .background(theme.bg.ignoresSafeArea())
        .onAppear { shown = true }
    }
}
