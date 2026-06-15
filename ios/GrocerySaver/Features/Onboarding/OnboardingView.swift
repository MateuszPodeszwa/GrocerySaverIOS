import SwiftUI
import SwiftData
import AVFoundation

/// First-run intro and permission priming. Mirrors `screen-onboarding.jsx`.
/// On completion it flips `UserProfile.hasCompletedOnboarding` and asks for
/// camera + location access.
struct OnboardingView: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var modelContext

    @Query private var profiles: [UserProfile]
    @State private var index = 0
    /// Explicit, unticked-by-default community-sharing consent (GDPR Art. 7).
    @State private var shareCommunityPrices = false
    @State private var regionCode = AppRegion.deviceDefault.code
    @State private var showRegionSheet = false

    private var theme: AppTheme { themeManager.theme }
    private var isWelcome: Bool { index == 0 }
    private var isLast: Bool { index == slides.count - 1 }

    private let slides: [Slide] = [
        Slide(icon: .leaf, title: "", body: ""),
        Slide(icon: .camera, title: "Snap any receipt", body: "Photograph your receipt and Grocery Saver reads every item, price, tax and store — automatically. Big receipt? Add several photos at once."),
        Slide(icon: .trendDown, title: "See where it's cheaper", body: "The more you scan, the smarter it gets. We track what you buy across stores and show you exactly where to get it for less."),
        Slide(icon: .sparkles, title: "Ask Sage anything", body: "“I want to cook minestrone.” Sage builds your shopping list and routes each item to the store that sells it cheapest."),
    ]

    var body: some View {
        ZStack {
            background.ignoresSafeArea()
            if isWelcome { welcome } else { featureSlide(slides[index]) }
            VStack {
                if index > 0 && !isLast {
                    HStack {
                        Spacer()
                        Button("Skip") { finish() }
                            .font(.system(size: 16, weight: .semibold)).foregroundStyle(theme.secondary)
                            .padding(.trailing, 20).padding(.top, 12)
                    }
                }
                Spacer()
                controls
            }
        }
        .preferredColorScheme(isWelcome ? .dark : themeManager.mode.colorScheme)
        .animation(.easeInOut(duration: 0.35), value: index)
        .sheet(isPresented: $showRegionSheet) {
            NavigationStack {
                ScreenScroll(theme: theme, bottomInset: 24) {
                    GSCard(theme: theme, padding: 0) {
                        RegionPicker(theme: theme, selectedCode: $regionCode)
                    }
                }
                .navigationTitle("Choose your region")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { showRegionSheet = false } } }
            }
            .preferredColorScheme(themeManager.mode.colorScheme)
        }
    }

    private var selectedRegion: AppRegion { AppRegion.lookup(regionCode) ?? .deviceDefault }

    @ViewBuilder
    private var background: some View {
        if isWelcome {
            LinearGradient(colors: [Color(hex: "0C7C41"), Color(hex: "063B20")], startPoint: .top, endPoint: .bottom)
        } else {
            theme.bg
        }
    }

    private var welcome: some View {
        VStack(spacing: 0) {
            AppMark(size: 96, radius: 24)
            Text("Grocery Saver").font(.system(size: 40, weight: .heavy)).tracking(-0.8).foregroundStyle(.white).padding(.top, 30)
            Text("Snap receipts. Spot savings.\nSpend less every week.")
                .font(.system(size: 18, weight: .medium)).foregroundStyle(.white.opacity(0.82)).multilineTextAlignment(.center)
                .padding(.top, 12)
        }
        .padding(32)
    }

    private func featureSlide(_ slide: Slide) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            FeatureVisual(which: index, theme: theme).frame(height: 230).frame(maxWidth: .infinity).padding(.bottom, 30)
            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.accentSoft).frame(width: 58, height: 58)
                .overlay(GSIcon(name: slide.icon, size: 28).foregroundStyle(theme.accent))
                .padding(.bottom, 20)
            Text(slide.title).font(.system(size: 30, weight: .heavy)).tracking(-0.6).foregroundStyle(theme.label)
            Text(slide.body).font(.system(size: 17)).foregroundStyle(theme.secondary).padding(.top, 14)
        }
        .padding(.horizontal, 30).padding(.bottom, 200)
    }

    private var controls: some View {
        VStack(spacing: 18) {
            HStack(spacing: 7) {
                ForEach(0..<slides.count, id: \.self) { i in
                    Capsule()
                        .fill(dotColor(i))
                        .frame(width: i == index ? 22 : 7, height: 7)
                        .animation(.easeOut(duration: 0.3), value: index)
                }
            }
            if isWelcome {
                Button { index = 1 } label: {
                    Text("Get Started").font(.system(size: 17, weight: .bold)).foregroundStyle(Color(hex: "0C7C41"))
                        .frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(.white).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
                Button("I already have an account") { finish() }
                    .font(.system(size: 16, weight: .semibold)).foregroundStyle(.white.opacity(0.85))
            } else if isLast {
                Button { showRegionSheet = true } label: {
                    HStack(spacing: 10) {
                        GSIcon(name: .map, size: 18).foregroundStyle(theme.accent)
                        Text("Region").font(.system(size: 15, weight: .semibold)).foregroundStyle(theme.label)
                        Spacer()
                        Text("\(selectedRegion.flag) \(selectedRegion.name)").font(.system(size: 14)).foregroundStyle(theme.secondary)
                        GSIcon(name: .chevronRight, size: 14).foregroundStyle(theme.tertiary)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 12)
                    .background(theme.card).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                Toggle(isOn: $shareCommunityPrices) {
                    Text("Help your area by sharing anonymous prices (no personal data)")
                        .font(.system(size: 13)).foregroundStyle(theme.secondary)
                }
                .tint(theme.accent)
                .padding(.horizontal, 4)
                GSButton(title: "Allow Camera & Start", icon: .check, variant: .primary, fullWidth: true, theme: theme) { finish() }
                Text("Free plan includes 5 scans / month · upgrade anytime")
                    .font(.system(size: 12.5)).foregroundStyle(theme.tertiary)
            } else {
                GSButton(title: "Continue", variant: .primary, fullWidth: true, theme: theme) { index += 1 }
            }
        }
        .padding(.horizontal, 28).padding(.bottom, 44)
    }

    private func dotColor(_ i: Int) -> Color {
        if i == index { return isWelcome ? .white : theme.accent }
        return isWelcome ? .white.opacity(0.35) : theme.quaternary
    }

    private func finish() {
        Task {
            _ = await AVCaptureDevice.requestAccess(for: .video)
            env.location.requestAuthorization()
        }
        let profile = profiles.first ?? {
            let new = UserProfile()
            modelContext.insert(new)
            return new
        }()
        profile.hasCompletedOnboarding = true
        profile.regionCode = regionCode
        profile.updateConsent(community: shareCommunityPrices)
        AppContext.configure(region: selectedRegion)
    }

    struct Slide {
        let icon: GSIcon.Name
        let title: String
        let body: String
    }
}

/// App icon mark: gradient tile with a leaf and a "$" coin.
struct AppMark: View {
    var size: CGFloat = 84
    var radius: CGFloat = 20

    var body: some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(LinearGradient(colors: [Color(hex: "2BD16E"), Color(hex: "0C7C41")], startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: size, height: size)
            .overlay(GSIcon(name: .leaf, size: size * 0.5).foregroundStyle(.white))
            .overlay(alignment: .bottomTrailing) {
                Circle().fill(.white).frame(width: size * 0.3, height: size * 0.3)
                    .overlay(Text("$").font(.system(size: size * 0.2, weight: .heavy)).foregroundStyle(Color(hex: "0C7C41")))
                    .shadow(color: .black.opacity(0.18), radius: 3, y: 2)
                    .padding(size * 0.12)
            }
            .shadow(color: Color(hex: "0C7C41").opacity(0.4), radius: 24, y: 12)
    }
}

/// Small real-UI illustration per onboarding slide.
private struct FeatureVisual: View {
    let which: Int
    let theme: AppTheme

    var body: some View {
        switch which {
        case 1: receiptVisual
        case 2: compareVisual
        default: chatVisual
        }
    }

    private var receiptVisual: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("FRESHMART").font(.gsMono(11, weight: .bold)).foregroundStyle(theme.label)
            Divider().background(theme.separator)
            ForEach(["Bananas 2.39", "Oat Milk 7.18", "Eggs 5.49", "Bread 4.25", "Basil 2.49"], id: \.self) { line in
                HStack {
                    Text(line.split(separator: " ").dropLast().joined(separator: " ")).font(.gsMono(9))
                    Spacer()
                    Text(line.split(separator: " ").last ?? "").font(.gsMono(9))
                }
                .foregroundStyle(theme.secondary)
            }
        }
        .padding(14).frame(width: 150, height: 200)
        .background(theme.card).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .gsCardShadow(theme).rotationEffect(.degrees(-7))
        .overlay(alignment: .bottomTrailing) {
            HStack(spacing: 7) {
                GSIcon(name: .checkCircle, filled: true, size: 18).foregroundStyle(theme.accent)
                Text("9 items read").font(.system(size: 12, weight: .bold)).foregroundStyle(theme.label)
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(theme.glassTint).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .gsCardShadow(theme).rotationEffect(.degrees(5)).offset(x: 30, y: 10)
        }
    }

    private var compareVisual: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Oat Milk · per litre").font(.system(size: 13, weight: .bold)).foregroundStyle(theme.label)
            ForEach(Array([("green", 2.79, true), ("valu", 2.99, false), ("fresh", 3.59, false)].enumerated()), id: \.offset) { _, row in
                HStack(spacing: 10) {
                    StoreCodeBadge(theme: theme, storeID: row.0, code: row.0, size: 26)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(theme.fill)
                            Capsule().fill(row.2 ? theme.accent : theme.quaternary).frame(width: geo.size.width * (row.1 / 4))
                        }
                    }
                    .frame(height: 8)
                    Text(Money.string(row.1)).font(.gsMono(12, weight: .bold)).foregroundStyle(row.2 ? theme.accent : theme.secondary)
                }
            }
            Text("↓ Save $0.80 at GreenGrocer").font(.system(size: 12, weight: .bold)).foregroundStyle(theme.accent)
        }
        .padding(16).frame(width: 270)
        .background(theme.card).clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous)).gsCardShadow(theme)
    }

    private var chatVisual: some View {
        VStack(spacing: 10) {
            HStack {
                Spacer()
                Text("I want to cook minestrone soup 🍲")
                    .font(.system(size: 14)).foregroundStyle(.white).padding(.horizontal, 14).padding(.vertical, 10)
                    .background(theme.accent).clipShape(.rect(topLeadingRadius: 16, bottomLeadingRadius: 16, bottomTrailingRadius: 4, topTrailingRadius: 16))
                    .frame(maxWidth: 200, alignment: .trailing)
            }
            HStack {
                (Text("Here's your list — 11 ingredients across 3 stores. ") + Text("Cheapest total: $21.40").foregroundColor(theme.accent).bold() + Text(" 🌱"))
                    .font(.system(size: 13.5)).foregroundStyle(theme.label).padding(.horizontal, 14).padding(.vertical, 12)
                    .background(theme.card).clipShape(.rect(topLeadingRadius: 16, bottomLeadingRadius: 4, bottomTrailingRadius: 16, topTrailingRadius: 16))
                    .gsCardShadow(theme).frame(maxWidth: 230, alignment: .leading)
                Spacer()
            }
        }
        .frame(width: 280)
    }
}
