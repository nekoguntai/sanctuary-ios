import Foundation
import UIKit
import UserNotifications

/// App delegate for handling system events and push notifications
class AppDelegate: NSObject, UIApplicationDelegate {
    /// Push notification token
    private(set) var deviceToken: Data?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Register for push notifications
        registerForPushNotifications()

        return true
    }

    // MARK: - Push Notifications

    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        self.deviceToken = deviceToken

        // Convert token to string for logging
        let tokenString = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        print("Push notification token: \(tokenString)")

        // Register with gateway
        Task {
            await registerPushToken(deviceToken)
        }
    }

    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        print("Failed to register for push notifications: \(error.localizedDescription)")
    }

    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        // Handle background notification
        handlePushNotification(userInfo)
        completionHandler(.newData)
    }

    // MARK: - Private Methods

    private func registerForPushNotifications() {
        let center = UNUserNotificationCenter.current()

        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                print("Push notification authorization error: \(error.localizedDescription)")
                return
            }

            if granted {
                DispatchQueue.main.async {
                    UIApplication.shared.registerForRemoteNotifications()
                }
            }
        }
    }

    private func registerPushToken(_ token: Data) async {
        let tokenString = token.map { String(format: "%02.2hhx", $0) }.joined()

        let request = RegisterPushRequest(
            token: tokenString,
            deviceName: UIDevice.current.name,
            deviceId: SecureStorage.shared.deviceIdentifier
        )

        do {
            try await APIClient.shared.request(.registerPush, body: request)
            print("Push token registered with gateway")
        } catch {
            print("Failed to register push token: \(error.localizedDescription)")
        }
    }

    private func handlePushNotification(_ userInfo: [AnyHashable: Any]) {
        // Parse notification payload
        guard let aps = userInfo["aps"] as? [String: Any] else { return }

        // Handle notification based on type
        if let typeString = userInfo["type"] as? String,
           let type = PushNotificationType(rawValue: typeString) {

            Task { @MainActor in
                switch type {
                case .transactionReceived, .transactionConfirmed:
                    // Refresh wallet data
                    // This will be implemented in Phase 2
                    break

                case .approvalApproved, .approvalRejected:
                    // Refresh pending approvals
                    await PermissionManager.shared.fetchPendingApprovals()

                default:
                    break
                }
            }
        }
    }
}

// MARK: - UNUserNotificationCenterDelegate

extension AppDelegate: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Show notification even when app is in foreground
        completionHandler([.banner, .sound, .badge])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo

        // Handle notification tap
        handleNotificationTap(userInfo)

        completionHandler()
    }

    private func handleNotificationTap(_ userInfo: [AnyHashable: Any]) {
        // Deep link handling will be implemented based on notification type
        // For example, navigate to transaction details, pending approval, etc.

        guard let typeString = userInfo["type"] as? String,
              let type = PushNotificationType(rawValue: typeString) else {
            return
        }

        // Post notification for deep linking
        NotificationCenter.default.post(
            name: .pushNotificationTapped,
            object: nil,
            userInfo: ["type": type, "data": userInfo]
        )
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let pushNotificationTapped = Notification.Name("pushNotificationTapped")
}
