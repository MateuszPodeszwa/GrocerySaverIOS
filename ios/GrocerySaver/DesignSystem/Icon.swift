import SwiftUI

/// Semantic icon glyphs mapped to SF Symbols — mirrors the custom icon set
/// in icons.jsx so every screen can reference icons by meaning rather than
/// by raw SF Symbol name. Apply color with `.foregroundStyle`.
struct GSIcon: View {
    enum Name {
        case house, chart, camera, sparkles, chat, list, cart, plus, check, checkCircle
        case chevronRight, chevronLeft, chevronDown, close, search, location, calendar
        case flame, arrowDown, arrowUp, trendDown, photo, photoStack, bolt, gear, pencil
        case trash, warning, leaf, sun, moon, lock, crown, receipt, sliders, route, star
        case clock, tag, scanFrame, arrowRight, send, flash, info, shield, mic, map
    }

    let name: Name
    var filled: Bool = false
    var size: CGFloat = 22
    var weight: Font.Weight = .regular

    var body: some View {
        Image(systemName: symbolName)
            .font(.system(size: size, weight: weight))
            .imageScale(.medium)
    }

    private var symbolName: String {
        switch name {
        case .house: return filled ? "house.fill" : "house"
        case .chart: return filled ? "chart.bar.fill" : "chart.bar"
        case .camera: return "camera.fill"
        case .sparkles: return "sparkles"
        case .chat: return filled ? "bubble.left.fill" : "bubble.left"
        case .list: return "list.bullet"
        case .cart: return "cart"
        case .plus: return "plus"
        case .check: return "checkmark"
        case .checkCircle: return filled ? "checkmark.circle.fill" : "checkmark.circle"
        case .chevronRight: return "chevron.right"
        case .chevronLeft: return "chevron.left"
        case .chevronDown: return "chevron.down"
        case .close: return "xmark"
        case .search: return "magnifyingglass"
        case .location: return filled ? "location.fill" : "location"
        case .calendar: return "calendar"
        case .flame: return filled ? "flame.fill" : "flame"
        case .arrowDown: return "arrow.down"
        case .arrowUp: return "arrow.up"
        case .trendDown: return "chart.line.downtrend.xyaxis"
        case .photo: return "photo"
        case .photoStack: return "square.stack"
        case .bolt: return filled ? "bolt.fill" : "bolt"
        case .gear: return "gearshape"
        case .pencil: return "pencil"
        case .trash: return "trash"
        case .warning: return "exclamationmark.triangle.fill"
        case .leaf: return "leaf.fill"
        case .sun: return "sun.max.fill"
        case .moon: return "moon.fill"
        case .lock: return filled ? "lock.fill" : "lock"
        case .crown: return filled ? "crown.fill" : "crown"
        case .receipt: return "receipt"
        case .sliders: return "slider.horizontal.3"
        case .route: return "arrow.triangle.swap"
        case .star: return filled ? "star.fill" : "star"
        case .clock: return "clock"
        case .tag: return "tag.fill"
        case .scanFrame: return "viewfinder"
        case .arrowRight: return "arrow.right"
        case .send: return "paperplane.fill"
        case .flash: return filled ? "bolt.fill" : "bolt.slash"
        case .info: return "info.circle"
        case .shield: return "shield.fill"
        case .mic: return "mic.fill"
        case .map: return "map"
        }
    }
}
