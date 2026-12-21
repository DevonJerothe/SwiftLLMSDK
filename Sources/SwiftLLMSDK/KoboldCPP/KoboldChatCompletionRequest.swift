import Foundation

/// Request body for KoboldCPP's OpenAI-compatible `/v1/chat/completions` endpoint.
/// KoboldCPP accepts its native sampler parameters on this endpoint, so they are
/// encoded with the same keys used by `/api/v1/generate` (`rep_pen`, `tfs`, ...).
/// Max length and stop sequences use the OpenAI names (`max_tokens`, `stop`)
/// because KoboldCPP derives its own values from those on this endpoint.
public class KoboldChatCompletionRequest: Codable {
    public var model: String
    public var messages: [ChatCompletionMessage]
    public var stream: Bool?
    public var maxTokens: Int?
    public var stop: [String]?

    // Kobold samplers
    public var maxContextLength: Int?
    public var repPen: Double?
    public var repPenRange: Int?
    public var repPenSlope: Double?
    public var temperature: Double?
    public var tfs: Int?
    public var topA: Double?
    public var topK: Double?
    public var topP: Double?
    public var minP: Double?
    public var typical: Int?
    public var trimStop: Bool?
    public var samplerOrder: [Int]?
    public var bannedTokens: [String]?

    // Tool calling
    public var tools: [ToolDefinition]?
    public var toolChoice: ToolChoice?
    public var parallelToolCalls: Bool?

    public init(
        model: String,
        messages: [ChatCompletionMessage],
        stream: Bool? = nil,
        maxTokens: Int? = nil,
        stop: [String]? = nil,
        maxContextLength: Int? = nil,
        repPen: Double? = nil,
        repPenRange: Int? = nil,
        repPenSlope: Double? = nil,
        temperature: Double? = nil,
        tfs: Int? = nil,
        topA: Double? = nil,
        topK: Double? = nil,
        topP: Double? = nil,
        minP: Double? = nil,
        typical: Int? = nil,
        trimStop: Bool? = nil,
        samplerOrder: [Int]? = nil,
        bannedTokens: [String]? = nil,
        tools: [ToolDefinition]? = nil,
        toolChoice: ToolChoice? = nil,
        parallelToolCalls: Bool? = nil
    ) {
        self.model = model
        self.messages = messages
        self.stream = stream
        self.maxTokens = maxTokens
        self.stop = stop
        self.maxContextLength = maxContextLength
        self.repPen = repPen
        self.repPenRange = repPenRange
        self.repPenSlope = repPenSlope
        self.temperature = temperature
        self.tfs = tfs
        self.topA = topA
        self.topK = topK
        self.topP = topP
        self.minP = minP
        self.typical = typical
        self.trimStop = trimStop
        self.samplerOrder = samplerOrder
        self.bannedTokens = bannedTokens
        self.tools = tools
        self.toolChoice = toolChoice
        self.parallelToolCalls = parallelToolCalls
    }
}

extension KoboldChatCompletionRequest {
    public func toJSON() -> String {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let requestData = try! encoder.encode(self)
        return String(data: requestData, encoding: .utf8)!
    }
}
