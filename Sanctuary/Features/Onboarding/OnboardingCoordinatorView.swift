import SwiftUI

/// Coordinates the onboarding flow
struct OnboardingCoordinatorView: View {
    @Environment(AppState.self) private var appState

    @State private var currentStep: OnboardingStep = .welcome
    @State private var gatewayURL: URL?
    @State private var twoFactorTempToken: String?

    var body: some View {
        NavigationStack {
            Group {
                switch currentStep {
                case .welcome:
                    WelcomeView(onContinue: {
                        currentStep = .serverSetup
                    })

                case .serverSetup:
                    ServerSetupView(onSuccess: { url in
                        gatewayURL = url
                        currentStep = .login
                    })

                case .login:
                    LoginView(
                        gatewayURL: gatewayURL,
                        onSuccess: {
                            currentStep = .biometricEnrollment
                        },
                        onRequires2FA: { tempToken in
                            twoFactorTempToken = tempToken
                            currentStep = .twoFactor
                        }
                    )

                case .twoFactor:
                    if let tempToken = twoFactorTempToken {
                        TwoFactorView(
                            tempToken: tempToken,
                            onSuccess: {
                                currentStep = .biometricEnrollment
                            },
                            onCancel: {
                                twoFactorTempToken = nil
                                currentStep = .login
                            }
                        )
                    }

                case .biometricEnrollment:
                    BiometricEnrollmentView(
                        onContinue: {
                            currentStep = .passcodeSetup
                        },
                        onSkip: {
                            currentStep = .passcodeSetup
                        }
                    )

                case .passcodeSetup:
                    PasscodeSetupView(onSuccess: {
                        completeOnboarding()
                    })

                case .complete:
                    EmptyView()
                }
            }
            .animation(.easeInOut, value: currentStep)
        }
    }

    private func completeOnboarding() {
        print("[Onboarding] completeOnboarding called")
        appState.completeOnboarding()
        print("[Onboarding] isOnboardingComplete = \(appState.isOnboardingComplete)")
        appState.unlock()
        print("[Onboarding] isLocked = \(appState.isLocked)")
        print("[Onboarding] currentRootView = \(appState.currentRootView)")
    }
}

/// Onboarding steps
enum OnboardingStep: Int, CaseIterable {
    case welcome
    case serverSetup
    case login
    case twoFactor
    case biometricEnrollment
    case passcodeSetup
    case complete

    var title: String {
        switch self {
        case .welcome:
            return "Welcome"
        case .serverSetup:
            return "Server Setup"
        case .login:
            return "Login"
        case .twoFactor:
            return "2FA"
        case .biometricEnrollment:
            return "Biometrics"
        case .passcodeSetup:
            return "Passcode"
        case .complete:
            return "Complete"
        }
    }

    var stepNumber: Int {
        rawValue + 1
    }

    static var totalSteps: Int {
        allCases.count - 1 // Exclude .complete
    }
}

#Preview {
    OnboardingCoordinatorView()
        .environment(AppState.shared)
}
