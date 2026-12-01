//
//  RingPublishingTracking.swift
//  RingPublishingTracking
//
//  Created by Adam Szeremeta on 06/09/2021.
//  Copyright © 2021 Ringier Axel Springer Tech. All rights reserved.
//

import Foundation

/// Functionality related to 'Aureus'
public extension RingPublishingTracking {

    // MARK: Aureus events

    /// Reports 'Aureus' impression event
    ///
    /// - Parameters:
    ///   - teasers: [AureusTeaser]
    ///   - eventContext: AureusEventContext
    func reportAureusImpression(for teasers: [AureusTeaser], eventContext: AureusEventContext) {
        Logger.log("Reporting 'Aureus' offers impression event for teasers: '\(teasers)'")

        switch eventContext.impressionEventType.uppercased() {
        case "USER_ACTION":
            reportLegacyAureusOffersImpression(for: teasers)

        case "AUREUS_IMPRESSION_EVENT_AND_USER_ACTION":
            reportLegacyAureusOffersImpression(for: teasers)
            reportNewAureusOffersImpression(for: teasers, eventContext: eventContext)

        default:
            // Other defined cases are: "AUREUS_IMPRESSION_EVENT"
            reportNewAureusOffersImpression(for: teasers, eventContext: eventContext)
        }
    }

    /// Report 'Aureus' deboosting event
    ///
    /// - Parameters:
    ///   - teasers: [AureusTeaser]
    ///   - strategy: AureusDeboostingStrategy
    func reportAureusDeboostingEvent(for teasers: [AureusTeaser], strategy: AureusDeboostingStrategy) {
        Logger.log("Reporting 'Aureus' deboosting event for teasers: '\(teasers)'")

        let event = eventsFactory.createAureusDeboostingEvent(for: teasers, strategy: strategy)
        reportEvents([event])
    }
}

// MARK: Private
private extension RingPublishingTracking {

    // MARK: Legacy events

    func reportLegacyAureusOffersImpression(for teasers: [AureusTeaser]) {
        let offerIds = teasers.compactMap { $0.offerId }
        let offerIdsString = offerIds.joined(separator: "\",\"")

        let encodedListString: String?
        if offerIds.isEmpty {
            encodedListString = nil
        } else {
            encodedListString = "[\"\(offerIdsString)\"]".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)
        }

        let event = eventsFactory.createUserActionEvent(actionName: "aureusOfferImpressions",
                                                        actionSubtypeName: "offerIds",
                                                        parameter: .plain(encodedListString))
        reportEvents([event])
    }

    // MARK: New events

    func reportNewAureusOffersImpression(for teasers: [AureusTeaser], eventContext: AureusEventContext) {
        let event = eventsFactory.createAureusImpressionEvent(for: teasers, eventContext: eventContext)
        reportEvents([event])
    }
}
