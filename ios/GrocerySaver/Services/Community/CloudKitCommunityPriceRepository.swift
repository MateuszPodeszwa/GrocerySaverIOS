import Foundation
import CloudKit
import CoreLocation

/// CloudKit-backed community price pool, stored in the app's **public** database
/// so observations are shared across all users in a region. Apple acts as the
/// data processor (GDPR-compliant, regional data centres); we store only the
/// anonymised `PriceObservation` fields — never user identity.
///
/// Set up the matching schema once in the CloudKit Dashboard (see README →
/// "CloudKit setup"); the record type and field names are defined in `Field`.
struct CloudKitCommunityPriceRepository: CommunityPriceRepository {
    static let recordType = "PriceObservation"

    private let database: CKDatabase
    private let container: CKContainer

    /// - Parameter containerIdentifier: pass `nil` to use the app's default
    ///   container (recommended; configured via the iCloud entitlement).
    init(containerIdentifier: String? = nil) {
        container = containerIdentifier.map(CKContainer.init(identifier:)) ?? .default()
        database = container.publicCloudDatabase
    }

    func isAvailable() async -> Bool {
        (try? await container.accountStatus()) == .available
    }

    // MARK: Contribute

    func contribute(_ observations: [PriceObservation]) async throws {
        guard !observations.isEmpty else { return }
        let records = observations.map(Self.makeRecord)
        // Batched save; ignores individual duplicates so retries are safe.
        _ = try await database.modifyRecords(saving: records, deleting: [], savePolicy: .changedKeys)
    }

    // MARK: Fetch

    func fetchRegionalPrices(
        productName: String,
        near coordinate: CLLocationCoordinate2D?,
        radiusMeters: CLLocationDistance,
        currencyCode: String?
    ) async -> [PriceObservation] {
        let query = CKQuery(recordType: Self.recordType, predicate: predicate(productName: productName, near: coordinate, radiusMeters: radiusMeters, currencyCode: currencyCode))
        if let coordinate {
            query.sortDescriptors = [CKLocationSortDescriptor(key: Field.location, relativeLocation: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude))]
        } else {
            query.sortDescriptors = [NSSortDescriptor(key: Field.purchaseDate, ascending: false)]
        }

        do {
            let (matches, _) = try await database.records(matching: query, resultsLimit: 100)
            return matches.compactMap { _, result in
                guard let record = try? result.get() else { return nil }
                return Self.makeObservation(record)
            }
        } catch {
            // Network/account/schema errors degrade gracefully to local-only pricing.
            return []
        }
    }

    private func predicate(productName: String, near coordinate: CLLocationCoordinate2D?, radiusMeters: CLLocationDistance, currencyCode: String?) -> NSPredicate {
        var subpredicates = [NSPredicate(format: "%K == %@", Field.productName, productName)]
        if let currencyCode {
            subpredicates.append(NSPredicate(format: "%K == %@", Field.currencyCode, currencyCode))
        }
        if let coordinate {
            let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
            subpredicates.append(NSPredicate(format: "distanceToLocation:fromLocation:(%K, %@) < %f", Field.location, location, radiusMeters))
        }
        return NSCompoundPredicate(andPredicateWithSubpredicates: subpredicates)
    }

    func communityStats(near coordinate: CLLocationCoordinate2D, radiusMeters: CLLocationDistance, currencyCode: String?) async -> CommunityStats {
        // Recent observations near the store → distinct contributors + savings proxy.
        let cutoff = Date.now.addingTimeInterval(-30 * 24 * 60 * 60)
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        var subpredicates = [
            NSPredicate(format: "distanceToLocation:fromLocation:(%K, %@) < %f", Field.location, location, radiusMeters),
            NSPredicate(format: "%K >= %@", Field.contributedAt, cutoff as NSDate),
        ]
        if let currencyCode { subpredicates.append(NSPredicate(format: "%K == %@", Field.currencyCode, currencyCode)) }
        let query = CKQuery(recordType: Self.recordType, predicate: NSCompoundPredicate(andPredicateWithSubpredicates: subpredicates))
        query.sortDescriptors = [NSSortDescriptor(key: Field.contributedAt, ascending: false)]

        guard let (matches, _) = try? await database.records(matching: query, resultsLimit: 200) else { return .empty }
        let observations = matches.compactMap { try? $0.1.get() }.compactMap(Self.makeObservation)
        // Observations are deliberately unlinkable, so estimate distinct trips
        // from line count (~8 items/receipt) rather than claiming exact shoppers.
        let observationCount = observations.count
        let estimatedTrips = observationCount == 0 ? 0 : max(1, observationCount / 8)
        // Savings proxy: spread between max and min recent price per product.
        let byProduct = Dictionary(grouping: observations, by: \.productName)
        let savings = byProduct.values.reduce(0.0) { sum, group in
            let prices = group.map(\.price)
            return sum + max(0, (prices.max() ?? 0) - (prices.min() ?? 0))
        }
        return CommunityStats(recentShoppers: estimatedTrips, observationCount: observationCount, estimatedSavings: savings)
    }

    // MARK: Record mapping (Adapter between CKRecord and the domain DTO)

    private enum Field {
        static let productName = "productName"
        static let category = "category"
        static let unitLabel = "unitLabel"
        static let storeName = "storeName"
        static let storeKey = "storeKey"
        static let location = "location"
        static let regionCode = "regionCode"
        static let price = "price"
        static let currencyCode = "currencyCode"
        static let isPromotional = "isPromotional"
        static let purchaseDate = "purchaseDate"
        static let contributedAt = "contributedAt"
    }

    private static func makeRecord(_ observation: PriceObservation) -> CKRecord {
        let record = CKRecord(recordType: recordType, recordID: CKRecord.ID(recordName: observation.id.uuidString))
        record[Field.productName] = observation.productName as CKRecordValue
        record[Field.category] = observation.category as CKRecordValue
        record[Field.unitLabel] = observation.unitLabel as CKRecordValue
        record[Field.storeName] = observation.storeName as CKRecordValue
        record[Field.storeKey] = observation.storeKey as CKRecordValue
        record[Field.location] = CLLocation(latitude: observation.latitude, longitude: observation.longitude)
        record[Field.regionCode] = observation.regionCode as CKRecordValue
        record[Field.price] = observation.price as CKRecordValue
        record[Field.currencyCode] = observation.currencyCode as CKRecordValue
        record[Field.isPromotional] = (observation.isPromotional ? 1 : 0) as CKRecordValue
        record[Field.purchaseDate] = observation.purchaseDate as CKRecordValue
        record[Field.contributedAt] = observation.contributedAt as CKRecordValue
        return record
    }

    private static func makeObservation(_ record: CKRecord) -> PriceObservation? {
        guard
            let productName = record[Field.productName] as? String,
            let price = record[Field.price] as? Double,
            let location = record[Field.location] as? CLLocation
        else { return nil }
        return PriceObservation(
            id: UUID(uuidString: record.recordID.recordName) ?? UUID(),
            productName: productName,
            category: record[Field.category] as? String ?? "Other",
            unitLabel: record[Field.unitLabel] as? String ?? "",
            storeName: record[Field.storeName] as? String ?? "Store",
            storeKey: record[Field.storeKey] as? String ?? "",
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            regionCode: record[Field.regionCode] as? String ?? "ZZ",
            price: price,
            currencyCode: record[Field.currencyCode] as? String ?? "USD",
            isPromotional: (record[Field.isPromotional] as? Int ?? 0) == 1,
            purchaseDate: record[Field.purchaseDate] as? Date ?? .now,
            contributedAt: record[Field.contributedAt] as? Date ?? .now
        )
    }
}
