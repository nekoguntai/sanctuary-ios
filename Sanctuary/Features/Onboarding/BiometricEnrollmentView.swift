import SwiftUI

/// Biometric enrollment screen
struct BiometricEnrollmentView: View {
    let onContinue: () -> Void
    let onSkip: () -> Void

    @State private var isEnrolling = false
    @State private var enrollmentError: String?
    @State private var enrollmentSuccess = false

    private let biometric = BiometricAuth.shared

    /// Display name for biometric type, with fallback for unavailable
    private var biometricDisplayName: String {
        biometric.isBiometricAvailable
            ? biometric.availableBiometricType.displayName
            : "Face ID or Touch ID"
    }

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // Icon
            Image(systemName: biometric.isBiometricAvailable
                  ? biometric.availableBiometricType.iconName
                  : "faceid")
                .font(.system(size: 80))
                .foregroundStyle(biometric.isBiometricAvailable ? .orange : .gray)

            // Title and description
            VStack(spacing: 12) {
                Text(biometric.isBiometricAvailable
                     ? "Enable \(biometricDisplayName)"
                     : "Biometric Security")
                    .font(.title2)
                    .fontWeight(.bold)

                Text(biometric.isBiometricAvailable
                     ? "Use \(biometricDisplayName) for quick and secure access to your wallet."
                     : "Biometric authentication is not available on this device.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            // Benefits list
            VStack(alignment: .leading, spacing: 16) {
                BenefitRow(
                    icon: "bolt.fill",
                    text: "Quick unlock - no typing needed"
                )

                BenefitRow(
                    icon: "lock.shield.fill",
                    text: "Your biometric data never leaves your device"
                )

                BenefitRow(
                    icon: "arrow.clockwise",
                    text: "Passcode backup if needed"
                )
            }
            .padding(.top, 16)

            // Error or success message
            if let error = enrollmentError {
                Label(error, systemImage: "exclamationmark.circle.fill")
                    .font(.subheadline)
                    .foregroundStyle(.red)
            }

            if enrollmentSuccess {
                Label("\(biometricDisplayName) enabled!", systemImage: "checkmark.circle.fill")
                    .font(.subheadline)
                    .foregroundStyle(.green)
            }

            Spacer()

            // Buttons
            VStack(spacing: 12) {
                if !enrollmentSuccess && biometric.isBiometricAvailable {
                    Button(action: enableBiometric) {
                        HStack {
                            if isEnrolling {
                                ProgressView()
                                    .tint(.white)
                            }
                            Text(isEnrolling ? "Enabling..." : "Enable \(biometricDisplayName)")
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.accentColor)
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(isEnrolling)
                } else if enrollmentSuccess {
                    Button(action: onContinue) {
                        Text("Continue")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.green)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }

                // Show skip/continue button when biometrics unavailable or not yet enrolled
                if !biometric.isBiometricAvailable {
                    Button(action: onSkip) {
                        Text("Continue with Passcode")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.accentColor)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                } else if !enrollmentSuccess {
                    Button("Skip for now", action: onSkip)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
        .navigationTitle("Biometrics")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func enableBiometric() {
        isEnrolling = true
        enrollmentError = nil

        Task {
            do {
                // Test biometric authentication
                let success = try await biometric.authenticate(
                    reason: "Enable \(biometricDisplayName) for Sanctuary"
                )

                if success {
                    try biometric.enableBiometric()

                    await MainActor.run {
                        enrollmentSuccess = true
                        isEnrolling = false
                    }
                } else {
                    await MainActor.run {
                        enrollmentError = "Authentication failed"
                        isEnrolling = false
                    }
                }
            } catch let error as BiometricError {
                await MainActor.run {
                    enrollmentError = error.localizedDescription
                    isEnrolling = false

                    if error.shouldFallbackToPasscode {
                        // Allow continuing without biometric
                    }
                }
            } catch {
                await MainActor.run {
                    enrollmentError = error.localizedDescription
                    isEnrolling = false
                }
            }
        }
    }
}

/// Benefit row for enrollment screen
private struct BenefitRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.green)
                .frame(width: 24)

            Text(text)
                .font(.subheadline)
        }
    }
}

#Preview {
    NavigationStack {
        BiometricEnrollmentView(onContinue: {}, onSkip: {})
    }
}
