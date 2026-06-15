import SwiftUI

/// Parsed-receipt review: confirm low-confidence items, then save. Edits the
/// (not-yet-persisted) `Receipt` in place. Mirrors `ResultStage`.
struct ScanResultView: View {
    let model: ScanFlowModel
    let theme: AppTheme
    let onClose: () -> Void
    let onSave: () -> Void

    @State private var openLineID: UUID?

    private var receipt: Receipt? { model.receipt }
    private var unresolved: Int { receipt?.unresolvedLines.count ?? 0 }

    var body: some View {
        VStack(spacing: 0) {
            FlowHeader(theme: theme, title: "Review items", onClose: onClose)
            if let receipt {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        storeSummary(receipt)
                        if unresolved > 0 { reviewBanner }
                        Text("\(receipt.lines.count) items")
                            .font(.system(size: 13, weight: .bold)).tracking(0.3)
                            .foregroundStyle(theme.secondary).textCase(.uppercase)
                            .padding(.horizontal, 4)
                        itemsCard(receipt)
                        totalsCard(receipt)
                    }
                    .padding(.horizontal, 18).padding(.bottom, 20)
                }
                saveBar
            } else {
                Spacer(); ProgressView(); Spacer()
            }
        }
        .background(theme.bg.ignoresSafeArea())
    }

    private func storeSummary(_ receipt: Receipt) -> some View {
        GSCard(theme: theme, padding: 16) {
            HStack(spacing: 13) {
                ReceiptBadge(theme: theme, receipt: receipt, size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text(receipt.displayStoreName).font(.system(size: 19, weight: .bold)).foregroundStyle(theme.label)
                    HStack(spacing: 5) {
                        GSIcon(name: .location, size: 13).foregroundStyle(theme.secondary)
                        Text(receipt.locationLabel).font(.system(size: 13)).foregroundStyle(theme.secondary).lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(Money.string(receipt.total)).font(.gsMono(22, weight: .heavy)).tracking(-0.5).foregroundStyle(theme.label)
                    Text(ReceiptDate.short(receipt.date)).font(.system(size: 12)).foregroundStyle(theme.secondary)
                }
            }
        }
    }

    private var reviewBanner: some View {
        HStack(spacing: 10) {
            GSIcon(name: .warning, size: 20).foregroundStyle(theme.warn)
            Text("\(unresolved) item\(unresolved > 1 ? "s" : "") couldn't be read clearly — tap to confirm")
                .font(.system(size: 13.5, weight: .semibold)).foregroundStyle(theme.label)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(theme.warn.opacity(0.11))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func itemsCard(_ receipt: Receipt) -> some View {
        GSCard(theme: theme, padding: 0) {
            VStack(spacing: 0) {
                ForEach(Array(receipt.lines.enumerated()), id: \.element.id) { index, line in
                    lineRow(line)
                    if index < receipt.lines.count - 1 {
                        Divider().background(theme.separator).padding(.leading, 15)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func lineRow(_ line: ReceiptLineItem) -> some View {
        let flagged = line.needsReview && !line.reviewResolved
        VStack(spacing: 0) {
            Button {
                if flagged { withAnimation { openLineID = (openLineID == line.id) ? nil : line.id } }
            } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(line.name).font(.system(size: 15.5, weight: .semibold))
                                .foregroundStyle(flagged ? theme.warn : theme.label)
                            if flagged { checkTag }
                            else if line.reviewResolved { GSIcon(name: .checkCircle, filled: true, size: 15).foregroundStyle(theme.accent) }
                        }
                        Text("\(line.quantityLabel) · \(line.category)").font(.system(size: 12.5)).foregroundStyle(theme.secondary)
                    }
                    Spacer(minLength: 0)
                    Text(Money.string(line.price)).font(.gsMono(15.5, weight: .bold)).foregroundStyle(theme.label)
                }
                .padding(.horizontal, 15).padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if openLineID == line.id { editor(line) }
        }
    }

    private func editor(_ line: ReceiptLineItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            (Text("We read “") + Text(line.rawOCRText ?? line.name).foregroundColor(theme.warn).bold() + Text("” — confirm the product:"))
                .font(.system(size: 12.5)).foregroundStyle(theme.secondary)
                .padding(.top, 10)
            HStack(spacing: 8) {
                TextField("Product name", text: Binding(get: { line.name }, set: { line.name = $0 }))
                    .font(.system(size: 15)).foregroundStyle(theme.label)
                    .padding(.horizontal, 12).padding(.vertical, 10)
                    .background(theme.card).overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(theme.separator, lineWidth: 1))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                GSButton(title: "Confirm", variant: .primary, size: .sm, theme: theme) {
                    line.reviewResolved = true
                    line.normalizedProductName = line.name
                    withAnimation { openLineID = nil }
                }
            }
        }
        .padding(.horizontal, 15).padding(.bottom, 14)
        .background(theme.fill)
    }

    private var checkTag: some View {
        Text("CHECK").font(.system(size: 11, weight: .bold)).foregroundStyle(theme.warn)
            .padding(.horizontal, 7).padding(.vertical, 2)
            .background(theme.warn.opacity(0.13)).clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
    }

    private func totalsCard(_ receipt: Receipt) -> some View {
        GSCard(theme: theme, padding: 16) {
            VStack(spacing: 8) {
                totalRow("Subtotal", receipt.subtotal, bold: false)
                totalRow("Tax", receipt.tax, bold: false)
                Divider().background(theme.separator).padding(.vertical, 2)
                totalRow("Total", receipt.total, bold: true)
            }
        }
    }

    private func totalRow(_ label: String, _ value: Double, bold: Bool) -> some View {
        HStack {
            Text(label).font(.system(size: bold ? 18 : 14.5, weight: bold ? .heavy : .regular)).foregroundStyle(bold ? theme.label : theme.secondary)
            Spacer()
            Text(Money.string(value)).font(.gsMono(bold ? 18 : 14.5, weight: bold ? .heavy : .regular)).foregroundStyle(bold ? theme.label : theme.secondary)
        }
    }

    private var saveBar: some View {
        GSButton(title: unresolved > 0 ? "Confirm remaining & save" : "Save to account",
                 icon: unresolved > 0 ? .check : .checkCircle, variant: .primary, fullWidth: true, theme: theme) {
            if let receipt { receipt.unresolvedLines.forEach { $0.reviewResolved = true } }
            onSave()
        }
        .padding(.horizontal, 18).padding(.top, 12).padding(.bottom, 40)
        .background(theme.bg)
    }
}

// MARK: - Saved success

/// Confetti success screen after a receipt is saved. Mirrors `SavedStage`.
struct ScanSavedView: View {
    let theme: AppTheme
    let receipt: Receipt?
    let onSeeOptions: () -> Void
    let onDone: () -> Void

    @State private var shown = false

    var body: some View {
        ZStack {
            theme.bg.ignoresSafeArea()
            ConfettiView(theme: theme, active: shown).ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer()
                Circle()
                    .fill(LinearGradient(colors: [theme.accent, theme.accentDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 96, height: 96)
                    .overlay(GSIcon(name: .check, size: 52, weight: .heavy).foregroundStyle(.white))
                    .shadow(color: theme.accent.opacity(0.4), radius: 30, y: 16)
                    .scaleEffect(shown ? 1 : 0.3)
                    .animation(.spring(response: 0.5, dampingFraction: 0.6), value: shown)

                Text("Receipt saved").font(.system(size: 27, weight: .heavy)).tracking(-0.6).foregroundStyle(theme.label).padding(.top, 26)
                Text("\(receipt?.itemCount ?? 0) items added to your history at \(receipt?.displayStoreName ?? "the store").")
                    .font(.system(size: 16)).foregroundStyle(theme.secondary).multilineTextAlignment(.center)
                    .padding(.top, 8).padding(.horizontal, 20)

                calloutStack.padding(.top, 26)
                Spacer()
                buttons
            }
            .padding(.horizontal, 26)
        }
        .onAppear { shown = true }
    }

    @ViewBuilder
    private var calloutStack: some View {
        VStack(spacing: 11) {
            if let saved = receipt?.estimatedSavings, saved > 0.001 {
                callout(icon: .trendDown, tint: theme.accent, bg: theme.accentSoft,
                        title: "You saved \(Money.string(saved)) this trip", subtitle: "vs. average price near you")
                callout(icon: .route, tint: Color(hex: "3A8DDE"), bg: Color(hex: "3A8DDE").opacity(0.13),
                        title: "Some items are cheaper elsewhere", subtitle: "See switches to save even more next time")
            }
            HStack(spacing: 6) {
                GSIcon(name: .star, filled: true, size: 16).foregroundStyle(theme.gold)
                Text("+12 pts toward your next level").font(.system(size: 13.5, weight: .bold)).foregroundStyle(theme.label)
            }
            .padding(.horizontal, 14).padding(.vertical, 8)
            .background(theme.gold.opacity(0.13)).clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
    }

    private func callout(icon: GSIcon.Name, tint: Color, bg: Color, title: String, subtitle: String) -> some View {
        GSCard(theme: theme, padding: 15) {
            HStack(spacing: 13) {
                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(bg).frame(width: 44, height: 44)
                    .overlay(GSIcon(name: icon, size: 22).foregroundStyle(tint))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 15.5, weight: .bold)).foregroundStyle(theme.label)
                    Text(subtitle).font(.system(size: 13)).foregroundStyle(theme.secondary)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private var buttons: some View {
        VStack(spacing: 10) {
            GSButton(title: "See cheaper options", icon: .chart, variant: .soft, fullWidth: true, theme: theme, action: onSeeOptions)
            GSButton(title: "Done", icon: .check, variant: .primary, fullWidth: true, theme: theme, action: onDone)
        }
        .padding(.bottom, 40)
    }
}

/// Lightweight falling-confetti effect for the success screen.
private struct ConfettiView: View {
    let theme: AppTheme
    let active: Bool

    private let colors: [Color]
    private let pieces = 16

    init(theme: AppTheme, active: Bool) {
        self.theme = theme
        self.active = active
        self.colors = [theme.accent, theme.up, theme.gold, Color(hex: "3A8DDE")]
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<pieces, id: \.self) { i in
                    Rectangle()
                        .fill(colors[i % colors.count])
                        .frame(width: 8, height: i % 3 == 0 ? 8 : 3)
                        .clipShape(RoundedRectangle(cornerRadius: i % 3 == 0 ? 4 : 1))
                        .position(x: geo.size.width * (0.08 + Double((i * 6) % 84) / 100),
                                  y: active ? geo.size.height + 40 : 120)
                        .opacity(active ? 0 : 1)
                        .animation(.easeIn(duration: 1.6 + Double(i % 5) * 0.25).delay(Double(i % 6) * 0.1), value: active)
                }
            }
        }
    }
}
