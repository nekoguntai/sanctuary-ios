import SwiftUI

/// Settings screen
struct SettingsView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        NavigationStack {
            List {
                // Account Section
                Section("Account") {
                    if let user = appState.currentUser {
                        HStack {
                            ZStack {
                                Circle()
                                    .fill(.blue.opacity(0.15))
                                    .frame(width: 50, height: 50)

                                Text(user.effectiveDisplayName.prefix(1).uppercased())
                                    .font(.title2.weight(.semibold))
                                    .foregroundStyle(.blue)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text(user.effectiveDisplayName)
                                    .font(.headline)

                                Text(user.email ?? user.username)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                // Security Section
                Section("Security") {
                    NavigationLink {
                        SecuritySettingsView()
                    } label: {
                        Label("Security Settings", systemImage: "lock.shield")
                    }

                    NavigationLink {
                        Text("Coming Soon")
                            .navigationTitle("Biometrics")
                    } label: {
                        Label("Biometrics", systemImage: "faceid")
                    }

                    NavigationLink {
                        Text("Coming Soon")
                            .navigationTitle("Change Passcode")
                    } label: {
                        Label("Change Passcode", systemImage: "key")
                    }
                }

                // Network Section
                Section("Network") {
                    if let gatewayURL = appState.gatewayURL {
                        HStack {
                            Label("Gateway", systemImage: "server.rack")
                            Spacer()
                            Text(gatewayURL.host ?? gatewayURL.absoluteString)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Picker(selection: Binding(
                        get: { appState.selectedNetwork },
                        set: { appState.selectedNetwork = $0 }
                    )) {
                        ForEach(Network.allCases, id: \.self) { network in
                            Text(network.displayName).tag(network)
                        }
                    } label: {
                        Label("Network", systemImage: "network")
                    }
                }

                // Preferences Section
                Section("Preferences") {
                    NavigationLink {
                        Text("Coming Soon")
                            .navigationTitle("Currency")
                    } label: {
                        HStack {
                            Label("Currency", systemImage: "dollarsign.circle")
                            Spacer()
                            Text("USD")
                                .foregroundStyle(.secondary)
                        }
                    }

                    NavigationLink {
                        Text("Coming Soon")
                            .navigationTitle("Display Unit")
                    } label: {
                        HStack {
                            Label("Display Unit", systemImage: "bitcoinsign.circle")
                            Spacer()
                            Text("BTC")
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                // About Section
                Section("About") {
                    HStack {
                        Label("Version", systemImage: "info.circle")
                        Spacer()
                        Text(Bundle.main.appVersion)
                            .foregroundStyle(.secondary)
                    }

                    NavigationLink {
                        Text("Coming Soon")
                            .navigationTitle("Privacy Policy")
                    } label: {
                        Label("Privacy Policy", systemImage: "hand.raised")
                    }

                    NavigationLink {
                        Text("Coming Soon")
                            .navigationTitle("Terms of Service")
                    } label: {
                        Label("Terms of Service", systemImage: "doc.text")
                    }
                }

                // Logout Section
                Section {
                    Button(role: .destructive) {
                        Task {
                            await appState.logout()
                        }
                    } label: {
                        HStack {
                            Spacer()
                            Label("Logout", systemImage: "rectangle.portrait.and.arrow.right")
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}

/// Security settings
struct SecuritySettingsView: View {
    @State private var autoLockTimeout: TimeInterval = SecureStorage.shared.autoLockTimeout

    var body: some View {
        List {
            Section {
                Picker("Auto-Lock", selection: $autoLockTimeout) {
                    Text("Immediately").tag(TimeInterval(0))
                    Text("After 1 minute").tag(TimeInterval(60))
                    Text("After 5 minutes").tag(TimeInterval(300))
                    Text("After 15 minutes").tag(TimeInterval(900))
                    Text("After 1 hour").tag(TimeInterval(3600))
                }
                .onChange(of: autoLockTimeout) { _, newValue in
                    SecureStorage.shared.autoLockTimeout = newValue
                }
            } header: {
                Text("Auto-Lock")
            } footer: {
                Text("The app will lock after being in the background for this amount of time.")
            }

            Section("Security Status") {
                let result = JailbreakDetection.shared.performSecurityCheck()
                let isDebuggerAttached = result.detectedThreats.contains(.debugger)

                HStack {
                    Label("Device Security", systemImage: result.isJailbroken ? "exclamationmark.triangle" : "checkmark.shield")
                        .foregroundStyle(result.isJailbroken ? .orange : .green)
                    Spacer()
                    Text(result.isJailbroken ? "Compromised" : "Secure")
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Label("Debug Detection", systemImage: isDebuggerAttached ? "exclamationmark.triangle" : "checkmark.shield")
                        .foregroundStyle(isDebuggerAttached ? .orange : .green)
                    Spacer()
                    Text(isDebuggerAttached ? "Attached" : "Not Attached")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Security")
    }
}

// MARK: - Bundle Extension

extension Bundle {
    var appVersion: String {
        let version = infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}

#Preview {
    SettingsView()
        .environment(AppState.shared)
}
