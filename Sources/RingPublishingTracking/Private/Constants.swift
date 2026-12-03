//
//  Constants.swift
//  Constants
//
//  Created by Artur Rymarz on 13/09/2021.
//  Copyright © 2021 Ringier Axel Springer Tech. All rights reserved.
//

import Foundation

struct Constants {

    // MARK: API

    // swiftlint:disable force_unwrapping

    /// API url
    static let apiUrl: URL = URL(string: "https://events.ocdn.eu")!

    // swiftlint:enable force_unwrapping

    /// Current version of API
    static let apiVersion: String = "v3"

    /// Size limit in bytes of events that might be send in a single request
    static let eventSizeLimit = UInt(16 * 1024)

    /// Size limit of  body for single events request
    static let requestBodySizeLimit = UInt(1024 * 1024)

    /// First wait in seconds before resending events after a failed send, for a post interval shorter than that
    static let minSendRetryInterval: TimeInterval = 1

    /// Longest wait in seconds between resends while the backend stays unreachable
    static let maxSendRetryInterval: TimeInterval = 60

    /// Key for the tracking identifier in API
    static let trackingIdentifierKey = "eaUUID"

    // MARK: Config

    static let applicationDefaultStructurePath = ["undefined"]
    static let applicationDefaultAdvertisementArea = "undefined"

    // MARK: Event params

    static let eventDefaultAnalyticsSystemName = "_GENERIC"
    static let eventDefaultName = "Event"
    static let applicationPrefix = "app.ios"

    // MARK: Video event

    static let videoEventParametersPrefix = "video"
    static let subscriberUserType = "subscriber"

    // MARK: SSO system name

    static let raspSsoSystemName = "O!Konto"
}
