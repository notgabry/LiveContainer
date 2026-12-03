//
//  LCActivityDemo.swift
//  Minimal guest app: start / update / end a Live Activity through LCActivityBridge.
//

import SwiftUI

@main
struct LCActivityDemoApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var progress = 0.0
    @State private var result = "-"

    var body: some View {
        VStack(spacing: 16) {
            Text("LCActivity demo")
                .font(.title2.bold())
            Button("Start") {
                progress = 0.1
                result = run("start:", payload("Started from guest"))
            }
            Button("Update (+20%)") {
                progress = min(progress + 0.2, 1)
                result = run("update:", payload("Updated from guest"))
            }
            Button("End") {
                result = run("end:", #"{"id":"lc-demo"}"#)
            }
            Text(result)
                .font(.footnote)
                .multilineTextAlignment(.center)
                .textSelection(.enabled)
        }
        .buttonStyle(.borderedProminent)
        .padding()
    }

    private func payload(_ subtitle: String) -> String {
        #"{"id":"lc-demo","title":"Guest demo","subtitle":"\#(subtitle)","progress":\#(progress),"symbol":"figure.run"}"#
    }

    private func run(_ selector: String, _ json: String) -> String {
        "\(selector) \(lcActivity(selector, json) ?? "OK")"
    }
}
