import SwiftUI

/// Small tile with an icon, big mono value, and caption — mirrors `MiniStat` in screen-home.jsx.
struct MiniStatView: View {
    let theme: AppTheme
    let icon: GSIcon.Name
    let tint: Color
    let value: String
    let label: String
    var filled: Bool = false

    var body: some View {
        VStack(spacing: 5) {
            GSIcon(name: icon, filled: filled, size: 18)
                .foregroundStyle(tint)
            Text(value)
                .font(.gsMono(16, weight: .heavy))
                .tracking(-0.4)
                .foregroundStyle(theme.label)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(theme.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 11)
        .padding(.horizontal, 10)
        .background(theme.fill)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
