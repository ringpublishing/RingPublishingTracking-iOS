//
//  AureusClickData.swift
//  RingPublishingTracking
//
//  Created by Michal Warcholinski on 01/12/2026.
//  Copyright © 2026 Ringier Axel Springer Tech. All rights reserved.
//

import Foundation

/// 'Aureus' data attached to a content click of an 'Aureus' recommendation
///
/// Teaser and event context always go together, so a click carries either both or no 'Aureus' data.
public struct AureusClickData {

    /// Aureus teaser which was clicked
    public let teaser: AureusTeaser

    /// Aureus event context of the recommendation
    public let eventContext: AureusEventContext

    // MARK: Init

    /// Initializer
    ///
    /// - Parameters:
    ///   - teaser: Aureus teaser which was clicked
    ///   - eventContext: Aureus event context of the recommendation
    public init(teaser: AureusTeaser, eventContext: AureusEventContext) {
        self.teaser = teaser
        self.eventContext = eventContext
    }
}
