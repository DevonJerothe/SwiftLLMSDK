//
//  APIManager.swift
//  SwiftLLMSDK
//
//  Copyright (c) 2025 Devon Jerothe
//  Licensed under MIT License
//

import Foundation

/// manager class to handle API calls to different services.
/// Kobold has to be "unique" and have a completely different API so we cant return OpenAI compliant responses....
public class APIManager<T: LanguageModelService> {
    private let api: T

    public init(forService api: T) {
        self.api = api
    }
}

// MARK: - OpenRouter Functions
extension APIManager where T: OpenRouterBase {
    public func checkConnection() async -> Result<ConnectionCheckResult, APIError> {
        guard let api = api as? OpenRouterAPI else {
            return .failure(.invalidService)
        }

        return await api.checkConnection()
    }

    public func connect() async -> Result<String, APIError> {
        guard let api = api as? OpenRouterAPI else {
            return .failure(.invalidService)
        }

        let result = await api.checkConnection()
        switch result {
        case .success(let check):
            return .success(check.model ?? api.selectedModel ?? check.message)
        case .failure(let error):
            return .failure(error)
        }
    }

    public func sendMessage(builder: OpenRouterRequestBuilder) async -> Result<
        ModelResponse, APIError
    > {
        guard let api = api as? OpenRouterAPI else {
            return .failure(.invalidService)
        }
        return await api.sendMessage(builder: builder)
    }

    public func streamMessage(builder: OpenRouterRequestBuilder) -> AsyncStream<
        Result<ModelResponse, APIError>
    > {
        guard let api = api as? OpenRouterAPI else {
            return AsyncStream { continuation in
                continuation.yield(.failure(.invalidService))
                continuation.finish()
            }
        }
        return api.streamMessage(builder: builder)
    }

    public func streamMessage(
        builder: OpenRouterRequestBuilder,
        timeoutInterval: TimeInterval
    ) -> AsyncStream<Result<ModelResponse, APIError>> {
        guard var api = api as? OpenRouterAPI else {
            return AsyncStream { continuation in
                continuation.yield(.failure(.invalidService))
                continuation.finish()
            }
        }
        api.timeoutInterval = timeoutInterval
        return api.streamMessage(builder: builder)
    }

    public func getAvailableModels() async -> Result<[OpenRouterModel], APIError> {
        guard let api = api as? OpenRouterAPI else {
            return .failure(.invalidService)
        }

        return await api.getAvailableModels()
    }
}

// MARK: - OpenAI-Compatible Functions
extension APIManager where T: OpenAPIBase {
    public func checkConnection() async -> Result<ConnectionCheckResult, APIError> {
        guard let api = api as? OpenAPI else {
            return .failure(.invalidService)
        }

        return await api.checkConnection()
    }

    public func connect() async -> Result<String, APIError> {
        guard let api = api as? OpenAPI else {
            return .failure(.invalidService)
        }

        let result = await api.checkConnection()
        switch result {
        case .success(let check):
            return .success(check.model ?? api.selectedModel ?? check.message)
        case .failure(let error):
            return .failure(error)
        }
    }

    public func sendMessage(builder: ChatCompletionRequestBuilder) async -> Result<
        ModelResponse, APIError
    > {
        guard let api = api as? OpenAPI else {
            return .failure(.invalidService)
        }

        return await api.sendMessage(builder: builder)
    }

    public func streamMessage(builder: ChatCompletionRequestBuilder) -> AsyncStream<
        Result<ModelResponse, APIError>
    > {
        guard let api = api as? OpenAPI else {
            return AsyncStream { continuation in
                continuation.yield(.failure(.invalidService))
                continuation.finish()
            }
        }

        return api.streamMessage(builder: builder)
    }

    public func streamMessage(
        builder: ChatCompletionRequestBuilder,
        timeoutInterval: TimeInterval
    ) -> AsyncStream<Result<ModelResponse, APIError>> {
        guard var api = api as? OpenAPI else {
            return AsyncStream { continuation in
                continuation.yield(.failure(.invalidService))
                continuation.finish()
            }
        }
        api.timeoutInterval = timeoutInterval
        return api.streamMessage(builder: builder)
    }

    public func getAvailableModels() async -> Result<[OpenAIModel], APIError> {
        guard let api = api as? OpenAPI else {
            return .failure(.invalidService)
        }

        return await api.getModels()
    }
}

// MARK: - Kobold Functions
extension APIManager where T: KoboldAPIBase {
    public func checkConnection() async -> Result<ConnectionCheckResult, APIError> {
        guard let api = api as? KoboldAPI else {
            return .failure(.invalidService)
        }

        return await api.checkConnection()
    }

    public func connect() async -> Result<String, APIError> {
        guard let api = api as? KoboldAPI else {
            return .failure(.invalidService)
        }

        let result = await api.checkConnection()
        switch result {
        case .success(let check):
            return .success(check.model ?? check.message)
        case .failure(let error):
            return .failure(error)
        }
    }

    /// Stops the generation currently running on the KoboldCPP server.
    public func abortGeneration() async -> Result<Void, APIError> {
        guard let api = api as? KoboldAPI else {
            return .failure(.invalidService)
        }

        return await api.abortGeneration()
    }

    public func countTokens(text: String) async -> Result<Int, APIError> {
        guard let api = api as? KoboldAPI else {
            return .failure(.invalidService)
        }

        return await api.countTokens(text: text)
    }

    public func getMaxContextLength() async -> Result<Int, APIError> {
        guard let api = api as? KoboldAPI else {
            return .failure(.invalidService)
        }

        return await api.getMaxContextLength()
    }

    public func streamMessage(builder: KoboldRequestBuilder) -> AsyncStream<
        Result<ModelResponse, APIError>
    > {
        guard let api = api as? KoboldAPI else {
            return AsyncStream { continuation in
                continuation.yield(.failure(.invalidService))
                continuation.finish()
            }
        }
        return api.streamMessage(builder: builder)
    }

    public func streamMessage(builder: ChatCompletionRequestBuilder) -> AsyncStream<
        Result<ModelResponse, APIError>
    > {
        guard let api = api as? KoboldAPI else {
            return AsyncStream { continuation in
                continuation.yield(.failure(.invalidService))
                continuation.finish()
            }
        }
        return api.streamMessage(builder: builder)
    }

    public func streamMessage(
        builder: ChatCompletionRequestBuilder,
        timeoutInterval: TimeInterval
    ) -> AsyncStream<Result<ModelResponse, APIError>> {
        guard var api = api as? KoboldAPI else {
            return AsyncStream { continuation in
                continuation.yield(.failure(.invalidService))
                continuation.finish()
            }
        }
        api.timeoutInterval = timeoutInterval
        return api.streamMessage(builder: builder)
    }

    public func sendMessage(builder: KoboldRequestBuilder) async -> Result<ModelResponse, APIError>
    {
        guard let api = api as? KoboldAPI else {
            return .failure(.invalidService)
        }
        return await api.sendMessage(builder: builder)
    }

    public func sendMessage(builder: ChatCompletionRequestBuilder) async -> Result<ModelResponse, APIError> {
        guard let api = api as? KoboldAPI else {
            return .failure(.invalidService)
        }
        return await api.sendMessage(builder: builder)
    }

    public func sendMessage(builder: KoboldChatRequestBuilder) async -> Result<ModelResponse, APIError> {
        guard let api = api as? KoboldAPI else {
            return .failure(.invalidService)
        }
        return await api.sendMessage(builder: builder)
    }

    public func streamMessage(builder: KoboldChatRequestBuilder) -> AsyncStream<
        Result<ModelResponse, APIError>
    > {
        guard let api = api as? KoboldAPI else {
            return AsyncStream { continuation in
                continuation.yield(.failure(.invalidService))
                continuation.finish()
            }
        }
        return api.streamMessage(builder: builder)
    }

    public func streamMessage(
        builder: KoboldChatRequestBuilder,
        timeoutInterval: TimeInterval
    ) -> AsyncStream<Result<ModelResponse, APIError>> {
        guard var api = api as? KoboldAPI else {
            return AsyncStream { continuation in
                continuation.yield(.failure(.invalidService))
                continuation.finish()
            }
        }
        api.timeoutInterval = timeoutInterval
        return api.streamMessage(builder: builder)
    }
}

public protocol ResponseModel {
    var role: String? { get }
    var text: String? { get }
    var responseTokens: Int? { get }
    var promptTokens: Int? { get }
}

public struct ModelResponse: ResponseModel, @unchecked Sendable {
    public var role: String?
    public var text: String?
    public var deltaText: String?
    public var reasoning: String?
    public var deltaReasoning: String?
    /// Accumulated tool calls. During streaming these are snapshots assembled
    /// by tool-call index; execute them only once `streaming == false`.
    public var toolCalls: [ToolCall]?
    /// Raw tool-call fragments received in the current streaming event.
    public var deltaToolCalls: [ToolCallDelta]?
    public var finishReason: String?
    public var responseTokens: Int?
    public var promptTokens: Int?
    public var streaming: Bool?
    /// True while the model is still emitting reasoning ("thinking") deltas and
    /// has not yet begun streaming response content. Toggles to false once the
    /// first content delta arrives (or when the stream finishes). Applies to
    /// OpenRouter, OpenAI-compatible APIs, and KoboldCPP chat completions.
    public var isThinking: Bool = false
    public var disconnect: Bool = false
    public var rawResponse: Codable?
    public var error: LLMError?

    public init<T: Codable>(
        role: String? = "assistant",
        text: String? = nil,
        deltaText: String? = nil,
        reasoning: String? = nil,
        deltaReasoning: String? = nil,
        toolCalls: [ToolCall]? = nil,
        deltaToolCalls: [ToolCallDelta]? = nil,
        finishReason: String? = nil,
        responseTokens: Int? = nil,
        promptTokens: Int? = nil,
        streaming: Bool? = false,
        isThinking: Bool = false,
        disconnect: Bool = false,
        error: LLMError? = nil,
        rawResponse: T
    ) {
        self.role = role
        self.text = text
        self.deltaText = deltaText
        self.reasoning = reasoning
        self.deltaReasoning = deltaReasoning
        self.toolCalls = toolCalls
        self.deltaToolCalls = deltaToolCalls
        self.finishReason = finishReason
        self.responseTokens = responseTokens
        self.promptTokens = promptTokens
        self.streaming = streaming
        self.isThinking = isThinking
        self.disconnect = disconnect
        self.error = error
        self.rawResponse = rawResponse
    }

    // Init for non generic responses.. pretty much errors
    public init(
        role: String? = "assistant",
        text: String? = nil,
        deltaText: String? = nil,
        reasoning: String? = nil,
        deltaReasoning: String? = nil,
        toolCalls: [ToolCall]? = nil,
        deltaToolCalls: [ToolCallDelta]? = nil,
        finishReason: String? = nil,
        responseTokens: Int? = nil,
        promptTokens: Int? = nil,
        streaming: Bool? = false,
        isThinking: Bool = false,
        disconnect: Bool = false,
        error: LLMError? = nil
    ) {
        self.role = role
        self.text = text
        self.deltaText = deltaText
        self.reasoning = reasoning
        self.deltaReasoning = deltaReasoning
        self.toolCalls = toolCalls
        self.deltaToolCalls = deltaToolCalls
        self.finishReason = finishReason
        self.responseTokens = responseTokens
        self.promptTokens = promptTokens
        self.streaming = streaming
        self.isThinking = isThinking
        self.disconnect = disconnect
        self.error = error
        self.rawResponse = nil
    }

    /// Attempts to cast the rawResponse back to its original type
    /// - Returns: The original response type if casting succeeds, nil otherwise
    public func getRawResponse<T: Codable>() -> T? {
        return rawResponse as? T
    }
}
