import SwiftUI

/// Lock screen for app unlock
struct LockScreenView: View {
    @Environment(AppState.self) private var appState

    @State private var passcode: String = ""
    @State private var errorMessage: String?
    @State private var shake = false
    @State private var attemptsRemaining: Int = PasscodeManager.maxFailedAttempts
    @State private var isLockedOut = false
    @State private var lockoutTimeRemaining: TimeInterval = 0
    @State private var isBiometricPrompting = false

    private let passcodeLength = PasscodeManager.passcodeLength
    private let biometric = BiometricAuth.shared
    private let passcodeManager = PasscodeManager.shared

    /// Timer for lockout countdown
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // App icon/logo
            Image(systemName: "bitcoinsign.circle.fill")
                .font(.system(size: 60))
                .foregroundStyle(.orange)

            // Title
            VStack(spacing: 8) {
                Text("Sanctuary")
                    .font(.title2)
                    .fontWeight(.bold)

                if isLockedOut {
                    Text("Too many attempts")
                        .font(.body)
                        .foregroundStyle(.red)
                } else {
                    Text("Enter passcode to unlock")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
            }

            // Lockout countdown or passcode dots
            if isLockedOut {
                VStack(spacing: 8) {
                    Image(systemName: "lock.fill")
                        .font(.title)
                        .foregroundStyle(.red)

                    Text("Try again in \(formatTime(lockoutTimeRemaining))")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                .padding()
            } else {
                PasscodeDotsView(
                    enteredCount: passcode.count,
                    totalCount: passcodeLength,
                    shake: shake
                )

                // Error message
                if let error = errorMessage {
                    Text(error)
                        .font(.subheadline)
                        .foregroundStyle(.red)
                }
            }

            Spacer()

            // Number pad
            if !isLockedOut {
                NumberPadView(
                    onNumberTap: handleNumberTap,
                    onDelete: handleDelete,
                    onBiometric: biometric.shouldUseBiometric ? handleBiometric : nil
                )
            }

            // Logout option
            Button("Logout") {
                Task {
                    await appState.logout()
                }
            }
            .foregroundStyle(.secondary)
            .padding(.top, 20)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
        .onAppear {
            checkLockoutStatus()
            promptBiometricIfEnabled()
        }
        .onReceive(timer) { _ in
            updateLockoutStatus()
        }
    }

    private func handleNumberTap(_ number: Int) {
        guard passcode.count < passcodeLength else { return }
        errorMessage = nil

        passcode += String(number)

        if passcode.count == passcodeLength {
            verifyPasscode()
        }
    }

    private func handleDelete() {
        guard !passcode.isEmpty else { return }
        passcode.removeLast()
        errorMessage = nil
    }

    private func handleBiometric() {
        guard !isBiometricPrompting else { return }
        isBiometricPrompting = true

        Task {
            do {
                let success = try await biometric.authenticate(reason: "Unlock Sanctuary")
                await MainActor.run {
                    isBiometricPrompting = false
                    if success {
                        appState.unlock()
                    }
                }
            } catch let error as BiometricError {
                await MainActor.run {
                    isBiometricPrompting = false
                    if !error.shouldFallbackToPasscode {
                        errorMessage = error.localizedDescription
                    }
                }
            } catch {
                await MainActor.run {
                    isBiometricPrompting = false
                }
            }
        }
    }

    private func verifyPasscode() {
        if passcodeManager.verifyPasscode(passcode) {
            appState.unlock()
        } else {
            triggerShake()
            attemptsRemaining = PasscodeManager.maxFailedAttempts - passcodeManager.failedAttempts
            checkLockoutStatus()

            if !isLockedOut {
                errorMessage = "Incorrect passcode. \(attemptsRemaining) attempts remaining."
            }

            passcode = ""
        }
    }

    private func promptBiometricIfEnabled() {
        guard biometric.shouldUseBiometric && !isLockedOut else { return }

        // Small delay to let the view appear
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            handleBiometric()
        }
    }

    private func checkLockoutStatus() {
        isLockedOut = passcodeManager.isLockedOut
        if isLockedOut {
            lockoutTimeRemaining = passcodeManager.remainingLockoutTime
        }
    }

    private func updateLockoutStatus() {
        if isLockedOut {
            lockoutTimeRemaining = passcodeManager.remainingLockoutTime
            if lockoutTimeRemaining <= 0 {
                isLockedOut = false
                errorMessage = nil
            }
        }
    }

    private func triggerShake() {
        withAnimation(.default) {
            shake = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            shake = false
        }
    }

    private func formatTime(_ interval: TimeInterval) -> String {
        let minutes = Int(interval) / 60
        let seconds = Int(interval) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

#Preview {
    LockScreenView()
        .environment(AppState.shared)
}
