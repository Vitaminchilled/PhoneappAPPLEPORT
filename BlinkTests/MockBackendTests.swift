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
        XCTAssertEqual(initialMod.count, 4)

        _ = try await ApiClient.shared.submitModerationAction(itemId: 301, action: "REMOVE")
        _ = try await ApiClient.shared.submitModerationAction(itemId: 302, action: "DISMISS")

        let afterMod = try await ApiClient.shared.getModerationQueue()
        XCTAssertEqual(afterMod.count, 2)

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
        let generated = try await ApiClient.shared.createInviteCode(maxUses: 25)
        XCTAssertEqual(generated.code, "NOVA-100")

        let allCodes = try await ApiClient.shared.getInviteCodes()
        XCTAssertTrue(allCodes.contains(where: { $0.code == "NOVA-100" }))

        _ = try await ApiClient.shared.joinWithInviteCode("SOLAR-2026")
        let subsAfterJoin = try await ApiClient.shared.getSubscriptions()
        XCTAssertTrue(subsAfterJoin.contains(where: { $0.stageName == "Solaris Live" }))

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

    func testDuplicateInviteRedemptionDoesNotConsumeExtraUsesAndInvalidModerationActionFails() async throws {
        let beforeCodes = try await ApiClient.shared.getInviteCodes()
        let novaBefore = try XCTUnwrap(beforeCodes.first(where: { $0.code == "NOVA-2026" }))

        // Fan is already subscribed to DJ Nova (artistId 2), so redeeming NOVA-2026 should not burn a use
        let msg = try await ApiClient.shared.joinWithInviteCode("NOVA-2026")
        XCTAssertTrue(msg.message.contains("Already subscribed"))

        let afterCodes = try await ApiClient.shared.getInviteCodes()
        let novaAfter = try XCTUnwrap(afterCodes.first(where: { $0.code == "NOVA-2026" }))
        XCTAssertEqual(novaAfter.uses, novaBefore.uses)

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
}
