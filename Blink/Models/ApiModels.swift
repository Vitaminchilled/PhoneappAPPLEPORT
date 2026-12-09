import Foundation

// MARK: - Core Enums

enum UserRole: String, Codable, CaseIterable, Identifiable {
    case fan = "FAN"
    case artist = "ARTIST"
    case admin = "ADMIN"

    var id: String { rawValue }

    var displayTitle: String {
        switch self {
        case .fan: return "Fan"
        case .artist: return "Artist"
        case .admin: return "Admin"
        }
    }
}

enum LedMode: String, Codable, CaseIterable, Identifiable {
    case blink = "BLINK"
    case solidOn = "SOLID_ON"
    case off = "OFF"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .blink: return "Blink"
        case .solidOn: return "Solid On"
        case .off: return "Off"
        }
    }
}

// MARK: - Auth DTOs

struct LoginRequest: Codable, Equatable {
    let email: String
    let password: String
}

struct LoginResponse: Codable, Equatable {
    let token: String
    let userId: Int
    let role: String
}

struct RegisterRequest: Codable, Equatable {
    let username: String
    let email: String
    let password: String
    let role: String
}

struct ForgotPasswordRequest: Codable, Equatable {
    let email: String
}

struct ResetPasswordRequest: Codable, Equatable {
    let email: String
    let resetCode: String
    let newPassword: String
}

struct MessageResponse: Codable, Equatable {
    let message: String
}

// MARK: - Fan Models

struct FanProfile: Codable, Equatable {
    let fanId: Int
    let displayName: String
    var esp32MacAddress: String?
    var bluetoothName: String?
}

struct Esp32UpdateRequest: Codable, Equatable {
    let macAddress: String
    let bluetoothName: String
}

struct NotificationItem: Codable, Equatable, Identifiable {
    let notificationId: Int
    let artistId: Int
    let title: String
    let message: String
    let linkUrl: String?
    let linkLabel: String?
    let createdAt: String
    var readStatus: Bool
    var delivered: Bool

    var id: Int { notificationId }
}

struct InviteCodeRequest: Codable, Equatable {
    let inviteCode: String
}

struct ArtistSummary: Codable, Equatable, Identifiable {
    let artistId: Int
    let stageName: String
    let bio: String?
    let profilePicture: String?
    let subscribedAt: String

    var id: Int { artistId }
}

// MARK: - Artist Dashboard Models

struct BroadcastRequest: Codable, Equatable {
    let title: String
    let message: String
    let linkUrl: String?
    let linkLabel: String?
    let ledMode: String
}

struct BroadcastResponse: Codable, Equatable {
    let broadcastId: Int
    let recipientCount: Int
    let status: String
}

struct CreateInviteCodeRequest: Codable, Equatable {
    let maxUses: Int
    let expiresInDays: Int
}

struct InviteCodeResponse: Codable, Equatable, Identifiable {
    let code: String
    var uses: Int
    let maxUses: Int
    let expiresAt: String
    var active: Bool

    var id: String { code }
}

struct FanRosterEntry: Codable, Equatable, Identifiable {
    let fanId: Int
    let displayName: String
    let hasEsp32Connected: Bool
    let joinedAt: String

    var id: Int { fanId }
}

struct ArtistAnalyticsResponse: Codable, Equatable {
    let totalSubscribers: Int
    let activeEsp32Devices: Int
    let broadcastsSent: Int
    let averageOpenRatePercent: Int
    let fans: [FanRosterEntry]
}

// MARK: - Admin Dashboard Models

struct ArtistVerificationItem: Codable, Equatable, Identifiable {
    let artistId: Int
    let stageName: String
    let email: String
    var status: String
    let submittedAt: String

    var id: Int { artistId }
}

struct VerifyArtistRequest: Codable, Equatable {
    let approved: Bool
    let reason: String?
}

struct ModerationItem: Codable, Equatable, Identifiable {
    let itemId: Int
    let artistName: String
    let title: String
    let reason: String
    let reportedAt: String

    var id: Int { itemId }
}

struct ModerationActionRequest: Codable, Equatable {
    let action: String // "DISMISS" or "REMOVE"
}

struct BleTelemetryEvent: Codable, Equatable, Identifiable {
    let macAddress: String
    let eventType: String
    let timestamp: String

    var id: String { "\(macAddress)-\(eventType)-\(timestamp)" }
}

struct BleTelemetrySummary: Codable, Equatable {
    let activeNodes: Int
    let disconnectsLast24h: Int
    let writeRetriesLast24h: Int
    let solidOnNodes: Int
    let blinkingNodes: Int
    let recentEvents: [BleTelemetryEvent]
}
