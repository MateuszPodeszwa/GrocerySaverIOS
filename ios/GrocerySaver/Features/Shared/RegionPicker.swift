import SwiftUI

/// Reusable region/market chooser used in onboarding and Settings. Selecting a
/// region updates the active currency immediately (`Money.configure`) so all
/// prices re-render correctly — essential across GBP/EUR/USD markets.
struct RegionPicker: View {
    let theme: AppTheme
    @Binding var selectedCode: String
    /// Called after a change so the caller can persist it and reconfigure currency.
    var onChange: ((AppRegion) -> Void)? = nil

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(AppRegion.all.enumerated()), id: \.element.id) { index, region in
                Button {
                    selectedCode = region.code
                    AppContext.configure(region: region)
                    onChange?(region)
                } label: {
                    HStack(spacing: 12) {
                        Text(region.flag).font(.system(size: 22))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(region.name).font(.system(size: 15.5, weight: .semibold)).foregroundStyle(theme.label)
                            Text(region.currencyCode).font(.system(size: 12)).foregroundStyle(theme.secondary)
                        }
                        Spacer(minLength: 0)
                        if region.code == selectedCode {
                            GSIcon(name: .checkCircle, filled: true, size: 20).foregroundStyle(theme.accent)
                        }
                    }
                    .padding(.horizontal, 14).padding(.vertical, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if index < AppRegion.all.count - 1 {
                    Divider().background(theme.separator).padding(.leading, 48)
                }
            }
        }
    }
}
