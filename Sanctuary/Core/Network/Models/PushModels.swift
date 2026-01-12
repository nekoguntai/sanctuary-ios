import Foundation

/// Register push device request
struct RegisterPushRequest: Encodable {
    let token: String
    let platform: String = "ios"
    let deviceName: String?
    let deviceId: String?

    init(token: String, deviceName: String? = nil, deviceId: String? = nil) {
        self.token = token
        self.deviceName = deviceName
        self.deviceId = deviceId
    }
}

/// Unregister push device request
struct UnregisterPushRequest: Encodable {
    let token: String?
    let deviceId: String?

    init(token: String? = nil, deviceId: String? = nil) {
        self.token = token
        self.deviceId = deviceId
    }
}

/// Push device info
struct PushDevice: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let platform: String
    let deviceName: String?
    let lastActiveAt: Date
    let createdAt: Date
}

/// Push devices response
struct PushDevicesResponse: Decodable {
    let devices: [PushDevice]
}

/// Push notification payload
struct PushNotificationPayload: Codable {
    let type: PushNotificationType
    let title: String
    let body: String
    let data: PushNotificationData?
}

/// Push notification types
enum PushNotificationType: String, Codable {
    case transactionReceived = "transaction.received"
    case transactionConfirmed = "transaction.confirmed"
    case transactionBroadcastSuccess = "transaction.broadcast.success"
    case transactionBroadcastFailed = "transaction.broadcast.failed"
    case approvalRequired = "approval.required"
    case approvalApproved = "approval.approved"
    case approvalRejected = "approval.rejected"
    case priceAlert = "price.alert"
    case newBlock = "block.new"

    var localizedTitle: String {
        switch self {
        case .transactionReceived:
            return "Transaction Received"
        case .transactionConfirmed:
            return "Transaction Confirmed"
        case .transactionBroadcastSuccess:
            return "Transaction Sent"
        case .transactionBroadcastFailed:
            return "Transaction Failed"
        case .approvalRequired:
            return "Approval Required"
        case .approvalApproved:
            return "Transaction Approved"
        case .approvalRejected:
            return "Transaction Rejected"
        case .priceAlert:
            return "Price Alert"
        case .newBlock:
            return "New Block"
        }
    }
}

/// Push notification data payload
struct PushNotificationData: Codable {
    let walletId: UUID?
    let transactionId: UUID?
    let txid: String?
    let amount: Int64?
    let approvalId: UUID?
    let blockHeight: Int?
}
