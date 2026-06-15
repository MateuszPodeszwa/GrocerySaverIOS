import SwiftUI

struct GSSegmentedOption: Identifiable, Hashable {
    let id: String
    let label: String
}

/// Pill-style segmented control — mirrors `Segmented` in ui.jsx.
struct GSSegmented: View {
    let options: [GSSegmentedOption]
    @Binding var selection: String
    let theme: AppTheme

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options) { option in
                let active = option.id == selection
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) { selection = option.id }
                } label: {
                    Text(option.label)
                        .font(.system(size: 14, weight: active ? .semibold : .medium))
                        .foregroundStyle(active ? theme.label : theme.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(active ? theme.card : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .shadow(color: active ? theme.shadowTint.opacity(theme.isDark ? 0.5 : 0.12) : .clear, radius: 4, y: 1)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(theme.fill)
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
    }
}
