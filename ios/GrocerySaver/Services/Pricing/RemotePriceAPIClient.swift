import Foundation

/// A single store's price for a product, returned by the remote price-comparison provider.
struct RemotePriceQuote: Decodable {
    let storeName: String
    let price: Double
    let address: String?
    let latitude: Double?
    let longitude: Double?
    let note: String?
}

/// Thin client for an external price-comparison API, configured via
/// `GSPriceAPIBaseURL` / `GSPriceAPIKey` in Info.plist (populated from
/// `Resources/Configuration/Secrets.xcconfig`, see Secrets.example.xcconfig).
///
/// When unconfigured, `isConfigured` is `false` and `fetchPrices` returns an
/// empty array — `PriceIntelligenceService` then relies entirely on on-device
/// history. Nothing here is mocked; it simply has no effect until real
/// credentials are supplied. Expects `GET {baseURL}/prices?product=...&lat=...&lon=...`
/// to return a JSON array matching `RemotePriceQuote`; adjust the request/decoding
/// here once a specific provider is chosen.
struct RemotePriceAPIClient {
    private let baseURL: URL?
    private let apiKey: String

    init(bundle: Bundle = .main) {
        let urlString = bundle.object(forInfoDictionaryKey: "GSPriceAPIBaseURL") as? String ?? ""
        let key = bundle.object(forInfoDictionaryKey: "GSPriceAPIKey") as? String ?? ""
        self.baseURL = URL(string: urlString).flatMap { $0.scheme == nil ? nil : $0 }
        self.apiKey = key
    }

    var isConfigured: Bool { baseURL != nil && !apiKey.isEmpty }

    /// Looks up current prices for `productName` at stores near the given coordinate.
    /// Returns an empty array (not an error) if the client isn't configured.
    func fetchPrices(productName: String, latitude: Double?, longitude: Double?) async throws -> [RemotePriceQuote] {
        guard isConfigured, let baseURL else { return [] }

        var components = URLComponents(url: baseURL.appendingPathComponent("prices"), resolvingAgainstBaseURL: false)
        var queryItems = [URLQueryItem(name: "product", value: productName)]
        if let latitude, let longitude {
            queryItems.append(URLQueryItem(name: "lat", value: String(latitude)))
            queryItems.append(URLQueryItem(name: "lon", value: String(longitude)))
        }
        components?.queryItems = queryItems
        guard let url = components?.url else { return [] }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, 200..<300 ~= http.statusCode else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode([RemotePriceQuote].self, from: data)
    }
}
