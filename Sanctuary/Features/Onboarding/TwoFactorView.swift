import SwiftUI

/// Two-factor authentication code entry screen
struct TwoFactorView: View {
    let tempToken: String
    let onSuccess: () -> Void
    let onCancel: () -> Void

    @State private var code: String = ""
    @State private var isVerifying = false
    @State private var errorMessage: String?

    @FocusState private var isCodeFieldFocused: Bool

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 60))
                        .foregroundStyle(.orange)

                    Text("Two-Factor Authentication")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("Enter the 6-digit code from your authenticator app.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 32)

                // Code Input
                VStack(alignment: .leading, spacing: 8) {
                    Text("Verification Code")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    TextField("000000", text: $code)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                        .multilineTextAlignment(.center)
                        .font(.title2.monospacedDigit())
                        .focused($isCodeFieldFocused)
                        .onChange(of: code) { oldValue, newValue in
                            // Limit to 6 digits
                            let filtered = newValue.filter { $0.isNumber }
                            if filtered.count <= 6 {
                                code = filtered
                            } else {
                                code = String(filtered.prefix(6))
                            }

                            // Only clear error if user is typing new code (not when we clear it)
                            if !newValue.isEmpty && oldValue.count < newValue.count {
                                errorMessage = nil
                            }

                            // Auto-submit when 6 digits entered
                            if code.count == 6 && !isVerifying {
                                verify()
                            }
                        }

                    if let error = errorMessage {
                        Label(error, systemImage: "exclamationmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                Spacer(minLength: 40)

                // Buttons
                VStack(spacing: 12) {
                    Button(action: verify) {
                        HStack {
                            if isVerifying {
                                ProgressView()
                                    .tint(.white)
                            }
                            Text(isVerifying ? "Verifying..." : "Verify")
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(code.count == 6 ? Color.accentColor : Color.gray)
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(code.count != 6 || isVerifying)

                    Button("Cancel", action: onCancel)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .navigationTitle("Verify Identity")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            isCodeFieldFocused = true
        }
    }

    private func verify() {
        guard code.count == 6 else { return }

        isVerifying = true
        errorMessage = nil
        isCodeFieldFocused = false

        Task {
            do {
                try await SessionManager.shared.verify2FA(tempToken: tempToken, code: code)

                // Fetch permissions after login
                await PermissionManager.shared.fetchPermissions()

                await MainActor.run {
                    isVerifying = false
                    onSuccess()
                }
            } catch let error as APIError {
                await MainActor.run {
                    switch error {
                    case .decodingError(let underlying):
                        errorMessage = "Response error: \(underlying.localizedDescription)"
                    case .networkError(let underlying):
                        errorMessage = "Network error: \(underlying.localizedDescription)"
                    case .httpError(let statusCode, let message):
                        errorMessage = "Error \(statusCode): \(message ?? "Unknown")"
                    default:
                        errorMessage = error.localizedDescription
                    }
                    isVerifying = false
                    // Don't clear code so user can see what they entered
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Verification failed: \(error.localizedDescription)"
                    isVerifying = false
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        TwoFactorView(
            tempToken: "test-token",
            onSuccess: {},
            onCancel: {}
        )
    }
}
