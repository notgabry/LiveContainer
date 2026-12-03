//
//  LCActivityAttributes.swift
//  LiveWidgetExtension + SideStoreSupport
//
//  Compiled into both LiveWidgetExtension and SideStoreSupport (see pbxproj exception set).
//  ActivityKit matches attributes by type name, so do not rename this type.
//

import ActivityKit

@available(iOS 16.1, *)
struct LCActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var title: String
        var subtitle: String?
        /// 0...1, values outside are clamped when rendered.
        var progress: Double?
        /// SF Symbol name.
        var symbol: String?
    }

    var id: String
}
