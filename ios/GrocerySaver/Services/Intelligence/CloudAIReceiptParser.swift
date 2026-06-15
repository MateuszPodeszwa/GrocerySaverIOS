import Foundation

/// Cloud-AI receipt parser used when on-device Apple Intelligence is unavailable
/// or low-confidence. Prompts a configured LLM (Anthropic/OpenAI/Gemini) for
/// strict JSON and maps it to `ParsedReceipt`. Conforms to `ReceiptTextParsing`
/// so the scan pipeline can slot it into the parser chain (Strategy).
///
/// Usage is gated by the caller (free monthly allowance, unlimited on Premium)
/// so subscriptions offset the API cost.
struct CloudAIReceiptParser: ReceiptTextParsing {
    let client: LLMClient

    init(client: LLMClient = LLMClientFactory.make()) {
        self.client = client
    }

    var isAvailable: Bool { client.isConfigured }

    func parse(ocrText: String) async throws -> ParsedReceipt {
        guard isAvailable else { throw ReceiptParsingService.ParsingError.modelUnavailable }
        let raw = try await client.complete(system: Self.system, user: "Receipt OCR text:\n\(ocrText)")
        let dto = try Self.decode(raw)
        return dto.asParsedReceipt
    }

    // MARK: Prompt

    private static let system = """
    You are a precise receipt-parsing engine for a grocery savings app. Given raw \
    OCR text from a grocery receipt, return ONLY a JSON object (no prose, no code \
    fences) with this exact shape:
    {
      "storeName": string,
      "subtotal": number,
      "tax": number,
      "total": number,
      "items": [
        { "name": string, "quantityLabel": string, "price": number,
          "category": "Produce|Dairy|Meat|Bakery|Pantry|Household|Other",
          "lowConfidence": boolean, "isPromotional": boolean, "rawOCRText": string }
      ]
    }
    Clean up garbled product names; set lowConfidence true when you had to guess. \
    Set isPromotional true for sale/offer/multibuy/loyalty-card prices. Ignore \
    loyalty numbers, card fragments and barcodes. Use the receipt's own currency \
    amounts as plain numbers.
    """

    // MARK: Decoding (Codable mirror → @Generable ParsedReceipt)

    private struct ReceiptDTO: Decodable {
        var storeName: String = ""
        var subtotal: Double = 0
        var tax: Double = 0
        var total: Double = 0
        var items: [LineDTO] = []

        var asParsedReceipt: ParsedReceipt {
            ParsedReceipt(storeName: storeName, subtotal: subtotal, tax: tax, total: total, items: items.map(\.asParsedLineItem))
        }
    }

    private struct LineDTO: Decodable {
        var name: String = ""
        var quantityLabel: String = "1 ×"
        var price: Double = 0
        var category: String = "Other"
        var lowConfidence: Bool = false
        var isPromotional: Bool = false
        var rawOCRText: String = ""

        var asParsedLineItem: ParsedLineItem {
            ParsedLineItem(name: name, quantityLabel: quantityLabel, price: price, category: category,
                           lowConfidence: lowConfidence, isPromotional: isPromotional, rawOCRText: rawOCRText)
        }
    }

    private static func decode(_ raw: String) throws -> ReceiptDTO {
        // Be tolerant of code fences or stray text around the JSON object.
        let cleaned = raw
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
        guard let start = cleaned.firstIndex(of: "{"), let end = cleaned.lastIndex(of: "}") else {
            throw LLMError.badResponse
        }
        let json = String(cleaned[start...end])
        guard let data = json.data(using: .utf8) else { throw LLMError.badResponse }
        return try JSONDecoder().decode(ReceiptDTO.self, from: data)
    }
}
