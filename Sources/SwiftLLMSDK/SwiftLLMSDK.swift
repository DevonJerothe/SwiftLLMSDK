import Foundation

enum StreamWireFormat: Sendable {
    case chatCompletions
    case koboldText
}

public protocol LanguageModelService {
    // associatedtype ResponseType: ModelResponse

    var urlSession: URLSession { get }
    var baseURL: String { get }
    var timeoutInterval: TimeInterval { get }
    var apiKey: String? { get }
}

extension LanguageModelService {

    func sendStreamedRequest(
        provider: LLMProvider,
        path: String,
        method: String,
        requestBody: Data? = nil,
        wireFormat: StreamWireFormat? = nil
    ) -> AsyncStream<Result<ModelResponse, APIError>> {

        let (stream, continuation) = AsyncStream<Result<ModelResponse, APIError>>.makeStream()

        guard let baseURL = URL(string: baseURL + path) else {
            continuation.yield(.failure(.invalidURL))
            continuation.finish()
            return stream
        }

        let session = urlSession
        let timeout = timeoutInterval
        let authorizationKey = apiKey
        let body = requestBody
        let requestMethod = method
        let requestURL = baseURL

        let streamTask = Task(priority: .medium) {
            do {
                var request = URLRequest(url: requestURL, timeoutInterval: timeout)
                request.httpMethod = requestMethod
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.setValue("JAX AI", forHTTPHeaderField: "X-Title")
                request.setValue("https://jax-ai-com.l.ink/", forHTTPHeaderField: "HTTP-Referer")

                if let authorizationKey {
                    request.setValue("Bearer \(authorizationKey)", forHTTPHeaderField: "Authorization")
                }

                if let body {
                    request.httpBody = body
                }

                let (bytes, response) = try await session.bytes(for: request)
                guard let httpResponse = response as? HTTPURLResponse else {
                    continuation.yield(.failure(.invalidResponse))
                    continuation.finish()
                    return
                }
                if !(200...299).contains(httpResponse.statusCode) {
                    var responseBody = ""
                    for try await line in bytes.lines {
                        responseBody += line
                        responseBody += "\n"
                    }
                    let error = LLMErrorParser.parseHTTPError(
                        provider: provider,
                        statusCode: httpResponse.statusCode,
                        data: Data(responseBody.utf8)
                    )
                    continuation.yield(.failure(.llmError(error)))
                    continuation.finish()
                    return
                }

                var accumulatedText = ""
                var accumulatedReasoning = ""
                var accumulatedToolCalls: [Int: ToolCallAccumulator] = [:]
                var latestFinishReason: String?
                // Tracks whether we are currently in the "thinking" phase. Toggles
                // to true on the first reasoning delta, and back to false as soon
                // as response content deltas begin arriving.
                var isThinking = false
                var currentEventName: String?
                var didFinish = false

                for try await line in bytes.lines {
                    if line.isEmpty {
                        currentEventName = nil
                        continue
                    }
                    if line.hasPrefix("event:") {
                        currentEventName = String(line.dropFirst(6)).trimmingCharacters(in: .whitespaces)
                        continue
                    }
                    guard line.hasPrefix("data:") else { continue }
                    let payload = String(line.dropFirst(5)).trimmingCharacters(in: .whitespaces)

                    // Chat-completion SSE streams indicate completion with [DONE].
                    if payload == "[DONE]" {
                        let toolCalls = accumulatedToolCalls
                            .sorted { $0.key < $1.key }
                            .map(\.value.toolCall)
                        let final = ModelResponse(
                            role: "assistant", text: accumulatedText,
                            reasoning: accumulatedReasoning,
                            toolCalls: toolCalls.isEmpty ? nil : toolCalls,
                            finishReason: latestFinishReason,
                            responseTokens: nil, promptTokens: nil,
                            streaming: false, isThinking: false,
                            rawResponse: ChatCompletionResponse())
                        continuation.yield(.success(final))
                        continuation.finish()
                        didFinish = true
                        break
                    }

                    if let error = LLMErrorParser.parseStreamEventError(
                        provider: provider,
                        payload: payload,
                        isErrorEvent: currentEventName == "error"
                    ) {
                        let final = ModelResponse(
                            role: "assistant",
                            text: accumulatedText,
                            reasoning: accumulatedReasoning,
                            toolCalls: accumulatedToolCalls.isEmpty ? nil : accumulatedToolCalls
                                .sorted { $0.key < $1.key }
                                .map(\.value.toolCall),
                            finishReason: latestFinishReason,
                            streaming: false,
                            isThinking: false,
                            disconnect: true,
                            error: error
                        )
                        continuation.yield(.success(final))
                        continuation.finish()
                        didFinish = true
                        break
                    }

                    if let jsonData = payload.data(using: .utf8) {
                        // Handle the different response types based on the model type
                        let decoder = JSONDecoder()
                        do {
                            let usesChatCompletions = wireFormat == .chatCompletions
                                || (wireFormat == nil
                                    && (provider == .openRouter || provider == .openAICompatible))

                            if usesChatCompletions {
                                let chunk = try decoder.decode(
                                    ChatCompletionStreamChunk.self, from: jsonData)
                                let choice = chunk.choices?.first
                                let delta = choice?.delta
                                let deltaText = delta?.content ?? ""
                                let deltaReasoning = delta?.reasoningText ?? ""
                                let deltaToolCalls = delta?.toolCalls ?? []
                                latestFinishReason = choice?.finishReason ?? latestFinishReason

                                for toolCallDelta in deltaToolCalls {
                                    var accumulator = accumulatedToolCalls[toolCallDelta.index]
                                        ?? ToolCallAccumulator()
                                    accumulator.append(toolCallDelta)
                                    accumulatedToolCalls[toolCallDelta.index] = accumulator
                                }

                                if !deltaReasoning.isEmpty {
                                    accumulatedReasoning += deltaReasoning
                                    isThinking = true
                                }
                                if !deltaText.isEmpty {
                                    accumulatedText += deltaText
                                    // Once content starts streaming, reasoning is done.
                                    isThinking = false
                                }

                                if !deltaText.isEmpty || !deltaReasoning.isEmpty || !deltaToolCalls.isEmpty {
                                    let toolCalls = accumulatedToolCalls
                                        .sorted { $0.key < $1.key }
                                        .map(\.value.toolCall)
                                    let partial = ModelResponse(
                                        role: delta?.role ?? "assistant",
                                        text: accumulatedText,
                                        deltaText: deltaText.isEmpty ? nil : deltaText,
                                        reasoning: accumulatedReasoning,
                                        deltaReasoning: deltaReasoning.isEmpty ? nil : deltaReasoning,
                                        toolCalls: toolCalls.isEmpty ? nil : toolCalls,
                                        deltaToolCalls: deltaToolCalls.isEmpty ? nil : deltaToolCalls,
                                        finishReason: latestFinishReason,
                                        responseTokens: nil,
                                        promptTokens: nil,
                                        streaming: true,
                                        isThinking: isThinking,
                                        rawResponse: chunk
                                    )
                                    continuation.yield(.success(partial))
                                }
                            } else if provider == .kobold || wireFormat == .koboldText {
                                let chunk: KoboldStreamChunk = try decoder.decode(
                                    KoboldStreamChunk.self, from: jsonData)
                                let deltaText = chunk.token ?? ""

                                // Check if the response is done
                                if chunk.finishReason == "stop" || chunk.finishReason == "length" {
                                    accumulatedText += deltaText
                                    let final = ModelResponse(
                                        role: "assistant", text: accumulatedText, deltaText: deltaText,
                                        responseTokens: nil, promptTokens: nil, streaming: false,
                                        rawResponse: ChatCompletionResponse())
                                    continuation.yield(.success(final))
                                    continuation.finish()
                                    didFinish = true
                                    break
                                }

                                if !deltaText.isEmpty {
                                    accumulatedText += deltaText
                                    let partial = ModelResponse(
                                        role: "assistant", text: accumulatedText, deltaText: deltaText,
                                        responseTokens: nil, promptTokens: nil, streaming: true,
                                        rawResponse: chunk)
                                    continuation.yield(.success(partial))
                                }
                            }
                        } catch {
                            let llmError = LLMErrorParser.decodingError(
                                provider: provider,
                                rawEvent: payload
                            )
                            let final = ModelResponse(
                                role: "assistant",
                                text: accumulatedText,
                                reasoning: accumulatedReasoning,
                                toolCalls: accumulatedToolCalls.isEmpty ? nil : accumulatedToolCalls
                                    .sorted { $0.key < $1.key }
                                    .map(\.value.toolCall),
                                finishReason: latestFinishReason,
                                streaming: false,
                                isThinking: false,
                                disconnect: true,
                                error: llmError
                            )
                            continuation.yield(.success(final))
                            continuation.finish()
                            didFinish = true
                            break
                        }
                    }
                }
                if !didFinish {
                    continuation.finish()
                }
            } catch {
                // Cancellation (consumer stopped listening or the task was cancelled)
                // is surfaced through `LLMErrorParser.transportError` as a
                // `.cancellation` / `.cancelled` error so callers can tell it apart
                // from real failures.
                let llmError = Task.isCancelled
                    ? LLMErrorParser.transportError(provider: provider, error: CancellationError())
                    : LLMErrorParser.transportError(provider: provider, error: error)
                continuation.yield(.failure(.llmError(llmError)))
                continuation.finish()
            }
        }

        // Cancel the underlying network request when the consumer stops iterating
        // (e.g. the consuming task is cancelled or the stream is deallocated).
        continuation.onTermination = { termination in
            if case .cancelled = termination {
                streamTask.cancel()
            }
        }

        return stream
    }

    /// Sends a request and only validates the HTTP status code, ignoring the body.
    func sendRequestIgnoringBody(
        provider: LLMProvider,
        path: String,
        method: String,
        requestBody: Data? = nil
    ) async -> Result<Void, APIError> {
        guard let url = URL(string: baseURL + path) else {
            return .failure(.invalidURL)
        }

        var request = URLRequest(url: url, timeoutInterval: timeoutInterval)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let apiKey {
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = requestBody

        do {
            let (data, response) = try await urlSession.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(.invalidResponse)
            }
            guard (200...299).contains(httpResponse.statusCode) else {
                return .failure(.llmError(LLMErrorParser.parseHTTPError(
                    provider: provider,
                    statusCode: httpResponse.statusCode,
                    data: data
                )))
            }
            return .success(())
        } catch {
            return .failure(.llmError(LLMErrorParser.transportError(provider: provider, error: error)))
        }
    }

    func sendRequest<T: Decodable>(
        for: T.Type,
        path: String,
        method: String,
        requestBody: Data? = nil
    ) async -> Result<T, APIError> {
        await sendRequest(
            for: T.self,
            provider: .unknown,
            path: path,
            method: method,
            requestBody: requestBody
        )
    }

    func sendRequest<T: Decodable>(
        for: T.Type,
        provider: LLMProvider,
        path: String,
        method: String,
        requestBody: Data? = nil
    ) async -> Result<T, APIError> {
        guard let baseURL = URL(string: baseURL + path) else {
            return .failure(.invalidURL)
        }

        do {
            // Create the request
            var request = URLRequest(url: baseURL, timeoutInterval: timeoutInterval)
            request.httpMethod = method
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("JAX AI", forHTTPHeaderField: "X-Title")
            request.setValue("https://jax-ai-com.l.ink/", forHTTPHeaderField: "HTTP-Referer")

            // Set the API key if available
            if let apiKey {
                request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
            }

            // Set the request body if provided
            if let requestBody {
                request.httpBody = requestBody
            }

            // Send the request
            let (data, response) = try await urlSession.data(for: request)

            // Check response status
            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(.invalidResponse)
            }

            // Check for successful status code (200-299)
            if !(200...299).contains(httpResponse.statusCode) {
                let error = LLMErrorParser.parseHTTPError(
                    provider: provider,
                    statusCode: httpResponse.statusCode,
                    data: data
                )
                return .failure(.llmError(error))
            }

            // Decode the response
            let decoder = JSONDecoder()
            // TODO: Make sure all models are manually using coding keys
            // decoder.keyDecodingStrategy = .convertFromSnakeCase

            do {
                let decodedResponse = try decoder.decode(T.self, from: data)
                return .success(decodedResponse)
            } catch {
                let rawBody = LLMErrorParser.boundedString(from: data)
                return .failure(.llmError(LLMErrorParser.decodingError(provider: provider, rawBody: rawBody)))
            }
        } catch {
            return .failure(.llmError(LLMErrorParser.transportError(provider: provider, error: error)))
        }
    }

    func getInt(endpoint: String) async -> Result<Int, APIError> {
        await getInt(endpoint: endpoint, provider: .unknown)
    }

    func getInt(endpoint: String, provider: LLMProvider) async -> Result<Int, APIError> {
        guard let baseURL = URL(string: baseURL + endpoint) else {
            return .failure(.invalidURL)
        }

        do {
            var request = URLRequest(url: baseURL, timeoutInterval: timeoutInterval)
            request.httpMethod = "GET"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")

            let (data, response) = try await urlSession.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(.invalidResponse)
            }

            if !(200...299).contains(httpResponse.statusCode) {
                let error = LLMErrorParser.parseHTTPError(
                    provider: provider,
                    statusCode: httpResponse.statusCode,
                    data: data
                )
                return .failure(.llmError(error))
            }

            do {
                let decoder = JSONDecoder()
                let intResponse = try decoder.decode(IntResponse.self, from: data)
                return .success(intResponse.value)
            } catch {
                let rawBody = LLMErrorParser.boundedString(from: data)
                return .failure(.llmError(LLMErrorParser.decodingError(provider: provider, rawBody: rawBody)))
            }

        } catch {
            return .failure(.llmError(LLMErrorParser.transportError(provider: provider, error: error)))
        }
    }

    func getString(endpoint: String) async -> Result<String, APIError> {
        await getString(endpoint: endpoint, provider: .unknown)
    }

    func getString(endpoint: String, provider: LLMProvider) async -> Result<String, APIError> {
        guard let baseURL = URL(string: baseURL + endpoint) else {
            return .failure(.invalidURL)
        }

        do {
            var request = URLRequest(url: baseURL, timeoutInterval: timeoutInterval)
            request.httpMethod = "GET"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")

            let (data, response) = try await urlSession.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(.invalidResponse)
            }

            if !(200...299).contains(httpResponse.statusCode) {
                let error = LLMErrorParser.parseHTTPError(
                    provider: provider,
                    statusCode: httpResponse.statusCode,
                    data: data
                )
                return .failure(.llmError(error))
            }

            do {
                let decoder = JSONDecoder()
                let stringResponse = try decoder.decode(StringResponse.self, from: data)
                return .success(stringResponse.result)
            } catch {
                let rawBody = LLMErrorParser.boundedString(from: data)
                return .failure(.llmError(LLMErrorParser.decodingError(provider: provider, rawBody: rawBody)))
            }
        } catch {
            return .failure(.llmError(LLMErrorParser.transportError(provider: provider, error: error)))
        }
    }
}
