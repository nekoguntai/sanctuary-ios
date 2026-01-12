import Foundation
import OSLog

/// Manages user session, authentication state, and token lifecycle
@MainActor
final class SessionManager: ObservableObject {
    /// Shared instance
    static let shared = SessionManager()

    // MARK: - Published State

    @Published private(set) var isAuthenticated = false
    @Published private(set) var currentUser: User?
    @Published private(set) var isRefreshingToken = false

    // MARK: - Private Properties

    private let keychain = KeychainService.shared
    private let storage = SecureStorage.shared
    private let logger = Logger(subsystem: "com.sanctuary.wallet", category: "SessionManager")

    /// Token expiry buffer (refresh 5 minutes before expiry)
    private let tokenExpiryBuffer: TimeInterval = 300

    /// Current access token expiry time
    private var tokenExpiryTime: Date?

    /// Token refresh task
    private var refreshTask: Task<Void, Error>?

    // MARK: - Initialization

    private init() {
        // Check for existing session
        if let _ = keychain.getAccessToken() {
            isAuthenticated = true
            setupTokenProvider()
        }
    }

    // MARK: - Login

    /// Login result
    enum LoginResult {
        case success
        case requires2FA(tempToken: String)
    }

    /// Login with username and password
    func login(username: String, password: String, gatewayURL: URL) async throws -> LoginResult {
        logger.info("Attempting login for user: \(username)")
        print("[Login] Starting login for user: \(username) to gateway: \(gatewayURL)")

        // Configure API client
        await APIClient.shared.configure(baseURL: gatewayURL)

        // Make login request
        let request = LoginRequest(username: username, password: password)
        print("[Login] Sending login request...")
        let response: LoginResponse
        do {
            response = try await APIClient.shared.request(.login, body: request)
            print("[Login] Got response - requires2FA: \(response.requiresTwoFactor), hasAccessToken: \(response.accessToken != nil)")
        } catch {
            print("[Login] Request failed: \(error)")
            throw error
        }

        // Check if 2FA is required
        if response.requiresTwoFactor, let tempToken = response.tempToken {
            logger.info("2FA required for user: \(username)")
            // Store gateway URL for later
            try keychain.saveGatewayURL(gatewayURL)
            return .requires2FA(tempToken: tempToken)
        }

        // Direct login success
        guard let accessToken = response.accessToken,
              let refreshToken = response.refreshToken,
              let expiresIn = response.expiresIn,
              let user = response.user else {
            throw SessionError.loginFailed("Invalid response from server")
        }

        try completeLogin(
            accessToken: accessToken,
            refreshToken: refreshToken,
            expiresIn: expiresIn,
            user: user,
            gatewayURL: gatewayURL
        )

        return .success
    }

    /// Complete 2FA verification
    func verify2FA(tempToken: String, code: String) async throws {
        logger.info("Verifying 2FA code")

        let request = TwoFactorRequest(tempToken: tempToken, code: code)
        // Use rawEncoding to preserve camelCase (server expects tempToken, not temp_token)
        let response: TwoFactorResponse = try await APIClient.shared.request(.verify2FA, body: request, rawEncoding: true)

        // Debug: log what we received
        print("[2FA] Response - token: \(response.token ?? "nil"), refresh: \(response.refreshToken ?? "nil"), expiry: \(response.expiresIn?.description ?? "nil"), user: \(response.user?.username ?? "nil")")

        guard let gatewayURL = keychain.getGatewayURL() else {
            throw SessionError.loginFailed("No gateway URL configured")
        }

        guard let accessToken = response.token,
              let refreshToken = response.refreshToken,
              let expiresIn = response.expiresIn,
              let user = response.user else {
            logger.error("2FA response missing required fields - token: \(response.token != nil), refresh: \(response.refreshToken != nil), expiry: \(response.expiresIn != nil), user: \(response.user != nil)")
            print("[2FA] Missing fields - token: \(response.token != nil), refresh: \(response.refreshToken != nil), expiry: \(response.expiresIn != nil), user: \(response.user != nil)")
            throw SessionError.loginFailed("Invalid 2FA response - missing required fields")
        }

        try completeLogin(
            accessToken: accessToken,
            refreshToken: refreshToken,
            expiresIn: expiresIn,
            user: user,
            gatewayURL: gatewayURL
        )
    }

    /// Complete the login process after successful authentication
    private func completeLogin(
        accessToken: String,
        refreshToken: String,
        expiresIn: Int,
        user: User,
        gatewayURL: URL
    ) throws {
        // Store credentials
        try keychain.saveAccessToken(accessToken)
        try keychain.saveRefreshToken(refreshToken)
        try keychain.saveGatewayURL(gatewayURL)
        try keychain.saveUserId(user.id)

        // Calculate token expiry
        tokenExpiryTime = Date().addingTimeInterval(TimeInterval(expiresIn))

        // Update state
        currentUser = user
        isAuthenticated = true

        // Setup token provider for API client
        setupTokenProvider()

        // Start token refresh timer
        scheduleTokenRefresh(expiresIn: expiresIn)

        logger.info("Login successful for user: \(user.username)")
    }

    // MARK: - Logout

    /// Logout and clear session
    func logout() async {
        logger.info("Logging out")

        // Cancel any pending refresh
        refreshTask?.cancel()
        refreshTask = nil

        // Try to notify server (ignore errors)
        if isAuthenticated {
            try? await APIClient.shared.request(.logout)
        }

        // Clear all sensitive data
        keychain.clearAuthData()
        storage.clearAuthData()

        // Reset state
        isAuthenticated = false
        currentUser = nil
        tokenExpiryTime = nil

        logger.info("Logout complete")
    }

    // MARK: - Token Refresh

    /// Refresh the access token
    func refreshToken() async throws {
        guard !isRefreshingToken else {
            // Wait for existing refresh to complete
            try await refreshTask?.value
            return
        }

        guard let refreshToken = keychain.getRefreshToken() else {
            throw SessionError.noRefreshToken
        }

        isRefreshingToken = true
        defer { isRefreshingToken = false }

        logger.debug("Refreshing access token")

        let request = RefreshRequest(refreshToken: refreshToken)
        let response: RefreshResponse = try await APIClient.shared.request(.refresh, body: request)

        // Store new tokens
        try keychain.saveAccessToken(response.accessToken)
        if let newRefreshToken = response.refreshToken {
            try keychain.saveRefreshToken(newRefreshToken)
        }

        // Update expiry
        tokenExpiryTime = Date().addingTimeInterval(TimeInterval(response.expiresIn))

        // Schedule next refresh
        scheduleTokenRefresh(expiresIn: response.expiresIn)

        logger.debug("Token refreshed successfully")
    }

    // MARK: - Session Restoration

    /// Restore session from stored credentials
    func restoreSession() async throws {
        guard let gatewayURL = keychain.getGatewayURL(),
              let _ = keychain.getAccessToken() else {
            throw SessionError.noStoredSession
        }

        logger.info("Restoring session")

        // Configure API client
        await APIClient.shared.configure(baseURL: gatewayURL)
        setupTokenProvider()

        // Verify session is still valid
        do {
            let user: User = try await APIClient.shared.request(.me)
            currentUser = user
            isAuthenticated = true
            logger.info("Session restored for user: \(user.username)")
        } catch {
            // Session invalid, clear credentials
            logger.warning("Failed to restore session: \(error.localizedDescription)")
            keychain.clearAuthData()
            throw SessionError.sessionExpired
        }
    }

    // MARK: - User Info

    /// Fetch current user info
    func fetchCurrentUser() async throws {
        let user: User = try await APIClient.shared.request(.me)
        currentUser = user
    }

    // MARK: - Private Methods

    private func setupTokenProvider() {
        Task {
            await APIClient.shared.setTokenProvider { [weak self] in
                self?.keychain.getAccessToken()
            }

            await APIClient.shared.setTokenRefreshHandler { [weak self] in
                try await self?.refreshToken()
            }
        }
    }

    private func scheduleTokenRefresh(expiresIn: Int) {
        refreshTask?.cancel()

        let refreshDelay = TimeInterval(expiresIn) - tokenExpiryBuffer

        guard refreshDelay > 0 else {
            // Token expiring too soon, refresh immediately
            refreshTask = Task {
                try await Task.sleep(nanoseconds: 1_000_000_000) // 1 second delay
                try await refreshToken()
            }
            return
        }

        refreshTask = Task {
            try await Task.sleep(nanoseconds: UInt64(refreshDelay * 1_000_000_000))
            try await refreshToken()
        }
    }
}

// MARK: - Session Errors

enum SessionError: LocalizedError {
    case noRefreshToken
    case noStoredSession
    case sessionExpired
    case loginFailed(String)

    var errorDescription: String? {
        switch self {
        case .noRefreshToken:
            return "No refresh token available"
        case .noStoredSession:
            return "No stored session found"
        case .sessionExpired:
            return "Session has expired"
        case .loginFailed(let reason):
            return "Login failed: \(reason)"
        }
    }
}
