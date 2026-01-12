import SwiftUI

/// Button with loading state
struct LoadingButton: View {
    let title: String
    let isLoading: Bool
    let loadingTitle: String?
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    init(
        _ title: String,
        isLoading: Bool = false,
        loadingTitle: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.isLoading = isLoading
        self.loadingTitle = loadingTitle
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                }
                Text(isLoading ? (loadingTitle ?? title) : title)
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding()
            .background(isEnabled && !isLoading ? Color.accentColor : Color.gray)
            .foregroundColor(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .disabled(isLoading)
    }
}

/// Styled variations
extension LoadingButton {
    func destructive() -> some View {
        self.environment(\.loadingButtonStyle, .destructive)
    }

    func secondary() -> some View {
        self.environment(\.loadingButtonStyle, .secondary)
    }
}

// MARK: - Style Environment

private struct LoadingButtonStyleKey: EnvironmentKey {
    static let defaultValue: LoadingButtonStyle = .primary
}

extension EnvironmentValues {
    var loadingButtonStyle: LoadingButtonStyle {
        get { self[LoadingButtonStyleKey.self] }
        set { self[LoadingButtonStyleKey.self] = newValue }
    }
}

enum LoadingButtonStyle {
    case primary
    case secondary
    case destructive
}

#Preview {
    VStack(spacing: 16) {
        LoadingButton("Submit", action: {})

        LoadingButton("Loading...", isLoading: true, action: {})

        LoadingButton("Disabled", action: {})
            .disabled(true)
    }
    .padding()
}
