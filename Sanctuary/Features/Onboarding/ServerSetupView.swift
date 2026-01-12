import SwiftUI

/// Server setup screen for configuring gateway URL
struct ServerSetupView: View {
    let onSuccess: (URL) -> Void

    @State private var urlString: String = ""
    @State private var selectedNetwork: Network = .mainnet
    @State private var isTestingConnection = false
    @State private var connectionError: String?
    @State private var connectionSuccess = false

    @FocusState private var isURLFieldFocused: Bool

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "server.rack")
                        .font(.system(size: 50))
                        .foregroundStyle(.orange)

                    Text("Connect to Server")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("Enter your Sanctuary gateway URL to connect.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 24)

                // URL Input
                VStack(alignment: .leading, spacing: 8) {
                    Text("Gateway URL")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    TextField("your-server:4000", text: $urlString)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        .focused($isURLFieldFocused)
                        .onChange(of: urlString) { _, _ in
                            connectionError = nil
                            connectionSuccess = false
                        }

                    Text("Example: 192.168.1.100:4000 or https://myserver.com:4000")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let error = connectionError {
                        Label(error, systemImage: "exclamationmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    if connectionSuccess {
                        Label("Connection successful!", systemImage: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                    }
                }

                // Network Selection
                VStack(alignment: .leading, spacing: 8) {
                    Text("Network")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    Picker("Network", selection: $selectedNetwork) {
                        ForEach(Network.allCases, id: \.self) { network in
                            Text(network.displayName).tag(network)
                        }
                    }
                    .pickerStyle(.segmented)

                    if selectedNetwork.isTestNetwork {
                        Label("Test network - coins have no real value", systemImage: "info.circle")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }

                Spacer(minLength: 40)

                // Buttons
                VStack(spacing: 12) {
                    // Test Connection Button
                    Button(action: testConnection) {
                        HStack {
                            if isTestingConnection {
                                ProgressView()
                                    .tint(.white)
                            }
                            Text(isTestingConnection ? "Testing..." : "Test Connection")
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(hasValidURL ? Color.accentColor : Color.gray)
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(!hasValidURL || isTestingConnection)

                    // Continue Button (after successful test)
                    if connectionSuccess {
                        Button(action: continueToLogin) {
                            Text("Continue")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.green)
                                .foregroundColor(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    // Skip test option
                    if !connectionSuccess && hasValidURL {
                        Button(action: continueToLogin) {
                            Text("Skip Test & Continue")
                                .font(.subheadline)
                        }
                        .foregroundStyle(.secondary)
                        .padding(.top, 8)
                    }
                }

                // Help text
                Text("You can skip the test if your server requires authentication.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .navigationTitle("Server Setup")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var hasValidURL: Bool {
        parsedURL != nil
    }

    private var parsedURL: URL? {
        var string = urlString
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: ":") // Handle "ip port" format

        guard !string.isEmpty else { return nil }

        // Add https:// if no scheme
        if !string.contains("://") {
            string = "https://\(string)"
        }

        guard let url = URL(string: string),
              let scheme = url.scheme,
              ["http", "https"].contains(scheme.lowercased()),
              url.host != nil else {
            return nil
        }

        return url
    }

    private func testConnection() {
        guard let url = parsedURL else {
            connectionError = "Invalid URL format"
            return
        }

        isTestingConnection = true
        connectionError = nil
        isURLFieldFocused = false

        Task {
            do {
                // Configure API client temporarily
                await APIClient.shared.configure(baseURL: url)

                // Try to fetch Bitcoin status (might not require auth)
                let _: BitcoinStatus = try await APIClient.shared.request(.bitcoinStatus)

                await MainActor.run {
                    connectionSuccess = true
                    isTestingConnection = false
                }
            } catch let error as APIError {
                await MainActor.run {
                    isTestingConnection = false

                    // If we got an auth error, the server IS reachable - that's a success!
                    if case .unauthorized = error {
                        connectionSuccess = true
                    } else if case .forbidden = error {
                        connectionSuccess = true
                    } else {
                        connectionError = error.localizedDescription
                    }
                }
            } catch {
                await MainActor.run {
                    connectionError = "Connection failed: \(error.localizedDescription)"
                    isTestingConnection = false
                }
            }
        }
    }

    private func continueToLogin() {
        guard let url = parsedURL else { return }

        // Save network preference
        SecureStorage.shared.selectedNetwork = selectedNetwork

        // Save gateway URL
        try? KeychainService.shared.saveGatewayURL(url)

        onSuccess(url)
    }
}

#Preview {
    NavigationStack {
        ServerSetupView(onSuccess: { _ in })
    }
}
