import SwiftUI

/// Badge showing permission level
struct PermissionBadgeView: View {
    let badge: PermissionBadge

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: badge.iconName)
                .font(.caption2)

            Text(badge.rawValue)
                .font(.caption2)
                .fontWeight(.medium)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(backgroundColor)
        .foregroundColor(foregroundColor)
        .clipShape(Capsule())
    }

    private var backgroundColor: Color {
        switch badge.color {
        case "green":
            return Color.green.opacity(0.15)
        case "yellow":
            return Color.yellow.opacity(0.15)
        case "blue":
            return Color.blue.opacity(0.15)
        case "orange":
            return Color.orange.opacity(0.15)
        case "red":
            return Color.red.opacity(0.15)
        default:
            return Color.gray.opacity(0.15)
        }
    }

    private var foregroundColor: Color {
        switch badge.color {
        case "green":
            return Color.green
        case "yellow":
            return Color.orange // Yellow is hard to read, use orange
        case "blue":
            return Color.blue
        case "orange":
            return Color.orange
        case "red":
            return Color.red
        default:
            return Color.gray
        }
    }
}

/// Spending limit indicator
struct SpendingLimitView: View {
    let limits: SpendingLimitInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Daily Limit")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Spacer()

                Text(limits.formattedRemaining)
                    .font(.subheadline)
                    .fontWeight(.medium)
                +
                Text(" remaining")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            ProgressView(value: limits.dailyUsageProgress)
                .tint(progressColor)

            Text("Max per transaction: \(limits.formattedMaxPerTx)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var progressColor: Color {
        if limits.dailyUsageProgress > 0.9 {
            return .red
        } else if limits.dailyUsageProgress > 0.7 {
            return .orange
        }
        return .accentColor
    }
}

/// Time restriction indicator
struct TimeRestrictionView: View {
    let restrictions: TimeRestrictionInfo

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: restrictions.isCurrentlyAllowed ? "clock.fill" : "clock.badge.xmark.fill")
                .foregroundStyle(restrictions.isCurrentlyAllowed ? .green : .orange)
                .font(.title2)

            VStack(alignment: .leading, spacing: 2) {
                if restrictions.isCurrentlyAllowed {
                    Text("Send access available")
                        .font(.subheadline)
                        .fontWeight(.medium)
                } else {
                    Text("Send access restricted")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    if let countdown = restrictions.countdownText {
                        Text("Available \(countdown)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()
        }
        .padding()
        .background(restrictions.isCurrentlyAllowed ? Color.green.opacity(0.1) : Color.orange.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

#Preview {
    VStack(spacing: 16) {
        PermissionBadgeView(badge: .fullAccess)
        PermissionBadgeView(badge: .viewOnly)
        PermissionBadgeView(badge: .receiveOnly)
        PermissionBadgeView(badge: .limited)
        PermissionBadgeView(badge: .timeRestricted)
        PermissionBadgeView(badge: .limitReached)
        PermissionBadgeView(badge: .noAccess)

        SpendingLimitView(limits: SpendingLimitInfo(
            maxPerTransaction: 100_000,
            dailyLimit: 500_000,
            remainingDaily: 350_000
        ))

        TimeRestrictionView(restrictions: TimeRestrictionInfo(
            isRestricted: true,
            isCurrentlyAllowed: false,
            nextAllowedTime: Date().addingTimeInterval(3600)
        ))
    }
    .padding()
}
