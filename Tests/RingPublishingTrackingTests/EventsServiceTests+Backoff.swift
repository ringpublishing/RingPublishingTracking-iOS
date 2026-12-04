//
//  EventsServiceTests+Backoff.swift
//  RingPublishingTracking-Example
//
//  Copyright © 2026 Ringier Axel Springer Tech. All rights reserved.
//

import XCTest

// MARK: Retry and backoff after a failed send
extension EventsServiceTests {

    func testSendEvents_serverErrorStatusCode_eventsRemainInQueueForRetry() throws {
        // Given
        let sessionMock = NetworkSessionMock()
        sessionMock.data = Data()
        sessionMock.response = httpResponse(statusCode: 503)

        let service = try readyService(storage: validIdentityStorage(postInterval: 500), session: sessionMock)

        // When
        service.addEvents([Event.smallEvent()])

        // Then
        XCTAssertEqual(service.eventsQueueManager.events.allElements.count, 1,
                       "A server error says nothing about the events, so they should wait for a retry")
    }

    func testSendEvents_failedSend_nextSendWaitsLongerThanPostInterval() throws {
        // Given
        let sessionMock = ManualNetworkSessionMock()
        let service = try readyService(storage: validIdentityStorage(postInterval: 0), session: sessionMock)
        service.addEvents([Event.smallEvent()])

        // When
        sessionMock.completeOldestPendingRequest(response: httpResponse(statusCode: 500))
        service.addEvents([Event.smallEvent()])

        // Then
        XCTAssertEqual(sessionMock.callCount, 1, "A new event right after a failed send should not resend the queue at once")
        XCTAssertFalse(service.eventsQueueManager.canSendEvents(), "The queue should back off after a failed send")
    }

    func testSendEvents_failedSend_queueIsResentWithoutNewEvent() throws {
        // Given
        let sessionMock = ManualNetworkSessionMock()
        let service = try readyService(storage: validIdentityStorage(postInterval: 0), session: sessionMock)
        service.addEvents([Event.smallEvent()])

        let retrySent = expectation(description: "Retry sent")
        sessionMock.onDataTask = { _ in retrySent.fulfill() }

        // When
        sessionMock.completeOldestPendingRequest(response: httpResponse(statusCode: 500))

        // Then
        wait(for: [retrySent], timeout: Constants.minSendRetryInterval * 3)
        XCTAssertEqual(sessionMock.callCount, 2, "The kept events should be resent after the backoff without a new event")
    }

    func testSendEvents_postIntervalLongerThanBackoffLimit_failedSendWaitsThePostInterval() throws {
        // Given
        let service = try readyService(storage: validIdentityStorage(postInterval: 120_000), session: NetworkSessionMock())

        // When
        service.eventsQueueManager.backOffAfterFailedSend()

        // Then
        XCTAssertEqual(service.eventsQueueManager.sendInterval(postInterval: 120_000), 120,
                       "The wait after a failed send should not drop below the post interval")
    }

    func testSendEvents_backendAnswersAfterFailedSend_postIntervalIsRestored() throws {
        // Given
        let sessionMock = ManualNetworkSessionMock()
        let service = try readyService(storage: validIdentityStorage(postInterval: 0), session: sessionMock)
        service.addEvents([Event.smallEvent()])
        sessionMock.completeOldestPendingRequest(response: httpResponse(statusCode: 500))
        XCTAssertFalse(service.eventsQueueManager.canSendEvents(), "The queue should back off after a failed send")

        let retrySent = expectation(description: "Retry sent")
        sessionMock.onDataTask = { _ in retrySent.fulfill() }
        wait(for: [retrySent], timeout: Constants.minSendRetryInterval * 3)

        // When
        sessionMock.completeOldestPendingRequest(data: eventResponseData(postInterval: 0), response: httpResponse(statusCode: 200))

        // Then
        XCTAssertTrue(service.eventsQueueManager.canSendEvents(), "An answer from the backend should return the queue to the post interval")
    }

    func testSendEvents_eventQueuedDuringSuccessfulRetry_isSentAfterPostIntervalNotBackoff() throws {
        // Given
        let sessionMock = ManualNetworkSessionMock()
        let service = try readyService(storage: validIdentityStorage(postInterval: 0), session: sessionMock)
        service.addEvents([Event.smallEvent()])
        sessionMock.completeOldestPendingRequest(response: httpResponse(statusCode: 500))

        let retrySent = expectation(description: "Retry sent")
        sessionMock.onDataTask = { _ in retrySent.fulfill() }
        wait(for: [retrySent], timeout: Constants.minSendRetryInterval * 3)

        // While the retry is in flight the new event still meets the backoff and waits on a timer
        service.addEvents([Event.smallEvent()])

        let newEventSent = expectation(description: "New event sent")
        sessionMock.onDataTask = { _ in newEventSent.fulfill() }

        // When
        sessionMock.completeOldestPendingRequest(data: eventResponseData(postInterval: 0), response: httpResponse(statusCode: 200))

        // Then
        wait(for: [newEventSent], timeout: Constants.minSendRetryInterval / 2)
        XCTAssertEqual(sessionMock.callCount, 3, "The event queued during the retry should go out at the post interval")
    }
}
