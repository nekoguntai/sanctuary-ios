import Foundation

extension URL {
    /// Check if URL is using HTTPS
    var isSecure: Bool {
        scheme?.lowercased() == "https"
    }

    /// Check if URL is a local/private network address
    var isLocalNetwork: Bool {
        guard let host = host?.lowercased() else { return false }

        // Localhost
        if host == "localhost" || host == "127.0.0.1" || host == "::1" {
            return true
        }

        // Private IP ranges
        if let ipv4Parts = parseIPv4(host) {
            // 10.x.x.x
            if ipv4Parts[0] == 10 {
                return true
            }
            // 172.16.x.x - 172.31.x.x
            if ipv4Parts[0] == 172 && ipv4Parts[1] >= 16 && ipv4Parts[1] <= 31 {
                return true
            }
            // 192.168.x.x
            if ipv4Parts[0] == 192 && ipv4Parts[1] == 168 {
                return true
            }
        }

        // .local domains
        if host.hasSuffix(".local") {
            return true
        }

        return false
    }

    /// Parse IPv4 address
    private func parseIPv4(_ host: String) -> [Int]? {
        let parts = host.split(separator: ".").compactMap { Int($0) }
        return parts.count == 4 ? parts : nil
    }

    /// Create URL with query parameters
    func appendingQueryItems(_ items: [String: String]) -> URL {
        guard var components = URLComponents(url: self, resolvingAgainstBaseURL: true) else {
            return self
        }

        var queryItems = components.queryItems ?? []
        for (key, value) in items {
            queryItems.append(URLQueryItem(name: key, value: value))
        }
        components.queryItems = queryItems

        return components.url ?? self
    }

    /// Validate as gateway URL
    var isValidGatewayURL: Bool {
        guard let scheme = scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              host != nil else {
            return false
        }
        return true
    }

    /// Normalize gateway URL (ensure trailing slash removed)
    var normalizedGatewayURL: URL {
        var urlString = absoluteString
        while urlString.hasSuffix("/") {
            urlString.removeLast()
        }
        return URL(string: urlString) ?? self
    }
}

// MARK: - URL Construction

extension URL {
    /// Create a gateway URL from string with validation
    static func gateway(from string: String) -> URL? {
        var urlString = string.trimmingCharacters(in: .whitespacesAndNewlines)

        // Add https if no scheme
        if !urlString.contains("://") {
            urlString = "https://\(urlString)"
        }

        guard let url = URL(string: urlString),
              url.isValidGatewayURL else {
            return nil
        }

        return url.normalizedGatewayURL
    }
}
