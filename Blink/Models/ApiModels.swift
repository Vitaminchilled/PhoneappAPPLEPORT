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
    let groupName: String?
    let inviteCode: String?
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
        case groupName
        case inviteCode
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
        groupName: String? = nil,
        inviteCode: String? = nil,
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
        self.groupName = groupName
        self.inviteCode = inviteCode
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
        groupName = try container.decodeIfPresent(String.self, forKey: .groupName)
        inviteCode = try container.decodeIfPresent(String.self, forKey: .inviteCode)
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
        try container.encodeIfPresent(groupName, forKey: .groupName)
        try container.encodeIfPresent(inviteCode, forKey: .inviteCode)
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
    let inviteCode: String?
    let groupName: String?
    let groupDescription: String?
    var groupMemberCount: Int

    var id: Int { artistId }

    private enum CodingKeys: String, CodingKey {
        case artistId
        case stageName
        case bio
        case profilePicture
        case subscribedAt
        case inviteCode
        case groupName
        case groupDescription
        case groupMemberCount
    }

    init(
        artistId: Int,
        stageName: String,
        bio: String?,
        profilePicture: String?,
        subscribedAt: String,
        inviteCode: String? = nil,
        groupName: String? = nil,
        groupDescription: String? = nil,
        groupMemberCount: Int = 0
    ) {
        self.artistId = artistId
        self.stageName = stageName
        self.bio = bio
        self.profilePicture = profilePicture
        self.subscribedAt = subscribedAt
        self.inviteCode = inviteCode
        self.groupName = groupName
        self.groupDescription = groupDescription
        self.groupMemberCount = groupMemberCount
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        artistId = try container.decode(Int.self, forKey: .artistId)
        stageName = try container.decode(String.self, forKey: .stageName)
        bio = try container.decodeIfPresent(String.self, forKey: .bio)
        profilePicture = try container.decodeIfPresent(String.self, forKey: .profilePicture)
        subscribedAt = try container.decodeIfPresent(String.self, forKey: .subscribedAt) ?? ""
        inviteCode = try container.decodeIfPresent(String.self, forKey: .inviteCode)
        groupName = try container.decodeIfPresent(String.self, forKey: .groupName)
        groupDescription = try container.decodeIfPresent(String.self, forKey: .groupDescription)
        groupMemberCount = try container.decodeIfPresent(Int.self, forKey: .groupMemberCount) ?? 0
    }
}

// MARK: - Artist Dashboard & Invite Group Models

struct BroadcastRequest: Codable, Equatable {
    let title: String
    let message: String
    let linkUrl: String?
    let linkLabel: String?
    let ledMode: String
    let targetInviteCode: String?

    init(
        title: String,
        message: String,
        linkUrl: String? = nil,
        linkLabel: String? = nil,
        ledMode: String = "BLINK",
        targetInviteCode: String? = nil
    ) {
        self.title = title
        self.message = message
        self.linkUrl = linkUrl
        self.linkLabel = linkLabel
        self.ledMode = ledMode
        self.targetInviteCode = targetInviteCode
    }
}

struct BroadcastResponse: Codable, Equatable {
    let broadcastId: Int
    let recipientCount: Int
    let status: String
    let targetInviteCode: String?
    let targetGroupName: String?

    private enum CodingKeys: String, CodingKey {
        case broadcastId
        case recipientCount
        case status
        case targetInviteCode
        case targetGroupName
    }

    init(
        broadcastId: Int,
        recipientCount: Int,
        status: String,
        targetInviteCode: String? = nil,
        targetGroupName: String? = nil
    ) {
        self.broadcastId = broadcastId
        self.recipientCount = recipientCount
        self.status = status
        self.targetInviteCode = targetInviteCode
        self.targetGroupName = targetGroupName
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        broadcastId = try container.decode(Int.self, forKey: .broadcastId)
        recipientCount = try container.decodeIfPresent(Int.self, forKey: .recipientCount) ?? 0
        status = try container.decodeIfPresent(String.self, forKey: .status) ?? "SENT"
        targetInviteCode = try container.decodeIfPresent(String.self, forKey: .targetInviteCode)
        targetGroupName = try container.decodeIfPresent(String.self, forKey: .targetGroupName)
    }
}

struct CreateInviteCodeRequest: Codable, Equatable {
    let maxUses: Int
    let expiresInDays: Int
    let groupName: String?
    let description: String?

    init(
        maxUses: Int = 50,
        expiresInDays: Int = 7,
        groupName: String? = nil,
        description: String? = nil
    ) {
        self.maxUses = maxUses
        self.expiresInDays = expiresInDays
        self.groupName = groupName
        self.description = description
    }
}

struct UpdateInviteCodeStatusRequest: Codable, Equatable {
    let active: Bool
}

struct InviteCodeResponse: Codable, Equatable, Identifiable {
    let code: String
    var uses: Int
    let maxUses: Int
    let expiresAt: String
    var active: Bool
    let groupName: String?
    let description: String?
    var activeEsp32Count: Int
    var broadcastsSent: Int

    var id: String { code }

    private enum CodingKeys: String, CodingKey {
        case code
        case uses
        case maxUses
        case expiresAt
        case active
        case groupName
        case description
        case activeEsp32Count
        case broadcastsSent
    }

    init(
        code: String,
        uses: Int,
        maxUses: Int,
        expiresAt: String,
        active: Bool,
        groupName: String? = nil,
        description: String? = nil,
        activeEsp32Count: Int = 0,
        broadcastsSent: Int = 0
    ) {
        self.code = code
        self.uses = uses
        self.maxUses = maxUses
        self.expiresAt = expiresAt
        self.active = active
        self.groupName = groupName
        self.description = description
        self.activeEsp32Count = activeEsp32Count
        self.broadcastsSent = broadcastsSent
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        code = try container.decode(String.self, forKey: .code)
        uses = try container.decodeIfPresent(Int.self, forKey: .uses) ?? 0
        maxUses = try container.decodeIfPresent(Int.self, forKey: .maxUses) ?? 0
        expiresAt = try container.decodeIfPresent(String.self, forKey: .expiresAt) ?? ""
        active = try container.decodeIfPresent(Bool.self, forKey: .active) ?? true
        groupName = try container.decodeIfPresent(String.self, forKey: .groupName)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        activeEsp32Count = try container.decodeIfPresent(Int.self, forKey: .activeEsp32Count) ?? 0
        broadcastsSent = try container.decodeIfPresent(Int.self, forKey: .broadcastsSent) ?? 0
    }
}

struct MonthlyActivityPoint: Codable, Equatable, Identifiable {
    let month: String
    var broadcasts: Int
    var opens: Int
    var newFans: Int

    var id: String { month }

    private enum CodingKeys: String, CodingKey {
        case month
        case broadcasts
        case opens
        case newFans
    }

    init(month: String, broadcasts: Int, opens: Int, newFans: Int = 0) {
        self.month = month
        self.broadcasts = broadcasts
        self.opens = opens
        self.newFans = newFans
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        month = try container.decodeIfPresent(String.self, forKey: .month) ?? ""
        broadcasts = try container.decodeIfPresent(Int.self, forKey: .broadcasts) ?? 0
        opens = try container.decodeIfPresent(Int.self, forKey: .opens) ?? 0
        newFans = try container.decodeIfPresent(Int.self, forKey: .newFans) ?? 0
    }
}

struct InviteGroupActivity: Codable, Equatable, Identifiable {
    let code: String
    let groupName: String
    let memberCount: Int
    let activeEsp32Count: Int
    let broadcastsSent: Int
    let openRatePercent: Int

    var id: String { code }
}

struct InviteGroupMember: Codable, Equatable, Identifiable {
    let fanId: Int
    let displayName: String
    let email: String
    let hasEsp32Connected: Bool
    let esp32Name: String?
    let esp32MacAddress: String?
    let joinedAt: String
    var alertsOpened: Int
    var alertsReceived: Int
    let lastActiveAt: String?

    var id: Int { fanId }

    private enum CodingKeys: String, CodingKey {
        case fanId
        case displayName
        case email
        case hasEsp32Connected
        case esp32Name
        case esp32MacAddress
        case joinedAt
        case alertsOpened
        case alertsReceived
        case lastActiveAt
    }

    init(
        fanId: Int,
        displayName: String,
        email: String,
        hasEsp32Connected: Bool,
        esp32Name: String? = nil,
        esp32MacAddress: String? = nil,
        joinedAt: String,
        alertsOpened: Int = 0,
        alertsReceived: Int = 0,
        lastActiveAt: String? = nil
    ) {
        self.fanId = fanId
        self.displayName = displayName
        self.email = email
        self.hasEsp32Connected = hasEsp32Connected
        self.esp32Name = esp32Name
        self.esp32MacAddress = esp32MacAddress
        self.joinedAt = joinedAt
        self.alertsOpened = alertsOpened
        self.alertsReceived = alertsReceived
        self.lastActiveAt = lastActiveAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        fanId = try container.decode(Int.self, forKey: .fanId)
        displayName = try container.decodeIfPresent(String.self, forKey: .displayName) ?? ""
        email = try container.decodeIfPresent(String.self, forKey: .email) ?? ""
        hasEsp32Connected = try container.decodeIfPresent(Bool.self, forKey: .hasEsp32Connected) ?? false
        esp32Name = try container.decodeIfPresent(String.self, forKey: .esp32Name)
        esp32MacAddress = try container.decodeIfPresent(String.self, forKey: .esp32MacAddress)
        joinedAt = try container.decodeIfPresent(String.self, forKey: .joinedAt) ?? ""
        alertsOpened = try container.decodeIfPresent(Int.self, forKey: .alertsOpened) ?? 0
        alertsReceived = try container.decodeIfPresent(Int.self, forKey: .alertsReceived) ?? 0
        lastActiveAt = try container.decodeIfPresent(String.self, forKey: .lastActiveAt)
    }
}

struct InviteGroupDetailResponse: Codable, Equatable {
    let code: String
    let groupName: String
    let description: String
    let uses: Int
    let maxUses: Int
    let expiresAt: String
    var active: Bool
    let activeEsp32Count: Int
    let broadcastsSent: Int
    let averageOpenRatePercent: Int
    let members: [InviteGroupMember]
    let monthlyActivity: [MonthlyActivityPoint]

    private enum CodingKeys: String, CodingKey {
        case code
        case groupName
        case description
        case uses
        case maxUses
        case expiresAt
        case active
        case activeEsp32Count
        case broadcastsSent
        case averageOpenRatePercent
        case members
        case monthlyActivity
    }

    init(
        code: String,
        groupName: String,
        description: String,
        uses: Int,
        maxUses: Int,
        expiresAt: String,
        active: Bool,
        activeEsp32Count: Int,
        broadcastsSent: Int,
        averageOpenRatePercent: Int,
        members: [InviteGroupMember] = [],
        monthlyActivity: [MonthlyActivityPoint] = []
    ) {
        self.code = code
        self.groupName = groupName
        self.description = description
        self.uses = uses
        self.maxUses = maxUses
        self.expiresAt = expiresAt
        self.active = active
        self.activeEsp32Count = activeEsp32Count
        self.broadcastsSent = broadcastsSent
        self.averageOpenRatePercent = averageOpenRatePercent
        self.members = members
        self.monthlyActivity = monthlyActivity
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        code = try container.decode(String.self, forKey: .code)
        groupName = try container.decodeIfPresent(String.self, forKey: .groupName) ?? code
        description = try container.decodeIfPresent(String.self, forKey: .description) ?? ""
        uses = try container.decodeIfPresent(Int.self, forKey: .uses) ?? 0
        maxUses = try container.decodeIfPresent(Int.self, forKey: .maxUses) ?? 0
        expiresAt = try container.decodeIfPresent(String.self, forKey: .expiresAt) ?? ""
        active = try container.decodeIfPresent(Bool.self, forKey: .active) ?? true
        activeEsp32Count = try container.decodeIfPresent(Int.self, forKey: .activeEsp32Count) ?? 0
        broadcastsSent = try container.decodeIfPresent(Int.self, forKey: .broadcastsSent) ?? 0
        averageOpenRatePercent = try container.decodeIfPresent(Int.self, forKey: .averageOpenRatePercent) ?? 0
        members = try container.decodeIfPresent([InviteGroupMember].self, forKey: .members) ?? []
        monthlyActivity = try container.decodeIfPresent([MonthlyActivityPoint].self, forKey: .monthlyActivity) ?? []
    }
}

struct FanRosterEntry: Codable, Equatable, Identifiable {
    let fanId: Int
    let displayName: String
    let hasEsp32Connected: Bool
    let joinedAt: String
    let groupName: String?
    let inviteCode: String?

    var id: Int { fanId }

    private enum CodingKeys: String, CodingKey {
        case fanId
        case displayName
        case hasEsp32Connected
        case joinedAt
        case groupName
        case inviteCode
    }

    init(
        fanId: Int,
        displayName: String,
        hasEsp32Connected: Bool,
        joinedAt: String,
        groupName: String? = nil,
        inviteCode: String? = nil
    ) {
        self.fanId = fanId
        self.displayName = displayName
        self.hasEsp32Connected = hasEsp32Connected
        self.joinedAt = joinedAt
        self.groupName = groupName
        self.inviteCode = inviteCode
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        fanId = try container.decode(Int.self, forKey: .fanId)
        displayName = try container.decodeIfPresent(String.self, forKey: .displayName) ?? ""
        hasEsp32Connected = try container.decodeIfPresent(Bool.self, forKey: .hasEsp32Connected) ?? false
        joinedAt = try container.decodeIfPresent(String.self, forKey: .joinedAt) ?? ""
        groupName = try container.decodeIfPresent(String.self, forKey: .groupName)
        inviteCode = try container.decodeIfPresent(String.self, forKey: .inviteCode)
    }
}

struct ArtistAnalyticsResponse: Codable, Equatable {
    let totalSubscribers: Int
    let activeEsp32Devices: Int
    let broadcastsSent: Int
    let averageOpenRatePercent: Int
    let fans: [FanRosterEntry]
    let monthlyActivity: [MonthlyActivityPoint]
    let groupActivity: [InviteGroupActivity]

    private enum CodingKeys: String, CodingKey {
        case totalSubscribers
        case activeEsp32Devices
        case broadcastsSent
        case averageOpenRatePercent
        case fans
        case monthlyActivity
        case groupActivity
    }

    init(
        totalSubscribers: Int,
        activeEsp32Devices: Int,
        broadcastsSent: Int,
        averageOpenRatePercent: Int,
        fans: [FanRosterEntry] = [],
        monthlyActivity: [MonthlyActivityPoint] = [],
        groupActivity: [InviteGroupActivity] = []
    ) {
        self.totalSubscribers = totalSubscribers
        self.activeEsp32Devices = activeEsp32Devices
        self.broadcastsSent = broadcastsSent
        self.averageOpenRatePercent = averageOpenRatePercent
        self.fans = fans
        self.monthlyActivity = monthlyActivity
        self.groupActivity = groupActivity
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        totalSubscribers = try container.decodeIfPresent(Int.self, forKey: .totalSubscribers) ?? 0
        activeEsp32Devices = try container.decodeIfPresent(Int.self, forKey: .activeEsp32Devices) ?? 0
        broadcastsSent = try container.decodeIfPresent(Int.self, forKey: .broadcastsSent) ?? 0
        averageOpenRatePercent = try container.decodeIfPresent(Int.self, forKey: .averageOpenRatePercent) ?? 0
        fans = try container.decodeIfPresent([FanRosterEntry].self, forKey: .fans) ?? []
        monthlyActivity = try container.decodeIfPresent([MonthlyActivityPoint].self, forKey: .monthlyActivity) ?? []
        groupActivity = try container.decodeIfPresent([InviteGroupActivity].self, forKey: .groupActivity) ?? []
    }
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

struct AdminArtistAnalyticsItem: Codable, Equatable, Identifiable {
    let artistId: Int
    let stageName: String
    let email: String
    let totalSubscribers: Int
    let activeEsp32Devices: Int
    let broadcastsSent: Int
    let averageOpenRatePercent: Int
    let inviteGroupCount: Int
    let monthlyActivity: [MonthlyActivityPoint]
    let groupActivity: [InviteGroupActivity]

    var id: Int { artistId }

    private enum CodingKeys: String, CodingKey {
        case artistId
        case stageName
        case email
        case totalSubscribers
        case activeEsp32Devices
        case broadcastsSent
        case averageOpenRatePercent
        case inviteGroupCount
        case monthlyActivity
        case groupActivity
    }

    init(
        artistId: Int,
        stageName: String,
        email: String,
        totalSubscribers: Int,
        activeEsp32Devices: Int,
        broadcastsSent: Int,
        averageOpenRatePercent: Int,
        inviteGroupCount: Int,
        monthlyActivity: [MonthlyActivityPoint] = [],
        groupActivity: [InviteGroupActivity] = []
    ) {
        self.artistId = artistId
        self.stageName = stageName
        self.email = email
        self.totalSubscribers = totalSubscribers
        self.activeEsp32Devices = activeEsp32Devices
        self.broadcastsSent = broadcastsSent
        self.averageOpenRatePercent = averageOpenRatePercent
        self.inviteGroupCount = inviteGroupCount
        self.monthlyActivity = monthlyActivity
        self.groupActivity = groupActivity
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        artistId = try container.decode(Int.self, forKey: .artistId)
        stageName = try container.decodeIfPresent(String.self, forKey: .stageName) ?? ""
        email = try container.decodeIfPresent(String.self, forKey: .email) ?? ""
        totalSubscribers = try container.decodeIfPresent(Int.self, forKey: .totalSubscribers) ?? 0
        activeEsp32Devices = try container.decodeIfPresent(Int.self, forKey: .activeEsp32Devices) ?? 0
        broadcastsSent = try container.decodeIfPresent(Int.self, forKey: .broadcastsSent) ?? 0
        averageOpenRatePercent = try container.decodeIfPresent(Int.self, forKey: .averageOpenRatePercent) ?? 0
        inviteGroupCount = try container.decodeIfPresent(Int.self, forKey: .inviteGroupCount) ?? 0
        monthlyActivity = try container.decodeIfPresent([MonthlyActivityPoint].self, forKey: .monthlyActivity) ?? []
        groupActivity = try container.decodeIfPresent([InviteGroupActivity].self, forKey: .groupActivity) ?? []
    }
}

struct AdminPlatformAnalytics: Codable, Equatable {
    let totalApprovedArtists: Int
    let totalFans: Int
    let totalBroadcasts: Int
    let totalActiveEsp32s: Int
    let globalOpenRatePercent: Int
    let globalMonthlyActivity: [MonthlyActivityPoint]
    let approvedArtists: [AdminArtistAnalyticsItem]

    private enum CodingKeys: String, CodingKey {
        case totalApprovedArtists
        case totalFans
        case totalBroadcasts
        case totalActiveEsp32s
        case globalOpenRatePercent
        case globalMonthlyActivity
        case approvedArtists
    }

    init(
        totalApprovedArtists: Int,
        totalFans: Int,
        totalBroadcasts: Int,
        totalActiveEsp32s: Int,
        globalOpenRatePercent: Int,
        globalMonthlyActivity: [MonthlyActivityPoint] = [],
        approvedArtists: [AdminArtistAnalyticsItem] = []
    ) {
        self.totalApprovedArtists = totalApprovedArtists
        self.totalFans = totalFans
        self.totalBroadcasts = totalBroadcasts
        self.totalActiveEsp32s = totalActiveEsp32s
        self.globalOpenRatePercent = globalOpenRatePercent
        self.globalMonthlyActivity = globalMonthlyActivity
        self.approvedArtists = approvedArtists
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        totalApprovedArtists = try container.decodeIfPresent(Int.self, forKey: .totalApprovedArtists) ?? 0
        totalFans = try container.decodeIfPresent(Int.self, forKey: .totalFans) ?? 0
        totalBroadcasts = try container.decodeIfPresent(Int.self, forKey: .totalBroadcasts) ?? 0
        totalActiveEsp32s = try container.decodeIfPresent(Int.self, forKey: .totalActiveEsp32s) ?? 0
        globalOpenRatePercent = try container.decodeIfPresent(Int.self, forKey: .globalOpenRatePercent) ?? 0
        globalMonthlyActivity = try container.decodeIfPresent([MonthlyActivityPoint].self, forKey: .globalMonthlyActivity) ?? []
        approvedArtists = try container.decodeIfPresent([AdminArtistAnalyticsItem].self, forKey: .approvedArtists) ?? []
    }
}

struct BleTelemetrySummary: Codable, Equatable {
    let activeNodes: Int
    let disconnectsLast24h: Int
    let writeRetriesLast24h: Int
    let solidOnNodes: Int
    let blinkingNodes: Int
    let recentEvents: [BleTelemetryEvent]
    let platformAnalytics: AdminPlatformAnalytics?

    private enum CodingKeys: String, CodingKey {
        case activeNodes
        case disconnectsLast24h
        case writeRetriesLast24h
        case solidOnNodes
        case blinkingNodes
        case recentEvents
        case platformAnalytics
    }

    init(
        activeNodes: Int,
        disconnectsLast24h: Int,
        writeRetriesLast24h: Int,
        solidOnNodes: Int,
        blinkingNodes: Int,
        recentEvents: [BleTelemetryEvent] = [],
        platformAnalytics: AdminPlatformAnalytics? = nil
    ) {
        self.activeNodes = activeNodes
        self.disconnectsLast24h = disconnectsLast24h
        self.writeRetriesLast24h = writeRetriesLast24h
        self.solidOnNodes = solidOnNodes
        self.blinkingNodes = blinkingNodes
        self.recentEvents = recentEvents
        self.platformAnalytics = platformAnalytics
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        activeNodes = try container.decodeIfPresent(Int.self, forKey: .activeNodes) ?? 0
        disconnectsLast24h = try container.decodeIfPresent(Int.self, forKey: .disconnectsLast24h) ?? 0
        writeRetriesLast24h = try container.decodeIfPresent(Int.self, forKey: .writeRetriesLast24h) ?? 0
        solidOnNodes = try container.decodeIfPresent(Int.self, forKey: .solidOnNodes) ?? 0
        blinkingNodes = try container.decodeIfPresent(Int.self, forKey: .blinkingNodes) ?? 0
        recentEvents = try container.decodeIfPresent([BleTelemetryEvent].self, forKey: .recentEvents) ?? []
        platformAnalytics = try container.decodeIfPresent(AdminPlatformAnalytics.self, forKey: .platformAnalytics)
    }
}
