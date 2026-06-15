import Foundation

/// Value route to a product's cross-store comparison detail, used by
/// `navigationDestination(for:)` from Home, Insights, and Sage.
struct ProductRoute: Hashable {
    let productName: String
}
