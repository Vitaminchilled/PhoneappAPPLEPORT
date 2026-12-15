import XCTest
@testable import Blink

final class MockBackendTests: XCTestCase {

    override func setUp() {
        super.setUp()
        ApiClient.shared.resetForTesting()
        ApiClient.shared.setMockModeForTesting(true)
        TokenManager.shared.clearAll()
    }

    override func tearDown() {
        ApiClient.shared.resetForTesting()
        TokenManager.shared.clearAll()
        super.tearDown()
    }

    func testDemoLoginRoutesAllThreeRoles() async throws {
        let fan = try await ApiClient.shared.login(email: "fan@mock.com", password: "password")
        XCTAssertEqual(fan.role, "FAN")
        XCTAssertFalse(fan.token.isEmpty)

        let artist = try await ApiClient.shared.login(email: "artist@mock.com", password: "password")
        XCTAssertEqual(artist.role, "ARTIST")

        let admin = try await ApiClient.shared.login(email: "admin@mock.com", password: "password")
        XCTAssertEqual(admin.role, "ADMIN")
    }

    func testRegisterArtistAppearsInAdminVerificationQueueAndPasswordResetWorks() async throws {
        let reg = try await ApiClient.shared.register(
            username: "Neon Pulse",
            email: "neon@creators.example.com",
            password: "initialPassword",
            role: "ARTIST"
        )
        XCTAssertEqual(reg.role, "ARTIST")

        let queue = try await ApiClient.shared.getArtistVerificationQueue()
        XCTAssertTrue(queue.contains(where: { $0.stageName == "Neon Pulse" && $0.status == "PENDING" }))

        let forgot = try await ApiClient.shared.requestPasswordReset(email: "neon@creators.example.com")
        XCTAssertTrue(forgot.message.contains(MockBackendStore.demoResetCode))

        let reset = try await ApiClient.shared.resetPassword(
            email: "neon@creators.example.com",
            resetCode: MockBackendStore.demoResetCode,
            newPassword: "newSecurePassword"
        )
        XCTAssertTrue(reset.message.contains("updated"))

        let relogin = try await ApiClient.shared.login(
            email: "neon@creators.example.com",
            password: "newSecurePassword"
        )
        XCTAssertEqual(relogin.userId, reg.userId)
    }

    func testAdminApproveRevokeAndModerationPersistToTelemetryAuditLog() async throws {
        let approved = try await ApiClient.shared.verifyArtist(artistId: 5, approved: true)
        XCTAssertEqual(approved.status, "APPROVED")

        let revoked = try await ApiClient.shared.verifyArtist(artistId: 6, approved: false)
        XCTAssertEqual(revoked.status, "REVOKED")

        let queueAfter = try await ApiClient.shared.getArtistVerificationQueue()
        XCTAssertEqual(queueAfter.first(where: { $0.artistId == 5 })?.status, "APPROVED")
        XCTAssertEqual(queueAfter.first(where: { $0.artistId == 6 })?.status, "REVOKED")

        let initialMod = try await ApiClient.shared.getModerationQueue()
        XCTAssertEqual(initialMod.count, 9)

        _ = try await ApiClient.shared.submitModerationAction(itemId: 301, action: "REMOVE")
        _ = try await ApiClient.shared.submitModerationAction(itemId: 302, action: "DISMISS")

        let afterMod = try await ApiClient.shared.getModerationQueue()
        XCTAssertEqual(afterMod.count, 7)

        let telemetry = try await ApiClient.shared.getBleTelemetry()
        let eventTypes = telemetry.recentEvents.map(\.eventType)
        XCTAssertTrue(eventTypes.contains("ARTIST_5_APPROVED"))
        XCTAssertTrue(eventTypes.contains("ARTIST_6_REVOKED"))
        XCTAssertTrue(eventTypes.contains("MOD_301_REMOVE"))
        XCTAssertTrue(eventTypes.contains("MOD_302_DISMISS"))
    }

    func testArtistBroadcastDeliveredToFanAlertsAndMarkedRead() async throws {
        let beforeAnalytics = try await ApiClient.shared.getArtistAnalytics()
        let broadcast = try await ApiClient.shared.broadcastNotification(
            BroadcastRequest(
                title: "Blue Stage Encore",
                message: "Light up your Blink LED!",
                linkUrl: "https://example.com/encore",
                linkLabel: "Watch Live",
                ledMode: "SOLID_ON"
            )
        )
        XCTAssertEqual(broadcast.status, "SENT")

        let afterAnalytics = try await ApiClient.shared.getArtistAnalytics()
        XCTAssertEqual(afterAnalytics.broadcastsSent, beforeAnalytics.broadcastsSent + 1)

        let fanAlerts = try await ApiClient.shared.getNotifications()
        let newest = try XCTUnwrap(fanAlerts.first)
        XCTAssertEqual(newest.title, "Blue Stage Encore")
        XCTAssertFalse(newest.readStatus)

        _ = try await ApiClient.shared.markAsRead(notificationId: newest.notificationId)
        let refreshedAlerts = try await ApiClient.shared.getNotifications()
        XCTAssertEqual(refreshedAlerts.first(where: { $0.notificationId == newest.notificationId })?.readStatus, true)
    }

    func testInviteCodeGenerationRedemptionUnsubscribeAndEsp32PairForget() async throws {
        let generated = try await ApiClient.shared.createInviteCode(
            maxUses: 25,
            groupName: "Backstage Pass",
            description: "Soundcheck access"
        )
        XCTAssertEqual(generated.code, "NOVA-100")
        XCTAssertEqual(generated.groupName, "Backstage Pass")
        XCTAssertEqual(generated.description, "Soundcheck access")

        let allCodes = try await ApiClient.shared.getInviteCodes()
        XCTAssertTrue(allCodes.contains(where: { $0.code == "NOVA-100" }))

        _ = try await ApiClient.shared.joinWithInviteCode("SOLAR-2026")
        let subsAfterJoin = try await ApiClient.shared.getSubscriptions()
        XCTAssertTrue(subsAfterJoin.contains(where: { $0.stageName == "Solaris Live" && $0.groupName == "Solaris Launch Squad" }))

        _ = try await ApiClient.shared.unsubscribe(artistId: 5)
        let subsAfterUnsub = try await ApiClient.shared.getSubscriptions()
        XCTAssertFalse(subsAfterUnsub.contains(where: { $0.artistId == 5 }))

        // ESP32 Forget & Re-pair
        let beforeTelemetry = try await ApiClient.shared.getBleTelemetry()
        _ = try await ApiClient.shared.forgetEsp32()
        let profileAfterForget = try await ApiClient.shared.getFanProfile()
        XCTAssertNil(profileAfterForget.esp32MacAddress)

        let updatedProfile = try await ApiClient.shared.updateEsp32(
            macAddress: "12345678-1234-1234-1234-1234567890AB",
            bluetoothName: "ESP32_Command_Node"
        )
        XCTAssertEqual(updatedProfile.esp32MacAddress, "12345678-1234-1234-1234-1234567890AB")
        let afterTelemetry = try await ApiClient.shared.getBleTelemetry()
        XCTAssertEqual(afterTelemetry.activeNodes, beforeTelemetry.activeNodes)
    }

    func testDuplicateInviteRedemptionIsIdempotentAndInvalidModerationActionFails() async throws {
        let beforeCodes = try await ApiClient.shared.getInviteCodes()
        let vipBefore = try XCTUnwrap(beforeCodes.first(where: { $0.code == "VIP-BACKSTAGE" }))

        // Alex Fan is already a member of VIP-BACKSTAGE, so re-joining must not inflate uses or ESP32 count
        let msg = try await ApiClient.shared.joinWithInviteCode("VIP-BACKSTAGE")
        XCTAssertTrue(msg.message.contains("DJ Nova"))

        let afterCodes = try await ApiClient.shared.getInviteCodes()
        let vipAfter = try XCTUnwrap(afterCodes.first(where: { $0.code == "VIP-BACKSTAGE" }))
        XCTAssertEqual(vipAfter.uses, vipBefore.uses)
        XCTAssertEqual(vipAfter.activeEsp32Count, vipBefore.activeEsp32Count)

        // External artist code joined twice should only increment groupMemberCount once
        _ = try await ApiClient.shared.joinWithInviteCode("SOLAR-2026")
        let solarFirst = try XCTUnwrap((try await ApiClient.shared.getSubscriptions()).first(where: { $0.artistId == 5 }))
        _ = try await ApiClient.shared.joinWithInviteCode("SOLAR-2026")
        let solarSecond = try XCTUnwrap((try await ApiClient.shared.getSubscriptions()).first(where: { $0.artistId == 5 }))
        XCTAssertEqual(solarSecond.groupMemberCount, solarFirst.groupMemberCount)

        do {
            _ = try await ApiClient.shared.submitModerationAction(itemId: 301, action: "INVALID")
            XCTFail("Expected 400 error for unsupported moderation action")
        } catch let ApiError.httpError(statusCode, _) {
            XCTAssertEqual(statusCode, 400)
        }
    }

    func testInvalidLoginReturns401AndDuplicateRegistrationReturns409() async throws {
        do {
            _ = try await ApiClient.shared.login(email: "fan@mock.com", password: "wrong")
            XCTFail("Expected 401 for wrong password")
        } catch let ApiError.httpError(statusCode, _) {
            XCTAssertEqual(statusCode, 401)
        }

        do {
            _ = try await ApiClient.shared.register(
                username: "Duplicate Fan",
                email: "fan@mock.com",
                password: "password123",
                role: "FAN"
            )
            XCTFail("Expected 409 for duplicate email")
        } catch let ApiError.httpError(statusCode, _) {
            XCTAssertEqual(statusCode, 409)
        }
    }

    func testNewFanRegistrationAppearsInArtistAnalyticsRoster() async throws {
        let reg = try await ApiClient.shared.register(
            username: "Taylor Wave",
            email: "taylor@example.com",
            password: "fanpass123",
            role: "FAN"
        )
        XCTAssertEqual(reg.role, "FAN")

        let analytics = try await ApiClient.shared.getArtistAnalytics()
        XCTAssertTrue(analytics.fans.contains(where: { $0.displayName == "Taylor Wave" }))
    }

    func testSolidOnBroadcastAndForgetEsp32UpdateBleTelemetryCountersAndAuditEvents() async throws {
        let beforeTelemetry = try await ApiClient.shared.getBleTelemetry()

        _ = try await ApiClient.shared.broadcastNotification(
            BroadcastRequest(
                title: "Surprise Encore!",
                message: "Jump back in for track #2",
                linkUrl: "https://example.com/encore",
                linkLabel: "Watch",
                ledMode: "SOLID_ON"
            )
        )
        let afterBroadcast = try await ApiClient.shared.getBleTelemetry()
        XCTAssertEqual(afterBroadcast.solidOnNodes, beforeTelemetry.solidOnNodes + 1)
        XCTAssertEqual(afterBroadcast.recentEvents.first?.eventType, "BROADCAST_SOLID_ON")

        _ = try await ApiClient.shared.forgetEsp32()
        let afterUnpair = try await ApiClient.shared.getBleTelemetry()
        XCTAssertEqual(afterUnpair.activeNodes, beforeTelemetry.activeNodes - 1)
        XCTAssertEqual(afterUnpair.recentEvents.first?.eventType, "DEVICE_UNPAIRED")
    }

    func testUnsubscribeHidesAllArtistAlertsAndRemovesAllArtistGroupMemberships() async throws {
        // Echo Pulse (artist 4) has unread 102, read 106, and global 111
        let beforeAlerts = try await ApiClient.shared.getNotifications()
        XCTAssertTrue(beforeAlerts.contains(where: { $0.notificationId == 102 && !$0.readStatus }))
        XCTAssertEqual(beforeAlerts.first(where: { $0.notificationId == 102 })?.artistName, "Echo Pulse")

        _ = try await ApiClient.shared.unsubscribe(artistId: 4)
        let afterEchoUnsub = try await ApiClient.shared.getNotifications()
        XCTAssertFalse(afterEchoUnsub.contains(where: { $0.artistId == 4 }))

        // Unsubscribing from DJ Nova (artist 2) must remove Alex Fan from all DJ Nova groups and hide all DJ Nova alerts
        let vipBefore = try await ApiClient.shared.getInviteGroupDetail(code: "VIP-BACKSTAGE")
        XCTAssertTrue(vipBefore.members.contains(where: { $0.fanId == 1 }))

        _ = try await ApiClient.shared.unsubscribe(artistId: 2)
        let vipAfter = try await ApiClient.shared.getInviteGroupDetail(code: "VIP-BACKSTAGE")
        XCTAssertFalse(vipAfter.members.contains(where: { $0.fanId == 1 }))
        XCTAssertEqual(vipAfter.uses, vipBefore.uses - 1)

        let afterNovaUnsub = try await ApiClient.shared.getNotifications()
        XCTAssertFalse(afterNovaUnsub.contains(where: { $0.artistId == 2 }))

        // Verify flexible Codable decoding for PRD schema aliases (id, isRead, actionUrl, esp32DeviceName)
        let prdNotifJson = Data(#"{"id":77,"artistName":"DJ Nova","artistAvatarUrl":"https://example.com/a.png","groupName":"VIP Backstage","inviteCode":"VIP-BACKSTAGE","title":"Drop","message":"Out now","actionUrl":"https://example.com/drop","createdAt":"2026-12-08T20:15:00Z","isRead":false}"#.utf8)
        let decodedNotif = try JSONDecoder().decode(NotificationItem.self, from: prdNotifJson)
        XCTAssertEqual(decodedNotif.notificationId, 77)
        XCTAssertEqual(decodedNotif.artistName, "DJ Nova")
        XCTAssertEqual(decodedNotif.groupName, "VIP Backstage")
        XCTAssertEqual(decodedNotif.inviteCode, "VIP-BACKSTAGE")
        XCTAssertEqual(decodedNotif.linkUrl, "https://example.com/drop")
        XCTAssertFalse(decodedNotif.readStatus)

        let prdProfileJson = Data(#"{"fanId":9,"displayName":"Fan","esp32MacAddress":"AA:BB:CC:11:22:33","esp32DeviceName":"ESP32_Command_Node"}"#.utf8)
        let decodedProfile = try JSONDecoder().decode(FanProfile.self, from: prdProfileJson)
        XCTAssertEqual(decodedProfile.bluetoothName, "ESP32_Command_Node")

        XCTAssertEqual(BlinkDateFormatter.formatAlertTimestamp("2026-12-08 20:15"), "Dec 08, 2026 20:15")
        XCTAssertEqual(BlinkDateFormatter.formatAlertTimestamp("Just now"), "Just now")
    }

    func testExpandedMockDatasetSeedsRichGroupsMembersAlertsAndAnalytics() async throws {
        let codes = try await ApiClient.shared.getInviteCodes()
        XCTAssertEqual(codes.count, 8)
        XCTAssertEqual(codes.first(where: { $0.code == "STUDIO-BETA" })?.active, false)
        let vinylVault = try XCTUnwrap(codes.first(where: { $0.code == "VINYL-VAULT" }))
        XCTAssertEqual(vinylVault.uses, vinylVault.maxUses)

        let novaDetail = try await ApiClient.shared.getInviteGroupDetail(code: "NOVA-2026")
        XCTAssertEqual(novaDetail.members.count, 8)
        XCTAssertEqual(novaDetail.monthlyActivity.count, 8)

        let vipDetail = try await ApiClient.shared.getInviteGroupDetail(code: "VIP-BACKSTAGE")
        XCTAssertEqual(vipDetail.members.count, 7)
        XCTAssertTrue(vipDetail.members.contains(where: { $0.lastActiveAt == nil }))

        let subs = try await ApiClient.shared.getSubscriptions()
        XCTAssertEqual(subs.count, 5)

        let alerts = try await ApiClient.shared.getNotifications()
        XCTAssertEqual(alerts.count, 12)
        XCTAssertEqual(alerts.filter { !$0.readStatus }.count, 5)
        XCTAssertFalse(alerts.contains(where: { $0.inviteCode == "BLINK-EARLY" }))

        let analytics = try await ApiClient.shared.getArtistAnalytics()
        XCTAssertEqual(analytics.fans.count, 20)
        XCTAssertEqual(analytics.monthlyActivity.count, 8)
        XCTAssertEqual(analytics.groupActivity.count, 8)

        let verification = try await ApiClient.shared.getArtistVerificationQueue()
        XCTAssertEqual(verification.count, 12)

        let platform = try await ApiClient.shared.getAdminAnalytics()
        XCTAssertEqual(platform.totalApprovedArtists, 5)
        XCTAssertEqual(platform.globalMonthlyActivity.count, 8)
    }

    func testInviteGroupDetailStatusToggleAndFullOrPausedCodeRejection() async throws {
        // Full code VINYL-VAULT rejects new join
        do {
            _ = try await ApiClient.shared.joinWithInviteCode("VINYL-VAULT")
            XCTFail("Expected 400 for full invite group")
        } catch let ApiError.httpError(statusCode, _) {
            XCTAssertEqual(statusCode, 400)
        }

        // Pre-paused STUDIO-BETA rejects join until reactivated
        do {
            _ = try await ApiClient.shared.joinWithInviteCode("STUDIO-BETA")
            XCTFail("Expected 400 for paused invite group")
        } catch let ApiError.httpError(statusCode, _) {
            XCTAssertEqual(statusCode, 400)
        }

        let activated = try await ApiClient.shared.updateInviteCodeStatus(code: "STUDIO-BETA", active: true)
        XCTAssertTrue(activated.active)

        let joined = try await ApiClient.shared.joinWithInviteCode("STUDIO-BETA")
        XCTAssertTrue(joined.message.contains("Studio Firmware Beta"))

        let detailAfter = try await ApiClient.shared.getInviteGroupDetail(code: "STUDIO-BETA")
        XCTAssertTrue(detailAfter.members.contains(where: { $0.fanId == 1 }))
    }

    func testTargetedBroadcastUpdatesGroupStatsAndUnlocksGroupAlertsOnJoin() async throws {
        // Group-locked alert 113 (BLINK-EARLY) is hidden initially, then visible after joining BLINK-EARLY
        let beforeAlerts = try await ApiClient.shared.getNotifications()
        XCTAssertFalse(beforeAlerts.contains(where: { $0.notificationId == 113 }))

        let targeted = try await ApiClient.shared.broadcastNotification(
            BroadcastRequest(
                title: "VIP Soundcheck Doors",
                message: "Head to Gate B with your Blink node.",
                ledMode: "BLINK",
                targetInviteCode: "VIP-BACKSTAGE"
            )
        )
        XCTAssertEqual(targeted.targetInviteCode, "VIP-BACKSTAGE")
        XCTAssertEqual(targeted.targetGroupName, "VIP Backstage")
        XCTAssertEqual(targeted.recipientCount, 14)

        let afterTargetedAlerts = try await ApiClient.shared.getNotifications()
        XCTAssertEqual(afterTargetedAlerts.first?.title, "VIP Soundcheck Doors")
        XCTAssertEqual(afterTargetedAlerts.first?.inviteCode, "VIP-BACKSTAGE")

        _ = try await ApiClient.shared.joinWithInviteCode("BLINK-EARLY")
        let unlockedAlerts = try await ApiClient.shared.getNotifications()
        XCTAssertTrue(unlockedAlerts.contains(where: { $0.notificationId == 113 }))

        // Unknown target invite group returns 404
        do {
            _ = try await ApiClient.shared.broadcastNotification(
                BroadcastRequest(
                    title: "Bad Group",
                    message: "Should fail",
                    ledMode: "BLINK",
                    targetInviteCode: "NO-SUCH-GROUP"
                )
            )
            XCTFail("Expected 404 for unknown target invite group")
        } catch let ApiError.httpError(statusCode, _) {
            XCTAssertEqual(statusCode, 404)
        }
    }

    func testAdminPlatformAnalyticsReflectsApprovalAndRevocation() async throws {
        let initial = try await ApiClient.shared.getAdminAnalytics()
        XCTAssertEqual(initial.totalApprovedArtists, 5)
        XCTAssertFalse(initial.approvedArtists.contains(where: { $0.artistId == 5 }))

        _ = try await ApiClient.shared.verifyArtist(artistId: 5, approved: true)
        let afterApprove = try await ApiClient.shared.getAdminAnalytics()
        XCTAssertEqual(afterApprove.totalApprovedArtists, 6)
        let solaris = try XCTUnwrap(afterApprove.approvedArtists.first(where: { $0.artistId == 5 }))
        XCTAssertEqual(solaris.monthlyActivity.count, 8)
        XCTAssertEqual(solaris.groupActivity.count, 3)

        _ = try await ApiClient.shared.verifyArtist(artistId: 2, approved: false)
        let afterRevoke = try await ApiClient.shared.getAdminAnalytics()
        XCTAssertEqual(afterRevoke.totalApprovedArtists, 5)
        XCTAssertFalse(afterRevoke.approvedArtists.contains(where: { $0.artistId == 2 }))
    }

    func testEsp32UnpairAndUnsubscribeSyncRosterAndInviteGroupCounts() async throws {
        let vipBefore = try await ApiClient.shared.getInviteGroupDetail(code: "VIP-BACKSTAGE")
        let vipEspBefore = vipBefore.activeEsp32Count
        XCTAssertEqual(vipBefore.members.first(where: { $0.fanId == 1 })?.hasEsp32Connected, true)

        // Forget ESP32 -> syncs fanRoster, member flag, and group activeEsp32Count
        _ = try await ApiClient.shared.forgetEsp32()
        let vipAfterUnpair = try await ApiClient.shared.getInviteGroupDetail(code: "VIP-BACKSTAGE")
        XCTAssertEqual(vipAfterUnpair.activeEsp32Count, vipEspBefore - 1)
        XCTAssertEqual(vipAfterUnpair.members.first(where: { $0.fanId == 1 })?.hasEsp32Connected, false)
        let rosterAfterUnpair = try await ApiClient.shared.getArtistAnalytics().fans
        XCTAssertEqual(rosterAfterUnpair.first(where: { $0.fanId == 1 })?.hasEsp32Connected, false)

        // Unsubscribing while unpaired must not double-decrement activeEsp32Count and must remove Alex Fan from roster
        _ = try await ApiClient.shared.unsubscribe(artistId: 2)
        let vipAfterUnsub = try await ApiClient.shared.getInviteGroupDetail(code: "VIP-BACKSTAGE")
        XCTAssertEqual(vipAfterUnsub.activeEsp32Count, vipEspBefore - 1)
        let rosterAfterUnsub = try await ApiClient.shared.getArtistAnalytics().fans
        XCTAssertFalse(rosterAfterUnsub.contains(where: { $0.fanId == 1 }))

        // Re-pair and re-join restores Alex Fan to roster and increments activeEsp32Count
        _ = try await ApiClient.shared.updateEsp32(macAddress: "22:33:44:55:66:77", bluetoothName: "RePaired_ESP32")
        _ = try await ApiClient.shared.joinWithInviteCode("VIP-BACKSTAGE")
        let vipAfterRejoin = try await ApiClient.shared.getInviteGroupDetail(code: "VIP-BACKSTAGE")
        XCTAssertEqual(vipAfterRejoin.activeEsp32Count, vipEspBefore)
        XCTAssertEqual(vipAfterRejoin.members.first(where: { $0.fanId == 1 })?.hasEsp32Connected, true)
        let rosterAfterRejoin = try await ApiClient.shared.getArtistAnalytics().fans
        XCTAssertTrue(rosterAfterRejoin.contains(where: { $0.fanId == 1 && $0.hasEsp32Connected }))
    }

    func testNewFanRegistrationSyncsNova2026GroupMembershipAndUses() async throws {
        let novaBefore = try await ApiClient.shared.getInviteGroupDetail(code: "NOVA-2026")
        _ = try await ApiClient.shared.register(
            username: "Casey Beat",
            email: "casey@example.com",
            password: "secretPassword",
            role: "FAN"
        )
        let novaAfter = try await ApiClient.shared.getInviteGroupDetail(code: "NOVA-2026")
        XCTAssertEqual(novaAfter.uses, novaBefore.uses + 1)
        XCTAssertTrue(novaAfter.members.contains(where: { $0.displayName == "Casey Beat" && $0.email == "casey@example.com" }))
    }

    func testBleTelemetrySummaryDecodesWhenRecentEventsOmitted() throws {
        let json = Data(#"{"activeNodes":42,"disconnectsLast24h":1,"writeRetriesLast24h":0,"solidOnNodes":5,"blinkingNodes":8}"#.utf8)
        let decoded = try JSONDecoder().decode(BleTelemetrySummary.self, from: json)
        XCTAssertEqual(decoded.activeNodes, 42)
        XCTAssertTrue(decoded.recentEvents.isEmpty)
        XCTAssertNil(decoded.platformAnalytics)
    }
}
