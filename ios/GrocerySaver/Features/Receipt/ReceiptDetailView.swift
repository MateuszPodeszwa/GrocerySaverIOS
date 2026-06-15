import SwiftUI
import MapKit

/// Saved receipt detail with the store location on a map, savings, items and
/// totals. Mirrors `screen-receipt.jsx`. Pushed within a tab's `NavigationStack`,
/// so "find cheaper options" links to the existing `ProductRoute` destination.
struct ReceiptDetailView: View {
    let receipt: Receipt

    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppEnvironment.self) private var env
    @State private var stats: CommunityStats = .empty
    private var theme: AppTheme { themeManager.theme }

    private var coordinate: CLLocationCoordinate2D? {
        guard let lat = receipt.latitude, let lon = receipt.longitude else { return receipt.store?.coordinate }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                storeCard
                if let coordinate { directionsButton(coordinate) }
                statBadges
                if stats.observationCount > 0 { communityStatsCard }
                Text("\(receipt.lines.count) items")
                    .font(.system(size: 13, weight: .bold)).tracking(0.3).foregroundStyle(theme.secondary).textCase(.uppercase)
                    .padding(.horizontal, 4)
                itemsCard
                totalsCard
            }
            .padding(.horizontal, 18).padding(.vertical, 8).padding(.bottom, 20)
        }
        .background(theme.bg.ignoresSafeArea())
        .scrollIndicators(.hidden)
        .navigationTitle("Receipt")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { cheaperButton }
        .task { await loadStats() }
    }

    private func directionsButton(_ coordinate: CLLocationCoordinate2D) -> some View {
        Button {
            MKMapItem.open(name: receipt.displayStoreName, coordinate: coordinate)
        } label: {
            HStack(spacing: 8) {
                GSIcon(name: .map, size: 18).foregroundStyle(theme.accent)
                Text("Get directions in Apple Maps").font(.system(size: 15, weight: .semibold)).foregroundStyle(theme.label)
                Spacer()
                GSIcon(name: .arrowRight, size: 15).foregroundStyle(theme.tertiary)
            }
            .padding(.horizontal, 15).padding(.vertical, 13)
            .background(theme.card).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .gsCardShadow(theme)
        }
        .buttonStyle(.plain)
    }

    private var communityStatsCard: some View {
        GSCard(theme: theme, padding: 15) {
            HStack(spacing: 13) {
                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.accentSoft).frame(width: 44, height: 44)
                    .overlay(GSIcon(name: .sparkles, size: 22).foregroundStyle(theme.accent))
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(stats.recentShoppers)+ shoppers logged prices here lately")
                        .font(.system(size: 15, weight: .bold)).foregroundStyle(theme.label)
                    Text("Community spotted up to \(Money.string(stats.estimatedSavings)) of savings nearby this month")
                        .font(.system(size: 12.5)).foregroundStyle(theme.secondary)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func loadStats() async {
        guard let coordinate else { return }
        stats = await env.community.communityStats(near: coordinate, radiusMeters: 3_000, currencyCode: AppContext.currencyCode)
    }

    private var storeCard: some View {
        GSCard(theme: theme, padding: 0) {
            VStack(spacing: 0) {
                mapHeader.frame(height: 110).clipped()
                HStack(spacing: 13) {
                    ReceiptBadge(theme: theme, receipt: receipt, size: 46)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(receipt.displayStoreName).font(.system(size: 18, weight: .heavy)).foregroundStyle(theme.label)
                        Text("\(receipt.locationLabel) · \(ReceiptDate.label(receipt.date))")
                            .font(.system(size: 13)).foregroundStyle(theme.secondary).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(16)
            }
        }
    }

    @ViewBuilder
    private var mapHeader: some View {
        if let coordinate {
            Map(initialPosition: .region(MKCoordinateRegion(center: coordinate, span: MKCoordinateSpan(latitudeDelta: 0.008, longitudeDelta: 0.008)))) {
                Marker(receipt.displayStoreName, coordinate: coordinate)
                    .tint(receipt.store?.color ?? theme.accent)
            }
            .disabled(true)
            .allowsHitTesting(false)
        } else {
            ZStack {
                stripedPlaceholder
                Circle().fill(receipt.store?.color ?? theme.accent).frame(width: 40, height: 40)
                    .overlay(GSIcon(name: .location, filled: true, size: 20).foregroundStyle(.white))
                    .overlay(Circle().strokeBorder(.white, lineWidth: 3))
                    .shadow(color: .black.opacity(0.3), radius: 8, y: 6)
            }
        }
    }

    private var stripedPlaceholder: some View {
        GeometryReader { geo in
            Path { path in
                let step: CGFloat = 20
                var x: CGFloat = -geo.size.height
                while x < geo.size.width {
                    path.move(to: CGPoint(x: x, y: geo.size.height))
                    path.addLine(to: CGPoint(x: x + geo.size.height, y: 0))
                    x += step
                }
            }
            .stroke(theme.fillStrong, lineWidth: 10)
            .background(theme.fill)
        }
    }

    private var statBadges: some View {
        HStack(spacing: 11) {
            statTile(label: "You saved here", value: Money.string(receipt.estimatedSavings), tint: theme.accent, bg: theme.accentSoft, labelColor: theme.accentText)
            statTile(label: "Total spent", value: Money.string(receipt.total), tint: theme.label, bg: theme.fill, labelColor: theme.secondary)
        }
    }

    private func statTile(label: String, value: String, tint: Color, bg: Color, labelColor: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(labelColor)
            Text(value).font(.gsMono(22, weight: .heavy)).foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(bg).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var itemsCard: some View {
        GSCard(theme: theme, padding: 0) {
            VStack(spacing: 0) {
                ForEach(Array(receipt.lines.enumerated()), id: \.element.id) { index, line in
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(line.name).font(.system(size: 15.5, weight: .semibold)).foregroundStyle(theme.label)
                            Text("\(line.quantityLabel) · \(line.category)").font(.system(size: 12.5)).foregroundStyle(theme.secondary)
                        }
                        Spacer(minLength: 0)
                        Text(Money.string(line.price)).font(.gsMono(15.5, weight: .bold)).foregroundStyle(theme.label)
                    }
                    .padding(.horizontal, 15).padding(.vertical, 12)
                    if index < receipt.lines.count - 1 {
                        Divider().background(theme.separator).padding(.leading, 15)
                    }
                }
            }
        }
    }

    private var totalsCard: some View {
        GSCard(theme: theme, padding: 16) {
            VStack(spacing: 8) {
                row("Subtotal", receipt.subtotal, bold: false)
                row("Tax", receipt.tax, bold: false)
                Divider().background(theme.separator).padding(.vertical, 2)
                row("Total", receipt.total, bold: true)
            }
        }
    }

    private func row(_ label: String, _ value: Double, bold: Bool) -> some View {
        HStack {
            Text(label).font(.system(size: bold ? 18 : 14.5, weight: bold ? .heavy : .regular)).foregroundStyle(bold ? theme.label : theme.secondary)
            Spacer()
            Text(Money.string(value)).font(.gsMono(bold ? 18 : 14.5, weight: bold ? .heavy : .regular)).foregroundStyle(bold ? theme.label : theme.secondary)
        }
    }

    @ViewBuilder
    private var cheaperButton: some View {
        if let product = receipt.lines.first?.normalizedProductName {
            NavigationLink(value: ProductRoute(productName: product)) {
                HStack(spacing: 8) {
                    GSIcon(name: .trendDown, filled: true, size: 20, weight: .semibold)
                    Text("Find cheaper options").font(.system(size: 17, weight: .bold))
                }
                .foregroundStyle(theme.accentText)
                .frame(maxWidth: .infinity).padding(.vertical, 15)
                .background(theme.accentSoft).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 18).padding(.top, 12).padding(.bottom, 12)
            .background(theme.bg)
        }
    }
}
