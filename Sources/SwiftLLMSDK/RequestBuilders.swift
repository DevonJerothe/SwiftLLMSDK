import Foundation

/// Protocol for provider-specific request builders that can produce an Encodable request model.
public protocol EncodableRequestBuilder {
    associatedtype RequestModel: Encodable
    func build() -> RequestModel
}

// MARK: - OpenRouter
public struct OpenRouterRequestBuilder: EncodableRequestBuilder {
    public typealias RequestModel = ChatCompletionRequest

    // Required
    public var model: String
    public var messages: [RequestBodyMessages]

    // Optional tuning
    public var stop: [String]?
    public var temperature: Double?
    public var topP: Double?
    public var minP: Double?
    public var topA: Double?
    public var topK: Double?
    public var maxTokens: Int?
    public var repetitionPenalty: Double?
    public var frequencyPenalty: Double?
    public var presencePenalty: Double?
    public var stream: Bool? = nil
    public var reasoningEffort: OpenRouterReasoningEffort?
    public var excludeThinking: Bool? 
    public var tools: [ToolDefinition]?
    public var toolChoice: ToolChoice?
    public var parallelToolCalls: Bool?

    // System context
    public var systemPromptTemplate: String?
    public var characterDescription: String?
    public var characterPersonality: String?
    public var characterScenario: String?

    public init(
        model: String,
        messages: [RequestBodyMessages] = [],
        stop: [String]? = nil,
        temperature: Double? = nil,
        topP: Double? = nil,
        minP: Double? = nil,
        topA: Double? = nil,
        topK: Double? = nil,
        maxTokens: Int? = nil,
        repetitionPenalty: Double? = nil,
        frequencyPenalty: Double? = nil,
        presencePenalty: Double? = nil,
        stream: Bool? = nil,
        excludeThinking: Bool? = false,
        reasoningEffort: OpenRouterReasoningEffort? = .medium,
        tools: [ToolDefinition]? = nil,
        toolChoice: ToolChoice? = nil,
        parallelToolCalls: Bool? = nil,
        systemPromptTemplate: String? = nil,
        characterDescription: String? = nil,
        characterPersonality: String? = nil,
        characterScenario: String? = nil
    ) {
        self.model = model
        self.messages = messages
        self.stop = stop
        self.temperature = temperature
        self.topP = topP
        self.minP = minP
        self.topA = topA
        self.topK = topK
        self.maxTokens = maxTokens
        self.repetitionPenalty = repetitionPenalty
        self.frequencyPenalty = frequencyPenalty
        self.presencePenalty = presencePenalty
        self.stream = stream
        self.excludeThinking = excludeThinking
        self.reasoningEffort = reasoningEffort
        self.tools = tools
        self.toolChoice = toolChoice
        self.parallelToolCalls = parallelToolCalls
        self.systemPromptTemplate = systemPromptTemplate
        self.characterDescription = characterDescription
        self.characterPersonality = characterPersonality
        self.characterScenario = characterScenario
    }

    public func build() -> ChatCompletionRequest {
        var systemMessages: [ChatCompletionMessage] = []
        if let systemPromptTemplate {
            systemMessages.append(ChatCompletionMessage(role: "system", content: systemPromptTemplate))
        }
        if let characterDescription {
            systemMessages.append(ChatCompletionMessage(role: "system", content: characterDescription))
        }
        if let characterPersonality {
            systemMessages.append(ChatCompletionMessage(role: "system", content: characterPersonality))
        }
        if let characterScenario {
            systemMessages.append(ChatCompletionMessage(role: "system", content: characterScenario))
        }

        let chatMessages = messages.map(\.chatCompletionMessage)
        let openRouterMessages = systemMessages + chatMessages

        return ChatCompletionRequest(
            model: model,
            messages: openRouterMessages,
            stop: stop,
            temperature: temperature,
            topP: topP,
            minP: minP,
            topA: topA,
            topK: topK,
            maxTokens: maxTokens,
            repetitionPenalty: repetitionPenalty,
            stream: stream,
            presencePenalty: presencePenalty,
            frequencyPenalty: frequencyPenalty,
            excludeReasoning: excludeThinking,
            reasoningEffort: reasoningEffort,
            tools: tools,
            toolChoice: toolChoice,
            parallelToolCalls: parallelToolCalls
        )
    }
}

// MARK: - Kobold
public struct KoboldRequestBuilder: EncodableRequestBuilder {
    public typealias RequestModel = KoboldPromptModel

    // Required
    public var prompt: String

    // Optional
    public var memory: String?
    public var maxContextLength: Int?
    public var maxLength: Int?
    public var temperature: Double?
    public var tfs: Int?
    public var topA: Double?
    public var topK: Double?
    public var topP: Double?
    public var minP: Double?
    public var typical: Int?
    public var repetitionPenalty: Double?
    public var repetitionRange: Int?
    public var repetitionSlope: Double?
    public var stopSequence: [String]?
    public var trimStop: Bool?
    public var samplerOrder: [Int]?
    public var promptTemplate: String?
    public var bannedTokens: [String]?

    public init(
        prompt: String,
        memory: String? = nil,
        maxContextLength: Int? = 4096,
        maxLength: Int? = 240,
        temperature: Double? = 1.15,
        tfs: Int? = 1,
        topA: Double? = 0,
        topK: Double? = 0,
        topP: Double? = 1,
        minP: Double? = 0.035,
        typical: Int? = 1,
        repetitionPenalty: Double? = 1,
        repetitionRange: Int? = 0,
        repetitionSlope: Double? = 0,
        stopSequence: [String]? = ["\nUser:", "\nAssistant:"],
        trimStop: Bool? = true,
        samplerOrder: [Int]? = [6, 0, 1, 3, 4, 2, 5],
        promptTemplate: String? = nil,
        bannedTokens: [String]? = KoboldPromptModel.defaultSlopList
    ) {
        self.prompt = prompt
        self.memory = memory
        self.maxContextLength = maxContextLength
        self.maxLength = maxLength
        self.temperature = temperature
        self.tfs = tfs
        self.topA = topA
        self.topK = topK
        self.topP = topP
        self.minP = minP
        self.typical = typical
        self.repetitionPenalty = repetitionPenalty
        self.repetitionRange = repetitionRange
        self.repetitionSlope = repetitionSlope
        self.stopSequence = stopSequence
        self.trimStop = trimStop
        self.samplerOrder = samplerOrder
        self.promptTemplate = promptTemplate
        self.bannedTokens = bannedTokens
    }

    public func build() -> KoboldPromptModel {
        KoboldPromptModel(
            maxContextLength: maxContextLength,
            maxLength: maxLength,
            prompt: prompt,
            repPen: repetitionPenalty,
            repPenRange: repetitionRange,
            repPenSlope: repetitionSlope,
            temperature: temperature,
            tfs: tfs,
            topA: topA,
            topK: topK,
            topP: topP,
            minP: minP,
            typical: typical,
            memory: memory,
            stopSequence: stopSequence,
            trimStop: trimStop,
            samplerOrder: samplerOrder,
            promptTemplate: promptTemplate,
            bannedTokens: bannedTokens
        )
    }
}

// MARK: - Kobold Chat Completions
/// Builds chat completion requests for KoboldCPP using the same sampler fields
/// and defaults as `KoboldRequestBuilder`, so switching between text and chat
/// completion only changes how the prompt is supplied.
public struct KoboldChatRequestBuilder: EncodableRequestBuilder {
    public typealias RequestModel = KoboldChatCompletionRequest

    // Required
    public var messages: [RequestBodyMessages]

    // Optional
    /// KoboldCPP ignores the model name; it always uses the loaded model.
    public var model: String
    public var memory: String?
    public var maxContextLength: Int?
    public var maxLength: Int?
    public var temperature: Double?
    public var tfs: Int?
    public var topA: Double?
    public var topK: Double?
    public var topP: Double?
    public var minP: Double?
    public var typical: Int?
    public var repetitionPenalty: Double?
    public var repetitionRange: Int?
    public var repetitionSlope: Double?
    public var stopSequence: [String]?
    public var trimStop: Bool?
    public var samplerOrder: [Int]?
    public var promptTemplate: String?
    public var bannedTokens: [String]?
    public var stream: Bool? = nil
    public var tools: [ToolDefinition]?
    public var toolChoice: ToolChoice?
    public var parallelToolCalls: Bool?

    // System context
    public var characterDescription: String?
    public var characterPersonality: String?
    public var characterScenario: String?

    public init(
        messages: [RequestBodyMessages] = [],
        model: String = "koboldcpp",
        memory: String? = nil,
        maxContextLength: Int? = 4096,
        maxLength: Int? = 240,
        temperature: Double? = 1.15,
        tfs: Int? = 1,
        topA: Double? = 0,
        topK: Double? = 0,
        topP: Double? = 1,
        minP: Double? = 0.035,
        typical: Int? = 1,
        repetitionPenalty: Double? = 1,
        repetitionRange: Int? = 0,
        repetitionSlope: Double? = 0,
        stopSequence: [String]? = ["\nUser:", "\nAssistant:"],
        trimStop: Bool? = true,
        samplerOrder: [Int]? = [6, 0, 1, 3, 4, 2, 5],
        promptTemplate: String? = nil,
        bannedTokens: [String]? = KoboldPromptModel.defaultSlopList,
        stream: Bool? = nil,
        tools: [ToolDefinition]? = nil,
        toolChoice: ToolChoice? = nil,
        parallelToolCalls: Bool? = nil,
        characterDescription: String? = nil,
        characterPersonality: String? = nil,
        characterScenario: String? = nil
    ) {
        self.messages = messages
        self.model = model
        self.memory = memory
        self.maxContextLength = maxContextLength
        self.maxLength = maxLength
        self.temperature = temperature
        self.tfs = tfs
        self.topA = topA
        self.topK = topK
        self.topP = topP
        self.minP = minP
        self.typical = typical
        self.repetitionPenalty = repetitionPenalty
        self.repetitionRange = repetitionRange
        self.repetitionSlope = repetitionSlope
        self.stopSequence = stopSequence
        self.trimStop = trimStop
        self.samplerOrder = samplerOrder
        self.promptTemplate = promptTemplate
        self.bannedTokens = bannedTokens
        self.stream = stream
        self.tools = tools
        self.toolChoice = toolChoice
        self.parallelToolCalls = parallelToolCalls
        self.characterDescription = characterDescription
        self.characterPersonality = characterPersonality
        self.characterScenario = characterScenario
    }

    /// Creates a chat request that reuses every sampler setting, memory and
    /// prompt template from a text completion builder. The builder's `prompt`
    /// is replaced by `messages`.
    public init(
        messages: [RequestBodyMessages],
        samplersFrom textBuilder: KoboldRequestBuilder,
        tools: [ToolDefinition]? = nil,
        toolChoice: ToolChoice? = nil,
        parallelToolCalls: Bool? = nil
    ) {
        self.init(
            messages: messages,
            memory: textBuilder.memory,
            maxContextLength: textBuilder.maxContextLength,
            maxLength: textBuilder.maxLength,
            temperature: textBuilder.temperature,
            tfs: textBuilder.tfs,
            topA: textBuilder.topA,
            topK: textBuilder.topK,
            topP: textBuilder.topP,
            minP: textBuilder.minP,
            typical: textBuilder.typical,
            repetitionPenalty: textBuilder.repetitionPenalty,
            repetitionRange: textBuilder.repetitionRange,
            repetitionSlope: textBuilder.repetitionSlope,
            stopSequence: textBuilder.stopSequence,
            trimStop: textBuilder.trimStop,
            samplerOrder: textBuilder.samplerOrder,
            promptTemplate: textBuilder.promptTemplate,
            bannedTokens: textBuilder.bannedTokens,
            tools: tools,
            toolChoice: toolChoice,
            parallelToolCalls: parallelToolCalls
        )
    }

    public func build() -> KoboldChatCompletionRequest {
        // Kobold's text endpoint wraps promptTemplate + memory into the system
        // turn; in chat mode the server applies the chat template, so they
        // become plain system messages instead.
        var systemMessages: [ChatCompletionMessage] = []
        for content in [promptTemplate, memory, characterDescription, characterPersonality, characterScenario] {
            if let content, !content.isEmpty {
                systemMessages.append(ChatCompletionMessage(role: "system", content: content))
            }
        }

        return KoboldChatCompletionRequest(
            model: model,
            messages: systemMessages + messages.map(\.chatCompletionMessage),
            stream: stream,
            maxTokens: maxLength,
            stop: stopSequence,
            maxContextLength: maxContextLength,
            repPen: repetitionPenalty,
            repPenRange: repetitionRange,
            repPenSlope: repetitionSlope,
            temperature: temperature,
            tfs: tfs,
            topA: topA,
            topK: topK,
            topP: topP,
            minP: minP,
            typical: typical,
            trimStop: trimStop,
            samplerOrder: samplerOrder,
            bannedTokens: bannedTokens,
            tools: tools,
            toolChoice: toolChoice,
            parallelToolCalls: parallelToolCalls
        )
    }
}

// MARK: - OpenAI-Compatible Chat Completions
public struct ChatCompletionRequestBuilder: EncodableRequestBuilder {
    public typealias RequestModel = ChatCompletionRequest

    // Required
    public var model: String
    public var messages: [RequestBodyMessages]

    // Optional tuning
    public var stop: [String]?
    public var temperature: Double?
    public var topP: Double?
    public var maxTokens: Int?
    public var frequencyPenalty: Double?
    public var presencePenalty: Double?
    public var stream: Bool? = nil
    public var reasoningEffort: OpenRouterReasoningEffort? 
    public var tools: [ToolDefinition]?
    public var toolChoice: ToolChoice?
    public var parallelToolCalls: Bool?

    // System context
    public var systemPromptTemplate: String?
    public var characterDescription: String?
    public var characterPersonality: String?
    public var characterScenario: String?


    public init(
        model: String,
        messages: [RequestBodyMessages] = [],
        stop: [String]? = nil,
        temperature: Double? = nil,
        topP: Double? = nil,
        maxTokens: Int? = nil,
        frequencyPenalty: Double? = nil,
        presencePenalty: Double? = nil,
        stream: Bool? = nil,
        reasoningEffort: OpenRouterReasoningEffort? = nil,
        tools: [ToolDefinition]? = nil,
        toolChoice: ToolChoice? = nil,
        parallelToolCalls: Bool? = nil,
        systemPromptTemplate: String? = nil,
        characterDescription: String? = nil,
        characterPersonality: String? = nil,
        characterScenario: String? = nil
    ) {
        self.model = model
        self.messages = messages
        self.stop = stop
        self.temperature = temperature
        self.topP = topP
        self.maxTokens = maxTokens
        self.frequencyPenalty = frequencyPenalty
        self.presencePenalty = presencePenalty
        self.stream = stream
        self.reasoningEffort = reasoningEffort
        self.tools = tools
        self.toolChoice = toolChoice
        self.parallelToolCalls = parallelToolCalls
        self.systemPromptTemplate = systemPromptTemplate
        self.characterDescription = characterDescription
        self.characterPersonality = characterPersonality
        self.characterScenario = characterScenario
    }

    public func build() -> ChatCompletionRequest {
        var systemMessages: [ChatCompletionMessage] = []
        if let systemPromptTemplate {
            systemMessages.append(ChatCompletionMessage(role: "system", content: systemPromptTemplate))
        }
        if let characterDescription {
            systemMessages.append(ChatCompletionMessage(role: "system", content: characterDescription))
        }
        if let characterPersonality {
            systemMessages.append(ChatCompletionMessage(role: "system", content: characterPersonality))
        }
        if let characterScenario {
            systemMessages.append(ChatCompletionMessage(role: "system", content: characterScenario))
        }

        let chatMessages = messages.map(\.chatCompletionMessage)
        let chatCompletionMessages = systemMessages + chatMessages

        return ChatCompletionRequest(
            model: model,
            messages: chatCompletionMessages,
            stop: stop,
            temperature: temperature,
            topP: topP,
            maxTokens: maxTokens,
            stream: stream,
            presencePenalty: presencePenalty,
            frequencyPenalty: frequencyPenalty,
            excludeReasoning: nil,
            reasoningEffort: reasoningEffort,
            tools: tools,
            toolChoice: toolChoice,
            parallelToolCalls: parallelToolCalls
        )
    }
}
