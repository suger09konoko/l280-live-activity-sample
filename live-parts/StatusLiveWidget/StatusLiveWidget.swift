// L-280 merge test: minimal Live Activity UI for the Status shell.
// Lock-screen banner + Dynamic Island, driven by PizzaDeliveryAttributes
// (same definition as in LiveBridgeKit — see ActivityAttributes.swift).
// Trimmed from the upstream sample (1998code/iOS16-Live-Activities, MIT):
// SF Symbols and text only, no image assets.

import ActivityKit
import WidgetKit
import SwiftUI

@main
struct StatusLiveWidgets: WidgetBundle {
    var body: some Widget {
        StatusDeliveryWidget()
    }
}

struct StatusDeliveryWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PizzaDeliveryAttributes.self) { context in
            // Lock screen / banner presentation.
            VStack(alignment: .leading, spacing: 4) {
                Text("Status Live Activity test")
                    .font(.headline)
                Text("\(context.state.driverName) is on the way!")
                    .font(.caption)
                    .foregroundColor(.secondary)
                ProgressView(timerInterval: context.state.estimatedDeliveryTime, countsDown: false)
                    .progressViewStyle(.linear)
            }
            .padding(12)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("\(context.attributes.numberOfPizzas)", systemImage: "bag")
                        .font(.title3)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: context.state.estimatedDeliveryTime, countsDown: true)
                        .monospacedDigit()
                        .frame(width: 50)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text("\(context.state.driverName) is on the way!")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    ProgressView(timerInterval: context.state.estimatedDeliveryTime, countsDown: false)
                        .progressViewStyle(.linear)
                }
            } compactLeading: {
                Label("\(context.attributes.numberOfPizzas)", systemImage: "bag")
                    .font(.caption2)
            } compactTrailing: {
                Text(timerInterval: context.state.estimatedDeliveryTime, countsDown: true)
                    .monospacedDigit()
                    .frame(width: 40)
                    .font(.caption2)
            } minimal: {
                Image(systemName: "timer")
            }
            .keylineTint(.accentColor)
        }
    }
}
