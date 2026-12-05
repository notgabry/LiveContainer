//
//  LCActivityWidget.swift
//  LiveWidgetExtension
//
//  Live Activity UI driven by guest apps through LCActivityBridge (SideStoreSupport).
//

import ActivityKit
import SwiftUI
import WidgetKit

@main
struct LiveWidgetBundle: WidgetBundle {
    var body: some Widget {
        LCActivityWidget()
        // Home screen widgets of the SpotFriends guest app (SpotFriends/).
        LatestWidget()
        FriendWidget()
    }
}

struct LCActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: LCActivityAttributes.self) { context in
            LCActivityLockScreenView(state: context.state)
                .padding()
        } dynamicIsland: { context in
            let state = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: state.symbolName)
                        .font(.title2)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if let percent = state.percentText {
                        Text(percent).font(.title3).monospacedDigit()
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    LCActivityTextAndProgress(state: state)
                }
            } compactLeading: {
                Image(systemName: state.symbolName)
            } compactTrailing: {
                if let percent = state.percentText {
                    Text(percent).monospacedDigit()
                }
            } minimal: {
                Image(systemName: state.symbolName)
            }
        }
    }
}

struct LCActivityLockScreenView: View {
    let state: LCActivityAttributes.ContentState

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: state.symbolName)
                .font(.title)
            LCActivityTextAndProgress(state: state)
        }
    }
}

struct LCActivityTextAndProgress: View {
    let state: LCActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(state.title)
                .font(.headline)
                .lineLimit(1)
            if let subtitle = state.subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            if let progress = state.clampedProgress {
                ProgressView(value: progress)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension LCActivityAttributes.ContentState {
    var symbolName: String { symbol ?? "bolt.fill" }
    var clampedProgress: Double? { progress.map { min(max($0, 0), 1) } }
    var percentText: String? { clampedProgress.map { "\(Int(($0 * 100).rounded()))%" } }
}
