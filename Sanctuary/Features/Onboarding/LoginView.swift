import SwiftUI

/// Login screen for authentication
struct LoginView: View {
    var gatewayURL: URL?
    var onSuccess: (() -> Void)?
    var onRequires2FA: ((String) -> Void)?

    @Environment(AppState.self) private var appState

    @State private var username: String = ""
    @State private var password: String = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showPassword = false

    @FocusState private var focusedField: Field?

    enum Field {
        case username
        case password
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "person.circle.fill")
                        .font(.system(size: 60))
                        .foregroundStyle(.orange)

                    Text("Sign In")
                        .font(.title2)
                        .fontWeight(.bold)

                    if let url = effectiveGatewayURL {
                        Text(url.host ?? url.absoluteString)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.top, 32)

                // Login Form
                VStack(spacing: 16) {
                    // Username
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Username")
                            .font(.subheadline)
                            .fontWeight(.medium)

                        TextField("Enter username", text: $username)
                            .textFieldStyle(.roundedBorder)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .focused($focusedField, equals: .username)
                            .submitLabel(.next)
                            .onSubmit {
                                focusedField = .password
                            }
                    }

                    // Password
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Password")
                            .font(.subheadline)
                            .fontWeight(.medium)

                        HStack {
                            if showPassword {
                                TextField("Enter password", text: $password)
                                    .textFieldStyle(.roundedBorder)
                            } else {
                                SecureField("Enter password", text: $password)
                                    .textFieldStyle(.roundedBorder)
                            }

                            Button(action: { showPassword.toggle() }) {
                                Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .focused($focusedField, equals: .password)
                        .submitLabel(.go)
                        .onSubmit {
                            login()
                        }
                    }

                    // Error message
                    if let error = errorMessage {
                        Label(error, systemImage: "exclamationmark.circle.fill")
                            .font(.subheadline)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                Spacer(minLength: 40)

                // Login Button
                Button(action: login) {
                    HStack {
                        if isLoading {
                            ProgressView()
                                .tint(.white)
                        }
                        Text(isLoading ? "Signing in..." : "Sign In")
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(canLogin ? Color.accentColor : Color.gray)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(!canLogin || isLoading)

                // Register link (optional)
                HStack {
                    Text("Don't have an account?")
                        .foregroundStyle(.secondary)
                    Button("Create Account") {
                        // Registration would be handled here
                    }
                    .foregroundStyle(Color.accentColor)
                }
                .font(.subheadline)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .navigationTitle("Login")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            focusedField = .username
        }
    }

    private var effectiveGatewayURL: URL? {
        gatewayURL ?? KeychainService.shared.getGatewayURL()
    }

    private var canLogin: Bool {
        !username.isEmpty && !password.isEmpty
    }

    private func login() {
        guard canLogin, let url = effectiveGatewayURL else {
            errorMessage = "Invalid configuration"
            return
        }

        isLoading = true
        errorMessage = nil
        focusedField = nil

        Task {
            do {
                let result = try await SessionManager.shared.login(
                    username: username,
                    password: password,
                    gatewayURL: url
                )

                switch result {
                case .success:
                    // Fetch permissions after login
                    await PermissionManager.shared.fetchPermissions()

                    await MainActor.run {
                        isLoading = false
                        onSuccess?()
                    }

                case .requires2FA(let tempToken):
                    await MainActor.run {
                        isLoading = false
                        onRequires2FA?(tempToken)
                    }
                }
            } catch let error as APIError {
                await MainActor.run {
                    // Show detailed error for debugging
                    switch error {
                    case .decodingError(let underlying):
                        errorMessage = "Response format error: \(underlying.localizedDescription)"
                    case .networkError(let underlying):
                        errorMessage = "Network error: \(underlying.localizedDescription)"
                    default:
                        errorMessage = error.localizedDescription
                    }
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Login failed: \(error.localizedDescription)"
                    isLoading = false
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        LoginView(gatewayURL: URL(string: "https://localhost:4000"), onSuccess: {})
            .environment(AppState.shared)
    }
}
