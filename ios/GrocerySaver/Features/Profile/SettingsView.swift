import SwiftUI
import SwiftData
import StoreKit

/// Settings: appearance, privacy consent, subscription management, and the
/// GDPR/CCPA data-rights actions (export & delete). Reached from Profile.
struct SettingsView: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var modelContext

    @Query private var profiles: [UserProfile]

    @State private var exportURL: URL?
    @State private var showDeleteConfirm = false
    @State private var showManageSubscriptions = false

    private let dataService = UserDataService()
    private var theme: AppTheme { themeManager.theme }
    private var profile: UserProfile? { profiles.first }

    private var privacyPolicyURL = URL(string: "https://grocerysaver.app/privacy")!
    private var termsURL = URL(string: "https://grocerysaver.app/terms")!

    var body: some View {
        ScreenScroll(theme: theme, bottomInset: 40) {
            appearanceSection
            regionSection
            privacySection
            subscriptionSection
            dataRightsSection
            aboutSection
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .manageSubscriptionsSheet(isPresented: $showManageSubscriptions)
        .alert("Delete account & data?", isPresented: $showDeleteConfirm) {
            Button("Delete everything", role: .destructive) { deleteAccount() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently removes your receipts, price history, lists and profile from this device, and signs you out. Anonymous community prices you contributed can't be linked back to you and remain in the shared pool.")
        }
        .task { regenerateExport() }
    }

    // MARK: Sections

    private var appearanceSection: some View {
        settingsCard(title: "Appearance") {
            toggleRow(icon: .moon, label: "Dark mode", isOn: Binding(
                get: { themeManager.mode == .dark },
                set: { themeManager.mode = $0 ? .dark : .light }
            ))
        }
    }

    private var regionSection: some View {
        settingsCard(title: "Region", footer: "Sets your currency and the area your community prices come from. Prices are never mixed across currencies.") {
            NavigationLink { regionScreen } label: {
                HStack {
                    rowLabel(icon: .map, label: "Region & currency", tint: theme.label)
                    Spacer()
                    Text("\(profile?.region.flag ?? "") \(profile?.region.currencyCode ?? "")")
                        .font(.system(size: 14)).foregroundStyle(theme.secondary)
                    GSIcon(name: .chevronRight, size: 15).foregroundStyle(theme.tertiary).padding(.trailing, 14)
                }
                .padding(.vertical, 12).padding(.leading, 14).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private var regionScreen: some View {
        ScreenScroll(theme: theme, bottomInset: 40) {
            SectionHeader(title: "Choose your region", theme: theme)
            GSCard(theme: theme, padding: 0) {
                RegionPicker(theme: theme, selectedCode: Binding(
                    get: { profile?.regionCode ?? AppRegion.deviceDefault.code },
                    set: { profile?.regionCode = $0 }
                ))
            }
        }
        .navigationTitle("Region")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var privacySection: some View {
        settingsCard(title: "Privacy", footer: "Shared prices are anonymous — only store, product, price, date and a coarse location. Never your name, card or loyalty details.") {
            toggleRow(icon: .map, label: "Contribute to community prices", isOn: Binding(
                get: { profile?.hasConsentedToCommunitySharing ?? false },
                set: { profile?.updateConsent(community: $0) }
            ))
            Divider().background(theme.separator).padding(.leading, 48)
            toggleRow(icon: .chart, label: "Share anonymous analytics", isOn: Binding(
                get: { profile?.analyticsConsentGranted ?? false },
                set: { profile?.updateConsent(analytics: $0) }
            ))
        }
    }

    private var subscriptionSection: some View {
        settingsCard(title: "Subscription") {
            actionRow(icon: .crown, label: profile?.isPremium == true ? "Manage subscription" : "Go Premium") {
                showManageSubscriptions = true
            }
            Divider().background(theme.separator).padding(.leading, 48)
            actionRow(icon: .bolt, label: "Restore purchases") {
                Task { try? await env.subscriptions.restore() }
            }
        }
    }

    private var dataRightsSection: some View {
        settingsCard(title: "Your data", footer: "Under GDPR and CCPA you can export or delete your data at any time.") {
            if let exportURL {
                ShareLink(item: exportURL) {
                    rowLabel(icon: .receipt, label: "Export my data", tint: theme.label)
                }
            } else {
                rowLabel(icon: .receipt, label: "Preparing export…", tint: theme.tertiary)
            }
            Divider().background(theme.separator).padding(.leading, 48)
            Button { showDeleteConfirm = true } label: {
                rowLabel(icon: .trash, label: "Delete account & data", tint: theme.down)
            }
            .buttonStyle(.plain)
        }
    }

    private var aboutSection: some View {
        settingsCard(title: "About") {
            linkRow(icon: .shield, label: "Privacy Policy", url: privacyPolicyURL)
            Divider().background(theme.separator).padding(.leading, 48)
            linkRow(icon: .info, label: "Terms of Service", url: termsURL)
            Divider().background(theme.separator).padding(.leading, 48)
            actionRow(icon: .lock, label: "Sign out") { env.auth.signOut() }
            Divider().background(theme.separator).padding(.leading, 48)
            HStack {
                rowLabel(icon: .leaf, label: "Version", tint: theme.label)
                Spacer()
                Text(appVersion).font(.gsMono(13)).foregroundStyle(theme.secondary)
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
        }
    }

    // MARK: Row builders

    private func settingsCard<Content: View>(title: String, footer: String? = nil, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHeader(title: title, theme: theme)
            GSCard(theme: theme, padding: 0) { VStack(spacing: 0) { content() } }
            if let footer {
                Text(footer).font(.system(size: 12)).foregroundStyle(theme.secondary).padding(.horizontal, 6).padding(.top, 2)
            }
        }
        .padding(.bottom, 16)
    }

    private func toggleRow(icon: GSIcon.Name, label: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 0) {
            rowLabel(icon: icon, label: label, tint: theme.label)
            Spacer()
            Toggle("", isOn: isOn).labelsHidden().tint(theme.accent).padding(.trailing, 14)
        }
        .padding(.vertical, 12).padding(.leading, 14)
    }

    private func actionRow(icon: GSIcon.Name, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                rowLabel(icon: icon, label: label, tint: theme.label)
                Spacer()
                GSIcon(name: .chevronRight, size: 15).foregroundStyle(theme.tertiary).padding(.trailing, 14)
            }
            .padding(.vertical, 12).padding(.leading, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func linkRow(icon: GSIcon.Name, label: String, url: URL) -> some View {
        Link(destination: url) {
            HStack {
                rowLabel(icon: icon, label: label, tint: theme.label)
                Spacer()
                GSIcon(name: .chevronRight, size: 15).foregroundStyle(theme.tertiary).padding(.trailing, 14)
            }
            .padding(.vertical, 12).padding(.leading, 14)
            .contentShape(Rectangle())
        }
    }

    private func rowLabel(icon: GSIcon.Name, label: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            GSIcon(name: icon, size: 19).foregroundStyle(tint == theme.down ? theme.down : theme.accent).frame(width: 24)
            Text(label).font(.system(size: 15.5, weight: .medium)).foregroundStyle(tint)
        }
    }

    // MARK: Actions

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    private func regenerateExport() {
        exportURL = try? dataService.writeExportFile(context: modelContext)
    }

    private func deleteAccount() {
        try? dataService.deleteAllLocalData(context: modelContext)
        env.auth.deleteCredential()
    }
}
