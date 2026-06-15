import SwiftUI

/// Modal-flow header with an optional back link and a close button —
/// mirrors `FlowHeader` in the prototype.
struct FlowHeader: View {
    let theme: AppTheme
    let title: String
    var backTitle: String? = nil
    var onBack: (() -> Void)? = nil
    var onClose: (() -> Void)? = nil

    var body: some View {
        HStack {
            if let onBack {
                Button(action: onBack) {
                    HStack(spacing: 2) {
                        GSIcon(name: .chevronLeft, size: 20, weight: .semibold)
                        Text(backTitle ?? "Back").font(.system(size: 17, weight: .medium))
                    }
                    .foregroundStyle(theme.accent)
                }
                .buttonStyle(.plain)
            } else {
                Color.clear.frame(width: 80, height: 1)
            }
            Spacer()
            Text(title).font(.system(size: 17, weight: .bold)).foregroundStyle(theme.label)
            Spacer()
            if let onClose {
                Button(action: onClose) {
                    GSIcon(name: .close, size: 16, weight: .semibold).foregroundStyle(theme.secondary)
                        .frame(width: 30, height: 30).background(theme.fill).clipShape(Circle())
                }
                .buttonStyle(.plain)
            } else {
                Color.clear.frame(width: 80, height: 1)
            }
        }
        .padding(.horizontal, 14).padding(.top, 8).padding(.bottom, 8)
    }
}
