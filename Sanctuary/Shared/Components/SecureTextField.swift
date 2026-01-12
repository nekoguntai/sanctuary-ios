import SwiftUI

/// Password field with show/hide toggle
struct SecureTextField: View {
    let title: String
    @Binding var text: String
    var placeholder: String = ""

    @State private var isSecure = true
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !title.isEmpty {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }

            HStack {
                Group {
                    if isSecure {
                        SecureField(placeholder, text: $text)
                    } else {
                        TextField(placeholder, text: $text)
                    }
                }
                .textFieldStyle(.plain)
                .focused($isFocused)

                Button(action: { isSecure.toggle() }) {
                    Image(systemName: isSecure ? "eye.fill" : "eye.slash.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding()
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isFocused ? Color.accentColor : Color.clear, lineWidth: 2)
            )
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        SecureTextField(
            title: "Password",
            text: .constant("secret123"),
            placeholder: "Enter password"
        )

        SecureTextField(
            title: "",
            text: .constant(""),
            placeholder: "Confirm password"
        )
    }
    .padding()
}
