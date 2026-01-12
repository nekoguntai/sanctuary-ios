import SwiftUI

// MARK: - View Modifiers

extension View {
    /// Apply a modifier conditionally
    @ViewBuilder
    func `if`<Content: View>(_ condition: Bool, transform: (Self) -> Content) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }

    /// Apply a modifier conditionally with an else clause
    @ViewBuilder
    func `if`<TrueContent: View, FalseContent: View>(
        _ condition: Bool,
        if ifTransform: (Self) -> TrueContent,
        else elseTransform: (Self) -> FalseContent
    ) -> some View {
        if condition {
            ifTransform(self)
        } else {
            elseTransform(self)
        }
    }

    /// Hide keyboard
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    /// Card style background
    func cardStyle() -> some View {
        self
            .padding()
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }

    /// Rounded border style
    func roundedBorder(_ color: Color = .secondary.opacity(0.3), cornerRadius: CGFloat = 10) -> some View {
        self
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(color, lineWidth: 1)
            )
    }

    /// Loading overlay
    func loadingOverlay(_ isLoading: Bool, message: String = "Loading...") -> some View {
        self.overlay {
            if isLoading {
                ZStack {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()

                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.5)

                        Text(message)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(24)
                    .background(.regularMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
        }
    }

    /// Error alert modifier
    func errorAlert(error: Binding<Error?>, buttonTitle: String = "OK") -> some View {
        let isPresented = Binding<Bool>(
            get: { error.wrappedValue != nil },
            set: { if !$0 { error.wrappedValue = nil } }
        )

        return alert(
            "Error",
            isPresented: isPresented,
            actions: {
                Button(buttonTitle) {
                    error.wrappedValue = nil
                }
            },
            message: {
                Text(error.wrappedValue?.localizedDescription ?? "An unknown error occurred")
            }
        )
    }
}

// MARK: - Navigation
// Note: navigationDestination(item:destination:) is now built into SwiftUI as of iOS 17

// MARK: - Accessibility

extension View {
    /// Combine multiple accessibility labels
    func combinedAccessibilityLabel(_ parts: String...) -> some View {
        self.accessibilityLabel(parts.joined(separator: ", "))
    }
}
