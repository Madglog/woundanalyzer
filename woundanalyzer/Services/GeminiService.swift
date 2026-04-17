import Foundation

// MARK: - Gemini API Response Types

private struct GeminiAPIResponse: Codable {
    let candidates: [GeminiCandidate]?
    let error: GeminiAPIError?
}

private struct GeminiCandidate: Codable {
    let content: GeminiContent?
    let finishReason: String?
}

private struct GeminiContent: Codable {
    let parts: [GeminiPart]?
    let role: String?
}

private struct GeminiPart: Codable {
    let text: String?
}

private struct GeminiAPIError: Codable {
    let code: Int?
    let message: String?
    let status: String?
}

// MARK: - Request Types

private struct GeminiRequest: Codable {
    let contents: [GeminiRequestContent]
}

private struct GeminiRequestContent: Codable {
    let parts: [GeminiRequestPart]
}

private struct GeminiRequestPart: Codable {
    let text: String?
    let inlineData: InlineData?

    enum CodingKeys: String, CodingKey {
        case text
        case inlineData = "inline_data"
    }
}

private struct InlineData: Codable {
    let mimeType: String
    let data: String

    enum CodingKeys: String, CodingKey {
        case mimeType = "mime_type"
        case data
    }
}

// MARK: - Error Types

enum GeminiError: LocalizedError {
    case noApiKey
    case networkError(Error)
    case parseError(String)
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .noApiKey:
            return "No Gemini API key configured. Please add your API key in Settings."
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .parseError(let detail):
            return "Failed to parse wound analysis: \(detail)"
        case .apiError(let message):
            return "Gemini API error: \(message)"
        }
    }
}

// MARK: - GeminiService

final class GeminiService {

    static let shared = GeminiService()

    private static let apiKeyUserDefaultsKey = "gemini_api_key"
    private let endpoint = "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent"

    private init() {}

    // MARK: - API Key

    var apiKey: String? {
        get { UserDefaults.standard.string(forKey: Self.apiKeyUserDefaultsKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.apiKeyUserDefaultsKey) }
    }

    var isConfigured: Bool {
        guard let key = apiKey else { return false }
        return !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: - Public API

    /// Analyzes a wound image and returns a structured AnalysisResult.
    /// - Parameters:
    ///   - imageData: JPEG image data of the wound photograph.
    ///   - measurements: Optional dictionary of user-supplied measurements (e.g., dimensions, location hints).
    /// - Returns: A fully populated `AnalysisResult`.
    func analyzeWound(imageData: Data, measurements: [String: Any] = [:]) async throws -> AnalysisResult {
        guard let key = apiKey, !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw GeminiError.noApiKey
        }

        let base64Image = imageData.base64EncodedString()
        let prompt = buildPrompt(measurements: measurements)

        let requestBody = GeminiRequest(
            contents: [
                GeminiRequestContent(parts: [
                    GeminiRequestPart(
                        text: nil,
                        inlineData: InlineData(mimeType: "image/jpeg", data: base64Image)
                    ),
                    GeminiRequestPart(
                        text: prompt,
                        inlineData: nil
                    )
                ])
            ]
        )

        let urlString = "\(endpoint)?key=\(key)"
        guard let url = URL(string: urlString) else {
            throw GeminiError.apiError("Invalid API endpoint URL.")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60

        let encoder = JSONEncoder()
        request.httpBody = try encoder.encode(requestBody)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw GeminiError.networkError(error)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw GeminiError.apiError("Invalid response from server.")
        }

        guard httpResponse.statusCode == 200 else {
            let body = String(data: data, encoding: .utf8) ?? "No response body"
            throw GeminiError.apiError("HTTP \(httpResponse.statusCode): \(String(body.prefix(300)))")
        }

        let apiResponse: GeminiAPIResponse
        do {
            apiResponse = try JSONDecoder().decode(GeminiAPIResponse.self, from: data)
        } catch {
            throw GeminiError.parseError("Could not decode API response: \(error.localizedDescription)")
        }

        if let apiError = apiResponse.error {
            throw GeminiError.apiError(apiError.message ?? "Unknown API error (code: \(apiError.code ?? -1))")
        }

        guard let text = apiResponse.candidates?.first?.content?.parts?.first?.text else {
            throw GeminiError.parseError("No text content in Gemini response.")
        }

        return try parseAnalysisResult(from: text)
    }

    // MARK: - Prompt

    private func buildPrompt(measurements: [String: Any]) -> String {
        var measurementContext = ""
        if !measurements.isEmpty {
            let lines = measurements.map { "\($0.key): \($0.value)" }.joined(separator: "\n")
            measurementContext = """

            USER-SUPPLIED MEASUREMENTS:
            \(lines)
            Incorporate these measurements into your analysis where relevant.

            """
        }

        return """
        You are a forensic medicine expert assisting in preparing an Indian Medico-Legal Certificate (MLC). \
        Analyze the wound photograph provided and return a structured JSON assessment.

        WOUND TYPE TAXONOMY (use exactly one):
        - "Incised wound" -- clean-cut edges, caused by sharp-edged weapons (knife, blade, glass). \
        Edges are well-defined, wound length exceeds depth, minimal bruising around margins.
        - "Lacerated wound" -- torn, irregular, ragged edges caused by blunt force (stone, stick, fall). \
        Margins are crushed, hair follicles and blood vessels may bridge the wound.
        - "Abrasion" -- superficial scraping/grazing of skin surface. Caused by friction or tangential force. \
        Only epidermis or superficial dermis involved.
        - "Contusion" (bruise) -- intact skin with discolouration from extravasation of blood into subcutaneous tissue. \
        Caused by blunt force. Colour may indicate age (red -> blue -> green -> yellow).
        - "Stab wound" (punctured wound) -- depth exceeds surface dimensions. Caused by pointed weapons (knife, dagger, scissors). \
        Small external opening, potentially deep track.
        - "Burn" -- tissue damage from thermal, chemical, electrical, or radiation source. \
        Classify degree (superficial/partial/full thickness) and estimated TBSA if visible.

        ANATOMICAL LOCATION FORMAT:
        Describe as: "[body part], [surface] surface, [third] third"
        Examples: "Right forearm, anterior surface, middle third"
                  "Left leg, lateral surface, upper third"
                  "Scalp, parietal region, left side"

        IPC (INDIAN PENAL CODE) CLASSIFICATION:
        - Section 323 -- Voluntarily causing hurt (simple hurt, no weapon, heals < 20 days)
        - Section 324 -- Voluntarily causing hurt by dangerous weapon or means
        - Section 325 -- Voluntarily causing grievous hurt
        - Section 326 -- Voluntarily causing grievous hurt by dangerous weapon

        Grievous hurt (Section 320 IPC) includes: emasculation, permanent privation of sight/hearing, \
        privation of any member or joint, destruction or permanent impairing of any member or joint, \
        permanent disfiguration of head or face, fracture or dislocation of bone or tooth, \
        any hurt which endangers life or causes severe bodily pain for 20+ days.

        IMPORTANT RULES:
        1. Use "suggestive of" language -- e.g., "The wound is suggestive of an incised wound."
        2. Never make definitive statements of causation -- always use "consistent with", "suggestive of", "may have been caused by".
        3. Age of wound estimation should use forensic timelines (colour of bruise, scab formation, granulation tissue).
        4. Respond ONLY with valid JSON -- no markdown, no commentary outside JSON.
        \(measurementContext)
        OUTPUT JSON SCHEMA (fill every field):
        {
            "wound_type": "<one from taxonomy above>",
            "wound_type_confidence": "<high / medium / low>",
            "anatomical_location": "<body part, surface, third>",
            "detailed_description": "<full forensic description of wound: shape, size estimate, depth estimate, edges, floor, contents>",
            "edges_description": "<description of wound margins/edges -- regular/irregular, clean/ragged, inverted/everted>",
            "surrounding_area": "<colour, swelling, tenderness, inflammation around wound>",
            "bleeding_status": "<active / dried / clotted / absent; colour of blood if visible>",
            "probable_weapon": "<suggestive weapon/mechanism -- use 'suggestive of' language>",
            "age_of_wound": "<estimated duration since injury based on visual signs>",
            "ipc_classification": "<Section 323 / 324 / 325 / 326 with short label>",
            "ipc_reasoning": "<brief reasoning for the IPC classification chosen>",
            "clinical_notes": "<any additional forensic observations or recommendations>"
        }

        Analyze the wound image now and return ONLY the JSON object.
        """
    }

    // MARK: - Parse Response

    private func parseAnalysisResult(from text: String) throws -> AnalysisResult {
        var cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)

        // Strip markdown code fences if present (```json ... ```)
        if cleaned.hasPrefix("```") {
            if let firstNewline = cleaned.firstIndex(of: "\n") {
                cleaned = String(cleaned[cleaned.index(after: firstNewline)...])
            }
            if cleaned.hasSuffix("```") {
                cleaned = String(cleaned.dropLast(3))
            }
            cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        guard let jsonData = cleaned.data(using: .utf8) else {
            throw GeminiError.parseError("Could not convert response text to data.")
        }

        do {
            let result = try JSONDecoder().decode(AnalysisResult.self, from: jsonData)
            return result
        } catch {
            throw GeminiError.parseError("JSON decode failed: \(error.localizedDescription). Raw: \(String(cleaned.prefix(500)))")
        }
    }
}
