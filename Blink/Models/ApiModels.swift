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

    private enum CodingKeys: String, CodingKey {
        case fanId
        case displayName
        case esp32MacAddress
        case bluetoothName
        case esp32DeviceName
    }

    init(
        fanId: Int,
        displayName: String,
        esp32MacAddress: String?,
        bluetoothName: String?
    ) {
        self.fanId = fanId
        self.displayName = displayName
        self.esp32MacAddress = esp32MacAddress
        self.bluetoothName = bluetoothName
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        fanId = try container.decodeIfPresent(Int.self, forKey: .fanId) ?? 0
        displayName = try container.decodeIfPresent(String.self, forKey: .displayName) ?? ""
        esp32MacAddress = try container.decodeIfPresent(String.self, forKey: .esp32MacAddress)
        bluetoothName = try container.decodeIfPresent(String.self, forKey: .bluetoothName)
            ?? container.decodeIfPresent(String.self, forKey: .esp32DeviceName)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(fanId, forKey: .fanId)
        try container.encode(displayName, forKey: .displayName)
        try container.encodeIfPresent(esp32MacAddress, forKey: .esp32MacAddress)
        try container.encodeIfPresent(bluetoothName, forKey: .bluetoothName)
    }
}

struct Esp32UpdateRequest: Codable, Equatable {
    let macAddress: String
    let bluetoothName: String
}

struct NotificationItem: Codable, Equatable, Identifiable {
    let notificationId: Int
    let artistId: Int
    let artistName: String?
    let artistAvatarUrl: String?
    let title: String
    let message: String
    let linkUrl: String?
    let linkLabel: String?
    let createdAt: String
    var readStatus: Bool
    var delivered: Bool

    var id: Int { notificationId }

    private enum CodingKeys: String, CodingKey {
        case notificationId
        case id
        case artistId
        case artistName
        case artistAvatarUrl
        case title
        case message
        case linkUrl
        case actionUrl
        case linkLabel
        case createdAt
        case readStatus
        case isRead
        case delivered
    }

    init(
        notificationId: Int,
        artistId: Int,
        artistName: String? = nil,
        artistAvatarUrl: String? = nil,
        title: String,
        message: String,
        linkUrl: String?,
        linkLabel: String?,
        createdAt: String,
        readStatus: Bool,
        delivered: Bool
    ) {
        self.notificationId = notificationId
        self.artistId = artistId
        self.artistName = artistName
        self.artistAvatarUrl = artistAvatarUrl
        self.title = title
        self.message = message
        self.linkUrl = linkUrl
        self.linkLabel = linkLabel
        self.createdAt = createdAt
        self.readStatus = readStatus
        self.delivered = delivered
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let nid = try container.decodeIfPresent(Int.self, forKey: .notificationId) {
            notificationId = nid
        } else {
            notificationId = try container.decode(Int.self, forKey: .id)
        }
        artistId = try container.decodeIfPresent(Int.self, forKey: .artistId) ?? 0
        artistName = try container.decodeIfPresent(String.self, forKey: .artistName)
        artistAvatarUrl = try container.decodeIfPresent(String.self, forKey: .artistAvatarUrl)
        title = try container.decode(String.self, forKey: .title)
        message = try container.decode(String.self, forKey: .message)
        linkUrl = try container.decodeIfPresent(String.self, forKey: .linkUrl)
            ?? container.decodeIfPresent(String.self, forKey: .actionUrl)
        linkLabel = try container.decodeIfPresent(String.self, forKey: .linkLabel)
        createdAt = try container.decodeIfPresent(String.self, forKey: .createdAt) ?? ""
        readStatus = try container.decodeIfPresent(Bool.self, forKey: .readStatus)
            ?? container.decodeIfPresent(Bool.self, forKey: .isRead)
            ?? false
        delivered = try container.decodeIfPresent(Bool.self, forKey: .delivered) ?? true
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(notificationId, forKey: .notificationId)
        try container.encode(artistId, forKey: .artistId)
        try container.encodeIfPresent(artistName, forKey: .artistName)
        try container.encodeIfPresent(artistAvatarUrl, forKey: .artistAvatarUrl)
        try container.encode(title, forKey: .title)
        try container.encode(message, forKey: .message)
        try container.encodeIfPresent(linkUrl, forKey: .linkUrl)
        try container.encodeIfPresent(linkLabel, forKey: .linkLabel)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(readStatus, forKey: .readStatus)
        try container.encode(delivered, forKey: .delivered)
    }
}

enum BlinkDateFormatter {
    private static let outputFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "MMM dd, yyyy HH:mm"
        return f
    }()

    private static let sqlFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH:mm"
        return f
    }()

    private static let isoFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    private static let isoFractionalFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    /// Formats ISO-8601 or `yyyy-MM-dd HH:mm` timestamps to `MMM dd, yyyy HH:mm`,
    /// preserving relative labels like `"Just now"`.
    static func formatAlertTimestamp(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return raw }
        if let date = isoFractionalFormatter.date(from: trimmed)
            ?? isoFormatter.date(from: trimmed)
            ?? sqlFormatter.date(from: trimmed) {
            return outputFormatter.string(from: date)
        }
        return raw
    }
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
