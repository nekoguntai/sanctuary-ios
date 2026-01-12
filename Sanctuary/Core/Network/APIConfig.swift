import Foundation

/// Configuration for the Sanctuary Gateway API
struct APIConfig {
    /// The base URL for the gateway server
    var baseURL: URL

    /// API version prefix
    static let apiVersion = "/api/v1"

    /// Default request timeout in seconds
    static let defaultTimeout: TimeInterval = 15

    /// Upload timeout for larger requests
    static let uploadTimeout: TimeInterval = 60

    /// Maximum retry attempts for failed requests
    static let maxRetryAttempts = 3

    /// Base delay for exponential backoff (seconds)
    static let retryBaseDelay: TimeInterval = 1.0

    /// Maximum delay for exponential backoff (seconds)
    static let retryMaxDelay: TimeInterval = 30.0

    /// Rate limit window (requests per minute)
    static let rateLimitWindow = 60

    /// Maximum requests per rate limit window
    static let maxRequestsPerWindow = 60

    /// Environment-specific configurations
    enum Environment {
        case development
        case staging
        case production

        var defaultGatewayURL: URL? {
            switch self {
            case .development:
                return URL(string: "https://localhost:4000")
            case .staging:
                return URL(string: "https://staging.sanctuary.local:4000")
            case .production:
                return nil // Must be configured by user
            }
        }
    }

    /// Current environment
    #if DEBUG
    static let currentEnvironment: Environment = .development
    #else
    static let currentEnvironment: Environment = .production
    #endif

    /// Create a configuration with a gateway URL
    init(baseURL: URL) {
        self.baseURL = baseURL
    }

    /// Create a configuration from a URL string
    init?(urlString: String) {
        guard let url = URL(string: urlString) else {
            return nil
        }
        self.baseURL = url
    }

    /// Build a full URL for an endpoint
    func url(for endpoint: Endpoint) -> URL {
        baseURL
            .appendingPathComponent(Self.apiVersion)
            .appendingPathComponent(endpoint.path)
    }
}

// MARK: - HTTP Headers
extension APIConfig {
    /// Standard headers for all requests
    static var defaultHeaders: [String: String] {
        var headers = [
            "Content-Type": "application/json",
            "Accept": "application/json",
            "X-Platform": "iOS",
            "X-App-Version": appVersion
        ]

        if let deviceId = deviceIdentifier {
            headers["X-Device-Id"] = deviceId
        }

        return headers
    }

    /// App version string
    static var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version).\(build)"
    }

    /// Unique device identifier for push notifications
    private static var deviceIdentifier: String? {
        UserDefaults.standard.string(forKey: "sanctuary.device.identifier")
    }
}
