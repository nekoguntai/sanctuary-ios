import SwiftUI

/// Passcode setup screen
struct PasscodeSetupView: View {
    let onSuccess: () -> Void

    @State private var step: SetupStep = .enter
    @State private var passcode: String = ""
    @State private var confirmPasscode: String = ""
    @State private var errorMessage: String?
    @State private var shake = false

    private let passcodeLength = PasscodeManager.passcodeLength

    enum SetupStep {
        case enter
        case confirm
    }

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // Icon
            Image(systemName: "lock.circle.fill")
                .font(.system(size: 60))
                .foregroundStyle(.orange)

            // Title
            VStack(spacing: 8) {
                Text(step == .enter ? "Create Passcode" : "Confirm Passcode")
                    .font(.title2)
                    .fontWeight(.bold)

                Text(step == .enter
                     ? "Create a \(passcodeLength)-digit passcode for quick access."
                     : "Enter your passcode again to confirm.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            // Passcode dots
            PasscodeDotsView(
                enteredCount: currentPasscode.count,
                totalCount: passcodeLength,
                shake: shake
            )

            // Error message
            if let error = errorMessage {
                Text(error)
                    .font(.subheadline)
                    .foregroundStyle(.red)
            }

            Spacer()

            // Number pad
            NumberPadView(
                onNumberTap: handleNumberTap,
                onDelete: handleDelete,
                onBiometric: nil
            )
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
        .navigationTitle("Set Passcode")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var currentPasscode: String {
        step == .enter ? passcode : confirmPasscode
    }

    private func handleNumberTap(_ number: Int) {
        errorMessage = nil

        switch step {
        case .enter:
            guard passcode.count < passcodeLength else { return }
            passcode += String(number)

            if passcode.count == passcodeLength {
                // Move to confirm step after delay
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    step = .confirm
                }
            }

        case .confirm:
            guard confirmPasscode.count < passcodeLength else { return }
            confirmPasscode += String(number)

            if confirmPasscode.count == passcodeLength {
                verifyPasscodes()
            }
        }
    }

    private func handleDelete() {
        switch step {
        case .enter:
            guard !passcode.isEmpty else { return }
            passcode.removeLast()

        case .confirm:
            if confirmPasscode.isEmpty {
                // Go back to enter step
                step = .enter
                passcode = ""
            } else {
                confirmPasscode.removeLast()
            }
        }
        errorMessage = nil
    }

    private func verifyPasscodes() {
        print("[Passcode] Verifying passcodes match...")
        if passcode == confirmPasscode {
            print("[Passcode] Passcodes match, saving...")
            do {
                try PasscodeManager.shared.setPasscode(passcode)
                print("[Passcode] Passcode saved successfully, calling onSuccess")
                onSuccess()
                print("[Passcode] onSuccess called")
            } catch {
                print("[Passcode] Error saving passcode: \(error)")
                errorMessage = error.localizedDescription
                resetToEnter()
            }
        } else {
            print("[Passcode] Passcodes don't match")
            errorMessage = "Passcodes don't match. Try again."
            triggerShake()
            resetToEnter()
        }
    }

    private func resetToEnter() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            passcode = ""
            confirmPasscode = ""
            step = .enter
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
}

/// Passcode dots indicator
struct PasscodeDotsView: View {
    let enteredCount: Int
    let totalCount: Int
    let shake: Bool

    var body: some View {
        HStack(spacing: 16) {
            ForEach(0..<totalCount, id: \.self) { index in
                Circle()
                    .fill(index < enteredCount ? Color.accentColor : Color.secondary.opacity(0.3))
                    .frame(width: 16, height: 16)
            }
        }
        .offset(x: shake ? -10 : 0)
        .animation(
            shake ? .default.repeatCount(3, autoreverses: true) : .default,
            value: shake
        )
    }
}

/// Number pad for passcode entry
struct NumberPadView: View {
    let onNumberTap: (Int) -> Void
    let onDelete: () -> Void
    let onBiometric: (() -> Void)?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 20), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 16) {
            ForEach(1...9, id: \.self) { number in
                NumberButton(number: number, action: { onNumberTap(number) })
            }

            // Bottom row
            if let biometricAction = onBiometric {
                BiometricButton(action: biometricAction)
            } else {
                Color.clear
                    .frame(width: 70, height: 70)
            }

            NumberButton(number: 0, action: { onNumberTap(0) })

            DeleteButton(action: onDelete)
        }
        .padding(.horizontal)
    }
}

/// Number button for keypad
private struct NumberButton: View {
    let number: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("\(number)")
                .font(.title)
                .fontWeight(.medium)
                .frame(width: 70, height: 70)
                .background(Color.secondary.opacity(0.1))
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
    }
}

/// Delete button for keypad
private struct DeleteButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "delete.left.fill")
                .font(.title2)
                .frame(width: 70, height: 70)
        }
        .buttonStyle(.plain)
    }
}

/// Biometric button for keypad
private struct BiometricButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: BiometricAuth.shared.availableBiometricType.iconName)
                .font(.title)
                .frame(width: 70, height: 70)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack {
        PasscodeSetupView(onSuccess: {})
    }
}
