import Foundation
import OSLog

// MARK: - SSL Certificate Delegate

/// Delegate to handle self-signed certificates in development
private final class SSLTrustDelegate: NSObject, URLSessionDelegate, URLSessionTaskDelegate {
    // Session-level challenge handler
    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        handleChallenge(challenge, completionHandler: completionHandler)
    }

    // Task-level challenge handler (needed for async/await)
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        handleChallenge(challenge, completionHandler: completionHandler)
    }

    private func handleChallenge(
        _ challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        // Trust self-signed certificates for development
        // TODO: In production, implement proper certificate pinning
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
           let serverTrust = challenge.protectionSpace.serverTrust {
            let credential = URLCredential(trust: serverTrust)
            completionHandler(.useCredential, credential)
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
}

/// Actor responsible for making API requests to the Sanctuary Gateway
actor APIClient {
    // MARK: - Properties

    private let session: URLSession
    private let sslDelegate = SSLTrustDelegate()
    private var config: APIConfig
    private let logger = Logger(subsystem: "com.sanctuary.wallet", category: "APIClient")

    /// Token provider for authentication
    private var tokenProvider: (() async -> String?)?

    /// Token refresh handler
    private var tokenRefreshHandler: (() async throws -> Void)?

    /// Shared singleton instance
    static let shared = APIClient()

    // MARK: - Initialization

    private init() {
        let sessionConfig = URLSessionConfiguration.default
        sessionConfig.timeoutIntervalForRequest = APIConfig.defaultTimeout
        sessionConfig.timeoutIntervalForResource = APIConfig.uploadTimeout
        sessionConfig.httpAdditionalHeaders = APIConfig.defaultHeaders

        self.session = URLSession(configuration: sessionConfig, delegate: sslDelegate, delegateQueue: nil)
        self.config = APIConfig(baseURL: URL(string: "https://localhost:4000")!)
    }

    // MARK: - Configuration

    /// Configure the API client with a base URL
    func configure(baseURL: URL) {
        self.config = APIConfig(baseURL: baseURL)
    }

    /// Set the token provider for authentication
    func setTokenProvider(_ provider: @escaping () async -> String?) {
        self.tokenProvider = provider
    }

    /// Set the token refresh handler
    func setTokenRefreshHandler(_ handler: @escaping () async throws -> Void) {
        self.tokenRefreshHandler = handler
    }

    // MARK: - Request Methods

    /// Perform a request and decode the response
    func request<T: Decodable>(
        _ endpoint: Endpoint,
        body: (any Encodable)? = nil,
        queryItems: [URLQueryItem]? = nil,
        authToken: String? = nil,
        rawEncoding: Bool = false
    ) async throws -> T {
        let data = try await performRequest(endpoint, body: body, queryItems: queryItems, customAuthToken: authToken, useRawEncoding: rawEncoding)
        return try decodeResponse(data)
    }

    /// Perform a request without expecting a response body
    func request(
        _ endpoint: Endpoint,
        body: (any Encodable)? = nil,
        queryItems: [URLQueryItem]? = nil,
        authToken: String? = nil,
        rawEncoding: Bool = false
    ) async throws {
        _ = try await performRequest(endpoint, body: body, queryItems: queryItems, customAuthToken: authToken, useRawEncoding: rawEncoding)
    }

    // MARK: - Private Methods

    private func performRequest(
        _ endpoint: Endpoint,
        body: (any Encodable)?,
        queryItems: [URLQueryItem]?,
        customAuthToken: String? = nil,
        useRawEncoding: Bool = false,
        retryCount: Int = 0
    ) async throws -> Data {
        var request = try buildRequest(endpoint, body: body, queryItems: queryItems, useRawEncoding: useRawEncoding)

        // Add authorization header
        if let customToken = customAuthToken {
            // Use custom token if provided (e.g., for 2FA verification)
            request.setValue("Bearer \(customToken)", forHTTPHeaderField: "Authorization")
        } else if endpoint.requiresAuth, let token = await tokenProvider?() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        #if DEBUG
        logRequest(request, body: body)
        #endif

        do {
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }

            #if DEBUG
            logResponse(httpResponse, data: data)
            #endif

            // Handle response based on status code
            switch httpResponse.statusCode {
            case 200...299:
                return data

            case 401:
                // Try to refresh token and retry once
                if retryCount == 0 {
                    try await tokenRefreshHandler?()
                    return try await performRequest(endpoint, body: body, queryItems: queryItems, retryCount: retryCount + 1)
                }
                throw APIError.unauthorized

            case 403:
                let error = try? decodeError(from: data)
                throw APIError.forbidden(error?.code, error?.message)

            case 404:
                throw APIError.notFound

            case 429:
                // Rate limited - exponential backoff
                if retryCount < APIConfig.maxRetryAttempts {
                    let delay = min(
                        APIConfig.retryBaseDelay * pow(2.0, Double(retryCount)),
                        APIConfig.retryMaxDelay
                    )
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                    return try await performRequest(endpoint, body: body, queryItems: queryItems, retryCount: retryCount + 1)
                }
                throw APIError.rateLimited

            case 500...599:
                // Server error - retry with backoff
                if retryCount < APIConfig.maxRetryAttempts {
                    let delay = min(
                        APIConfig.retryBaseDelay * pow(2.0, Double(retryCount)),
                        APIConfig.retryMaxDelay
                    )
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                    return try await performRequest(endpoint, body: body, queryItems: queryItems, retryCount: retryCount + 1)
                }
                throw APIError.serverError(httpResponse.statusCode)

            default:
                let error = try? decodeError(from: data)
                throw APIError.httpError(httpResponse.statusCode, error?.message)
            }

        } catch let error as APIError {
            print("[API] APIError: \(error)")
            throw error
        } catch let urlError as URLError {
            print("[API] URLError code: \(urlError.code.rawValue) - \(urlError.localizedDescription)")
            if urlError.code == .networkConnectionLost {
                print("[API] Connection lost - possibly rate limited or server dropped connection")
            } else if urlError.code == .timedOut {
                print("[API] Request timed out")
            } else if urlError.code == .secureConnectionFailed {
                print("[API] SSL/TLS connection failed")
            }
            throw APIError.networkError(urlError)
        } catch {
            print("[API] Network error: \(error)")
            throw APIError.networkError(error)
        }
    }

    private func buildRequest(
        _ endpoint: Endpoint,
        body: (any Encodable)?,
        queryItems: [URLQueryItem]?,
        useRawEncoding: Bool = false
    ) throws -> URLRequest {
        var url = config.url(for: endpoint)

        if let queryItems, !queryItems.isEmpty {
            var components = URLComponents(url: url, resolvingAgainstBaseURL: true)
            components?.queryItems = queryItems
            url = components?.url ?? url
        }

        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue
        request.allHTTPHeaderFields = APIConfig.defaultHeaders

        if let body {
            // Use raw encoding (no snake_case conversion) when needed
            let encoder = useRawEncoding ? JSONEncoder.raw : JSONEncoder.api
            request.httpBody = try encoder.encode(body)
        }

        return request
    }

    private func decodeResponse<T: Decodable>(_ data: Data) throws -> T {
        do {
            return try JSONDecoder.api.decode(T.self, from: data)
        } catch {
            // Log the raw response to help debug
            if let json = String(data: data, encoding: .utf8) {
                logger.error("Failed to decode response. Raw JSON: \(json)")
                print("[API] DECODE ERROR - Raw response: \(json)")
            }
            logger.error("Decode error details: \(error)")
            print("[API] DECODE ERROR - Details: \(error)")
            throw APIError.decodingError(error)
        }
    }

    private func decodeError(from data: Data) -> APIErrorResponse? {
        try? JSONDecoder.api.decode(APIErrorResponse.self, from: data)
    }

    // MARK: - Logging

    #if DEBUG
    private func logRequest(_ request: URLRequest, body: (any Encodable)?) {
        print("[API] → \(request.httpMethod ?? "?") \(request.url?.absoluteString ?? "?")")
        if let body {
            if let data = try? JSONEncoder.api.encode(body),
               let json = String(data: data, encoding: .utf8) {
                print("[API]   Body: \(json)")
            }
        }
    }

    private func logResponse(_ response: HTTPURLResponse, data: Data) {
        print("[API] ← \(response.statusCode) \(response.url?.absoluteString ?? "?")")
        if let json = String(data: data, encoding: .utf8), !json.isEmpty {
            print("[API]   Response: \(String(json.prefix(500)))")
        }
    }
    #endif
}

// MARK: - JSON Coders

extension JSONEncoder {
    static let api: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    /// Raw encoder without snake_case conversion (for APIs that expect camelCase)
    static let raw: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()
}

extension JSONDecoder {
    static let api: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}
