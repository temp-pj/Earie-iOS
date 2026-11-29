@testable import M_GAME

import ClientSessionTest
import ComposableArchitecture
import Foundation
import Models
import XCTest

/// 송신 순서: 서버에는 Reducer 액션 순서대로 하나씩 보낸다 (INV-02, protocol.md MATCH_FAILED ALREADY_MATCHING)
@MainActor
final class AppSendOrderTests: XCTestCase {
    func test_이전_세대의_송신_완료는_무시한다() async throws {
        // INV-08: 끊긴 연결의 늦은 송신 결과가 새 연결의 대기열을 건드리지 않는다
        let harness = try AppHarness()
        await harness.matchAndConnect()
        await harness.store.send(.sendFinished(generation: UUID(7)))
        await harness.store.send(.sendFailed(generation: UUID(7)))
        await harness.finish()
    }

    func test_취소_직후_재매칭해도_MATCH_CANCEL_송신이_끝난_뒤에_새_MATCH_REQUEST를_보낸다() async throws {
        // 송신 효과가 서로 독립이면 새 MATCH_REQUEST가 MATCH_CANCEL을 앞질러
        // 서버가 ALREADY_MATCHING으로 거절할 수 있다 (protocol.md MATCH_FAILED, INV-02).
        let cancel = ClientMessage.matchCancel(requestID: TestID.request(0))
        let rematch = ClientMessage.matchRequest(WireV1.MatchRequestPayload(
            requestID: TestID.request(2),
            catalogVersion: "test-v1",
            category: AppFixtures.allAny
        ))
        let gate = SendGate(holding: cancel)
        let harness = try AppHarness(sendGate: gate)
        await harness.matchAndConnect()

        await harness.store.send(.lobby(.cancelButtonTapped)) {
            $0.phase.lobby?.phase = .selecting
        }
        await harness.store.receive(\.lobby.delegate.cancelMatch) {
            $0.outbox.isSending = true
        }
        await harness.store.send(.lobby(.matchButtonTapped)) {
            $0.phase.lobby?.phase = .matching(requestID: TestID.request(2))
        }
        await harness.store.receive(\.lobby.delegate.requestMatch) {
            $0.outbox.pending = [rematch]
        }
        // MATCH_CANCEL이 늦어지는 동안 새 요청은 보내지 않는다
        var sent = await harness.sent()
        XCTAssertEqual(sent, [harness.matchRequest0])

        gate.release()
        await harness.store.receive(\.sendFinished) {
            $0.outbox.pending = []
        }
        await harness.receiveSendFinished()
        sent = await harness.sent()
        XCTAssertEqual(sent, [harness.matchRequest0, cancel, rematch])
        await harness.finish()
    }

    func test_송신이_실패하면_기다리던_메시지는_버리고_다음_연결은_빈_대기열로_시작한다() async throws {
        let cancel = ClientMessage.matchCancel(requestID: TestID.request(0))
        let gate = SendGate(holding: cancel)
        let harness = try AppHarness(sendGate: gate)
        await harness.matchAndConnect()

        await harness.store.send(.lobby(.cancelButtonTapped)) {
            $0.phase.lobby?.phase = .selecting
        }
        await harness.store.receive(\.lobby.delegate.cancelMatch) {
            $0.outbox.isSending = true
        }
        await harness.store.send(.lobby(.matchButtonTapped)) {
            $0.phase.lobby?.phase = .matching(requestID: TestID.request(2))
        }
        await harness.store.receive(\.lobby.delegate.requestMatch) {
            $0.outbox.pending = [.matchRequest(WireV1.MatchRequestPayload(
                requestID: TestID.request(2),
                catalogVersion: "test-v1",
                category: AppFixtures.allAny
            ))]
        }

        harness.session.setSendError(TestSessionSendError())
        gate.release()
        await harness.store.receive(\.sendFailed) {
            $0.connection = .disconnected
            $0.alert = .disconnected
            $0.outbox = AppFeature.Outbox()
        }
        await harness.store.receive(\.lobby.matchEnded) {
            $0.phase.lobby?.phase = .selecting
        }
        let sent = await harness.sent()
        XCTAssertEqual(sent, [harness.matchRequest0])
    }
}
