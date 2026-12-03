//
//  LCActivity.swift
//  Copy this file into a guest app to drive a Live Activity from inside LiveContainer+SideStore.
//
//  No compile-time dependency on LiveContainer: the bridge is looked up at runtime, and outside
//  LiveContainer (or in a LiveContainer build without the bridge) the call does nothing.
//  Launch the guest app in the main LiveContainer process (not multitask / LiveProcess).
//
//  Selectors: "start:", "update:", "end:". JSON payload:
//    {"id": "optional", "title": "required for start/update", "subtitle": "...",
//     "progress": 0.5, "symbol": "bolt.fill"}
//

import Foundation

/// - Returns: nil on success, otherwise an error description.
@discardableResult
func lcActivity(_ selector: String, _ json: String = "") -> String? {
    guard let cls = NSClassFromString("LCActivityBridge") as? NSObject.Type else {
        return "LCActivityBridge not found (not running in LiveContainer+SideStore)"
    }
    let sel = NSSelectorFromString(selector)
    guard cls.responds(to: sel) else {
        return "LCActivityBridge does not respond to \(selector)"
    }
    return cls.perform(sel, with: json)?.takeUnretainedValue() as? String
}
