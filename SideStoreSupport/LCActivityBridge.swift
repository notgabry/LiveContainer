//
//  LCActivityBridge.swift
//  SideStoreSupport
//
//  Lets guest apps drive a Live Activity rendered by LiveWidgetExtension.
//  SideStoreSupport is loaded into guest processes (LCBootstrap.m), so guests reach this
//  class at runtime with NSClassFromString("LCActivityBridge") and performSelector.
//
//  JSON payload (all methods):
//    {"id": "optional", "title": "required for start/update", "subtitle": "...",
//     "progress": 0.5, "symbol": "bolt.fill"}
//  start:  requests a new activity (id defaults to a random UUID).
//  update: updates the activity with "id", or every activity if "id" is missing.
//  end:    ends the activity with "id", or every activity if "id" is missing or json is "".
//  Every method returns nil on success or an error description (also logged).
//

import ActivityKit
import Foundation

@objc(LCActivityBridge)
public final class LCActivityBridge: NSObject {
    private struct Target: Decodable {
        var id: String?
    }

    @objc public static func start(_ json: String) -> String? {
        guard #available(iOS 16.2, *) else { return fail("Live Activities require iOS 16.2 or later") }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            return fail("Live Activities are disabled for LiveContainer (Settings > LiveContainer > Live Activities)")
        }
        do {
            let data = Data(json.utf8)
            let state = try JSONDecoder().decode(LCActivityAttributes.ContentState.self, from: data)
            let id = try JSONDecoder().decode(Target.self, from: data).id ?? UUID().uuidString
            let activity = try Activity.request(attributes: LCActivityAttributes(id: id),
                                                content: .init(state: state, staleDate: nil))
            NSLog("[LCActivityBridge] started %@ (id %@)", activity.id, id)
            return nil
        } catch {
            return fail("start failed: \(error)")
        }
    }

    @objc public static func update(_ json: String) -> String? {
        guard #available(iOS 16.2, *) else { return fail("Live Activities require iOS 16.2 or later") }
        do {
            let data = Data(json.utf8)
            let state = try JSONDecoder().decode(LCActivityAttributes.ContentState.self, from: data)
            let id = try JSONDecoder().decode(Target.self, from: data).id
            for activity in activities(matching: id) {
                Task { await activity.update(.init(state: state, staleDate: nil)) }
            }
            return nil
        } catch {
            return fail("update failed: \(error)")
        }
    }

    @objc public static func end(_ json: String) -> String? {
        guard #available(iOS 16.2, *) else { return fail("Live Activities require iOS 16.2 or later") }
        do {
            var id: String?
            if !json.isEmpty {
                id = try JSONDecoder().decode(Target.self, from: Data(json.utf8)).id
            }
            for activity in activities(matching: id) {
                Task { await activity.end(nil, dismissalPolicy: .immediate) }
            }
            return nil
        } catch {
            return fail("end failed: \(error)")
        }
    }

    @available(iOS 16.2, *)
    private static func activities(matching id: String?) -> [Activity<LCActivityAttributes>] {
        Activity<LCActivityAttributes>.activities.filter { id == nil || $0.attributes.id == id }
    }

    private static func fail(_ message: String) -> String {
        NSLog("[LCActivityBridge] %@", message)
        return message
    }
}
