import SwiftUI
import CoreImage.CIFilterBuiltins

/// A view that displays a QR code for the given string
struct QRCodeView: View {
    let string: String
    var size: CGFloat = 200
    var foregroundColor: Color = .black
    var backgroundColor: Color = .white

    var body: some View {
        if let image = generateQRCode(from: string) {
            Image(uiImage: image)
                .interpolation(.none)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: 8))
        } else {
            RoundedRectangle(cornerRadius: 8)
                .fill(.gray.opacity(0.2))
                .frame(width: size, height: size)
                .overlay {
                    Image(systemName: "qrcode")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)
                }
        }
    }

    private func generateQRCode(from string: String) -> UIImage? {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()

        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"

        guard let outputImage = filter.outputImage else {
            return nil
        }

        // Scale up the QR code for better resolution
        let scaleX = size / outputImage.extent.size.width
        let scaleY = size / outputImage.extent.size.height
        let scaledImage = outputImage.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))

        // Apply colors
        let colorFilter = CIFilter.falseColor()
        colorFilter.inputImage = scaledImage
        colorFilter.color0 = CIColor(color: UIColor(foregroundColor))
        colorFilter.color1 = CIColor(color: UIColor(backgroundColor))

        guard let coloredImage = colorFilter.outputImage,
              let cgImage = context.createCGImage(coloredImage, from: coloredImage.extent) else {
            return nil
        }

        return UIImage(cgImage: cgImage)
    }
}

/// A view that displays a Bitcoin address QR code with optional amount
struct BitcoinQRView: View {
    let address: String
    var amount: Int64?
    var label: String?
    var message: String?
    var size: CGFloat = 200

    var body: some View {
        QRCodeView(
            string: bitcoinURI,
            size: size,
            foregroundColor: .black,
            backgroundColor: .white
        )
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
    }

    private var bitcoinURI: String {
        var uri = "bitcoin:\(address)"
        var params: [String] = []

        if let amount {
            // Convert satoshis to BTC
            let btc = Double(amount) / 100_000_000
            params.append("amount=\(String(format: "%.8f", btc))")
        }

        if let label, !label.isEmpty {
            params.append("label=\(label.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? label)")
        }

        if let message, !message.isEmpty {
            params.append("message=\(message.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? message)")
        }

        if !params.isEmpty {
            uri += "?" + params.joined(separator: "&")
        }

        return uri
    }
}

#Preview("QR Code") {
    VStack(spacing: 20) {
        QRCodeView(string: "bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx0wlh")

        BitcoinQRView(
            address: "bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx0wlh",
            amount: 50000,
            label: "Coffee"
        )
    }
    .padding()
    .background(Color.gray.opacity(0.1))
}
