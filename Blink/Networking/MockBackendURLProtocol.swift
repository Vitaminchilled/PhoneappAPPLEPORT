import Foundation

/// Stateful in-memory backend store covering all 21 Blink API routes with cross-role persistence.
final class MockBackendStore {

    static let shared = MockBackendStore()
    static let demoResetCode = "123456"

    private struct MockAccount {
        let userId: Int
        let username: String
        let email: String
        var password: String
        let role: String
    }

    private let lock = NSLock()
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private var nextUserId = 20
    private var nextNotificationId = 200
    private var nextBroadcastId = 500
    private var nextInviteSuffix = 100

    private var accounts: [MockAccount] = []
    private var fanProfile = FanProfile(fanId: 1, displayName: "Alex Fan", esp32MacAddress: nil, bluetoothName: nil)
    private var notifications: [NotificationItem] = []
    private var subscriptions: [ArtistSummary] = []
    private var inviteCodes: [InviteCodeResponse] = []
    private var inviteCodeToArtist: [String: ArtistSummary] = [:]
    private var fanRoster: [FanRosterEntry] = []
    private var broadcastsSent = 19
    private var verificationQueue: [ArtistVerificationItem] = []
    private var moderationQueue: [ModerationItem] = []
    private var telemetryEvents: [BleTelemetryEvent] = []

    private var activeNodesCount = 94
    private var solidOnNodesCount = 28
    private var blinkingNodesCount = 14

    init() {
        reset()
    }

    func reset() {
        lock.lock()
        defer { lock.unlock() }

        nextUserId = 20
        nextNotificationId = 200
        nextBroadcastId = 500
        nextInviteSuffix = 100
        activeNodesCount = 94
        solidOnNodesCount = 28
        blinkingNodesCount = 14
        broadcastsSent = 19

        accounts = [
            MockAccount(userId: 1, username: "Alex Fan", email: "fan@mock.com", password: "password", role: "FAN"),
            MockAccount(userId: 2, username: "DJ Nova", email: "artist@mock.com", password: "password", role: "ARTIST"),
            MockAccount(userId: 3, username: "Platform Admin", email: "admin@mock.com", password: "password", role: "ADMIN"),
            MockAccount(userId: 5, username: "Solaris Live", email: "solaris@creators.example.com", password: "password", role: "ARTIST"),
            MockAccount(userId: 6, username: "Luna Synth", email: "luna@creators.example.com", password: "password", role: "ARTIST"),
            MockAccount(userId: 11, username: "Maya Chen", email: "maya@fans.example.com", password: "password", role: "FAN")
        ]

        fanProfile = FanProfile(
            fanId: 1,
            displayName: "Alex Fan",
            esp32MacAddress: "AA:BB:CC:11:22:33",
            bluetoothName: "ESP32_Command_Node"
        )

        notifications = [
            NotificationItem(
                notificationId: 101,
                artistId: 2,
                artistName: "DJ Nova",
                title: "Live Studio Stream Starting!",
                message: "DJ Nova just went live with a new modular synth set.",
                linkUrl: "https://example.com/live",
                linkLabel: "Watch Stream",
                createdAt: "2026-12-08 20:15",
                readStatus: false,
                delivered: true
            ),
            NotificationItem(
                notificationId: 102,
                artistId: 4,
                artistName: "Echo Pulse",
                title: "Limited Vinyl Pre-Order Open",
                message: "Echo Pulse dropped 250 signed pressings for subscribers.",
                linkUrl: "https://example.com/vinyl",
                linkLabel: "Pre-Order",
                createdAt: "2026-12-08 18:30",
                readStatus: false,
                delivered: true
            ),
            NotificationItem(
                notificationId: 104,
                artistId: 7,
                artistName: "Midnight Drift",
                title: "Secret Rooftop Set Tonight",
                message: "Midnight Drift is unlocking 40 VIP wristbands at 9 PM.",
                linkUrl: "https://example.com/rooftop",
                linkLabel: "Claim Pass",
                createdAt: "2026-12-08 16:45",
                readStatus: false,
                delivered: true
            ),
            NotificationItem(
                notificationId: 105,
                artistId: 2,
                artistName: "DJ Nova",
                title: "New Analog Synth Pack Released",
                message: "Download 32 studio stems free for Blink subscribers.",
                linkUrl: "https://example.com/stems",
                linkLabel: "Download Pack",
                createdAt: "2026-12-08 11:20",
                readStatus: true,
                delivered: true
            ),
            NotificationItem(
                notificationId: 106,
                artistId: 4,
                artistName: "Echo Pulse",
                title: "Soundcheck Behind-the-Scenes",
                message: "Echo Pulse shared rehearsal photos from Tokyo Dome.",
                linkUrl: nil,
                linkLabel: nil,
                createdAt: "2026-12-07 22:10",
                readStatus: true,
                delivered: true
            ),
            NotificationItem(
                notificationId: 103,
                artistId: 2,
                artistName: "DJ Nova",
                title: "Welcome to Blink ESP32 Alerts",
                message: "Pair your ESP32_Command_Node to blink when artists go live.",
                linkUrl: nil,
                linkLabel: nil,
                createdAt: "2026-12-07 14:00",
                readStatus: true,
                delivered: true
            )
        ]

        subscriptions = [
            ArtistSummary(artistId: 2, stageName: "DJ Nova", bio: "Synthwave & live modular sets", profilePicture: nil, subscribedAt: "2026-10-12"),
            ArtistSummary(artistId: 4, stageName: "Echo Pulse", bio: "Indie electronic duo", profilePicture: nil, subscribedAt: "2026-11-03"),
            ArtistSummary(artistId: 7, stageName: "Midnight Drift", bio: "Deep house & rooftop sessions", profilePicture: nil, subscribedAt: "2026-11-19")
        ]

        inviteCodes = [
            InviteCodeResponse(code: "NOVA-2026", uses: 12, maxUses: 50, expiresAt: "2026-12-31", active: true),
            InviteCodeResponse(code: "VIP-BACKSTAGE", uses: 5, maxUses: 10, expiresAt: "2026-12-20", active: true),
            InviteCodeResponse(code: "BLINK-EARLY", uses: 24, maxUses: 30, expiresAt: "2026-12-28", active: true),
            InviteCodeResponse(code: "SYNTH-CREW", uses: 8, maxUses: 25, expiresAt: "2027-01-15", active: true)
        ]

        inviteCodeToArtist = [
            "NOVA-2026": ArtistSummary(artistId: 2, stageName: "DJ Nova", bio: "Synthwave & live modular sets", profilePicture: nil, subscribedAt: "2026-12-08"),
            "SOLAR-2026": ArtistSummary(artistId: 5, stageName: "Solaris Live", bio: "Ambient guitar & analog visuals", profilePicture: nil, subscribedAt: "2026-12-08"),
            "LUNA-VIP": ArtistSummary(artistId: 6, stageName: "Luna Synth", bio: "Dream pop & midnight sessions", profilePicture: nil, subscribedAt: "2026-12-08"),
            "KAI-LIVE": ArtistSummary(artistId: 8, stageName: "Kai Horizon", bio: "Melodic techno & laser lighting", profilePicture: nil, subscribedAt: "2026-12-08"),
            "AURORA-99": ArtistSummary(artistId: 9, stageName: "Aurora Bass", bio: "Future bass & drum pads", profilePicture: nil, subscribedAt: "2026-12-08")
        ]

        fanRoster = [
            FanRosterEntry(fanId: 1, displayName: "Alex Fan", hasEsp32Connected: true, joinedAt: "2026-10-12"),
            FanRosterEntry(fanId: 11, displayName: "Maya Chen", hasEsp32Connected: true, joinedAt: "2026-10-20"),
            FanRosterEntry(fanId: 12, displayName: "Jordan Lee", hasEsp32Connected: false, joinedAt: "2026-11-05"),
            FanRosterEntry(fanId: 13, displayName: "Samira Patel", hasEsp32Connected: true, joinedAt: "2026-11-28"),
            FanRosterEntry(fanId: 14, displayName: "Liam Brooks", hasEsp32Connected: true, joinedAt: "2026-12-01"),
            FanRosterEntry(fanId: 15, displayName: "Chloe Rivera", hasEsp32Connected: true, joinedAt: "2026-12-03"),
            FanRosterEntry(fanId: 16, displayName: "Devon Park", hasEsp32Connected: false, joinedAt: "2026-12-05"),
            FanRosterEntry(fanId: 17, displayName: "Nadia Kim", hasEsp32Connected: true, joinedAt: "2026-12-07")
        ]

        verificationQueue = [
            ArtistVerificationItem(artistId: 5, stageName: "Solaris Live", email: "solaris@creators.example.com", status: "PENDING", submittedAt: "2026-12-08 09:10"),
            ArtistVerificationItem(artistId: 6, stageName: "Luna Synth", email: "luna@creators.example.com", status: "PENDING", submittedAt: "2026-12-08 11:45"),
            ArtistVerificationItem(artistId: 8, stageName: "Kai Horizon", email: "kai@creators.example.com", status: "PENDING", submittedAt: "2026-12-08 14:20"),
            ArtistVerificationItem(artistId: 9, stageName: "Aurora Bass", email: "aurora@creators.example.com", status: "PENDING", submittedAt: "2026-12-08 16:05"),
            ArtistVerificationItem(artistId: 2, stageName: "DJ Nova", email: "artist@mock.com", status: "APPROVED", submittedAt: "2026-10-01 16:00"),
            ArtistVerificationItem(artistId: 10, stageName: "Static Wave", email: "static@creators.example.com", status: "REVOKED", submittedAt: "2026-11-12 13:15")
        ]

        moderationQueue = [
            ModerationItem(itemId: 301, artistName: "Neon Beats", title: "Flash Sale Spam Link", reason: "Reported for repetitive promotional links", reportedAt: "2026-12-08 17:20"),
            ModerationItem(itemId: 302, artistName: "Static Wave", title: "Unverified Giveaway URL", reason: "External URL failed safety check", reportedAt: "2026-12-08 19:05"),
            ModerationItem(itemId: 303, artistName: "Bassline Bot", title: "Mass Blink LED Flood", reason: "Triggered 12 rapid alert broadcasts in 5 minutes", reportedAt: "2026-12-08 20:10"),
            ModerationItem(itemId: 304, artistName: "Glitch Promo", title: "Misleading Concert Ticket Link", reason: "Flagged by 6 fans for broken checkout domain", reportedAt: "2026-12-08 21:02")
        ]

        telemetryEvents = [
            BleTelemetryEvent(macAddress: "AA:BB:CC:11:22:33", eventType: "CONNECTED", timestamp: "2026-12-08 21:55"),
            BleTelemetryEvent(macAddress: "AA:BB:CC:11:22:33", eventType: "HEARTBEAT_OK", timestamp: "2026-12-08 21:58"),
            BleTelemetryEvent(macAddress: "DD:EE:FF:44:55:66", eventType: "STATE_ON_ACK", timestamp: "2026-12-08 21:59"),
            BleTelemetryEvent(macAddress: "11:22:33:77:88:99", eventType: "RECONNECT_BACKOFF", timestamp: "2026-12-08 22:01"),
            BleTelemetryEvent(macAddress: "AA:BB:CC:11:22:33", eventType: "STATE_BLINK_ACK", timestamp: "2026-12-08 22:04"),
            BleTelemetryEvent(macAddress: "44:55:66:AA:BB:01", eventType: "CONNECTED", timestamp: "2026-12-08 22:06"),
            BleTelemetryEvent(macAddress: "44:55:66:AA:BB:01", eventType: "HEARTBEAT_OK", timestamp: "2026-12-08 22:09"),
            BleTelemetryEvent(macAddress: "77:88:99:CC:DD:02", eventType: "WRITE_RETRY_SUCCESS", timestamp: "2026-12-08 22:11"),
            BleTelemetryEvent(macAddress: "AA:BB:CC:11:22:33", eventType: "STATE_OFF_ACK", timestamp: "2026-12-08 22:14"),
            BleTelemetryEvent(macAddress: "22:33:44:EE:FF:05", eventType: "STATE_BLINK_ACK", timestamp: "2026-12-08 22:18")
        ]
    }

    func handle(method: String, rawPath: String, bodyData: Data?) -> (Int, Data) {
        lock.lock()
        defer { lock.unlock() }

        let upperMethod = method.uppercased()
        let path = normalizePath(rawPath)

        // MARK: Auth
        if upperMethod == "POST" && path == "/auth/login" {
            return handleLogin(bodyData)
        }
        if upperMethod == "POST" && path == "/auth/register" {
            return handleRegister(bodyData)
        }
        if upperMethod == "POST" && path == "/auth/forgot-password" {
            return handleForgotPassword(bodyData)
        }
        if upperMethod == "POST" && path == "/auth/reset-password" {
            return handleResetPassword(bodyData)
        }

        // MARK: Fan Profile & ESP32
        if upperMethod == "GET" && path == "/fan/profile" {
            return respond(200, fanProfile)
        }
        if upperMethod == "PUT" && path == "/fan/profile/esp32" {
            guard let req = decode(Esp32UpdateRequest.self, from: bodyData) else {
                return respond(400, MessageResponse(message: "Invalid ESP32 update payload"))
            }
            let wasUnpaired = (fanProfile.esp32MacAddress ?? "").isEmpty
            fanProfile.esp32MacAddress = req.macAddress
            fanProfile.bluetoothName = req.bluetoothName
            if wasUnpaired { activeNodesCount += 1 }
            telemetryEvents.insert(BleTelemetryEvent(macAddress: req.macAddress, eventType: "DEVICE_PAIRED", timestamp: "Just now"), at: 0)
            return respond(200, fanProfile)
        }
        if upperMethod == "DELETE" && path == "/fan/profile/esp32" {
            let oldMac = fanProfile.esp32MacAddress ?? "UNKNOWN"
            if let existing = fanProfile.esp32MacAddress, !existing.isEmpty, activeNodesCount > 0 {
                activeNodesCount -= 1
            }
            fanProfile.esp32MacAddress = nil
            fanProfile.bluetoothName = nil
            telemetryEvents.insert(BleTelemetryEvent(macAddress: oldMac, eventType: "DEVICE_UNPAIRED", timestamp: "Just now"), at: 0)
            return respond(200, MessageResponse(message: "ESP32 unpaired"))
        }

        // MARK: Fan Notifications
        if upperMethod == "GET" && path == "/fan/notifications" {
            return respond(200, notifications)
        }
        if upperMethod == "PUT", let id = matchIntSegment(path, prefix: "/fan/notifications/", suffix: "/read") {
            if let idx = notifications.firstIndex(where: { $0.notificationId == id }) {
                notifications[idx].readStatus = true
                return respond(200, MessageResponse(message: "Marked as read"))
            }
            return respond(404, MessageResponse(message: "Notification not found"))
        }

        // MARK: Fan Subscriptions
        if upperMethod == "GET" && path == "/fan/subscriptions" {
            return respond(200, subscriptions)
        }
        if upperMethod == "POST" && path == "/fan/subscriptions/join" {
            return handleJoinWithInviteCode(bodyData)
        }
        if upperMethod == "DELETE", let artistId = matchIntSegment(path, prefix: "/fan/subscriptions/", suffix: "") {
            subscriptions.removeAll { $0.artistId == artistId }
            notifications.removeAll { $0.artistId == artistId && !$0.readStatus }
            return respond(200, MessageResponse(message: "Unsubscribed"))
        }

        // MARK: Artist Dashboard
        if upperMethod == "POST" && path == "/artist/notifications/broadcast" {
            return handleBroadcast(bodyData)
        }
        if upperMethod == "POST" && path == "/artist/invite-codes" {
            return handleCreateInviteCode(bodyData)
        }
        if upperMethod == "GET" && path == "/artist/invite-codes" {
            return respond(200, inviteCodes)
        }
        if upperMethod == "GET" && path == "/artist/analytics" {
            let activeDevices = fanRoster.filter(\.hasEsp32Connected).count + 88
            let summary = ArtistAnalyticsResponse(
                totalSubscribers: fanRoster.count + 140,
                activeEsp32Devices: activeDevices,
                broadcastsSent: broadcastsSent,
                averageOpenRatePercent: 86,
                fans: fanRoster
            )
            return respond(200, summary)
        }

        // MARK: Admin Dashboard
        if upperMethod == "GET" && path == "/admin/artists/pending" {
            return respond(200, verificationQueue)
        }
        if upperMethod == "PATCH", let artistId = matchIntSegment(path, prefix: "/admin/artists/", suffix: "/verify") {
            return handleVerifyArtist(artistId: artistId, bodyData: bodyData)
        }
        if upperMethod == "GET" && path == "/admin/moderation" {
            return respond(200, moderationQueue)
        }
        if upperMethod == "POST", let itemId = matchIntSegment(path, prefix: "/admin/moderation/", suffix: "/action") {
            return handleModerationAction(itemId: itemId, bodyData: bodyData)
        }
        if upperMethod == "GET" && path == "/admin/telemetry/ble" {
            let summary = BleTelemetrySummary(
                activeNodes: activeNodesCount,
                disconnectsLast24h: 6,
                writeRetriesLast24h: 11,
                solidOnNodes: solidOnNodesCount,
                blinkingNodes: blinkingNodesCount,
                recentEvents: Array(telemetryEvents.prefix(20))
            )
            return respond(200, summary)
        }

        return respond(404, MessageResponse(message: "No mock handler for \(upperMethod) \(path)"))
    }

    // MARK: - Route Handlers

    private func handleLogin(_ bodyData: Data?) -> (Int, Data) {
        guard let req = decode(LoginRequest.self, from: bodyData) else {
            return respond(400, MessageResponse(message: "Invalid login payload"))
        }
        let email = req.email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let account = accounts.first(where: {
            $0.email.caseInsensitiveCompare(email) == .orderedSame && $0.password == req.password
        }) else {
            return respond(401, MessageResponse(message: "Invalid email or password"))
        }
        let token = "mock_\(account.role.lowercased())_token_\(account.userId)"
        return respond(200, LoginResponse(token: token, userId: account.userId, role: account.role))
    }

    private func handleRegister(_ bodyData: Data?) -> (Int, Data) {
        guard let req = decode(RegisterRequest.self, from: bodyData) else {
            return respond(400, MessageResponse(message: "Invalid registration payload"))
        }
        let email = req.email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !email.isEmpty, !req.password.isEmpty else {
            return respond(400, MessageResponse(message: "Email and password are required"))
        }
        if accounts.contains(where: { $0.email.caseInsensitiveCompare(email) == .orderedSame }) {
            return respond(409, MessageResponse(message: "An account with this email already exists"))
        }
        let trimmedRole = req.role.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let role = trimmedRole.isEmpty ? "FAN" : trimmedRole
        let trimmedUsername = req.username.trimmingCharacters(in: .whitespacesAndNewlines)
        let username = trimmedUsername.isEmpty ? "New User" : trimmedUsername
        let newAccount = MockAccount(
            userId: nextUserId,
            username: username,
            email: email,
            password: req.password,
            role: role
        )
        nextUserId += 1
        accounts.append(newAccount)

        if role == "ARTIST" {
            verificationQueue.insert(
                ArtistVerificationItem(
                    artistId: newAccount.userId,
                    stageName: newAccount.username,
                    email: newAccount.email,
                    status: "PENDING",
                    submittedAt: "Just now"
                ),
                at: 0
            )
        } else if role == "FAN" {
            fanRoster.insert(
                FanRosterEntry(
                    fanId: newAccount.userId,
                    displayName: newAccount.username,
                    hasEsp32Connected: false,
                    joinedAt: "Just now"
                ),
                at: 0
            )
        }
        let token = "mock_\(role.lowercased())_token_\(newAccount.userId)"
        return respond(200, LoginResponse(token: token, userId: newAccount.userId, role: role))
    }

    private func handleForgotPassword(_ bodyData: Data?) -> (Int, Data) {
        guard let req = decode(ForgotPasswordRequest.self, from: bodyData) else {
            return respond(400, MessageResponse(message: "Invalid forgot password payload"))
        }
        let email = req.email.trimmingCharacters(in: .whitespacesAndNewlines)
        return respond(200, MessageResponse(message: "Reset code sent to \(email) (Demo code: \(Self.demoResetCode))"))
    }

    private func handleResetPassword(_ bodyData: Data?) -> (Int, Data) {
        guard let req = decode(ResetPasswordRequest.self, from: bodyData) else {
            return respond(400, MessageResponse(message: "Invalid reset password payload"))
        }
        if req.resetCode.trimmingCharacters(in: .whitespacesAndNewlines) != Self.demoResetCode {
            return respond(400, MessageResponse(message: "Invalid reset code (try \(Self.demoResetCode))"))
        }
        let email = req.email.trimmingCharacters(in: .whitespacesAndNewlines)
        if let idx = accounts.firstIndex(where: { $0.email.caseInsensitiveCompare(email) == .orderedSame }) {
            accounts[idx].password = req.newPassword
        }
        return respond(200, MessageResponse(message: "Password updated successfully"))
    }

    private func handleJoinWithInviteCode(_ bodyData: Data?) -> (Int, Data) {
        guard let req = decode(InviteCodeRequest.self, from: bodyData) else {
            return respond(400, MessageResponse(message: "Invalid invite code payload"))
        }
        let normalized = req.inviteCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard let matchedArtist = inviteCodeToArtist[normalized] else {
            return respond(404, MessageResponse(message: "Invalid invite code"))
        }

        if subscriptions.contains(where: { $0.artistId == matchedArtist.artistId }) {
            return respond(200, MessageResponse(message: "Already subscribed to \(matchedArtist.stageName)"))
        }

        if let idx = inviteCodes.firstIndex(where: { $0.code.caseInsensitiveCompare(normalized) == .orderedSame }) {
            if !inviteCodes[idx].active || inviteCodes[idx].uses >= inviteCodes[idx].maxUses {
                return respond(400, MessageResponse(message: "Invite code has expired or reached max uses"))
            }
            inviteCodes[idx].uses += 1
            if inviteCodes[idx].uses >= inviteCodes[idx].maxUses {
                inviteCodes[idx].active = false
            }
        }

        subscriptions.insert(matchedArtist, at: 0)
        return respond(200, MessageResponse(message: "Joined \(matchedArtist.stageName)"))
    }

    private func handleBroadcast(_ bodyData: Data?) -> (Int, Data) {
        guard let req = decode(BroadcastRequest.self, from: bodyData) else {
            return respond(400, MessageResponse(message: "Invalid broadcast payload"))
        }
        broadcastsSent += 1
        let mode = req.ledMode.uppercased()
        switch mode {
        case "BLINK": blinkingNodesCount += 1
        case "SOLID_ON": solidOnNodesCount += 1
        case "OFF": if blinkingNodesCount > 0 { blinkingNodesCount -= 1 }
        default: break
        }

        let newNotif = NotificationItem(
            notificationId: nextNotificationId,
            artistId: 2,
            artistName: "DJ Nova",
            title: req.title,
            message: req.message,
            linkUrl: req.linkUrl,
            linkLabel: req.linkLabel,
            createdAt: "Just now",
            readStatus: false,
            delivered: true
        )
        nextNotificationId += 1
        notifications.insert(newNotif, at: 0)
        telemetryEvents.insert(
            BleTelemetryEvent(
                macAddress: fanProfile.esp32MacAddress ?? "AA:BB:CC:11:22:33",
                eventType: "BROADCAST_\(mode)",
                timestamp: "Just now"
            ),
            at: 0
        )

        let id = nextBroadcastId
        nextBroadcastId += 1
        return respond(
            200,
            BroadcastResponse(broadcastId: id, recipientCount: fanRoster.count + 140, status: "SENT")
        )
    }

    private func handleCreateInviteCode(_ bodyData: Data?) -> (Int, Data) {
        guard let req = decode(CreateInviteCodeRequest.self, from: bodyData) else {
            return respond(400, MessageResponse(message: "Invalid invite code request"))
        }
        let code = "NOVA-\(nextInviteSuffix)"
        nextInviteSuffix += 1
        let expiryDate = Calendar.current.date(byAdding: .day, value: max(1, req.expiresInDays), to: Date()) ?? Date()
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        let expiresAt = formatter.string(from: expiryDate)
        let created = InviteCodeResponse(
            code: code,
            uses: 0,
            maxUses: max(1, req.maxUses),
            expiresAt: expiresAt,
            active: true
        )
        inviteCodes.insert(created, at: 0)
        inviteCodeToArtist[code] = ArtistSummary(
            artistId: 2,
            stageName: "DJ Nova",
            bio: "Synthwave & live modular sets",
            profilePicture: nil,
            subscribedAt: "2026-12-08"
        )
        return respond(200, created)
    }

    private func handleVerifyArtist(artistId: Int, bodyData: Data?) -> (Int, Data) {
        guard let req = decode(VerifyArtistRequest.self, from: bodyData) else {
            return respond(400, MessageResponse(message: "Invalid verification request"))
        }
        guard let idx = verificationQueue.firstIndex(where: { $0.artistId == artistId }) else {
            return respond(404, MessageResponse(message: "Artist not found"))
        }
        verificationQueue[idx].status = req.approved ? "APPROVED" : "REVOKED"
        telemetryEvents.insert(
            BleTelemetryEvent(
                macAddress: "ADMIN-AUDIT",
                eventType: req.approved ? "ARTIST_\(artistId)_APPROVED" : "ARTIST_\(artistId)_REVOKED",
                timestamp: "Just now"
            ),
            at: 0
        )
        return respond(200, verificationQueue[idx])
    }

    private func handleModerationAction(itemId: Int, bodyData: Data?) -> (Int, Data) {
        guard let req = decode(ModerationActionRequest.self, from: bodyData) else {
            return respond(400, MessageResponse(message: "Invalid moderation request"))
        }
        let action = req.action.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard action == "DISMISS" || action == "REMOVE" else {
            return respond(400, MessageResponse(message: "Unsupported moderation action: \(req.action)"))
        }
        guard let target = moderationQueue.first(where: { $0.itemId == itemId }) else {
            return respond(404, MessageResponse(message: "Moderation item not found"))
        }
        moderationQueue.removeAll { $0.itemId == itemId }
        if action == "REMOVE" {
            notifications.removeAll { $0.title.caseInsensitiveCompare(target.title) == .orderedSame }
        }
        telemetryEvents.insert(
            BleTelemetryEvent(
                macAddress: "ADMIN-MOD",
                eventType: "MOD_\(itemId)_\(action)",
                timestamp: "Just now"
            ),
            at: 0
        )
        return respond(200, MessageResponse(message: "Moderation action \(action) applied"))
    }

    // MARK: - Helpers

    private func normalizePath(_ rawPath: String) -> String {
        let stripped: String
        if rawPath.hasPrefix("/prod/") {
            stripped = String(rawPath.dropFirst("/prod".count))
        } else {
            stripped = rawPath
        }
        var normalized = stripped.hasPrefix("/") ? stripped : "/\(stripped)"
        if normalized.count > 1 && normalized.hasSuffix("/") {
            normalized.removeLast()
        }
        return normalized
    }

    private func matchIntSegment(_ path: String, prefix: String, suffix: String) -> Int? {
        guard path.hasPrefix(prefix), path.hasSuffix(suffix) else { return nil }
        let start = path.index(path.startIndex, offsetBy: prefix.count)
        let end = path.index(path.endIndex, offsetBy: -suffix.count)
        guard start < end else { return nil }
        let slice = String(path[start..<end])
        guard !slice.contains("/") else { return nil }
        return Int(slice)
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data?) -> T? {
        guard let data, !data.isEmpty else { return nil }
        return try? decoder.decode(type, from: data)
    }

    private func respond<T: Encodable>(_ statusCode: Int, _ payload: T) -> (Int, Data) {
        let data = (try? encoder.encode(payload)) ?? Data("{}".utf8)
        return (statusCode, data)
    }
}

/// Custom URLProtocol intercepting `URLSession` calls while `ApiClient.shared.isUsingMockBackend()` is true.
final class MockBackendURLProtocol: URLProtocol {

    static let mockModePropertyKey = "com.vitaminchilled.blink.mockMode"

    override class func canInit(with request: URLRequest) -> Bool {
        if let explicit = URLProtocol.property(forKey: mockModePropertyKey, in: request) as? Bool {
            return explicit
        }
        return ApiClient.shared.isUsingMockBackend()
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let url = request.url else {
            client?.urlProtocol(self, didFailWithError: ApiError.invalidURL)
            return
        }

        let bodyData = request.httpBody ?? Self.readBodyStream(request.httpBodyStream)
        let (statusCode, responseData) = MockBackendStore.shared.handle(
            method: request.httpMethod ?? "GET",
            rawPath: url.path,
            bodyData: bodyData
        )

        guard let httpResponse = HTTPURLResponse(
            url: url,
            statusCode: statusCode,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "application/json; charset=utf-8"]
        ) else {
            client?.urlProtocol(self, didFailWithError: ApiError.networkError("Unable to construct HTTP response."))
            return
        }

        client?.urlProtocol(self, didReceive: httpResponse, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: responseData)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    private static func readBodyStream(_ stream: InputStream?) -> Data? {
        guard let stream else { return nil }
        stream.open()
        defer { stream.close() }
        var data = Data()
        let bufferSize = 4096
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { buffer.deallocate() }
        while stream.hasBytesAvailable {
            let read = stream.read(buffer, maxLength: bufferSize)
            if read > 0 {
                data.append(buffer, count: read)
            } else {
                break
            }
        }
        return data.isEmpty ? nil : data
    }
}
