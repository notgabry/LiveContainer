//
//  LCActivityDebugSection.swift
//  LiveContainerSwiftUI
//
//  Debug buttons that call LCActivityBridge from the host, through the same runtime
//  lookup a guest app uses. Shown only when the bridge exists (LiveContainer+SideStore).
//

import SwiftUI

struct LCActivityDebugSection: View {
    @State private var result = ""

    var body: some View {
        if NSClassFromString("LCActivityBridge") != nil {
            Section {
                Button("Start test Live Activity") {
                    call("start:", #"{"id":"lc-debug","title":"LiveContainer","subtitle":"Started from host","progress":0.3,"symbol":"shippingbox.fill"}"#)
                }
                Button("Update test Live Activity") {
                    call("update:", #"{"id":"lc-debug","title":"LiveContainer","subtitle":"Updated from host","progress":0.8,"symbol":"checkmark.circle.fill"}"#)
                }
                Button("End all Live Activities") {
                    call("end:", "")
                }
                if !result.isEmpty {
                    Text(result)
                        .font(.footnote)
                        .textSelection(.enabled)
                }
            } header: {
                Text("Live Activity (debug)")
            }
        }
    }

    private func call(_ selector: String, _ json: String) {
        guard let cls = NSClassFromString("LCActivityBridge") as? NSObject.Type else { return }
        let error = cls.perform(NSSelectorFromString(selector), with: json)?.takeUnretainedValue() as? String
        result = "\(selector) \(error ?? "OK")"
    }
}
