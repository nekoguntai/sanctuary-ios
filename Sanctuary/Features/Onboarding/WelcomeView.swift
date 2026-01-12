import SwiftUI

/// Welcome screen shown on first launch
struct WelcomeView: View {
    let onContinue: () -> Void

    @State private var showAnimation = false

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // Logo
            Image(systemName: "bitcoinsign.circle.fill")
                .font(.system(size: 100))
                .foregroundStyle(.orange)
                .scaleEffect(showAnimation ? 1 : 0.5)
                .opacity(showAnimation ? 1 : 0)

            // Title
            VStack(spacing: 8) {
                Text("Sanctuary")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("Bitcoin Wallet")
                    .font(.title2)
                    .foregroundStyle(.secondary)
            }
            .opacity(showAnimation ? 1 : 0)
            .offset(y: showAnimation ? 0 : 20)

            // Description
            VStack(spacing: 16) {
                FeatureRow(
                    icon: "lock.shield.fill",
                    title: "Secure",
                    description: "Your keys, your coins. Hardware wallet support included."
                )

                FeatureRow(
                    icon: "arrow.left.arrow.right",
                    title: "Connected",
                    description: "Seamlessly connect to your Sanctuary coordinator."
                )

                FeatureRow(
                    icon: "faceid",
                    title: "Protected",
                    description: "Biometric authentication keeps your wallet safe."
                )
            }
            .padding(.top, 24)
            .opacity(showAnimation ? 1 : 0)
            .offset(y: showAnimation ? 0 : 30)

            Spacer()

            // Continue button
            Button(action: onContinue) {
                Text("Get Started")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .opacity(showAnimation ? 1 : 0)

            // Version
            Text("Version \(APIConfig.appVersion)")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                showAnimation = true
            }
        }
    }
}

/// Feature row for welcome screen
private struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.orange)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)

                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }
}

#Preview {
    WelcomeView(onContinue: {})
}
