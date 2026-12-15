import Foundation

/// Stateful in-memory backend store covering all Blink API routes with cross-role persistence,
/// invite group management, targeted broadcasts, and rich multi-month analytics.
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

    private var nextUserId = 40
    private var nextNotificationId = 300
    private var nextBroadcastId = 600
    private var nextInviteSuffix = 100

    private var accounts: [MockAccount] = []
    private var fanProfile = FanProfile(fanId: 1, displayName: "Alex Fan", esp32MacAddress: nil, bluetoothName: nil)
    private var notifications: [NotificationItem] = []
    private var subscriptions: [ArtistSummary] = []
    private var inviteCodes: [InviteCodeResponse] = []
    private var inviteCodeToArtist: [String: ArtistSummary] = [:]
    private var inviteGroupMembers: [String: [InviteGroupMember]] = [:]
    private var inviteGroupMonthlyActivity: [String: [MonthlyActivityPoint]] = [:]
    private var fanJoinedCodes: Set<String> = []
    private var fanRoster: [FanRosterEntry] = []
    private var artistMonthlyActivity: [MonthlyActivityPoint] = []
    private var broadcastsSent = 60
    private var verificationQueue: [ArtistVerificationItem] = []
    private var moderationQueue: [ModerationItem] = []
    private var telemetryEvents: [BleTelemetryEvent] = []

    private var activeNodesCount = 248
    private var solidOnNodesCount = 64
    private var blinkingNodesCount = 42

    init() {
        reset()
    }

    func reset() {
        lock.lock()
        defer { lock.unlock() }

        nextUserId = 40
        nextNotificationId = 300
        nextBroadcastId = 600
        nextInviteSuffix = 100
        activeNodesCount = 248
        solidOnNodesCount = 64
        blinkingNodesCount = 42
        broadcastsSent = 60

        accounts = [
            MockAccount(userId: 1, username: "Alex Fan", email: "fan@mock.com", password: "password", role: "FAN"),
            MockAccount(userId: 2, username: "DJ Nova", email: "artist@mock.com", password: "password", role: "ARTIST"),
            MockAccount(userId: 3, username: "Platform Admin", email: "admin@mock.com", password: "password", role: "ADMIN"),
            MockAccount(userId: 4, username: "Echo Pulse", email: "echo@creators.example.com", password: "password", role: "ARTIST"),
            MockAccount(userId: 5, username: "Solaris Live", email: "solaris@creators.example.com", password: "password", role: "ARTIST"),
            MockAccount(userId: 6, username: "Luna Synth", email: "luna@creators.example.com", password: "password", role: "ARTIST"),
            MockAccount(userId: 7, username: "Midnight Drift", email: "drift@creators.example.com", password: "password", role: "ARTIST"),
            MockAccount(userId: 8, username: "Kai Horizon", email: "kai@creators.example.com", password: "password", role: "ARTIST"),
            MockAccount(userId: 9, username: "Aurora Bass", email: "aurora@creators.example.com", password: "password", role: "ARTIST"),
            MockAccount(userId: 10, username: "Velvet Circuit", email: "velvet@creators.example.com", password: "password", role: "ARTIST"),
            MockAccount(userId: 21, username: "Prism Echo", email: "prism@creators.example.com", password: "password", role: "ARTIST"),
            MockAccount(userId: 22, username: "Koda Waves", email: "koda@creators.example.com", password: "password", role: "ARTIST"),
            MockAccount(userId: 11, username: "Maya Chen", email: "maya@fans.example.com", password: "password", role: "FAN"),
            MockAccount(userId: 12, username: "Jordan Lee", email: "jordan.lee@fans.example.com", password: "password", role: "FAN")
        ]

        fanProfile = FanProfile(
            fanId: 1,
            displayName: "Alex Fan",
            esp32MacAddress: "AA:BB:CC:11:22:33",
            bluetoothName: "ESP32_Command_Node"
        )

        fanJoinedCodes = [
            "NOVA-2026",
            "VIP-BACKSTAGE",
            "TOUR-NYC",
            "ECHO-VINYL",
            "DRIFT-VIP",
            "VELVET-LIVE",
            "PRISM-CLUB"
        ]

        notifications = [
            // Visible to seeded Alex Fan (12 alerts: 5 unread, 7 read)
            NotificationItem(
                notificationId: 101,
                artistId: 2,
                artistName: "DJ Nova",
                groupName: nil,
                inviteCode: nil,
                title: "Live Studio Stream Starting!",
                message: "DJ Nova just went live with a 90-minute modular synth session.",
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
                groupName: "Vinyl Collectors",
                inviteCode: "ECHO-VINYL",
                title: "Limited Vinyl Pre-Order Open",
                message: "Echo Pulse dropped 250 signed pressings exclusively for Vinyl Collectors.",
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
                groupName: "Rooftop Insiders",
                inviteCode: "DRIFT-VIP",
                title: "Secret Rooftop Set Tonight",
                message: "Midnight Drift is unlocking 40 VIP wristbands at 9 PM sharp.",
                linkUrl: "https://example.com/rooftop",
                linkLabel: "Claim Pass",
                createdAt: "2026-12-08 16:45",
                readStatus: false,
                delivered: true
            ),
            NotificationItem(
                notificationId: 107,
                artistId: 2,
                artistName: "DJ Nova",
                groupName: "NYC Tour Pop-Up",
                inviteCode: "TOUR-NYC",
                title: "Brooklyn Pop-Up Doors Moving Up",
                message: "NYC Tour Pop-Up early entry now starts at 7:15 PM at Warehouse 9.",
                linkUrl: "https://example.com/nyc-popup",
                linkLabel: "View Map",
                createdAt: "2026-12-08 15:20",
                readStatus: false,
                delivered: true
            ),
            NotificationItem(
                notificationId: 108,
                artistId: 2,
                artistName: "DJ Nova",
                groupName: "VIP Backstage",
                inviteCode: "VIP-BACKSTAGE",
                title: "Soundcheck Pass QR Ready",
                message: "Your VIP Backstage check-in code is live—bring your Blink node for light sync.",
                linkUrl: "https://example.com/vip-checkin",
                linkLabel: "Open Pass",
                createdAt: "2026-12-08 13:50",
                readStatus: false,
                delivered: true
            ),
            NotificationItem(
                notificationId: 105,
                artistId: 2,
                artistName: "DJ Nova",
                groupName: "VIP Backstage",
                inviteCode: "VIP-BACKSTAGE",
                title: "New Analog Synth Pack Released",
                message: "Download 32 studio stems free for VIP Backstage members.",
                linkUrl: "https://example.com/stems",
                linkLabel: "Download Pack",
                createdAt: "2026-12-08 11:20",
                readStatus: true,
                delivered: true
            ),
            NotificationItem(
                notificationId: 109,
                artistId: 10,
                artistName: "Velvet Circuit",
                groupName: "Analog Lounge",
                inviteCode: "VELVET-LIVE",
                title: "Warm Tape Session Replay",
                message: "Velvet Circuit uploaded last night's full reel-to-reel performance.",
                linkUrl: "https://example.com/velvet-tape",
                linkLabel: "Listen Now",
                createdAt: "2026-12-08 09:40",
                readStatus: true,
                delivered: true
            ),
            NotificationItem(
                notificationId: 110,
                artistId: 21,
                artistName: "Prism Echo",
                groupName: "Hologram Sessions",
                inviteCode: "PRISM-CLUB",
                title: "Hologram Stage Lighting Test",
                message: "Prism Echo synced 60+ ESP32 nodes during rehearsal—clip inside.",
                linkUrl: "https://example.com/prism-clip",
                linkLabel: "Watch Clip",
                createdAt: "2026-12-08 08:15",
                readStatus: true,
                delivered: true
            ),
            NotificationItem(
                notificationId: 106,
                artistId: 4,
                artistName: "Echo Pulse",
                groupName: "Vinyl Collectors",
                inviteCode: "ECHO-VINYL",
                title: "Soundcheck Behind-the-Scenes",
                message: "Echo Pulse shared rehearsal photos from Tokyo Dome.",
                linkUrl: nil,
                linkLabel: nil,
                createdAt: "2026-12-07 22:10",
                readStatus: true,
                delivered: true
            ),
            NotificationItem(
                notificationId: 111,
                artistId: 4,
                artistName: "Echo Pulse",
                groupName: nil,
                inviteCode: nil,
                title: "2027 World Tour Dates Announced",
                message: "Echo Pulse announced 18 cities across North America, Europe & Japan.",
                linkUrl: "https://example.com/echo-tour",
                linkLabel: "See Dates",
                createdAt: "2026-12-07 19:00",
                readStatus: true,
                delivered: true
            ),
            NotificationItem(
                notificationId: 112,
                artistId: 7,
                artistName: "Midnight Drift",
                groupName: "Rooftop Insiders",
                inviteCode: "DRIFT-VIP",
                title: "Afterhours Mix Vol. 4",
                message: "Stream the unreleased 45-minute rooftop warm-up set.",
                linkUrl: "https://example.com/drift-mix",
                linkLabel: "Play Mix",
                createdAt: "2026-12-07 16:30",
                readStatus: true,
                delivered: true
            ),
            NotificationItem(
                notificationId: 103,
                artistId: 2,
                artistName: "DJ Nova",
                groupName: "Main Fan Club",
                inviteCode: "NOVA-2026",
                title: "Welcome to Blink ESP32 Alerts",
                message: "Pair your ESP32_Command_Node to blink when artists go live.",
                linkUrl: nil,
                linkLabel: nil,
                createdAt: "2026-12-07 14:00",
                readStatus: true,
                delivered: true
            ),
            // Group-locked alerts that unlock when the fan redeems these invite codes
            NotificationItem(
                notificationId: 113,
                artistId: 2,
                artistName: "DJ Nova",
                groupName: "Early Bird Crew",
                inviteCode: "BLINK-EARLY",
                title: "Early Bird Tour Presale Password",
                message: "Use code BLINK2026 at noon for floor tickets before general sale.",
                linkUrl: "https://example.com/presale",
                linkLabel: "Get Tickets",
                createdAt: "2026-12-08 12:00",
                readStatus: false,
                delivered: true
            ),
            NotificationItem(
                notificationId: 114,
                artistId: 2,
                artistName: "DJ Nova",
                groupName: "Modular Synth Crew",
                inviteCode: "SYNTH-CREW",
                title: "Eurorack Patch Notes + WAV Stems",
                message: "Complete signal routing diagram from last Friday's studio livestream.",
                linkUrl: "https://example.com/patch-notes",
                linkLabel: "Download PDF",
                createdAt: "2026-12-07 18:10",
                readStatus: false,
                delivered: true
            ),
            NotificationItem(
                notificationId: 115,
                artistId: 2,
                artistName: "DJ Nova",
                groupName: "Afterhours Radio Club",
                inviteCode: "AFTERHOURS-FM",
                title: "Midnight FM Listener Call-In",
                message: "Afterhours Radio Club members can queue live track requests tonight.",
                linkUrl: "https://example.com/afterhours",
                linkLabel: "Request Track",
                createdAt: "2026-12-08 21:10",
                readStatus: false,
                delivered: true
            ),
            NotificationItem(
                notificationId: 116,
                artistId: 5,
                artistName: "Solaris Live",
                groupName: "Solaris Launch Squad",
                inviteCode: "SOLAR-2026",
                title: "Solaris Ambient Visuals Premiere",
                message: "Launch Squad members get front-row stream access at 10 PM.",
                linkUrl: "https://example.com/solaris-premiere",
                linkLabel: "Join Premiere",
                createdAt: "2026-12-08 17:40",
                readStatus: false,
                delivered: true
            )
        ]

        subscriptions = [
            ArtistSummary(
                artistId: 2,
                stageName: "DJ Nova",
                bio: "Synthwave & live modular sets",
                profilePicture: nil,
                subscribedAt: "2026-10-12",
                inviteCode: "VIP-BACKSTAGE",
                groupName: "VIP Backstage",
                groupDescription: "Backstage passes, soundcheck drops & private vinyl pressings",
                groupMemberCount: 14
            ),
            ArtistSummary(
                artistId: 4,
                stageName: "Echo Pulse",
                bio: "Indie electronic duo",
                profilePicture: nil,
                subscribedAt: "2026-11-03",
                inviteCode: "ECHO-VINYL",
                groupName: "Vinyl Collectors",
                groupDescription: "Signed vinyl pre-orders & Tokyo Dome rehearsal exclusives",
                groupMemberCount: 42
            ),
            ArtistSummary(
                artistId: 7,
                stageName: "Midnight Drift",
                bio: "Deep house & rooftop sessions",
                profilePicture: nil,
                subscribedAt: "2026-11-19",
                inviteCode: "DRIFT-VIP",
                groupName: "Rooftop Insiders",
                groupDescription: "Secret rooftop sets & late-night VIP wristbands",
                groupMemberCount: 31
            ),
            ArtistSummary(
                artistId: 10,
                stageName: "Velvet Circuit",
                bio: "Analog tape loops & lo-fi synth jazz",
                profilePicture: nil,
                subscribedAt: "2026-11-26",
                inviteCode: "VELVET-LIVE",
                groupName: "Analog Lounge",
                groupDescription: "Private tape-session recordings & intimate listening rooms",
                groupMemberCount: 28
            ),
            ArtistSummary(
                artistId: 21,
                stageName: "Prism Echo",
                bio: "Audiovisual synthpop & synced stage LEDs",
                profilePicture: nil,
                subscribedAt: "2026-12-02",
                inviteCode: "PRISM-CLUB",
                groupName: "Hologram Sessions",
                groupDescription: "Live stage lighting sync tests & pre-release music videos",
                groupMemberCount: 36
            )
        ]

        inviteCodes = [
            InviteCodeResponse(
                code: "NOVA-2026",
                uses: 38,
                maxUses: 100,
                expiresAt: "2026-12-31",
                active: true,
                groupName: "Main Fan Club",
                description: "Core synthwave community & studio livestream alerts",
                activeEsp32Count: 29,
                broadcastsSent: 18
            ),
            InviteCodeResponse(
                code: "VIP-BACKSTAGE",
                uses: 14,
                maxUses: 20,
                expiresAt: "2026-12-20",
                active: true,
                groupName: "VIP Backstage",
                description: "Backstage passes, soundcheck drops & private vinyl pressings",
                activeEsp32Count: 12,
                broadcastsSent: 11
            ),
            InviteCodeResponse(
                code: "BLINK-EARLY",
                uses: 27,
                maxUses: 30,
                expiresAt: "2026-12-28",
                active: true,
                groupName: "Early Bird Crew",
                description: "First-access tour alerts & early merch releases",
                activeEsp32Count: 21,
                broadcastsSent: 7
            ),
            InviteCodeResponse(
                code: "SYNTH-CREW",
                uses: 16,
                maxUses: 25,
                expiresAt: "2027-01-15",
                active: true,
                groupName: "Modular Synth Crew",
                description: "Analog patch notes, stems & studio workshops",
                activeEsp32Count: 13,
                broadcastsSent: 6
            ),
            InviteCodeResponse(
                code: "TOUR-NYC",
                uses: 22,
                maxUses: 40,
                expiresAt: "2027-01-31",
                active: true,
                groupName: "NYC Tour Pop-Up",
                description: "Brooklyn warehouse pop-up entry, set times & afterparty cues",
                activeEsp32Count: 17,
                broadcastsSent: 5
            ),
            InviteCodeResponse(
                code: "AFTERHOURS-FM",
                uses: 19,
                maxUses: 35,
                expiresAt: "2027-02-14",
                active: true,
                groupName: "Afterhours Radio Club",
                description: "Late-night stream cues, listener requests & live mix drops",
                activeEsp32Count: 14,
                broadcastsSent: 4
            ),
            InviteCodeResponse(
                code: "VINYL-VAULT",
                uses: 10,
                maxUses: 10,
                expiresAt: "2026-12-24",
                active: true,
                groupName: "Signed Vinyl Vault",
                description: "Sold-out numbered pressing collectors (max capacity reached)",
                activeEsp32Count: 9,
                broadcastsSent: 5
            ),
            InviteCodeResponse(
                code: "STUDIO-BETA",
                uses: 9,
                maxUses: 15,
                expiresAt: "2027-01-10",
                active: false,
                groupName: "Studio Firmware Beta",
                description: "Paused closed beta testing new ESP32 blink patterns",
                activeEsp32Count: 9,
                broadcastsSent: 4
            )
        ]

        inviteGroupMembers = [
            "NOVA-2026": [
                InviteGroupMember(fanId: 1, displayName: "Alex Fan", email: "fan@mock.com", hasEsp32Connected: true, esp32Name: "ESP32_Command_Node", esp32MacAddress: "AA:BB:CC:11:22:33", joinedAt: "2026-10-12", alertsOpened: 16, alertsReceived: 18, lastActiveAt: "10m ago"),
                InviteGroupMember(fanId: 11, displayName: "Maya Chen", email: "maya@fans.example.com", hasEsp32Connected: true, esp32Name: "Maya_Blink_Cube", esp32MacAddress: "DD:EE:FF:44:55:66", joinedAt: "2026-10-20", alertsOpened: 17, alertsReceived: 18, lastActiveAt: "25m ago"),
                InviteGroupMember(fanId: 12, displayName: "Jordan Lee", email: "jordan.lee@fans.example.com", hasEsp32Connected: false, esp32Name: nil, esp32MacAddress: nil, joinedAt: "2026-11-05", alertsOpened: 12, alertsReceived: 16, lastActiveAt: "Yesterday"),
                InviteGroupMember(fanId: 18, displayName: "Elena Alvarez", email: "elena.a@fans.example.com", hasEsp32Connected: true, esp32Name: "Studio_Halo_01", esp32MacAddress: "AA:10:20:30:40:51", joinedAt: "2026-11-09", alertsOpened: 15, alertsReceived: 16, lastActiveAt: "42m ago"),
                InviteGroupMember(fanId: 19, displayName: "Marcus Vance", email: "marcus.v@fans.example.com", hasEsp32Connected: true, esp32Name: "Vance_LED_Strip", esp32MacAddress: "AA:10:20:30:40:52", joinedAt: "2026-11-14", alertsOpened: 13, alertsReceived: 15, lastActiveAt: "2h ago"),
                InviteGroupMember(fanId: 20, displayName: "Tessa Nguyen", email: "tessa.n@fans.example.com", hasEsp32Connected: false, esp32Name: nil, esp32MacAddress: nil, joinedAt: "2026-11-21", alertsOpened: 9, alertsReceived: 14, lastActiveAt: "3d ago"),
                InviteGroupMember(fanId: 23, displayName: "Owen Carter", email: "owen.c@fans.example.com", hasEsp32Connected: true, esp32Name: "Desk_Beacon_07", esp32MacAddress: "AA:10:20:30:40:53", joinedAt: "2026-11-29", alertsOpened: 11, alertsReceived: 12, lastActiveAt: "5h ago"),
                InviteGroupMember(fanId: 24, displayName: "Priya Nair", email: "priya.n@fans.example.com", hasEsp32Connected: true, esp32Name: "Priya_Synth_Orb", esp32MacAddress: "AA:10:20:30:40:54", joinedAt: "2026-12-04", alertsOpened: 7, alertsReceived: 8, lastActiveAt: "18m ago")
            ],
            "VIP-BACKSTAGE": [
                InviteGroupMember(fanId: 1, displayName: "Alex Fan", email: "fan@mock.com", hasEsp32Connected: true, esp32Name: "ESP32_Command_Node", esp32MacAddress: "AA:BB:CC:11:22:33", joinedAt: "2026-10-14", alertsOpened: 11, alertsReceived: 11, lastActiveAt: "10m ago"),
                InviteGroupMember(fanId: 13, displayName: "Samira Patel", email: "samira.p@fans.example.com", hasEsp32Connected: true, esp32Name: "Samira_Desk_LED", esp32MacAddress: "44:55:66:AA:BB:01", joinedAt: "2026-11-01", alertsOpened: 10, alertsReceived: 11, lastActiveAt: "35m ago"),
                InviteGroupMember(fanId: 14, displayName: "Liam Brooks", email: "liam.b@fans.example.com", hasEsp32Connected: true, esp32Name: "Studio_Node_04", esp32MacAddress: "77:88:99:CC:DD:02", joinedAt: "2026-11-11", alertsOpened: 9, alertsReceived: 10, lastActiveAt: "3h ago"),
                InviteGroupMember(fanId: 25, displayName: "Hannah Okafor", email: "hannah.o@fans.example.com", hasEsp32Connected: true, esp32Name: "Okafor_Stage_Bar", esp32MacAddress: "BB:21:32:43:54:01", joinedAt: "2026-11-18", alertsOpened: 10, alertsReceived: 10, lastActiveAt: "14m ago"),
                InviteGroupMember(fanId: 26, displayName: "Lucas Meyer", email: "lucas.m@fans.example.com", hasEsp32Connected: true, esp32Name: "Meyer_Blink_Mini", esp32MacAddress: "BB:21:32:43:54:02", joinedAt: "2026-11-25", alertsOpened: 8, alertsReceived: 9, lastActiveAt: "6h ago"),
                InviteGroupMember(fanId: 27, displayName: "Zoe Lindqvist", email: "zoe.l@fans.example.com", hasEsp32Connected: false, esp32Name: nil, esp32MacAddress: nil, joinedAt: "2026-12-01", alertsOpened: 6, alertsReceived: 8, lastActiveAt: nil),
                InviteGroupMember(fanId: 28, displayName: "Mateo Silva", email: "mateo.s@fans.example.com", hasEsp32Connected: true, esp32Name: "Mateo_Lamp_V2", esp32MacAddress: "BB:21:32:43:54:03", joinedAt: "2026-12-05", alertsOpened: 5, alertsReceived: 5, lastActiveAt: "50m ago")
            ],
            "BLINK-EARLY": [
                InviteGroupMember(fanId: 15, displayName: "Chloe Rivera", email: "chloe.r@fans.example.com", hasEsp32Connected: true, esp32Name: "Chloe_Blink_Bar", esp32MacAddress: "22:33:44:EE:FF:05", joinedAt: "2026-11-08", alertsOpened: 7, alertsReceived: 7, lastActiveAt: "1h ago"),
                InviteGroupMember(fanId: 16, displayName: "Devon Park", email: "devon.p@fans.example.com", hasEsp32Connected: false, esp32Name: nil, esp32MacAddress: nil, joinedAt: "2026-11-12", alertsOpened: 5, alertsReceived: 7, lastActiveAt: "2d ago"),
                InviteGroupMember(fanId: 29, displayName: "Sienna Bell", email: "sienna.b@fans.example.com", hasEsp32Connected: true, esp32Name: "Sienna_Cube", esp32MacAddress: "CC:31:42:53:64:01", joinedAt: "2026-11-19", alertsOpened: 6, alertsReceived: 7, lastActiveAt: "45m ago"),
                InviteGroupMember(fanId: 30, displayName: "Caleb Ross", email: "caleb.r@fans.example.com", hasEsp32Connected: true, esp32Name: "Caleb_Desk_Ring", esp32MacAddress: "CC:31:42:53:64:02", joinedAt: "2026-11-24", alertsOpened: 6, alertsReceived: 6, lastActiveAt: "4h ago"),
                InviteGroupMember(fanId: 31, displayName: "Amara Mensah", email: "amara.m@fans.example.com", hasEsp32Connected: true, esp32Name: "Amara_Node", esp32MacAddress: "CC:31:42:53:64:03", joinedAt: "2026-12-02", alertsOpened: 4, alertsReceived: 5, lastActiveAt: "22m ago"),
                InviteGroupMember(fanId: 32, displayName: "Noah Kim", email: "noah.k@fans.example.com", hasEsp32Connected: false, esp32Name: nil, esp32MacAddress: nil, joinedAt: "2026-12-06", alertsOpened: 2, alertsReceived: 4, lastActiveAt: "Yesterday")
            ],
            "SYNTH-CREW": [
                InviteGroupMember(fanId: 17, displayName: "Nadia Kim", email: "nadia.k@fans.example.com", hasEsp32Connected: true, esp32Name: "Eurorack_Beacon", esp32MacAddress: "11:22:33:77:88:99", joinedAt: "2026-11-04", alertsOpened: 6, alertsReceived: 6, lastActiveAt: "20m ago"),
                InviteGroupMember(fanId: 33, displayName: "Viktor Petrov", email: "viktor.p@fans.example.com", hasEsp32Connected: true, esp32Name: "Modular_Sync_02", esp32MacAddress: "DD:41:52:63:74:01", joinedAt: "2026-11-16", alertsOpened: 5, alertsReceived: 6, lastActiveAt: "2h ago"),
                InviteGroupMember(fanId: 34, displayName: "Claire Bennett", email: "claire.b@fans.example.com", hasEsp32Connected: true, esp32Name: "Synth_Lamp_Pro", esp32MacAddress: "DD:41:52:63:74:02", joinedAt: "2026-11-27", alertsOpened: 5, alertsReceived: 5, lastActiveAt: "30m ago"),
                InviteGroupMember(fanId: 35, displayName: "Tariq Hassan", email: "tariq.h@fans.example.com", hasEsp32Connected: false, esp32Name: nil, esp32MacAddress: nil, joinedAt: "2026-12-03", alertsOpened: 3, alertsReceived: 5, lastActiveAt: nil),
                InviteGroupMember(fanId: 36, displayName: "Freya Lind", email: "freya.l@fans.example.com", hasEsp32Connected: true, esp32Name: "Freya_LED_Matrix", esp32MacAddress: "DD:41:52:63:74:03", joinedAt: "2026-12-07", alertsOpened: 4, alertsReceived: 4, lastActiveAt: "12m ago")
            ],
            "TOUR-NYC": [
                InviteGroupMember(fanId: 1, displayName: "Alex Fan", email: "fan@mock.com", hasEsp32Connected: true, esp32Name: "ESP32_Command_Node", esp32MacAddress: "AA:BB:CC:11:22:33", joinedAt: "2026-11-20", alertsOpened: 5, alertsReceived: 5, lastActiveAt: "10m ago"),
                InviteGroupMember(fanId: 11, displayName: "Maya Chen", email: "maya@fans.example.com", hasEsp32Connected: true, esp32Name: "Maya_Blink_Cube", esp32MacAddress: "DD:EE:FF:44:55:66", joinedAt: "2026-11-21", alertsOpened: 5, alertsReceived: 5, lastActiveAt: "25m ago"),
                InviteGroupMember(fanId: 37, displayName: "Dante Morales", email: "dante.m@fans.example.com", hasEsp32Connected: true, esp32Name: "BK_Loft_Node", esp32MacAddress: "EE:51:62:73:84:01", joinedAt: "2026-11-25", alertsOpened: 4, alertsReceived: 5, lastActiveAt: "1h ago"),
                InviteGroupMember(fanId: 38, displayName: "Rachel Cho", email: "rachel.c@fans.example.com", hasEsp32Connected: false, esp32Name: nil, esp32MacAddress: nil, joinedAt: "2026-12-01", alertsOpened: 3, alertsReceived: 4, lastActiveAt: "8h ago"),
                InviteGroupMember(fanId: 39, displayName: "Isaac Wright", email: "isaac.w@fans.example.com", hasEsp32Connected: true, esp32Name: "Wright_Pocket_BLE", esp32MacAddress: "EE:51:62:73:84:02", joinedAt: "2026-12-06", alertsOpened: 4, alertsReceived: 4, lastActiveAt: "19m ago")
            ],
            "AFTERHOURS-FM": [
                InviteGroupMember(fanId: 18, displayName: "Elena Alvarez", email: "elena.a@fans.example.com", hasEsp32Connected: true, esp32Name: "Studio_Halo_01", esp32MacAddress: "AA:10:20:30:40:51", joinedAt: "2026-11-15", alertsOpened: 4, alertsReceived: 4, lastActiveAt: "42m ago"),
                InviteGroupMember(fanId: 25, displayName: "Hannah Okafor", email: "hannah.o@fans.example.com", hasEsp32Connected: true, esp32Name: "Okafor_Stage_Bar", esp32MacAddress: "BB:21:32:43:54:01", joinedAt: "2026-11-22", alertsOpened: 4, alertsReceived: 4, lastActiveAt: "14m ago"),
                InviteGroupMember(fanId: 32, displayName: "Noah Kim", email: "noah.k@fans.example.com", hasEsp32Connected: false, esp32Name: nil, esp32MacAddress: nil, joinedAt: "2026-12-02", alertsOpened: 2, alertsReceived: 4, lastActiveAt: "Yesterday"),
                InviteGroupMember(fanId: 36, displayName: "Freya Lind", email: "freya.l@fans.example.com", hasEsp32Connected: true, esp32Name: "Freya_LED_Matrix", esp32MacAddress: "DD:41:52:63:74:03", joinedAt: "2026-12-06", alertsOpened: 3, alertsReceived: 4, lastActiveAt: "12m ago")
            ],
            "VINYL-VAULT": [
                InviteGroupMember(fanId: 13, displayName: "Samira Patel", email: "samira.p@fans.example.com", hasEsp32Connected: true, esp32Name: "Samira_Desk_LED", esp32MacAddress: "44:55:66:AA:BB:01", joinedAt: "2026-10-19", alertsOpened: 5, alertsReceived: 5, lastActiveAt: "35m ago"),
                InviteGroupMember(fanId: 14, displayName: "Liam Brooks", email: "liam.b@fans.example.com", hasEsp32Connected: true, esp32Name: "Studio_Node_04", esp32MacAddress: "77:88:99:CC:DD:02", joinedAt: "2026-10-22", alertsOpened: 5, alertsReceived: 5, lastActiveAt: "3h ago"),
                InviteGroupMember(fanId: 17, displayName: "Nadia Kim", email: "nadia.k@fans.example.com", hasEsp32Connected: true, esp32Name: "Eurorack_Beacon", esp32MacAddress: "11:22:33:77:88:99", joinedAt: "2026-10-28", alertsOpened: 4, alertsReceived: 5, lastActiveAt: "20m ago"),
                InviteGroupMember(fanId: 26, displayName: "Lucas Meyer", email: "lucas.m@fans.example.com", hasEsp32Connected: true, esp32Name: "Meyer_Blink_Mini", esp32MacAddress: "BB:21:32:43:54:02", joinedAt: "2026-11-03", alertsOpened: 5, alertsReceived: 5, lastActiveAt: "6h ago"),
                InviteGroupMember(fanId: 28, displayName: "Mateo Silva", email: "mateo.s@fans.example.com", hasEsp32Connected: true, esp32Name: "Mateo_Lamp_V2", esp32MacAddress: "BB:21:32:43:54:03", joinedAt: "2026-11-10", alertsOpened: 4, alertsReceived: 5, lastActiveAt: "50m ago")
            ],
            "STUDIO-BETA": [
                InviteGroupMember(fanId: 11, displayName: "Maya Chen", email: "maya@fans.example.com", hasEsp32Connected: true, esp32Name: "Maya_Blink_Cube", esp32MacAddress: "DD:EE:FF:44:55:66", joinedAt: "2026-10-25", alertsOpened: 4, alertsReceived: 4, lastActiveAt: "25m ago"),
                InviteGroupMember(fanId: 17, displayName: "Nadia Kim", email: "nadia.k@fans.example.com", hasEsp32Connected: true, esp32Name: "Eurorack_Beacon", esp32MacAddress: "11:22:33:77:88:99", joinedAt: "2026-11-01", alertsOpened: 4, alertsReceived: 4, lastActiveAt: "20m ago"),
                InviteGroupMember(fanId: 33, displayName: "Viktor Petrov", email: "viktor.p@fans.example.com", hasEsp32Connected: true, esp32Name: "Modular_Sync_02", esp32MacAddress: "DD:41:52:63:74:01", joinedAt: "2026-11-09", alertsOpened: 3, alertsReceived: 4, lastActiveAt: "2h ago"),
                InviteGroupMember(fanId: 34, displayName: "Claire Bennett", email: "claire.b@fans.example.com", hasEsp32Connected: true, esp32Name: "Synth_Lamp_Pro", esp32MacAddress: "DD:41:52:63:74:02", joinedAt: "2026-11-18", alertsOpened: 4, alertsReceived: 4, lastActiveAt: "30m ago")
            ]
        ]

        inviteGroupMonthlyActivity = [
            "NOVA-2026": [
                MonthlyActivityPoint(month: "May", broadcasts: 2, opens: 28, newFans: 4),
                MonthlyActivityPoint(month: "Jun", broadcasts: 2, opens: 35, newFans: 5),
                MonthlyActivityPoint(month: "Jul", broadcasts: 3, opens: 44, newFans: 6),
                MonthlyActivityPoint(month: "Aug", broadcasts: 3, opens: 52, newFans: 7),
                MonthlyActivityPoint(month: "Sep", broadcasts: 4, opens: 61, newFans: 6),
                MonthlyActivityPoint(month: "Oct", broadcasts: 4, opens: 73, newFans: 8),
                MonthlyActivityPoint(month: "Nov", broadcasts: 5, opens: 84, newFans: 9),
                MonthlyActivityPoint(month: "Dec", broadcasts: 6, opens: 98, newFans: 11)
            ],
            "VIP-BACKSTAGE": [
                MonthlyActivityPoint(month: "May", broadcasts: 1, opens: 12, newFans: 1),
                MonthlyActivityPoint(month: "Jun", broadcasts: 1, opens: 16, newFans: 2),
                MonthlyActivityPoint(month: "Jul", broadcasts: 2, opens: 22, newFans: 2),
                MonthlyActivityPoint(month: "Aug", broadcasts: 2, opens: 27, newFans: 2),
                MonthlyActivityPoint(month: "Sep", broadcasts: 2, opens: 31, newFans: 2),
                MonthlyActivityPoint(month: "Oct", broadcasts: 3, opens: 41, newFans: 3),
                MonthlyActivityPoint(month: "Nov", broadcasts: 3, opens: 46, newFans: 3),
                MonthlyActivityPoint(month: "Dec", broadcasts: 4, opens: 56, newFans: 4)
            ],
            "BLINK-EARLY": [
                MonthlyActivityPoint(month: "May", broadcasts: 1, opens: 14, newFans: 2),
                MonthlyActivityPoint(month: "Jun", broadcasts: 1, opens: 19, newFans: 3),
                MonthlyActivityPoint(month: "Jul", broadcasts: 1, opens: 24, newFans: 4),
                MonthlyActivityPoint(month: "Aug", broadcasts: 2, opens: 33, newFans: 5),
                MonthlyActivityPoint(month: "Sep", broadcasts: 2, opens: 42, newFans: 6),
                MonthlyActivityPoint(month: "Oct", broadcasts: 2, opens: 49, newFans: 5),
                MonthlyActivityPoint(month: "Nov", broadcasts: 3, opens: 63, newFans: 7),
                MonthlyActivityPoint(month: "Dec", broadcasts: 4, opens: 76, newFans: 9)
            ],
            "SYNTH-CREW": [
                MonthlyActivityPoint(month: "May", broadcasts: 0, opens: 5, newFans: 1),
                MonthlyActivityPoint(month: "Jun", broadcasts: 1, opens: 11, newFans: 2),
                MonthlyActivityPoint(month: "Jul", broadcasts: 1, opens: 15, newFans: 2),
                MonthlyActivityPoint(month: "Aug", broadcasts: 1, opens: 19, newFans: 2),
                MonthlyActivityPoint(month: "Sep", broadcasts: 2, opens: 26, newFans: 3),
                MonthlyActivityPoint(month: "Oct", broadcasts: 2, opens: 31, newFans: 3),
                MonthlyActivityPoint(month: "Nov", broadcasts: 2, opens: 37, newFans: 4),
                MonthlyActivityPoint(month: "Dec", broadcasts: 3, opens: 46, newFans: 5)
            ],
            "TOUR-NYC": [
                MonthlyActivityPoint(month: "May", broadcasts: 0, opens: 0, newFans: 0),
                MonthlyActivityPoint(month: "Jun", broadcasts: 0, opens: 4, newFans: 2),
                MonthlyActivityPoint(month: "Jul", broadcasts: 1, opens: 12, newFans: 3),
                MonthlyActivityPoint(month: "Aug", broadcasts: 1, opens: 18, newFans: 4),
                MonthlyActivityPoint(month: "Sep", broadcasts: 1, opens: 24, newFans: 4),
                MonthlyActivityPoint(month: "Oct", broadcasts: 2, opens: 35, newFans: 5),
                MonthlyActivityPoint(month: "Nov", broadcasts: 3, opens: 52, newFans: 8),
                MonthlyActivityPoint(month: "Dec", broadcasts: 4, opens: 69, newFans: 10)
            ],
            "AFTERHOURS-FM": [
                MonthlyActivityPoint(month: "May", broadcasts: 1, opens: 9, newFans: 2),
                MonthlyActivityPoint(month: "Jun", broadcasts: 1, opens: 13, newFans: 2),
                MonthlyActivityPoint(month: "Jul", broadcasts: 1, opens: 17, newFans: 3),
                MonthlyActivityPoint(month: "Aug", broadcasts: 1, opens: 21, newFans: 3),
                MonthlyActivityPoint(month: "Sep", broadcasts: 2, opens: 29, newFans: 4),
                MonthlyActivityPoint(month: "Oct", broadcasts: 2, opens: 34, newFans: 4),
                MonthlyActivityPoint(month: "Nov", broadcasts: 2, opens: 40, newFans: 5),
                MonthlyActivityPoint(month: "Dec", broadcasts: 3, opens: 49, newFans: 6)
            ],
            "VINYL-VAULT": [
                MonthlyActivityPoint(month: "May", broadcasts: 1, opens: 10, newFans: 2),
                MonthlyActivityPoint(month: "Jun", broadcasts: 1, opens: 12, newFans: 2),
                MonthlyActivityPoint(month: "Jul", broadcasts: 1, opens: 14, newFans: 2),
                MonthlyActivityPoint(month: "Aug", broadcasts: 1, opens: 16, newFans: 1),
                MonthlyActivityPoint(month: "Sep", broadcasts: 1, opens: 17, newFans: 1),
                MonthlyActivityPoint(month: "Oct", broadcasts: 2, opens: 21, newFans: 1),
                MonthlyActivityPoint(month: "Nov", broadcasts: 2, opens: 23, newFans: 1),
                MonthlyActivityPoint(month: "Dec", broadcasts: 2, opens: 25, newFans: 0)
            ],
            "STUDIO-BETA": [
                MonthlyActivityPoint(month: "May", broadcasts: 1, opens: 8, newFans: 2),
                MonthlyActivityPoint(month: "Jun", broadcasts: 1, opens: 11, newFans: 2),
                MonthlyActivityPoint(month: "Jul", broadcasts: 1, opens: 13, newFans: 2),
                MonthlyActivityPoint(month: "Aug", broadcasts: 2, opens: 18, newFans: 1),
                MonthlyActivityPoint(month: "Sep", broadcasts: 1, opens: 15, newFans: 1),
                MonthlyActivityPoint(month: "Oct", broadcasts: 1, opens: 14, newFans: 1),
                MonthlyActivityPoint(month: "Nov", broadcasts: 1, opens: 12, newFans: 0),
                MonthlyActivityPoint(month: "Dec", broadcasts: 0, opens: 6, newFans: 0)
            ]
        ]

        inviteCodeToArtist = [
            "NOVA-2026": ArtistSummary(artistId: 2, stageName: "DJ Nova", bio: "Synthwave & live modular sets", profilePicture: nil, subscribedAt: "2026-12-08", inviteCode: "NOVA-2026", groupName: "Main Fan Club", groupDescription: "Core synthwave community & studio livestream alerts", groupMemberCount: 38),
            "VIP-BACKSTAGE": ArtistSummary(artistId: 2, stageName: "DJ Nova", bio: "Synthwave & live modular sets", profilePicture: nil, subscribedAt: "2026-12-08", inviteCode: "VIP-BACKSTAGE", groupName: "VIP Backstage", groupDescription: "Backstage passes, soundcheck drops & private vinyl pressings", groupMemberCount: 14),
            "BLINK-EARLY": ArtistSummary(artistId: 2, stageName: "DJ Nova", bio: "Synthwave & live modular sets", profilePicture: nil, subscribedAt: "2026-12-08", inviteCode: "BLINK-EARLY", groupName: "Early Bird Crew", groupDescription: "First-access tour alerts & early merch releases", groupMemberCount: 27),
            "SYNTH-CREW": ArtistSummary(artistId: 2, stageName: "DJ Nova", bio: "Synthwave & live modular sets", profilePicture: nil, subscribedAt: "2026-12-08", inviteCode: "SYNTH-CREW", groupName: "Modular Synth Crew", groupDescription: "Analog patch notes, stems & studio workshops", groupMemberCount: 16),
            "TOUR-NYC": ArtistSummary(artistId: 2, stageName: "DJ Nova", bio: "Synthwave & live modular sets", profilePicture: nil, subscribedAt: "2026-12-08", inviteCode: "TOUR-NYC", groupName: "NYC Tour Pop-Up", groupDescription: "Brooklyn warehouse pop-up entry, set times & afterparty cues", groupMemberCount: 22),
            "AFTERHOURS-FM": ArtistSummary(artistId: 2, stageName: "DJ Nova", bio: "Synthwave & live modular sets", profilePicture: nil, subscribedAt: "2026-12-08", inviteCode: "AFTERHOURS-FM", groupName: "Afterhours Radio Club", groupDescription: "Late-night stream cues, listener requests & live mix drops", groupMemberCount: 19),
            "VINYL-VAULT": ArtistSummary(artistId: 2, stageName: "DJ Nova", bio: "Synthwave & live modular sets", profilePicture: nil, subscribedAt: "2026-12-08", inviteCode: "VINYL-VAULT", groupName: "Signed Vinyl Vault", groupDescription: "Sold-out numbered pressing collectors (max capacity reached)", groupMemberCount: 10),
            "STUDIO-BETA": ArtistSummary(artistId: 2, stageName: "DJ Nova", bio: "Synthwave & live modular sets", profilePicture: nil, subscribedAt: "2026-12-08", inviteCode: "STUDIO-BETA", groupName: "Studio Firmware Beta", groupDescription: "Paused closed beta testing new ESP32 blink patterns", groupMemberCount: 9),
            "ECHO-VINYL": ArtistSummary(artistId: 4, stageName: "Echo Pulse", bio: "Indie electronic duo", profilePicture: nil, subscribedAt: "2026-12-08", inviteCode: "ECHO-VINYL", groupName: "Vinyl Collectors", groupDescription: "Signed vinyl pre-orders & Tokyo Dome rehearsal exclusives", groupMemberCount: 42),
            "DRIFT-VIP": ArtistSummary(artistId: 7, stageName: "Midnight Drift", bio: "Deep house & rooftop sessions", profilePicture: nil, subscribedAt: "2026-12-08", inviteCode: "DRIFT-VIP", groupName: "Rooftop Insiders", groupDescription: "Secret rooftop sets & late-night VIP wristbands", groupMemberCount: 31),
            "VELVET-LIVE": ArtistSummary(artistId: 10, stageName: "Velvet Circuit", bio: "Analog tape loops & lo-fi synth jazz", profilePicture: nil, subscribedAt: "2026-12-08", inviteCode: "VELVET-LIVE", groupName: "Analog Lounge", groupDescription: "Private tape-session recordings & intimate listening rooms", groupMemberCount: 28),
            "PRISM-CLUB": ArtistSummary(artistId: 21, stageName: "Prism Echo", bio: "Audiovisual synthpop & synced stage LEDs", profilePicture: nil, subscribedAt: "2026-12-08", inviteCode: "PRISM-CLUB", groupName: "Hologram Sessions", groupDescription: "Live stage lighting sync tests & pre-release music videos", groupMemberCount: 36),
            "SOLAR-2026": ArtistSummary(artistId: 5, stageName: "Solaris Live", bio: "Ambient guitar & analog visuals", profilePicture: nil, subscribedAt: "2026-12-08", inviteCode: "SOLAR-2026", groupName: "Solaris Launch Squad", groupDescription: "Early ambient show invites & live visual sessions", groupMemberCount: 24),
            "LUNA-VIP": ArtistSummary(artistId: 6, stageName: "Luna Synth", bio: "Dream pop & midnight sessions", profilePicture: nil, subscribedAt: "2026-12-08", inviteCode: "LUNA-VIP", groupName: "Midnight Dreamers", groupDescription: "Late-night listening parties & dream pop exclusives", groupMemberCount: 33),
            "KAI-LIVE": ArtistSummary(artistId: 8, stageName: "Kai Horizon", bio: "Melodic techno & laser lighting", profilePicture: nil, subscribedAt: "2026-12-08", inviteCode: "KAI-LIVE", groupName: "Laser Floor Pass", groupDescription: "Warehouse techno drops & synchronized light cues", groupMemberCount: 41),
            "AURORA-99": ArtistSummary(artistId: 9, stageName: "Aurora Bass", bio: "Future bass & drum pads", profilePicture: nil, subscribedAt: "2026-12-08", inviteCode: "AURORA-99", groupName: "Bassline Founders", groupDescription: "Unreleased drum kits & livestream beat battles", groupMemberCount: 29),
            "KODA-2026": ArtistSummary(artistId: 22, stageName: "Koda Waves", bio: "Organic house & modular percussion", profilePicture: nil, subscribedAt: "2026-12-08", inviteCode: "KODA-2026", groupName: "Tidepool Sessions", groupDescription: "Sunset stream alerts & acoustic sample packs", groupMemberCount: 21)
        ]

        fanRoster = [
            FanRosterEntry(fanId: 1, displayName: "Alex Fan", hasEsp32Connected: true, joinedAt: "2026-10-12", groupName: "VIP Backstage", inviteCode: "VIP-BACKSTAGE"),
            FanRosterEntry(fanId: 11, displayName: "Maya Chen", hasEsp32Connected: true, joinedAt: "2026-10-20", groupName: "Main Fan Club", inviteCode: "NOVA-2026"),
            FanRosterEntry(fanId: 12, displayName: "Jordan Lee", hasEsp32Connected: false, joinedAt: "2026-11-05", groupName: "Main Fan Club", inviteCode: "NOVA-2026"),
            FanRosterEntry(fanId: 13, displayName: "Samira Patel", hasEsp32Connected: true, joinedAt: "2026-11-01", groupName: "VIP Backstage", inviteCode: "VIP-BACKSTAGE"),
            FanRosterEntry(fanId: 14, displayName: "Liam Brooks", hasEsp32Connected: true, joinedAt: "2026-11-11", groupName: "VIP Backstage", inviteCode: "VIP-BACKSTAGE"),
            FanRosterEntry(fanId: 15, displayName: "Chloe Rivera", hasEsp32Connected: true, joinedAt: "2026-11-08", groupName: "Early Bird Crew", inviteCode: "BLINK-EARLY"),
            FanRosterEntry(fanId: 16, displayName: "Devon Park", hasEsp32Connected: false, joinedAt: "2026-11-12", groupName: "Early Bird Crew", inviteCode: "BLINK-EARLY"),
            FanRosterEntry(fanId: 17, displayName: "Nadia Kim", hasEsp32Connected: true, joinedAt: "2026-11-04", groupName: "Modular Synth Crew", inviteCode: "SYNTH-CREW"),
            FanRosterEntry(fanId: 18, displayName: "Elena Alvarez", hasEsp32Connected: true, joinedAt: "2026-11-09", groupName: "Main Fan Club", inviteCode: "NOVA-2026"),
            FanRosterEntry(fanId: 19, displayName: "Marcus Vance", hasEsp32Connected: true, joinedAt: "2026-11-14", groupName: "Main Fan Club", inviteCode: "NOVA-2026"),
            FanRosterEntry(fanId: 20, displayName: "Tessa Nguyen", hasEsp32Connected: false, joinedAt: "2026-11-21", groupName: "Main Fan Club", inviteCode: "NOVA-2026"),
            FanRosterEntry(fanId: 23, displayName: "Owen Carter", hasEsp32Connected: true, joinedAt: "2026-11-29", groupName: "Main Fan Club", inviteCode: "NOVA-2026"),
            FanRosterEntry(fanId: 24, displayName: "Priya Nair", hasEsp32Connected: true, joinedAt: "2026-12-04", groupName: "Main Fan Club", inviteCode: "NOVA-2026"),
            FanRosterEntry(fanId: 25, displayName: "Hannah Okafor", hasEsp32Connected: true, joinedAt: "2026-11-18", groupName: "VIP Backstage", inviteCode: "VIP-BACKSTAGE"),
            FanRosterEntry(fanId: 26, displayName: "Lucas Meyer", hasEsp32Connected: true, joinedAt: "2026-11-25", groupName: "Signed Vinyl Vault", inviteCode: "VINYL-VAULT"),
            FanRosterEntry(fanId: 27, displayName: "Zoe Lindqvist", hasEsp32Connected: false, joinedAt: "2026-12-01", groupName: "VIP Backstage", inviteCode: nil),
            FanRosterEntry(fanId: 33, displayName: "Viktor Petrov", hasEsp32Connected: true, joinedAt: "2026-11-16", groupName: "Modular Synth Crew", inviteCode: "SYNTH-CREW"),
            FanRosterEntry(fanId: 34, displayName: "Claire Bennett", hasEsp32Connected: true, joinedAt: "2026-11-27", groupName: "Studio Firmware Beta", inviteCode: "STUDIO-BETA"),
            FanRosterEntry(fanId: 37, displayName: "Dante Morales", hasEsp32Connected: true, joinedAt: "2026-11-25", groupName: nil, inviteCode: "TOUR-NYC"),
            FanRosterEntry(fanId: 39, displayName: "Isaac Wright", hasEsp32Connected: true, joinedAt: "2026-12-06", groupName: nil, inviteCode: nil)
        ]

        artistMonthlyActivity = [
            MonthlyActivityPoint(month: "May", broadcasts: 7, opens: 96, newFans: 13),
            MonthlyActivityPoint(month: "Jun", broadcasts: 8, opens: 121, newFans: 17),
            MonthlyActivityPoint(month: "Jul", broadcasts: 10, opens: 152, newFans: 21),
            MonthlyActivityPoint(month: "Aug", broadcasts: 13, opens: 198, newFans: 26),
            MonthlyActivityPoint(month: "Sep", broadcasts: 14, opens: 229, newFans: 29),
            MonthlyActivityPoint(month: "Oct", broadcasts: 18, opens: 289, newFans: 35),
            MonthlyActivityPoint(month: "Nov", broadcasts: 21, opens: 342, newFans: 41),
            MonthlyActivityPoint(month: "Dec", broadcasts: 26, opens: 415, newFans: 49)
        ]

        verificationQueue = [
            ArtistVerificationItem(artistId: 5, stageName: "Solaris Live", email: "solaris@creators.example.com", status: "PENDING", submittedAt: "2026-12-08 09:10"),
            ArtistVerificationItem(artistId: 6, stageName: "Luna Synth", email: "luna@creators.example.com", status: "PENDING", submittedAt: "2026-12-08 11:45"),
            ArtistVerificationItem(artistId: 8, stageName: "Kai Horizon", email: "kai@creators.example.com", status: "PENDING", submittedAt: "2026-12-08 14:20"),
            ArtistVerificationItem(artistId: 9, stageName: "Aurora Bass", email: "aurora@creators.example.com", status: "PENDING", submittedAt: "2026-12-08 16:05"),
            ArtistVerificationItem(artistId: 22, stageName: "Koda Waves", email: "koda@creators.example.com", status: "PENDING", submittedAt: "2026-12-08 17:30"),
            ArtistVerificationItem(artistId: 23, stageName: "Neon Horizon", email: "neon@creators.example.com", status: "PENDING", submittedAt: "2026-12-08 19:15"),
            ArtistVerificationItem(artistId: 2, stageName: "DJ Nova", email: "artist@mock.com", status: "APPROVED", submittedAt: "2026-09-14 16:00"),
            ArtistVerificationItem(artistId: 4, stageName: "Echo Pulse", email: "echo@creators.example.com", status: "APPROVED", submittedAt: "2026-09-22 10:30"),
            ArtistVerificationItem(artistId: 7, stageName: "Midnight Drift", email: "drift@creators.example.com", status: "APPROVED", submittedAt: "2026-10-03 14:45"),
            ArtistVerificationItem(artistId: 10, stageName: "Velvet Circuit", email: "velvet@creators.example.com", status: "APPROVED", submittedAt: "2026-10-18 11:20"),
            ArtistVerificationItem(artistId: 21, stageName: "Prism Echo", email: "prism@creators.example.com", status: "APPROVED", submittedAt: "2026-11-02 15:10"),
            ArtistVerificationItem(artistId: 24, stageName: "Static Wave", email: "static@creators.example.com", status: "REVOKED", submittedAt: "2026-11-12 13:15")
        ]

        moderationQueue = [
            ModerationItem(itemId: 301, artistName: "Neon Beats", title: "Flash Sale Spam Link", reason: "Reported for repetitive promotional links", reportedAt: "2026-12-08 17:20"),
            ModerationItem(itemId: 302, artistName: "Static Wave", title: "Unverified Giveaway URL", reason: "External URL failed safety check", reportedAt: "2026-12-08 19:05"),
            ModerationItem(itemId: 303, artistName: "Bassline Bot", title: "Mass Blink LED Flood", reason: "Triggered 12 rapid alert broadcasts in 5 minutes", reportedAt: "2026-12-08 20:10"),
            ModerationItem(itemId: 304, artistName: "Glitch Promo", title: "Misleading Concert Ticket Link", reason: "Flagged by 6 fans for broken checkout domain", reportedAt: "2026-12-08 21:02"),
            ModerationItem(itemId: 305, artistName: "Subzero Drops", title: "Duplicate Merch Blast", reason: "Sent identical global push 4 times in 10 minutes", reportedAt: "2026-12-08 21:18"),
            ModerationItem(itemId: 306, artistName: "Fake Nova Promo", title: "Artist Impersonation Alert", reason: "Mimicked DJ Nova VIP Backstage link domain", reportedAt: "2026-12-08 21:35"),
            ModerationItem(itemId: 307, artistName: "HyperPulse Ads", title: "Third-Party Crypto Link", reason: "Off-topic affiliate redirect flagged by 9 fans", reportedAt: "2026-12-08 21:50"),
            ModerationItem(itemId: 308, artistName: "Midnight Scalper", title: "Unofficial Wristband Resale", reason: "Unsolicited ticket resale link in rooftop channel", reportedAt: "2026-12-08 22:04"),
            ModerationItem(itemId: 309, artistName: "Echo Bot 99", title: "Automated Nighttime Solid-On Spam", reason: "Triggered continuous SOLID_ON alerts at 3 AM", reportedAt: "2026-12-08 22:15")
        ]

        telemetryEvents = [
            BleTelemetryEvent(macAddress: "AA:BB:CC:11:22:33", eventType: "BROADCAST_BLINK_VIP-BACKSTAGE", timestamp: "2026-12-08 22:22"),
            BleTelemetryEvent(macAddress: "DD:EE:FF:44:55:66", eventType: "STATE_BLINK_ACK", timestamp: "2026-12-08 22:21"),
            BleTelemetryEvent(macAddress: "BB:21:32:43:54:01", eventType: "HEARTBEAT_OK", timestamp: "2026-12-08 22:19"),
            BleTelemetryEvent(macAddress: "22:33:44:EE:FF:05", eventType: "STATE_BLINK_ACK", timestamp: "2026-12-08 22:18"),
            BleTelemetryEvent(macAddress: "ARTIST-GROUP", eventType: "INVITE_STUDIO-BETA_PAUSED", timestamp: "2026-12-08 22:16"),
            BleTelemetryEvent(macAddress: "AA:BB:CC:11:22:33", eventType: "STATE_OFF_ACK", timestamp: "2026-12-08 22:14"),
            BleTelemetryEvent(macAddress: "EE:51:62:73:84:02", eventType: "CONNECTED", timestamp: "2026-12-08 22:13"),
            BleTelemetryEvent(macAddress: "77:88:99:CC:DD:02", eventType: "WRITE_RETRY_SUCCESS", timestamp: "2026-12-08 22:11"),
            BleTelemetryEvent(macAddress: "44:55:66:AA:BB:01", eventType: "HEARTBEAT_OK", timestamp: "2026-12-08 22:09"),
            BleTelemetryEvent(macAddress: "CC:31:42:53:64:01", eventType: "STATE_ON_ACK", timestamp: "2026-12-08 22:07"),
            BleTelemetryEvent(macAddress: "44:55:66:AA:BB:01", eventType: "CONNECTED", timestamp: "2026-12-08 22:06"),
            BleTelemetryEvent(macAddress: "AA:BB:CC:11:22:33", eventType: "STATE_BLINK_ACK", timestamp: "2026-12-08 22:04"),
            BleTelemetryEvent(macAddress: "ADMIN-AUDIT", eventType: "ARTIST_21_APPROVED", timestamp: "2026-12-08 22:02"),
            BleTelemetryEvent(macAddress: "11:22:33:77:88:99", eventType: "RECONNECT_BACKOFF", timestamp: "2026-12-08 22:01"),
            BleTelemetryEvent(macAddress: "DD:EE:FF:44:55:66", eventType: "STATE_ON_ACK", timestamp: "2026-12-08 21:59"),
            BleTelemetryEvent(macAddress: "AA:BB:CC:11:22:33", eventType: "HEARTBEAT_OK", timestamp: "2026-12-08 21:58"),
            BleTelemetryEvent(macAddress: "DD:41:52:63:74:03", eventType: "DEVICE_PAIRED", timestamp: "2026-12-08 21:57"),
            BleTelemetryEvent(macAddress: "AA:BB:CC:11:22:33", eventType: "CONNECTED", timestamp: "2026-12-08 21:55"),
            BleTelemetryEvent(macAddress: "AA:10:20:30:40:54", eventType: "BROADCAST_SOLID_ON_NOVA-2026", timestamp: "2026-12-08 21:50"),
            BleTelemetryEvent(macAddress: "CC:31:42:53:64:03", eventType: "HEARTBEAT_OK", timestamp: "2026-12-08 21:46"),
            BleTelemetryEvent(macAddress: "BB:21:32:43:54:03", eventType: "WRITE_RETRY_SUCCESS", timestamp: "2026-12-08 21:41"),
            BleTelemetryEvent(macAddress: "EE:51:62:73:84:01", eventType: "RECONNECT_BACKOFF", timestamp: "2026-12-08 21:38")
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
            let hasEsp32 = !req.macAddress.isEmpty
            if wasUnpaired && hasEsp32 { activeNodesCount += 1 }
            syncFanEsp32State(hasEsp32: hasEsp32, macAddress: req.macAddress, bluetoothName: req.bluetoothName)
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
            syncFanEsp32State(hasEsp32: false, macAddress: nil, bluetoothName: nil)
            telemetryEvents.insert(BleTelemetryEvent(macAddress: oldMac, eventType: "DEVICE_UNPAIRED", timestamp: "Just now"), at: 0)
            return respond(200, MessageResponse(message: "ESP32 unpaired"))
        }

        // MARK: Fan Notifications
        if upperMethod == "GET" && path == "/fan/notifications" {
            let subscribedArtistIds = Set(subscriptions.map(\.artistId))
            let visible = notifications.filter { notif in
                guard subscribedArtistIds.contains(notif.artistId) else { return false }
                guard let code = notif.inviteCode else { return true }
                return fanJoinedCodes.contains(code.uppercased())
            }
            return respond(200, visible)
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
            let removedSubCodes = subscriptions
                .filter { $0.artistId == artistId }
                .compactMap { $0.inviteCode?.uppercased() }
            let mappedArtistCodes = inviteCodeToArtist
                .filter { $0.value.artistId == artistId }
                .map { $0.key.uppercased() }
            let artistCodes = Set(removedSubCodes + mappedArtistCodes)

            let hasEsp32 = !(fanProfile.esp32MacAddress ?? "").isEmpty
            for code in artistCodes {
                let wasJoined = fanJoinedCodes.remove(code) != nil
                var removedMember = false
                var removedMemberHadEsp32 = false
                if var members = inviteGroupMembers[code] {
                    if let existingMember = members.first(where: { $0.fanId == fanProfile.fanId }) {
                        removedMember = true
                        removedMemberHadEsp32 = existingMember.hasEsp32Connected
                        members.removeAll { $0.fanId == fanProfile.fanId }
                        inviteGroupMembers[code] = members
                    }
                }
                if let codeIdx = inviteCodes.firstIndex(where: { $0.code.caseInsensitiveCompare(code) == .orderedSame }),
                   (wasJoined || removedMember) {
                    inviteCodes[codeIdx].uses = max(0, inviteCodes[codeIdx].uses - 1)
                    let shouldDecrementEsp = removedMember ? removedMemberHadEsp32 : hasEsp32
                    if shouldDecrementEsp {
                        inviteCodes[codeIdx].activeEsp32Count = max(0, inviteCodes[codeIdx].activeEsp32Count - 1)
                    }
                } else if wasJoined, var mapped = inviteCodeToArtist[code] {
                    mapped.groupMemberCount = max(0, mapped.groupMemberCount - 1)
                    inviteCodeToArtist[code] = mapped
                }
            }

            if artistId == 2 {
                fanRoster.removeAll { $0.fanId == fanProfile.fanId }
            }
            subscriptions.removeAll { $0.artistId == artistId }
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
        if upperMethod == "GET", let code = matchStringSegment(path, prefix: "/artist/invite-codes/") {
            return handleGetInviteGroupDetail(rawCode: code)
        }
        if upperMethod == "PATCH", let code = matchStringSegment(path, prefix: "/artist/invite-codes/") {
            return handleUpdateInviteCodeStatus(rawCode: code, bodyData: bodyData)
        }
        if upperMethod == "GET" && path == "/artist/analytics" {
            return respond(200, buildArtistAnalytics())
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
        if upperMethod == "GET" && path == "/admin/analytics" {
            return respond(200, buildAdminPlatformAnalytics())
        }
        if upperMethod == "GET" && path == "/admin/telemetry/ble" {
            let summary = BleTelemetrySummary(
                activeNodes: activeNodesCount,
                disconnectsLast24h: 6,
                writeRetriesLast24h: 11,
                solidOnNodes: solidOnNodesCount,
                blinkingNodes: blinkingNodesCount,
                recentEvents: Array(telemetryEvents.prefix(20)),
                platformAnalytics: buildAdminPlatformAnalytics()
            )
            return respond(200, summary)
        }

        return respond(404, MessageResponse(message: "No mock handler for \(upperMethod) \(path)"))
    }

    // MARK: - Analytics Builders

    private func buildArtistAnalytics() -> ArtistAnalyticsResponse {
        let activeDevices = fanRoster.filter(\.hasEsp32Connected).count + 88
        let groupActivity = inviteCodes.map { group -> InviteGroupActivity in
            let members = inviteGroupMembers[group.code] ?? []
            let espCount = max(group.activeEsp32Count, members.filter(\.hasEsp32Connected).count)
            let openRate = computeGroupOpenRate(members, fallback: 82)
            return InviteGroupActivity(
                code: group.code,
                groupName: group.groupName ?? group.code,
                memberCount: max(group.uses, members.count),
                activeEsp32Count: espCount,
                broadcastsSent: group.broadcastsSent,
                openRatePercent: openRate
            )
        }
        return ArtistAnalyticsResponse(
            totalSubscribers: fanRoster.count + 140,
            activeEsp32Devices: activeDevices,
            broadcastsSent: broadcastsSent,
            averageOpenRatePercent: 86,
            fans: fanRoster,
            monthlyActivity: artistMonthlyActivity,
            groupActivity: groupActivity
        )
    }

    private func buildAdminPlatformAnalytics() -> AdminPlatformAnalytics {
        let novaAnalytics = buildArtistAnalytics()
        var approved: [AdminArtistAnalyticsItem] = []
        let approvedQueueIds = Set(
            verificationQueue
                .filter { $0.status.caseInsensitiveCompare("APPROVED") == .orderedSame }
                .map(\.artistId)
        )

        if approvedQueueIds.contains(2) {
            approved.append(
                AdminArtistAnalyticsItem(
                    artistId: 2,
                    stageName: "DJ Nova",
                    email: "artist@mock.com",
                    totalSubscribers: novaAnalytics.totalSubscribers,
                    activeEsp32Devices: novaAnalytics.activeEsp32Devices,
                    broadcastsSent: novaAnalytics.broadcastsSent,
                    averageOpenRatePercent: novaAnalytics.averageOpenRatePercent,
                    inviteGroupCount: inviteCodes.count,
                    monthlyActivity: novaAnalytics.monthlyActivity,
                    groupActivity: novaAnalytics.groupActivity
                )
            )
        }

        if approvedQueueIds.contains(4) {
            approved.append(
                AdminArtistAnalyticsItem(
                    artistId: 4,
                    stageName: "Echo Pulse",
                    email: "echo@creators.example.com",
                    totalSubscribers: 268,
                    activeEsp32Devices: 169,
                    broadcastsSent: 38,
                    averageOpenRatePercent: 91,
                    inviteGroupCount: 4,
                    monthlyActivity: [
                        MonthlyActivityPoint(month: "May", broadcasts: 8, opens: 148, newFans: 18),
                        MonthlyActivityPoint(month: "Jun", broadcasts: 9, opens: 169, newFans: 20),
                        MonthlyActivityPoint(month: "Jul", broadcasts: 10, opens: 195, newFans: 22),
                        MonthlyActivityPoint(month: "Aug", broadcasts: 13, opens: 240, newFans: 28),
                        MonthlyActivityPoint(month: "Sep", broadcasts: 12, opens: 228, newFans: 25),
                        MonthlyActivityPoint(month: "Oct", broadcasts: 16, opens: 296, newFans: 34),
                        MonthlyActivityPoint(month: "Nov", broadcasts: 19, opens: 344, newFans: 39),
                        MonthlyActivityPoint(month: "Dec", broadcasts: 23, opens: 412, newFans: 46)
                    ],
                    groupActivity: [
                        InviteGroupActivity(code: "ECHO-VINYL", groupName: "Vinyl Collectors", memberCount: 96, activeEsp32Count: 70, broadcastsSent: 14, openRatePercent: 94),
                        InviteGroupActivity(code: "ECHO-TOUR", groupName: "Tokyo Dome VIP", memberCount: 78, activeEsp32Count: 52, broadcastsSent: 11, openRatePercent: 91),
                        InviteGroupActivity(code: "ECHO-DEMO", groupName: "Studio Demos", memberCount: 56, activeEsp32Count: 28, broadcastsSent: 8, openRatePercent: 88),
                        InviteGroupActivity(code: "ECHO-MERCH", groupName: "Limited Merch Club", memberCount: 38, activeEsp32Count: 19, broadcastsSent: 5, openRatePercent: 85)
                    ]
                )
            )
        }

        if approvedQueueIds.contains(7) {
            approved.append(
                AdminArtistAnalyticsItem(
                    artistId: 7,
                    stageName: "Midnight Drift",
                    email: "drift@creators.example.com",
                    totalSubscribers: 196,
                    activeEsp32Devices: 118,
                    broadcastsSent: 25,
                    averageOpenRatePercent: 84,
                    inviteGroupCount: 3,
                    monthlyActivity: [
                        MonthlyActivityPoint(month: "May", broadcasts: 5, opens: 74, newFans: 9),
                        MonthlyActivityPoint(month: "Jun", broadcasts: 6, opens: 88, newFans: 11),
                        MonthlyActivityPoint(month: "Jul", broadcasts: 6, opens: 96, newFans: 12),
                        MonthlyActivityPoint(month: "Aug", broadcasts: 8, opens: 119, newFans: 16),
                        MonthlyActivityPoint(month: "Sep", broadcasts: 9, opens: 142, newFans: 18),
                        MonthlyActivityPoint(month: "Oct", broadcasts: 11, opens: 168, newFans: 21),
                        MonthlyActivityPoint(month: "Nov", broadcasts: 13, opens: 194, newFans: 25),
                        MonthlyActivityPoint(month: "Dec", broadcasts: 16, opens: 238, newFans: 30)
                    ],
                    groupActivity: [
                        InviteGroupActivity(code: "DRIFT-VIP", groupName: "Rooftop Insiders", memberCount: 94, activeEsp32Count: 61, broadcastsSent: 11, openRatePercent: 87),
                        InviteGroupActivity(code: "DRIFT-LATE", groupName: "Afterhours Club", memberCount: 64, activeEsp32Count: 37, broadcastsSent: 8, openRatePercent: 81),
                        InviteGroupActivity(code: "DRIFT-SUN", groupName: "Sunset Sessions", memberCount: 38, activeEsp32Count: 20, broadcastsSent: 6, openRatePercent: 83)
                    ]
                )
            )
        }

        if approvedQueueIds.contains(10) {
            approved.append(
                AdminArtistAnalyticsItem(
                    artistId: 10,
                    stageName: "Velvet Circuit",
                    email: "velvet@creators.example.com",
                    totalSubscribers: 142,
                    activeEsp32Devices: 89,
                    broadcastsSent: 21,
                    averageOpenRatePercent: 89,
                    inviteGroupCount: 3,
                    monthlyActivity: [
                        MonthlyActivityPoint(month: "May", broadcasts: 4, opens: 56, newFans: 8),
                        MonthlyActivityPoint(month: "Jun", broadcasts: 5, opens: 69, newFans: 10),
                        MonthlyActivityPoint(month: "Jul", broadcasts: 6, opens: 84, newFans: 11),
                        MonthlyActivityPoint(month: "Aug", broadcasts: 7, opens: 98, newFans: 13),
                        MonthlyActivityPoint(month: "Sep", broadcasts: 8, opens: 116, newFans: 15),
                        MonthlyActivityPoint(month: "Oct", broadcasts: 9, opens: 131, newFans: 17),
                        MonthlyActivityPoint(month: "Nov", broadcasts: 10, opens: 152, newFans: 19),
                        MonthlyActivityPoint(month: "Dec", broadcasts: 12, opens: 179, newFans: 22)
                    ],
                    groupActivity: [
                        InviteGroupActivity(code: "VELVET-LIVE", groupName: "Analog Lounge", memberCount: 66, activeEsp32Count: 44, broadcastsSent: 9, openRatePercent: 92),
                        InviteGroupActivity(code: "VELVET-TAPE", groupName: "Reel-to-Reel Club", memberCount: 48, activeEsp32Count: 29, broadcastsSent: 7, openRatePercent: 89),
                        InviteGroupActivity(code: "VELVET-JAZZ", groupName: "Midnight Jazz Sync", memberCount: 28, activeEsp32Count: 16, broadcastsSent: 5, openRatePercent: 84)
                    ]
                )
            )
        }

        if approvedQueueIds.contains(21) {
            approved.append(
                AdminArtistAnalyticsItem(
                    artistId: 21,
                    stageName: "Prism Echo",
                    email: "prism@creators.example.com",
                    totalSubscribers: 184,
                    activeEsp32Devices: 138,
                    broadcastsSent: 29,
                    averageOpenRatePercent: 93,
                    inviteGroupCount: 3,
                    monthlyActivity: [
                        MonthlyActivityPoint(month: "May", broadcasts: 5, opens: 82, newFans: 11),
                        MonthlyActivityPoint(month: "Jun", broadcasts: 6, opens: 101, newFans: 14),
                        MonthlyActivityPoint(month: "Jul", broadcasts: 8, opens: 132, newFans: 16),
                        MonthlyActivityPoint(month: "Aug", broadcasts: 9, opens: 156, newFans: 19),
                        MonthlyActivityPoint(month: "Sep", broadcasts: 11, opens: 188, newFans: 22),
                        MonthlyActivityPoint(month: "Oct", broadcasts: 13, opens: 224, newFans: 26),
                        MonthlyActivityPoint(month: "Nov", broadcasts: 15, opens: 262, newFans: 30),
                        MonthlyActivityPoint(month: "Dec", broadcasts: 18, opens: 310, newFans: 35)
                    ],
                    groupActivity: [
                        InviteGroupActivity(code: "PRISM-CLUB", groupName: "Hologram Sessions", memberCount: 88, activeEsp32Count: 70, broadcastsSent: 13, openRatePercent: 95),
                        InviteGroupActivity(code: "PRISM-LED", groupName: "Stage Light Sync", memberCount: 58, activeEsp32Count: 46, broadcastsSent: 10, openRatePercent: 93),
                        InviteGroupActivity(code: "PRISM-VID", groupName: "Video Premieres", memberCount: 38, activeEsp32Count: 22, broadcastsSent: 6, openRatePercent: 89)
                    ]
                )
            )
        }

        let alreadyIncluded = Set(approved.map(\.artistId))
        for verified in verificationQueue where verified.status.caseInsensitiveCompare("APPROVED") == .orderedSame && !alreadyIncluded.contains(verified.artistId) {
            let seedSubs = 52 + (verified.artistId * 7)
            let seedEsp = Int(Double(seedSubs) * 0.65)
            let prefix = String(verified.stageName.prefix(4)).uppercased().replacingOccurrences(of: " ", with: "")
            approved.append(
                AdminArtistAnalyticsItem(
                    artistId: verified.artistId,
                    stageName: verified.stageName,
                    email: verified.email,
                    totalSubscribers: seedSubs,
                    activeEsp32Devices: seedEsp,
                    broadcastsSent: 9,
                    averageOpenRatePercent: 85,
                    inviteGroupCount: 3,
                    monthlyActivity: [
                        MonthlyActivityPoint(month: "May", broadcasts: 1, opens: 14, newFans: 4),
                        MonthlyActivityPoint(month: "Jun", broadcasts: 1, opens: 19, newFans: 5),
                        MonthlyActivityPoint(month: "Jul", broadcasts: 2, opens: 28, newFans: 6),
                        MonthlyActivityPoint(month: "Aug", broadcasts: 2, opens: 36, newFans: 7),
                        MonthlyActivityPoint(month: "Sep", broadcasts: 3, opens: 48, newFans: 9),
                        MonthlyActivityPoint(month: "Oct", broadcasts: 3, opens: 58, newFans: 10),
                        MonthlyActivityPoint(month: "Nov", broadcasts: 4, opens: 74, newFans: 13),
                        MonthlyActivityPoint(month: "Dec", broadcasts: 6, opens: 98, newFans: 16)
                    ],
                    groupActivity: [
                        InviteGroupActivity(code: "\(prefix)-VIP", groupName: "Founding Members", memberCount: seedSubs / 2, activeEsp32Count: seedEsp / 2, broadcastsSent: 4, openRatePercent: 88),
                        InviteGroupActivity(code: "\(prefix)-LIVE", groupName: "Livestream Crew", memberCount: seedSubs / 3, activeEsp32Count: seedEsp / 3, broadcastsSent: 3, openRatePercent: 85),
                        InviteGroupActivity(code: "\(prefix)-ALL", groupName: "General Access", memberCount: seedSubs - (seedSubs / 2) - (seedSubs / 3), activeEsp32Count: seedEsp - (seedEsp / 2) - (seedEsp / 3), broadcastsSent: 2, openRatePercent: 81)
                    ]
                )
            )
        }

        let months = ["May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        let globalMonthly = months.enumerated().map { idx, month -> MonthlyActivityPoint in
            let broadcasts = approved.reduce(0) { sum, item in
                sum + (idx < item.monthlyActivity.count ? item.monthlyActivity[idx].broadcasts : 0)
            }
            let opens = approved.reduce(0) { sum, item in
                sum + (idx < item.monthlyActivity.count ? item.monthlyActivity[idx].opens : 0)
            }
            let newFans = approved.reduce(0) { sum, item in
                sum + (idx < item.monthlyActivity.count ? item.monthlyActivity[idx].newFans : 0)
            }
            return MonthlyActivityPoint(month: month, broadcasts: broadcasts, opens: opens, newFans: newFans)
        }

        let avgOpen = approved.isEmpty ? 0 : approved.reduce(0) { $0 + $1.averageOpenRatePercent } / approved.count
        return AdminPlatformAnalytics(
            totalApprovedArtists: approved.count,
            totalFans: approved.reduce(0) { $0 + $1.totalSubscribers },
            totalBroadcasts: approved.reduce(0) { $0 + $1.broadcastsSent },
            totalActiveEsp32s: approved.reduce(0) { $0 + $1.activeEsp32Devices },
            globalOpenRatePercent: avgOpen,
            globalMonthlyActivity: globalMonthly,
            approvedArtists: approved
        )
    }

    private func computeGroupOpenRate(_ members: [InviteGroupMember], fallback: Int) -> Int {
        let totalReceived = members.reduce(0) { $0 + $1.alertsReceived }
        guard totalReceived > 0 else { return fallback }
        let totalOpened = members.reduce(0) { $0 + $1.alertsOpened }
        return min(100, max(0, (totalOpened * 100) / totalReceived))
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
                    joinedAt: "Just now",
                    groupName: "Main Fan Club",
                    inviteCode: "NOVA-2026"
                ),
                at: 0
            )
            var novaMembers = inviteGroupMembers["NOVA-2026"] ?? []
            novaMembers.insert(
                InviteGroupMember(
                    fanId: newAccount.userId,
                    displayName: newAccount.username,
                    email: newAccount.email,
                    hasEsp32Connected: false,
                    esp32Name: nil,
                    esp32MacAddress: nil,
                    joinedAt: "Just now",
                    alertsOpened: 0,
                    alertsReceived: 0,
                    lastActiveAt: "Just now"
                ),
                at: 0
            )
            inviteGroupMembers["NOVA-2026"] = novaMembers
            if let novaIdx = inviteCodes.firstIndex(where: { $0.code == "NOVA-2026" }) {
                inviteCodes[novaIdx].uses += 1
            }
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

        let updatedUses: Int
        if let codeIdx = inviteCodes.firstIndex(where: { $0.code.caseInsensitiveCompare(normalized) == .orderedSame }) {
            let current = inviteCodes[codeIdx]
            var members = inviteGroupMembers[current.code] ?? []
            let alreadyInGroup = members.contains(where: { $0.fanId == fanProfile.fanId })
            let alreadyJoined = alreadyInGroup || fanJoinedCodes.contains(normalized)
            if !current.active || (!alreadyJoined && current.uses >= current.maxUses) {
                return respond(400, MessageResponse(message: "Invite code has expired or reached max uses"))
            }
            let hasEsp32 = !(fanProfile.esp32MacAddress ?? "").isEmpty
            if !alreadyInGroup {
                members.insert(
                    InviteGroupMember(
                        fanId: fanProfile.fanId,
                        displayName: fanProfile.displayName,
                        email: "fan@mock.com",
                        hasEsp32Connected: hasEsp32,
                        esp32Name: fanProfile.bluetoothName,
                        esp32MacAddress: fanProfile.esp32MacAddress,
                        joinedAt: "Just now",
                        alertsOpened: 0,
                        alertsReceived: 0,
                        lastActiveAt: "Just now"
                    ),
                    at: 0
                )
                inviteGroupMembers[current.code] = members
            }
            if !alreadyJoined {
                updatedUses = current.uses + 1
                inviteCodes[codeIdx].uses = updatedUses
                if hasEsp32 {
                    inviteCodes[codeIdx].activeEsp32Count = current.activeEsp32Count + 1
                }
            } else {
                updatedUses = current.uses
            }
        } else {
            let alreadyJoined = fanJoinedCodes.contains(normalized)
            if alreadyJoined {
                updatedUses = matchedArtist.groupMemberCount
            } else {
                let incremented = matchedArtist.groupMemberCount + 1
                var updatedMapped = matchedArtist
                updatedMapped.groupMemberCount = incremented
                inviteCodeToArtist[normalized] = updatedMapped
                updatedUses = incremented
            }
        }

        fanJoinedCodes.insert(normalized)
        if matchedArtist.artistId == 2 && !fanRoster.contains(where: { $0.fanId == fanProfile.fanId }) {
            fanRoster.insert(
                FanRosterEntry(
                    fanId: fanProfile.fanId,
                    displayName: fanProfile.displayName,
                    hasEsp32Connected: !(fanProfile.esp32MacAddress ?? "").isEmpty,
                    joinedAt: "Just now",
                    groupName: matchedArtist.groupName,
                    inviteCode: normalized
                ),
                at: 0
            )
        }
        let enrichedArtist = ArtistSummary(
            artistId: matchedArtist.artistId,
            stageName: matchedArtist.stageName,
            bio: matchedArtist.bio,
            profilePicture: matchedArtist.profilePicture,
            subscribedAt: matchedArtist.subscribedAt,
            inviteCode: normalized,
            groupName: matchedArtist.groupName,
            groupDescription: matchedArtist.groupDescription,
            groupMemberCount: updatedUses
        )
        if let existingSubIdx = subscriptions.firstIndex(where: { $0.artistId == matchedArtist.artistId }) {
            subscriptions[existingSubIdx] = enrichedArtist
        } else {
            subscriptions.insert(enrichedArtist, at: 0)
        }

        let groupLabel = enrichedArtist.groupName.map { " (\($0))" } ?? ""
        return respond(200, MessageResponse(message: "Joined \(enrichedArtist.stageName)\(groupLabel)"))
    }

    private func handleBroadcast(_ bodyData: Data?) -> (Int, Data) {
        guard let req = decode(BroadcastRequest.self, from: bodyData) else {
            return respond(400, MessageResponse(message: "Invalid broadcast payload"))
        }
        let targetCode = req.targetInviteCode?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        let cleanedTarget = (targetCode?.isEmpty == false) ? targetCode : nil
        let targetGroupIdx = cleanedTarget.flatMap { code in
            inviteCodes.firstIndex(where: { $0.code.caseInsensitiveCompare(code) == .orderedSame })
        }
        if let cleanedTarget, targetGroupIdx == nil {
            return respond(404, MessageResponse(message: "Invite group \(cleanedTarget) not found"))
        }

        broadcastsSent += 1
        if !artistMonthlyActivity.isEmpty {
            let lastIdx = artistMonthlyActivity.count - 1
            artistMonthlyActivity[lastIdx].broadcasts += 1
            artistMonthlyActivity[lastIdx].opens += 12
        }

        let mode = req.ledMode.uppercased()
        switch mode {
        case "BLINK": blinkingNodesCount += 1
        case "SOLID_ON": solidOnNodesCount += 1
        case "OFF": if blinkingNodesCount > 0 { blinkingNodesCount -= 1 }
        default: break
        }

        let recipientCount: Int
        let resolvedGroupName: String?
        let resolvedGroupCode: String?
        if let idx = targetGroupIdx {
            inviteCodes[idx].broadcastsSent += 1
            let group = inviteCodes[idx]
            resolvedGroupCode = group.code
            resolvedGroupName = group.groupName ?? group.code

            if var monthly = inviteGroupMonthlyActivity[group.code], !monthly.isEmpty {
                let lastIdx = monthly.count - 1
                monthly[lastIdx].broadcasts += 1
                monthly[lastIdx].opens += max(1, group.uses / 2)
                inviteGroupMonthlyActivity[group.code] = monthly
            }
            if var members = inviteGroupMembers[group.code] {
                for mIdx in members.indices {
                    members[mIdx].alertsReceived += 1
                }
                inviteGroupMembers[group.code] = members
                recipientCount = max(group.uses, members.count)
            } else {
                recipientCount = group.uses
            }
        } else {
            recipientCount = fanRoster.count + 140
            resolvedGroupName = nil
            resolvedGroupCode = nil
        }

        let newNotif = NotificationItem(
            notificationId: nextNotificationId,
            artistId: 2,
            artistName: "DJ Nova",
            groupName: resolvedGroupName,
            inviteCode: resolvedGroupCode,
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

        let eventSuffix = resolvedGroupCode.map { "_\($0)" } ?? ""
        telemetryEvents.insert(
            BleTelemetryEvent(
                macAddress: fanProfile.esp32MacAddress ?? "AA:BB:CC:11:22:33",
                eventType: "BROADCAST_\(mode)\(eventSuffix)",
                timestamp: "Just now"
            ),
            at: 0
        )

        let id = nextBroadcastId
        nextBroadcastId += 1
        return respond(
            200,
            BroadcastResponse(
                broadcastId: id,
                recipientCount: recipientCount,
                status: "SENT",
                targetInviteCode: resolvedGroupCode,
                targetGroupName: resolvedGroupName ?? "All Subscribers"
            )
        )
    }

    private func handleCreateInviteCode(_ bodyData: Data?) -> (Int, Data) {
        guard let req = decode(CreateInviteCodeRequest.self, from: bodyData) else {
            return respond(400, MessageResponse(message: "Invalid invite code request"))
        }
        let suffix = nextInviteSuffix
        nextInviteSuffix += 1
        let code = "NOVA-\(suffix)"

        let trimmedName = req.groupName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let cleanGroupName = trimmedName.isEmpty ? "Fan Group #\(suffix)" : trimmedName
        let trimmedDesc = req.description?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let cleanDescription = trimmedDesc.isEmpty
            ? "Exclusive invite group for DJ Nova subscribers"
            : trimmedDesc

        let created = InviteCodeResponse(
            code: code,
            uses: 0,
            maxUses: max(1, req.maxUses),
            expiresAt: "2026-12-31",
            active: true,
            groupName: cleanGroupName,
            description: cleanDescription,
            activeEsp32Count: 0,
            broadcastsSent: 0
        )
        inviteCodes.insert(created, at: 0)
        inviteGroupMembers[code] = []
        inviteGroupMonthlyActivity[code] = [
            MonthlyActivityPoint(month: "May", broadcasts: 0, opens: 0, newFans: 0),
            MonthlyActivityPoint(month: "Jun", broadcasts: 0, opens: 0, newFans: 0),
            MonthlyActivityPoint(month: "Jul", broadcasts: 0, opens: 0, newFans: 0),
            MonthlyActivityPoint(month: "Aug", broadcasts: 0, opens: 0, newFans: 0),
            MonthlyActivityPoint(month: "Sep", broadcasts: 0, opens: 0, newFans: 0),
            MonthlyActivityPoint(month: "Oct", broadcasts: 0, opens: 0, newFans: 0),
            MonthlyActivityPoint(month: "Nov", broadcasts: 0, opens: 0, newFans: 0),
            MonthlyActivityPoint(month: "Dec", broadcasts: 0, opens: 0, newFans: 0)
        ]
        inviteCodeToArtist[code] = ArtistSummary(
            artistId: 2,
            stageName: "DJ Nova",
            bio: "Synthwave & live modular sets",
            profilePicture: nil,
            subscribedAt: "2026-12-08",
            inviteCode: code,
            groupName: cleanGroupName,
            groupDescription: cleanDescription,
            groupMemberCount: 0
        )
        return respond(200, created)
    }

    private func handleGetInviteGroupDetail(rawCode: String) -> (Int, Data) {
        let code = rawCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard let group = inviteCodes.first(where: { $0.code.caseInsensitiveCompare(code) == .orderedSame }) else {
            return respond(404, MessageResponse(message: "Invite group \(code) not found"))
        }
        let members = inviteGroupMembers[group.code] ?? []
        let monthly = inviteGroupMonthlyActivity[group.code] ?? []
        let detail = InviteGroupDetailResponse(
            code: group.code,
            groupName: group.groupName ?? group.code,
            description: group.description ?? "Artist invite code group",
            uses: group.uses,
            maxUses: group.maxUses,
            expiresAt: group.expiresAt,
            active: group.active,
            activeEsp32Count: max(group.activeEsp32Count, members.filter(\.hasEsp32Connected).count),
            broadcastsSent: group.broadcastsSent,
            averageOpenRatePercent: computeGroupOpenRate(members, fallback: members.isEmpty ? 0 : 85),
            members: members,
            monthlyActivity: monthly
        )
        return respond(200, detail)
    }

    private func handleUpdateInviteCodeStatus(rawCode: String, bodyData: Data?) -> (Int, Data) {
        let code = rawCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard let idx = inviteCodes.firstIndex(where: { $0.code.caseInsensitiveCompare(code) == .orderedSame }) else {
            return respond(404, MessageResponse(message: "Invite group \(code) not found"))
        }
        guard let req = decode(UpdateInviteCodeStatusRequest.self, from: bodyData) else {
            return respond(400, MessageResponse(message: "Invalid status update payload"))
        }
        inviteCodes[idx].active = req.active
        let updated = inviteCodes[idx]
        telemetryEvents.insert(
            BleTelemetryEvent(
                macAddress: "ARTIST-GROUP",
                eventType: "INVITE_\(updated.code)_\(req.active ? "ACTIVATED" : "PAUSED")",
                timestamp: "Just now"
            ),
            at: 0
        )
        return respond(200, updated)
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

    private func syncFanEsp32State(hasEsp32: Bool, macAddress: String?, bluetoothName: String?) {
        for idx in fanRoster.indices where fanRoster[idx].fanId == fanProfile.fanId {
            fanRoster[idx].hasEsp32Connected = hasEsp32
        }
        for code in Array(inviteGroupMembers.keys) {
            guard var members = inviteGroupMembers[code] else { continue }
            guard let mIdx = members.firstIndex(where: { $0.fanId == fanProfile.fanId }) else { continue }
            let wasConnected = members[mIdx].hasEsp32Connected
            members[mIdx].hasEsp32Connected = hasEsp32
            members[mIdx].esp32Name = hasEsp32 ? bluetoothName : nil
            members[mIdx].esp32MacAddress = hasEsp32 ? macAddress : nil
            inviteGroupMembers[code] = members

            if wasConnected != hasEsp32,
               let codeIdx = inviteCodes.firstIndex(where: { $0.code.caseInsensitiveCompare(code) == .orderedSame }) {
                let delta = hasEsp32 ? 1 : -1
                inviteCodes[codeIdx].activeEsp32Count = max(0, inviteCodes[codeIdx].activeEsp32Count + delta)
            }
        }
    }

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

    private func matchStringSegment(_ path: String, prefix: String) -> String? {
        guard path.hasPrefix(prefix) else { return nil }
        let start = path.index(path.startIndex, offsetBy: prefix.count)
        guard start < path.endIndex else { return nil }
        let slice = String(path[start...])
        guard !slice.isEmpty, !slice.contains("/") else { return nil }
        return slice.removingPercentEncoding ?? slice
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
