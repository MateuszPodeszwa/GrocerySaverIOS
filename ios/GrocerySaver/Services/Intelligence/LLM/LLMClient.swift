import Foundation

/// A minimal text-in/text-out LLM interface so the cloud-AI fallback is
/// provider-agnostic (Strategy + DIP). Implementations call Anthropic, OpenAI,
/// or Gemini; the receipt parser doesn't care which.
protocol LLMClient {
    var isConfigured: Bool { get }
    /// Returns the model's raw text response (we prompt for strict JSON).
    func complete(system: String, user: String) async throws -> String
}

enum LLMError: Error { case notConfigured, badResponse }

/// Supported providers. Default is Anthropic (Claude).
enum LLMProvider: String {
    case anthropic, openai, gemini
}

/// Reads provider + API keys from Info.plist (populated via `Secrets.xcconfig`)
/// and builds the configured client. Returns a disabled client when no key is set.
enum LLMClientFactory {
    static func make(bundle: Bundle = .main) -> LLMClient {
        let providerRaw = (bundle.object(forInfoDictionaryKey: "GSCloudAIProvider") as? String ?? "anthropic").lowercased()
        let provider = LLMProvider(rawValue: providerRaw) ?? .anthropic
        switch provider {
        case .anthropic: return AnthropicClient(apiKey: key("GSAnthropicAPIKey", bundle))
        case .openai: return OpenAIClient(apiKey: key("GSOpenAIAPIKey", bundle))
        case .gemini: return GeminiClient(apiKey: key("GSGeminiAPIKey", bundle))
        }
    }

    private static func key(_ name: String, _ bundle: Bundle) -> String {
        (bundle.object(forInfoDictionaryKey: name) as? String ?? "").trimmingCharacters(in: .whitespaces)
    }
}

// MARK: - Shared HTTP helper

private enum HTTP {
    static func postJSON(_ url: URL, body: [String: Any], headers: [String: String]) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, 200..<300 ~= http.statusCode else { throw LLMError.badResponse }
        return data
    }

    static func string(_ data: Data, at path: [Any]) -> String? {
        var node: Any? = try? JSONSerialization.jsonObject(with: data)
        for key in path {
            if let index = key as? Int, let array = node as? [Any], array.indices.contains(index) {
                node = array[index]
            } else if let name = key as? String, let dict = node as? [String: Any] {
                node = dict[name]
            } else { return nil }
        }
        return node as? String
    }
}

// MARK: - Anthropic (Claude) — default

struct AnthropicClient: LLMClient {
    let apiKey: String
    var model = "claude-opus-4-8"
    var isConfigured: Bool { !apiKey.isEmpty }

    func complete(system: String, user: String) async throws -> String {
        guard isConfigured else { throw LLMError.notConfigured }
        let data = try await HTTP.postJSON(
            URL(string: "https://api.anthropic.com/v1/messages")!,
            body: [
                "model": model,
                "max_tokens": 2048,
                "system": system,
                "messages": [["role": "user", "content": user]],
            ],
            headers: ["x-api-key": apiKey, "anthropic-version": "2023-06-01"]
        )
        guard let text = HTTP.string(data, at: ["content", 0, "text"]) else { throw LLMError.badResponse }
        return text
    }
}

// MARK: - OpenAI (GPT)

struct OpenAIClient: LLMClient {
    let apiKey: String
    var model = "gpt-4o"
    var isConfigured: Bool { !apiKey.isEmpty }

    func complete(system: String, user: String) async throws -> String {
        guard isConfigured else { throw LLMError.notConfigured }
        let data = try await HTTP.postJSON(
            URL(string: "https://api.openai.com/v1/chat/completions")!,
            body: [
                "model": model,
                "response_format": ["type": "json_object"],
                "messages": [
                    ["role": "system", "content": system],
                    ["role": "user", "content": user],
                ],
            ],
            headers: ["Authorization": "Bearer \(apiKey)"]
        )
        guard let text = HTTP.string(data, at: ["choices", 0, "message", "content"]) else { throw LLMError.badResponse }
        return text
    }
}

// MARK: - Google (Gemini)

struct GeminiClient: LLMClient {
    let apiKey: String
    var model = "gemini-1.5-pro"
    var isConfigured: Bool { !apiKey.isEmpty }

    func complete(system: String, user: String) async throws -> String {
        guard isConfigured else { throw LLMError.notConfigured }
        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent?key=\(apiKey)")!
        let data = try await HTTP.postJSON(
            url,
            body: [
                "systemInstruction": ["parts": [["text": system]]],
                "contents": [["role": "user", "parts": [["text": user]]]],
                "generationConfig": ["responseMimeType": "application/json"],
            ],
            headers: [:]
        )
        guard let text = HTTP.string(data, at: ["candidates", 0, "content", "parts", 0, "text"]) else { throw LLMError.badResponse }
        return text
    }
}
