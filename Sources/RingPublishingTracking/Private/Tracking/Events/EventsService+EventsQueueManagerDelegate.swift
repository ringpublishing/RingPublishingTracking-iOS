//
//  EventsService+EventsQueueManagerDelegate.swift
//  
//
//  Created by Adam Mordavsky on 15.11.23.
//

import Foundation

// MARK: - EventsQueueManagerDelegate
extension EventsService: EventsQueueManagerDelegate {

    func eventsQueueBecameReadyToSendEvents(_ eventsQueueManager: EventsQueueManager) {
        Logger.log("Events queue is ready to send events. Events in queue: \(eventsQueueManager.events.allElements.count)")
        checkIfIdentityRequestShouldBePerformed()
    }

    func eventsQueueFailedToScheduleTimer(_ eventsQueueManager: EventsQueueManager) {
        checkIfIdentityRequestShouldBePerformed()
    }

    func eventsQueueFailedToAddEvent(_ eventsQueueManager: EventsQueueManager, event: Event) {
        let errorEvent = eventsFactory.createErrorEvent(
            for: event,
            applicationRootPath: structureInfoDecorator.applicationRootPath
        )
        eventsQueueManager.addEvents([errorEvent])
    }
}

// MARK: Private
private extension EventsService {

    // Calls the root endpoint from the API
    func sendEvents(for eventsQueueManager: EventsQueueManager) {
        sendEventsLock.lock()
        if isSendingEvents {
            eventsSendPending = true
            sendEventsLock.unlock()
            return
        }

        isSendingEvents = true
        eventsSendPending = false
        sendEventsLock.unlock()

        let body = buildEventRequest()
        let endpoint = SendEventEnpoint(body: body)

        apiService?.call(endpoint, completion: { [weak self] result in
            switch result {
            case .success(let response):
                self?.eventsQueueManager.events.removeItems(body.events)
                self?.storePostInterval(response.postInterval)
                self?.eventsQueueManager.resetSendBackoff()
            case .failure(.responseError(let statusCode)) where (400...499).contains(statusCode):
                Logger.log("The request to send events was incorrect. Skipping those events.", level: .info)
                self?.eventsQueueManager.events.removeItems(body.events)
                self?.eventsQueueManager.resetSendBackoff()
            case .failure:
                // A server error or a lost connection says nothing about the events, so they wait for the retry, as on Android.
                // No limit of attempts: the backend answers a malformed event with 4xx, so a 5xx is an outage, not the batch.
                Logger.log("Events were not sent. Keeping them for a retry.", level: .info)
                self?.eventsQueueManager.backOffAfterFailedSend()
            }

            self?.onSendEventsFinished()
        })
    }

    // Marks the in-flight request as finished and, if another send was requested meanwhile, starts it now
    func onSendEventsFinished() {
        sendEventsLock.lock()
        isSendingEvents = false
        let shouldRetry = eventsSendPending
        eventsSendPending = false
        sendEventsLock.unlock()

        if shouldRetry {
            eventsQueueManager.sendEventsIfPossible()
        }
    }

    func checkIfIdentityRequestShouldBePerformed() {
        if shouldRetryIdentifyRequest {
            // On success `performSequentialIdentity` sends the queued events
            retryIdentifyRequest { result in
                switch result {
                case .success:
                    break
                case .failure:
                    Logger.log("Error occured during the retrying of identity check.")
                }
            }
        }

        // Without eaUUID the events stay queued, as in the Android SDK
        guard isEaUuidValid else { return }

        sendEvents(for: eventsQueueManager)
    }
}
