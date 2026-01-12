import Foundation

// MARK: - Validation

extension String {
    /// Check if string is a valid email
    var isValidEmail: Bool {
        let emailRegex = #"^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return range(of: emailRegex, options: .regularExpression) != nil
    }

    /// Check if string is a valid URL
    var isValidURL: Bool {
        guard let url = URL(string: self) else { return false }
        return url.scheme != nil && url.host != nil
    }

    /// Check if string is a valid Bitcoin address (basic check)
    var isValidBitcoinAddress: Bool {
        // Basic validation - actual validation should use proper libraries
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)

        // Check for common prefixes
        let validPrefixes = ["1", "3", "bc1", "tb1", "bcrt1"] // mainnet, testnet, regtest

        guard validPrefixes.contains(where: { trimmed.hasPrefix($0) }) else {
            return false
        }

        // Check length
        if trimmed.hasPrefix("bc1") || trimmed.hasPrefix("tb1") {
            // Bech32 addresses
            return trimmed.count >= 42 && trimmed.count <= 62
        } else {
            // Legacy and P2SH addresses
            return trimmed.count >= 25 && trimmed.count <= 35
        }
    }

    /// Check if string contains only digits
    var isNumeric: Bool {
        !isEmpty && allSatisfy { $0.isNumber }
    }

    /// Check if string is a valid passcode (6 digits)
    var isValidPasscode: Bool {
        count == 6 && isNumeric
    }
}

// MARK: - Formatting

extension String {
    /// Truncate string with ellipsis
    func truncated(maxLength: Int, trailing: String = "...") -> String {
        if count <= maxLength {
            return self
        }
        return prefix(maxLength - trailing.count) + trailing
    }

    /// Truncate in the middle (useful for addresses)
    func truncatedMiddle(maxLength: Int) -> String {
        guard count > maxLength else { return self }

        let halfLength = (maxLength - 3) / 2
        let prefix = prefix(halfLength)
        let suffix = suffix(halfLength)
        return "\(prefix)...\(suffix)"
    }

    /// Format as Bitcoin address display (short form)
    var shortBitcoinAddress: String {
        guard count > 12 else { return self }
        return "\(prefix(6))...\(suffix(6))"
    }

    /// Format as transaction ID display (short form)
    var shortTxid: String {
        guard count > 16 else { return self }
        return "\(prefix(8))...\(suffix(8))"
    }
}

// MARK: - Conversion

extension String {
    /// Convert hex string to Data
    var hexData: Data? {
        var data = Data()
        var hex = self

        // Remove 0x prefix if present
        if hex.hasPrefix("0x") {
            hex = String(hex.dropFirst(2))
        }

        // Ensure even number of characters
        if hex.count % 2 != 0 {
            hex = "0" + hex
        }

        var index = hex.startIndex
        while index < hex.endIndex {
            let nextIndex = hex.index(index, offsetBy: 2)
            guard let byte = UInt8(hex[index..<nextIndex], radix: 16) else {
                return nil
            }
            data.append(byte)
            index = nextIndex
        }

        return data
    }
}

// MARK: - Localization

extension String {
    /// Localized string
    var localized: String {
        NSLocalizedString(self, comment: "")
    }

    /// Localized string with arguments
    func localized(_ args: CVarArg...) -> String {
        String(format: localized, arguments: args)
    }
}
